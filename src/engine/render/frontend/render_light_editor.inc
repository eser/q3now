// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// One console registration per loaded renderer. World data stays in its slot.
static renderSubmissionState_t *wired_editor;
static const refimport_t *wired_editor_api;
static cvar_t *wired_watch;

static void wired_light_invalidate_range( renderSubmissionWorldSlot_t *slot, const float position[3], float range )
{
	wiredLightCache_t *cache = slot->lightCache;
	// Each extra segment can reach 256 units plus its surface bias.
	float radius = range + 257*cache->bounces;
	for ( unsigned i = 0; i < slot->snapshot.batchCount; ++i ) {
		const renderWorldBatch_t *b = slot->snapshot.batches+i;
		int index = b->lightmapIndex;
		if ( index < 0 || index >= slot->map->numLightmapPages ) continue;
		wiredLightPage_t *page = cache->pages+index;
		float d[3], extent = radius + b->boundsRadius;
		VectorSubtract( position, b->boundsCenter, d );
		if ( !page->used || DotProduct(d,d) > extent*extent ) continue;
		for ( int j = 0; j < 4; ++j ) {
			wiredPageFlight_t *f = cache->flights+j;
			if ( f->page == index && (f->busy || f->nextRow) && !f->unlit )
				f->revision = cache->revision-1;
			unsigned raw = index % WIRED_PAGE_LAYERS;
			if ( f->rawId[raw] == (unsigned)index ) wired_vpage_update( &f->raw, 0, 1u << raw );
			for ( unsigned k = 0; k < WIRED_PAGE_LAYERS; ++k )
				if ( f->tags[k].id == (unsigned)index && f->tags[k].variant )
					wired_vpage_update( &f->layers, 0, 1u << k );
		}
		if ( !page->dirty && cache->target ) {
			page->dirty = qtrue;
			++cache->pending;
		}
	}
}

static void wired_light_invalidate( renderSubmissionWorldSlot_t *slot, const wiredStaticLight_t *light )
{
	if ( light->power ) wired_light_invalidate_range( slot, light->pos, sqrtf(1024*light->power) );
}

static qboolean wired_light_replace( renderSubmissionWorldSlot_t *slot, int id,
	const wiredStaticLight_t *value, qboolean deleted )
{
	wiredLightCache_t *cache = slot->lightCache;
	wiredStaticLight_t *prev = &cache->lights[id];
	if ( id < cache->count && cache->deleted[id] == deleted &&
		 !memcmp(prev,value,sizeof(*prev)) ) return qfalse;
	if ( id < cache->count ) wired_light_invalidate( slot, prev );
	if ( cache->history )
		memset( cache->history + id*WIRED_LIGHT_MAX_RAYS, 0,
			WIRED_LIGHT_MAX_RAYS*sizeof(*cache->history) );
	cache->hasLighting = qtrue;
	*prev = *value;
	cache->deleted[id] = deleted;
	wired_light_invalidate( slot, value );
	return qtrue;
}

qboolean wired_light_cache_set_power( renderSubmissionState_t *state, int worldIndex,
	unsigned lightIndex, float power )
{
	if ( !state || worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS ||
		 !(power >= 0 && power <= 1000000) ) return qfalse;
	renderSubmissionWorldSlot_t *slot = &state->worlds[worldIndex];
	wiredLightCache_t *cache = slot->lightCache;
	if ( !cache || lightIndex >= (unsigned)cache->count || cache->deleted[lightIndex] ) return qfalse;
	wiredStaticLight_t l = cache->lights[lightIndex];
	l.power = power;
	if ( wired_light_replace(slot, lightIndex, &l, qfalse) ) wired_page_bounces(cache);
	return qtrue;
}

qboolean wired_light_snapshot( renderSubmissionWorldSlot_t *slot, const char *text, int length )
{
	wiredLightCache_t *cache = slot ? slot->lightCache : NULL;
	if ( !cache || !text || length <= 0 || length > 1024*1024 || memchr(text,0,length) ) return qfalse;
	wiredStaticLight_t lights[WIRED_LIGHT_LIMIT] = {0};
	int count = wired_static_lights( text, length, lights, qtrue );
	if ( count < 0 ) return qfalse;
	int changed = 0;
	for ( int i = 0; i < count || i < cache->count; ++i )
		changed |= wired_light_replace( slot, i, lights+i, i >= count );
	cache->count = count;
	if ( changed ) wired_page_bounces(cache);
	return qtrue;
}

static qboolean wired_light_path( const renderSubmissionWorldSlot_t *slot, char *path )
{
	const char *name = slot->map->name;
	size_t len = strlen(name);
	// maps/<map>.ent is the server's full entity override and can be
	// supplied by a package. Never mix it with the lighting-only overlay.
	static const char suffix[] = ".lights.ent";
	if ( len < 5 || len-4+sizeof(suffix) > MAX_QPATH || strcmp(name+len-4,".bsp") ) return qfalse;
	memcpy(path,name,len-4);
	memcpy(path+len-4,suffix,sizeof(suffix));
	return qtrue;
}

static qboolean wired_light_reload( renderSubmissionState_t *state, renderSubmissionWorldSlot_t *slot, qboolean force )
{
	const refimport_t *api = wired_editor_api;
	if ( state != wired_editor || !api || !api->FS_ReadFile || !api->FS_FreeFile ) return qfalse;
	wiredLightCache_t *cache = slot->lightCache;
	char path[MAX_QPATH];
	if ( !wired_light_path(slot,path) ) return qfalse;
	void *buf = NULL;
	int bytes = api->FS_ReadFile(path,NULL);
	if ( bytes <= 0 || bytes > 1024*1024 ) return qfalse;
	bytes = api->FS_ReadFile(path,&buf);
	if ( !buf ) return qfalse;
	qboolean ok = qfalse;
	if ( bytes > 0 && bytes <= 1024*1024 ) {
		if ( !force && bytes == cache->sidecarBytes && !memcmp(cache->sidecar,buf,bytes) )
			ok = qtrue;
		else {
			char *copy = malloc(bytes);
			if ( copy && wired_light_snapshot(slot,buf,bytes) ) {
				memcpy(copy,buf,bytes);
				free(cache->sidecar);
				cache->sidecar = copy;
				cache->sidecarBytes = bytes;
				ok = qtrue;
				if ( state->pageLog ) state->pageLog(SEV_INFO,"lightEdit loaded %s lights=%d pending=%d\n",path,cache->count,cache->pending);
			} else free(copy);
		}
	}
	api->FS_FreeFile(buf);
	return ok;
}

static void wired_light_watch( renderSubmissionState_t *state, renderSubmissionWorldSlot_t *slot )
{
	if ( state != wired_editor || !wired_watch || !wired_watch->integer || !wired_editor_api->Milliseconds ) return;
	unsigned now = wired_editor_api->Milliseconds();
	wiredLightCache_t *cache = slot->lightCache;
	if ( cache->nextCheck && (int32_t)(now-cache->nextCheck) < 0 ) return;
	cache->nextCheck = now + 250;
	if ( wired_editor_api->Cvar_VariableIntegerValue && wired_editor_api->Cvar_VariableIntegerValue("sv_cheats") )
		wired_light_reload(state,slot,qfalse);
}

qboolean wired_light_edit( renderSubmissionState_t *state, int world, int argc, const char *const *argv )
{
	if ( !state || world < 0 || world >= MAX_RENDER_WORLDS || argc < 1 || !argv ) return qfalse;
	renderSubmissionWorldSlot_t *slot = state->worlds+world;
	wiredLightCache_t *cache = slot->lightCache;
	if ( !cache ) return qfalse;
	const char *op = argv[0];
	if ( argc == 1 && !strcmp(op,"reload") ) return wired_light_reload(state,slot,qtrue);
	if ( argc == 1 && !strcmp(op,"list") ) {
		for ( int i=0; i<cache->count; ++i ) {
			const wiredStaticLight_t *l = cache->lights+i;
			if ( state->pageLog && !cache->deleted[i] )
				state->pageLog(SEV_INFO,"lightEdit id=%d origin=%g %g %g rgb=%g %g %g power=%g\n",
					i,l->pos[0],l->pos[1],l->pos[2],l->color[0],l->color[1],l->color[2],l->power);
		}
		return qtrue;
	}
	qboolean create = !strcmp(op,"create"), remove = !strcmp(op,"delete");
	int id = 0;
	wiredStaticLight_t l = {0};
	if ( create ) {
		if ( argc != 8 ) return qfalse;
		while ( id < cache->count && !cache->deleted[id] ) ++id;
		if ( id == WIRED_LIGHT_LIMIT ) return qfalse;
	} else {
		if ( argc < 2 ) return qfalse;
		char *end;
		long n = strtol(argv[1],&end,10);
		if ( end == argv[1] || *end || n < 0 || n >= cache->count || cache->deleted[n] ) return qfalse;
		id = (int)n;
		l = cache->lights[id];
	}
	if ( create || !strcmp(op,"move") ) {
		if ( !create && argc != 5 ) return qfalse;
		for ( int j=0; j<3; ++j )
			if ( !wired_light_numbers(argv[(create ? 1 : 2)+j],l.pos+j,1,-1e7f,1e7f) ) return qfalse;
	} else if ( remove && argc == 2 ) l = (wiredStaticLight_t){0};
	else if ( !strcmp(op,"power") && argc == 3 ) {
		if ( !wired_light_numbers(argv[2],&l.power,1,0,1e6f) ) return qfalse;
	} else if ( strcmp(op,"rgb") || argc != 5 ) return qfalse;
	if ( create || !strcmp(op,"rgb") )
		for ( int j=0; j<3; ++j )
			if ( !wired_light_numbers(argv[(create ? 4 : 2)+j],l.color+j,1,0,1) ) return qfalse;
	if ( create && !wired_light_numbers(argv[7],&l.power,1,0,1e6f) ) return qfalse;
	if ( wired_light_replace(slot,id,&l,remove) ) {
		if ( id == cache->count ) ++cache->count;
		while ( cache->count && cache->deleted[cache->count-1] ) --cache->count;
		wired_page_bounces(cache);
	}
	if ( state->pageLog ) state->pageLog(SEV_INFO,"lightEdit %s id=%d pending=%d\n",op,id,cache->pending);
	return qtrue;
}

static void wired_light_command( void )
{
	const char *args[8];
	if ( !wired_editor_api->Cvar_VariableIntegerValue || !wired_editor_api->Cvar_VariableIntegerValue("sv_cheats") ) {
		if ( wired_editor->pageLog ) wired_editor->pageLog(SEV_WARN,"lightEdit requires sv_cheats 1 before map load\n");
		return;
	}
	int n = wired_editor_api->Cmd_Argc()-1;
	if ( n > 0 && n <= 8 ) {
		for ( int i=0; i<n; ++i ) args[i] = wired_editor_api->Cmd_Argv(i+1);
		if ( wired_light_edit(wired_editor,0,n,args) ) return;
	}
	if ( wired_editor->pageLog ) wired_editor->pageLog(SEV_WARN,
		"lightEdit: load a supported map with r_lightCache 1. Check arguments or sidecar: list | create x y z r g b power | move id x y z | rgb id r g b | power id value | delete id | reload\n");
}

void wired_light_editor_attach( renderSubmissionState_t *state, const refimport_t *api )
{
	if ( wired_editor || !api->Cmd_AddCommand || !api->Cmd_RemoveCommand || !api->Cmd_Argc || !api->Cmd_Argv || !api->Cvar_Get ) return;
	wired_editor = state;
	wired_editor_api = api;
	wired_watch = api->Cvar_Get("r_lightWatch","0",CVAR_TEMP|CVAR_CHEAT);
	api->Cmd_AddCommand("lightEdit",wired_light_command);
}

void wired_light_editor_detach( renderSubmissionState_t *state )
{
	if ( wired_editor != state ) return;
	wired_editor_api->Cmd_RemoveCommand("lightEdit");
	wired_editor = NULL;
	wired_editor_api = NULL;
	wired_watch = NULL;
}


qboolean wired_light_editor_access( wiredLightSnapshot_t *out, int argc, const char *const *argv )
{
	if ( !wired_editor || !out || !wired_editor_api->Cvar_VariableIntegerValue ||
	     !wired_editor_api->Cvar_VariableIntegerValue("sv_cheats") ) return qfalse;
	renderSubmissionWorldSlot_t *slot = &wired_editor->worlds[0];
	wiredLightCache_t *cache = slot->lightCache;
	if ( !cache || !wired_light_path(slot,out->path) ) return qfalse;
	if ( argc && !wired_light_edit(wired_editor,0,argc,argv) ) return qfalse;
	out->view = cache->view;
	out->count = cache->count;
	out->pending = cache->pending;
	memcpy(out->lights,cache->lights,cache->count*sizeof(*out->lights));
	memcpy(out->deleted,cache->deleted,cache->count);
	return qtrue;
}
