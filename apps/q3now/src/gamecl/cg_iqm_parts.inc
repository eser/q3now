// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// IQM vertices already include the animated joint transform. Remove the
// child's copy before attaching it to the parent's joint like an MD3 part.
// Axis rows are local basis vectors. The Visor joints have unit scale.
static void wired_iqm_attach( refEntity_t *child, refEntity_t *parent,
		orientation_t *socket, orientation_t *pivot ) {
	vec3_t inverse[3], rotated[3], world[3];
	for ( int i = 0; i < 3; ++i ) {
		for ( int j = 0; j < 3; ++j ) inverse[i][j] = pivot->axis[j][i];
	}
	MatrixMultiply( child->axis, socket->axis, rotated );
	MatrixMultiply( rotated, parent->axis, world );
	MatrixMultiply( inverse, world, child->axis );
	VectorCopy( parent->origin, child->origin );
	for ( int i = 0; i < 3; ++i ) {
		VectorMA( child->origin, socket->origin[i], parent->axis[i], child->origin );
		VectorMA( child->origin, -pivot->origin[i], child->axis[i], child->origin );
	}
}

#include "cg_foot_ik.inc"

qboolean wired_iqm_parts( centity_t *cent, clientInfo_t *ci,
		refEntity_t *legs, refEntity_t *torso, refEntity_t *head, int renderfx, int alpha, qboolean creature ) {
	orientation_t waist, upperBase, neck;
	// LEGS clips carry the moving waist. TORSO clips use a resting base
	// and contain both the upper-body motion and the animated head socket.
	if ( !trap_R_LerpTag( &waist, ci->bodyModel, legs->oldframe, legs->frame,
				1.0f - legs->backlerp, "tag_torso" )
			|| !trap_R_LerpTag( &upperBase, ci->bodyModel, torso->oldframe, torso->frame,
				1.0f - torso->backlerp, "tag_torso" )
			|| !trap_R_LerpTag( &neck, ci->bodyModel, torso->oldframe, torso->frame,
				1.0f - torso->backlerp, "tag_head" ) ) return qfalse;

	VectorCopy( cent->lerpOrigin, legs->origin );
	refEntity_t limbs[6];
	if ( ci->iqmFootRig ) {
		if ( creature ) wired_clip_root( ci->bodyModel, legs->oldframe, legs->frame, legs->backlerp,
		                                legs->axis, legs->origin );
		for ( int i = 0; i < 6; ++i ) limbs[i] = *legs;
		if ( creature ) wired_place_feet( cent, ci, legs, limbs );
	}
	wired_iqm_attach( torso, legs, &waist, &upperBase );
	head->frame = torso->frame;
	head->oldframe = torso->oldframe;
	head->backlerp = torso->backlerp;
	wired_iqm_attach( head, torso, &neck, &neck );

	if ( cg_debugCharacterSkin.integer >= 3 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_cgame_player),
			"IQM blend %d: time %d legs %d -> %d fraction %.5f waist %.6f\n",
			cg.clientFrame, cg.time, legs->oldframe, legs->frame, 1.0f - legs->backlerp, waist.origin[2] );
	}
	if ( cg_debugCharacterSkin.integer > 1 && cg.clientFrame % 40 == 0 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_cgame_player),
			"IQM pose %d: frames %d/%d, forward.z legs %.3f torso %.3f head %.3f\n",
			cg.clientFrame, legs->frame, torso->frame, legs->axis[0][2], torso->axis[0][2], head->axis[0][2] );
	}

	// Export order in tools/visor_iqm.py: l_legs, u_torso, h_head.
	refEntity_t *parts[] = { legs, torso, head, limbs, limbs+1, limbs+2, limbs+3, limbs+4, limbs+5 };
	const refEntityMotionRole_t creatureRoles[] = { REF_ENTITY_MOTION_ROLE_CREATURE_LEGS,
		REF_ENTITY_MOTION_ROLE_CREATURE_TORSO, REF_ENTITY_MOTION_ROLE_CREATURE_HEAD };
	const refEntityMotionRole_t roles[] = { REF_ENTITY_MOTION_ROLE_PLAYER_LEGS,
		REF_ENTITY_MOTION_ROLE_PLAYER_TORSO, REF_ENTITY_MOTION_ROLE_PLAYER_HEAD };
	for ( int i = 0; i < (ci->iqmFootRig ? 9 : 3); ++i ) {
		refEntity_t *part = parts[i];
		part->hModel = ci->bodyModel;
		part->renderfx = renderfx | WIRED_RF_IQM_SURFACE;
		part->skinNum = i;
		part->characterSkin = ci->skinHandle;
		part->customShader = ci->bodyShader;
		part->customSkin = ci->bodyShader ? 0 : ci->bodySkin;
		VectorCopy( cent->lerpOrigin, part->lightingOrigin );
		VectorCopy( part->origin, part->oldorigin );
#if FEAT_THIRD_PERSON && FEAT_FORCE_ENTITY_VERTEX_ALPHA
		if ( renderfx & RF_FORCE_ENT_ALPHA ) part->shaderRGBA[3] = (byte)alpha;
#endif
		refEntityMotionRole_t role = i >= 3 ? (refEntityMotionRole_t)(REF_ENTITY_MOTION_ROLE_CREATURE_THIGH_L + i - 3)
			: creature ? creatureRoles[i] : roles[i];
		CG_AddRefEntityWithPowerups( cent, part, &cent->currentState, qtrue, ci->team, role );
	}
	return qtrue;
}