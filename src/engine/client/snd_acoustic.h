// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_SND_ACOUSTIC_H
#define WIRED_SND_ACOUSTIC_H

#include <stdint.h>
#include <string.h>

typedef struct { float gain, pitch, distance; int dry; } wired_play_t;
typedef struct {
	char name[64];
	int samples[8], count;
	unsigned cursor;
	wired_play_t low, high;
} wired_event_t;
enum { WIRED_EVENT_FIRST = 65536, WIRED_EVENT_LIMIT = 32 };

static inline int wired_event_pick( wired_event_t *e, wired_play_t *play ) {
	if ( !e->count ) return 0;
	unsigned cursor = e->cursor++;
	uint32_t seed = (cursor + 1u) * 2654435761u;
	*play = e->low;
	play->gain += (e->high.gain - e->low.gain) * ((seed >> 16) / 65535.0f);
	play->pitch += (e->high.pitch - e->low.pitch) * ((seed & 65535) / 65535.0f);
	return e->samples[cursor % e->count];
}

enum { WIRED_AC_MOVERS = 32, WIRED_AC_AREAS = 256, WIRED_AC_PORTALS = 128, WIRED_AC_SEARCHES = 4,
       WIRED_AC_TRACES = 16, WIRED_AC_CACHE = 64 };
typedef enum { WIRED_AC_DRY, WIRED_AC_BEND, WIRED_AC_WALL, WIRED_AC_DOOR, WIRED_AC_COUNT } wired_filter_t;
typedef struct { float gain; wired_filter_t filter; } wired_route_t;
typedef struct { uint8_t a, b, closed; float center[3]; } wired_portal_t;
typedef struct {
	unsigned generation;
	int from, to, hops;
} wired_path_t;
typedef struct { int model; float origin[3], angles[3], lo[3], hi[3]; } wired_mover_t;
static inline int wired_ac_overlap( const wired_mover_t *m, const float *p, const float *q ) {
	if ( m->angles[0] || m->angles[1] || m->angles[2] ) return 1;
	for ( int i = 0; i < 3; i++ )
		if ( (p[i] < m->lo[i] && q[i] < m->lo[i]) || (p[i] > m->hi[i] && q[i] > m->hi[i]) ) return 0;
	return 1;
}
typedef struct {
	float listener[3];
	unsigned moverCount;
	wired_mover_t movers[WIRED_AC_MOVERS];
	wired_portal_t portals[WIRED_AC_PORTALS];
	wired_path_t cache[WIRED_AC_CACHE];
	unsigned generation, count, searches, traces, bytes;
	uint8_t mask[WIRED_AC_AREAS/8];
	int built;
} wired_acoustics_t;

static inline void wired_ac_change( wired_acoustics_t *w ) {
	if ( ++w->generation == 0 ) {
		memset( w->cache, 0, sizeof(w->cache) );
		w->generation = 1;
	}
}

static inline void wired_ac_begin( wired_acoustics_t *w, const uint8_t *mask, unsigned bytes ) {
	w->searches = w->traces = 0;
	if ( !mask || bytes > sizeof(w->mask) ) bytes = 0;
	if ( !w->generation || bytes != w->bytes || (bytes && memcmp(w->mask, mask, bytes)) ) {
		w->bytes = bytes;
		if ( bytes ) memcpy( w->mask, mask, bytes );
		wired_ac_change( w );
	}
}

static inline int wired_ac_hidden( const wired_acoustics_t *w, unsigned area ) {
	return area / 8 < w->bytes && (w->mask[area / 8] & (1u << (area & 7)));
}

static inline void wired_ac_door( wired_acoustics_t *w, unsigned index, int closed ) {
	if ( index < w->count && w->portals[index].closed != !!closed ) {
		w->portals[index].closed = !!closed;
		wired_ac_change( w );
	}
}

// Unit-cost breadth-first traversal. A negative result is cached too.
static inline int wired_ac_hops( wired_acoustics_t *w, unsigned a, unsigned b ) {
	wired_path_t *p = &w->cache[(a * 31u + b) % WIRED_AC_CACHE];
	if ( p->generation == w->generation && p->generation && p->from == (int)a && p->to == (int)b )
		return p->hops;
	if ( w->searches >= WIRED_AC_SEARCHES ) return -1;
	w->searches++;
	uint8_t queue[WIRED_AC_AREAS];
	int distance[WIRED_AC_AREAS];
	for ( unsigned i = 0; i < WIRED_AC_AREAS; i++ ) distance[i] = -1;
	distance[a] = 0;
	queue[0] = (uint8_t)a;
	for ( unsigned head = 0, tail = 1; head < tail && distance[b] < 0; head++ ) {
		unsigned here = queue[head];
		for ( unsigned i = 0; i < w->count; i++ ) {
			const wired_portal_t *e = &w->portals[i];
			if ( e->closed || (here != e->a && here != e->b) ) continue;
			unsigned next = here == e->a ? e->b : e->a;
			if ( distance[next] >= 0 || wired_ac_hidden(w, next) ) continue;
			distance[next] = distance[here] + 1;
			queue[tail++] = (uint8_t)next;
		}
	}
	*p = (wired_path_t){ w->generation, (int)a, (int)b, distance[b] };
	return p->hops;
}

static inline wired_route_t wired_ac_route( wired_acoustics_t *w, unsigned a, unsigned b,
		int blocked, int mover ) {
	if ( a >= WIRED_AC_AREAS || b >= WIRED_AC_AREAS )
		return (wired_route_t){1, WIRED_AC_DRY};
	if ( !wired_ac_hidden(w, a) && wired_ac_hidden(w, b) )
		return (wired_route_t){0.24f, WIRED_AC_DOOR};
	if ( !blocked && !mover ) return (wired_route_t){1, WIRED_AC_DRY};
	if ( a != b && w->count ) {
		int hops = wired_ac_hops(w, a, b);
		if ( hops > 0 ) return (wired_route_t){0.84f / (1 + 0.12f * hops), WIRED_AC_BEND};
	}
	if ( mover ) return (wired_route_t){0.24f, WIRED_AC_DOOR};
	return (wired_route_t){0.48f, WIRED_AC_WALL};
}
#endif
