// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#define MINIAUDIO_IMPLEMENTATION
#define MA_NO_DEVICE_IO
#define MA_NO_RESOURCE_MANAGER
#include "miniaudio.h"
#include "snd_acoustic.h"
#include <stdio.h>

static ma_engine s_maEngine;
#include "snd_acoustic_mix.inc"

#define CHECK(x) do { if (!(x)) { fprintf(stderr,"line %d: %s\n",__LINE__,#x); return 1; } } while (0)

static int test_pcm( wired_route_t *routes ) {
	ma_engine_config cfg = ma_engine_config_init();
	cfg.noDevice = MA_TRUE;
	cfg.channels = 2;
	cfg.sampleRate = 48000;
	CHECK(ma_engine_init(&cfg, &s_maEngine) == MA_SUCCESS);
	wired_buses_open(cfg.sampleRate);
	for ( int i = 1; i < WIRED_AC_COUNT; i++ ) CHECK(wired_bus_ready[i]);

	float pcm[480], out[960];
	for ( int i = 0; i < 480; i++ ) pcm[i] = 0.25f * sinf(i * 1.04719755f);
	ma_audio_buffer_ref ref;
	ma_sound sound;
	CHECK(ma_audio_buffer_ref_init(ma_format_f32, 1, pcm, 480, &ref) == MA_SUCCESS);
	ref.sampleRate = 48000;
	CHECK(ma_sound_init_from_data_source(&s_maEngine, &ref, 0, NULL, &sound) == MA_SUCCESS);
	ma_sound_set_looping(&sound, MA_TRUE);
	CHECK(ma_sound_start(&sound) == MA_SUCCESS);
	wired_filter_t prior = WIRED_AC_DRY;
	double last = 1;
	for ( int i = 0; i <= WIRED_AC_COUNT; i++ ) {
		wired_route_t r = routes[i % WIRED_AC_COUNT];
		prior = wired_mix_route(&sound, r, 1, prior);
		CHECK(prior == r.filter);
		for ( int j = 0; j < 3; j++ ) {
			ma_uint64 read = 0;
			CHECK(ma_engine_read_pcm_frames(&s_maEngine, out, 480, &read) == MA_SUCCESS && read == 480);
		}
		double sum = 0;
		for ( int k = 0; k < 960; k++ ) sum += out[k] * out[k];
		double rms = sqrt(sum / 960) / r.gain;
		printf("bus %d gain-normalized 8 kHz RMS %.6f\n", prior, rms);
		CHECK(rms > 0 && (i == WIRED_AC_COUNT ? rms > 0.05 : rms < last));
		last = rms;
	}
	ma_sound_uninit(&sound);
	ma_audio_buffer_ref_uninit(&ref);
	wired_buses_close();
	ma_engine_uninit(&s_maEngine);
	return 0;
}

int main(void) {
	wired_acoustics_t w = {0};
	uint8_t mask = 0;
	wired_ac_begin(&w, &mask, 1);
	w.portals[w.count++] = (wired_portal_t){0,1,0,{0}};
	w.portals[w.count++] = (wired_portal_t){1,2,0,{0}};
	wired_route_t open = wired_ac_route(&w, 0, 1, 0, 0);
	CHECK(open.gain == 1 && open.filter == WIRED_AC_DRY && w.searches == 0);
	wired_route_t bend = wired_ac_route(&w, 0, 2, 1, 0);
	CHECK(bend.filter == WIRED_AC_BEND && bend.gain < 1 && w.searches == 1);
	CHECK(wired_ac_hops(&w,0,2) == 2 && w.searches == 1);
	unsigned gen = w.generation;
	wired_ac_door(&w, 0, 1);
	CHECK(gen != w.generation && wired_ac_hops(&w,0,2) < 0);
	wired_route_t door = wired_ac_route(&w, 0, 2, 0, 1);
	CHECK(door.filter == WIRED_AC_DOOR && door.gain > 0);
	wired_ac_door(&w, 0, 0);
	CHECK(wired_ac_hops(&w,0,2) == 2);
	mask = 2;
	wired_ac_begin(&w, &mask, 1);
	CHECK(wired_ac_hops(&w,0,2) < 0);
	CHECK(wired_ac_route(&w,0,1,0,0).filter == WIRED_AC_DOOR);
	wired_route_t wall = wired_ac_route(&w,0,3,1,0);
	CHECK(wall.filter == WIRED_AC_WALL && door.gain < wall.gain && wall.gain < bend.gain);
	for ( int i = 4; i < 200; i++ ) wired_ac_route(&w,0,i,1,0);
	CHECK(w.searches == WIRED_AC_SEARCHES);
	CHECK(wired_ac_route(&w,-1,0,1,0).gain == 1);
	wired_event_t event = { .samples = {3,9}, .count = 2, .low = {0.7f,0.9f,640,1}, .high = {1,1.1f} };
	for ( int i = 0; i < 100; i++ ) {
		wired_play_t play;
		CHECK(wired_event_pick(&event,&play) == (i%2 ? 9 : 3));
		CHECK(play.gain >= .7f && play.gain <= 1 && play.pitch >= .9f && play.pitch <= 1.1f);
		CHECK(play.distance == 640 && play.dry);
	}
	wired_route_t routes[] = {open, bend, wall, door};
	return test_pcm(routes);
}
