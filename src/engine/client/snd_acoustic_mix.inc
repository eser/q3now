// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Fixed shared buses. Never reinitialise a filter from the game thread
// while the device is consuming its delay line.
static ma_lpf_node wired_buses[WIRED_AC_COUNT];
static int wired_bus_ready[WIRED_AC_COUNT];

static void wired_buses_open( ma_uint32 rate ) {
	static const double hz[] = {0, 6400, 2800, 1250};
	for ( int i = 1; i < WIRED_AC_COUNT; i++ ) {
		ma_lpf_node_config cfg = ma_lpf_node_config_init(ma_engine_get_channels(&s_maEngine),
			rate, fmin(hz[i], rate * 0.45), 2);
		if ( ma_lpf_node_init(ma_engine_get_node_graph(&s_maEngine), &cfg, NULL, &wired_buses[i]) != MA_SUCCESS )
			continue;
		if ( ma_node_attach_output_bus(&wired_buses[i], 0, ma_engine_get_endpoint(&s_maEngine), 0) == MA_SUCCESS )
			wired_bus_ready[i] = 1;
		else ma_lpf_node_uninit(&wired_buses[i], NULL);
	}
}

static void wired_buses_close( void ) {
	for ( int i = 1; i < WIRED_AC_COUNT; i++ ) {
		if ( wired_bus_ready[i] ) ma_lpf_node_uninit(&wired_buses[i], NULL);
		wired_bus_ready[i] = 0;
	}
}

static wired_filter_t wired_mix_route( ma_sound *sound, wired_route_t r,
		float base, wired_filter_t prior ) {
	if ( !wired_bus_ready[r.filter] ) r.filter = WIRED_AC_DRY;
	if ( r.filter != prior ) {
		ma_node *endpoint = ma_engine_get_endpoint(&s_maEngine);
		ma_node *target = r.filter == WIRED_AC_DRY ? endpoint : (ma_node *)&wired_buses[r.filter];
		if ( ma_node_attach_output_bus(sound, 0, target, 0) != MA_SUCCESS ) {
			ma_node_attach_output_bus(sound, 0, endpoint, 0);
			r.filter = WIRED_AC_DRY;
		}
	}
	ma_sound_set_volume(sound, base * r.gain);
	return r.filter;
}
