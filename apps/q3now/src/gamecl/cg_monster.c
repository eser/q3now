// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// cg_monster.c — Q1 monster animation (client side).
//
// A Q1 monster is a single-mesh model whose animation is driven exactly like the
// player's: the SERVER sets an animation CODE (a monsterAnim_t) into
// entityState_t.legsAnim from the behaviorState FSM; the CLIENT resolves the code
// to a frame range and ticks + interpolates it. The frame ranges are DERIVED from
// the model's Q1 .mdl frame names (carried into md3Frame_t.name by the MDL loader)
// via the trap_R_GetMDLAnimations query, then mapped label -> monsterAnim_t code
// through the alias table below. This mirrors the IQM named-animation path
// (CG_ParseIQMAnimations / CG_RunLerpFrame) exactly; the only monster-specific
// pieces are the single animation axis (no torso/legs split) and the label->code
// alias table (Q1's lettered pain/death/attack variants collapse to one code).

#include "cg_local.h"
#include "render/frontend/tr_model_mdl.h"   // mdlAnimRange_t

LOG_DECLARE_CHANNEL( ch_cgame, "cgame" );

// ── the alias table: Q1 frame-name label -> monster anim code ────────────────
// Derived ranges are keyed by the raw Q1 label (digits stripped: "walk", "painb",
// "atta"). id Quake puts the variant letter BEFORE the digits, so the labels are
// stable; here we collapse the variants (pain/painb/painc -> PAIN, atta/attb/attc
// / swing/smash -> ATTACK, death/deathc/fdeath -> DEATH). First match wins, so a
// more specific label must precede a prefix of it — but Q1 labels don't nest, so
// exact-match is sufficient and safe. This ~1-page table is the ONLY hand-authored
// data; the ranges themselves auto-derive.
static const struct {
	const char		*label;
	monsterAnim_t	anim;
} cg_mdlAnimAlias[] = {
	// idle / stand
	{ "stand",   MANIM_STAND },
	{ "standing",MANIM_STAND },
	{ "kneel",   MANIM_STAND },
	{ "hover",   MANIM_STAND },   // wizard idle
	{ "cruc_",   MANIM_STAND },   // zombie crucified idle
	// walk
	{ "walk",    MANIM_WALK },
	{ "swim",    MANIM_WALK },    // fish
	{ "fly",     MANIM_WALK },    // wizard/scrag cruise
	// prowl_ is deliberately NOT mapped: it is the soldier's crouch/aim/stalk pose
	// (24 stooping frames), not a locomotion cycle. The soldier has no walk cycle at
	// all — it RUNS to approach — so its WALK intent resolves to RUN via the empty-
	// walk fallback in CG_MonsterAnimation. A future scripted "aim/crouch" verb can
	// drive prowl_ explicitly.
	// run
	{ "run",     MANIM_RUN },
	{ "runb",    MANIM_RUN },
	{ "leap",    MANIM_RUN },     // dog/demon lunge approach
	// attack (Q1's many attack variants all collapse to one code for now)
	{ "attack",  MANIM_ATTACK },
	{ "atta",    MANIM_ATTACK },  // zombie throw a
	{ "attb",    MANIM_ATTACK },  // zombie throw b
	{ "attc",    MANIM_ATTACK },  // zombie throw c
	{ "attacka", MANIM_ATTACK },  // demon melee
	{ "attackb", MANIM_ATTACK },  // knight stationary sword swing
	{ "shoot",   MANIM_ATTACK },  // soldier/ogre ranged
	{ "swing",   MANIM_ATTACK },  // ogre/shambler swing
	{ "swingr",  MANIM_ATTACK },  // shambler swing right
	{ "swingl",  MANIM_ATTACK },  // shambler swing left
	{ "smash",   MANIM_ATTACK },  // ogre/shambler overhead
	{ "magic",   MANIM_ATTACK },  // shambler lightning
	{ "magatt",  MANIM_ATTACK },  // wizard magic attack
	{ "runattack",MANIM_ATTACK }, // knight running slash
	{ "pull",    MANIM_ATTACK },  // ogre chainsaw pull-back
	{ "shocka",  MANIM_ATTACK },  // boss (Chthon) shockwave a
	{ "shockb",  MANIM_ATTACK },  // boss (Chthon) shockwave b
	{ "shockc",  MANIM_ATTACK },  // boss (Chthon) shockwave c
	// pain (all lettered variants -> one code)
	{ "pain",    MANIM_PAIN },
	{ "paina",   MANIM_PAIN },
	{ "painb",   MANIM_PAIN },
	{ "painc",   MANIM_PAIN },
	{ "paind",   MANIM_PAIN },
	{ "paine",   MANIM_PAIN },
	// death (all variants -> one code)
	{ "death",   MANIM_DEATH },
	{ "deathb",  MANIM_DEATH },
	{ "deathc",  MANIM_DEATH },
	{ "deathe",  MANIM_DEATH },
	{ "bdeath",  MANIM_DEATH },   // ogre backward death
	{ "fdeath",  MANIM_DEATH },   // enforcer fiery death
};
static const int cg_numMdlAnimAlias = ARRAY_LEN( cg_mdlAnimAlias );

// Map a raw Q1 label to a monster anim code, or -1 if unmapped.
static int CG_MDLLabelToAnim( const char *label ) {
	int i;
	for ( i = 0; i < cg_numMdlAnimAlias; i++ ) {
		if ( !Q_stricmp( label, cg_mdlAnimAlias[i].label ) ) {
			return cg_mdlAnimAlias[i].anim;
		}
	}
	return -1;
}

// ── CG_ParseMDLAnimations — derive a model's monster anim table (clone of the
// IQM path CG_ParseIQMAnimations). Queries the derived ranges, maps each label to
// a monster anim code, fills the animation_t range table. Returns qtrue if at
// least one anim mapped (i.e. this model is a usable monster model). ───────────
static qboolean CG_ParseMDLAnimations( qhandle_t model, monsterAnimSet_t *set ) {
	mdlAnimRange_t	ranges[MAX_MDL_ANIMS];
	int				numRanges, i, mapped = 0;

	numRanges = trap_R_GetMDLAnimations( model, ranges, MAX_MDL_ANIMS );
	if ( numRanges <= 0 ) {
		return qfalse;
	}

	// Sensible defaults (a monster that's missing an anim falls back to STAND, or
	// frame 0 if even that is absent). 10 fps is the Q1-authentic default.
	for ( i = 0; i < MANIM_COUNT; i++ ) {
		set->anims[i].firstFrame  = 0;
		set->anims[i].numFrames   = 1;
		set->anims[i].loopFrames  = 1;
		set->anims[i].frameLerp   = 100;   // 10 fps (Q1)
		set->anims[i].initialLerp = 100;
		set->anims[i].reversed    = qfalse;
		set->anims[i].flipflop    = qfalse;
	}

	for ( i = 0; i < numRanges; i++ ) {
		int anim = CG_MDLLabelToAnim( ranges[i].label );
		if ( anim < 0 ) {
			// A label with no alias entry derives no range. Surfacing it at load
			// (cg_debugAnim) makes a new model's unmapped locomotion/attack visible
			// immediately instead of as a silent frozen-feet slide. Benign labels
			// (reload/pouch/rise) also print — the author decides which to alias.
			if ( cg_debugAnim.integer ) {
				Com_Log( SEV_INFO, LOG_CH(ch_cgame),
					"monster anim: unmapped frame prefix '%s' (%d frames) — no alias\n",
					ranges[i].label, ranges[i].num_frames );
			}
			continue;
		}
		// First mapping wins for a given code (e.g. "pain" beats "painb" — both map to
		// PAIN; keep the first/base variant, in frame order, as the representative range).
		// A code is "already set" once it holds a real (>1-frame) range; STAND starts as
		// the default 1-frame placeholder, so a real range is still allowed to replace it.
		if ( set->anims[anim].numFrames > 1 && anim != MANIM_STAND ) {
			continue;   // earlier variant already claimed this code — keep it
		}
		set->anims[anim].firstFrame = ranges[i].first_frame;
		set->anims[anim].numFrames  = ranges[i].num_frames;
		// Locomotion + idle loop; attack/pain/death play once (death especially).
		if ( anim == MANIM_STAND || anim == MANIM_WALK || anim == MANIM_RUN ) {
			set->anims[anim].loopFrames = ranges[i].num_frames;
		} else {
			set->anims[anim].loopFrames = 0;
		}
		mapped++;
	}

	set->numAnims = mapped;
	return ( mapped > 0 );
}

// Get (deriving on first use) the monster anim table for a model's configstring
// slot. Returns NULL if the model isn't a usable monster model.
static monsterAnimSet_t *CG_MonsterAnimSet( int modelIndex ) {
	monsterAnimSet_t *set;

	if ( modelIndex <= 0 || modelIndex >= MAX_MODELS ) {
		return NULL;
	}
	set = &cgs.monsterAnims[modelIndex];
	if ( !set->derived ) {
		set->derived = qtrue;
		CG_ParseMDLAnimations( cgs.gameModels[modelIndex], set );
	}
	return ( set->numAnims > 0 ) ? set : NULL;
}

// ── CG_RunMonsterLerpFrame — the single-axis tick+lerp (the self-contained core
// of CG_RunLerpFrame, reading the monster's own animation_t table rather than a
// clientInfo). Advances lf->frame/oldFrame and computes backlerp. ─────────────
static void CG_RunMonsterLerpFrame( lerpFrame_t *lf, const animation_t *anim, int newAnimation ) {
	int f, numFrames;
	const int t = cg.time;

	if ( cg_animSpeed.integer == 0 ) {
		lf->oldFrame = lf->frame = lf->backlerp = 0;
		return;
	}

	// switching sequence?
	if ( newAnimation != lf->animationNumber || !lf->animation ) {
		lf->animationNumber = newAnimation;
		lf->animation       = (animation_t *)anim;
		lf->animationTime   = t + anim->initialLerp;
		lf->oldFrame        = lf->frame = anim->firstFrame;
		lf->oldFrameTime    = lf->frameTime = lf->animationTime;
	}

	if ( t >= lf->frameTime ) {
		lf->oldFrame     = lf->frame;
		lf->oldFrameTime = lf->frameTime;

		if ( !anim->frameLerp ) {
			return;
		}
		if ( t < lf->animationTime ) {
			lf->frameTime = lf->animationTime;
		} else {
			lf->frameTime = lf->oldFrameTime + anim->frameLerp;
		}
		f = ( lf->frameTime - lf->animationTime ) / anim->frameLerp;

		numFrames = anim->numFrames;
		if ( f >= numFrames ) {
			f -= numFrames;
			if ( anim->loopFrames ) {
				f %= anim->loopFrames;
				f += anim->numFrames - anim->loopFrames;
			} else {
				f = numFrames - 1;
				lf->frameTime = t;   // stuck at end (attack/pain/death play once)
			}
		}
		lf->frame = anim->firstFrame + f;
		if ( t > lf->frameTime ) {
			lf->frameTime = t;
		}
	}

	// compute backlerp for smooth interpolation
	if ( lf->frameTime == lf->oldFrameTime ) {
		lf->backlerp = 0;
	} else {
		lf->backlerp = 1.0f - (float)( t - lf->oldFrameTime ) / ( lf->frameTime - lf->oldFrameTime );
		if ( lf->backlerp < 0 ) lf->backlerp = 0;
		if ( lf->backlerp > 1 ) lf->backlerp = 1;
	}
}

// ── CG_MonsterAnimation — the public entry: drive a monster centity's animation
// from its entityState.legsAnim (the code the server set from behaviorState).
// Fills *frame / *oldFrame / *backLerp for the render. Returns qtrue if the
// monster has a derived anim table (else the caller falls back to s.frame). ────
static qboolean wired_source_frame( const entityState_t *es, int start, int *frame, int *old, float *back ) {
	*frame = es->frame;
	*old = es->time2 - 1;
	*back = 1.0f - Com_Clamp( 0, 1, (cg.time - start) / 100.0f );
	return qtrue;
}

qboolean CG_MonsterAnimation( centity_t *cent, int *frame, int *oldFrame, float *backLerp ) {
	monsterAnimSet_t *set;
	lerpFrame_t      *lf = &cent->pe.legs;   // single axis reuses pe.legs
	int               code = cent->currentState.legsAnim & ~ANIM_TOGGLEBIT;

	set = CG_MonsterAnimSet( cent->currentState.modelindex );
	if ( !set ) {
		return qfalse;   // not a monster model with derived anims — caller snaps s.frame
	}
	if ( code < 0 || code >= MANIM_COUNT ) {
		code = MANIM_STAND;
	}

	// Q1 attack, idle and pain frames have a clock independent of movement.
	// time2 is previous frame + 1, so zero keeps legacy/local animation.
	const entityState_t *es = &cent->currentState;
	if ( es->time2 > 0 && ( code == MANIM_ATTACK || code == MANIM_STAND || code == MANIM_PAIN || code == MANIM_DEATH ||
	     ( (code == MANIM_RUN || code == MANIM_WALK) && es->pos.trDuration == 100 ) ) ) {
		int start = code == MANIM_RUN || code == MANIM_WALK ? es->pos.trTime : es->time;
		return wired_source_frame( es, start, frame, oldFrame, backLerp );
	}

	// Locomotion fallback: a monster may carry only ONE movement cycle. Q1 soldiers
	// RUN to approach (they have `run`, no `walk`); some monsters are the reverse.
	// The server's HUNT/ALERT intent is "locomote" (MANIM_WALK); resolve it to
	// whatever movement the model actually has. An unmapped anim derives an empty
	// range (numFrames <= 1, the default), so an empty WALK falls back to RUN and an
	// empty RUN to WALK. Without this the soldier's empty WALK would freeze (or, with
	// the earlier wrong prowl_ alias, stoop) while sliding on server motion.
	if ( code == MANIM_WALK && set->anims[MANIM_WALK].numFrames <= 1
	     && set->anims[MANIM_RUN].numFrames > 1 ) {
		code = MANIM_RUN;
	} else if ( code == MANIM_RUN && set->anims[MANIM_RUN].numFrames <= 1
	            && set->anims[MANIM_WALK].numFrames > 1 ) {
		code = MANIM_WALK;
	}

	CG_RunMonsterLerpFrame( lf, &set->anims[code], code );

	*frame    = lf->frame;
	*oldFrame = lf->oldFrame;
	*backLerp = lf->backlerp;
	return qtrue;
}

#if FEAT_IQM
// Resolve once per character, not per entity or render frame. The source
// interval distinguishes actions sharing a MANIM code (Dog bite vs leap).
static const iqmAnimInfo_t *wired_find_clip( const iqmAnimInfo_t *list, int count, const char *name ) {
	for ( int i = 0; i < count; ++i ) {
		const iqmAnimInfo_t *a = &list[i];
		if ( a->first_frame >= 0 && a->num_frames > 0 && a->first_frame <= 0x7fffffff - a->num_frames &&
		     !Q_stricmp( a->name, name ) ) return a;
	}
	return NULL;
}

void wired_bind_body( wired_body_anims_t *body, const char *name, const clientInfo_t *ci ) {
	static const char *const actions[MANIM_COUNT] = { "stand", "walk", "run", "attack", "pain", "death" };
	wired_clip_map_t map;
	char key[MAX_QPATH + 16];
	iqmAnimInfo_t list[MAX_IQM_ANIMS];
	*body = (wired_body_anims_t){0};
	int count = ci->iqmModel ? trap_R_GetIQMAnimations( ci->bodyModel, list, MAX_IQM_ANIMS ) : 0;
	if ( count > MAX_IQM_ANIMS ) return;
	if ( ci->iqmSegmented ) {
		const iqmAnimInfo_t *reload = wired_find_clip( list, count, "TORSO_RELOAD" );
		if ( reload && reload->framerate >= 1 && reload->framerate <= 1000 ) {
			body->reload.firstFrame = reload->first_frame;
			body->reload.numFrames = reload->num_frames;
			body->reload.frameLerp = (int)(1000.0f / reload->framerate);
		}
	}
	Com_sprintf( key, sizeof(key), "char:%s:clips", name );
	if ( !trap_GetValue( (char *)&map, sizeof(map), key ) || map.count < 1 ||
	     map.count > WIRED_MAX_CLIP_BINDINGS ) return;
	// Some renderers try other extensions when body.iqm is absent.
	// Use the returned handle's metadata, not the requested suffix.
	if ( ci->iqmModel && count <= 0 ) {
		mdlAnimRange_t range;
		if ( !trap_R_GetMDLAnimations( ci->bodyModel, &range, 1 ) ) return;
	}
	body->sourceFrames = count <= 0;
	for ( int i = 0; i < map.count; ++i ) {
		const wired_clip_binding_t *src = &map.entries[i];
		int code;
		for ( code = 0; code < MANIM_COUNT; ++code )
			if ( !Q_stricmp( actions[code], src->action ) ) break;
		if ( code == MANIM_COUNT || src->first < 0 || src->first > 65535 ||
		     src->count < 1 || src->count > 512 ) continue;
		wired_body_clip_t clip = { .code = code, .first = src->first, .count = src->count };
		animation_t *a = &clip.anim;
		a->firstFrame = src->first;
		a->numFrames = src->count;
		a->frameLerp = 100;
		if ( count > 0 ) {
			const iqmAnimInfo_t *target = wired_find_clip( list, count, src->clip );
			if ( !target ) target = wired_find_clip( list, count, src->fallback );
			if ( !target ) continue;
			a->firstFrame = target->first_frame;
			a->numFrames = target->num_frames;
			if ( target->framerate >= 1 && target->framerate <= 1000 )
				a->frameLerp = (int)(1000.0f / target->framerate);
			if ( src->marker > 0 && src->marker <= src->count && src->pose > 0 && src->pose <= a->numFrames ) {
				clip.marker = src->marker;
				clip.pose = src->pose;
			}
		} else if ( src->marker > 0 && src->marker <= src->count ) {
			// MDL already uses the authored chain's frame indices.
			clip.marker = clip.pose = src->marker;
		}
		a->initialLerp = MIN( 100, a->frameLerp );
		if ( code == MANIM_STAND || code == MANIM_RUN || code == MANIM_WALK ) a->loopFrames = a->numFrames;
		body->clips[body->count++] = clip;
	}
}

// Map the two spans on either side of the authored marker separately.
// Only sample poses here. Sounds, muzzle flashes and damage come from gamesv.
static int wired_body_pose( const wired_body_clip_t *clip, int frame ) {
	int from = 0, to = clip->count - 1, first = 0, last = clip->anim.numFrames - 1;
	int index = frame - clip->first;
	if ( clip->marker ) {
		if ( index == clip->marker - 1 ) return clip->anim.firstFrame + clip->pose - 1;
		if ( index < clip->marker - 1 ) {
			to = clip->marker - 1;
			last = clip->pose - 1;
		} else {
			from = clip->marker - 1;
			first = clip->pose - 1;
		}
	}
	if ( to > from ) {
		long long span = (long long)(index - from) * (last - first);
		first += (int)((span + (to - from) / 2) / (to - from));
	}
	return clip->anim.firstFrame + first;
}

qboolean wired_body_frame( centity_t *cent, const wired_body_anims_t *body, int *frame, int *old, float *back ) {
	const entityState_t *es = &cent->currentState;
	int code = es->legsAnim & ~ANIM_TOGGLEBIT;
	qboolean timed = es->time2 > 0 && (code == MANIM_ATTACK || code == MANIM_STAND || code == MANIM_PAIN || code == MANIM_DEATH ||
	                 ((code == MANIM_RUN || code == MANIM_WALK) && es->pos.trDuration == 100));
	const wired_body_clip_t *local = NULL, *idle = NULL;
	if ( !body->count ) return qfalse;
	// MDL indices already address every source variant directly.
	if ( body->sourceFrames && timed && (code == MANIM_PAIN || code == MANIM_DEATH) )
		return wired_source_frame( es, es->time, frame, old, back );
	for ( int i = 0; i < body->count; ++i ) {
		const wired_body_clip_t *clip = &body->clips[i];
		if ( clip->code == MANIM_STAND ) idle = clip;
		if ( clip->code != code ) continue;
		if ( !timed ) { local = clip; break; }
		if ( es->frame < clip->first || es->frame >= clip->first + clip->count ) {
			// A rig with one pain or death clip still needs the matching
			// action when the server selects an alternate source chain.
			if ( !local && (code == MANIM_PAIN || code == MANIM_DEATH) ) local = clip;
			continue;
		}
		// The server dispatches contact at the start of this tick. Sample
		// forward inside the authored attack, never across a refire boundary.
		if ( code == MANIM_ATTACK && (body->sourceFrames || clip->marker) ) {
			int from = wired_body_pose( clip, es->frame );
			int to = wired_body_pose( clip, MIN(es->frame + 1, clip->first + clip->count - 1) );
			// A non-linear MDL sequence can reverse or repeat a pose.
			if ( body->sourceFrames && (es->generic1 & WIRED_NEXT_POSE) &&
			     (unsigned)es->torsoAnim < clip->count ) {
				*old = from;
				*frame = clip->first + es->torsoAnim;
				*back = 1 - Com_Clamp( 0, 1, (cg.time - es->time) / 100.0f );
				cent->pe.legs.animation = NULL;
				return qtrue;
			}
			float offset = (to - from) * Com_Clamp( 0, 1, (cg.time - es->time) / 100.0f );
			*old = from + (int)offset;
			*frame = MIN( to, *old + 1 );
			*back = 1 - (offset - (int)offset);
			cent->pe.legs.animation = NULL;
			return qtrue;
		}
		int prev = es->time2 - 1;
		int start = code == MANIM_RUN || code == MANIM_WALK ? es->pos.trTime : es->time;
		*frame = wired_body_pose( clip, es->frame );
		*old = prev >= clip->first && prev < clip->first + clip->count ? wired_body_pose( clip, prev ) : *frame;
		*back = 1.0f - Com_Clamp( 0, 1, (cg.time - start) / 100.0f );
		// A longer IQM clip can span several poses in a single source tick.
		// Interpolate adjacent poses without walking backwards across a loop.
		if ( *frame - *old > 1 && prev + 1 == es->frame ) {
			float offset = (1.0f - *back) * (*frame - *old);
			int whole = (int)offset;
			*old += whole;
			*frame = *old < *frame ? *old + 1 : *old;
			*back = 1.0f - (offset - whole);
		}
		cent->pe.legs.animation = NULL;
		return qtrue;
	}
	if ( !local ) local = idle;
	if ( !local ) {
		*frame = *old = 0;
		*back = 0;
		return qtrue;
	}
	lerpFrame_t *lf = &cent->pe.legs;
	if ( lf->animation != &local->anim ) lf->animation = NULL;
	CG_RunMonsterLerpFrame( lf, &local->anim, local->code | (es->legsAnim & ANIM_TOGGLEBIT) );
	*frame = lf->frame;
	*old = lf->oldFrame;
	*back = lf->backlerp;
	return qtrue;
}

// Segmented rigs bake three disjoint joint masks into their weighted meshes.
// The lower clip owns tag_torso, the upper clip owns tag_head. Only socket
// rotations are additive, so aiming and flinching cannot move the root.
static void wired_sample_part( refEntity_t *part, const animation_t *a, int elapsed, qboolean loop ) {
	if ( !a->numFrames ) return;
	int step = MAX( a->frameLerp, 1 );
	int tick = elapsed / step;
	part->oldframe = a->firstFrame + (loop ? tick % a->numFrames : MIN( tick, a->numFrames - 1 ));
	part->frame = a->firstFrame + (loop ? (tick + 1) % a->numFrames : MIN( tick + 1, a->numFrames - 1 ));
	part->backlerp = 1.0f - (float)(elapsed % step) / step;
}

static int wired_layer_age( float stamp ) {
	float age = (float)cg.time - stamp;
	return stamp > 0 && age >= 0 && age < 60000 ? (int)age : -1;
}

// Only select an exact action here. The generic idle fallback would hide
// the rig's built-in attack, leap or death when a Lua binding is missing.
static qboolean wired_bound_part( centity_t *cent, const wired_body_anims_t *anims, refEntity_t *part ) {
	const entityState_t *s = &cent->currentState;
	int code = s->legsAnim & ~ANIM_TOGGLEBIT;
	for ( int i = 0; i < anims->count; ++i ) {
		const wired_body_clip_t *clip = &anims->clips[i];
		if ( clip->code != code ) continue;
		if ( code != MANIM_DEATH && (!s->time2 || s->frame < clip->first ||
		     s->frame >= clip->first + clip->count) ) continue;
		return wired_body_frame( cent, anims, &part->frame, &part->oldframe, &part->backlerp );
	}
	return qfalse;
}

// Only the snapshot may move the actor. Retain authored crouch / bob,
// but remove duplicate horizontal travel even during a full-body leap.
void wired_clip_root( qhandle_t model, int oldFrame, int frame, float backlerp,
		vec3_t axis[3], vec3_t origin ) {
	orientation_t root;
	if ( trap_R_LerpTag( &root, model, oldFrame, frame, 1 - backlerp, "ik_root" ) ) {
		for ( int i = 0; i < 2; ++i ) VectorMA( origin, -root.origin[i], axis[i], origin );
	}
}

// Lean into the authored contact and unwind during recovery. Limit the
// cosmetic reach against nearby solids without displacing the actor.
static float wired_attack_lean( const centity_t *cent, const wired_body_anims_t *anims, const vec3_t forward ) {
	const entityState_t *s = &cent->currentState;
	if ( !s->time2 ) return 0;
	for ( int i = 0; i < anims->count; ++i ) {
		const wired_body_clip_t *clip = &anims->clips[i];
		int frame = s->frame - clip->first;
		if ( clip->code != MANIM_ATTACK || !clip->marker || frame < 0 || frame >= clip->count ) continue;
		float tick = frame + Com_Clamp( 0, 1, (cg.time - s->time) / 100.0f );
		int contact = clip->marker - 1;
		float weight = tick < contact ? tick / contact : (clip->count - tick) / (clip->count - contact);
		const vec3_t mins = {-4,-4,-4}, maxs = {4,4,4};
		vec3_t start, end;
		trace_t tr;
		VectorCopy( cent->lerpOrigin, start );
		start[2] += 8;
		float radius = s->solid & 255;
		VectorMA( start, radius + 6, forward, end );
		CG_Trace( &tr, start, mins, maxs, end, s->number, MASK_SOLID );
		if ( tr.startsolid || tr.allsolid ) return 0;
		float clearance = (radius + 6) * tr.fraction - radius;
		return 8 * weight * Com_Clamp( 0, 1, clearance / 6 );
	}
	return 0;
}

qboolean wired_creature_layers( centity_t *cent, const clientInfo_t *ci, const wired_body_anims_t *anims,
		refEntity_t *legs, refEntity_t *torso, refEntity_t *head ) {
	const entityState_t *s = &cent->currentState;
	const animation_t *a = ci->animations;
	const int code = s->legsAnim & ~ANIM_TOGGLEBIT;
	const int leap = wired_layer_age( s->origin2[WIRED_LEAP_AT] );
	const int shot = wired_layer_age( s->origin2[WIRED_SHOT_AT] );
	const int hurt = wired_layer_age( s->origin2[WIRED_HURT_AT] );
	const qboolean dead = code == MANIM_DEATH || (s->eFlags & EF_DEAD);
	AnglesToAxis( cent->lerpAngles, legs->axis );
	if ( dead || leap >= 0 ) {
		cent->feet = (wired_feet_t){0};
		// The full rig takes over, even when a reaction or reload is pending.
		if ( code == (dead ? MANIM_DEATH : MANIM_ATTACK) && wired_bound_part( cent, anims, legs ) )
			return qfalse;
		if ( dead ) {
			lerpFrame_t *lf = &cent->pe.legs;
			if ( lf->animation != &a[BOTH_DEATH1] ) lf->animation = NULL;
			CG_RunMonsterLerpFrame( lf, &a[BOTH_DEATH1], BOTH_DEATH1 | (s->legsAnim & ANIM_TOGGLEBIT) );
			legs->frame = lf->frame;
			legs->oldframe = lf->oldFrame;
			legs->backlerp = lf->backlerp;
		} else {
			wired_sample_part( legs, &a[a[LEGS_JUMP].numFrames ? LEGS_JUMP : LEGS_IDLE], leap, qfalse );
		}
		return qfalse;
	}
	cent->pe.legs.animation = NULL;
	const qboolean moving = code == MANIM_WALK || code == MANIM_RUN;
	int gait = code == MANIM_RUN ? LEGS_RUN : moving ? LEGS_WALK : LEGS_IDLE;
	int crouch = moving ? LEGS_WALKCR : LEGS_IDLECR;
	if ( (s->generic1 & WIRED_CROUCH) && a[crouch].numFrames ) gait = crouch;
	if ( !a[gait].numFrames ) gait = moving ? LEGS_RUN : LEGS_IDLE;
	if ( !moving || gait == crouch || s->pos.trDuration != 100 || !wired_bound_part( cent, anims, legs ) )
		wired_sample_part( legs, &a[gait], MAX( 0, cg.time ), qtrue );

	// A shot starts a short recovery, followed by lower / raise on rigs
	// without a dedicated reload. Sample both phases from one server clock.
	int upper = TORSO_STAND, elapsed = MAX( 0, cg.time );
	if ( code == MANIM_ATTACK && (shot < 0 || shot < 200) ) {
		upper = TORSO_ATTACK;
		elapsed = shot < 0 ? 0 : shot;
	} else if ( shot >= 200 && anims->reload.numFrames ) {
		if ( shot - 200 < anims->reload.numFrames * anims->reload.frameLerp ) {
			wired_sample_part( torso, &anims->reload, shot - 200, qfalse );
			upper = -1;
		}
	} else if ( shot >= 200 && a[TORSO_DROP].numFrames && a[TORSO_RAISE].numFrames ) {
		int down = a[TORSO_DROP].numFrames * a[TORSO_DROP].frameLerp;
		int up = a[TORSO_RAISE].numFrames * a[TORSO_RAISE].frameLerp;
		if ( shot < 200 + down + up ) {
			upper = shot < 200 + down ? TORSO_DROP : TORSO_RAISE;
			elapsed = shot - 200 - (upper == TORSO_RAISE ? down : 0);
		}
	}
	if ( upper >= 0 && !(upper == TORSO_ATTACK && wired_bound_part( cent, anims, torso )) ) {
		if ( !a[upper].numFrames ) upper = TORSO_STAND;
		if ( !a[upper].numFrames ) return qfalse;
		wired_sample_part( torso, &a[upper], elapsed, upper == TORSO_STAND );
	}

	vec3_t aim = {0}, look = {0};
	if ( s->generic1 & WIRED_LOOK ) {
		for ( int i = 0; i < 2; ++i ) {
			float limit = i == YAW ? 70 : 45;
			float delta = Com_Clamp( -limit, limit, AngleNormalize180( s->angles2[i] - cent->lerpAngles[i] ) );
			aim[i] = delta * 0.4f;
			look[i] = delta - aim[i];
		}
	}
	if ( code == MANIM_ATTACK ) aim[PITCH] += wired_attack_lean( cent, anims, legs->axis[0] );
	if ( hurt >= 0 && hurt < 240 ) {
		float weight = hurt < 40 ? hurt / 40.0f : (240 - hurt) / 200.0f;
		aim[PITCH] -= 12 * weight;
		aim[ROLL] += 6 * weight;
	}
	AnglesToAxis( aim, torso->axis );
	AnglesToAxis( look, head->axis );
	return qtrue;
}
#endif
