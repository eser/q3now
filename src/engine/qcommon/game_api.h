// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_GAME_API_H
#define WIRED_GAME_API_H

// Shared server/game VM boundary. Keep syscall numbers and layouts stable.

#define	GAME_API_VERSION	11

#include "wired/entity/event.h"

// entity->svFlags
// the server does not know how to interpret most of the values
// in entityStates (level eType), so the game must explicitly flag
// special server behaviors
#define	SVF_NOCLIENT			0x00000001	// don't send entity to clients, even if it has effects

// TTimo
// https://zerowing.idsoftware.com/bugzilla/show_bug.cgi?id=551
#define SVF_CLIENTMASK 0x00000002

#define SVF_BOT					0x00000008	// set if the entity is a bot
#define	SVF_BROADCAST			0x00000020	// send to all connected clients
#define	SVF_PORTAL				0x00000040	// merge a second pvs at origin2 into snapshots
#define	SVF_USE_CURRENT_ORIGIN	0x00000080	// entity->r.currentOrigin instead of entity->s.origin
											// for link position (missiles and movers)
#define SVF_SINGLECLIENT		0x00000100	// only send to a single client (entityShared_t->singleClient)
#define SVF_NOSERVERINFO		0x00000200	// don't send CS_SERVERINFO updates to this client
											// so that it can be updated for ping tools without
											// lagging clients
#define SVF_CAPSULE				0x00000400	// use capsule for collision detection instead of bbox
#define SVF_NOTSINGLECLIENT		0x00000800	// send entity to everyone but one client
											// (entityShared_t->singleClient)

#define SVF_SELF_PORTAL2		0x00020000  // merge a second pvs at entity->r.s.origin2 into snapshots

//===============================================================


typedef struct {
	entityState_t	s;				// communicated by server to clients

	qboolean	linked;				// qfalse if not in any good cluster
	int			linkcount;

	int			svFlags;			// SVF_NOCLIENT, SVF_BROADCAST, etc

	// only send to this client when SVF_SINGLECLIENT is set
	// if SVF_CLIENTMASK is set, use bitmask for clients to send to (maxclients must be <= 32, up to the mod to enforce this)
	int			singleClient;

	qboolean	bmodel;				// if false, assume an explicit mins / maxs bounding box
									// only set by trap_SetBrushModel
	vec3_t		mins, maxs;
	int			contents;			// CONTENTS_TRIGGER, CONTENTS_SOLID, CONTENTS_BODY, etc
									// a non-solid entity should set to 0

	vec3_t		absmin, absmax;		// derived from mins/maxs and origin + rotation

	// currentOrigin will be used for all collision detection and world linking.
	// it will not necessarily be the same as the trajectory evaluation for the current
	// time, because each entity must be moved one at a time after time is advanced
	// to avoid simultaneous collision issues
	vec3_t		currentOrigin;
	vec3_t		currentAngles;

	// when a trace call is made and passEntityNum != ENTITYNUM_NONE,
	// an ent will be excluded from testing if:
	// ent->s.number == passEntityNum	(don't interact with self)
	// ent->s.ownerNum = passEntityNum	(don't interact with your own missiles)
	// entity[ent->s.ownerNum].ownerNum = passEntityNum	(don't interact with other missiles from owner)
	int			ownerNum;
} entityShared_t;



// the server looks at a sharedEntity, which is the start of the game's gentity_t structure
typedef struct {
	entityState_t	s;				// communicated by server to clients
	entityShared_t	r;				// shared by both the server system and game
} sharedEntity_t;



//===============================================================

//
// system traps provided by the main engine
//
typedef enum {
	//============== general Quake services ==================

	G_PRINT,		// ( const char *string ); — DEPRECATED, no new callers
	// print message on the local console

	G_ERROR,		// ( const char *string ); — DEPRECATED, no new callers
	// abort the game

	// Severity-preserving replacements for G_PRINT / G_ERROR
	G_LOG,			// ( int severity, const char *string );
	G_TERMINATE,	// ( int level, const char *string );

	G_MILLISECONDS,	// ( void );
	// get current time for profiling reasons
	// this should NOT be used for any game related tasks,
	// because it is not journaled

	// console variable interaction
	G_CVAR_REGISTER,	// ( vmCvar_t *vmCvar, const char *varName, const char *defaultValue, int flags );
	G_CVAR_UPDATE,	// ( vmCvar_t *vmCvar );
	G_CVAR_SET,		// ( const char *var_name, const char *value );
	G_CVAR_VARIABLE_INTEGER_VALUE,	// ( const char *var_name );

	G_CVAR_VARIABLE_STRING_BUFFER,	// ( const char *var_name, char *buffer, int bufsize );

	G_ARGC,			// ( void );
	// ClientCommand and ServerCommand parameter access

	G_ARGV,			// ( int n, char *buffer, int bufferLength );

	G_FS_FOPEN_FILE,	// ( const char *qpath, fileHandle_t *file, fsMode_t mode );
	G_FS_READ,		// ( void *buffer, int len, fileHandle_t f );
	G_FS_WRITE,		// ( const void *buffer, int len, fileHandle_t f );
	G_FS_FCLOSE_FILE,		// ( fileHandle_t f );

	G_SEND_CONSOLE_COMMAND,	// ( const char *text );
	// add commands to the console as if they were typed in
	// for map changing, etc


	//=========== server specific functionality =============

	G_LOCATE_GAME_DATA,		// ( gentity_t *gEnts, int numGEntities, int sizeofGEntity_t,
	//							playerState_t *clients, int sizeofGameClient );
	// the game needs to let the server system know where and how big the gentities
	// are, so it can look at them directly without going through an interface

	G_DROP_CLIENT,		// ( int clientNum, const char *reason );
	// kick a client off the server with a message

	G_SEND_SERVER_COMMAND,	// ( int clientNum, const char *text );
	// reliably sends a command string to be interpreted by the given
	// client.  If clientNum is -1, it will be sent to all clients

	G_SET_CONFIGSTRING,	// ( int num, const char *string );
	// config strings hold all the index strings, and various other information
	// that is reliably communicated to all clients
	// All of the current configstrings are sent to clients when
	// they connect, and changes are sent to all connected clients.
	// All confgstrings are cleared at each level start.

	G_GET_CONFIGSTRING,	// ( int num, char *buffer, int bufferSize );

	G_GET_USERINFO,		// ( int num, char *buffer, int bufferSize );
	// userinfo strings are maintained by the server system, so they
	// are persistant across level loads, while all other game visible
	// data is completely reset

	G_SET_USERINFO,		// ( int num, const char *buffer );

	G_GET_SERVERINFO,	// ( char *buffer, int bufferSize );
	// the serverinfo info string has all the cvars visible to server browsers

	G_SET_BRUSH_MODEL,	// ( gentity_t *ent, const char *name );
	// sets mins and maxs based on the brushmodel name

	G_TRACE,	// ( trace_t *results, const vec3_t start, const vec3_t mins, const vec3_t maxs, const vec3_t end, int passEntityNum, int contentmask );
	// collision detection against all linked entities

	G_POINT_CONTENTS,	// ( const vec3_t point, int passEntityNum );
	// point contents against all linked entities

	G_IN_PVS,			// ( const vec3_t p1, const vec3_t p2 );

	G_IN_PVS_IGNORE_PORTALS,	// ( const vec3_t p1, const vec3_t p2 );

	G_ADJUST_AREA_PORTAL_STATE,	// ( gentity_t *ent, qboolean open );

	G_AREAS_CONNECTED,	// ( int area1, int area2 );

	G_LINKENTITY,		// ( gentity_t *ent );
	// an entity will never be sent to a client or used for collision
	// if it is not passed to linkentity.  If the size, position, or
	// solidity changes, it must be relinked.

	G_UNLINKENTITY,		// ( gentity_t *ent );
	// call before removing an interactive entity

	G_ENTITIES_IN_BOX,	// ( const vec3_t mins, const vec3_t maxs, gentity_t **list, int maxcount );
	// EntitiesInBox will return brush models based on their bounding box,
	// so exact determination must still be done with EntityContact

	G_ENTITY_CONTACT,	// ( const vec3_t mins, const vec3_t maxs, const gentity_t *ent );
	// perform an exact check against inline brush models of non-square shape

	// access for bots to get and free a server client (FIXME?)
	G_BOT_ALLOCATE_CLIENT,	// ( void );

	G_BOT_FREE_CLIENT,	// ( int clientNum );

	G_GET_USERCMD,	// ( int clientNum, usercmd_t *cmd )

	G_GET_ENTITY_TOKEN,	// qboolean ( char *buffer, int bufferSize )
	// Retrieves the next string token from the entity spawn text, returning
	// false when all tokens have been parsed.
	// This should only be done at GAME_INIT time.

	G_FS_GETFILELIST,
	G_DEBUG_POLYGON_CREATE,
	G_DEBUG_POLYGON_DELETE,
	G_REAL_TIME,
	G_SNAPVECTOR,

	G_TRACECAPSULE,	// ( trace_t *results, const vec3_t start, const vec3_t mins, const vec3_t maxs, const vec3_t end, int passEntityNum, int contentmask );
	G_ENTITY_CONTACTCAPSULE,	// ( const vec3_t mins, const vec3_t maxs, const gentity_t *ent );

	// 1.32
	G_FS_SEEK,

	G_MATRIXMULTIPLY = 107,
	G_ANGLEVECTORS,
	G_PERPENDICULARVECTOR,
	G_FLOOR,
	G_CEIL,
	G_TESTPRINTINT,
	G_TESTPRINTFLOAT,

	BOTLIB_SETUP = 200,				// ( void );
	BOTLIB_SHUTDOWN,				// ( void );
	BOTLIB_LIBVAR_SET,
	BOTLIB_LIBVAR_GET,
	BOTLIB_PC_ADD_GLOBAL_DEFINE,
	BOTLIB_START_FRAME,
	BOTLIB_LOAD_MAP,
	BOTLIB_UPDATENTITY,
	BOTLIB_TEST,

	BOTLIB_GET_SNAPSHOT_ENTITY,		// ( int client, int ent );
	BOTLIB_GET_CONSOLE_MESSAGE,		// ( int client, char *message, int size );
	BOTLIB_USER_COMMAND,			// ( int client, usercmd_t *ucmd );

	BOTLIB_EA_SAY = 400,
	BOTLIB_EA_SAY_TEAM,
	BOTLIB_EA_COMMAND,

	BOTLIB_EA_ACTION,
	BOTLIB_EA_GESTURE,
	BOTLIB_EA_TALK,
	BOTLIB_EA_ATTACK,
	BOTLIB_EA_USE,
	BOTLIB_EA_RESPAWN,
	BOTLIB_EA_CROUCH,
	BOTLIB_EA_MOVE_UP,
	BOTLIB_EA_MOVE_DOWN,
	BOTLIB_EA_MOVE_FORWARD,
	BOTLIB_EA_MOVE_BACK,
	BOTLIB_EA_MOVE_LEFT,
	BOTLIB_EA_MOVE_RIGHT,

	BOTLIB_EA_SELECT_WEAPON,
	BOTLIB_EA_JUMP,
	BOTLIB_EA_DELAYED_JUMP,
	BOTLIB_EA_MOVE,
	BOTLIB_EA_VIEW,

	BOTLIB_EA_END_REGULAR,
	BOTLIB_EA_GET_INPUT,
	BOTLIB_EA_RESET_INPUT,


	BOTLIB_AI_LOAD_CHARACTER = 500,
	BOTLIB_AI_FREE_CHARACTER,
	BOTLIB_AI_CHARACTERISTIC_FLOAT,
	BOTLIB_AI_CHARACTERISTIC_BFLOAT,
	BOTLIB_AI_CHARACTERISTIC_INTEGER,
	BOTLIB_AI_CHARACTERISTIC_BINTEGER,
	BOTLIB_AI_CHARACTERISTIC_STRING,

	BOTLIB_AI_ALLOC_CHAT_STATE,
	BOTLIB_AI_FREE_CHAT_STATE,
	BOTLIB_AI_QUEUE_CONSOLE_MESSAGE,
	BOTLIB_AI_REMOVE_CONSOLE_MESSAGE,
	BOTLIB_AI_NEXT_CONSOLE_MESSAGE,
	BOTLIB_AI_NUM_CONSOLE_MESSAGE,
	BOTLIB_AI_INITIAL_CHAT,
	BOTLIB_AI_REPLY_CHAT,
	BOTLIB_AI_CHAT_LENGTH,
	BOTLIB_AI_ENTER_CHAT,
	BOTLIB_AI_STRING_CONTAINS,
	BOTLIB_AI_FIND_MATCH,
	BOTLIB_AI_MATCH_VARIABLE,
	BOTLIB_AI_UNIFY_WHITE_SPACES,
	BOTLIB_AI_REPLACE_SYNONYMS,
	BOTLIB_AI_LOAD_CHAT_FILE,
	BOTLIB_AI_SET_CHAT_GENDER,
	BOTLIB_AI_SET_CHAT_NAME,

	BOTLIB_AI_RESET_GOAL_STATE,
	BOTLIB_AI_RESET_AVOID_GOALS,
	BOTLIB_AI_PUSH_GOAL,
	BOTLIB_AI_POP_GOAL,
	BOTLIB_AI_EMPTY_GOAL_STACK,
	BOTLIB_AI_DUMP_AVOID_GOALS,
	BOTLIB_AI_DUMP_GOAL_STACK,
	BOTLIB_AI_GOAL_NAME,
	BOTLIB_AI_GET_TOP_GOAL,
	BOTLIB_AI_GET_SECOND_GOAL,
	BOTLIB_AI_CHOOSE_LTG_ITEM,
	BOTLIB_AI_CHOOSE_NBG_ITEM,
	BOTLIB_AI_TOUCHING_GOAL,
	BOTLIB_AI_ITEM_GOAL_IN_VIS_BUT_NOT_VISIBLE,
	BOTLIB_AI_GET_LEVEL_ITEM_GOAL,
	BOTLIB_AI_AVOID_GOAL_TIME,
	BOTLIB_AI_INIT_LEVEL_ITEMS,
	BOTLIB_AI_UPDATE_ENTITY_ITEMS,
	BOTLIB_AI_LOAD_ITEM_WEIGHTS,
	BOTLIB_AI_FREE_ITEM_WEIGHTS,
	BOTLIB_AI_SAVE_GOAL_FUZZY_LOGIC,
	BOTLIB_AI_ALLOC_GOAL_STATE,
	BOTLIB_AI_FREE_GOAL_STATE,

	BOTLIB_AI_RESET_MOVE_STATE,
	BOTLIB_AI_MOVE_TO_GOAL,
	BOTLIB_AI_MOVE_IN_DIRECTION,
	BOTLIB_AI_RESET_AVOID_REACH,
	BOTLIB_AI_RESET_LAST_AVOID_REACH,
	BOTLIB_AI_REACHABILITY_AREA,
	BOTLIB_AI_MOVEMENT_VIEW_TARGET,
	BOTLIB_AI_ALLOC_MOVE_STATE,
	BOTLIB_AI_FREE_MOVE_STATE,
	BOTLIB_AI_INIT_MOVE_STATE,

	BOTLIB_AI_CHOOSE_BEST_FIGHT_WEAPON,
	BOTLIB_AI_GET_WEAPON_INFO,
	BOTLIB_AI_LOAD_WEAPON_WEIGHTS,
	BOTLIB_AI_ALLOC_WEAPON_STATE,
	BOTLIB_AI_FREE_WEAPON_STATE,
	BOTLIB_AI_RESET_WEAPON_STATE,

	BOTLIB_AI_GENETIC_PARENTS_AND_CHILD_SELECTION,
	BOTLIB_AI_INTERBREED_GOAL_FUZZY_LOGIC,
	BOTLIB_AI_MUTATE_GOAL_FUZZY_LOGIC,
	BOTLIB_AI_GET_NEXT_CAMP_SPOT_GOAL,
	BOTLIB_AI_GET_MAP_LOCATION_GOAL,
	BOTLIB_AI_NUM_INITIAL_CHATS,
	BOTLIB_AI_GET_CHAT_MESSAGE,
	BOTLIB_AI_REMOVE_FROM_AVOID_GOALS,
	BOTLIB_AI_PREDICT_VISIBLE_POSITION,

	BOTLIB_AI_SET_AVOID_GOAL_TIME,
	BOTLIB_AI_ADD_AVOID_SPOT,
	BOTLIB_AAS_RESERVED_1,
	BOTLIB_AAS_RESERVED_2,
	BOTLIB_AAS_RESERVED_3,

	BOTLIB_PC_LOAD_SOURCE,
	BOTLIB_PC_FREE_SOURCE,
	BOTLIB_PC_READ_TOKEN,
	BOTLIB_PC_SOURCE_FILE_AND_LINE,

	WI_LOAD_CHARACTER = 710,
	WI_FREE_CHARACTER,
	WI_CHARACTERISTIC_FLOAT,
	WI_CHARACTERISTIC_BFLOAT,
	WI_CHARACTERISTIC_INTEGER,
	WI_CHARACTERISTIC_BINTEGER,
	WI_CHARACTERISTIC_STRING,
	WI_BIND_BOT,
	WI_BOT_THINK,
	WI_BOT_PROFILE_FIELD,
	WI_BOT_PICK_WEAPON,
	WI_BOT_GET_ATTACK_AIM_HEIGHT,
	WI_BOT_EVAL_ITEM,
	WI_BOT_DECIDE,
	WI_BOT_ON_CHAT,

	// engine extensions
	G_CVAR_SETDESCRIPTION,
	G_TRAP_GETVALUE = COM_TRAP_GETVALUE,

	// ── QUIC transport event emission (q3now extension) ──────────
	// Game code calls these via syscall traps to emit structured
	// events to the QUIC event stream. Only functional when
	// FEAT_WIREDNET_OBSERVER is enabled; otherwise handled as no-ops.
	G_WIREDNET_EMIT_KILL = 800,        // ( int attacker, int victim, int mod, vec3_t att_pos, vec3_t vic_pos )
	G_WIREDNET_EMIT_DAMAGE,            // ( int attacker, int victim, int damage, int mod, vec3_t att_pos, vec3_t vic_pos )
	G_WIREDNET_EMIT_ITEM_PICKUP,       // ( int client, const char *item, vec3_t pos )
	G_WIREDNET_EMIT_CHAT,              // ( int client, const char *msg, qboolean teamOnly )
	G_WIREDNET_EMIT_MATCH_EVENT,       // ( const char *type, const char *data )
	G_WIREDNET_EMIT_DELAG,             // ( int shooter, int target, int timeDelta, vec3_t shooterPos, vec3_t targetPos )
	G_WIREDNET_EMIT_BOT_EVENT,         // ( int bot_id, const char *event_type, int param1, int param2, vec3_t pos )

	// QUIC congestion-control metrics
	// Loss is returned as integer per-mille (0–1000) to avoid float in
	// the QVM trap interface.
	G_WIREDNET_GET_PING,               // ( int clientNum ) -> int ms; -1 if unknown
	G_WIREDNET_GET_LOSS,               // ( int clientNum ) -> int loss*1000 (‰); 0 if unknown
	G_WIREDNET_GET_BANDWIDTH,          // ( int clientNum ) -> int kbps; 0 if unknown

	// ── Recast/Detour nav traps ────────────────────────────────────────
	// Available only when FEAT_RECAST_NAVMESH=1.
	// Returns -1 (int) or 0 (void/bool) until the navmesh is ready.
	// See src/engine/qcommon/nav/nav_types.h for parameter type definitions.
	G_NAV_FIND_PATH = 900,
	// ( vec3_t origin, vec3_t goal, int agentType, navPath_t *pathOut ) -> int pathPointCount

	G_NAV_RAYCAST,
	// ( vec3_t start, vec3_t end, vec3_t hitPosOut ) -> qboolean (qtrue = hit geometry)

	G_NAV_FIND_NEAREST_POLY,
	// ( vec3_t origin, vec3_t searchExtents ) -> navPolyRef_t; 0 = not found

	G_NAV_GET_POLY_AREA_FLAGS,
	// ( navPolyRef_t polyRef ) -> int (navAreaFlags_t bitmask); -1 = invalid ref

	G_NAV_TRIGGER_OFF_MESH_LINK,
	// ( navPolyRef_t linkRef ) -> void; marks the off-mesh connection as used

	G_NAV_GET_RANDOM_POINT,
	// ( navAreaFlags_t areaFilter, vec3_t posOut ) -> qboolean; qtrue = point found

	G_NAV_ADD_CROWD_AGENT,
	// ( int entityNum, vec3_t origin, int agentType ) -> int agentId; -1 = full/error

	G_NAV_UPDATE_CROWD_AGENT,
	// ( int agentId, vec3_t desiredTarget ) -> void

	G_NAV_REMOVE_CROWD_AGENT,
	// ( int agentId ) -> void

	G_NAV_UPDATE_CROWD,
	// ( float deltaTime ) -> void; advances DetourCrowd simulation

	G_NAV_IS_READY,
	// ( void ) -> qboolean; qtrue once navmesh is loaded and queries are safe

	G_NAV_SET_POLY_FLAGS_FOR_DOOR,
	// ( const char *targetname, int setFlags, int clearFlags ) -> void
	// set/clear poly flags for all polys belonging to named door entity.
	// Called at door state transition-start (open/close) from g_mover.c.

	G_NAV_PREDICT_ENEMY_POSITION,
	// ( vec3_t origin, vec3_t velocity, float predictTime, vec3_t outPos ) -> void
	// Detour-based enemy position prediction replacing AAS physics sim.
	// Simulates enemy trajectory on navmesh surface for high-skill projectile aim.

	G_NAV_IS_BAKING,
	// ( void ) -> qboolean; qtrue while a background bake is in flight (not yet
	// ready but will be). Lets gamecode DEFER bot fill while baking yet give up
	// once the bake finishes-and-fails (returns qfalse then, like a no-nav map).
	// Appended after the nav block (before the =1000 pin) so the ABI is unchanged.

	G_NAV_GET_WALKABLE_CENTER,
	// ( vec3_t posOut ) -> qboolean; qtrue = a central standable point was found.
	// Area-weighted centroid of the REACHABLE walkable surface, snapped to real
	// navmesh (medoid fallback when the centroid lies off-mesh, e.g. a doughnut
	// map) and settled onto the floor a player rests on. Used to place the 1FCTF
	// neutral flag on maps whose author never placed one.
	// Appended after the nav block (before the =1000 pin) so the ABI is unchanged.

	G_NAV_SET_LINK_BLOCKED,
	// ( navPolyRef_t linkRef, int blocked ) -> qboolean; blocks/unblocks one
	// off-mesh connection for path queries (qfalse if the ref is not one).
	// ( 0, 0 ) clears every block the game set on the current mesh.
	// Appended after the nav block (before the =1000 pin) so the ABI is unchanged.

	G_NAV_ISLAND_SIZE,
	// ( vec3_t pos ) -> int; size of the ground-poly island under the pose, snapped
	// exactly as Nav_FindPath snaps its start (findNearestPoly, default extents,
	// default filter), counted by a bounded flood over ground links that skips
	// off-mesh connections and ignores poly flags, capped at NAV_PREF_ISLAND_CAP
	// (24).  0 = no poly under the pose; -1 = no navmesh (unknown).
	// Appended after the nav block (before the =1000 pin) so the ABI is unchanged.

	// ── WiredCoreEvents generic emit ─────────────────────────────────────
	// Single ABI entry point. Event type is encoded in the payload (arg 1).
	// Adding new event types requires no ABI change — only an enum value and
	// an optional macro in g_local.h. See wce_event_data_t for field docs.
	G_WCE_EMIT_EVENT = 1000,
	// ( wce_event_type_t type, int clientNum, int entityNum, vec3_t origin,
	//   int param1, int param2, float fparam, const char *text )

	G_WCE_GET_SOUND_EVENTS = 1001,
	// ( int clientNum, bot_sound_event_t *out, int maxOut ) → int count

	// ── Monster-Lua behavior traps (q3now behavior layer) ────────────────
	// A PARALLEL machine to the bot-Lua traps (WI_* above), keyed by
	// entityNum instead of client slot: a non-client monster asks the
	// User-VM (Lua) for a behavior decision. Own numbered block (1100+),
	// distinct from WI_* / NAV / WCE. Only functional when FEAT_MONSTER_AI
	// is enabled; C-default (no Lua) is the floor, Lua is opt-in.
	G_MONSTER_LUA_BIND = 1100,
	// ( int entityNum, int characterHandle ) -> qboolean (qtrue = bound)

	G_MONSTER_LUA_UNBIND,
	// ( int entityNum ) -> void; releases the binding for this entity

	G_MONSTER_LUA_DECIDE,
	// ( int entityNum, const wbDecideCtx_t *ctx, char *decision, int decisionSize )
	//   -> qboolean; writes a transient state-key string, C-default if no Lua fn

	G_MONSTER_LUA_PROFILE_FIELD,
	// ( int entityNum, int field ) -> float (PASSFLOAT); default if unbound

	// FS family (rename): appended at the enum tail with a fresh explicit number
	// so no existing trap is renumbered. Added in GAME_API_VERSION 9 for the
	// savegame atomic write (temp -> validate -> rename). Thin: calls the engine's
	// existing FS_Rename( from, to ) (homepath-scoped). Two string args, marshalled
	// exactly like G_CVAR_SET (2x VARG_VMPTR); called directly like FS_GetFileList
	// (path-based, no VM handle scoping).
	G_FS_RENAME = 1200,
	// ( const char *from, const char *to ) -> void

	// Fixed-size typed entity event record; appended in GAME_API_VERSION 10.
	// The server validates the VM extent and event schema before bounded enqueue.
	G_ENTITY_EVENT_ENQUEUE = 1201,
	// ( const wiredEntityEvent_t *event ) -> qboolean

	// Crowd promotion hand-off, appended in GAME_API_VERSION 11. The engine owns a
	// population of cheap agents (sv_crowd.c); the nearest ones can be promoted to real
	// entities. These four calls are the whole boundary: the engine says who is
	// promotable and moves an agent in or out of the crowd, the game decides what a
	// promoted agent IS (which entity it spawns, what it does) and gives it back.
	G_CROWD_PROMOTION_BUDGET = 1202,
	// ( void ) -> int   how many more agents may be promoted right now (cvar, table size and
	//                   the entity slots that are really free)
	G_CROWD_PROMOTABLE = 1203,
	// ( crowdAgentRef_t *out, int max ) -> int   nearest promotable agents, nearest first
	G_CROWD_PROMOTE = 1204,
	// ( int userId, crowdAgentState_t *out ) -> qboolean   take the agent out of the crowd
	G_CROWD_DEMOTE = 1205
	// ( const crowdAgentState_t *state ) -> qboolean   give a promoted agent back

} gameImport_t;

/* Crowd promotion records (see G_CROWD_*). Fixed layout, no pointers. */
typedef struct {
	int   userId;
	float origin[3];
} crowdAgentRef_t;

typedef struct {
	int   userId;
	float origin[3];
	float velocity[2];
	float goal[2];
	float goalSpeed;
} crowdAgentState_t;


//
// functions exported by the game subsystem
//
typedef enum {
	GAME_INIT,	// ( int levelTime, int randomSeed, int restart );
	// init and shutdown will be called every single level
	// The game should call G_GET_ENTITY_TOKEN to parse through all the
	// entity configuration text and spawn gentities.

	GAME_SHUTDOWN,	// ( int restart );

	GAME_CLIENT_CONNECT,	// ( int clientNum, qboolean firstTime, qboolean isBot );
	// return NULL if the client is allowed to connect, otherwise return
	// a text string with the reason for denial

	GAME_CLIENT_BEGIN,				// ( int clientNum ) -> restored local simulation time, or 0

	GAME_CLIENT_USERINFO_CHANGED,	// ( int clientNum );

	GAME_CLIENT_DISCONNECT,			// ( int clientNum );

	GAME_CLIENT_COMMAND,			// ( int clientNum );

	GAME_CLIENT_THINK,				// ( int clientNum );

	GAME_RUN_FRAME,					// ( int levelTime );

	GAME_CONSOLE_COMMAND,			// ( void );
	// ConsoleCommand will be called when a command has been issued
	// that is not recognized as a builtin function.
	// The game can issue trap_argc() / trap_argv() commands to get the command
	// and parameters.  Return qfalse if the game doesn't recognize it as a command.

	BOTAI_START_FRAME,				// ( int time );

	GAME_EXPORT_LAST
} gameExport_t;

#endif
