// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static qboolean wired_emitter_frames( const renderMaterialSnapshot_t *m )
{
	for ( unsigned i = 0; i < m->stageCount; ++i )
		if ( m->stages[i].animationFrameCount > 1 ) return qtrue;
	return qfalse;
}

// Static surface samples live before point-light patches. They never take
// editable light IDs, and do not require a lightmap on the emitting surface.
static float wired_emitter_triangle( const renderWorldSnapshot_t *world, unsigned first,
		float normal[3] )
{
	const uint32_t *indices = world->indices+first;
	const renderWorldVertex_t *a = world->vertices+indices[0];
	float ab[3], ac[3];
	VectorSubtract( world->vertices[indices[1]].position, a->position, ab );
	VectorSubtract( world->vertices[indices[2]].position, a->position, ac );
	CrossProduct( ab, ac, normal );
	float length = sqrtf(DotProduct(normal,normal));
	if ( !(length > 1e-6f) || !isfinite(length) ) return 0;
	// BSP winding can oppose the authored vertex normals.
	float scale = (DotProduct(normal,a->normal) < 0 ? -1.f : 1.f)/length;
	VectorScale( normal, scale, normal );
	return .5f*length;
}

static void wired_light_emitters( const renderSubmissionState_t *state, wiredLightCache_t *cache )
{
	const renderWorldSnapshot_t *world = cache->world;
	byte resolved[RENDER_SUBMISSION_MAX_MATERIALS] = {0};
	for ( unsigned i = 0; i < world->batchCount; ++i ) {
		const renderWorldBatch_t *b = world->batches+i;
		uint32_t index;
		if ( b->sky || b->noDraw || !b->indexCount ||
			!RenderSubmission_MaterialIndex( state, b->baseMaterial, &index ) ) continue;
		const renderMaterialRecord_t *record = state->materials+index;
		const renderMaterialLighting_t *lighting = &record->snapshot.lighting;
		float emission[3], range = 256.f;
		qboolean proxy = qfalse;
		if ( lighting->ready ) {
			if ( !lighting->participatesInStaticBake &&
				lighting->emissiveMobility != RAL_LIGHT_MOBILITY_DYNAMIC ) continue;
			proxy = lighting->emissiveExplicitProxyAuthority;
			range = lighting->emissiveInfluenceRangeQ16/(float)RAL_LIGHT_Q16_ONE;
			for ( int c = 0; c < 3; ++c )
				emission[c] = lighting->emissionRadianceQ16[c]/(float)RAL_LIGHT_Q16_ONE;
		} else if ( record->surfaceLight > 0 ) {
			// Legacy intensity has no RGB. Use the linear base texture mean.
			unsigned material = wired_page_material( state, cache, b->baseMaterial, resolved );
			float scale = fminf(record->surfaceLight, 1e6f)/256.f;
			if ( wired_emitter_frames( &record->snapshot ) ) {
				VectorSet( emission, scale, scale, scale );
			} else {
				VectorScale( cache->reflectance[material], scale, emission );
			}
		} else continue;
		if ( !(range > 0) || !(emission[0]+emission[1]+emission[2] > 0) ) continue;
		float area = 0, normal[3];
		for ( unsigned j = 0; j+2 < b->indexCount; j+=3 )
			area += wired_emitter_triangle( world, b->firstIndex+j, normal );
		if ( !(area > 0) || !isfinite(area) ) continue;
		int sides = b->cullMode == RENDER_CULL_NONE ? 2 : 1;
		int samples = (int)fminf(4.f,ceilf(area/4096.f));
		int available = (WIRED_LIGHT_EMITTER_LIMIT-cache->emitterCount)/sides;
		if ( samples > available ) samples = available;
		if ( !samples ) continue;
		float share = area/samples, cumulative = 0;
		int sample = 0;
		for ( unsigned j = 0; j+2 < b->indexCount && sample < samples; j+=3 ) {
			float triangle = wired_emitter_triangle( world, b->firstIndex+j, normal );
			if ( !triangle ) continue;
			cumulative += triangle;
			const uint32_t *indices = world->indices+b->firstIndex+j;
			while ( sample < samples && (sample+.5f)*share <= cumulative ) {
				// Stratified area selection stays on the mesh even for concave surfaces.
				float u = ((sample+.5f)*share-(cumulative-triangle))/triangle;
				float v = samples == 1 ? .5f : fmodf(.25f+sample*.618034f,1.f);
				float root = samples == 1 ? 2.f/3.f : sqrtf(fmaxf(0,u));
				float weights[3] = {1-root,root*(1-v),root*v};
				float position[3] = {0};
				for ( int k = 0; k < 3; ++k )
					VectorMA( position, weights[k], world->vertices[indices[k]].position, position );
				for ( int side = 0; side < sides; ++side ) {
					int id = cache->emitterCount++;
					cache->emitterMaterial[id] = index;
					wiredPageWord_t *p = cache->words+cache->bounceStart+3*id;
					float sign = side || b->cullMode == RENDER_CULL_FRONT ? -1.f : 1.f;
					VectorScale( normal, sign, p[1].v );
					VectorMA( position, fminf(.25f,range*.01f), p[1].v, p[0].v );
					VectorScale( emission, share/3.14159265f, p[2].v );
					VectorCopy( p[2].v, cache->emitterBase[id] );
					p[0].v[3] = 1024.f+share;
					p[1].v[3] = range*range;
					p[2].v[3] = proxy ? -1.f : 0.f;
				}
				++sample;
			}
		}
	}
}
