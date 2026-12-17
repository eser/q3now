// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_FRAME_PACING_H
#define WIRED_FRAME_PACING_H
#include <stdint.h>

typedef struct {
    int64_t last, interval, period, slack, correction;
    unsigned alternating;
} wired_frame_pacing_t;

/* Feed raw slot completion times in microseconds. Only spend part of the
 * existing queue slack when consecutive intervals keep straddling their
 * moving average. Decay the correction on each frame to avoid adding persistent latency. */
static inline int64_t wired_frame_pacing_delay(wired_frame_pacing_t *p,
        int64_t now, int64_t waited) {
    int64_t gap = now - p->last;
    if (!p->last || gap <= 0 || gap > 20000 || waited <= 0) {
        wired_frame_pacing_t reset = {0};
        *p = reset;
        p->last = now;
        return 0;
    }
    p->last = now;
    if (!p->interval) {
        p->interval = gap;
        return 0;
    }
    int64_t pair = (gap + p->interval)/2;
    p->period = p->period ? (7*p->period + pair)/8 : pair;
    p->slack = (7*p->slack + waited)/8;
    if ((p->interval < p->period && gap > p->period) ||
        (p->interval > p->period && gap < p->period)) {
        if (p->alternating < 8) ++p->alternating;
    } else if (p->alternating) {
        --p->alternating;
    }
    p->interval = gap;
    /* Absorb bursts into existing fence slack. Track the previous adjusted
     * boundary so a short interval followed by a normal interval doesn't
     * simply move the spike one frame later. Discard debt on a stall. */
    int64_t early = p->period - gap + p->correction;
    p->correction = 0;
    if (p->alternating < 4 || early <= 100 || p->slack <= p->period/3) return 0;
    int64_t delay = early - 60;
    /* Only borrow more slack after sustained alternation. Keep at least a
     * quarter of the measured wait available for the next submission. */
    int64_t budget = p->alternating >= 6 ? 3*p->slack/4 : p->slack/2;
    if (delay > budget) delay = budget;
    p->correction = delay < 1600 ? delay : 1600;
    return p->correction;
}
#endif
