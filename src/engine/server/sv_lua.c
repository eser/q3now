// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "server.h"
#include "sv_lua.h"
#include "sv_entity_events.h"
#include "../qcommon/wired/core/scripting/user_vm.h"

#include "../qcommon/wired/bot_characteristics.h"

#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
LOG_DECLARE_CHANNEL( ch_server, "server" );

#define SV_WI_MAX_CHARACTERS 256
#define SV_WI_MAX_INDEX 64
#define SV_WI_MAX_ATTACKS 16
#define SV_WI_MAX_MODEL_PARTS 16

typedef struct {
	int index;
	const char *key;
} svLuaStringField_t;

typedef struct {
	int   attackIndex; // index into bg_attacklist[], resolved at load time
	float aimHeight;   // units above entity origin to aim (0=feet, 28=center mass, 56=top)
} svLuaCachedAttack_t;

// Permanent per-character record, populated once at engine start by SV_Characters_Preload.
// Lives in s_templates[] which is never cleared by SV_Lua_FreeCharacter.
typedef struct {
	qboolean inuse;
	char     name[MAX_QPATH];
	char     displayName[64];
	// Exact primary mesh selected from the merged character manifest. Cached at
	// preload time so game-side spawns never reconstruct asset paths or probe VFS.
	char     primaryModel[MAX_QPATH];
	// Collision hull from the manifest's model.bbox (a creature/monster carries its own
	// size). hasBBox is qfalse when the manifest omits it — the game then keeps its
	// default hull. Cached here so a spawn reads it without a per-spawn Lua call.
	qboolean hasBBox;
	float    bboxMins[3];
	float    bboxMaxs[3];
	// Movement mode from the manifest's top-level `movement` string ("ground"/"fly"/
	// "swim"). Empty when the manifest omits it — the game then defaults to ground.
	char     movement[16];
	// Attack mode from the manifest's top-level `attack` string ("melee"/"ranged").
	// Empty when the manifest omits it — the game then defaults to melee.
	char     attack[16];
	// Whether this character may operate world activators (press buttons, etc.) from the
	// manifest's top-level `can_activate` boolean. Tri-state so "absent" is distinct from
	// an explicit false: canActivateSet is qfalse when the manifest omits the key (the game
	// then applies its own default — a plain bot can activate), qtrue when the manifest
	// declares it, and canActivate holds the declared value.
	qboolean canActivateSet;
	qboolean canActivate;
} svLuaCharacterTemplate_t;

static qboolean SV_Lua_IsSafeModelRoot( const char *root ) {
	const char *segment;
	const char *p;

	if ( !root || !root[0] || root[0] == '/' || root[0] == '\\' ) return qfalse;
	if ( strlen( root ) >= MAX_QPATH || strstr( root, "//" ) || strchr( root, '\\' ) ) return qfalse;
	segment = root;
	for ( p = root; ; p++ ) {
		unsigned char ch = (unsigned char)*p;
		if ( ch == '/' || ch == '\0' ) {
			int length = (int)( p - segment );
			if ( length == 0 || ( length == 1 && segment[0] == '.' )
			  || ( length == 2 && segment[0] == '.' && segment[1] == '.' ) ) return qfalse;
			if ( ch == '\0' ) break;
			segment = p + 1;
			continue;
		}
		if ( ch < 32 || ch == 127 || ch == ':' || ch == '"' || ch == ';' ) return qfalse;
	}
	return qtrue;
}

static qboolean SV_Lua_ModelFileExists( const char *path ) {
	fileHandle_t f = FS_INVALID_HANDLE;
	int length = FS_FOpenFileRead( path, &f, qfalse );

	if ( length < 0 || f == FS_INVALID_HANDLE ) return qfalse;
	FS_FCloseFile( f );
	return qtrue;
}

static void SV_Lua_CachePrimaryModel( lua_State *L, int profileTableIndex,
	const char *characterName, svLuaCharacterTemplate_t *tpl ) {
	static const char * const primary[] = { "lower", "legs", "body" };
	static const char * const extensions[] = { ".iqm", ".md3", ".mdl" };
	char modelRoot[MAX_QPATH];
	char candidate[MAX_QPATH];

	if ( tpl->primaryModel[0] ) return;
	Com_sprintf( modelRoot, sizeof( modelRoot ), "characters/%s/models", characterName );

	lua_getfield( L, profileTableIndex, "model" );
	if ( !lua_istable( L, -1 ) ) {
		lua_pop( L, 1 );
		return;
	}
	int modelIdx = lua_gettop( L );

	lua_getfield( L, modelIdx, "root" );
	if ( lua_isstring( L, -1 ) && lua_tostring( L, -1 )[0] ) {
		const char *authoredRoot = lua_tostring( L, -1 );
		if ( !SV_Lua_IsSafeModelRoot( authoredRoot ) ) {
			COM_WARN( LOG_CH(ch_server), "BotLua: character '%s' has unsafe model.root\n", characterName );
			lua_pop( L, 2 );
			return;
		}
		Q_strncpyz( modelRoot, authoredRoot, sizeof( modelRoot ) );
	}
	lua_pop( L, 1 );

	lua_getfield( L, modelIdx, "parts" );
	if ( lua_istable( L, -1 ) ) {
		int partsIdx = lua_gettop( L );
		for ( int i = 1; i <= SV_WI_MAX_MODEL_PARTS && !tpl->primaryModel[0]; i++ ) {
			lua_rawgeti( L, partsIdx, i );
			if ( !lua_isstring( L, -1 ) ) {
				lua_pop( L, 1 );
				break;
			}
			const char *partName = lua_tostring( L, -1 );
			qboolean isPrimary = qfalse;
			for ( int p = 0; p < (int)( sizeof( primary ) / sizeof( primary[0] ) ); p++ ) {
				if ( !Q_stricmp( partName, primary[p] ) ) {
					isPrimary = qtrue;
					break;
				}
			}
			if ( isPrimary ) {
				for ( int e = 0; e < (int)( sizeof( extensions ) / sizeof( extensions[0] ) ); e++ ) {
					Com_sprintf( candidate, sizeof( candidate ), "%s/%s%s", modelRoot, partName, extensions[e] );
					if ( SV_Lua_ModelFileExists( candidate ) ) {
						Q_strncpyz( tpl->primaryModel, candidate, sizeof( tpl->primaryModel ) );
						break;
					}
				}
			}
			lua_pop( L, 1 );
		}
	}
	lua_pop( L, 1 );
	lua_pop( L, 1 );
}

// Per-bot-session state, allocated by SV_Lua_LoadCharacter and freed by SV_Lua_FreeCharacter.
// May have multiple live instances for the same character (different skill levels).
typedef struct {
	qboolean inuse;
	int      templateIdx;   // index into s_templates[]
	char     name[MAX_QPATH];
	float    skillNormalized;
	int      profileRef;
	int      botRef;
	qboolean hasDecideFn;
	char     stringValues[SV_WI_MAX_INDEX][MAX_QPATH];
	float    floatValues[SV_WI_MAX_INDEX];
	qboolean floatValid[SV_WI_MAX_INDEX];
	svLuaCachedAttack_t cachedAttacks[SV_WI_MAX_ATTACKS];
	int      cachedAttackCount;
	char     displayName[64];
} svLuaCharacter_t;

typedef struct {
	qboolean bound;
	int characterHandle;
	float profileValues[WI_PROFILE_MAX];
} svLuaBotBinding_t;

// Canonical float-valued characteristic name -> CHARACTERISTIC_* index table.
// Injected into Lua as wired.characteristics at init.
// String-valued indices (0/3/21/22/23/40) and undefined gaps are excluded.
static const struct { const char *name; int index; } s_characteristicNames[] = {
	{ "attack_skill",                 CHARACTERISTIC_ATTACK_SKILL },
	{ "view_factor",                  CHARACTERISTIC_VIEW_FACTOR },
	{ "view_maxchange",               CHARACTERISTIC_VIEW_MAXCHANGE },
	{ "reaction_time",                CHARACTERISTIC_REACTIONTIME },
	{ "accuracy",                   CHARACTERISTIC_AIM_ACCURACY },
	{ "accuracy_machinegun",        CHARACTERISTIC_AIM_ACCURACY_MACHINEGUN },
	{ "accuracy_shotgun",           CHARACTERISTIC_AIM_ACCURACY_SHOTGUN },
	{ "accuracy_rocket_launcher",   CHARACTERISTIC_AIM_ACCURACY_ROCKETLAUNCHER },
	{ "accuracy_grenade_launcher",  CHARACTERISTIC_AIM_ACCURACY_GRENADELAUNCHER },
	{ "accuracy_lightning_gun",     CHARACTERISTIC_AIM_ACCURACY_LIGHTNING },
	{ "accuracy_plasma_rifle",      CHARACTERISTIC_AIM_ACCURACY_PLASMAGUN },
	{ "accuracy_railgun",           CHARACTERISTIC_AIM_ACCURACY_RAILGUN },
	{ "skill",                   CHARACTERISTIC_AIM_SKILL },
	{ "skill_machinegun",        CHARACTERISTIC_AIM_SKILL_MACHINEGUN },
	{ "skill_shotgun",           CHARACTERISTIC_AIM_SKILL_SHOTGUN },
	{ "skill_grenade_launcher",  CHARACTERISTIC_AIM_SKILL_GRENADELAUNCHER },
	{ "skill_rocket_launcher",   CHARACTERISTIC_AIM_SKILL_ROCKETLAUNCHER },
	{ "skill_lightning_gun",     CHARACTERISTIC_AIM_SKILL_LIGHTNING },
	{ "skill_railgun",           CHARACTERISTIC_AIM_SKILL_RAILGUN },
	{ "skill_plasma_rifle",      CHARACTERISTIC_AIM_SKILL_PLASMAGUN },
	{ "insult",                   CHARACTERISTIC_CHAT_INSULT },
	{ "misc",                     CHARACTERISTIC_CHAT_MISC },
	{ "level_start",              CHARACTERISTIC_CHAT_STARTENDLEVEL },
	{ "game_enter",               CHARACTERISTIC_CHAT_ENTEREXITGAME },
	{ "kill",                     CHARACTERISTIC_CHAT_KILL },
	{ "death",                    CHARACTERISTIC_CHAT_DEATH },
	{ "enemy_suicide",            CHARACTERISTIC_CHAT_ENEMYSUICIDE },
	{ "hit_talking",              CHARACTERISTIC_CHAT_HITTALKING },
	{ "hit_nodeath",              CHARACTERISTIC_CHAT_HITNODEATH },
	{ "hit_nokill",               CHARACTERISTIC_CHAT_HITNOKILL },
	{ "random",                   CHARACTERISTIC_CHAT_RANDOM },
	{ "reply",                    CHARACTERISTIC_CHAT_REPLY },
	{ "grapple_user",                 CHARACTERISTIC_GRAPPLE_USER },
	{ "aggression",                   CHARACTERISTIC_AGGRESSION },
	{ "selfpreservation",             CHARACTERISTIC_SELFPRESERVATION },
	{ "vengefulness",                 CHARACTERISTIC_VENGEFULNESS },
	{ "camper",                       CHARACTERISTIC_CAMPER },
	{ "easy_fragger",                 CHARACTERISTIC_EASY_FRAGGER },
	{ "alertness",                    CHARACTERISTIC_ALERTNESS },
	{ "firethrottle",                 CHARACTERISTIC_FIRETHROTTLE },
	{ "walker",                       CHARACTERISTIC_WALKER },
	{ NULL, 0 }
};

// Per-frame error throttle: suppress duplicate errors for 10 seconds.
// Key is a cheap hash of (clientNum << 8 | methodIndex).
#define SV_WI_ERR_THROTTLE_SLOTS 64
#define SV_WI_ERR_THROTTLE_MS    10000

typedef enum {
	WI_METHOD_DECIDE = 0,
	WI_METHOD_ON_CHAT,
	WI_METHOD_COUNT
} svLuaMethodIndex_t;

typedef struct {
	int  clientNum;
	int  methodIndex;
	int  lastPrintTime;
} svLuaErrThrottle_t;

static svLuaCharacterTemplate_t s_templates[SV_WI_MAX_CHARACTERS];
static int s_numTemplates;
static svLuaCharacter_t s_characters[SV_WI_MAX_CHARACTERS];
static svLuaBotBinding_t s_bots[MAX_CLIENTS];

// ── Monster-Lua binding (parallel to s_bots) ─────────────────────────────
// The behavior-layer analog of s_bots, but a SEPARATE machine: bots are
// hard client-slot-keyed (s_bots[MAX_CLIENTS], every handler guards
// clientNum >= MAX_CLIENTS); a non-client monster has no client slot, so it
// is keyed by entityNum and sized to the entity-number range (MAX_GENTITIES,
// engine-visible via protocol.h). The bot path is never widened — this array
// and the SV_Lua_Monster* handlers below are entirely distinct, so bot
// behavior stays byte-identical. hasDecideFn caches whether the bound
// character carries a Lua decide override; when it does not, SV_Lua_MonsterDecide
// falls to the C-default (Lua is opt-in — the FPS floor).
typedef struct {
	qboolean bound;
	int characterHandle;
	qboolean hasDecideFn;
	float profileValues[WI_PROFILE_MAX];
} svLuaMonsterBinding_t;

static svLuaMonsterBinding_t s_monsters[MAX_GENTITIES];

static svLuaErrThrottle_t s_errThrottle[SV_WI_ERR_THROTTLE_SLOTS];

// Returns qtrue if this error should be printed (not yet suppressed).
// Prints once, then suppresses identical (client, method) pairs for 10 seconds.
static qboolean SV_Lua_ShouldPrintError( int clientNum, int methodIndex ) {
	int slot;
	int now;
	int i;

	slot = -1;
	now = sv.time;

	for ( i = 0; i < SV_WI_ERR_THROTTLE_SLOTS; i++ ) {
		if ( s_errThrottle[i].clientNum == clientNum && s_errThrottle[i].methodIndex == methodIndex ) {
			if ( now - s_errThrottle[i].lastPrintTime < SV_WI_ERR_THROTTLE_MS ) {
				return qfalse;
			}
			s_errThrottle[i].lastPrintTime = now;
			return qtrue;
		}
		if ( slot < 0 && s_errThrottle[i].clientNum < 0 ) {
			slot = i;
		}
	}

	// evict oldest slot if table is full
	if ( slot < 0 ) {
		int oldest = 0;
		for ( i = 1; i < SV_WI_ERR_THROTTLE_SLOTS; i++ ) {
			if ( s_errThrottle[i].lastPrintTime < s_errThrottle[oldest].lastPrintTime ) {
				oldest = i;
			}
		}
		slot = oldest;
	}

	s_errThrottle[slot].clientNum = clientNum;
	s_errThrottle[slot].methodIndex = methodIndex;
	s_errThrottle[slot].lastPrintTime = now;
	return qtrue;
}

static void SV_Lua_BotSetDefaultProfile( float *profileValues ) {
	if ( !profileValues ) {
		return;
	}

	memset( profileValues, 0, sizeof( float ) * WI_PROFILE_MAX );

	profileValues[WI_PROFILE_REACTION_TIME] = 0.3f;
	profileValues[WI_PROFILE_FOV] = 150.0f;
	profileValues[WI_PROFILE_AGGRESSION] = 0.5f;
	profileValues[WI_PROFILE_SELF_PRESERVE] = 0.5f;
	profileValues[WI_PROFILE_VENGEFULNESS] = 0.5f;
	profileValues[WI_PROFILE_CAMP_TENDENCY] = 0.0f;
	profileValues[WI_PROFILE_OPPORTUNISM] = 0.5f;
	profileValues[WI_PROFILE_TRACKING] = 0.5f;
	profileValues[WI_PROFILE_ACCURACY] = 0.5f;
	profileValues[WI_PROFILE_LEAD_SKILL] = 0.5f;
	profileValues[WI_PROFILE_STRAFE_JUMP] = 0.0f;
	profileValues[WI_PROFILE_WEAPON_JUMPING] = 0.5f;
	profileValues[WI_PROFILE_JUMPER] = 0.0f;
	profileValues[WI_PROFILE_DODGING] = 0.5f;
	profileValues[WI_PROFILE_USE_JUMPPADS] = 1.0f;
	profileValues[WI_PROFILE_SWIM] = 1.0f;
	profileValues[WI_PROFILE_FIRETHROTTLE] = 0.5f;
	profileValues[WI_PROFILE_GRAPPLE] = 0.0f;
	profileValues[WI_PROFILE_NAVIGATION] = 0.5f;
	profileValues[WI_PROFILE_BIAS_MG] = 1.0f;
	profileValues[WI_PROFILE_BIAS_SG] = 1.0f;
	profileValues[WI_PROFILE_BIAS_GL] = 1.0f;
	profileValues[WI_PROFILE_BIAS_RL] = 1.0f;
	profileValues[WI_PROFILE_BIAS_LG] = 1.0f;
	profileValues[WI_PROFILE_BIAS_RG] = 1.0f;
	profileValues[WI_PROFILE_BIAS_PG] = 1.0f;
	profileValues[WI_PROFILE_SKILL_MG] = 0.5f;
	profileValues[WI_PROFILE_SKILL_SG] = 0.5f;
	profileValues[WI_PROFILE_SKILL_GL] = 0.5f;
	profileValues[WI_PROFILE_SKILL_RL] = 0.5f;
	profileValues[WI_PROFILE_SKILL_LG] = 0.5f;
	profileValues[WI_PROFILE_SKILL_RG] = 0.5f;
	profileValues[WI_PROFILE_SKILL_PG] = 0.5f;
	// C.1: per-weapon accuracy sentinels (-1.0f = inherit from fallback chain)
	profileValues[WI_PROFILE_ACCURACY_MACHINEGUN_S0]       = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_MACHINEGUN_S1]       = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_SHOTGUN_S0]          = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_SHOTGUN_S1]          = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_GRENADE_LAUNCHER_S0] = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_GRENADE_LAUNCHER_S1] = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_ROCKET_LAUNCHER_S0]  = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_ROCKET_LAUNCHER_S1]  = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_LIGHTNING_GUN_S0]    = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_LIGHTNING_GUN_S1]    = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_RAILGUN_S0]          = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_RAILGUN_S1]          = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_PLASMA_RIFLE_S0]     = -1.0f;
	profileValues[WI_PROFILE_ACCURACY_PLASMA_RIFLE_S1]     = -1.0f;
	profileValues[WI_PROFILE_CHAT_INSULT]                  = 0.0f;
}

static float SV_Lua_BotClamp01( float value ) {
	if ( value < 0.0f ) {
		return 0.0f;
	}
	if ( value > 1.0f ) {
		return 1.0f;
	}
	return value;
}

// Resolve a Lua value (number or {lo,hi} table) to a float via skill lerp.
// If the value is a plain number it is used as-is.  If it is a two-element
// array table {lo, hi} the result is lo + (hi-lo)*skill.  Otherwise the
// caller-supplied defaultValue is returned.
static float SV_Lua_ResolveFloat( lua_State *L, int valueIndex, float skill, float defaultValue ) {
	if ( valueIndex < 0 ) {
		valueIndex = lua_gettop( L ) + valueIndex + 1;
	}
	if ( lua_type( L, valueIndex ) == LUA_TNUMBER ) {
		return (float)lua_tonumber( L, valueIndex );
	}
	if ( lua_type( L, valueIndex ) == LUA_TTABLE ) {
		float lo, hi;
		lua_rawgeti( L, valueIndex, 1 );
		lua_rawgeti( L, valueIndex, 2 );
		lo = lua_isnumber( L, -2 ) ? (float)lua_tonumber( L, -2 ) : defaultValue;
		hi = lua_isnumber( L, -1 ) ? (float)lua_tonumber( L, -1 ) : defaultValue;
		lua_pop( L, 2 );
		return lo + ( hi - lo ) * skill;
	}
	return defaultValue;
}

// Resolve a Lua value as a threshold boolean:
//   bool   → use directly
//   number → true when skill >= threshold
//   nil    → return defaultValue
static qboolean SV_Lua_ResolveThreshold( lua_State *L, int valueIndex, float skill, qboolean defaultValue ) {
	int t;
	if ( valueIndex < 0 ) {
		valueIndex = lua_gettop( L ) + valueIndex + 1;
	}
	t = lua_type( L, valueIndex );
	if ( t == LUA_TBOOLEAN ) {
		return lua_toboolean( L, valueIndex ) ? qtrue : qfalse;
	}
	if ( t == LUA_TNUMBER ) {
		return skill >= (float)lua_tonumber( L, valueIndex ) ? qtrue : qfalse;
	}
	return defaultValue;
}

static int SV_Lua_BotPushMethod( lua_State *L, int clientNum, const char *method ) {
	int characterHandle;

	if ( !L || !method || !method[0] ) {
		return qfalse;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS ) {
		return qfalse;
	}

	if ( !s_bots[clientNum].bound ) {
		return qfalse;
	}

	characterHandle = s_bots[clientNum].characterHandle;
	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return qfalse;
	}

	if ( !s_characters[characterHandle].inuse || s_characters[characterHandle].botRef == LUA_NOREF ) {
		return qfalse;
	}

	lua_settop( L, 0 );
	lua_rawgeti( L, LUA_REGISTRYINDEX, s_characters[characterHandle].botRef );
	if ( !lua_istable( L, -1 ) ) {
		lua_settop( L, 0 );
		return qfalse;
	}

	lua_getfield( L, -1, method );
	if ( !lua_isfunction( L, -1 ) ) {
		lua_settop( L, 0 );
		return qfalse;
	}

	lua_pushvalue( L, -2 );
	return qtrue;
}

static int SV_Lua_LoadFileChunk( lua_State *L, const char *qpath );

static int SV_Lua_LoadBotFromPath( lua_State *L, const char *path, int *outRef ) {
	int status;

	status = SV_Lua_LoadFileChunk( L, path );
	if ( status != 0 ) {
		return status;
	}

	status = lua_pcall( L, 0, 1, 0 );
	if ( status != 0 ) {
		return status;
	}

	if ( !lua_istable( L, -1 ) ) {
		lua_pop( L, 1 );
		lua_pushfstring( L, "BotLua: %s must return a table", path );
		return LUA_ERRRUN;
	}

	if ( outRef ) {
		*outRef = luaL_ref( L, LUA_REGISTRYINDEX );
	} else {
		lua_pop( L, 1 );
	}

	return 0;
}

// Load a character's cached traits into a caller-owned WI_PROFILE_MAX array.
// Handle-keyed, slot-agnostic: shared verbatim by the bot binding
// (SV_Lua_BotInitCachedProfile) and the parallel monster binding, so both
// machines derive identical profiles from the same character without either
// path reaching into the other's slot array.
static void SV_Lua_LoadCachedProfileFromCharacter( int characterHandle, float *profile ) {
	lua_State *L;
	float skill;
	int botTableIndex;
	int subTableIndex;

	if ( !profile ) {
		return;
	}

	if ( !UserVM_GetState() ) {
		return;
	}

	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return;
	}

	if ( !s_characters[characterHandle].inuse || s_characters[characterHandle].botRef == LUA_NOREF ) {
		return;
	}

	SV_Lua_BotSetDefaultProfile( profile );

	L = UserVM_GetState();
	skill = s_characters[characterHandle].skillNormalized;

	lua_settop( L, 0 );
	lua_rawgeti( L, LUA_REGISTRYINDEX, s_characters[characterHandle].botRef );
	if ( !lua_istable( L, -1 ) ) {
		lua_settop( L, 0 );
		return;
	}
	botTableIndex = lua_gettop( L );

	// --- traits → WI_PROFILE_* ---
	lua_getfield( L, botTableIndex, "traits" );
	if ( lua_istable( L, -1 ) ) {
		subTableIndex = lua_gettop( L );

		lua_getfield( L, subTableIndex, "reaction_time" );
		profile[WI_PROFILE_REACTION_TIME] = SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_REACTION_TIME] );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "view_factor" );
		profile[WI_PROFILE_FOV] = SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_FOV] );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "aggression" );
		profile[WI_PROFILE_AGGRESSION] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_AGGRESSION] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "selfpreservation" );
		profile[WI_PROFILE_SELF_PRESERVE] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_SELF_PRESERVE] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "vengefulness" );
		profile[WI_PROFILE_VENGEFULNESS] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_VENGEFULNESS] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "camper" );
		profile[WI_PROFILE_CAMP_TENDENCY] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_CAMP_TENDENCY] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "easy_fragger" );
		profile[WI_PROFILE_OPPORTUNISM] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_OPPORTUNISM] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "firethrottle" );
		profile[WI_PROFILE_FIRETHROTTLE] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_FIRETHROTTLE] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "grapple_user" );
		profile[WI_PROFILE_GRAPPLE] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_GRAPPLE] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "alertness" );
		profile[WI_PROFILE_ALERTNESS] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, 0.5f ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "attack_skill" );
		profile[WI_PROFILE_ATTACK_SKILL] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, 0.5f ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "view_maxchange" );
		profile[WI_PROFILE_VIEW_MAXCHANGE] = SV_Lua_ResolveFloat( L, -1, skill, 1800.0f ); // deg/s cap; not clamped to [0,1]
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );

	// --- aim → WI_PROFILE_* ---
	lua_getfield( L, botTableIndex, "aim" );
	if ( lua_istable( L, -1 ) ) {
		subTableIndex = lua_gettop( L );

		lua_getfield( L, subTableIndex, "skill" );
		profile[WI_PROFILE_TRACKING] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_TRACKING] ) );
		profile[WI_PROFILE_LEAD_SKILL] = profile[WI_PROFILE_TRACKING];
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "accuracy" );
		profile[WI_PROFILE_ACCURACY] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_ACCURACY] ) );
		lua_pop( L, 1 );

		// B.1: weapon bias multipliers (aim.weapon_bias_<key>; default 1.0 = neutral)
		#define READ_BIAS(key, field) \
			lua_getfield( L, subTableIndex, key ); \
			if ( lua_isnumber( L, -1 ) ) profile[field] = (float)lua_tonumber( L, -1 ); \
			lua_pop( L, 1 );
		READ_BIAS( "weapon_bias_mg", WI_PROFILE_BIAS_MG )
		READ_BIAS( "weapon_bias_sg", WI_PROFILE_BIAS_SG )
		READ_BIAS( "weapon_bias_gl", WI_PROFILE_BIAS_GL )
		READ_BIAS( "weapon_bias_rl", WI_PROFILE_BIAS_RL )
		READ_BIAS( "weapon_bias_lg", WI_PROFILE_BIAS_LG )
		READ_BIAS( "weapon_bias_rg", WI_PROFILE_BIAS_RG )
		READ_BIAS( "weapon_bias_pg", WI_PROFILE_BIAS_PG )
		#undef READ_BIAS

		// B.2: per-weapon aim skill (aim.skill_<weapon>; default = WI_PROFILE_ACCURACY)
		profile[WI_PROFILE_SKILL_MG] = profile[WI_PROFILE_ACCURACY];
		profile[WI_PROFILE_SKILL_SG] = profile[WI_PROFILE_ACCURACY];
		profile[WI_PROFILE_SKILL_GL] = profile[WI_PROFILE_ACCURACY];
		profile[WI_PROFILE_SKILL_RL] = profile[WI_PROFILE_ACCURACY];
		profile[WI_PROFILE_SKILL_LG] = profile[WI_PROFILE_ACCURACY];
		profile[WI_PROFILE_SKILL_RG] = profile[WI_PROFILE_ACCURACY];
		profile[WI_PROFILE_SKILL_PG] = profile[WI_PROFILE_ACCURACY];
		#define READ_SKILL(key, field) \
			lua_getfield( L, subTableIndex, key ); \
			profile[field] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[field] ) ); \
			lua_pop( L, 1 );
		READ_SKILL( "skill_machinegun",       WI_PROFILE_SKILL_MG )
		READ_SKILL( "skill_shotgun",          WI_PROFILE_SKILL_SG )
		READ_SKILL( "skill_grenade_launcher", WI_PROFILE_SKILL_GL )
		READ_SKILL( "skill_rocket_launcher",  WI_PROFILE_SKILL_RL )
		READ_SKILL( "skill_lightning_gun",    WI_PROFILE_SKILL_LG )
		READ_SKILL( "skill_railgun",          WI_PROFILE_SKILL_RG )
		READ_SKILL( "skill_plasma_rifle",     WI_PROFILE_SKILL_PG )
		#undef READ_SKILL

		// C.1: per-weapon accuracy (aim.accuracy_<weapon>_pri and aim.accuracy_<weapon>_sec).
		// Overrides sentinel only when the Lua key is present; absent keys keep -1.0f fallback.
		// _sec = secondary fire accuracy; inherits _pri slot if absent.
		#define READ_ACCURACY(key, field) \
			lua_getfield( L, subTableIndex, key ); \
			if ( !lua_isnil( L, -1 ) ) \
				profile[field] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, 0.5f ) ); \
			lua_pop( L, 1 );
		READ_ACCURACY( "accuracy_machinegun_pri",          WI_PROFILE_ACCURACY_MACHINEGUN_S0       )
		READ_ACCURACY( "accuracy_machinegun_sec",          WI_PROFILE_ACCURACY_MACHINEGUN_S1       )
		READ_ACCURACY( "accuracy_shotgun_pri",             WI_PROFILE_ACCURACY_SHOTGUN_S0          )
		READ_ACCURACY( "accuracy_shotgun_sec",             WI_PROFILE_ACCURACY_SHOTGUN_S1          )
		READ_ACCURACY( "accuracy_grenade_launcher_pri",    WI_PROFILE_ACCURACY_GRENADE_LAUNCHER_S0 )
		READ_ACCURACY( "accuracy_grenade_launcher_sec",    WI_PROFILE_ACCURACY_GRENADE_LAUNCHER_S1 )
		READ_ACCURACY( "accuracy_rocket_launcher_pri",     WI_PROFILE_ACCURACY_ROCKET_LAUNCHER_S0  )
		READ_ACCURACY( "accuracy_rocket_launcher_sec",     WI_PROFILE_ACCURACY_ROCKET_LAUNCHER_S1  )
		READ_ACCURACY( "accuracy_lightning_gun_pri",       WI_PROFILE_ACCURACY_LIGHTNING_GUN_S0    )
		READ_ACCURACY( "accuracy_lightning_gun_sec",       WI_PROFILE_ACCURACY_LIGHTNING_GUN_S1    )
		READ_ACCURACY( "accuracy_railgun_pri",             WI_PROFILE_ACCURACY_RAILGUN_S0          )
		READ_ACCURACY( "accuracy_railgun_sec",             WI_PROFILE_ACCURACY_RAILGUN_S1          )
		READ_ACCURACY( "accuracy_plasma_rifle_pri",        WI_PROFILE_ACCURACY_PLASMA_RIFLE_S0     )
		READ_ACCURACY( "accuracy_plasma_rifle_sec",        WI_PROFILE_ACCURACY_PLASMA_RIFLE_S1     )
		#undef READ_ACCURACY
	}
	lua_pop( L, 1 );

	// --- movement → WI_PROFILE_* ---
	// Threshold convention: number means "enable at skill >= N"; true/false = always on/off.
	// weapon_jumping and dodging are numeric lerps, not thresholds.
	lua_getfield( L, botTableIndex, "movement" );
	if ( lua_istable( L, -1 ) ) {
		subTableIndex = lua_gettop( L );

		lua_getfield( L, subTableIndex, "strafe_jump" );
		profile[WI_PROFILE_STRAFE_JUMP] = SV_Lua_ResolveThreshold( L, -1, skill, profile[WI_PROFILE_STRAFE_JUMP] > 0.5f ) ? 1.0f : 0.0f;
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "weapon_jumping" );
		profile[WI_PROFILE_WEAPON_JUMPING] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_WEAPON_JUMPING] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "jumper" );
		profile[WI_PROFILE_JUMPER] = SV_Lua_ResolveThreshold( L, -1, skill, profile[WI_PROFILE_JUMPER] > 0.5f ) ? 1.0f : 0.0f;
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "dodging" );
		profile[WI_PROFILE_DODGING] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_DODGING] ) );
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "use_jumppads" );
		profile[WI_PROFILE_USE_JUMPPADS] = SV_Lua_ResolveThreshold( L, -1, skill, profile[WI_PROFILE_USE_JUMPPADS] > 0.5f ) ? 1.0f : 0.0f;
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "swim" );
		profile[WI_PROFILE_SWIM] = SV_Lua_ResolveThreshold( L, -1, skill, profile[WI_PROFILE_SWIM] > 0.5f ) ? 1.0f : 0.0f;
		lua_pop( L, 1 );

		lua_getfield( L, subTableIndex, "navigation_skill" );
		profile[WI_PROFILE_NAVIGATION] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, profile[WI_PROFILE_NAVIGATION] ) );
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );

	// --- chats → WI_PROFILE_CHAT_* ---
	lua_getfield( L, botTableIndex, "chats" );
	if ( lua_istable( L, -1 ) ) {
		subTableIndex = lua_gettop( L );

		lua_getfield( L, subTableIndex, "insult" );
		profile[WI_PROFILE_CHAT_INSULT] = SV_Lua_BotClamp01( SV_Lua_ResolveFloat( L, -1, skill, 0.0f ) );
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );

	lua_settop( L, 0 );
}

// Bot slot wrapper over the shared handle-keyed loader (byte-identical to the
// pre-extraction behavior: same guards, same character, same profile array).
static void SV_Lua_BotInitCachedProfile( int clientNum ) {
	if ( clientNum < 0 || clientNum >= MAX_CLIENTS ) {
		return;
	}

	if ( !s_bots[clientNum].bound ) {
		return;
	}

	SV_Lua_LoadCachedProfileFromCharacter( s_bots[clientNum].characterHandle, s_bots[clientNum].profileValues );
}

static int SV_Lua_LoadFileChunk( lua_State *L, const char *qpath ) {
	void *buffer = NULL;
	int len;
	int status;

	if ( !qpath || !qpath[0] ) {
		lua_pushstring( L, "BotLua: missing script path" );
		return LUA_ERRFILE;
	}

	len = FS_ReadFile( qpath, &buffer );
	if ( !buffer || len <= 0 ) {
		if ( buffer ) {
			FS_FreeFile( buffer );
		}
		lua_pushfstring( L, "BotLua: failed reading %s", qpath );
		return LUA_ERRFILE;
	}

	status = luaL_loadbuffer( L, (const char *)buffer, len, qpath );
	FS_FreeFile( buffer );
	return status;
}

static int SV_Lua_WiredLoad( lua_State *L ) {
	const char *qpath = luaL_checkstring( L, 1 );
	char pathbuf[MAX_QPATH];
	int status;
	int pathlen;

	// append .lua if the caller omitted the extension (spec: wired.load("path/module"))
	pathlen = (int)strlen( qpath );
	if ( pathlen < 4 || Q_stricmp( qpath + pathlen - 4, ".lua" ) != 0 ) {
		Com_sprintf( pathbuf, sizeof( pathbuf ), "%s.lua", qpath );
		qpath = pathbuf;
	}

	lua_settop( L, 0 );

	status = SV_Lua_LoadFileChunk( L, qpath );
	if ( status != 0 ) {
		return lua_error( L );
	}

	status = lua_pcall( L, 0, LUA_MULTRET, 0 );
	if ( status != 0 ) {
		return lua_error( L );
	}

	return lua_gettop( L );
}

static int SV_Lua_WiredPrint( lua_State *L ) {
	int nargs = lua_gettop( L );
	QS_LOCAL(message, 1024);

	for ( int i = 1; i <= nargs; i++ ) {
		const char *argText;

		lua_getglobal( L, "tostring" );
		lua_pushvalue( L, i );
		if ( lua_pcall( L, 1, 1, 0 ) != 0 ) {
			lua_pop( L, 1 );
			argText = "<tostring error>";
		} else {
			argText = lua_tostring( L, -1 );
			if ( !argText ) {
				argText = "<non-string>";
			}
		}
		if ( i > 1 ) {
			QS_AppendChar( &message, '\t' );
		}
		QS_Append( &message, argText );
		if ( lua_gettop( L ) > nargs ) {
			lua_pop( L, 1 );
		}
	}

	Com_Log( SEV_INFO, LOG_CH(ch_server), "BotLua: %s\n", QS_CStr(&message) );
	return 0;
}

static int SV_Lua_WiredTime( lua_State *L ) {
	lua_pushnumber( L, (lua_Number)sv.time );
	return 1;
}

// String fields read from the identity profile table (main.lua).
// Chat strings (chat_name, chat_file) are read from the bot table's chats section.
static const svLuaStringField_t s_stringFields[] = {
	{ CHARACTERISTIC_NAME, "name" }
};

static int SV_Lua_ProfileSetStringField( lua_State *L, int tableIndex, const char *key, char *dst, int dstSize ) {
	const char *value;

	lua_getfield( L, tableIndex, key );
	if ( !lua_isstring( L, -1 ) ) {
		lua_pop( L, 1 );
		return qfalse;
	}

	value = lua_tostring( L, -1 );
	if ( value && value[0] ) {
		Q_strncpyz( dst, value, dstSize );
		lua_pop( L, 1 );
		return qtrue;
	}

	lua_pop( L, 1 );
	return qfalse;
}

static float SV_Lua_DefaultCharacteristicNormalized( int index, float skillNormalized ) {
	switch ( index ) {
		case CHARACTERISTIC_REACTIONTIME:
		case CHARACTERISTIC_CHAT_INSULT:
		case CHARACTERISTIC_CHAT_MISC:
		case CHARACTERISTIC_CHAT_STARTENDLEVEL:
		case CHARACTERISTIC_CHAT_ENTEREXITGAME:
		case CHARACTERISTIC_CHAT_KILL:
		case CHARACTERISTIC_CHAT_DEATH:
		case CHARACTERISTIC_CHAT_ENEMYSUICIDE:
		case CHARACTERISTIC_CHAT_HITTALKING:
		case CHARACTERISTIC_CHAT_HITNODEATH:
		case CHARACTERISTIC_CHAT_HITNOKILL:
		case CHARACTERISTIC_CHAT_RANDOM:
		case CHARACTERISTIC_CHAT_REPLY:
		case CHARACTERISTIC_WALKER:
			return 1.0f - skillNormalized;
		default:
			return skillNormalized;
	}
}

static void SV_Lua_InitCharacterStrings( svLuaCharacter_t *character, const char *characterName ) {
	for ( int i = 0; i < SV_WI_MAX_INDEX; i++ ) {
		character->stringValues[i][0] = '\0';
	}
	character->displayName[0] = '\0';

	Q_strncpyz( character->stringValues[CHARACTERISTIC_NAME], characterName, sizeof( character->stringValues[CHARACTERISTIC_NAME] ) );
	Q_strncpyz( character->stringValues[CHARACTERISTIC_CHAT_NAME], characterName, sizeof( character->stringValues[CHARACTERISTIC_CHAT_NAME] ) );
}

// Find an existing template by name, or create a new one.
// Returns a 0-based template index, or -1 if the template table is full.
static int SV_Lua_GetOrCreateTemplate( const char *characterName ) {
	int i;
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, characterName ) )
			return i;
	}
	if ( s_numTemplates >= SV_WI_MAX_CHARACTERS ) {
		COM_WARN( LOG_CH(ch_server), "BotLua: template table full, cannot register '%s'\n", characterName );
		return -1;
	}
	i = s_numTemplates++;
	s_templates[i].inuse = qtrue;
	Q_strncpyz( s_templates[i].name, characterName, sizeof( s_templates[i].name ) );
	s_templates[i].displayName[0] = '\0';
	return i;
}

static int SV_Characters_Preload( void );  // defined after SV_Lua_LoadCharacter

static void SV_Lua_ReleaseCharacterProfileRef( int characterHandle ) {
	if ( !UserVM_GetState() ) {
		return;
	}

	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return;
	}

	if ( s_characters[characterHandle].profileRef != LUA_NOREF ) {
		luaL_unref( UserVM_GetState(), LUA_REGISTRYINDEX, s_characters[characterHandle].profileRef );
		s_characters[characterHandle].profileRef = LUA_NOREF;
	}
}

static void SV_Lua_ReleaseCharacterBotRef( int characterHandle ) {
	if ( !UserVM_GetState() ) {
		return;
	}

	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return;
	}

	if ( s_characters[characterHandle].botRef != LUA_NOREF ) {
		luaL_unref( UserVM_GetState(), LUA_REGISTRYINDEX, s_characters[characterHandle].botRef );
		s_characters[characterHandle].botRef = LUA_NOREF;
	}
}

static void SV_Lua_ResetState( void ) {
	int i;

	memset( s_templates, 0, sizeof( s_templates ) );
	s_numTemplates = 0;

	for ( i = 0; i < SV_WI_MAX_CHARACTERS; i++ ) {
		s_characters[i].inuse = qfalse;
		s_characters[i].templateIdx = -1;
		s_characters[i].name[0] = '\0';
		s_characters[i].skillNormalized = 0.0f;
		s_characters[i].profileRef = LUA_NOREF;
		s_characters[i].botRef = LUA_NOREF;
		memset( s_characters[i].stringValues, 0, sizeof( s_characters[i].stringValues ) );
		memset( s_characters[i].floatValues, 0, sizeof( s_characters[i].floatValues ) );
		memset( s_characters[i].floatValid, 0, sizeof( s_characters[i].floatValid ) );
		s_characters[i].cachedAttackCount = 0;
	}

	memset( s_bots, 0, sizeof( s_bots ) );
	for ( i = 0; i < MAX_CLIENTS; i++ ) {
		SV_Lua_BotSetDefaultProfile( s_bots[i].profileValues );
	}

	// Parallel monster bindings reset the same way (entityNum-keyed).
	memset( s_monsters, 0, sizeof( s_monsters ) );
	for ( i = 0; i < MAX_GENTITIES; i++ ) {
		SV_Lua_BotSetDefaultProfile( s_monsters[i].profileValues );
	}

	// reset error throttle table: clientNum = -1 means free slot
	for ( i = 0; i < SV_WI_ERR_THROTTLE_SLOTS; i++ ) {
		s_errThrottle[i].clientNum = -1;
		s_errThrottle[i].methodIndex = 0;
		s_errThrottle[i].lastPrintTime = 0;
	}
}

static int SV_Lua_GetOrCreateCharacterHandle( const char *characterName, float skillNormalized ) {
	int i, templateIdx;

	if ( !characterName || !characterName[0] ) {
		return 0;
	}

	// Ensure a template entry exists for this character name.
	templateIdx = SV_Lua_GetOrCreateTemplate( characterName );
	if ( templateIdx < 0 ) {
		return 0;
	}

	// Always allocate a fresh instance slot — never reuse by name.
	// Multiple bots of the same character each need independent floatValues/skill state.
	for ( i = 1; i < SV_WI_MAX_CHARACTERS; i++ ) {
		if ( !s_characters[i].inuse ) {
			s_characters[i].inuse = qtrue;
			s_characters[i].templateIdx = templateIdx;
			Q_strncpyz( s_characters[i].name, characterName, sizeof( s_characters[i].name ) );
			s_characters[i].skillNormalized = skillNormalized;
			s_characters[i].profileRef = LUA_NOREF;
			s_characters[i].botRef = LUA_NOREF;
			memset( s_characters[i].floatValues, 0, sizeof( s_characters[i].floatValues ) );
			memset( s_characters[i].floatValid, 0, sizeof( s_characters[i].floatValid ) );
			s_characters[i].cachedAttackCount = 0;
			SV_Lua_InitCharacterStrings( &s_characters[i], characterName );
			return i;
		}
	}

	COM_WARN( LOG_CH(ch_server), "BotLua: character table full, cannot register '%s'\n", characterName );
	return 0;
}

void SV_Lua_Init( void ) {
	lua_State *L;
	int status;

	SV_Lua_ResetState();

	L = UserVM_GetState();
	if ( !L ) {
		COM_WARN( LOG_CH(ch_server), "BotLua: User VM not initialized\n" );
		return;
	}

	lua_newtable( L );
	lua_pushcfunction( L, SV_Lua_WiredLoad );
	lua_setfield( L, -2, "load" );
	lua_pushcfunction( L, SV_Lua_WiredPrint );
	lua_setfield( L, -2, "print" );
	lua_pushcfunction( L, SV_Lua_WiredTime );
	lua_setfield( L, -2, "time" );
	SV_EntityEvents_LuaRegister( L );

	// inject wired.characteristics: name -> CHARACTERISTIC_* index
	// single source of truth — derived from bot_characteristics.h #defines, zero drift
	lua_newtable( L );
	for ( int i = 0; s_characteristicNames[i].name; i++ ) {
		lua_pushinteger( L, s_characteristicNames[i].index );
		lua_setfield( L, -2, s_characteristicNames[i].name );
	}
	lua_setfield( L, -2, "characteristics" );

	lua_setglobal( L, "wired" );

	// load scripts/char_framework.lua — installs wired.load_character and wired.load_bot
	lua_getglobal( L, "wired" );
	lua_getfield( L, -1, "load" );
	lua_remove( L, -2 );
	lua_pushstring( L, "scripts/char_framework" );
	status = lua_pcall( L, 1, 1, 0 );
	if ( status != 0 ) {
		const char *err = lua_tostring( L, -1 );
		COM_WARN( LOG_CH(ch_server), "BotLua: failed loading scripts/char_framework.lua (%s)\n", err ? err : "unknown" );
	}
	lua_settop( L, 0 );

	{
		int loaded = SV_Characters_Preload();
		Com_Log( SEV_INFO, LOG_CH(ch_server), "WiredCore/Scripting: BotLua initialized (preloaded %d character(s))\n", loaded );
	}
}

void SV_Lua_Shutdown( void ) {
	/* User VM owns the lua_State; do not call lua_close here. */
	SV_EntityEvents_Shutdown();
	SV_Lua_ResetState();
}

void SV_Lua_EnsureInit( void ) {
	if ( UserVM_GetState() != NULL ) {
		return;
	}
	UserVM_Init();
	SV_RconLua_Init();
	SV_Lua_Init();
}

// Look up a string key in s_characteristicNames[], returning the CHARACTERISTIC_* index
// or -1 if not found.
static int SV_Lua_FindCharacteristicIndex( const char *key ) {
	for ( int i = 0; s_characteristicNames[i].name; i++ ) {
		if ( Q_stricmp( s_characteristicNames[i].name, key ) == 0 ) {
			return s_characteristicNames[i].index;
		}
	}
	return -1;
}

// Walk one sub-table of the bot data table (e.g. "traits", "aim", "chats"),
// resolve each float-valued key via s_characteristicNames[], lerp {lo,hi} pairs at skill.
static void SV_Lua_LoadBotSubTable( lua_State *L, int botTableIndex, const char *section, int handle ) {
	float skill = s_characters[handle].skillNormalized;

	lua_getfield( L, botTableIndex, section );
	if ( !lua_istable( L, -1 ) ) {
		lua_pop( L, 1 );
		return;
	}

	lua_pushnil( L );
	while ( lua_next( L, -2 ) ) {
		if ( lua_type( L, -2 ) == LUA_TSTRING ) {
			const char *key = lua_tostring( L, -2 );
			int idx = SV_Lua_FindCharacteristicIndex( key );
			if ( idx >= 0 && idx < SV_WI_MAX_INDEX ) {
				s_characters[handle].floatValues[idx] = SV_Lua_ResolveFloat( L, -1, skill, 0.0f );
				s_characters[handle].floatValid[idx] = qtrue;
			}
		}
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );
}

// Walk bot/main.lua attacks[] at character load time and pre-resolve each
// entry to a bg_attacklist[] index + aim height.  Entries may be plain strings
// (default aim_height=28) or tables { "shortname", aim_height = N }.
// Stored in cachedAttacks[] so BotPickWeapon/GetAttackAimHeight do zero Lua ops per frame.
static void SV_Lua_CacheAttacks( lua_State *L, int botTableIndex, int handle ) {
	int n, i, idx, count;
	const char *shortname;
	float aimHeight;

	s_characters[handle].cachedAttackCount = 0;
	lua_getfield( L, botTableIndex, "attacks" );
	if ( !lua_istable( L, -1 ) ) {
		lua_pop( L, 1 );
		return;
	}

	n = (int)lua_objlen( L, -1 );
	for ( i = 1; i <= n && s_characters[handle].cachedAttackCount < SV_WI_MAX_ATTACKS; i++ ) {
		lua_rawgeti( L, -1, i );
		shortname = NULL;
		aimHeight = 28.0f;

		if ( lua_type( L, -1 ) == LUA_TSTRING ) {
			// plain string entry — use default aim height
			shortname = lua_tostring( L, -1 );
		} else if ( lua_type( L, -1 ) == LUA_TTABLE ) {
			// table entry: { "shortname", aim_height = N }
			lua_rawgeti( L, -1, 1 );
			if ( lua_type( L, -1 ) == LUA_TSTRING ) {
				shortname = lua_tostring( L, -1 );
			}
			lua_pop( L, 1 );
			lua_getfield( L, -1, "aim_height" );
			if ( lua_isnumber( L, -1 ) ) {
				aimHeight = (float)lua_tonumber( L, -1 );
			}
			lua_pop( L, 1 );
		}

		if ( shortname ) {
			idx = BG_AttackByShortname( shortname );
			if ( idx > 0 ) {  // 0 == ATT_NONE, skip unknowns
				count = s_characters[handle].cachedAttackCount;
				s_characters[handle].cachedAttacks[count].attackIndex = idx;
				s_characters[handle].cachedAttacks[count].aimHeight   = aimHeight;
				s_characters[handle].cachedAttackCount++;
			}
		}
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );
}

// Read all float characteristics from the bot data table.
// traits, aim, and chats sub-tables are walked; keys are matched against
// s_characteristicNames[] to get CHARACTERISTIC_* indices.  {lo,hi} pairs
// are resolved to a single float at the character's current skillNormalized.
static void SV_Lua_LoadCharacterFloatValues( lua_State *L, int botTableIndex, int handle ) {
	memset( s_characters[handle].floatValues, 0, sizeof( s_characters[handle].floatValues ) );
	memset( s_characters[handle].floatValid, 0, sizeof( s_characters[handle].floatValid ) );

	SV_Lua_LoadBotSubTable( L, botTableIndex, "traits", handle );
	SV_Lua_LoadBotSubTable( L, botTableIndex, "aim",    handle );
	SV_Lua_LoadBotSubTable( L, botTableIndex, "chats",  handle );
}

// Read a 3-number array field (e.g. mins = {x,y,z}) from the Lua table at tblIdx into
// out[3]. Returns qtrue only when the field is a table of 3 numbers.
static qboolean SV_Lua_ReadVec3( lua_State *L, int tblIdx, const char *field, float out[3] ) {
	int i;
	qboolean ok = qtrue;
	lua_getfield( L, tblIdx, field );
	if ( !lua_istable( L, -1 ) ) {
		lua_pop( L, 1 );
		return qfalse;
	}
	for ( i = 0; i < 3; i++ ) {
		lua_rawgeti( L, -1, i + 1 );
		if ( lua_isnumber( L, -1 ) ) {
			out[i] = (float)lua_tonumber( L, -1 );
		} else {
			ok = qfalse;
		}
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );   // the field table
	return ok;
}

int SV_Lua_LoadCharacter( const char *characterName, float skillNormalized ) {
	lua_State *L;
	int status;
	int profileTableIndex;
	int profileRef;
	int botRef;
	int handle;

	if ( !UserVM_GetState() ) {
		return 0;
	}

	if ( !characterName || !characterName[0] ) {
		return 0;
	}

	if ( skillNormalized < 0.0f ) {
		skillNormalized = 0.0f;
	} else if ( skillNormalized > 1.0f ) {
		skillNormalized = 1.0f;
	}

	handle = SV_Lua_GetOrCreateCharacterHandle( characterName, skillNormalized );
	if ( !handle ) {
		return 0;
	}

	L = UserVM_GetState();
	lua_settop( L, 0 );

	// call wired.load_character(name, skillNormalized) — trampoline installed by _base/main.lua
	lua_getglobal( L, "wired" );
	lua_getfield( L, -1, "load_character" );
	lua_remove( L, -2 );
	if ( !lua_isfunction( L, -1 ) ) {
		COM_WARN( LOG_CH(ch_server), "BotLua: wired.load_character not available\n" );
		lua_settop( L, 0 );
		SV_Lua_FreeCharacter( handle );
		return 0;
	}
	lua_pushstring( L, characterName );
	lua_pushnumber( L, (double)skillNormalized );
	status = lua_pcall( L, 2, 1, 0 );
	if ( status != 0 ) {
		const char *err = lua_tostring( L, -1 );
		COM_WARN( LOG_CH(ch_server), "BotLua: failed loading character '%s' (%s)\n", characterName, err ? err : "unknown" );
		lua_settop( L, 0 );
		SV_Lua_FreeCharacter( handle );
		return 0;
	}

	if ( !lua_istable( L, -1 ) ) {
		COM_WARN( LOG_CH(ch_server), "BotLua: load_character('%s') must return a table\n", characterName );
		lua_settop( L, 0 );
		SV_Lua_FreeCharacter( handle );
		return 0;
	}

	profileTableIndex = lua_gettop( L );

	lua_pushnumber( L, skillNormalized );
	lua_setfield( L, profileTableIndex, "skill" );
	lua_pushinteger( L, handle );
	lua_setfield( L, profileTableIndex, "characterHandle" );

	for ( int i = 0; i < (int)( sizeof( s_stringFields ) / sizeof( s_stringFields[0] ) ); i++ ) {
		SV_Lua_ProfileSetStringField(
			L,
			profileTableIndex,
			s_stringFields[i].key,
			s_characters[handle].stringValues[s_stringFields[i].index],
			sizeof( s_characters[handle].stringValues[s_stringFields[i].index] )
		);
	}

	if ( s_characters[handle].stringValues[CHARACTERISTIC_NAME][0] == '\0' ) {
		Q_strncpyz(
			s_characters[handle].stringValues[CHARACTERISTIC_NAME],
			characterName,
			sizeof( s_characters[handle].stringValues[CHARACTERISTIC_NAME] )
		);
	}

	// Cache display_name for fast lookup by SV_Lua_GetCharacterDisplayName.
	lua_getfield( L, profileTableIndex, "display_name" );
	if ( lua_isstring( L, -1 ) )
		Q_strncpyz( s_characters[handle].displayName, lua_tostring( L, -1 ),
			sizeof( s_characters[handle].displayName ) );
	lua_pop( L, 1 );
	if ( !s_characters[handle].displayName[0] )
		Q_strncpyz( s_characters[handle].displayName, characterName,
			sizeof( s_characters[handle].displayName ) );

	// Persist displayName into the template so it survives after this instance is freed.
	if ( s_characters[handle].templateIdx >= 0 &&
	     s_characters[handle].templateIdx < s_numTemplates &&
	     !s_templates[s_characters[handle].templateIdx].displayName[0] ) {
		Q_strncpyz( s_templates[s_characters[handle].templateIdx].displayName,
		            s_characters[handle].displayName,
		            sizeof( s_templates[s_characters[handle].templateIdx].displayName ) );
	}

	if ( s_characters[handle].templateIdx >= 0 &&
	     s_characters[handle].templateIdx < s_numTemplates ) {
		SV_Lua_CachePrimaryModel( L, profileTableIndex, characterName,
			&s_templates[s_characters[handle].templateIdx] );
	}

	// Cache the collision hull from model.bbox { mins = {x,y,z}, maxs = {x,y,z} } into the
	// template so a monster spawn can size itself from its own manifest (a creature carries
	// its own size). Absent bbox → hasBBox stays qfalse and the game keeps its default hull.
	if ( s_characters[handle].templateIdx >= 0 &&
	     s_characters[handle].templateIdx < s_numTemplates &&
	     !s_templates[s_characters[handle].templateIdx].hasBBox ) {
		lua_getfield( L, profileTableIndex, "model" );
		if ( lua_istable( L, -1 ) ) {
			int modelIdx = lua_gettop( L );
			lua_getfield( L, modelIdx, "bbox" );
			if ( lua_istable( L, -1 ) ) {
				int bboxIdx = lua_gettop( L );
				svLuaCharacterTemplate_t *tpl =
					&s_templates[s_characters[handle].templateIdx];
				if ( SV_Lua_ReadVec3( L, bboxIdx, "mins", tpl->bboxMins ) &&
				     SV_Lua_ReadVec3( L, bboxIdx, "maxs", tpl->bboxMaxs ) ) {
					tpl->hasBBox = qtrue;
				}
			}
			lua_pop( L, 1 );   // bbox
		}
		lua_pop( L, 1 );       // model
	}

	// Cache the top-level `movement` string ("ground"/"fly"/"swim") into the template so a
	// monster spawn can select its movement mode from its own manifest. Absent → stays
	// empty and the game defaults to ground (every existing monster unchanged).
	if ( s_characters[handle].templateIdx >= 0 &&
	     s_characters[handle].templateIdx < s_numTemplates &&
	     !s_templates[s_characters[handle].templateIdx].movement[0] ) {
		lua_getfield( L, profileTableIndex, "movement" );
		if ( lua_isstring( L, -1 ) ) {
			Q_strncpyz( s_templates[s_characters[handle].templateIdx].movement,
			            lua_tostring( L, -1 ),
			            sizeof( s_templates[s_characters[handle].templateIdx].movement ) );
		}
		lua_pop( L, 1 );   // movement
	}

	// Cache the top-level `attack` string ("melee"/"ranged") into the template so a
	// monster spawn can select its attack mode from its own manifest. Absent → stays empty
	// and the game defaults to melee (every existing monster unchanged).
	if ( s_characters[handle].templateIdx >= 0 &&
	     s_characters[handle].templateIdx < s_numTemplates &&
	     !s_templates[s_characters[handle].templateIdx].attack[0] ) {
		lua_getfield( L, profileTableIndex, "attack" );
		if ( lua_isstring( L, -1 ) ) {
			Q_strncpyz( s_templates[s_characters[handle].templateIdx].attack,
			            lua_tostring( L, -1 ),
			            sizeof( s_templates[s_characters[handle].templateIdx].attack ) );
		}
		lua_pop( L, 1 );   // attack
	}

	// Cache the top-level `can_activate` boolean into the template so a bot spawn can gate
	// world-activator use (button presses) per character. Only an explicit boolean sets it;
	// absent → canActivateSet stays qfalse and the game applies its own default (a plain bot
	// can activate). A character that declares `can_activate = false` (e.g. a dog) is denied.
	if ( s_characters[handle].templateIdx >= 0 &&
	     s_characters[handle].templateIdx < s_numTemplates &&
	     !s_templates[s_characters[handle].templateIdx].canActivateSet ) {
		lua_getfield( L, profileTableIndex, "can_activate" );
		if ( lua_isboolean( L, -1 ) ) {
			s_templates[s_characters[handle].templateIdx].canActivate    =
				lua_toboolean( L, -1 ) ? qtrue : qfalse;
			s_templates[s_characters[handle].templateIdx].canActivateSet = qtrue;
		}
		lua_pop( L, 1 );   // can_activate
	}

	// nicknames[1] is the primary botlib-facing name (chat matching, addbot, /char).
	// All entries in the array are valid aliases; botlib queries CHARACTERISTIC_CHAT_NAME → nicknames[1].
	lua_getfield( L, profileTableIndex, "nicknames" );
	if ( lua_istable( L, -1 ) ) {
		lua_rawgeti( L, -1, 1 );
		if ( lua_isstring( L, -1 ) ) {
			const char *nick = lua_tostring( L, -1 );
			if ( nick && nick[0] ) {
				Q_strncpyz(
					s_characters[handle].stringValues[CHARACTERISTIC_CHAT_NAME],
					nick,
					sizeof( s_characters[handle].stringValues[CHARACTERISTIC_CHAT_NAME] )
				);
			}
		}
		lua_pop( L, 1 );
	}
	lua_pop( L, 1 );

	if ( s_characters[handle].stringValues[CHARACTERISTIC_CHAT_NAME][0] == '\0' ) {
		Q_strncpyz(
			s_characters[handle].stringValues[CHARACTERISTIC_CHAT_NAME],
			s_characters[handle].stringValues[CHARACTERISTIC_NAME],
			sizeof( s_characters[handle].stringValues[CHARACTERISTIC_CHAT_NAME] )
		);
	}

	SV_Lua_ReleaseCharacterProfileRef( handle );
	SV_Lua_ReleaseCharacterBotRef( handle );
	lua_pushvalue( L, profileTableIndex );
	profileRef = luaL_ref( L, LUA_REGISTRYINDEX );
	s_characters[handle].profileRef = profileRef;

	// Load bot data via wired.load_bot(name): shallow-merges _base/bot/main.lua
	// with characters/{name}/bot/main.lua (if present). No __index needed.
	botRef = LUA_NOREF;
	lua_settop( L, 0 );
	lua_getglobal( L, "wired" );
	lua_getfield( L, -1, "load_bot" );
	lua_remove( L, -2 );
	if ( !lua_isfunction( L, -1 ) ) {
		COM_WARN( LOG_CH(ch_server), "BotLua: wired.load_bot not available\n" );
		lua_settop( L, 0 );
		SV_Lua_FreeCharacter( handle );
		return 0;
	}
	lua_pushstring( L, characterName );
	status = lua_pcall( L, 1, 1, 0 );
	if ( status != 0 ) {
		const char *err = lua_tostring( L, -1 );
		COM_WARN( LOG_CH(ch_server), "BotLua: load_bot('%s') failed (%s)\n", characterName, err ? err : "unknown" );
		lua_settop( L, 0 );
		SV_Lua_FreeCharacter( handle );
		return 0;
	}
	if ( !lua_istable( L, -1 ) ) {
		COM_WARN( LOG_CH(ch_server), "BotLua: load_bot('%s') must return a table\n", characterName );
		lua_settop( L, 0 );
		SV_Lua_FreeCharacter( handle );
		return 0;
	}
	botRef = luaL_ref( L, LUA_REGISTRYINDEX );

	s_characters[handle].botRef = botRef;

	// Detect per-character Lua decide override. rawget bypasses __index so we only
	// flag characters whose own bot table defines the function, not inherited ones.
	{
		lua_settop( L, 0 );
		lua_rawgeti( L, LUA_REGISTRYINDEX, botRef );
		lua_pushstring( L, "decide" );
		lua_rawget( L, -2 );
		s_characters[handle].hasDecideFn = lua_isfunction( L, -1 ) ? qtrue : qfalse;
		lua_settop( L, 0 );
	}

	// Read float characteristics and chat strings from the bot data table.
	lua_rawgeti( L, LUA_REGISTRYINDEX, botRef );
	{
		int botTableIndex = lua_gettop( L );

		// Determine chat file by VFS presence — no chats.file field in manifests.
		// Use per-character chats if present, otherwise fall back to base default.
		{
			char chatPath[MAX_QPATH];
			fileHandle_t fh;
			Com_sprintf( chatPath, sizeof( chatPath ),
				"characters/%s/bot/chats.lua", characterName );
			if ( FS_FOpenFileRead( chatPath, &fh, qfalse ) > 0 ) {
				FS_FCloseFile( fh );
				Com_sprintf( s_characters[handle].stringValues[CHARACTERISTIC_CHAT_FILE],
					sizeof( s_characters[handle].stringValues[CHARACTERISTIC_CHAT_FILE] ),
					"characters/%s/bot/chats", characterName );
			} else {
				Q_strncpyz(
					s_characters[handle].stringValues[CHARACTERISTIC_CHAT_FILE],
					"characters/_archetypes/_base/bot/chats",
					sizeof( s_characters[handle].stringValues[CHARACTERISTIC_CHAT_FILE] ) );
			}
		}

		SV_Lua_LoadCharacterFloatValues( L, botTableIndex, handle );
		SV_Lua_CacheAttacks( L, botTableIndex, handle );
	}

	lua_settop( L, 0 );
	return handle;
}

void SV_Lua_FreeCharacter( int characterHandle ) {
	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return;
	}

	SV_Lua_ReleaseCharacterProfileRef( characterHandle );
	SV_Lua_ReleaseCharacterBotRef( characterHandle );

	for ( int i = 0; i < MAX_CLIENTS; i++ ) {
		if ( s_bots[i].bound && s_bots[i].characterHandle == characterHandle ) {
			s_bots[i].bound = qfalse;
			s_bots[i].characterHandle = 0;
			SV_Lua_BotSetDefaultProfile( s_bots[i].profileValues );
		}
	}

	// Parallel: unbind any monster that held this character (entityNum-keyed).
	for ( int i = 0; i < MAX_GENTITIES; i++ ) {
		if ( s_monsters[i].bound && s_monsters[i].characterHandle == characterHandle ) {
			s_monsters[i].bound = qfalse;
			s_monsters[i].characterHandle = 0;
			s_monsters[i].hasDecideFn = qfalse;
			SV_Lua_BotSetDefaultProfile( s_monsters[i].profileValues );
		}
	}

	memset( &s_characters[characterHandle], 0, sizeof( s_characters[characterHandle] ) );
	s_characters[characterHandle].profileRef = LUA_NOREF;
}

float SV_Lua_CharacteristicBFloat( int characterHandle, int index, float min, float max ) {
	float t;

	if ( max < min ) {
		const float swap = min;
		min = max;
		max = swap;
	}

	if ( characterHandle <= 0
	     || characterHandle >= SV_WI_MAX_CHARACTERS
	     || !s_characters[characterHandle].inuse
	     || index < 0 || index >= SV_WI_MAX_INDEX ) {
		return min + ( max - min ) * 0.5f;
	}

	if ( s_characters[characterHandle].floatValid[index] ) {
		t = s_characters[characterHandle].floatValues[index];
	} else {
		t = SV_Lua_DefaultCharacteristicNormalized( index, s_characters[characterHandle].skillNormalized );
	}

	// dual-semantic: normalized [0,1] -> lerp; raw engineering value -> clamp to [min,max]
	if ( t >= 0.0f && t <= 1.0f ) {
		return min + ( max - min ) * t;
	}
	if ( t < min ) return min;
	if ( t > max ) return max;
	return t;
}

void SV_Lua_CharacteristicString( int characterHandle, int index, char *buf, int size ) {
	if ( !buf || size <= 0 ) {
		return;
	}

	buf[0] = '\0';

	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return;
	}

	if ( !s_characters[characterHandle].inuse ) {
		return;
	}

	if ( index < 0 || index >= SV_WI_MAX_INDEX ) {
		return;
	}

	if ( s_characters[characterHandle].stringValues[index][0] ) {
		Q_strncpyz( buf, s_characters[characterHandle].stringValues[index], size );
	}
}

int SV_Lua_BindBot( int clientNum, int characterHandle ) {
	if ( !UserVM_GetState() ) {
		return qfalse;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS ) {
		return qfalse;
	}

	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS || !s_characters[characterHandle].inuse ) {
		return qfalse;
	}

	s_bots[clientNum].bound = qtrue;
	s_bots[clientNum].characterHandle = characterHandle;
	SV_Lua_BotSetDefaultProfile( s_bots[clientNum].profileValues );
	SV_Lua_BotInitCachedProfile( clientNum );
	return qtrue;
}

int SV_Lua_BotThink( int clientNum, float thinktime ) {
	lua_State *L;
	int status;

	if ( !UserVM_GetState() ) {
		return qfalse;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS ) {
		return qfalse;
	}

	if ( !s_bots[clientNum].bound ) {
		return qfalse;
	}

	L = UserVM_GetState();
	lua_settop( L, 0 );
	lua_getglobal( L, "wired_bot_think" );
	if ( !lua_isfunction( L, -1 ) ) {
		lua_settop( L, 0 );
		return qtrue;
	}

	lua_pushinteger( L, clientNum );
	lua_pushnumber( L, thinktime );
	status = lua_pcall( L, 2, 0, 0 );
	if ( status != 0 ) {
		const char *err = lua_tostring( L, -1 );
		COM_WARN( LOG_CH(ch_server), "BotLua: think error for client %d (%s)\n", clientNum, err ? err : "unknown" );
		lua_settop( L, 0 );
		return qfalse;
	}

	lua_settop( L, 0 );

	return qtrue;
}

float SV_Lua_BotProfileField( int clientNum, int field ) {
	float defaults[WI_PROFILE_MAX];

	SV_Lua_BotSetDefaultProfile( defaults );

	if ( field < 0 || field >= WI_PROFILE_MAX ) {
		return 0.0f;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS || !s_bots[clientNum].bound ) {
		return defaults[field];
	}

	return s_bots[clientNum].profileValues[field];
}

/* ════════════════════════════════════════════════════════════════════════
   Monster-Lua binding (PARALLEL to the bot binding above)

   A non-client monster has no client slot, so this machine is entityNum-keyed
   against s_monsters[MAX_GENTITIES] and never touches s_bots[] or the bot
   handlers — the bot path stays byte-identical. hasDecideFn caches whether the
   bound character exposes a Lua "decide" override; when it does not,
   SV_Lua_MonsterDecide falls straight to the shared C-default (Lua is opt-in).
   ════════════════════════════════════════════════════════════════════════ */

// Push bound-character method + self onto the Lua stack for an entityNum.
// The monster analog of SV_Lua_BotPushMethod (which keys on s_bots); shares the
// character-side botRef table so a character authored for either machine works.
static int SV_Lua_MonsterPushMethod( lua_State *L, int entityNum, const char *method ) {
	int characterHandle;

	if ( !L || !method || !method[0] ) {
		return qfalse;
	}

	if ( entityNum < 0 || entityNum >= MAX_GENTITIES ) {
		return qfalse;
	}

	if ( !s_monsters[entityNum].bound ) {
		return qfalse;
	}

	characterHandle = s_monsters[entityNum].characterHandle;
	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return qfalse;
	}

	if ( !s_characters[characterHandle].inuse || s_characters[characterHandle].botRef == LUA_NOREF ) {
		return qfalse;
	}

	lua_settop( L, 0 );
	lua_rawgeti( L, LUA_REGISTRYINDEX, s_characters[characterHandle].botRef );
	if ( !lua_istable( L, -1 ) ) {
		lua_settop( L, 0 );
		return qfalse;
	}

	lua_getfield( L, -1, method );
	if ( !lua_isfunction( L, -1 ) ) {
		lua_settop( L, 0 );
		return qfalse;
	}

	lua_pushvalue( L, -2 );
	return qtrue;
}

int SV_Lua_MonsterBind( int entityNum, int characterHandle ) {
	if ( !UserVM_GetState() ) {
		return qfalse;
	}

	if ( entityNum < 0 || entityNum >= MAX_GENTITIES ) {
		return qfalse;
	}

	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS || !s_characters[characterHandle].inuse ) {
		return qfalse;
	}

	s_monsters[entityNum].bound = qtrue;
	s_monsters[entityNum].characterHandle = characterHandle;
	s_monsters[entityNum].hasDecideFn = s_characters[characterHandle].hasDecideFn;
	SV_Lua_BotSetDefaultProfile( s_monsters[entityNum].profileValues );
	SV_Lua_LoadCachedProfileFromCharacter( characterHandle, s_monsters[entityNum].profileValues );

	// Return value doubles as a bound-and-has-decide signal so the game FSM
	// knows whether to consult Lua for state SELECTION (opt-in) or run its own
	// native C FSM: 2 = bound + a Lua decide override present, 1 = bound with no
	// decide override (the game stays pure C). 0 (above) = bind failed. This is a
	// return-value convention on the existing trap — no new trap, no ABI change.
	return s_monsters[entityNum].hasDecideFn ? 2 : 1;
}

void SV_Lua_MonsterUnbind( int entityNum ) {
	if ( entityNum < 0 || entityNum >= MAX_GENTITIES ) {
		return;
	}

	s_monsters[entityNum].bound = qfalse;
	s_monsters[entityNum].characterHandle = 0;
	s_monsters[entityNum].hasDecideFn = qfalse;
	SV_Lua_BotSetDefaultProfile( s_monsters[entityNum].profileValues );
}

float SV_Lua_MonsterProfileField( int entityNum, int field ) {
	float defaults[WI_PROFILE_MAX];

	SV_Lua_BotSetDefaultProfile( defaults );

	if ( field < 0 || field >= WI_PROFILE_MAX ) {
		return 0.0f;
	}

	if ( entityNum < 0 || entityNum >= MAX_GENTITIES || !s_monsters[entityNum].bound ) {
		return defaults[field];
	}

	return s_monsters[entityNum].profileValues[field];
}

// Decide a monster's behavior state-key. Mirrors SV_Lua_BotDecide: writes a
// transient state-key string into `decision`, returns qtrue when a decision was
// produced. C-default from the cached profile is the floor — a monster with no
// Lua "decide" override (hasDecideFn == qfalse) never calls Lua, so the FPS cost
// of the behavior layer is C-only until a character opts in.
int SV_Lua_MonsterDecide( int entityNum, const wbDecideCtx_t *ctx, char *decision, int decisionSize ) {
	lua_State *L;
	int status;

	if ( decision && decisionSize > 0 ) {
		Q_strncpyz( decision, "roam", decisionSize );
	}

	if ( !ctx ) {
		return qfalse;
	}

	if ( entityNum < 0 || entityNum >= MAX_GENTITIES || !s_monsters[entityNum].bound ) {
		return qfalse;
	}

	// Route: character-specific Lua decide override (only when explicitly defined).
	if ( s_monsters[entityNum].hasDecideFn && UserVM_GetState() ) {
		L = UserVM_GetState();
		if ( SV_Lua_MonsterPushMethod( L, entityNum, "decide" ) ) {
			lua_createtable( L, 0, 12 );
			lua_pushnumber( L, ctx->health );
			lua_setfield( L, -2, "health" );
			lua_pushnumber( L, ctx->armor );
			lua_setfield( L, -2, "armor" );
			lua_pushboolean( L, ctx->enemyVisible ? 1 : 0 );
			lua_setfield( L, -2, "enemy_visible" );
			lua_pushnumber( L, ctx->enemyDist );
			lua_setfield( L, -2, "enemy_dist" );
			lua_pushnumber( L, ctx->enemyHealth );
			lua_setfield( L, -2, "enemy_health" );
			lua_pushstring( L, ctx->enemyWeapon );
			lua_setfield( L, -2, "enemy_weapon" );
			lua_pushboolean( L, ctx->underFire ? 1 : 0 );
			lua_setfield( L, -2, "under_fire" );
			lua_pushstring( L, ctx->lastKiller );
			lua_setfield( L, -2, "last_killer" );
			lua_pushstring( L, ctx->currentEnemy );
			lua_setfield( L, -2, "current_enemy" );
			lua_pushnumber( L, ctx->teamScore );
			lua_setfield( L, -2, "team_score" );
			lua_pushnumber( L, ctx->enemyScore );
			lua_setfield( L, -2, "enemy_score" );
			lua_pushstring( L, ctx->gametype );
			lua_setfield( L, -2, "gametype" );
			lua_pushnumber( L, ctx->timeLeft );
			lua_setfield( L, -2, "time_left" );
			/* Awareness inputs (monster behavior layer): heard/sensed the enemy
			 * without sight this tick, and the distance to that source. */
			lua_pushboolean( L, ctx->sensedNoise ? 1 : 0 );
			lua_setfield( L, -2, "sensed_noise" );
			lua_pushnumber( L, ctx->noiseDist );
			lua_setfield( L, -2, "noise_dist" );

			status = lua_pcall( L, 2, 1, 0 );
			if ( status != 0 ) {
				if ( SV_Lua_ShouldPrintError( entityNum, WI_METHOD_DECIDE ) ) {
					const char *err = lua_tostring( L, -1 );
					COM_WARN( LOG_CH(ch_server), "MonsterLua: decide failed for entity %d (%s)\n", entityNum, err ? err : "unknown" );
				}
				lua_settop( L, 0 );
				// Fall through to C logic on Lua error.
			} else if ( lua_isstring( L, -1 ) && decision && decisionSize > 0 ) {
				Q_strncpyz( decision, lua_tostring( L, -1 ), decisionSize );
				lua_settop( L, 0 );
				return qtrue;
			} else {
				lua_settop( L, 0 );
			}
		}
		// Fall through to C logic if method not found or returned non-string.
	}

	// C-driven decision from cached traits — zero Lua calls for monsters without
	// a decide override (identical shape to the bot C-default).
	{
		float *pv      = s_monsters[entityNum].profileValues;
		float aggr     = pv[WI_PROFILE_AGGRESSION];
		float selfPres = pv[WI_PROFILE_SELF_PRESERVE];
		float camp     = pv[WI_PROFILE_CAMP_TENDENCY];

		if ( !ctx->enemyVisible ) {
			if ( camp > 0.5f && decision && decisionSize > 0 ) {
				Q_strncpyz( decision, "ambush", decisionSize );
			}
			// else default "roam" already written above
			return qtrue;
		}

		// Low health + high self-preservation outweighs aggression → retreat
		if ( ctx->health < 30 && selfPres > aggr * 0.5f ) {
			if ( decision && decisionSize > 0 ) {
				Q_strncpyz( decision, "retreat", decisionSize );
			}
			return qtrue;
		}

		// Enemy far away + enough aggression → chase
		if ( ctx->enemyDist > 1000.0f && aggr > 0.3f ) {
			if ( decision && decisionSize > 0 ) {
				Q_strncpyz( decision, "chase", decisionSize );
			}
			return qtrue;
		}

		// Default: enemy visible, fight
		if ( decision && decisionSize > 0 ) {
			Q_strncpyz( decision, "fight", decisionSize );
		}
		return qtrue;
	}
}

// Walk the pre-cached attack index list and return the first attack whose weapon
// is present and has ammo.  Gauntlet attacks are always usable regardless of
// inventory.  No Lua state access at runtime — all resolution happened at load.
int SV_Lua_BotPickWeapon( int clientNum, const wbCombatCtx_t *ctx, char *weaponKey, int weaponKeySize ) {
	int characterHandle;
	int idx;
	int weapon;

	if ( weaponKey && weaponKeySize > 0 ) {
		Q_strncpyz( weaponKey, "mg", weaponKeySize );
	}

	if ( !ctx ) {
		return qfalse;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS || !s_bots[clientNum].bound ) {
		return qfalse;
	}

	characterHandle = s_bots[clientNum].characterHandle;
	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return qfalse;
	}

	if ( !s_characters[characterHandle].inuse ) {
		return qfalse;
	}

	{
		int debugWeapon = Cvar_VariableIntegerValue( "sv_botDebugWeapon" );
		if ( debugWeapon ) {
			Com_Log( SEV_INFO, LOG_CH(ch_server), "client=%d cachedAttackCount=%d\n",
				clientNum, s_characters[characterHandle].cachedAttackCount );
		}

		for ( int i = 0; i < s_characters[characterHandle].cachedAttackCount; i++ ) {
			idx    = s_characters[characterHandle].cachedAttacks[i].attackIndex;
			weapon = bg_attacklist[idx].weapon;

			if ( debugWeapon ) {
				Com_Log( SEV_INFO, LOG_CH(ch_server), "  [%d] shortname='%s' weapon=%d aim_height=%.0f has_weapon=%d has_ammo=%d\n",
					i,
					bg_attacklist[idx].shortname,
					weapon,
					s_characters[characterHandle].cachedAttacks[i].aimHeight,
					( weapon == WP_GAUNTLET ) ? 1 : ( weapon > 0 && weapon < WP_NUM_WEAPONS ? ctx->weapons[weapon] : -1 ),
					( weapon == WP_GAUNTLET ) ? 1 : ( weapon > 0 && weapon < WP_NUM_WEAPONS ? ctx->ammo[weapon] : -1 ) );
			}

			if ( weapon == WP_GAUNTLET ) {
				// gauntlet: always usable, no inventory check
				if ( debugWeapon ) {
					Com_Log( SEV_INFO, LOG_CH(ch_server), "  ^2=> selected '%s' (gauntlet fallback)\n", bg_attacklist[idx].shortname );
				}
				if ( weaponKey && weaponKeySize > 0 ) {
					Q_strncpyz( weaponKey, bg_attacklist[idx].shortname, weaponKeySize );
				}
				return qtrue;
			}

			// NOLINTNEXTLINE(clang-analyzer-security.ArrayBound) — `weapon` is bounded by bg_attacklist enumeration earlier in the loop; analyzer's path doesn't see the bg_attacklist contract
			if ( ctx->weapons[weapon] && ctx->ammo[weapon] > 0 ) {
				if ( debugWeapon ) {
					Com_Log( SEV_INFO, LOG_CH(ch_server), "  ^2=> selected '%s' weapon=%d\n", bg_attacklist[idx].shortname, weapon );
				}
				if ( weaponKey && weaponKeySize > 0 ) {
					Q_strncpyz( weaponKey, bg_attacklist[idx].shortname, weaponKeySize );
				}
				return qtrue;
			}
		}
	}

	if ( Cvar_VariableIntegerValue( "sv_botDebugWeapon" ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "  ^1=> no attack selected (fallback to default 'mg')\n" );
	}

	return qfalse;
}

// Return the aimHeight baked for the first cached attack that uses weaponNum.
// Called from BotAimAtEnemy via a syscall so the C aim code stays Lua-free at runtime.
// Returns 28.0f (center mass) when no matching attack is found or the bot is not Lua-driven.
float SV_Lua_BotGetAttackAimHeight( int clientNum, int weaponNum ) {
	int characterHandle;
	int i, idx;

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS || !s_bots[clientNum].bound ) {
		return 28.0f;
	}

	characterHandle = s_bots[clientNum].characterHandle;
	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return 28.0f;
	}

	if ( !s_characters[characterHandle].inuse ) {
		return 28.0f;
	}

	for ( i = 0; i < s_characters[characterHandle].cachedAttackCount; i++ ) {
		idx = s_characters[characterHandle].cachedAttacks[i].attackIndex;
		if ( bg_attacklist[idx].weapon == weaponNum ) {
			return s_characters[characterHandle].cachedAttacks[i].aimHeight;
		}
	}

	return 28.0f;
}

/* Scale a position-based item score by how much the bot actually needs the item.
 * Returns 0 when the bot cannot benefit at all (full health, weapon owned, etc.).
 * Uses ps directly — no AAS dependency. */
static int SV_Lua_ApplyNeedMultiplier( int clientNum, const wbItemEvalCtx_t *ctx, int score ) {
	playerState_t *ps;
	float mult = 1.0f;

	ps = SV_GameClientNum( clientNum );
	if ( !ps ) {
		return score;
	}

	switch ( ctx->giType ) {
	case IT_HEALTH: {
		int cur = ps->stats[STAT_HEALTH];
		int cap = (strcmp( ctx->itemType, "health_mega" ) == 0) ? 200 : 100;
		mult = (cur >= cap) ? 0.0f : (float)(cap - cur) / (float)cap;
		break;
	}
	case IT_ARMOR: {
		int cur = ps->stats[STAT_ARMOR];
		mult = (cur >= 200) ? 0.0f : (float)(200 - cur) / 200.0f;
		break;
	}
	case IT_WEAPON:
		if ( ctx->giTag > WP_NONE && ctx->giTag < WP_NUM_WEAPONS ) {
			int owned = ( ps->stats[STAT_WEAPONS] >> ctx->giTag ) & 1;
			if ( !owned ) {
				mult = 1.0f;
			} else {
				int cur = ps->ammo[ctx->giTag];
				int cap = bg_weaponlist[ctx->giTag].maxAmmunition;
				mult = (cap > 0 && cur >= cap) ? 0.0f :
				       (cap > 0) ? (float)(cap - cur) / (float)cap : 1.0f;
			}
		}
		break;
	case IT_AMMO:
		if ( ctx->giTag > WP_NONE && ctx->giTag < WP_NUM_WEAPONS ) {
			int owned = ( ps->stats[STAT_WEAPONS] >> ctx->giTag ) & 1;
			if ( !owned ) {
				mult = 0.0f;
			} else {
				int cur = ps->ammo[ctx->giTag];
				int cap = bg_weaponlist[ctx->giTag].maxAmmunition;
				mult = (cap > 0 && cur >= cap) ? 0.0f :
				       (cap > 0) ? (float)(cap - cur) / (float)cap : 1.0f;
			}
		}
		break;
	case IT_POWERUP:
		if ( ctx->giTag > 0 && ctx->giTag < PW_NUM_POWERUPS ) {
			mult = (ps->powerups[ctx->giTag] > sv.time) ? 0.0f : 1.0f;
		}
		break;
	default:
		break;
	}

	// C.5: contested-item penalty — if enemy is 20%+ closer, halve the score
	if ( ctx->itemEnemyDist >= 0.0f && ctx->itemBotDist > 0.0f &&
	     ctx->itemEnemyDist < ctx->itemBotDist * 0.8f ) {
		mult *= 0.5f;
	}

	return (int)( (float)score * mult );
}

// Walk the bot's items[] priority list and score ctx->itemType by its position.
// Position 1 → score 100, position n → score ~(100/n).  Items not in the list
// return 0 (bot has no interest).  The caller applies a travel-time discount on
// top of this base score, so higher position = stronger pull even at distance.
int SV_Lua_BotEvalItem( int clientNum, const wbItemEvalCtx_t *ctx ) {
	lua_State *L;
	int characterHandle;
	int n;
	const char *shortname;

	if ( !ctx || !ctx->itemType[0] || !UserVM_GetState() ) {
		return 0;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS || !s_bots[clientNum].bound ) {
		return 0;
	}

	characterHandle = s_bots[clientNum].characterHandle;
	if ( characterHandle <= 0 || characterHandle >= SV_WI_MAX_CHARACTERS ) {
		return 0;
	}

	if ( !s_characters[characterHandle].inuse || s_characters[characterHandle].botRef == LUA_NOREF ) {
		return 0;
	}

#if FEAT_RECAST_NAVMESH
	if ( Cvar_VariableIntegerValue( "sv_botDebugItem" ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "cl=%d item=%s giType=%d giTag=%d\n",
			clientNum, ctx->itemType, ctx->giType, ctx->giTag );
	}
#endif

	L = UserVM_GetState();
	lua_settop( L, 0 );
	lua_rawgeti( L, LUA_REGISTRYINDEX, s_characters[characterHandle].botRef );
	if ( !lua_istable( L, -1 ) ) {
		lua_settop( L, 0 );
		return 0;
	}

	lua_getfield( L, -1, "items" );
	if ( !lua_istable( L, -1 ) ) {
		lua_settop( L, 0 );
		return 0;
	}

	n = (int)lua_objlen( L, -1 );
	if ( n <= 0 ) {
		lua_settop( L, 0 );
		return 0;
	}

	for ( int i = 1; i <= n; i++ ) {
		lua_rawgeti( L, -1, i );
		if ( lua_type( L, -1 ) == LUA_TSTRING ) {
			shortname = lua_tostring( L, -1 );
			if ( Q_stricmp( shortname, ctx->itemType ) == 0 ) {
				int score = 100 - ( (i - 1) * 100 / n );
				if ( score <= 0 ) score = 1;
				lua_settop( L, 0 );
				return SV_Lua_ApplyNeedMultiplier( clientNum, ctx, score );
			}
		}
		lua_pop( L, 1 );
	}

	lua_settop( L, 0 );
	return SV_Lua_ApplyNeedMultiplier( clientNum, ctx, 20 );
}

int SV_Lua_BotDecide( int clientNum, const wbDecideCtx_t *ctx, char *decision, int decisionSize ) {
	lua_State *L;
	int status;
	int characterHandle;

	if ( decision && decisionSize > 0 ) {
		Q_strncpyz( decision, "roam", decisionSize );
	}

	if ( !ctx ) {
		return qfalse;
	}

	if ( clientNum < 0 || clientNum >= MAX_CLIENTS || !s_bots[clientNum].bound ) {
		return qfalse;
	}

	characterHandle = s_bots[clientNum].characterHandle;

	// Route: character-specific Lua decide override (rare — only explicitly defined functions).
	if ( characterHandle > 0 && characterHandle < SV_WI_MAX_CHARACTERS &&
	     s_characters[characterHandle].inuse && s_characters[characterHandle].hasDecideFn &&
	     UserVM_GetState() ) {
		L = UserVM_GetState();
		if ( SV_Lua_BotPushMethod( L, clientNum, "decide" ) ) {
			lua_createtable( L, 0, 12 );
			lua_pushnumber( L, ctx->health );
			lua_setfield( L, -2, "health" );
			lua_pushnumber( L, ctx->armor );
			lua_setfield( L, -2, "armor" );
			lua_pushboolean( L, ctx->enemyVisible ? 1 : 0 );
			lua_setfield( L, -2, "enemy_visible" );
			lua_pushnumber( L, ctx->enemyDist );
			lua_setfield( L, -2, "enemy_dist" );
			lua_pushnumber( L, ctx->enemyHealth );
			lua_setfield( L, -2, "enemy_health" );
			lua_pushstring( L, ctx->enemyWeapon );
			lua_setfield( L, -2, "enemy_weapon" );
			lua_pushboolean( L, ctx->underFire ? 1 : 0 );
			lua_setfield( L, -2, "under_fire" );
			lua_pushstring( L, ctx->lastKiller );
			lua_setfield( L, -2, "last_killer" );
			lua_pushstring( L, ctx->currentEnemy );
			lua_setfield( L, -2, "current_enemy" );
			lua_pushnumber( L, ctx->teamScore );
			lua_setfield( L, -2, "team_score" );
			lua_pushnumber( L, ctx->enemyScore );
			lua_setfield( L, -2, "enemy_score" );
			lua_pushstring( L, ctx->gametype );
			lua_setfield( L, -2, "gametype" );
			lua_pushnumber( L, ctx->timeLeft );
			lua_setfield( L, -2, "time_left" );

			status = lua_pcall( L, 2, 1, 0 );
			if ( status != 0 ) {
				if ( SV_Lua_ShouldPrintError( clientNum, WI_METHOD_DECIDE ) ) {
					const char *err = lua_tostring( L, -1 );
					COM_WARN( LOG_CH(ch_server), "BotLua: decide failed for client %d (%s)\n", clientNum, err ? err : "unknown" );
				}
				lua_settop( L, 0 );
				// Fall through to C logic on Lua error.
			} else if ( lua_isstring( L, -1 ) && decision && decisionSize > 0 ) {
				Q_strncpyz( decision, lua_tostring( L, -1 ), decisionSize );
				lua_settop( L, 0 );
				return qtrue;
			} else {
				lua_settop( L, 0 );
			}
		}
		// Fall through to C logic if method not found or returned non-string.
	}

	// C-driven decision from cached traits — zero Lua calls for bots without a decide override.
	{
		float *pv      = s_bots[clientNum].profileValues;
		float aggr     = pv[WI_PROFILE_AGGRESSION];
		float selfPres = pv[WI_PROFILE_SELF_PRESERVE];
		float camp     = pv[WI_PROFILE_CAMP_TENDENCY];

		if ( !ctx->enemyVisible ) {
			if ( camp > 0.5f && decision && decisionSize > 0 ) {
				Q_strncpyz( decision, "ambush", decisionSize );
			}
			// else default "roam" already written above
			return qtrue;
		}

		// Low health + high self-preservation outweighs aggression → retreat
		if ( ctx->health < 30 && selfPres > aggr * 0.5f ) {
			if ( decision && decisionSize > 0 ) {
				Q_strncpyz( decision, "retreat", decisionSize );
			}
			return qtrue;
		}

		// Enemy far away + enough aggression → chase
		if ( ctx->enemyDist > 1000.0f && aggr > 0.3f ) {
			if ( decision && decisionSize > 0 ) {
				Q_strncpyz( decision, "chase", decisionSize );
			}
			return qtrue;
		}

		// Default: enemy visible, fight
		if ( decision && decisionSize > 0 ) {
			Q_strncpyz( decision, "fight", decisionSize );
		}
		return qtrue;
	}
}

int SV_Lua_BotOnChat( int clientNum, const char *eventName, const wbChatCtx_t *ctx, char *outChat, int outChatSize ) {
	lua_State *L;
	int status;

	if ( outChat && outChatSize > 0 ) {
		outChat[0] = '\0';
	}

	if ( !ctx || !eventName || !eventName[0] || !UserVM_GetState() ) {
		return qfalse;
	}

	L = UserVM_GetState();
	if ( !SV_Lua_BotPushMethod( L, clientNum, "on_chat" ) ) {
		return qfalse;
	}

	lua_pushstring( L, eventName );

	lua_createtable( L, 0, 11 );
	lua_pushstring( L, ctx->victim );
	lua_setfield( L, -2, "victim" );
	lua_pushstring( L, ctx->killer );
	lua_setfield( L, -2, "killer" );
	lua_pushstring( L, ctx->weapon );
	lua_setfield( L, -2, "weapon" );
	lua_pushnumber( L, ctx->distance );
	lua_setfield( L, -2, "distance" );
	lua_pushnumber( L, ctx->count );
	lua_setfield( L, -2, "count" );
	lua_pushboolean( L, ctx->won ? 1 : 0 );
	lua_setfield( L, -2, "won" );
	lua_pushnumber( L, ctx->score );
	lua_setfield( L, -2, "score" );
	lua_pushboolean( L, ctx->team ? 1 : 0 );
	lua_setfield( L, -2, "team" );
	lua_pushstring( L, ctx->sender );
	lua_setfield( L, -2, "sender" );
	lua_pushstring( L, ctx->text );
	lua_setfield( L, -2, "text" );
	lua_pushstring( L, ctx->map );
	lua_setfield( L, -2, "map" );
	lua_pushstring( L, ctx->gametype );
	lua_setfield( L, -2, "gametype" );

	status = lua_pcall( L, 3, 1, 0 );
	if ( status != 0 ) {
		if ( SV_Lua_ShouldPrintError( clientNum, WI_METHOD_ON_CHAT ) ) {
			const char *err = lua_tostring( L, -1 );
			COM_WARN( LOG_CH(ch_server), "BotLua: on_chat failed for client %d (%s)\n", clientNum, err ? err : "unknown" );
		}
		lua_settop( L, 0 );
		return qfalse;
	}

	if ( lua_isstring( L, -1 ) && outChat && outChatSize > 0 ) {
		Q_strncpyz( outChat, lua_tostring( L, -1 ), outChatSize );
		lua_settop( L, 0 );
		return outChat[0] ? qtrue : qfalse;
	}

	lua_settop( L, 0 );
	return qfalse;
}

// ─── Bot verification tools ──────────────────────────────────────────────────

// Characteristics that changed scale between old Q3 and new Lua system:
//   VIEW_MAXCHANGE: old [1,360] degrees → new normalized [0,1]
//   REACTIONTIME:  old [0,5] seconds   → new normalized [0,1]
// These are shown in output but excluded from the mismatch count.
static qboolean SV_BotVerifyIsLegacyScale( int idx ) {
	return ( idx == CHARACTERISTIC_VIEW_MAXCHANGE ||
	         idx == CHARACTERISTIC_REACTIONTIME ) ? qtrue : qfalse;
}

// Map "CHARACTERISTIC_X" string → CHARACTERISTIC_* index.
// Strips the 15-char prefix, lowercases, looks up in s_characteristicNames[].
// Returns -1 for unknown / string-only fields.
static int SV_BotVerifyCharNameToIndex( const char *name ) {
	char lower[64];
	int i, j;
	const char *src;

	if ( Q_stricmpn( name, "CHARACTERISTIC_", 15 ) != 0 ) {
		return -1;
	}
	src = name + 15;
	for ( j = 0; j < 63 && src[j]; j++ ) {
		lower[j] = tolower( (unsigned char)src[j] );
	}
	lower[j] = '\0';

	for ( i = 0; s_characteristicNames[i].name; i++ ) {
		if ( strcmp( s_characteristicNames[i].name, lower ) == 0 ) {
			return s_characteristicNames[i].index;
		}
	}
	return -1;
}

// Parse old _c.c botfile and interpolate values for the requested skill (1-5).
// Returns qtrue if the file was found and parsed.
static qboolean SV_BotVerifyParseOldFile(
    const char *charName,
    int requestedSkill,
    float outVals[SV_WI_MAX_INDEX],
    qboolean outValid[SV_WI_MAX_INDEX]
) {
	char path[MAX_QPATH];
	char *fileData;
	int fileLen;
	const char *p;
	const char *tok;
	int curSkill, inBlock, idx, i;

	float blocks[5][SV_WI_MAX_INDEX];
	qboolean bValid[5][SV_WI_MAX_INDEX];
	qboolean bPresent[5];

	Com_sprintf( path, sizeof( path ), "botfiles/bots/%s_c.c", charName );
	fileLen = FS_ReadFile( path, (void **)&fileData );
	if ( fileLen <= 0 || !fileData ) {
		return qfalse;
	}

	memset( blocks, 0, sizeof( blocks ) );
	memset( bValid, 0, sizeof( bValid ) );
	memset( bPresent, 0, sizeof( bPresent ) );

	p = fileData;
	curSkill = -1;
	inBlock = 0;

	ComParser parser = { 0 };
	while ( *(tok = COM_ParseExt( &parser, &p, qtrue )) ) {
		// Skip preprocessor directives (#include etc.)
		if ( tok[0] == '#' ) {
			COM_ParseExt( &parser, &p, qfalse );
			continue;
		}

		if ( !strcmp( tok, "{" ) ) {
			inBlock = 1;
			continue;
		}
		if ( !strcmp( tok, "}" ) ) {
			inBlock = 0;
			curSkill = -1;
			continue;
		}

		if ( !inBlock && !strcmp( tok, "skill" ) ) {
			const char *numStr = COM_ParseExt( &parser, &p, qfalse );
			if ( numStr && *numStr ) {
				int sn = atoi( numStr );
				if ( sn >= 1 && sn <= 5 ) {
					curSkill = sn;
					bPresent[sn - 1] = qtrue;
				}
			}
			continue;
		}

		if ( inBlock && curSkill >= 1 && curSkill <= 5 ) {
			idx = SV_BotVerifyCharNameToIndex( tok );
			// Read value token (COM_ParseExt strips quotes from strings)
			const char *valStr = COM_ParseExt( &parser, &p, qfalse );
			if ( !valStr || !*valStr ) {
				break;
			}
			if ( idx >= 0 && idx < SV_WI_MAX_INDEX ) {
				char fc = valStr[0];
				// Numeric values start with digit, minus, or dot
				if ( (fc >= '0' && fc <= '9') || fc == '-' || fc == '.' ) {
					blocks[curSkill - 1][idx] = (float)atof( valStr );
					bValid[curSkill - 1][idx] = qtrue;
				}
			}
			continue;
		}
	}

	FS_FreeFile( fileData );

	// Interpolate between the two adjacent skill blocks
	{
		int lowerSkill = -1, upperSkill = -1;
		float t;

		for ( i = 1; i <= 5; i++ ) {
			if ( bPresent[i - 1] ) {
				if ( i <= requestedSkill ) lowerSkill = i;
				if ( i >= requestedSkill && upperSkill == -1 ) upperSkill = i;
			}
		}

		if ( lowerSkill == -1 && upperSkill == -1 ) {
			FS_FreeFile( fileData );
			return qfalse;
		}
		if ( lowerSkill == -1 ) lowerSkill = upperSkill;
		if ( upperSkill == -1 ) upperSkill = lowerSkill;

		t = ( lowerSkill == upperSkill ) ? 0.0f
		    : (float)( requestedSkill - lowerSkill ) / (float)( upperSkill - lowerSkill );

		memset( outVals, 0, sizeof( float ) * SV_WI_MAX_INDEX );
		memset( outValid, 0, sizeof( qboolean ) * SV_WI_MAX_INDEX );

		for ( idx = 0; idx < SV_WI_MAX_INDEX; idx++ ) {
			qboolean inLo = bValid[lowerSkill - 1][idx];
			qboolean inHi = bValid[upperSkill - 1][idx];
			float loVal, hiVal;

			if ( !inLo && !inHi ) continue;

			outValid[idx] = qtrue;
			loVal = inLo ? blocks[lowerSkill - 1][idx] : 0.0f;
			hiVal = inHi ? blocks[upperSkill - 1][idx] : 0.0f;
			outVals[idx] = loVal + ( hiVal - loVal ) * t;
		}
	}

	return qtrue;
}

// Load Lua characteristic_values for charName at skillNorm directly from Lua,
// without touching the s_characters[] cache (so live bots are unaffected).
static qboolean SV_BotVerifyLoadLuaValues(
    const char *charName,
    float skillNorm,
    float newVals[SV_WI_MAX_INDEX],
    qboolean newValid[SV_WI_MAX_INDEX]
) {
	lua_State *L = UserVM_GetState();
	int status;

	if ( !L ) {
		return qfalse;
	}

	lua_settop( L, 0 );
	lua_getglobal( L, "wired" );
	lua_getfield( L, -1, "load_character" );
	lua_remove( L, -2 );
	if ( !lua_isfunction( L, -1 ) ) {
		lua_settop( L, 0 );
		return qfalse;
	}
	lua_pushstring( L, charName );
	lua_pushnumber( L, (double)skillNorm );
	status = lua_pcall( L, 2, 1, 0 );
	if ( status != 0 ) {
		const char *err = lua_tostring( L, -1 );
		COM_WARN( LOG_CH(ch_server), "bot_verify_character: Lua error for '%s': %s\n",
		            charName, err ? err : "unknown" );
		lua_settop( L, 0 );
		return qfalse;
	}

	if ( !lua_istable( L, -1 ) ) {
		lua_settop( L, 0 );
		return qfalse;
	}

	memset( newVals, 0, sizeof( float ) * SV_WI_MAX_INDEX );
	memset( newValid, 0, sizeof( qboolean ) * SV_WI_MAX_INDEX );

	lua_getfield( L, -1, "characteristic_values" );
	if ( lua_istable( L, -1 ) ) {
		lua_pushnil( L );
		while ( lua_next( L, -2 ) ) {
			if ( lua_type( L, -2 ) == LUA_TNUMBER && lua_type( L, -1 ) == LUA_TNUMBER ) {
				int key = (int)lua_tointeger( L, -2 );
				if ( key >= 0 && key < SV_WI_MAX_INDEX ) {
					newVals[key] = (float)lua_tonumber( L, -1 );
					newValid[key] = qtrue;
				}
			}
			lua_pop( L, 1 );
		}
	}
	lua_settop( L, 0 );
	return qtrue;
}

// bot_verify_character <name> <skill>
// Parses the legacy botfiles/bots/<name>_c.c, loads the Lua character values,
// and prints a side-by-side comparison flagging any mismatch > 0.01.
void SV_BotVerifyCharacter_f( void ) {
	const char *charName;
	int skill, i;
	float skillNorm;
	float oldVals[SV_WI_MAX_INDEX], newVals[SV_WI_MAX_INDEX];
	qboolean oldValid[SV_WI_MAX_INDEX], newValid[SV_WI_MAX_INDEX];
	int matchCount = 0, mismatchCount = 0, skipCount = 0;

	if ( Cmd_Argc() < 3 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "Usage: bot_verify_character <name> <skill>\n"
		            "  name  - character name (e.g., visor, daemia, grunt)\n"
		            "  skill - integer skill level 1-5\n" );
		return;
	}

	charName = Cmd_Argv( 1 );
	skill = atoi( Cmd_Argv( 2 ) );

	if ( skill < 1 || skill > 5 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "bot_verify_character: skill must be 1-5\n" );
		return;
	}

	skillNorm = (float)( skill - 1 ) * 0.25f;

	if ( !SV_BotVerifyParseOldFile( charName, skill, oldVals, oldValid ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "bot_verify_character: no legacy botfile for '%s' "
		            "(botfiles/bots/%s_c.c not found)\n",
		            charName, charName );
		Com_Log( SEV_INFO, LOG_CH(ch_server), "  Expected for new characters (keel, anarki, crash).\n" );
		return;
	}

	if ( !SV_BotVerifyLoadLuaValues( charName, skillNorm, newVals, newValid ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "bot_verify_character: failed to load Lua character '%s'\n", charName );
		return;
	}

	Com_Log( SEV_INFO, LOG_CH(ch_server), "\nbot_verify_character: %s  skill=%d (norm=%.2f)\n\n",
	            charName, skill, skillNorm );
	Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8s  %-8s  %s\n",
	            "characteristic", "old", "new", "status" );
	Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8s  %-8s  ------\n",
	            "----------------------------------", "--------", "--------" );

	for ( i = 0; s_characteristicNames[i].name; i++ ) {
		int idx = s_characteristicNames[i].index;
		const char *cname = s_characteristicNames[i].name;
		float oldVal, newVal, diff;

		if ( !oldValid[idx] && !newValid[idx] ) {
			continue;
		}

		oldVal = oldValid[idx] ? oldVals[idx] : 0.0f;
		newVal = newValid[idx] ? newVals[idx] : 0.0f;
		diff = oldVal - newVal;
		if ( diff < 0.0f ) diff = -diff;

		if ( SV_BotVerifyIsLegacyScale( idx ) ) {
			Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8.4f  %-8.4f  ^6SCALE_DIFF (legacy range)\n",
			            cname, oldVal, newVal );
			skipCount++;
		} else if ( oldValid[idx] && !newValid[idx] ) {
			float def = SV_Lua_DefaultCharacteristicNormalized( idx, skillNorm );
			float defDiff = oldVal - def;
			if ( defDiff < 0.0f ) defDiff = -defDiff;
			if ( defDiff > 0.01f ) {
				Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8.4f  ^1(undef)^7   ^1MISSING (def=%.4f, diff=%.4f)\n",
				            cname, oldVal, def, defDiff );
				mismatchCount++;
			} else {
				Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8.4f  %-8s  ^3MISSING (def~=old)\n",
				            cname, oldVal, "(undef)" );
				matchCount++;
			}
		} else if ( !oldValid[idx] && newValid[idx] ) {
			Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8s  %-8.4f  ^2NEW_ONLY\n",
			            cname, "(none)", newVal );
			matchCount++;
		} else if ( diff > 0.01f ) {
			Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8.4f  %-8.4f  ^1MISMATCH (diff=%.4f)\n",
			            cname, oldVal, newVal, diff );
			mismatchCount++;
		} else {
			Com_Log( SEV_INFO, LOG_CH(ch_server), "%-34s  %-8.4f  %-8.4f  ^2OK\n",
			            cname, oldVal, newVal );
			matchCount++;
		}
	}

	Com_Log( SEV_INFO, LOG_CH(ch_server), "\nSummary: %s skill=%d -- %d match, %d mismatch, %d scale-skipped\n",
	            charName, skill, matchCount, mismatchCount, skipCount );
	if ( mismatchCount == 0 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "All comparable values match.\n\n" );
	} else {
		COM_WARN( LOG_CH(ch_server), "Fix %d mismatch(es) in apps/q3now/content/characters/%s/main.lua\n\n",
		          mismatchCount, charName );
	}
}

// Eagerly load all characters from characters/ at Lua init time so that
// SV_Lua_GetCharacterDisplayName (and future field lookups) are pure registry
// reads — no per-spawn Lua calls.
static int SV_Characters_Preload( void ) {
	char **dirs;
	int numDirs, i, loaded = 0;

	dirs = FS_ListDirectories( "characters", &numDirs );
	if ( !dirs ) {
		return 0;
	}

	for ( i = 0; i < numDirs; i++ ) {
		if ( dirs[i][0] == '_' ) continue;

		if ( SV_Lua_LoadCharacter( dirs[i], 0.5f ) )
			loaded++;
	}
	FS_FreeFileList( dirs );

	return loaded;
}

qboolean SV_Lua_GetCharacterDisplayName( const char *name, char *out, int outSize ) {
	int i;

	out[0] = '\0';
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, name ) ) {
			Q_strncpyz( out,
			            s_templates[i].displayName[0] ? s_templates[i].displayName : name,
			            outSize );
			return qtrue;
		}
	}
	return qfalse;
}

qboolean SV_Lua_GetCharacterPrimaryModel( const char *name, char *out, int outSize ) {
	int i;

	out[0] = '\0';
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, name ) ) {
			if ( !s_templates[i].primaryModel[0] ) return qfalse;
			Q_strncpyz( out, s_templates[i].primaryModel, outSize );
			return qtrue;
		}
	}
	return qfalse;
}

// Return a character's manifest collision hull as "minsx minsy minsz maxsx maxsy maxsz".
// Returns qfalse when the character is unknown or its manifest declares no bbox — the
// caller then keeps its own default hull.
qboolean SV_Lua_GetCharacterBBox( const char *name, char *out, int outSize ) {
	int i;

	out[0] = '\0';
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, name ) ) {
			if ( !s_templates[i].hasBBox ) {
				return qfalse;
			}
			Com_sprintf( out, outSize, "%f %f %f %f %f %f",
				s_templates[i].bboxMins[0], s_templates[i].bboxMins[1], s_templates[i].bboxMins[2],
				s_templates[i].bboxMaxs[0], s_templates[i].bboxMaxs[1], s_templates[i].bboxMaxs[2] );
			return qtrue;
		}
	}
	return qfalse;
}

// Return a character's manifest movement mode string ("ground"/"fly"/"swim"). Returns
// qfalse when the character is unknown or its manifest declares no movement — the caller
// then defaults to ground.
qboolean SV_Lua_GetCharacterMovement( const char *name, char *out, int outSize ) {
	int i;

	out[0] = '\0';
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, name ) ) {
			if ( !s_templates[i].movement[0] ) {
				return qfalse;
			}
			Q_strncpyz( out, s_templates[i].movement, outSize );
			return qtrue;
		}
	}
	return qfalse;
}

// Return a character's manifest attack mode string ("melee"/"ranged"). Returns qfalse
// when the character is unknown or its manifest declares no attack — the caller then
// defaults to melee.
qboolean SV_Lua_GetCharacterAttack( const char *name, char *out, int outSize ) {
	int i;

	out[0] = '\0';
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, name ) ) {
			if ( !s_templates[i].attack[0] ) {
				return qfalse;
			}
			Q_strncpyz( out, s_templates[i].attack, outSize );
			return qtrue;
		}
	}
	return qfalse;
}

// Return a character's manifest `can_activate` flag as "1"/"0". Returns qfalse when the
// character is unknown OR its manifest omits the key — the caller then applies its own
// default (a plain bot can activate). Only an explicitly declared boolean yields "0"/"1".
qboolean SV_Lua_GetCharacterCanActivate( const char *name, char *out, int outSize ) {
	int i;

	out[0] = '\0';
	for ( i = 0; i < s_numTemplates; i++ ) {
		if ( s_templates[i].inuse && !Q_stricmp( s_templates[i].name, name ) ) {
			if ( !s_templates[i].canActivateSet ) {
				return qfalse;   // manifest omits the key → caller defaults
			}
			Q_strncpyz( out, s_templates[i].canActivate ? "1" : "0", outSize );
			return qtrue;
		}
	}
	return qfalse;
}

int SV_Lua_GetCharacterCount( void ) {
	return s_numTemplates;
}

qboolean SV_Lua_GetCharacterAt( int index, char *out, int outSize ) {
	if ( index < 0 || index >= s_numTemplates ) {
		out[0] = '\0';
		return qfalse;
	}
	Q_strncpyz( out, s_templates[index].name, outSize );
	return qtrue;
}

// bot_debug_weapons <botname|off>
// Sets the cvar that game code reads to enable per-frame weapon debug output.
void SV_BotDebugWeapons_f( void ) {
	if ( Cmd_Argc() < 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_server), "Usage: bot_debug_weapons <botname|off>\n"
		            "  botname - track weapon selection for this bot (100 frames)\n"
		            "  off     - disable weapon debug output\n" );
		return;
	}

	if ( !Q_stricmp( Cmd_Argv( 1 ), "off" ) ) {
		Cvar_Set( "bot_debug_weapon", "" );
		Com_Log( SEV_INFO, LOG_CH(ch_server), "bot_debug_weapons: disabled\n" );
	} else {
		Cvar_Set( "bot_debug_weapon", Cmd_Argv( 1 ) );
		Com_Log( SEV_INFO, LOG_CH(ch_server), "bot_debug_weapons: tracking '%s' for up to 100 frames\n", Cmd_Argv( 1 ) );
	}
}
