// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_FOG_VIEW_H
#define WIRED_RENDER_FOG_VIEW_H
#include "render_submission.h"
#include <string.h>

/* Rank by distance to the nearest point, not the centre of a large brush.
 * Pack once per view, without allocating a texture or changing draw batches. */
static inline wiredFogView_t wired_fog_view( const renderSubmissionState_t *state,
		const float eye[3] ) {
	wiredFogView_t view;
	memset( &view, 0, sizeof( view ) );
	float distance[4] = {0};
	int count = 0, selected = -1;
	if ( (state->worldSnapshot.rdflags & RDF_NOWORLDMODEL) || !state->worldLoaded || state->activeWorldIndex < 0 ||
			state->activeWorldIndex >= MAX_RENDER_WORLDS ) return view;
	const renderSubmissionWorldSlot_t *slot = &state->worlds[state->activeWorldIndex];
	for ( uint32_t i = 0; i < slot->fogCount; ++i ) {
		const wiredFogBox_t *box = &slot->fogBoxes[i];
		float d = 0;
		for ( int axis = 0; axis < 3; ++axis ) {
			float a = box->data[0][axis] - eye[axis], b = eye[axis] - box->data[1][axis];
			float delta = a > 0 ? a : b > 0 ? b : 0;
			d += delta * delta;
		}
		int j = count;
		while ( j && d < distance[j-1] ) {
			if ( j < 4 ) {
				distance[j] = distance[j-1];
				view.boxes[j] = view.boxes[j-1];
			}
			--j;
		}
		if ( j < 4 ) {
			if ( selected >= j ) ++selected;
			if ( slot->fogLight.volume == (int)i ) selected = j;
			distance[j] = d;
			view.boxes[j] = *box;
			if ( count < 4 ) ++count;
		}
	}
	if ( selected >= 0 && selected < count && slot->fogLight.score > 0 ) {
		memcpy( view.light, slot->fogLight.data, sizeof(view.light) );
		wired_fog_tint( view.light[1], view.boxes[selected].data[2] );
		view.light[1][3] = (float)(selected * 3);
	}
	return view;
}
#endif
