// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../src/engine/client/wired/ui/cl_wired_mix.h"
#include <string.h>
#include <stdio.h>

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "failed at %d: %s\n", __LINE__, #x); return 1; } } while (0)

int main(void) {
	int16_t samples[] = {4096, 2048, -2048, -4096};
	wiredClip_t clips[WIRED_CLIP_COUNT] = {0};
	for (int i = 1; i < WIRED_CLIP_COUNT; ++i) clips[i] = (wiredClip_t){samples, 4};
	const unsigned rates[] = {8000, 11025, 22050, 44100, 48000, 96000};
	for (unsigned r = 0; r < sizeof(rates)/sizeof(*rates); ++r) {
		float buf[512] = {0};
		wiredBus_t bus = {0};
		unsigned rate = rates[r], mix = 0xffff00 | WIRED_AUDIO_CAMPAIGN;
		wired_mix_frames(&bus, clips, buf, 256, 2, rate, mix, 257, 1);
		CHECK(buf[0] == 0 && bus.cue == 0);
		for (unsigned cue = WIRED_CUE_FOCUS; cue <= WIRED_CUE_OPEN; ++cue) {
			memset(buf, 0, sizeof(buf));
			wired_mix_frames(&bus, clips, buf, 256, 2, rate, 0xff0000, 512 + cue, 0);
			CHECK(!bus.cue && buf[0] == 0.125f && buf[3] == 0.0625f && buf[4] == -0.0625f);
			CHECK(buf[7] == -0.125f && buf[8] == 0);
			for (int i = 0; i < 512; ++i) CHECK(isfinite(buf[i]) && fabsf(buf[i]) < 1);
		}
		memset(buf, 0, sizeof(buf));
		bus.room = bus.campaignGain = 1;
		wired_mix_frames(&bus, clips, buf, 256, 2, rate, mix, bus.last, 0);
		CHECK(bus.musicPos == 0);
		CHECK(buf[0] == 0.25f && buf[511] == -0.25f);
		bus.campaignGain = 0;
		CHECK(wired_music_sample(&bus, clips) == 0.125f);
		bus.campaignGain = 1;
		CHECK(wired_music_sample(&bus, clips) == 0.125f);
		clips[WIRED_CAMPAIGN_LAYER].frames = 1;
		CHECK(wired_music_sample(&bus, clips) == -0.0625f);
		clips[WIRED_CAMPAIGN_LAYER].frames = 4;
		for (unsigned i = 0; i < rate / 128; ++i) {
			for (int j = 0; j < 512; ++j) buf[j] = 1;
			wired_mix_frames(&bus, clips, buf, 256, 2, rate, 0xff0000 | WIRED_AUDIO_PAUSE, bus.last, 0);
		}
		CHECK(fabsf(buf[511] - 0.58f) < 0.002f && bus.cue == 0);
		for (unsigned i = 0; i < rate / 128; ++i) {
			memset(buf, 0, sizeof(buf));
			wired_mix_frames(&bus, clips, buf, 512, 1, rate, 0xff0000, bus.last, 0);
		}
		CHECK(bus.dim < 0.0001f && buf[511] == 0);
	}
	return 0;
}
