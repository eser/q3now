// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include <stdio.h>
#include <stdint.h>
uint64_t wired_gpu_span[500000];
static uint64_t displays[500000][3];
static void wired_shown(uint64_t id, uint64_t serial, uint64_t request, uint64_t shown) {
	if (!id || id>=500000) return;
	uint64_t old = __atomic_exchange_n(&displays[id][0],serial,__ATOMIC_RELAXED);
	__atomic_store_n(&displays[id][1],request,__ATOMIC_RELAXED);
	__atomic_store_n(&displays[id][2],old ? UINT64_MAX : shown,__ATOMIC_RELEASE);
}
static void wired_dump_display(void) {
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
