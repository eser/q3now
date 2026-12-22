// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
/* Diagnostic only. Stream QPC events for one Wired thread. No stacks,
 * filenames, command lines or other processes' thread ids are recorded. */
#define _WIN32_WINNT 0x0a00
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <objbase.h>
#include <evntrace.h>
#include <evntcons.h>
#include <stdio.h>
#include <stddef.h>
#include <stdlib.h>
#include <wchar.h>
#include <string.h>

static TRACEHANDLE reader;
static DWORD tid;
static int offline, switched_out;
static const GUID threads = {0x3d6fa8d1,0xfe05,0x11d0,{0x9d,0xda,0,0xc0,0x4f,0xd7,0xba,0x7c}};
static const GUID faults  = {0x3d6fa8d3,0xfe05,0x11d0,{0x9d,0xda,0,0xc0,0x4f,0xd7,0xba,0x7c}};
static const GUID disk    = {0x3d6fa8d4,0xfe05,0x11d0,{0x9d,0xda,0,0xc0,0x4f,0xd7,0xba,0x7c}};

static DWORD wired_payload_u32( EVENT_RECORD *r, unsigned offset ) {
	DWORD id = 0;
	if ( r->UserDataLength >= offset + sizeof(id) )
		memcpy( &id, (const char *)r->UserData + offset, sizeof(id) );
	return id;
}

/* GPUView-Present, DxgKrnl QueuePacket Start/Stop v1. Completions can
 * arrive on a kernel thread. Match only this worker's submissions and
 * never export kernel addresses. A collision drops evidence. */
static const GUID dxg = {0x802ec45a,0x1e99,0x4b83,{0x99,0x20,0x87,0xc9,0x82,0x77,0xba,0x9d}};
static int wired_present_complete( EVENT_RECORD *r, unsigned ptr ) {
	static struct packet { ULONGLONG context, address; DWORD sequence; } pending[256];
	const EVENT_HEADER *h = &r->EventHeader;
	const unsigned id = h->EventDescriptor.Id;
	if ( h->EventDescriptor.Version != 1 || (id != 178 && id != 180) ) return 0;
	const unsigned offset = id == 178 ? 2 * ptr + 28 : ptr + 16;
	if ( r->UserDataLength < offset + ptr ) return 0;
	ULONGLONG context = 0, address = 0;
	memcpy( &context, r->UserData, ptr );
	memcpy( &address, (const char *)r->UserData + offset, ptr );
	if ( !address || !context ) return 0;
	DWORD sequence = wired_payload_u32( r, ptr + 4 );
	struct packet *p = &pending[sequence % 256];
	if ( id == 178 ) {
		if ( h->ThreadId == tid && wired_payload_u32( r, ptr + 24 ) ) {
			p->context = context;
			p->address = address;
			p->sequence = sequence;
		}
		return 0;
	}
	if ( p->address != address || p->context != context || p->sequence != sequence ) return 0;
	p->address = 0;
	return !wired_payload_u32( r, ptr + 8 ) && !wired_payload_u32( r, ptr + 12 );
}

/* Offline GPUView, 64-bit DxgKrnl layouts only. Track device and context
 * lifetimes, including trace rundown. Emit timing only for a different
 * process on the last observed worker present's adapter and node. */
static ULONGLONG wired_payload_u64( EVENT_RECORD *r, unsigned offset ) {
	ULONGLONG value;
	memcpy( &value, (const char *)r->UserData + offset, sizeof(value) );
	return value;
}

static unsigned wired_slot( ULONGLONG key ) {
	return (unsigned)((key >> 4) ^ (key >> 16)) & 4095;
}

static void wired_present_dma( EVENT_RECORD *r ) {
	static struct device { ULONGLONG key, adapter, pid; } devices[4096];
	static struct context {
		ULONGLONG key, device, submission;
		DWORD node, sequence;
		LONGLONG start;
	} contexts[4096];
	static ULONGLONG target;
	const EVENT_HEADER *h = &r->EventHeader;
	unsigned id = h->EventDescriptor.Id, version = h->EventDescriptor.Version;
	if ( id >= 27 && id <= 29 && version == 2 && r->UserDataLength >= 28 ) {
		ULONGLONG key = wired_payload_u64( r, 20 );
		struct device *d = &devices[wired_slot(key)];
		if ( id != 28 )
			*d = (struct device){ key, wired_payload_u64(r, 8), wired_payload_u64(r, 0) };
		else if ( d->key == key ) d->key = 0;
		return;
	}
	if ( id >= 30 && id <= 32 && version == 0 && r->UserDataLength >= 48 ) {
		ULONGLONG key = wired_payload_u64( r, 40 );
		struct context *c = &contexts[wired_slot(key)];
		if ( target == key ) target = 0;
		*c = (struct context){ .key = id == 31 ? 0 : key,
			.device = wired_payload_u64(r, 0), .node = wired_payload_u32(r, 8) };
		return;
	}
	if ( id == 178 && version == 1 && h->ThreadId == tid && r->UserDataLength >= 52 &&
			wired_payload_u32(r, 32) ) target = wired_payload_u64(r, 0);
	if ( (id != 175 && id != 176) || r->UserDataLength < 28 ) return;
	ULONGLONG key = wired_payload_u64( r, 0 );
	struct context *c = &contexts[wired_slot(key)];
	if ( !key || c->key != key ) return;
	if ( id == 175 ) {
		c->start = 0;
		if ( version != 1 || r->UserDataLength < 32 ) return;
		c->submission = wired_payload_u64( r, 20 );
		c->sequence = wired_payload_u32( r, 28 );
		c->start = h->TimeStamp.QuadPart;
		return;
	}
	LONGLONG start = c->start;
	c->start = 0;
	if ( !switched_out || version || !target || !start || start >= h->TimeStamp.QuadPart ||
			wired_payload_u32(r, 24) || c->sequence != wired_payload_u32(r, 20) ||
			c->submission != wired_payload_u64(r, 12) ) return;
	struct context *p = &contexts[wired_slot(target)];
	if ( p->key != target || p->node != c->node || !p->device || !c->device ) return;
	struct device *own = &devices[wired_slot(p->device)], *other = &devices[wired_slot(c->device)];
	if ( own->key == p->device && other->key == c->device && own->adapter &&
			own->adapter == other->adapter && own->pid && other->pid && own->pid != other->pid )
		printf( "%lld,other_dma,%lld\n", h->TimeStamp.QuadPart, start );
}

static void WINAPI wired_kernel_event( EVENT_RECORD *r ) {
	const EVENT_HEADER *h = &r->EventHeader;
	const unsigned op = h->EventDescriptor.Opcode;
	const unsigned ptr = h->Flags & EVENT_HEADER_FLAG_32_BIT_HEADER ? 4 : 8;
	const char *kind = NULL;
	if ( IsEqualGUID( &h->ProviderId, &dxg ) ) {
		if ( offline && ptr == 8 ) wired_present_dma( r );
		if ( wired_present_complete( r, ptr ) ) kind = "present_complete";
	} else if ( IsEqualGUID( &h->ProviderId, &threads ) ) {
		if ( op == 36 ) {
			if ( wired_payload_u32( r, 0 ) == tid ) {
				kind = "in";
				switched_out = 0;
			} else if ( wired_payload_u32( r, 4 ) == tid ) {
				kind = "out";
				switched_out = 1;
			}
		} else if ( op == 50 && wired_payload_u32( r, 0 ) == tid ) kind = "ready";
	} else if ( op == 32 && IsEqualGUID( &h->ProviderId, &faults ) &&
				wired_payload_u32( r, 16 + 2 * ptr ) == tid ) {
		kind = "hard_fault";
	} else if ( (op == 10 || op == 11) && IsEqualGUID( &h->ProviderId, &disk ) &&
				wired_payload_u32( r, 32 + 2 * ptr ) == tid ) {
		kind = op == 10 ? "disk_read" : "disk_write";
	}
	if ( kind ) printf( "%lld,%s%s\n", (long long)h->TimeStamp.QuadPart, kind, offline ? "," : "" );
}

static DWORD WINAPI wired_consume( void *unused ) {
	(void)unused;
	return ProcessTrace( &reader, 1, NULL, NULL );
}

/* Read GPUView's QPC trace without starting another privileged session.
 * Use the worker tid from "opengl swap stall v1", not the game thread. */
static int wired_read_etl( char *path ) {
	EVENT_TRACE_LOGFILEA log = {0};
	log.LogFileName = path;
	log.ProcessTraceMode = PROCESS_TRACE_MODE_EVENT_RECORD | PROCESS_TRACE_MODE_RAW_TIMESTAMP;
	log.EventRecordCallback = wired_kernel_event;
	TRACEHANDLE file = OpenTraceA( &log );
	if ( file == INVALID_PROCESSTRACE_HANDLE ) {
		fprintf( stderr, "OpenTrace failed (%lu)\n", GetLastError() );
		return 3;
	}
	if ( log.LogfileHeader.ReservedFlags != 1 ) {
		fprintf( stderr, "Expected a QPC trace\n" );
		CloseTrace( file );
		return 3;
	}
	offline = 1;
	printf( "qpc,event,start_qpc\n" );
	ULONG status = ProcessTrace( &file, 1, NULL, NULL );
	CloseTrace( file );
	if ( status || log.LogfileHeader.EventsLost || log.LogfileHeader.BuffersLost || ferror(stdout) ) {
		fprintf( stderr, "Incomplete ETL %lu, lost %lu/%lu\n",
			status, log.LogfileHeader.EventsLost, log.LogfileHeader.BuffersLost );
		return 4;
	}
	return 0;
}

int main( int argc, char **argv ) {
	if ( ( argc != 2 && argc != 3 ) || !(tid = strtoul( argv[1], NULL, 10 )) ) return 2;
	if ( argc == 3 ) return wired_read_etl( argv[2] );
	struct wired_session { EVENT_TRACE_PROPERTIES p; WCHAR name[96]; } data = {0};
	WCHAR name[96];
	swprintf( name, 96, L"WiredHitch-%lu", GetCurrentProcessId() );
	EVENT_TRACE_PROPERTIES *p = &data.p;
	p->Wnode.BufferSize = sizeof(data);
	p->Wnode.Flags = WNODE_FLAG_TRACED_GUID;
	p->Wnode.ClientContext = 1;
	if ( FAILED( CoCreateGuid( &p->Wnode.Guid ) ) ) return 2;
	p->LoggerNameOffset = offsetof(struct wired_session, name);
	p->LogFileMode = EVENT_TRACE_REAL_TIME_MODE | EVENT_TRACE_SYSTEM_LOGGER_MODE;
	p->EnableFlags = EVENT_TRACE_FLAG_CSWITCH | EVENT_TRACE_FLAG_DISPATCHER |
		EVENT_TRACE_FLAG_MEMORY_HARD_FAULTS | EVENT_TRACE_FLAG_DISK_IO;
	TRACEHANDLE session;
	ULONG status = StartTraceW( &session, name, p );
	if ( status ) {
		fprintf( stderr, "StartTrace failed (%lu)\n", status );
		return 3;
	}
	EVENT_TRACE_LOGFILEW log = {0};
	log.LoggerName = name;
	log.ProcessTraceMode = PROCESS_TRACE_MODE_REAL_TIME | PROCESS_TRACE_MODE_EVENT_RECORD |
		PROCESS_TRACE_MODE_RAW_TIMESTAMP;
	log.EventRecordCallback = wired_kernel_event;
	reader = OpenTraceW( &log );
	HANDLE worker = NULL;
	if ( reader != INVALID_PROCESSTRACE_HANDLE ) {
		printf( "qpc,event\n" );
		fflush( stdout );
		worker = CreateThread( NULL, 0, wired_consume, NULL, 0, NULL );
		if ( worker ) (void)getchar(); /* EOF from the harness also closes the session. */
	}
	status = ControlTraceW( session, name, p, EVENT_TRACE_CONTROL_STOP );
	DWORD result = ERROR_INVALID_HANDLE;
	if ( worker && !status && WaitForSingleObject( worker, 10000 ) == WAIT_OBJECT_0 )
		GetExitCodeThread( worker, &result );
	if ( reader != INVALID_PROCESSTRACE_HANDLE ) CloseTrace( reader );
	if ( worker ) CloseHandle( worker );
	if ( status || result || p->EventsLost || p->RealTimeBuffersLost || ferror(stdout) ) {
		fprintf( stderr, "Incomplete ETW session %lu/%lu, lost %lu/%lu\n",
			status, result, p->EventsLost, p->RealTimeBuffersLost );
		return 4;
	}
	return 0;
}
