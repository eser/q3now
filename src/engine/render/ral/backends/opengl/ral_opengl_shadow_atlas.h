// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_OPENGL_SHADOW_ATLAS_H
#define WIRED_RAL_OPENGL_SHADOW_ATLAS_H

/* Shared with GLSL. Stack point tiles column first to keep each posed face
 * and its shell adjacent. Cascades occupy full rows at their linear offset. */
#define WIRED_GL_POINT_HEIGHT (WIRED_CSM_OFFSET / WIRED_CSM_EDGE)
#define WIRED_GL_SHADOW_X(i) ((i) < WIRED_CSM_OFFSET ? \
	(i) / (WIRED_POINT_EDGE * WIRED_GL_POINT_HEIGHT) * WIRED_POINT_EDGE + (i) % WIRED_POINT_EDGE : \
	(i) % WIRED_CSM_EDGE)
#define WIRED_GL_SHADOW_Y(i) ((i) < WIRED_CSM_OFFSET ? \
	(i) / WIRED_POINT_EDGE % WIRED_GL_POINT_HEIGHT : (i) / WIRED_CSM_EDGE)
#define WIRED_GL_SHADOW_UNIT 10
#endif
