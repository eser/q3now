// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include <stdio.h>
#include <stdint.h>
uint64_t wired_gpu_span[500000];
uint64_t wired_gpu_end[500000];
#ifdef WIRED_METAL_QUEUE_PROBE
// Each command publishes its own commit, GPU start and GPU end. The two
// completion handlers may run in either order during shutdown.
static uint64_t wired_commands[500000][2][3];
static void wired_command_times(uint64_t frame, unsigned part, uint64_t commit,
                                uint64_t start, uint64_t end) {
	if (!frame || frame >= 500000) return;
	uint64_t *row = wired_commands[frame][part];
	__atomic_store_n(row, commit, __ATOMIC_RELAXED);
	__atomic_store_n(row+1, start, __ATOMIC_RELAXED);
	__atomic_store_n(row+2, end, __ATOMIC_RELEASE);
}
#endif
static uint64_t displays[500000][3];
static void wired_shown(uint64_t id, uint64_t serial, uint64_t request, uint64_t shown) {
	if (!id || id>=500000) return;
	uint64_t old = __atomic_exchange_n(&displays[id][0],serial,__ATOMIC_RELAXED);
	__atomic_store_n(&displays[id][1],request,__ATOMIC_RELAXED);
	__atomic_store_n(&displays[id][2],old ? UINT64_MAX : shown,__ATOMIC_RELEASE);
}
static void wired_dump_display(void) {
#ifdef WIRED_METAL_QUEUE_PROBE
	FILE *commands = fopen("metal-commands.bin","wb");
	if (commands) {
		for (unsigned i=1; i<500000; ++i) {
			uint64_t row[7] = {i};
			for (unsigned part=0; part<2; ++part) {
				uint64_t *src = wired_commands[i][part];
				if (!__atomic_load_n(src+2, __ATOMIC_ACQUIRE)) continue;
				for (unsigned j=0; j<3; ++j)
					row[1+3*part+j] = __atomic_load_n(src+j, __ATOMIC_RELAXED);
			}
			if (row[3] || row[6]) fwrite(row,sizeof row,1,commands);
		}
		fclose(commands);
	}
#endif
	FILE *ends = fopen("gpu-end.bin","wb");
	if (ends) {
		for (unsigned i=1; i<500000; ++i) {
			uint64_t t = __atomic_load_n(&wired_gpu_end[i],__ATOMIC_ACQUIRE);
			if (!t) continue;
			uint64_t row[] = {i,t};
			fwrite(row,sizeof row,1,ends);
		}
		fclose(ends);
	}
	FILE *out = fopen("gpu.bin","wb");
	if (out) {
		for (unsigned i=1; i<500000; ++i) {
			if (!wired_gpu_span[i]) continue;
			uint64_t row[] = {i,wired_gpu_span[i]};
			fwrite(row,sizeof row,1,out);
		}
		fclose(out);
	}
	out = fopen("shown.bin","wb");
	if (!out) return;
	for (unsigned i=1; i<500000; ++i) {
		uint64_t shown = __atomic_load_n(&displays[i][2],__ATOMIC_ACQUIRE);
		uint64_t row[] = {i,__atomic_load_n(&displays[i][0],__ATOMIC_RELAXED),
			__atomic_load_n(&displays[i][1],__ATOMIC_RELAXED),shown};
		if (row[1]) fwrite(row,sizeof row,1,out);
	}
	fclose(out);
}
