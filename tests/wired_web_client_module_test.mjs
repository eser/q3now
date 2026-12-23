// SPDX-License-Identifier: GPL-3.0-or-later

import assert from "node:assert/strict";
import { createWiredWebClient } from "../src/engine/web/wired_web_client_module.mjs";
import { RAL_WEBGPU_BROWSER_ABI_SCHEMA_VERSION } from
  "../src/engine/render/ral/backends/webgpu/ral_webgpu_browser_dispatch.mjs";

const memory = new WebAssembly.Memory({ initial: 2 });
const canvas = { width: 0, height: 0, style: {}, getContext() { return null; } };
const statusElement = { textContent: "", hidden: false, dataset: {} };
const callbacks = new Map(); let nextFrame = 1;
const raf = (callback) => { const id = nextFrame++; callbacks.set(id, callback); return id; };
const caf = (id) => callbacks.delete(id);
const step = async (time) => {
  const entry = callbacks.entries().next().value;
  assert.ok(entry); callbacks.delete(entry[0]); entry[1](time);
  await Promise.resolve(); await Promise.resolve();
};
const listeners = new Map();
const eventTarget = {
  addEventListener(type, fn) { listeners.set(type, fn); },
  removeEventListener(type, fn) { if (listeners.get(type) === fn) listeners.delete(type); }
};
const events = [];
const factory = async () => ({ wasmMemory: memory,
  _RalWebGpu_BrowserModuleStart(generation) {
    const request = new DataView(memory.buffer, 0x1000, 24);
    request.setUint32(0, RAL_WEBGPU_BROWSER_ABI_SCHEMA_VERSION, true);
    request.setUint32(4, 1, true);
    request.setUint32(8, 24, true); request.setBigUint64(16, BigInt(generation), true);
    globalThis.wiredRalWebGpuDispatch(1, 0x1000, 24, 0x2000, 24); return 1;
  },
  _RalWebGpu_BrowserModulePoll() { return 2; },
  _GetRefAPI() {}, _WiredWebGpu_RendererPoll() { return 2; },
  _WiredWebGpu_RendererResize(width, height) {
    events.push(["resize", width, height]); canvas.width = width; canvas.height = height; return 1;
  },
  _WiredWeb_ClientStart() { events.push("client-start"); return 1; },
  _WiredWeb_ClientFrame(time) { events.push(["frame", time]); return 1; },
  _WiredWeb_ClientShutdown() { events.push("client-stop"); },
  _WiredWeb_ClientPresentationChanged() { events.push("presentation-changed"); return 1; },
  _WiredWeb_InputKey(key, down) { events.push(["key", key, down]); },
  _WiredWeb_InputChar(code) { events.push(["char", code]); },
  _WiredWeb_InputMouse(x, y) { events.push(["mouse", x, y]); },
  _RalWebGpu_BrowserModuleStop() { events.push("renderer-stop"); }
});

const client = await createWiredWebClient({ moduleFactory: factory, gpu: undefined, canvas,
  statusElement, requestAnimationFrame: raf, cancelAnimationFrame: caf, eventTarget });
assert.equal(canvas.width, 1280); assert.equal(canvas.height, 720);
await step(1);
for (let frame = 2; client.state() === "starting" && frame <= 8; ++frame)
  await step(frame);
assert.equal(client.state(), "failed");
assert.equal(client.resize({ width: 1600, height: 900 }), false);
assert.match(statusElement.textContent, /WebGPU is unavailable/);
assert.equal(statusElement.hidden, false);
client.destroy();
assert.deepEqual(events, ["renderer-stop"]);
assert.equal(listeners.size, 0);
assert.equal(globalThis.wiredRalWebGpuDispatch, undefined);

// A refresh that beats queue completion should still produce exactly one
// frame, even when the completion happens between browser callbacks.
let complete, submission;
const queue = {
  submit() {},
  onSubmittedWorkDone() { return new Promise(resolve => { complete = resolve; }); }
};
const device = {
  queue, lost: new Promise(() => {}),
  createCommandEncoder() { return { finish() { return {}; } }; }
};
const gpu = { async requestAdapter() { return { async requestDevice() { return device; } }; } };
const running = await createWiredWebClient({
  moduleFactory: async () => ({
    ...await factory(),
    _WiredWebGpu_RendererPoll() {
      if (!submission) return 2;
      return running.aggregate.host.pollSubmission(1, submission).status === "pending" ? 1 : 2;
    }
  }),
  gpu, canvas, statusElement, requestAnimationFrame: raf, cancelAnimationFrame: caf, eventTarget
});
for (let time = 1; running.state() === "starting" && time <= 8; time++) await step(time);
assert.equal(running.state(), "running");
let layoutReads = 0;
canvas.getBoundingClientRect = () => {
  layoutReads++;
  return { left: 10, top: 20, width: 640, height: 360 };
};
canvas.width = 1280;
canvas.height = 720;
const pointer = { clientX: 40, clientY: 65, movementX: 3, movementY: -2, buttons: 0 };
running.aggregate.module._WiredWeb_InputMouse = () => 1;
listeners.get("pointermove")(pointer);
assert.equal(layoutReads, 0);
running.aggregate.module._WiredWeb_InputMouse = () => 0;
running.aggregate.module._WiredWeb_InputPointer = (...args) => events.push(args);
listeners.get("pointermove")(pointer);
listeners.get("pointerdown")({ ...pointer, button: 2 });
listeners.get("pointerdown")({ ...pointer, button: 0 });
listeners.get("pointercancel")(pointer);
assert.equal(layoutReads, 3);
assert.deepEqual(events.slice(-3), [[60, 90, 0], [60, 90, 1], [60, 90, 0]]);
const host = running.aggregate.host;
const submit = () => host.submit(1, host.finishEncoder(1, host.createCommandEncoder(1)));
submission = submit();
events.length = 0;
await step(10);
assert.deepEqual(events, []);
assert.equal(callbacks.size, 0);
complete();
await host.submissionCompletion();
assert.deepEqual(events, [["frame", 10]]);
assert.equal(callbacks.size, 1);

submission = submit();
await step(20);
const pending = host.submissionCompletion();
running.destroy();
complete();
await pending;
assert.equal(callbacks.size, 0);
assert.deepEqual(events, [["frame", 10], "client-stop", "renderer-stop"]);

console.log("wired Web client browser ownership contract: PASS");
