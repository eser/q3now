// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Page producers for static worlds with a valid UV2 atlas. Never edit the map cache (also owned by collision and server).
#include "render_diffuse_mean.h"
#define WIRED_LIGHT_MAX_RAYS 14
#define WIRED_LIGHT_GATHER_LIMIT 16

typedef struct {
	float offsets[WIRED_LIGHT_GATHER_LIMIT];
	int count;
} wiredLightGather_t;
#define WIRED_LIGHT_MAX_BOUNCES 4
#define WIRED_LIGHT_EMITTER_LIMIT 512
#define WIRED_LIGHT_MOVERS 16
#define WIRED_LIGHT_OCCLUDERS 32
#define WIRED_LIGHT_TRIANGLES 131072
#define WIRED_LIGHT_SAMPLE_BUDGET 512
#define WIRED_LIGHT_SAMPLE_LIMIT 4096
#define WIRED_LIGHT_PATHS 2
#define WIRED_LIGHT_EDGE 128
#define WIRED_LIGHT_PIXELS (WIRED_LIGHT_EDGE * WIRED_LIGHT_EDGE)

typedef struct {
	qhandle_t handle;
	float mix, score;
	unsigned age;
	qboolean used, dirty, busy;
} wiredLightPage_t;

typedef struct { float v[4]; } wiredPageWord_t;
#include "../../qcommon/wired/core/vpage.h"

#if WIRED_PAGE_LAYERS < 2 || WIRED_PAGE_LAYERS > 32 || WIRED_PAGE_LAYERS % 2
#error Invalid page bank size
#endif

static uint32_t wired_light_variant( float mix ) {
	uint32_t bits = 0;
	if ( mix ) memcpy( &bits, &mix, sizeof(bits) );
	return bits;
}

typedef struct {
	void *job;
	wired_vpage_bank_t layers, raw;
	wired_vpage_tag_t tags[WIRED_PAGE_LAYERS];
	uint32_t rawId[WIRED_PAGE_LAYERS];
	uint64_t clock;
	unsigned nextRow, layer;
	int page;
	unsigned revision;
	qboolean busy, reuse, unlit, remix;
} wiredPageFlight_t;

// A patch stays at the original hit. Only its linear RGB flux changes.
typedef struct {
	float dir[3], distance, weight;
	float mean[3], published[3];
	unsigned material, word, attempts, accepted;
} wiredBounceHistory_t;

typedef struct {
	int parent;
	float transfer[3];
} wiredBounceLink_t;

typedef struct {
	float position[3], flux[3], range, area;
	qboolean proxy;
	unsigned owner; // One-based submission index, zero for independent lights.
} wiredMovingLight_t;

// Local box axes in world coordinates, with half extents in w.
typedef struct {
	wiredPageWord_t center, axis[3];
} wiredLightBox_t;

typedef struct {
	uint64_t generation, batches;
	qhandle_t handle;
	unsigned frame, oldFrame;
	float backlerp, origin[3], axis[3][3];
} wiredLightPose_t;

typedef struct {
	float position[3], normal[3], uv[2], area, rho[3];
	float incident[2][3], indirect[2][3];
	int patch[2];
	unsigned batch;
	qboolean textured;
} wiredModelSample_t;

typedef struct {
	double cumulative;
	unsigned leaf, first;
} wiredModelFace_t;

typedef struct {
	wiredModelFace_t *faces;
	wiredModelSample_t *samples;
	int faceCount, demand, sampleCount;
	float indirect[3];
	wiredLightPose_t pose;
	wiredPageWord_t *tree;
	int words, triangles;
	unsigned owner;
} wiredLightMesh_t;

typedef struct wiredLightCache_s {
	wiredLightMesh_t meshes[WIRED_LIGHT_OCCLUDERS];
	wiredModelSample_t *modelSamples;
	int modelBudget, meshWords, modelPatches[WIRED_LIGHT_MAX_BOUNCES];
	qboolean modelReported;
	uint64_t materialGeneration[RENDER_SUBMISSION_MAX_MATERIALS];
	wiredLightBox_t boxes[WIRED_LIGHT_OCCLUDERS];
	int boxCount;
	qboolean boxesReported;
	wiredMovingLight_t movers[WIRED_LIGHT_MOVERS];
	int moverCount, staticEnd, dynamicTime;
	qboolean sampled, trackEmission, dynamicReported, animationReported;
	unsigned emitterMaterial[WIRED_LIGHT_EMITTER_LIMIT];
	float emitterBase[WIRED_LIGHT_EMITTER_LIMIT][3];
	struct {
		qhandle_t handle;
		uint64_t generation;
		float rgb[3];
	} frameMeans[256];
	int bounces, emitterEnd, emitterCount, gatherLimit, gatherPeak;
	int patchCount[WIRED_LIGHT_MAX_BOUNCES];
	wiredBounceLink_t *links;
	wiredBounceHistory_t *history;
	unsigned historyCursor, historyPass;
	uint64_t historyFrame;
	wiredPageWord_t *words;
	const renderWorldSnapshot_t *world;
	unsigned rays, refined, uvHits;
	wiredDiffuseMap_t diffuse[RENDER_SUBMISSION_MAX_MATERIALS + 1];
	float reflectance[RENDER_SUBMISSION_MAX_MATERIALS + 1][3];
	int treeEnd, bounceStart, receiverStart, capacity;
	wiredPageCompute_t compute;
	void *owner;
	unsigned revision;
	wiredPageFlight_t flights[4];
	wiredWorkCost_t shade, restore, unlit, remix;
	const mapFile_t *map;
	float size[3], origin[3];
	uint32_t bounds[3];
	qboolean failed, reported, warned, hasLighting;
	unsigned reused, dispatched;
	unsigned inFlight;
	int count, pending;
	wiredLightView_t view;
	byte deleted[WIRED_LIGHT_LIMIT];
	unsigned nextCheck;
	char *sidecar;
	int sidecarBytes;
	float target;
	wiredStaticLight_t lights[WIRED_LIGHT_LIMIT];
	byte rgb[WIRED_LIGHT_PIXELS * 3], covered[WIRED_LIGHT_PIXELS];
	wiredLightPage_t pages[];
} wiredLightCache_t;

#include "render_light_geometry.inc"

void wired_light_cache_destroy( renderSubmissionWorldSlot_t *slot )
{
	wiredLightCache_t *cache = slot->lightCache;
	if ( !cache ) return;
	for ( int i = 0; i < 4; ++i )
		if ( cache->flights[i].job ) cache->compute( cache->owner, &cache->flights[i].job, NULL, 0, NULL );
	for ( int i = 0; i < cache->boxCount; ++i ) {
		free( cache->meshes[i].tree );
		free( cache->meshes[i].faces );
	}
	free( cache->modelSamples );
	free( cache->links );
	free( cache->history );
	free( cache->sidecar );
	free( cache->words );
	free( cache );
	slot->lightCache = NULL;
}

void wired_light_cache_shutdown( renderSubmissionState_t *state )
{
	for ( int i = 0; i < MAX_RENDER_WORLDS; ++i ) wired_light_cache_destroy( &state->worlds[i] );
}

void wired_light_cache_configure( renderSubmissionState_t *state,
	cvar_t *(*get)( const char *, const char *, int ),
	qboolean (*upload)( int, const byte * ) )
{
	if ( !get || state->lightCacheMix ) return;
	state->lightCacheMix = get( "r_lightCache", "0", CVAR_TEMP );
	state->lightCacheModelPixelGI = get( "r_lightCacheModelPixelGI", "1", CVAR_TEMP );
	state->lightCacheModelSamples = get( "r_lightCacheModelSamples", "512", CVAR_TEMP );
	state->lightCacheModelBounce = get( "r_lightCacheModelBounce", "1", CVAR_TEMP );
	state->lightCacheOcclusion = get( "r_lightCacheOcclusion", "1", CVAR_TEMP );
	state->lightCacheEmissive = get( "r_lightCacheEmissive", "1", CVAR_TEMP );
	state->lightCacheGather = get( "r_lightCacheGather", "16", CVAR_TEMP );
	state->lightCacheBounces = get( "r_lightCacheBounces", "2", CVAR_TEMP );
	state->lightCacheTemporal = get( "r_lightCacheTemporal", "1", CVAR_TEMP );
	state->lightCacheBudget = get( "r_lightCacheBudget", "2", CVAR_TEMP );
	state->pageProfile = get( "r_gpuSpeeds", "0", 0 );
	state->uploadLightPage = upload;
}

static qboolean wired_light_numbers( const char *s, float *v, int n, float min, float max )
{
	for ( int i = 0; i < n; ++i ) {
		char *end;
		v[i] = strtof( s, &end );
		if ( end == s || !isfinite(v[i]) || v[i] < min || v[i] > max ||
			 (i+1 < n && (unsigned char)*end > ' ') ) return qfalse;
		s = end;
	}
	while ( *s && (unsigned char)*s <= ' ' ) ++s;
	return !*s;
}

// Parse a complete snapshot before publishing any changes.
static int wired_static_lights( const char *p, int length, wiredStaticLight_t *lights, qboolean strict )
{
	const char *end = p + length;
	int count = 0, entities = 0;
	while ( p < end ) {
		if ( *p == '\0' ) break;
		if ( (unsigned char)*p <= ' ' ) { ++p; continue; }
		if ( end-p >= 2 && p[0]=='/' && p[1]=='/' ) {
			while ( p < end && *p != '\n' ) ++p;
			continue;
		}
		if ( *p++ != '{' ) return -1;
		wiredStaticLight_t l = { {0,0,0}, {1,1,1}, 300 };
		int point = 0, origin = 0, skip = 0, invalid = 0, named = 0;
		for (;;) {
			char key[128], val[1024];
			while ( p < end && *p <= ' ' ) ++p;
			if ( p == end ) return -1;
			if ( *p == '}' ) { ++p; break; }
			p = LegacyLightGridQuotedToken( p, end, key, sizeof(key) );
			p = LegacyLightGridQuotedToken( p, end, val, sizeof(val) );
			if ( !p ) return -1;
			if ( !strcmp( key, "classname" ) ) { named = 1; point = !strcmp( val, "light" ); }
			else if ( !strcmp( key, "origin" ) ) origin = wired_light_numbers( val, l.pos, 3, -1e7f, 1e7f );
			else if ( !strcmp( key, "_color" ) ) invalid |= !wired_light_numbers( val, l.color, 3, 0, 1e4f );
			else if ( !strcmp( key, "light" ) ) invalid |= !wired_light_numbers( val, &l.power, 1, 0, 1e6f );
			else if ( !strcmp( key, "target" ) || !strcmp( key, "targetname" ) ||
					  !strcmp( key, "lightstyle" ) || ( !strcmp( key, "style" ) && strcmp( val, "0" ) ) )
				skip = 1;
		}
		++entities;
		if ( strict && (!named || (point && !skip && (!origin || invalid))) ) return -1;
		if ( !point || !origin || skip || invalid || (!strict && !l.power) ) continue;
		if ( count == WIRED_LIGHT_LIMIT ) return -1;
		lights[count++] = l;
	}
	return strict && !entities ? -1 : count;
}

// Trilinear ambient only. Empty probes inside solid brushes carry no weight.
static void wired_page_ambient( const wiredLightCache_t *cache, const float pos[3], const float n[3], float rgb[3] )
{
	if ( !cache->bounds[0] ) return;
	float cell[3], sum[3] = {0}, total = 0;
	for ( int j = 0; j < 3; ++j )
		cell[j] = fminf(cache->bounds[j]-1, fmaxf(0, (pos[j]+4*n[j]-cache->origin[j])/cache->size[j]));
	for ( int i = 0; i < 8; ++i ) {
		int index = 0;
		float weight = 1;
		for ( int j = 2; j >= 0; --j ) {
			int high = (i>>j)&1, base = (int)cell[j];
			float f = cell[j]-base;
			weight *= high ? f : 1-f;
			index = index*cache->bounds[j] + base + high;
		}
		if ( !weight ) continue;
		const float *probe = cache->words[cache->treeEnd+index].v;
		total += weight*probe[3];
		for ( int j = 0; j < 3; ++j ) sum[j] += weight*probe[j];
	}
	if ( total > 0 )
		for ( int j = 0; j < 3; ++j ) rgb[j] = .003f + sum[j]/total;
}

static void wired_light_sample( wiredLightCache_t *cache, int pixel, const float pos[3], float n[3], const wiredLightGather_t *patches )
{
	float len = sqrtf( DotProduct(n,n) ), rgb[3] = { .012f, .012f, .012f };
	if ( !(len > 1e-6f) ) return;
	for ( int j = 0; j < 3; ++j ) n[j] /= len;
	wired_page_ambient( cache, pos, n, rgb );
	// Sum the unoccluded potential first. Only visible contributions can
	// satisfy the per-channel error bound. Keep in sync with ral_light_page.comp.
	float remaining[3] = {0}, gathered[3] = {0};
	for ( int pass = 0; pass < 2; ++pass ) {
		for ( int k = 0; k < patches->count; ++k ) {
			int i = (int)patches->offsets[k];
			const float *p = cache->words[i].v;
			float d[3];
			VectorSubtract( p, pos, d );
			float r2 = DotProduct(d,d), a = DotProduct(d,n), b = -DotProduct(d,cache->words[i+1].v);
			float range2 = cache->words[i+1].v[3];
			if ( !range2 ) range2 = 65536.f;
			if ( r2 >= range2 || a <= 0 || b <= 0 || r2 < 1e-6f ) continue;
			float weight = a*b/r2*(1-r2/range2)/(r2+p[3]);
			float contribution[3];
			VectorScale( cache->words[i+2].v, weight, contribution );
			if ( !pass ) {
				VectorAdd( remaining, contribution, remaining );
				continue;
			}
			VectorSubtract( remaining, contribution, remaining );
			if ( !wired_page_blocked( cache, pos, n, d, sqrtf(r2), (unsigned)cache->words[i+2].v[3] ) ) {
				VectorAdd( gathered, contribution, gathered );
			}
			if ( remaining[0] <= .05f*gathered[0] && remaining[1] <= .05f*gathered[1] &&
				remaining[2] <= .05f*gathered[2] ) break;
		}
	}
	VectorAdd( rgb, gathered, rgb );
	for ( int i = 0; i < cache->count; ++i ) {
		const wiredStaticLight_t *l = &cache->lights[i];
		float d[3];
		VectorSubtract( l->pos, pos, d );
		float d2 = DotProduct(d,d), cosine = DotProduct(d,n);
		if ( cosine <= 0 || d2 >= l->power * 1024 || d2 <= 0 ) continue;
		if ( wired_page_blocked( cache, pos, n, d, sqrtf(d2), 0 ) ) continue;
		float falloff = l->power / (d2 + 256) - l->power / (1024*l->power + 256);
		float intensity = 8 * falloff * cosine / sqrtf(d2);
		for ( int j = 0; j < 3; ++j ) rgb[j] += intensity * l->color[j];
	}
	for ( int j = 0; j < 3; ++j ) {
		float linear = fminf(1, fmaxf(0, rgb[j]));
		float srgb = linear <= .0031308f ? 12.92f*linear : 1.055f*powf(linear, 1/2.4f) - .055f;
		cache->rgb[3*pixel+j] = (byte)(255 * srgb + .5f);
	}
	cache->covered[pixel] = 1;
}

// Use the same lowered patch triangles and world indices as the rasterizer.
static void wired_light_triangle( wiredLightCache_t *cache, const renderWorldVertex_t *a,
	const renderWorldVertex_t *b, const renderWorldVertex_t *c, const wiredLightGather_t *patches )
{
	float u[2], v[2], w[2];
	int lo[2], hi[2];
	for ( int j = 0; j < 2; ++j ) {
		u[j] = a->lightmapCoord[j]*WIRED_LIGHT_EDGE - .5f;
		v[j] = b->lightmapCoord[j]*WIRED_LIGHT_EDGE - .5f;
		w[j] = c->lightmapCoord[j]*WIRED_LIGHT_EDGE - .5f;
		if ( !(fabsf(u[j]) <= 129 && fabsf(v[j]) <= 129 && fabsf(w[j]) <= 129) ) return;
		lo[j] = (int)fmaxf(0, ceilf(fminf(u[j], fminf(v[j],w[j])) - .001f));
		hi[j] = (int)fminf(WIRED_LIGHT_EDGE-1, floorf(fmaxf(u[j], fmaxf(v[j],w[j])) + .001f));
		v[j] -= u[j];
		w[j] -= u[j];
	}
	float det = v[0]*w[1] - v[1]*w[0];
	if ( fabsf(det) < 1e-6f ) return;
	for ( int y = lo[1]; y <= hi[1]; ++y ) {
		for ( int x = lo[0]; x <= hi[0]; ++x ) {
			int index = y * WIRED_LIGHT_EDGE + x;
			if ( cache->covered[index] ) continue;
			float t = ((x-u[0])*w[1] - (y-u[1])*w[0])/det;
			float s = ((y-u[1])*v[0] - (x-u[0])*v[1])/det;
			float r = 1-t-s, pos[3], n[3];
			if ( t < -.0001f || s < -.0001f || r < -.0001f ) continue;
			for ( int j = 0; j < 3; ++j ) {
				pos[j] = r*a->position[j] + t*b->position[j] + s*c->position[j];
				n[j] = r*a->normal[j] + t*b->normal[j] + s*c->normal[j];
			}
			wired_light_sample( cache, index, pos, n, patches );
		}
	}
}

static qboolean wired_light_produce( renderSubmissionState_t *state,
	renderSubmissionWorldSlot_t *slot, int page )
{
	wiredLightCache_t *cache = slot->lightCache;
	const renderWorldSnapshot_t *world = &slot->snapshot;
	const byte *original = slot->map->lightmapData + (size_t)page * sizeof(cache->rgb);
	if ( !cache->target ) return wired_publish_light_page( state, page, original );
	memcpy( cache->rgb, original, sizeof(cache->rgb) );
	memset( cache->covered, 0, sizeof(cache->covered) );
	// Finish the entire page, including hidden islands, before marking it clean.
	for ( uint32_t i = 0; i < world->batchCount; ++i ) {
		const renderWorldBatch_t *b = &world->batches[i];
		if ( b->lightmapIndex != page || b->sky || b->noDraw ) continue;
		wiredLightGather_t patches = wired_page_candidates( cache, b, world );
		for ( uint32_t j = 0; j + 2 < b->indexCount; j += 3 ) {
			const uint32_t *tri = world->indices + b->firstIndex + j;
			wired_light_triangle( cache, world->vertices + tri[0],
				world->vertices + tri[1], world->vertices + tri[2], &patches );
		}
	}
	for ( size_t i = 0; i < sizeof(cache->rgb); ++i )
		cache->rgb[i] = (byte)(original[i] + cache->target*(cache->rgb[i]-original[i]) + .5f);
	return wired_publish_light_page( state, page, cache->rgb );
}

// Mutable GPU storage is selected at world load. A world loaded with the
// cache enabled can crossfade back to the original pages and resume later.
void wired_light_cache_prepare( renderSubmissionState_t *state, int worldIndex )
{
	renderSubmissionWorldSlot_t *slot = &state->worlds[worldIndex];
	const mapFile_t *map = slot->map;
	if ( !state->lightCacheMix || !(state->lightCacheMix->value > 0) ||
		 !map || map->lightmapStyles || !map->lightmapData ||
		 map->lightmapPageSize != WIRED_LIGHT_PIXELS*3 ||
		 map->numLightmapPages <= 0 || map->numLightmapPages > 4096 ) return;
	wiredLightCache_t *cache = calloc( 1, sizeof(*cache) +
		map->numLightmapPages*sizeof(*cache->pages) );
	if ( !cache ) return;
	if ( map->entityString && map->entityStringLength > 0 )
		cache->count = wired_static_lights( map->entityString, map->entityStringLength, cache->lights, qfalse );
	if ( cache->count < 0 ) { free( cache ); return; }
	cache->hasLighting = cache->count > 0;
	for ( uint32_t i = 0; i < slot->snapshot.batchCount; ++i ) {
		const renderWorldBatch_t *b = &slot->snapshot.batches[i];
		if ( !b->sky && !b->noDraw && b->lightmapIndex >= 0 && b->lightmapIndex < map->numLightmapPages ) {
			cache->pages[b->lightmapIndex].used = qtrue;
			cache->pages[b->lightmapIndex].handle = b->lightmapMaterial;
		}
	}
	if ( !wired_page_geometry( state, cache, &slot->snapshot ) ) { free( cache ); return; }
	cache->map = map;
	wired_page_prepare_grid( cache );
	cache->bounceStart = cache->receiverStart;
	int limit = state->lightCacheGather ? state->lightCacheGather->integer : WIRED_LIGHT_GATHER_LIMIT;
	cache->gatherLimit = limit < 1 ? 1 : limit > WIRED_LIGHT_GATHER_LIMIT ? WIRED_LIGHT_GATHER_LIMIT : limit;
	int depth = state->lightCacheBounces ? state->lightCacheBounces->integer : 1;
	cache->bounces = depth < 1 ? 1 : depth > WIRED_LIGHT_MAX_BOUNCES ? WIRED_LIGHT_MAX_BOUNCES : depth;
	int emitters = WIRED_LIGHT_EMITTER_LIMIT + 6*WIRED_LIGHT_MOVERS;
	int seeds = WIRED_LIGHT_MAX_RAYS*WIRED_LIGHT_LIMIT + WIRED_LIGHT_PATHS*emitters;
	int links = seeds + seeds*WIRED_LIGHT_PATHS*(cache->bounces-1);
	if ( links ) cache->links = calloc( links, sizeof(*cache->links) );
	if ( !cache->links ) {
		cache->bounces = 1;
		links = 0;
	}
	// Each posed surface can return flux on either side. Its descendants
	// use the same branching limit, but never allocate temporal links.
	int budget = state->lightCacheModelSamples ? state->lightCacheModelSamples->integer : WIRED_LIGHT_SAMPLE_BUDGET;
	cache->modelBudget = budget < WIRED_LIGHT_OCCLUDERS ? WIRED_LIGHT_OCCLUDERS :
		budget > WIRED_LIGHT_SAMPLE_LIMIT ? WIRED_LIGHT_SAMPLE_LIMIT : budget;
	// At most two new model patches per sample per depth. Each
	// can also seed the remaining world-space continuation rays.
	int modelSeeds = 2*cache->modelBudget*(cache->bounces +
		WIRED_LIGHT_PATHS*cache->bounces*(cache->bounces-1)/2);
	int capacity = cache->bounceStart + 3*(emitters+modelSeeds+seeds*(1+WIRED_LIGHT_PATHS*(cache->bounces-1)));
	wiredPageWord_t *words = realloc( cache->words, capacity*sizeof(*words) );
	if ( !words ) { free( cache->links ); free( cache->words ); free( cache ); return; }
	cache->modelSamples = calloc(cache->modelBudget,sizeof(*cache->modelSamples));
	if ( !cache->modelSamples ) cache->modelBudget = 0;
	cache->capacity = capacity;
	cache->words = words;
	cache->trackEmission = !state->lightCacheEmissive || state->lightCacheEmissive->integer;
	if ( cache->trackEmission )
		wired_light_emitters( state, cache );
	cache->emitterEnd = cache->bounceStart + 3*cache->emitterCount;
	if ( cache->emitterCount ) cache->hasLighting = qtrue;
	if ( state->lightCacheTemporal && state->lightCacheTemporal->integer )
		cache->history = calloc( WIRED_LIGHT_LIMIT*WIRED_LIGHT_MAX_RAYS, sizeof(*cache->history) );
	wired_page_bounces( cache );
	cache->compute = state->computePage;
	cache->owner = state->pageOwner;
	slot->lightCache = cache;
}

#include "render_light_editor.inc"
#include "render_light_temporal.inc"
#include "render_light_dynamic.inc"

static void wired_light_complete( renderSubmissionState_t *state, wiredLightCache_t *cache, int index )
{
	wiredLightPage_t *page = &cache->pages[index];
	page->dirty = qfalse;
	page->age = 0;
	page->mix = cache->target;
	--cache->pending;
	++state->lightPagesPublished;
}

static void wired_light_poll( renderSubmissionState_t *state, wiredLightCache_t *cache, unsigned budget )
{
	for ( int i = 0; i < 4 && budget; ++i ) {
		wiredPageFlight_t *f = cache->flights+i;
		if ( !f->busy ) continue;
		wiredPageTarget_t target = { .frontend=state, .handle=cache->pages[f->page].handle, .page=f->page };
		uint64_t ns = 0;
		qboolean computeOnly = qfalse;
		target.gpuNs = &ns;
		target.computeOnly = &computeOnly;
		int ready = cache->compute( cache->owner, &f->job, NULL, 0, &target );
		if ( !ready ) continue;
		--cache->inFlight;
		f->busy = cache->pages[f->page].busy = qfalse;
		if ( ready < 0 ) cache->failed = qtrue;
		if ( ready > 0 )
			wired_work_observe( f->reuse ? &cache->restore : f->unlit ? &cache->unlit : f->remix ? &cache->remix : &cache->shade, ns );
		if ( ready > 0 )
			wired_gpu_pass( state, "irradiance", f->reuse ? "restore" : f->unlit ? "baked" : f->remix ? "remix" : "strip",
				f->reuse ? "copy" : (computeOnly || f->nextRow) ? "compute" : "compute_copy", ns );
		if ( ready < 0 || cache->revision != f->revision ) continue;
		if ( f->nextRow ) continue; // Preserve the private output across frames.
		// Only the final completed strip of the current revision is visible.
		if ( state->retainPageLayers ) {
			f->tags[f->layer].touched = ++f->clock;
			wired_vpage_update( &f->layers, 1u << f->layer, 0 );
		}
		if ( !f->reuse && !f->unlit ) {
			unsigned raw = f->page % WIRED_PAGE_LAYERS;
			f->rawId[raw] = f->page;
			wired_vpage_update( &f->raw, 1u << raw, 0 );
		}
		wired_light_complete( state, cache, f->page );
		if ( !cache->reported && state->pageLog )
			state->pageLog( state->pointShadows.profile && state->pointShadows.profile->integer ?
				SEV_WARN : SEV_INFO, "light-cache: GPU page ready (%d static lights) rays=%u refined=%u uvHits=%u\n",
				cache->count, cache->rays, cache->refined, cache->uvHits );
		if ( !cache->reported && state->pageLog )
			state->pageLog( SEV_INFO, "light-cache: bounces=%d patches=%d,%d,%d,%d gatherLimit=%d peakCandidates=%d emitters=%d\n",
				cache->bounces, cache->patchCount[0], cache->patchCount[1],
				cache->patchCount[2], cache->patchCount[3], cache->gatherLimit, cache->gatherPeak, cache->emitterCount );
		cache->reported = qtrue;
		if ( !cache->inFlight && state->retainPageLayers && state->pageLog &&
			state->pointShadows.profile && state->pointShadows.profile->integer )
			state->pageLog( SEV_WARN, "light-cache: complete dispatch=%u reuse=%u\n",
				cache->dispatched, cache->reused );
		--budget;
	}
}

void wired_light_cache_update( renderSubmissionState_t *state, const refdef_t *view )
{
	renderSubmissionWorldSlot_t *slot = &state->worlds[state->activeWorldIndex];
	wiredLightCache_t *cache = slot->lightCache;
	if ( !cache || !state->lightCacheBudget ) return;
	cache->view = (wiredLightView_t){ .x=view->x, .y=view->y, .width=view->width,
		.height=view->height, .fovX=view->fov_x, .fovY=view->fov_y };
	memcpy(cache->view.origin,view->vieworg,sizeof(view->vieworg));
	memcpy(cache->view.axis,view->viewaxis,sizeof(view->viewaxis));
	wired_light_watch( state, slot );
	wired_light_dynamic( state, slot, view->time );
	// Keep baked data intact on maps without emitters until the first edit.
	if ( !cache->hasLighting && !cache->moverCount && !cache->target && !cache->pending && !cache->inFlight ) return;
	float mix = fminf(1, fmaxf(0, state->lightCacheMix->value));
	if ( !cache->hasLighting && !cache->moverCount ) mix = 0;
	if ( mix > 0 && cache->modelPatches[1] ) wired_model_lighting(state,cache,mix);
	int pages = slot->map->numLightmapPages;
	if ( cache->target != mix ) {
		cache->target = mix;
		cache->dispatched = cache->reused = 0;
		++cache->revision;
		cache->pending = 0;
		for ( int i = 0; i < pages; ++i ) {
			wiredLightPage_t *p = &cache->pages[i];
			p->dirty = p->used && (p->mix != mix || (mix && p->dirty)) ? qtrue : qfalse;
			cache->pending += p->dirty;
		}
	}
	unsigned budget = (unsigned)fminf(16, fmaxf(0, state->lightCacheBudget->integer));
	if ( state->lightPagesThisFrame >= budget ) return;
	if ( cache->inFlight ) wired_light_poll( state, cache, budget );
	if ( cache->inFlight == 4 ) return;
	if ( !cache->pending ) {
		wired_light_accumulate( state, cache );
		return;
	}
	for ( int i = 0; i < pages; ++i ) cache->pages[i].score = 0;
	for ( uint32_t i = 0; i < slot->snapshot.batchCount; ++i ) {
		const renderWorldBatch_t *b = &slot->snapshot.batches[i];
		if ( !b->visible || b->sky || b->noDraw || b->lightmapIndex < 0 || b->lightmapIndex >= pages ) continue;
		wiredLightPage_t *p = &cache->pages[b->lightmapIndex];
		if ( !p->dirty || p->busy ) continue;
		float d[3];
		VectorSubtract( b->boundsCenter, view->vieworg, d );
		p->score += fminf(1, (1+b->boundsRadius*b->boundsRadius)/(1+DotProduct(d,d)));
	}
	for ( int i = 0; i < pages; ++i ) {
		wiredLightPage_t *p = &cache->pages[i];
		if ( p->score > 0 ) p->score *= 1 + p->age++;
	}
	while ( state->lightPagesThisFrame < budget ) {
		int best = -1;
		for ( int i = 0; i < pages; ++i )
			if ( cache->pages[i].score > 0 && (best < 0 ||
				 cache->pages[i].score > cache->pages[best].score) ) best = i;
		// Finish a started page before reassigning its GPU scratch buffers.
		for ( int i = 0; i < 4 && !cache->failed; ++i ) {
			wiredPageFlight_t *f = cache->flights+i;
			if ( f->nextRow && !f->busy && f->revision == cache->revision ) {
				best = f->page;
				break;
			}
		}
		if ( best < 0 ) {
			// Invisible dirty pages must not stall convergence in this view.
			wired_light_accumulate( state, cache );
			break;
		}
		cache->pages[best].score = 0;
		if ( cache->compute && !cache->failed ) {
			wiredPageTarget_t target = { .frontend=state, .handle=cache->pages[best].handle, .page=best };
			wiredPageFlight_t *f = NULL, *resident = NULL;
			unsigned raw = best % WIRED_PAGE_LAYERS;
			// A layer belongs to its flight's GPU buffer. A fence must retire
			// before we reuse either the buffer or its command allocator.
			for ( int i = 0; i < 4 && !target.reuse; ++i ) {
				wiredPageFlight_t *candidate = cache->flights+i;
				if ( candidate->nextRow && candidate->revision == cache->revision ) {
					if ( candidate->page != best ) continue;
					target.layer = candidate->layer;
					target.firstRow = candidate->nextRow;
					f = candidate;
					break;
				}
				if ( !candidate->busy && !f ) f = candidate;
				if ( mix && !wired_vpage_missing( &candidate->raw, 1u << raw ) && candidate->rawId[raw] == (unsigned)best ) resident = candidate;
				if ( !state->retainPageLayers ) continue;
				int hit = wired_vpage_find( &candidate->layers, candidate->tags,
					WIRED_PAGE_LAYERS, best, wired_light_variant( mix ) );
				if ( hit >= 0 ) {
					f = candidate;
					target.layer = hit;
					target.reuse = qtrue;
				}
			}
			// A mix change leaves the shaded texels valid. Use the owning
			// flight so recomposition never needs an inter-buffer copy.
			qboolean remix = resident && !target.reuse && !target.firstRow;
			if ( remix ) f = resident;
			if ( !f ) break;
			// Skip a resident but busy flight until the next frame, instead of
			// rebuilding that same page in a different flight.
			if ( f->busy ) continue;
			const wiredWorkCost_t *cost = target.reuse ? &cache->restore : !mix ? &cache->unlit : remix ? &cache->remix : &cache->shade;
			if ( !wired_work_admit( cost, state->deferredWorkNs, WIRED_DEFERRED_BUDGET_NS,
					state->lightPagesThisFrame ) ) break;
			target.rows = target.reuse || !mix || remix ? WIRED_LIGHT_EDGE : WIRED_LIGHT_EDGE / 4;
			target.publish = target.firstRow + target.rows == WIRED_LIGHT_EDGE;
			if ( !target.firstRow && !target.reuse && state->retainPageLayers ) {
				// Keep a restore separate from the lit result it temporarily replaces.
				unsigned half = WIRED_PAGE_LAYERS/2;
				unsigned bank = mix == 0;
				uint32_t eligible = ((1u << half) - 1u) << (bank * half);
				target.layer = wired_vpage_select( &f->layers, f->tags, eligible );
			}
			target.immutableBegin = (257+2*cache->count)*sizeof(*cache->words);
			target.immutableEnd = cache->bounceStart*sizeof(*cache->words);
			int bytes = target.reuse || target.firstRow ? 0 : wired_page_pack( cache, &slot->snapshot, best );
			if ( bytes && mix ) {
				// Signed word offset into the second bank. Negative reads,
				// positive writes. Each Vulkan guard texel has its own slot.
				unsigned base = state->retainPageLayers ? WIRED_PAGE_LAYERS * 132u * 132u : WIRED_LIGHT_PIXELS;
				float offset = (float)(base + raw * 132u * 132u);
				cache->words[1].v[3] = remix ? -offset : offset;
				if ( !remix ) wired_vpage_update( &f->raw, 0, 1u << raw );
			}
			if ( (target.reuse || target.firstRow || bytes) &&
				cache->compute( cache->owner, &f->job, cache->words, bytes, &target ) == 0 ) {
				if ( target.reuse ) ++cache->reused;
				else ++cache->dispatched;
				f->layer = target.layer;
				f->nextRow = target.publish ? 0 : target.firstRow + target.rows;
				if ( state->retainPageLayers && !target.reuse ) {
					wired_vpage_update( &f->layers, 0, 1u << target.layer );
					f->tags[target.layer] = (wired_vpage_tag_t){ best, wired_light_variant( mix ), 0 };
				}
				if ( target.publish ) cache->pages[best].mix = -1;
				state->deferredWorkNs += cost->estimateNs;
				f->unlit = !mix;
				f->remix = remix;
				f->reuse = target.reuse;
				f->page = best;
				f->revision = cache->revision;
				++cache->inFlight;
				f->busy = cache->pages[best].busy = qtrue;
				++state->lightPagesThisFrame;
				continue;
			}
			cache->failed = qtrue;
		}
		if ( cache->failed && !cache->warned && state->pageLog ) {
			state->pageLog( SEV_WARN, "light-cache: GPU unavailable, using CPU reference\n" );
			cache->warned = qtrue;
		}
		++state->lightPagesThisFrame;
		if ( !wired_light_produce( state, slot, best ) ) break;
		wired_light_complete( state, cache, best );
	}
}
