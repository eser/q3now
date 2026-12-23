// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "render_mdl.h"
#include "tr_model_mdl_anim.h"

static qboolean wired_mdl_snapshot( renderSubmissionState_t *state, const wired_mdl_t *m,
		renderModelSnapshot_t *out ) {
	static const float normals[NUMVERTEXNORMALS][3] = {
#include "../../qcommon/q_bytedirs.inc"
	};
	static const byte palette[768] = {
#include "render_q1_palette.inc"
	};
	// Check the entire skin set before registering any images.
	const uint64_t limit = (uint64_t)RENDER_SUBMISSION_MAX_MATERIAL_BYTES
		* (state->materialWorldCount ? state->materialWorldCount : 1u);
	if ( (uint32_t)m->skins > RENDER_SUBMISSION_MAX_MATERIALS - state->materialCount ||
		 (uint64_t)m->width * m->height * 4 * m->skins + state->materialBytes - state->msdfBytes > limit )
		return qfalse;
	out->format = RENDER_MODEL_MDL;
	out->frameCount = m->frames;
	out->vertexCount = m->vertices;
	out->indexCount = m->triangles * 3;
	out->batchCount = 1;
	out->mdlAnimations = calloc( m->frames, sizeof(*out->mdlAnimations) );
	if ( !out->mdlAnimations ) return qfalse;
	out->mdlCount = MDL_DeriveAnimRanges( m->name, m->frames, out->mdlAnimations, m->frames );
	renderModelBatch_t *batch = calloc( 1, sizeof(*batch) );
	out->batches = batch;
	if ( !batch ) return qfalse;
	batch->vertexCount = out->vertexCount;
	batch->indexCount = out->indexCount;
	batch->mdlSkinCount = m->skins;
	if ( SnapshotBytes(out) > RENDER_SUBMISSION_MAX_MODEL_BYTES - state->modelBytes ) return qfalse;

	float *xyz = malloc( wired_model_stream_bytes(out) );
	float *normal = malloc( wired_model_stream_bytes(out) );
	out->positions = xyz;
	out->normals = normal;
	out->indices = malloc( out->indexCount * sizeof(*out->indices) );
	out->texCoords = malloc( m->vertices * sizeof(m->uv[0]) );
	batch->mdlSkins = calloc( m->skins, sizeof(*batch->mdlSkins) );
	if ( !xyz || !normal || !out->indices || !out->texCoords || !batch->mdlSkins ) return qfalse;
	memcpy( (void *)out->indices, m->indices, out->indexCount * sizeof(*out->indices) );
	memcpy( (void *)out->texCoords, m->uv, m->vertices * sizeof(m->uv[0]) );
	for ( int f = 0; f < m->frames; f++ ) {
		for ( int v = 0; v < m->vertices; v++ ) {
			const float *n = normals[m->pose[f][m->source[v]].lightnormalindex];
			for ( int a = 0; a < 3; a++ ) {
				*xyz++ = wired_mdl_position( m, f, v, a );
				*normal++ = n[a];
			}
		}
	}

	snprintf( batch->surfaceName, sizeof(batch->surfaceName), "mdl_surface" );
	snprintf( batch->materialName, sizeof(batch->materialName), "%s", m->skinName[0] );
	const int pixels = m->width * m->height;
	byte *rgba = malloc( pixels * 4u );
	if ( !rgba ) return qfalse;
	for ( int i = 0; i < m->skins; i++ ) {
		for ( int j = 0; j < pixels; j++ ) {
			memcpy( rgba + j*4, palette + m->skin[i][j]*3, 3 );
			rgba[j*4+3] = 255;
		}
		batch->mdlSkins[i] = RenderSubmission_RegisterMaterialImage( state, RENDER_ASSET_MATERIAL,
			m->skinName[i], qfalse, rgba, m->width, m->height );
		if ( !batch->mdlSkins[i] ) { free( rgba ); return qfalse; }
	}
	free( rgba );
	batch->material = batch->mdlSkins[0];
	return qtrue;
}

int wired_mdl_animations( const renderSubmissionState_t *state, qhandle_t model,
		mdlAnimRange_t *animations, int count ) {
	renderModelSnapshot_t snapshot;
	if ( !animations || count <= 0 || !RenderSubmission_ModelSnapshot( state, model, &snapshot )
			|| !snapshot.mdlCount ) return 0;
	if ( (uint32_t)count > snapshot.mdlCount ) count = (int)snapshot.mdlCount;
	memcpy( animations, snapshot.mdlAnimations, count * sizeof(*animations) );
	return count;
}
