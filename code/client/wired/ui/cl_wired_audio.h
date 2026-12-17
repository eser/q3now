// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef CL_WIRED_AUDIO_H
#define CL_WIRED_AUDIO_H

typedef enum {
	WIRED_CUE_NONE, WIRED_CUE_FOCUS, WIRED_CUE_ACTION, WIRED_CUE_BACK, WIRED_CUE_OPEN
} wiredCue_t;

typedef enum {
	WIRED_AUDIO_OFF, WIRED_AUDIO_MENU, WIRED_AUDIO_CAMPAIGN, WIRED_AUDIO_PAUSE
} wiredAudioScene_t;

void wired_audio_scene( wiredAudioScene_t scene, float gain, wiredCue_t cue );

#endif
