// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// g_local.h -- local definitions for game module

#include "qcommon/q_shared.h"
#include "bg_public.h"
#include "g_public.h"
#include "qcommon/wired/bot_scripts_shared.h"
#include "qcommon/wired/math/wired_rng.h"

//==================================================================

// the "gameversion" client command will print this plus compile date
#define	Q3NOW_GAMENAME	BASEGAME

#define BODY_QUEUE_SIZE		8

// Shared cap on concurrent non-client monsters. Both per-monster on-demand
// pools — the nav-movement pool (navEntityPool) and the behavior-state pool
// (behaviorPool) — are sized to this, so a monster that both moves and thinks
// acquires one slot from each without the caps diverging. Game-private
// (server-side, never serialized).
#define MAX_MONSTERS		128

#if FEAT_ELIMINATION
#define ROUND_WARMUP	0
#define ROUND_LIVE		1
#define ROUND_END		2
#endif

#define INFINITE			1000000

#define	FRAMETIME			100					// msec
#define	CARNAGE_REWARD_TIME	3000
#define REWARD_SPRITE_TIME	2000

#define	INTERMISSION_DELAY_TIME	1000

// gentity->flags
#define	FL_GODMODE				0x00000010
#define	FL_CLOAK				0x00000020
#define	FL_NOTARGET				0x00000040
#define FL_Q1MONSTER            0x00000080  // map-placed Q1 monster
#define FL_Q1_FIXED             0x00000100  // attached or scripted placement
#define	FL_TEAMMEMBER			0x00000400	// not the first on the team
#define FL_NO_KNOCKBACK			0x00000800
#define FL_NO_BOTS				0x00001000	// spawn point not for bot use
#define FL_NO_HUMANS			0x00002000	// spawn point just for bots
#define FL_FORCE_GESTURE		0x00004000	// force gesture on client
#define FL_PLAT_NO_RIDER_HOLD	0x00008000	// Q1 shaft trigger controls the hold instead of body contact

// movers are things like doors, plats, buttons, etc
typedef enum {
	MOVER_POS1,
	MOVER_POS2,
	MOVER_1TO2,
	MOVER_2TO1
} moverState_t;

//============================================================================

typedef struct gentity_s gentity_t;
typedef struct gclient_s gclient_t;

// per-attack stats for competitive scoreboards
typedef struct {
	int hits;
	int shots;
	int kills;
	int deaths;
	int damage;
} attackStat_t;

// unlagged: history buffer size
#define NUM_CLIENT_HISTORY 17

// minimal animation frame for server-side history (game-local, not cgame lerpFrame_t)
#if FEAT_UNLAGGED
typedef struct {
	int		frame;
	int		animationNumber;
	int		animationTime;
	float	backlerp;
} historyLerpFrame_t;
#endif

typedef struct {
	vec3_t		origin;
	vec3_t		mins;
	vec3_t		maxs;
	int			time;
#if FEAT_UNLAGGED
	vec3_t		currentAngles;
	vec3_t		legs_angles;
	vec3_t		torso_angles;
	vec3_t		viewangles;
	historyLerpFrame_t	legs;
	historyLerpFrame_t	torso;
#endif
} clientHistory_t;

// maximum number of entities that can target a single target_logic AND-gate
#define MAX_LOGIC_ENTITIES		10

// How a nav-driven monster moves toward its goal. GROUND (the default) rides the
// walkable-floor navmesh and is ground-clamped each leg; FLY/SWIM steer in a straight
// 3D line toward the enemy with no ground-clamp (a flyer/swimmer has no floor path).
// SWIM additionally keeps its legs inside water. Selected once at spawn from the
// character manifest's `movement` string.
typedef enum {
	NAVMOVE_GROUND = 0,   // default — every existing monster
	NAVMOVE_FLY,
	NAVMOVE_SWIM
} navMovement_t;

// How a monster attacks in BSTATE_BATTLE. MELEE (the default) traces a short forward
// swing and needs to be in melee range; RANGED fires a projectile aimed in full 3D from
// any distance (it does not close). Selected once at spawn from the character manifest's
// `attack` string. Data-flagged so a future ranged monster is pure data.
typedef enum {
	ATTACK_MELEE = 0,     // default — the 8 melee monsters
	ATTACK_RANGED
} attackMode_t;

struct gentity_s {
	entityState_t	s;				// communicated by server to clients
	entityShared_t	r;				// shared by both the server system and game

	// DO NOT MODIFY ANYTHING ABOVE THIS, THE SERVER
	// EXPECTS THE FIELDS IN THAT ORDER!
	//================================

	struct gclient_s	*client;			// NULL if not a client

	qboolean	inuse;

	char		*classname;			// set in QuakeEd
	int			spawnflags;			// set in QuakeEd

	qboolean	neverFree;			// if true, FreeEntity will only unlink
									// bodyque uses this

	int			flags;				// FL_* variables

	char		*model;
	char		*model2;
	int			freetime;			// level.time when the object was freed

	int			eventTime;			// events will be cleared EVENT_VALID_MSEC after set
	qboolean	freeAfterEvent;
	qboolean	unlinkAfterEvent;

	qboolean	physicsObject;		// if true, it can be pushed by movers and fall off edges
									// all game items are physicsObjects,
	float		physicsBounce;		// 1.0 = continuous bounce, 0.0 = no bounce
	int			clipmask;			// brushes with this content value will be collided against
									// when moving.  items and corpses do not collide against
									// players, for instance

	// movers
	moverState_t moverState;
	int			soundPos1;
	int			sound1to2;
	int			sound2to1;
	int			soundPos2;
	int			soundLoop;
	gentity_t	*parent;
	gentity_t	*nextTrain;
	gentity_t	*prevTrain;
	vec3_t		pos1, pos2;

	char		*message;

	int			timestamp;		// body queue sinking, etc

	char		*target;
	// The two map dialects use the same serialized string and timing slots.
	union {
		char *target2;       // Q3 relay secondary group
		char *q1Killtarget;  // Q1 group removed before firing target
	};
	char		*targetname;
	char		*team;			// mover linkage group (map-author string) — NOT allegiance
	char		*targetShaderName;
	char		*targetShaderNewName;
	gentity_t	*target_ent;

	float		speed;
	vec3_t		movedir;

	int			nextthink;
	void		(*think)(gentity_t *self);
	void		(*reached)(gentity_t *self);	// movers call this when hitting endpoint
	void		(*blocked)(gentity_t *self, gentity_t *other);
	void		(*touch)(gentity_t *self, gentity_t *other, trace_t *trace);
	void		(*use)(gentity_t *self, gentity_t *other, gentity_t *activator);
	void		(*pain)(gentity_t *self, gentity_t *attacker, int damage);
	void		(*die)(gentity_t *self, gentity_t *inflictor, gentity_t *attacker, int damage, int mod);

	int			pain_debounce_time;
	int			fly_sound_debounce_time;	// wind tunnel
	int			last_move_time;

	int			health;
	int			armor;			// target_playerstats: armor value to grant

	qboolean	takedamage;
	// Set when a death gibbed but the gib was deferred to the end of a shotgun
	// blast (see WIRED_SHOTGUN_POSTPONE_MOD); ShotgunPattern resolves it after the
	// pellet loop. Lets the body stay solid through the rest of the blast so every
	// pellet's knockback accrues before it gibs.
	qboolean	gibScheduled;

	int			damage;
	int			splashDamage;	// quad will increase this without increasing radius
	int			splashRadius;
	int			methodOfDeath;
	int			splashMethodOfDeath;

	union {
		int count;
		int triggerHealth;   // shootable volume's rearm threshold
	};

	// Squad allegiance. Applies to ANY entity — clients and non-client behavior
	// monsters alike — which is the reason it lives here and not on gclient_t:
	// sess.sessionTeam is client-only and cannot express monster allegiance.
	//
	// ZERO IS THE "NO SQUAD" SENTINEL. Every entity is zero-initialised by
	// G_InitGentity, so nothing carries a squad until something assigns one, and
	// G_SameSquad's precedence rules make squad 0 fall through to the legacy
	// team test unchanged. Do NOT confuse this with ->team above, which is a
	// map-author mover-linkage string.
	//
	// Server-only: gentity_t lives entirely below the sharedEntity_t prefix that
	// the server reads, and the server strides the array by the runtime-supplied
	// sv.gentitySize, so appending here crosses no VM boundary.
	int			squad;

	// target_logic AND-gate: tracks which targeting entities (by s.number) have
	// fired, so the output fires only once all inputs are satisfied. Game-private,
	// no client/network visibility.
	int			logicEntities[MAX_LOGIC_ENTITIES];

	gentity_t	*chain;
	gentity_t	*enemy;
	gentity_t	*helixPairEntity;	// paired helix mortar rocket (for collision exclusion)
	gentity_t	*activator;
	gentity_t	*teamchain;		// next entity in team
	gentity_t	*teammaster;	// master of the team

	int			kamikazeTime;
	int			kamikazeShockTime;

	int			watertype;
	int			waterlevel;

	int			noise_index;

	// timing variables
	float		wait;
	union {
		float random;        // Q3 wait variance
		float q1Delay;       // Q1 target delay in seconds, independent of wait
	};

	gitem_t		*item;			// for bonus items

	// target_modify: the field name to edit ("health", "count", ...) and the new
	// value, both as map-author strings. Game-private (no client/network
	// visibility), parsed from the "key"/"value" spawn keys.
	char		*key;
	char		*value;

#if FEAT_RECAST_NAVMESH
	// Nav-state carrier for a non-client entity that follows a nav path (a
	// server-side pawn with no client slot). NULL until the entity acquires a
	// slot from the nav-state pool (Nav_AcquireState); returned on free. Bots
	// keep their own client-keyed nav states — this is the non-client path.
	// Game-private, server-side, never serialized.
	struct botNavState_s	*navState;

	// A nav-driven mover (non-client): rides a mover-trajectory between nav
	// waypoints and re-steers at each leg boundary. navFollower gates the
	// dedicated runner in G_RunFrame; navGoal is where it walks to; navLegEnd is
	// the level.time the current trajectory leg expires (steer again at/after
	// it). Movement only — no AI. Game-private, all server-side.
	qboolean	navFollower;
	vec3_t		navGoal;
	int			navLegEnd;
	// Per-follower move speed override in Q3 units/sec. 0 = use the default run
	// speed (NAV_FOLLOWER_SPEED) — every existing follower leaves it 0 and is
	// byte-identical; a scripted walktomarker sets a slower value for a
	// cutscene-approach gait. Trailing-appended, memset-zero-safe.
	float		navSpeed;
	// How this follower moves toward its goal (from the character manifest's
	// `movement`). NAVMOVE_GROUND (0, memset-zero-safe) = the unchanged ground path;
	// NAVMOVE_FLY/SWIM take the 3D-steer branch. Set once at spawn.
	navMovement_t	navMovement;
#endif

#if FEAT_MONSTER_AI
	// Gates the per-frame monster behavior tick in G_RunFrame — the decision
	// layer that sits above the nav movement layer (aiThink decides a goal;
	// navFollower walks there). Orthogonal to navFollower: a scripted-frozen
	// monster may think without following, a dumb mover may follow without
	// thinking. Default qfalse — no entity thinks until a later phase sets it.
	// Game-private, server-side, never serialized.
	qboolean	aiThink;

	// How this monster attacks (from the character manifest's `attack`). ATTACK_MELEE
	// (0, memset-zero-safe) = the unchanged forward-swing path; ATTACK_RANGED fires a
	// projectile aimed in 3D. Restored with ENT2 actor state.
	attackMode_t	attackMode;

	// Behavior-FSM state for a non-client monster (the decision layer's per-
	// monster store). NULL until the entity acquires a slot from the behavior
	// pool (Behavior_AcquireState); returned on release/free. Bots keep their
	// own bot_state_t — this is the non-client carrier. Game-private, server-
	// side, never serialized.
	struct behaviorState_s	*behaviorState;
#endif

#if FEAT_UNLAGGED
	// Projectile lag-compensation (U2): the server time this missile was actually
	// fired (the shooter's backdated attackTime — a copy of s.pos.trTime that
	// survives a bounce/teleport reset), and a flag set at spawn while the missile
	// still owes its high-ping "missed flight" replay. needsDelag is cleared once
	// G_MissileRunDelag has stepped the missile up to the present. Game-private —
	// neither field crosses the entityState/playerState network boundary.
	int			launchTime;
	qboolean	needsDelag;
#endif

#if FEAT_TELEPORTING_MISSILES
	int			missileTeleportCount;	// missile teleportation (2F)
#endif
};


typedef enum {
	CON_DISCONNECTED,
	CON_CONNECTING,
	CON_CONNECTED
} clientConnected_t;

typedef enum {
	SPECTATOR_NOT,
	SPECTATOR_FREE,
	SPECTATOR_FOLLOW,
	SPECTATOR_SCOREBOARD
} spectatorState_t;

typedef enum {
	TEAM_BEGIN,		// Beginning a team game, spawn at base
	TEAM_ACTIVE		// Now actively playing
} playerTeamStateState_t;

typedef struct {
	playerTeamStateState_t	state;

	int			location;

	int			captures;
	int			basedefense;
	int			carrierdefense;
	int			flagrecovery;
	int			fragcarrier;
	int			assists;

	float		lasthurtcarrier;
	float		lastreturnedflag;
	float		flagsince;
	float		lastfraggedcarrier;
} playerTeamState_t;

// client data that stays across multiple levels or tournament restarts
// this is achieved by writing all the data to cvar strings at game shutdown
// time and reading them back at connection time.  Anything added here
// MUST be dealt with in G_InitSessionData() / G_ReadSessionData() / G_WriteSessionData()
typedef struct {
	team_t		sessionTeam;
	int			spectatorNum;		// for determining next-in-line to play
	spectatorState_t	spectatorState;
	int			spectatorClient;	// for chasecam and follow mode
	int			wins, losses;		// tournament stats
	qboolean	teamLeader;			// true when this client is a team leader
	qboolean	isStatelessClient;	// external observer/commander — no game presence
} clientSession_t;

//
#define	MAX_VOTE_COUNT		3

// client data that stays across multiple respawns, but is cleared
// on each level change or team change at ClientBegin()
typedef struct {
	clientConnected_t	connected;
	usercmd_t	cmd;				// we would lose angles if not persistant
	qboolean	localClient;		// true if "ip" info key is "localhost"
	qboolean	initialSpawn;		// the first spawn should be at a cool location
	qboolean	predictItemPickup;	// based on cg_predictItems userinfo
	qboolean	pmoveFixed;			//
	char		netname[MAX_NETNAME];
	// Autopilot: when set, the bot brain drives this client's entity instead of
	// the human's own input. ZERO IS THE "OFF" SENTINEL — clientPersistant_t is
	// zeroed on connect and cleared at ClientBegin(), so every existing client is
	// inert until the autopilot command sets it. Deliberately NOT a cvar: this is
	// per-client state, and the console command is its interface.
	qboolean	autopilot;
	int			enterTime;			// level.time the client entered the game
	playerTeamState_t teamState;	// status in teamplay games
	int			voteCount;			// to prevent people from constantly calling votes
	// eser - callvote cooldown
	int			lastVoteTime;		// level.time of last vote call (cooldown)
	// eser - callvote cooldown
	int			teamVoteCount;		// to prevent people from constantly calling votes
#if FEAT_UNLAGGED
	int			delag;				// per-weapon delag bitmask from cg_delag userinfo
	int			debugDelag;			// debug mode flag
	int			cmdTimeNudge;		// client time nudge in ms
#define NUM_PING_SAMPLES 64
	int			realPing;
	int			pingsamples[NUM_PING_SAMPLES];
	int			samplehead;
#endif
} clientPersistant_t;


// Frame-local knockback impulse accumulator. Each hit's velocity impulse is
// summed into the bucket keyed by its (attacker, means-of-death) this frame,
// then flushed once to ps.velocity at frame end (P_KnockbackFlush). One bucket
// per momentum source so a multi-pellet shotgun blast accumulates as a single
// source (all pellets share attacker + MOD_SHOTGUN in the same frame), while a
// rocket or a second shooter lands in its own bucket. This is the substrate the
// per-source momentum cap (cap-of-sum) builds on; the accumulator alone is
// motion-identical to applying each impulse immediately.
#define MAX_KB_SOURCES 4

typedef struct {
	int     srcKey;     // attacker->s.number; -1 = empty slot
	int     mod;        // means-of-death, to split same-attacker different-weapon
	vec3_t  impulse;    // accumulated velocity impulse for this source this frame
	float   budget;     // per-source momentum budget: cap on the summed impulse
	                    // magnitude at flush; 0 = uncapped (single-hit weapons)
} knockbackSource_t;

// this structure is cleared on each ClientSpawn(),
// except for 'client->pers' and 'client->sess'
struct gclient_s {
	// ps MUST be the first element, because the server expects it
	playerState_t	ps;				// communicated by server to clients

	// the rest of the structure is private to game
	clientPersistant_t	pers;
	clientSession_t		sess;

	qboolean	readyToExit;		// wishes to leave the intermission

	qboolean	noclip;

	int			lastCmdTime;		// level.time of last usercmd_t, for EF_CONNECTION
									// we can't just use pers.lastCommand.time, because
									// of the g_sycronousclients case
	int			buttons;
	int			oldbuttons;
	int			latched_buttons;

	vec3_t		oldOrigin;

	// sum up damage over an entire frame, so
	// shotgun blasts give a single big kick
	int			damage_armor;		// damage absorbed by armor
	int			damage_blood;		// damage taken out of health
	int			damage_knockback;	// impact damage
	vec3_t		damage_from;		// origin for vector calculation
	qboolean	damage_fromWorld;	// if true, don't use the damage_from vector

	// per-(attacker,mod) frame-local velocity impulse buckets; flushed to
	// ps.velocity once at frame end (see knockbackSource_t above).
	knockbackSource_t	knockbackSources[MAX_KB_SOURCES];
	int					numKnockbackSources;

	int			accurateCount;		// for "impressive" reward sound

	int			accuracy_shots;		// total number of shots
	int			accuracy_hits;		// total number of hits

	// per-attack stats for competitive scoreboards (attackStat_t defined above struct)
	attackStat_t	attackStats[ATT_NUM_ATTACKS];

	//
	int			lastkilled_client;	// last client that this client killed
	int			lasthurt_client;	// last client that damaged this client
	int			lasthurt_mod;		// type of damage the client did

	// timers
	int			respawnTime;		// can respawn when time > this, force after g_forcerespwan
	int			inactivityTime;		// kick players when time > this
	qboolean	inactivityWarning;	// qtrue if the five seoond warning has been given
	int			rewardTime;			// clear the EF_AWARD_IMPRESSIVE, etc when time > this

	int			airOutTime;

	int			lastKillTime;		// for multiple kill rewards

	int			q1HostileUntil;		// transient wake cue, cleared by ClientSpawn
	qboolean	fireHeld;			// used for hook
	gentity_t	*hook;				// grapple hook if out

	int			switchTeamTime;		// time the player switched teams

	// timeResidual is used to handle events that happen every second
	// like health / armor countdowns and regeneration
	int			timeResidual;

#if FEAT_PW_PORTAL
	int			portalID;
#endif
	int			ammoTimes[WP_NUM_WEAPONS];
	int			deflectorTime;

	char		*areabits;

    qboolean	hookhasbeenfired;

    int         lasthurt_time;

    // unlagged: position history for lag compensation
    int             historyHead;
    clientHistory_t history[NUM_CLIENT_HISTORY];
    clientHistory_t savedHistory;

#if FEAT_UNLAGGED
    int             attackTime;         // server time of button press (pre-pmove_fixed)
    int             frameOffset;        // sub-frame timing offset
    int             lastUpdateFrame;    // for smooth client rendering
#endif

#if FEAT_SPAWN_PROTECTION
    qboolean        spawnprotected;     // spawn protection (2B)
#endif
// eser - kill streaks
    int             consecutiveKills;   // kill sprees (2D)
// eser - kill streaks
#if FEAT_READY_UP
    qboolean        ready;              // ready-up (4E)
#endif
#if FEAT_FREEZETAG
    int             frozenTime;         // level.time when frozen (7A)
    int             thawProgress;       // accumulated thaw time from proximity (7A)
#endif
#if FEAT_ELO_TRACKING
    int             elo;                // player skill rating (10J)
#endif
// eser - admin mode
    qboolean        isAdmin;            // admin status (10L)
// eser - admin mode
#if FEAT_RANKED_QUEUE
    qboolean        queued;             // matchmaking queue status (10M)
#endif
	// eser - camp-detection
    vec3_t          campOrigin;         // last recorded position for camping check (11C)
    int             campTime;           // level.time when camping started (11C)
	// eser - camp-detection

    // target_gravity / target_playerspeed persistent overrides. ps.gravity and
    // ps.speed are recomputed every frame in ClientEndFrame, so a one-shot write
    // would be lost; these survive on the (game-private) client and are re-applied
    // there as the final word. Sentinel 0 = no override (use the engine default).
    int             gravityOverride;    // 0 = none; otherwise the forced ps.gravity
    int             speedOverride;      // 0 = none; >0 = forced ps.speed; -1 = freeze
};


//
// this structure is cleared as each map is entered
//
#define	MAX_SPAWN_VARS			64
#define	MAX_SPAWN_VARS_CHARS	4096

// Mission objectives (in-memory, per-session). Each objective carries an l10n
// key (sound-name convention, resolved to localized text on the cgame side for
// the objectives HUD), a `required` flag (counts toward the completion gate), and
// a `completed` flag. State lives in level_locals (reset on map load) — NOT
// serialized / not savegame-persisted (that is the separate objectives-binding
// work).
#define	MAX_MISSION_OBJECTIVES	16
#define	OBJECTIVE_KEY_LEN		64

typedef struct {
	char		key[OBJECTIVE_KEY_LEN];		// l10n key
	qboolean	required;					// counts toward the completion gate
	qboolean	completed;
	qboolean	failed;						// a failed REQUIRED objective blocks the gate forever
} missionObjective_t;

typedef struct {
	struct gclient_s	*clients;		// [maxclients]

	struct gentity_s	*gentities;
	int			gentitySize;
	int			num_entities;		// MAX_CLIENTS <= num_entities <= ENTITYNUM_MAX_NORMAL

	int			warmupTime;			// restart match at this time

	fileHandle_t	logFile;

	// store latched cvars here that we want to get at often
	int			maxclients;

	int			framenum;
	int			time;					// in msec
	int			previousTime;			// so movers can back up when blocked

	int			startTime;				// level.time the map was started

	int			teamScores[TEAM_NUM_TEAMS];
	int			lastTeamLocationTime;		// last time of client team location update

	qboolean	newSession;				// don't use any old session data, because
										// we changed gametype

	qboolean	restarted;				// waiting for a map_restart to fire

	int			numConnectedClients;
	int			numNonSpectatorClients;	// includes connecting clients
	int			numPlayingClients;		// connected, non-spectators
	int			sortedClients[MAX_CLIENTS];		// sorted by score
	int			follow1, follow2;		// clientNums for auto-follow spectators

	int			snd_fry;				// sound index for standing in lava

	int         lastMinPlayersCheck;
	int         botFrameTime;
	int         botThinkInterval;
	int			minPlayersModificationCount;	// for detecting if g_minPlayers is changed

	// voting state
	char		voteString[MAX_STRING_CHARS];
	char		voteDisplayString[MAX_STRING_CHARS];
	int			voteTime;				// level.time vote was called
	int			voteExecuteTime;		// time the vote is executed
	int			voteYes;
	int			voteNo;
	int			numVotingClients;		// set by CalculateRanks

	// team voting state
	char		teamVoteString[2][MAX_STRING_CHARS];
	int			teamVoteTime[2];		// level.time vote was called
	int			teamVoteYes[2];
	int			teamVoteNo[2];
	int			numteamVotingClients[2];// set by CalculateRanks

	// spawn variables
	qboolean	spawning;				// the G_Spawn*() functions are valid
	int			numSpawnVars;
	char		*spawnVars[MAX_SPAWN_VARS][2];	// key / value pairs
	int			numSpawnVarChars;
	char		spawnVarChars[MAX_SPAWN_VARS_CHARS];

	// intermission state
	int			intermissionQueued;		// intermission was qualified, but
										// wait INTERMISSION_DELAY_TIME before
										// actually going there so the last
										// frag can be watched.  Disable future
										// kills during this delay
	qboolean	q1Finale;               // END holds the camera until the player leaves.
	int			intermissiontime;		// time the intermission was started
	char		*changemap;
	qboolean	readyToExit;			// at least one client wants to exit
	int			exitTime;
	vec3_t		intermission_origin;	// also used for spectator spawns
	vec3_t		intermission_angle;

#if FEAT_READY_UP
	int			readyMask;				// bitmask of ready players (4E)
#endif
#if FEAT_MAP_ROTATION
	int			rotationIndex;			// current position in map rotation (6D)
#endif
	int			overtimeCount;			// number of overtime extensions applied (10D)
	qboolean	needToCheckExitRules;	// event path armed the match-end check; runs at the frame boundary
#if FEAT_TOURNAMENT_PAUSE
	qboolean	paused;					// game is paused (10C)
	int			pauseTime;				// level.time when paused (10C)
#endif
#if FEAT_ELIMINATION
	int			roundState;				// ROUND_WARMUP / ROUND_LIVE / ROUND_END (10B)
	int			roundStartTime;			// level.time when current round state began (10B)
	int			roundNumber;			// current round number (10B)
	int			roundWins[TEAM_NUM_TEAMS]; // round wins per team (10B)
#endif
#if FEAT_TEAM_AUTOBALANCE
	int			lastBalanceCheck;		// level.time of last team balance check (10A)
#endif

	qboolean	locationLinked;			// target_locations get linked
	gentity_t	*locationHead;			// head of the location list
	int			bodyQueIndex;			// dead bodies
	gentity_t	*bodyQue[BODY_QUEUE_SIZE];
#if FEAT_TA_UI
	int			portalSequence;
#endif

    int			mapWeapons;
    int         initialScorelimit;

#if FEAT_UNLAGGED
    int         frameStartTime;     // actual time this server frame started
#endif

#if FEAT_SCREENSHOT_TOOLS
	int			stopTime;			// level.time when freeze was triggered, 0 if not frozen
	int			timeFreezeMode;		// 0-9, selects timescale (weapon slot from spectator)
#endif

#if FEAT_GAME_MEETING
	qboolean	meeting;			// qtrue during pre-match lobby (before everyone is ready)
#endif

	// Q1 map state
	int			q1_worldtype;		// 0=medieval, 1=metal, 2=base, 3=hub
	int			q1_total_secrets;	// count of q1_trigger_secret entities in map
	int			q1_found_secrets;	// secrets found this level
	int			q1_nextSwitchableStyle;	// auto-assign counter for switchable lightstyle slots (starts at 32)

	// Behavior-monster census (all monster creation flows through
	// G_SpawnBehaviorMonster; every kill through Behavior_MonsterDie).
	int			numMonstersSpawned;	// behaving monsters spawned this level
	int			numMonstersKilled;	// behaving monsters killed this level

	// Mission objectives (in-memory, per-session; reset with level on map load).
	missionObjective_t	objectives[MAX_MISSION_OBJECTIVES];
	int			numObjectives;
	qboolean	objectivesComplete;	// in-session gate: all required objectives done (latched once)

	// Random streams of this level (wired_rng.h): world simulation (entities,
	// items, weapons, combat) and text/voice selection.  A bot brain draws from
	// its own stream (bot_state_t.rng).  Zeroed with the level.
	wired_rng_t	rngWorld;
	wired_rng_t	rngText;

#if FEAT_RECAST_NAVMESH
	// Async navmesh bake: on a cold cache the mesh lands a few seconds into the
	// level. Door blocked-flags applied at spawn (while the mesh was baking) were
	// no-ops, so we re-apply them once the mesh becomes ready. This latches the
	// previous frame's readiness to fire the reconcile exactly on the transition.
	qboolean	navWasReady;

	// 1FCTF centre-of-map fallback flag: latched once the question is settled,
	// either because a flag now exists (authored or spawned) or because there is
	// no navmesh to derive a centre from. Keeps G_CheckFallbackNeutralFlag's
	// per-frame retry from re-running after it has done its job.
	qboolean	fallbackNeutralFlagDone;

	// A bot carried over a map change reconnects before the new level's navmesh
	// is ready: its brain is attached once the mesh lands (G_BotAttachPending).
	qboolean	botAttachPending[MAX_CLIENTS];
	qboolean	navSawBaking;		// the mesh was seen baking this level
#endif
} level_locals_t;


//
// g_spawn.c
//
qboolean	G_SpawnString( const char *key, const char *defaultString, char **out );
// spawn string returns a temporary reference, you must CopyString() if you want to keep it
qboolean	G_SpawnFloat( const char *key, const char *defaultString, float *out );
qboolean	G_SpawnInt( const char *key, const char *defaultString, int *out );
qboolean	G_SpawnVector( const char *key, const char *defaultString, float *out );
void		G_SpawnEntitiesFromString( void );
char *G_NewString( const char *string );

//
// g_cmds.c
//
void Cmd_Score_f (gentity_t *ent);
void StopFollowing( gentity_t *ent );
void BroadcastTeamChange( gclient_t *client, int oldTeam );
void SetTeam( gentity_t *ent, const char *s );
void Cmd_FollowCycle_f( gentity_t *ent, int dir );
#if FEAT_SCREENSHOT_TOOLS
void Cmd_Stop_f( gentity_t *ent );
#endif

//
// g_items.c
int G_ItemRespawnSeconds( const gitem_t *item );
//
void G_CheckTeamItems( void );
void G_RunItem( gentity_t *ent );
void RespawnItem( gentity_t *ent );

void UseHoldableItem( gentity_t *ent );
void PrecacheItem (gitem_t *it);
gentity_t *Drop_Item( gentity_t *ent, gitem_t *item, float angle );
gentity_t *LaunchItem( gitem_t *item, vec3_t origin, vec3_t velocity );
void SetRespawn (gentity_t *ent, float delay);
void G_SpawnItem (gentity_t *ent, gitem_t *item);
void FinishSpawningItem( gentity_t *ent );
void Think_Weapon (gentity_t *ent);
int ArmorIndex (gentity_t *ent);
void	Add_Ammo (gentity_t *ent, int weapon, int count);
void Touch_Item (gentity_t *ent, gentity_t *other, trace_t *trace);

void ClearRegisteredItems( void );
void RegisterItem( gitem_t *item );
void SaveRegisteredItems( void );

//
// wired/bots/g_bot_scripts.c — event-driven item-goal DB maintenance.
// Game-internal (both caller and callee are in the game module); no ABI surface.
// The bot item-goal node SET is maintained at these two lifecycle events; item
// availability stays query-time inside the selection path.
//
void WiredIntel_ResetLevel( void );
void WiredIntel_ClearMapGoalDb( void );          // level init: start empty
void WiredIntel_MapGoalOnSpawn( gentity_t *gent ); // item entered world as candidate
void WiredIntel_MapGoalOnFree( gentity_t *gent );  // item entity freed (despawn)
// Item availability shared by every bot consumer (selection, reached-goal, item timing).
struct bot_goal_s;
int WiredIntel_GetLevelItemGoal( int after, const char *name, struct bot_goal_s *out );
void WiredIntel_GoalName( int number, char *name, int size );
qboolean WiredIntel_ItemPresent( const gentity_t *gent );           // linked AND takeable (CONTENTS_TRIGGER)
int      WiredIntel_ItemRespawnMs( const gentity_t *gent );         // ms to RespawnItem; -1 = no timer
int      WiredIntel_ItemRespawnWindowMs( const gitem_t *item, const char *itemType );
qboolean WiredIntel_ItemGoalGone( const struct bot_goal_s *goal );  // real item, absent, selection would score 0

//
// g_utils.c
//
int G_ModelIndex( char *name );
int		G_SoundIndex( char *name );
qboolean	G_FileExists( const char *path );
void	G_TeamCommand( team_t team, const char *cmd );
void	G_KillBox (gentity_t *ent);
gentity_t *G_Find (gentity_t *from, int fieldofs, const char *match);
qboolean	G_ClassnameIs( const gentity_t *ent, const char *bareName );
/* Quake 1 skill (0 easy, 1 normal, 2 hard, 3 nightmare) from the one skill cvar
 * g_skill (1-5): 1-2 easy, 3 normal (the default), 4 hard, 5 nightmare. */
int		G_Q1Skill( void );
void	G_SetQ1Skill( int q1Skill );
gentity_t *G_PickTarget (char *targetname);
void	G_UseTargets (gentity_t *ent, gentity_t *activator);
void	wired_queue_targets( gentity_t *source, gentity_t *activator, float seconds );
void	wired_multi_fire( gentity_t *ent, gentity_t *activator, qboolean jitter );
void	G_SetMovedir ( vec3_t angles, vec3_t movedir);

void	G_InitGentity( gentity_t *e );
gentity_t	*G_Spawn (void);
gentity_t *G_TempEntity( vec3_t origin, int event );
void	G_Sound( gentity_t *ent, int channel, int soundIndex );
void	G_FreeEntity( gentity_t *e );
qboolean	G_EntitiesFree( void );

void	G_TouchTriggers (gentity_t *ent);

float	*tv (float x, float y, float z);
char	*vtos( const vec3_t v );

float vectoyaw( const vec3_t vec );

void G_AddPredictableEvent( gentity_t *ent, int event, int eventParm );
void G_AddEvent( gentity_t *ent, int event, int eventParm );
void G_SetOrigin( gentity_t *ent, vec3_t origin );
void AddRemap(const char *oldShader, const char *newShader, float timeOffset);
const char *BuildShaderStateConfig( void );

//
// g_combat.c
//
qboolean CanDamage (gentity_t *targ, vec3_t origin);
void G_Damage (gentity_t *targ, gentity_t *inflictor, gentity_t *attacker, vec3_t dir, vec3_t point, int damage, int dflags, int mod);
void GibEntity( gentity_t *self, int killer );

// The shotgun fires a whole pattern of pellets in one frame, each a separate
// G_Damage call. Some death-side-effects must be deferred until AFTER every
// pellet of the blast has landed, otherwise the killing pellet's effects make
// the remaining pellets behave wrong:
//   * shrinking the corpse box on death (SetDeadHeight) would let later pellets
//     fly over the now-shorter body;
//   * marking the body FL_NO_KNOCKBACK on death would deny the remaining pellets
//     their share of knockback, so the corpse/gibs get pushed less than the full
//     blast should push them;
//   * gibbing the body immediately turns it non-solid (GibEntity clears
//     r.contents), so later pellets pass through it and their knockback is lost.
// We postpone all three for the shotgun mods and resolve them once in
// ShotgunPattern / ShotgunPatternSpread after the pellet loop. The deferral is
// keyed on the SHOTGUN mod (the only multi-G_Damage-per-frame weapon), while the
// deferred gib itself is keyed on whether the death actually gibbed (the
// gibScheduled flag set inside player_die / body_die's gib gate), NOT on the mod
// — so it works for any case where a shotgun blast happens to gib (overkill, etc.).
#define WIRED_SHOTGUN_POSTPONE_MOD( mod )  ( (mod) == MOD_SHOTGUN || (mod) == MOD_SHOTGUN_DOUBLE_BLAST )
#define SetDeadHeight( ent )      do { (ent)->r.maxs[2] = DEAD_MAXS_Z; } while (0)
#define SetFlNoKnockback( ent )   do { (ent)->flags |= FL_NO_KNOCKBACK; } while (0)

qboolean G_RadiusDamage (vec3_t origin, gentity_t *attacker, float damage, float radius, gentity_t *ignore, int mod, qboolean underWater);
int G_DeflectorEffect( gentity_t *targ, vec3_t dir, vec3_t point, vec3_t impactpoint, vec3_t bouncedir );
void body_die( gentity_t *self, gentity_t *inflictor, gentity_t *attacker, int damage, int meansOfDeath );
int G_AttackFromMOD( int mod );
void TossClientItems( gentity_t *self );
void TossClientCubes( gentity_t *self );
#if FEAT_DAMAGE_PLUMS
void DamagePlum( gentity_t *attacker, gentity_t *target, int damage );
#endif

// PM: Radius Damage Fix
qboolean	PM_RadiusDamage(vec3_t origin, gentity_t *attacker, float damage, float radius, gentity_t *ignore, int mod, vec3_t viewpoint);


// damage flags
#define DAMAGE_RADIUS				0x00000001	// damage was indirect
#define DAMAGE_NO_ARMOR				0x00000002	// armour does not protect from this damage
#define DAMAGE_NO_KNOCKBACK			0x00000004	// do not affect velocity, just view angles
#define DAMAGE_NO_PROTECTION		0x00000008  // armor, shields, deflector, and godmode have no effect
#define DAMAGE_NO_TEAM_PROTECTION	0x00000010  // bypass team friendly-fire protection (especially for kamikaze)
#define DAMAGE_MOMENTUM_EVENT		0x00000020  // multi-pellet shot: cap the per-source summed impulse to a momentum budget

//
// g_missile.c
//
void G_RunMissile( gentity_t *ent );
void wired_q1_rocket_touch( gentity_t *bolt, gentity_t *hit, vec3_t point );
void wired_q1_home( gentity_t *bolt );
#if FEAT_UNLAGGED
void G_SetMissileLaunchTime( gentity_t *self, gentity_t *bolt );
void G_MissileRunDelag( gentity_t *ent, int stepmsec );
#endif
#if FEAT_TELEPORTING_MISSILES
void G_TeleportMissile( gentity_t *ent, trace_t *trace, gentity_t *portal );
#endif

gentity_t *fire_plasma(gentity_t *self, vec3_t start, vec3_t forward, vec3_t right, vec3_t up);
gentity_t *fire_grenade (gentity_t *self, vec3_t start, vec3_t aimdir, int time, qboolean bounce);
gentity_t *fire_rocket (gentity_t *self, vec3_t start, vec3_t dir);
gentity_t *fire_grapple (gentity_t *self, vec3_t start, vec3_t dir);
gentity_t *fire_q1_spike   (gentity_t *self, vec3_t start, vec3_t dir, int damage, int speed);
gentity_t *wired_launch_q1_missile( gentity_t *self, vec3_t start, vec3_t dir, int speed );
gentity_t *wired_launch_q1_laser( gentity_t *self, vec3_t start, vec3_t dir, int speed, int damage, int lifetime );
gentity_t *fire_q1_laser   (gentity_t *self, vec3_t start, vec3_t dir);
gentity_t *fire_q1_lavaball(gentity_t *self, vec3_t start, vec3_t dir, float speed);


//
// g_mover.c
//
void G_RunMover( gentity_t *ent );
void wired_spawn_plat_trigger( gentity_t *ent, qboolean low );
void Q3_Touch_DoorTrigger( gentity_t *ent, gentity_t *other, trace_t *trace );

//
// g_trigger.c
//
void Q3_trigger_teleporter_touch (gentity_t *self, gentity_t *other, trace_t *trace );
void Q3_hurt_touch( gentity_t *self, gentity_t *other, trace_t *trace );
void G_SetTeleporterDestinations(void);
void Q3_FireFragDeathTriggers( gentity_t *died, gentity_t *attacker );


//
// g_misc.c
//
void TeleportPlayer( gentity_t *player, vec3_t origin, vec3_t angles, int exitSpeed );
#if FEAT_PW_PORTAL
void Q3_DropPortalSource( gentity_t *ent );
void Q3_DropPortalDestination( gentity_t *ent );
#endif


//
// g_weapon.c
//
void G_BounceProjectile( vec3_t start, vec3_t impact, vec3_t dir, vec3_t endout );
qboolean LogAccuracyHit( gentity_t *target, gentity_t *attacker );
qboolean G_ResolveWeaponAimAngles( const gentity_t *ent, vec3_t aimAngles );
void G_WeaponAimVectors( const gentity_t *ent, vec3_t aimForward, vec3_t aimRight, vec3_t aimUp );
void G_ClampWeaponMuzzle( const gentity_t *ent, const vec3_t origin, vec3_t muzzlePoint );
void CalcMuzzlePoint ( gentity_t *ent, vec3_t forward, vec3_t right, vec3_t up, vec3_t muzzlePoint );
void SnapVectorTowards( vec3_t v, vec3_t to );
qboolean CheckGauntletAttack( gentity_t *ent );
void Offhand_Grapple_Free (gentity_t *ent);
void Weapon_HookThink (gentity_t *ent);


//
// g_client.c
//
int TeamCount( int ignoreClientNum, team_t team );
int TeamLeader( int team );
team_t PickTeam( int ignoreClientNum );
void SetClientViewAngle( gentity_t *ent, vec3_t angle );
gentity_t *SelectSpawnPoint (vec3_t avoidPoint, vec3_t origin, vec3_t angles, qboolean isbot);
void CopyToBodyQue( gentity_t *ent );
void ClientRespawn(gentity_t *ent);
void BeginIntermission (void);
void InitBodyQue (void);
void ClientSpawn( gentity_t *ent );
void player_die (gentity_t *self, gentity_t *inflictor, gentity_t *attacker, int damage, int mod);
void AddScore( gentity_t *ent, vec3_t origin, int score );
void CalculateRanks( void );
qboolean SpotWouldTelefrag( gentity_t *spot );

//
// g_lightstyle.c
//
qboolean G_ValidateLightstylePattern( const char *pattern );
qboolean G_SetLightstyle( int style, const char *pattern );

//
// g_svcmds.c
//
qboolean	ConsoleCommand( void );
#if FEAT_MONSTER_AI
int			G_KillMonsters( void );	// g_cmds.c: kill every behavior monster (cheat commands)
#endif
void G_ProcessIPBans(void);
qboolean G_FilterPacket (const char *from);

//
// g_objectives.c
//
qboolean	G_Objectives_Command( void );
int         wired_resume_campaign( int clientNum );
qboolean	G_Save_Command( const char *cmd );   // savegame/loadgame (cheat-gated, Phase-4)
int			G_Objectives_Add( const char *key, qboolean required );	// returns index or -1
qboolean	G_Objectives_Complete( int index );						// qtrue if it changed state
qboolean	G_Objectives_Fail( int index );							// qtrue if it changed state
void		G_Objectives_Clear( void );

//
// g_weapon.c
//
int G_DamageFalloff( int damage, vec3_t start, vec3_t end, float maxDamageDistance );
void SnapVectorTowards( vec3_t v, vec3_t to );
void FireWeapon( gentity_t *ent, int attackIndex );
void G_StartKamikaze( gentity_t *ent );
void G_HoldableUpdateSelectedAfterChange( gentity_t *ent );
void G_HoldableAdvanceSelected( gentity_t *ent, int dir );

// weapons/
void Attack_Gauntlet_Primary( gentity_t *ent );
void Attack_Gauntlet_Lunge( gentity_t *ent );
qboolean CheckGauntletAttack( gentity_t *ent );
void Attack_Machinegun_Primary( gentity_t *ent );
void Attack_Machinegun_Burst( gentity_t *ent );
// One damage decision per reviving victim per blast (up to 64 Q1 pellets).
typedef struct {
	int count;
	struct { gentity_t *target; int damage; } hit[64];
} wired_pellet_hits_t;
qboolean wired_collect_pellet( wired_pellet_hits_t *hits, gentity_t *target, int damage );
void wired_apply_pellets( const wired_pellet_hits_t *hits, gentity_t *attacker, int mod );
void G_ResolveShotgunDeferredDeaths( gentity_t *attacker );
void Attack_Shotgun_Primary( gentity_t *ent );
void Attack_Shotgun_DoubleBlast( gentity_t *ent );
void Attack_GrenadeLauncher_Primary( gentity_t *ent );
void Attack_RocketLauncher_Primary( gentity_t *ent );
void Attack_RocketLauncher_Mortar( gentity_t *ent );
void Weapon_PlasmaRifle_Primary( gentity_t *ent );
void Attack_Railgun_Primary( gentity_t *ent );
void Attack_LightningGun_Primary( gentity_t *ent );
void Attack_LightningGun_ChainArc( gentity_t *ent );
void Offhand_Grapple_Fire( gentity_t *ent );
void Offhand_Grapple_Free( gentity_t *ent );
void Offhand_Grapple_Think( gentity_t *ent );
void Offhand_Grapple_Hook_Think( gentity_t *ent );

//
// g_cmds.c
//
void DeathmatchScoreboardMessage( gentity_t *ent );

//
// g_main.c
//
void MoveClientToIntermission( gentity_t *ent );
void FindIntermissionPoint( void );
void SetLeader(int team, int client);
void CheckTeamLeader( int team );
void G_RunThink (gentity_t *ent);
void AddTournamentQueue(gclient_t *client);
void QDECL G_LogPrintf( const char *fmt, ... ) FORMAT_PRINTF(1, 2);
qboolean G_ServerIsConsoleOnly( void );
void SendScoreboardMessageToAllClients( void );

//
// g_client.c
//
char *ClientConnect( int clientNum, qboolean firstTime, qboolean isBot );
void ClientUserinfoChanged( int clientNum );
void ClientDisconnect( int clientNum );
void ClientBegin( int clientNum );
void ClientCommand( int clientNum );

//
// g_active.c
//
void ClientThink( int clientNum );
void ClientEndFrame( gentity_t *ent );
void G_RunClient( gentity_t *ent );

//
// g_team.c
//
qboolean OnSameTeam( gentity_t *ent1, gentity_t *ent2 );
// Allegiance for ANY entity pair (clients and non-client monsters). Delegates to
// OnSameTeam when neither side carries a squad. See g_team.c for precedence.
qboolean G_SameSquad( gentity_t *ent1, gentity_t *ent2 );
void wired_team_ping( gentity_t *sender, int target, const vec3_t position );
#if FEAT_MONSTER_AI
void wired_ping_monsters( gentity_t *sender, int target, const vec3_t position );
#endif
void Team_CheckDroppedItem( gentity_t *dropped );
qboolean CheckObeliskAttack( gentity_t *obelisk, gentity_t *attacker );

//
// g_mem.c
//
void *G_Alloc( int size );
void G_InitMemory( void );
void Svcmd_GameMem_f( void );

//
// g_session.c
//
void G_ReadSessionData( gclient_t *client );
void G_InitSessionData( gclient_t *client, char *userinfo );

void G_InitWorldSession( void );
void G_WriteSessionData( void );

//
// g_arenas.c
//
void UpdateTournamentInfo( void );

//
// g_bot.c
//
void G_InitBots( qboolean restart );
void G_CheckBotSpawn( void );
void G_RemoveQueuedBotBegin( int clientNum );
#if FEAT_RECAST_NAVMESH
void G_BotAttachPending( void );
#endif
qboolean G_BotConnect( int clientNum, qboolean restart );
// Hand a client's entity to the bot brain (enable) or return it to the human
// (disable). Returns qtrue if the state changed. See g_bot.c for why disable
// must re-anchor delta_angles.
qboolean G_SetAutopilot( gentity_t *ent, qboolean enable );
void Svcmd_AddBot_f( void );
void Svcmd_BotList_f( void );
void BotInterbreedEndMatch( void );

// ai_main.c
#define MAX_FILEPATH			144

//bot settings
typedef struct bot_settings_s
{
	char characterfile[MAX_FILEPATH];
	float skill;
} bot_settings_t;

int BotAISetup( int restart );
int BotAIShutdown( int restart );
int BotAILoadMap( int restart );
int BotAISetupClient(int client, struct bot_settings_s *settings, qboolean restart);
int BotAIShutdownClient( int client, qboolean restart );
int BotAIStartFrame( int time );
void BotTestAAS(vec3_t origin);

#include "g_team.h" // teamplay specific stuff


extern	level_locals_t	level;
extern	gentity_t		g_entities[MAX_GENTITIES];

// The streams every game-module draw names (wired_rng.h).
#define G_RNG_WORLD		( &level.rngWorld )
#define G_RNG_TEXT		( &level.rngText )
#define G_RNG_BOT( bs )	( &( bs )->rng )

#define	FOFS(x) ((size_t)&(((gentity_t *)0)->x))

extern	qboolean	g_gametypeIsTeamGame;

extern	vmCvar_t	g_gametype;
extern	vmCvar_t	g_gameflags;
extern	vmCvar_t	g_q1ServerFlags;
#define WIRED_Q1_SIGILS 15
extern	vmCvar_t	g_cheats;
extern	vmCvar_t	g_maxclients;			// allow this many total, including spectators
extern	vmCvar_t	g_maxGameClients;		// allow this many active
extern	vmCvar_t	g_restarted;

extern	vmCvar_t	g_scorelimit;
extern	vmCvar_t	g_timelimit;
extern	vmCvar_t	g_overtime;
extern	vmCvar_t	g_password;
extern	vmCvar_t	g_needpass;
extern	vmCvar_t	g_envGravity;
extern	vmCvar_t	g_forceRespawn;
extern	vmCvar_t	g_inactivity;
extern	vmCvar_t	g_debugMove;
extern	vmCvar_t	g_debugAlloc;
extern	vmCvar_t	g_debugDamage;
extern	vmCvar_t	g_synchronousClients;
extern	vmCvar_t	g_motd;
extern	vmCvar_t	g_blood;
extern	vmCvar_t	g_allowVote;
extern	vmCvar_t	g_autoJoin;
extern	vmCvar_t	g_teamForceBalance;
extern	vmCvar_t	g_banIPs;
extern	vmCvar_t	g_filterBan;
extern	vmCvar_t	g_obeliskRespawnDelay;
extern	vmCvar_t	g_smoothClients;
extern	vmCvar_t	pmove_fixed;
extern	vmCvar_t	pmove_msec;
extern	vmCvar_t	pm_step_debug;
extern	vmCvar_t	g_rankings;
extern	vmCvar_t	g_envGroundDusty;
extern	vmCvar_t	g_envTemperature;
extern	vmCvar_t	g_envSunElevation;
extern	vmCvar_t	g_envSunAzimuth;
extern	vmCvar_t	g_localTeamPref;
extern  vmCvar_t	g_instagib;
extern  vmCvar_t	g_excessive;
extern	vmCvar_t	g_friendlyFire;
extern  vmCvar_t	g_spawnWeapons;
extern  vmCvar_t	g_grapple;
extern	vmCvar_t	g_noFootsteps;
extern	vmCvar_t	g_kothGhosts;

#if FEAT_UNLAGGED
extern  vmCvar_t	g_unlagged;
extern  vmCvar_t	g_unlaggedMissiles;			// master switch for per-missile flight replay
extern  vmCvar_t	g_unlaggedMissileNudge;		// ms shaved off attackTime when backdating launch
extern  vmCvar_t	g_unlaggedMissileMaxLatency;	// ms cap on how far back a missile may be replayed
#endif
#if FEAT_SPAWN_PROTECTION
extern  vmCvar_t	g_spawnProtect;
#endif
#if FEAT_READY_UP
extern  vmCvar_t	g_startWhenReady;
qboolean G_AllPlayersReady( void );
void	G_SendReadymask( int clientNum );
#endif
#if FEAT_FREEZETAG
extern  vmCvar_t	g_freeze;
extern  vmCvar_t	g_thawTime;
extern  vmCvar_t	g_thawRadius;
#endif
#if FEAT_JSON_STATS
extern  vmCvar_t	g_exportStats;
void	G_WriteStatsJSON( void );
#endif
#if FEAT_MAP_ROTATION
extern  vmCvar_t	g_maprotation;
extern  vmCvar_t	g_maprotationMode;
const char *G_PeekRotationMap( void );
void G_AdvanceRotation( void );
#endif
// eser - team shuffle command
void	G_ShuffleTeams( void );
// eser - team shuffle command
#if FEAT_FAST_WEAPON_SWITCH
extern  vmCvar_t	g_fastWeaponSwitch;
#endif
#if FEAT_AUTO_DEMO
extern  vmCvar_t	g_autoDemo;
#endif
#if FEAT_TOURNAMENT_PAUSE
extern  vmCvar_t	g_allowTimeout;
#endif
#if FEAT_PROJECTILE_BOUNCE
extern  vmCvar_t	g_projectileBounce;
#endif
#if FEAT_TEAM_AUTOBALANCE
extern  vmCvar_t	g_teamBalance;
extern  vmCvar_t	g_teamBalanceDelay;
void	G_CheckTeamBalance( void );
#endif
#if FEAT_ELIMINATION
extern  vmCvar_t	g_elimination;
extern  vmCvar_t	g_eliminationRoundTime;
void	G_CheckElimination( void );
void	G_ResetRound( void );
#endif
#if FEAT_ELO_TRACKING
void	G_CalculateEloChanges( void );
#endif
// auto bot management
extern  vmCvar_t	g_minPlayers;
extern  vmCvar_t	g_autoBots;
void	G_RemoveLowestScoringBot( void );
void	G_CheckAutoBots( void );

// eser - admin mode
extern  vmCvar_t	g_adminPassword;
void	Cmd_Admin_f( gentity_t *ent );
// eser - admin mode
#if FEAT_RANKED_QUEUE
#if !FEAT_ELO_TRACKING
#error "FEAT_RANKED_QUEUE requires FEAT_ELO_TRACKING"
#endif
extern  vmCvar_t	g_ranked;
extern  vmCvar_t	g_rankedMinPlayers;
void	Cmd_Queue_f( gentity_t *ent );
void	G_CheckRankedQueue( void );
#endif
// eser - camp-detection
extern  vmCvar_t	g_campDetectionTime;
extern  vmCvar_t	g_campDetectionRadius;
// eser - camp-detection
#if FEAT_DROP_ITEMS
extern  vmCvar_t	g_dropEnable;
void	Cmd_Drop_f( gentity_t *ent );
#endif


void	trap_Print( const char *text );
#if defined(WASM_MODULE)
int		trap_VM_ABI_Query( void );   // typed-IPC ABI handshake (docs/vm-typed-ipc-design.md)
#endif
void	trap_Error( const char *text ) NORETURN;
void	trap_Log( log_severity_t severity, const char *channel, const char *text );
void	NORETURN trap_Terminate( terminationReason_t reason, const char *text );
int		trap_Milliseconds( void );
int	trap_RealTime( qtime_t *qtime );
int		trap_Argc( void );
void	trap_Argv( int n, char *buffer, int bufferLength );
void	trap_Args( char *buffer, int bufferLength );
int		trap_FS_FOpenFile( const char *qpath, fileHandle_t *f, fsMode_t mode );
void	trap_FS_Read( void *buffer, int len, fileHandle_t f );
void	trap_FS_Write( const void *buffer, int len, fileHandle_t f );
void	trap_FS_FCloseFile( fileHandle_t f );
int		trap_FS_GetFileList( const char *path, const char *extension, char *listbuf, int bufsize );
int		trap_FS_Seek( fileHandle_t f, long offset, int origin ); // fsOrigin_t
void	trap_FS_Rename( const char *from, const char *to );
void	trap_SendConsoleCommand( int exec_when, const char *text );
void	trap_Cvar_Register( vmCvar_t *cvar, const char *var_name, const char *value, int flags );
void	trap_Cvar_Update( vmCvar_t *cvar );
void	trap_Cvar_Set( const char *var_name, const char *value );
int		trap_Cvar_VariableIntegerValue( const char *var_name );
float	trap_Cvar_VariableValue( const char *var_name );
void	trap_Cvar_VariableStringBuffer( const char *var_name, char *buffer, int bufsize );
void	trap_LocateGameData( gentity_t *gEnts, int numGEntities, int sizeofGEntity_t, playerState_t *gameClients, int sizeofGameClient );
void	trap_DropClient( int clientNum, const char *reason );
void	trap_SendServerCommand( int clientNum, const char *text );
void	trap_SetConfigstring( int num, const char *string );
void	trap_GetConfigstring( int num, char *buffer, int bufferSize );
void	trap_GetUserinfo( int num, char *buffer, int bufferSize );
void	trap_SetUserinfo( int num, const char *buffer );
void	trap_GetServerinfo( char *buffer, int bufferSize );
void	trap_SetBrushModel( gentity_t *ent, const char *name );
void	trap_Trace( trace_t *results, const vec3_t start, const vec3_t mins, const vec3_t maxs, const vec3_t end, int passEntityNum, int contentmask );
int		trap_PointContents( const vec3_t point, int passEntityNum );
qboolean trap_InPVS( const vec3_t p1, const vec3_t p2 );
qboolean trap_InPVSIgnorePortals( const vec3_t p1, const vec3_t p2 );
void	trap_AdjustAreaPortalState( gentity_t *ent, qboolean open );
qboolean trap_AreasConnected( int area1, int area2 );
void	trap_LinkEntity( gentity_t *ent );
void	trap_UnlinkEntity( gentity_t *ent );
int		trap_EntitiesInBox( const vec3_t mins, const vec3_t maxs, int *entityList, int maxcount );
qboolean trap_EntityContact( const vec3_t mins, const vec3_t maxs, const gentity_t *ent );
int		trap_BotAllocateClient( void );
void	trap_BotFreeClient( int clientNum );
void	trap_GetUsercmd( int clientNum, usercmd_t *cmd );
qboolean	trap_GetEntityToken( char *buffer, int bufferSize );

int		trap_DebugPolygonCreate(int color, int numPoints, vec3_t *points);
void	trap_DebugPolygonDelete(int id);

int		trap_BotLibSetup( void );
int		trap_BotLibShutdown( void );
int		trap_BotLibVarSet(char *var_name, char *value);
int		trap_BotLibVarGet(char *var_name, char *value, int size);
int		trap_BotLibDefine(char *string);
int		trap_BotLibStartFrame(float time);
int		trap_BotLibLoadMap(const char *mapname);
int		trap_BotLibUpdateEntity(int ent, void /* struct bot_updateentity_s */ *bue);
int		trap_BotLibTest(int parm0, char *parm1, vec3_t parm2, vec3_t parm3);

int		trap_BotGetSnapshotEntity( int clientNum, int sequence );
int		trap_BotGetServerCommand(int clientNum, char *message, int size);
void	trap_BotUserCommand(int client, usercmd_t *ucmd);

void	trap_EA_Say(int client, char *str);
void	trap_EA_SayTeam(int client, char *str);
void	trap_EA_Command(int client, char *command);

void	trap_EA_Action(int client, int action);
void	trap_EA_Gesture(int client);
void	trap_EA_Talk(int client);
void	trap_EA_Attack(int client);
void	trap_EA_Use(int client);
void	trap_EA_Respawn(int client);
void	trap_EA_Crouch(int client);
void	trap_EA_MoveUp(int client);
void	trap_EA_MoveDown(int client);
void	trap_EA_MoveForward(int client);
void	trap_EA_MoveBack(int client);
void	trap_EA_MoveLeft(int client);
void	trap_EA_MoveRight(int client);
void	trap_EA_SelectWeapon(int client, int weapon);
void	trap_EA_Jump(int client);
void	trap_EA_DelayedJump(int client);
void	trap_EA_Move(int client, vec3_t dir, float speed);
void	trap_EA_View(int client, vec3_t viewangles);

void	trap_EA_EndRegular(int client, float thinktime);
void	trap_EA_GetInput(int client, float thinktime, void /* struct bot_input_s */ *input);
void	trap_EA_ResetInput(int client);

int		trap_BotLuaBindBot(int client, int characterHandle);
int		trap_BotLuaBotThink(int client, float thinktime);
float	trap_BotLuaBotProfileField(int client, int field);
int		trap_BotLuaBotPickWeapon(int client, const wbCombatCtx_t *ctx, char *weaponKey, int weaponKeySize);
float	trap_BotLuaBotGetAttackAimHeight(int client, int weaponNum);
int		trap_BotLuaBotEvalItem(int client, const wbItemEvalCtx_t *ctx);
int		trap_BotLuaBotDecide(int client, const wbDecideCtx_t *ctx, char *decision, int decisionSize);
int		trap_BotLuaBotOnChat(int client, const char *eventName, const wbChatCtx_t *ctx, char *outChat, int outChatSize);

// Monster-Lua behavior traps — parallel to the bot traps, keyed by entityNum.
int		trap_MonsterLuaBind(int entityNum, int characterHandle);
void	trap_MonsterLuaUnbind(int entityNum);
float	trap_MonsterLuaProfileField(int entityNum, int field);
int		trap_MonsterLuaDecide(int entityNum, const wbDecideCtx_t *ctx, char *decision, int decisionSize);


int		trap_BotLoadCharacter(char *charfile, float skill);
void	trap_BotFreeCharacter(int character);
float	trap_Characteristic_Float(int character, int index);
float	trap_Characteristic_BFloat(int character, int index, float min, float max);
int		trap_Characteristic_Integer(int character, int index);
int		trap_Characteristic_BInteger(int character, int index, int min, int max);
void	trap_Characteristic_String(int character, int index, char *buf, int size);

int		trap_BotAllocChatState(void);
void	trap_BotFreeChatState(int handle);
void	trap_BotQueueConsoleMessage(int chatstate, int type, char *message);
void	trap_BotRemoveConsoleMessage(int chatstate, int handle);
int		trap_BotNextConsoleMessage(int chatstate, void /* struct bot_consolemessage_s */ *cm);
int		trap_BotNumConsoleMessages(int chatstate);
void	trap_BotInitialChat(int chatstate, char *type, int mcontext, char *var0, char *var1, char *var2, char *var3, char *var4, char *var5, char *var6, char *var7 );
int		trap_BotNumInitialChats(int chatstate, char *type);
int		trap_BotReplyChat(int chatstate, char *message, int mcontext, int vcontext, char *var0, char *var1, char *var2, char *var3, char *var4, char *var5, char *var6, char *var7 );
int		trap_BotChatLength(int chatstate);
void	trap_BotEnterChat(int chatstate, int client, int sendto);
void	trap_BotGetChatMessage(int chatstate, char *buf, int size);
int		trap_StringContains(char *str1, char *str2, int casesensitive);
int		trap_BotFindMatch(char *str, void /* struct bot_match_s */ *match, unsigned long int context);
void	trap_BotMatchVariable(void /* struct bot_match_s */ *match, int variable, char *buf, int size);
void	trap_UnifyWhiteSpaces(char *string);
void	trap_BotReplaceSynonyms(char *string, unsigned long int context);
int		trap_BotLoadChatFile(int chatstate, char *chatfile, char *chatname);
void	trap_BotSetChatGender(int chatstate, int gender);
void	trap_BotSetChatName(int chatstate, char *name, int client);
void	trap_BotResetGoalState(int goalstate);
void	trap_BotRemoveFromAvoidGoals(int goalstate, int number);
void	trap_BotResetAvoidGoals(int goalstate);
void	trap_BotPushGoal(int goalstate, void /* struct bot_goal_s */ *goal);
void	trap_BotPopGoal(int goalstate);
void	trap_BotEmptyGoalStack(int goalstate);
void	trap_BotDumpAvoidGoals(int goalstate);
void	trap_BotDumpGoalStack(int goalstate);
void	trap_BotGoalName(int number, char *name, int size);
int		trap_BotGetTopGoal(int goalstate, void /* struct bot_goal_s */ *goal);
int		trap_BotGetSecondGoal(int goalstate, void /* struct bot_goal_s */ *goal);
int		trap_BotChooseLTGItem(int goalstate, vec3_t origin, int *inventory, int travelflags);
int		trap_BotChooseNBGItem(int goalstate, vec3_t origin, int *inventory, int travelflags, void /* struct bot_goal_s */ *ltg, float maxtime);
int		trap_BotTouchingGoal(vec3_t origin, void /* struct bot_goal_s */ *goal);
int		trap_BotItemGoalInVisButNotVisible(int viewer, vec3_t eye, vec3_t viewangles, void /* struct bot_goal_s */ *goal);
int		trap_BotGetNextCampSpotGoal(int num, void /* struct bot_goal_s */ *goal);
int		trap_BotGetMapLocationGoal(char *name, void /* struct bot_goal_s */ *goal);
int		trap_BotGetLevelItemGoal(int index, const char *classname, void /* struct bot_goal_s */ *goal);
float	trap_BotAvoidGoalTime(int goalstate, int number);
void	trap_BotSetAvoidGoalTime(int goalstate, int number, float avoidtime);
void	trap_BotInitLevelItems(void);
void	trap_BotUpdateEntityItems(void);
int		trap_BotLoadItemWeights(int goalstate, char *filename);
void	trap_BotFreeItemWeights(int goalstate);
void	trap_BotInterbreedGoalFuzzyLogic(int parent1, int parent2, int child);
void	trap_BotSaveGoalFuzzyLogic(int goalstate, char *filename);
void	trap_BotMutateGoalFuzzyLogic(int goalstate, float range);
int		trap_BotAllocGoalState(int state);
void	trap_BotFreeGoalState(int handle);

void	trap_BotResetMoveState(int movestate);
int		trap_BotMoveInDirection(int movestate, vec3_t dir, float speed, int type);
void	trap_BotResetAvoidReach(int movestate);
void	trap_BotResetLastAvoidReach(int movestate);
int		trap_BotReachabilityArea(vec3_t origin, int testground);
int		trap_BotMovementViewTarget(int movestate, void /* struct bot_goal_s */ *goal, int travelflags, float lookahead, vec3_t target);
int		trap_BotPredictVisiblePosition(vec3_t origin, int areanum, void /* struct bot_goal_s */ *goal, int travelflags, vec3_t target);
int		trap_BotAllocMoveState(void);
void	trap_BotFreeMoveState(int handle);
void	trap_BotInitMoveState(int handle, void /* struct bot_initmove_s */ *initmove);
void	trap_BotAddAvoidSpot(int movestate, vec3_t origin, float radius, int type);

int		trap_BotChooseBestFightWeapon(int weaponstate, int *inventory);
void	trap_BotGetWeaponInfo(int weaponstate, int weapon, void /* struct weaponinfo_s */ *weaponinfo);
int		trap_BotLoadWeaponWeights(int weaponstate, char *filename);
int		trap_BotAllocWeaponState(void);
void	trap_BotFreeWeaponState(int weaponstate);
void	trap_BotResetWeaponState(int weaponstate);

int		trap_GeneticParentsAndChildSelection(int numranks, float *ranks, int *parent1, int *parent2, int *child);

#if FEAT_RECAST_NAVMESH
#include "qcommon/nav/nav_types.h"
int          trap_Nav_FindPath( vec3_t origin, vec3_t goal, int agentType, navPath_t *pathOut );
int          trap_Nav_FindPathRaw( vec3_t origin, vec3_t goal, int agentType, navPath_t *pathOut );
int          G_Nav_FindPath( vec3_t origin, vec3_t goal, int agentType, navPath_t *pathOut );
int          G_Nav_FindPathBlocked( vec3_t origin, vec3_t goal, int agentType, navPath_t *pathOut );
qboolean     trap_Nav_Raycast( vec3_t start, vec3_t end, vec3_t hitPosOut );
navPolyRef_t trap_Nav_FindNearestPoly( vec3_t origin, vec3_t searchExtents );
int          trap_Nav_GetPolyAreaFlags( navPolyRef_t polyRef );
void         trap_Nav_TriggerOffMeshLink( navPolyRef_t linkRef );
qboolean     trap_Nav_GetRandomPoint( int areaFilter, vec3_t posOut );
qboolean     trap_Nav_GetWalkableCenter( vec3_t posOut );
int          trap_Nav_AddCrowdAgent( int entityNum, vec3_t origin, int agentType );
void         trap_Nav_UpdateCrowdAgent( int agentId, vec3_t desiredTarget );
void         trap_Nav_RemoveCrowdAgent( int agentId );
void         trap_Nav_UpdateCrowd( float deltaTime );
qboolean     trap_Nav_IsReady( void );
qboolean     trap_Nav_IsBaking( void );
qboolean     trap_Nav_SetLinkBlocked( navPolyRef_t linkRef, int blocked );
int          trap_Nav_IslandSize( const vec3_t pos );

/* Crowd promotion hand-off (GAME_API_VERSION 11). The engine says who is promotable and moves
 * agents in and out of its crowd; the game decides what a promoted agent is. */
void         G_CrowdInit( void );
void         G_CrowdShutdown( void );
void         G_CrowdFrame( int levelTime );
int          trap_Crowd_PromotionBudget( void );
int          trap_Crowd_Promotable( crowdAgentRef_t *out, int max );
qboolean     trap_Crowd_Promote( int userId, crowdAgentState_t *out );
qboolean     trap_Crowd_Demote( const crowdAgentState_t *state );
void         trap_Nav_SetPolyFlagsForDoor( const char *targetname, int setFlags, int clearFlags );
/* Re-apply every func_door's blocked-flags from its live mover state. Called once
 * when the async navmesh bake finishes (nav.ready false→true) so doors that spawned
 * closed while the mesh was baking (a no-op then) block their polys. */
void         G_Nav_ReconcileDoors( void );
/* Signal that a mover transition changed the nav graph's cost/passability. The
 * changed mover's world bounds SCOPE the invalidation: an agent whose corridor was
 * planned against the old graph re-plans on its next step only if that corridor
 * actually crosses these bounds, so an agent that caused the change (its corridor
 * ends at the button; the mover that moved is the door elsewhere) is not invalidated
 * by its own action. Declared here (base types only) so the generic mover seam
 * reaches it without pulling in g_bot_nav.h; defined in g_bot_nav.c next to the nav
 * states it governs. */
void         Nav_WorldChanged( const vec3_t absmin, const vec3_t absmax );
void         trap_Nav_PredictEnemyPosition( const vec3_t origin, const vec3_t velocity,
                                            float predictTime, vec3_t outPos );
/* Dev-only: step a virtual point from start to goal over the client-independent
 * steering seam (BotNav_Steer + Nav_FindPath). Returns qtrue if it reached the
 * goal; *outSteps gets the step count. Used by the nav_walktest cheat command. */
qboolean     BotNav_WalkTest( const vec3_t start, const vec3_t goal, int *outSteps );

/* Per-entity nav-state pool (non-client path). A gentity that needs to follow a
 * nav path acquires a pool slot (ent->navState); it is returned on release or
 * when the entity is freed. The pool is reset each map/game-init. Nav_SteerEntity
 * (the mover-think steer seam) lives in g_bot_nav.h — it needs the full
 * botNavSteerResult_t, so callers include that header. */
struct botNavState_s *Nav_AcquireState( gentity_t *ent );
// Private flag on the final copied walk corner, never sent to Detour.
#define WIRED_Q1_JUMP_CORNER 0x80
qboolean      wired_q1_jump_route( gentity_t *ent, int agent, qboolean complete, navPath_t *approach );
void          wired_q1_touch_jumps( gentity_t *ent );
void          Nav_ReleaseState( gentity_t *ent );
void          Nav_ResetEntityPool( void );
/* Nav-driven mover (non-client): Nav_StartFollower turns ent into a follower
 * heading to goal (acquires a nav-state, sets physicsObject, seeds the first
 * trajectory leg); G_RunNavFollower advances it each frame from the G_RunFrame
 * dispatch. Movement only, no AI. */
qboolean      Nav_WalkCorner( gentity_t *ent, vec3_t corner );
qboolean      Nav_StartFollower( gentity_t *ent, const vec3_t goal, int agentType );
void          G_RunNavFollower( gentity_t *ent );
#endif /* FEAT_RECAST_NAVMESH */

#if FEAT_MONSTER_AI
/* Per-frame behavior tick for a non-client monster (the decision layer above
 * nav movement). Dispatched from G_RunFrame when ent->aiThink is set. */
void          G_RunBehavior( gentity_t *ent );

/* Death callback for a behaving monster: frees the entity (returning both pool
 * slots). A behaving entity with takedamage set MUST carry this, else G_Damage
 * NULL-derefs ent->die when the monster is killed. */
void          Behavior_MonsterDie( gentity_t *self, gentity_t *inflictor,
                                    gentity_t *attacker, int damage, int mod );

/* A map entity is initialized in place. Pass NULL for console/script spawns. */
gentity_t *G_SpawnBehaviorMonster( gentity_t *mob, const vec3_t origin, int enemyNum,
                                  int startHealth, const char *characterName );
qboolean Behavior_BindCharacter( gentity_t *ent, const char *name );
void Q1_SettleMonsters( void );
void wired_shot_begin( gentity_t *shooter );
void wired_shot_end( void );
qboolean Behavior_Q1Revives( gentity_t *ent );
int Behavior_Q1ExplosionDamage( gentity_t *ent, int damage );
void Behavior_Q1Pain( gentity_t *ent, int damage );
void Behavior_Q1DamageAlert( gentity_t *ent, gentity_t *attacker, const vec3_t dir );

/* Per-monster behavior-state pool (mirrors the nav-state pool). A monster
 * acquires a slot (ent->behaviorState) when it starts thinking; it is returned
 * on release or when the entity is freed. Reset each map/game-init. */
struct behaviorState_s *Behavior_AcquireState( gentity_t *ent );
void          Behavior_ReleaseState( gentity_t *ent );
void          Behavior_ResetPool( void );

/* Savegame (Phase-4) pool accessors. The behaviorState pool is file-static in
 * g_behavior.c, so the serializer cannot reach a slot directly; these thin hooks
 * copy an entity's slot content out (save) / acquire a slot and copy content back
 * in (load). behaviorState_t is pure data (no pointers), so the copy is verbatim.
 * Behavior_SaveSlot: 1 + writes *out if the entity holds a slot, else 0 (no slot).
 * Behavior_LoadSlot: acquires a slot for the entity and fills it from *in; 1 on
 * success, 0 if the pool is exhausted. `slotBytes` must be sizeof(behaviorState_t)
 * for new records. Load also accepts BHAV and BHV2 prefixes. */
size_t        Behavior_SlotSize( void );
int           Behavior_SaveSlot( gentity_t *ent, void *out, size_t slotBytes );
int           Behavior_LoadSlot( gentity_t *ent, const void *in, size_t slotBytes );

/* ── Scripted verb-dispatcher (the set-piece drive layer) ──────────────────
 * A scripted monster (bs->scripted) is driven by a list of {verb,args} items
 * instead of the autonomous FSM. G_RunScriptDispatcher walks that list each
 * frame by an integer cursor: a verb returns done (advance) or not-done
 * (suspend, re-enter next frame). No coroutine — the cursor IS the resume
 * point. Script_ResetPool clears every script slot at map init;
 * Script_ReleaseForEntity frees a driven monster's slot when it dies/frees. */
void          G_RunScriptDispatcher( gentity_t *ent );
void          Script_ResetPool( void );
void          Script_ReleaseForEntity( gentity_t *ent );
qboolean      wired_resume_marker( gentity_t *ent, vec3_t goal );

/* Load a set-piece script file (a verb list) and spawn+drive one scripted
 * monster from it. characterName (may be NULL) binds a character archetype.
 * Returns the driven entity, or NULL on failure. */
struct gentity_s *Script_SpawnDriven( const char *scriptPath, const vec3_t origin,
                                      int enemyNum, const char *characterName );

/* Fire a named script event on a scripted monster (selects the matching event
 * block + resets its cursor). A no-op for a non-scripted entity, so the game
 * hooks (pain in G_Damage, death in the die callback) can call it
 * unconditionally. param is the string-equal predicate (NULL/"" = always match). */
void          Script_FireEvent( gentity_t *ent, const char *eventName, const char *param );
#endif /* FEAT_MONSTER_AI */

#if FEAT_CLAN_ARENA
extern  vmCvar_t	g_clanArena;
#endif
#if FEAT_RTF
extern  vmCvar_t	g_rtf;
#endif
#if FEAT_TEAM_LEADERSHIP
extern  vmCvar_t	g_ptl;
#endif
#if FEAT_ATMOSPHERIC
extern  vmCvar_t	g_envWeather;
extern  vmCvar_t	g_envSkyMode;
extern  vmCvar_t	g_envDistantSkyMap;
extern  vmCvar_t	g_envDistantSkyOrigin;
extern  vmCvar_t	g_envDistantSkyScale;
extern  vmCvar_t	g_envDistantSkyLodBias;
#endif
#if FEAT_GAME_MEETING
extern  vmCvar_t	g_meeting;
#endif

void	trap_SnapVector( float *v );

gentity_t *FindTheKing();
gentity_t *AssignAKing(gentity_t *preferred);
void Offhand_Grapple_Fire(gentity_t *ent);
void Offhand_Grapple_Free(gentity_t *ent);

// g_unlagged.c
void G_ResetHistory( gentity_t *ent );
void G_StoreHistory( gentity_t *ent );
void G_DoTimeShiftFor( gentity_t *ent );
void G_UndoTimeShiftFor( gentity_t *ent );
// Batch rewind/restore of all clients (skip==NULL rewinds everyone), used to
// bracket the per-frame missile run so projectile impact traces reconcile
// against rewound positions (G_RunFrame). The shooter is safely rewound too —
// G_RunMissile's trace ignores the owner via passent=ownerNum.
void G_TimeShiftAllClients( int time, gentity_t *skip );
void G_UnTimeShiftAllClients( gentity_t *skip );
#if FEAT_UNLAGGED
void G_UnTimeShiftClient( gentity_t *ent );
#endif

// QUIC transport event emission (g_syscalls.c)
#if FEAT_WIREDNET_OBSERVER
void trap_WiredNet_EmitKill( int attacker, int victim, int mod, vec3_t att_pos, vec3_t vic_pos );
void trap_WiredNet_EmitDamage( int attacker, int victim, int damage, int mod, vec3_t att_pos, vec3_t vic_pos );
void trap_WiredNet_EmitItemPickup( int client, const char *item, vec3_t pos );
void trap_WiredNet_EmitChat( int client, const char *msg, qboolean teamOnly );
void trap_WiredNet_EmitMatchEvent( const char *type, const char *data );
#if FEAT_UNLAGGED
void trap_WiredNet_EmitDelag( int shooter, int target, int timeDelta, vec3_t shooterPos, vec3_t targetPos );
#endif
void trap_WiredNet_EmitBotEvent( int bot_id, const char *event_type, int param1, int param2, vec3_t pos );
#endif

// WiredCoreEvents — game-VM emit interface
// wce_event_type_t and WCE_* constants come from this include.
#include "wired/core/events/event.h"

#if FEAT_MONSTER_AI
void wired_hear_event( wce_event_type_t type, int clientNum, const vec3_t origin, int param1 );
#endif

// Single generic trap — one ABI entry point for all event types.
void trap_WCE_EmitEvent( wce_event_type_t type,
                          int clientNum, int entityNum,
                          const vec3_t origin,
                          int param1, int param2, float fparam,
                          const char *text );
qboolean trap_EntityEventEnqueue( const wiredEntityEvent_t *event );

// Poll server-side per-bot sound ring; returns count of new events written to out.
int  trap_WCE_GetSoundEvents( int clientNum, bot_sound_event_t *out, int maxOut );

void BotCTFChatEvent( int clientNum, const char *eventName );
void BotCTFChatBroadcast( int excludeClient, int teamNum, const char *eventName );

qboolean trap_GetValue( char *value, int valueSize, const char *key );

// Every game-module draw names its stream (wired_rng.h): the C library generator
// and the Quake 3 global-state macros must not be called directly any more.
// random/crandom stay usable as names (gentity_t.random); only a call fails to
// compile (sizeof of an incomplete type).
#undef random
#undef crandom
#define random()	( sizeof( struct wired_rng_call_a_stream_not_random ) )
#define crandom()	( sizeof( struct wired_rng_call_a_stream_not_crandom ) )
#pragma GCC poison rand srand
