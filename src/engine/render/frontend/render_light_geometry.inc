// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "render_diffuse_mean.h"

// Index zero retains the old grey response for unregistered geometry.
static unsigned wired_page_material( const renderSubmissionState_t *state,
		wiredLightCache_t *cache, qhandle_t handle, byte *resolved )
{
	uint32_t index;
	if ( !RenderSubmission_MaterialIndex( state, handle, &index ) ) return 0;
	if ( resolved[index] ) return index+1;
	resolved[index] = 1;
	const renderMaterialRecord_t *record = &state->materials[index];
	const renderMaterialSnapshot_t *m = &record->snapshot;
	float *rgb = cache->reflectance[index+1];
	VectorCopy( cache->reflectance[0], rgb );
	if ( m->lighting.ready ) {
		for ( int j = 0; j < 3; ++j )
			rgb[j] = (float)m->lighting.diffuseReflectanceQ16[j]/RENDER_MATERIAL_LIGHTING_Q16_ONE;
	} else if ( state->lightDiffuseMean ) {
		if ( !state->lightDiffuseMean( record->name, rgb ) ) return 0;
	} else if ( m->ready && m->rgba8 && m->width && m->height ) {
		wired_diffuse_mean( m->rgba8, m->width, m->height, m->srgb, rgb );
	}
	return index+1;
}

// Same vec4 stream for CPU validation and all compute targets. Internal nodes
// contain two bounds and an absolute escape index. Leaves store v0,e1,e2.
typedef struct { const renderWorldVertex_t *v[3]; float center[3]; unsigned material; } wiredPageTri_t;

static void wired_page_tree( wiredPageWord_t *words, int *cursor, wiredPageTri_t *tris, int n )
{
	int start = *cursor;
	float low[3], high[3];
	memcpy( low, tris->v[0]->position, sizeof(low) );
	memcpy( high, low, sizeof(high) );
	for ( int i = 0; i < n; ++i )
		for ( int j = 0; j < 3; ++j )
			for ( int k = 0; k < 3; ++k ) {
				float x = tris[i].v[j]->position[k];
				if ( x < low[k] ) low[k] = x;
				if ( x > high[k] ) high[k] = x;
			}
	int axis = 0;
	for ( int j = 1; j < 3; ++j )
		if ( high[j]-low[j] > high[axis]-low[axis] ) axis = j;
	*cursor += 2;
	for ( int j = 0; j < 3; ++j ) {
		words[start].v[j] = low[j] - .001f;
		words[start+1].v[j] = high[j] + .001f;
	}
	if ( n <= 4 ) {
		for ( int i = 0; i < n; ++i ) {
			const float *a = tris[i].v[0]->position;
			wiredPageWord_t *leaf = words + *cursor;
			memcpy( leaf->v, a, 3*sizeof(float) );
			for ( int j = 1; j < 3; ++j )
				VectorSubtract( tris[i].v[j]->position, a, leaf[j].v );
			// Edge w is unused by GPU visibility queries.
			leaf[1].v[3] = (float)tris[i].material;
			*cursor += 3;
		}
	} else {
		int mid = 0;
		float split = .5f*(low[axis]+high[axis]);
		for ( int i = 0; i < n; ++i ) {
			if ( tris[i].center[axis] >= split ) continue;
			wiredPageTri_t tmp = tris[i];
			tris[i] = tris[mid];
			tris[mid++] = tmp;
		}
		if ( mid <= n/8 || mid >= n-n/8 ) mid = n/2;
		wired_page_tree( words, cursor, tris, mid );
		wired_page_tree( words, cursor, tris+mid, n-mid );
	}
	words[start].v[3] = (float)*cursor;
}

static qboolean wired_page_geometry( const renderSubmissionState_t *state, wiredLightCache_t *cache, const renderWorldSnapshot_t *world )
{
	byte resolved[RENDER_SUBMISSION_MAX_MATERIALS] = {0};
	VectorSet( cache->reflectance[0], .32f, .32f, .32f );
	unsigned count = 0;
	for ( unsigned i = 0; i < world->batchCount; ++i ) {
		const renderWorldBatch_t *b = world->batches+i;
		if ( !b->noDraw && !b->sky && b->alphaMode == RENDER_ALPHA_OPAQUE && b->depthWrite )
			count += b->indexCount/3;
	}
	if ( !count || count > 500000 ) return qfalse;
	wiredPageTri_t *tris = malloc( count*sizeof(*tris) );
	if ( !tris ) return qfalse;
	int n = 0;
	for ( unsigned i = 0; i < world->batchCount; ++i ) {
		const renderWorldBatch_t *b = world->batches+i;
		if ( b->noDraw || b->sky || b->alphaMode != RENDER_ALPHA_OPAQUE || !b->depthWrite ) continue;
		unsigned material = wired_page_material( state, cache, b->baseMaterial, resolved );
		for ( unsigned j = 0; j+2 < b->indexCount; j+=3 ) {
			wiredPageTri_t *tri = &tris[n++];
			tri->material = material;
			for ( int k = 0; k < 3; ++k )
				tri->v[k] = world->vertices + world->indices[b->firstIndex+j+k];
			for ( int k = 0; k < 3; ++k )
				tri->center[k] = (tri->v[0]->position[k]+tri->v[1]->position[k]+tri->v[2]->position[k])/3;
		}
	}
	// Keep BVH offsets stable when the editable light list grows.
	int start = 257 + WIRED_LIGHT_LIMIT*2;
	cache->words = calloc( start + 7*count, sizeof(*cache->words) );
	if ( cache->words ) {
		cache->treeEnd = start;
		wired_page_tree( cache->words, &cache->treeEnd, tris, n );
		cache->words[0] = (wiredPageWord_t){{ start, start, cache->treeEnd, 0 }};
	}
	free( tris );
	return cache->words ? qtrue : qfalse;
}

// Decode static probes once, immediately after the BVH. Alpha is validity,
// so both the scalar and shader paths can normalize the same eight weights.
static void wired_page_prepare_grid( wiredLightCache_t *cache )
{
	const mapFile_t *map = cache->map;
	cache->receiverStart = cache->treeEnd;
	if ( map->numGridPoints > 4194304-cache->treeEnd-4099 ||
		!wired_light_grid_layout( map, cache->size, cache->origin, cache->bounds ) ) {
		cache->bounds[0] = 0;
		return;
	}
	int end = cache->treeEnd + map->numGridPoints;
	wiredPageWord_t *words = realloc( cache->words, end*sizeof(*words) );
	if ( !words ) {
		cache->bounds[0] = 0;
		return;
	}
	cache->words = words;
	cache->capacity = cache->receiverStart = end;
	float linear[256];
	for ( int i = 0; i < 256; ++i ) {
		float x = i/255.f;
		linear[i] = x <= .04045f ? x/12.92f : powf((x+.055f)/1.055f, 2.4f);
	}
	for ( int i = 0; i < map->numGridPoints; ++i ) {
		const byte *src = map->lightGridData + 8*i;
		words[cache->treeEnd+i] = (wiredPageWord_t){{ linear[src[0]], linear[src[1]], linear[src[2]],
			(src[0] | src[1] | src[2]) ? 1.f : 0.f }};
	}
}

static wiredPageWord_t wired_page_candidates( const wiredLightCache_t *, const renderWorldBatch_t *, const renderWorldSnapshot_t * );

static int wired_page_pack( wiredLightCache_t *cache, const renderWorldSnapshot_t *world, int page )
{
	// One screen-independent bin per 8x8 workgroup. Keep receivers in draw order.
	int counts[256] = {0}, cursor = cache->receiverStart;
	for ( int pass = 0; pass < 2; ++pass ) {
		int offset = cache->receiverStart;
		for ( unsigned i = 0; i < world->batchCount; ++i ) {
			const renderWorldBatch_t *b = world->batches+i;
			if ( b->lightmapIndex != page || b->sky || b->noDraw ) continue;
			wiredPageWord_t patches = {{0}};
			if ( pass && cache->target ) patches = wired_page_candidates( cache, b, world );
			for ( unsigned j = 0; j+2 < b->indexCount; j+=3 ) {
				const renderWorldVertex_t *v[3];
				int lo[2] = {15,15}, hi[2] = {0,0};
				for ( int k = 0; k < 3; ++k ) {
					v[k] = world->vertices + world->indices[b->firstIndex+j+k];
					for ( int a = 0; a < 2; ++a ) {
						float x = v[k]->lightmapCoord[a]*128-.5f;
						if ( !(fabsf(x)<=129) ) return 0;
						int l = (int)fmaxf(0,(x-.001f)/8), h = (int)fminf(15,(x+.001f)/8);
						if ( l < lo[a] ) lo[a] = l;
						if ( h > hi[a] ) hi[a] = h;
					}
				}
				if ( pass ) {
					cache->words[offset+6] = patches;
					for ( int k = 0; k < 3; ++k ) {
						float *p = cache->words[offset+k].v, *n = cache->words[offset+k+3].v;
						memcpy( p, v[k]->position, 3*sizeof(float) );
						memcpy( n, v[k]->normal, 3*sizeof(float) );
						p[3] = v[k]->lightmapCoord[0]*128-.5f;
						n[3] = v[k]->lightmapCoord[1]*128-.5f;
					}
				}
				for ( int y = lo[1]; y <= hi[1]; ++y )
					for ( int x = lo[0]; x <= hi[0]; ++x ) {
						int tile = y*16+x;
						if ( pass ) cache->words[counts[tile]++].v[0] = offset;
						else ++counts[tile];
					}
				offset += 7;
			}
		}
		if ( pass ) break;
		cursor = offset;
		for ( int i = 0; i < 256; ++i ) {
			int first = cursor;
			cursor += counts[i];
			cache->words[i+1] = (wiredPageWord_t){{ first,cursor,0,0 }};
			counts[i] = first;
		}
		// Footer holds the grid transform, blend and original page for uncovered texels.
		if ( cursor > 4194304 - 4099 ) return 0;
		cache->words[0].v[3] = cursor;
		cursor += 3 + WIRED_LIGHT_PIXELS/4;
		if ( cursor > cache->capacity ) {
			wiredPageWord_t *newWords = realloc( cache->words, cursor*sizeof(*newWords) );
			if ( !newWords ) return 0;
			cache->words = newWords;
			cache->capacity = cursor;
		}
	}
	for ( int i = 0; i < cache->count; ++i ) {
		const wiredStaticLight_t *l = cache->lights+i;
		cache->words[257+i*2] = (wiredPageWord_t){{ l->pos[0],l->pos[1],l->pos[2],l->power }};
		cache->words[258+i*2] = (wiredPageWord_t){{ l->color[0],l->color[1],l->color[2],0 }};
	}
	cache->words[0].v[0] = 257 + 2*cache->count;
	wiredPageWord_t *tail = cache->words + (int)cache->words[0].v[3];
	for ( int axis = 0; axis < 3; ++axis ) {
		tail[0].v[axis] = cache->origin[axis];
		tail[1].v[axis] = cache->bounds[0] ? cache->size[axis] : 1;
		tail[2].v[axis] = cache->bounds[axis];
	}
	tail[0].v[3] = cache->target;
	tail[1].v[3] = tail[2].v[3] = 0;
	const byte *original = cache->map->lightmapData + (size_t)page*sizeof(cache->rgb);
	for ( int i = 0; i < WIRED_LIGHT_PIXELS; ++i ) {
		const byte *src = original + 3*i;
		tail[3+i/4].v[i%4] = src[0] | (src[1]<<8) | (src[2]<<16);
	}
	return cursor*sizeof(*cache->words);
}

// Scalar reference for hosts without compute. The source and endpoint biases
// match ral_light_page.comp so a fallback cannot light through a wall.
static qboolean wired_page_trace( const wiredLightCache_t *cache,
	const float *start, const float *dir, float *nearest, float *hitNormal, unsigned *material )
{
	float inv[3], limit = .99999f;
	qboolean hit = qfalse;
	for ( int j = 0; j < 3; ++j ) {
		inv[j] = 1/(fabsf(dir[j]) < 1e-19f ? 1e-19f : dir[j]);
	}
	for ( int i = (int)cache->words[0].v[1]; i < cache->treeEnd; ) {
		const float *a = cache->words[i].v, *b = cache->words[i+1].v;
		if ( a[3] > 0 ) {
			float lo = 0, hi = limit;
			for ( int j = 0; j < 3; ++j ) {
				float x = (a[j]-start[j])*inv[j], y = (b[j]-start[j])*inv[j];
				lo = fmaxf(lo,fminf(x,y));
				hi = fminf(hi,fmaxf(x,y));
			}
			i = lo > hi ? (int)a[3] : i+2;
		} else {
			const float *e = cache->words[i+2].v;
			float p[3], s[3], q[3];
			CrossProduct( dir, e, p );
			float det = DotProduct( b, p );
			i += 3;
			if ( fabsf(det) <= 1e-7f ) continue;
			VectorSubtract( start, a, s );
			CrossProduct( s, b, q );
			float u = DotProduct(s,p)/det, v = DotProduct(dir,q)/det, t = DotProduct(e,q)/det;
			if ( u>=0 && v>=0 && u+v<=1 && t>.00001f && t<limit ) {
				if ( !nearest ) return qtrue;
				hit = qtrue;
				*nearest = limit = t;
				*material = (unsigned)b[3];
				CrossProduct( b, e, hitNormal );
				float len = sqrtf(DotProduct(hitNormal,hitNormal));
				float sign = DotProduct(hitNormal,dir) > 0 ? -1.f : 1.f;
				for ( int j = 0; j < 3; ++j ) hitNormal[j] *= sign/len;
			}
		}
	}
	return hit;
}

static qboolean wired_page_blocked( const wiredLightCache_t *cache,
	const float *pos, const float *normal, const float *delta, float length )
{
	float start[3], dir[3];
	float offset = fminf(.5f, length*.1f);
	for ( int j = 0; j < 3; ++j ) {
		start[j] = pos[j]+offset*normal[j];
		dir[j] = delta[j]-offset*normal[j];
	}
	return wired_page_trace( cache, start, dir, NULL, NULL, NULL );
}

// Six equal solid-angle samples per source. Trace only original emitters,
// so a reflected patch can never feed another patch. Positions are biased
// into the source hemisphere to avoid hitting the reflector a second time.
static void wired_page_bounces( wiredLightCache_t *cache )
{
	int cursor = cache->bounceStart;
	for ( int i = 0; i < cache->count; ++i ) {
		const wiredStaticLight_t *light = cache->lights+i;
		if ( light->power <= 0 ) continue;
		float range = sqrtf(light->power*1024);
		for ( int k = 0; k < 6; ++k ) {
			float dir[3] = {0}, normal[3], t;
			dir[k/2] = (k&1) ? range : -range;
			unsigned material;
			if ( !wired_page_trace( cache, light->pos, dir, &t, normal, &material ) ) continue;
			const float *rho = cache->reflectance[material];
			float distance = range*t;
			float incidence = fabsf(normal[k/2]);
			float gap = fminf(.5f,distance*.1f);
			// Lambertian diffuse reflector. Bound the projected patch area and
			// soften near-field singularities for this sparse quadrature.
			float r2 = distance*distance;
			float area = fminf(4096.f, (4.f/6.f)*r2);
			float flux = area*incidence*8.f*light->power*
				(1.f/(r2+256.f)-1.f/(range*range+256.f));
			if ( flux <= 0 ) continue;
			for ( int j = 0; j < 3; ++j ) {
				cache->words[cursor].v[j] = light->pos[j]+dir[j]*t+normal[j]*gap;
				cache->words[cursor+1].v[j] = normal[j];
				cache->words[cursor+2].v[j] = flux*light->color[j]*rho[j];
			}
			cache->words[cursor].v[3] = 1024.f + area;
			cache->words[cursor+1].v[3] = cache->words[cursor+2].v[3] = 0;
			cursor += 3;
		}
	}
	cache->receiverStart = cursor;
}

// Keep the four strongest nearby patches per surface. The second segment
// gets a per-texel visibility test, including across lightmap islands.
static wiredPageWord_t wired_page_candidates( const wiredLightCache_t *cache, const renderWorldBatch_t *batch, const renderWorldSnapshot_t *world )
{
	wiredPageWord_t result = {{0}};
	float scores[4] = {0};
	if ( !batch->indexCount ) return result;
	const renderWorldVertex_t *vertex = world->vertices+world->indices[batch->firstIndex];
	for ( int i = cache->bounceStart; i < cache->receiverStart; i += 3 ) {
		const float *p = cache->words[i].v, *flux = cache->words[i+2].v;
		float d[3];
		VectorSubtract( batch->boundsCenter, p, d );
		float facing = DotProduct(d,cache->words[i+1].v);
		float r2 = DotProduct(d,d), radius = 256.f+batch->boundsRadius;
		if ( r2 >= radius*radius || facing <= -batch->boundsRadius ) continue;
		float receiver = 1.f;
		if ( batch->surfaceType == RENDER_WORLD_SURFACE_PLANAR ) {
			float toPatch[3];
			VectorSubtract( p, vertex->position, toPatch );
			receiver = DotProduct(toPatch,vertex->normal);
			if ( receiver <= 0 ) continue;
			receiver /= sqrtf(r2+1);
		}
		float score = (flux[0]+flux[1]+flux[2])*receiver*
			fmaxf(0.f,facing+.25f*batch->boundsRadius)/((r2+p[3])*sqrtf(r2+1));
		int low = 0;
		for ( int k = 1; k < 4; ++k ) if ( scores[k] < scores[low] ) low = k;
		if ( score > scores[low] ) {
			scores[low] = score;
			result.v[low] = i;
		}
	}
	return result;
}
