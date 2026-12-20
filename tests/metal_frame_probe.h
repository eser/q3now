// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// One benchmark per process. Callbacks publish to distinct slots, never to stdio.
#ifndef WIRED_METAL_FRAME_PROBE_H
#define WIRED_METAL_FRAME_PROBE_H
#include <stdint.h>
#include <stdio.h>

struct wired_probe_frame {
	uint64_t request, shown, start, end;
	unsigned serial;
};
static wired_probe_frame wired_frames[4000];
static unsigned wired_frames_used;

static wired_probe_frame *wired_probe_request(unsigned serial, uint64_t request) {
	unsigned index = wired_frames_used++;
	if (index >= 4000) return nullptr;
	auto *row = &wired_frames[index];
	row->serial = serial;
	row->request = request;
	return row;
}

static void wired_probe_flush() {
	if (!wired_frames_used) return;
	fprintf(stderr, "PROBE_FRAMES_BEGIN %u\n", wired_frames_used);
	for (unsigned i = 0; i < wired_frames_used && i < 4000; ++i) {
		auto &row = wired_frames[i];
		if (!row.serial) {
			fprintf(stderr, "PROBEMISS %llu\n", (unsigned long long)row.request);
			continue;
		}
		fprintf(stderr, "PROBER %u %llu\n", row.serial, (unsigned long long)row.request);
		uint64_t shown = __atomic_load_n(&row.shown, __ATOMIC_ACQUIRE);
		if (shown) fprintf(stderr, "PROBED %u %llu\n", row.serial, (unsigned long long)(shown - 1));
		uint64_t end = __atomic_load_n(&row.end, __ATOMIC_ACQUIRE);
		if (end) fprintf(stderr, "PROBEGPU %u %llu %llu\n", row.serial,
			(unsigned long long)row.start, (unsigned long long)end);
	}
	fputs("PROBE_FRAMES_END\n", stderr);
	wired_frames_used = 0;
}
#endif
