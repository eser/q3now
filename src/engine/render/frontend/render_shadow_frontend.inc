// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "render_shadow_fixture.h"

void wired_shadow_register( renderSubmissionState_t *state, const refimport_t *imports, uint64_t storageBytes ) {
	wiredPointShadows_t *s = &state->pointShadows;
	if ( s->imports || !imports->Cvar_Get || !imports->Cvar_CheckRange ) return;
	s->master = imports->Cvar_Get( "r_shadows", "1", CVAR_ARCHIVE );
	if ( !s->master ) return;
	imports->Cvar_CheckRange( s->master, "0", "1", CV_INTEGER );
	s->enabled = imports->Cvar_Get( "r_dlightShadows", "0", CVAR_ARCHIVE );
	if ( !s->enabled ) return;
	imports->Cvar_CheckRange( s->enabled, "0", "1", CV_INTEGER );
	s->budget = imports->Cvar_Get( "r_dlightShadowK", "1", CVAR_ARCHIVE );
	if ( !s->budget ) return;
	imports->Cvar_CheckRange( s->budget, "1", "4", CV_INTEGER );
	s->cull = imports->Cvar_Get( "r_shadowCasterCull", "1", CVAR_ARCHIVE );
	if ( !s->cull ) return;
	imports->Cvar_CheckRange( s->cull, "0", "1", CV_INTEGER );
	s->profile = imports->Cvar_Get( "r_dlightShadowProfile", "0", CVAR_CHEAT );
	if ( !s->profile ) return;
	imports->Cvar_CheckRange( s->profile, "0", "1", CV_INTEGER );
	s->test = imports->Cvar_Get( "r_dlightShadowTest", "0", CVAR_CHEAT );
	if ( !s->test ) return;
	imports->Cvar_CheckRange( s->test, "0", "4096", CV_INTEGER );
	s->testCount = imports->Cvar_Get( "r_dlightShadowTestN", "1", CVAR_CHEAT );
	if ( !s->testCount ) return;
	imports->Cvar_CheckRange( s->testCount, "1", "4", CV_INTEGER );
	s->height = imports->Cvar_Get("r_dlightShadowTestHeight","200",CVAR_CHEAT);
	s->models = imports->Cvar_Get("r_shadowModels","1",CVAR_ARCHIVE);
	s->csm = imports->Cvar_Get("r_csm","1",CVAR_ARCHIVE);
	if (!s->height || !s->models || !s->csm) return;
	imports->Cvar_CheckRange(s->models,"0","1",CV_INTEGER);
	imports->Cvar_CheckRange(s->csm,"0","1",CV_INTEGER);
	s->storageBytes = storageBytes;
	s->imports = imports;
}

/* Upload the immutable opaque mesh once per world. Camera PVS cannot
 * exclude off-screen occluders. The block builder is shared with Vulkan. */
static qboolean wired_shadow_mesh(wiredPointShadows_t *s, const renderWorldSnapshot_t *world,
		uint64_t generation) {
	if (s->world == generation && s->vertices) return qtrue;
	float (*vertices)[4] = malloc(world->vertexCount * sizeof(*vertices));
	uint32_t *indices = malloc(world->indexCount * sizeof(*indices));
	if (!vertices || !indices) {
		free(vertices);
		free(indices);
		return qfalse;
	}
	for (uint32_t i = 0; i < world->vertexCount; ++i) {
		memcpy(vertices[i], world->vertices[i].position, 3*sizeof(float));
		vertices[i][3] = 1;
	}
	uint32_t count = 0;
	for (uint32_t i = 0; i < world->batchCount; ++i) {
		const renderWorldBatch_t *b = world->batches+i;
		if (b->sky || b->noDraw || !b->depthWrite || b->alphaMode != RENDER_ALPHA_OPAQUE) continue;
		if (b->indexCount > world->indexCount-count || b->firstIndex > world->indexCount-b->indexCount ||
				b->indexCount%3) {
			free(vertices);
			free(indices);
			return qfalse;
		}
		memcpy(indices+count,world->indices+b->firstIndex,b->indexCount*sizeof(*indices));
		count += b->indexCount;
	}
	free(s->vertices);
	free(s->indices);
	s->vertices = vertices;
	s->indices = indices;
	s->vertexCount = world->vertexCount;
	s->indexCount = count;
	s->world = generation;
	memset(s->faces,0,sizeof(s->faces));
	memset(&s->cache,0,sizeof(s->cache));
	wired_shadow_build_world(&s->blocks,vertices,indices,count);
	return qtrue;
}

static void wired_shadow_produce(wiredPointShadows_t *s, unsigned slot, const renderLightCommand_t *light) {
	wiredShadowSlot_t *key = &s->cache.slots[slot];
	unsigned dirty = wired_shadow_dirty(key,light->origin,light->intensity);
	for (unsigned f = 0; f < WIRED_SHADOW_FACES; ++f) {
		if (!(dirty & (1u << f))) { ++s->stats.hits; continue; }
		wiredShadowFace_t *face = &s->faces[slot*WIRED_SHADOW_FACES+f];
		wired_shadow_matrix(face->matrix,key->origin,f);
		unsigned runs = wired_shadow_draw_ranges(&s->blocks, s->indexCount,
			key->origin, key->farPlane, f, s->count, s->cull->integer, face->ranges);
		s->stats.draws += runs;
		s->stats.rejected += s->indexCount/3;
		for (unsigned r = 0; r < runs; ++r) {
			unsigned triangles = (face->ranges[r].end-face->ranges[r].first)/3;
			s->stats.triangles += triangles;
			s->stats.rejected -= triangles;
		}
		face->revision = wired_shadow_revision(s);
		++s->stats.faces;
		wired_shadow_commit(key, 1u << f, 0);
	}
}

/* Build a compact stream of selected model surfaces in world space.
 * Include third-person-only bodies. View models never enter the atlas. */
// Consecutive posed batches can be on opposite sides of the map. Bound
// each separately while posing, then merge only the selected draw ranges.
static void wired_shadow_models(renderSubmissionState_t *state, int shells, int *hasShell) {
	unsigned runs[WIRED_SHADOW_LIGHTS * WIRED_SHADOW_FACES] = {0};
	wiredPointShadows_t *s = &state->pointShadows;
	for (unsigned i=0; i<state->entityCount; ++i) {
		const refEntity_t *e = &state->entities[i].entity;
		renderModelSnapshot_t model;
		if (e->renderfx & WIRED_RF_SHADOW_SHELL) {
			*hasShell = 1;
			if (!shells) continue;
		} else if (shells) continue;
		if (e->reType != RT_MODEL || (e->renderfx & (RF_FIRST_PERSON|RF_DEPTHHACK|RF_NOSHADOW))
				|| !RenderSubmission_ModelSnapshot(state,e->hModel,&model) || !model.frameCount
				|| !model.positions || !model.indices || !model.batches) continue;
		unsigned frame = e->frame < 0 ? 0 : (unsigned)e->frame % model.frameCount;
		unsigned old = e->oldframe < 0 ? frame : (unsigned)e->oldframe % model.frameCount;
		for (unsigned b=0; b<model.batchCount; ++b) {
			const renderModelBatch_t *batch = model.batches+b;
			if (!wired_model_surface_selected(&model,e,b) || !batch->indexCount ||
					batch->firstVertex > model.vertexCount || batch->vertexCount > model.vertexCount-batch->firstVertex ||
					batch->firstIndex > model.indexCount || batch->indexCount > model.indexCount-batch->firstIndex ||
					batch->vertexCount > RENDER_SUBMISSION_MAX_WORLD_VERTICES-s->modelVertices ||
					batch->indexCount > RENDER_SUBMISSION_MAX_WORLD_INDICES-s->modelIndices) continue;
			unsigned nv = s->modelVertices+batch->vertexCount, ni = s->modelIndices+batch->indexCount;
			if (nv > s->vertexCapacity) {
				unsigned cap = nv+nv/2;
				void *p = realloc(s->posed,cap*sizeof(*s->posed));
				if (!p) return;
				s->posed = p;
				s->vertexCapacity = cap;
			}
			if (ni > s->indexCapacity) {
				unsigned cap = ni+ni/2;
				void *p = realloc(s->elements,cap*sizeof(*s->elements));
				if (!p) return;
				s->elements = p;
				s->indexCapacity = cap;
			}
			unsigned j;
			for (j=0; j<batch->indexCount; ++j) {
				unsigned local = model.indices[batch->firstIndex+j]-batch->firstVertex;
				if (local >= batch->vertexCount) break;
				s->elements[s->modelIndices+j] = s->modelVertices+local;
			}
			if (j != batch->indexCount) continue;
			wiredShadowBounds_t bounds;
			for (j=0; j<batch->vertexCount; ++j) {
				float p[3], *v = s->posed[s->modelVertices+j];
				wired_model_lerp(&model,frame,old,e->backlerp,batch->firstVertex+j,p,NULL);
				for (unsigned k=0; k<3; ++k)
					v[k] = e->origin[k]+p[0]*e->axis[0][k]+p[1]*e->axis[1][k]+p[2]*e->axis[2][k];
				v[3] = 1;
				if (s->count && s->cull->integer) {
					if (j) wired_shadow_extend(&bounds,v);
					else {
						memcpy(bounds.lo,v,sizeof(bounds.lo));
						memcpy(bounds.hi,v,sizeof(bounds.hi));
					}
				}
			}
			for (unsigned face=0; face<s->count*6; ++face) {
				const wiredShadowSlot_t *slot = &s->cache.slots[face/6];
				if (s->cull->integer && !wired_shadow_intersects(&bounds,slot->origin,slot->farPlane,face%6)) continue;
				wiredShadowRange_t *ranges = s->faces[WIRED_POINT_FACES+face].ranges;
				runs[face] = wired_shadow_append_range(ranges + (shells ? 3 : 0),runs[face],
					shells ? 1 : (s->count > 2 ? 2 : 3),s->modelIndices,ni);
			}
			s->modelVertices = nv;
			s->modelIndices = ni;
		}
	}
}

static void wired_shadow_layers(renderSubmissionState_t *state, const refdef_t *view) {
	wiredPointShadows_t *s = &state->pointShadows;
	// Pack both categories into a single upload for point lights and cascades.
	int hasShell = 0;
	unsigned n = s->count*6;
	for (unsigned i=0; i<n; ++i)
		memset(s->faces[WIRED_POINT_FACES+i].ranges,0,sizeof(s->faces[WIRED_POINT_FACES+i].ranges));
	s->modelVertices = s->modelIndices = 0;
	if (s->models->integer) wired_shadow_models(state, 0, &hasShell);
	unsigned opaque = s->modelIndices;
	if (hasShell) wired_shadow_models(state, 1, &hasShell);
	s->params.config[3] = s->modelIndices > opaque;
	s->params.config[0] = s->edge;
	s->params.config[1] = s->modelIndices != 0;
	s->params.config[2] = s->csm->integer != 0;
	if (s->modelIndices && n) {
		unsigned solidMask = 0, shellMask = 0;
		for (unsigned i=0; i<n; ++i) {
			wiredShadowFace_t *f = &s->faces[WIRED_POINT_FACES+i];
			if (f->ranges[0].end) solidMask |= 1u << i;
			if (f->ranges[3].end) shellMask |= 1u << i;
			memcpy(f->matrix,s->faces[i].matrix,sizeof(f->matrix));
			f->revision = wired_shadow_revision(s);
		}
		if (s->modelIndices > opaque) s->params.config[3] = (float)(1u + shellMask);
		s->params.config[1] = (float)(1u + solidMask);
	}
	if (!s->csm->integer) return;
	/* Nested, texel-snapped orthographic volumes. Keep static and posed
	 * depths independent so an indoor ceiling cannot hide a model shadow. */
	for (unsigned c=0; c<WIRED_CSM_COUNT; ++c) {
		float *m = s->params.cascade[c];
		wired_csm_matrix(m,c,view->vieworg,state->atmosphereReady ? state->atmosphere.sunDirection : NULL);
		wiredShadowFace_t *world = &s->faces[WIRED_CSM_BASE+c];
		wiredShadowFace_t *posed = &s->faces[WIRED_CSM_MODEL_BASE+c];
		if (!world->revision || memcmp(world->matrix,m,sizeof(world->matrix))) {
			memcpy(world->matrix,m,sizeof(world->matrix));
			world->ranges[0].end = s->indexCount;
			world->revision = wired_shadow_revision(s);
		}
		if (s->modelIndices) {
			memcpy(posed->matrix,m,sizeof(posed->matrix));
			posed->ranges[0].end = opaque;
			posed->revision = wired_shadow_revision(s);
		}
		if (s->params.config[3]) {
			wiredShadowFace_t *shell = &s->faces[WIRED_SHADOW_SHELL_BASE+c];
			memcpy(shell->matrix,m,sizeof(shell->matrix));
			shell->ranges[0].first = opaque;
			shell->ranges[0].end = s->modelIndices;
			shell->revision = wired_shadow_revision(s);
		}
	}
}

static void wired_shadow_prepare( renderSubmissionState_t *state, const refdef_t *view ) {
	wiredPointShadows_t *s = &state->pointShadows;
	wiredShadowChoice_t choices[WIRED_SHADOW_LIGHTS];
	if ( !s->imports ) return;
	s->count = 0;
	memset(&s->params,0,sizeof(s->params));
	memset(&s->stats, 0, sizeof(s->stats));
	for ( uint32_t i = 0; i < state->lightCount; ++i ) state->lights[i].shadowSlot = 0;
	if ( !state->worldSnapshot.ready || (view->rdflags & RDF_NOWORLDMODEL)
			|| state->activeWorldIndex < 0 ) return;
	int profile = s->profile->integer && s->imports->Microseconds && s->imports->Log;
	int64_t start = profile ? s->imports->Microseconds() : 0;
	int n = s->testCount->integer;
	float radius = s->test->value;
	if ( radius > 0 && n >= 1 && n <= 4 ) {
		for ( int i = 0; i < n && state->lightCount < RENDER_SUBMISSION_MAX_LIGHTS; ++i ) {
			vec3_t p;
			wired_shadow_fixture_origin( s->imports, view->vieworg, i, n, radius, s->height->value, p );
			if ( !RenderSubmission_AddLight(state,p,NULL,radius,1,1,1) ) break;
		}
	}
	if (!s->master->integer || (!s->enabled->integer && !s->csm->integer)) return;
	s->edge = WIRED_POINT_EDGE;
	unsigned k = wired_shadow_plan(s->budget->integer, 0, 0, s->storageBytes).lights;
	if ( !k || k > WIRED_SHADOW_LIGHTS ) return;
	for ( uint32_t i = 0; i < state->lightCount; ++i ) {
		const renderLightCommand_t *l = &state->lights[i];
		if (!s->enabled->integer) break;
		if ( !(l->sourceFlags & RAL_LIGHT_CONTRIBUTE_DIRECT) || l->hasEnd ||
				l->shadowPriority == WIRED_FX_UNSHADOWED_POINT ||
				l->coneCode != 0 || !(l->intensity > 4) || !isfinite(l->intensity) ) continue;
		float score = wired_shadow_score(l->origin,l->color,l->intensity,view->vieworg);
		wired_shadow_select(choices, &s->count, k, i, score, l->origin, l->intensity);
	}
	if (!s->count && !s->csm->integer) return;
	uint64_t generation = state->worlds[state->activeWorldIndex].lifecycleGeneration;
	if (!wired_shadow_mesh(s,&state->worldSnapshot,generation) || !s->indexCount) {
		s->count = 0;
		return;
	}
	wired_shadow_stabilize(choices,s->count,&s->cache);
	for ( unsigned i = 0; i < s->count; ++i ) {
		renderLightCommand_t *l = &state->lights[choices[i].id];
		wired_shadow_produce(s,i,l);
		l->shadowSlot = i+1;
	}
	wired_shadow_layers(state,view);
	if ( profile ) s->imports->Log(SEV_WARN,
		"shadow-work backend=portable faces=%u hits=%u draws=%u triangles=%u culled=%u model-tris=%u edge=%u cpu-us=%lld\n",
		s->stats.faces,s->stats.hits,s->stats.draws,s->stats.triangles,s->stats.rejected,s->modelIndices/3,s->edge,
		(long long)(s->imports->Microseconds()-start));
}
