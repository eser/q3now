// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

import factory from "../build/wired_web_client.mjs";
import { createWiredWebClient } from "../src/engine/web/wired_web_client_module.mjs";
import { createWiredWebContentModule } from "../src/engine/web/wired_web_content.mjs";

// Profile the actual canvas command buffer, excluding presentation and readback.
// Reserve distinct indices per pass. WebGPU cannot overwrite a written query.
class FrameProbe {
  frames = 0;
  samples = [];
  submitted = [];
  tickToSubmit = [];
  clientToSubmit = [];
  clientStart = 0;
  depths = [];
  callbackCounts = [];
  completion = [];
  ticks = 0;
  tickStart = 0;

  pending = new Map();
  free = [];
  error = null;
  wake = null;

  canvasDepth(depth) { this.depths[this.frames - 1] = depth; }
  beginClientFrame() { this.clientStart = performance.now(); }

  schedule = callback => {
    const run = timestamp => {
      this.tickStart = performance.now();
      this.ticks++;
      callback(timestamp);
      this.wake?.();
    };
    if (!options.throughput) return requestAnimationFrame(run);
    const token = new AbortController();
    scheduler.postTask(() => run(performance.now()), { signal: token.signal })
      .catch(error => {
        if (!token.signal.aborted) { this.error = error; this.wake?.(); }
      });
    return token;
  };

  pass(device, encoder, descriptor) {
    let slot = this.pending.get(encoder);
    if (!slot) {
      slot = this.free.pop() ?? {
        querySet: device.createQuerySet({ type: "timestamp", count: 128 }),
        resolve: device.createBuffer({ size: 1024, usage: GPUBufferUsage.QUERY_RESOLVE | GPUBufferUsage.COPY_SRC }),
        readback: device.createBuffer({ size: 1024, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ })
      };
      slot.count = 0;
      this.pending.set(encoder, slot);
    }
    if (slot.count >= 128) throw Error("Too many passes for timestamp pool");
    descriptor.timestampWrites = { querySet: slot.querySet,
      beginningOfPassWriteIndex: slot.count++, endOfPassWriteIndex: slot.count++ };
  }

  finish(encoder, canvas) {
    const slot = this.pending.get(encoder);
    this.pending.delete(encoder);
    if (!canvas) {
      if (slot) this.free.push(slot);
      return;
    }
    if (!slot) throw Error("WebGPU timestamp-query unavailable");
    const size = slot.count * 8;
    encoder.resolveQuerySet(slot.querySet, 0, slot.count, slot.resolve, 0);
    encoder.copyBufferToBuffer(slot.resolve, 0, slot.readback, 0, size);
    return () => {
      const frame = this.frames++;
      this.submitted[frame] = performance.now();
      this.clientToSubmit[frame] = this.submitted[frame] - this.clientStart;
      this.wake?.();
      this.callbackCounts[frame] = this.ticks;
      this.tickToSubmit[frame] = this.submitted[frame] - this.tickStart;
      slot.readback.mapAsync(GPUMapMode.READ, 0, size).then(() => {
        this.completion[frame] = performance.now() - this.submitted[frame];
        const times = new BigUint64Array(slot.readback.getMappedRange(0, size));
        const ns = Number(times[times.length - 1] - times[0]);
        slot.readback.unmap();
        this.free.push(slot);
        this.samples[frame] = ns > 0 && Number.isSafeInteger(ns) ? ns : null;
      }).catch(error => { this.error = error; });
    };
  }
}

const probe = new FrameProbe();
const options = await (await fetch("/options")).json();
const post = (path, body) => fetch(path, { method: "POST", body });
let client;
try {
  client = await createWiredWebClient({
    moduleFactory: moduleOptions => createWiredWebContentModule({
      moduleFactory: factory, moduleOptions, manifestUrl: new URL("../build/browser-content/manifest.json", import.meta.url)
    }),
    gpu: navigator.gpu, eventTarget: null, frameProbe: probe, framesInFlight: options.framesInFlight,
    canvas: options.throughput ? new OffscreenCanvas(1280, 720) : document.querySelector("canvas"),
    requestAnimationFrame: probe.schedule,
    cancelAnimationFrame: options.throughput ? token => token.abort() : undefined,
    statusElement: document.querySelector("pre"), launchArguments: options.args.join(" ")
  });
  const m = client.aggregate.module;
  const cmd = text => {
    const data = new TextEncoder().encode(text + "\n\0");
    if (data.length > m._WiredWeb_CommandBufferSize()) throw Error("Oversized command");
    new Uint8Array(m.wasmMemory?.buffer ?? m.HEAPU8.buffer, m._WiredWeb_CommandBuffer(), data.length).set(data);
    m._WiredWeb_ExecuteCommandBuffer();
  };
  const wait = async n => {
    const end = probe.frames + n;
    while (probe.frames < end) {
      if (probe.error || client.state() === "failed")
        throw probe.error ?? Error(client.aggregate.lastDispatchError() || client.failure());
      if (options.throughput) {
        await new Promise(resolve => { probe.wake = resolve; });
        probe.wake = null;
      } else await new Promise(requestAnimationFrame);
    }
  };
  await wait(180);
  // Bit 1 is specific to arena17. The host verifies arena1 and its exact pose.
  const required = options.arena1 ? 13 : 15;
  if ((m._WiredWeb_ArenaReceiptProbe() & required) !== required) throw Error("Arena not rendered");
  for (const [command, delay] of options.actions) {
    cmd(command);
    await wait(delay);
  }
  const frame = await client.aggregate.host.captureNextCanvas(1);
  const copy = document.createElement("canvas");
  copy.width = frame.width;
  copy.height = frame.height;
  copy.getContext("2d").putImageData(new ImageData(new Uint8ClampedArray(frame.rgba), frame.width, frame.height), 0, 0);
  await post("/image", await new Promise(resolve => copy.toBlob(resolve)));
  await wait(30);
  const start = probe.frames;
  let hidden = document.hidden;
  const trackVisibility = () => { hidden ||= document.hidden; };
  document.addEventListener("visibilitychange", trackVisibility);
  performance.mark("wired-start");
  if (options.motion) {
    for (let i = 0; i < options.frames; ++i) {
      cmd("set r_dlightShadowTestHeight " + (40 + 8 * Math.abs(i % 50 - 25)));
      await wait(1);
    }
  } else {
    await wait(options.frames);
  }
  performance.mark("wired-end");
  document.removeEventListener("visibilitychange", trackVisibility);
  if (options.windowed && hidden) throw Error("Benchmark tab was hidden during presentation sampling");
  const callbacks = probe.callbackCounts[start + options.frames - 1] - probe.callbackCounts[start - 1];
  cmd("-attack; wiredFxStats");
  await wait(8);
  const gpuNs = probe.samples.slice(start, start + options.frames);
  if (gpuNs.length !== options.frames || !gpuNs.every(n => n > 0) || gpuNs.includes(undefined))
    throw Error("Incomplete or quantized GPU timestamps");
  const fps = 1000 * (options.frames - 1) / (probe.submitted[start + options.frames - 1] - probe.submitted[start]);
  await post("/result", JSON.stringify({ gpuNs, fps, callbacks,
    depths: probe.depths.slice(start, start + options.frames),
    clientToSubmitMs: probe.clientToSubmit.slice(start, start + options.frames),
    intervalsMs: probe.submitted.slice(start + 1, start + options.frames).map((t, i) => t - probe.submitted[start + i]),
    tickToSubmitMs: probe.tickToSubmit.slice(start, start + options.frames),
    readbackMs: probe.completion.slice(start, start + options.frames), adapter: client.aggregate.host.receipt(1).adapterInfo }));
} catch (error) {
  await post("/result", JSON.stringify({ error: String(error), stack: error.stack }));
} finally {
  client?.destroy();
}
