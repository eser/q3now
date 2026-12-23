// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_HITCH_H
#define WIRED_RAL_HITCH_H
#include "ral_frame_timeline.h"

/* All endpoints use Sys_NanoTime. GPU completion belongs to a separate
 * clock domain and is joined offline. Keep two neighbours on each side. */
typedef struct {
	wired_ral_frame_t frame;
	uint64_t index, previous, released, server, events, client, end;
} wired_hitch_row_t;

typedef struct {
	uint64_t total, maximum, count;
} wired_stage_cost_t;

static inline void wired_stage_duration( wired_stage_cost_t *cost, uint64_t duration ) {
	++cost->count;
	cost->total += duration;
	if ( duration > cost->maximum ) cost->maximum = duration;
}

static inline void wired_stage_add( wired_stage_cost_t *cost, uint64_t begin, uint64_t end ) {
	if ( begin && end >= begin ) wired_stage_duration( cost, end - begin );
}

typedef struct {
	wired_stage_cost_t limit, server, events, command, render, slot, acquire, present, tailWork, display;
	wired_stage_cost_t preRender, preRenderCpu, preRenderOffCpu;
	wired_hitch_row_t history[2], rows[256], peak;
	unsigned count, lost, tail, thresholds[3];
} wired_hitch_trace_t;

static inline void wired_hitch_append( wired_hitch_trace_t *t, const wired_hitch_row_t *row ) {
	if ( !row->index || (t->count && t->rows[t->count-1].index >= row->index) ) return;
	if ( t->count < sizeof(t->rows) / sizeof(t->rows[0]) ) t->rows[t->count++] = *row;
	else ++t->lost;
}

static inline void wired_hitch_record( wired_hitch_trace_t *t, const wired_hitch_row_t *row ) {
	const uint64_t ns = row->end > row->previous ? row->end - row->previous : 0;
	const wired_ral_frame_t *f = &row->frame;
	/* Asynchronous feedback for an earlier request, not part of this interval. */
	if ( f->displayDelayUs ) wired_stage_duration( &t->display, (uint64_t)f->displayDelayUs * 1000 );
	wired_stage_add( &t->limit, f->limiterNs, row->released );
	wired_stage_add( &t->server, row->server, row->events );
	wired_stage_add( &t->events, row->events, row->client );
	wired_stage_add( &t->command, f->inputNs, f->commandNs );
	/* Sparse rows can overflow on GPU-limited runs. Preserve the worst
	 * command-to-render span even if a different frame is slower overall. */
	wired_stage_add( &t->preRender, f->commandNs, f->renderNs );
	if ( f->commandCpuNs && f->commandNs && f->renderNs >= f->commandNs ) {
		const uint64_t wall = f->renderNs - f->commandNs;
		wired_stage_duration( &t->preRenderCpu, f->preRenderCpuNs );
		wired_stage_duration( &t->preRenderOffCpu, wall > f->preRenderCpuNs ? wall - f->preRenderCpuNs : 0 );
	}
	wired_stage_add( &t->render, f->renderNs, f->submitNs );
	wired_stage_add( &t->slot, f->slotBeginNs, f->slotEndNs );
	wired_stage_add( &t->acquire, f->acquireBeginNs, f->acquireEndNs );
	wired_stage_add( &t->present, f->submitNs, f->endNs );
	wired_stage_add( &t->tailWork, f->endNs, row->end );
	if ( ns >= 8000000 ) {
		++t->thresholds[0];
		t->thresholds[1] += ns >= 16000000;
		t->thresholds[2] += ns >= 32000000;
		if ( ns > t->peak.end - t->peak.previous ) t->peak = *row;
		wired_hitch_append( t, &t->history[row->index % 2] );
		wired_hitch_append( t, &t->history[(row->index + 1) % 2] );
		t->tail = 3;
	}
	if ( t->tail ) {
		wired_hitch_append( t, row );
		--t->tail;
	}
	t->history[row->index % 2] = *row;
}
#endif
