// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
cl_wired_hud_elem_statusbar_value.c — Generic bound text-value element.
*/

#include "../../../client.h"
#include "cl_wired_ui_hud_compat.h"
#include "cl_wired_ui_hud_private.h"
#include "cl_wired_ui_hud_state.h"
#include "cl_wired_store.h"
#include "cl_wired_text.h"

#if FEAT_WIRED_UI

typedef struct {
	modernhudConfig_t    config;
	modernhudTextContext_t ctx;
} modernHudElementStatusbarValue_t;

void wired_hud_layout_statusbar_value( void *context, const vec4_t rect ) {
	modernHudElementStatusbarValue_t *element = context;
	Vector4Copy( rect, element->config.rect.value );
	CG_ModernHUDTextMakeContext( &element->config, &element->ctx );
	CG_ModernHUDFillAndFrameForText( &element->config, &element->ctx );
	element->ctx.flags |= DS_FORCE_COLOR;

	/* Reserve a stable three-digit field in centered status cards. Fit once
	 * per resolved layout so changing the value never changes the type size. */
	if ( ( element->ctx.flags & DS_VCENTER ) && element->config.rect.isSet ) {
		const float width = element->config.rect.value[2];
		const float height = element->config.rect.value[3];
		if ( width > 0 && height > 0 ) {
			const float size = MIN( element->ctx.coord.named.h, height );
			const float digits = Text_Measure( "000", element->ctx.fontId, size );
			element->ctx.coord.named.h = digits > width ? size * width / digits : size;
		}
	}
}

void *CG_ModernHUDElementStatusbarValueCreate( const modernhudConfig_t *config ) {
	modernHudElementStatusbarValue_t *element;

	ModernHUD_ELEMENT_INIT( element, config );

	if ( !element->config.text.isSet ) {
		Q_strncpyz( element->config.text.value, "%s", sizeof( element->config.text.value ) );
	}

	wired_hud_layout_statusbar_value( element, config->rect.value );

	return element;
}

void CG_ModernHUDElementStatusbarValueRoutine( void *context ) {
	modernHudElementStatusbarValue_t *element = (modernHudElementStatusbarValue_t *)context;

	if ( !element->config.bind.isSet ) return;

	/* Try Wired Store first, fall back to old binding */
	{
		char storeKey[128];
		wuiStoreEntry_t *storeEntry;
		wuiStoreEntry_t *colorEntry;
		char colorKey[128];

		Com_sprintf( storeKey, sizeof( storeKey ), "player.%s.text", element->config.bind.value );
		storeEntry = WiredStore_Get( storeKey );
		if ( storeEntry && storeEntry->text[0] ) {
			/* Dispatch 5.22 S1: an explicitly-declared .wui forecolor wins
			 * (config.color.isSet); else fall back to the store's value-driven
			 * color (default.wui legacy gradient). Mirrors statusbar_bar. */
			if ( !element->config.color.isSet ) {
				Com_sprintf( colorKey, sizeof( colorKey ), "player.%s.color", element->config.bind.value );
				colorEntry = WiredStore_Get( colorKey );
				if ( colorEntry ) {
					Vector4Copy( colorEntry->color, element->config.color.value.rgba );
				}
			}

			element->ctx.text = storeEntry->text;
			CG_ModernHUDFill( &element->config );
			CG_ModernHUDTextPrint( &element->config, &element->ctx );
			return;
		}
	}

	/* Fall back to old binding system */
	{
		const wiredHudBinding_t *binding;

		binding = WiredHud_FindBinding( element->config.bind.value );
		if ( !binding || !binding->visible ) return;

		element->ctx.text = (char *)binding->text;
		if ( !element->config.color.isSet ) {
			Vector4Copy( binding->color, element->config.color.value.rgba );
		}

		CG_ModernHUDFill( &element->config );
		CG_ModernHUDTextPrint( &element->config, &element->ctx );
	}
}

#endif // FEAT_WIRED_UI