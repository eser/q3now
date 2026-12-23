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

// Surface positions live
// in the compositor and never cross the VM boundary as writable handles.
typedef struct { int x, y, w, h; } wired_rect_t;
static char viewError[128];
static struct {
	int slot, modal, drag, width, height;
	qboolean selected, captured;
	wired_rect_t scriptBounds[MAX_LOCAL_CGAME_VMS];
	wired_app_token_t scriptOwner[MAX_LOCAL_CGAME_VMS];
	float x, y;
	wired_rect_t panels[2];
} desktop;

// Visible VM surfaces are rebuilt in paint order. Keep tokens, never VM or
// renderer pointers. Direct drawing borrows the current world until EndFrame.
typedef struct {
	wired_app_token_t owner;
	wired_rect_t bounds;
	int key;
} wired_surface_t;

static struct {
	wired_surface_t visible[32];
	int count;
	wired_rect_t damage, previous;
	qboolean grid, hasScript;
} surfaces;

static void wired_damage( wired_rect_t *dst, wired_rect_t r ) {
	if ( !dst->w ) { *dst = r; return; }
	int right = MAX( dst->x+dst->w, r.x+r.w );
	int bottom = MAX( dst->y+dst->h, r.y+r.h );
	dst->x = MIN( dst->x, r.x );
	dst->y = MIN( dst->y, r.y );
	dst->w = right-dst->x;
	dst->h = bottom-dst->y;
}

static void wired_publish_surface( wired_surface_t s ) {
	if ( surfaces.count >= (int)ARRAY_LEN(surfaces.visible) ) return;
	surfaces.visible[surfaces.count++] = s;
	wired_damage( &surfaces.damage, s.bounds );
	wired_damage( &surfaces.previous, s.bounds );
}

void wired_surfaces_begin( void ) {
	// A moving or disappearing surface exposes its old pixels too.
	surfaces.damage = surfaces.previous;
	surfaces.previous = (wired_rect_t){0};
	surfaces.count = 0;
	surfaces.grid = surfaces.hasScript = qfalse;
}

qboolean wired_grid_active( void ) {
	// Layer policy runs before the first viewport is emitted.
	int count = wired_canvas_surfaces( NULL );
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i )
		if ( clientApps[i].runtime == WIRED_RUNTIME_GAME && clientApps[i].state == CA_ACTIVE &&
			 clientApps[i].lifecycle == WIRED_APP_RUNNING ) ++count;
	return surfaces.grid || count > 1;
}

int wired_surface_hit( int x, int y ) {
	for ( int i = surfaces.count-1; i >= 0; --i ) {
		const wired_surface_t *s = &surfaces.visible[i];
		wired_rect_t r = s->bounds;
		if ( x < r.x || y < r.y || x >= r.x+r.w || y >= r.y+r.h ) continue;
		clientApp_t *app = wired_app_resolve( s->owner );
		if ( app && app->lifecycle == WIRED_APP_RUNNING ) return s->owner.slot;
	}
	return -1;
}

int wired_surface_frame( int damage[4] ) {
	damage[0] = surfaces.damage.x;
	damage[1] = surfaces.damage.y;
	damage[2] = surfaces.damage.w;
	damage[3] = surfaces.damage.h;
	return surfaces.count;
}

// Exercise the regular input path in automated runs, using logical window coordinates.
void wired_test_surface_f( void ) {
	if ( !com_automated || !com_automated->integer || (Cmd_Argc() != 3 && Cmd_Argc() != 4) ) return;
	float x = atof( Cmd_Argv(1) ), y = atof( Cmd_Argv(2) );
	float sx = (float)cls.glconfig.vidWidth / MAX( 1, cls.glconfig.vidWidthLogical );
	float sy = (float)cls.glconfig.vidHeight / MAX( 1, cls.glconfig.vidHeightLogical );
	if ( surfaces.hasScript || surfaces.grid ) CL_MouseEvent( x*sx-desktop.x, y*sy-desktop.y );
	int hit = surfaces.hasScript || surfaces.grid ? wired_surface_hit( desktop.x, desktop.y ) : wired_surface_hit( x*sx, y*sy );
	if ( hit >= 0 && !strcmp( Cmd_Argv(3), "click" ) ) {
		CL_KeyEvent( K_MOUSE1, qtrue, cls.realtime );
		CL_KeyEvent( K_MOUSE1, qfalse, cls.realtime );
	}
	Com_Log( SEV_INFO, LOG_CH(ch_ui), "Surface hit %d,%d slot=%d count=%d\n",
		(int)x, (int)y, hit, surfaces.count );
}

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
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		if ( !clientApps[i].viewClient || clientApps[i].state != CA_ACTIVE ||
				clientApps[i].lifecycle != WIRED_APP_RUNNING ) continue;
		desktop.selected = qtrue;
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

void wired_sync_surface_pointer( float x, float y ) {
	desktop.x = Com_Clamp( 0, cls.glconfig.vidWidth-1, x );
	desktop.y = Com_Clamp( 0, cls.glconfig.vidHeight-1, y );
}

void wired_release_surface_pointer( void ) {
	desktop.captured = qfalse;
}

static qboolean wired_surface_pointer( float dx, float dy, int button, unsigned eventMs );

qboolean wired_surface_key( int key, qboolean down, unsigned eventMs ) {
	if ( key == K_CONSOLE || key == K_PRINT || (Key_GetCatcher() & KEYCATCH_CONSOLE) ) return qfalse;
	if ( wired_shell_active() ) {
		if ( down ) wired_shell_key( key );
		return qtrue;
	}
	if ( key == K_F9 && surfaces.grid && !wired_canvas_active() && !Key_GetCatcher() ) {
		if ( down ) {
			Key_ClearStates();
			wired_reset_game_input( wired_input_app() );
			desktop.captured = !desktop.captured;
		}
		return qtrue;
	}
#ifdef __APPLE__
	if ( down && wired_canvas_active() && wired_canvas_echo( key, eventMs ) ) return qtrue;
#endif
	if ( key == K_MOUSE1 && wired_canvas_active() )
		return wired_surface_pointer( 0, 0, down, eventMs );
	if ( key == K_MOUSE1 && wired_window_pointer( 0, 0, down ) ) return qtrue;
	if ( !wired_canvas_active() ) return qfalse;
	if ( down ) wired_script_key( wired_canvas_owner(), key, eventMs );
	return qtrue;
}

// Input uses the last painted bounds, including the design-space letterbox.
// Never forward a stale hit to a new occupant of the same slot.
static qboolean wired_surface_pointer( float dx, float dy, int button, unsigned eventMs ) {
	wired_sync_surface_pointer( desktop.x+dx, desktop.y+dy );
	int slot = wired_surface_hit( desktop.x, desktop.y );
	if ( slot < 0 ) return qtrue;
	clientApp_t *app = &clientApps[slot];
	if ( app->runtime != WIRED_RUNTIME_CANVAS ) {
		if ( button == 1 ) {
			if ( app->runtime == WIRED_RUNTIME_GAME ) wired_select_ui( app );
			else if ( wired_canvas_active() ) wired_select_ui( clientActiveApp );
			wired_focus( slot );
		}
		return qtrue;
	}
	if ( button == 1 && wired_canvas_owner() != app ) wired_select_ui( app );
	if ( wired_canvas_owner() != app ) return qtrue;
	wired_canvas_t *canvas = &app->ui.canvas;
	if ( canvas->scale <= 0 ) return qtrue;
	float x = (desktop.x - canvas->left) / canvas->scale;
	float y = (desktop.y - canvas->top) / canvas->scale;
	canvas->x = Com_Clamp( 0, 1280, x );
	canvas->y = Com_Clamp( 0, 720, y );
	if ( button == 1 && x >= 0 && y >= 0 && x < 1280 && y < 720 )
		wired_script_key( app, K_MOUSE1, eventMs );
	return qtrue;
}

qboolean wired_window_pointer( float dx, float dy, int button ) {
	if ( desktop.captured && surfaces.grid ) return qfalse;
	if ( wired_canvas_active() || ((surfaces.hasScript || surfaces.grid) && !Key_GetCatcher()) )
		return wired_surface_pointer( dx, dy, button, 0 );
	if ( viewError[0] && !Key_GetCatcher() && button >= 0 ) {
		if ( !button ) viewError[0] = 0;
		return qtrue;
	}
	if ( !desktop.selected || !desktop.width || Key_GetCatcher() ) {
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
			wired_focus( index ? desktop.slot : CL_ActiveCgameInstance() );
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

// An apps: viewport selects a provider family. A missing primary does not
// invalidate its siblings. Resolve all owners before entering the first VM.
static qboolean wired_render_surfaces( const char *family, int x, int y, int w, int h ) {
	wired_surface_t plan[MAX_LOCAL_CGAME_VMS] = {0};
	int count = 0;
	int game = CL_ActiveCgameInstance();
	for ( int n = 0; n < MAX_LOCAL_CGAME_VMS; ++n ) {
		int i = n == 0 ? game : n <= game ? n-1 : n;
		clientApp_t *app = &clientApps[i];
		if ( !app->cgvm || app->state != CA_ACTIVE || app->lifecycle != WIRED_APP_RUNNING ) continue;
		char id[64];
		if ( i != game ) Com_sprintf( id, sizeof(id), "%s#%d", family, i );
		else Q_strncpyz( id, family, sizeof(id) );
		const wuiViewportProvider_t *provider = WiredUI_FindViewportProvider( id );
		if ( !provider || !provider->is_vm_routed || WiredUI_FindViewportOwner( id ) != app->cgvm ) continue;
		plan[count].owner = wired_level_token( app );
		plan[count++].key = provider->vm_key;
	}
	int gameCount = count;
	if ( !Q_stricmp( family, "main_scene_full" ) ) {
		wired_app_token_t owners[MAX_LOCAL_CGAME_VMS];
		int scripts = wired_canvas_surfaces( owners );
		for ( int i = 0; i < scripts && count < MAX_LOCAL_CGAME_VMS; ++i )
			plan[count++].owner = owners[i];
		if ( scripts ) surfaces.hasScript = qtrue;
	}
	if ( !count || ( count == 1 && plan[0].owner.slot == game ) ) return qfalse;
	if ( count > (int)ARRAY_LEN(surfaces.visible) - surfaces.count ) return qtrue;
	qboolean floating = !surfaces.hasScript && desktop.selected && count == 2 && plan[0].owner.slot == game && desktop.slot == plan[1].owner.slot &&
		x == 0 && y == 0 && w >= 240 && h >= 160;
	int top = floating && wired_input_app() == &clientApps[desktop.slot];
	if ( floating && ( desktop.width != w || desktop.height != h ) ) {
		desktop.width = w;
		desktop.height = h;
		desktop.x = w*.5f;
		desktop.y = h*.5f;
		desktop.panels[0] = (wired_rect_t){0,0,w*.6f,h*.8f};
		desktop.panels[1] = (wired_rect_t){w*.4f,h*.2f,w*.6f,h*.8f};
	}
	qboolean grid = count > 2 || (!floating && gameCount == 2 && clientApps[plan[1].owner.slot].runtime == WIRED_RUNTIME_GAME) || (count > 1 && (surfaces.hasScript || plan[0].owner.slot != game));
	if ( grid ) surfaces.grid = qtrue;
	int rows = (count+1)/2;
	int first = surfaces.count;
	for ( int n = 0; n < count; ++n ) {
		int index = floating ? (n ? top : !top) : n;
		wired_surface_t s = plan[index];
		int row = n/2, col = n%2, cols = MIN( 2, count - 2*row );
		int left = x + col*w/cols, topY = y + row*h/rows;
		s.bounds = floating ? desktop.panels[index] : (wired_rect_t){
			left, topY, x+(col+1)*w/cols-left, y+(row+1)*h/rows-topY };
		wired_rect_t r = s.bounds;
		if ( r.w <= 0 || r.h <= 0 || r.x >= cls.glconfig.vidWidth || r.y >= cls.glconfig.vidHeight ||
				r.x+r.w <= 0 || r.y+r.h <= 0 ) continue;
		if ( floating && !n ) {
			wired_rect_t cover = desktop.panels[top];
			if ( r.x >= cover.x && r.y >= cover.y && r.x+r.w <= cover.x+cover.w &&
					r.y+r.h <= cover.y+cover.h ) continue;
		}
		wired_publish_surface( s );
	}
	for ( int n = first; n < surfaces.count; ++n ) {
		wired_surface_t s = surfaces.visible[n];
		clientApp_t *app = wired_app_resolve( s.owner );
		if ( !app ) continue;
		wired_rect_t r = s.bounds;
		if ( app->runtime == WIRED_RUNTIME_CANVAS ) {
			int slot = s.owner.slot;
			wired_rect_t old = desktop.scriptBounds[slot];
			if ( desktop.scriptOwner[slot].generation != s.owner.generation || old.x != r.x || old.y != r.y ||
					old.w != r.w || old.h != r.h ) {
				desktop.scriptBounds[slot] = r;
				desktop.scriptOwner[slot] = s.owner;
				if ( wired_canvas_owner() == app ) {
					desktop.x = r.x + r.w*.5f;
					desktop.y = r.y + r.h*.5f;
				}
				app->ui.canvas.x = 640;
				app->ui.canvas.y = 360;
				desktop.captured = qfalse;
			}
			wired_clipped_script( s.owner, r.x, r.y, r.w, r.h );
			continue;
		}
		if ( !app->cgvm ) continue;
		if ( floating ) { r.y += 24; r.h -= 24; }
		// Only another 3D view needs the intermediate scene pass.
		app->compositeFirst = n+1 < first + gameCount;
		if ( surfaces.hasScript || app != clientActiveApp ) wired_render_peer( app, s.key, r.x, r.y, r.w, r.h );
		else CL_RenderCGameViewport( app->cgvm, s.key, r.x, r.y, r.w, r.h );
		app->compositeFirst = qfalse;
		qboolean panel = grid || (count == 1 && app != clientActiveApp);
		if ( panel && r.w >= 220 && r.h >= 60 && Cvar_VariableIntegerValue("cl_drawHud") && app->panelHud.visible ) {
			if ( app->runtime == WIRED_RUNTIME_GAME && app->panelHud.crosshair ) {
				int cx = r.x+r.w/2, cy = r.y+r.h/2;
				WUI_FillRect( cx-2, cy-2, 5, 5, colorBlack );
				WUI_FillRect( cx-1, cy-1, 3, 3, colorWhite );
				re.SetColor( NULL );
			}
			char line[160];
			Com_sprintf( line, sizeof(line), "%llu  %.18s%s", (unsigned long long)app->generation, app->cl.mapname, app->panelHud.text );
			int size = MIN( 14, MAX( 8, (r.w-12)/(int)strlen(line) ) );
			line[MIN( (int)sizeof(line)-1, (r.w-12)/size )] = 0;
			SCR_DrawStringExt( r.x+6, r.y+r.h-20, size, line, colorWhite, qtrue, qtrue );
		}
	}
	if ( (surfaces.hasScript || grid) && !desktop.captured && (wired_canvas_active() || !Key_GetCatcher()) ) {
		if ( grid ) {
			const vec4_t accent = { .38f, .83f, .93f, 1 };
			clientApp_t *focus = wired_canvas_active() ? wired_canvas_owner() : wired_input_app();
			for ( int i = first; i < surfaces.count; ++i ) {
				wired_surface_t *s = &surfaces.visible[i];
				if ( wired_app_resolve( s->owner ) == focus )
					WUI_FillRect( s->bounds.x, s->bounds.y, s->bounds.w, 3, accent );
			}
		}
		for ( int i = 0; i < 2; ++i ) {
			const float *color = i ? colorWhite : colorBlack;
			WUI_FillRect( desktop.x-8, desktop.y-2+i, 17, 5-2*i, color );
			WUI_FillRect( desktop.x-2+i, desktop.y-8, 5-2*i, 17, color );
		}
		re.SetColor( NULL );

	}
	if ( floating ) {
		wired_window_chrome( !top, 0 );
		wired_window_chrome( top, 1 );
		WUI_FillRect( desktop.x, desktop.y, 6, 6, colorWhite );
		re.SetColor( NULL );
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

	qboolean group = !Q_stricmpn( viewportId, "apps:", 5 );
	if ( group ) {
		viewportId += 5;
		if ( (wired_has_client_peers() || wired_canvas_surfaces( NULL )) && wired_render_surfaces( viewportId, x, y, w, h ) ) return;
	}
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
		// Keep the direct VM dispatch for one world. Publish its bounds so
		// hit testing and damage still cover the transition out of a grid.
		if ( group && WiredUI_FindViewportOwner( viewportId ) == clientActiveApp->cgvm ) {
			wired_surface_t s = { wired_level_token( clientActiveApp ), { x, y, w, h }, prov->vm_key };
			if ( s.owner.generation ) wired_publish_surface( s );
		}
		if ( group && wired_shell_active() && clientActiveApp->state == CA_ACTIVE &&
				WiredUI_FindViewportOwner( viewportId ) == clientActiveApp->cgvm ) {
			wired_render_peer( clientActiveApp, prov->vm_key, x, y, w, h );
		} else {
			CL_PROF( cgr, CL_RenderCGameViewport(
				(void *)WiredUI_FindViewportOwner( viewportId ), prov->vm_key,
				(int)x, (int)y, (int)w, (int)h ) );
		}
		if ( viewError[0] && group ) {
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
