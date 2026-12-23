// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// The calling cgame owns the catalog. Never change settings on a decoded sfx.
#ifndef __EMSCRIPTEN__
#include "../qcommon/wired/core/scripting/user_vm.h"
#include <lua.h>

static float wired_event_number( lua_State *L, const char *key, float fallback, float lo, float hi ) {
	lua_getfield(L, 1, key);
	double v = lua_isnumber(L, -1) ? lua_tonumber(L, -1) : fallback;
	lua_pop(L, 1);
	return v >= lo && v <= hi ? (float)v : fallback;
}

static void wired_event_read( wired_event_t *event, const char *name ) {
	char path[MAX_QPATH], source[4097], result[128];
	fileHandle_t file;
	wired_app_fs_t fs = wired_cgame_fs();
	Com_sprintf(path, sizeof(path), "scripts/sounds/%s.lua", name);
	int n = wired_fs_app_open(fs, path, &file, FS_READ);
	if ( !wired_fs_app_owns(fs, file) ) return;
	int read = n > 0 && n < (int)sizeof(source) ? FS_VM_ReadFile(source, n, file, H_CGAME) : 0;
	FS_VM_CloseFile(file, H_CGAME);
	if ( !read || read != n ) return;
	source[n] = 0;
	lua_State *L = NULL;
	if ( !wired_app_lua_run(&L, NULL, source, result, sizeof(result)) ) goto done;
	lua_getglobal(L, "event");
	if ( !lua_istable(L, 1) ) goto done;
	event->low.gain = wired_event_number(L, "gain", 1, 0, 2);
	event->low.pitch = wired_event_number(L, "pitch", 1, 0.5f, 2);
	lua_getfield(L, 1, "attenuation");
	const char *range = lua_tostring(L, -1);
	if ( range && !strcmp(range, "near") ) event->low.distance = 640;
	if ( range && !strcmp(range, "far") ) event->low.distance = 2400;
	lua_pop(L, 1);
	lua_getfield(L, 1, "send");
	const char *send = lua_tostring(L, -1);
	event->low.dry = send && !strcmp(send, "dry");
	lua_pop(L, 1);
	event->high.gain = wired_event_number(L, "gainMax", event->low.gain, event->low.gain, 2);
	event->high.pitch = wired_event_number(L, "pitchMax", event->low.pitch, event->low.pitch, 2);
	lua_getfield(L, 1, "variants");
	if ( !lua_istable(L, 2) ) goto done;
	for ( int i = 1; i <= 8; i++ ) {
		lua_rawgeti(L, 2, i);
		if ( !lua_isstring(L, -1) ) break;
		const char *sample = lua_tostring(L, -1);
		fsResolvedResource_t scoped, shared;
		// The decoder currently opens global paths. Only share a sample
		// when both lookups identify the very same package resource.
		if ( wired_fs_app_resolve(fs, sample, &scoped) &&
			 FS_ResolveResource(sample, &shared) && scoped.sourceId == shared.sourceId &&
			 !strcmp(scoped.canonicalPath, shared.canonicalPath) ) {
			sfxHandle_t h = S_RegisterSound(sample, qfalse);
			if ( h > 0 ) event->samples[event->count++] = h;
		}
		lua_pop(L, 1);
	}
done:
	wired_app_lua_close(&L);
}
#endif

static sfxHandle_t wired_event_register( const char *name ) {
#ifndef __EMSCRIPTEN__
	if ( !*name || strlen(name) >= sizeof(((wired_event_t *)0)->name) ||
		 strlen(name) + sizeof("scripts/sounds/.lua") > MAX_QPATH ||
		 strspn(name, "abcdefghijklmnopqrstuvwxyz0123456789_-") != strlen(name) ) return 0;
	clientApp_t *app = CL_AppForActiveCgame();
	for ( int i = 0; i < WIRED_EVENT_LIMIT; i++ ) {
		wired_event_t *event = &app->cl.soundEvents[i];
		if ( !strcmp(event->name, name) ) return WIRED_EVENT_FIRST + i;
		if ( event->count ) continue;
		memset(event, 0, sizeof(*event));
		wired_event_read(event, name);
		if ( !event->count ) return 0;
		Q_strncpyz(event->name, name, sizeof(event->name));
		Com_Log(SEV_DEBUG, LOG_CH(ch_cgame), "Sound event @%s variants=%d\n", name, event->count);
		return WIRED_EVENT_FIRST + i;
	}
#endif
	return 0;
}
