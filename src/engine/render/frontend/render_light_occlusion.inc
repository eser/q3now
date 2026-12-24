// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// The segment runs from receiver to source. Reject distant models with a
// sphere before clipping against the three oriented slabs. A moving light
// may originate inside its own model. See blocked() in ral_light_page.comp.
static qboolean wired_box_blocked( const wiredLightCache_t *cache, const float *start,
		const float *end, qboolean movingSource )
{
	if ( !cache->boxCount ) return qfalse;
	float dir[3];
	VectorSubtract( end, start, dir );
	float inv = 1.f/fmaxf(DotProduct(dir,dir),1e-19f);
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightBox_t *box = cache->boxes+i;
		float d[3], gap[3];
		VectorSubtract( box->center.v, start, d );
		float t = fminf(1,fmaxf(0,DotProduct(d,dir)*inv));
		VectorMA( d, -t, dir, gap );
		if ( DotProduct(gap,gap) > box->center.v[3] ) continue;
		float lo = .00001f, hi = .99999f;
		qboolean inside = qtrue;
		for ( int j = 0; j < 3 && lo <= hi; ++j ) {
			const float *axis = box->axis[j].v;
			float x = DotProduct(d,axis), v = DotProduct(dir,axis);
			if ( fabsf(x-v) > axis[3] ) inside = qfalse;
			if ( fabsf(v) < 1e-8f ) {
				if ( fabsf(x) > axis[3] ) lo = 2;
			} else {
				float a = (x-axis[3])/v, b = (x+axis[3])/v;
				lo = fmaxf(lo,fminf(a,b));
				hi = fminf(hi,fmaxf(a,b));
			}
		}
		if ( lo <= hi && !(movingSource && inside) ) return qtrue;
	}
	return qfalse;
}

static qboolean wired_box_opaque( const renderSubmissionState_t *state, qhandle_t material )
{
	const renderMaterialSnapshot_t *m = RenderSubmission_MaterialSnapshotView(state,material);
	return !m || (!m->noDraw && !m->sky && m->alphaMode == RENDER_ALPHA_OPAQUE);
}

static qboolean wired_box_model( const renderSubmissionState_t *state, const renderEntityCommand_t *cmd,
		wiredLightBox_t *box )
{
	const refEntity_t *e = &cmd->entity;
	if ( e->reType != RT_MODEL || e->hModel <= 0 ||
		(e->renderfx & (RF_FIRST_PERSON|RF_DEPTHHACK|RF_NOSHADOW|WIRED_RF_SHADOW_SHELL)) ||
		((e->renderfx & RF_FORCE_ENT_ALPHA) && e->shader.rgba[3] < 255) ) return qfalse;
	if ( e->customShader && !wired_box_opaque(state,e->customShader) ) return qfalse;
	vec3_t mins, maxs;
	if ( state->lightModelBounds ) {
		state->lightModelBounds(e->hModel,mins,maxs);
	} else {
		renderModelSnapshot_t model;
		if ( !e->customShader && RenderSubmission_ModelSnapshot(state,e->hModel,&model) && model.batchCount ) {
			unsigned i;
			for ( i = 0; i < model.batchCount; ++i ) {
				if ( !wired_model_surface_selected(&model,e,i) ) continue;
				qhandle_t handle = RenderSubmission_EntityBatchMaterial(state,cmd,model.batches+i);
				if ( wired_box_opaque(state,handle) ) break;
			}
			if ( i == model.batchCount ) return qfalse;
		}
		RenderSubmission_ModelBounds(state,e->hModel,mins,maxs);
	}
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
	return qtrue;
}
