// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../../../core/ral_sync.h"
#include "../../../core/ral_command.h"
#include "../../../core/ral_query.h"
#include "../light_page.inc"

enum { WIRED_VK_LAYER_BYTES = 132*132*4 };

typedef struct {
	ralBindGroupLayout_t *layout;
	ralPipeline_t *pipeline;
	ralBindGroup_t *group;
	ralBuffer_t *input, *output;
	ralCommandBuffer_t *cmd;
	ralFence_t *fence;
	ralQueryPool_t *timer;
	int capacity;
	qboolean submitted, copied;
} wiredVkPage_t;

static int wired_vk_page( void *owner, void **slot, const void *data, int bytes, const wiredPageTarget_t *out )
{
	ralBackend_t *backend = owner;
	wiredVkPage_t *job = *slot;
	if ( !out ) {
		if ( job->submitted ) Ral_WaitFence( job->fence, UINT64_MAX );
		if ( job->cmd ) Ral_DestroyCommandBuffer( job->cmd );
		if ( job->timer ) Ral_DestroyQueryPool( job->timer );
		if ( job->fence ) Ral_DestroyFence( job->fence );
		if ( job->group ) Ral_DestroyBindGroup( job->group );
		if ( job->pipeline ) Ral_DestroyPipeline( job->pipeline );
		if ( job->layout ) Ral_DestroyBindGroupLayout( job->layout );
		if ( job->input ) Ral_DestroyBuffer( job->input );
		if ( job->output ) Ral_DestroyBuffer( job->output );
		free( job );
		*slot = NULL;
		return 0;
	}
	if ( !data ) {
		if ( !Ral_FenceSignaled( job->fence ) ) return 0;
		uint64_t ticks[2];
		if ( job->timer && out->gpuNs && Ral_GetQueryResults( job->timer, 0, 2, ticks, qfalse )
			&& ticks[1] > ticks[0] ) {
			double ns = (ticks[1] - ticks[0]) * (double)vk.timestampPeriodNs;
			if ( ns < 60e9 ) *out->gpuNs = (uint64_t)ns;
		}
		job->submitted = qfalse;
		Ral_DestroyCommandBuffer( job->cmd );
		job->cmd = NULL;
		Ral_ResetFence( job->fence );
		return 1;
	}
	ralTexture_t *texture;
	ralBufferTextureCopy_t region;
	if ( r_lightmapSaturation->value != 1 || !wired_vk_page_region( out->page, &texture, &region ) )
		return -1;
	if ( !job ) {
		*slot = job = calloc( 1, sizeof(*job) );
		if ( !job ) return -1;
		if ( vk.timestampSupported ) {
			ralQueryPoolCreateInfo_t info = { .type=RAL_QUERY_TIMESTAMP, .count=2, .debugName="wired-irradiance" };
			job->timer = Ral_CreateQueryPool( backend, &info );
		}
		ralBindEntry_t entries[2] = {
			{0,RAL_BIND_STORAGE_BUFFER,1,RAL_STAGE_COMPUTE},
			{1,RAL_BIND_STORAGE_BUFFER,1,RAL_STAGE_COMPUTE}
		};
		ralBindGroupLayoutCreateInfo_t lci = { .entries=entries, .numEntries=2, .debugName="light-page" };
		job->layout = Ral_CreateBindGroupLayout( backend, &lci );
		if ( !job->layout ) return -1;
		const ralBindGroupLayout_t *layouts[] = { job->layout };
		ralComputePipelineCreateInfo_t pci = {
			.computeSpirv=wired_page_shader, .computeSpirvSize=sizeof(wired_page_shader),
			.bindGroupLayouts=layouts, .numBindGroupLayouts=1, .debugName="light-page"
		};
		job->pipeline = Ral_CreateComputePipeline( backend, &pci );
		job->fence = Ral_CreateFence( backend );
		ralBufferCreateInfo_t info = {(WIRED_VK_LAYER_BYTES*WIRED_PAGE_LAYERS + WIRED_PAGE_RAW_BYTES), RAL_BUFFER_STORAGE | RAL_BUFFER_TRANSFER_SRC, RAL_MEMORY_DEVICE_LOCAL, "light-page-rgb"};
		job->output = Ral_CreateBuffer( backend, &info );
		if ( !job->pipeline || !job->fence || !job->output ) return -1;
	}
	region.bufferOffset = out->layer*WIRED_VK_LAYER_BYTES;
	qboolean allocate = bytes > job->capacity;
	if ( allocate ) {
		if ( job->group ) Ral_DestroyBindGroup( job->group );
		job->group = NULL;
		if ( job->input ) Ral_DestroyBuffer( job->input );
		ralBufferCreateInfo_t info = {bytes, RAL_BUFFER_STORAGE, RAL_MEMORY_HOST_COHERENT, "light-page-world"};
		job->input = Ral_CreateBuffer( backend, &info );
		if ( !job->input ) return -1;
		ralBindingValue_t values[2] = {
			{.binding=0,.type=RAL_BIND_STORAGE_BUFFER,.buffer=job->input,.bufferRange=bytes},
			{.binding=1,.type=RAL_BIND_STORAGE_BUFFER,.buffer=job->output,.bufferRange=(WIRED_VK_LAYER_BYTES*WIRED_PAGE_LAYERS + WIRED_PAGE_RAW_BYTES)}
		};
		ralBindGroupCreateInfo_t group = { .layout=job->layout,.values=values,.numValues=2,.debugName="light-page" };
		job->group = Ral_CreateBindGroup( backend, &group );
		if ( !job->group ) return -1;
		job->capacity = bytes;
	}
	if ( !out->reuse ) {
		byte *mapped = Ral_MapBuffer( job->input );
		if ( !mapped ) return -1;
		if ( out->firstRow ) {
			((float *)mapped)[6] = out->firstRow;
		} else if ( allocate ) {
			memcpy( mapped, data, bytes );
		} else {
			// The BVH and ambient probes are immutable for the world's lifetime.
			memcpy( mapped, data, out->immutableBegin );
			memcpy( mapped+out->immutableEnd, (const byte *)data+out->immutableEnd,
				bytes-out->immutableEnd );
		}
		float *words = (float *)mapped;
		int footer = (int)words[3]*4;
		words[footer+7] = (region.imageRect.width-128)/2;
		words[footer+11] = region.bufferOffset/4;
		Ral_UnmapBuffer( job->input );
	}
	job->cmd = Ral_AcquireBegunCommandBuffer( backend, RAL_QUEUE_GRAPHICS );
	if ( !job->cmd ) return -1;
	if ( job->timer ) {
		Ral_CmdResetQueryPool( job->cmd, job->timer, 0, 2 );
		Ral_CmdWriteTimestamp( job->cmd, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT, job->timer, 0 );
	}
	if ( !out->reuse ) {
		ralBufferTransition_t output = {
			.buffer = job->output, .size = Ral_GetBufferSize( job->output ),
			.before = { job->copied ? RAL_RESOURCE_USAGE_COPY_SOURCE : RAL_RESOURCE_USAGE_UNDEFINED, 0 },
			.after = { RAL_RESOURCE_USAGE_STORAGE_READ_WRITE, RAL_STAGE_COMPUTE },
			.sourceQueue = RAL_QUEUE_GRAPHICS, .destinationQueue = RAL_QUEUE_GRAPHICS
		};
		ralResourceTransitionBatch_t batch = { .bufferTransitions = &output, .bufferTransitionCount = 1 };
		if ( Ral_CmdTransitionResources( job->cmd, &batch ) != ralSuccess ) return -1;
		Ral_CmdBindPipeline( job->cmd, job->pipeline );
		Ral_CmdBindBindGroup( job->cmd, 0, job->group );
		int groups = (region.imageRect.width+7)/8;
		// Only the final strip extends into the bottom guard band.
		int rows = out->publish ? region.imageRect.height - out->firstRow : out->rows;
		Ral_CmdDispatch( job->cmd, groups,(rows+7)/8,1 );
		output.before = output.after;
		output.after = (ralResourceState_t){ RAL_RESOURCE_USAGE_COPY_SOURCE, 0 };
		if ( Ral_CmdTransitionResources( job->cmd, &batch ) != ralSuccess ) return -1;
	}
	if ( out->publish && !vk_ral_copy_buffer_to_texture_exact( job->cmd, job->output, texture, qtrue, 1, &region ) )
		return -1;
	if ( job->timer ) Ral_CmdWriteTimestamp( job->cmd, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, job->timer, 1 );
	Ral_EndCommandBuffer( job->cmd );
	ralSubmitInfo_t submit = { .commandBuffers=&job->cmd,.numCommandBuffers=1,.signalFence=job->fence };
	if ( Ral_Submit( backend, RAL_QUEUE_GRAPHICS, &submit ) != ralSuccess ) return -1;
	job->copied = job->submitted = qtrue;
	return 0;
}
