// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// ── Character skin registry ───────────────────────────────────────────────
// Stores both renderer-facing handles (cmSkin_t) and raw paths needed for
// re-registration after vid_restart.  Path strings are kept so that
// CL_Characters_RegisterShaders() can call re.RegisterShader() fresh each time.

#define MAX_CHARACTER_SKINS 1024

typedef struct {
	// Renderer-facing skin (handles resolved after renderer init).
	cmSkin_t skin;
	// Path strings for re-registration.
	char fallbackPath[MAX_QPATH];
	struct {
		char path[MAX_QPATH];
	} overridePaths[CM_MAX_SURFACE_OVERRIDES];
} clSkinEntry_t;

// Engine-internal parsed skin (path strings only, pre-registration).
typedef struct {
	char name[CM_SKIN_NAME_LEN];
	int  paintable;
	int  singlePath;
	char fallback[MAX_QPATH];
	int  overrideCount;
	struct {
		char surface[CM_SURFACE_NAME_LEN];
		char path[MAX_QPATH];
	} overrides[CM_MAX_SURFACE_OVERRIDES];
} clParsedSkin_t;

static clSkinEntry_t s_characterSkins[MAX_CHARACTER_SKINS];
static int           s_characterSkinCount;


#define CL_MAX_CHARACTERS 128

static clCharacterEntry_t  s_clCharacters[CL_MAX_CHARACTERS];
static int                 s_clCharacterCount;
static unsigned int        s_clCharacterGeneration = 1;
static void CL_Characters_BumpGeneration( void ) {
	s_clCharacterGeneration++;
	if ( s_clCharacterGeneration == 0 ) s_clCharacterGeneration = 1;
}

#ifndef WIRED_CHARACTER_COOK
/* Re-register shader handles for all skins (called after vid_restart). */
void CL_Characters_RegisterShaders( void ) {
	int i, j;
	for ( i = 0; i < s_characterSkinCount; i++ ) {
		clSkinEntry_t *entry = &s_characterSkins[i];
		if ( entry->skin.singlePath ) {
			if ( entry->fallbackPath[0] )
				entry->skin.fallbackShader = re.RegisterShaderLightMap( entry->fallbackPath, LIGHTMAP_NONE );
			Com_Log( SEV_DEBUG, LOG_CH(ch_client), "name=%s path=%s -> shader=%d\n",
				entry->skin.name, entry->fallbackPath, entry->skin.fallbackShader );
		} else {
			for ( j = 0; j < entry->skin.overrideCount; j++ ) {
				if ( entry->overridePaths[j].path[0] )
					entry->skin.overrides[j].shader =
						re.RegisterShaderLightMap( entry->overridePaths[j].path, LIGHTMAP_NONE );
			}
		}
	}
}

/* Look up a skin by handle.  Returns NULL for invalid handles. */
const cmSkin_t *CL_GetCharacterSkin( qhandle_t handle ) {
	if ( handle < 1 || handle > s_characterSkinCount )
		return NULL;
	return &s_characterSkins[handle - 1].skin;
}

// Try to register a character icon shader. Looks under characters/{name}/icon_{skinname}.<ext>
// for each skin in the manifest, in skin-list order, taking the first that resolves.
// Returns 0 if none found.
static qhandle_t CL_Characters_TryIconCandidates( const clCharacterEntry_t *entry ) {
	static const char * const exts[] = { "png", "tga", "jpg" };
	const characterManifest_t *mf = &entry->manifest;
	char tryPath[MAX_QPATH];
	int s, e;

	if ( mf->iconPath[0] ) {
		qhandle_t h = re.RegisterShaderNoMip( mf->iconPath );
		if ( h ) return h;
	}
	for ( s = 0; s < mf->numSkins; s++ ) {
		for ( e = 0; e < (int)( sizeof( exts ) / sizeof( exts[0] ) ); e++ ) {
			Com_sprintf( tryPath, sizeof( tryPath ), "%smodels/icon_%s.%s",
				mf->charRoot, mf->skins[s].name, exts[e] );
			qhandle_t h = re.RegisterShaderNoMip( tryPath );
			if ( h ) return h;
			Com_sprintf( tryPath, sizeof( tryPath ), "%sicon_%s.%s",
				mf->charRoot, mf->skins[s].name, exts[e] );
			h = re.RegisterShaderNoMip( tryPath );
			if ( h ) return h;
		}
	}
	return 0;
}

// Called after renderer is initialized so icon shaders and skin shaders can be registered.
void CL_Characters_RegisterIcons( void ) {
	int i;
	/* Renderer registration invalidates cached preview and icon handles. */
	CL_Characters_BumpGeneration();
	CL_Characters_RegisterShaders();
	for ( i = 0; i < s_clCharacterCount; i++ ) {
		if ( !s_clCharacters[i].loaded ) continue;

		s_clCharacters[i].iconHandle = CL_Characters_TryIconCandidates( &s_clCharacters[i] );
		// Icons are a player-selection requirement, not a creature-runtime
		// requirement. Non-selectable NPC manifests intentionally omit them.
		if ( !s_clCharacters[i].iconHandle && s_clCharacters[i].selectable ) {
			COM_WARN( LOG_CH(ch_client),
				"CL_Characters: '%s' has no icon — looked for %sicon_<skin>.{png,tga,jpg} in %d skin slot(s)\n",
				s_clCharacters[i].dirname,
				s_clCharacters[i].manifest.charRoot,
				s_clCharacters[i].manifest.numSkins );
		}
	}
}

// ── Access API ────────────────────────────────────────────────────────────────

const characterManifest_t *CL_Characters_Get( const char *dirname ) {
	int i;
	for ( i = 0; i < s_clCharacterCount; i++ ) {
		if ( s_clCharacters[i].loaded && !Q_stricmp( s_clCharacters[i].dirname, dirname ) )
			return &s_clCharacters[i].manifest;
	}
	return NULL;
}

int CL_Characters_Count( void ) {
	return s_clCharacterCount;
}

const clCharacterEntry_t *CL_Characters_At( int index ) {
	if ( index < 0 || index >= s_clCharacterCount ) return NULL;
	return &s_clCharacters[index];
}

qboolean CL_Characters_IsBotEligible( const char *dirname ) {
	for ( int i = 0; i < s_clCharacterCount; i++ ) {
		if ( s_clCharacters[i].loaded && s_clCharacters[i].botEligible
		  && !Q_stricmp( s_clCharacters[i].dirname, dirname ) ) return qtrue;
	}
	return qfalse;
}

unsigned int CL_Characters_Generation( void ) {
	return s_clCharacterGeneration;
}

// ── Selectable-only view ──────────────────────────────────────────────────────
//
// The player character-select feeder must enumerate only selectable characters
// (creatures are spawnable-by-name but hidden here). Exposing a subset count +
// a subset-index lookup keeps the feeder's count and its per-item lookups in the
// SAME index space by construction — there is no raw registry index for the
// feeder to leak. Non-select consumers (render/spawn load-by-name via
// CL_Characters_Get / CL_Characters_GetManifest) are untouched and still see
// every character.

int CL_Characters_SelectableCount( void ) {
	int i, n = 0;
	for ( i = 0; i < s_clCharacterCount; i++ ) {
		if ( s_clCharacters[i].loaded && s_clCharacters[i].selectable ) n++;
	}
	return n;
}

const clCharacterEntry_t *CL_Characters_SelectableAt( int index ) {
	int i, n = 0;
	if ( index < 0 ) return NULL;
	for ( i = 0; i < s_clCharacterCount; i++ ) {
		if ( !s_clCharacters[i].loaded || !s_clCharacters[i].selectable ) continue;
		if ( n == index ) return &s_clCharacters[i];
		n++;
	}
	return NULL;
}

// ── Legacy trap entry point ───────────────────────────────────────────────────
//
// CL_GetValue("char:{name}") → serialises registry entry into characterManifest_t buf.
// No Lua is invoked at call time; this is a pure registry lookup.

qboolean CL_Characters_GetManifest( const char *charName, char *buf, int bufSize ) {
	int i;

	const char *suffix = strchr( charName, ':' );
	if ( suffix && !strcmp( suffix, ":clips" ) ) {
		size_t len = suffix - charName;
		if ( !len || len >= MAX_QPATH || bufSize < (int)sizeof(wired_clip_map_t) ) return qfalse;
		for ( i = 0; i < s_clCharacterCount; ++i ) {
			const clCharacterEntry_t *entry = &s_clCharacters[i];
			if ( entry->loaded && strlen( entry->dirname ) == len && !Q_stricmpn( entry->dirname, charName, len ) ) {
				memcpy( buf, &entry->clips, sizeof(entry->clips) );
				return entry->clips.count > 0;
			}
		}
		return qfalse;
	}
	if ( bufSize < (int)sizeof( characterManifest_t ) ) {
		COM_ERROR( LOG_CH(ch_client), "CL_Characters: buffer too small for '%s' "
			"(need %d, got %d)\n", charName, (int)sizeof(characterManifest_t), bufSize );
		return qfalse;
	}

	for ( i = 0; i < s_clCharacterCount; i++ ) {
		if ( s_clCharacters[i].loaded && !Q_stricmp( s_clCharacters[i].dirname, charName ) ) {
			memcpy( buf, &s_clCharacters[i].manifest, sizeof( characterManifest_t ) );
			return qtrue;
		}
	}

	COM_WARN( LOG_CH(ch_client), "CL_Characters: '%s' not found in registry\n", charName );
	return qfalse;
}

#endif
