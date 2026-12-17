// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Isolated Chromium instance. Trace only the benchmark window, over an
// inherited pipe rather than exposing a remote debugging port.
import { spawn } from "node:child_process";
import { once } from "node:events";
import { writeFile } from "node:fs/promises";
import { setTimeout as delay } from "node:timers/promises";

const [chrome, profile, url, output] = process.argv.slice(2);
const child = spawn(chrome, [
  "--remote-debugging-pipe", "--no-first-run", "--no-default-browser-check",
  "--disable-background-networking", "--disable-sync", "--disable-extensions",
  "--window-size=1340,860", "--enable-gpu", "--use-angle=metal", "--enable-logging=stderr",
  `--user-data-dir=${profile}`, url
], { stdio: ["ignore", "ignore", "inherit", "pipe", "pipe"] });
const exit = once(child, "exit");
const events = [];
const { promise: complete, resolve, reject } = Promise.withResolvers();
let buffer = "", id = 0;
function send(method, params = {}) {
  child.stdio[3].write(JSON.stringify({ id: ++id, method, params }) + "\0");
}
child.stdio[4].setEncoding("utf8").on("data", chunk => {
  const messages = (buffer + chunk).split("\0");
  buffer = messages.pop();
  for (const message of messages) {
    const { method, params, error } = JSON.parse(message);
    if (error) reject(new Error(error.message));
    if (method === "Tracing.tracingComplete") resolve();
    if (method !== "Tracing.dataCollected") continue;
    for (const { name, ph, ts, pid } of params.value) {
      if (name === "wired-start" || name === "wired-end"
          || (name === "SwapEndToPresentationCompositorFrame" && ph === "e"))
        events.push({ name, ts, pid });
    }
  }
});
const timeout = setTimeout(() => child.kill("SIGKILL"), 95000);
try {
  const measure = async () => {
    send("Tracing.start", { categories: "benchmark,blink.user_timing", transferMode: "ReportEvents" });
    await fetch(new URL("/hold", url));
    await delay(200); // allow outstanding presentation feedback to arrive
    send("Tracing.end");
    await complete;
    await writeFile(output, JSON.stringify(events));
  };
  await Promise.race([measure(), exit.then(() => { throw Error("Browser exited before trace completion"); })]);
} finally {
  if (child.exitCode === null && !child.signalCode) send("Browser.close");
  await exit;
  clearTimeout(timeout);
}
