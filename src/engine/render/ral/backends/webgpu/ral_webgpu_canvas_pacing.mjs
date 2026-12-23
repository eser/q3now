// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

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

// CPU submission intervals only. GPU duration comes from timestamp queries.
export function createCanvasBackpressure(clock = () => performance.now()) {
  const pace = createCanvasPacing();
  return {
    hold: pending => pace(clock(), pending),
    reset: () => pace(0, false)
  };
}
