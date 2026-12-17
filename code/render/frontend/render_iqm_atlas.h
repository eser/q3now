// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_IQM_ATLAS_H
#define WIRED_RENDER_IQM_ATLAS_H

#include "render_submission.h"
#include "render_image_decode.h"
#include "render_iqm_material.h"
#include <stdlib.h>

// Both portable entity layouts have one spare 2D texture. Keep the normal
// and ORM planes side by side in one linear image, separate from skin alpha.
static inline qboolean wired_register_iqm_atlas( renderSubmissionState_t *state,
		const renderModelSnapshot_t *model, qhandle_t handle, uint32_t i,
		qhandle_t material, void (*release)( void * ) ) {
	char normal[MAX_QPATH], orm[MAX_QPATH], resolved[MAX_QPATH];
	byte *n = NULL, *o = NULL;
	uint32_t nw, nh, ow, oh;
	qhandle_t atlas = 0;
	const char *name = model->batches[i].materialName;
	if ( model->format != RENDER_MODEL_IQM || !wired_iqm_maps( name, normal, orm ) )
		return RenderSubmission_SetModelBatchMaterial( state, handle, i, material );
	for ( uint32_t j = 0; j < i; ++j ) {
		if ( model->batches[j].material == material ) {
			atlas = model->batches[j].normalMap;
			return wired_model_batch_maps( state, handle, i, material, atlas, atlas );
		}
	}
	if ( RenderImage_DecodeRgba8( normal, &n, &nw, &nh, resolved )
			&& RenderImage_DecodeRgba8( orm, &o, &ow, &oh, resolved )
			&& nw && nh && nw == ow && nh == oh && nw <= RENDER_SUBMISSION_MAX_IMAGE_DIMENSION / 2u
			&& nh <= RENDER_SUBMISSION_MAX_IMAGE_DIMENSION
			&& (uint64_t)nw * nh * 8u <= RENDER_SUBMISSION_MAX_MATERIAL_BYTES ) {
		const size_t row = nw * 4u;
		byte *pixels = malloc( row * 2u * nh );
		if ( pixels ) {
			for ( uint32_t y = 0; y < nh; ++y ) {
				memcpy( pixels + 2u*y*row, n + y*row, row );
				memcpy( pixels + (2u*y + 1u)*row, o + y*row, row );
			}
			// A virtual name prevents collisions with separately registered source images.
			strcpy( normal + strlen(normal) - strlen("_normal.png"), "_n_orm" );
			atlas = RenderSubmission_RegisterMaterialImage( state, RENDER_ASSET_LINEAR_DATA,
				normal, qfalse, pixels, nw * 2u, nh );
			free( pixels );
		}
	}
	if ( n ) release( n );
	if ( o ) release( o );
	return wired_model_batch_maps( state, handle, i, material, atlas, atlas );
}

#endif
