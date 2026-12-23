// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Solver inputs are interpolated joint positions. Outputs are rigid transforms
// for six extra IQM surfaces. Neither the snapshot nor lerpOrigin is writable.
typedef struct {
	vec3_t hip, knee, ankle, target, up;
	orientation_t sole;
	float thigh, shin;
	qboolean supported;
} wired_leg_t;

static void wired_basis_point( const refEntity_t *part, const vec3_t local, vec3_t world ) {
	VectorCopy( part->origin, world );
	for ( int i = 0; i < 3; ++i ) VectorMA( world, local[i], part->axis[i], world );
}

// Map an orthonormal socket frame onto the desired world frame.
static void wired_fit_part( refEntity_t *part, vec3_t source[3], vec3_t dest[3],
		const vec3_t pivot, const vec3_t at ) {
	vec3_t inverse[3];
	for ( int i = 0; i < 3; ++i )
		for ( int j = 0; j < 3; ++j ) inverse[i][j] = source[j][i];
	MatrixMultiply( inverse, dest, part->axis );
	VectorCopy( at, part->origin );
	for ( int i = 0; i < 3; ++i ) VectorMA( part->origin, -pivot[i], part->axis[i], part->origin );
}

static void wired_bone_basis( const vec3_t from, const vec3_t to, const vec3_t side, vec3_t basis[3] ) {
	VectorSubtract( to, from, basis[2] );
	VectorNormalize( basis[2] );
	CrossProduct( side, basis[2], basis[0] );
	if ( VectorNormalize( basis[0] ) < 0.001f ) PerpendicularVector( basis[0], basis[2] );
	CrossProduct( basis[2], basis[0], basis[1] );
}

static void wired_solve_leg( const refEntity_t *base, const wired_leg_t *leg, refEntity_t *parts ) {
	vec3_t hip, knee, ankle, axis, bend;
	wired_basis_point( base, leg->hip, hip );
	VectorSubtract( leg->target, hip, axis );
	float reach = VectorNormalize( axis );
	if ( reach < 0.01f ) return;
	float a = leg->thigh, b = leg->shin;
	reach = Com_Clamp( fabsf(a-b) + 0.001f, a+b - 0.001f, reach );
	float along = (a*a - b*b + reach*reach) / (2 * reach);
	VectorMA( hip, reach, axis, ankle );
	// Project the forward pole into the bend plane. A straight source leg
	// has no reliable normal and must not flip knees on alternate frames.
	VectorMA( base->axis[0], -DotProduct(base->axis[0], axis), axis, bend );
	if ( VectorNormalize( bend ) < 0.001f ) PerpendicularVector( bend, axis );
	VectorMA( hip, along, axis, knee );
	VectorMA( knee, sqrtf(MAX(0, a*a - along*along)), bend, knee );

	const vec3_t side = {0,1,0};
	vec3_t src[3], dst[3];
	wired_bone_basis( leg->hip, leg->knee, side, src );
	wired_bone_basis( hip, knee, base->axis[1], dst );
	wired_fit_part( &parts[0], src, dst, leg->hip, hip );
	wired_bone_basis( leg->knee, leg->ankle, side, src );
	wired_bone_basis( knee, ankle, base->axis[1], dst );
	wired_fit_part( &parts[1], src, dst, leg->knee, knee );
	// Interpolated tags need not be orthogonal. Rebuild the basis from
	// the actual sole-to-ankle vector so the sampled sole stays planted.
	wired_bone_basis( leg->sole.origin, leg->ankle, leg->sole.axis[1], src );
	VectorCopy( leg->up, dst[2] );
	CrossProduct( base->axis[1], dst[2], dst[0] );
	VectorNormalize( dst[0] );
	CrossProduct( dst[2], dst[0], dst[1] );
	wired_fit_part( &parts[2], src, dst, leg->ankle, ankle );
}

static qboolean wired_floor_probe( const centity_t *cent, const vec3_t xy, float floor, trace_t *tr ) {
	vec3_t start, end;
	VectorCopy( xy, start );
	VectorCopy( xy, end );
	start[2] = floor + WIRED_MONSTER_STEP_HEIGHT + 1;
	end[2] = floor - WIRED_MONSTER_STEP_HEIGHT - 1;
	CG_Trace( tr, start, NULL, NULL, end, cent->currentState.number, MASK_SOLID );
	return !tr->startsolid && !tr->allsolid && tr->fraction < 1 && tr->plane.normal[2] >= 0.7f;
}

static qboolean wired_ground_foot( centity_t *cent, const refEntity_t *base, wired_leg_t *leg,
		int index, int depth ) {
	wired_feet_t *feet = &cent->feet;
	const float stride = 12;
	float phase = fmodf( feet->travel + index * stride, 2 * stride ) / stride;
	const int bit = 1 << index;
	const int code = cent->currentState.legsAnim & ~ANIM_TOGGLEBIT;
	qboolean walking = (code == MANIM_WALK || code == MANIM_RUN) &&
		(cent->currentState.pos.trType != TR_STATIONARY || cg.time - feet->lastMove < 80);
	qboolean swing = walking && phase >= 1;
	float offset = walking ? stride * (fabsf(1 - phase) - 0.5f) : 0;
	vec3_t start, end;
	trace_t tr;
	VectorMA( cent->lerpOrigin, leg->hip[1], base->axis[1], end );
	VectorMA( end, offset, base->axis[0], end );
	float dx = end[0] - feet->plant[index][0], dy = end[1] - feet->plant[index][1];
	if ( !swing && (feet->planted & bit) && dx*dx + dy*dy < 100 )
		VectorCopy( feet->plant[index], end );
	feet->planted &= ~bit;

	// Sweep outward before casting down. A vertical ray alone can find
	// walkable ground on the far side of a thin wall.
	const vec3_t mins = {-2,-2,-1}, maxs = {2,2,1};
	VectorCopy( cent->lerpOrigin, start );
	end[2] = start[2];
	CG_Trace( &tr, start, mins, maxs, end, cent->currentState.number, MASK_SOLID );
	if ( tr.startsolid || tr.allsolid ) return qfalse;
	VectorCopy( tr.endpos, start );
	float floor = cent->lerpOrigin[2] - depth;
	if ( !wired_floor_probe( cent, start, floor, &tr ) ) return qfalse;
	// An ankle ray misses a riser under the toe. Test both ends against
	// the contact plane, ignoring continuous slopes. Clear the rim in
	// swing and plant on the near tread during stance.
	float sole = Distance( leg->ankle, leg->sole.origin );
	if ( sole < 0.1f ) return qfalse;
	for ( int edge = 0; edge < 2; ++edge ) {
		float extent = sole * (edge ? -0.75f : 1.65f);
		trace_t tip;
		VectorMA( start, extent, base->axis[0], end );
		if ( !wired_floor_probe( cent, end, floor, &tip ) ) continue;
		vec3_t diff;
		VectorSubtract( tip.endpos, tr.endpos, diff );
		if ( DotProduct( diff, tr.plane.normal ) < 0.5f ) continue;
		if ( swing ) {
			tr.endpos[2] = tip.endpos[2];
		} else {
			vec3_t near;
			VectorCopy( tr.endpos, near );
			near[2] += 0.25f;
			end[2] = near[2];
			trace_t rim;
			CG_Trace( &rim, near, NULL, NULL, end, cent->currentState.number, MASK_SOLID );
			if ( rim.startsolid || rim.allsolid || rim.fraction == 1 ) return qfalse;
			// Leave room for quantization and changes in interpolated boot length.
			float clearance = extent + (extent > 0 ? 0.25f : -0.25f);
			VectorMA( rim.endpos, -clearance, base->axis[0], start );
			if ( !wired_floor_probe( cent, start, floor, &tr ) ) return qfalse;
		}
		break;
	}
	if ( !swing && tr.entityNum == ENTITYNUM_WORLD ) {
		// Keep XY fixed through stance, but re-probe Z on every draw.
		VectorCopy( start, feet->plant[index] );
		feet->plant[index][2] = cent->lerpOrigin[2];
		feet->planted |= bit;
	}
	VectorCopy( tr.plane.normal, leg->up );
	VectorMA( tr.endpos, sole, leg->up, leg->target );
	if ( swing ) leg->target[2] += 4 * sinf( (phase-1) * M_PI );
	return qtrue;
}

static void wired_place_feet( centity_t *cent, const clientInfo_t *ci, refEntity_t *base, refEntity_t *limbs ) {
	static const char *const names[2][4] = {
		{ "ik_hip_l", "ik_knee_l", "ik_ankle_l", "ik_sole_l" },
		{ "ik_hip_r", "ik_knee_r", "ik_ankle_r", "ik_sole_r" }
	};
	wired_feet_t *feet = &cent->feet;
	const entityState_t *s = &cent->currentState;
	int depth = (s->solid >> 8) & 255;
	if ( !depth || s->solid == SOLID_BMODEL || s->pos.trType == TR_GRAVITY ||
	     s->groundEntityNum == ENTITYNUM_NONE ) {
		*feet = (wired_feet_t){0};
		return;
	}
	vec3_t delta;
	VectorSubtract( cent->lerpOrigin, feet->root, delta );
	delta[2] = 0;
	float travel = VectorLength( delta );
	if ( feet->model != ci->bodyModel || cg.time < feet->time || cg.time - feet->time > 200 || travel > 12 )
		*feet = (wired_feet_t){ .model = ci->bodyModel };
	else
		feet->travel = fmodf( feet->travel + travel, 24 );
	if ( travel > 0.001f ) feet->lastMove = cg.time;
	feet->time = cg.time;
	VectorCopy( cent->lerpOrigin, feet->root );

	wired_leg_t legs[2] = {0};
	float drop = 0;
	for ( int i = 0; i < 2; ++i ) {
		wired_leg_t *leg = &legs[i];
		orientation_t joint[4];
		int j;
		for ( j = 0; j < 4; ++j )
			if ( !trap_R_LerpTag( &joint[j], ci->bodyModel, base->oldframe, base->frame,
					1 - base->backlerp, names[i][j] ) ) break;
		if ( j < 4 ) continue;
		VectorCopy( joint[0].origin, leg->hip );
		VectorCopy( joint[1].origin, leg->knee );
		VectorCopy( joint[2].origin, leg->ankle );
		leg->sole = joint[3];
		leg->thigh = Distance( leg->hip, leg->knee );
		leg->shin = Distance( leg->knee, leg->ankle );
		if ( leg->thigh < 1 || leg->shin < 1 || !wired_ground_foot( cent, base, leg, i, depth ) ) continue;
		leg->supported = qtrue;
		vec3_t hip;
		wired_basis_point( base, leg->hip, hip );
		float reach = leg->thigh + leg->shin - 0.01f;
		float height = hip[2] - leg->target[2];
		float lateral = DistanceSquared( hip, leg->target ) - height*height;
		drop = MAX( drop, height - sqrtf(MAX(0, reach*reach - lateral)) );
	}
	base->origin[2] -= MIN( drop, WIRED_MONSTER_STEP_HEIGHT );
	for ( int i = 0; i < 2; ++i ) {
		for ( int j = 0; j < 3; ++j ) limbs[i*3+j] = *base;
		if ( legs[i].supported ) wired_solve_leg( base, &legs[i], &limbs[i*3] );
	}
}
