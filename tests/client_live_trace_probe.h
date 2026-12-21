// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Inside the instrumented CG_CM_TRANSFORMEDBOXTRACE syscall, exclude
// synthetic VM records. Sample real player-sized sweeps against a bot.
{
	extern qboolean wired_probe_alive( const playerState_t *ps );
	clientApp_t *owner = CL_AppForActiveCgame();
	const float *mins = t[3].p, *maxs = t[4].p, *origin = t[7].p;
	if ( VM_ActiveNativeVM() == owner->cgvm && mins && maxs && wired_probe_alive( &owner->cl.snap.ps ) &&
		 mins[0] == -15 && maxs[0] == 15 && t[5].i == CM_NumInlineModels() ) {
		static vec3_t last;
		static int samples;
		trace_t ref = {0};
		trace_t *got = t[0].p;
		cmWorld_t *prev = CM_BindWorld( owner->collision );
		CM_TransformedBoxTrace( &ref, t[1].p, t[2].p, mins, maxs,
			(clipHandle_t)t[5].i, (int)t[6].i, origin, t[8].p, qfalse );
		CM_BindWorld( prev );
		if ( prev != owner->collision || ref.fraction != got->fraction || ref.startsolid != got->startsolid ||
			 ref.allsolid != got->allsolid || !VectorCompare( ref.endpos, got->endpos ) ||
			 !VectorCompare( ref.plane.normal, got->plane.normal ) )
			Com_Terminate( TERM_UNRECOVERABLE, "live mover trace mismatch" );
		if ( !VectorCompare( last, origin ) ) {
			VectorCopy( origin, last );
			if ( ++samples % 16 == 1 )
				Com_Log( SEV_INFO, LOG_CH(ch_client), "live mover %d %.2f %.2f %.2f player %.2f %.2f %.2f\n",
					samples, origin[0], origin[1], origin[2],
					owner->cl.snap.ps.origin[0], owner->cl.snap.ps.origin[1], owner->cl.snap.ps.origin[2] );
		}
	}
}
