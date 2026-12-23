// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#version 450
layout(set=0,binding=0) uniform sampler2D glow;
layout(set=1,binding=0) uniform sampler2D wide;
layout(location=0) in vec2 p;
layout(location=0) out vec4 out_color;
layout(constant_id=0) const float gain=1.0;
layout(constant_id=1) const float spread=1.0;

// Also consumed by generate_bloom.py for Metal, OpenGL and WebGPU.
void main() {
    vec3 light = texture(glow, p).rgb;
    if (spread > 0.0) {
        // A contiguous tent on the blurred mip keeps the halo centered on
        // its emitter. Screen-relative offsets would duplicate small highlights.
        vec2 d = 0.5 / vec2(textureSize(wide, 0));
        vec3 halo = (texture(wide, p + d).rgb + texture(wide, p - d).rgb
                   + texture(wide, p + vec2(d.x, -d.y)).rgb
                   + texture(wide, p + vec2(-d.x, d.y)).rgb) * 0.25;
        float peak = max(halo.r, max(halo.g, halo.b));
        light += spread * (halo*vec3(0.52, 0.69, 0.97) + peak*vec3(0.05, 0.13, 0.29));
    }
    out_color = vec4(light*gain, 0.0);
}
