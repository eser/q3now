// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_LOCAL_FOG_H
#define WIRED_RENDER_LOCAL_FOG_H

#include "render_submission.h"
#include "render_material_script.h"
#include "maps/map_format_registry.h"
#include "wired_fog_optics.h"
#include <stdlib.h>

/* Resolve volume-only materials once, independently of drawable surfaces.
 * The BSP compiler emits six axial bounds first, then optional bevels. */
static inline void wired_load_local_fog( renderSubmissionState_t *state, int index,
		const renderMaterialScriptCatalog_t *catalog ) {
	renderSubmissionWorldSlot_t *slot = &state->worlds[index];
	const mapFile_t *map = slot->map;
	free( slot->fogBoxes );
	slot->fogBoxes = NULL;
	slot->fogCount = 0;
	if ( !map || !map->fogs || !map->brushes || !map->brushSides || !map->planes ) return;
	if ( map->numFogs <= 0 || map->numFogs > MAX_MAP_FOGS ) return;
	slot->fogBoxes = (wiredFogBox_t *)calloc( map->numFogs, sizeof( *slot->fogBoxes ) );
	if ( !slot->fogBoxes ) return;
	for ( int i = 0; i < map->numFogs; ++i ) {
		const dfog_t *fog = &map->fogs[i];
		if ( fog->brushNum < 0 || fog->brushNum >= map->numBrushes ) continue;
		const dbrush_t *brush = &map->brushes[fog->brushNum];
		if ( brush->firstSide < 0 || brush->numSides < 6 ||
				brush->firstSide > map->numBrushSides - 6 ) continue;
		renderMaterialScriptEntry_t material;
		if ( !RenderMaterialScript_Lookup( catalog, fog->shader, &material ) ||
				material.fogDepth <= 0 || material.fogType != RAL_MATERIAL_FOG_NONE ) continue;
		wiredFogBox_t box = {{{0}}};
		int side;
		for ( side = 0; side < 6; ++side ) {
			int p = map->brushSides[brush->firstSide + side].planeNum;
			if ( p < 0 || p >= map->numPlanes ) break;
			float sign = side & 1 ? 1.0f : -1.0f;
			if ( map->planes[p].normal[side/2] != sign ) break;
			box.data[side & 1][side/2] = sign * map->planes[p].dist;
		}
		if ( side != 6 ) continue;
		for ( int axis = 0; axis < 3; ++axis ) {
			float c = wired_fog_color_byte( material.fogColor[axis] ) / 255.0f;
			box.data[2][axis] = c <= 0.04045f ? c / 12.92f : powf((c+0.055f)/1.055f,2.4f);
		}
		float probes[2];
		wired_fog_probes( map, box.data[0], box.data[1], probes );
		box.data[0][3] = probes[0];
		box.data[1][3] = probes[1];
		box.data[2][3] = WIRED_FOG_STOPS / fmaxf(1, material.fogDepth);
		slot->fogBoxes[slot->fogCount++] = box;
	}
}
#endif
