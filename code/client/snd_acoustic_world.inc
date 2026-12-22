// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// As in server entity linking, expand the box before collecting leaves.
// Ambiguous boundaries are ignored instead of inventing connectivity.
static void wired_ac_boundary( wired_acoustics_t *w, vec3_t lo, vec3_t hi ) {
	int leaves[64], last, a = -1, b = -1;
	for ( int k = 0; k < 3; k++ ) { lo[k] -= 1; hi[k] += 1; }
	int n = CM_BoxLeafnums(lo, hi, leaves, 64, &last);
	if ( n >= 64 ) return;
	for ( int j = 0; j < n; j++ ) {
		int area = CM_LeafArea(leaves[j]);
		if ( area < 0 || area == a || area == b ) continue;
		if ( a < 0 ) a = area;
		else if ( b < 0 ) b = area;
		else return;
	}
	if ( b < 0 || a >= WIRED_AC_AREAS || b >= WIRED_AC_AREAS ) return;
	wired_portal_t *edge = &w->portals[w->count++];
	edge->a = a;
	edge->b = b;
	for ( int k = 0; k < 3; k++ ) edge->center[k] = (lo[k] + hi[k]) * 0.5f;
}

static void wired_ac_build( wired_acoustics_t *w ) {
	w->built = 1;
	for ( int i = 0; i < CM_NumBrushes() && w->count < WIRED_AC_PORTALS; i++ ) {
		int contents, shader, sides;
		const char *name;
		vec3_t lo, hi;
		CM_GetBrushData(i, &contents, &shader, &name, lo, hi, &sides);
		if ( contents & CONTENTS_AREAPORTAL ) wired_ac_boundary(w, lo, hi);
	}
	// Some compilers discard portal brushes. Use the rest bounds of inline
	// models that straddle two areas. The live snapshot can veto these edges.
	if ( w->count ) return;
	for ( int i = 1; i < CM_NumInlineModels() && w->count < WIRED_AC_PORTALS; i++ ) {
		vec3_t lo, hi;
		CM_ModelBounds(CM_InlineModel(i), lo, hi);
		wired_ac_boundary(w, lo, hi);
	}
}

static void wired_ac_position( const trajectory_t *tr, int time, vec3_t out ) {
	double ms = (double)time - tr->trTime;
	if ( tr->trType == TR_LINEAR_STOP ) {
		if ( ms > tr->trDuration ) ms = tr->trDuration;
		if ( ms < 0 ) ms = 0;
	} else if ( tr->trType == TR_SINE && tr->trDuration > 0 ) {
		ms = 1000 * sin(ms * 6.283185307179586 / tr->trDuration);
	} else if ( tr->trType != TR_LINEAR ) ms = 0;
	VectorMA(tr->trBase, (float)(ms * 0.001), tr->trDelta, out);
}

static void wired_ac_listener( clientApp_t *app, const vec3_t head ) {
	if ( !app || !app->collision || !app->cl.snap.valid ) return;
	wired_acoustics_t *w = &app->cl.acoustics;
	clSnapshot_t *snap = &app->cl.snap;
	cmWorld_t *previous = CM_BindWorld(app->collision);
	if ( !CM_NumInlineModels() ) {
		CM_BindWorld(previous);
		return;
	}
	if ( !w->built ) wired_ac_build(w);
	wired_ac_begin(w, snap->areamask, snap->areabytes);
	VectorCopy(head, w->listener);
	w->moverCount = 0;
	for ( int i = 0; i < snap->numEntities && w->moverCount < WIRED_AC_MOVERS; i++ ) {
		const entityState_t *e = &app->cl.parseEntities[(snap->parseEntitiesNum+i)&(MAX_PARSE_ENTITIES-1)];
		if ( e->solid != SOLID_BMODEL || e->modelindex <= 0 || e->modelindex >= CM_NumInlineModels() ) continue;
		wired_mover_t *m = &w->movers[w->moverCount++];
		m->model = CM_InlineModel(e->modelindex);
		wired_ac_position(&e->pos, app->cl.serverTime, m->origin);
		wired_ac_position(&e->apos, app->cl.serverTime, m->angles);
		CM_ModelBounds(m->model, m->lo, m->hi);
		VectorAdd(m->lo, m->origin, m->lo);
		VectorAdd(m->hi, m->origin, m->hi);
	}
	for ( unsigned i = 0; i < w->count; i++ ) {
		const float *p = w->portals[i].center;
		int closed = 0;
		for ( unsigned j = 0; j < w->moverCount; j++ ) {
			wired_mover_t *m = &w->movers[j];
			if ( !wired_ac_overlap(m, p, p) ) continue;
			if ( CM_TransformedPointContents(p, m->model, m->origin, m->angles) & CONTENTS_SOLID ) {
				closed = 1;
				break;
			}
		}
		wired_ac_door(w, i, closed);
	}
	CM_BindWorld(previous);
}

wired_route_t wired_ac_query( const vec3_t origin ) {
	clientApp_t *app = wired_sound_app();
	if ( !app || !app->collision || !app->cl.snap.valid || !app->cl.acoustics.built )
		return (wired_route_t){1, WIRED_AC_DRY};
	wired_acoustics_t *w = &app->cl.acoustics;
	if ( w->traces >= WIRED_AC_TRACES ) return (wired_route_t){1, WIRED_AC_DRY};
	w->traces++;
	cmWorld_t *previous = CM_BindWorld(app->collision);
	int a = CM_LeafArea(CM_PointLeafnum(w->listener));
	int b = CM_LeafArea(CM_PointLeafnum(origin));
	trace_t tr;
	CM_BoxTrace(&tr, w->listener, origin, vec3_origin, vec3_origin, 0, CONTENTS_SOLID, qfalse);
	int blocked = tr.fraction < 1, mover = 0;
	for ( unsigned j = 0; j < w->moverCount; j++ ) {
		wired_mover_t *m = &w->movers[j];
		if ( !wired_ac_overlap(m, w->listener, origin) ) continue;
		CM_TransformedBoxTrace(&tr, w->listener, origin, vec3_origin, vec3_origin,
			m->model, CONTENTS_SOLID, m->origin, m->angles, qfalse);
		if ( tr.fraction < 1 ) { mover = 1; break; }
	}
	CM_BindWorld(previous);
	return wired_ac_route(w, a, b, blocked, mover);
}
