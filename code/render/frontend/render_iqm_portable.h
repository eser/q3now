// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_IQM_PORTABLE_H
#define WIRED_RENDER_IQM_PORTABLE_H

#include "render_submission.h"
#include "render_iqm_preview.h"

// The low 16 bits of sh[0].w are reserved for lighting and scripted stages.
// All flags, including the packed WebGPU tint, are exact integers in f32.
enum {
	WIRED_IQM_PAINT = 1u << 16,
	WIRED_IQM_PBR = 1u << 17,
	WIRED_IQM_LIGHT = 1u << 18
};

static inline unsigned wired_iqm_portable_light( const renderSubmissionState_t *state,
		const renderEntityCommand_t *command, const renderModelSnapshot_t *model,
		const renderModelBatch_t *batch, qhandle_t material, qboolean preview, float sh[4][4] ) {
	const qboolean paint = wired_iqm_paint( model, &command->entity );
	const qboolean maps = wired_model_uses_maps( model, &command->entity, batch, material );
	if ( !maps && !paint ) return 0;
	const renderMaterialSnapshot_t *mat = RenderSubmission_MaterialSnapshotView( state, material );
	const qboolean plain = mat && !mat->stageCount;
	if ( !paint && !plain ) return 0;
	unsigned flags = WIRED_IQM_LIGHT;
	if ( paint ) flags |= WIRED_IQM_PAINT;
	if ( maps && plain && state->pbrEnabled ) flags |= WIRED_IQM_PBR;
	if ( preview && maps ) {
		wired_iqm_preview_grid( sh );
		flags |= 5u;
	} else if ( command->hasLocalIrradiance ) {
		flags |= command->legacyLightGrid ? 5u : 1u;
	}
	sh[0][3] = (float)flags;
	return flags;
}

#endif
