// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef CL_WIRED_MIX_H
#define CL_WIRED_MIX_H

#include <stdint.h>
#include <math.h>
#include "cl_wired_audio.h"

enum {
	WIRED_SCORE = WIRED_CUE_OPEN + 1, WIRED_CAMPAIGN_LAYER, WIRED_CLIP_COUNT
};

typedef struct {
	int16_t *pcm;
	unsigned frames;
} wiredClip_t;

typedef struct {
	unsigned last, cue, cursor, musicPos;
	float room, campaignGain, dim, low[2];
} wiredBus_t;

// Both stems share a timeline. Entering Campaign changes the gain only.
static inline float wired_music_sample( wiredBus_t *bus, const wiredClip_t *clips ) {
	const wiredClip_t *score = &clips[WIRED_SCORE];
	const wiredClip_t *campaign = &clips[WIRED_CAMPAIGN_LAYER];
	if ( !score->frames ) return 0;
	unsigned pos = bus->musicPos;
	if ( ++bus->musicPos == score->frames ) bus->musicPos = 0;
	float sample = score->pcm[pos];
	if ( campaign->frames == score->frames )
		sample += bus->campaignGain * campaign->pcm[pos];
	return sample / 32768.0f;
}

static void wired_mix_frames( wiredBus_t *bus, const wiredClip_t *clips, float *out, uint64_t frames, unsigned channels,
                              unsigned rate, unsigned mix, unsigned trigger, unsigned muted ) {
	unsigned scene = mix & 255;
	float master = ((mix >> 16) & 255) / 255.0f;
	float room = scene == WIRED_AUDIO_MENU || scene == WIRED_AUDIO_CAMPAIGN ? ((mix >> 8) & 255) / 255.0f : 0;
	float dim = scene == WIRED_AUDIO_PAUSE;
	if ( !rate || muted || !master ) {
		bus->last = trigger;
		bus->cue = WIRED_CUE_NONE;
		bus->room = bus->dim = 0;
		return;
	}
	if ( trigger != bus->last ) {
		bus->last = trigger;
		bus->cue = trigger & 255;
		if ( bus->cue > WIRED_CUE_OPEN ) bus->cue = WIRED_CUE_NONE;
		bus->cursor = 0;
	}
	if ( !room && !dim && bus->room < 0.0001f && bus->dim < 0.0001f && !bus->cue ) return;
	float dt = 1.0f / rate;
	float filter = 1 - expf( -8200 * dt );
	for ( uint64_t i = 0; i < frames; ++i, out += channels ) {
		bus->room += (room - bus->room) * (4 * dt);
		bus->dim += (dim - bus->dim) * (14 * dt);
		bus->campaignGain += ((scene == WIRED_AUDIO_CAMPAIGN) - bus->campaignGain) * (1.8f * dt);
		float sound = 0;
		if ( bus->room > 0.0001f ) sound = bus->room * wired_music_sample( bus, clips );
		if ( bus->cue ) {
			const wiredClip_t *cue = &clips[bus->cue];
			if ( bus->cursor < cue->frames ) sound += cue->pcm[bus->cursor++] / 32768.0f;
			if ( bus->cursor >= cue->frames ) bus->cue = WIRED_CUE_NONE;
		}
		for ( unsigned c = 0; c < channels && c < 2; c++ ) {
			if ( bus->dim > 0.0001f ) {
				bus->low[c] += filter * (out[c] - bus->low[c]);
				out[c] += bus->dim * (0.58f * bus->low[c] - out[c]);
			}
			out[c] += master * sound;
		}
	}
}

#endif
