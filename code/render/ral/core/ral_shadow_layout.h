// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_SHADOW_LAYOUT_H
#define WIRED_RAL_SHADOW_LAYOUT_H

/* Depth offsets are scalar texels. Keep expressions valid in C, GLSL and WGSL. */
#define WIRED_POINT_EDGE 128u
#define WIRED_CSM_EDGE 512u
#define WIRED_POINT_FACES 24u
#define WIRED_CSM_BASE (2u * WIRED_POINT_FACES)
#define WIRED_POINT_TEXELS (WIRED_POINT_EDGE * WIRED_POINT_EDGE)
#define WIRED_CSM_TEXELS (WIRED_CSM_EDGE * WIRED_CSM_EDGE)
#define WIRED_POSED_OFFSET (WIRED_POINT_FACES * WIRED_POINT_TEXELS)
#define WIRED_CSM_OFFSET (3u * WIRED_POSED_OFFSET)
#define WIRED_CSM_PLANE (3u * WIRED_CSM_TEXELS)
#endif
