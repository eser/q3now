// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Test module only. Keep IO outside timed frames. A second use of the
// same slot has its own frame ID.
static struct {
    uint64_t submit, reuse, begin, ready, first, last;
    double scale;
} wired_trace[32768];

void wired_dump_slots(void) {
    for (unsigned i = 1; i < ARRAY_LEN(wired_trace); ++i) {
        if (!wired_trace[i].ready || !wired_trace[i].last) continue;
        fprintf(stderr, "VKWAIT %u %llu %llu %llu\n", i, wired_trace[i].reuse,
            wired_trace[i].begin, wired_trace[i].ready);
        fprintf(stderr, "VKTICKS %u %llu %llu %.6f %llu\n", i, wired_trace[i].first,
            wired_trace[i].last, wired_trace[i].scale, wired_trace[i].submit);
    }
}
