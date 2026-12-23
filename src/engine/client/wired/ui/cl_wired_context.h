// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_UI_CONTEXT_H
#define WIRED_UI_CONTEXT_H

#include "../../../qcommon/q_shared.h"

#define WIRED_MENU_STACK_DEPTH 8
#define WUI_POPUP_QUEUE_MAX 8

typedef struct {
	char profile[MAX_QPATH];
	struct wired_canvas_worker_s *worker;
	float x, y, scale, left, top;
} wired_canvas_t;

// Menu definitions and font atlases belong to WiredUI. Navigation, input
// and modal state belong to a single launch. Lua menus live in its VM.
typedef struct {
	int activeMenu, depth, focusItem;
	char stack[WIRED_MENU_STACK_DEPTH][64];
	struct wiredItemDef_s *returnFocus[WIRED_MENU_STACK_DEPTH];
	struct wiredItemDef_s *focused, *hovered;
	float cursorX, cursorY;
	struct {
		char menuName[64];
		qboolean active;
		int pushTimeMs;
	} popups[WUI_POPUP_QUEUE_MAX];
	int popupHead, popupTail, popupCount;
	wired_canvas_t canvas;
} wired_ui_context_t;

wired_ui_context_t *wired_native_ui( void );
qboolean wired_shell_active( void );
void wired_shell_key( int key );
void wired_ui_release_input( void );
#endif
