// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
cl_wired_draw.h — Wired UI draw helpers (real screen pixel coordinates)
*/

#ifndef CL_WIRED_DRAW_H
#define CL_WIRED_DRAW_H

/* Draw a shader at real screen pixel coordinates (no AdjustFrom640). */
static ID_INLINE void WUI_DrawPic( float x, float y, float w, float h, qhandle_t shader ) {
	re.DrawStretchPic( x, y, w, h, 0, 0, 1, 1, shader );
}

/* Fill a rect at real screen pixel coordinates (no AdjustFrom640).
 * Does NOT reset color to white afterwards; caller or B.7 dedup handles state. */
static ID_INLINE void WUI_FillRect( float x, float y, float w, float h, const float *color ) {
	re.SetColor( color );
	re.DrawStretchPic( x, y, w, h, 0, 0, 0, 0, cls.whiteShader );
}

#endif /* CL_WIRED_DRAW_H */
