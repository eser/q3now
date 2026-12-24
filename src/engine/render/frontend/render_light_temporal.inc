// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// The centre ray seeds the estimate. Seven deterministic disk samples
// integrate nearby outgoing radiance without moving the visibility anchor.
static void wired_light_history_sample( wiredLightCache_t *cache,
		const wiredStaticLight_t *light, wiredBounceHistory_t *h )
{
	static const float offsets[7][2] = {
		{ .15f,0 }, { -.15f,0 }, { 0,.15f }, { 0,-.15f },
		{ .22f,.12f }, { -.214f,.13f }, { -.006f,-.25f }
	};
	const float *offset = offsets[h->attempts-1];
	++h->attempts;
	float range = sqrtf(light->power*1024);
	float axis[3], right[3], up[3], reference[3] = {0};
	VectorScale( h->dir, 1.f/range, axis );
	reference[fabsf(axis[2]) > .9f ? 1 : 2] = 1;
	CrossProduct( axis, reference, right );
	float scale = 1.f/sqrtf(DotProduct(right,right));
	VectorScale( right, scale, right );
	CrossProduct( axis, right, up );
	wiredBounceRay_t ray = {0};
	ray.weight = h->weight;
	scale = range/sqrtf(1+offset[0]*offset[0]+offset[1]*offset[1]);
	for ( int j = 0; j < 3; ++j )
		ray.dir[j] = scale*(axis[j]+offset[0]*right[j]+offset[1]*up[j]);
	wired_bounce_trace( cache, light, &ray );
	const wiredPageWord_t *patch = cache->words+h->word;
	// Reject discontinuities, including parallel surfaces behind an edge.
	if ( !ray.valid || ray.hit.material != h->material ||
		DotProduct(ray.hit.normal,patch[1].v) < .95f ||
		fabsf(range*ray.hit.t-h->distance) > .25f*h->distance ) return;
	float flux = wired_bounce_flux( light, &ray, range, patch[0].v[3]-1024.f );
	++h->accepted;
	for ( int j = 0; j < 3; ++j ) {
		float sample = flux*light->color[j]*ray.rho[j];
		h->mean[j] += (sample-h->mean[j])/h->accepted;
	}
}

// Publish only between complete pages. Keep baked restores, but never
// remix a raw bank or restore a lit layer from a previous estimate.
static void wired_light_accumulate( renderSubmissionState_t *state, wiredLightCache_t *cache )
{
	if ( !cache->history || !cache->target || cache->inFlight || cache->historyPass >= 8 ||
		cache->historyFrame == state->currentFrameGeneration ) return;
	for ( int j = 0; j < 4; ++j )
		if ( !cache->failed && cache->flights[j].nextRow &&
			cache->flights[j].revision == cache->revision ) return;
	cache->historyFrame = state->currentFrameGeneration;
	unsigned end = cache->count * WIRED_LIGHT_MAX_RAYS;
	unsigned budget = 64;
	while ( cache->historyCursor < end && budget ) {
		unsigned index = cache->historyCursor++;
		wiredBounceHistory_t *h = cache->history+index;
		if ( !h->word || h->attempts > cache->historyPass ) continue;
		wired_light_history_sample( cache, &cache->lights[index/WIRED_LIGHT_MAX_RAYS], h );
		--budget;
	}
	if ( cache->historyCursor < end ) return;
	cache->historyCursor = 0;
	unsigned pass = ++cache->historyPass;
	if ( pass != 2 && pass != 4 && pass != 8 ) return;
	unsigned changed = 0, firstLight = 0, lastLight = 0;
	for ( unsigned i = 0; i < end; ++i ) {
		wiredBounceHistory_t *h = cache->history+i;
		if ( !h->word || h->attempts != pass || !memcmp(h->mean,h->published,sizeof(h->mean)) ) continue;
		VectorCopy( h->mean, h->published );
		if ( cache->links ) {
			VectorCopy( h->mean, cache->links[(h->word-cache->emitterEnd)/3].transfer );
		} else {
			VectorCopy( h->mean, cache->words[h->word+2].v );
		}
		lastLight = i/WIRED_LIGHT_MAX_RAYS;
		if ( !changed ) firstLight = lastLight;
		++changed;
	}
	if ( state->pageLog ) state->pageLog( SEV_INFO,
		"light-cache: temporal pass=%u changed=%u\n", pass, changed );
	if ( !changed ) return;
	wired_light_propagate( cache );
	// Live edits usually refine one source. Invalidate only its influence
	// volume. For a world-wide sweep avoid rescanning all batches per light.
	if ( firstLight == lastLight ) {
		wired_light_invalidate( &state->worlds[state->activeWorldIndex], cache->lights+firstLight );
		return;
	}
	for ( int j = 0; j < 4; ++j ) {
		wiredPageFlight_t *f = cache->flights+j;
		wired_vpage_update( &f->raw, 0, ~0u );
		for ( unsigned k = 0; k < WIRED_PAGE_LAYERS; ++k )
			if ( f->tags[k].variant ) wired_vpage_update( &f->layers, 0, 1u << k );
	}
	for ( int i = 0; i < cache->map->numLightmapPages; ++i ) {
		wiredLightPage_t *p = cache->pages+i;
		if ( p->used && !p->dirty ) {
			p->dirty = qtrue;
			++cache->pending;
		}
	}
}
