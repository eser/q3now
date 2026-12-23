// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026-present Wired Engine contributors
//
// elements/viewport.c — WiredUI `type viewport` itemDef render handler.
//
// The compositor walk (cl_wired_clay.c) emits a Clay CUSTOM command with
// "viewport:<id>" in cmd->name when it hits an ITEM_TYPE_VIEWPORT itemDef.
// The CUSTOM dispatch routes "viewport:" prefixed commands here.
//
// Lookup hit, host-side provider  → invoke provider->render( rect_norm,
//               provider->userdata ) (attract-mode bg / demo viewer).
// Lookup hit, VM-routed provider   → enter the cgame via the VM_Call ABI
//               (CL_RenderCGameViewport → VM_Call CG_RENDER_VIEWPORT). The
//               cgame world scene is VM-routed: a raw fn-ptr deref of VM-space
//               code is invalid and silently never reached the cgame body —
//               that was the black-screen defect. The VM_Call lives in
//               cl_cgame.c so this engine file stays free of cgame headers
//               (AGENTS.md one-way dependency).
// Lookup miss → SEV_WARN (rate-limited per id) + visible red rect placeholder
//               so missing providers are obvious in dev builds without
//               crashing the whole panel.

#include "../../../client.h"
#include "../cl_wired_ui.h"
#include "../cl_wired_viewport.h"
#include "../cl_wired_draw.h"

LOG_DECLARE_CHANNEL( ch_ui, "ui" );

#if FEAT_WIRED_UI

// Prototype surface stack for the world_main.wui viewport. Positions live
// in the compositor and never cross the VM boundary as writable handles.
typedef struct { int x, y, w, h; } wired_rect_t;
static char viewError[128];
static struct {
	int slot, modal, drag, width, height;
	float x, y;
	wired_rect_t panels[2];
} desktop;

void wired_window_error( const char *message ) {
	Q_strncpyz( viewError, message, sizeof( viewError ) );
}

void wired_window_reset( void ) {
	viewError[0] = 0;
	memset( &desktop, 0, sizeof( desktop ) );
}

qboolean wired_window_modal( void ) {
	return desktop.modal ? qtrue : qfalse;
}

void wired_window_command( void ) {
	int mode = atoi( Cmd_Argv( 1 ) );
	if ( !mode ) { wired_window_reset(); return; }
	for ( int i = 1; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		if ( !clientApps[i].viewClient || clientApps[i].state != CA_ACTIVE ||
				clientApps[i].lifecycle != WIRED_APP_RUNNING ) continue;
		desktop.slot = i;
		desktop.modal = mode == 2;
		desktop.drag = 0;
		wired_focus( i );
		return;
	}
}

static int wired_bound( int value, int low, int high ) {
	return MIN( high, MAX( low, value ) );
}

qboolean wired_window_pointer( float dx, float dy, int button ) {
	if ( viewError[0] && !Key_GetCatcher() && button >= 0 ) {
		if ( !button ) viewError[0] = 0;
		return qtrue;
	}
	if ( !desktop.slot || !desktop.width || Key_GetCatcher() ) {
		desktop.drag = 0;
		return qfalse;
	}
	int top = wired_input_app() == &clientApps[desktop.slot];
	int w = desktop.width, h = desktop.height;
	wired_rect_t *r = &desktop.panels[top];
	float x = desktop.x, y = desktop.y;
	desktop.x = MIN( w-1, MAX( 0, x + dx ) );
	desktop.y = MIN( h-1, MAX( 0, y + dy ) );
	if ( button == 0 ) desktop.drag = 0;
	if ( button == 1 ) {
		for ( int j = 0; j <= !desktop.modal; ++j ) {
			int index = top ^ j;
			r = &desktop.panels[index];
			if ( x < r->x || y < r->y || x >= r->x+r->w || y >= r->y+r->h ) continue;
			wired_focus( index ? desktop.slot : 0 );
			desktop.drag = y < r->y+24 ? 1 : ( x >= r->x+r->w-20 && y >= r->y+r->h-20 ? 2 : 0 );
			break;
		}
	} else if ( desktop.drag == 1 ) {
		r->x = wired_bound( r->x + (int)desktop.x - (int)x, 0, w-r->w );
		r->y = wired_bound( r->y + (int)desktop.y - (int)y, 0, h-r->h );
	} else if ( desktop.drag == 2 ) {
		r->w = wired_bound( (int)desktop.x-r->x+8, 100, w-r->x );
		r->h = wired_bound( (int)desktop.y-r->y+8, 80, h-r->y );
	}
	return qtrue;
}

static void wired_window_chrome( int index, int active ) {
	const float bar[4] = { .09f, .11f, .15f, 1 };
	const float bright[4] = { .83f, .27f, .14f, 1 };
	const float text[4] = { 1, 1, 1, 1 };
	wired_rect_t r = desktop.panels[index];
	WUI_FillRect( r.x, r.y, r.w, 24, active ? bright : bar );
	SCR_DrawStringExt( r.x+6, r.y+4, 14, index ? "Viewer" : "Host", text, qtrue, qtrue );
	WUI_FillRect( r.x+r.w-14, r.y+r.h-14, 14, 14, active ? bright : bar );
	re.SetColor( NULL );
}

// The two-panel desktop keeps its existing drag and modal behavior.
// A grid also works when the primary provider has left the registry.
static int wired_grid_providers( clientApp_t **owners, int *keys ) {
	int count = 0;
	if ( !wired_has_client_peers() ) return 0;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *app = &clientApps[i];
		if ( !app->cgvm || app->state != CA_ACTIVE || app->lifecycle != WIRED_APP_RUNNING ) continue;
		char id[64];
		if ( i ) Com_sprintf( id, sizeof(id), "main_scene_full#%d", i );
		else Q_strncpyz( id, "main_scene_full", sizeof(id) );
		const wuiViewportProvider_t *provider = WiredUI_FindViewportProvider( id );
		if ( !provider || !provider->is_vm_routed || WiredUI_FindViewportOwner( id ) != app->cgvm ) continue;
		if ( keys ) keys[count] = provider->vm_key;
		owners[count++] = app;
	}
	return (count > 2 || (count && owners[0] != clientActiveApp)) ? count : 0;
}

qboolean wired_grid_active( void ) {
	clientApp_t *owners[MAX_LOCAL_CGAME_VMS];
	return wired_grid_providers( owners, NULL ) > 0;
}

static qboolean wired_render_grid( int x, int y, int w, int h ) {
	clientApp_t *owners[MAX_LOCAL_CGAME_VMS];
	int keys[MAX_LOCAL_CGAME_VMS];
	int count = wired_grid_providers( owners, keys );
	if ( !count ) return qfalse;
	int rows = count > 2 ? 2 : 1;
	for ( int n = 0; n < count; ++n ) {
		clientApp_t *app = owners[n];
		int row = n/2, col = n%2, cols = MIN( 2, count - 2*row );
		int left = x + col*w/cols, top = y + row*h/rows;
		int width = x + (col+1)*w/cols - left, height = y + (row+1)*h/rows - top;
		app->compositeFirst = n+1 < count;
		if ( app == clientActiveApp ) CL_RenderCGameViewport( app->cgvm, keys[n], left, top, width, height );
		else wired_render_peer( app, keys[n], left, top, width, height );
		app->compositeFirst = qfalse;
		if ( width >= 220 && height >= 60 && Cvar_VariableIntegerValue("cl_drawHud") && app->panelHud.visible ) {
			char line[160];
			Com_sprintf( line, sizeof(line), "%d  %.18s%s", (int)(app-clientApps),
				app->cl.mapname, app->panelHud.text );
			int size = MIN( 14, MAX( 8, (width-12)/(int)strlen(line) ) );
			line[MIN( (int)sizeof(line)-1, (width-12)/size )] = 0;
			SCR_DrawStringExt( left+6, top+height-20, size, line, colorWhite, qtrue, qtrue );
		}
	}
	return qtrue;
}

void WiredUI_RenderViewport( float x, float y, float w, float h,
                              const char *viewportId )
{
	const wuiViewportProvider_t *prov;
	wuiViewportRect_t            rectNorm;
	float                        invW, invH;
	const vec4_t                 redPlaceholder = { 1.0f, 0.0f, 0.0f, 0.5f };

	if ( w <= 0.0f || h <= 0.0f ) return;
	if ( !viewportId || !viewportId[ 0 ] ) {
		COM_WARN( LOG_CH( ch_ui ),
			"WiredUI_RenderViewport: viewport itemDef missing `id`\n" );
		WUI_FillRect( x, y, w, h, redPlaceholder );
		re.SetColor( NULL );
		return;
	}

	if ( !Q_stricmp( viewportId, "main_scene_full" ) &&
			wired_render_grid( x, y, w, h ) ) return;
	prov = WiredUI_FindViewportProvider( viewportId );

	if ( !prov || ( !prov->is_vm_routed && !prov->render ) ) {
		COM_WARN( LOG_CH( ch_ui ),
			"WiredUI_RenderViewport: no provider for id '%s' — drawing placeholder\n",
			viewportId );
		WUI_FillRect( x, y, w, h, redPlaceholder );
		re.SetColor( NULL );
		return;
	}

	/* Provider rect is normalized [0,1] relative to the swapchain. The
	 * compositor passes us pixel coords (real screen space), so convert
	 * back via the cached glconfig dims that already gate the emit. */
	invW = ( cls.glconfig.vidWidth  > 0 ) ? 1.0f / (float) cls.glconfig.vidWidth  : 0.0f;
	invH = ( cls.glconfig.vidHeight > 0 ) ? 1.0f / (float) cls.glconfig.vidHeight : 0.0f;
	rectNorm.x = x * invW;
	rectNorm.y = y * invH;
	rectNorm.w = w * invW;
	rectNorm.h = h * invH;

	if ( prov->is_vm_routed ) {
		/* cgame VM provider: enter the cgame via the VM_Call ABI. A raw
		 * fn-ptr deref of VM-space code is invalid (the black-screen defect).
		 * The VM_Call itself lives in cl_cgame.c (CL_RenderCGameViewport) so
		 * this engine file stays free of cgame headers. Route to the OWNING
		 * app's cgame VM (the owner captured at register time) so each app's
		 * viewport renders its own scene, not the focused app's. */
		if ( !Q_stricmp( viewportId, "main_scene_full" ) ) {
			for ( int i = 1; i < MAX_LOCAL_CGAME_VMS; ++i ) {
				clientApp_t *peer = &clientApps[i];
				if ( !peer->viewClient || peer->state != CA_ACTIVE || !peer->cgvm ||
						peer->lifecycle != WIRED_APP_RUNNING ) continue;
				char id[64];
				Com_sprintf( id, sizeof( id ), "%s#%d", viewportId, i );
				const wuiViewportProvider_t *other = WiredUI_FindViewportProvider( id );
				if ( !other || !other->is_vm_routed || WiredUI_FindViewportOwner( id ) != peer->cgvm ) continue;
				int half = (int)w / 2;
				qboolean floating = desktop.slot == i && x == 0 && y == 0 && w >= 240 && h >= 160;
				int top = floating && wired_input_app() == peer;
				wired_rect_t panels[2] = { {x,y,half,h}, {x+half,y,w-half,h} };
				if ( floating ) {
					if ( desktop.width != (int)w || desktop.height != (int)h ) {
						desktop.width = w;
						desktop.height = h;
						desktop.x = w * .5f;
						desktop.y = h * .5f;
						desktop.panels[0] = (wired_rect_t){0,0,w*.6f,h*.8f};
						desktop.panels[1] = (wired_rect_t){w*.4f,h*.2f,w*.6f,h*.8f};
					}
					memcpy( panels, desktop.panels, sizeof( panels ) );
				}
				for ( int pass = 0; pass < 2; ++pass ) {
					int index = pass ? top : !top;
					clientApp_t *owner = index ? peer : clientActiveApp;
					wired_rect_t r = panels[index];
					if ( floating ) { r.y += 24; r.h -= 24; }
					owner->compositeFirst = pass == 0;
					if ( index ) wired_render_peer( peer, other->vm_key, r.x, r.y, r.w, r.h );
					else CL_RenderCGameViewport( owner->cgvm, prov->vm_key, r.x, r.y, r.w, r.h );
					owner->compositeFirst = qfalse;
				}
				// Leave the final scene selected until deferred presentation consumes it.
				if ( floating && desktop.slot ) {
					wired_window_chrome( !top, 0 );
					wired_window_chrome( top, 1 );
					WUI_FillRect( desktop.x, desktop.y, 6, 6, colorWhite );
					re.SetColor( NULL );
				}
				return;
			}
		}
		CL_PROF( cgr, CL_RenderCGameViewport(
			(void *)WiredUI_FindViewportOwner( viewportId ), prov->vm_key,
			(int)x, (int)y, (int)w, (int)h ) );
		if ( viewError[0] && !Q_stricmp( viewportId, "main_scene_full" ) ) {
			const float panel[4] = { .06f, .07f, .1f, .96f };
			int left = x + w*.5f - 180, top = y + h*.5f - 44;
			char line[48];
			Q_strncpyz( line, viewError, sizeof( line ) );
			WUI_FillRect( left, top, 360, 88, panel );
			re.SetColor( NULL );
			SCR_DrawStringExt( left+12, top+8, 16, "Viewer closed", colorWhite, qtrue, qtrue );
			SCR_DrawStringExt( left+12, top+34, 13, line, colorWhite, qtrue, qtrue );
			SCR_DrawStringExt( left+12, top+60, 13, "Click to dismiss", colorWhite, qtrue, qtrue );
		}
	} else if ( prov->render ) {
		/* host-side provider (attract-mode bg / demo viewer). */
		prov->render( &rectNorm, prov->userdata );
	}
}

#endif /* FEAT_WIRED_UI */
