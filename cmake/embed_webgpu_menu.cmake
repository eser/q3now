# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

# The portable shader consumes a per-draw block. Carry it on the four UI
# vertices instead, avoiding another buffer upload and bind group per frame.
file(READ "${INPUT}" shader)
string(REPLACE "@group(2) @binding(0)\nvar<uniform> u: MenuBgBlock;"
    "var<private> u: MenuBgBlock;" shader "${shader}")
string(REPLACE "@builtin(position) gl_FragCoord:"
    "@location(1) @interpolate(flat) params: vec4<f32>, @location(2) @interpolate(flat) resolution: vec2<f32>, @builtin(position) gl_FragCoord:"
    shader "${shader}")
string(REPLACE "    frag_tex_coord_1 = frag_tex_coord;"
    "    u = MenuBgBlock(params.x, params.y, params.z, params.w, resolution.x, resolution.y, 0.0, 0.0);\n    frag_tex_coord_1 = frag_tex_coord;"
    shader "${shader}")
if(NOT shader MATCHES "var<private> u:" OR NOT shader MATCHES "params: vec4" OR NOT shader MATCHES "u = MenuBgBlock")
    message(FATAL_ERROR "Unexpected portable menu shader interface")
endif()
string(REPLACE "\n" "\\n\"\n\"" shader "${shader}")
file(WRITE "${OUTPUT}" "static const char s_menuFragmentWgsl[] = \"${shader}\";\n")
