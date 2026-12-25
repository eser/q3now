// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "render_material_stage_gpu.h"
#include "render_wave.h"

static float wired_emission_wave( const ralMaterialSourceWave_t *wave, double seconds )
{
	double tick = (wave->phase + seconds*wave->frequency)*1024.;
	if ( !(tick >= -0x1p63 && tick < 0x1p63) ) return 1;
	float value = wired_wave_sample( wave->function, (unsigned)(int64_t)tick & 1023u );
	return fminf(1, fmaxf(0, wave->base + value*wave->amplitude));
}

static void wired_emission_frame( const renderSubmissionState_t *state, wiredLightCache_t *cache,
		qhandle_t handle, float rgb[3] )
{
	renderTextureSnapshot_t t;
	if ( !RenderSubmission_TextureSnapshot(state,handle,&t) || !t.ready || !t.rgba8 ||
		 !t.width || !t.height ) return;
	unsigned slot = (unsigned)handle % ARRAY_LEN(cache->frameMeans);
	if ( cache->frameMeans[slot].handle != handle || cache->frameMeans[slot].generation != t.generation ) {
		wired_diffuse_mean( t.rgba8, t.width, t.height, t.srgb, cache->frameMeans[slot].rgb );
		cache->frameMeans[slot].handle = handle;
		cache->frameMeans[slot].generation = t.generation;
	}
	VectorCopy( cache->frameMeans[slot].rgb, rgb );
}

// Approximate a layered shader by the mean of its modulated stages.
// Leave authored radiance unchanged for materials without animated stages.
static void wired_emission_modulate( const renderSubmissionState_t *state, wiredLightCache_t *cache,
		const renderMaterialSnapshot_t *m, double seconds, const refEntity_t *entity, float rgb[3] )
{
	float sum[3] = {0};
	int count = 0;
	for ( unsigned i = 0; i < m->stageCount; ++i ) {
		const renderMaterialStageSnapshot_t *s = m->stages+i;
		qboolean tint = entity && (s->rgbGen == RAL_MATERIAL_COLOR_ENTITY ||
			s->rgbGen == RAL_MATERIAL_COLOR_ONE_MINUS_ENTITY);
		if ( s->animationFrameCount < 2 && s->rgbGen != RAL_MATERIAL_COLOR_WAVE &&
			s->alphaGen != RAL_MATERIAL_ALPHA_WAVE && !tint ) continue;
		float frame[3] = {1,1,1}, gain = 1;
		if ( s->animationFrameCount > 1 )
			wired_emission_frame( state, cache, wired_stage_image(s,seconds), frame );
		if ( s->rgbGen == RAL_MATERIAL_COLOR_WAVE ) gain *= wired_emission_wave(&s->rgbWave,seconds);
		if ( s->alphaGen == RAL_MATERIAL_ALPHA_WAVE ) gain *= wired_emission_wave(&s->alphaWave,seconds);
		for ( int c = 0; c < 3; ++c ) {
			if ( tint ) {
				float channel = entity->shader.rgba[c]/255.f;
				frame[c] *= s->rgbGen == RAL_MATERIAL_COLOR_ENTITY ? channel : 1-channel;
			}
			sum[c] += gain*frame[c];
		}
		++count;
	}
	if ( count ) for ( int c = 0; c < 3; ++c ) rgb[c] *= sum[c]/count;
}

static qboolean wired_entity_emission( const renderSubmissionState_t *state, wiredLightCache_t *cache,
		const refEntity_t *entity, qhandle_t handle, double seconds, wiredMovingLight_t *out )
{
	uint32_t index;
	if ( !RenderSubmission_MaterialIndex(state,handle,&index) ) return qfalse;
	const renderMaterialRecord_t *record = state->materials+index;
	const renderMaterialSnapshot_t *m = &record->snapshot;
	const renderMaterialLighting_t *l = &m->lighting;
	if ( l->ready ) {
		for ( int c = 0; c < 3; ++c ) out->flux[c] = l->emissionRadianceQ16[c]/(float)RAL_LIGHT_Q16_ONE;
		out->range = l->emissiveInfluenceRangeQ16/(float)RAL_LIGHT_Q16_ONE;
		out->proxy = l->emissiveExplicitProxyAuthority;
	} else if ( record->surfaceLight > 0 ) {
		float scale = fminf(record->surfaceLight,1e6f)/256.f;
		float rgb[3] = {1,1,1};
		if ( !wired_emitter_frames(m) ) {
			if ( state->lightDiffuse ) state->lightDiffuse(record->name,rgb,&cache->diffuse[index+1]);
			else wired_emission_frame(state,cache,handle,rgb);
		}
		VectorScale( rgb, scale, out->flux );
		out->range = 256;
		out->proxy = qfalse;
	} else return qfalse;
	if ( !(out->range > 0) ) return qfalse;
	wired_emission_modulate( state, cache, m, seconds, entity, out->flux );
	if ( !(out->flux[0]+out->flux[1]+out->flux[2] > 0) ) return qfalse;
	VectorCopy( entity->origin, out->position );
	float radius = entity->reType == RT_SPRITE && entity->radius > 0 ? fminf(entity->radius,256) : 8;
	out->area = 3.14159265f*radius*radius;
	VectorScale( out->flux, radius*radius, out->flux );
	return qtrue;
}

static int wired_scene_emitters( const renderSubmissionState_t *state, wiredLightCache_t *cache,
		double seconds, wiredMovingLight_t *next )
{
	int count = 0;
	for ( unsigned i = 0; i < state->entityCount && count < WIRED_LIGHT_MOVERS; ++i ) {
		const refEntity_t *e = &state->entities[i].entity;
		if ( e->reType != RT_MODEL && e->reType != RT_SPRITE ) continue;
		double time = seconds;
		if ( !(state->waveTimeOverride && state->waveTimeOverride->value > 0) && isfinite(e->shaderTime.f) )
			time -= e->shaderTime.f;
		if ( e->customShader ) {
			if ( wired_entity_emission(state,cache,e,e->customShader,time,next+count) )
				next[count++].owner = i+1;
			continue;
		}
		renderModelSnapshot_t model;
		if ( e->reType != RT_MODEL ) continue;
		if ( state->lightModelSnapshot ? !state->lightModelSnapshot(e->hModel,&model)
			: !RenderSubmission_ModelSnapshot(state,e->hModel,&model) ) continue;
		for ( unsigned j = 0; j < model.batchCount; ++j ) {
			const renderModelBatch_t *b = model.batches+j;
			if ( !wired_model_surface_selected(&model,e,j) ) continue;
			qhandle_t material = RenderSubmission_EntityBatchMaterial(state,state->entities+i,b);
			if ( !wired_entity_emission(state,cache,e,material,time,next+count) ) continue;
			// Approximate the emitting batch centre in world space. Brush
			// vertices can be far from the mover's pivot.
			if ( b->vertexCount && b->firstVertex < model.vertexCount &&
				b->vertexCount <= model.vertexCount-b->firstVertex && model.ready ) {
				float local[3] = {0};
				unsigned frame = (unsigned)e->frame < model.frameCount ? e->frame : 0;
				unsigned old = (unsigned)e->oldframe < model.frameCount ? e->oldframe : frame;
				unsigned samples = b->vertexCount < 8 ? b->vertexCount : 8;
				for ( unsigned s = 0; s < samples; ++s ) {
					float xyz[3];
					wired_model_lerp(&model,frame,old,fminf(1,fmaxf(0,e->backlerp)),b->firstVertex+s*b->vertexCount/samples,xyz,NULL);
					VectorMA( local, 1.f/samples, xyz, local );
				}
				for ( int k = 0; k < 3; ++k )
					VectorMA( next[count].position, local[k], e->axis[k], next[count].position );
			}
			next[count++].owner = i+1;
			break;
		}
	}
	// The scene renderer already shades the direct component of point lights.
	for ( unsigned i = 0; i < state->lightCount && count < WIRED_LIGHT_MOVERS; ++i ) {
		const renderLightCommand_t *l = state->lights+i;
		if ( l->authoredEmissive || l->hasEnd || l->coneCode || !(l->sourceFlags & RAL_LIGHT_CONTRIBUTE_DIRECT)
			|| !(l->intensity > 0) || !isfinite(l->intensity) ) continue;
		wiredMovingLight_t *m = next+count;
		m->proxy = qtrue;
		m->range = fminf(4096,l->intensity);
		m->area = 256;
		VectorCopy( l->origin, m->position );
		for ( int c = 0; c < 3; ++c ) m->flux[c] = fmaxf(0,l->color[c])*m->range*m->range/16;
		if ( m->flux[0]+m->flux[1]+m->flux[2] > 0 ) ++count;
	}
	return count;
}

// Only sources whose first segment reaches the box can cast a long
// shadow. Subsequent diffuse segments are bounded by 257 units each.
static void wired_box_invalidate( renderSubmissionWorldSlot_t *slot, const wiredLightBox_t *box )
{
	wiredLightCache_t *cache = slot->lightCache;
	const float *center = box->center.v;
	float radius = sqrtf(center[3]), range = 0;
	for ( int i = 0; i < cache->count; ++i ) {
		float d[3], reach = sqrtf(1024.f*cache->lights[i].power);
		VectorSubtract( center, cache->lights[i].pos, d );
		if ( DotProduct(d,d) <= (reach+radius)*(reach+radius) ) range = fmaxf(range,reach);
	}
	for ( int i = 0; i < cache->emitterCount; ++i ) {
		const wiredPageWord_t *p = cache->words+cache->bounceStart+3*i;
		float d[3], reach = sqrtf(p[1].v[3]);
		VectorSubtract( center, p[0].v, d );
		if ( DotProduct(d,d) <= (reach+radius)*(reach+radius) ) range = fmaxf(range,reach);
	}
	for ( int i = 0; i < cache->moverCount; ++i ) range = fmaxf(range,cache->movers[i].range);
	wired_light_invalidate_range(slot,center,radius+range);
}

int wired_light_model_samples( const renderSubmissionWorldSlot_t *slot, unsigned entityIndex )
{
	const wiredLightCache_t *cache = slot->lightCache;
	if ( cache ) for ( int i = 0; i < cache->boxCount; ++i )
		if ( cache->meshes[i].owner == entityIndex+1 ) return cache->meshes[i].sampleCount;
	return 0;
}

// Each stratum carries its share of the total area. Use the local position
// within the face and a golden-ratio sequence for the two barycentric axes.
static void wired_model_surface_samples( wiredLightMesh_t *mesh, const renderModelSnapshot_t *model )
{
	double share = mesh->faces[mesh->faceCount-1].cumulative/mesh->sampleCount;
	int first = 0;
	for ( int i = 0; i < mesh->sampleCount; ++i ) {
		double target = (i+.5)*share;
		int end = mesh->faceCount-1;
		while ( first < end ) {
			int mid = (first+end)/2;
			if ( mesh->faces[mid].cumulative < target ) first = mid+1;
			else end = mid;
		}
		const wiredModelFace_t *face = mesh->faces+first;
		const wiredPageWord_t *p = mesh->tree+face->leaf;
		double start = first ? face[-1].cumulative : 0;
		double area = face->cumulative-start;
		float u = area <= share ? 2.f/3.f : sqrtf((target-start)/area);
		float v = area <= share ? .5f : fmodf(.25f+i*.618034f,1.f);
		float b = u*(1-v), c = u*v;
		wiredModelSample_t *s = mesh->samples+i;
		*s = (wiredModelSample_t){0};
		s->batch = (unsigned)p[1].v[3];
		s->area = share;
		CrossProduct(p[1].v,p[2].v,s->normal);
		float invLength = 1.f/sqrtf(DotProduct(s->normal,s->normal));
		VectorScale(s->normal,invLength,s->normal);
		VectorMA(p[0].v,b,p[1].v,s->position);
		VectorMA(s->position,c,p[2].v,s->position);
		if ( model->texCoords ) {
			const unsigned *idx = model->indices+face->first;
			for ( int j = 0; j < 2; ++j ) {
				const float *uv = model->texCoords+j;
				s->uv[j] = (1-u)*uv[2*idx[0]]+b*uv[2*idx[1]]+c*uv[2*idx[2]];
			}
			s->textured = isfinite(s->uv[0]) && isfinite(s->uv[1]);
		}
	}
}

// Resolve overrides on every sample tick. A skin can change while the
// geometry and bone pose are unchanged. Reuse the world diffuse mip cache.
static qboolean wired_model_albedo( const renderSubmissionState_t *state, wiredLightCache_t *cache,
		const renderEntityCommand_t *cmd, wiredLightMesh_t *mesh, wiredModelSample_t *samples, int count )
{
	qboolean changed = mesh->sampleCount != count || mesh->samples != samples;
	mesh->sampleCount = count;
	mesh->samples = samples;
	if ( !count ) return changed;
	renderModelSnapshot_t model;
	qboolean ready = state->lightModelSnapshot ? state->lightModelSnapshot(cmd->entity.hModel,&model) :
		RenderSubmission_ModelSnapshot(state,cmd->entity.hModel,&model);
	if ( !ready ) {
		mesh->sampleCount = 0;
		return qtrue;
	}
	if ( changed ) wired_model_surface_samples(mesh,&model);
	for ( int i = 0; i < mesh->sampleCount; ++i ) {
		wiredModelSample_t *s = mesh->samples+i;
		float rgb[3] = {0};
		if ( s->batch < model.batchCount ) {
			const renderModelBatch_t *batch = model.batches+s->batch;
			qhandle_t handle = RenderSubmission_EntityBatchMaterial(state,cmd,batch);
			unsigned material = wired_page_material(state,cache,handle);
			const wiredDiffuseMap_t *map = cache->diffuse+material;
			if ( s->textured && map->width ) wired_diffuse_sample(map,s->uv,rgb);
			else { VectorCopy(cache->reflectance[material],rgb); }
		}
		for ( int c = 0; c < 3; ++c ) rgb[c] = fminf(1,fmaxf(0,rgb[c]));
		if ( memcmp(s->rho,rgb,sizeof(rgb)) ) {
			VectorCopy(rgb,s->rho);
			changed = qtrue;
		}
	}
	return changed;
}

static qboolean wired_update_boxes( renderSubmissionState_t *state, renderSubmissionWorldSlot_t *slot )
{
	wiredLightCache_t *cache = slot->lightCache;
	int count = 0, triangles = 0;
	cache->meshWords = 0;
	qboolean changed = qfalse;
	if ( cache->links && (!state->lightCacheOcclusion || state->lightCacheOcclusion->integer) ) {
		for ( unsigned i = 0; i < state->entityCount && count < WIRED_LIGHT_OCCLUDERS; ++i ) {
			wiredLightBox_t box;
			wiredLightMesh_t *mesh = cache->meshes+count;
			wiredLightPose_t previous = mesh->pose;
			unsigned owner = mesh->owner;
			if ( !wired_box_model(state,state->entities+i,&box,mesh,WIRED_LIGHT_TRIANGLES-triangles) ) continue;
			mesh->owner = i+1;
			if ( mesh->tree ) mesh->tree[1].v[3] = (float)mesh->owner;
			triangles += mesh->triangles;
			cache->meshWords += mesh->words;
			wiredLightBox_t *old = cache->boxes+count;
			if ( count >= cache->boxCount || owner != mesh->owner || memcmp(old,&box,sizeof(box)) ||
				memcmp(&previous,&mesh->pose,sizeof(previous)) ) {
				if ( count < cache->boxCount ) wired_box_invalidate(slot,old);
				wired_box_invalidate(slot,&box);
				*old = box;
				changed = qtrue;
			}
			++count;
		}
	}
	for ( int i = count; i < cache->boxCount; ++i ) {
		wired_box_invalidate(slot,cache->boxes+i);
		free(cache->meshes[i].tree);
		free(cache->meshes[i].faces);
		cache->meshes[i] = (wiredLightMesh_t){0};
		changed = qtrue;
	}
	cache->boxCount = count;
	// Reserve one stratum per valid mesh. Round cumulative shares of the
	// remainder so the sum stays within budget even for many small meshes.
	int active = 0, demand = 0, used = 0, assigned = 0;
	if ( cache->modelBudget && (!state->lightCacheModelBounce || state->lightCacheModelBounce->integer) ) {
		for ( int i = 0; i < count; ++i ) {
			int n = cache->meshes[i].demand;
			if ( n ) { ++active; demand += n-1; }
		}
	}
	int extra = cache->modelBudget-active;
	if ( extra > demand ) extra = demand;
	int cumulative = 0;
	for ( int i = 0; i < count; ++i ) {
		wiredLightMesh_t *mesh = cache->meshes+i;
		int n = 0;
		if ( active && mesh->demand ) {
			cumulative += mesh->demand-1;
			int next = demand ? (cumulative*extra+demand/2)/demand : 0;
			n = 1+next-assigned;
			assigned = next;
		}
		if ( wired_model_albedo(state,cache,state->entities+mesh->owner-1,mesh,
				n ? cache->modelSamples+used : NULL,n) ) {
			wired_box_invalidate(slot,cache->boxes+i);
			changed = qtrue;
		}
		used += n;
	}
	if ( count && state->pageLog && !cache->boxesReported ) {
		state->pageLog(SEV_INFO,"light-cache: dynamic occluders=%d triangles=%d\n",count,triangles);
		cache->boxesReported = qtrue;
	}
	return changed;
}

static void wired_light_dynamic( renderSubmissionState_t *state, renderSubmissionWorldSlot_t *slot, int time )
{
	wiredLightCache_t *cache = slot->lightCache;
	// Coalesce changes while visible pages finish. Never restart a partial
	// GPU strip or wait for invisible pages that cannot be scheduled.
	if ( cache->sampled && (unsigned)time-(unsigned)cache->dynamicTime < 50 ) return;
	if ( cache->inFlight ) return;
	for ( int i = 0; i < 4; ++i )
		if ( !cache->failed && cache->flights[i].nextRow && cache->flights[i].revision == cache->revision ) return;
	if ( cache->pending ) for ( unsigned i = 0; i < cache->world->batchCount; ++i ) {
		const renderWorldBatch_t *b = cache->world->batches+i;
		if ( b->visible && !b->sky && !b->noDraw && b->lightmapIndex >= 0 &&
			b->lightmapIndex < cache->map->numLightmapPages && cache->pages[b->lightmapIndex].dirty ) return;
	}
	cache->sampled = qtrue;
	cache->dynamicTime = time;
	float pin = state->waveTimeOverride ? state->waveTimeOverride->value : 0;
	double seconds = pin > 0 && pin <= 86400 ? pin : time*.001;
	int changed = 0;
	for ( int i = 0; i < cache->emitterCount; ++i ) {
		const renderMaterialSnapshot_t *m = &state->materials[cache->emitterMaterial[i]].snapshot;
		wiredPageWord_t *p = cache->words+cache->bounceStart+3*i;
		float rgb[3];
		VectorCopy( cache->emitterBase[i], rgb );
		wired_emission_modulate(state,cache,m,seconds,NULL,rgb);
		if ( !memcmp(rgb,p[2].v,sizeof(rgb)) ) continue;
		VectorCopy( rgb, p[2].v );
		wired_light_invalidate_range(slot,p[0].v,sqrtf(p[1].v[3]));
		++changed;
	}
	qboolean occlusion = wired_update_boxes(state,slot);
	if ( changed || occlusion ) {
		if ( cache->links ) wired_light_propagate(cache);
		else wired_page_bounces(cache);
	}
	wiredMovingLight_t next[WIRED_LIGHT_MOVERS] = {0};
	int count = cache->trackEmission ? wired_scene_emitters(state,cache,seconds,next) : 0;
	qboolean moved = qfalse;
	for ( int i = 0; i < count || i < cache->moverCount; ++i ) {
		wiredMovingLight_t *old = cache->movers+i;
		if ( i < count && i < cache->moverCount && !memcmp(old,next+i,sizeof(*old)) ) continue;
		if ( i < cache->moverCount ) wired_light_invalidate_range(slot,old->position,old->range);
		if ( i < count ) wired_light_invalidate_range(slot,next[i].position,next[i].range);
		*old = next[i];
		moved = qtrue;
	}
	if ( moved || occlusion || (changed && cache->meshWords) ) {
		cache->moverCount = count;
		wired_moving_paths(cache);
	}
	if ( state->pageLog && cache->modelPatches[0] && !cache->modelReported ) {
		int total = 0, peak = 0;
		for ( int i = 0; i < cache->boxCount; ++i ) {
			int n = cache->meshes[i].sampleCount;
			total += n;
			if ( n > peak ) peak = n;
		}
		state->pageLog(SEV_INFO,"light-cache: model bounce patches=%d samples=%d peak=%d budget=%d exchange=%d,%d,%d\n",
			cache->modelPatches[0],total,peak,cache->modelBudget,
			cache->modelPatches[1],cache->modelPatches[2],cache->modelPatches[3]);
		cache->modelReported = qtrue;
	}
	if ( state->pageLog && ((changed && !cache->animationReported) || (count && !cache->dynamicReported)) ) {
		state->pageLog(SEV_INFO,"light-cache: dynamic sources=%d animated samples=%d\n",count,changed);
		if ( count ) cache->dynamicReported = qtrue;
		if ( changed ) cache->animationReported = qtrue;
	}
}
