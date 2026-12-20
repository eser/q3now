// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Wired Engine contributors

#include "vk_ral_pool_render.h"

qboolean VK_RalPoolRenderExecute( const vkRalPoolRenderPlan_t *plan ) {
	uint32_t i;
	if ( !plan || !plan->commandBuffer || !plan->bindGroup
			|| !plan->pipelineCount
			|| plan->pipelineCount > VK_RAL_POOL_RENDER_MAX_PIPELINES
			|| plan->viewport.width <= 0.0f || plan->viewport.height <= 0.0f
			|| plan->viewport.minDepth < 0.0f
			|| plan->viewport.maxDepth > 1.0f
			|| plan->viewport.minDepth > plan->viewport.maxDepth
			|| !plan->scissor.width || !plan->scissor.height
			|| plan->extraDrawCount > WIRED_POOL_MAX_EXTRA_RANGES
			|| ( plan->extraDrawCount && ( plan->instanceStride < plan->instanceCount
				|| plan->instanceStride > ( UINT32_MAX - plan->firstInstance ) / plan->extraDrawCount ) )
			|| !plan->vertexCount || !plan->instanceCount ) return qfalse;
	for ( i = 0; i < plan->pipelineCount; i++ ) {
		if ( !plan->pipelines[i] ) return qfalse;
	}

	Ral_CmdSetViewport( plan->commandBuffer, &plan->viewport );
	Ral_CmdSetScissor( plan->commandBuffer, &plan->scissor );
	for ( i = 0; i < plan->pipelineCount; i++ ) {
		Ral_CmdBindPipeline( plan->commandBuffer, plan->pipelines[i] );
		Ral_CmdBindBindGroup( plan->commandBuffer, 0u, plan->bindGroup );
		for ( uint32_t j = 0u; j <= plan->extraDrawCount; j++ )
			Ral_CmdDraw( plan->commandBuffer, plan->vertexCount,
				plan->instanceCount, plan->firstVertex, plan->firstInstance + j * plan->instanceStride );
	}
	return qtrue;
}

qboolean VK_RalComputeExecute( const vkRalComputePlan_t *plan ) {
	if ( !plan || !plan->commandBuffer || !plan->pipeline || !plan->bindGroup
			|| plan->extraGroupCount > WIRED_POOL_MAX_EXTRA_RANGES
			|| ( plan->extraGroupCount && !plan->extraGroups )
			|| !plan->groupCountX || !plan->groupCountY || !plan->groupCountZ
			|| plan->groupCountX > VK_RAL_COMPUTE_MAX_GROUPS_PER_DIMENSION
			|| plan->groupCountY > VK_RAL_COMPUTE_MAX_GROUPS_PER_DIMENSION
			|| plan->groupCountZ > VK_RAL_COMPUTE_MAX_GROUPS_PER_DIMENSION ) return qfalse;

	for ( uint32_t i = 0u; i < plan->extraGroupCount; i++ )
		if ( !plan->extraGroups[i] ) return qfalse;
	Ral_CmdBindPipeline( plan->commandBuffer, plan->pipeline );
	for ( uint32_t i = 0u; i <= plan->extraGroupCount; i++ ) {
		Ral_CmdBindBindGroup( plan->commandBuffer, 0u, i ? plan->extraGroups[i - 1u] : plan->bindGroup );
		Ral_CmdDispatch( plan->commandBuffer,
			plan->groupCountX, plan->groupCountY, plan->groupCountZ );
	}
	Ral_CmdPipelineBarrier( plan->commandBuffer, RAL_BARRIER_COMPUTE_TO_GRAPHICS );
	return qtrue;
}
