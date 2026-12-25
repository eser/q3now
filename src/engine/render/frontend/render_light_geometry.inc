// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Index zero retains the old grey response for unregistered geometry.
static unsigned wired_page_material( const renderSubmissionState_t *state,
		wiredLightCache_t *cache, qhandle_t handle )
{
	uint32_t index;
	if ( !RenderSubmission_MaterialIndex( state, handle, &index ) ) return 0;
	const renderMaterialRecord_t *record = &state->materials[index];
	const renderMaterialSnapshot_t *m = &record->snapshot;
	if ( m->generation && cache->materialGeneration[index] == m->generation ) return index+1;
	cache->materialGeneration[index] = m->generation;
	cache->diffuse[index+1].width = 0;
	float *rgb = cache->reflectance[index+1];
	VectorCopy( cache->reflectance[0], rgb );
	if ( m->lighting.ready ) {
		for ( int j = 0; j < 3; ++j )
			rgb[j] = (float)m->lighting.diffuseReflectanceQ16[j]/RENDER_MATERIAL_LIGHTING_Q16_ONE;
	} else if ( state->lightDiffuse ) {
		if ( !state->lightDiffuse( record->name, rgb, &cache->diffuse[index+1] ) ) return 0;
	} else if ( m->ready && m->rgba8 && m->width && m->height ) {
		wired_diffuse_mean( m->rgba8, m->width, m->height, m->srgb, rgb );
		wired_diffuse_map( &cache->diffuse[index+1], m->rgba8, m->width, m->height, m->srgb, m->clampToEdge );
	}
	return index+1;
}

// Same vec4 stream for CPU validation and all compute targets. Internal nodes
// contain two bounds and an absolute escape index. Leaves store v0,e1,e2.
typedef struct { const float *v[3]; float center[3]; unsigned material, first; wiredModelFace_t *face; } wiredPageTri_t;

static void wired_page_tree( wiredPageWord_t *words, int *cursor, wiredPageTri_t *tris, int n )
{
	int start = *cursor;
	float low[3], high[3];
	memcpy( low, tris->v[0], sizeof(low) );
	memcpy( high, low, sizeof(high) );
	for ( int i = 0; i < n; ++i )
		for ( int j = 0; j < 3; ++j )
			for ( int k = 0; k < 3; ++k ) {
				float x = tris[i].v[j][k];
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
			const float *a = tris[i].v[0];
			wiredPageWord_t *leaf = words + *cursor;
			if ( tris[i].face ) tris[i].face->leaf = *cursor;
			memcpy( leaf->v, a, 3*sizeof(float) );
			for ( int j = 1; j < 3; ++j )
				VectorSubtract( tris[i].v[j], a, leaf[j].v );
			// Edge w is unused by GPU visibility queries.
			leaf[1].v[3] = (float)tris[i].material;
			leaf[2].v[3] = (float)tris[i].first;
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
	cache->world = world;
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
		unsigned material = wired_page_material( state, cache, b->baseMaterial );
		for ( unsigned j = 0; j+2 < b->indexCount; j+=3 ) {
			wiredPageTri_t *tri = &tris[n++];
			tri->face = NULL;
			tri->material = material;
			tri->first = b->firstIndex+j;
			for ( int k = 0; k < 3; ++k )
				tri->v[k] = world->vertices[world->indices[b->firstIndex+j+k]].position;
			for ( int k = 0; k < 3; ++k )
				tri->center[k] = (tri->v[0][k]+tri->v[1][k]+tri->v[2][k])/3;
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

static wiredLightGather_t wired_page_candidates( wiredLightCache_t *, const renderWorldBatch_t *, const renderWorldSnapshot_t * );

static int wired_page_pack( wiredLightCache_t *cache, const renderWorldSnapshot_t *world, int page )
{
	// One screen-independent bin per 8x8 workgroup. Keep receivers in draw order.
	int counts[256] = {0}, cursor = cache->receiverStart;
	int boxes = 0;
	for ( int i = 0; i < cache->boxCount; ++i ) boxes += !cache->meshes[i].tree;
	for ( int pass = 0; pass < 2; ++pass ) {
		int offset = cache->receiverStart;
		for ( unsigned i = 0; i < world->batchCount; ++i ) {
			const renderWorldBatch_t *b = world->batches+i;
			if ( b->lightmapIndex != page || b->sky || b->noDraw ) continue;
			// One packed offset list per surface, shared by all its triangles.
			// Both passes reserve the same space, including on baked restores.
			wiredPageWord_t gather = {{0}};
			if ( pass && cache->target ) {
				wiredLightGather_t patches = wired_page_candidates( cache, b, world );
				memcpy( cache->words+offset, patches.offsets, sizeof(patches.offsets) );
				gather.v[0] = offset;
				gather.v[1] = patches.count;
			}
			offset += WIRED_LIGHT_GATHER_LIMIT/4;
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
					cache->words[offset+6] = gather;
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
		if ( cursor > 4194304 - 4099 - 4*boxes - cache->meshWords ) return 0;
		cache->words[0].v[3] = cursor;
		cursor += 3 + WIRED_LIGHT_PIXELS/4;
		// Tile 2 only uses xy. Its spare components index the mutable boxes.
		cache->words[2].v[2] = cursor;
		cursor += 4*boxes;
		cache->words[2].v[3] = cursor;
		cache->words[3].v[2] = cursor;
		cursor += cache->meshWords;
		cache->words[3].v[3] = cursor;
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
	int boxWord = (int)cache->words[2].v[2], meshWord = (int)cache->words[3].v[2];
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *m = cache->meshes+i;
		if ( m->tree ) {
			memcpy( cache->words+meshWord, m->tree, m->words*sizeof(*m->tree) );
			meshWord += m->words;
		} else {
			memcpy( cache->words+boxWord, cache->boxes+i, sizeof(cache->boxes[i]) );
			cache->words[boxWord].v[3] = (float)m->owner;
			boxWord += 4;
		}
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
typedef struct {
	float normal[3], t, u, v;
	unsigned material, first;
} wiredPageHit_t;

static qboolean wired_trace_tree( const wiredPageWord_t *words, int first, int end,
	const float *start, const float *dir, wiredPageHit_t *result )
{
	float inv[3], limit = .99999f;
	qboolean hit = qfalse;
	for ( int j = 0; j < 3; ++j ) {
		inv[j] = 1/(fabsf(dir[j]) < 1e-19f ? 1e-19f : dir[j]);
	}
	for ( int i = first; i < end; ) {
		const float *a = words[i].v, *b = words[i+1].v;
		if ( a[3] > 0 ) {
			float lo = 0, hi = limit;
			for ( int j = 0; j < 3; ++j ) {
				float x = (a[j]-start[j])*inv[j], y = (b[j]-start[j])*inv[j];
				lo = fmaxf(lo,fminf(x,y));
				hi = fminf(hi,fmaxf(x,y));
			}
			i = lo > hi ? (int)a[3] : i+2;
		} else {
			const float *e = words[i+2].v;
			float p[3], s[3], q[3];
			CrossProduct( dir, e, p );
			float det = DotProduct( b, p );
			i += 3;
			if ( fabsf(det) <= 1e-7f ) continue;
			VectorSubtract( start, a, s );
			CrossProduct( s, b, q );
			float u = DotProduct(s,p)/det, v = DotProduct(dir,q)/det, t = DotProduct(e,q)/det;
			if ( u>=0 && v>=0 && u+v<=1 && t>.00001f && t<limit ) {
				if ( !result ) return qtrue;
				hit = qtrue;
				result->t = limit = t;
				result->u = u;
				result->v = v;
				result->material = (unsigned)b[3];
				result->first = (unsigned)e[3];
				float *hitNormal = result->normal;
				CrossProduct( b, e, hitNormal );
				float len = sqrtf(DotProduct(hitNormal,hitNormal));
				float sign = DotProduct(hitNormal,dir) > 0 ? -1.f : 1.f;
				for ( int j = 0; j < 3; ++j ) hitNormal[j] *= sign/len;
			}
		}
	}
	return hit;
}

static qboolean wired_page_trace( const wiredLightCache_t *cache,
	const float *start, const float *dir, wiredPageHit_t *result )
{
	return wired_trace_tree(cache->words,(int)cache->words[0].v[1],cache->treeEnd,start,dir,result);
}

#include "render_light_occlusion.inc"

static qboolean wired_page_blocked( const wiredLightCache_t *cache,
	const float *pos, const float *normal, const float *delta, float length, unsigned owner )
{
	float start[3], dir[3];
	float offset = fminf(.5f, length*.1f);
	for ( int j = 0; j < 3; ++j ) {
		start[j] = pos[j]+offset*normal[j];
		dir[j] = delta[j]-offset*normal[j];
	}
	float end[3];
	VectorAdd( pos, delta, end );
	return wired_dynamic_blocked(cache,start,end,owner) || wired_page_trace( cache, start, dir, NULL );
}

typedef struct {
	wiredPageHit_t hit;
	float dir[3], rho[3], weight;
	qboolean valid;
} wiredBounceRay_t;

static void wired_bounce_albedo( const wiredLightCache_t *cache, wiredBounceRay_t *ray )
{
	const wiredPageHit_t *hit = &ray->hit;
	VectorCopy( cache->reflectance[hit->material], ray->rho );
	const wiredDiffuseMap_t *map = &cache->diffuse[hit->material];
	if ( !map->width ) return;
	const uint32_t *indices = cache->world->indices + hit->first;
	const renderWorldVertex_t *vertices = cache->world->vertices;
	float uv[2];
	for ( int j = 0; j < 2; ++j ) {
		// Interpolate unwrapped UVs before applying the texture's address mode.
		uv[j] = (1-hit->u-hit->v)*vertices[indices[0]].texCoord[j]
			+ hit->u*vertices[indices[1]].texCoord[j] + hit->v*vertices[indices[2]].texCoord[j];
		if ( !isfinite(uv[j]) ) return;
	}
	wired_diffuse_sample( map, uv, ray->rho );
}

static void wired_bounce_trace( wiredLightCache_t *cache, const wiredStaticLight_t *light,
		wiredBounceRay_t *ray )
{
	cache->rays++;
	ray->valid = wired_page_trace( cache, light->pos, ray->dir, &ray->hit );
	if ( !ray->valid ) return;
	wired_bounce_albedo( cache, ray );
	if ( cache->diffuse[ray->hit.material].width ) cache->uvHits++;
}

#include "render_light_emissive.inc"
#include "render_light_multibounce.inc"

// Compare adjacent cardinal samples in each octant. Resolve silhouettes,
// depth jumps and diffuse colour boundaries with one extra diagonal.
static qboolean wired_bounce_edge( const wiredBounceRay_t *a, const wiredBounceRay_t *b )
{
	if ( a->valid != b->valid ) return qtrue;
	if ( !a->valid ) return qfalse;
	if ( fmaxf(a->hit.t,b->hit.t) > 2*fminf(a->hit.t,b->hit.t) ) return qtrue;
	for ( int j = 0; j < 3; ++j )
		if ( fabsf(a->rho[j]-b->rho[j]) > .2f ) return qtrue;
	return qfalse;
}

static float wired_bounce_flux( const wiredStaticLight_t *light, const wiredBounceRay_t *ray,
		float range, float area )
{
	float distance = range*ray->hit.t;
	float incidence = fabsf(DotProduct(ray->hit.normal,ray->dir))/range;
	return ray->weight*area*incidence*8.f*light->power*
		(1.f/(distance*distance+256.f)-1.f/(range*range+256.f));
}

static void wired_page_bounces( wiredLightCache_t *cache )
{
	int cursor = cache->emitterEnd;
	cache->rays = cache->refined = cache->uvHits = 0;
	cache->historyCursor = 0;
	cache->historyPass = 1;
	for ( int i = 0; i < cache->count; ++i ) {
		const wiredStaticLight_t *light = cache->lights+i;
		if ( light->power <= 0 ) continue;
		float range = sqrtf(light->power*1024);
		wiredBounceRay_t rays[WIRED_LIGHT_MAX_RAYS] = {0};
		int count = 6;
		for ( int k = 0; k < 6; ++k ) {
			rays[k].dir[k/2] = (k&1) ? range : -range;
			rays[k].weight = 1;
			wired_bounce_trace( cache, light, &rays[k] );
		}
		for ( int octant = 0; octant < 8; ++octant ) {
			wiredBounceRay_t *axis[3];
			for ( int j = 0; j < 3; ++j ) axis[j] = &rays[2*j+((octant>>j)&1)];
			if ( !wired_bounce_edge(axis[0],axis[1]) && !wired_bounce_edge(axis[1],axis[2])
				&& !wired_bounce_edge(axis[2],axis[0]) ) continue;
			// Half of each axis's quarter-share goes to the diagonal.
			// Misses keep their share of escaped light. Total weight stays six.
			wiredBounceRay_t *extra = &rays[count++];
			for ( int j = 0; j < 3; ++j ) {
				extra->dir[j] = axis[j]->dir[j]/sqrtf(3.f);
				axis[j]->weight -= .125f;
			}
			extra->weight = .375f;
			wired_bounce_trace( cache, light, extra );
			cache->refined++;
		}
		for ( int k = 0; k < count; ++k ) {
			const wiredBounceRay_t *ray = &rays[k];
			if ( !ray->valid ) continue;
			const float *normal = ray->hit.normal;
			float distance = range*ray->hit.t;
			float gap = fminf(.5f,distance*.1f);
			float r2 = distance*distance;
			float area = fminf(4096.f, (4.f/6.f)*r2);
			float flux = wired_bounce_flux( light, ray, range, area );
			if ( flux <= 0 ) continue;
			for ( int j = 0; j < 3; ++j ) {
				cache->words[cursor].v[j] = light->pos[j]+ray->dir[j]*ray->hit.t+normal[j]*gap;
				cache->words[cursor+1].v[j] = normal[j];
				cache->words[cursor+2].v[j] = flux*light->color[j]*ray->rho[j];
			}
			if ( cache->history ) {
				// The adaptive ray order is deterministic for an unchanged light.
				// Repacking after edits may change the word offset of later lights.
				wiredBounceHistory_t *h = cache->history + i*WIRED_LIGHT_MAX_RAYS + k;
				h->word = cursor;
				if ( !h->attempts ) {
					h->material = ray->hit.material;
					h->distance = distance;
					h->weight = ray->weight;
					h->accepted = h->attempts = 1;
					VectorCopy( ray->dir, h->dir );
					VectorCopy( cache->words[cursor+2].v, h->mean );
					VectorCopy( h->mean, h->published );
				}
				VectorCopy( h->published, cache->words[cursor+2].v );
			}
			if ( cache->links ) {
				wiredBounceLink_t *link = cache->links+(cursor-cache->emitterEnd)/3;
				link->parent = -1-i;
				VectorCopy( cache->words[cursor+2].v, link->transfer );
			}
			cache->words[cursor].v[3] = 1024.f + area;
			cache->words[cursor+1].v[3] = cache->words[cursor+2].v[3] = 0;
			cursor += 3;
		}
	}
	wired_light_paths( cache, cache->bounceStart, cache->emitterEnd, cursor, qfalse );
	wired_moving_paths( cache );
}

// Stable descending order keeps the strongest estimates first. The exact
// geometry term and occlusion are evaluated separately at each texel.
static wiredLightGather_t wired_page_candidates( wiredLightCache_t *cache, const renderWorldBatch_t *batch, const renderWorldSnapshot_t *world )
{
	wiredLightGather_t result = {0};
	float scores[WIRED_LIGHT_GATHER_LIMIT] = {0};
	if ( !batch->indexCount ) return result;
	const renderWorldVertex_t *vertex = world->vertices+world->indices[batch->firstIndex];
	for ( int i = cache->bounceStart; i < cache->receiverStart; i += 3 ) {
		const float *p = cache->words[i].v, *flux = cache->words[i+2].v;
		if ( flux[3] < 0 ) continue; // Explicit proxy owns direct lighting.
		float d[3];
		VectorSubtract( batch->boundsCenter, p, d );
		float facing = DotProduct(d,cache->words[i+1].v);
		float range2 = cache->words[i+1].v[3];
		float r2 = DotProduct(d,d), radius = (range2 ? sqrtf(range2) : 256.f)+batch->boundsRadius;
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
		if ( !(score > scores[cache->gatherLimit-1]) ) continue;
		if ( result.count < cache->gatherLimit ) ++result.count;
		int k = result.count-1;
		while ( k && scores[k-1] < score ) {
			scores[k] = scores[k-1];
			result.offsets[k] = result.offsets[k-1];
			--k;
		}
		scores[k] = score;
		result.offsets[k] = i;
	}
	if ( result.count > cache->gatherPeak ) cache->gatherPeak = result.count;
	return result;
}
