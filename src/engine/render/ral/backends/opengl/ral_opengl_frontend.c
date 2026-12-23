// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "ral_opengl_frontend.h"

#include <limits.h>
#include <math.h>
#include <string.h>

#define PLAN_FNV_OFFSET UINT64_C(1469598103934665603)
#define PLAN_FNV_PRIME UINT64_C(1099511628211)

static uint64_t HashU64( uint64_t digest, uint64_t value ) {
	for ( uint32_t i = 0u; i < 8u; ++i ) {
		digest ^= ( value >> ( i * 8u ) ) & 0xffu;
		digest *= PLAN_FNV_PRIME;
	}
	return digest;
}

static qboolean AddU32( uint32_t *value, uint32_t amount ) {
	if ( !value || amount > UINT32_MAX - *value ) return qfalse;
	*value += amount;
	return qtrue;
}

static qboolean MaterialReady( const renderSubmissionState_t *frontend,
		qhandle_t handle, const renderMaterialSnapshot_t **out ) {
	const renderMaterialSnapshot_t *snapshot = RenderSubmission_MaterialSnapshotView( frontend, handle );
	if ( !snapshot || !snapshot->ready || !snapshot->rgba8 || !snapshot->byteCount
			|| !snapshot->width || !snapshot->height ) return qfalse;
	if ( out ) *out = snapshot;
	return qtrue;
}

static qboolean ReceiptValid( const ralOpenGlFrontendPlanReceipt_t *receipt ) {
	return receipt
		&& receipt->schemaVersion == RAL_OPENGL_FRONTEND_SCHEMA_VERSION
		&& receipt->backendType == RAL_BACKEND_OPENGL
		&& receipt->coreGeneration != 0u
		&& receipt->coreGeneration != UINT64_MAX
		&& receipt->planGeneration != 0u
		&& receipt->planGeneration != UINT64_MAX
		&& receipt->frontendOwnerGeneration != 0u
		&& receipt->frontendFrameGeneration != 0u
		&& receipt->frontendFrameDigest != 0u
		&& receipt->loweringDigest != 0u
		&& receipt->unresolvedCount == 0u
		&& receipt->fallbackCount == 0u
		&& receipt->fatalCount == 0u
		&& receipt->ready == qtrue;
}

qboolean RalOpenGl_FrontendPlanReceiptExact(
		const ralOpenGlFrontendPlanReceipt_t *a,
		const ralOpenGlFrontendPlanReceipt_t *b ) {
	return ReceiptValid( a ) && ReceiptValid( b )
		&& !memcmp( a, b, sizeof( *a ) );
}

static qboolean wired_gl_world_material_ready( const renderSubmissionState_t *frontend,
		qhandle_t handle, qhandle_t *ready ) {
	if ( handle <= 0 ) return qfalse;
	qhandle_t *slot = &ready[(unsigned)handle & 255u];
	if ( *slot == handle ) return qtrue;
	if ( !MaterialReady( frontend, handle, NULL ) ) return qfalse;
	*slot = handle;
	return qtrue;
}

qboolean RalOpenGl_FrontendPlanBuild(
		const ralOpenGlCoreReceipt_t *coreReceipt,
		const renderSubmissionState_t *frontend,
		const renderSubmissionReceipt_t *submission, uint64_t planGeneration,
		const renderEffectDecalPool_t *effectDecalPool,
		const renderEffectDecalPoolReceipt_t *effectDecalPoolReceipt,
		const renderEffectBeamPool_t *effectBeamPool,
		const renderEffectBeamPoolReceipt_t *effectBeamPoolReceipt,
		ralOpenGlFrontendPlanReceipt_t *outReceipt ) {
	ralOpenGlFrontendPlanReceipt_t candidate;
	renderWorldSnapshot_t world;
	const renderEntityCommand_t *entities;
	const renderUiPrimitive_t *ui;
	const renderPolyCommand_t *polygons;
	const polyVert_t *polyVertices;
	const renderLightCommand_t *lights;
	renderEffectPrimitiveSnapshot_t effectPrimitives;
	const spriteDesc_t *effectSprites;
	const emitterDesc_t *effectEmitters;
	const decalDesc_t *effectDecals;
	const renderEffectRibbonCommand_t *effectRibbons;
	const ribbonPoint_t *effectRibbonPoints;
	const beamDesc_t *effectBeams;
	uint32_t polygonCommandCount = 0u, polyVertexCount = 0u, lightCount = 0u;
	uint32_t entityCount = 0u, uiCount = 0u;
	uint32_t excludedTemporalEntityCount = 0u, excludedLocalIrradianceEntityCount = 0u;
	if ( !coreReceipt || !frontend || !submission || !outReceipt
			|| !RalOpenGl_CoreReceiptExact( coreReceipt, coreReceipt )
			|| !RenderSubmission_ReceiptExact( submission, submission )
			|| planGeneration == 0u || planGeneration == UINT64_MAX
			|| !frontend->initialized || frontend->frameOpen
			|| frontend->frameSealed != qtrue
			|| frontend->ownerGeneration != submission->ownerGeneration
			|| frontend->assetDigest != submission->assetDigest
			|| frontend->materialDigest != submission->materialDigest
			|| frontend->modelDigest != submission->modelDigest
			|| frontend->worldDigest != submission->worldDigest
			|| frontend->sceneDigest != submission->sceneDigest
			|| frontend->uiDigest != submission->uiDigest
			|| RenderSubmission_FrameDigest( frontend )
				!= submission->frameDigest
			|| frontend->entityCount != submission->entityCount
			|| frontend->temporalEntityCount != submission->temporalEntityCount
			|| frontend->localIrradianceEntityCount != submission->localIrradianceEntityCount
			|| frontend->polygonCount != submission->polygonCount
			|| frontend->lightCount != submission->lightCount
			|| frontend->uiPrimitiveCount != submission->uiPrimitiveCount
			|| ( ( effectDecalPool || effectDecalPoolReceipt )
				&& ( !effectDecalPool || !effectDecalPoolReceipt
					|| effectDecalPoolReceipt->frameGeneration != planGeneration
					|| !RenderEffectDecalPool_ReceiptExact( effectDecalPool,
						effectDecalPoolReceipt ) ) )
			|| ( ( effectBeamPool || effectBeamPoolReceipt )
				&& ( !effectBeamPool || !effectBeamPoolReceipt
					|| effectBeamPoolReceipt->frameGeneration != planGeneration
					|| !RenderEffectBeamPool_ReceiptExact( effectBeamPool,
						effectBeamPoolReceipt ) ) ) ) return qfalse;
	memset( &candidate, 0, sizeof( candidate ) );
	candidate.schemaVersion = RAL_OPENGL_FRONTEND_SCHEMA_VERSION;
	candidate.backendType = RAL_BACKEND_OPENGL;
	candidate.coreGeneration = coreReceipt->generation;
	candidate.planGeneration = planGeneration;
	candidate.frontendOwnerGeneration = submission->ownerGeneration;
	candidate.frontendFrameGeneration = submission->frameGeneration;
	candidate.frontendFrameDigest = submission->frameDigest;
	candidate.submittedPolygonCount = submission->polygonCount;
	candidate.submittedLightCount = submission->lightCount;
	for ( uint32_t i = 0u; i < frontend->materialCount; ++i ) {
		if ( frontend->materials[i].snapshot.noDraw && !frontend->materials[i].snapshot.rgba8 ) continue;
		if ( frontend->materials[i].snapshot.ready != qtrue
				|| !frontend->materials[i].snapshot.rgba8 ) candidate.unresolvedCount++;
		else candidate.loweredMaterialCount++;
	}
	if ( candidate.loweredMaterialCount != submission->resolvedMaterialCount )
		candidate.unresolvedCount++;
	if ( submission->worldLoaded && submission->sceneRendered ) {
		if ( !RenderSubmission_WorldSnapshot( frontend, &world ) ) {
			candidate.unresolvedCount++;
		} else if ( !( world.rdflags & RDF_NOWORLDMODEL ) ) {
			candidate.loweredWorldVertexCount = world.vertexCount;
			candidate.loweredWorldIndexCount = world.indexCount;
			candidate.loweredWorldBatchCount = world.batchCount;
			candidate.patchWorldBatchCount = world.patchBatchCount;
			/* A sealed frame cannot change a validated material. Cache positive
			 * results only, and compare the full handle on every hit. */
			qhandle_t ready[256] = { 0 };
			for ( uint32_t i = 0u; i < world.batchCount; ++i ) {
				const renderWorldBatch_t *batch = &world.batches[i];
				if ( batch->noDraw ) continue;
				if ( wired_gl_world_material_ready( frontend, batch->baseMaterial, ready ) )
					candidate.texturedWorldBatchCount++;
				else candidate.unresolvedCount++;
				if ( batch->lightmapMaterial > 0 ) {
					if ( wired_gl_world_material_ready( frontend, batch->lightmapMaterial, ready ) )
						candidate.lightmappedWorldBatchCount++;
					else candidate.unresolvedCount++;
				}
			}
		}
	}
	entities = RenderSubmission_EntityCommands( frontend, &entityCount );
	if ( entityCount != submission->entityCount
			|| ( entityCount && !entities ) ) candidate.unresolvedCount++;
	for ( uint32_t i = 0u; entities && i < entityCount; ++i ) {
		const refEntity_t *entity = &entities[i].entity;
		/* Excluded entities still account for their submitted temporal / local-irradiance records. */
		if ( !RalOpenGl_EntityInPrimaryView( entity ) ) {
			if ( entities[i].hasTemporal ) excludedTemporalEntityCount++;
			if ( entities[i].hasLocalIrradiance ) excludedLocalIrradianceEntityCount++;
			continue;
		}
		if ( entities[i].hasTemporal ) candidate.loweredTemporalEntityCount++;
		if ( entities[i].hasLocalIrradiance ) {
			if ( !Ral_IrradianceEntitySampleReceiptValid( &entities[i].localIrradiance )
					|| !Ral_LightingCompositionReceiptValid( &entities[i].lightingComposition )
					|| entities[i].lightingComposition.diffuseAuthority
						!= RAL_LIGHTING_DIFFUSE_AUTHORITY_LOCAL_SH )
				candidate.unresolvedCount++;
			else candidate.loweredLocalIrradianceEntityCount++;
		}
		if ( entity->reType == RT_MODEL ) {
			renderModelSnapshot_t model;
			if ( entity->hModel == 0 ) {
				if ( !MaterialReady( frontend, entity->customShader, NULL )
						|| !AddU32( &candidate.loweredEntityIndexCount, 36u )
						|| !AddU32( &candidate.loweredEntityBatchCount, 1u ) )
					candidate.unresolvedCount++;
				else candidate.loweredPrimitiveEntityCount++;
				continue;
			}
			if ( entity->hModel <= 0 || !RenderSubmission_ModelSnapshot( frontend,
					entity->hModel, &model ) || !model.ready || !model.frameCount
					|| entity->frame < 0 || entity->oldframe < 0
					|| (uint32_t)entity->frame >= model.frameCount
					|| (uint32_t)entity->oldframe >= model.frameCount
					|| !isfinite( entity->backlerp ) || entity->backlerp < 0.0f
					|| entity->backlerp > 1.0f ) {
				candidate.unresolvedCount++; continue;
			}
			for ( uint32_t batch = 0u; batch < model.batchCount; ++batch ) {
				if ( !wired_model_surface_selected( &model, entity, batch ) ) continue;
				qhandle_t material = RenderSubmission_EntityBatchMaterial(
					frontend, &entities[i], &model.batches[batch] );
				const renderMaterialSnapshot_t *snapshot;
				if ( !MaterialReady( frontend, material, &snapshot ) ) {
					candidate.unresolvedCount++; continue;
				}
				/* A nodraw batch is not drawn (DrawModelEntity), so it is not planned either: the world pass compares the two. */
				if ( snapshot->noDraw )
					continue;
				if ( !AddU32( &candidate.loweredEntityIndexCount, model.batches[batch].indexCount )
						|| !AddU32( &candidate.loweredEntityBatchCount, 1u ) )
					return qfalse;
			}
			candidate.loweredModelEntityCount++;
		} else if ( entity->reType == RT_SPRITE || entity->reType == RT_BEAM ) {
			uint32_t indexCount = entity->reType == RT_SPRITE ? 6u : 36u;
			if ( entity->reType == RT_BEAM ) {
				float x = entity->oldorigin[0] - entity->origin[0];
				float y = entity->oldorigin[1] - entity->origin[1];
				float z = entity->oldorigin[2] - entity->origin[2];
				if ( x * x + y * y + z * z <= 0.00000001f ) {
					candidate.unresolvedCount++; continue;
				}
			}
			if ( !MaterialReady( frontend, entity->customShader, NULL )
					|| !AddU32( &candidate.loweredEntityIndexCount, indexCount )
					|| !AddU32( &candidate.loweredEntityBatchCount, 1u ) )
				candidate.unresolvedCount++;
			else candidate.loweredPrimitiveEntityCount++;
		} else {
			candidate.unresolvedCount++;
		}
	}
	if ( candidate.loweredTemporalEntityCount + excludedTemporalEntityCount != submission->temporalEntityCount )
		candidate.unresolvedCount++;
	if ( candidate.loweredLocalIrradianceEntityCount + excludedLocalIrradianceEntityCount
			!= submission->localIrradianceEntityCount ) candidate.unresolvedCount++;
	ui = RenderSubmission_UiPrimitives( frontend, &uiCount );
	if ( uiCount != submission->uiPrimitiveCount || ( uiCount && !ui ) )
		candidate.unresolvedCount++;
	for ( uint32_t i = 0u; ui && i < uiCount; ++i ) {
		if ( ui[i].kind == RENDER_UI_QUAD && ui[i].material == WIRED_UI_BACKDROP_MATERIAL ) {
			candidate.loweredUiPrimitiveCount++;
			continue;
		}
		const renderMaterialSnapshot_t *material;
		if ( ( ui[i].kind != RENDER_UI_QUAD && ui[i].kind != RENDER_UI_LINE )
				|| !MaterialReady( frontend, ui[i].material, &material ) ) {
			candidate.unresolvedCount++; continue;
		}
		candidate.loweredUiPrimitiveCount++;
		candidate.texturedUiPrimitiveCount++;
		if ( material->msdf ) candidate.msdfUiPrimitiveCount++;
	}
	if ( !RenderSubmission_EffectSnapshots( frontend, &polygons,
			&polygonCommandCount, &polyVertices, &polyVertexCount,
			&lights, &lightCount ) || lightCount != submission->lightCount
			|| ( polygonCommandCount && !polygons )
			|| ( polyVertexCount && !polyVertices )
			|| ( lightCount && !lights ) ) candidate.unresolvedCount++;
	memset( &effectPrimitives, 0, sizeof( effectPrimitives ) );
	if ( !RenderSubmission_EffectPrimitiveSnapshots( frontend,
			&effectPrimitives, &effectSprites, &effectEmitters, &effectDecals,
			&effectRibbons, &effectRibbonPoints, &effectBeams )
			|| ( effectPrimitives.spriteCount && !effectSprites )
			|| ( effectPrimitives.ribbonCount && !effectRibbons )
			|| ( effectPrimitives.ribbonPointCount && !effectRibbonPoints )
			|| effectPrimitives.emitterCount
			|| ( effectPrimitives.decalCount && !effectDecalPool )
			|| ( effectDecalPoolReceipt
				&& effectDecalPoolReceipt->submittedCount
					!= effectPrimitives.decalCount )
			|| ( effectPrimitives.beamCount && !effectBeamPool )
			|| ( effectBeamPoolReceipt
				&& effectBeamPoolReceipt->submittedCount
					!= effectPrimitives.beamCount ) ) {
		candidate.unresolvedCount++;
	} else {
		(void)effectEmitters; (void)effectDecals; (void)effectBeams;
		for ( uint32_t i = 0u; i < effectPrimitives.spriteCount; ++i ) {
			if ( !MaterialReady( frontend, effectSprites[i].shader, NULL )
					|| !AddU32( &candidate.loweredEffectIndexCount, 6u )
					|| !AddU32( &candidate.loweredEffectBatchCount, 1u ) ) {
				candidate.unresolvedCount++; break;
			}
			candidate.loweredEffectSpriteCount++;
		}
		if ( effectDecalPool && effectDecalPool->activeCount ) {
			for ( uint32_t i = 0u; i < RENDER_SUBMISSION_MAX_EFFECT_DECALS; ++i ) {
				const renderEffectDecalSlot_t *slot = &effectDecalPool->slots[i];
				if ( !slot->active ) continue;
				if ( !MaterialReady( frontend, slot->decal.shader, NULL )
						|| !AddU32( &candidate.loweredEffectIndexCount, 6u )
						|| !AddU32( &candidate.loweredEffectBatchCount, 1u ) ) {
					candidate.unresolvedCount++; break;
				}
				candidate.loweredEffectDecalCount++;
			}
			if ( candidate.loweredEffectDecalCount != effectDecalPool->activeCount )
				candidate.unresolvedCount++;
		}
		{
			uint32_t expectedFirstPoint = 0u;
			for ( uint32_t i = 0u; i < effectPrimitives.ribbonCount; ++i ) {
				const renderEffectRibbonCommand_t *ribbon = &effectRibbons[i];
				const uint64_t indexCount = ribbon->pointCount > 1u
					? (uint64_t)( ribbon->pointCount - 1u ) * 6u : 0u;
				if ( ribbon->firstPoint != expectedFirstPoint
						|| ribbon->pointCount < 2u
						|| expectedFirstPoint
							> effectPrimitives.ribbonPointCount
						|| ribbon->pointCount > effectPrimitives.ribbonPointCount
							- expectedFirstPoint
						|| indexCount > UINT32_MAX
						|| !MaterialReady( frontend, ribbon->material, NULL )
						|| !AddU32( &candidate.loweredEffectIndexCount,
							(uint32_t)indexCount )
						|| !AddU32( &candidate.loweredEffectBatchCount, 1u ) ) {
					candidate.unresolvedCount++; break;
				}
				expectedFirstPoint += ribbon->pointCount;
				candidate.loweredEffectRibbonCount++;
			}
			if ( expectedFirstPoint != effectPrimitives.ribbonPointCount )
				candidate.unresolvedCount++;
		}
		if ( effectBeamPool ) {
			for ( uint32_t i = 0u; i < RENDER_SUBMISSION_MAX_EFFECT_BEAMS; ++i ) {
				const renderEffectBeamSlot_t *slot = &effectBeamPool->slots[i];
				const uint32_t copies = slot->active
					? (uint32_t)slot->beam.axialCopies : 0u;
				if ( !slot->active ) continue;
				if ( copies < 1u || copies > 8u
						|| !MaterialReady( frontend, slot->beam.shader, NULL )
						|| copies > UINT32_MAX / 6u
						|| !AddU32( &candidate.loweredEffectIndexCount,
							copies * 6u )
						|| !AddU32( &candidate.loweredEffectBatchCount, 1u ) ) {
					candidate.unresolvedCount++; break;
				}
				candidate.loweredEffectBeamCount++;
			}
			if ( candidate.loweredEffectBeamCount != effectBeamPool->activeCount )
				candidate.unresolvedCount++;
		}
	}
	{
		qboolean lightsValid = lightCount == submission->lightCount
			&& ( !lightCount || lights );
		for ( uint32_t i = 0u; lightsValid && i < lightCount; ++i ) {
			const renderLightCommand_t *light = &lights[i];
			if ( !isfinite( light->intensity ) || light->intensity <= 0.0f ) {
				lightsValid = qfalse; break;
			}
			for ( uint32_t component = 0u; component < 3u; ++component ) {
				if ( !isfinite( light->origin[component] )
						|| !isfinite( light->color[component] )
						|| light->color[component] < 0.0f
						|| ( light->hasEnd
							&& !isfinite( light->end[component] ) ) ) {
					lightsValid = qfalse; break;
				}
			}
			if ( !lightsValid ) break;
		}
		if ( !lightsValid ) candidate.unresolvedCount++;
		else candidate.loweredLightCount = lightCount;
	}
	{
		uint32_t polygonTotal = 0u, expectedVertex = 0u;
		for ( uint32_t i = 0u; polygons && i < polygonCommandCount; ++i ) {
			const renderPolyCommand_t *polygon = &polygons[i];
			uint64_t vertices, indices;
			if ( polygon->verticesPerPolygon < 3u ) {
				candidate.unresolvedCount++; break;
			}
			vertices = (uint64_t)polygon->verticesPerPolygon
				* polygon->polygonCount;
			indices = (uint64_t)( polygon->verticesPerPolygon - 2u )
				* 3u * polygon->polygonCount;
			if ( polygon->firstVertex != expectedVertex
					|| vertices > polyVertexCount - expectedVertex
					|| indices > UINT32_MAX
					|| !MaterialReady( frontend, polygon->material, NULL )
					|| !AddU32( &polygonTotal, polygon->polygonCount )
					|| !AddU32( &candidate.loweredEffectIndexCount,
						(uint32_t)indices )
					|| !AddU32( &candidate.loweredEffectBatchCount, 1u ) ) {
				candidate.unresolvedCount++; break;
			}
			expectedVertex += (uint32_t)vertices;
		}
		if ( polygonTotal != submission->polygonCount
				|| expectedVertex != polyVertexCount ) candidate.unresolvedCount++;
		else candidate.loweredPolygonCount = polygonTotal;
	}
	if ( candidate.unresolvedCount || candidate.fallbackCount
			|| candidate.fatalCount ) return qfalse;
	candidate.loweringDigest = HashU64( PLAN_FNV_OFFSET,
		candidate.frontendFrameDigest );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		( (uint64_t)candidate.loweredWorldIndexCount << 32u )
		| candidate.loweredEntityIndexCount );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		( (uint64_t)candidate.loweredMaterialCount << 32u )
		| candidate.loweredUiPrimitiveCount );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		( (uint64_t)candidate.loweredPolygonCount << 32u )
		| candidate.loweredLightCount );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		( (uint64_t)candidate.loweredEffectSpriteCount << 32u )
		| candidate.loweredEffectDecalCount );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		( (uint64_t)candidate.loweredEffectRibbonCount << 32u )
		| candidate.loweredEffectBeamCount );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		effectDecalPool ? effectDecalPool->digest : 0u );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		effectBeamPool ? effectBeamPool->digest : 0u );
	candidate.loweringDigest = HashU64( candidate.loweringDigest,
		candidate.loweredLocalIrradianceEntityCount );
	candidate.ready = qtrue;
	if ( !ReceiptValid( &candidate ) ) return qfalse;
	*outReceipt = candidate;
	return qtrue;
}
