// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "wired/frame_interval_stats.h"
#include "wired/frame_pacing.h"
#include "wired/frame_limiter.h"
#include <limits.h>
#include <stdio.h>
#define CHECK(x) do { if (!(x)) { fprintf(stderr, "%d: %s\n", __LINE__, #x); return 1; } } while (0)

int main(void) {
    int credit = 0;
    int bias = wired_frame_recover_us(4000, 11000, 0, &credit);
    CHECK(bias == 1000 && credit == 6000);
    for (int remaining = 5000; remaining >= 0; remaining -= 1000) {
        bias = wired_frame_recover_us(4000, 3000, bias, &credit);
        CHECK(bias == 1000 && credit == remaining);
    }
    CHECK(wired_frame_recover_us(4000, 3000, bias, &credit) == 0);
    CHECK(wired_frame_recover_us(4000, 15000, 0, &credit) == 1000 && credit == 10000);
    CHECK(wired_frame_recover_us(4000, 8000, 1000, &credit) == 1000 && credit == 11000);
    CHECK(!wired_frame_recover_us(4000, 16000, 0, &credit) && !credit);
    CHECK(wired_frame_recover_us(4000, 3750, 0, &credit) == -250);
    CHECK(!wired_frame_recover_us(4000, -1, 0, &credit) && !credit);

    CHECK(wired_frame_packet_wait_us(4000, INT_MAX) == 4000);
    CHECK(wired_frame_packet_wait_us(4000, 2) == 2000);
    CHECK(wired_frame_packet_wait_us(999, 1) == 999);
    CHECK(!wired_frame_packet_wait_us(1000, 0));
    CHECK(wired_frame_sleep_us(250, 1000, 90) == 160);
    CHECK(wired_frame_reserve_us(120, -10) == 120);
    CHECK(wired_frame_reserve_us(120, 20) == 119);
    CHECK(wired_frame_reserve_us(90, 0) == 90);
    CHECK(wired_frame_reserve_us(90, 200) == 240);
    CHECK(wired_frame_reserve_us(120, 5000) == WIRED_FRAME_SPIN_US);
    CHECK(!wired_frame_sleep_us(4000, 0, WIRED_FRAME_SPIN_US));
    CHECK(!wired_frame_sleep_us(WIRED_FRAME_SPIN_US, 1000, WIRED_FRAME_SPIN_US));
    CHECK(wired_frame_sleep_us(WIRED_FRAME_SPIN_US + 200, 1000, WIRED_FRAME_SPIN_US) == 200);
    CHECK(wired_frame_sleep_us(4000, 1000, WIRED_FRAME_SPIN_US) == 1000);
    wired_frame_pacing_t p = {0};
    int64_t clockUs = 10000;
    for (int i=0; i<20; ++i)
        CHECK(!wired_frame_pacing_delay(&p, clockUs += 4000, 2500));
    for (int i=0; i<20; ++i) {
        CHECK(!wired_frame_pacing_delay(&p, clockUs += 5000, 3000));
        int64_t delay = wired_frame_pacing_delay(&p, clockUs += 3000, 2000);
        if (i >= 4) CHECK(delay >= 920 && delay <= 960);
    }
    for (int i=0; i<12; ++i) {
        CHECK(!wired_frame_pacing_delay(&p, clockUs += 6500, 5600));
        int64_t burst = wired_frame_pacing_delay(&p, clockUs += 1500, 30);
        CHECK(burst >= 1200 && burst <= 1600);
    }
    /* Persistent alternation may absorb more than half the measured slack.
     * The delay must still leave a quarter in reserve and respect the cap. */
    wired_frame_pacing_t sustained = {
        .last = 10000, .period = 4167, .interval = 6167,
        .slack = 2000, .alternating = 5
    };
    wired_frame_pacing_t transient = sustained;
    transient.alternating = 3;
    CHECK(wired_frame_pacing_delay(&transient, 12167, 2000) == 1000);
    CHECK(wired_frame_pacing_delay(&sustained, 12167, 2000) == 1500);
    CHECK(!wired_frame_pacing_delay(&sustained, 18334, 2000));
    wired_frame_pacing_t settled = p;
    int64_t regular = clockUs;
    for (int i=0; i<40; ++i)
        wired_frame_pacing_delay(&settled, regular += 4000, 2500);
    CHECK(!settled.correction);
    CHECK(!wired_frame_pacing_delay(&p, clockUs += 30000, 2500));
    CHECK(!p.alternating && !p.period && !p.correction);
    for (int i=0; i<20; ++i)
        CHECK(!wired_frame_pacing_delay(&p, clockUs += i%2 ? 3000 : 5000, 120));
    CHECK(!wired_frame_pacing_delay(&p, clockUs += 3000, 0));
    CHECK(!p.slack && !p.period && !p.correction);
    wired_frame_interval_stats_t s = {0};
    uint64_t now = 100;
    wired_frame_interval_record(&s, now);
    CHECK(!s.count && !s.invalid);
    wired_frame_interval_record(&s, now += 3999999);
    wired_frame_interval_record(&s, now += 4000000);
    wired_frame_interval_record(&s, now += 4000001);
    CHECK(s.count == 3 && s.overBudget == 1 && s.totalNs == 12000000);
    CHECK(s.maxNs == 4000001 && s.bins[15] == 1 && s.bins[16] == 2);
    wired_frame_interval_clear_window(&s);
    CHECK(s.previousNs == now && !s.count && !s.totalNs && !s.bins[16]);
    wired_frame_interval_record(&s, now += 12000000);
    CHECK(s.count == 1 && s.overBudget == 1 && s.bins[32] == 1);
    /* Bucket resets retain the cross-bucket interval. Epoch resets do not. */
    memset(&s, 0, sizeof(s));
    for (uint32_t i = 0; i < 200; ++i)
        wired_frame_interval_record(&s, now += 1000000);
    CHECK(s.count == 199 && s.bins[4] == 199);
    wired_frame_interval_clear_window(&s);
    for (uint32_t i = 0; i < 200; ++i)
        wired_frame_interval_record(&s, now += 1000000);
    CHECK(s.count == 200 && s.bins[4] == 200);
    wired_frame_interval_clear_window(&s);
    for (uint32_t i = 0; i < 37; ++i)
        wired_frame_interval_record(&s, now += i == 36 ? 5000000 : 1000000);
    CHECK(s.count == 37 && s.bins[4] == 36 && s.bins[20] == 1);
    CHECK(s.totalNs == 41000000 && s.maxNs == 5000000 && s.overBudget == 1);
    wired_frame_interval_record(&s, now); /* Duplicate/non-monotonic clock. */
    wired_frame_interval_record(&s, now - 1);
    CHECK(s.invalid == 2 && s.count == 37);
    memset(&s, 0, sizeof(s));
    wired_frame_interval_record(&s, 0);
    CHECK(s.invalid == 1 && !s.count);
    wired_frame_interval_record(&s, 1);
    s.totalNs = UINT64_MAX;
    wired_frame_interval_record(&s, 2);
    CHECK(s.invalid == 2 && !s.count && s.totalNs == UINT64_MAX);
    memset(&s, 0, sizeof(s));
    wired_frame_interval_record(&s, 1);
    s.count = UINT32_MAX;
    wired_frame_interval_record(&s, 2);
    CHECK(s.invalid == 1 && s.count == UINT32_MAX && !s.totalNs);
    puts("PASS: full-frame interval boundaries, windows and invalid clocks");
    return 0;
}
