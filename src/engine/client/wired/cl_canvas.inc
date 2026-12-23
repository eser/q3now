// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Lua adapter for the compositor. Draw callbacks belong to the presenting VM.
#include "../../qcommon/json.h"
#include "ui/cl_wired_draw.h"
#include "ui/cl_wired_text.h"

// Focus is independent of the integrated transport owner. A null token
// selects the shell. Only the manager publishes or retires a UI owner.
static wired_app_token_t wired_foreground;
static wired_ui_context_t wired_shell_ui;

wired_ui_context_t *wired_native_ui( void ) {
	return clientActiveApp->runtime == WIRED_RUNTIME_GAME ? &clientActiveApp->ui : &wired_shell_ui;
}

qboolean wired_shell_active( void ) {
	return !wired_foreground.generation;
}

clientApp_t *wired_canvas_owner( void ) {
	clientApp_t *app = wired_app_resolve( wired_foreground );
	return app && app->runtime == WIRED_RUNTIME_CANVAS ? app : NULL;
}

qboolean wired_canvas_active( void ) {
	return wired_canvas_owner() != NULL;
}

static clientApp_t *wired_canvas_at( int slot ) {
	clientApp_t *app = &clientApps[slot];
	return app->runtime == WIRED_RUNTIME_CANVAS && app->lifecycle == WIRED_APP_RUNNING ? app : NULL;
}

static clientApp_t *wired_first_canvas( const clientApp_t *exclude ) {
	clientApp_t *first = NULL;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *app = wired_canvas_at( i );
		if ( app && app != exclude && (!first || app->generation < first->generation) ) first = app;
	}
	return first;
}

static void wired_instance_close( clientApp_t *app );

// Layout follows launch order, never focus or the order slots are recycled.
int wired_canvas_surfaces( wired_app_token_t *owners ) {
	if ( wired_shell_active() || (!wired_canvas_active() && clientActiveApp->state != CA_ACTIVE) ) return 0;
	int count = 0;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *app = wired_canvas_at( i );
		if ( !app ) continue;
		if ( owners ) {
			int at = count;
			while ( at && owners[at-1].generation > app->generation ) {
				owners[at] = owners[at-1];
				--at;
			}
			owners[at] = wired_app_token( app, qfalse );
		}
		++count;
	}
	return count;
}

static qboolean wired_app_field( const char *object, const char *end, const char *key, const char *expected ) {
	char text[MAX_QPATH];
	const char *value = JSON_ObjectGetNamedValue( object, end, key );
	return value && JSON_ValueGetType( value, end ) == JSONTYPE_STRING &&
		JSON_ValueGetString( value, end, text, sizeof(text) ) == strlen(expected) &&
		!strcmp( text, expected );
}

#ifdef __EMSCRIPTEN__
// The browser runs game-v1 with compiled UI data. Reject Lua launches
// before publishing a slot, in line with web_scripting.c.
static lua_State *wired_canvas_prepare( const char *id, const char *profile, void **scene ) {
	(void)profile;
	Com_Log( SEV_WARN, LOG_CH(ch_client), "Application Lua unavailable in browser: %s\n", id );
	return NULL;
}
static qboolean wired_canvas_publish( clientApp_t *app, const char *profile, void *scene ) { return qfalse; }
static qboolean wired_canvas_command( clientApp_t *app, const char *name, const char *args, char *result, size_t size ) {
	return wired_app_lua_run( &app->script, name, args, result, size );
}
static void wired_canvas_stop( clientApp_t *app ) {}
static void wired_canvas_focus( clientApp_t *app, qboolean running, qboolean focused ) {}
static void wired_canvas_service( clientApp_t *app ) {}
void wired_render_script( wired_app_token_t token, int x, int y, int width, int height ) {}
void wired_script_key( clientApp_t *app, int key, unsigned eventMs ) {}
#else
#include "cl_picture.h"
#include <lua.h>
#include <lauxlib.h>

static float wired_canvas_number( lua_State *L, int i ) {
	double value = luaL_checknumber( L, i );
	if ( !(value >= -8192 && value <= 8192) ) luaL_error( L, "coordinate out of range" );
	return (float)value;
}

// The canvas adapter needs only the initial chunk. Retire the private
// install mount before running it, even when the descriptor is rejected.
static int wired_canvas_read( fsMountScopeId_t scope, const char *path, char *out, int capacity ) {
	fileHandle_t file = FS_INVALID_HANDLE;
	int n = wired_fs_manifest_open( scope, path, &file );
	if ( !file ) return 0;
	if ( n <= 0 || n >= capacity || FS_Read( out, n, file ) != n || memchr( out, 0, n ) ) n = 0;
	FS_FCloseFile( file );
	out[n] = 0;
	return n;
}

static qboolean wired_canvas_verify( fsMountScopeId_t scope, const char *id ) {
	char json[4096], error[256];
	static const char archive[] = "pax01.sw3z";
	int n = wired_canvas_read( scope, "app.json", json, sizeof(json) );
	const char *end = json + n;
	if ( !n || !wired_app_field( json, end, "schema", "wired.app/v1" ) ||
			!wired_app_field( json, end, "id", id ) ||
			!wired_app_field( json, end, "runtime", "lua-canvas-v1" ) ||
			!wired_app_field( json, end, "client", "main.lua" ) ) return qfalse;
	const char *packages = JSON_ObjectGetNamedValue( json, end, "packages" );
	if ( !packages || !wired_app_field( packages, end, "client", archive ) ) return qfalse;
	n = wired_canvas_read( scope, "pax01.sw3z.manifest.json", json, sizeof(json) );
	if ( !n ) return qfalse;

	wiredPackageManifest_t *package = Z_Malloc( sizeof(*package) );
	int checksum;
	size_t approved = 0, mounted = 0;
	qboolean ok = WiredPackageManifest_Parse( json, n, package, error, sizeof(error) ) &&
		WiredPackageManifest_ValidateSet( package, 1, error, sizeof(error) ) &&
		!strcmp( package->owner, id ) && package->role == WIRED_PACKAGE_ROLE_CLIENT &&
		!strcmp( package->abi, "wired-content-v1" ) && package->fileCount == 1 &&
		!strcmp( package->files[0].path, archive );
	if ( ok ) {
		fsMountPackageReceipt_t receipt = { archive, package->files[0].sha256,
			package->files[0].size, FS_MOUNT_ROLE_CLIENT, qtrue };
		fsMountPurePolicy_t policy = { &checksum, 1, qtrue };
		ok = FS_ApplyScopePackageReceipts( scope, &receipt, 1, &checksum, 1, &approved,
				&mounted, error, sizeof(error) ) && approved == 1 && mounted == 1 &&
			FS_SetScopePurePolicy( scope, &policy, NULL ) == FS_MOUNT_OK;
	}
	Z_Free( package );
	return ok;
}

// Discovery checks the same private package as launch without starting a VM.
static qboolean wired_canvas_package( const char *id, char **source, void **scene ) {
	fsMountScopeId_t scope = CL_AllocateContentScopeId();
	char root[MAX_OSPATH];
	Q_strncpyz( root, FS_BuildOSPath( FS_GetInstallResourcePath(), "apps", NULL ), sizeof(root) );
	if ( wired_fs_mount_private( root, id, scope ) != FS_MOUNT_OK ) return qfalse;
	qboolean ok = wired_canvas_verify( scope, id );
	if ( ok && source ) {
		const int limit = 1024 * 1024;
		*source = Z_Malloc( limit );
		ok = wired_canvas_read( scope, "main.lua", *source, limit ) > 0;
	}
#ifdef __APPLE__
	if ( ok && source && scene ) {
		fileHandle_t file = FS_INVALID_HANDLE;
		int length = wired_fs_manifest_open( scope, "scene.glb", &file );
		if ( file ) {
			void *bytes = length > 0 && length <= 16*1024*1024 ? malloc( length ) : NULL;
			if ( bytes && FS_Read( bytes, length, file ) == length )
				*scene = wired_scene_create( bytes, length );
			free( bytes );
			FS_FCloseFile( file );
			if ( *scene ) {
                file = FS_INVALID_HANDLE;
                length = wired_fs_manifest_open( scope, "canvas.bin", &file );
                if ( file ) {
                    bytes = length > 0 && length <= 16*1024*1024 ? malloc( length ) : NULL;
                    if ( !bytes || FS_Read( bytes, length, file ) != length ||
                         !wired_scene_art( *scene, bytes, length ) ) {
                        wired_scene_destroy( *scene );
                        *scene = NULL;
                    }
                    free( bytes );
                    FS_FCloseFile( file );
                }
            }
            if ( !*scene ) Com_Log( SEV_WARN, LOG_CH(ch_client), "Cannot render scene.glb for %s\n", id );
		}
	}
#endif
	if ( FS_UnmountScope( scope, NULL ) != FS_MOUNT_OK ) ok = qfalse;
	if ( !ok && source && *source ) {
		Z_Free( *source );
		*source = NULL;
	}
	return ok;
}

// Prepare the Lua state off-table. No focus change, slot or generation is
// visible until the load callback and the frame contract both succeed.
static lua_State *wired_canvas_prepare( const char *id, const char *profile, void **scene ) {
	char result[1024] = "", save[1024] = "";
	char *source = NULL;
	if ( !wired_canvas_package( id, &source, scene ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Missing or invalid canvas package: %s\n", id );
		return NULL;
	}
	fileHandle_t file;
	int len = FS_SV_FOpenFileRead( profile, &file );
	if ( file ) {
		if ( len > 0 && len < (int)sizeof(save) && FS_Read( save, len, file ) != len ) save[0] = 0;
		FS_FCloseFile( file );
	}
	lua_State *script = NULL;
	qboolean ok = wired_app_lua_run( &script, NULL, source, result, sizeof(result) );
	Z_Free( source );
	if ( ok ) ok = wired_app_lua_run( &script, "load", save, result, sizeof(result) );
	if ( ok ) {
		lua_getglobal( script, "commands" );
		ok = lua_istable( script, -1 );
		if ( ok ) {
			lua_getfield( script, -1, "frame" );
			ok = lua_isfunction( script, -1 );
		}
		lua_settop( script, 0 );
	}
	if ( !ok ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Cannot start %s: %s\n", id, result );
		wired_app_lua_close( &script );
		return NULL;
	}
	return script;
}

// Canvas actions are shared by SDL and the independent device queue.
static int wired_canvas_action( int key ) {
	if ( key == K_MOUSE1 ) return 1;
	if ( key == K_ESCAPE ) return 2;
	if ( key == K_UPARROW || key == K_LEFTARROW ) return 3;
	if ( key == K_DOWNARROW || key == K_RIGHTARROW || key == K_TAB ) return 4;
	if ( key == K_SPACE || key == K_ENTER || key == K_KP_ENTER ) return 5;
	return key >= '1' && key <= '5' ? 11 + key - '1' : 0;
}

#include "cl_canvas_worker.inc"

void wired_script_key( clientApp_t *app, int key, unsigned eventMs ) {
	if ( key == K_F10 ) {
		wired_instance_close( app );
		return;
	}
	int event = wired_canvas_action( key );
	if ( !event ) return;
	wired_canvas_t *c = &app->ui.canvas;
	wired_worker_t *w = c->worker;
	double stamp = 0;
	wired_pointer_kind_t kind = WIRED_POINTER_UNKNOWN;
#ifdef __APPLE__
	if ( key == K_MOUSE1 && eventMs ) {
		unsigned age = (unsigned)(Sys_NanoTime()/1000000) - eventMs;
		if ( age < 1000 ) stamp = wired_surface_clock() - age/1000.0;
		kind = wired_surface_click_kind( w->surface, stamp );
	}
#else
	(void)eventMs;
#endif
	SDL_LockMutex( w->lock );
	if ( w->running ) wired_queue_action( w, event, (int)c->x, (int)c->y, stamp, kind );
	SDL_UnlockMutex( w->lock );
}
#endif

static void wired_timing_f( void ) {
#ifdef __APPLE__
	task_vm_info_data_t info;
	mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
	malloc_statistics_t heap;
	malloc_zone_statistics( NULL, &heap );
	if ( task_info( mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count ) == KERN_SUCCESS )
		Com_Log( SEV_INFO, LOG_CH(ch_client), "App memory rss=%llu footprint=%llu heap=%zu allocated=%zu blocks=%u\n",
			(unsigned long long)info.resident_size, (unsigned long long)info.phys_footprint,
			heap.size_in_use, heap.size_allocated, heap.blocks_in_use );
#endif
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *game = &clientApps[i];
		if ( game->runtime != WIRED_RUNTIME_GAME ) continue;
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Timing %s generation=%llu server=%d snapshot=%d cmd=%d yaw=%.2f map=%s\n",
			game->appId, (unsigned long long)game->generation, game->cl.serverTime,
			game->cl.snap.messageNum, game->cl.cmdNumber, game->cl.snap.ps.viewangles[YAW], game->cl.mapname );
	}
#ifndef __EMSCRIPTEN__
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *app = wired_canvas_at( i );
		if ( !app ) continue;
		wired_worker_t *w = app->ui.canvas.worker;
		SDL_LockMutex( w->lock );
		unsigned presented = 0, completed = 0, devices = 0;
#ifdef __APPLE__
		if ( w->surface ) {
			presented = wired_surface_presented( w->surface );
			completed = wired_surface_completed( w->surface );
			devices = wired_surface_devices( w->surface );
		}
#endif
		unsigned motions = w->motions, clicks = w->clicks, presses = w->presses;
		int running = w->running;
		unsigned ticks = w->ticks, missed = w->overruns;
		unsigned long long elapsed = w->simMs;
		SDL_UnlockMutex( w->lock );
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Timing %s generation=%llu running=%d ticks=%u sim=%llu overruns=%u presented=%u completed=%u asyncMouse=%u asyncKeyboard=%u moves=%u clicks=%u presses=%u\n",
			app->appId, (unsigned long long)app->generation, running, ticks, elapsed, missed, presented, completed, devices & 1u, (devices >> 1) & 1u, motions, clicks, presses );
	}
#endif
}
