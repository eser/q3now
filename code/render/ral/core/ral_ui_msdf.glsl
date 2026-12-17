// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Linear atlas samples. The derivative is in framebuffer pixels, independent
// of atlas dimensions or glyph scale. Return coverage for straight-alpha UI.
#ifdef __METAL_VERSION__
static float wired_ui_coverage(float3 rgb) {
#else
float wired_ui_coverage(vec3 rgb) {
#endif
    float d = max(min(rgb.r, rgb.g), min(max(rgb.r, rgb.g), rgb.b)) - 0.5;
    return clamp(d / max(fwidth(d), 1.0 / 1024.0) + 0.5, 0.0, 1.0);
}
