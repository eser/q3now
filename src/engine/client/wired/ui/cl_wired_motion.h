// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef CL_WIRED_MOTION_H
#define CL_WIRED_MOTION_H

// UI clock in milliseconds. Subtract before conversion to float so long
// sessions retain millisecond precision, including across clock wrap.
enum {
	WIRED_FOCUS_MS = 120, WIRED_PRESS_MS = 65, WIRED_CONTROL_MS = 100,
	WIRED_FORWARD_MS = 220, WIRED_BACK_MS = 180, WIRED_TAB_MS = 140,
	WIRED_POPUP_MS = 160, WIRED_DROPDOWN_MS = 120, WIRED_DIM_MS = 150,
	WIRED_INTRO_MS = 500, WIRED_STAGGER_MS = 25
};

typedef enum {
	WIRED_MOTION_NONE, WIRED_MOTION_SPINE, WIRED_MOTION_TITLE, WIRED_MOTION_ROW,
	WIRED_MOTION_CARD, WIRED_MOTION_CONTENT, WIRED_MOTION_ZOOM, WIRED_MOTION_ARROW
} wiredMotionRole_t;

typedef struct {
	float from, target;
	unsigned start, duration;
} wiredTween_t;

static inline float wired_ease_out( float t ) {
	return t * (2.0f - t);
}

static inline float wired_progress( unsigned elapsed, unsigned duration ) {
	return elapsed >= duration ? 1.0f : wired_ease_out( (float)elapsed / duration );
}

// The wordmark uses a single staggered reveal on both screens.
enum { WIRED_TITLE_SETTLE_MS = 740, WIRED_TITLE_SWEEP_MS = 920 };
static inline float wired_title_reveal( unsigned age, unsigned glyph ) {
	unsigned delay = 35 + 60 * glyph;
	return age < delay ? 0 : wired_progress( age - delay, 350 );
}

static inline float wired_title_sweep( unsigned age ) {
	if ( age < 3200 ) return -1;
	unsigned phase = (age - 3200) % 13700;
	return phase < WIRED_TITLE_SWEEP_MS ? (float)phase / WIRED_TITLE_SWEEP_MS : -1;
}

// Page easing is symmetric so reversing the phase preserves position and opacity.
static inline float wired_page_progress( unsigned elapsed, unsigned duration ) {
	if ( elapsed >= duration ) return 1;
	float t = (float)elapsed / duration;
	return t * t * (3 - 2 * t);
}

static inline unsigned wired_reverse_elapsed( unsigned elapsed, unsigned duration, unsigned next ) {
	return elapsed >= duration ? 0 : (unsigned)( next * (1.0f - (float)elapsed / duration) + 0.5f );
}

// Zero-initialized channels settle at their first input. Retarget from the
// visible value, even if several inputs arrive within one transition.
static inline float wired_tween( wiredTween_t *track, float target, unsigned now, unsigned duration ) {
	float value = track->target;
	if ( !duration || !track->duration ) {
		value = target;
	} else if ( track->from != value ) {
		float t = wired_progress( now - track->start, track->duration );
		if ( t < 1.0f ) value = track->from + (value - track->from) * t;
		else track->from = value;
	}
	if ( target != track->target || !track->duration || !duration ) {
		*track = (wiredTween_t){ value, target, now, duration };
	}
	return value;
}

typedef struct {
	wiredTween_t x, y, width, height;
} wiredFocusMotion_t;

static inline void wired_focus_bounds( wiredFocusMotion_t *motion, unsigned now, unsigned duration,
                                       float *x, float *y, float *width, float *height ) {
	*x = wired_tween( &motion->x, *x, now, duration );
	*y = wired_tween( &motion->y, *y, now, duration );
	*width = wired_tween( &motion->width, *width, now, duration );
	*height = wired_tween( &motion->height, *height, now, duration );
}

#endif
