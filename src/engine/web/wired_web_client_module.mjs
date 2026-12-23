// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

import { createRalWebGpuBrowserModule,
  RAL_WEBGPU_BROWSER_DEFAULT_MODE } from "../render/ral/backends/webgpu/ral_webgpu_browser_module.mjs";

export const WIRED_WEB_CLIENT_MODULE_SCHEMA_VERSION = 1;

const terminal = new Set(["unsupported", "failed", "lost"]);

export async function createWiredWebClient({ moduleFactory, gpu, canvas,
    statusElement, requestAnimationFrame = globalThis.requestAnimationFrame?.bind(globalThis),
    cancelAnimationFrame = globalThis.cancelAnimationFrame?.bind(globalThis),
    eventTarget = globalThis, generation = 1, canvasIdentity = 1,
    frameProbe, framesInFlight = 2, displayMode = RAL_WEBGPU_BROWSER_DEFAULT_MODE, launchArguments = "" } = {}) {
  if (typeof requestAnimationFrame !== "function" || typeof cancelAnimationFrame !== "function")
    throw new TypeError("browser animation-frame ownership is required");
  if (!statusElement || !("textContent" in statusElement))
    throw new TypeError("a visible capability status element is required");

  const aggregate = await createRalWebGpuBrowserModule({ moduleFactory, gpu, canvas,
    generation, canvasIdentity, displayMode, frameProbe, framesInFlight });
  const module = aggregate.module;
  const startClient = module?._WiredWeb_ClientStart;
  const frameClient = module?._WiredWeb_ClientFrame;
  const stopClient = module?._WiredWeb_ClientShutdown;
  const presentationChanged = module?._WiredWeb_ClientPresentationChanged;
  if (typeof startClient !== "function" || typeof frameClient !== "function"
      || typeof stopClient !== "function" || typeof presentationChanged !== "function") {
    aggregate.destroy();
    throw new TypeError("Emscripten full-client lifecycle exports are unavailable");
  }

  /* Extra launch arguments (e.g. "+set s_initsound 0" for a test page) go through the command buffer, which the client reads once
   * at start; the default is none. */
  const writeLaunchArguments = (text) => {
    const pointer = module._WiredWeb_CommandBuffer?.();
    const size = module._WiredWeb_CommandBufferSize?.() ?? 0;
    const memory = module.wasmMemory?.buffer ?? module.HEAPU8?.buffer;
    const bytes = new TextEncoder().encode(String(text));
    if (!pointer || !memory || bytes.length + 1 > size) return false;
    const view = new Uint8Array(memory, pointer, size);
    view.set(bytes); view[bytes.length] = 0;
    return true;
  };
  let state = "starting", started = false, destroyed = false, frameHandle = 0;
  let lastFailure = "", pendingResize = null;
  const listeners = [];
  const publish = (next, reason = "") => {
    state = next;
    statusElement.hidden = next === "running";
    statusElement.textContent = reason || (next === "running" ? "" : `Wired Web client: ${next}`);
    if (statusElement.dataset) statusElement.dataset.wiredStatus = next;
  };
  const listen = (type, handler) => {
    if (typeof eventTarget?.addEventListener !== "function") return;
    eventTarget.addEventListener(type, handler); listeners.push([type, handler]);
  };
  const browserKey = (event, down) => {
    const code = Number(event.keyCode ?? 0);
    if (typeof module._WiredWeb_InputBrowserKey === "function")
      module._WiredWeb_InputBrowserKey(code, down ? 1 : 0);
    else module._WiredWeb_InputKey?.(code, down ? 1 : 0);
  };
  listen("keydown", event => browserKey(event, true));
  listen("keyup", event => browserKey(event, false));
  listen("keypress", (event) => module._WiredWeb_InputChar?.(event.charCode ?? 0));
  const pointer = (event, down) => {
    const bounds = canvas?.getBoundingClientRect?.();
    if (!bounds || bounds.width <= 0 || bounds.height <= 0) return;
    module._WiredWeb_InputPointer?.(
      (Number(event.clientX ?? 0) - bounds.left) * canvas.width / bounds.width,
      (Number(event.clientY ?? 0) - bounds.top) * canvas.height / bounds.height,
      down ? 1 : 0);
  };
  listen("pointermove", event => {
    // Relative gameplay input needs neither a layout read nor a second WASM call.
    if (module._WiredWeb_InputMouse?.(Number(event.movementX ?? 0), Number(event.movementY ?? 0))) return;
    pointer(event, (event.buttons & 1) !== 0);
  });
  listen("pointerdown", event => { if (event.button === 0) pointer(event, true); });
  listen("pointerup", event => { if (event.button === 0) pointer(event, false); });
  listen("pointercancel", event => pointer(event, false));
  listen("wheel", event => module._WiredWeb_InputWheel?.(Number(event.deltaY ?? 0)));

  const fail = (reason) => {
    if (state === "failed" && lastFailure) return;
    const message = String(reason?.message ?? reason ?? "Wired Web client failed closed");
    lastFailure = String(reason?.stack ?? message);
    publish("failed", message);
    if (started) { stopClient(); started = false; }
  };
  const priorFatal = globalThis.wiredWebClientFatal;
  globalThis.wiredWebClientFatal = (message) => fail(String(message || "Wired Web client terminated"));

  const tick = (timestamp, resumed = false) => {
    if (destroyed || state === "failed") return;
    try {
      const rendererStatus = aggregate.rendererPoll();
      const capability = aggregate.capability();
      if (terminal.has(capability.status)) {
        fail(capability.reason || `WebGPU ${capability.status}`); return;
      }
      if (rendererStatus === 3 || rendererStatus === 4 || rendererStatus <= 0) {
        fail(aggregate.lastDispatchError?.()
          || `WebGPU renderer failed with status ${rendererStatus}`); return;
      }
      // Only the browser host may overlap canvas execution. RAL still
      // owns a single recording and must release it before the next tick.
      if (rendererStatus === 1) {
        // If this refresh arrived just before GPU completion, finish its tick
        // when the queue settles. Re-poll once, including validation and loss,
        // without opening a second frame or spinning during startup.
        const completion = started && !resumed && aggregate.host.submissionCompletion();
        if (completion) completion.then(() => tick(timestamp, true), fail);
        else frameHandle = requestAnimationFrame(tick);
        return;
      }
      if (capability.status === "ready") {
		if (!started) {
          if (launchArguments && !writeLaunchArguments(launchArguments)) {
            fail("Wired Web client launch arguments do not fit the command buffer"); return;
          }
          if (!startClient()) { fail("Wired Web client rejected startup"); return; }
			started = true; publish("running");
		}
		if (pendingResize) {
			const drain = aggregate.host.canvasDrain();
			if (drain) {
				drain.then(() => tick(timestamp, true), fail);
				return;
			}
			if (!aggregate.resize?.(pendingResize)) {
				frameHandle = requestAnimationFrame(tick); return;
			}
			if (!presentationChanged()) {
				fail("Wired Web client rejected presentation resize publication"); return;
			}
			pendingResize = null;
		}
		frameProbe?.beginClientFrame?.();
		const submitted = module._WiredWeb_ClientFrameQueued
			? module._WiredWeb_ClientFrameQueued(timestamp, aggregate.host.canvasDepth?.() ?? -1)
			: frameClient(timestamp);
		if (!submitted) { fail("Wired Web client frame boundary failed"); return; }
      }
      frameHandle = requestAnimationFrame(tick);
    } catch (error) { fail(error); }
  };
  publish("starting");
  frameHandle = requestAnimationFrame(tick);

  return Object.freeze({ schemaVersion: WIRED_WEB_CLIENT_MODULE_SCHEMA_VERSION,
    aggregate, state() { return state; }, failure() { return lastFailure; },
    resize(nextMode) {
		const width = Number(nextMode?.width), height = Number(nextMode?.height);
		if (destroyed || state !== "running" || typeof aggregate.resize !== "function"
				|| !Number.isInteger(width) || !Number.isInteger(height)
				|| width <= 0 || height <= 0) return false;
		pendingResize = Object.freeze({ width, height }); return true;
    },
    destroy() {
      if (destroyed) return; destroyed = true;
      cancelAnimationFrame(frameHandle);
      for (const [type, handler] of listeners) eventTarget.removeEventListener?.(type, handler);
      if (started) { stopClient(); started = false; }
      aggregate.destroy();
      globalThis.wiredWebClientFatal = priorFatal;
      publish("stopped");
    }
  });
}
