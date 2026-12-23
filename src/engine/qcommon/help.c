// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2017-2020 Gian 'myT' Schellenbaum (CNQ3 original)
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
help.c — CNQ3-style help system backport

Provides three user-facing commands:
  help <name>         Print the description, flags, range, and current value
                      of the named cvar or command.
  man  <name>         Alias for help.
  searchhelp <pat>    List every cvar/command whose name or description
                      contains the pattern (substring, case-insensitive).

The implementation relies on Wired's existing cvar->description field
(registered via Cvar_SetDescription).  It deliberately avoids the cnq3
"common_help.h"/"client_help.h" string-table machinery because Wired
already stores descriptions inline on the cvar struct.

This file also exposes `Help_LookupText` used by cl_console.c to render
a help panel below the input line when con_drawHelp is set.
===========================================================================
*/

#include "q_shared.h"
#include "qcommon.h"
LOG_DECLARE_CHANNEL( ch_system, "system" );

/* con_drawHelp bitmask flags */
#define HELP_FLAG_ENABLE	1	/* draw at all */
#define HELP_FLAG_ALWAYS	2	/* draw even if the token has no help text */
#define HELP_FLAG_MODULES	4	/* show [cvar|cmd] tag */
#define HELP_FLAG_ATTRIBS	8	/* show archive/latch/rom flag letters */

static cvar_t *con_drawHelp;


/*
============
Help_FormatFlags

Produces a small human-readable flag string like "[archive, latch]".
Writes nothing when the cvar has no notable flags.
============
*/
static void Help_FormatFlags( const cvar_t *var, char *out, int outSize )
{
	int used = 0;

	out[0] = '\0';

	if ( var == NULL )
		return;

	if ( var->flags & CVAR_ARCHIVE ) {
		used += Com_sprintf( out + used, outSize - used, "%sarchive", used ? ", " : "" );
	}
	if ( var->flags & CVAR_LATCH ) {
		used += Com_sprintf( out + used, outSize - used, "%slatch", used ? ", " : "" );
	}
	if ( var->flags & CVAR_ROM ) {
		used += Com_sprintf( out + used, outSize - used, "%sreadonly", used ? ", " : "" );
	}
	if ( var->flags & CVAR_INIT ) {
		used += Com_sprintf( out + used, outSize - used, "%sinit", used ? ", " : "" );
	}
	if ( var->flags & CVAR_USERINFO ) {
		used += Com_sprintf( out + used, outSize - used, "%suserinfo", used ? ", " : "" );
	}
	if ( var->flags & CVAR_SERVERINFO ) {
		used += Com_sprintf( out + used, outSize - used, "%sserverinfo", used ? ", " : "" );
	}
	if ( var->flags & CVAR_SYSTEMINFO ) {
		used += Com_sprintf( out + used, outSize - used, "%ssysteminfo", used ? ", " : "" );
	}
	if ( var->flags & CVAR_CHEAT ) {
		used += Com_sprintf( out + used, outSize - used, "%scheat", used ? ", " : "" );
	}
}


static const char *Help_TypeName( cvarType_t type )
{
	switch ( type ) {
	case CVT_STRING: return "string";
	case CVT_BOOL:   return "bool";
	case CVT_INT:    return "integer";
	case CVT_FLOAT:  return "float";
	case CVT_ENUM:   return "enum";
	default:         return "unknown";
	}
}


/*
============
Help_PrintCvar

Print all the known information about a cvar to the console.
============
*/
static void Help_PrintCvar( const cvar_t *var )
{
	char flagStr[256];

	Com_Log( SEV_INFO, LOG_CH(ch_system),
		"cvar " S_COLOR_WHITE "%s" S_COLOR_WHITE " (%s)\n",
		var->name, Help_TypeName( var->type ) );

	if ( var->description && var->description[0] ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  %s\n", var->description );
	}

	Com_Log( SEV_INFO, LOG_CH(ch_system), "  current: \"%s\"\n", var->string );
	if ( var->resetString && var->resetString[0] ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  default: \"%s\"\n", var->resetString );
	}
	if ( var->latchedString && var->latchedString[0] ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  latched: \"%s\"\n", var->latchedString );
	}

	// Type-specific info
	switch ( var->type ) {
	case CVT_BOOL:
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  values:  0/1 (also accepts true/false, yes/no, on/off)\n" );
		break;
	case CVT_INT:
		if ( var->typeMin != var->typeMax ) {
			Com_Log( SEV_INFO, LOG_CH(ch_system), "  range:   %d — %d\n",
				(int)var->typeMin, (int)var->typeMax );
		} else {
			if ( var->mins ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  min:     %s\n", var->mins );
			if ( var->maxs ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  max:     %s\n", var->maxs );
		}
		break;
	case CVT_FLOAT:
		if ( var->typeMin != var->typeMax ) {
			Com_Log( SEV_INFO, LOG_CH(ch_system), "  range:   %g — %g\n",
				var->typeMin, var->typeMax );
		} else {
			if ( var->mins ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  min:     %s\n", var->mins );
			if ( var->maxs ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  max:     %s\n", var->maxs );
		}
		break;
	case CVT_ENUM:
		if ( var->enumValues && var->enumCount > 0 ) {
			char evbuf[512];
			int ei, en = 0;
			evbuf[0] = '\0';
			for ( ei = 0; ei < var->enumCount; ei++ ) {
				int elen;
				if ( ei > 0 && en < (int)sizeof(evbuf) - 3 ) {
					evbuf[en++] = ',';
					evbuf[en++] = ' ';
				}
				elen = (int)strlen( var->enumValues[ei] );
				if ( en + elen >= (int)sizeof(evbuf) - 1 ) break;
				memcpy( evbuf + en, var->enumValues[ei], elen );
				en += elen;
			}
			evbuf[en] = '\0';
			Com_Log( SEV_INFO, LOG_CH(ch_system), "  values:  %s\n", evbuf );
		}
		break;
	default:
		if ( var->mins ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  min:     %s\n", var->mins );
		if ( var->maxs ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  max:     %s\n", var->maxs );
		break;
	}

	Help_FormatFlags( var, flagStr, sizeof( flagStr ) );
	if ( flagStr[0] ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  flags:   %s\n", flagStr );
	}
}


// Only show signatures for live commands. Cgame commands can disappear
// on disconnect and command arguments still use their native completers.
static const char *wired_usage( const char *name ) {
	static const struct { const char *name, *args; } usage[] = {
		{ "map", "\"map\"" }, { "devmap", "\"map\"" }, { "exec", "\"file.cfg\"" },
		{ "connect", "\"address\"" }, { "demo", "\"demo\"" },
		{ "bind", "\"key\", \"command\"" }, { "unbind", "\"key\"" },
		{ "say", "\"message\"" }, { "say_team", "\"message\"" }, { "tell", "\"player\", \"message\"" },
		{ "set", "\"cvar\", value" }, { "seta", "\"cvar\", value" },
		{ "toggle", "\"cvar\"" }, { "reset", "\"cvar\"" },
		{ "help", "\"command or cvar\"" }, { "man", "\"command or cvar\"" },
		{ "app_open", "\"app id\"" }, { "app_close", "id" },
		{ "app_focus", "id or \"shell\"" }, { "wait", "frames" },
		{ "app_list", "" }, { "quit", "" }, { "disconnect", "" }, { "vid_restart", "" }
	};
	for ( int i = 0; i < ARRAY_LEN( usage ); ++i )
		if ( !Q_stricmp( name, usage[i].name ) ) return usage[i].args;
	return "...";
}

// Resolve the active line without mutating the global command tokenizer.
// For set/help, prefer the target's help once its name is complete.
int wired_help_token( const char *line, int cursor, char *out, int size ) {
	const char *p = line + strspn( line, " \t" );
	if ( *p == '\\' || *p == '=' ) p++;
	p += strspn( p, " \t" );
	if ( !strncmp( p, "wired.cmd.", 10 ) ) p += 10;
	else if ( !strncmp( p, "wired.cvar.", 11 ) ) p += 11;
	int n = strcspn( p, " \t(=,)\r\n" );
	out[0] = 0;
	if ( !n || n >= size ) return 0;
	memcpy( out, p, n );
	out[n] = 0;
	const char *arg = p + n;
	if ( *arg && ( !Q_stricmp( out, "set" ) || !Q_stricmp( out, "seta" ) ||
		!Q_stricmp( out, "toggle" ) || !Q_stricmp( out, "reset" ) ||
		!Q_stricmp( out, "help" ) || !Q_stricmp( out, "man" ) ) ) {
		arg += strspn( arg, " (\t'\"" );
		int len = strcspn( arg, " \t,'\")\r\n" );
		if ( len && len < size && cursor >= arg - line ) {
			char target[MAX_EDIT_LINE];
			if ( len < (int)sizeof(target) ) {
				memcpy( target, arg, len );
				target[len] = 0;
				if ( Cvar_FindVarPublic( target ) || Cmd_Exists( target ) ) {
					Q_strncpyz( out, target, size );
					return arg - line;
				}
			}
		}
	}
	return p - line;
}

/*
============
Help_PrintCommand
============
*/
static void Help_PrintCommand( const char *name )
{
	Com_Log( SEV_INFO, LOG_CH(ch_system), "command " S_COLOR_WHITE "%s\n", name );
	const wired_cmd_binding_t *binding = wired_cmd_binding( name );
	if ( binding && *binding->help ) Com_Log( SEV_INFO, LOG_CH(ch_system), "  %s\n", binding->help );
	const char *usage = wired_usage( name );
	Com_Log( SEV_INFO, LOG_CH(ch_system), "  Lua  wired.cmd.%s(%s)\n", name, usage );
}


/*
============
Cmd_Help_f

help <name>  /  man <name>
============
*/
static void Cmd_Help_f( void )
{
	const char *arg0 = Cmd_Argv( 0 );

	if ( Cmd_Argc() != 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "usage: %s <cvar|cmd>\n", arg0 );
		return;
	}

	const char *name = Cmd_Argv( 1 );
	cvar_t *var = Cvar_FindVarPublic( name );
	if ( var != NULL ) {
		Help_PrintCvar( var );
		return;
	}

	if ( Cmd_Exists( name ) ) {
		Help_PrintCommand( name );
		return;
	}

	Com_Log( SEV_INFO, LOG_CH(ch_system), "No cvar or command named '%s'.\n", name );
}


/*
============
Help_SearchCvarCallback
============
*/
typedef struct {
	const char	*pattern;
	int			matches;
} helpSearchCtx_t;

static void Help_SearchCvarCallback( cvar_t *var, void *userdata )
{
	helpSearchCtx_t *ctx = (helpSearchCtx_t *)userdata;
	qboolean match = qfalse;

	if ( Q_stristr( var->name, ctx->pattern ) ) {
		match = qtrue;
	} else if ( var->description && Q_stristr( var->description, ctx->pattern ) ) {
		match = qtrue;
	}

	if ( match ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  " S_COLOR_YELLOW "cvar " S_COLOR_WHITE "%s" S_COLOR_WHITE, var->name );
		if ( var->description && var->description[0] ) {
			Com_Log( SEV_INFO, LOG_CH(ch_system), " - %s", var->description );
		}
		Com_Log( SEV_INFO, LOG_CH(ch_system), "\n" );
		ctx->matches++;
	}
}

static void Help_SearchCmdCallback( const char *cmd_name, void *userdata )
{
	helpSearchCtx_t *ctx = (helpSearchCtx_t *)userdata;

	const wired_cmd_binding_t *binding = wired_cmd_binding( cmd_name );
	if ( Q_stristr( cmd_name, ctx->pattern ) || ( binding && Q_stristr( binding->help, ctx->pattern ) ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "  " S_COLOR_YELLOW "command " S_COLOR_WHITE "%s\n", cmd_name );
		ctx->matches++;
	}
}


/*
============
Cmd_SearchHelp_f
============
*/
static void Cmd_SearchHelp_f( void )
{
	helpSearchCtx_t ctx;

	if ( Cmd_Argc() != 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "usage: searchhelp <pattern>\n" );
		return;
	}

	ctx.pattern = Cmd_Argv( 1 );
	ctx.matches = 0;

	Cvar_ForEach( Help_SearchCvarCallback, &ctx );
	Cmd_ForEachName( Help_SearchCmdCallback, &ctx );

	Com_Log( SEV_INFO, LOG_CH(ch_system), "%i match%s for '%s'.\n",
		ctx.matches, ctx.matches == 1 ? "" : "es", ctx.pattern );
}


/*
============
Help_LookupText

Used by cl_console.c to render a help panel below the input line.
Fills `out` with a single-line summary for the given token and returns
qtrue if something was written.

Style is controlled by con_drawHelp's bit flags:
  bit 1 (HELP_FLAG_ENABLE)  required to render anything
  bit 2 (HELP_FLAG_ALWAYS)  render the token even if it has no help
  bit 4 (HELP_FLAG_MODULES) prepend the type tag ("cvar" / "cmd")
  bit 8 (HELP_FLAG_ATTRIBS) append the flag letters (A/L/R/...)
============
*/
qboolean Help_LookupText( const char *token, char *out, int outSize )
{
	if ( out == NULL || outSize <= 0 )
		return qfalse;
	out[0] = '\0';

	if ( token == NULL || token[0] == '\0' )
		return qfalse;

	if ( con_drawHelp == NULL )
		return qfalse;

	int flags = con_drawHelp->integer;
	if ( !( flags & HELP_FLAG_ENABLE ) )
		return qfalse;

	cvar_t *var = Cvar_FindVarPublic( token );
	if ( var != NULL ) {
		qboolean haveText = ( var->description && var->description[0] ) ? qtrue : qfalse;
		char attribBuf[32];
		attribBuf[0] = '\0';
		if ( flags & HELP_FLAG_ATTRIBS ) {
			int ap = 0;
			if ( var->flags & CVAR_ARCHIVE )  attribBuf[ap++] = 'A';
			if ( var->flags & CVAR_LATCH )    attribBuf[ap++] = 'L';
			if ( var->flags & CVAR_ROM )      attribBuf[ap++] = 'R';
			if ( var->flags & CVAR_CHEAT )    attribBuf[ap++] = 'C';
			if ( var->flags & CVAR_USERINFO ) attribBuf[ap++] = 'U';
			attribBuf[ap] = '\0';
		}

		char values[160] = "";
		if ( !(var->flags & CVAR_PRIVATE) && !Q_stristr( var->name, "password" ) ) {
			Com_sprintf( values, sizeof(values), " = %.32s  default %.32s", var->string,
				var->resetString ? var->resetString : "" );
			if ( var->latchedString ) {
				size_t used = strlen(values);
				Com_sprintf( values + used, sizeof(values) - used, "  pending %.32s", var->latchedString );
			}
		}
		Com_sprintf( out, outSize, "%s%s%s%s%s%s%s",
			flags & HELP_FLAG_MODULES ? "[cvar] " : "", var->name,
			*attribBuf ? " " : "", attribBuf, values,
			haveText ? "  " : "", haveText ? var->description : (flags & HELP_FLAG_ALWAYS ? " (no help)" : "") );
		out[strcspn( out, "\r\n" )] = 0;
		return qtrue;
	}

	if ( Cmd_Exists( token ) ) {
		const char *usage = wired_usage( token );
		const wired_cmd_binding_t *binding = wired_cmd_binding( token );
		Com_sprintf( out, outSize, "%s%s(%s)%s%s%s", flags & HELP_FLAG_MODULES ? "[cmd] " : "",
			token, usage, Cmd_GetCommandCompletionFunc( token ) ? "  [Tab]" : "",
			binding && *binding->help ? "  " : "", binding ? binding->help : "" );
		return qtrue;
	}

	return qfalse;
}


// Migration hints are display-only. Show an actual argument only when
// the legacy input has an unambiguous, printable Lua representation.
qboolean wired_help_line( const char *line, const char *token, char *out, int size ) {
	if ( *line != '\\' ) {
		const char *p = line + strspn( line, " \t=" );
		if ( *token && !strncmp( p, token, strlen(token) ) && wired_focused_export( token ) ) {
			Com_sprintf( out, size, "%s(...)  [focused instance]", token );
			return qtrue;
		}
		return Help_LookupText( token, out, size );
	}
	char summary[MAX_STRING_CHARS];
	if ( !Help_LookupText( token, summary, sizeof(summary) ) ) return qfalse;
	const char *cmd = line + 1;
	cmd += strspn( cmd, " \t" );
	const char *args = cmd + strcspn( cmd, " \t" );
	args += strspn( args, " \t" );
	if ( Cvar_FindVarPublic( token ) ) {
		if ( !Q_stricmpn( cmd, "set ", 4 ) || !Q_stricmpn( cmd, "seta ", 5 ) ) {
			args += strcspn( args, " \t" );
			args += strspn( args, " \t" );
		}
		char *end;
		strtod( args, &end );
		const char *example = end != args && !*end &&
			strspn( args, "-.0123456789" ) == strlen( args ) ? args : "value";
		Com_sprintf( out, size, "Lua  %s = %s  |  %s", token, example, summary );
	} else {
		const char *usage = wired_usage( token );
		if ( *args && *usage == '"' && !strchr( usage, ',' ) &&
			!strpbrk( args, "\\\";\r\n" ) && (!strpbrk( args, " \t" ) ||
			!Q_stricmp( token, "say" ) || !Q_stricmp( token, "say_team" )) ) {
			Com_sprintf( out, size, "Lua  %s(\"%s\")%s", token, args,
				Cmd_GetCommandCompletionFunc( token ) ? "  [Tab]" : "" );
		} else Com_sprintf( out, size, "Lua  %s", summary );
	}
	return qtrue;
}

/*
============
Help_IsKnownCvar / Help_IsKnownCommand

Used by the console input renderer for syntax highlighting.
============
*/
qboolean Help_IsKnownCvar( const char *token )
{
	if ( token == NULL || token[0] == '\0' )
		return qfalse;
	return Cvar_FindVarPublic( token ) != NULL ? qtrue : qfalse;
}

qboolean Help_IsKnownCommand( const char *token )
{
	if ( token == NULL || token[0] == '\0' )
		return qfalse;
	return Cmd_Exists( token );
}


/*
============
Help_Init

Registers the help/man/searchhelp commands and the con_drawHelp cvar.
Called from Com_Init after Cmd_Init.
============
*/
void Help_Init( void )
{
	static const cvarDesc_t d = CVAR_INT( "con_drawHelp", "1", CVAR_ARCHIVE,
		"Console help panel bitmask:\n"
		"  1 = enable\n"
		"  2 = show even when no help text\n"
		"  4 = show module (cvar|cmd)\n"
		"  8 = show attribute letters (A/L/R/C/U)", 0, 15 );
	con_drawHelp = Cvar_Register( &d );

	Cmd_AddCommand( "help", Cmd_Help_f );
	Cmd_AddCommand( "man", Cmd_Help_f );
	Cmd_AddCommand( "searchhelp", Cmd_SearchHelp_f );
}
