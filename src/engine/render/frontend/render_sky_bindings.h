// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_SKY_BINDINGS_H
#define WIRED_RENDER_SKY_BINDINGS_H

#include "render_submission_material.h"

/* A skybox atlas is assembled during registration. Its cache identities
 * belong to the ordered face images. Validate each face against the cooked
 * plan before the adapter publishes its own presentation texture. */
static inline qboolean wired_sky_bindings_ready( const renderSubmissionState_t *state,
		const renderMaterialSnapshot_t *sky, const ralMaterialRuntimePlan_t *plan,
		ralBackendType_t backend ) {
	if ( !state || !sky || !sky->sky || !sky->skyBox || !sky->ready
			|| !sky->authoredSkySourceReady || !sky->authoredSkyTexturesReady
			|| !plan || !Ral_MaterialRuntimePlanValid( plan ) || !plan->sky.present
			|| !plan->sky.authored.outerBox || !sky->authoredSkySource.outerBox
			|| plan->sky.authored.innerBox != sky->authoredSkySource.innerBox ) return qfalse;
	for ( unsigned box = 0; box < ( plan->sky.authored.innerBox ? 2u : 1u ); ++box ) {
		const uint32_t *indices = box ? plan->sky.authored.innerDependencies
			: plan->sky.authored.outerDependencies;
		const qhandle_t *faces = box ? sky->authoredSkyInnerTextures : sky->authoredSkyOuterTextures;
		for ( unsigned face = 0; face < RAL_MATERIAL_SKY_FACE_COUNT; ++face ) {
			renderTextureSnapshot_t texture;
			if ( indices[face] >= plan->dependencyCount
					|| !RenderSubmission_TextureSnapshot( state, faces[face], &texture ) ) return qfalse;
			const ralMaterialRuntimeDependency_t *dep = &plan->dependencies[indices[face]];
			if ( !dep->hasTextureResource || dep->textureResource.backendType != backend
					|| !texture.ready || !texture.textureCacheKeyReady
					|| dep->cacheKeyHash != texture.textureCacheKeyHash
					|| dep->textureResource.width != texture.width
					|| dep->textureResource.height != texture.height ) return qfalse;
		}
	}
	return qtrue;
}

#endif
