// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_ADDITIVE_LAYERS_H
#define WIRED_RENDER_ADDITIVE_LAYERS_H

#include "render_submission.h"
#include "render_material_script.h"
#include "render_material_stage_gpu.h"

/* Three texture slots are available on a non-lightmapped world draw.
 * Only fuse ONE/ONE stages with matching UVs and supported generators. */
static inline qboolean wired_additive_layers( const renderWorldBatch_t *batch,
		const renderMaterialSnapshot_t *material ) {
	if ( batch->alphaMode != RENDER_ALPHA_ADDITIVE || batch->lightmapMaterial > 0
			|| batch->sky || material->stageCount < 2 || material->stageCount > 3
			|| !material->stageDepth.singleDraw ) return qfalse;
	for ( unsigned i=0; i<material->stageCount; ++i ) {
		const renderMaterialStageSnapshot_t *s = &material->stages[i];
		if ( s->sourceBlend != RENDER_MATERIAL_BLEND_ONE || s->destinationBlend != RENDER_MATERIAL_BLEND_ONE
				|| s->imageSource || s->tcGen || s->tcModCount || s->alphaTest ) return qfalse;
		if ( s->rgbGen == RAL_MATERIAL_COLOR_WAVE ) {
			if ( s->rgbWave.function != RAL_MATERIAL_WAVE_SIN
					&& s->rgbWave.function != RAL_MATERIAL_WAVE_SAWTOOTH
					&& s->rgbWave.function != RAL_MATERIAL_WAVE_INVERSE_SAWTOOTH ) return qfalse;
		} else if ( s->rgbGen > RAL_MATERIAL_COLOR_IDENTITY ) return qfalse;
	}
	return qtrue;
}

/* Match ral_material_stage.glsl table truncation and byte quantization.
 * Evaluate once per layer, not per fragment. */
static inline float wired_layer_gain( const renderMaterialStageSnapshot_t *s, float seconds ) {
	if ( s->rgbGen != RAL_MATERIAL_COLOR_WAVE ) return 1.0f;
	const ralMaterialSourceWave_t *wave = &s->rgbWave;
	float phase = wave->phase + seconds * wave->frequency;
	if ( !isfinite(phase) ) return 0.0f;
	unsigned index = (int)(fmodf(phase, 1.0f) * 1024.0f) & 1023u;
	float value = index ? index / 1024.0f : 0.000001f;
	if ( wave->function == RAL_MATERIAL_WAVE_INVERSE_SAWTOOTH ) value = 1.0f - value;
	if ( wave->function == RAL_MATERIAL_WAVE_SIN )
		value = sinf(index * (6.28318530718f / 1024.0f) + 0.0001f);
	float encoded = floorf(fminf(1.0f, fmaxf(0.0f, wave->base + wave->amplitude * value)) * 255.0f) / 255.0f;
	/* As in gen_frag.tmpl and ral_material_stage.glsl, decode the byte
	 * generator before multiplying it by linear texture radiance. */
	return encoded <= 0.04045f ? encoded / 12.92f : powf((encoded + 0.055f) / 1.055f, 2.4f);
}

#endif
