// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_DYNAMIC_LIGHT_CONTROL_H
#define WIRED_RENDER_DYNAMIC_LIGHT_CONTROL_H

#include "tr_public.h"

/* One definition of r_dynamiclight for every RAL renderer module (Vulkan, Metal,
 * OpenGL, WebGPU): 0 = dynamic lights off, 1 = on (per-pixel, GPU, world and models).
 * The old CPU "vertex-lit" tier is gone, so there is no third value. Each module
 * registers the cvar through this helper so name, default, range and description
 * cannot drift; a module that submits dynamic lights checks the cached value and
 * treats 0 as a successful no-op (a refused light would read as a submission failure).
 * An archived "2" from before the unification clamps to 1, which is the same meaning. */
static inline cvar_t *wired_render_dynamic_light_register( const refimport_t *imports,
		cvar_t *standaloneDefault ) {
	if ( !imports->Cvar_Get || !imports->Cvar_CheckRange ) {
		standaloneDefault->integer = 1;
		standaloneDefault->value = 1.0f;
		return standaloneDefault;
	}
	cvar_t *control = imports->Cvar_Get( "r_dynamiclight", "1", CVAR_ARCHIVE );
	if ( !control ) return NULL;
	imports->Cvar_CheckRange( control, "0", "1", CV_INTEGER );
	if ( imports->Cvar_SetDescription ) imports->Cvar_SetDescription( control,
		"Dynamic lights (GPU, per-pixel, world and models): 0 off, 1 on." );
	return control;
}

// The game submits a radius in world units and an sRGB colour. Apply user
// controls once before selection, shadow allocation and linear colour decoding.
typedef struct {
	cvar_t *scale, *intensity, *saturation;
} wiredLightControls_t;

static inline void wired_light_controls_register( wiredLightControls_t *controls,
		const refimport_t *imports ) {
	if ( !imports->Cvar_Get || !imports->Cvar_CheckRange ) return;
	controls->scale = imports->Cvar_Get( "r_dlightScale", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	controls->intensity = imports->Cvar_Get( "r_dlightIntensity", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	controls->saturation = imports->Cvar_Get( "r_dlightSaturation", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	if ( controls->scale ) imports->Cvar_CheckRange( controls->scale, "0.1", "1", CV_FLOAT );
	if ( controls->intensity ) imports->Cvar_CheckRange( controls->intensity, "0.1", "1", CV_FLOAT );
	if ( controls->saturation ) imports->Cvar_CheckRange( controls->saturation, "0", "1", CV_FLOAT );
	if ( imports->Cvar_SetDescription ) {
		if ( controls->scale ) imports->Cvar_SetDescription( controls->scale, "Scales dynamic light radius." );
		if ( controls->intensity ) imports->Cvar_SetDescription( controls->intensity, "Scales dynamic light colour." );
		if ( controls->saturation ) imports->Cvar_SetDescription( controls->saturation, "Adjusts dynamic light saturation." );
	}
}

static inline void wired_light_controls_apply( const wiredLightControls_t *controls,
		float *radius, float *r, float *g, float *b ) {
	if ( controls->scale ) *radius *= controls->scale->value;
	if ( controls->intensity ) {
		*r *= controls->intensity->value;
		*g *= controls->intensity->value;
		*b *= controls->intensity->value;
	}
	if ( controls->saturation && controls->saturation->value != 1.0f ) {
		const float luminance = LUMA( *r, *g, *b );
		*r = LERP( luminance, *r, controls->saturation->value );
		*g = LERP( luminance, *g, controls->saturation->value );
		*b = LERP( luminance, *b, controls->saturation->value );
	}
}

#endif
