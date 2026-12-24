// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// cg_main.c -- initialization and primary entry point for cgame
#include "cg_local.h"
#include "wired/wired_build_stamp.h" // WIRED_BUILD_ID / WIRED_BUILD_DATE (this VM's own stamp)

#if defined( WASM_MODULE )
LOG_DECLARE_CHANNEL( ch_cgame, "cgame" ); // for the VM-IPC ABI handshake log line
#endif

/* TA UI display context removed -- Wired UI handles menus/HUD */

int forceSameCharacterModificationCount = -1;

void CG_Init( int serverMessageNum, int serverCommandSequence, int clientNum );
void CG_Shutdown( void );
void CG_RenderViewport( int viewportKey );


/*
================
vmMain

This is the only way control passes into the module.
This must be the very first function compiled into the .q3vm file
================
*/
#if defined( __EMSCRIPTEN__ )
Q_EXPORT intptr_t vmMain( int command, int arg0, int arg1, int arg2 )
{
#else
Q_EXPORT intptr_t vmMain( int command, int arg0, int arg1, int arg2, int arg3, int arg4, int arg5, int arg6, int arg7,
						  int arg8, int arg9, int arg10, int arg11 )
{
#endif

	switch ( command ) {
	case CG_INIT:
		CG_Init( arg0, arg1, arg2 );
		return 0;
	case CG_SHUTDOWN:
		CG_Shutdown();
		return 0;
	case CG_CONSOLE_COMMAND:
		return CG_ConsoleCommand();
	case CG_DRAW_ACTIVE_FRAME:
		CG_DrawActiveFrame( arg0, arg1, arg2 );
		return 0;
	case CG_CROSSHAIR_PLAYER:
		return CG_CrosshairPlayer();
	case CG_LAST_ATTACKER:
		return CG_LastAttacker();
	case CG_KEY_EVENT:
		CG_KeyEvent( arg0, arg1 );
		return 0;
	case CG_MOUSE_EVENT: {
		// dx/dy arrive bit-cast to int (the engine's float-over-VM
		// convention); decode back to float — sub-pixel mouse precision.
		floatint_t dx, dy;
		dx.i = arg0;
		dy.i = arg1;
		CG_MouseEvent( dx.f, dy.f );
	}
		return 0;
	case CG_EVENT_HANDLING:
		CG_EventHandling( arg0 );
		return 0;
	case CG_RENDER_VIEWPORT:
		CG_RenderViewport( arg0 ); /* arg0 = wuiViewportKey_t */
		return 0;
	default:
		Com_Terminate( TERM_CLIENT_DROP, "vmMain: unknown command %i", command );
		break;
	}
	return -1;
}


cg_t				  cg;
cgs_t				  cgs;
centity_t			  cg_entities[MAX_GENTITIES];
weaponInfo_t		  cg_weapons[MAX_WEAPONS];
itemInfo_t			  cg_items[MAX_ITEMS];
botDirectiveDisplay_t cg_botDirectives[MAX_CLIENTS];


vmCvar_t cg_centertime;
vmCvar_t cg_runpitch;
vmCvar_t cg_runroll;
vmCvar_t cg_bobup;
vmCvar_t cg_bobpitch;
vmCvar_t cg_bobroll;
vmCvar_t cg_swingSpeed;
vmCvar_t cg_gibs;
#if FEAT_MUSIC_PLAYLIST
vmCvar_t cg_music;
#endif
vmCvar_t cg_drawSnapshot;
vmCvar_t cg_draw3dIcons;
vmCvar_t cg_drawIcons;
vmCvar_t cg_drawAmmoWarning;
vmCvar_t cg_drawCrosshairNames;
vmCvar_t cg_drawRewards;
vmCvar_t cg_crosshairSize;
vmCvar_t cg_crosshairAlpha;
vmCvar_t cg_crosshairHealth;
vmCvar_t cg_crosshairColor;
vmCvar_t cg_drawHUD;
vmCvar_t cg_animSpeed;
vmCvar_t cg_debugAnim;
vmCvar_t cg_debugPosition;
vmCvar_t cg_debugEvents;
vmCvar_t cg_debugCharacterSkin;
vmCvar_t cg_drawBBox;
vmCvar_t cg_drawBBoxEnt;
vmCvar_t cg_errorDecay;
vmCvar_t cg_nopredict;
vmCvar_t cg_noPlayerAnims;
vmCvar_t cg_showmiss;
vmCvar_t cg_footsteps;
vmCvar_t cg_drawGun;
vmCvar_t cg_gun_frame;
vmCvar_t cg_gunX;
vmCvar_t cg_gunY;
vmCvar_t cg_gunZ;
vmCvar_t cl_splitScreen;
vmCvar_t cg_tracerChance;
vmCvar_t cg_hitscanImpactDetail;
vmCvar_t cg_tracerWidth;
vmCvar_t cg_tracerLength;
vmCvar_t cg_autoswitch;
vmCvar_t cg_ignore;
vmCvar_t cg_simpleItems;
vmCvar_t cg_fov;
vmCvar_t cg_zoomFov;
vmCvar_t cg_thirdPerson;
vmCvar_t cg_thirdPersonRange;
vmCvar_t cg_thirdPersonAngle;
#if FEAT_THIRD_PERSON
vmCvar_t cg_thirdPersonFadeStart;
vmCvar_t cg_thirdPersonFadeEnd;
vmCvar_t cg_thirdPersonSide;
vmCvar_t cg_thirdPersonFov;
vmCvar_t cg_thirdPersonAlpha;
vmCvar_t cg_fovTransitionTime;
#endif
#if FEAT_ZNUDGE
vmCvar_t cg_znudge;
vmCvar_t cg_znSmoothweight;
vmCvar_t cg_znProjectiles;
vmCvar_t cg_znOffset;
vmCvar_t cg_znPingWeight;
vmCvar_t cg_znGravity;
vmCvar_t cg_znMaxclips;
vmCvar_t cg_znClimbheight;
vmCvar_t cg_znRunningspeed;
vmCvar_t cg_znDrawball;
#endif
vmCvar_t cg_lagometer;
vmCvar_t cg_synchronousClients;
vmCvar_t cg_teamChatTime;
vmCvar_t cg_teamChatHeight;
vmCvar_t cg_stats;
vmCvar_t cg_buildScript;
vmCvar_t cg_forceSameCharacter;
vmCvar_t cg_visorIQM;
vmCvar_t cg_playerTint, cg_teamTint[TEAM_NUM_TEAMS];
vmCvar_t cg_paused;
vmCvar_t cg_blood;
vmCvar_t cg_predictItems;
vmCvar_t cg_deferPlayers;
vmCvar_t cg_teamOverlayUserinfo;
vmCvar_t cg_drawFriend;
vmCvar_t cg_teamChatsOnly;
vmCvar_t cg_noVoiceChats;
vmCvar_t cg_noVoiceText;
vmCvar_t cg_scorePlums;
vmCvar_t cg_smoothClients;
vmCvar_t pmove_fixed;
//vmCvar_t	cg_pmove_fixed;
vmCvar_t pmove_msec;
#if FEAT_FAST_WEAPON_SWITCH
vmCvar_t cg_fastWeaponSwitch;
#endif
#if FEAT_ATMOSPHERIC
vmCvar_t cg_atmosphericEffects;
#endif
#if FEAT_ENV_LIGHTS
vmCvar_t cg_envLights;
#endif
#if FEAT_LENS_FLARES
vmCvar_t cg_lensFlare;
vmCvar_t cg_missileFlare;
vmCvar_t cg_powerupFlares;
vmCvar_t cg_halo;
#endif
#if FEAT_SPECTATOR_OUTLINES
vmCvar_t cg_specOutlines;
#endif
vmCvar_t cg_pmove_msec;
vmCvar_t cg_cameraMode;
vmCvar_t cg_cameraOrbit;
vmCvar_t cg_cameraOrbitDelay;
vmCvar_t cg_timescaleFadeEnd;
vmCvar_t cg_timescaleFadeSpeed;
vmCvar_t cg_timescale;
vmCvar_t r_pinFrameTime;
vmCvar_t cg_noTaunt;
vmCvar_t cg_noProjectileTrail;

#if FEAT_TA_UI
vmCvar_t cg_currentSelectedPlayer;
vmCvar_t cg_currentSelectedPlayerName;
#endif
vmCvar_t cg_envGroundDusty;
vmCvar_t cg_envTemperature;
vmCvar_t cg_envSunElevation;
vmCvar_t cg_envSunAzimuth;
#if FEAT_OVERLOAD
vmCvar_t cg_obeliskRespawnDelay;
#endif
vmCvar_t cg_switchToEmpty;
vmCvar_t cg_stretch;
vmCvar_t cg_fovAspectAdjust;
vmCvar_t cg_viewbob;
vmCvar_t cg_viewkick;
vmCvar_t cg_drawSpeed;
vmCvar_t cg_drawBotDirectives;
#if FEAT_FOLLOW_KILLER
vmCvar_t cg_followKiller;
#endif
#if FEAT_AUTO_DEMO
vmCvar_t cg_autoRecord;
vmCvar_t cg_autoJoin;
#endif
#if FEAT_IMPACT_SPARKS
vmCvar_t cg_impactSparks;
#endif
vmCvar_t cg_hitSounds;

typedef struct {
	vmCvar_t *vmCvar;
	char	 *cvarName;
	char	 *defaultString;
	int		  cvarFlags;
} cvarTable_t;

static cvarTable_t cvarTable[] = {
	{ &cg_ignore, "cg_ignore", "0", 0 }, // used for debugging
	{ &cg_autoswitch, "cg_autoswitch", "0", CVAR_ARCHIVE },
	{ &cg_drawGun, "cg_drawGun", "1", CVAR_ARCHIVE },
	{ &cg_zoomFov, "cg_zoomfov", "22.5", CVAR_ARCHIVE },
	{ &cg_fov, "cg_fov", "90", CVAR_ARCHIVE },
	{ &cg_gibs, "cg_gibs", "1", CVAR_ARCHIVE },
#if FEAT_MUSIC_PLAYLIST
	{ &cg_music, "cg_music", "0", CVAR_ARCHIVE },
#endif
	{ &cg_drawHUD, "cg_drawHUD", "1", CVAR_ARCHIVE },
	{ &cg_drawSnapshot, "cg_drawSnapshot", "0", CVAR_ARCHIVE },
	{ &cg_draw3dIcons, "cg_draw3dIcons", "1", CVAR_ARCHIVE },
	{ &cg_drawIcons, "cg_drawIcons", "1", CVAR_ARCHIVE },
	{ &cg_drawAmmoWarning, "cg_drawAmmoWarning", "1", CVAR_ARCHIVE },
	{ &cg_drawCrosshairNames, "cg_drawCrosshairNames", "1", CVAR_ARCHIVE },
	{ &cg_drawRewards, "cg_drawRewards", "1", CVAR_ARCHIVE },
	{ &cg_crosshairSize, "cg_crosshairSize", "48", CVAR_ARCHIVE },
	{ &cg_crosshairAlpha, "cg_crosshairAlpha", "1.0", CVAR_ARCHIVE },
	{ &cg_crosshairHealth, "cg_crosshairHealth", "1", CVAR_ARCHIVE },
	{ &cg_crosshairColor, "cg_crosshairColor", "white", CVAR_ARCHIVE },
	{ &cg_simpleItems, "cg_simpleItems", "0", CVAR_ARCHIVE },
	{ &cg_lagometer, "cg_lagometer", "1", CVAR_ARCHIVE },
	{ &cg_gunX, "cg_gunX", "0", CVAR_CHEAT },
	{ &cg_gunY, "cg_gunY", "0", CVAR_CHEAT },
	{ &cg_gunZ, "cg_gunZ", "0", CVAR_CHEAT },
	// Couples the main_scene + camera viewports in world_main.wui: 0 =
	// full-screen main view (camera itemDef hidden, provider dormant);
	// 1 = 50/50 split (left main / right camera). Cheat-gated.
	{ &cl_splitScreen, "cl_splitScreen", "0", CVAR_CHEAT },
	{ &cg_centertime, "cg_centertime", "3", CVAR_CHEAT },
	{ &cg_runpitch, "cg_runpitch", "0.002", CVAR_ARCHIVE },
	{ &cg_runroll, "cg_runroll", "0.005", CVAR_ARCHIVE },
	{ &cg_bobup, "cg_bobup", "0.005", CVAR_CHEAT },
	{ &cg_bobpitch, "cg_bobpitch", "0.002", CVAR_ARCHIVE },
	{ &cg_bobroll, "cg_bobroll", "0.002", CVAR_ARCHIVE },
	{ &cg_swingSpeed, "cg_swingSpeed", "0.3", CVAR_CHEAT },
	{ &cg_animSpeed, "cg_animspeed", "1", CVAR_CHEAT },
	{ &cg_debugAnim, "cg_debuganim", "0", CVAR_CHEAT },
	{ &cg_debugPosition, "cg_debugposition", "0", CVAR_CHEAT },
	{ &cg_debugEvents, "cg_debugevents", "0", CVAR_CHEAT },
	{ &cg_debugCharacterSkin, "cg_debugCharacterSkin", "0", CVAR_CHEAT },
	/* 0 off, 1 depth-tested boxes, 2 also an inflated translucent box. CVAR_CHEAT
	   (needs sv_cheats 1) and deliberately NOT _DEBUG-gated: the automated capture
	   harness runs whatever build is installed, and a debug aid the harness cannot
	   reach is a debug aid that never gets used — see poscheck, which is _DEBUG-only
	   and therefore simply absent whenever a release binary is under test. */
	{ &cg_drawBBox, "cg_drawBBox", "0", CVAR_CHEAT },
	/* -1 = every entity; otherwise only this entity number, as printed by the
	   server's `poscheck` area list. */
	{ &cg_drawBBoxEnt, "cg_drawBBoxEnt", "-1", CVAR_CHEAT },
	{ &cg_errorDecay, "cg_errordecay", "100", 0 },
	{ &cg_nopredict, "cg_nopredict", "0", 0 },
	{ &cg_noPlayerAnims, "cg_noplayeranims", "0", CVAR_CHEAT },
	{ &cg_showmiss, "cg_showmiss", "0", 0 },
	{ &cg_footsteps, "cg_footsteps", "1", CVAR_CHEAT },
	{ &cg_tracerChance, "cg_tracerchance", "0.4", CVAR_CHEAT },
	// 1 = Quake 4 SP-authored layer counts; 0 = its compact MP recipe family.
	// Both tiers preserve every impact position and decal.
	{ &cg_hitscanImpactDetail, "cg_hitscanImpactDetail", "1", CVAR_ARCHIVE },
	{ &cg_tracerWidth, "cg_tracerwidth", "1", CVAR_CHEAT },
	{ &cg_tracerLength, "cg_tracerlength", "100", CVAR_CHEAT },
#if FEAT_THIRD_PERSON
	{ &cg_thirdPersonRange, "cg_thirdPersonRange", "80", CVAR_ARCHIVE },
#else
	{ &cg_thirdPersonRange, "cg_thirdPersonRange", "40", CVAR_CHEAT },
#endif
	{ &cg_thirdPersonAngle, "cg_thirdPersonAngle", "0", CVAR_CHEAT },
	{ &cg_thirdPerson, "cg_thirdPerson", "0", 0 },
#if FEAT_THIRD_PERSON
	{ &cg_thirdPersonFadeStart, "cg_thirdPersonFadeStart", "60", CVAR_ARCHIVE },
	{ &cg_thirdPersonFadeEnd, "cg_thirdPersonFadeEnd", "20", CVAR_ARCHIVE },
	{ &cg_thirdPersonSide, "cg_thirdPersonSide", "16", CVAR_ARCHIVE },
	{ &cg_thirdPersonFov, "cg_thirdPersonFov", "90", CVAR_ARCHIVE },
	{ &cg_thirdPersonAlpha, "cg_thirdPersonAlpha", "-1", 0 },
	{ &cg_fovTransitionTime, "cg_fovTransitionTime", "150", CVAR_ARCHIVE },
#endif
#if FEAT_ZNUDGE
	{ &cg_znudge, "cg_znudge", "1", CVAR_ARCHIVE },
	{ &cg_znSmoothweight, "cg_znSmoothweight", "0.3", CVAR_ARCHIVE },
	{ &cg_znProjectiles, "cg_znProjectiles", "1", CVAR_ARCHIVE },
	{ &cg_znOffset, "cg_znOffset", "0", CVAR_ARCHIVE },
	{ &cg_znPingWeight, "cg_znPingWeight", "0.05", CVAR_ARCHIVE },
	{ &cg_znGravity, "cg_znGravity", "800", CVAR_ARCHIVE },
	{ &cg_znMaxclips, "cg_znMaxclips", "5", CVAR_ARCHIVE },
	{ &cg_znClimbheight, "cg_znClimbheight", "18", CVAR_ARCHIVE },
	{ &cg_znRunningspeed, "cg_znRunningspeed", "320", CVAR_ARCHIVE },
	{ &cg_znDrawball, "cg_znDrawball", "0", CVAR_ARCHIVE },
#endif
	{ &cg_teamChatTime, "cg_teamChatTime", "3000", CVAR_ARCHIVE },
	{ &cg_teamChatHeight, "cg_teamChatHeight", "0", CVAR_ARCHIVE },
	{ &cg_visorIQM, "cg_visorIQM", "1", CVAR_ARCHIVE },
	{ &cg_playerTint, "cg_playerTint", "", CVAR_ARCHIVE },
	{ &cg_teamTint[TEAM_RED], "cg_teamTint1", "ff3030", CVAR_ARCHIVE },
	{ &cg_teamTint[TEAM_BLUE], "cg_teamTint2", "3070ff", CVAR_ARCHIVE },
	{ &cg_teamTint[TEAM_4], "cg_teamTint4", "", CVAR_ARCHIVE },
	{ &cg_teamTint[TEAM_5], "cg_teamTint5", "", CVAR_ARCHIVE },
	{ &cg_teamTint[TEAM_6], "cg_teamTint6", "", CVAR_ARCHIVE },
	{ &cg_teamTint[TEAM_7], "cg_teamTint7", "", CVAR_ARCHIVE },
	{ &cg_forceSameCharacter, "cg_forceSameCharacter", "0", CVAR_ARCHIVE },
	{ &cg_predictItems, "cg_predictItems", "1", CVAR_ARCHIVE },
	{ &cg_deferPlayers, "cg_deferPlayers", "0", CVAR_ARCHIVE },
	{ &cg_stats, "cg_stats", "0", 0 },
	{ &cg_drawFriend, "cg_drawFriend", "1", CVAR_ARCHIVE },
	{ &cg_teamChatsOnly, "cg_teamChatsOnly", "0", CVAR_ARCHIVE },
	{ &cg_noVoiceChats, "cg_noVoiceChats", "0", CVAR_ARCHIVE },
	{ &cg_noVoiceText, "cg_noVoiceText", "0", CVAR_ARCHIVE },
	// the following variables are created in other parts of the system,
	// but we also reference them here
	{ &cg_paused, "cl_paused", "0", CVAR_ROM },
	{ &cg_blood, "com_blood", "1", CVAR_ARCHIVE },
	{ &cg_synchronousClients, "g_synchronousClients", "0", CVAR_SYSTEMINFO },
#if FEAT_TA_UI
	{ &cg_currentSelectedPlayer, "cg_currentSelectedPlayer", "0", CVAR_ARCHIVE },
	{ &cg_currentSelectedPlayerName, "cg_currentSelectedPlayerName", "", CVAR_ARCHIVE },
#endif
	{ &cg_envGroundDusty, "g_envGroundDusty", "0", CVAR_SERVERINFO },
	{ &cg_envTemperature, "g_envTemperature", "20", CVAR_SERVERINFO },
	{ &cg_envSunElevation, "g_envSunElevation", "", CVAR_SERVERINFO },
	{ &cg_envSunAzimuth, "g_envSunAzimuth", "", CVAR_SERVERINFO },
#if FEAT_OVERLOAD
	{ &cg_obeliskRespawnDelay, "g_obeliskRespawnDelay", "10", CVAR_SERVERINFO },
#endif
	{ &cg_cameraOrbit, "cg_cameraOrbit", "0", CVAR_CHEAT },
	{ &cg_cameraOrbitDelay, "cg_cameraOrbitDelay", "50", CVAR_ARCHIVE },
	{ &cg_timescaleFadeEnd, "cg_timescaleFadeEnd", "1", 0 },
	{ &cg_timescaleFadeSpeed, "cg_timescaleFadeSpeed", "0", 0 },
	{ &cg_timescale, "timescale", "1", 0 },
	// Dev/visual-gate only: pin cg.time (entity-animation time — flames, rotating
	// items, dlight pulse) to a fixed millisecond value for deterministic captures.
	// 0 = off (default, wall-clock/snapshot-driven gameplay, byte-identical). The
	// sibling of r_pinShaderTime (which pins the renderer shader-wave time); both
	// set = a captured lit frame is byte-stable run-to-run. CVAR_CHEAT, never ship.
	{ &r_pinFrameTime, "r_pinFrameTime", "0", CVAR_CHEAT },
#if FEAT_DAMAGE_PLUMS
	{ &cg_scorePlums, "cg_scorePlums", "3", CVAR_USERINFO | CVAR_ARCHIVE },
#else
	{ &cg_scorePlums, "cg_scorePlums", "1", CVAR_USERINFO | CVAR_ARCHIVE },
#endif

	{ &cg_smoothClients, "cg_smoothClients", "0", CVAR_USERINFO | CVAR_ARCHIVE },
	{ &cg_cameraMode, "com_cameraMode", "0", CVAR_CHEAT },

	{ &pmove_fixed, "pmove_fixed", "0", CVAR_SYSTEMINFO },
	{ &pmove_msec, "pmove_msec", "8", CVAR_SYSTEMINFO },
#if FEAT_FAST_WEAPON_SWITCH
	{ &cg_fastWeaponSwitch, "g_fastWeaponSwitch", "1", CVAR_SERVERINFO },
#endif
#if FEAT_ATMOSPHERIC
	{ &cg_atmosphericEffects, "cg_atmosphericEffects", "1", CVAR_ARCHIVE },
#endif
#if FEAT_ENV_LIGHTS
	{ &cg_envLights, "cg_envLights", "1", CVAR_ARCHIVE },
#endif
#if FEAT_LENS_FLARES
	{ &cg_lensFlare, "cg_lensFlare", "1", CVAR_ARCHIVE },
	{ &cg_missileFlare, "cg_missileFlare", "1", CVAR_ARCHIVE },
	{ &cg_powerupFlares, "cg_powerupFlares", "1", CVAR_ARCHIVE },
	{ &cg_halo, "cg_halo", "0", CVAR_ARCHIVE },
#endif
#if FEAT_SPECTATOR_OUTLINES
	{ &cg_specOutlines, "cg_specOutlines", "1", CVAR_ARCHIVE },
#endif
	{ &cg_noTaunt, "cg_noTaunt", "0", CVAR_ARCHIVE },
	{ &cg_noProjectileTrail, "cg_noProjectileTrail", "0", CVAR_ARCHIVE },
	//	{ &cg_pmove_fixed, "cg_pmove_fixed", "0", CVAR_USERINFO | CVAR_ARCHIVE }

	{ &cg_switchToEmpty, "cg_switchToEmpty", "0", CVAR_ARCHIVE },

	{ &cg_stretch, "cg_stretch", "1", CVAR_ARCHIVE },
	{ &cg_fovAspectAdjust, "cg_fovAspectAdjust", "1", CVAR_ARCHIVE },
	{ &cg_viewbob, "cg_viewbob", "1", CVAR_ARCHIVE },
	{ &cg_viewkick, "cg_viewkick", "1", CVAR_ARCHIVE },
	{ &cg_drawSpeed, "cg_drawSpeed", "0", CVAR_ARCHIVE },
	{ &cg_drawBotDirectives, "cg_drawBotDirectives", "1", CVAR_ARCHIVE },
	{ &cg_hitSounds, "cg_hitSounds", "1", CVAR_ARCHIVE },
#if FEAT_FOLLOW_KILLER
	{ &cg_followKiller, "cg_followKiller", "0", CVAR_ARCHIVE },
#endif
#if FEAT_AUTO_DEMO
	{ &cg_autoRecord, "cg_autoRecord", "0", CVAR_ARCHIVE },
	{ &cg_autoJoin, "cg_autoJoin", "1", CVAR_ARCHIVE },
#endif
#if FEAT_IMPACT_SPARKS
	{ &cg_impactSparks, "cg_impactSparks", "1", CVAR_ARCHIVE },
#endif
};

static int cvarTableSize = ARRAY_LEN( cvarTable );

/*
=================
CG_RegisterCvars
=================
*/
void CG_RegisterCvars( void )
{
	int			 i;
	cvarTable_t *cv;
	char		 var[MAX_TOKEN_CHARS];

	for ( i = 0, cv = cvarTable; i < cvarTableSize; i++, cv++ ) {
		trap_Cvar_Register( cv->vmCvar, cv->cvarName, cv->defaultString, cv->cvarFlags );
	}

	// see if we are also running the server on this machine
	trap_Cvar_VariableStringBuffer( "sv_running", var, sizeof( var ) );
	cgs.localServer = atoi( var );

	forceSameCharacterModificationCount = cg_forceSameCharacter.modificationCount;

	trap_Cvar_Register( NULL, "char", DEFAULT_MODEL, CVAR_USERINFO | CVAR_ARCHIVE );
	trap_Cvar_Register( NULL, "skin", "default", CVAR_USERINFO | CVAR_ARCHIVE );

	// Per-build stamp (CVAR_ROM) — this cgame VM's OWN embedded id/date, read by
	// the engine's `sysinfo` for the cgame row. Registered with a runtime value
	// (not a static cvarTable entry, whose default string is fixed at compile),
	// mirroring the char/skin registrations above. Zero-ABI cvar route (same as
	// gamedate); a stale cgame VM self-reports an older stamp than the engine.
	trap_Cvar_Register( NULL, "cg_buildId", WIRED_BUILD_ID_STR, CVAR_ROM );
	trap_Cvar_Register( NULL, "cg_buildDate", WIRED_BUILD_DATE, CVAR_ROM );
}

/*
===================
CG_ForceSameModelChange
===================
*/
static void CG_ForceSameModelChange( void )
{
	for ( int i = 0; i < MAX_CLIENTS; i++ ) {
		const char *clientInfo;

		clientInfo = CG_ConfigString( CS_PLAYERS + i );
		if ( !clientInfo[0] ) {
			continue;
		}
		CG_NewClientInfo( i );
	}
}

/*
=================
CG_UpdateCvars
=================
*/
void CG_UpdateCvars( void )
{
	int			 i;
	cvarTable_t *cv;

	for ( i = 0, cv = cvarTable; i < cvarTableSize; i++, cv++ ) {
		trap_Cvar_Update( cv->vmCvar );
	}

	// Reload only affected clients when changing the local model preference.
	static int visorGeneration = -1;
	if ( visorGeneration != cg_visorIQM.modificationCount ) {
		if ( visorGeneration >= 0 ) wired_reload_visor();
		visorGeneration = cg_visorIQM.modificationCount;
	}

	// if force same model changed
	if ( forceSameCharacterModificationCount != cg_forceSameCharacter.modificationCount ) {
		forceSameCharacterModificationCount = cg_forceSameCharacter.modificationCount;
		CG_ForceSameModelChange();
	}
}

void NORETURN QDECL Com_Terminate( terminationReason_t reason, const char *error, ... )
{
	va_list argptr;
	char	text[MAX_STRING_CHARS];

	va_start( argptr, error );
	vsnprintf( text, sizeof( text ), error, argptr );
	va_end( argptr );

	trap_Terminate( reason, text );
}

// VM-local channel-name table. LOG_CH() interns each declared channel name
// here (via Log_GetChannel) and caches the returned index; Com_Log_Impl maps
// the index back to the name and forwards it across the CG_LOG bridge so the
// engine resolves it to the real channel (cgame, cgame.player, ...).
#define VM_LOG_MAX_CHANNELS 64
static const char *vm_logChannels[VM_LOG_MAX_CHANNELS];
static int		   vm_logChannelCount;

int Log_GetChannel( const char *name )
{
	int i;

	for ( i = 0; i < vm_logChannelCount; i++ ) {
		if ( !strcmp( vm_logChannels[i], name ) ) {
			return i;
		}
	}
	if ( vm_logChannelCount >= VM_LOG_MAX_CHANNELS ) {
		return 0;
	}
	vm_logChannels[vm_logChannelCount] = name;
	return vm_logChannelCount++;
}

void QDECL Com_Log_Impl( log_severity_t severity, int channel, const char *msg, ... )
{
	va_list		argptr;
	char		text[MAX_STRING_CHARS];
	const char *channelName;

	channelName = ( channel >= 0 && channel < vm_logChannelCount ) ? vm_logChannels[channel] : "";
	va_start( argptr, msg );
	vsnprintf( text, sizeof( text ), msg, argptr );
	va_end( argptr );

	trap_Log( severity, channelName, text );
}

/*
================
CG_Argv
================
*/
const char *CG_Argv( int arg )
{
	static char buffer[MAX_STRING_CHARS];

	trap_Argv( arg, buffer, sizeof( buffer ) );

	return buffer;
}


//========================================================================

/*
=================
CG_RegisterItemSounds

The server says this item is used on this level
=================
*/
static void CG_RegisterItemSounds( int itemNum )
{
	gitem_t *item;
	char	 data[MAX_QPATH];
	char	*s, *start;
	int		 len;

	item = &bg_itemlist[itemNum];

	if ( item->pickup_sound ) {
		trap_S_RegisterSound( item->pickup_sound, qfalse );
	}

	// parse the space separated precache string for other media
	s = item->sounds;
	if ( !s || !s[0] )
		return;

	while ( *s ) {
		start = s;
		while ( *s && *s != ' ' ) {
			s++;
		}

		len = s - start;
		if ( len >= MAX_QPATH || len < 5 ) {
			Com_Terminate( TERM_CLIENT_DROP, "PrecacheItem: %s has bad precache string", item->classname );
			return;
		}
		memcpy( data, start, len );
		data[len] = 0;
		if ( *s ) {
			s++;
		}

		if ( !strcmp( data + len - 3, "wav" ) ) {
			trap_S_RegisterSound( data, qfalse );
		}
	}
}


/*
=================
CG_RegisterSounds

called during a precache command
=================
*/
static void CG_RegisterSounds( void )
{
	int			i;
	char		items[MAX_ITEMS + 1];
	char		name[MAX_QPATH];
	const char *soundName;

	cgs.media.oneMinuteSound		= trap_S_RegisterSound( "sound/feedback/1_minute.opus", qtrue );
	cgs.media.fiveMinuteSound		= trap_S_RegisterSound( "sound/feedback/5_minute.opus", qtrue );
	cgs.media.suddenDeathSound		= trap_S_RegisterSound( "sound/feedback/sudden_death.opus", qtrue );
	cgs.media.oneFragSound			= trap_S_RegisterSound( "sound/feedback/1_frag.opus", qtrue );
	cgs.media.twoFragSound			= trap_S_RegisterSound( "sound/feedback/2_frags.opus", qtrue );
	cgs.media.threeFragSound		= trap_S_RegisterSound( "sound/feedback/3_frags.opus", qtrue );
	cgs.media.count3Sound			= trap_S_RegisterSound( "sound/feedback/three.opus", qtrue );
	cgs.media.count2Sound			= trap_S_RegisterSound( "sound/feedback/two.opus", qtrue );
	cgs.media.count1Sound			= trap_S_RegisterSound( "sound/feedback/one.opus", qtrue );
	cgs.media.countFightSound		= trap_S_RegisterSound( "sound/feedback/fight.opus", qtrue );
	cgs.media.countPrepareSound		= trap_S_RegisterSound( "sound/feedback/prepare.opus", qtrue );
	cgs.media.countPrepareTeamSound = trap_S_RegisterSound( "sound/feedback/prepare_team.opus", qtrue );
	// water-surface crossing FX (Q1-map gated at use sites). Prefer
	// Quake's misc/h2ohit1.wav; fall back to Q3's player/watr_in.wav; 0 (silent
	// splash, no crash) if neither asset is present.
	cgs.media.waterSplashSound = trap_S_RegisterSound( "sound/misc/h2ohit1.wav", qfalse );
	if ( !cgs.media.waterSplashSound )
		cgs.media.waterSplashSound = trap_S_RegisterSound( "sound/player/watr_in.wav", qfalse );

	if ( cgs.gametypeIsTeamGame || cg_buildScript.integer ) {
		cgs.media.captureAwardSound	   = trap_S_RegisterSound( "sound/teamplay/flagcapture_yourteam.opus", qtrue );
		cgs.media.redLeadsSound		   = trap_S_RegisterSound( "sound/feedback/redleads.opus", qtrue );
		cgs.media.blueLeadsSound	   = trap_S_RegisterSound( "sound/feedback/blueleads.opus", qtrue );
		cgs.media.teamsTiedSound	   = trap_S_RegisterSound( "sound/feedback/teamstied.opus", qtrue );
		cgs.media.hitSoundFriendlyFire = trap_S_RegisterSound( "sound/feedback/hit_teammate.opus", qtrue );

		cgs.media.redScoredSound  = trap_S_RegisterSound( "sound/teamplay/voc_red_scores.opus", qtrue );
		cgs.media.blueScoredSound = trap_S_RegisterSound( "sound/teamplay/voc_blue_scores.opus", qtrue );

		cgs.media.captureYourTeamSound = trap_S_RegisterSound( "sound/teamplay/flagcapture_yourteam.opus", qtrue );
		cgs.media.captureOpponentSound = trap_S_RegisterSound( "sound/teamplay/flagcapture_opponent.opus", qtrue );

		cgs.media.returnYourTeamSound = trap_S_RegisterSound( "sound/teamplay/flagreturn_yourteam.opus", qtrue );
		cgs.media.returnOpponentSound = trap_S_RegisterSound( "sound/teamplay/flagreturn_opponent.opus", qtrue );

		cgs.media.takenYourTeamSound = trap_S_RegisterSound( "sound/teamplay/flagtaken_yourteam.opus", qtrue );
		cgs.media.takenOpponentSound = trap_S_RegisterSound( "sound/teamplay/flagtaken_opponent.opus", qtrue );

		if ( cgs.gametype == GT_CTF || cg_buildScript.integer ) {
			cgs.media.redFlagReturnedSound	 = trap_S_RegisterSound( "sound/teamplay/voc_red_returned.opus", qtrue );
			cgs.media.blueFlagReturnedSound	 = trap_S_RegisterSound( "sound/teamplay/voc_blue_returned.opus", qtrue );
			cgs.media.enemyTookYourFlagSound = trap_S_RegisterSound( "sound/teamplay/voc_enemy_flag.opus", qtrue );
			cgs.media.yourTeamTookEnemyFlagSound = trap_S_RegisterSound( "sound/teamplay/voc_team_flag.opus", qtrue );
		}

		if ( cgs.gametype == GT_1FCTF || cg_buildScript.integer ) {
			cgs.media.neutralFlagReturnedSound =
				trap_S_RegisterSound( "sound/teamplay/flagreturn_opponent.opus", qtrue );
			cgs.media.yourTeamTookTheFlagSound = trap_S_RegisterSound( "sound/teamplay/voc_team_1flag.opus", qtrue );
			cgs.media.enemyTookTheFlagSound	   = trap_S_RegisterSound( "sound/teamplay/voc_enemy_1flag.opus", qtrue );
		}

		if ( cgs.gametype == GT_CTF || cgs.gametype == GT_1FCTF || cg_buildScript.integer ) {
			cgs.media.youHaveFlagSound = trap_S_RegisterSound( "sound/teamplay/voc_you_flag.opus", qtrue );
			cgs.media.holyShitSound	   = trap_S_RegisterSound( "sound/feedback/voc_holyshit.opus", qtrue );
		}

#if FEAT_OVERLOAD
		if ( cgs.gametype == GT_OBELISK || cg_buildScript.integer ) {
			cgs.media.yourBaseIsUnderAttackSound = trap_S_RegisterSound( "sound/teamplay/voc_base_attack.opus", qtrue );
		}
#endif
	}

	cgs.media.tracerSound	  = trap_S_RegisterSound( "sound/weapons/machinegun/buletby1.opus", qfalse );
	cgs.media.selectSound	  = trap_S_RegisterSound( "sound/weapons/change.opus", qfalse );
	cgs.media.wearOffSound	  = trap_S_RegisterSound( "sound/items/wearoff.opus", qfalse );
	cgs.media.useNothingSound = trap_S_RegisterSound( "sound/items/use_nothing.opus", qfalse );
	cgs.media.gibBounce1Sound = trap_S_RegisterSound( "characters/_archetypes/_base/sounds/gib_bounce1.opus", qfalse );
	cgs.media.gibBounce2Sound = trap_S_RegisterSound( "characters/_archetypes/_base/sounds/gib_bounce2.opus", qfalse );
	cgs.media.gibBounce3Sound = trap_S_RegisterSound( "characters/_archetypes/_base/sounds/gib_bounce3.opus", qfalse );
	cgs.media.talkSound		  = trap_S_RegisterSound( "characters/_archetypes/_base/sounds/talk1.opus", qfalse );

	cgs.media.useDeflectorSound		= trap_S_RegisterSound( "sound/items/invul_activate.opus", qfalse );
	cgs.media.deflectorImpactSound1 = trap_S_RegisterSound( "sound/items/invul_impact_01.opus", qfalse );
	cgs.media.deflectorImpactSound2 = trap_S_RegisterSound( "sound/items/invul_impact_02.opus", qfalse );
	cgs.media.deflectorImpactSound3 = trap_S_RegisterSound( "sound/items/invul_impact_03.opus", qfalse );
	cgs.media.deflectorJuicedSound	= trap_S_RegisterSound( "sound/items/invul_juiced.opus", qfalse );
#if FEAT_OVERLOAD
	cgs.media.obeliskHitSound1	  = trap_S_RegisterSound( "sound/items/obelisk_hit_01.opus", qfalse );
	cgs.media.obeliskHitSound2	  = trap_S_RegisterSound( "sound/items/obelisk_hit_02.opus", qfalse );
	cgs.media.obeliskHitSound3	  = trap_S_RegisterSound( "sound/items/obelisk_hit_03.opus", qfalse );
	cgs.media.obeliskRespawnSound = trap_S_RegisterSound( "sound/items/obelisk_respawn.opus", qfalse );
#endif

	cgs.media.teleInSound  = trap_S_RegisterSound( "sound/world/telein.opus", qfalse );
	cgs.media.teleOutSound = trap_S_RegisterSound( "sound/world/teleout.opus", qfalse );
	cgs.media.respawnSound = trap_S_RegisterSound( "sound/items/respawn1.opus", qfalse );

	cgs.media.noAmmoSound = trap_S_RegisterSound( "sound/weapons/noammo.opus", qfalse );

	cgs.media.gurpSound[0] = trap_S_RegisterSound( "characters/_archetypes/_base/sounds/gurp1.opus", qfalse );
	cgs.media.gurpSound[1] = trap_S_RegisterSound( "characters/_archetypes/_base/sounds/gurp2.opus", qfalse );

	cgs.media.hitSoundNoArmor	  = trap_S_RegisterSound( "sound/feedback/hit.opus", qfalse );
	cgs.media.hitSoundHeavyArmor  = trap_S_RegisterSound( "sound/feedback/hit.opus", qfalse );
	cgs.media.hitSoundCombatArmor = trap_S_RegisterSound( "sound/feedback/hit.opus", qfalse );
	cgs.media.hitSoundJacketArmor = trap_S_RegisterSound( "sound/feedback/hit.opus", qfalse );

	cgs.media.impressiveSound	= trap_S_RegisterSound( "sound/feedback/impressive.opus", qtrue );
	cgs.media.deniedSound		= trap_S_RegisterSound( "sound/feedback/denied.opus", qtrue );
	cgs.media.humiliationSound	= trap_S_RegisterSound( "sound/feedback/humiliation.opus", qtrue );
	cgs.media.assistSound		= trap_S_RegisterSound( "sound/feedback/assist.opus", qtrue );
	cgs.media.defendSound		= trap_S_RegisterSound( "sound/feedback/defense.opus", qtrue );
	cgs.media.excellentSound	= trap_S_RegisterSound( "sound/feedback/excellent.opus", qtrue );
	cgs.media.killingSpreeSound = trap_S_RegisterSound( "sound/feedback/excellent.opus", qfalse );
	cgs.media.rampageSound		= trap_S_RegisterSound( "sound/feedback/excellent.opus", qfalse );
	cgs.media.massacreSound		= trap_S_RegisterSound( "sound/feedback/excellent.opus", qfalse );
	cgs.media.unstoppableSound	= trap_S_RegisterSound( "sound/feedback/excellent.opus", qfalse );

	cgs.media.takenLeadSound = trap_S_RegisterSound( "sound/feedback/takenlead.opus", qtrue );
	cgs.media.tiedLeadSound	 = trap_S_RegisterSound( "sound/feedback/tiedlead.opus", qtrue );
	cgs.media.lostLeadSound	 = trap_S_RegisterSound( "sound/feedback/lostlead.opus", qtrue );

	cgs.media.voteNow	 = trap_S_RegisterSound( "sound/feedback/vote_now.opus", qtrue );
	cgs.media.votePassed = trap_S_RegisterSound( "sound/feedback/vote_passed.opus", qtrue );
	cgs.media.voteFailed = trap_S_RegisterSound( "sound/feedback/vote_failed.opus", qtrue );

	cgs.media.jumpPadSound = trap_S_RegisterSound( "@jumppad", qfalse );
	if ( !cgs.media.jumpPadSound )
		cgs.media.jumpPadSound = trap_S_RegisterSound( "sound/world/jumppad.opus", qfalse );

	// Footsteps are now per-entity (ci->footstepSounds), registered in cg_characters.c

	// only register the items that the server says we need
	Q_strncpyz( items, CG_ConfigString( CS_ITEMS ), sizeof( items ) );

	for ( i = 1; i < bg_numItems; i++ ) {
		//		if ( items[ i ] == '1' || cg_buildScript.integer ) {
		CG_RegisterItemSounds( i );
		//		}
	}

	for ( i = 1; i < MAX_SOUNDS; i++ ) {
		soundName = CG_ConfigString( CS_SOUNDS + i );
		if ( !soundName[0] ) {
			break;
		}
		if ( soundName[0] == '*' ) {
			continue; // custom sound
		}
		cgs.gameSounds[i] = trap_S_RegisterSound( soundName, qfalse );
	}

	// FIXME: only needed with item
	cgs.media.flightSound  = trap_S_RegisterSound( "sound/items/flight.opus", qfalse );
	cgs.media.medkitSound  = trap_S_RegisterSound( "sound/items/use_medkit.opus", qfalse );
	cgs.media.quadSound	   = trap_S_RegisterSound( "sound/items/damage3.opus", qfalse );
	cgs.media.berserkSound = trap_S_RegisterSound( "sound/items/protect3.opus", qfalse );
	cgs.media.sfx_ric1 = trap_S_RegisterSound( "@ricochet", qfalse );
	if ( !cgs.media.sfx_ric1 )
		cgs.media.sfx_ric1 = trap_S_RegisterSound( "weapons/machinegun/sounds/ric1.opus", qfalse );
	//cgs.media.sfx_railg = trap_S_RegisterSound ("sound/weapons/railgun/railgf1a.opus", qfalse);
	cgs.media.sfx_rockexp = trap_S_RegisterSound( "@rocket_impact", qfalse );
	if ( !cgs.media.sfx_rockexp )
		cgs.media.sfx_rockexp = trap_S_RegisterSound( "sound/weapons/rocket/rocklx1a.opus", qfalse );
	cgs.media.sfx_plasmaexp		   = trap_S_RegisterSound( "sound/weapons/plasma/plasmx1a.opus", qfalse );
	cgs.media.kamikazeExplodeSound = trap_S_RegisterSound( "sound/items/kam_explode.opus", qfalse );
	cgs.media.kamikazeImplodeSound = trap_S_RegisterSound( "sound/items/kam_implode.opus", qfalse );
	cgs.media.kamikazeFarSound	   = trap_S_RegisterSound( "sound/items/kam_explode_far.opus", qfalse );

	// cgs.media.sfx_nghit = trap_S_RegisterSound( "sound/weapons/nailgun/wnalimpd.opus" , qfalse);
	// cgs.media.sfx_nghitflesh = trap_S_RegisterSound( "sound/weapons/nailgun/wnalimpl.opus" , qfalse);
	// cgs.media.sfx_nghitmetal = trap_S_RegisterSound( "sound/weapons/nailgun/wnalimpm.opus", qfalse );

	// cgs.media.sfx_chghit = trap_S_RegisterSound( "sound/weapons/vulcan/wvulimpd.opus", qfalse );
	// cgs.media.sfx_chghitflesh = trap_S_RegisterSound( "sound/weapons/vulcan/wvulimpl.opus", qfalse );
	// cgs.media.sfx_chghitmetal = trap_S_RegisterSound( "sound/weapons/vulcan/wvulimpm.opus", qfalse );
	cgs.media.weaponHoverSound = trap_S_RegisterSound( "sound/weapons/weapon_hover.opus", qfalse );
	cgs.media.winnerSound	   = trap_S_RegisterSound( "sound/feedback/voc_youwin.opus", qfalse );
	cgs.media.loserSound	   = trap_S_RegisterSound( "sound/feedback/voc_youlose.opus", qfalse );

	cgs.media.regenSound	= trap_S_RegisterSound( "sound/items/regen.opus", qfalse );
	cgs.media.protectSound	= trap_S_RegisterSound( "sound/items/protect3.opus", qfalse );
	cgs.media.n_healthSound = trap_S_RegisterSound( "sound/items/n_health.opus", qfalse );
}


//===================================================================================


/*
=================
CG_RegisterGraphics

This function may execute for a couple of minutes with a slow disk.
=================
*/
static void CG_RegisterGraphics( void )
{
	int	 i;
	char items[MAX_ITEMS + 1];

	// Native cgame modules survive map/vid restart cycles in-process. Rebuild
	// the local 1-based class table before any weapon/media registration so
	// duplicate-name rejection cannot turn every re-registered class into the
	// invalid handle 0 while the renderer keeps the same deterministic slots.
	CG_ResetParticleClassRegistry();

	// clear any references to old media
	memset( &cg.refdef, 0, sizeof( cg.refdef ) );
	trap_R_ClearScene();

	trap_UpdateScreen();

	trap_R_LoadWorldMap( cgs.mapname );

	cgs.media.viewBloodShader = trap_R_RegisterShader( "viewBloodBlend" );

	cgs.media.deferShader = trap_R_RegisterShaderNoMip( "gfx/2d/defer.png" );

	cgs.media.smokePuffShader		 = trap_R_RegisterShader( "smokePuff" );
	cgs.media.smokePuffRageProShader = trap_R_RegisterShader( "smokePuffRagePro" );
	cgs.media.shotgunSmokePuffShader = trap_R_RegisterShader( "shotgunSmokePuff" );
	// cgs.media.nailPuffShader = trap_R_RegisterShader( "nailtrail" );
	cgs.media.sparkShader		   = trap_R_RegisterShader( "hasteSmokePuff" );
	cgs.media.lightningSparkShader = trap_R_RegisterShader( "gfx/misc/particle" );

	cgs.media.plasmaBallShader = trap_R_RegisterShader( "sprites/plasma1" );
	cgs.media.bloodTrailShader = trap_R_RegisterShader( "bloodTrail" );
	cgs.media.lagometerShader  = trap_R_RegisterShader( "lagometer" );
	cgs.media.connectionShader = trap_R_RegisterShader( "disconnected" );

	cgs.media.waterBubbleShader = trap_R_RegisterShader( "waterBubble" );

	cgs.media.tracerShader = trap_R_RegisterShader( "gfx/misc/tracer" );
	// Same tracer art registered as a primitive shader for the machinegun-tracer
	// WiredFX ribbon recipe. The material is additive, preserving the old look.
	cgs.media.tracerShaderPrim = trap_R_RegisterPrimitiveShader( "gfx/misc/tracer" );
	cgs.media.selectShader	   = trap_R_RegisterShader( "gfx/2d/select" );

	cgs.media.backTileShader = trap_R_RegisterShader( "gfx/2d/backtile.png" );
	cgs.media.noammoShader	 = trap_R_RegisterShader( "icons/noammo.png" );

	// powerup shaders
	cgs.media.quadShader		  = trap_R_RegisterShader( "powerups/quad" );
	cgs.media.quadWeaponShader	  = trap_R_RegisterShader( "powerups/quadWeapon" );
	cgs.media.berserkShader		  = trap_R_RegisterShader( "powerups/blueflag" );
	cgs.media.berserkWeaponShader = trap_R_RegisterShader( "powerups/blueflag" );
	cgs.media.battleSuitShader	  = trap_R_RegisterShader( "powerups/battleSuit" );
	cgs.media.battleWeaponShader  = trap_R_RegisterShader( "powerups/battleWeapon" );
	cgs.media.spawnProtectShader  = trap_R_RegisterShader( "powerups/spawnProtect" );
	cgs.media.invisShader		  = trap_R_RegisterShader( "powerups/invisibility" );
	cgs.media.regenShader		  = trap_R_RegisterShader( "powerups/regen" );
	cgs.media.hastePuffShader	  = trap_R_RegisterShader( "hasteSmokePuff" );

#if FEAT_HARVESTER
	if ( cgs.gametype == GT_HARVESTER || cg_buildScript.integer ) {
		cgs.media.redCubeModel	= trap_R_RegisterModel( "models/powerups/orb/r_orb.md3" );
		cgs.media.blueCubeModel = trap_R_RegisterModel( "models/powerups/orb/b_orb.md3" );
		cgs.media.redCubeIcon	= trap_R_RegisterShader( "icons/skull_red.png" );
		cgs.media.blueCubeIcon	= trap_R_RegisterShader( "icons/skull_blue.png" );
	}

	if ( cgs.gametype == GT_CTF || cgs.gametype == GT_1FCTF || cgs.gametype == GT_HARVESTER ||
		 cg_buildScript.integer ) {
#else
	if ( cgs.gametype == GT_CTF || cgs.gametype == GT_1FCTF || cg_buildScript.integer ) {
#endif
		cgs.media.redFlagModel		= trap_R_RegisterModel( "models/flags/r_flag.md3" );
		cgs.media.blueFlagModel		= trap_R_RegisterModel( "models/flags/b_flag.md3" );
		cgs.media.redFlagShader[0]	= trap_R_RegisterShaderNoMip( "icons/iconf_red1.png" );
		cgs.media.redFlagShader[1]	= trap_R_RegisterShaderNoMip( "icons/iconf_red2.png" );
		cgs.media.redFlagShader[2]	= trap_R_RegisterShaderNoMip( "icons/iconf_red3.png" );
		cgs.media.blueFlagShader[0] = trap_R_RegisterShaderNoMip( "icons/iconf_blu1.png" );
		cgs.media.blueFlagShader[1] = trap_R_RegisterShaderNoMip( "icons/iconf_blu2.png" );
		cgs.media.blueFlagShader[2] = trap_R_RegisterShaderNoMip( "icons/iconf_blu3.png" );
#if FEAT_TA_UI
		cgs.media.flagPoleModel = trap_R_RegisterModel( "models/flag2/flagpole.md3" );
		cgs.media.flagFlapModel = trap_R_RegisterModel( "models/flag2/flagflap3.md3" );

		cgs.media.redFlagFlapSkin	  = trap_R_RegisterSkin( "models/flag2/red.skin" );
		cgs.media.blueFlagFlapSkin	  = trap_R_RegisterSkin( "models/flag2/blue.skin" );
		cgs.media.neutralFlagFlapSkin = trap_R_RegisterSkin( "models/flag2/white.skin" );

		cgs.media.redFlagBaseModel	   = trap_R_RegisterModel( "models/mapobjects/flagbase/red_base.md3" );
		cgs.media.blueFlagBaseModel	   = trap_R_RegisterModel( "models/mapobjects/flagbase/blue_base.md3" );
		cgs.media.neutralFlagBaseModel = trap_R_RegisterModel( "models/mapobjects/flagbase/ntrl_base.md3" );
#endif
	}

	if ( cgs.gametype == GT_1FCTF || cg_buildScript.integer ) {
		cgs.media.neutralFlagModel = trap_R_RegisterModel( "models/flags/n_flag.md3" );
		cgs.media.flagShader[0]	   = trap_R_RegisterShaderNoMip( "icons/iconf_neutral1.png" );
		cgs.media.flagShader[1]	   = trap_R_RegisterShaderNoMip( "icons/iconf_red2.png" );
		cgs.media.flagShader[2]	   = trap_R_RegisterShaderNoMip( "icons/iconf_blu2.png" );
		cgs.media.flagShader[3]	   = trap_R_RegisterShaderNoMip( "icons/iconf_neutral3.png" );
	}

#if FEAT_OVERLOAD
	if ( cgs.gametype == GT_OBELISK || cg_buildScript.integer ) {
		cgs.media.rocketExplosionShader = trap_R_RegisterShader( "rocketExplosion" );
		cgs.media.overloadBaseModel		= trap_R_RegisterModel( "models/powerups/overload_base.md3" );
		cgs.media.overloadTargetModel	= trap_R_RegisterModel( "models/powerups/overload_target.md3" );
		cgs.media.overloadLightsModel	= trap_R_RegisterModel( "models/powerups/overload_lights.md3" );
		cgs.media.overloadEnergyModel	= trap_R_RegisterModel( "models/powerups/overload_energy.md3" );
	}
#endif

#if FEAT_HARVESTER
	if ( cgs.gametype == GT_HARVESTER || cg_buildScript.integer ) {
		cgs.media.harvesterModel		= trap_R_RegisterModel( "models/powerups/harvester/harvester.md3" );
		cgs.media.harvesterRedSkin		= trap_R_RegisterSkin( "models/powerups/harvester/red.skin" );
		cgs.media.harvesterBlueSkin		= trap_R_RegisterSkin( "models/powerups/harvester/blue.skin" );
		cgs.media.harvesterNeutralModel = trap_R_RegisterModel( "models/powerups/obelisk/obelisk.md3" );
	}

	cgs.media.dustPuffShader = trap_R_RegisterShader( "hasteSmokePuff" );
#endif
	cgs.media.redKamikazeShader = trap_R_RegisterShader( "models/weaphits/kamikred" );

	if ( cgs.gametype == GT_KINGOFTHEHILL || cgs.gametypeIsTeamGame || cg_buildScript.integer ) {
		cgs.media.friendShader = trap_R_RegisterShader( "sprites/foe" );

		cgs.media.friendFlagShaderNeutral = trap_R_RegisterShaderNoMip( "sprites/flagINeutral.tga" );
		cgs.media.friendFlagShaderRed	  = trap_R_RegisterShaderNoMip( "sprites/flagIRed.tga" );
		cgs.media.friendFlagShaderBlue	  = trap_R_RegisterShaderNoMip( "sprites/flagIBlue.tga" );

		cgs.media.friendColorShaders[0] = trap_R_RegisterShader( "sprites/friendIBlue.tga" );
		cgs.media.friendColorShaders[1] = trap_R_RegisterShader( "sprites/friendICyan.tga" );
		cgs.media.friendColorShaders[2] = trap_R_RegisterShader( "sprites/friendIGreen.tga" );
		cgs.media.friendColorShaders[3] = trap_R_RegisterShader( "sprites/friendIYellow.tga" );
		cgs.media.friendColorShaders[4] = trap_R_RegisterShader( "sprites/friendIOrange.tga" );
		cgs.media.friendColorShaders[5] = trap_R_RegisterShader( "sprites/friendIRed.tga" );
	}

	if ( cgs.gametypeIsTeamGame || cg_buildScript.integer ) {
		cgs.media.redQuadShader		 = trap_R_RegisterShader( "powerups/blueflag" );
		cgs.media.teamStatusBar		 = trap_R_RegisterShader( "gfx/2d/colorbar.png" );
		cgs.media.blueKamikazeShader = trap_R_RegisterShader( "models/weaphits/kamikblu" );
	}

	cgs.media.healthModel = trap_R_RegisterModel( "models/powerups/health/large_cross.md3" );
	cgs.media.healthIcon  = trap_R_RegisterShaderNoMip( "items/health_50/icon" );

	cgs.media.heavyArmorModel = trap_R_RegisterModel( "models/powerups/armor/armor_red.md3" );
	cgs.media.heavyArmorIcon  = trap_R_RegisterShaderNoMip( "icons/iconr_red" );

	cgs.media.combatArmorModel = trap_R_RegisterModel( "models/powerups/armor/armor_yel.md3" );
	cgs.media.combatArmorIcon  = trap_R_RegisterShaderNoMip( "icons/iconr_yellow" );

	// cgs.media.jacketArmorModel = trap_R_RegisterModel("models/powerups/armor/armor_gre.md3");
	// cgs.media.jacketArmorIcon = trap_R_RegisterShaderNoMip("icons/iconr_gre");
	cgs.media.jacketArmorModel = trap_R_RegisterModel( "models/powerups/armor/armor_yel.md3" );
	cgs.media.jacketArmorIcon  = trap_R_RegisterShaderNoMip( "icons/iconr_yellow" );

	cgs.media.machinegunBrassModel = trap_R_RegisterModel( "models/weapons2/shells/m_shell.md3" );
	cgs.media.shotgunBrassModel	   = trap_R_RegisterModel( "models/weapons2/shells/s_shell.md3" );

	cgs.media.gibAbdomen   = trap_R_RegisterModel( "models/gibs/abdomen.md3" );
	cgs.media.gibArm	   = trap_R_RegisterModel( "models/gibs/arm.md3" );
	cgs.media.gibChest	   = trap_R_RegisterModel( "models/gibs/chest.md3" );
	cgs.media.gibFist	   = trap_R_RegisterModel( "models/gibs/fist.md3" );
	cgs.media.gibFoot	   = trap_R_RegisterModel( "models/gibs/foot.md3" );
	cgs.media.gibForearm   = trap_R_RegisterModel( "models/gibs/forearm.md3" );
	for ( int i = 0; i < ARRAY_LEN(cgs.media.q1Gib); ++i ) {
		const char *path = va( "progs/gib%d.mdl", i + 1 );
		if ( trap_FS_FOpenFile( path, NULL, FS_READ ) > 0 )
			cgs.media.q1Gib[i] = trap_R_RegisterModel( path );
	}
	cgs.media.gibIntestine = trap_R_RegisterModel( "models/gibs/intestine.md3" );
	cgs.media.gibLeg	   = trap_R_RegisterModel( "models/gibs/leg.md3" );
	cgs.media.gibSkull	   = trap_R_RegisterModel( "models/gibs/skull.md3" );
	cgs.media.gibBrain	   = trap_R_RegisterModel( "models/gibs/brain.md3" );

	cgs.media.smoke2 = trap_R_RegisterModel( "models/weapons2/shells/s_shell.md3" );

	cgs.media.balloonShader = trap_R_RegisterShader( "sprites/balloon4" );

	cgs.media.bloodExplosionShader = trap_R_RegisterShader( "bloodExplosion" );

	cgs.media.bulletFlashModel		= trap_R_RegisterModel( "models/weaphits/bullet.md3" );
	cgs.media.ringFlashModel		= trap_R_RegisterModel( "models/weaphits/ring02.md3" );
	cgs.media.dishFlashModel		= trap_R_RegisterModel( "models/weaphits/boom01.md3" );
	cgs.media.kamikazeEffectModel	= trap_R_RegisterModel( "models/weaphits/kamboom2.md3" );
	cgs.media.kamikazeShockWave		= trap_R_RegisterModel( "models/weaphits/kamwave.md3" );
	cgs.media.kamikazeHeadModel		= trap_R_RegisterModel( "models/powerups/kamikazi.md3" );
	cgs.media.kamikazeHeadTrail		= trap_R_RegisterModel( "models/powerups/trailtest.md3" );
	cgs.media.deflectorImpactModel	= trap_R_RegisterModel( "models/powerups/shield/impact.md3" );
	cgs.media.deflectorJuicedModel	= trap_R_RegisterModel( "models/powerups/shield/juicer.md3" );
	cgs.media.deflectorPowerupModel = trap_R_RegisterModel( "models/powerups/shield/shield.md3" );
	cgs.media.medkitUsageModel		= trap_R_RegisterModel( "models/powerups/regen.md3" );
	cgs.media.heartShader			= trap_R_RegisterShaderNoMip( "ui/assets/statusbar/selectedhealth.png" );

	cgs.media.medalImpressive	= trap_R_RegisterShaderNoMip( "medal_impressive" );
	cgs.media.medalExcellent	= trap_R_RegisterShaderNoMip( "medal_excellent" );
	cgs.media.medalGauntlet		= trap_R_RegisterShaderNoMip( "medal_gauntlet" );
	cgs.media.medalDefend		= trap_R_RegisterShaderNoMip( "medal_defend" );
	cgs.media.medalAssist		= trap_R_RegisterShaderNoMip( "medal_assist" );
	cgs.media.medalCapture		= trap_R_RegisterShaderNoMip( "medal_capture" );
	cgs.media.medalKillingSpree = trap_R_RegisterShaderNoMip( "medal_excellent" );
	cgs.media.medalRampage		= trap_R_RegisterShaderNoMip( "medal_excellent" );
	cgs.media.medalMassacre		= trap_R_RegisterShaderNoMip( "medal_excellent" );
	cgs.media.medalUnstoppable	= trap_R_RegisterShaderNoMip( "medal_excellent" );


	memset( cg_items, 0, sizeof( cg_items ) );
	memset( cg_weapons, 0, sizeof( cg_weapons ) );

	// only register the items that the server says we need
	Q_strncpyz( items, CG_ConfigString( CS_ITEMS ), sizeof( items ) );

	for ( i = 1; i < bg_numItems; i++ ) {
		if ( items[i] == '1' || cg_buildScript.integer ) {
			trap_UpdateScreen();
			CG_RegisterItemVisuals( i );
		}
	}
	CG_RegisterWeapon( WP_NONE );

	// wall marks
	cgs.media.bulletMarkShader = trap_R_RegisterShader( "gfx/damage/bullet_mrk" );
	cgs.media.burnMarkShader   = trap_R_RegisterShader( "gfx/damage/burn_med_mrk" );
	cgs.media.holeMarkShader   = trap_R_RegisterShader( "gfx/damage/hole_lg_mrk" );
	cgs.media.energyMarkShader = trap_R_RegisterShader( "gfx/damage/plasma_mrk" );
	cgs.media.shadowMarkShader = trap_R_RegisterShader( "markShadow" );
	cgs.media.wakeMarkShader   = trap_R_RegisterShader( "wake" );
	cgs.media.bloodMarkShader  = trap_R_RegisterShader( "bloodMark" );

	// register the inline models
	cgs.numInlineModels = trap_CM_NumInlineModels();
	for ( i = 1; i < cgs.numInlineModels; i++ ) {
		char   name[10];
		vec3_t mins, maxs;
		int	   j;

		Com_sprintf( name, sizeof( name ), "*%i", i );
		cgs.inlineDrawModel[i] = trap_R_RegisterModel( name );
		trap_R_ModelBounds( cgs.inlineDrawModel[i], mins, maxs );
		for ( j = 0; j < 3; j++ ) {
			cgs.inlineModelMidpoints[i][j] = mins[j] + 0.5 * ( maxs[j] - mins[j] );
		}
	}

	// register all the server specified models
	for ( i = 1; i < MAX_MODELS; i++ ) {
		const char *modelName;

		modelName = CG_ConfigString( CS_MODELS + i );
		if ( !modelName[0] ) {
			break;
		}
		cgs.gameModels[i] = trap_R_RegisterModel( modelName );
	}

#if FEAT_TA_UI
	// new stuff
	cgs.media.patrolShader	   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/patrol.png" );
	cgs.media.assaultShader	   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/assault.png" );
	cgs.media.campShader	   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/camp.png" );
	cgs.media.followShader	   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/follow.png" );
	cgs.media.defendShader	   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/defend.png" );
	cgs.media.teamLeaderShader = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/team_leader.png" );
	cgs.media.retrieveShader   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/retrieve.png" );
	cgs.media.escortShader	   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/escort.png" );
	cgs.media.cursor		   = trap_R_RegisterShaderNoMip( "menu/art/3_cursor2" );
	cgs.media.sizeCursor	   = trap_R_RegisterShaderNoMip( "ui/assets/sizecursor.png" );
	cgs.media.selectCursor	   = trap_R_RegisterShaderNoMip( "ui/assets/selectcursor.png" );
	cgs.media.flagShaders[0]   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/flag_in_base.png" );
	cgs.media.flagShaders[1]   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/flag_capture.png" );
	cgs.media.flagShaders[2]   = trap_R_RegisterShaderNoMip( "ui/assets/statusbar/flag_missing.png" );
#endif

	cgs.media.backpackModel = trap_R_RegisterModel( "models/powerups/armor/shard.md3" );
	cgs.media.backpackIcon	= trap_R_RegisterShaderNoMip( "icons/iconr_shard" );

	cgs.media.lightningShaderPrim	 = trap_R_RegisterPrimitiveShader( "lightningBolt" );
	cgs.media.lightningArcShaderPrim = trap_R_RegisterPrimitiveShader( "lightningArc" );
	cgs.media.sfx_lightningArcLoop	 = trap_S_RegisterSound( "sound/weapons/lightning/lg_hum.opus", qfalse );

	// PTRAIL_PUSH visual assets — beam shader + particle
	// class. Registered here alongside the other primitive shaders;
	// CG_RegisterPlayerTrailDefs (called immediately below) wires
	// these handles into the generic def table that
	// CG_AddPlayerTrails consumes.
	cgs.media.pushTrailShader = trap_R_RegisterPrimitiveShader( "pushTrail" );
	CG_RegisterPushParticleClasses();
	CG_RegisterExplosionParticleClasses();
	CG_RegisterRocketTrailParticleClass(); // MIG-trail-1: rocket/grenade GPU-ring classes
	CG_RegisterGibTrailParticleClass();	   // MIG-trail-2: gib blood-trail GPU-ring class
	CG_RegisterAtmosphereParticleClasses();
	CG_RegisterTeleportParticles();

	// populate per-(trail type) visual / behavioural
	// parameters. Must run after the cgs.media.* shader and
	// particle-class handles above are bound — defs hold
	// pointer-to-handle, so ordering matters only for completeness
	// at first frame.
	CG_RegisterPlayerTrailDefs();
	/*
	for (i=1; i<MAX_PARTICLES_AREAS; i++)
	{
		{
			int rval = CG_NewParticleArea ( CS_PARTICLES + i);
			if (!rval)
				break;
		}
	}
*/
}


/*
=======================
CG_BuildSpectatorString

=======================
*/
void CG_BuildSpectatorString( void )
{
	int i;
	{
		qstring_t sl_qs = QS_Wrap( cg.spectatorList, sizeof( cg.spectatorList ) );
		for ( i = 0; i < MAX_CLIENTS; i++ ) {
			if ( cgs.clientinfo[i].infoValid && cgs.clientinfo[i].team == TEAM_SPECTATOR ) {
				QS_Appendf( &sl_qs, "%s     ", cgs.clientinfo[i].name );
			}
		}
		i = QS_Len( &sl_qs );
	}
	if ( i != cg.spectatorLen ) {
		cg.spectatorLen	  = i;
		cg.spectatorWidth = -1;
	}
}


/*
===================
CG_RegisterClients
===================
*/
static void CG_RegisterClients( void )
{
	int i;

	trap_UpdateScreen();
	CG_NewClientInfo( cg.clientNum );

	for ( i = 0; i < MAX_CLIENTS; i++ ) {
		const char *clientInfo;

		if ( cg.clientNum == i ) {
			continue;
		}

		clientInfo = CG_ConfigString( CS_PLAYERS + i );
		if ( !clientInfo[0] ) {
			continue;
		}
		trap_UpdateScreen();
		CG_NewClientInfo( i );
	}
	CG_BuildSpectatorString();
}

//===========================================================================

/*
=================
CG_ConfigString
=================
*/
const char *CG_ConfigString( int index )
{
	if ( index < 0 || index >= MAX_CONFIGSTRINGS ) {
		Com_Terminate( TERM_CLIENT_DROP, "CG_ConfigString: bad index: %i", index );
	}
	return cgs.gameState.stringData + cgs.gameState.stringOffsets[index];
}

//==================================================================

/*
======================
CG_StartMusic

======================
*/
void CG_StartMusic( void )
{
	const char *s;
	char		parm1[MAX_QPATH], parm2[MAX_QPATH];
	ComParser	parser = { 0 };

#if FEAT_MUSIC_PLAYLIST
	switch ( cg_music.integer ) {
	case 0:
	default:
		CG_StopPlayList();
		return;
	case 1:
		CG_StopPlayList();
		break;
	case 2:
		CG_ContinuePlayList();
		return;
	}
#endif

	// start the background music
	s = CG_ConfigString( CS_MUSIC );
	Q_strncpyz( parm1, COM_Parse( &parser, &s ), sizeof( parm1 ) );
	Q_strncpyz( parm2, COM_Parse( &parser, &s ), sizeof( parm2 ) );

	trap_S_StartBackgroundTrack( parm1, parm2 );
}
/* TA UI menu/HUD loading removed -- Wired UI handles menus/HUD */

/*
=================
CG_RefreshScreenDims

Re-fetches glconfig from the engine and recomputes the virtual-screen
scale/bias factors (legacy 640x480 space and normalized 0-1 space).
Called once from CG_Init, then again from CG_DrawActiveFrame whenever the
engine's glconfig generation counter changes (resolution change / vid_restart).
=================
*/
void CG_RefreshScreenDims( void )
{
	trap_GetGlconfig( &cgs.glconfig );
	{
		const float vw	   = 640.0f;
		const float vh	   = 480.0f;
		const float rw	   = (float)cgs.glconfig.vidWidth;
		const float rh	   = (float)cgs.glconfig.vidHeight;
		const float aspect = vw / vh;

		cgs.screenXScaleStretch = rw / vw;
		cgs.screenYScaleStretch = rh / vh;
		if ( rw * vh > rh * vw ) {
			// wide screen: scale X by Y-ratio, add horizontal bias
			cgs.screenXScale = rh * aspect / vw;
			cgs.screenYScale = rh / vh;
			cgs.screenXBias	 = 0.5f * ( rw - rh * aspect );
			cgs.screenYBias	 = 0;
		} else {
			// narrow screen: scale Y by X-ratio, add vertical bias
			cgs.screenXScale = rw / vw;
			cgs.screenYScale = rw / aspect / vh;
			cgs.screenXBias	 = 0;
			cgs.screenYBias	 = 0.5f * ( rh - rw / aspect );
		}

		// normalized-space equivalents (scale/bias for 0.0-1.0 coords)
		cgs.normXScaleStretch = 1.0f;
		cgs.normYScaleStretch = 1.0f;
		cgs.normXScale		  = cgs.screenXScale * vw / rw;
		cgs.normYScale		  = cgs.screenYScale * vh / rh;
		cgs.normXBias		  = cgs.screenXBias / rw;
		cgs.normYBias		  = cgs.screenYBias / rh;
	}

	cgs.cachedGlconfigGeneration = trap_GetGlconfigGeneration();
}

/*
=================
CG_Init

Called after every level change or subsystem restart
Will perform callbacks to make the loading info screen update.
=================
*/
/* The cgame-owned in-game viewport render. The engine's
 * WUI_LAYER_WORLD_VIEWPORT walk reaches the world_main.wui viewport itemDef
 * (id "main_scene"); that itemDef resolves to the cgame's VM-routed provider,
 * and the engine enters here via VM_Call(cgvm, CG_RENDER_VIEWPORT, vm_key)
 * (engine helper CL_RenderCGameViewport). The engine MUST route through the
 * VM_Call ABI — a raw fn-ptr deref of VM-space code is invalid, which was the
 * black-screen defect (the call "returned cleanly" but never reached this
 * body, so world + HUD both went black).
 *
 * Pure-pull. This is the SOLE world-render entry. It pulls
 * the per-frame scene context (serverTime / stereo / demoPlayback) via
 * trap_GetSceneFrameContext (CG_GET_SCENE_FRAME_CONTEXT, slot 224 — Approach
 * B, ratified) rather than receiving it as args. CG_DrawActiveFrame derives
 * its viewport from the renderer/glconfig (the main scene fills the full
 * swapchain — world_main.wui's viewport itemDef is full-rect), so the key
 * dispatch below does not yet clip to a sub-rect; a future minimap/mirror
 * viewport key would. */
void CG_RenderViewport( int viewportKey )
{
	wuiSceneFrameCtx_t fc;

	trap_GetSceneFrameContext( &fc );

	switch ( viewportKey ) {
	case WUI_VIEWPORT_KEY_MAIN_SCENE:
		CG_DrawActiveFrame( fc.serverTime, (stereoFrame_t)fc.stereo, (qboolean)fc.demoPlayback );
		break;
	case WUI_VIEWPORT_KEY_CAMERA:
		CG_RenderCameraView();
		break;
	default:
		break;
	}
}


/*
=================
CG_RenderCameraView

Render a second view of the same world from a chase camera that orbits behind
and above the local player and looks at them. Builds its own refdef from the
current player origin (a valid in-world position, so its PVS cluster is real)
and issues a world scene; the engine has already published this viewport's
on-screen sub-rect, so the scene clips into the camera panel. The main view's
cg.refdef is rebuilt by its own viewport render, so we may use a local refdef
here without disturbing it.
=================
*/
void CG_RenderCameraView( void )
{
	refdef_t rd;
	vec3_t	 target, camPos, dir, angles;
	float	 fov_x, fov_y, x;

	// Needs a valid snapshot to have a real player position (hence a real PVS
	// cluster). Before the first snapshot there is nothing to observe.
	if ( !cg.snap ) {
		return;
	}

	memset( &rd, 0, sizeof( rd ) );

	// Full-window refdef; the engine clips it to the camera viewport's sub-rect.
	rd.width  = cgs.glconfig.vidWidth & ~1;
	rd.height = cgs.glconfig.vidHeight & ~1;
	rd.x	  = ( cgs.glconfig.vidWidth - rd.width ) / 2;
	rd.y	  = ( cgs.glconfig.vidHeight - rd.height ) / 2;

	// Look-at target = the local player; camera sits up and behind, angled down.
	VectorCopy( cg.predictedPlayerState.origin, target );
	target[2] += DEFAULT_VIEWHEIGHT;

	VectorCopy( target, camPos );
	camPos[2] += 96.0f; // above
	{
		// Pull back along the player's facing yaw so the player is in frame.
		float yaw = cg.predictedPlayerState.viewangles[YAW];
		camPos[0] -= cos( DEG2RAD( yaw ) ) * 160.0f;
		camPos[1] -= sin( DEG2RAD( yaw ) ) * 160.0f;
	}

	VectorSubtract( target, camPos, dir );
	vectoangles( dir, angles );

	VectorCopy( camPos, rd.vieworg );
	AnglesToAxis( angles, rd.viewaxis );

	// Field of view: cg_fov for x, derive y from the refdef aspect (the engine
	// re-derives fov_y when it clips the rect, but a sane value is needed here).
	fov_x = cg_fov.value;
	if ( fov_x < 1 )
		fov_x = 1;
	if ( fov_x > 160 )
		fov_x = 160;
	x		 = rd.width / tan( fov_x / 360.0 * M_PI );
	fov_y	 = atan2( rd.height, x ) * 360.0 / M_PI;
	rd.fov_x = fov_x;
	rd.fov_y = fov_y;

	rd.time = cg.time;
	memcpy( rd.areamask, cg.snap->areamask, sizeof( rd.areamask ) );

	// the main-scene viewport (CG_DrawActiveFrame) has already issued its
	// trap_R_RenderScene by the time the compositor dispatches this camera
	// viewport, and RE_RenderScene advances the renderer's first-scene-entity /
	// dlight / poly cursors to the current count at completion. The renderer's
	// scene arrays therefore look empty to a second RenderScene. Mirror the
	// scene-building block from CG_DrawActiveFrame to re-populate the scene
	// (entities, effects, polys, lights) before rendering the camera pass, so it
	// shows the same world geometry AND entities the main view does. cg.time and
	// all the per-frame state are unchanged since the main pass (same engine
	// frame), so re-running these Add* calls is safe and idempotent — they age
	// nothing further and re-emit the same refEntities. The first-person view
	// weapon is intentionally NOT re-added: it is anchored to the main view's
	// cg.refdef and would float, detached, in this third-person chase view.
	trap_R_ClearScene();
	if ( !cg.hyperspace ) {
		CG_AddPacketEntities();
		CG_AddLocalEntities();
		CG_AddRailTrails();
		CG_AddPlayerTrails();
#if FEAT_ATMOSPHERIC
		CG_AddAtmosphericEffects();
#endif
#if FEAT_LENS_FLARES
		CG_AddLensFlares();
#endif
#if FEAT_ENV_LIGHTS
		CG_AddEnvironmentLights();
#endif
	}

	trap_R_RenderScene( &rd );
}

void CG_Init( int serverMessageNum, int serverCommandSequence, int clientNum )
{
	const char *s;

	// Publish per-game identity to engine cvars. The wired engine reads
	// cl_gamename for master-server queries and never includes bg_public.h.
	trap_Cvar_Set( "cl_gamename", GAMENAME_FOR_MASTER );

#if defined( WASM_MODULE )
	// Typed/versioned VM-IPC ABI handshake (decision 2 = B, exact-match): query the
	// engine's cgame ABI version over the reserved syscall and assert it equals the
	// version this module was built against. A mismatch is a hard error.
	{
		int engineAbi = trap_VM_ABI_Query();
		if ( engineAbi != CGAME_IMPORT_API_VERSION ) {
			trap_Error( va( "VM ABI mismatch: module built for %d, engine %d", CGAME_IMPORT_API_VERSION, engineAbi ) );
		}
		Com_Log( SEV_INFO, LOG_CH( ch_cgame ), "VM ABI handshake ok (v%d)\n", engineAbi );
	}
#endif

	// clear everything
	memset( &cgs, 0, sizeof( cgs ) );
	memset( &cg, 0, sizeof( cg ) );
	memset( cg_entities, 0, sizeof( cg_entities ) );
	memset( cg_weapons, 0, sizeof( cg_weapons ) );
	memset( cg_items, 0, sizeof( cg_items ) );

	cg.clientNum	 = clientNum;
	cg.lastArcTarget = -1;

	cgs.processedSnapshotNum  = serverMessageNum;
	cgs.serverCommandSequence = serverCommandSequence;

	// detect a Quake-1 BSP (com_mapBspVersion == 29 — same
	// signal the game module uses to gate Q1_LinkDoors). Gates the
	// Q1-fidelity water-surface FX in cg_weapons.c / cg_effects.c.
	{
		char bspVer[16];
		trap_Cvar_VariableStringBuffer( "com_mapBspVersion", bspVer, sizeof( bspVer ) );
		cgs.q1Map = ( atoi( bspVer ) == 29 );
	}

	// load a few needed things before we do any screen updates
	cgs.media.whiteShader = trap_R_RegisterShader( "*white" );

	CG_RegisterCvars();

	CG_InitConsoleCommands();


	cg.weaponSelect = WP_MACHINEGUN;

	cgs.redflag = cgs.blueflag = -1; // For compatibily, default to unset for
	cgs.flagStatus			   = -1;
	// old servers

	// get the rendering configuration from the client system and derive
	// the virtual-screen scale/bias factors (M1: extracted into a helper so
	// CG_DrawActiveFrame can re-run it after a resolution change)
	CG_RefreshScreenDims();

	// get the gamestate from the client system
	trap_GetGameState( &cgs.gameState );

	// check version
	s = CG_ConfigString( CS_GAME_VERSION );
	if ( strcmp( s, GAME_VERSION ) != 0 ) {
		Com_Terminate( TERM_CLIENT_DROP, "Client/Server game mismatch: %s/%s", GAME_VERSION, s );
	}

	s				   = CG_ConfigString( CS_LEVEL_START_TIME );
	cgs.levelStartTime = atoi( s );

	CG_ParseServerinfo();

	// PM: Setup according to the physics settings
	PM_UpdateSettings( cgs.gametype );

	// load the new map
	trap_UpdateScreen();

	trap_CM_LoadMap( cgs.mapname );

	cg.loading = qtrue; // force players to load instead of defer

	trap_UpdateScreen();

	CG_RegisterSounds();

	trap_UpdateScreen();

	CG_RegisterGraphics();

	trap_UpdateScreen();

	CG_RegisterClients(); // if low on memory, some clients will be deferred

	cg.loading = qfalse; // future players will be deferred

	CG_InitLocalEntities();
	CG_ClearRailTrails();

	// Font loading is handled client-side by Text_Init() in WiredUI_Init().
	// cgame uses trap_R_DrawTextNorm() -- no local font init needed.

#if FEAT_LENS_FLARES
	CG_InitLensFlares();
#endif

	// Make sure we have update values (scores)
	CG_SetConfigValues();

#if FEAT_MUSIC_PLAYLIST
	CG_ParsePlayList();
#endif
	CG_StartMusic();

	trap_UpdateScreen();

	CG_ShaderStateChanged();

	trap_S_ClearLoopingSounds( qtrue );

#if FEAT_WIRED_UI
	/* Register the cgame's "main_scene" viewport
	 * provider with the WiredUI compositor. The .wui WUI_LAYER_WORLD_
	 * VIEWPORT panel (apps/q3now/content/ui/world_main.wui) carries a `type
	 * viewport id "main_scene"` itemDef; the compositor's walk dispatches
	 * for that itemDef.
	 *
	 * WN-BLACKFIX: this provider is VM-routed (is_vm_routed=qtrue,
	 * render=NULL). The cgame must NOT hand the engine a raw cgame fn-ptr —
	 * dereferencing VM-space code from the engine is invalid and silently
	 * never reaches the cgame body (the black-screen defect). Instead the
	 * engine resolves this provider, sees is_vm_routed, and enters the cgame
	 * via VM_Call(cgvm, CG_RENDER_VIEWPORT, vm_key) — the proper VM ABI. The
	 * cgame's CG_RenderViewport handler then pulls per-frame context via
	 * trap_GetSceneFrameContext (slot 224) and issues CG_DrawActiveFrame for
	 * WUI_VIEWPORT_KEY_MAIN_SCENE. The engine-side direct CL_CGameRendering
	 * call (cl_wired_clay.c) is retired. */
	{
		static const wuiViewportProvider_t cg_main_scene_provider = {
			.render		  = NULL, /* VM-routed: engine uses VM_Call, not this */
			.lifetime	  = WUI_VIEWPORT_LIFETIME_LEVEL,
			.input_mode	  = WUI_VIEWPORT_INPUT_MODAL_CGAME,
			.userdata	  = NULL,
			.is_vm_routed = qtrue,
			.vm_key		  = WUI_VIEWPORT_KEY_MAIN_SCENE,
		};
		/* The main view appears as two cvar-gated itemDefs in world_main.wui —
		 * a full-screen one and a half-width split one — under distinct ids.
		 * Both bind to this one provider (the registry is id-keyed; many ids may
		 * point at one provider), so whichever itemDef is visible for the current
		 * cl_splitScreen value renders the main scene into its rect. The provider
		 * fields are passed as scalars (not the struct) so the struct never
		 * crosses the VM boundary, where wasm32/x64 pointer widths differ. */
		trap_RegisterViewportProvider( "main_scene_full", cg_main_scene_provider.lifetime,
									   cg_main_scene_provider.input_mode, cg_main_scene_provider.is_vm_routed,
									   cg_main_scene_provider.vm_key );
		trap_RegisterViewportProvider( "main_scene_split", cg_main_scene_provider.lifetime,
									   cg_main_scene_provider.input_mode, cg_main_scene_provider.is_vm_routed,
									   cg_main_scene_provider.vm_key );
	}

	/* Secondary camera viewport: a second view of the same world from a
	 * fixed/chase camera, bound to the world_main.wui `id "camera"` itemDef.
	 * VM-routed like main_scene (the engine enters the cgame via VM_Call for its
	 * key, so this same cgame VM builds the camera refdef and renders it into
	 * the itemDef's sub-rect). Passive: no input is routed to it. Level lifetime
	 * so it auto-cleans on map change. */
	{
		static const wuiViewportProvider_t cg_camera_provider = {
			.render		  = NULL, /* VM-routed: engine uses VM_Call, not this */
			.lifetime	  = WUI_VIEWPORT_LIFETIME_LEVEL,
			.input_mode	  = WUI_VIEWPORT_INPUT_PASSIVE_DISPLAY,
			.userdata	  = NULL,
			.is_vm_routed = qtrue,
			.vm_key		  = WUI_VIEWPORT_KEY_CAMERA,
		};
		/* Scalar fields (not the struct) cross the VM boundary — see the
		 * main-scene registration above. */
		trap_RegisterViewportProvider( "camera", cg_camera_provider.lifetime, cg_camera_provider.input_mode,
									   cg_camera_provider.is_vm_routed, cg_camera_provider.vm_key );
	}
#endif
}

/*
=================
CG_Shutdown

Called before every level change or subsystem restart
=================
*/
void CG_Shutdown( void )
{
	// some mods may need to do cleanup work here,
	// like closing files or archiving session data

	/* Explicitly unregister the viewport providers. The registry also
	 * auto-cleans LEVEL-lifetime providers on CL_ShutdownLevel; these calls
	 * are the matching teardown for the CG_Init registrations and run first.
	 * The two main-scene ids share one provider but each owns a registry
	 * slot, so both are torn down. */
#if FEAT_WIRED_UI
	trap_UnregisterViewportProvider( "main_scene_full" );
	trap_UnregisterViewportProvider( "main_scene_split" );
	trap_UnregisterViewportProvider( "camera" );
#endif
}


/*
==================
CG_EventHandling
==================
 type 0 - no event handling
      1 - team menu
      2 - hud editor

*/
#ifndef MISSIONPACK
void CG_EventHandling( int type )
{
}


void CG_KeyEvent( int key, qboolean down )
{
}

void CG_MouseEvent( float x, float y )
{
}
#endif
