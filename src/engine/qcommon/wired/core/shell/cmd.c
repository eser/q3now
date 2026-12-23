// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// cmd.c -- Quake script command processing module

#include "q_shared.h"
#include "qcommon.h"
LOG_DECLARE_CHANNEL( ch_system, "system" );

#define MAX_CMD_BUFFER  65536

typedef struct {
	byte *data;
	int maxsize;
	int cursize;
} cmd_t;

static int   cmd_wait;
static int   cmd_waitms_until;	/* absolute Sys_Milliseconds() deadline for /waitms */
static cmd_t cmd_text;
static byte  cmd_text_buf[MAX_CMD_BUFFER];

/* /waitForMap gate. Yields Cbuf until the
   client+server reach a fully-loaded state. Implementation here is purely the
   gating mechanism; the readiness policy lives in the client (CL_Init
   registers a check pointer + the user-facing command). Frame-counted
   safety timeout prevents a stuck smoke from hanging indefinitely. */
static qboolean  cmd_waitForMap_active;
static int       cmd_waitForMap_framesLeft;
static qboolean (*cmd_waitForMap_check)( void );


//=============================================================================

/*
============
Cmd_Wait_f

Causes execution of the remainder of the command buffer to be delayed until
next frame.  This allows commands like:
bind g "cmd use rocket ; +attack ; wait ; -attack ; cmd use blaster"
============
*/
static void Cmd_Wait_f( void ) {
	if ( Cmd_Argc() == 2 ) {
		cmd_wait = atoi( Cmd_Argv( 1 ) );
		if ( cmd_wait < 0 )
			cmd_wait = 1; // ignore the argument
	} else {
		cmd_wait = 1;
	}
}


/*
============
Cmd_WaitMs_f

Causes execution of the remainder of the command buffer to be delayed
by a wall-clock interval in milliseconds.  This is independent of the
frame-based /wait command and works well with variable framerates.

Usage: waitms <milliseconds>
============
*/
static void Cmd_WaitMs_f( void ) {
	if ( Cmd_Argc() != 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "usage: waitms <milliseconds>\n" );
		return;
	}

	int duration = atoi( Cmd_Argv( 1 ) );
	if ( duration <= 0 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "waitms: invalid duration\n" );
		return;
	}

	cmd_waitms_until = Sys_Milliseconds() + duration;
}


/*
=============================================================================

						COMMAND BUFFER

=============================================================================
*/

/*
============
Cbuf_Init
============
*/
void Cbuf_Init( void )
{
	cmd_text.data = cmd_text_buf;
	cmd_text.maxsize = MAX_CMD_BUFFER;
	cmd_text.cursize = 0;
}


/*
============
Cbuf_AddText

Adds command text at the end of the buffer, does NOT add a final \n
============
*/
void Cbuf_AddText( const char *text ) {

	const int l = (int)strlen( text );

	if (cmd_text.cursize + l >= cmd_text.maxsize)
	{
		Com_Log( SEV_INFO, LOG_CH(ch_system), "Cbuf_AddText: overflow\n");
		return;
	}

	memcpy(&cmd_text.data[cmd_text.cursize], text, l);
	cmd_text.cursize += l;
}


static int nestedCmdOffset;

void Cbuf_NestedReset( void ) {
	nestedCmdOffset = 0;
}

/*
============
Cbuf_NestedAdd

// Adds command text at the specified position of the buffer, adds \n when needed
============
*/
void Cbuf_NestedAdd( const char *text ) {

	int len = (int)strlen( text );
	int pos = nestedCmdOffset;
	qboolean separate = qfalse;

	if ( len <= 0 ) {
		nestedCmdOffset = cmd_text.cursize;
		return;
	}

#if 0
	if ( cmd_text.cursize > 0 ) {
		const int c = cmd_text.data[cmd_text.cursize - 1];
		// insert separator for already existing command(s)
		if ( c != '\n' && c != ';' && text[0] != '\n' && text[0] != ';' ) {
			if ( cmd_text.cursize < cmd_text.maxsize ) {
				cmd_text.data[cmd_text.cursize++] = ';';
			} else {
				COM_WARN( LOG_CH(ch_system), "%s(%i) overflowed\n", __func__, pos );
				nestedCmdOffset = cmd_text.cursize;
				return;
			}
		}
	}
#endif

	if ( pos > cmd_text.cursize || pos < 0 ) {
		// insert at the text end
		pos = cmd_text.cursize;
	}

	if ( text[len - 1] == '\n' || text[len - 1] == ';' ) {
		// command already has separator
	} else {
		separate = qtrue;
		len += 1;
	}

	if ( len + cmd_text.cursize > cmd_text.maxsize ) {
		COM_WARN( LOG_CH(ch_system), "%s(%i) overflowed\n", __func__, pos );
		nestedCmdOffset = cmd_text.cursize;
		return;
	}

	// move the existing command text
	for ( int i = cmd_text.cursize - 1; i >= pos; i-- ) {
		cmd_text.data[i + len] = cmd_text.data[i];
	}

	if ( separate ) {
		// copy the new text in + add a \n
		memcpy( cmd_text.data + pos, text, len - 1 );
		cmd_text.data[pos + len - 1] = '\n';
	} else {
		// copy the new text in
		memcpy( cmd_text.data + pos, text, len );
	}

	cmd_text.cursize += len;

	nestedCmdOffset = cmd_text.cursize;
}


/*
============
Cbuf_InsertText

Adds command text immediately after the current command
Adds a \n to the text
============
*/
void Cbuf_InsertText( const char *text ) {
	int len = strlen( text ) + 1;

	if ( len + cmd_text.cursize > cmd_text.maxsize ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "Cbuf_InsertText overflowed\n" );
		return;
	}

	// move the existing command text
	for ( int i = cmd_text.cursize - 1 ; i >= 0 ; i-- ) {
		cmd_text.data[ i + len ] = cmd_text.data[ i ];
	}

	// copy the new text in
	memcpy( cmd_text.data, text, len - 1 );

	// add a \n
	cmd_text.data[ len - 1 ] = '\n';

	cmd_text.cursize += len;
}


/*
============
Cbuf_ExecuteText
============
*/
void Cbuf_ExecuteText( cbufExec_t exec_when, const char *text )
{
	switch (exec_when)
	{
	case EXEC_NOW:
		cmd_wait = 0; // discard any pending waiting
		cmd_waitms_until = 0;
		if ( text && text[0] != '\0' ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_system), "EXEC_NOW %s\n", text);
			Cmd_ExecuteString( text );
		} else {
			Cbuf_Execute();
			Com_Log( SEV_DEBUG, LOG_CH(ch_system), "EXEC_NOW %s\n", cmd_text.data );
		}
		break;
	case EXEC_INSERT:
		Cbuf_InsertText( text );
		break;
	case EXEC_APPEND:
		Cbuf_AddText( text );
		break;
	default:
		Com_Terminate( TERM_UNRECOVERABLE, "Cbuf_ExecuteText: bad exec_when");
	}
}


/*
============
Cbuf_ExecuteTextSafe

Wraps Cbuf_ExecuteText but converts dangerous commands from
EXEC_NOW to EXEC_INSERT when called from VM trap handlers.
============
*/
void Cbuf_ExecuteTextSafe( cbufExec_t exec_when, const char *text )
{
	if ( exec_when == EXEC_NOW ) {
		if ( !Q_stricmpn( text, "snd_restart", 11 ) ||
			 !Q_stricmpn( text, "vid_restart", 11 ) ||
			 !Q_stricmpn( text, "quit", 4 ) ) {
			exec_when = EXEC_INSERT;
		}
	}
	Cbuf_ExecuteText( exec_when, text );
}


/*
============
Cbuf_Execute
============
*/
void Cbuf_Execute( void )
{
	if ( cmd_wait > 0 ) {
		// delay command buffer execution
		return;
	}

	if ( cmd_waitms_until > 0 ) {
		if ( cmd_waitms_until > Sys_Milliseconds() ) {
			return;
		}
		cmd_waitms_until = 0;
	}

	if ( cmd_waitForMap_active ) {
		if ( cmd_waitForMap_check != NULL && cmd_waitForMap_check() ) {
			cmd_waitForMap_active = qfalse;
			Com_Log( SEV_INFO, LOG_CH(ch_system),
				"waitForMap: map ready, releasing Cbuf\n" );
		} else {
			return;
		}
	}

	// This will keep // style comments all on one line by not breaking on
	// a semicolon.  It will keep /* ... */ style comments all on one line by not
	// breaking it for semicolon or newline.
	qboolean in_star_comment = qfalse;
	qboolean in_slash_comment = qfalse;

	while ( cmd_text.cursize > 0 )
	{
		// find a \n or ; line break or comment: // or /* */
		char *text = (char *)cmd_text.data;
		char line[MAX_CMD_LINE];

		int quotes = 0;
		int i;
		for ( i = 0 ; i< cmd_text.cursize ; i++ )
		{
			if (text[i] == '"')
				quotes++;

			if ( !(quotes&1)) {
				if ( i < cmd_text.cursize - 1 ) {
					if ( !in_star_comment && text[i] == '/' && text[i+1] == '/' )
						in_slash_comment = qtrue;
					else if ( !in_slash_comment && text[i] == '/' && text[i+1] == '*' )
						in_star_comment = qtrue;
					else if ( in_star_comment && text[i] == '*' && text[i+1] == '/' ) {
						in_star_comment = qfalse;
						// If we are in a star comment, then the part after it is valid
						// Note: This will cause it to NUL out the terminating '/'
						// but ExecuteString doesn't require it anyway.
						i++;
						break;
					}
				}
				if ( !in_slash_comment && !in_star_comment && text[i] == ';')
					break;
			}
			if ( !in_star_comment && (text[i] == '\n' || text[i] == '\r') ) {
				in_slash_comment = qfalse;
				break;
			}
		}

		// copy up to (MAX_CMD_LINE - 1) chars but keep buffer position intact to prevent parsing truncated leftover
		int n = ( i > (MAX_CMD_LINE - 1) ) ? MAX_CMD_LINE - 1 : i;

		memcpy( line, text, n );
		line[n] = '\0';

		// delete the text from the command buffer and move remaining commands down
		// this is necessary because commands (exec) can insert data at the
		// beginning of the text buffer

		if ( i == cmd_text.cursize ) {
			//cmd_text.cursize = 0;
		} else {
			++i;
			// skip all repeating newlines/semicolons/whitespaces
			while ( i < cmd_text.cursize && (text[i] == '\n' || text[i] == '\r' || text[i] == ';' || ( text[i] != '\0' && text[i] <= ' ' ) ) ) {
				++i;
			}
		}

		cmd_text.cursize -= i;

		if ( cmd_text.cursize ) {
			memmove( text, text + i, cmd_text.cursize );
		}

		if ( nestedCmdOffset > 0 ) {
			nestedCmdOffset -= i;
			if ( nestedCmdOffset < 0 ) {
				nestedCmdOffset = 0;
			}
		}

		// execute the command line
		Cmd_ExecuteString( line );

		// break on wait command
		if ( cmd_wait > 0 ) {
			break;
		}

		// /waitms arms a wall-clock gate just like /wait arms a frame gate.
		// Yield now so commands after it remain buffered until a later
		// Cbuf_Execute observes that the deadline has elapsed.
		if ( cmd_waitms_until > 0 ) {
			break;
		}

		// break on /waitForMap arming — gate must yield the cbuf so the
		// remaining commands (the next +map, +quit, …) aren't drained in
		// the same Cbuf_Execute pass that armed the gate.
		if ( cmd_waitForMap_active ) {
			break;
		}
	}
}


/*
============
Cbuf_RegisterWaitForMapCheck

Client (and dedicated-server, if it ever needs it) installs a readiness
predicate. The /waitForMap command yields Cbuf until the predicate returns
qtrue. NULL re-installs are a no-op.
============
*/
void Cbuf_RegisterWaitForMapCheck( qboolean (*check)( void ) )
{
	cmd_waitForMap_check = check;
}


/*
============
Cbuf_RequestWaitForMap

Arm the /waitForMap gate. `maxFrames` is the safety-timeout budget — when
exhausted, Cbuf_Wait clears the gate with a SEV_WARN.
============
*/
void Cbuf_RequestWaitForMap( int maxFrames )
{
	cmd_waitForMap_active    = qtrue;
	cmd_waitForMap_framesLeft = maxFrames;
}


/*
============
Cbuf_Wait
============
*/
void Cbuf_Wait( void )
{
	if ( cmd_wait > 0 ) {
		--cmd_wait;
	}

	if ( cmd_waitForMap_active ) {
		if ( --cmd_waitForMap_framesLeft <= 0 ) {
			cmd_waitForMap_active = qfalse;
			COM_WARN( LOG_CH(ch_system),
				"waitForMap: TIMEOUT — map did not become ready in budget; releasing Cbuf\n" );
		}
	}
}


/*
==============================================================================

						SCRIPT COMMANDS

==============================================================================
*/


/*
===============
Cmd_Exec_f
===============
*/
static void Cmd_Exec_f( void ) {
	qboolean quiet = !Q_stricmp(Cmd_Argv(0), "execq");

	if (Cmd_Argc () != 2) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "exec%s <filename> : execute a script file%s\n",
			quiet ? "q" : "", quiet ? " without notification" : "");
		return;
	}

	union {
		char *c;
		void *v;
	} f;
	char filename[MAX_QPATH];
	Q_strncpyz( filename, Cmd_Argv(1), sizeof( filename ) );
	COM_DefaultExtension( filename, sizeof( filename ), ".cfg" );
	FS_BypassPure();
	FS_ReadFile( filename, &f.v );
	FS_RestorePure();
	if ( f.v == NULL ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "couldn't exec %s\n", filename );
		return;
	}
	if (!quiet)
		Com_Log( SEV_INFO, LOG_CH(ch_system), "WiredCore/Scripting: executing %s\n", filename);

	Cbuf_InsertText( f.c );

#ifdef DELAY_WRITECONFIG
	if ( !Q_stricmp( filename, WIRED_CONFIG_CFG ) ) {
		Com_WriteConfiguration(); // to avoid loading outdated values
	}
#endif

	FS_FreeFile( f.v );
}


/*
===============
Cmd_Vstr_f

Inserts the current value of a variable as command text
===============
*/
static void Cmd_Vstr_f( void ) {
	if ( Cmd_Argc () != 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "vstr <variablename> : execute a variable command\n" );
		return;
	}

	const char *v = Cvar_VariableString( Cmd_Argv( 1 ) );
	Cbuf_InsertText( v );
}


/*
===============
Cmd_VstrDown_f / Cmd_VstrUp_f

Paired button-style vstr. Use as `bind k "+vstr pressCvar releaseCvar"`.

Tracks which keys have actually triggered the press action so that the
release action is only executed if the matching press actually fired.
This prevents the release cvar from running when the press was blocked
(e.g. fired while the console or menu was up) or when the release
arrived without a matching press (e.g. alt-tab focus loss).
===============
*/
#define MAX_VSTR_KEYS 256
static qboolean vstrKeyPressed[ MAX_VSTR_KEYS ];

static void Cmd_VstrDown_f( void ) {
	if ( Cmd_Argc() < 3 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "+vstr <press cvar> <release cvar> : press/release variable commands\n" );
		return;
	}

	// When invoked from a key binding, the key number is appended as an
	// extra argument by Key_ParseBinding (e.g. "+vstr a b 32 1234").
	// When invoked manually from the console there is no keynum, so we
	// use a sentinel slot (0) that is always considered "pressed".
	int key = 0;
	if ( Cmd_Argc() >= 4 ) {
		key = atoi( Cmd_Argv( 3 ) );
		if ( key < 0 || key >= MAX_VSTR_KEYS ) {
			key = 0;
		}
	}

	vstrKeyPressed[ key ] = qtrue;

	const char *v = Cvar_VariableString( Cmd_Argv( 1 ) );
	Cbuf_InsertText( v );
}

static void Cmd_VstrUp_f( void ) {
	if ( Cmd_Argc() < 3 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "-vstr <press cvar> <release cvar> : press/release variable commands\n" );
		return;
	}

	int key = 0;
	if ( Cmd_Argc() >= 4 ) {
		key = atoi( Cmd_Argv( 3 ) );
		if ( key < 0 || key >= MAX_VSTR_KEYS ) {
			key = 0;
		}
	}

	// Only run the release cvar if the matching press actually fired.
	if ( !vstrKeyPressed[ key ] ) {
		return;
	}
	vstrKeyPressed[ key ] = qfalse;

	const char *v = Cvar_VariableString( Cmd_Argv( 2 ) );
	Cbuf_InsertText( v );
}


/*
===============
Cmd_Echo_f

Just prints the rest of the line to the console
===============
*/
static void Cmd_Echo_f( void )
{
	Com_Log( SEV_INFO, LOG_CH(ch_system), "%s\n", Cmd_ArgsFrom( 1 ) );
}


/*
=============================================================================

					COMMAND EXECUTION

=============================================================================
*/

typedef struct cmd_function_s
{
	struct cmd_function_s	*next;
	char					*name;
	xcommand_t				function;
	completionFunc_t	complete;
	wired_cmd_binding_t *binding;
	qboolean				cgame;	// registered by cgame via CG_ADDCOMMAND?
	const void				*owner;	// for cgame cmds: the owning cgame VM handle,
									// so a single app's teardown removes only its
									// own commands. NULL for engine commands.
} cmd_function_t;


static	int			cmd_argc;
static	char		*cmd_argv[MAX_STRING_TOKENS];		// points into cmd_tokenized
static	char		cmd_tokenized[BIG_INFO_STRING+MAX_STRING_TOKENS];	// will have 0 bytes inserted
static	char		cmd_cmd[BIG_INFO_STRING]; // the original command we received (no token processing)

static	cmd_function_t	*cmd_functions;		// possible commands to execute

/*
============
Command context save/restore — allows nested command execution
without clobbering the current tokenization state.
============
*/
typedef struct {
	int		argc;
	char	*argv[MAX_STRING_TOKENS];
	char	tokenized[BIG_INFO_STRING + MAX_STRING_TOKENS];
	char	cmd[BIG_INFO_STRING];
} cmdContext_t;

static cmdContext_t savedCmd;

void Cmd_SaveCmdContext( void ) {
	savedCmd.argc = cmd_argc;
	memcpy( savedCmd.argv, cmd_argv, sizeof( cmd_argv ) );
	memcpy( savedCmd.tokenized, cmd_tokenized, sizeof( cmd_tokenized ) );
	memcpy( savedCmd.cmd, cmd_cmd, sizeof( cmd_cmd ) );
}

void Cmd_RestoreCmdContext( void ) {
	cmd_argc = savedCmd.argc;
	memcpy( cmd_argv, savedCmd.argv, sizeof( cmd_argv ) );
	memcpy( cmd_tokenized, savedCmd.tokenized, sizeof( cmd_tokenized ) );
	memcpy( cmd_cmd, savedCmd.cmd, sizeof( cmd_cmd ) );
}

/*
============
Cmd_Argc
============
*/
int Cmd_Argc( void ) {
	return cmd_argc;
}


/*
============
Cmd_Clear
============
*/
void Cmd_Clear( void ) {
	cmd_cmd[0] = '\0';
	cmd_argc = 0;
}


/*
============
Cmd_Argv
============
*/
const char *Cmd_Argv( int arg ) {
	if ( (unsigned)arg >= cmd_argc ) {
		return "";
	}
	return cmd_argv[arg];
}


/*
============
Cmd_ArgvBuffer

The interpreted versions use this because
they can't have pointers returned to them
============
*/
void Cmd_ArgvBuffer( int arg, char *buffer, int bufferLength ) {
	Q_strncpyz( buffer, Cmd_Argv( arg ), bufferLength );
}


/*
============
Cmd_Args

Returns a single string containing argv(arg) to argv(argc()-1)
============
*/
char *Cmd_ArgsFrom( int arg ) {
	static char cmd_args[BIG_INFO_STRING], *s;

	s = cmd_args;
	*s = '\0';
	if (arg < 0)
		arg = 0;
	for ( int i = arg ; i < cmd_argc ; i++ ) {
		s = Q_stradd( s, cmd_argv[i] );
		if ( i != cmd_argc-1 ) {
			s = Q_stradd( s, " " );
		}
	}

	return cmd_args;
}


/*
============
Cmd_ArgsBuffer

The interpreted versions use this because
they can't have pointers returned to them
============
*/
void Cmd_ArgsBuffer( char *buffer, int bufferLength ) {
	Q_strncpyz( buffer, Cmd_ArgsFrom( 1 ), bufferLength );
}


/*
============
Cmd_Cmd

Retrieve the unmodified command string.
https://zerowing.idsoftware.com/bugzilla/show_bug.cgi?id=543
============
*/
char *Cmd_Cmd( void )
{
	return cmd_cmd;
}


/*
   Replace command separators with space to prevent interpretation
   This is a hack to protect buggy qvms
   https://bugzilla.icculus.org/show_bug.cgi?id=3593
   https://bugzilla.icculus.org/show_bug.cgi?id=4769
*/
void Cmd_Args_Sanitize( const char *separators )
{
	for( int i = 1; i < cmd_argc; i++ )
	{
		char *c = cmd_argv[i];

		while ( ( c = strpbrk( c, separators ) ) != NULL ) {
			*c = ' ';
			++c;
		}
	}
}


/*
============
Cmd_TokenizeString

Parses the given string into command line tokens.
The text is copied to a separate buffer and 0 characters
are inserted in the appropriate place, The argv array
will point into this temporary buffer.
============
*/
// NOTE TTimo define that to track tokenization issues
//#define TKN_DBG
static void Cmd_TokenizeString2( const char *text_in, qboolean ignoreQuotes ) {
#ifdef TKN_DBG
	// FIXME TTimo blunt hook to try to find the tokenization of userinfo
	Com_Log( SEV_DEBUG, LOG_CH(ch_system), "Cmd_TokenizeString: %s\n", text_in);
#endif

	// clear previous args
	cmd_argc = 0;
	cmd_cmd[0] = '\0';

	if ( !text_in ) {
		return;
	}

	Q_strncpyz( cmd_cmd, text_in, sizeof( cmd_cmd ) );

	const char *text = cmd_cmd; // read from safe-length buffer
	char *textOut = cmd_tokenized;

	while ( 1 ) {
		if ( cmd_argc >= ARRAY_LEN( cmd_argv ) ) {
			return;			// this is usually something malicious
		}

		while ( 1 ) {
			// skip whitespace
			while ( *text && *text <= ' ' ) {
				text++;
			}
			if ( !*text ) {
				return;			// all tokens parsed
			}

			// skip // comments
			if ( text[0] == '/' && text[1] == '/' ) {
				// accept protocol headers (e.g. http://) in command lines that matching "*?[a-z]://" pattern
				if ( text < cmd_cmd + 3 || text[-1] != ':' || text[-2] < 'a' || text[-2] > 'z' ) {
					return; // all tokens parsed
				}
			}

			// skip /* */ comments
			if ( text[0] == '/' && text[1] =='*' ) {
				while ( *text && ( text[0] != '*' || text[1] != '/' ) ) {
					text++;
				}
				if ( !*text ) {
					return;		// all tokens parsed
				}
				text += 2;
			} else {
				break;			// we are ready to parse a token
			}
		}

		// handle quoted strings
		// NOTE TTimo this doesn't handle \" escaping
		if ( !ignoreQuotes && *text == '"' ) {
			cmd_argv[cmd_argc] = textOut;
			cmd_argc++;
			text++;
			while ( *text && *text != '"' ) {
				*textOut++ = *text++;
			}
			*textOut++ = '\0';
			if ( !*text ) {
				return;		// all tokens parsed
			}
			text++;
			continue;
		}

		// regular token
		cmd_argv[cmd_argc] = textOut;
		cmd_argc++;

		// skip until whitespace, quote, or command
		while ( *text > ' ' ) {
			if ( !ignoreQuotes && text[0] == '"' ) {
				break;
			}

			if ( text[0] == '/' && text[1] == '/' ) {
				// accept protocol headers (e.g. http://) in command lines that matching "*?[a-z]://" pattern
				if ( text < cmd_cmd + 3 || text[-1] != ':' || text[-2] < 'a' || text[-2] > 'z' ) {
					break;
				}
			}

			// skip /* */ comments
			if ( text[0] == '/' && text[1] =='*' ) {
				break;
			}

			*textOut++ = *text++;
		}

		*textOut++ = '\0';

		if ( !*text ) {
			return;		// all tokens parsed
		}
	}
}


/*
============
Cmd_TokenizeString
============
*/
void Cmd_TokenizeString( const char *text_in ) {
	Cmd_TokenizeString2( text_in, qfalse );
}


/*
============
Cmd_TokenizeStringIgnoreQuotes
============
*/
void Cmd_TokenizeStringIgnoreQuotes( const char *text_in ) {
	Cmd_TokenizeString2( text_in, qtrue );
}


/*
============
Cmd_FindCommand
============
*/
static cmd_function_t *Cmd_FindCommand( const char *cmd_name )
{
	for( cmd_function_t *cmd = cmd_functions; cmd; cmd = cmd->next )
		if( !Q_stricmp( cmd_name, cmd->name ) )
			return cmd;
	return NULL;
}


/*
============
Cmd_AddCommand
============
*/
static unsigned wired_cmd_revision, wired_binding_count;

static void Cmd_AddCommandInternal( const char *cmd_name, xcommand_t function, qboolean cgame,
		const void *owner, completionFunc_t complete, wired_cmd_binding_t *binding ) {
	// Cgame completion entries may have the same spelling in different
	// VMs. Never shadow an engine command or duplicate an owner's entry.
	const cmd_function_t *existing = Cmd_FindCommand( cmd_name );
	if ( existing && binding ) {
		binding->release( binding );
		return;
	}
	// Late native registrations take precedence over autoexec.lua.
	if ( existing && existing->binding ) {
		Cmd_RemoveCommand( cmd_name );
		existing = NULL;
	}
	if ( existing && cgame && owner && existing->cgame ) {
		for ( const cmd_function_t *it = existing; it; it = it->next )
			if ( it->owner == owner && !Q_stricmp( it->name, cmd_name ) ) return;
		existing = NULL;
	}
	if ( existing )
	{
		// allow completion-only commands to be silently doubled
		if ( function != NULL )
			Com_Log( SEV_INFO, LOG_CH(ch_system), "Cmd_AddCommand: %s already defined\n", cmd_name );
		return;
	}

	// use a small malloc to avoid zone fragmentation
	cmd_function_t *cmd = S_Malloc( sizeof( *cmd ) );
	cmd->name = CopyString( cmd_name );
	cmd->function = function;
	cmd->complete = complete;
	cmd->binding = binding;
	if ( binding ) ++wired_binding_count;
	++wired_cmd_revision;
	cmd->cgame = cgame;
	cmd->owner = owner;
	cmd->next = cmd_functions;
	cmd_functions = cmd;
}

void Cmd_AddCommand( const char *cmd_name, xcommand_t function ) {
	Cmd_AddCommandInternal( cmd_name, function, qfalse, NULL, NULL, NULL );
}


void wired_commands_changed( void ) {
	++wired_cmd_revision;
}

unsigned wired_command_revision( void ) {
	return wired_cmd_revision;
}

wired_cmd_binding_t *wired_cmd_binding( const char *name ) {
	if ( !wired_binding_count ) return NULL;
	cmd_function_t *cmd = Cmd_FindCommand( name );
	return cmd ? cmd->binding : NULL;
}

void wired_cmd_publish( const char *name, xcommand_t fn, completionFunc_t complete, wired_cmd_binding_t *binding ) {
	Cmd_AddCommandInternal( name, fn, qfalse, NULL, complete, binding );
}

void Cmd_AddCgameCommand( const char *cmd_name, const void *owner ) {
	Cmd_AddCommandInternal( cmd_name, NULL, qtrue, owner, NULL, NULL );
}


/*
============
Cmd_SetCommandCompletionFunc
============
*/
void Cmd_SetCommandCompletionFunc( const char *command, completionFunc_t complete ) {
	for( cmd_function_t *cmd = cmd_functions; cmd; cmd = cmd->next ) {
		if( !Q_stricmp( command, cmd->name ) ) {
			cmd->complete = complete;
			return;
		}
	}
}


/*
============
Cmd_GetCommandCompletionFunc

Returns the completion callback previously registered for this command, or
NULL if none was registered.  Used by the tab-completion handler so it can
query a command's completion function without triggering it.
============
*/
completionFunc_t Cmd_GetCommandCompletionFunc( const char *command ) {
	for ( const cmd_function_t *cmd = cmd_functions; cmd; cmd = cmd->next ) {
		if ( !Q_stricmp( command, cmd->name ) ) {
			return cmd->complete;
		}
	}

	return NULL;
}


/*
============
Cmd_RemoveCommand
============
*/
void Cmd_RemoveCommand( const char *cmd_name ) {
	cmd_function_t **back = &cmd_functions;
	while( 1 ) {
		cmd_function_t *cmd = *back;
		if ( !cmd ) {
			// command wasn't active
			return;
		}
		if ( !Q_stricmp( cmd_name, cmd->name ) ) {
			*back = cmd->next;
			++wired_cmd_revision;
			if ( cmd->binding ) {
				--wired_binding_count;
				cmd->binding->release( cmd->binding );
			}
			if (cmd->name) {
				Z_Free(cmd->name);
			}
			Z_Free (cmd);
			return;
		}
		back = &cmd->next;
	}
}


/*
============
Cmd_RemoveCommandSafe

Only remove commands with no associated function
============
*/
void Cmd_RemoveCommandSafe( const char *cmd_name )
{
	const cmd_function_t *cmd = Cmd_FindCommand( cmd_name );

	if( !cmd )
		return;
	if( cmd->function )
	{
		Com_Terminate( TERM_CLIENT_DROP, "Restricted source tried to remove "
			"system command \"%s\"", cmd_name );
		return;
	}

	Cmd_RemoveCommand( cmd_name );
}


/*
============
Cmd_RemoveCgameCommandsByOwner

Remove only the cgame commands registered by one owning cgame VM (the owner
token supplied at Cmd_AddCgameCommand time). Lets one client app's command set
be torn down without disturbing another app's. A NULL owner matches NOTHING
(engine commands carry a NULL owner and must never be swept here).
============
*/
static void wired_remove_owned_commands( const void *owner, const char *name )
{
	cmd_function_t **back = &cmd_functions;

	for ( ;; ) {
		cmd_function_t *cmd = *back;
		if ( cmd == NULL ) {
			return;
		}
		if ( !cmd->cgame || cmd->owner != owner || ( name && Q_stricmp( cmd->name, name ) ) ) {
			back = &cmd->next;
			continue;
		}
		*back = cmd->next;
		++wired_cmd_revision;
		if ( cmd->name ) {
			Z_Free( cmd->name );
		}
		Z_Free( cmd );
	}
}


void Cmd_RemoveCgameCommandsByOwner( const void *owner ) {
	if ( owner ) wired_remove_owned_commands( owner, NULL );
}

void wired_remove_cgame_command( const char *name, const void *owner ) {
	if ( owner && name ) wired_remove_owned_commands( owner, name );
}

void Cmd_CommandCompletion( void(*callback)(const char *s) ) {
	const cmd_function_t *cmd;

	for ( cmd = cmd_functions ; cmd ; cmd=cmd->next ) {
		if ( !cmd->cgame || Cmd_FindCommand( cmd->name ) == cmd ) callback( cmd->name );
	}
}


/*
============
Cmd_Exists

Returns qtrue when a command with the given name is registered.  Used by
the help system to distinguish between cvars and commands.
============
*/
qboolean Cmd_Exists( const char *cmd_name )
{
	if ( cmd_name == NULL || cmd_name[0] == '\0' )
		return qfalse;

	return Cmd_FindCommand( cmd_name ) != NULL ? qtrue : qfalse;
}


/*
============
Cmd_ForEachName

Iterates every registered command and invokes callback with its name.
Used by the searchhelp command to enumerate every command.
============
*/
void Cmd_ForEachName( void (*callback)( const char *cmd_name, void *userdata ), void *userdata )
{
	if ( callback == NULL )
		return;

	for ( const cmd_function_t *cmd = cmd_functions ; cmd ; cmd = cmd->next ) {
		if ( cmd->name ) {
			callback( cmd->name, userdata );
		}
	}
}


/*
============
Cmd_CompleteArgument
============
*/
qboolean Cmd_CompleteArgument( const char *command, const char *args, int argNum ) {
	for( const cmd_function_t *cmd = cmd_functions; cmd; cmd = cmd->next ) {
		if ( !Q_stricmp( command, cmd->name ) ) {
			if ( cmd->complete ) {
				cmd->complete( args, argNum );
			}
			return qtrue;
		}
	}

	return qfalse;
}


/*
============
Cmd_ExecuteString

A complete command line has been parsed, so try to execute it
============
*/
void Cmd_ExecuteString( const char *text ) {
	// execute the command line
	Cmd_TokenizeString( text );
	if ( !Cmd_Argc() ) {
		return;		// no tokens
	}

	// check registered command functions
	cmd_function_t *cmd, **prev;
	for ( prev = &cmd_functions ; *prev ; prev = &cmd->next ) {
		cmd = *prev;
		if ( !Q_stricmp( cmd_argv[0], cmd->name ) ) {
			// rearrange the links so that the command will be
			// near the head of the list next time it is used
			*prev = cmd->next;
			cmd->next = cmd_functions;
			cmd_functions = cmd;

			// perform the action
			if ( !cmd->function ) {
				// let the cgame or game handle it
				break;
			}
			cmd->function();

			return;
		}
	}

	// check cvars
	if ( Cvar_Command() ) {
		return;
	}

#ifndef HEADLESS
	// check client game commands
	if ( com_cl_running && com_cl_running->integer && CL_GameCommand() ) {
		return;
	}
#endif

	/* A server-game command can arrive from stdin/RCON/UI while the async map
	 * state machine is between SS_LOADING and SS_GAME.  SV_GameCommand cannot
	 * dispatch it yet; dropping it here loses operator intent and made an
	 * addbot issued after InitGame disappear on a warm nav-cache load.  Put the
	 * complete line back at the head and yield this command-buffer cycle. */
	if ( com_sv_running && com_sv_running->integer && !SV_IsSpawnIdle() ) {
		Cbuf_InsertText( text );
		cmd_wait = 1;
		Com_Log( SEV_DEBUG, LOG_CH(ch_system),
			"deferred server-game command during map transition: %s\n",
			Cmd_Argv( 0 ) );
		return;
	}

	// check server game commands
	if ( com_sv_running && com_sv_running->integer && SV_GameCommand() ) {
		return;
	}

#ifndef HEADLESS
	// send it as a server command if we are connected
	// this will usually result in a chat message
	CL_ForwardCommandToServer( text );
#endif
}


/*
============
Cmd_List_f
============
*/
static void Cmd_List_f( void )
{
	const char *match = ( Cmd_Argc() > 1 ) ? Cmd_Argv( 1 ) : NULL;
	int i = 0;
	for ( const cmd_function_t *cmd = cmd_functions ; cmd ; cmd=cmd->next ) {
		if ( match && !Com_Filter( match, cmd->name ) )
			continue;
		Com_Log( SEV_INFO, LOG_CH(ch_system), "%s\n", cmd->name );
		i++;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_system), "%i commands\n", i );
}


/*
==================
Cmd_CompleteCfgName
==================
*/
static void Cmd_CompleteCfgName( const char *args, int argNum ) {
	if ( argNum == 2 ) {
		Field_CompleteFilename( "", "cfg", qfalse, FS_MATCH_ANY | FS_MATCH_STICK | FS_MATCH_SUBDIRS );
	}
}


/*
==================
Cmd_CompleteWriteCfgName
==================
*/
void Cmd_CompleteWriteCfgName( const char *args, int argNum ) {
	if( argNum == 2 ) {
		Field_CompleteFilename( "", "cfg", qfalse, FS_MATCH_EXTERN | FS_MATCH_STICK );
	}
}


/*
============
Cmd_Init
============
*/
void Cmd_Init( void ) {
	Cmd_AddCommand ("cmdlist",Cmd_List_f);
	Cmd_AddCommand ("exec",Cmd_Exec_f);
	Cmd_AddCommand ("execq",Cmd_Exec_f);
	Cmd_SetCommandCompletionFunc( "exec", Cmd_CompleteCfgName );
	Cmd_SetCommandCompletionFunc( "execq", Cmd_CompleteCfgName );
	Cmd_AddCommand ("vstr",Cmd_Vstr_f);
	Cmd_SetCommandCompletionFunc( "vstr", Cvar_CompleteCvarName );
	Cmd_AddCommand ("+vstr", Cmd_VstrDown_f);
	Cmd_AddCommand ("-vstr", Cmd_VstrUp_f);
	Cmd_AddCommand ("echo",Cmd_Echo_f);
	Cmd_AddCommand ("wait", Cmd_Wait_f);
	Cmd_AddCommand ("waitms", Cmd_WaitMs_f);
}
