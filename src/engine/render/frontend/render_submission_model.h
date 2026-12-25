// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_FRONTEND_SUBMISSION_MODEL_H
#define WIRED_RENDER_FRONTEND_SUBMISSION_MODEL_H

#include <math.h>
#include "../ral/core/ral_brush_depth.h"
#include "../ral/core/ral_model_gi.h"
#include <string.h>
#include "q_shared.h"
#include "tr_types.h"
#include "../ral/core/ral_irradiance_runtime.h"
#include "../ral/core/ral_lighting_composition.h"

#ifdef __cplusplus
extern "C" {
#endif

#define RENDER_SUBMISSION_MAX_MODELS 512u
#define RENDER_SUBMISSION_MAX_MODEL_VERTICES 131072u
#define RENDER_SUBMISSION_MAX_MODEL_INDICES 786432u
#define RENDER_SUBMISSION_MAX_MODEL_FRAMES 1024u
#define RENDER_SUBMISSION_MAX_MODEL_BATCHES 64u
#define RENDER_SUBMISSION_MAX_MODEL_BYTES (128u * 1024u * 1024u)
#define RENDER_SUBMISSION_MAX_ENTITIES 4096u
#define RENDER_SUBMISSION_MAX_CHARACTER_SKINS 64u

typedef enum {
	RENDER_MODEL_MD3 = 1,
	RENDER_MODEL_IQM = 2,
	RENDER_MODEL_INLINE_BSP = 3,
	RENDER_MODEL_MDL = 4
} renderModelFormat_t;

typedef struct {
	uint32_t firstVertex;
	uint32_t vertexCount;
	uint32_t firstIndex;
	uint32_t indexCount;
	qhandle_t material;
	qhandle_t normalMap, ormMap;
	qhandle_t brushFrames[10], brushAlternate, brushLightmap;
	uint32_t brushFrameCount;
	char surfaceName[CM_SURFACE_NAME_LEN];
	char materialName[MAX_QPATH];
	uint32_t mdlSkinCount;
	qhandle_t *mdlSkins;
} renderModelBatch_t;

typedef struct {
	char name[MAX_QPATH];
	vec3_t origin;
	vec3_t axis[3];
} renderModelTag_t;

typedef struct { float m[3][4]; } wired_iqm_matrix_t;
typedef struct { byte ids[4], weights[4]; } wired_iqm_weights_t;

typedef struct {
	qhandle_t handle;
	uint64_t generation;
	uint64_t digest;
	renderModelFormat_t format;
	uint32_t frameCount;
	uint32_t vertexCount;
	uint32_t indexCount;
	uint32_t batchCount;
	uint32_t tagCount;
	/* Animated IQM only. Each frame has tagCount skin matrices. */
	const wired_iqm_matrix_t *palette;
	const wired_iqm_weights_t *influences;
	const float *positions;
	const float *normals;
	const float *texCoords;
	const float *lightmapCoords;
	/* Authored per-vertex RGBA bytes, independent of refEntity shader color.
	 * NULL means the format has no color channel (opaque white). */
	const color4ub_t *colors;
	const uint32_t *indices;
	const renderModelBatch_t *batches;
	uint32_t mdlCount;
	mdlAnimRange_t *mdlAnimations;
	uint32_t animCount;
	iqmAnimInfo_t *animations;
	/* Frame-major MD3 tags or IQM joints: frame * tagCount + tag index. */
	const renderModelTag_t *tags;
	qboolean flushBrush;
	qboolean ready;
} renderModelSnapshot_t;

/* Move only along the eye ray, preserving projected XY. This is the
 * portable equivalent of the Q1 inline depth correction in Vulkan. */
static inline void wired_brush_depth( const renderModelSnapshot_t *model,
		const float *eye, float displacementZ, float position[3] ) {
	if ( model->flushBrush )
		for ( int i = 0; i < 3; ++i )
			position[i] += ( eye[i] - position[i] ) * wired_brush_depth_bias( displacementZ );
}

void wired_model_free_snapshot( renderModelSnapshot_t *snapshot );

/* Callers validate frame and vertex ranges once per draw. IQM holds a single
 * bind mesh. MD3 and static models keep their direct vertex streams. */
static inline void wired_model_sample( const renderModelSnapshot_t *s, uint32_t frame,
		uint32_t vertex, float *position, float *normal ) {
	if ( !s->palette ) {
		size_t offset = ((size_t)frame * s->vertexCount + vertex) * 3;
		memcpy( position, s->positions + offset, sizeof(vec3_t) );
		if ( normal ) memcpy( normal, s->normals + offset, sizeof(vec3_t) );
		return;
	}
	const wired_iqm_matrix_t *bones = s->palette + frame * s->tagCount;
	const wired_iqm_weights_t *w = &s->influences[vertex];
	const wired_iqm_matrix_t *matrix = bones + w->ids[0];
	wired_iqm_matrix_t blend;
	if ( w->weights[1] ) {
		memset( &blend, 0, sizeof(blend) );
		unsigned sum = 0;
		for ( int k = 0; k < 4 && w->weights[k]; ++k ) {
			sum += w->weights[k];
			for ( int r = 0; r < 3; ++r )
				for ( int d = 0; d < 4; ++d )
					blend.m[r][d] += bones[w->ids[k]].m[r][d] * w->weights[k];
		}
		const float scale = 1.0f / sum;
		for ( int r = 0; r < 3; ++r )
			for ( int d = 0; d < 4; ++d ) blend.m[r][d] *= scale;
		matrix = &blend;
	}
	const float *p = s->positions + 3 * vertex;
	for ( int r = 0; r < 3; ++r )
		position[r] = DotProduct(matrix->m[r],p) + matrix->m[r][3];
	if ( !normal ) return;
	const float *n = s->normals + 3 * vertex;
	for ( int r = 0; r < 3; ++r ) {
		vec3_t cofactor;
		CrossProduct(matrix->m[(r+1)%3],matrix->m[(r+2)%3],cofactor);
		normal[r] = DotProduct(cofactor,n);
	}
	float len = sqrtf( DotProduct(normal,normal) );
	if ( len > 0 ) for ( int r = 0; r < 3; ++r ) normal[r] /= len;
}

static inline void wired_model_lerp( const renderModelSnapshot_t *s, uint32_t frame,
		uint32_t oldFrame, float backlerp, uint32_t vertex, float *position, float *normal ) {
	vec3_t oldPosition, oldNormal;
	wired_model_sample( s, frame, vertex, position, normal );
	if ( frame == oldFrame || !backlerp ) return;
	wired_model_sample( s, oldFrame, vertex, oldPosition, normal ? oldNormal : NULL );
	for ( int i = 0; i < 3; ++i ) {
		position[i] = position[i] * (1 - backlerp) + oldPosition[i] * backlerp;
		if ( normal ) normal[i] = normal[i] * (1 - backlerp) + oldNormal[i] * backlerp;
	}
}

/* Entity tint is an input to material generators, never the default mesh colour. */
static inline color4ub_t wired_model_vertex_color( const renderModelSnapshot_t *model, uint32_t vertex ) {
	const color4ub_t white = { { 255, 255, 255, 255 } };
	return model->colors ? model->colors[vertex] : white;
}

typedef struct {
	qhandle_t handle;
	cmSkin_t skin;
} renderCharacterSkinSnapshot_t;

typedef struct {
	renderModelSnapshot_t snapshot;
	char name[MAX_QPATH];
	vec3_t bounds[2];
	/* Zero for independently registered meshes; BSP metadata dies with slot. */
	uint64_t worldLifecycleGeneration;
	int worldIndex;
} renderModelRecord_t;

typedef struct {
	refEntity_t entity;
	qboolean brushAlternate;
	refEntityMotion_t motion;
	ralIrradianceEntitySampleReceipt_t localIrradiance;
	ralLightingCompositionReceipt_t lightingComposition;
	qboolean hasTemporal;
	qboolean hasLocalIrradiance;
	/* Q3 grid coefficients encode byte-domain ambient + directional light,
	 * not linear SH: clamp the directional term per vertex, quantize to bytes,
	 * interpolate, then decode sRGB. Never infer this from probe fallback tags. */
	qboolean legacyLightGrid;
	qboolean modelBounceApplied;
	wiredModelGi_t modelGi;
} renderEntityCommand_t;

typedef struct renderSubmissionState_s renderSubmissionState_t;

qhandle_t RenderSubmission_RegisterModelData( renderSubmissionState_t *state,
	const char *name, const void *bytes, uint32_t byteCount );
qhandle_t RenderSubmission_RegisterInlineModel( renderSubmissionState_t *state,
	const char *name, uint32_t firstSurface, uint32_t surfaceCount );
qhandle_t RenderSubmission_RegisterBspModel( renderSubmissionState_t *state,
	const char *name );
void RenderSubmission_ModelBounds( const renderSubmissionState_t *state,
	qhandle_t handle, vec3_t mins, vec3_t maxs );
void RenderSubmission_ReleaseWorldModels( renderSubmissionState_t *state, int worldIndex );
qboolean wired_model_batch_maps( renderSubmissionState_t *state, qhandle_t model,
	uint32_t batchIndex, qhandle_t material, qhandle_t normal, qhandle_t orm );
qboolean RenderSubmission_SetModelBatchMaterial( renderSubmissionState_t *state,
	qhandle_t model, uint32_t batchIndex, qhandle_t material );
qboolean RenderSubmission_ModelSnapshot( const renderSubmissionState_t *state,
	qhandle_t handle, renderModelSnapshot_t *outSnapshot );
int wired_mdl_animations( const renderSubmissionState_t *state, qhandle_t model,
	mdlAnimRange_t *animations, int count );
#if FEAT_IQM
int wired_iqm_animations( const renderSubmissionState_t *state, qhandle_t model,
	iqmAnimInfo_t *animations, int count );
#endif

static inline qboolean wired_model_surface_selected( const renderModelSnapshot_t *model,
		const refEntity_t *entity, uint32_t batch ) {
	return model->format != RENDER_MODEL_IQM || !( entity->renderfx & WIRED_RF_IQM_SURFACE )
		|| batch == (uint32_t)entity->skinNum ? qtrue : qfalse;
}

static inline qboolean wired_iqm_paint( const renderModelSnapshot_t *model, const refEntity_t *entity ) {
	return model->format == RENDER_MODEL_IQM && !entity->customShader
		&& ( entity->renderfx & WIRED_RF_IQM_TINT ) ? qtrue : qfalse;
}

static inline qboolean wired_model_uses_maps( const renderModelSnapshot_t *model,
		const refEntity_t *entity, const renderModelBatch_t *batch, qhandle_t material ) {
	return batch->normalMap && batch->ormMap && !entity->customShader
		&& ( material == batch->material || ( model->format == RENDER_MODEL_IQM && entity->characterSkin ) )
		? qtrue : qfalse;
}

int RenderSubmission_LerpTag( const renderSubmissionState_t *state,
	orientation_t *tag, qhandle_t model, int startFrame, int endFrame,
	float fraction, const char *name );
const renderEntityCommand_t *RenderSubmission_EntityCommands(
	const renderSubmissionState_t *state, uint32_t *outCount );
qhandle_t RenderSubmission_EntityBatchMaterial(
	const renderSubmissionState_t *state, const renderEntityCommand_t *command,
	const renderModelBatch_t *batch );
qboolean RenderSubmission_AttachEntityIrradiance( renderSubmissionState_t *state,
	uint32_t entityIndex, const ralIrradianceEntitySampleReceipt_t *receipt );
qboolean wired_render_attach_legacy_grid_irradiance( renderSubmissionState_t *state,
	uint32_t entityIndex, const ralIrradianceEntitySampleReceipt_t *receipt );

#ifdef __cplusplus
}
#endif

#endif
