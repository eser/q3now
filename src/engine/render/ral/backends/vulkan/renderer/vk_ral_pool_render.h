// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Wired Engine contributors

#ifndef WIRED_VK_RAL_POOL_RENDER_H
#define WIRED_VK_RAL_POOL_RENDER_H

#include "../../../core/ral.h"

// The ring advances one child budget per frame plus CPU spawns. Modulo
// that budget, all CPU writes fit inside the same prefix length per band.
// Never shrink it while either buffer may contain survivors. A full band
// or a possible GPU child switches back to a single full-pool dispatch.
static inline uint32_t wired_particle_pool_extent( uint32_t extent,
		uint32_t spawned, uint32_t capacity, qboolean children ) {
	if ( children || extent >= capacity || spawned >= capacity - extent )
		return capacity;
	return extent + spawned;
}

#define VK_RAL_POOL_RENDER_MAX_PIPELINES 3u
#define WIRED_POOL_MAX_EXTRA_RANGES 3u

typedef struct {
	ralCommandBuffer_t *commandBuffer;
	ralBindGroup_t *bindGroup;
	ralPipeline_t *pipelines[VK_RAL_POOL_RENDER_MAX_PIPELINES];
	uint32_t pipelineCount;
	ralViewport_t viewport;
	ralRect_t scissor;
	uint32_t vertexCount;
	uint32_t instanceCount;
	uint32_t firstVertex;
	uint32_t firstInstance;
	uint32_t extraDrawCount, instanceStride; // optional disjoint ranges per pipeline
} vkRalPoolRenderPlan_t;

// Emits the same ordered instance ranges for each pipeline. Validation is
// complete before the first command, so qfalse is guaranteed command-inert.
qboolean VK_RalPoolRenderExecute( const vkRalPoolRenderPlan_t *plan );

#define VK_RAL_COMPUTE_MAX_GROUPS_PER_DIMENSION 65535u

typedef struct {
	ralCommandBuffer_t *commandBuffer;
	ralPipeline_t *pipeline;
	ralBindGroup_t *bindGroup;
	uint32_t groupCountX;
	uint32_t groupCountY;
	uint32_t groupCountZ;
	ralBindGroup_t *const *extraGroups; // independent slices, one final barrier
	uint32_t extraGroupCount;
} vkRalComputePlan_t;

// Dispatches independent groups before one compute-to-graphics boundary.
// Structural validation is complete before the first command. Resource-level
// state remains owned by the caller; this plan deliberately does not infer it.
qboolean VK_RalComputeExecute( const vkRalComputePlan_t *plan );

#endif
