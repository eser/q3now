// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
cg_characters.c — cgame-side character manifest loading.

CG_LoadCharacter() asks the engine for a serialized characterManifest_t via
trap_GetValue("char:{name}", ...), then registers all models/skins/sounds/
animations into the supplied clientInfo_t.
===========================================================================
*/

#include "cg_local.h"
#include "cg_public.h"
LOG_DECLARE_CHANNEL( ch_cgame, "cgame" );

// ── Warn-once dedup (replaces per-clientInfo_t soundMissingWarnedMask) ──────
// djb2-based hash set. Collisions silently suppress a duplicate; acceptable.
#define MISS_WARN_MAX 512
static unsigned int s_missWarnHashes[MISS_WARN_MAX];
static int          s_missWarnCount;

static qboolean MissWarnOnce( const char *a, const char *b ) {
	unsigned int h = 5381;
	const char  *p;
	int          i;
	for ( p = a; *p; p++ ) h = (h << 5) + h + (unsigned char)*p;
	h = (h << 5) + h; /* separator */
	for ( p = b; *p; p++ ) h = (h << 5) + h + (unsigned char)*p;
	for ( i = 0; i < s_missWarnCount; i++ )
		if ( s_missWarnHashes[i] == h ) return qfalse;
	if ( s_missWarnCount < MISS_WARN_MAX )
		s_missWarnHashes[s_missWarnCount++] = h;
	return qtrue;
}

// Sound slot names — order matches CSOUND_* defines in cg_public.h
static const char *s_soundSlotName[CM_SOUND_SLOTS] = {
	"death1", "death2", "death3", "jump1",
	"pain25", "pain50", "pain75", "pain100",
	"falling1", "gasp1", "drown1", "fall1", "taunt1",
};

// ── CG_LoadCharacter ──────────────────────────────────────────────────────

/*
====================
CG_LoadCharacter

Attempts to load the character named charName (directory name, e.g. "visor").
Fills *ci with registered models, skins, sounds, animations, and metadata.
Returns qtrue on success; caller must fall back to legacy CG_RegisterClientModelname
on failure.
====================
*/
qboolean CG_LoadCharacter( clientInfo_t *ci, const char *charName ) {
	characterManifest_t mf;
	char key[64];
	int i;

	memset( &mf, 0, sizeof( mf ) );
	Com_sprintf( key, sizeof( key ), "char:%s", charName );
	if ( !trap_GetValue( (char *)&mf, sizeof( mf ), key ) ) {
		return qfalse;
	}

	// The optional IQM must preserve the manifest's fallback parts.
#if FEAT_IQM
	ci->bodyModel = ci->bodyShader = ci->bodySkin = 0;
	ci->iqmSegmented = qfalse;
	ci->iqmFootRig = qfalse;
	ci->iqmPaintable = qfalse;
	ci->iqmModel = qfalse;
	// A sole <character>_natural part opts into the segmented IQM contract.
	// Visor additionally supports an optional IQM over its legacy MD3 manifest.
	char naturalPart[MAX_QPATH];
	Com_sprintf( naturalPart, sizeof( naturalPart ), "%s_natural", charName );
	const qboolean natural = mf.partCount == 1 && !Q_stricmp( mf.partNames[0], naturalPart );
	const qboolean visor = !Q_stricmp( charName, "visor" );
	if ( natural || visor ) {
		ci->headModel = ci->torsoModel = ci->legsModel = 0;
		memset( ci->animations, 0, sizeof( ci->animations ) );
		if ( natural || cg_visorIQM.integer ) {
			char path[MAX_VFS_PATH];
			if ( natural ) {
				Com_sprintf( path, sizeof( path ), "%s.iqm", mf.partPaths[0] );
			} else {
				Q_strncpyz( path, "characters/visor/models/visor_natural.iqm", sizeof( path ) );
			}
			ci->bodyModel = trap_R_RegisterModel( path );
			if ( ci->bodyModel && CG_ParseIQMAnimations( charName, ci )
					&& ci->animations[LEGS_IDLE].numFrames && ci->animations[LEGS_RUN].numFrames ) {
				ci->iqmModel = qtrue;
				ci->iqmSegmented = qtrue;
				orientation_t root;
				ci->iqmFootRig = trap_R_LerpTag( &root, ci->bodyModel, 0, 0, 0, "ik_root" ) != 0;
				ci->legsModel = ci->torsoModel = ci->headModel = ci->bodyModel;
				mf.partCount = 0;
			} else {
				ci->bodyModel = 0;
				if ( natural ) {
					Com_Log( SEV_WARN, LOG_CH(ch_cgame), "Missing or invalid segmented IQM: %s\n", path );
					return qfalse;
				}
			}
		}
		Com_Log( SEV_INFO, LOG_CH(ch_cgame), "%s model: %s\n",
			visor ? "Visor" : charName, ci->iqmModel ? "IQM Natural" : "MD3" );
	}
#endif
	// ── Model parts ──────────────────────────────────────────────────────────
	// Each part entry in mf.partPaths is a path prefix without extension.
	// Try {path}.iqm first (IQM single-mesh), then .md3, then .mdl (a Q1 model —
	// the loader returns it MD3-shaped, so it renders through the same single-mesh
	// path as .iqm; only the anim source differs, and that is not our concern here).
	for ( i = 0; i < mf.partCount; i++ ) {
		const char *pname = mf.partNames[i];
		const char *prefix = mf.partPaths[i];
		qhandle_t handle = 0;
		qboolean  isIQM  = qfalse;

		// Try IQM first.
		char tryPath[MAX_VFS_PATH];
		Com_sprintf( tryPath, sizeof(tryPath), "%s.iqm", prefix );
		handle = trap_R_RegisterModel( tryPath );
		if ( handle ) isIQM = qtrue;

		if ( !handle ) {
			Com_sprintf( tryPath, sizeof(tryPath), "%s.md3", prefix );
			handle = trap_R_RegisterModel( tryPath );
		}

		if ( !handle ) {
			// Q1 single-mesh model — trap_R_RegisterModel is extension-agnostic and
			// returns it MD3-shaped (a Q1 monster body loads with no mesh conversion).
			Com_sprintf( tryPath, sizeof(tryPath), "%s.mdl", prefix );
			handle = trap_R_RegisterModel( tryPath );
		}

		if ( !handle ) {
			Com_Log( SEV_WARN, LOG_CH(ch_cgame), "CG_LoadCharacter: '%s' part '%s' not found (tried .iqm/.md3/.mdl)\n",
				charName, pname );
			// Non-fatal for non-body parts; fatal for the primary mesh.
			if ( !Q_stricmp( pname, "lower" ) || !Q_stricmp( pname, "legs" ) ||
				 !Q_stricmp( pname, "body"  ) ) {
				return qfalse;
			}
			continue;
		}

		// Map part name → clientInfo_t slot(s).
		if ( !Q_stricmp( pname, "head" ) ) {
			ci->headModel = handle;
		} else if ( !Q_stricmp( pname, "upper" ) || !Q_stricmp( pname, "torso" ) ) {
			ci->torsoModel = handle;
		} else if ( !Q_stricmp( pname, "lower" ) || !Q_stricmp( pname, "legs" ) ) {
			ci->legsModel = handle;
		} else if ( !Q_stricmp( pname, "body" ) ) {
			// Shared single-mesh body: assign to both torso and legs slots, and set
			// bodyModel — the render gate keys on bodyModel so ANY single-mesh body
			// (.iqm or MD3-shaped .mdl) draws through the single-mesh core. iqmModel
			// stays IQM-only (it gates IQM-specific concerns like embedded-anim skins).
			ci->torsoModel = handle;
			ci->legsModel  = handle;
#if FEAT_IQM
			ci->bodyModel = handle;
			if ( isIQM ) {
				ci->iqmModel = qtrue;
			}
#endif
		} else {
			Com_Log( SEV_WARN, LOG_CH(ch_cgame), "CG_LoadCharacter: '%s' unknown part name '%s' (ignored)\n",
				charName, pname );
		}
	}

	// Require at least a legs/torso model.
	if ( !ci->legsModel && !ci->torsoModel ) {
		Com_Log( SEV_WARN, LOG_CH(ch_cgame), "CG_LoadCharacter: '%s' no usable body model found\n", charName );
		return qfalse;
	}
	// Fall back: if only one of torso/legs was loaded, share the handle.
	if ( ci->legsModel  && !ci->torsoModel ) ci->torsoModel = ci->legsModel;
	if ( ci->torsoModel && !ci->legsModel  ) ci->legsModel  = ci->torsoModel;
	// Head falls back to torso if absent.
	if ( !ci->headModel ) ci->headModel = ci->torsoModel;

	ci->modelIcon = trap_R_RegisterShaderNoMip( mf.iconPath );

	// ── Skin ────────────────────────────────────────────────────────────────
	// Prefer the requested skin outside team play. In team games select a
	// paintable atlas, keeping MD3 surface overrides separate from IQM masks.
	if ( mf.numSkins > 0 ) {
		const qboolean teamPlay = cgs.gametypeIsTeamGame && ci->team != TEAM_FREE && ci->team != TEAM_SPECTATOR;
		int requested = -1, fallback = 0, paintable = -1;
		for ( i = 0; i < mf.numSkins; i++ ) {
			const cmManifestSkin_t *skin = &mf.skins[i];
			qboolean useMask = qfalse;
			if ( !Q_stricmp( skin->name, "default" ) ) fallback = i;
			if ( skin->paintable && !Q_stricmp( skin->name, "neutral" ) ) {
#if FEAT_IQM
				useMask = ci->iqmSegmented;
#endif
				if ( !useMask ) continue;
			}
			if ( !Q_stricmp( skin->name, ci->skinName ) ) requested = i;
			if ( skin->paintable && (paintable < 0 || useMask) ) paintable = i;
		}
		int chosen = requested >= 0 ? requested : fallback;
		if ( teamPlay && paintable >= 0 ) {
			if ( !mf.skins[chosen].paintable || !Q_stricmp( mf.skins[paintable].name, "neutral" ) )
				chosen = paintable;
		} else if ( teamPlay ) {
			// No paintable skins — warn once per character.
			static char warnedChars[CM_MAX_SKINS][64];
			static int  warnedCount;
			qboolean already = qfalse;
			int w;
			for ( w = 0; w < warnedCount; w++ ) {
				if ( !Q_stricmp( warnedChars[w], charName ) ) { already = qtrue; break; }
			}
			if ( !already && warnedCount < CM_MAX_SKINS ) {
				Com_Log( SEV_WARN, LOG_CH(ch_cgame), "Warning: character '%s' has no paintable skin; using non-tinted default in team play\n", charName );
				Q_strncpyz( warnedChars[warnedCount++], charName, sizeof( warnedChars[0] ) );
			}
		}
		const cmManifestSkin_t *sk = &mf.skins[chosen];
		ci->skinHandle = sk->skinHandle;
#if FEAT_IQM
		if ( ci->iqmSegmented ) {
			// The natural default lives in the IQM. Alternate skins use the
			// manifest's single-atlas override, including on full-body clips.
			if ( !Q_stricmp( sk->name, "default" ) ) ci->skinHandle = 0;
			ci->iqmPaintable = sk->paintable && ci->skinHandle != 0;
			Com_Log( SEV_INFO, LOG_CH(ch_cgame), "IQM %s skin %s handle %d\n",
				charName, sk->name, ci->skinHandle );
		}
#endif
	}
	// If no skins defined, MD3-embedded default textures apply — no error.

	// ── Head offset ─────────────────────────────────────────────────────────
	for ( i = 0; i < 3; i++ ) {
		ci->headOffset[i] = mf.headOffset[i];
	}

	// ── Animations ──────────────────────────────────────────────────────────
	// A manifest-selected IQM body remains authoritative for its embedded named
	// animations.  The manifest table is an MD3/legacy fallback; copying it over
	// an IQM body produces frame indices outside the IQM palette frame range.
#if FEAT_IQM
	if ( !ci->iqmModel || ( mf.partCount && !CG_ParseIQMAnimations( charName, ci ) ) )
#endif
		memcpy( ci->animations, mf.animations, sizeof( ci->animations ) );

	ci->newAnims = qfalse;
	if ( ci->torsoModel ) {
		orientation_t tag;
		if ( trap_R_LerpTag( &tag, ci->torsoModel, 0, 0, 1, "tag_flag" ) ) {
			ci->newAnims = qtrue;
		}
	}

	// ── Sounds ──────────────────────────────────────────────────────────────
	// Fallback chain: character → archetype → _base (hard fail + warning if all miss)
	const char *archetype = mf.archetypeName;   // guaranteed non-empty: validator enforces this
	for ( i = 0; i < CM_SOUND_SLOTS && i < MAX_CUSTOM_SOUNDS; i++ ) {
		ci->sounds[i] = 0;
		if ( mf.soundPaths[i][0] ) {
			ci->sounds[i] = trap_S_RegisterSound( mf.soundPaths[i], qfalse );
		}
		if ( !ci->sounds[i] ) {
			// Archetype fallback
			ci->sounds[i] = trap_S_RegisterSound(
				va( "characters/_archetypes/%s/sounds/%s.opus", archetype, s_soundSlotName[i] ),
				qfalse );
		}
		if ( !ci->sounds[i] ) {
			// _base fallback  [Fix A]
			ci->sounds[i] = trap_S_RegisterSound(
				va( "characters/_archetypes/_base/sounds/%s.opus", s_soundSlotName[i] ), qfalse );
		}
		// Warn once per (charName, slot) if all three tiers failed
		if ( !ci->sounds[i] && MissWarnOnce( charName, s_soundSlotName[i] ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_cgame), "characters/{%s,_archetypes/%s,_archetypes/_base}/sounds/%s.opus not found, using default\n",
				charName, archetype, s_soundSlotName[i] );
		}
	}

	// ── Effects sounds ────────────────────────────────────────────────────
	// Convention: characters/{name}/sounds/{slot}.opus, archetype fallback.
	static const struct { const char *slot; size_t offset; } s_effectSlots[] = {
		{ "gib_split1", offsetof( clientInfo_t, effects.gibSound )    },
		{ "land1",      offsetof( clientInfo_t, effects.landSound )   },
		{ "water_in1",  offsetof( clientInfo_t, effects.watrInSound ) },
		{ "water_out1", offsetof( clientInfo_t, effects.watrOutSound) },
		{ "water_un1",  offsetof( clientInfo_t, effects.watrUnSound ) },
	};
	for ( i = 0; i < (int)(sizeof(s_effectSlots)/sizeof(s_effectSlots[0])); i++ ) {
		sfxHandle_t *dest = (sfxHandle_t *)( (char *)ci + s_effectSlots[i].offset );
		*dest = trap_S_RegisterSound(
			va( "characters/%s/sounds/%s.opus", charName, s_effectSlots[i].slot ), qfalse );
		if ( !*dest ) {
			*dest = trap_S_RegisterSound(
				va( "characters/_archetypes/%s/sounds/%s.opus", archetype, s_effectSlots[i].slot ),
				qfalse );
		}
		// Fix B: _base tier
		if ( !*dest ) {
			*dest = trap_S_RegisterSound(
				va( "characters/_archetypes/_base/sounds/%s.opus", s_effectSlots[i].slot ), qfalse );
		}
		// Warn once per (charName, slot) if all three tiers failed
		if ( !*dest && MissWarnOnce( charName, s_effectSlots[i].slot ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_cgame), "characters/{%s,_archetypes/%s,_archetypes/_base}/sounds/%s.opus not found, using default\n",
				charName, archetype, s_effectSlots[i].slot );
		}
	}

	// ── Footstep sounds ───────────────────────────────────────────────────
	// Convention: characters/_archetypes/{archetype}/footsteps/{type}{1,2,3,4}.opus
	// Character override: characters/{name}/footsteps/{type}{1,2,3,4}.opus
	static const char *s_footstepTypes[] = {
		"normal", "metal", "splash"
	};
	for ( int ft = 0; ft < FOOTSTEP_TOTAL; ft++ ) {
		for ( int v = 0; v < 4; v++ ) {
			// Character-level override first
			sfxHandle_t h = trap_S_RegisterSound(
				va( "characters/%s/sounds/footsteps/%s%d.opus", charName, s_footstepTypes[ft], v + 1 ),
				qfalse );
			if ( !h ) {
				h = trap_S_RegisterSound(
					va( "characters/_archetypes/%s/sounds/footsteps/%s%d.opus",
						archetype, s_footstepTypes[ft], v + 1 ), qfalse );
			}
			// Fix C: _base tier
			if ( !h ) {
				h = trap_S_RegisterSound(
					va( "characters/_archetypes/_base/sounds/footsteps/%s%d.opus",
						s_footstepTypes[ft], v + 1 ), qfalse );
			}
			// Warn once per (charName, footstepType) if all three tiers failed
			if ( !h && v == 0 && MissWarnOnce( charName, s_footstepTypes[ft] ) ) {
				Com_Log( SEV_WARN, LOG_CH(ch_cgame), "characters/{%s,_archetypes/%s,_archetypes/_base}/sounds/footsteps/%s{1,2,3,4}.opus not found, using default\n",
					charName, archetype, s_footstepTypes[ft] );
			}
			ci->footstepSounds[ft][v] = h;
		}
	}

	Com_Log( SEV_DEBUG, LOG_CH(ch_cgame),
		"CG_LoadCharacter: loaded profile=%s parts=%d legs=%d torso=%d head=%d icon=%d skin=%d\n",
		charName, mf.partCount, ci->legsModel, ci->torsoModel, ci->headModel,
		ci->modelIcon, ci->skinHandle );

	return qtrue;
}
