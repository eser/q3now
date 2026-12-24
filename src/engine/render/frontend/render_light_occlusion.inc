// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// The segment runs from receiver to source. Reject distant models with a
// sphere before clipping against the three oriented slabs. A moving light
// may originate inside its own model. See blocked() in ral_light_page.comp.
static qboolean wired_dynamic_blocked( const wiredLightCache_t *cache, const float *start,
		const float *end, unsigned owner )
{
	if ( !cache->boxCount ) return qfalse;
	float dir[3];
	VectorSubtract( end, start, dir );
	float inv = 1.f/fmaxf(DotProduct(dir,dir),1e-19f);
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *mesh = cache->meshes+i;
		if ( owner == mesh->owner ) continue;
		const wiredLightBox_t *box = cache->boxes+i;
		float d[3], gap[3];
		VectorSubtract( box->center.v, start, d );
		float t = fminf(1,fmaxf(0,DotProduct(d,dir)*inv));
		VectorMA( d, -t, dir, gap );
		if ( DotProduct(gap,gap) > box->center.v[3] ) continue;
		float lo = .00001f, hi = .99999f;
		for ( int j = 0; j < 3 && lo <= hi; ++j ) {
			const float *axis = box->axis[j].v;
			float x = DotProduct(d,axis), v = DotProduct(dir,axis);
			if ( fabsf(v) < 1e-8f ) {
				if ( fabsf(x) > axis[3] ) lo = 2;
			} else {
				float a = (x-axis[3])/v, b = (x+axis[3])/v;
				lo = fmaxf(lo,fminf(a,b));
				hi = fminf(hi,fmaxf(a,b));
			}
		}
		if ( lo > hi ) continue;
		if ( !mesh->tree || wired_trace_tree(mesh->tree,0,mesh->words,start,dir,NULL) ) return qtrue;
	}
	return qfalse;
}

static qboolean wired_box_opaque( const renderSubmissionState_t *state, qhandle_t material )
{
	const renderMaterialSnapshot_t *m = RenderSubmission_MaterialSnapshotView(state,material);
	return !m || (!m->noDraw && !m->sky && m->alphaMode == RENDER_ALPHA_OPAQUE);
}

// Select triangles by posed area before the BVH reorders them. A small
// mesh gets one sample per triangle. A large one divides its total area
// among a fixed number of strata, including repeated hits on large faces.
static float wired_model_triangle_area( const wiredPageTri_t *tri, float normal[3] )
{
	float a[3], b[3];
	VectorSubtract(tri->v[1],tri->v[0],a);
	VectorSubtract(tri->v[2],tri->v[0],b);
	CrossProduct(a,b,normal);
	float length = sqrtf(DotProduct(normal,normal));
	if ( !(length > 1e-6f) || !isfinite(length) ) return 0;
	VectorScale(normal,1.f/length,normal);
	return .5f*length;
}

static void wired_model_surface_samples( wiredLightMesh_t *mesh, const renderModelSnapshot_t *model,
		const wiredPageTri_t *tris, int count )
{
	float normal[3], total = 0, cumulative = 0;
	for ( int i = 0; i < count; ++i ) total += wired_model_triangle_area(tris+i,normal);
	if ( !(total > 0) || !isfinite(total) ) return;
	float share = total/WIRED_LIGHT_MODEL_SAMPLES;
	qboolean small = count <= WIRED_LIGHT_MODEL_SAMPLES;
	for ( int i = 0; i < count && mesh->sampleCount < WIRED_LIGHT_MODEL_SAMPLES; ++i ) {
		const wiredPageTri_t *tri = tris+i;
		float area = wired_model_triangle_area(tri,normal);
		if ( !area ) continue;
		cumulative += area;
		while ( mesh->sampleCount < WIRED_LIGHT_MODEL_SAMPLES &&
			(small || (mesh->sampleCount+.5f)*share <= cumulative) ) {
			int id = mesh->sampleCount++;
			wiredModelSample_t *s = mesh->samples+id;
			s->batch = tri->material;
			s->area = small ? area : share;
			VectorCopy(normal,s->normal);
			float u = small ? 2.f/3.f : sqrtf(fmaxf(0,((id+.5f)*share-(cumulative-area))/area));
			float v = small ? .5f : fmodf(.25f+id*.618034f,1.f);
			float w[3] = {1-u,u*(1-v),u*v};
			for ( int j = 0; j < 3; ++j ) {
				VectorMA(s->position,w[j],tri->v[j],s->position);
				if ( model->texCoords ) {
					const float *uv = model->texCoords+2*model->indices[tri->first+j];
					for ( int a = 0; a < 2; ++a ) s->uv[a] += w[j]*uv[a];
				}
			}
			s->textured = model->texCoords && isfinite(s->uv[0]) && isfinite(s->uv[1]);
			if ( small ) break;
		}
	}
}

// Build only from referenced vertices of selected opaque surfaces. The root
// bounds follow the posed geometry, even outside the model's bind bounds.
static qboolean wired_light_mesh_build( wiredLightMesh_t *mesh, const renderModelSnapshot_t *model,
		const wiredLightPose_t *key, int triangles )
{
	wiredPageTri_t *tris = calloc(triangles,sizeof(*tris));
	vec3_t *vertices = malloc(model->vertexCount*sizeof(*vertices));
	byte *posed = calloc(model->vertexCount,1);
	wiredPageWord_t *tree = calloc(7*triangles,sizeof(*tree));
	int n = 0, cursor = 0;
	if ( !tris || !vertices || !posed || !tree ) goto done;
	for ( unsigned i = 0; i < model->batchCount; ++i ) {
		if ( !(key->batches & (UINT64_C(1)<<i)) ) continue;
		const renderModelBatch_t *b = model->batches+i;
		for ( unsigned j = 0; j < b->indexCount; j += 3 ) {
			wiredPageTri_t *tri = tris+n++;
			tri->material = i;
			tri->first = b->firstIndex+j;
			for ( unsigned k = 0; k < 3; ++k ) {
				unsigned v = model->indices[b->firstIndex+j+k];
				if ( v >= model->vertexCount || v-b->firstVertex >= b->vertexCount ) goto done;
				if ( !posed[v] ) {
					float local[3];
					wired_model_lerp(model,key->frame,key->oldFrame,key->backlerp,v,local,NULL);
					for ( int a = 0; a < 3; ++a ) {
						vertices[v][a] = key->origin[a]+local[0]*key->axis[0][a]+
							local[1]*key->axis[1][a]+local[2]*key->axis[2][a];
						if ( !isfinite(vertices[v][a]) ) goto done;
					}
					posed[v] = 1;
				}
				tri->v[k] = vertices[v];
				VectorAdd(tri->center,vertices[v],tri->center);
			}
			VectorScale(tri->center,1.f/3.f,tri->center);
		}
	}
	if ( n != triangles ) goto done;
	wired_model_surface_samples(mesh,model,tris,n);
	wired_page_tree(tree,&cursor,tris,n);
	mesh->tree = tree;
	mesh->words = cursor;
	mesh->triangles = triangles;
	mesh->pose = *key;
done:
	if ( !cursor ) free(tree);
	free(tris);
	free(vertices);
	free(posed);
	return cursor != 0;
}

static void wired_light_mesh_bounds( const wiredLightMesh_t *mesh, wiredLightBox_t *box )
{
	memset(box,0,sizeof(*box));
	for ( int a = 0; a < 3; ++a ) {
		float lo = mesh->tree[0].v[a], hi = mesh->tree[1].v[a];
		float half = .5f*(hi-lo);
		box->center.v[a] = .5f*(lo+hi);
		box->axis[a].v[a] = 1;
		box->axis[a].v[3] = half;
		box->center.v[3] += half*half;
	}
}

static qboolean wired_box_model( const renderSubmissionState_t *state, const renderEntityCommand_t *cmd,
		wiredLightBox_t *box, wiredLightMesh_t *mesh, int budget )
{
	const refEntity_t *e = &cmd->entity;
	if ( e->reType != RT_MODEL || e->hModel <= 0 ||
		(e->renderfx & (RF_FIRST_PERSON|RF_DEPTHHACK|RF_NOSHADOW|WIRED_RF_SHADOW_SHELL)) ||
		((e->renderfx & RF_FORCE_ENT_ALPHA) && e->shader.rgba[3] < 255) ) return qfalse;
	if ( e->customShader && !wired_box_opaque(state,e->customShader) ) return qfalse;
	renderModelSnapshot_t model;
	qboolean ready = state->lightModelSnapshot ? state->lightModelSnapshot(e->hModel,&model)
		: RenderSubmission_ModelSnapshot(state,e->hModel,&model);
	if ( ready && model.frameCount && model.batches && model.batchCount && model.batchCount <= 64 &&
		model.indices && model.vertexCount && model.positions ) {
		wiredLightPose_t key = {0};
		key.generation = model.generation;
		key.handle = e->hModel;
		key.frame = e->frame < 0 ? 0 : (unsigned)e->frame % model.frameCount;
		key.oldFrame = e->oldframe < 0 ? key.frame : (unsigned)e->oldframe % model.frameCount;
		key.backlerp = key.oldFrame == key.frame ? 0 : fminf(1,fmaxf(0,e->backlerp));
		VectorCopy(e->origin,key.origin);
		memcpy(key.axis,e->axis,sizeof(key.axis));
		unsigned triangles = 0;
		for ( unsigned i = 0; i < model.batchCount; ++i ) {
			const renderModelBatch_t *b = model.batches+i;
			if ( !wired_model_surface_selected(&model,e,i) || !b->indexCount ||
				!wired_box_opaque(state,RenderSubmission_EntityBatchMaterial(state,cmd,b)) ) continue;
			if ( b->firstIndex > model.indexCount || b->indexCount > model.indexCount-b->firstIndex ||
				b->indexCount%3 || b->indexCount/3 > WIRED_LIGHT_TRIANGLES-triangles ) {
				triangles = WIRED_LIGHT_TRIANGLES+1;
				break;
			}
			key.batches |= UINT64_C(1)<<i;
			triangles += b->indexCount/3;
		}
		if ( !triangles ) return qfalse;
		if ( triangles <= (unsigned)budget ) {
			if ( mesh->tree && !memcmp(&key,&mesh->pose,sizeof(key)) ) {
				wired_light_mesh_bounds(mesh,box);
				return qtrue;
			}
			wiredLightMesh_t replacement = {0};
			if ( wired_light_mesh_build(&replacement,&model,&key,triangles) ) {
				free(mesh->tree);
				*mesh = replacement;
				wired_light_mesh_bounds(mesh,box);
				return qtrue;
			}
		}
	}
	vec3_t mins, maxs;
	if ( state->lightModelBounds ) state->lightModelBounds(e->hModel,mins,maxs);
	else RenderSubmission_ModelBounds(state,e->hModel,mins,maxs);
	VectorCopy( e->origin, box->center.v );
	float radius2 = 0;
	for ( int j = 0; j < 3; ++j ) {
		float length = sqrtf(DotProduct(e->axis[j],e->axis[j]));
		if ( !(length > 1e-6f) || !isfinite(length) || !(maxs[j] >= mins[j]) ) return qfalse;
		float half = .5f*(maxs[j]-mins[j])*length;
		float mid = .5f*(mins[j]+maxs[j]);
		VectorMA( box->center.v, mid, e->axis[j], box->center.v );
		VectorScale( e->axis[j], 1.f/length, box->axis[j].v );
		box->axis[j].v[3] = half;
		radius2 += half*half;
	}
	if ( !(radius2 > 0) || !isfinite(radius2) ) return qfalse;
	for ( int j = 0; j < 3; ++j ) if ( !isfinite(box->center.v[j]) ) return qfalse;
	box->center.v[3] = radius2;
	free(mesh->tree);
	*mesh = (wiredLightMesh_t){0};
	return qtrue;
}
