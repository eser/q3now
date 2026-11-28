// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef _BG_PUBLIC_H
#define _BG_PUBLIC_H
//
// bg_public.h -- definitions shared by both the server game and client game modules

// Quake3e engine extension syscall index — defined in engine's qcommon.h but
// referenced by g_public.h and cg_public.h which game modules include.
// Game modules don't include qcommon.h, so define it here.
#ifndef COM_TRAP_GETVALUE
#define COM_TRAP_GETVALUE 700
#endif
// ─────────────────────────────────────────────────────────────────────────────

// because games can change separately from the main system version, we need a
// second version that must match between game and cgame

#define	GAME_VERSION		"q3now-1"

// Per-game identity advertised to the master server. Game/cgame populate the
// engine cvars sv_gamename / sv_heartbeat / cl_gamename from these at init;
// engine code reads only the cvars and never includes this header.
#define	GAMENAME_FOR_MASTER		"q3now"
#define	HEARTBEAT_FOR_MASTER	"QuakeArena-1"

// feature flags — single source of truth for all modules
#include "../qcommon/q_feats.h"

// Engine ↔ game protocol-shared definitions live in wired/protocol.h. That
// file owns persEnum_t, statIndex_t, weapon_t, team_t, entityType_t (and
// pending: gitem_t, gametype_t, CS_BOTDIRECTIVES…). bg_public.h pulls them
// in here so game-side code keeps working unchanged.
#include "../qcommon/wired/protocol.h"

#define	DEFAULT_GRAVITY				800
#define	DEFAULT_MOVESPEED_PLAYER	320
#define	DEFAULT_MOVESPEED_SPECTATOR	480
#define	JUMP_VELOCITY				270
#define WALLJUMP_BOOST      		130
#define MAX_WALLJUMPS       		1

#define	QUAD_FACTOR					4
#define MAX_HEALTH					100
#define MAX_ARMOR					200

#define	GIB_HEALTH					-40
#define	GIB_VELOCITY	    		350
#define	GIB_JUMP		    		150

#define	MAX_ITEMS					256

#define	RANK_TIED_FLAG				0x4000

#define DEFAULT_SHOTGUN_SPREAD		600
#define DEFAULT_SHOTGUN_COUNT		16
#define DEFAULT_SHOTGUN_DOUBLE_BLAST_SPREAD	1000

#if FEAT_SHOTGUN_PATTERN
// Fixed pellet pattern: 1 center + 5 inner ring + 10 outer ring = 16 total
// Each entry is { normalized_radius, base_angle_in_radians }.
// Radius is scaled by DEFAULT_SHOTGUN_SPREAD * 16 at trace time.
// The entire pattern is rotated by the shot seed.
typedef struct {
	float radius;
	float angle;
} shotgunPelletDef_t;

static const shotgunPelletDef_t bg_shotgunPattern[DEFAULT_SHOTGUN_COUNT] = {
	// center (1 pellet)
	{ 0.00f, 0.0000f },
	// inner ring (5 pellets, 72 deg apart)
	{ 0.35f, 0.0000f },
	{ 0.35f, 1.2566f },
	{ 0.35f, 2.5133f },
	{ 0.35f, 3.7699f },
	{ 0.35f, 5.0265f },
	// outer ring (10 pellets, 36 deg apart)
	{ 0.80f, 0.0000f },
	{ 0.80f, 0.6283f },
	{ 0.80f, 1.2566f },
	{ 0.80f, 1.8850f },
	{ 0.80f, 2.5133f },
	{ 0.80f, 3.1416f },
	{ 0.80f, 3.7699f },
	{ 0.80f, 4.3982f },
	{ 0.80f, 5.0265f },
	{ 0.80f, 5.6549f },
};
#endif

#define WARMUP_TIME         15

#define	ITEM_RADIUS			15		// item sizes are needed for client side pickup detection
#define ITEM_PICKUP_SIZE    66

#define	LIGHTNING_RANGE		768

#define	SCORE_NOT_PRESENT	-9999	// for the CS_SCORES[12] when only one player is present

#define	VOTE_TIME			30000	// 30 seconds before vote times out

#define PLAYER_WIDTH		15
#define	MINS_Z				-24
#define MAXS_Z				32
#define	DEFAULT_VIEWHEIGHT	26
#define CROUCH_MAXS_Z		16
#define CROUCH_VIEWHEIGHT	12
#define DEAD_MAXS_Z			-8
#define	DEAD_VIEWHEIGHT		-16

// Divisor quantizing the scalar knockback into the 8-bit gib EV_GIB_PLAYER
// eventParm: a parm of 0..255 maps to 0..255*WIRED_GIB_KNOCKBACK_DIVISOR
// knockback-speed units for the directional gib launch. The game encodes
// (knockback / DIVISOR) into the parm; the cgame decodes (parm * DIVISOR).
// Shared so both sides agree on the scale.
#define WIRED_GIB_KNOCKBACK_DIVISOR		8
#define INVUL_RADIUS		42

#define TA_OBELISK_HEALTH        2500
#define TA_OBELISK_REGEN_PERIOD  1
#define TA_OBELISK_REGEN_AMOUNT  15

#define TA_CUBE_TIMEOUT          30

//
// config strings are a general means of communicating variable length strings
// from the server to all connected clients.
//

// CS_* configstring slot indices live in wired/protocol.h.

// gametype_t, GF_CAMPAIGN, ggametype_t, bg_gametypelist[] live in wired/protocol.h.

int			BG_GametypeBits( const char *token );		// single token → bitmask of matching gametypes
int			BG_GametypeForToken( const char *token );	// single token → gametype_t, or -1 if not found
qboolean	BG_IsTeamGametype( gametype_t gametype );

typedef enum { GENDER_MALE, GENDER_FEMALE, GENDER_NEUTER } gender_t;

/*
===================================================================================

PMOVE MODULE

The pmove code takes a player_state_t and a usercmd_t and generates a new player_state_t
and some other output data.  Used for local prediction on the client game and true
movement on the server game.
===================================================================================
*/

// pmtype_t lives in wired/protocol.h.

typedef enum {
	WEAPON_READY,
	WEAPON_RAISING,
	WEAPON_DROPPING,
	WEAPON_FIRING
} weaponstate_t;

// pmove->pm_flags
#define	PMF_DUCKED				1
#define	PMF_JUMP_HELD			2
#define	PMF_BACKWARDS_JUMP		8		// go into backwards land
#define	PMF_BACKWARDS_RUN		16		// coast down to backwards run
#define	PMF_TIME_LAND			32		// pm_time is time before rejump
#define	PMF_TIME_KNOCKBACK		64		// pm_time is an air-accelerate only time
#define	PMF_TIME_WATERJUMP		256		// pm_time is waterjump
#define	PMF_RESPAWNED			512		// clear after attack and jump buttons come up
#define	PMF_USE_ITEM_HELD		1024
#define PMF_GRAPPLE_PULL		2048	// pull towards grapple location
#define PMF_FOLLOW				4096	// spectate following another player
#define PMF_SCOREBOARD			8192	// spectate as a scoreboard
#define PMF_DEFLECTOR_EXPAND	16384	// deflector sphere set to full size
#define PMF_AUTOPILOT			32768	// the bot brain drives this player: cgame interpolates, no prediction

#define	PMF_ALL_TIMES	(PMF_TIME_WATERJUMP|PMF_TIME_LAND|PMF_TIME_KNOCKBACK)

// pmove->waterlevel
#define WATERLEVEL_NONE			0	// no water at all
#define WATERLEVEL_FEET			1	// just the feet are under water
#define WATERLEVEL_HALFWAY		2 	// wading / swimming at surface
#define WATERLEVEL_SUBMERGED	3 	// fully underwater (max possible waterlevel)

#define	MAXTOUCH	32
// Tag name pmove_s lets wired/protocol.h forward-declare the type for the
// gattack_t alt-fire callback signatures without pulling pmove_t's full
// definition into the engine-side header.
typedef struct pmove_s {
	// state (in / out)
	playerState_t	*ps;

	// command (in)
	usercmd_t	cmd;
	int			tracemask;			// collide against these types of surfaces
	int			debugLevel;			// if set, diagnostic output will be printed
	int			stepDebugLevel;		// if set, log every PM_StepSlideMove attempt
	qboolean	noFootsteps;		// if the game is setup for no footsteps by the server
	qboolean	gauntletHit;		// true if a gauntlet attack would actually hit something

	int			framecount;

	// results (out)
	int			numtouch;
	int			touchents[MAXTOUCH];

	vec3_t		mins, maxs;			// bounding box size

	int			watertype;
	int			waterlevel;

	float		xyspeed;

	// for fixed msec Pmove
	int			pmove_fixed;
	int			pmove_msec;

	// feature flags bitmask (A4) — set from cvars in g_active.c / cg_predict.c
	int			pmove_flags;
#define PMF_OVERBOUNCE            0x0001  // allow overbounce (3C)
#define PMF_FAST_SWITCH_SKIP_DROP 0x0002  // fast switch mode 1: skip drop anim (5A)
#define PMF_FAST_SWITCH_INSTANT   0x0006  // fast switch mode 2: instant (both bits) (5A)
#define PMF_FAST_SWITCH_MASK      0x0006  // mask for fast switch bits

	// callbacks to test the world
	// these will be different functions during game and cgame
	void		(*trace)( trace_t *results, const vec3_t start, const vec3_t mins, const vec3_t maxs, const vec3_t end, int passEntityNum, int contentMask );
	int			(*pointcontents)( const vec3_t point, int passEntityNum );
} pmove_t;

// if a full pmove isn't done on the client, you can just update the angles
void PM_UpdateViewAngles( playerState_t *ps, const usercmd_t *cmd );
void Pmove (pmove_t *pmove);

void 		PM_UpdateSettings(int gametype);

// Backpacks
extern int		pm_backpacks;

// Radius Damage Fix
extern int		pm_radiusdamagefix;

// Respawn delay
extern float	pm_clientrespawndelay;

//===================================================================================


// statIndex_t (player_state->stats[] indexes) lives in wired/protocol.h.

#if FEAT_FREEZETAG
#define FROZENSTATE_NORMAL   0
#define FROZENSTATE_FROZEN   1
#define FROZENSTATE_THAWING  2
#endif

#if FEAT_MOVEMENT_KEYS
#define KEYS_FORWARD    (1 << 0)
#define KEYS_BACK       (1 << 1)
#define KEYS_LEFT       (1 << 2)
#define KEYS_RIGHT      (1 << 3)
#define KEYS_JUMP       (1 << 4)
#define KEYS_CROUCH     (1 << 5)
#define KEYS_ATTACK     (1 << 6)
#define KEYS_USE        (1 << 7)
#define KEYS_WALK       (1 << 8)
#define KEYS_GESTURE    (1 << 9)
#endif


// persEnum_t (player_state->persistant[] indexes) lives in wired/protocol.h.


// entityState_t->eFlags
#define	EF_DEAD				0x00000001		// don't draw a foe marker over players with EF_DEAD
#define	EF_NODRAW			0x00000002		// may have an event, but no model (unspawned items)
#define	EF_TELEPORT_BIT		0x00000004		// toggled every time the origin abruptly changes
#define EF_PLAYER_EVENT		0x00000008
#define	EF_MOVER_STOP		0x00000010		// will push otherwise
#define EF_CLOAK			0x00000020

#define EF_DROPPED_ITEM 	0x00000040
#define	EF_BACKPACK			0x00000080		// PM: Backpack indicator bit
#define	EF_BOUNCE			0x00000100		// for missiles
#define	EF_BOUNCE_HALF		0x00000200		// for missiles
#define EF_GRENADE_BOUNCE	0x00000400		// Q1/Q2-style grenade bounce (0.5x normal restitution)

#define	EF_FIRING_PRI		0x00000040		// for lightning gun
#define	EF_FIRING_SEC		0x00000080
#define	EF_TALK				0x00000100		// draw a talk balloon
#define	EF_CONNECTION		0x00000200		// draw a connection trouble sprite
#define	EF_VOTED			0x00000400		// already cast a vote
#define EF_TEAMVOTED		0x00000800		// already cast a team vote
#define	EF_GRAPPLE			0x00001000
#define EF_SPAWN_PROTECT	0x00002000		// spawn protection white shell (2B)
#define EF_FROZEN			0x00004000		// frozen in freezetag — ice shell (7A)
#define EF_KAMIKAZE			0x00008000		// alt-fire button held and weapon has alt-fire

#define	EF_AWARD_EXCELLENT	0x00010000		// draw an excellent sprite
#define	EF_AWARD_GAUNTLET	0x00020000		// draw a gauntlet sprite
#define	EF_AWARD_IMPRESSIVE	0x00040000		// draw an impressive sprite
#define EF_AWARD_CAP		0x00080000		// draw the capture sprite
#define	EF_AWARD_DEFEND		0x00100000		// draw a defend sprite
#define	EF_AWARD_ASSIST		0x00200000		// draw a assist sprite
#define EF_AWARD_DENIED		0x00400000		// denied

// powerup_t and holdable_t live in wired/protocol.h.

#define BG_HOLDABLE_BIT(h) (1 << (h))


// weapon_t lives in wired/protocol.h.

typedef enum {
    ARM_NONE,

    ARM_JACKET,
    ARM_COMBAT,
    ARM_HEAVY,

    ARM_NUM_ARMOR
} armor_t;

// reward sounds (stored in ps->persistant[PERS_PLAYEREVENTS])
#define	PLAYEREVENT_DENIEDREWARD		0x0001
#define	PLAYEREVENT_GAUNTLETREWARD		0x0002
#define PLAYEREVENT_HOLYSHIT			0x0004

// entityState_t->event values
// entity events are for effects that take place relative
// to an existing entities origin.  Very network efficient.

// two bits at the top of the entityState->event field
// will be incremented with each change in the event so
// that an identical event started twice in a row can
// be distinguished.  And off the value with ~EV_EVENT_BITS
// to retrieve the actual event number
#define	EV_EVENT_BIT1		0x00000100
#define	EV_EVENT_BIT2		0x00000200
#define	EV_EVENT_BITS		(EV_EVENT_BIT1|EV_EVENT_BIT2)

#define	EVENT_VALID_MSEC	300

/* entityState.generic1 metadata for an EV_MISSILE_MISS generated by fuse or
 * scripted detonation rather than a collision surface. */
#define WIRED_MISSILE_EVENT_FREE_AIR 0x00000001

typedef enum {
	EV_NONE,

	EV_FOOTSTEP,
	EV_FOOTSTEP_METAL,
	EV_FOOTSPLASH,
	EV_FOOTWADE,
	EV_SWIM,

	EV_STEP_4,
	EV_STEP_8,
	EV_STEP_12,
	EV_STEP_16,

	EV_FALL_SHORT,
	EV_FALL_MEDIUM,
	EV_FALL_FAR,

	EV_JUMP_PAD,			// boing sound at origin, jump sound on player

	EV_JUMP,
	EV_WATER_TOUCH,	// foot touches
	EV_WATER_LEAVE,	// foot leaves
	EV_WATER_UNDER,	// head touches
	EV_WATER_CLEAR,	// head leaves

	EV_ITEM_PICKUP,			// normal item pickups are predictable
	EV_GLOBAL_ITEM_PICKUP,	// powerup / team sounds are broadcast to everyone

	EV_NOAMMO,
	EV_CHANGE_WEAPON,
	EV_FIRE_WEAPON_PRI,
	EV_FIRE_WEAPON_SEC,

	EV_USE_ITEM0,
	EV_USE_ITEM1,
	EV_USE_ITEM2,
	EV_USE_ITEM3,
	EV_USE_ITEM4,
	EV_USE_ITEM5,
	EV_USE_ITEM6,
	EV_USE_ITEM7,
	EV_USE_ITEM8,
	EV_USE_ITEM9,
	EV_USE_ITEM10,
	EV_USE_ITEM11,
	EV_USE_ITEM12,
	EV_USE_ITEM13,
	EV_USE_ITEM14,
	EV_USE_ITEM15,

	EV_ITEM_RESPAWN,
	EV_ITEM_POP,
	EV_PLAYER_TELEPORT_IN,
	EV_PLAYER_TELEPORT_OUT,

	EV_GRENADE_BOUNCE,		// eventParm will be the soundindex

	EV_GENERAL_SOUND,
	EV_GLOBAL_SOUND,		// no attenuation
	EV_GLOBAL_TEAM_SOUND,

	EV_BULLET_HIT_FLESH,
	EV_BULLET_HIT_WALL,

	EV_MISSILE_HIT,
	EV_MISSILE_MISS,
	EV_MISSILE_MISS_METAL,
	EV_RAILTRAIL,
	EV_SHOTGUN,
	EV_SHOTGUN_WIDE,
	EV_BULLET,				// otherEntity is the shooter
// eser - lightning discharge
    EV_LIGHTNING_DISCHARGE,
// eser - lightning discharge

	EV_PAIN,
	EV_DEATH1,
	EV_DEATH2,
	EV_DEATH3,
	EV_OBITUARY,

	EV_POWERUP_QUAD,
	EV_POWERUP_BERSERK,
	EV_POWERUP_BATTLESUIT,
	EV_POWERUP_REGEN,

	EV_GIB_PLAYER,			// gib a previously living player
	EV_SCOREPLUM,			// score plum
#if FEAT_DAMAGE_PLUMS
	EV_DAMAGEPLUM,			// floating damage number (attacker-only)
#endif
#if FEAT_PING_LOCATION
	EV_PING_LOCATION,		// team coordination ping (4G)
#endif
#if FEAT_FREEZETAG
	EV_FREEZE,				// player frozen in freezetag (7A)
#endif

//#ifdef MISSIONPACK
	EV_KAMIKAZE,			// kamikaze explodes
	EV_OBELISKEXPLODE,		// obelisk explodes
	EV_OBELISKPAIN,			// obelisk is in pain
	EV_DEFLECTOR_IMPACT,	// deflector sphere impact
	EV_DEFLECTOR_JUICED,	// deflector juiced effect
	EV_LIGHTNINGBOLT,		// lightning bolt bounced of deflector sphere
	EV_LIGHTNING_ARC,		// chain arc beam from primary target to secondary target
//#endif

	EV_DEBUG_LINE,
	EV_STOPLOOPINGSOUND,
	EV_TAUNT,
	EV_TAUNT_YES,
	EV_TAUNT_NO,
	EV_TAUNT_FOLLOWME,
	EV_TAUNT_GETFLAG,
	EV_TAUNT_GUARDBASE,
	EV_TAUNT_PATROL,

#if FEAT_EARTHQUAKE_SYSTEM
	EV_EARTHQUAKE,
#endif

	EV_EMIT_DEBRIS,			// func_breakable shattered: spawn debris chunks
							// (eventParm = chunk count); origin = break center

	EV_NUM_ENTITY_EVENTS	// must be last — used by BUILD_ASSERT in bg_misc.c
} entity_event_t;


typedef enum {
	GTS_RED_CAPTURE,
	GTS_BLUE_CAPTURE,
	GTS_RED_RETURN,
	GTS_BLUE_RETURN,
	GTS_RED_TAKEN,
	GTS_BLUE_TAKEN,
	GTS_REDOBELISK_ATTACKED,
	GTS_BLUEOBELISK_ATTACKED,
	GTS_REDTEAM_SCORED,
	GTS_BLUETEAM_SCORED,
	GTS_REDTEAM_TOOK_LEAD,
	GTS_BLUETEAM_TOOK_LEAD,
	GTS_TEAMS_ARE_TIED,
	GTS_KAMIKAZE
} global_team_sound_t;

// animations
typedef enum {
	BOTH_DEATH1,
	BOTH_DEAD1,
	BOTH_DEATH2,
	BOTH_DEAD2,
	BOTH_DEATH3,
	BOTH_DEAD3,

	TORSO_GESTURE,

	TORSO_ATTACK,
	TORSO_ATTACK2,

	TORSO_DROP,
	TORSO_RAISE,

	TORSO_STAND,
	TORSO_STAND2,

	LEGS_WALKCR,
	LEGS_WALK,
	LEGS_RUN,
	LEGS_BACK,
	LEGS_SWIM,

	LEGS_JUMP,
	LEGS_LAND,

	LEGS_JUMPB,
	LEGS_LANDB,

	LEGS_IDLE,
	LEGS_IDLECR,

	LEGS_TURN,

	TORSO_GETFLAG,
	TORSO_GUARDBASE,
	TORSO_PATROL,
	TORSO_FOLLOWME,
	TORSO_AFFIRMATIVE,
	TORSO_NEGATIVE,

	MAX_ANIMATIONS,

	LEGS_BACKCR,
	LEGS_BACKWALK,
	FLAG_RUN,
	FLAG_STAND,
	FLAG_STAND2RUN,

	MAX_TOTALANIMATIONS
} animNumber_t;

// Q1 monster animation codes. A monster is single-mesh (one animation axis), so
// this is a small independent enum, NOT the player's torso/legs animNumber_t. The
// server sets one of these into entityState_t.legsAnim from the behaviorState FSM;
// the CLIENT (cgame) resolves the code to a frame range (derived from the Q1 .mdl
// frame names via the MDL-anim query) and ticks + lerps it — mirroring the IQM
// named-animation path. Keep the order stable (it is the wire value).
typedef enum {
	MANIM_STAND = 0,   // idle / at-rest
	MANIM_WALK,        // slow locomotion (hunt/alert approach)
	MANIM_RUN,         // fast locomotion (flee / take-cover / charge)
	MANIM_ATTACK,      // in-range attack
	MANIM_PAIN,        // hit reaction
	MANIM_DEATH,       // death (plays once, no loop)
	MANIM_COUNT
} monsterAnim_t;


typedef struct animation_s {
	int		firstFrame;
	int		numFrames;
	int		loopFrames;			// 0 to numFrames
	int		frameLerp;			// msec between frames
	int		initialLerp;		// msec to get to first frame
	int		reversed;			// true if animation is reversed
	int		flipflop;			// true if animation should flipflop back to base
} animation_t;


// flip the togglebit every time an animation
// changes so a restart of the same anim can be detected
#define	ANIM_TOGGLEBIT		128


// team_t lives in wired/protocol.h.

// Time between location updates
#define TEAM_LOCATION_UPDATE_TIME		1000

// How many players on the overlay
#define TEAM_MAXOVERLAY		32

//team task
typedef enum {
	TEAMTASK_NONE,
	TEAMTASK_OFFENSE,
	TEAMTASK_DEFENSE,
	TEAMTASK_PATROL,
	TEAMTASK_FOLLOW,
	TEAMTASK_RETRIEVE,
	TEAMTASK_ESCORT,
	TEAMTASK_CAMP
} teamtask_t;

// meansOfDeath_t, projectileType_t, BG_ModShortName live in wired/protocol.h.

float BG_GetArmorProtection( int armorClass );
int BG_GetEffectiveHealth( int health, int armorClass, int armor );
void BG_GetColorForAmount( int amount, vec4_t hcolor );

// itemType_t, gitem_t, bg_itemlist[], bg_numItems live in wired/protocol.h.

// attackType_t and gattack_t live in wired/protocol.h.

// ── Recoil/spread model (RS-1 foundation) ───────────────────────────────────
// Deterministic SHARED spread magnitude: the server uses it for the authoritative
// bullet-cone size and the client uses it for the crosshair fire-spread, from the
// SAME synced inputs (predictedPlayerState) — zero networked recoil. Mirrors the
// gauntlet-charge pattern: a synced serverTime anchor (ps->fireRampStartTime) +
// a pure formula → both sides derive the same value with no extra bandwidth.
// PURE + deterministic: reads only synced ps fields + the shared bg_attacklist
// table; no RNG (the per-pellet direction RNG stays server-side — this returns
// the MAGNITUDE only). 0 for attacks with no cone.
//
// RS-3: the SERVER bullet cone (g_machinegun.c MG primary+burst, g_shotgun.c
// shotgun bloom) is now wired to this. `attackIdx` selects the ACTIVE attack row
// (ATT_MACHINEGUN_PRIMARY / ATT_MACHINEGUN_BURST / ATT_SHOTGUN_PRIMARY) so the
// burst uses its own {20,80,…} curve, not the weapon's primary. RS-5 wires the
// crosshair (still Lua recoil=0.0 today). Anchor lifecycle = RS-2/RS-3 PM_Weapon.
float BG_CalcWeaponSpread( const playerState_t *ps, int attackIdx, int time );
// Normalized 0..1 ramp position = (current-base)/(ceiling-base); the crosshair
// (RS-5) consumes this. Returns 0 when the attack has no ramp (ceiling==base).
float BG_CalcWeaponSpreadNormalized( const playerState_t *ps, int attackIdx, int time );
// At-rest cone for an attack (== BG_CalcWeaponSpread with no anchor / zeroed ps).
// SSOT accessor for callers without a playerState (e.g. legacy bot-weapon-info).
// RS-3-flag.
float BG_AttackSpreadBase( int attackIdx );

// MG burst alt-fire callbacks (implemented in bg_pmove.c)
qboolean PM_MG_Burst_Start( pmove_t *pm );
qboolean PM_MG_Burst_Think( pmove_t *pm );
void     PM_MG_Burst_Release( pmove_t *pm );

// Gauntlet lunge alt-fire callbacks (implemented in bg_pmove.c)
#define GAUNTLET_CHARGE_TIME    750     // ms to fully charge lunge
#define GAUNTLET_LUNGE_SPEED    700.0f  // forward velocity impulse

qboolean PM_Gauntlet_Lunge_Start( pmove_t *pm );
qboolean PM_Gauntlet_Lunge_Think( pmove_t *pm );
void     PM_Gauntlet_Lunge_Release( pmove_t *pm );

// SG double-blast alt-fire callbacks (implemented in bg_pmove.c)
qboolean PM_SG_DoubleBlast_Start( pmove_t *pm );
qboolean PM_SG_DoubleBlast_Think( pmove_t *pm );
void     PM_SG_DoubleBlast_Release( pmove_t *pm );

// LG chain arc alt-fire callbacks (implemented in bg_pmove.c)
#define LG_CHAIN_ARC_RANGE      192.0f  // max arc distance from primary target to secondary
#define LG_CHAIN_ARC_DAMAGE     3       // damage per tick to secondary target (~37.5% of primary 8)
#define LG_CHAIN_ARC_AMMO_MULT  2       // ammo drain multiplier in chain mode

qboolean PM_LG_ChainArc_Start( pmove_t *pm );
qboolean PM_LG_ChainArc_Think( pmove_t *pm );
void     PM_LG_ChainArc_Release( pmove_t *pm );

// bg_attacklist[], BG_AttackByShortname, gweapon_t, bg_weaponlist[] live in wired/protocol.h.

// Coarse, wire-safe material response carried by hitscan impact events.
// Value 0 is the backwards-compatible fallback for old demos/servers and
// surfaces without an authored response flag.
typedef enum {
	HITSCAN_IMPACT_DEFAULT = 0,
	HITSCAN_IMPACT_METAL,
	HITSCAN_IMPACT_DUST,
	HITSCAN_IMPACT_MATERIAL_COUNT
} hitscanImpactMaterial_t;

static ID_INLINE hitscanImpactMaterial_t BG_HitscanImpactMaterialForSurfaceFlags( int surfaceFlags ) {
	if ( surfaceFlags & SURF_METALSTEPS ) {
		return HITSCAN_IMPACT_METAL;
	}
	if ( surfaceFlags & SURF_DUST ) {
		return HITSCAN_IMPACT_DUST;
	}
	return HITSCAN_IMPACT_DEFAULT;
}

gitem_t	*BG_FindItem( const char *pickupName );
gitem_t	*BG_FindItemForWeapon( weapon_t weapon );
gitem_t	*BG_FindItemForPowerup( powerup_t pw );
gitem_t	*BG_FindItemForHoldable( holdable_t pw );
qboolean BG_HoldableIsSelectable( holdable_t h );
#define	ITEM_INDEX(x) ((x)-bg_itemlist)

qboolean	BG_CanItemBeGrabbed( int gametype, const entityState_t *ent, const playerState_t *ps );


// MASK_* content masks live in wired/protocol.h.


// entityType_t (entityState_t->eType) lives in wired/protocol.h.



void	BG_EvaluateTrajectory( const trajectory_t *tr, int atTime, vec3_t result );
void	BG_EvaluateTrajectoryDelta( const trajectory_t *tr, int atTime, vec3_t result );

void	BG_AddPredictableEventToPlayerstate( int newEvent, int eventParm, playerState_t *ps );

void	BG_TouchJumpPad( playerState_t *ps, entityState_t *jumppad );

void	BG_PlayerStateToEntityState( playerState_t *ps, entityState_t *s, qboolean snap );
void	BG_PlayerStateToEntityStateExtraPolate( playerState_t *ps, entityState_t *s, int time, qboolean snap );

qboolean	BG_PlayerTouchesItem( playerState_t *ps, entityState_t *item, int atTime );


#define ARENAS_PER_TIER		4
#define MAX_ARENAS			1024
#define	MAX_ARENAS_TEXT		8192

#define MAX_BOTS			1024
#define MAX_BOTS_TEXT		8192

// Bot skill level range (Q3 convention: integer [1..5], 1=novice, 5=expert).
// Centralized so call sites never encode the range directly.
#define BOT_SKILL_MIN      1.0f
#define BOT_SKILL_MAX      5.0f
// Number of attack slots per weapon (0 = primary fire, 1 = secondary/alt fire).
#define NUM_ATTACK_SLOTS   2


// Kamikaze

// 1st shockwave times
#define KAMI_SHOCKWAVE_STARTTIME		0
#define KAMI_SHOCKWAVEFADE_STARTTIME	1500
#define KAMI_SHOCKWAVE_ENDTIME			2000
// explosion/implosion times
#define KAMI_EXPLODE_STARTTIME			250
#define KAMI_IMPLODE_STARTTIME			2000
#define KAMI_IMPLODE_ENDTIME			2250
// 2nd shockwave times
#define KAMI_SHOCKWAVE2_STARTTIME		2000
#define KAMI_SHOCKWAVE2FADE_STARTTIME	2500
#define KAMI_SHOCKWAVE2_ENDTIME			3000
// radius of the models without scaling
#define KAMI_SHOCKWAVEMODEL_RADIUS		88
#define KAMI_BOOMSPHEREMODEL_RADIUS		72
// maximum radius of the models during the effect
#define KAMI_SHOCKWAVE_MAXRADIUS		1320
#define KAMI_BOOMSPHERE_MAXRADIUS		720
#define KAMI_SHOCKWAVE2_MAXRADIUS		704

// Tracemap (3A)
#if FEAT_ATMOSPHERIC
float	BG_GetSkyHeightAtPoint( vec3_t pos );
float	BG_GetGroundHeightAtPoint( vec3_t pos );
void	BG_GenerateTracemap( vec3_t world_mins, vec3_t world_maxs,
			void (*trace)( trace_t *, const vec3_t, const vec3_t, const vec3_t, const vec3_t, int, int ) );
qboolean BG_TracemapLoaded( void );
const float *BG_GetTracemapGround( vec2_t out_mins, vec2_t out_maxs, int *out_size );
#endif

#endif // _BG_PUBLIC_H
