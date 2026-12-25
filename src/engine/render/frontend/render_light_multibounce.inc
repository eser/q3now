// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Static paths retain transfer factors from the emitter or point hit onward.
// Re-evaluation overwrites every child, including first hits of area lights.
static void wired_light_propagate( wiredLightCache_t *cache )
{
	for ( int i = cache->emitterEnd; cache->links && i < cache->staticEnd; i += 3 ) {
		const wiredBounceLink_t *link = cache->links+(i-cache->emitterEnd)/3;
		// Negative parents store point-hit flux, including temporal refinement.
		// Transient shadows must not enter the unoccluded history.
		const float *parent = link->parent < 0 ? cache->lights[-1-link->parent].pos : cache->words[link->parent].v;
		if ( wired_dynamic_blocked(cache,cache->words[i].v,parent,0) ) {
			VectorClear( cache->words[i+2].v );
			continue;
		}
		if ( link->parent < 0 ) {
			VectorCopy( link->transfer, cache->words[i+2].v );
			continue;
		}
		const float *source = cache->words[link->parent+2].v;
		for ( int c = 0; c < 3; ++c )
			cache->words[i+2].v[c] = source[c]*link->transfer[c];
	}
}

// Split each seed into a normal and an oblique ray. Continue each path
// with a single ray on subsequent bounces to keep storage linear in depth.
// Derive the azimuth from the anchor, independent of other lights' offsets.
static void wired_light_path_direction( const wiredPageWord_t *parent, int depth,
		int branch, float direction[3] )
{
	const float *n = parent[1].v;
	if ( depth <= 2 && !branch ) {
		VectorScale( n, 256.f, direction );
		return;
	}
	uint32_t seed = (uint32_t)depth;
	for ( int j = 0; j < 3; ++j ) {
		uint32_t bits;
		memcpy( &bits, &parent->v[j], sizeof(bits) );
		seed = (seed ^ bits)*16777619u;
	}
	float phi = (seed >> 8)*(6.283185307f/16777216.f);
	float tangent[3], bitangent[3], reference[3] = {0};
	reference[fabsf(n[2]) > .9f ? 1 : 2] = 1;
	CrossProduct( n, reference, tangent );
	float inv = 1.f/sqrtf(DotProduct(tangent,tangent));
	VectorScale( tangent, inv, tangent );
	CrossProduct( n, tangent, bitangent );
	float x = cosf(phi), y = sinf(phi);
	for ( int j = 0; j < 3; ++j )
		direction[j] = (256.f/sqrtf(2.f))*(n[j]+x*tangent[j]+y*bitangent[j]);
}

#include "render_light_model_bounce.inc"

static void wired_light_paths( wiredLightCache_t *cache, int start, int emitterEnd, int cursor, qboolean moving )
{
	for ( int depth = 1; depth <= cache->bounces; ++depth ) {
		// Point-light first hits are already packed after the area emitters.
		int end = depth == 1 ? emitterEnd : cursor;
		int branches = depth <= 2 ? WIRED_LIGHT_PATHS : 1;
		for ( int i = start; i < end; i += 3 ) {
			const wiredPageWord_t *parent = cache->words+i;
			for ( int branch = 0; branch < branches; ++branch ) {
				wiredBounceRay_t ray = {0};
				wired_light_path_direction( parent, depth, branch, ray.dir );
				float range = depth == 1 ? sqrtf(parent[1].v[3]) : 256.f;
				VectorScale( ray.dir, range/256.f, ray.dir );
				if ( !wired_page_trace( cache, parent->v, ray.dir, &ray.hit ) ) continue;
				wired_bounce_albedo( cache, &ray );
				const float *normal = ray.hit.normal;
				float distance = range*ray.hit.t;
				float gap = fminf(.5f,distance*.1f);
				float outgoing = DotProduct(parent[1].v,ray.dir)/range;
				float incoming = -DotProduct(normal,ray.dir)/range;
				// Bound total reflected flux by the parent flux even on white
				// walls. A missed ray loses its share. Fade to zero at range.
				float gain = outgoing*incoming*(1-ray.hit.t*ray.hit.t)/branches;
				if ( gain <= 0 || !(ray.rho[0]+ray.rho[1]+ray.rho[2] > 0) ) continue;
				wiredBounceLink_t *link = NULL;
				if ( !moving && cache->links ) {
					link = cache->links+(cursor-cache->emitterEnd)/3;
					link->parent = i;
				}
				wiredPageWord_t *child = cache->words+cursor;
				for ( int c = 0; c < 3; ++c ) {
					child[0].v[c] = parent->v[c]+ray.dir[c]*ray.hit.t+normal[c]*gap;
					child[1].v[c] = normal[c];
					float transfer = fminf(1.f/branches,gain)*ray.rho[c];
					if ( link ) link->transfer[c] = transfer;
					else child[2].v[c] = parent[2].v[c]*transfer;
				}
				if ( moving ) {
					// Six three-word face patches belong to each emitter.
					unsigned owner = depth == 1 ? cache->movers[(i-cache->staticEnd)/(6*3)].owner : 0;
					if ( wired_dynamic_blocked(cache,child[0].v,parent->v,owner) ) continue;
				}
				child[0].v[3] = parent[0].v[3];
				child[1].v[3] = child[2].v[3] = 0;
				cursor += 3;
			}
		}
		if ( moving && depth > 1 && cache->modelPatches[depth-2] && cache->boxCount > 1 )
			cursor = wired_model_exchange(cache,cursor,depth);
		if ( !moving ) cache->patchCount[depth-1] = (cursor-end)/3;
		start = end;
	}
	cache->receiverStart = cursor;
	if ( !moving ) {
		cache->staticEnd = cursor;
		wired_light_propagate( cache );
	}
}

// Moving lights occupy a separate tail. Six faces approximate an isotropic
// source without changing the shared area-patch format or point histories.
static void wired_moving_paths( wiredLightCache_t *cache )
{
	int cursor = cache->staticEnd;
	for ( int i = 0; i < cache->moverCount; ++i ) {
		const wiredMovingLight_t *m = cache->movers+i;
		for ( int face = 0; face < 6; ++face ) {
			wiredPageWord_t *p = cache->words+cursor;
			VectorCopy( m->position, p[0].v );
			VectorClear( p[1].v );
			p[1].v[face/2] = (face&1) ? -1.f : 1.f;
			VectorCopy( m->flux, p[2].v );
			p[0].v[3] = 1024.f+m->area;
			p[1].v[3] = m->range*m->range;
			p[2].v[3] = m->proxy ? -1.f : (float)m->owner;
			cursor += 3;
		}
	}
	// The area emitters occupy the first span. The posed returns already
	// represent one bounce, so branch them only from depth two onward.
	int emitterEnd = cursor;
	cursor = wired_model_returns(cache,cursor);
	wired_light_paths( cache, cache->staticEnd, emitterEnd, cursor, qtrue );
}
