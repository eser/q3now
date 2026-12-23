// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Each layer packs world, opaque and shell depth from left to right.
float wired_csm_tile(ivec3 q, vec2 f, float world, float z, float bias) {
    return wired_csm_pcf(world, texelFetch(shadowMap, q, 0).r,
        texelFetch(shadowMap, q+ivec3(1,0,0), 0).r,
        texelFetch(shadowMap, q+ivec3(0,1,0), 0).r,
        texelFetch(shadowMap, q+ivec3(1,1,0), 0).r, f.x, f.y, z, bias);
}
// Vulkan's positive viewport height maps positive clip Y to positive row Y.
float sampleShadow(vec3 worldPos, float viewDepth, out int outCascade) {
	outCascade = 0;
	for (int c = 0; c < 3; ++c) {
		vec3 p = (cascadeMVP[c] * vec4(worldPos, 1.0)).xyz;
		if (max(abs(p.x),abs(p.y)) >= 0.99 || p.z <= 0.0 || p.z >= 1.0) continue;
		outCascade = c;
		int edge = textureSize(shadowMap, 0).y;
		vec2 texel = (p.xy + 1.0) * (0.5 * float(edge));
		float world = texelFetch(shadowMap, ivec3(ivec2(texel), c), 0).r;
		ivec3 q = ivec3(ivec2(texel - 0.5), c) + ivec3(edge,0,0);
		vec2 f = fract(texel - 0.5);
		float bias = (1.5 + float(c*c)*2.0)/8192.0;
		float opaque = wired_csm_tile(q, f, world, p.z, bias);
		if (cascadeSplits.w <= 0.0) return opaque;
		float shell = wired_csm_tile(q+ivec3(edge,0,0), f, world, p.z, bias);
		return wired_csm_shell(opaque, shell, world, p.z, bias);
	}
	return 1.0;
}
