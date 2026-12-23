// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// qcommon.h -- definitions common between client and server, but not game.or ref modules
#ifndef _QCOMMON_H_
#define _QCOMMON_H_

#include <sys/types.h>
#include <setjmp.h>
#include "cm_public.h"
#include "q_feats.h"
#include "wired/core/vfs/fs_alias.h"
#include "wired/core/time/time.h"   /* Sys_NanoTime, Sys_Microseconds, Sys_Milliseconds,
                                       Com_RealTime, Com_RealTimeMs, Com_FormatTimestamp */

//Ignore __attribute__ on non-gcc/clang platforms
#if !defined(__GNUC__) && !defined(__clang__)
#ifndef __attribute__
#define __attribute__(x)
#endif
#endif

/* C99 defines __func__ */
#if __STDC_VERSION__ < 199901L
#if __GNUC__ >= 2
#define __func__ __FUNCTION__
#else
#define __func__ "(unknown)"
#endif
#endif

#if defined (_WIN32) || defined(__linux__)
#define USE_AFFINITY_MASK
#endif

// stringify macro
#define XSTRING(x)	STRING(x)
#define STRING(x)	#x

#define DELAY_WRITECONFIG

//============================================================================

//
// msg.c
//
typedef struct {
	qboolean	allowoverflow;	// if false, do a Com_Error
	qboolean	overflowed;		// set to true if the buffer size failed (with allowoverflow set)
	qboolean	oob;			// raw out-of-band operation, no static huffman encoding/decoding
	byte	*data;
	int		maxsize;
	int		maxbits;			// maxsize in bits, for overflow checks
	int		cursize;
	int		readcount;
	int		bit;				// for bitwise reads and writes
} msg_t;

void MSG_Init( msg_t *buf, byte *data, int length );
void MSG_InitOOB( msg_t *buf, byte *data, int length );
void MSG_Clear( msg_t *buf );
void MSG_WriteData( msg_t *buf, const void *data, int length );
void MSG_Bitstream( msg_t *buf );

// TTimo
// copy a msg_t in case we need to store it as is for a bit
// (as I needed this to keep an msg_t from a static var for later use)
// sets data buffer as MSG_Init does prior to do the copy
void MSG_Copy(msg_t *buf, byte *data, int length, const msg_t *src);

struct usercmd_s;
struct entityState_s;
struct playerState_s;

void MSG_WriteBits( msg_t *msg, int value, int bits );

void MSG_WriteChar (msg_t *sb, int c);
void MSG_WriteByte (msg_t *sb, int c);
void MSG_WriteShort (msg_t *sb, int c);
void MSG_WriteLong (msg_t *sb, int c);
void MSG_WriteFloat (msg_t *sb, float f);
void MSG_WriteString (msg_t *sb, const char *s);
void MSG_WriteBigString (msg_t *sb, const char *s);
void MSG_WriteAngle16 (msg_t *sb, float f);
int MSG_HashKey(const char *string, int maxlen);

void	MSG_BeginReading (msg_t *sb);
void	MSG_BeginReadingOOB(msg_t *sb);

int		MSG_ReadChar (msg_t *sb);
int		MSG_ReadByte (msg_t *sb);
int		MSG_ReadShort (msg_t *sb);
int		MSG_ReadLong (msg_t *sb);
float	MSG_ReadFloat (msg_t *sb);
const char *MSG_ReadString (msg_t *sb);
const char *MSG_ReadBigString (msg_t *sb);
const char *MSG_ReadStringLine (msg_t *sb);
float MSG_ReadAngle16 (msg_t *sb);
void  MSG_ReadData(msg_t *sb, void *buffer, int size);
int   MSG_ReadEntitynum(msg_t *sb);

void MSG_WriteDeltaUsercmdKey( msg_t *msg, int key, const usercmd_t *from, const usercmd_t *to );
void MSG_ReadDeltaUsercmdKey( msg_t *msg, int key, const usercmd_t *from, usercmd_t *to );

void MSG_WriteDeltaEntity( msg_t *msg, const entityState_t *from, const entityState_t *to, qboolean force );
void MSG_ReadDeltaEntity( msg_t *msg, const entityState_t *from, entityState_t *to, int number );

void MSG_WriteDeltaPlayerstate( msg_t *msg, const playerState_t *from, const playerState_t *to );
void MSG_ReadDeltaPlayerstate( msg_t *msg, const playerState_t *from, playerState_t *to );

void MSG_ReportChangeVectors_f( void );

//============================================================================

/*
==============================================================

NET

==============================================================
*/
// FEAT_IPV6 is defined in q_feats.h

#define NET_ENABLEV4            0x01
#define NET_ENABLEV6            0x02
// if this flag is set, always attempt ipv6 connections instead of ipv4 if a v6 address is found.
#define NET_PRIOV6              0x04
// disables ipv6 multicast support if set.
#define NET_DISABLEMCAST        0x08


#define	PACKET_BACKUP	32	// number of old messages that must be kept on client and
							// server for delta compression and ping estimation
#define	PACKET_MASK		(PACKET_BACKUP-1)

#define	MAX_PACKET_USERCMDS		32		// max number of usercmd_t in a packet

#define	MAX_SNAPSHOT_ENTITIES	512

#define	PORT_ANY			-1

#define	MAX_RELIABLE_COMMANDS	64			// max string commands buffered for restransmit

typedef enum {
	NA_BAD = 0,					// an address lookup failed
	NA_BOT,
	NA_LOOPBACK,
	NA_BROADCAST,
	NA_IP,
	NA_QUIC,					// QUIC/WebTransport game transport (IPv4 endpoint)
#if FEAT_IPV6
	NA_IP6,
	NA_MULTICAST6,
	NA_QUIC6,					// QUIC/WebTransport game transport (IPv6 endpoint)
#endif
	NA_UNSPEC
} netadrtype_t;

// Address-type helpers — avoid scattered type == NA_IP || type == NA_QUIC chains
#define NET_IS_IPV4(t)      ((t) == NA_IP  || (t) == NA_QUIC)
#if FEAT_IPV6
# define NET_IS_QUIC(t)     ((t) == NA_QUIC || (t) == NA_QUIC6)
# define NET_IS_IPV6(t)     ((t) == NA_IP6 || (t) == NA_QUIC6)
#else
# define NET_IS_QUIC(t)     ((t) == NA_QUIC)
# define NET_IS_IPV6(t)     0
#endif


typedef enum {
	NS_CLIENT,
	NS_SERVER
} netsrc_t;


#define NET_ADDRSTRMAXLEN 64	// IPv6/WiredNet address, optional scheme and port, including trailing '\0'

typedef struct {
	netadrtype_t	type;
	union {
		byte	_4[4];
#if FEAT_IPV6
		byte	_6[16];
#endif
	} ipv;
	uint16_t	port;
#if FEAT_IPV6
	uint32_t	scope_id;	// Needed for IPv6 link-local addresses
#endif
} netadr_t;

void		NET_Init( void );
void		NET_Shutdown( void );
void		NET_FlushPacketQueue( int time_diff );
void		NET_QueuePacket( netsrc_t sock, int length, const void *data, const netadr_t *to, int offset );
void		NET_SendPacket( netsrc_t sock, int length, const void *data, const netadr_t *to );
void		QDECL NET_OutOfBandPrint( netsrc_t net_socket, const netadr_t *adr, const char *format, ...) __attribute__ ((format (printf, 3, 4)));

// Last sendto error — clear-before-send contract (see net_ip.c)
void		NET_ClearLastSendError( void );
qboolean	NET_HasLastSendError( void );
const char	*NET_LastSendError( void );
void		NET_OutOfBandCompress( netsrc_t sock, const netadr_t *adr, const byte *data, int len );

qboolean	NET_CompareAdr( const netadr_t *a, const netadr_t *b );
qboolean	NET_CompareBaseAdrMask( const netadr_t *a, const netadr_t *b, unsigned int netmask );
qboolean	NET_CompareBaseAdr( const netadr_t *a, const netadr_t *b );
qboolean	NET_IsLocalAddress( const netadr_t *adr );
const char	*NET_AdrToString( const netadr_t *a );
const char	*NET_AdrToStringwPort( const netadr_t *a );
int         NET_StringToAdr( const char *s, netadr_t *a, netadrtype_t family );
#ifndef HEADLESS
qboolean	NET_GetLoopPacket( netsrc_t sock, netadr_t *net_from, msg_t *net_message );
#endif
#if FEAT_IPV6
void		NET_JoinMulticast6( void );
void		NET_LeaveMulticast6( void );
#endif
qboolean	NET_Sleep( int timeout );

#define	MAX_PACKETLEN	1400	// max size of a network packet

#define	MAX_MSGLEN		16384	// max length of a message, which may
								// be fragmented into multiple packets

#define	MAX_MSGLEN_BUF	(MAX_MSGLEN+8)	// real buffer size that we need to allocate
										// to safely handle overflows

#define MAX_DOWNLOAD_WINDOW		48	// ACK window of 48 download chunks. Cannot set this higher, or clients
						// will overflow the reliable commands buffer
#define MAX_DOWNLOAD_BLKSIZE		1024	// 896 byte block chunks

#define NETCHAN_GENCHECKSUM(challenge, sequence) ((challenge) ^ ((sequence) * (challenge)))

/*
Netchan handles packet fragmentation and out of order / duplicate suppression
*/

/* netchan_t retains only the address/sequence fields still
 * referenced by QUIC-path code.  All netchan protocol logic (fragmentation,
 * OOB sequencing, rate-limit fields) is removed with net_chan.c. */
typedef struct {
	netadr_t	remoteAddress;
	int			outgoingSequence;
	int			incomingSequence;
	qboolean	isLANAddress;
} netchan_t;


/*
==============================================================

PROTOCOL

==============================================================
*/

#define	PROTOCOL_VERSION	75

// maintain a list of compatible protocols for demo playing
// NOTE: that stuff only works with two digits protocols
extern const int demo_protocols[];

#define	UPDATE_SERVER_NAME	"update.quake3arena.com"
// override on command line, config files etc.
#ifndef MASTER_SERVER_NAME
#define MASTER_SERVER_NAME	"master.quake3arena.com"
#endif
// AUTHORIZE_SERVER_NAME / PORT_AUTHORIZE removed.
// Wired never contacts authorize.quake3arena.com — see CL_RequestAuthorization
// removal in cl_main.c and SV_AuthorizeIpPacket removal in sv_client.c.

#define	PORT_MASTER			27950
#define	PORT_UPDATE			27951
#define	PORT_SERVER			27960
#define	NUM_SERVER_PORTS	4		// broadcast scan this many ports after
									// PORT_SERVER so a single machine can
									// run multiple servers


// the svc_strings[] array in cl_parse.c should mirror this
//
// server to client
//
enum svc_ops_e {
	svc_bad,
	svc_nop,
	svc_gamestate,
	svc_configstring,			// [short] [string] only in gamestate messages
	svc_baseline,				// only in gamestate messages
	svc_serverCommand,			// [string] to be executed by client game module
	svc_download,				// [short] size [size bytes]
	svc_snapshot,
	svc_EOF,

	// new commands, supported only by modern protocol but not legacy
	svc_voipSpeex,     // not wrapped in USE_VOIP, so this value is reserved.
	svc_voipOpus,      //

	// The crowd channel (capacity roadmap Phase 4): [short] length [length bytes],
	// one WiredCrowdNet packet. Appended after the existing opcodes so every value
	// that was already in use keeps its number; a server only sends it while a
	// crowd exists.
	svc_crowd,
};


//
// client to server
//
enum clc_ops_e {
	clc_bad,
	clc_nop,
	clc_move,				// [[usercmd_t]
	clc_moveNoDelta,		// [[usercmd_t]
	clc_clientCommand,		// [string] message
	clc_EOF,

	// new commands, supported only by modern protocol but not legacy
	clc_voipSpeex,   // not wrapped in USE_VOIP, so this value is reserved.
	clc_voipOpus,    //
};

/*
==============================================================

VIRTUAL MACHINE

==============================================================
*/
typedef struct vm_s vm_t;

typedef enum {
	VMI_NATIVE     = 0,   // native shared library (.dll/.dylib/.so)
	VMI_BYTECODE   = 1,   // WASM interpreter (WAMR classic interp / fast interp)
	VMI_COMPILED   = 2,   // WASM AOT/JIT (WAMR AOT)
} vmInterpret_t;

typedef enum {
	TRAP_MEMSET = 100,
	TRAP_MEMCPY,
	TRAP_STRNCPY,
	TRAP_SIN,
	TRAP_COS,
	TRAP_ATAN2,
	TRAP_SQRT,
} sharedTraps_t;

typedef enum {
	VM_BAD = -1,
	VM_GAME = 0,
	VM_CGAME,
	VM_COUNT
} vmIndex_t;

// we don't need more than 4 arguments (counting callnum) for vmMain, at least in Vanilla Quake3
#define MAX_VMMAIN_CALL_ARGS 4

typedef intptr_t (QDECL *vmMainFunc_t)( int command, int arg0, int arg1, int arg2 );

typedef intptr_t (*syscall_t)( intptr_t *parms );
typedef intptr_t (QDECL *dllSyscall_t)( intptr_t callNum, ... );
typedef void (QDECL *dllEntry_t)( dllSyscall_t syscallptr );

void	VM_Init( void );
// owner: an engine-owned, opaque app-instance token (pointer identity only).
// Guards the dedup slot (a live slot returned to a different owner is a
// lifecycle bug). Single-app passes one fixed sentinel. NEVER clc.clientNum.
// cgameInstance: per-app cgame VM slot (in-process-queue L7). Selects
// vmTable_cgame[cgameInstance] for VM_CGAME; ignored for VM_GAME (pass 0).
vm_t	*VM_Create( vmIndex_t index, int cgameInstance, void *owner, syscall_t systemCalls, dllSyscall_t dllSyscalls, vmInterpret_t interpret );

void	VM_Free( vm_t *vm );

// VM teardown callbacks: each upper tier registers a cleanup (keyed on its own
// `owner` token) at VM-create / cgame-init time; VM_Free invokes them in reverse
// registration order, after the backend teardown and before the VM struct is
// wiped. Lets a pure VM_Free free everything the VM accreted without the caller
// driving the cleanup order, and keeps qcommon from calling client/UI cleanup
// directly — the resource owner supplies its own teardown function pointer. The
// callback gets `owner` (NOT the vm_t, which may be mid-teardown) and must be
// synchronous + free of VM syscalls / VM re-entry. Silently no-ops past the
// per-VM slot cap.
typedef void (*vmTeardownCallback_t)( void *owner );
void	VM_RegisterTeardownCallback( vm_t *vm, void *owner, vmTeardownCallback_t cleanup );

void	VM_Forced_Unload_Start(void);
void	VM_Forced_Unload_Done(void);
qboolean VM_ResetCGameInstance( vm_t *vm );
vm_t	*VM_Restart( vm_t *vm );

// Physical load-path of a loaded module (VM_GAME / primary VM_CGAME), captured
// engine-side at load time — for the sysinfo "loaded-from" diagnostic. Returns
// "" when the slot is not loaded. Native → the loose OS DLL path; WASM → the
// loose OS path or "<pak> :: <qpath>" when served from a pak.
const char *VM_LoadPath( vmIndex_t index );

// The cgame VM whose vmMain is currently executing (per-app syscall routing).
// Re-entrant: saved/restored on the C stack per VM_Call, NOT a bare global. Set
// on BOTH backends — the native branch wraps vm->entryPoint, the WASM branch
// wraps VM_CallWasm — so the cgame syscall handler can resolve which app's VM it
// serves regardless of interpreter. Dormant (== the single VM) in single-app.
vm_t	*VM_ActiveNativeVM( void );

// The per-app cgame slot index a VM was created for (clientApps[] slot); lets a
// syscall handler map VM_ActiveNativeVM() to its owning app. 0 for the game VM.
int	VM_CgameInstance( vm_t *vm );

intptr_t	QDECL VM_Call( vm_t *vm, int nargs, int callNum, ... );

void	VM_Debug( int level );
void	VM_CheckBounds( const vm_t *vm, unsigned int address, unsigned int length );
void	VM_CheckBounds2( const vm_t *vm, unsigned int addr1, unsigned int addr2, unsigned int length );
void	VM_CheckBounds3( const vm_t *vm, unsigned int address, unsigned int count, unsigned int size );

#if 1
#define VM_CHECKBOUNDS VM_CheckBounds
#define VM_CHECKBOUNDS2 VM_CheckBounds2
#define VM_CHECKBOUNDS3 VM_CheckBounds3
#else // for performance evaluation purposes
#define VM_CHECKBOUNDS(vm,a,b)
#define VM_CHECKBOUNDS2(vm,a,b,c)
#define VM_CHECKBOUNDS3(vm,a,b,c)
#endif

void	*GVM_ArgPtr( intptr_t intValue );

#define	VMA(x) VM_ArgPtr(args[x])
static ID_INLINE float _vmf(intptr_t x)
{
	floatint_t v;
	v.i = (int)x;
	return v.f;
}
#define	VMF(x)	_vmf(args[x])


/*
==============================================================

CMD

Command text buffering and command execution

==============================================================
*/

/*

Any number of commands can be added in a frame, from several different sources.
Most commands come from either keybindings or console line input, but entire text
files can be execed.

*/

#define MAX_CMD_LINE 1024

void Cbuf_Init( void );
// allocates an initial text buffer that will grow as needed

void Cbuf_AddText( const char *text );
// Adds command text at the end of the buffer, does NOT add a final \n

void Cbuf_NestedAdd( const char *text );
// Adds nested command text at the specified position of the buffer, adds \n when needed

void Cbuf_NestedReset( void );
// Resets nested cmd offset

void Cbuf_InsertText( const char *text );
// Adds command text at the beginning of the buffer, add \n

void Cbuf_ExecuteText( cbufExec_t exec_when, const char *text );
// this can be used in place of either Cbuf_AddText or Cbuf_InsertText

void Cbuf_ExecuteTextSafe( cbufExec_t exec_when, const char *text );
// like Cbuf_ExecuteText but converts dangerous commands from EXEC_NOW to EXEC_INSERT

void Cbuf_Execute( void );
// Pulls off \n terminated lines of text from the command buffer and sends
// them through Cmd_ExecuteString.  Stops when the buffer is empty.
// Normally called once per frame, but may be explicitly invoked.
// Do not call inside a command function, or current args will be destroyed.

void Cbuf_Wait( void );
// Checks if wait command timeout remaining

void Cbuf_RegisterWaitForMapCheck( qboolean (*check)( void ) );
// Client installs a readiness predicate used by /waitForMap. Predicate returns
// qtrue when the local map is fully loaded (cls.state == CA_ACTIVE and, if a
// local server is running, svs.spawn.phase == SPAWN_IDLE).

void Cbuf_RequestWaitForMap( int maxFrames );
// Arm the /waitForMap gate with a frame-counted safety timeout. The gate
// yields Cbuf each frame until the registered check returns qtrue or the
// budget is exhausted.

//===========================================================================

/*

Command execution takes a null terminated string, breaks it into tokens,
then searches for a command or variable that matches the first token.

*/

typedef void (*xcommand_t) (void);

void	Cmd_Init( void );

void	Cmd_AddCommand( const char *cmd_name, xcommand_t function );
// called by the init functions of other parts of the program to
// register commands and functions to call for them.
// The cmd_name is referenced later, so it should not be in temp memory
// if function is NULL, the command will be forwarded to the server
// as a clc_clientCommand instead of executed locally

void	Cmd_AddCgameCommand( const char *cmd_name, const void *owner );
// Same as Cmd_AddCommand with function=NULL, but also tags the command
// as cgame-owned (with the owning cgame VM handle) so the cgame command set
// can be cleaned up on CL_ShutdownCGame without clobbering completion-only
// stubs — and, via Cmd_RemoveCgameCommandsByOwner, without clobbering another
// client app's commands.

void	Cmd_RemoveCommand( const char *cmd_name );
// Remove only the cgame commands owned by `owner` (the cgame VM handle passed
// at Cmd_AddCgameCommand). A NULL owner matches nothing.
void	Cmd_RemoveCgameCommandsByOwner( const void *owner );

qboolean Cmd_Exists( const char *cmd_name );
// returns qtrue if a command with the given name is registered

void Cmd_ForEachName( void (*callback)( const char *cmd_name, void *userdata ), void *userdata );
// iterates every registered command name and invokes the callback —
// used by the searchhelp command.

// help system (help/man/searchhelp + con_drawHelp panel)
void Help_Init( void );
qboolean wired_help_line( const char *line, const char *token, char *out, int size );
int wired_help_token( const char *line, int cursor, char *out, int size );
qboolean Help_LookupText( const char *token, char *out, int outSize );
qboolean Help_IsKnownCvar( const char *token );
qboolean Help_IsKnownCommand( const char *token );

typedef void (*completionFunc_t)( const char *args, int argNum );

typedef struct wired_cmd_binding_s {
	const char *help;
	void (*release)( struct wired_cmd_binding_s *binding );
} wired_cmd_binding_t;

wired_cmd_binding_t *wired_cmd_binding( const char *name );
void wired_cmd_publish( const char *name, xcommand_t fn, completionFunc_t complete, wired_cmd_binding_t *binding );
unsigned wired_command_revision( void );
void wired_commands_changed( void );

// don't allow VMs to remove system commands
void	Cmd_RemoveCommandSafe( const char *cmd_name );

void	Cmd_CommandCompletion( void(*callback)(const char *s) );
// callback with each valid string
void	Cmd_SetCommandCompletionFunc( const char *command, completionFunc_t complete );
completionFunc_t Cmd_GetCommandCompletionFunc( const char *command );
qboolean Cmd_CompleteArgument( const char *command, const char *args, int argNum );
void	Cmd_CompleteWriteCfgName( const char *args, int argNum );

int		Cmd_Argc( void );
void	Cmd_Clear( void );
const char	*Cmd_Argv( int arg );
void	Cmd_ArgvBuffer( int arg, char *buffer, int bufferLength );
char	*Cmd_ArgsFrom( int arg );
void	Cmd_ArgsBuffer( char *buffer, int bufferLength );
char	*Cmd_Cmd( void );
void	Cmd_Args_Sanitize( const char *separators );
// The functions that execute commands get their parameters with these
// functions. Cmd_Argv () will return an empty string, not a NULL
// if arg > argc, so string operations are always safe.

void	Cmd_TokenizeString( const char *text );
void	Cmd_TokenizeStringIgnoreQuotes( const char *text_in );
// Takes a null terminated string.  Does not need to be /n terminated.
// breaks the string up into arg tokens.

void	Cmd_ExecuteString( const char *text );
// Parses a single line of text into arguments and tries to execute it
// as if it was typed at the console

void	Cmd_SaveCmdContext( void );
void	Cmd_RestoreCmdContext( void );
// Save and restore command context for nested command execution


/*
==============================================================

CVAR

==============================================================
*/

/*

cvar_t variables are used to hold scalar or string variables that can be changed
or displayed at the console or prog code as well as accessed directly
in C code.

The user can access cvars from the console in three ways:
r_draworder			prints the current value
r_draworder 0		sets the current value to 0
set r_draworder 0	as above, but creates the cvar if not present

Cvars are restricted from having the same names as commands to keep this
interface from being ambiguous.

The are also occasionally used to communicated information between different
modules of the program.

*/

cvar_t *Cvar_Get( const char *var_name, const char *value, int flags );
// creates the variable if it doesn't exist, or returns the existing one
// if it exists, the value will not be changed, but flags will be ORed in
// that allows variables to be unarchived without needing bitflags
// if value is "", the value will not override a previously set value.

cvar_t *Cvar_GetScoped( cvarScopeId_t scopeId, const char *var_name,
	const char *value, int flags );
// Lifecycle-only registration for mod-owned cvars. A scope may adopt a
// console/config-created placeholder, but never a global or foreign registered
// cvar. Name lookup remains the existing single global hash lookup.

void	Cvar_VM_Register( vmCvar_t *vmCvar, const char *varName, const char *defaultValue, int flags, int privateFlag );
// slightly modified Cvar_Get for the interpreted modules (game/cgame VM syscall path)

void	Cvar_VM_RegisterScoped( cvarScopeId_t scopeId, vmCvar_t *vmCvar,
	const char *varName, const char *defaultValue, int flags, int privateFlag );
// scoped variant used when a VM is attached to a non-global mod lifecycle.

cvar_t *Cvar_Register( const cvarDesc_t *desc );
// single-call typed registration: name, default, description, flags, type, range,
// enum list, and callback all declared in one cvarDesc_t. Returns the cvar_t*.
// Backward-compatible: if the cvar was already created via Cvar_Get, the existing
// value is preserved; the typed fields are set on the existing entry.

void Cvar_RegisterTable( const cvarDesc_t *table, int count, cvar_t **handles );
// batch registration from a descriptor table; handles[i] receives Cvar_Register(&table[i]).
// handles may be NULL if the caller does not need the individual pointers.

qboolean wired_cvar_accessible( const vmCvar_t *handle, cvarScopeId_t preferences, cvarScopeId_t connection );
void wired_remove_cgame_command( const char *name, const void *owner );
void	Cvar_Update( vmCvar_t *vmCvar, int privateFlag );
// updates an interpreted modules' version of a cvar

void 	Cvar_Set( const char *var_name, const char *value );
// will create the variable with no flags if it doesn't exist

cvar_t	*Cvar_Set2(const char *var_name, const char *value, qboolean force);
// same as Cvar_Set, but allows more control over setting of cvar

void	Cvar_SetSafe( const char *var_name, const char *value );
// sometimes we set variables from an untrusted source: fail if flags & CVAR_PROTECTED

void	Cvar_SetLatched( const char *var_name, const char *value);
// don't set the cvar immediately

void	Cvar_SetValue( const char *var_name, float value );
void	Cvar_SetIntegerValue( const char *var_name, int value );
void	Cvar_SetValueSafe( const char *var_name, float value );
// expands value to a string and calls Cvar_Set/Cvar_SetSafe

float	Cvar_VariableValue( const char *var_name );
int		Cvar_VariableIntegerValue( const char *var_name );
// returns 0 if not defined or non numeric

const char *Cvar_VariableString( const char *var_name );
void	Cvar_VariableStringBuffer( const char *var_name, char *buffer, int bufsize );
void	Cvar_VariableStringBufferSafe( const char *var_name, char *buffer, int bufsize, int flag );
// returns an empty string if not defined

void	Cvar_LatchedVariableStringBuffer( const char *var_name, char *buffer, int bufsize );
void	Cvar_DefaultVariableStringBuffer( const char *var_name, char *buffer, int bufsize );
// returns latched/default value into buffer, or empty string if not defined

void	Cvar_SetDefault( const char *var_name, const char *value );
// updates the default (reset) value of an existing cvar

unsigned Cvar_Flags( const char *var_name );
// returns CVAR_NONEXISTENT if cvar doesn't exist or the flags of that particular CVAR.

void	Cvar_CommandCompletion( void(*callback)(const char *s) );
// callback with each valid string

void 	Cvar_Reset( const char *var_name );
void 	Cvar_ForceReset(const char *var_name);

unsigned Cvar_UnsetScope( cvarScopeId_t scopeId );
// Removes every cvar owned by scopeId in one lifecycle sweep. Call only after
// the owning VM/script modules have detached; scope 0 is rejected.

void	Cvar_CheatsWereDisabled( void );
// reset all testing vars to a safe value

qboolean Cvar_Command( void );
// called by Cmd_ExecuteString when Cmd_Argv(0) doesn't match a known
// command.  Returns true if the command was a variable reference that
// was handled. (print or change)

void 	Cvar_WriteVariables( fileHandle_t f, qboolean writeAll );
// writes lines containing "set variable value" for all variables
// with the archive flag set to true. When writeAll is qtrue every CVar
// is written (used by "writeconfig -f").

void wired_server_override( const char *name, const char *value );
void wired_server_restore_overrides( void );
cvar_t *Cvar_FindVarPublic( const char *var_name );
// public wrapper around the internal Cvar_FindVar hash lookup — used by
// the help system.  Returns NULL if not found.

void Cvar_ForEach( void (*callback)( cvar_t *var, void *userdata ), void *userdata );
// iterates every registered cvar and invokes the callback — used by
// the searchhelp command.

void	Cvar_Init( void );

const char *Cvar_InfoString( int bit, qboolean *truncated );
const char *Cvar_InfoString_Big( int bit, qboolean *truncated );
// returns an info string containing all the cvars that have the given bit set
// in their flags ( CVAR_USERINFO, CVAR_SERVERINFO, CVAR_SYSTEMINFO, etc )
void	Cvar_InfoStringBuffer( int bit, char *buff, int buffsize );
void	Cvar_CheckRange( cvar_t *cv, const char *minVal, const char *maxVal, cvarValidator_t type );
void	Cvar_SetDescription( cvar_t *var, const char *var_description );
void	Cvar_SetDescription2( const char *var_name, const char *var_description );

void	Cvar_SetGroup( cvar_t *var, cvarGroup_t group );
int		Cvar_CheckGroup( cvarGroup_t group );
void	Cvar_ResetGroup( cvarGroup_t group, qboolean resetModifiedFlags );

void	Cvar_Restart( qboolean unsetVM );

void	Cvar_CompleteCvarName( const char *args, int argNum );

extern	int			cvar_modifiedFlags;
// whenever a cvar is modifed, its flags will be OR'd into this, so
// a single check can determine if any CVAR_USERINFO, CVAR_SERVERINFO,
// etc, variables have been modified since the last check.  The bit
// can then be cleared to allow another change detection.

unsigned int crc32_buffer( const byte *buf, unsigned int len );

/*
==============================================================

FILESYSTEM

No stdio calls should be used by any part of the game, because
we need to deal with all sorts of directory and separator char
issues.
==============================================================
*/

// referenced flags
// these are in loop specific order so don't change the order
#define FS_GENERAL_REF	0x01
#define FS_UI_REF		0x02
#define FS_CGAME_REF	0x04

typedef enum {
	H_SYSTEM,
	H_QAGAME,
	H_CGAME
} handleOwner_t;

#define FS_MATCH_EXTERN    (1<<0)
#define FS_MATCH_PURE      (1<<1)
#define FS_MATCH_UNPURE    (1<<2)
#define FS_MATCH_STICK     (1<<3)
#define FS_MATCH_SUBDIRS   (1<<4)
#define FS_MATCH_PAKS      (FS_MATCH_PURE | FS_MATCH_UNPURE)
#define FS_MATCH_ANY       (FS_MATCH_EXTERN | FS_MATCH_PURE | FS_MATCH_UNPURE)

#define FS_MAX_SUBDIRS		8 /* should be enough for practical use with FS_MATCH_SUBDIRS */

#define	MAX_FILE_HANDLES	64
#define	FS_INVALID_HANDLE	0

#define	MAX_FOUND_FILES		0x5000

#ifdef HEADLESS
#define WIRED_CONFIG_CFG "config_headless.cfg"
#define CONSOLE_HISTORY_FILE "history_headless"
#else
#define WIRED_CONFIG_CFG "config.cfg"
#define CONSOLE_HISTORY_FILE "history"
#endif

typedef	time_t fileTime_t;
typedef	off_t  fileOffset_t;

// file entry in a pack archive (PK3 or SW3Z)
typedef struct fileInPack_s {
	char					*name;		// name of the file
	unsigned long			pos;		// file info position in zip
	unsigned long			size;		// file size
	uint32_t				crc;		// content checksum as the archive stores it (pk3 CRC-32, sw3z CRC-32C)
	struct	fileInPack_s*	next;		// next file in the hash
} fileInPack_t;

qboolean FS_Initialized( void );

typedef enum {
	FS_RESOURCE_SOURCE_LOOSE = 0,
	FS_RESOURCE_SOURCE_PK3,
	FS_RESOURCE_SOURCE_SW3Z
} fsResourceSourceKind_t;

typedef struct {
	char canonicalPath[MAX_VFS_PATH];
	uint64_t sourceId;
	uint64_t size;
	unsigned fsGeneration;
	fsResourceSourceKind_t sourceKind;
} fsResolvedResource_t;

typedef uint32_t fsMountScopeId_t;
#define FS_MOUNT_SCOPE_GLOBAL ((fsMountScopeId_t)0u)

typedef enum {
	FS_MOUNT_ROLE_GLOBAL = 0,
	FS_MOUNT_ROLE_RUNTIME,
	FS_MOUNT_ROLE_TOOLCHAIN,
	FS_MOUNT_ROLE_SERVER,
	FS_MOUNT_ROLE_CLIENT,
	FS_MOUNT_ROLE_SHARED,
	FS_MOUNT_ROLE_COSMETIC
} fsMountRole_t;

typedef enum {
	FS_MOUNT_OK = 0,
	FS_MOUNT_INVALID_ARGUMENT,
	FS_MOUNT_SCOPE_ALREADY_EXISTS,
	FS_MOUNT_SCOPE_NOT_FOUND,
	FS_MOUNT_SCOPE_BUSY,
	FS_MOUNT_LIFECYCLE_UNAVAILABLE,
	FS_MOUNT_ALIAS_RELOAD_FAILED
} fsMountResult_t;

/* A scope policy can only narrow the process-global pure policy. The checksum
 * array is copied during the lifecycle call and may be released on return. */
typedef struct {
	const int *approvedChecksums;
	size_t approvedChecksumCount;
	qboolean denyLoose;
} fsMountPurePolicy_t;

typedef struct {
	const char *archivePath;
	const char *sha256;
	uint64_t size;
	fsMountRole_t role;
	qboolean clientApproved;
} fsMountPackageReceipt_t;

/* Resolve aliases and searchpath precedence before a file-backed resource
 * registry hashes its key. This does not open a mutable file cursor. */
qboolean FS_ResolveResource( const char *qpath, fsResolvedResource_t *out );

/* Application reads select one mounted client scope. The profile key is
 * generated by the host and survives reconnect, never supplied by the VM. */
typedef struct {
	fsMountScopeId_t scope;
	int slot;
	uint64_t profile;
} wired_app_fs_t;
qboolean wired_fs_app_bind( wired_app_fs_t app );
int wired_fs_app_open( wired_app_fs_t app, const char *path, fileHandle_t *file, fsMode_t mode );
qboolean wired_fs_app_owns( wired_app_fs_t app, fileHandle_t file );
qboolean wired_fs_app_resolve( wired_app_fs_t app, const char *path, fsResolvedResource_t *out );
unsigned wired_fs_live_handles( fsMountScopeId_t scope );
vm_t *wired_vm_candidate( vm_t *current, fsMountScopeId_t scope );
void wired_vm_finish_candidate( vm_t *current, qboolean publish );
int wired_fs_manifest_open( fsMountScopeId_t scope, const char *path, fileHandle_t *file );
qboolean wired_fs_scope_aliases( fsMountScopeId_t scope, wired_fs_alias_pair_t *pairs, size_t *count );

/* Transactional catalog publication used by the trusted Lua manifest loader. */
qboolean FS_InstallFileAliases( const wired_fs_alias_pair_t *pairs,
	size_t pairCount, char *error, size_t errorSize );
void FS_ClearFileAliases( void );
unsigned FS_FileAliasGeneration( void );

/* Lifecycle-bound scoped mutation. Callers must use a non-global scope and
 * perform registration/retirement outside the frame hot path. Unmount and
 * changed receipt/policy publication are fail-closed while the scope owns an
 * open file handle; exact immutable receipt/policy replay is a read-only,
 * idempotent operation and is therefore legal during a map transition. */
fsMountResult_t wired_fs_mount_private( const char *path, const char *dir, fsMountScopeId_t scope );
fsMountResult_t FS_MountLayer( const char *path, const char *dir,
	fsMountScopeId_t scopeId, fsMountRole_t role );
fsMountResult_t FS_UnmountScope( fsMountScopeId_t scopeId,
	unsigned *outLiveHandleCount );
fsMountResult_t FS_SetScopePurePolicy( fsMountScopeId_t scopeId,
	const fsMountPurePolicy_t *policy, unsigned *outLiveHandleCount );
qboolean FS_ApplyScopePackageReceipts( fsMountScopeId_t scopeId,
	const fsMountPackageReceipt_t *receipts, size_t receiptCount,
	int *approvedChecksums, size_t approvedCapacity, size_t *outApprovedCount,
	size_t *outScopedArchiveCount, char *error, size_t errorSize );
qboolean FS_ApplyGlobalPackageReceipts( const fsMountPackageReceipt_t *receipts,
	size_t receiptCount, char *error, size_t errorSize );
/* Apply a server-provided pure checksum feed without rebuilding the VFS.
 * This is a lifecycle operation owned by the focused connection; it updates
 * already-mounted archives in one bounded searchpath sweep. */
void FS_SetPureChecksumFeed( int checksumFeed );

void	FS_InitFilesystem ( void );
void	FS_Shutdown( qboolean closemfp );

qboolean	FS_ConditionalRestart( int checksumFeed, qboolean clientRestart );

void	FS_Restart( int checksumFeed );
// shutdown and restart the filesystem so changes to fs_gamedir can take effect

void	FS_Reload( void );

char	**FS_ListFiles( const char *directory, const char *extension, int *numfiles );
// directory should not have either a leading or trailing /
// if extension is "/", only subdirectories will be returned
// the returned files will not include any directories or /

char	**FS_ListDirectories( const char *path, int *numDirs );
// Returns immediate subdirectory names under path, merged across all backends.
// Works correctly with archive formats (pk3/sw3z) that store no directory
// entries — subdirectories are inferred from stored file paths.
// Caller frees via FS_FreeFileList.

void	FS_FreeFileList( char **list );

qboolean FS_FileExists( const char *file );

char   *FS_BuildOSPath( const char *base, const char *game, const char *qpath );

qboolean FS_CompareZipChecksum( const char *zipfile );
int		FS_GetZipChecksum( const char *zipfile );

int		FS_LoadStack( void );

int		FS_GetFileList(  const char *path, const char *extension, char *listbuf, int bufsize );

fileHandle_t	FS_FOpenFileWrite( const char *qpath );
fileHandle_t	FS_FOpenFileAppend( const char *filename );
// will properly create any needed paths and deal with separator character issues

qboolean FS_ResetReadOnlyAttribute( const char *filename );

qboolean FS_SV_FileExists( const char *file );

fileHandle_t FS_FOpenAbsoluteWrite( const char *ospath, qboolean append );
fileHandle_t FS_SV_FOpenFileWrite( const char *filename );
fileHandle_t FS_SV_FOpenFileAppend( const char *filename );
int		FS_SV_FOpenFileRead( const char *filename, fileHandle_t *fp );
void	FS_SV_Rename( const char *from, const char *to );
int		FS_FOpenFileRead( const char *qpath, fileHandle_t *file, qboolean uniqueFILE );
// if uniqueFILE is true, then a new FILE will be fopened even if the file
// is found in an already open pak file.  If uniqueFILE is false, you must call
// FS_FCloseFile instead of fclose, otherwise the pak FILE would be improperly closed
// It is generally safe to always set uniqueFILE to true, because the majority of
// file IO goes through FS_ReadFile, which Does The Right Thing already.

void FS_TouchFileInPak( const char *filename );

void FS_BypassPure( void );
void FS_RestorePure( void );

int FS_Home_FOpenFileRead( const char *filename, fileHandle_t *file );

qboolean FS_FileIsInPAK( const char *filename, int *pChecksum, char *pakName );
// returns qtrue if a file is in the PAK file, otherwise qfalse

int		FS_PakIndexForHandle( fileHandle_t f );

// returns pak index or -1 if file is not in pak
extern int fs_lastPakIndex;

extern qboolean fs_reordered;

// Tool-mode opt-out: when set qtrue before FS_InitFilesystem (only the
// extract-meta tool does this today), FS_Restart skips its
// "Couldn't load default.cfg" fatal check. Tools that bring up the FS
// purely to enumerate files / parse BSPs don't need a base config.
extern qboolean fs_skipExecDefaults;

int		FS_Write( const void *buffer, int len, fileHandle_t f );

int		FS_Read( void *buffer, int len, fileHandle_t f );
// properly handles partial reads and reads from other dlls

void	FS_FCloseFile( fileHandle_t f );
// note: you can't just fclose from another DLL, due to MS libc issues

int		FS_ReadFile( const char *qpath, void **buffer );
// returns the length of the file
// a null buffer will just return the file length without loading
// as a quick check for existence. -1 length == not present
// A 0 byte will always be appended at the end, so string ops are safe.
// the buffer should be considered read-only, because it may be cached
// for other uses.

void	FS_ForceFlush( fileHandle_t f );
// forces flush on files we're writing to.

void	FS_FreeFile( void *buffer );
// frees the memory returned by FS_ReadFile

void	FS_WriteFile( const char *qpath, const void *buffer, int size );
// writes a complete file, creating any subdirectories needed

int		FS_filelength( fileHandle_t f );
// doesn't work for files that are opened from a pack file

int		FS_FTell( fileHandle_t f );
// where are we?

void	FS_Flush( fileHandle_t f );

void 	QDECL FS_Printf( fileHandle_t f, const char *fmt, ... ) __attribute__ ((format (printf, 2, 3)));
// like fprintf

int		FS_FOpenFileByMode( const char *qpath, fileHandle_t *f, fsMode_t mode );
// opens a file for reading, writing, or appending depending on the value of mode

int		FS_Seek( fileHandle_t f, long offset, fsOrigin_t origin );
// seek on a file

qboolean FS_FilenameCompare( const char *s1, const char *s2 );

const char *FS_LoadedPakNames( void );
const char *FS_LoadedPakChecksums( qboolean *overflowed );
const char *FS_LoadedPakChecksumsForRole( fsMountRole_t consumer,
	qboolean *overflowed );
// Returns a space separated string containing the checksums of all loaded pk3 files.
// Servers with sv_pure set will get this string and pass it to clients.

qboolean FS_ExcludeReference( void );
const char *FS_ReferencedPakNames( void );
const char *FS_ReferencedPakChecksums( void );
const char *FS_ReferencedPakPureChecksums( int maxlen );
// Returns a space separated string containing the checksums of all loaded
// AND referenced pk3 files. Servers with sv_pure set will get this string
// back from clients for pure validation

void FS_ClearPakReferences( int flags );
// clears referenced booleans on loaded pk3s

void FS_PureServerSetReferencedPaks( const char *pakSums, const char *pakNames );
void FS_PureServerSetLoadedPaks( const char *pakSums, const char *pakNames );
// If the string is empty, all data sources will be allowed.
// If not empty, only pk3 files that match one of the space
// separated checksums will be checked for files, with the
// sole exception of .cfg files.

qboolean FS_IsPureChecksum( int sum );

qboolean FS_InvalidGameDir( const char *gamedir );
qboolean FS_isProprietary( const char *pak );
qboolean FS_ComparePaks( char *neededpaks, int len, qboolean dlstring );

void FS_Rename( const char *from, const char *to );
#ifdef _WIN32
qboolean wired_win_replace_file( const char *src, const char *dest );
#endif
qboolean wired_fs_publish( const char *path, const void *data, size_t bytes );

void FS_Remove( const char *osPath );
void FS_HomeRemove( const char *homePath );

void	FS_FilenameCompletion( const char *dir, const char *ext, qboolean stripExt, void(*callback)(const char *s), int flags );

int FS_VM_OpenFile( const char *qpath, fileHandle_t *f, fsMode_t mode, handleOwner_t owner );
int FS_VM_ReadFile( void *buffer, int len, fileHandle_t f, handleOwner_t owner );
void FS_VM_WriteFile( void *buffer, int len, fileHandle_t f, handleOwner_t owner );
int FS_VM_SeekFile( fileHandle_t f, long offset, fsOrigin_t origin, handleOwner_t owner );
void FS_VM_CloseFile( fileHandle_t f, handleOwner_t owner );
// appSlot scopes the close to one client app for the shared H_CGAME key
// (multi-app); pass 0 for H_QAGAME / H_SYSTEM / single-app (byte-identical).
void FS_VM_CloseFiles( handleOwner_t owner, int appSlot );

const char *FS_GetCurrentGameDir( void );
#if defined(HEADLESS) || defined(__EMSCRIPTEN__)
static ID_INLINE qboolean wired_system_only( void ) { return qfalse; }
#else
qboolean wired_system_only( void );
#endif

const char *FS_GetHomePath( void );

/* Install-tree accessors. The platform branch lives inside each body so
 * call sites stay platform-agnostic. Return values are static buffers per
 * accessor — caller must NOT cache the pointer across calls; copy if needed.
 *
 *   FS_GetInstallPath()          fs_installpath verbatim. The install root.
 *                                  macOS: <something>/q3now.app
 *                                  Linux/Windows: directory containing the
 *                                  engine binary.
 *
 *   FS_GetInstallBinaryPath()    Where engine + plug-in dylibs/DLLs live.
 *                                  macOS: <basepath>/Contents/MacOS
 *                                  Linux/Windows: <basepath>
 *
 *   FS_GetInstallResourcePath()  Where data files (paks) live.
 *                                  macOS: <basepath>/Contents/Resources
 *                                  Linux/Windows: <basepath>
 */
const char *FS_GetInstallPath( void );
const char *FS_GetInstallBinaryPath( void );
const char *FS_GetInstallResourcePath( void );

qboolean FS_StripExt( char *filename, const char *ext );
qboolean FS_AllowedExtension( const char *fileName, qboolean allowPk3s, const char **ext );

// outPath (may be NULL): on success receives the exact OS path the library was
// loaded from (the winning FS_BuildOSPath result), so callers can report module
// provenance. Captured at the success point (FS_BuildOSPath returns a rotating
// static buffer — see files.c). Non-provenance callers pass NULL.
void *FS_LoadLibrary( const char *name, char *outPath, int outLen );

// Describes where an OPEN file handle was sourced from, for diagnostics. If the
// handle is backed by a pak, writes "<pak-os-path> :: <internal-qpath>"; for a
// loose file, re-resolves and writes the loose OS path. `out` gets "" if the
// handle is invalid. Must be called while the handle is still open.
void FS_DescribeHandleSource( fileHandle_t f, char *out, int outLen );

typedef qboolean ( *fnamecallback_f )( const char *filename, int length );

void FS_SetFilenameCallback( fnamecallback_f func );

char *FS_CopyString( const char *in );


// AVI pipes

fileHandle_t FS_PipeOpenWrite( const char *cmd, const char *filename );
void FS_PipeClose( fileHandle_t f );


/*
==============================================================

Edit fields and command line history/completion

==============================================================
*/

#define	MAX_EDIT_LINE 512
#if MAX_EDIT_LINE > MAX_CMD_LINE
#error "MAX_EDIT_LINE > MAX_CMD_LINE"
#endif
typedef struct {
	int		cursor;
	int		scroll;
	int		widthInChars;
	char	buffer[MAX_EDIT_LINE];
	/* cycling auto-completion (con_completionStyle 1) */
	int		acOffset;	/* offset may be zero for a bare command. acLength marks an active cycle. */
	int		acLength;	/* length of the active completion, zero when inactive */
	int		acMatchIndex;	/* current match index used by cycling tab */
	/* Text selection: selActive=false means no selection.
	 * When active, selection spans [min(selAnchor,cursor), max(selAnchor,cursor)]. */
	qboolean selActive;
	int		selAnchor;
} field_t;

void Field_Clear( field_t *edit );
void wired_console_complete( field_t *field );
void Field_AutoComplete( field_t *edit );
void Field_ResetCompletionCycle( field_t *edit );
void Field_CompleteKeyname( void );
void Field_CompleteKeyBind( int key );
void Field_CompleteFilename( const char *dir, const char *ext, qboolean stripExt, int flags );
void Field_CompleteCommand( const char *cmd, qboolean doCommands, qboolean doCvars );
void Field_CompleteList( void (*enumerate)( void (*cb)( const char *s ) ) );

void Con_ResetHistory( void );
void Con_SaveField( const field_t *field );
qboolean Con_HistoryGetPrev( field_t *field );
qboolean Con_HistoryGetNext( field_t *field );

/*
==============================================================

MISC

==============================================================
*/

// centralizing the declarations for cl_cdkey
// https://zerowing.idsoftware.com/bugzilla/show_bug.cgi?id=470
extern char cl_cdkey[34];

// customizable client window title
extern char cl_title[ MAX_CVAR_VALUE_STRING ];

extern	int	CPU_Flags;

// x86 flags
#define CPU_FCOM   0x01
#define CPU_MMX    0x02
#define CPU_SSE    0x04
#define CPU_SSE2   0x08
#define CPU_SSE3   0x10
#define CPU_SSE41  0x20

// ARM flags
#define CPU_ARMv7  0x01
#define CPU_IDIVA  0x02
#define CPU_VFPv3  0x04

// TTimo
// max string you can send to Com_Log (above gets truncated)
// bump to 8192 as 4096 may be not enough to print some data like gl extensions - CE
#define	MAXPRINTMSG	8192

char		*CopyString( const char *in );
void		Info_Print( const char *s );

#include "wired/core/logging/log.h"
#include "wired/core/logging/log_buffer.h"
#include "wired/core/logging/playtest.h"
#include "wired/core/core.h"
void 		Com_Quit_f( void );

// Com_LastError API — wraps the existing com_errorMessage buffer + cvar.
// Both this API and Com_Error write to the same buffer; the error_popup.wmenu
// dialog reads the cvar and renders one dialog regardless of which path set it.
void		QDECL Com_SetLastError( const char *fmt, ... ) __attribute__ ((format (printf, 1, 2)));
const char	*Com_GetLastError( void );
qboolean	Com_HasLastError( void );
void		Com_ClearLastError( void );
void		Com_GameRestart( int checksumFeed, qboolean clientRestart );

int			Com_EventLoop( void );
int			Com_Milliseconds( void );	// will be journaled properly
void		Com_InitPushEvent( void );

// MD4 functions
unsigned	Com_BlockChecksum( const void *buffer, int length );

// MD5 functions

char		*Com_MD5File(const char *filename, int length, const char *prefix, int prefix_len);
char		*Com_MD5Buf( const char *data, int length, const char *data2, int length2 );

// stateless challenge functions
void		Com_MD5Init( void );
int			Com_MD5Addr( const netadr_t *addr, int timestamp );

qboolean	Com_EarlyParseCmdLine( char *commandLine, char *con_title, int title_size, int *vid_xpos, int *vid_ypos );
int			Com_Split( char *in, char **out, int outsz, int delim );

int			Com_Filter( const char *filter, const char *name );
qboolean	Com_FilterExt( const char *filter, const char *name );
qboolean	Com_HasPatterns( const char *str );
int			Com_FilterPath( const char *filter, const char *name );
/* Com_RealTime, Com_RealTimeMs, Com_FormatTimestamp — see wired/core/time/time.h */
qboolean	Com_SafeMode( void );
void		Com_RunAndTimeServerPacket( const netadr_t *evFrom, msg_t *buf );

void		Com_StartupVariable( const char *match );
// checks for and removes command line "+set var arg" constructs
// if match is NULL, all set commands will be executed, otherwise
// only a set with the exact name.  Only used during startup.

void		Com_WriteConfiguration( void );
int			Com_HexStrToInt( const char *str );
qboolean	Com_GetHashColor( const char *str, byte *color );


static ID_INLINE unsigned int log2pad( unsigned int v, int roundup )
{
	unsigned int x = 1;

	while ( x < v ) x <<= 1;

	if ( roundup == 0 ) {
		if ( x > v ) {
			x >>= 1;
		}
	}

	return x;
}


extern	cvar_t	*com_speeds;
extern	cvar_t	*com_timescale;
extern	cvar_t	*com_viewlog;			// 0 = hidden, 1 = visible, 2 = minimized
extern	cvar_t	*com_version;
extern	cvar_t	*com_journal;
extern	cvar_t	*com_automated;			// 1 = non-interactive run: suppress blocking GUI error dialogs
extern	cvar_t	*com_cameraMode;
extern	cvar_t	*com_protocol;

// both client and server must agree to pause
extern	cvar_t	*sv_paused;
extern	cvar_t	*sv_packetdelay;
extern	cvar_t	*com_sv_running;

#ifndef HEADLESS
extern	cvar_t	*cl_paused;
extern	cvar_t	*cl_packetdelay;
extern	cvar_t	*com_cl_running;
extern	cvar_t	*com_yieldCPU;
#endif

extern	cvar_t	*vm_rtChecks;
#ifdef USE_AFFINITY_MASK
extern	cvar_t	*com_affinityMask;
#endif
#if defined(_WIN32) && defined(_DEBUG)
extern	cvar_t	*com_noErrorInterrupt;
#endif

// com_speeds times
extern	int		time_game;
extern	int		time_frontend;
extern	int		time_backend;		// renderer backend time

typedef struct {
	int store, send, resend, cgtime, sound, misc, userinfo;
	int cgr, whud, wui, cons, scrextra, endframe;
	int whud_load, whud_sync, whud_render, whud_score;
	int wnframe, relstr, snapdg, chkpkt;
} clProfile_t;
extern clProfile_t cl_prof;

#define CL_PROF(field, call) do { \
	int64_t _clp_t0 = Sys_NanoTime(); call; \
	cl_prof.field += (int)((Sys_NanoTime() - _clp_t0) / 1000); \
} while (0)

extern	int		com_frameTime;
extern	int64_t		com_frameTimeUsec;

#ifndef HEADLESS
extern	qboolean	gw_minimized;
extern	qboolean	gw_active;
#endif

extern	qboolean	com_errorEntered;
extern	qboolean	com_fullyInitialized;
extern	jmp_buf		abortframe;
extern	char		com_errorMessage[ MAXPRINTMSG ];
void				Com_Shutdown( void );

extern	fileHandle_t	com_journalFile;
extern	fileHandle_t	com_journalDataFile;

typedef enum {
	TAG_FREE,
	TAG_GENERAL,
	TAG_PACK,
	TAG_SEARCH_PATH,
	TAG_SEARCH_PACK,
	TAG_SEARCH_DIR,
	TAG_BOTLIB,
	TAG_RENDERER,
	TAG_CLIENTS,
	TAG_SMALL,
	TAG_STATIC,
	TAG_SOUND,
	TAG_COUNT
} memtag_t;

#if FEAT_MEMSTATS
typedef enum {
	MEMTAG_GENERAL = 0,
	MEMTAG_RENDERER,
	MEMTAG_SOUND,
	MEMTAG_NETWORK,
	MEMTAG_BOTAI,
	MEMTAG_GAME,
	MEMTAG_CGAME,
	MEMTAG_UI,
	MEMTAG_FILESYSTEM,
	MEMTAG_SCRIPTING,
	MEMTAG_COLLISION,
	MEMTAG_TEMP,
	MEMTAG_COUNT
} memTag_t;

typedef struct {
	int64_t currentBytes;
	int64_t peakBytes;
	int32_t currentCount;
	int32_t totalCount;
} memTagStats_t;

typedef struct {
	int totalBytes;
	int permanentLowBytes;
	int permanentHighBytes;
	int tempBytes;
	int freeBytes;
	int peakUsedBytes;
} hunkStats_t;

typedef struct {
	int totalBytes;
	int usedBytes;
	int freeBytes;
	int freeBlockCount;
	int largestFreeBlock;
	int allocCount;
} zoneStats_t;

extern memTagStats_t memStats[MEMTAG_COUNT];
extern const char *MemTag_Names[MEMTAG_COUNT];

typedef struct {
	int snapshotBytes;
	int downloadBytes;
	int totalBytes;
} clientMemStats_t;

void MemStats_Alloc( memTag_t tag, int size );
void MemStats_Free( memTag_t tag, int size );
void MemStats_Reset( void );
hunkStats_t Hunk_GetStats( void );
zoneStats_t Zone_GetStats( void );
#endif // FEAT_MEMSTATS

/*

--- low memory ----
server vm
server clipmap
---mark---
renderer initialization (shaders, etc)
UI vm
cgame vm
renderer map
renderer models

---free---

temp file loading
--- high memory ---

*/

#if defined(_DEBUG) && !defined(BSPC)
	#define ZONE_DEBUG
#endif

#ifdef ZONE_DEBUG
#define Z_TagMalloc(size, tag)			Z_TagMallocDebug(size, tag, #size, __FILE__, __LINE__)
#define Z_Malloc(size)					Z_MallocDebug(size, #size, __FILE__, __LINE__)
#define S_Malloc(size)					S_MallocDebug(size, #size, __FILE__, __LINE__)
void *Z_TagMallocDebug( size_t size, memtag_t tag, const char *label, const char *file, int line );	// NOT 0 filled memory
void *Z_MallocDebug( size_t size, const char *label, const char *file, int line );			// returns 0 filled memory
void *S_MallocDebug( size_t size, const char *label, const char *file, int line );			// returns 0 filled memory
#else
void *Z_TagMalloc( size_t size, memtag_t tag );	// NOT 0 filled memory
void *Z_Malloc( size_t size );			// returns 0 filled memory
void *S_Malloc( size_t size );			// NOT 0 filled memory only for small allocations
#endif
void Z_Free( void *ptr );
int Z_FreeTags( memtag_t tag );
int Z_AvailableMemory( void );
void Z_LogHeap( void );

void Hunk_ClearTempMemory( void );
void *Hunk_AllocateTempMemory( size_t size );
void Hunk_FreeTempMemory( void *buf );
int	Hunk_MemoryRemaining( void );

unsigned int Com_TouchMemory( void );

/* Per-subsystem persistent arena allocators.
   Use for state that must survive map changes. */
#include "arena.h"
#include "app_memory.h"

// commandLine should not include the executable name (argv[0])
void Com_Init( char *commandLine );
void Com_FrameInit( void );
#ifndef HEADLESS
int wired_client_frame_limit( void );
#endif
void Com_Frame( qboolean noDelay );

// Register an optional callback that prints a GPU-memory section in /meminfo.
// The renderer's VRAM/budget numbers live behind the engine→renderer boundary,
// so a higher layer registers a printer here. Pass NULL to deregister.
void Com_RegisterGpuMemReport( void ( *fn )( void ) );

// Zone allocator initializers — exposed so out-of-tree consumers
// (extract-meta tool) can bring up the zone before Cvar_Init without
// pulling in the full Com_Init pipeline.
void Com_InitSmallZoneMemory( void );
void Com_InitZoneMemory( void );

/*
==============================================================

CLIENT / SERVER SYSTEMS

==============================================================
*/

//
// client interface
//
struct clientApp_s;	// per-app client container (defined in client.h); the
					// client-interface protos below take it by pointer.
void CL_Init( void );
void CL_Characters_Init( void );  // must run before SV_Init (before BotLua preload)
void CL_AbortFrame( void );
qboolean CL_DemoPlaying( void );
qboolean CL_Disconnect( struct clientApp_s *app, qboolean showMainMenu );
/* Preserve a recoverable pre-CA_ACTIVE failure across renderer/UI teardown.
 * Returns qtrue only when the focused app is in a connection/loading state. */
qboolean CL_DeferLoadingErrorPopup( struct clientApp_s *app, const char *message );
void CL_Shutdown( const char *finalmsg, qboolean quit );
void wired_sample_late_motion( void );
void wired_client_trace_frame( uint64_t index, uint64_t released, uint64_t server,
	uint64_t events, uint64_t client, uint64_t end );
void wired_client_trace_flush( void );
qboolean wired_perf_tracing( void );
int wired_client_frame_start( int intervalUs, int periodUs );
#ifdef __APPLE__
int wired_client_rate_period( void );
int wired_client_slot_budget( void );
qboolean wired_client_slot_busy( void );
#endif
#if defined(_WIN32) || defined(__APPLE__)
int wired_client_motion_grace( void );
int wired_client_input_wake( int remainingUs );
#endif
void CL_Frame( int msec, int realMsec );
void CL_DownloadsComplete_Tick( void ); /* advance one phase of the async load state machine */
qboolean CL_GameCommand( void );
void CL_KeyEvent (int key, qboolean down, unsigned time);

void CL_CharEvent( int key );
// char events are for field typing, not game control

void CL_MouseEvent( float dx, float dy /*, int time*/ );

void CL_JoystickEvent( int axis, int value, int time );

void CL_PacketEvent( const netadr_t *from, msg_t *msg );
#if !defined(HEADLESS)
void CL_CheckReliableStreams( void );
void CL_CheckSnapshotDatagrams( void );
#endif

#if !defined(HEADLESS)
void CL_ConsolePrint( const char *text );
// Physical path the renderer DLL was dlopen'd from (sysinfo "loaded-from").
// "" before the renderer is loaded / after shutdown. Captured engine-side.
const char *CL_RendererLoadPath( void );
#endif

void CL_MapLoading( const char *mapname );
// do a screen update before starting to load a map
// CL_ShutdownLevel retires map-owned state before the next load.

void	CL_ForwardCommandToServer( const char *string );
// adds the current command line as a clc_clientCommand to the client message.
// things like godmode, noclip, etc, are commands directed to the server,
// so when they are typed in at the console, they will need to be forwarded.

void CL_ShutdownLevel( void );
// level-scoped teardown only: cgame VM, level renderer resources, level audio.
// Does NOT touch the Wired UI VM, renderer device/context, font atlases, or
// console state.  Safe to call on every map transition.  Called from
// SV_SpawnServer P1 and any other map-change path.

void CL_ShutdownAll( void );
// full client teardown: calls CL_ShutdownLevel(), then destroys all persistent
// state (Wired UI VM, renderer device, fonts, console, audio mixer).
// Call ONLY on engine quit / fatal error — not on map transitions.

void CL_ClearMemory( void );
// clear memory

void CL_FlushMemory( void );
// dump all memory on an error

void CL_StartHunkUsers( void );
// restart client subsystems after level teardown

void CL_Snd_Restart(void);
// Restart sound subsystem

void Key_KeynameCompletion( void(*callback)(const char *s) );
// for keyname autocompletion

void Key_WriteBindings( fileHandle_t f );
// for writing the config files

void S_ClearSoundBuffer( void );
// call before filesystem access

struct clientApp_s *CL_ActiveApp( void );
int CL_ActiveCgameInstance( void );
void CL_SystemInfoChanged( struct clientApp_s *app, qboolean onlyGame );
qboolean wired_has_client_peers( void );
qboolean CL_GameSwitch( struct clientApp_s *app );

// Faulting-app cursor for the per-app recovery. CL_FrameApp
// is the app currently being serviced (the target Com_Terminate disconnects on a
// recoverable error); CL_FrameAppAbort returns that app's per-frame setjmp recovery
// point as a (jmp_buf *) so qcommon (log.c) can Q_longjmp into it without seeing
// the clientApp_t layout (jmp_buf is a standard type; the field deref happens
// client-tier). Platform-specific casts live inside the Q_setjmp/Q_longjmp macros.
// HEADLESS keeps the global abortframe.
struct clientApp_s *CL_FrameApp( void );
jmp_buf *CL_FrameAppAbort( void );
qboolean wired_local_recovery( void );
// Is the faulting-app per-frame recovery point currently armed? Outside the armed
// window (startup cbuf '+map'/'+demo' that runs in Com_Frame before the per-app
// setjmp, Com_EventLoop, init) the per-app jmp_buf is zero-initialized and longjmp
// through it is UB. Com_Terminate consults this and falls back to the process-global
// abortframe when the per-app frame is not armed. Engine sets/clears it around the
// per-app setjmp section in Com_Frame.
qboolean CL_FrameAbortArmed( void );
void CL_SetFrameAbortArmed( qboolean armed );

// AVI files have the start of pixel lines 4 byte-aligned
#define AVI_LINE_PADDING 4

//
// server interface
//
void SV_Init( void );
void SV_Shutdown( const char *finalmsg );
void SV_SpawnServer_Tick( void ); /* advance one phase of the async spawn machine */
qboolean SV_IsSpawnIdle( void );  /* qtrue when svs.spawn.phase == SPAWN_IDLE (no map transition in flight) */
void SV_ClientMapLoadComplete( const char *mapname );
void SV_Frame( int msec );
/* Load axis for the workload telemetry rows: connected clients, bots and the
 * number of entities the server is running. See wired/workload_stats.h. */
void SV_WorkloadContext( int *clients, int *bots, int *entities );
void SV_TrackCvarChanges( void );
void SV_PacketEvent( const netadr_t *from, msg_t *msg );
int SV_FrameMsec( void );
qboolean SV_GameCommand( void );
int SV_SendQueuedPackets( void );
typedef struct {
	int clientNum;
	uint64_t allocationId;
	char name[MAX_NAME_LENGTH];
} svBotIdentitySnapshot_t;
qboolean SV_BotIdentityForClient( int clientNum, svBotIdentitySnapshot_t *snapshot );

void SV_AddDedicatedCommands( void );
void SV_RemoveDedicatedCommands( void );

/*
==============================================================

NON-PORTABLE SYSTEM SERVICES

==============================================================
*/

typedef enum {
	AXIS_SIDE,
	AXIS_FORWARD,
	AXIS_UP,
	AXIS_ROLL,
	AXIS_YAW,
	AXIS_PITCH,
	MAX_JOYSTICK_AXIS
} joystickAxis_t;

typedef enum {
  // bk001129 - make sure SE_NONE is zero
	SE_NONE = 0,	// evTime is still valid
	SE_KEY,		// evValue is a key code, evValue2 is the down flag
	SE_CHAR,	// evValue is an ascii char
	SE_MOUSE,	// evValue/evValue2 are relative x/y moves as float (bit-cast into the int slots — decode via floatint_t) to preserve sub-pixel precision
	SE_JOYSTICK_AXIS,	// evValue is an axis number and evValue2 is the current state (-127 to 127)
	SE_CONSOLE,	// evPtr is a char*
	SE_MAX,
} sysEventType_t;

typedef struct {
	uint64_t		evTime;			// nanoseconds (from Sys_NanoTime); ns to match high-res timers and avoid the ~24.8-day ms-int overflow. ms-expecting consumers convert ns/1000000 at the boundary.
	sysEventType_t	evType;
	int				evValue, evValue2;	// for SE_MOUSE these hold dx/dy as bit-cast float (floatint_t), not int
	int				evPtrLength;	// bytes of data pointed to by evPtr, for journaling
	void			*evPtr;			// this must be manually freed if not NULL
} sysEvent_t;

void	Sys_Init( void );
void	Sys_QueEvent( uint64_t evTime, sysEventType_t evType, int value, int value2, int ptrLength, void *ptr );

// SE_MOUSE carries dx/dy as float (sub-pixel precision) bit-cast into the int
// evValue/evValue2 slots. Producers encode with SE_MouseEnc, consumers decode
// with SE_MouseDec — same floatint_t bit-cast the VM boundary uses (PASSFLOAT),
// so the int slot/journaling width is unchanged and only SE_MOUSE reinterprets it.
static ID_INLINE int   SE_MouseEnc( float v ) { floatint_t fi; fi.f = v; return fi.i; }
static ID_INLINE float SE_MouseDec( int v )   { floatint_t fi; fi.i = v; return fi.f; }
void	Sys_SendKeyEvents( void );
void	Sys_Sleep( int msec );
char	*Sys_ConsoleInput( void );

void	NORETURN FORMAT_PRINTF(1, 2) QDECL Sys_Error( const char *error, ... );
void	NORETURN Sys_Quit( void );
char *wired_clipboard_text( qboolean multiline );
char	*Sys_GetClipboardData( void );	// note that this isn't journaled...
void	Sys_SetClipboardData( const char *text );
void	Sys_SetClipboardBitmap( const byte *bitmap, int length );
// cross-platform image clipboard.  Implementations
// publish the PNG bytes to the OS clipboard with image/png MIME (X11
// SelectionRequest; SDL_SetClipboardData with image/png mime).  macOS
// stays unimplemented (Obj-C++ follow-up).
void	Sys_SetClipboardImagePNG( const byte *png, int length );

/* match alerts.
 * Sys_FlashWindow briefly flashes the taskbar / dock entry to draw
 * attention to the game window when the user is in another app.
 * Sys_BeepAttention emits a single system-level alert beep. */
void	Sys_FlashWindow( void );
void	Sys_BeepAttention( void );

void	Sys_Print( const char *msg );

// dedicated console status, win32-only at the moment
void	QDECL Sys_SetStatus( const char *format, ...) __attribute__ ((format (printf, 1, 2)));

#ifdef USE_AFFINITY_MASK
uint64_t Sys_GetAffinityMask( void );
qboolean Sys_SetAffinityMask( const uint64_t mask );
#endif

/* Sys_Milliseconds, Sys_Microseconds, Sys_NanoTime — see wired/core/time/time.h */

void	Sys_SnapVector( float *vector );

qboolean Sys_RandomBytes( byte *string, int len );

// the system console is shown when a headless server is running
void	Sys_DisplaySystemConsole( qboolean show );

void	Sys_ShowConsole( int level, qboolean quitOnClose );
void	Sys_SetErrorText( const char *text );

void	Sys_SendPacket( int length, const void *data, const netadr_t *to );

qboolean	Sys_StringToAdr( const char *s, netadr_t *a, netadrtype_t family );
//Does NOT parse port numbers, only base addresses.

qboolean	Sys_IsLANAddress(const netadr_t *adr);
void		Sys_ShowIP(void);

qboolean	Sys_Mkdir( const char *path );
FILE	*Sys_FOpen( const char *ospath, const char *mode );
qboolean Sys_ResetReadOnlyAttribute( const char *ospath );

const char *Sys_Pwd( void );
const char *Sys_DefaultInstallPath( void );
const char *Sys_DefaultHomePath( void );

int Sys_GetCapsLockMode( void );
int Sys_GetNumLockMode( void );

char **Sys_ListFiles( const char *directory, const char *extension, const char *filter, int *numfiles, int subdirs );
void Sys_FreeFileList( char **list );

qboolean Sys_GetFileStats( const char *filename, fileOffset_t *size, fileTime_t *mtime, fileTime_t *ctime );

void Sys_BeginProfiling( void );
void Sys_EndProfiling( void );
void Sys_SetMainThreadPolicy( void );

qboolean Sys_LowPhysicalMemory( void );

int Sys_MonkeyShouldBeSpanked( void );

void *Sys_LoadLibrary( const char *name );
void *Sys_LoadFunction( void *handle, const char *name );
int   Sys_LoadFunctionErrors( void );
#if defined(__EMSCRIPTEN__)
void  Sys_CallDllEntry( void *symbol, dllSyscall_t syscall );
intptr_t Sys_CallVmMain( vmMainFunc_t symbol, int command,
	int arg0, int arg1, int arg2 );
#endif
void  Sys_UnloadLibrary( void *handle );

// adaptive huffman functions
void Huff_Compress( msg_t *buf, int offset );
void Huff_Decompress( msg_t *buf, int offset );

// static huffman functions
void HuffmanPutBit( byte* fout, int32_t bitIndex, int bit );
int HuffmanPutSymbol( byte* fout, uint32_t offset, int symbol );
int HuffmanGetBit( const byte* buffer, int bitIndex );
int HuffmanGetSymbol( unsigned int* symbol, const byte* buffer, int bitIndex );

#define	SV_ENCODE_START		4
#define	SV_DECODE_START		12
#define	CL_ENCODE_START		12
#define	CL_DECODE_START		4

// flags for sv_allowDownload and cl_allowDownload
#define	DLF_ENABLE		1
#define	DLF_NO_REDIRECT	2
#define	DLF_NO_UDP		4
#define	DLF_NO_DISCONNECT 8

// functional gate syscall number
#define COM_TRAP_GETVALUE 700

// BSP format abstraction (FEAT_BSP_ABSTRACTION)
void Map_Init( void );
void Map_Shutdown( void );

// Headless Lua scripting runtime
#include "wired/core/scripting/wired_scripting.h"

// Grouped asset-failure logging
#include "asset_load_log.h"

#endif // _QCOMMON_H_
