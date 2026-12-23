// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_METAL_PASS_PROBE_H
#define WIRED_METAL_PASS_PROBE_H

// Opt-in diagnostic build only. Keep counter allocation, command callbacks
// and logging out of throughput runs. Names must have static lifetime.
#include "../../core/ral_pass_probe.h"
#if defined(WIRED_GPU_PASS_PROBE) && !defined(WIRED_METAL_PASS_PROBE)
#define WIRED_METAL_PASS_PROBE 1
#endif
#ifdef WIRED_METAL_PASS_PROBE
#import <Metal/Metal.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

static inline id<MTLCounterSampleBuffer> wired_metal_timestamps(
		id<MTLCommandBuffer> command, const char *name, unsigned layer, bool shadow = false ) {
	auto device = command.device;
	if ( ![device supportsCounterSampling:MTLCounterSamplingPointAtStageBoundary] ) return nil;
	for ( id<MTLCounterSet> set in device.counterSets ) {
		if ( ![set.name isEqualToString:MTLCommonCounterSetTimestamp] ) continue;
		auto *desc = [[[MTLCounterSampleBufferDescriptor alloc] init] autorelease];
		desc.counterSet = set;
		desc.storageMode = MTLStorageModeShared;
		const unsigned count = shadow ? 4 : 2;
		desc.sampleCount = count;
		auto buffer = [[device newCounterSampleBufferWithDescriptor:desc error:nullptr] autorelease];
		if ( !buffer ) return nil;
		[command addCompletedHandler:^(id<MTLCommandBuffer> completed) {
			if ( completed.status != MTLCommandBufferStatusCompleted ) return;
			NSData *data = [buffer resolveCounterRange:NSMakeRange(0, count)];
			if ( data.length < count * sizeof(MTLCounterResultTimestamp) ) return;
			auto t = static_cast<const MTLCounterResultTimestamp *>(data.bytes);
			const auto now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
			auto record = [&](const char *key, unsigned begin, unsigned end) {
				const auto a = t[begin].timestamp, b = t[end].timestamp;
				if ( !a || b <= a || b == MTLCounterErrorValue ) return;
				fprintf(stderr, "METAL_PASS %s %u %llu %llu\n", key, layer,
					(unsigned long long)(b - a), (unsigned long long)now);
			};
			record(name, 0, 1);
			if ( shadow ) {
				if (!strcmp(name, "world")) {
					record("world_vertex", 2, 3);
					return;
				}
				record("shadow_vertex", 2, 3);
				// Vertex and fragment stages can overlap. Record the full
				// encoder interval directly instead of adding their durations.
				record(!strcmp(name, WIRED_PASS_CSM) ? "csm_span" : "shadow_span", 2, 1);
				// Positive separations only. This span may contain other GPU work.
				record("shadow_gap", 3, 0);
				record("shadow_overlap", 0, 3);
			}
		}];
		return buffer;
	}
	return nil;
}

static inline id<MTLComputeCommandEncoder> wired_metal_sample_compute(
		id<MTLCommandBuffer> command, const char *name, bool sample ) {
	if ( sample ) {
		auto buffer = wired_metal_timestamps(command, name, 0);
		if ( buffer ) {
			auto pass = [MTLComputePassDescriptor computePassDescriptor];
			auto slot = pass.sampleBufferAttachments[0];
			slot.sampleBuffer = buffer;
			slot.startOfEncoderSampleIndex = 0;
			slot.endOfEncoderSampleIndex = 1;
			return [command computeCommandEncoderWithDescriptor:pass];
		}
	}
	return [command computeCommandEncoder];
}

static inline void wired_metal_sample_fragment(id<MTLCommandBuffer> command,
		MTLRenderPassDescriptor *pass, const char *name, unsigned layer, bool shadow = false) {
	auto slot = pass.sampleBufferAttachments[0];
	if ( slot.sampleBuffer ) return; // Existing shadow span takes precedence.
	auto buffer = wired_metal_timestamps(command, name, layer, shadow);
	if ( !buffer ) return;
	slot.sampleBuffer = buffer;
	slot.startOfVertexSampleIndex = shadow ? 2 : MTLCounterDontSample;
	slot.endOfVertexSampleIndex = shadow ? 3 : MTLCounterDontSample;
	slot.startOfFragmentSampleIndex = 0;
	slot.endOfFragmentSampleIndex = 1;
}
#endif
#endif
