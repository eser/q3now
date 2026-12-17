// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
event.c — Event primitive stubs (V1)

DO NOT implement real dispatch here. Stop per the spec: no async dispatch,
no attributes, no per-subsystem categories in V1. Each function emits a
once-only debug log entry and returns a no-op value.
===========================================================================
*/
#include "q_shared.h"
#include "qcommon.h"
#include "event.h"
LOG_DECLARE_CHANNEL( ch_system, "system" );

void Event_RegisterType( event_type_t type )
{
    static qboolean warned = qfalse;
    if ( !warned ) {
        Com_Log( SEV_INFO, LOG_CH(ch_system), "Event_RegisterType: TODO V2\n" );
        warned = qtrue;
    }
    (void)type;
}

event_subscription_t *Event_Subscribe( event_type_t type,
                                        event_handler_fn handler,
                                        void *ctx )
{
    static qboolean warned = qfalse;
    if ( !warned ) {
        Com_Log( SEV_INFO, LOG_CH(ch_system), "Event_Subscribe: TODO V2\n" );
        warned = qtrue;
    }
    (void)type; (void)handler; (void)ctx;
    return NULL;
}

void Event_Unsubscribe( event_subscription_t *sub )
{
    static qboolean warned = qfalse;
    if ( !warned ) {
        Com_Log( SEV_INFO, LOG_CH(ch_system), "Event_Unsubscribe: TODO V2\n" );
        warned = qtrue;
    }
    (void)sub;
}

void Event_Emit( event_type_t type, const void *data, int data_size )
{
    static qboolean warned = qfalse;
    if ( !warned ) {
        Com_Log( SEV_INFO, LOG_CH(ch_system), "Event_Emit: TODO V2\n" );
        warned = qtrue;
    }
    (void)type; (void)data; (void)data_size;
}

// =========================================================================
// WiredCoreEvents bus
// =========================================================================

#define WCE_MAX_HANDLERS       16
#define WCE_MAX_DISPATCH_DEPTH  8

typedef struct {
    wce_event_handler_fn fn;
    void                *userdata;
} wce_handler_slot_t;

static wce_handler_slot_t handlers[WCE_COUNT][WCE_PRIORITY_COUNT][WCE_MAX_HANDLERS];
static int                handlerCount[WCE_COUNT][WCE_PRIORITY_COUNT];
static qboolean           wce_initialized = qfalse;

void WiredCoreEvents_Init( void ) {
    memset( handlers, 0, sizeof(handlers) );
    memset( handlerCount, 0, sizeof(handlerCount) );
    wce_initialized = qtrue;
    Com_Log( SEV_INFO, LOG_CH(ch_system), "WiredCoreEvents: initialized\n" );
}

void WiredCoreEvents_Shutdown( void ) {
    memset( handlers, 0, sizeof(handlers) );
    memset( handlerCount, 0, sizeof(handlerCount) );
    wce_initialized = qfalse;
}

void WiredCoreEvents_Register( wce_event_type_t type, wce_event_priority_t priority,
                                wce_event_handler_fn fn, void *userdata ) {
    int i, count;

    if ( !wce_initialized || !fn ) return;
    if ( type <= WCE_NONE || type >= WCE_COUNT ) return;
    if ( priority < 0 || priority >= WCE_PRIORITY_COUNT ) return;

    count = handlerCount[type][priority];

    for ( i = 0; i < count; i++ ) {
        if ( handlers[type][priority][i].fn == fn &&
             handlers[type][priority][i].userdata == userdata ) {
            return; // duplicate — no-op
        }
    }

    if ( count >= WCE_MAX_HANDLERS ) {
        Com_Log( SEV_INFO, LOG_CH(ch_system), "WiredCoreEvents_Register: table full (type=%d pri=%d)\n", type, priority );
        return;
    }

    handlers[type][priority][count].fn       = fn;
    handlers[type][priority][count].userdata = userdata;
    handlerCount[type][priority]++;
}

void WiredCoreEvents_Unregister( wce_event_type_t type, wce_event_priority_t priority,
                                  wce_event_handler_fn fn, void *userdata ) {
    int i, count;

    if ( !wce_initialized ) return;
    if ( type <= WCE_NONE || type >= WCE_COUNT ) return;
    if ( priority < 0 || priority >= WCE_PRIORITY_COUNT ) return;

    count = handlerCount[type][priority];
    for ( i = 0; i < count; i++ ) {
        if ( handlers[type][priority][i].fn == fn &&
             handlers[type][priority][i].userdata == userdata ) {
            int j;
            for ( j = i; j < count - 1; j++ ) {
                handlers[type][priority][j] = handlers[type][priority][j + 1];
            }
            memset( &handlers[type][priority][count - 1], 0, sizeof(wce_handler_slot_t) );
            handlerCount[type][priority]--;
            return;
        }
    }
}

void WiredCoreEvents_Dispatch( const wce_event_data_t *data ) {
    /*
     * Re-entrancy guard: handlers may dispatch new events during handling
     * (e.g., Lua onPlayerDeath -> game.say -> WCE_PLAYER_CHAT).
     * Expected real-world depth is 2-3. WCE_MAX_DISPATCH_DEPTH = 8 gives
     * headroom while catching infinite recursion before stack overflow.
     */
    static int dispatchDepth = 0;
    int p, i;

    if ( !wce_initialized || !data ) return;
    if ( data->type <= WCE_NONE || data->type >= WCE_COUNT ) return;

    if ( dispatchDepth >= WCE_MAX_DISPATCH_DEPTH ) {
        Com_Log( SEV_WARN, LOG_CH(ch_system), "WiredCoreEvents_Dispatch: max depth %d exceeded for event %d, dropping\n",
            WCE_MAX_DISPATCH_DEPTH, (int)data->type );
        return;
    }

    dispatchDepth++;

    for ( p = 0; p < WCE_PRIORITY_COUNT; p++ ) {
        int count = handlerCount[data->type][p];
        for ( i = 0; i < count; i++ ) {
            handlers[data->type][p][i].fn( data, handlers[data->type][p][i].userdata );
        }
    }

    dispatchDepth--;
}

void WiredCoreEvents_DispatchSimple( wce_event_type_t type, int clientNum ) {
    wce_event_data_t d;
    memset( &d, 0, sizeof(d) );
    d.type      = type;
    d.clientNum = clientNum;
    WiredCoreEvents_Dispatch( &d );
}

void WiredCoreEvents_DispatchWithOrigin( wce_event_type_t type, int clientNum, const vec3_t origin ) {
    wce_event_data_t d;
    memset( &d, 0, sizeof(d) );
    d.type      = type;
    d.clientNum = clientNum;
    VectorCopy( origin, d.origin );
    WiredCoreEvents_Dispatch( &d );
}

void WiredCoreEvents_DispatchWithText( wce_event_type_t type, int clientNum, const char *text ) {
    wce_event_data_t d;
    memset( &d, 0, sizeof(d) );
    d.type      = type;
    d.clientNum = clientNum;
    if ( text ) {
        Q_strncpyz( d.text, text, sizeof(d.text) );
    }
    WiredCoreEvents_Dispatch( &d );
}


// =========================================================================
// Q3 event queue — extracted from common.c
// =========================================================================

#define MAX_PUSHED_EVENTS   256
static int          com_pushedEventsHead = 0;
static int          com_pushedEventsTail = 0;
static sysEvent_t   com_pushedEvents[ MAX_PUSHED_EVENTS ];

#define MAX_QUED_EVENTS     128
#define MASK_QUED_EVENTS    ( MAX_QUED_EVENTS - 1 )

static sysEvent_t           eventQue[ MAX_QUED_EVENTS ];
static sysEvent_t          *lastEvent = eventQue + MAX_QUED_EVENTS - 1;
static unsigned int         eventHead = 0;
static unsigned int         eventTail = 0;

static const char *Sys_EventName( sysEventType_t evType ) {
	static const char *evNames[ SE_MAX ] = {
		"SE_NONE",
		"SE_KEY",
		"SE_CHAR",
		"SE_MOUSE",
		"SE_JOYSTICK_AXIS",
		"SE_CONSOLE"
	};

	if ( (unsigned)evType >= ARRAY_LEN( evNames ) ) {
		return "SE_UNKNOWN";
	}
	return evNames[evType];
}

void Sys_QueEvent( uint64_t evTime, sysEventType_t evType, int value, int value2, int ptrLength, void *ptr ) {
	sysEvent_t	*ev;

	if ( evTime == 0 ) {
		evTime = (uint64_t)Sys_NanoTime();   // ns timestamp (see sysEvent_t.evTime)
	}

	// try to combine all sequential mouse moves in one event. SE_MOUSE carries
	// dx/dy as bit-cast float, so the merge must sum in float — an integer +=
	// would add the float bit patterns and corrupt the delta.
	if ( evType == SE_MOUSE && lastEvent->evType == SE_MOUSE && eventHead != eventTail ) {
		lastEvent->evValue  = SE_MouseEnc( SE_MouseDec( lastEvent->evValue )  + SE_MouseDec( value ) );
		lastEvent->evValue2 = SE_MouseEnc( SE_MouseDec( lastEvent->evValue2 ) + SE_MouseDec( value2 ) );
		lastEvent->evTime = evTime;
		return;
	}

	ev = &eventQue[ eventHead & MASK_QUED_EVENTS ];

	if ( eventHead - eventTail >= MAX_QUED_EVENTS ) {
		Com_Log( SEV_INFO, LOG_CH(ch_system), "%s(type=%s,keys=(%i,%i),time=%llu): overflow\n", __func__, Sys_EventName( evType ), value, value2, (unsigned long long)evTime );
		// we are discarding an event, but don't leak memory
		if ( ev->evPtr ) {
			Z_Free( ev->evPtr );
		}
		eventTail++;
	}

	eventHead++;

	ev->evTime = evTime;
	ev->evType = evType;
	ev->evValue = value;
	ev->evValue2 = value2;
	ev->evPtrLength = ptrLength;
	ev->evPtr = ptr;

	lastEvent = ev;
}

#ifndef HEADLESS
void wired_sample_late_motion( void ) {
	// Journal playback and pushed events own their order. Leave buttons,
	// console commands and all following motion to the regular event pump.
	if ( com_journalFile != FS_INVALID_HANDLE || com_pushedEventsHead != com_pushedEventsTail )
		return;
	Sys_SendKeyEvents();
	while ( eventTail != eventHead ) {
		const sysEvent_t *event = &eventQue[eventTail & MASK_QUED_EVENTS];
		if ( event->evType != SE_MOUSE || event->evPtr ) break;
		++eventTail;
		CL_MouseEvent( SE_MouseDec( event->evValue ), SE_MouseDec( event->evValue2 ) );
	}
}
#endif

static sysEvent_t Com_GetSystemEvent( void ) {
	sysEvent_t  ev;
	const char	*s;
	uint64_t	evTime;

	// return if we have data
	if ( eventHead - eventTail > 0 )
		return eventQue[ ( eventTail++ ) & MASK_QUED_EVENTS ];

	Sys_SendKeyEvents();

	evTime = (uint64_t)Sys_NanoTime();   // ns timestamp (see sysEvent_t.evTime)

	// check for console commands
	s = Sys_ConsoleInput();
	if ( s )
	{
		char  *b;
		int   len;

		len = strlen( s ) + 1;
		b = Z_Malloc( len );
		strcpy( b, s );
		Sys_QueEvent( evTime, SE_CONSOLE, 0, 0, len, b );
	}

	// return if we have data
	if ( eventHead - eventTail > 0 )
		return eventQue[ ( eventTail++ ) & MASK_QUED_EVENTS ];

	// create an empty event to return
	memset( &ev, 0, sizeof( ev ) );
	ev.evTime = evTime;

	return ev;
}

static sysEvent_t Com_GetRealEvent( void ) {

	// get or save an event from/to the journal file
	if ( com_journalFile != FS_INVALID_HANDLE ) {
		int			r;
		sysEvent_t	ev;

		if ( com_journal->integer == 2 ) {
			Sys_SendKeyEvents();
			r = FS_Read( &ev, sizeof(ev), com_journalFile );
			if ( r != sizeof(ev) ) {
				Com_Terminate( TERM_UNRECOVERABLE, "Error reading from journal file" );
			}
			if ( ev.evPtrLength ) {
				ev.evPtr = Z_Malloc( ev.evPtrLength );
				r = FS_Read( ev.evPtr, ev.evPtrLength, com_journalFile );
				if ( r != ev.evPtrLength ) {
					Com_Terminate( TERM_UNRECOVERABLE, "Error reading from journal file" );
				}
			}
		} else {
			ev = Com_GetSystemEvent();

			// write the journal value out if needed
			if ( com_journal->integer == 1 ) {
				r = FS_Write( &ev, sizeof(ev), com_journalFile );
				if ( r != sizeof(ev) ) {
					Com_Terminate( TERM_UNRECOVERABLE, "Error writing to journal file" );
				}
				if ( ev.evPtrLength ) {
					r = FS_Write( ev.evPtr, ev.evPtrLength, com_journalFile );
					if ( r != ev.evPtrLength ) {
						Com_Terminate( TERM_UNRECOVERABLE, "Error writing to journal file" );
					}
				}
			}
		}

		return ev;
	}

	return Com_GetSystemEvent();
}

void Com_InitPushEvent( void ) {
	memset( com_pushedEvents, 0, sizeof(com_pushedEvents) );
	com_pushedEventsHead = 0;
	com_pushedEventsTail = 0;
}

static void Com_PushEvent( const sysEvent_t *event ) {
	sysEvent_t		*ev;
	static int printedWarning = 0;

	ev = &com_pushedEvents[ com_pushedEventsHead & (MAX_PUSHED_EVENTS-1) ];

	if ( com_pushedEventsHead - com_pushedEventsTail >= MAX_PUSHED_EVENTS ) {

		// don't print the warning constantly, or it can give time for more...
		if ( !printedWarning ) {
			printedWarning = qtrue;
			Com_Log( SEV_INFO, LOG_CH(ch_system), "WARNING: Com_PushEvent overflow\n" );
		}

		if ( ev->evPtr ) {
			Z_Free( ev->evPtr );
		}
		com_pushedEventsTail++;
	} else {
		printedWarning = qfalse;
	}

	*ev = *event;
	com_pushedEventsHead++;
}

static sysEvent_t Com_GetEvent( void ) {
	if ( com_pushedEventsHead - com_pushedEventsTail > 0 ) {
		return com_pushedEvents[ (com_pushedEventsTail++) & (MAX_PUSHED_EVENTS-1) ];
	}
	return Com_GetRealEvent();
}

void Com_RunAndTimeServerPacket( const netadr_t *evFrom, msg_t *buf ) {
	int		t1, t2, msec;

	t1 = 0;

	if ( com_speeds->integer ) {
		t1 = Sys_Milliseconds ();
	}

	SV_PacketEvent( evFrom, buf );

	if ( com_speeds->integer ) {
		t2 = Sys_Milliseconds ();
		msec = t2 - t1;
		(void)msec;
	}
}

int Com_EventLoop( void ) {
	sysEvent_t	ev;

#ifndef HEADLESS
	byte		bufData[ MAX_MSGLEN_BUF ];
	msg_t		buf;

	MSG_Init( &buf, bufData, MAX_MSGLEN );
#endif // !HEADLESS

	while ( 1 ) {
		ev = Com_GetEvent();

		// if no more events are available
		if ( ev.evType == SE_NONE ) {
			// manually send packet events for the loopback channel
#ifndef HEADLESS
			netadr_t evFrom;
			while ( NET_GetLoopPacket( NS_CLIENT, &evFrom, &buf ) ) {
				CL_PacketEvent( &evFrom, &buf );
			}
			while ( NET_GetLoopPacket( NS_SERVER, &evFrom, &buf ) ) {
				// if the server just shut down, flush the events
				if ( com_sv_running->integer ) {
					Com_RunAndTimeServerPacket( &evFrom, &buf );
				}
			}
#endif // !HEADLESS
			// Com_EventLoop's contract is ms; evTime is stored ns — convert.
			return (int)( ev.evTime / 1000000ULL );
		}

		switch ( ev.evType ) {
#ifndef HEADLESS
		case SE_KEY:
			// CL_KeyEvent expects ms; evTime is ns — convert at the boundary.
			CL_KeyEvent( ev.evValue, ev.evValue2, (unsigned)( ev.evTime / 1000000ULL ) );
			break;
		case SE_CHAR:
			CL_CharEvent( ev.evValue );
			break;
		case SE_MOUSE:
			// SE_MOUSE dx/dy are bit-cast float — decode before dispatch.
			CL_MouseEvent( SE_MouseDec( ev.evValue ), SE_MouseDec( ev.evValue2 ) );
			break;
		case SE_JOYSTICK_AXIS:
			// CL_JoystickEvent expects ms; evTime is ns — convert at the boundary.
			CL_JoystickEvent( ev.evValue, ev.evValue2, (int)( ev.evTime / 1000000ULL ) );
			break;
#endif // !HEADLESS
		case SE_CONSOLE:
			Cbuf_AddText( (char *)ev.evPtr );
			Cbuf_AddText( "\n" );
			break;
		default:
				Com_Terminate( TERM_UNRECOVERABLE, "Com_EventLoop: bad event type %i", ev.evType );
			break;
		}

		// free any block data
		if ( ev.evPtr ) {
			Z_Free( ev.evPtr );
			ev.evPtr = NULL;
		}
	}

	return 0;	// never reached
}

int Com_Milliseconds( void ) {

	sysEvent_t	ev;

	// get events and push them until we get a null event with the current time
	do {
		ev = Com_GetRealEvent();
		if ( ev.evType != SE_NONE ) {
			Com_PushEvent( &ev );
		}
	} while ( ev.evType != SE_NONE );

	// Com_Milliseconds returns ms; evTime is stored ns — convert.
	return (int)( ev.evTime / 1000000ULL );
}
