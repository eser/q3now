// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../../../client.h"
#include "cl_wired_ui_hud_compat.h"
#include "cl_wired_ui_hud_private.h"

#if FEAT_WIRED_UI

typedef struct
{
	modernhudConfig_t config;
	modernhudTextContext_t ctx;
} modernHudElementFPS_t;

void wired_hud_layout_fps( void *context, const vec4_t rect ) {
	modernHudElementFPS_t *element = context;
	Vector4Copy( rect, element->config.rect.value );
	CG_ModernHUDTextMakeContext( &element->config, &element->ctx );
	CG_ModernHUDFillAndFrameForText( &element->config, &element->ctx );
}

void* CG_ModernHUDElementFPSCreate(const modernhudConfig_t* config)
{
	modernHudElementFPS_t* element;

	WHUD_ELEMENT_INIT_TEXT( element, config );

	return element;
}

void CG_ModernHUDElementFPSRoutine(void* context)
{
	modernHudElementFPS_t* element = (modernHudElementFPS_t*)context;

	const int fps = cls.frameRate.fps;
	if ( !fps ) return;

	if (element->config.style.isSet && element->config.style.value == 1)
	{
		element->ctx.text = va("%i", fps);
	}
	else
	{
		element->ctx.text = va("%ifps", fps);
	}

	CG_ModernHUDTextPrint(&element->config, &element->ctx);
}

#endif // FEAT_WIRED_UI
