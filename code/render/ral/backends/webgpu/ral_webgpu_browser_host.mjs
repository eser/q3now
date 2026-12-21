// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

import { createRalWebGpuLensOracle } from "./ral_webgpu_lens.mjs";

export const RAL_WEBGPU_BROWSER_HOST_SCHEMA_VERSION = 2;

export class RalWebGpuBrowserHostError extends Error {
  constructor(code, message) {
    super(message);
    this.name = "RalWebGpuBrowserHostError";
    this.code = code;
  }
}

const UNSUPPORTED = "WebGPU is unavailable in this browser or execution context";
const ADAPTER_UNAVAILABLE = "No compatible WebGPU adapter is available";
const DEVICE_UNAVAILABLE = "The WebGPU device request failed";

function finitePositive(value, name) {
  if (!Number.isFinite(value) || value <= 0) {
    throw new RalWebGpuBrowserHostError("invalid-argument", `${name} must be finite and positive`);
  }
}

function normalizedLimits(limits = {}, features = null) {
  const keys = [
    "maxTextureDimension2D", "maxTextureDimension3D", "maxTextureArrayLayers",
    "maxBindGroups", "maxBindingsPerBindGroup", "maxSampledTexturesPerShaderStage",
    "maxStorageBufferBindingSize", "maxComputeInvocationsPerWorkgroup",
    "minUniformBufferOffsetAlignment", "minStorageBufferOffsetAlignment"
  ];
  return Object.freeze({ maxColorAttachments: Number(limits.maxColorAttachments ?? 4),
    timestampQueries: features?.has?.("timestamp-query") === true,
    ...Object.fromEntries(keys.map((key) => [key, Number(limits[key] ?? 0)])) });
}

function normalizedAdapterInfo(info = {}) {
  const text = (value) => typeof value === "string" ? value.slice(0, 256) : "";
  return Object.freeze({ vendor: text(info.vendor), architecture: text(info.architecture),
    device: text(info.device), description: text(info.description) });
}

// Some compositors deliver refreshes in pairs. If a short interval repeatedly
// overlaps pending GPU work after a long gap, use completion of the first
// draw in each pair as backpressure. Never sleep or wait on the JS thread.
export function createCanvasPacing() {
  const threshold = 6;
  let last = 0, gap = 0, bursts = 0, paired = false;
  return (now, pending) => {
    const elapsed = now - last;
    last = now;
    if (elapsed <= 0 || elapsed > 50) {
      bursts = gap = 0;
      paired = false;
      return false;
    }
    // Enter only on repeated contention. Allow smaller differences once
    // paced, then restore full overlap when the refresh cadence stabilizes.
    const similar = Math.max(gap, elapsed) < 1.5 * Math.min(gap, elapsed);
    if (paired) {
      // Require a sustained recovery. A single balanced pair is common
      // when the browser is also processing input or readback callbacks.
      bursts = similar ? bursts - 1 : threshold;
      if (!bursts) paired = false;
    } else if (gap > 2 * elapsed && pending) {
      paired = ++bursts === threshold;
    } else if (similar || elapsed < gap) {
      bursts = 0;
    }
    const hold = paired && !pending && elapsed > gap;
    gap = elapsed;
    return hold;
  };
}

export function createRalWebGpuBrowserHost({ gpu, canvas = null, devicePixelRatio = () => 1,
    frameProbe, framesInFlight = 1 } = {}) {
  if (framesInFlight !== 1 && framesInFlight !== 2) throw new RangeError("invalid WebGPU frame limit");
  const canvasFences = new Set();
  const paceCanvas = createCanvasPacing();
  let generation = 0;
  let nextHandle = 1;
  let status = "idle";
  let reason = "";
  let uncapturedError = "";
  let lostInfo = null;
  let limits = Object.freeze({});
  let adapterInfo = normalizedAdapterInfo();
  let canvasContext = null;
  let canvasFormat = null;
  let configured = null;
  let canvasDepthTexture = null;
  let lensOracle = null;
  let pointAtlas = null;
  let sampleDepth = false, depthNs = 0;
  let pendingCanvasCapture = null;
  let lastSubmission = null;
  const canvasFrames = new Map();
  const encoderCanvasFrames = new Map();
  const passEncoders = new Map();
  const encoderDrawCounts = new Map();
  const canvasCaptureCandidates = [];
  const entries = new Map();
  let adapterHandle = 0, deviceHandle = 0, queueHandle = 0;
  /* Material bind groups (texture @0, sampler @1, optional secondary texture @2), keyed by the handles they are built from. A
   * frame's world, entity and effect draws reuse a few hundred of them; building one (and two texture views) per draw cost about
   * 13 us each over ~1300 draws a frame. Handles are never reused, so an entry stays valid until one of its handles is released,
   * which evicts it. */
  const materialGroups = new Map();
  const materialGroupKeys = new Map();
  const evictMaterialGroups = (handle) => {
    const keys = materialGroupKeys.get(handle);
    if (!keys) return;
    materialGroupKeys.delete(handle);
    for (const key of keys) {
      const cached = materialGroups.get(key);
      materialGroups.delete(key);
      /* The group's other handles (a long-lived pipeline or sampler) drop the key too. */
      for (const other of cached?.handles ?? []) if (other !== handle) materialGroupKeys.get(other)?.delete(key);
    }
  };

  const put = (kind, object, options = {}) => {
    if (!object) throw new RalWebGpuBrowserHostError("host-failure", `cannot register empty ${kind}`);
    const handle = nextHandle++;
    entries.set(handle, { kind, object, generation,
      metadata: options.metadata ?? null,
      destroyable: options.destroyable !== false });
    return handle;
  };
  const get = (handle, kind, expectedGeneration = generation) => {
    if (expectedGeneration !== generation || generation === 0) {
      throw new RalWebGpuBrowserHostError("stale-generation", "WebGPU host generation is stale");
    }
    const entry = entries.get(handle);
    if (!entry || entry.generation !== generation || (kind && entry.kind !== kind)) {
      throw new RalWebGpuBrowserHostError("unknown-handle", `unknown ${kind ?? "object"} handle`);
    }
    return entry.object;
  };
  const release = (handle) => {
    const entry = entries.get(handle);
    if (!entry) return false;
    if (pointAtlas?.uses(entry.object)) {
      pointAtlas.destroy();
      pointAtlas = null;
    }
    entries.delete(handle); evictMaterialGroups(handle);
    if (entry.destroyable && typeof entry.object.destroy === "function") entry.object.destroy();
    return true;
  };
  // A dynamic offset belongs to a particular draw. Only reuse static bindings.
  const bindGroup = (pass, state, index, group, offsets) => {
    if (offsets?.length) {
      pass.setBindGroup(index, group, offsets);
      state.groups[index] = null;
    } else if (state.groups[index] !== group) {
      pass.setBindGroup(index, group);
      state.groups[index] = group;
    }
  };
  const currentReceipt = () => Object.freeze({
    schemaVersion: RAL_WEBGPU_BROWSER_HOST_SCHEMA_VERSION,
    generation,
    status,
    reason,
    error: uncapturedError,
    adapterHandle: entries.has(adapterHandle) ? adapterHandle : 0,
    deviceHandle: entries.has(deviceHandle) ? deviceHandle : 0,
    queueHandle: entries.has(queueHandle) ? queueHandle : 0,
    canvasFormat,
    adapterInfo,
    limits,
    lost: lostInfo ? Object.freeze({ ...lostInfo }) : null,
    ready: status === "ready"
  });
  const getDevice = (required = true) => {
    const entry = entries.get(deviceHandle);
    if (!entry && required) throw new RalWebGpuBrowserHostError("not-ready", "WebGPU device is not ready");
    return entry?.object ?? null;
  };
  const getQueue = () => {
    const entry = entries.get(queueHandle);
    if (!entry) throw new RalWebGpuBrowserHostError("not-ready", "WebGPU queue is not ready");
    return entry.object;
  };
  const assertReady = (expectedGeneration) => {
    if (expectedGeneration !== generation) get(0, null, expectedGeneration);
    if (status !== "ready" || lostInfo) {
      throw new RalWebGpuBrowserHostError(lostInfo ? "device-lost" : "not-ready",
        lostInfo?.message || reason || "WebGPU host is not ready");
    }
  };

  // Keep the mapped result in JS until the next frontend poll. WASM memory
  // may grow or the world may be destroyed before mapAsync resolves.
  const lightPages = new Map();
  const pageOutputs = new Map();
  let lightPipeline;
  function lightPage(id, shader, input, textureHandle, report, first = 0, rows = 128, rawBytes = 0) {
    const prior = lightPages.get(id);
    if (textureHandle < 0) {
      pageOutputs.get(id)?.destroy();
      pageOutputs.delete(id);
      if (prior?.done) prior.release();
      lightPages.delete(id);
      return 0;
    }
    if (!input) {
      if (!prior) return -1;
      if (!prior.done) return 0;
      if (prior.publish || !prior.success) {
        prior.release();
        lightPages.delete(id);
      }
      if (prior.ns) report?.(prior.ns);
      return prior.success ? 1 : -1;
    }
    const device = getDevice();
    if (prior && !prior.done) return -1;
    if (first && (!prior || prior.next !== first)) return -1;
    if (!first) {
      prior?.release();
      lightPages.delete(id);
    }
    if (input.byteLength > device.limits.maxStorageBufferBindingSize) return -1;
    const job = first ? prior : {resources: []};
    job.next = first + rows;
    job.publish = job.next === 128;
    job.done = false;
    job.ns = null;
    const resources = job.resources;
    const buffer = (size, usage) => {
      const b = device.createBuffer({size, usage});
      resources.push(b);
      return b;
    };
    const release = job.release = () => resources.splice(0).forEach(b => b.destroy());
    try {
      lightPipeline ??= device.createComputePipeline({layout: "auto",
        compute: {module: device.createShaderModule({code: shader}), entryPoint: "main"}});
      const usage = GPUBufferUsage;
      const source = job.source ??= buffer(input.byteLength, usage.STORAGE | usage.COPY_DST);
      // The output bank belongs to the flight, not to an individual dispatch.
      let target = pageOutputs.get(id);
      if (!target) {
        target = device.createBuffer({size: 65536 + rawBytes, usage: usage.STORAGE | usage.COPY_SRC});
        pageOutputs.set(id, target);
      }
      const texture = get(textureHandle, "texture");
      if (first) device.queue.writeBuffer(source, 24, new Float32Array([first]));
      else device.queue.writeBuffer(source, 0, input);
      const group = device.createBindGroup({layout: lightPipeline.getBindGroupLayout(0),
        entries: [source, target].map((buffer, binding) => ({binding, resource: {buffer}}))});
      const encoder = device.createCommandEncoder();
      let timing = job.timing;
      if (!timing && limits.timestampQueries) {
        const querySet = device.createQuerySet({type: "timestamp", count: 2});
        resources.push(querySet);
        timing = job.timing = {querySet, resolve: buffer(16, usage.QUERY_RESOLVE | usage.COPY_SRC),
          read: buffer(16, usage.MAP_READ | usage.COPY_DST)};
      }
      const pass = encoder.beginComputePass(timing ? {timestampWrites: {
        querySet: timing.querySet, beginningOfPassWriteIndex: 0, endOfPassWriteIndex: 1
      }} : {});
      pass.setPipeline(lightPipeline);
      pass.setBindGroup(0, group);
      pass.dispatchWorkgroups(16,rows / 8);
      pass.end();
      if (job.publish) encoder.copyBufferToTexture({buffer: target, bytesPerRow: 512}, {texture}, [128,128,1]);
      if (timing) {
        encoder.resolveQuerySet(timing.querySet, 0, 2, timing.resolve, 0);
        encoder.copyBufferToBuffer(timing.resolve, 0, timing.read, 0, 16);
      }
      device.queue.submit([encoder.finish()]);
      lightPages.set(id, job);
      const measured = timing ? timing.read.mapAsync(GPUMapMode.READ).then(() => {
        const [a, b] = new BigUint64Array(timing.read.getMappedRange());
        if (b > a) job.ns = b - a;
        timing.read.unmap();
      }).catch(() => { job.timing = null; }) : null;
      Promise.all([device.queue.onSubmittedWorkDone(), measured]).then(() => { job.success = true; })
        .catch(() => { job.success = false; }).finally(() => {
          job.done = true;
          if (lightPages.get(id) !== job) release();
        });
      return 0;
    } catch (error) {
      lightPages.delete(id);
      release();
      return -1;
    }
  }

  return Object.freeze({
    lightPage,
    submissionCompletion() { return lastSubmission; },
    canvasDepth() { return canvasFences.size; },
    canvasDrain() { return canvasFences.size ? Promise.all(canvasFences) : null; },
    async initialize(requestedGeneration, options = {}) {
      if (!Number.isSafeInteger(requestedGeneration) || requestedGeneration <= 0 || generation !== 0) {
        throw new RalWebGpuBrowserHostError("invalid-generation", "initial generation must be a positive safe integer");
      }
      generation = requestedGeneration;
      if (!gpu || typeof gpu.requestAdapter !== "function") {
        status = "unsupported"; reason = UNSUPPORTED; return currentReceipt();
      }
      status = "requesting-adapter";
      let adapter;
      try { adapter = await gpu.requestAdapter(options.adapter ?? {}); } catch { adapter = null; }
      if (!adapter) { status = "unsupported"; reason = ADAPTER_UNAVAILABLE; return currentReceipt(); }
      adapterInfo = normalizedAdapterInfo(adapter.info);
      adapterHandle = put("adapter", adapter, { destroyable: false });
      status = "requesting-device";
      const deviceOptions = { ...(options.device ?? {}) };
      if ( adapter.features?.has?.("timestamp-query") === true ) {
        const requiredFeatures = new Set(deviceOptions.requiredFeatures ?? []);
        requiredFeatures.add("timestamp-query");
        deviceOptions.requiredFeatures = [...requiredFeatures];
      }
      let device;
      try { device = await adapter.requestDevice(deviceOptions); } catch { device = null; }
      if (!device) { status = "failed"; reason = DEVICE_UNAVAILABLE; return currentReceipt(); }
      device.addEventListener?.("uncapturederror", (event) => {
        const message = String(event?.error?.message ?? event?.message ?? "WebGPU validation error");
        if (!uncapturedError) uncapturedError = message;
        else if (!uncapturedError.includes(message))
          uncapturedError = `${uncapturedError}\n${message}`.slice(0, 2048);
      });
      limits = normalizedLimits(device.limits, device.features);
      deviceHandle = put("device", device); queueHandle = put("queue", device.queue, { destroyable: false });
      canvasFormat = typeof gpu.getPreferredCanvasFormat === "function"
        ? gpu.getPreferredCanvasFormat() : "bgra8unorm";
      status = "ready"; reason = "";
      Promise.resolve(device.lost).then((info) => {
        if (status === "destroyed") return;
        lensOracle?.destroy(); lensOracle = null;
        pointAtlas?.destroy(); pointAtlas = null;
        lostInfo = { reason: String(info?.reason ?? "unknown"), message: String(info?.message ?? "WebGPU device lost") };
        status = "lost"; reason = lostInfo.message;
      });
      return currentReceipt();
    },
    receipt(expectedGeneration) {
      if (expectedGeneration !== generation || generation === 0) get(0, null, expectedGeneration);
      return currentReceipt();
    },
    createBuffer(expectedGeneration, descriptor) {
      assertReady(expectedGeneration); finitePositive(descriptor?.size, "buffer size");
      return put("buffer", getDevice().createBuffer({ ...descriptor }));
    },
    createTexture(expectedGeneration, descriptor) {
      assertReady(expectedGeneration);
      if (!descriptor?.size) throw new RalWebGpuBrowserHostError("invalid-argument", "texture size is required");
      return put("texture", getDevice().createTexture({ ...descriptor }),
        { metadata: { size: { ...descriptor.size }, usage: descriptor.usage,
          dimension: descriptor.dimension ?? "2d", mipLevelCount: descriptor.mipLevelCount ?? 1 } });
    },
    createSampler(expectedGeneration, descriptor = {}) {
      assertReady(expectedGeneration); return put("sampler", getDevice().createSampler({ ...descriptor }));
    },
    createShaderModule(expectedGeneration, descriptor) {
      assertReady(expectedGeneration);
      if (typeof descriptor?.code !== "string" || descriptor.code.length === 0) {
        throw new RalWebGpuBrowserHostError("invalid-argument", "WGSL code is required");
      }
      const module = getDevice().createShaderModule({ ...descriptor });
      if (typeof module.getCompilationInfo === "function") {
        Promise.resolve(module.getCompilationInfo()).then((info) => {
          const failures = [...(info?.messages ?? [])].filter((message) =>
            message.type === "error").map((message) =>
            `WGSL ${descriptor.label ?? "module"}:${message.lineNum ?? 0}:${message.linePos ?? 0}: ${message.message}`);
          if (failures.length) {
            const detail = failures.join("\n");
            uncapturedError = uncapturedError ? `${uncapturedError}\n${detail}`.slice(0, 4096)
              : detail.slice(0, 4096);
          }
        });
      }
      return put("shader", module);
    },
    createBindGroupLayout(expectedGeneration, descriptor) {
      assertReady(expectedGeneration);
      return put("bind-group-layout", getDevice().createBindGroupLayout(descriptor));
    },
    createPipelineLayout(expectedGeneration, layoutHandles) {
      assertReady(expectedGeneration);
      const bindGroupLayouts = layoutHandles.map((handle) => get(handle, "bind-group-layout"));
      return put("pipeline-layout", getDevice().createPipelineLayout({ bindGroupLayouts }));
    },
    createRenderPipelineFromHandles(expectedGeneration, descriptor) {
      assertReady(expectedGeneration);
      const converted = { ...descriptor, layout: get(descriptor.layoutHandle, "pipeline-layout"),
        vertex: { ...descriptor.vertex, module: get(descriptor.vertex.moduleHandle, "shader") },
        fragment: { ...descriptor.fragment, module: get(descriptor.fragment.moduleHandle, "shader") } };
      delete converted.layoutHandle; delete converted.vertex.moduleHandle;
      delete converted.fragment.moduleHandle;
      return put("pipeline", getDevice().createRenderPipeline(converted));
    },
    createComputePipelineFromHandles(expectedGeneration, descriptor) {
      assertReady(expectedGeneration);
      const converted = { ...descriptor, layout: get(descriptor.layoutHandle, "pipeline-layout"),
        compute: { ...descriptor.compute, module: get(descriptor.compute.moduleHandle, "shader") } };
      delete converted.layoutHandle; delete converted.compute.moduleHandle;
      return put("pipeline", getDevice().createComputePipeline(converted));
    },
    async createRenderPipeline(expectedGeneration, descriptor) {
      assertReady(expectedGeneration);
      const device = getDevice();
      const pipeline = typeof device.createRenderPipelineAsync === "function"
        ? await device.createRenderPipelineAsync(descriptor) : device.createRenderPipeline(descriptor);
      assertReady(expectedGeneration); return put("pipeline", pipeline);
    },
    createBindGroup(expectedGeneration, descriptor) {
      assertReady(expectedGeneration); return put("bind-group", getDevice().createBindGroup(descriptor));
    },
    createBindGroupFromHandles(expectedGeneration, layoutHandle, entries) {
      assertReady(expectedGeneration);
      const converted = entries.map((entry) => {
        let resource;
        if (entry.kind === 1) {
          resource = { buffer: get(entry.handle, "buffer"), offset: entry.offset };
          if (entry.size) resource.size = entry.size;
        } else if (entry.kind === 2) {
          const texture = get(entry.handle, "texture");
          resource = entry.offset || entry.size
            ? texture.createView({ baseMipLevel: entry.offset,
                mipLevelCount: entry.size || 1 })
            : texture.createView();
        } else if (entry.kind === 3) {
          resource = get(entry.handle, "sampler");
        } else if (entry.kind === 4) {
          // The canvas depth (scene depth of the frame) for compute passes that read it; it has no handle of its own.
          if (!canvasDepthTexture) throw new RalWebGpuBrowserHostError("host-failure", "scene depth unavailable");
          resource = canvasDepthTexture.createView({ aspect: "depth-only" });
        } else throw new RalWebGpuBrowserHostError("invalid-argument", "bind resource kind");
        return { binding: entry.binding, resource };
      });
      return put("bind-group", getDevice().createBindGroup({
        layout: get(layoutHandle, "bind-group-layout"), entries: converted
      }));
    },
    writeBuffer(expectedGeneration, bufferHandle, offset, data) {
      assertReady(expectedGeneration); getQueue().writeBuffer(get(bufferHandle, "buffer"), offset, data); return true;
    },
    writeTexture(expectedGeneration, textureHandle, data, layout, size, mipLevel = 0) {
      assertReady(expectedGeneration);
      const texture = get(textureHandle, "texture");
      getQueue().writeTexture({ texture, mipLevel }, data, layout, size); return true;
    },
    // Explicit diagnostic readback only; never uploads over the source or runs
    // in the production frame loop. Staging is owned across the async mapping.
    async readBuffer(expectedGeneration, bufferHandle, byteSize) {
      assertReady(expectedGeneration);
      const source = get(bufferHandle, "buffer");
      if (!Number.isSafeInteger(byteSize) || byteSize <= 0 || byteSize % 4
          || byteSize > source.size || !(source.usage & 4))
        throw new RalWebGpuBrowserHostError("invalid-argument", "readback bounds/usage");
      const staging = getDevice().createBuffer({size:byteSize,usage:1|8}); // MAP_READ | COPY_DST
      let mapped = false;
      try {
        const encoder = getDevice().createCommandEncoder();
        encoder.copyBufferToBuffer(source,0,staging,0,byteSize);
        getQueue().submit([encoder.finish()]);
        await staging.mapAsync(1,0,byteSize); mapped = true;
        assertReady(expectedGeneration);
        return new Uint8Array(staging.getMappedRange(0,byteSize)).slice();
      } finally {
        if (mapped) staging.unmap();
        staging.destroy();
      }
    },
    async roundTrip(expectedGeneration, uploadHandle, readbackHandle, data) {
      assertReady(expectedGeneration);
      const upload = get(uploadHandle, "buffer"), readback = get(readbackHandle, "buffer");
      const queue = getQueue(); queue.writeBuffer(upload, 0, data);
      const encoder = getDevice().createCommandEncoder();
      encoder.copyBufferToBuffer(upload, 0, readback, 0, data.byteLength);
      queue.submit([encoder.finish()]); await readback.mapAsync(1, 0, data.byteLength);
      const result = new Uint8Array(readback.getMappedRange(0, data.byteLength)).slice();
      readback.unmap(); assertReady(expectedGeneration); return result;
    },
    configureCanvas(expectedGeneration, { cssWidth, cssHeight, dpr = devicePixelRatio(), format = canvasFormat,
      alphaMode = "opaque", colorSpace = "srgb" }) {
      assertReady(expectedGeneration);
      if (!canvas || typeof canvas.getContext !== "function") {
        throw new RalWebGpuBrowserHostError("canvas-unavailable", "WebGPU canvas is unavailable");
      }
      if (cssWidth === 0 || cssHeight === 0) {
        lensOracle?.reset();
        canvasContext?.unconfigure?.(); canvasDepthTexture?.destroy?.();
        canvasDepthTexture = null; configured = null;
        return Object.freeze({ generation, suspended: true, cssWidth, cssHeight, pixelWidth: 0, pixelHeight: 0 });
      }
      finitePositive(cssWidth, "canvas width"); finitePositive(cssHeight, "canvas height"); finitePositive(dpr, "device pixel ratio");
      const pixelWidth = Math.round(cssWidth * dpr), pixelHeight = Math.round(cssHeight * dpr);
      if (pixelWidth <= 0 || pixelHeight <= 0 || pixelWidth > 16384 || pixelHeight > 16384) {
        throw new RalWebGpuBrowserHostError("capacity", "canvas drawing-buffer extent is unsupported");
      }
      canvasContext ??= canvas.getContext("webgpu");
      if (!canvasContext) throw new RalWebGpuBrowserHostError("canvas-unavailable", "WebGPU canvas context is unavailable");
      canvas.width = pixelWidth; canvas.height = pixelHeight;
      if (canvas.style) { canvas.style.width = `${cssWidth}px`; canvas.style.height = `${cssHeight}px`; }
      /* Display encoding is hardware sRGB like the native drawables: the
       * canvas keeps its unorm storage (readback stays byte-exact) while every
       * render pass targets an -srgb view, so the tonemapped scene and the
       * UI both write linear light and the view encodes once. */
      const viewFormat = /^(bgra8unorm|rgba8unorm)$/.test(format) ? `${format}-srgb` : format;
      canvasContext.configure({ device: getDevice(), format, alphaMode, colorSpace,
        viewFormats: viewFormat === format ? [] : [viewFormat],
        usage: (globalThis.GPUTextureUsage?.RENDER_ATTACHMENT ?? 16)
          | (globalThis.GPUTextureUsage?.COPY_SRC ?? 1) });
      canvasDepthTexture?.destroy?.();
      lensOracle?.reset();
      canvasDepthTexture = getDevice().createTexture({
        label: "Wired WebGPU canvas depth",
        size: { width: pixelWidth, height: pixelHeight, depthOrArrayLayers: 1 },
        format: "depth32float",
        usage: (globalThis.GPUTextureUsage?.RENDER_ATTACHMENT ?? 16)
          | (globalThis.GPUTextureUsage?.TEXTURE_BINDING ?? 4)
      });
      configured = Object.freeze({ generation, suspended: false, cssWidth, cssHeight, dpr,
        pixelWidth, pixelHeight, format, viewFormat, alphaMode, colorSpace });
      return configured;
    },
    acquireCanvasTexture(expectedGeneration) {
      assertReady(expectedGeneration);
      if (!configured || !canvasContext) throw new RalWebGpuBrowserHostError("not-configured", "WebGPU canvas is not configured");
      const texture = canvasContext.getCurrentTexture();
      const textureHandle = put("canvas-texture", texture, { destroyable: false });
      const view = configured.viewFormat !== configured.format
        ? texture.createView({ format: configured.viewFormat }) : texture.createView();
      const viewHandle = put("texture-view", view, { destroyable: false, metadata: { textureHandle } });
      canvasFrames.set(textureHandle, viewHandle);
      return Object.freeze({ generation, textureHandle, viewHandle, ...configured });
    },
    unconfigureCanvas(expectedGeneration) {
      assertReady(expectedGeneration); canvasContext?.unconfigure?.();
      lensOracle?.reset();
      canvasDepthTexture?.destroy?.(); canvasDepthTexture = null;
      configured = null; return true;
    },
    presentCanvas(expectedGeneration, textureHandle) {
      assertReady(expectedGeneration);
      const viewHandle = canvasFrames.get(textureHandle);
      if (!viewHandle) throw new RalWebGpuBrowserHostError("unknown-handle", "unknown canvas frame");
      const candidates = pendingCanvasCapture && canvasCaptureCandidates.filter((candidate) =>
        candidate.textureHandle === textureHandle);
      if (candidates?.length) {
        const request = pendingCanvasCapture;
        pendingCanvasCapture = null;
        const selected = candidates.at(-1);
        for (let index = canvasCaptureCandidates.length - 1; index >= 0; --index) {
          if (canvasCaptureCandidates[index].textureHandle === textureHandle)
            canvasCaptureCandidates.splice(index, 1);
        }
        Promise.resolve(selected.readback.mapAsync(globalThis.GPUMapMode?.READ ?? 1,
          0, selected.bytesPerRow * selected.height)).then(() => {
          const mapped = new Uint8Array(selected.readback.getMappedRange(0,
            selected.bytesPerRow * selected.height));
          const rgba = new Uint8Array(selected.width * selected.height * 4);
          for (let y = 0; y < selected.height; ++y) {
            const source = mapped.subarray(y * selected.bytesPerRow,
              y * selected.bytesPerRow + selected.width * 4);
            rgba.set(source, y * selected.width * 4);
          }
          if (selected.sourceFormat.startsWith("bgra")) {
            for (let offset = 0; offset < rgba.length; offset += 4) {
              const red = rgba[offset]; rgba[offset] = rgba[offset + 2]; rgba[offset + 2] = red;
            }
          }
          selected.readback.unmap(); selected.readback.destroy?.();
          Promise.resolve(getQueue().onSubmittedWorkDone()).then(() => {
            for (const candidate of candidates.slice(0, -1)) candidate.readback.destroy?.();
          });
          request.resolve(Object.freeze({ generation, width: selected.width,
            height: selected.height, format: "rgba8unorm", rgba,
            capturePasses: candidates.length }));
        }, (error) => {
          for (const candidate of candidates) candidate.readback.destroy?.();
          request.reject(new RalWebGpuBrowserHostError("capture-failed",
            String(error?.message ?? error ?? "WebGPU canvas capture failed")));
        });
      }
      release(viewHandle); release(textureHandle); canvasFrames.delete(textureHandle); return true;
    },
    captureNextCanvas(expectedGeneration) {
      assertReady(expectedGeneration);
      if (!configured) throw new RalWebGpuBrowserHostError("not-configured", "WebGPU canvas is not configured");
      if (pendingCanvasCapture) throw new RalWebGpuBrowserHostError("capture-pending", "WebGPU canvas capture is already pending");
      return new Promise((resolve, reject) => { pendingCanvasCapture = { resolve, reject }; });
    },
    shadowTiming(sample) {
      sampleDepth = sample && limits.timestampQueries;
      const ns = depthNs;
      depthNs = 0;
      return ns;
    },
    pointDepth(expectedGeneration, materials, entities, world, vertices, indices, faces, edge, posed, elements) {
      assertReady(expectedGeneration);
      const a = get(materials, "buffer"), b = get(entities, "buffer");
      if (!pointAtlas?.matches(world, a, b)) {
        pointAtlas?.destroy();
        pointAtlas = createPointAtlas(getDevice(), world, a, b, vertices, indices);
      }
      const atlas = pointAtlas;
      atlas.update(faces,edge,posed,elements, sampleDepth ? ns => {
        if (pointAtlas === atlas) depthNs = ns;
      } : null);
      sampleDepth = false;
    },
    beginLensVisibility(expectedGeneration, frameGeneration, params, sources) {
      assertReady(expectedGeneration);
      if (!configured || configured.suspended || !canvasDepthTexture)
        throw new RalWebGpuBrowserHostError("not-configured", "lens scene depth unavailable");
      if (!lensOracle) lensOracle = createRalWebGpuLensOracle(getDevice());
      const query = lensOracle.begin(canvasDepthTexture, frameGeneration, params, sources);
      return query ? put("lens-query", query, { destroyable: false }) : 0;
    },
    pollLensVisibility(expectedGeneration, handle) {
      assertReady(expectedGeneration);
      const query = get(handle, "lens-query");
      return Object.freeze({ ...query, values: query.values?.slice() ?? null });
    },
    resetLensVisibility(expectedGeneration) {
      assertReady(expectedGeneration); lensOracle?.reset();
    },
    createCommandEncoder(expectedGeneration, descriptor = {}) {
      assertReady(expectedGeneration);
      const device = getDevice();
      const validationScope = typeof device.pushErrorScope === "function"
        && typeof device.popErrorScope === "function";
      if (validationScope) device.pushErrorScope("validation");
      return put("encoder", device.createCommandEncoder(descriptor),
        { metadata: { validationScope } });
    },
    beginRenderPass(expectedGeneration, encoderHandle, viewHandle, descriptor = {}) {
      assertReady(expectedGeneration);
      const encoder = get(encoderHandle, "encoder");
      const target = entries.get(viewHandle);
      const canvasTextureHandle = target?.kind === "texture-view"
        ? target.metadata?.textureHandle : canvasFrames.has(viewHandle) ? viewHandle : undefined;
      let resolvedView;
      const mip = descriptor.targetMipLevel ?? 0, layer = descriptor.targetArrayLayer ?? 0;
      if (!Number.isInteger(mip) || !Number.isInteger(layer) || mip < 0 || layer < 0)
        throw new RalWebGpuBrowserHostError("invalid-argument", "invalid render subresource");
      // Owned render textures use their resource identity, just like sampled
      // textures. Keep the view cached on that resource; no extra handle or
      // hidden allocation per frame, and no canvas substitution on failure.
      if (target?.kind === "texture") {
        const texture = get(viewHandle, "texture");
        const metadata = target.metadata;
        if (!(metadata.usage & (globalThis.GPUTextureUsage?.RENDER_ATTACHMENT ?? 16))
            || metadata.dimension !== "2d")
          throw new RalWebGpuBrowserHostError("invalid-argument", "texture is not a 2D render attachment");
        if (mip >= (metadata.mipLevelCount ?? 1) || layer >= (metadata.size.depthOrArrayLayers ?? 1))
          throw new RalWebGpuBrowserHostError("invalid-argument", "render subresource out of bounds");
        // The existing scene-depth authority is canvas-scoped. A postprocess
        // target can omit depth; a scene target must match its exact extent.
        if ((descriptor.depthEnabled ?? true) && (!configured
            || Math.max(1, Math.floor(metadata.size.width / 2 ** mip)) !== configured.pixelWidth
            || Math.max(1, Math.floor(metadata.size.height / 2 ** mip)) !== configured.pixelHeight))
          throw new RalWebGpuBrowserHostError("invalid-argument", "render target and scene depth extents differ");
        metadata.renderViews ??= new Map();
        const key = mip * (metadata.size.depthOrArrayLayers ?? 1) + layer;
        if (!metadata.renderViews.has(key)) metadata.renderViews.set(key, texture.createView({
          dimension: "2d", baseMipLevel: mip, mipLevelCount: 1,
          baseArrayLayer: layer, arrayLayerCount: 1 }));
        resolvedView = metadata.renderViews.get(key);
      } else {
        if (mip || layer)
          throw new RalWebGpuBrowserHostError("invalid-argument", "canvas view has no selectable subresource");
        resolvedView = canvasFrames.has(viewHandle)
          ? get(canvasFrames.get(viewHandle), "texture-view") : get(viewHandle, "texture-view");
      }
      const colorAttachment = { view: resolvedView,
        loadOp: descriptor.colorLoadOp ?? "clear", storeOp: "store",
        clearValue: descriptor.clearValue ?? { r: 0, g: 0, b: 0, a: 1 }, ...(descriptor.colorAttachment ?? {}) };
      const passDescriptor = { colorAttachments: [colorAttachment], ...(descriptor.pass ?? {}) };
      if (descriptor.depthEnabled ?? true) {
        if (!canvasDepthTexture) throw new RalWebGpuBrowserHostError("not-configured", "WebGPU canvas depth target is unavailable");
        passDescriptor.depthStencilAttachment = {
          view: canvasDepthTexture.createView(),
          depthLoadOp: descriptor.depthLoadOp ?? "clear",
          depthStoreOp: descriptor.depthStore === false ? "discard" : "store",
          depthClearValue: descriptor.clearDepth ?? 1
        };
      }
      if (frameProbe && limits.timestampQueries)
        frameProbe.pass(getDevice(), encoder, passDescriptor);
      const passHandle = put("render-pass",
        encoder.beginRenderPass(passDescriptor),
        { destroyable: false, metadata: { pipeline: null, groups: [],
          vertex: null, vertexSlot: 0, vertexOffset: 0, index: null, indexFormat: "", indexOffset: 0 } });
      if (canvasTextureHandle) encoderCanvasFrames.set(encoderHandle, canvasTextureHandle);
      passEncoders.set(passHandle, encoderHandle);
      if (!encoderDrawCounts.has(encoderHandle)) encoderDrawCounts.set(encoderHandle, 0);
      return passHandle;
    },
    beginComputePass(expectedGeneration, encoderHandle, descriptor = {}) {
      assertReady(expectedGeneration);
      const encoder = get(encoderHandle, "encoder");
      let timing = null, passDescriptor = {};
      if (descriptor.timestampWrites === true) {
        if (!limits.timestampQueries) {
          throw new RalWebGpuBrowserHostError("unsupported-feature",
            "timestamp-query was requested but is unavailable");
        }
        const usage = globalThis.GPUBufferUsage ?? {
          MAP_READ: 1, COPY_SRC: 4, COPY_DST: 8, QUERY_RESOLVE: 512
        };
        let querySet = null, resolve = null, readback = null;
        try {
          querySet = getDevice().createQuerySet({ type: "timestamp", count: 2 });
          resolve = getDevice().createBuffer({ size: 16,
            usage: usage.QUERY_RESOLVE | usage.COPY_SRC });
          readback = getDevice().createBuffer({ size: 16,
            usage: usage.COPY_DST | usage.MAP_READ });
          timing = { querySet, resolve, readback };
          passDescriptor = { timestampWrites: { querySet,
            beginningOfPassWriteIndex: 0, endOfPassWriteIndex: 1 } };
          entries.get(encoderHandle).metadata.timing = timing;
        } catch (error) {
          querySet?.destroy?.(); resolve?.destroy?.(); readback?.destroy?.();
          throw error;
        }
      }
      if (frameProbe && limits.timestampQueries && !timing)
        frameProbe.pass(getDevice(), encoder, passDescriptor);
      return put("compute-pass", encoder.beginComputePass(passDescriptor),
        { destroyable: false });
    },
    recordIndexedDraw(expectedGeneration, passHandle, draw) {
      assertReady(expectedGeneration);
      const pass = get(passHandle, "render-pass");
      const pipeline = get(draw.pipelineHandle, "pipeline");
      const vertex = get(draw.vertexBufferHandle, "buffer");
      const index = get(draw.indexBufferHandle, "buffer");
	  const texture = draw.textureHandle ? get(draw.textureHandle, "texture") : null;
      const secondary = draw.secondaryTextureHandle ? get(draw.secondaryTextureHandle, "texture") : null;
	  const sampler = draw.samplerHandle ? get(draw.samplerHandle, "sampler") : null;
      finitePositive(draw.indexCount, "index count");
      // Still resolve every handle above so a released resource fails even on a cache hit.
      const state = entries.get(passHandle).metadata;
      if (state.pipeline !== pipeline) {
        pass.setPipeline(pipeline);
        state.pipeline = pipeline;
        state.groups.length = 0;
      }
      const slot = draw.vertexSlot ?? 0, vertexOffset = draw.vertexOffset ?? 0;
      if (state.vertex !== vertex || state.vertexSlot !== slot || state.vertexOffset !== vertexOffset) {
        pass.setVertexBuffer(slot, vertex, vertexOffset);
        state.vertex = vertex; state.vertexSlot = slot; state.vertexOffset = vertexOffset;
      }
      const format = draw.indexFormat ?? "uint32", indexOffset = draw.indexOffset ?? 0;
      if (state.index !== index || state.indexFormat !== format || state.indexOffset !== indexOffset) {
        pass.setIndexBuffer(index, format, indexOffset);
        state.index = index; state.indexFormat = format; state.indexOffset = indexOffset;
      }
	  if (draw.textureBindGroupSlot && texture && sampler) {
		const materialGroup = draw.textureBindGroupSlot - 1;
		const secondaryHandle = secondary ? draw.secondaryTextureHandle : 0;
		const layerHandle = draw.layerTextureHandle || 0;
		const key = `${draw.pipelineHandle}/${materialGroup}/${draw.textureHandle}/${secondaryHandle}/${layerHandle}/${draw.samplerHandle}`;
		let group = materialGroups.get(key)?.group;
		if (!group) {
		  /* The implicit material group is texture @0 + sampler @1; a draw that
		   * carries a secondary texture (world lightmap) declares it at @2. */
		  const entries = [
		    { binding: 0, resource: texture.createView() }, { binding: 1, resource: sampler }
		  ];
		  if (secondary) entries.push({ binding: 2, resource: secondary.createView() });
		  if (layerHandle) entries.push({ binding: 3, resource: get(layerHandle, "texture").createView() });
		  group = getDevice().createBindGroup({ layout: pipeline.getBindGroupLayout(materialGroup), entries });
		  const handles = [draw.pipelineHandle, draw.textureHandle, secondaryHandle, layerHandle, draw.samplerHandle].filter(Boolean);
		  materialGroups.set(key, { group, handles });
		  for (const handle of handles) {
		    let keys = materialGroupKeys.get(handle);
		    if (!keys) materialGroupKeys.set(handle, keys = new Set());
		    keys.add(key);
		  }
		}
		bindGroup(pass, state, materialGroup, group);
	  }
      for (const binding of draw.bindGroups ?? [])
        bindGroup(pass, state, binding.index, get(binding.handle, "bind-group"), binding.offsets);
      pass.drawIndexed(draw.indexCount, draw.instanceCount ?? 1, draw.firstIndex ?? 0,
        draw.baseVertex ?? 0, draw.firstInstance ?? 0);
      const encoderHandle = passEncoders.get(passHandle);
      if (encoderHandle) encoderDrawCounts.set(encoderHandle,
        (encoderDrawCounts.get(encoderHandle) ?? 0) + 1);
      return true;
    },
    recordComputeDispatch(expectedGeneration, passHandle, dispatch) {
      assertReady(expectedGeneration);
      const pass = get(passHandle, "compute-pass");
      pass.setPipeline(get(dispatch.pipelineHandle, "pipeline"));
      for (const binding of dispatch.bindGroups ?? []) {
        pass.setBindGroup(binding.index, get(binding.handle, "bind-group"), binding.offsets ?? []);
      }
      finitePositive(dispatch.groupCountX, "compute group count x");
      finitePositive(dispatch.groupCountY, "compute group count y");
      finitePositive(dispatch.groupCountZ, "compute group count z");
      pass.dispatchWorkgroups(dispatch.groupCountX, dispatch.groupCountY, dispatch.groupCountZ);
      return true;
    },
    endRenderPass(expectedGeneration, passHandle) {
      assertReady(expectedGeneration); get(passHandle, "render-pass").end();
      passEncoders.delete(passHandle); return release(passHandle);
    },
    endComputePass(expectedGeneration, passHandle) {
      assertReady(expectedGeneration); get(passHandle, "compute-pass").end(); return release(passHandle);
    },
    finishEncoder(expectedGeneration, encoderHandle, descriptor = {}) {
      assertReady(expectedGeneration);
      const encoder = get(encoderHandle, "encoder");
      const encoderMetadata = entries.get(encoderHandle)?.metadata;
      const validationScope = encoderMetadata?.validationScope === true;
      const timing = encoderMetadata?.timing ?? null;
      let canvasCapture = null;
      const textureHandle = encoderCanvasFrames.get(encoderHandle);
      if (pendingCanvasCapture && textureHandle && configured
          && (encoderDrawCounts.get(encoderHandle) ?? 0) > 0) {
        const width = configured.pixelWidth, height = configured.pixelHeight;
        const bytesPerRow = Math.ceil(width * 4 / 256) * 256;
        const readback = getDevice().createBuffer({ size: bytesPerRow * height,
          usage: (globalThis.GPUBufferUsage?.MAP_READ ?? 1)
            | (globalThis.GPUBufferUsage?.COPY_DST ?? 8) });
        encoder.copyTextureToBuffer({ texture: get(textureHandle, "canvas-texture") },
          { buffer: readback, bytesPerRow, rowsPerImage: height },
          { width, height, depthOrArrayLayers: 1 });
        canvasCapture = { textureHandle, readback, bytesPerRow, width, height,
          sourceFormat: configured.format };
      }
      if (timing) {
        encoder.resolveQuerySet(timing.querySet, 0, 2, timing.resolve, 0);
        encoder.copyBufferToBuffer(timing.resolve, 0, timing.readback, 0, 16);
      }
      const measured = frameProbe?.finish(encoder, !!textureHandle);
      const commandBuffer = encoder.finish(descriptor);
      encoderCanvasFrames.delete(encoderHandle); encoderDrawCounts.delete(encoderHandle);
      release(encoderHandle);
      return put("command-buffer", commandBuffer, { destroyable: false,
        metadata: { canvasCapture, validationScope, timing, measured, textureHandle } });
    },
    submit(expectedGeneration, commandBufferHandle) {
      assertReady(expectedGeneration);
      const queue = getQueue(), commandBuffer = get(commandBufferHandle, "command-buffer");
      const commandMetadata = entries.get(commandBufferHandle)?.metadata;
      const canvasCapture = commandMetadata?.canvasCapture;
      const timing = commandMetadata?.timing ?? null;
      const canvas = !!commandMetadata?.textureHandle;
      const overlap = canvas && framesInFlight === 2 && commandMetadata.validationScope
        && !canvasCapture && !timing;
      if (canvas && canvasFences.size >= framesInFlight)
        throw new RalWebGpuBrowserHostError("frame-limit", "WebGPU canvas queue is full");
      queue.submit([commandBuffer]); release(commandBufferHandle);
      commandMetadata?.measured?.();
      if (canvasCapture) canvasCaptureCandidates.push(canvasCapture);
      const submission = { status: "pending", error: "",
        timingState: timing ? "pending" : "unavailable",
        gpuDurationNanoseconds: 0 };
      const destroyTiming = () => {
        timing?.querySet?.destroy?.(); timing?.resolve?.destroy?.();
        timing?.readback?.destroy?.();
      };
      const validation = commandMetadata?.validationScope
        ? Promise.resolve(getDevice().popErrorScope()) : Promise.resolve(null);
      const done = Promise.resolve(queue.onSubmittedWorkDone());
      let recyclable = done, fence = null;
      if (canvas) {
        // WebGPU takes ownership at submit. All writes and draws use this
        // queue, so a validated command can be recycled behind its predecessor.
        // Keep the actual fence independent of the short-lived RAL ticket.
        const previous = canvasFences.values().next().value;
        fence = done.catch(error => {
          if (!canvasFences.has(fence) || status !== "ready") return;
          status = "failed";
          reason = uncapturedError = String(error?.message ?? error);
        }).finally(() => canvasFences.delete(fence));
        canvasFences.add(fence);
        frameProbe?.canvasDepth?.(canvasFences.size);
        if (overlap && !paceCanvas(performance.now(), !!previous)) recyclable = previous;
      }
      lastSubmission = Promise.all([validation, recyclable]).then(async ([error]) => {
        if (error) throw error;
        if (timing) {
          await timing.readback.mapAsync(globalThis.GPUMapMode?.READ ?? 1, 0, 16);
          const values = new BigUint64Array(timing.readback.getMappedRange(0, 16));
          const begin = values[0], end = values[1];
          timing.readback.unmap();
          if (end < begin || end - begin > BigInt(Number.MAX_SAFE_INTEGER)) {
            throw new RalWebGpuBrowserHostError("invalid-timestamp",
              "WebGPU timestamp query returned an invalid interval");
          }
          submission.gpuDurationNanoseconds = Number(end - begin);
          // Browser timestamp quantization can collapse a short interval.
          // Keep GPU completion independent of an unavailable timing sample.
          submission.timingState = end === begin ? "unavailable" : "valid";
        }
        submission.status = "ready"; destroyTiming();
      }).catch((error) => {
        submission.status = "failed"; submission.timingState = timing ? "failed" : "unavailable";
        submission.gpuDurationNanoseconds = 0;
        submission.error = String(error?.message ?? error ?? uncapturedError); destroyTiming();
      });
      return put("submission", submission, { destroyable: false, metadata: { fence } });
    },
    pollSubmission(expectedGeneration, submissionHandle, { forRecycle = false } = {}) {
      assertReady(expectedGeneration);
      const result = get(submissionHandle, "submission");
      // External completion observers still require the actual GPU fence.
      if (!forRecycle && result.status === "ready"
          && canvasFences.has(entries.get(submissionHandle).metadata.fence))
        return Object.freeze({ ...result, status: "pending" });
      return Object.freeze({ ...result });
    },
    release(expectedGeneration, handle) { assertReady(expectedGeneration); return release(handle); },
    destroy(expectedGeneration) {
      if (expectedGeneration !== generation || generation === 0) get(0, null, expectedGeneration);
      pendingCanvasCapture?.reject(new RalWebGpuBrowserHostError("destroyed", "WebGPU host was destroyed during capture"));
      pendingCanvasCapture = null;
      lastSubmission = null;
      canvasFences.clear();
      paceCanvas(0, false);
      canvasContext?.unconfigure?.(); canvasDepthTexture?.destroy?.();
      canvasDepthTexture = null; configured = null;
      canvasFrames.clear();
      lensOracle?.destroy(); lensOracle = null;
      pointAtlas?.destroy(); pointAtlas = null;
      encoderCanvasFrames.clear();
      passEncoders.clear(); encoderDrawCounts.clear();
      for (const candidate of canvasCaptureCandidates) candidate.readback.destroy?.();
      canvasCaptureCandidates.length = 0;
      // Map preserves creation order without retaining retired frame handles.
      for (const handle of [...entries.keys()].reverse()) release(handle);
      adapterHandle = deviceHandle = queueHandle = 0;
      entries.clear(); materialGroups.clear(); materialGroupKeys.clear(); limits = Object.freeze({}); uncapturedError = "";
      status = "destroyed"; reason = ""; generation = 0;
      return true;
    }
  });
}

// One scratch attachment per active resolution. The two lighting tables each reserve their last
// 57 tiles for GPU copies, so neither a host readback nor a new binding is needed.
function createPointAtlas(device, world, materials, entities, vertices, indices) {
  // Matches wired_shadow_offset in render_shadow_depth.h, in bytes.
  const revisions = new Uint32Array(57);
  const pointBytes = 128 * 128 * 4, cascadeEdge = 512;
  function depthOffset(i) {
    if (i < 24) return i * pointBytes;
    if (i < 48) return (24 + (i - 24) * 2) * pointBytes;
    return 72 * pointBytes + (i - 48) * cascadeEdge * cascadeEdge * 4;
  }
  const atlasBytes = depthOffset(revisions.length);
  if (materials.size < atlasBytes || entities.size < atlasBytes) throw new RangeError("point atlas");
  const module = device.createShaderModule({code: `
    @vertex fn vs(@location(0) v: vec4f, @location(1) a: vec4f, @location(2) b: vec4f,
                   @location(3) c: vec4f, @location(4) d: vec4f) -> @builtin(position) vec4f {
      return mat4x4f(a,b,c,d) * v;
    }`});
  const pipeline = device.createRenderPipeline({
    layout: "auto",
    vertex: {module, entryPoint: "vs", buffers: [
      {arrayStride: 16, attributes: [{shaderLocation: 0, format: "float32x4", offset: 0}]},
      {arrayStride: 100, stepMode: "instance", attributes: [0,1,2,3].map(i =>
        ({shaderLocation: i+1, format: "float32x4", offset: i*16}))}
    ]},
    depthStencil: {format: "depth32float", depthWriteEnabled: true, depthCompare: "less"}
  });
  const textureUsage = globalThis.GPUTextureUsage ?? {RENDER_ATTACHMENT: 16, COPY_SRC: 1};
  const bufferUsage = globalThis.GPUBufferUsage ?? {COPY_DST: 8, INDEX: 16, VERTEX: 32};
  const scratch = new Map();
  let modelVertices, modelIndices, timer;
  const upload = (size, usage) => device.createBuffer({size, usage: usage | bufferUsage.COPY_DST});
  const position = upload(vertices.byteLength, bufferUsage.VERTEX);
  const index = upload(indices.byteLength, bufferUsage.INDEX);
  const transforms = upload(100 * revisions.length, bufferUsage.VERTEX);
  device.queue.writeBuffer(position, 0, vertices);
  device.queue.writeBuffer(index, 0, indices);
  const indexCount = indices.byteLength / 4;
  return {
    uses: buffer => buffer === materials || buffer === entities,
    matches: (id, a, b) => id === world && a === materials && b === entities,
    destroy() {
      for (const resource of [position,index,transforms,modelVertices,modelIndices]) resource?.destroy();
      for (const {texture} of scratch.values()) texture.destroy();
      timer?.querySet.destroy();
      timer?.resolve.destroy();
      timer?.read.destroy();
    },
    update(faces,pointEdge,posed,elements,report) {
      if (pointEdge > 128) throw new RangeError("point depth tile overflow");
      let first = -1, last = -1;
      if (report && !timer?.pending) {
        for (let i = 0; i < revisions.length; i++) {
          const rev = faces.getUint32(i*100+96,true);
          if (!rev || rev === revisions[i]) continue;
          if (first === -1) first = i;
          last = i;
        }
        if (first !== -1) timer ??= {
          querySet: device.createQuerySet({type:"timestamp",count:2}),
          resolve: device.createBuffer({size:16,usage:bufferUsage.QUERY_RESOLVE | bufferUsage.COPY_SRC}),
          read: device.createBuffer({size:16,usage:bufferUsage.COPY_DST | bufferUsage.MAP_READ})
        };
      }
      if (elements.byteLength) {
        const stream = (old,data,usage) => {
          if (!old || old.size < data.byteLength) {
            old?.destroy();
            old = upload(data.byteLength,usage);
          }
          device.queue.writeBuffer(old,0,data);
          return old;
        };
        modelVertices = stream(modelVertices,posed,bufferUsage.VERTEX);
        modelIndices = stream(modelIndices,elements,bufferUsage.INDEX);
      }
      let encoder;
      for (let i = 0; i < faces.byteLength / 100; ++i) {
        const offset = i * 100;
        const revision = faces.getUint32(offset+96,true);
        if (!revision || revision === revisions[i]) continue;
        const model = (i>=24 && i<48) || i>=51;
        const edge = i<48 ? pointEdge : cascadeEdge;
        // Posed point faces reserve range 3 for the lower, transmitting row.
        const shell = i>=24 && i<48 && faces.getUint32(offset+92,true)!==0;
        const rows = shell ? edge*2 : edge;
        if (rows*edge*4 > depthOffset(i+1) - depthOffset(i)) throw new RangeError("point depth tile overflow");
        const key = shell ? -edge : edge;
        if (!scratch.has(key)) {
          const texture = device.createTexture({size:[edge,rows],format:"depth32float",
            usage:textureUsage.RENDER_ATTACHMENT | textureUsage.COPY_SRC});
          scratch.set(key,{texture,view:texture.createView()});
        }
        const {texture,view} = scratch.get(key);
        if (!encoder) {
          encoder = device.createCommandEncoder();
          device.queue.writeBuffer(transforms, 0, faces);
        }
        const timestampWrites = i === first || i === last ? {
          querySet: timer.querySet,
          beginningOfPassWriteIndex: i === first ? 0 : undefined,
          endOfPassWriteIndex: i === last ? 1 : undefined
        } : undefined;
        const pass = encoder.beginRenderPass({timestampWrites, colorAttachments: [], depthStencilAttachment:
          {view, depthLoadOp: "clear", depthClearValue: 1, depthStoreOp: "store"}});
        pass.setPipeline(pipeline);
        pass.setVertexBuffer(0, model ? modelVertices : position);
        pass.setVertexBuffer(1, transforms);
        pass.setIndexBuffer(model ? modelIndices : index, "uint32");
        for (let p = offset + 64; p < offset + 96; p += 8) {
          const first = faces.getUint32(p, true), end = faces.getUint32(p + 4, true);
          if (end < first || end > (model ? elements.byteLength/4 : indexCount)) throw new RangeError("point depth range");
          if (end <= first) continue;
          if (shell) pass.setViewport(0,p === offset+88 ? edge : 0,edge,edge,0,1);
          pass.drawIndexed(end-first, 1, first, 0, i);
        }
        pass.end();
        for (const buffer of [materials, entities]) {
          encoder.copyTextureToBuffer({texture, aspect: "depth-only"},
            {buffer, offset: buffer.size - atlasBytes + depthOffset(i), bytesPerRow: edge*4}, [edge, rows]);
        }
      }
      if (!encoder) return;
      if (first !== -1) {
        encoder.resolveQuerySet(timer.querySet,0,2,timer.resolve,0);
        encoder.copyBufferToBuffer(timer.resolve,0,timer.read,0,16);
      }
      device.queue.submit([encoder.finish()]);
      if (first !== -1) {
        timer.pending = true;
        timer.read.mapAsync(GPUMapMode.READ).then(() => {
          const [a,b] = new BigUint64Array(timer.read.getMappedRange());
          report(b > a ? Number(b-a) : -1);
          timer.read.unmap();
        }).catch(() => report(-1)).finally(() => { timer.pending = false; });
      }
      for (let i = 0; i < faces.byteLength / 100; ++i) revisions[i] = faces.getUint32(i*100 + 96, true);
    }
  };
}
