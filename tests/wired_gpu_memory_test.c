// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "q_shared.h"
#include "render_gpu_memory.h"

int main( void ) {
	refGpuMemory_t report = { 0 };
	wired_gpu_cache_set_t seen = { { 0 } };
	if ( wired_gpu_rgba8_bytes( 7, 3, 3 ) != 100 ||
		 wired_gpu_rgba8_bytes( 8, 1, 2 ) != 48 ) return 1;
	wired_gpu_cache_add( &report, &seen, 1, 1024 );
	wired_gpu_cache_add( &report, &seen, 1, 1024 );
	wired_gpu_cache_add( &report, &seen, 2, 1024 );
	wired_gpu_cache_add( &report, &seen, 3, 0 );
	if ( report.sharedTextureBytes != 2048 || report.unknownResources != 1 ) return 2;
	for ( uintptr_t i = 4; i <= 4097; ++i ) wired_gpu_cache_add( &report, &seen, i, 1 );
	return report.sharedTextureBytes == 6141 && report.unknownResources == 2 ? 0 : 3;
}
