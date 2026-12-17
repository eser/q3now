// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// The left tile holds world depth and the right tile holds animated depth.
// Vulkan's positive viewport height maps positive clip Y to positive row Y.
float sampleShadow(vec3 worldPos, float viewDepth, out int outCascade) {
	outCascade = 0;
	for (int c = 0; c < 3; ++c) {
		vec3 p = (cascadeMVP[c] * vec4(worldPos, 1.0)).xyz;
		if (max(abs(p.x),abs(p.y)) >= 0.99 || p.z <= 0.0 || p.z >= 1.0) continue;
		outCascade = c;
		ivec3 xy = ivec3(ivec2(p.xy * 128.0 + 128.0), c);
		float z = p.z - (1.5 + float(c*c)*2.0)/8192.0;
		float world = texelFetch(shadowMap, xy, 0).r < z ? 0.88 : 1.0;
		float model = texelFetch(shadowMap, xy+ivec3(256,0,0), 0).r < z ? 0.48 : 1.0;
		return world * model;
	}
	return 1.0;
}
