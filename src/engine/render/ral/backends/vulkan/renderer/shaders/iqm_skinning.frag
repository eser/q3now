// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#version 450

// IQM GPU skinning fragment shader
// Linear normal and ORM maps share the albedo UVs.
layout(set = 2, binding = 0) uniform sampler2D normalMap;
layout(set = 3, binding = 0) uniform sampler2D ormMap;
layout(location = 3) in vec3 viewVector;
layout(location = 4) flat in vec4 lightPbr;
layout(location = 5) flat in vec3 ambientGrid;
layout(location = 6) flat in vec3 directedGrid;
layout(location = 7) flat in vec3 paintTint;

layout(set = 1, binding = 0) uniform sampler2D texture0;

layout(location = 0) in vec2 frag_tex_coord;
layout(location = 1) in vec3 frag_normal;
layout(location = 2) in vec4 frag_tangent;  // tangent (xyz) + bitangent sign (w)

layout(location = 0) out vec4 out_color;
#ifdef USE_TEMPORAL_INVALIDATE
layout(location = 1) out vec2 out_temporal_velocity;
layout(location = 2) out float out_temporal_validity;
#endif

// Precise piecewise sRGB <-> linear conversion.
// Duplicated in every fragment shader per the engine-wide
// unconditional linear migration; compile.mjs lacks #include
// support. Matches m1/m2 verbatim. linearToSRGB is unused here —
// driver DCEs it; kept for migration symmetry.
vec3 sRGBToLinear( vec3 c ) {
	c = max( c, vec3( 0.0 ) );
	bvec3 cutoff = lessThanEqual( c, vec3( 0.04045 ) );
	vec3 lo = c / 12.92;
	vec3 hi = pow( ( c + vec3( 0.055 ) ) / 1.055, vec3( 2.4 ) );
	return mix( hi, lo, vec3( cutoff ) );
}

vec3 linearToSRGB( vec3 c ) {
	c = max( c, vec3( 0.0 ) );
	bvec3 cutoff = lessThanEqual( c, vec3( 0.0031308 ) );
	vec3 lo = c * 12.92;
	vec3 hi = pow( c, vec3( 1.0 / 2.4 ) ) * 1.055 - 0.055;
	return mix( hi, lo, vec3( cutoff ) );
}

#include "../../../../core/ral_hybrid_light.glsl"
#define wired_iqm_linear sRGBToLinear
#include "iqm_light.glsl"

// Same dynamic item as BoneMatrices. Keep its vertex-only prefix opaque.
layout(set = 0, binding = 0, std140) uniform CharacterLights {
	vec4 boneRows[128*3];
	mat4 transform;
	vec4 eye, direction, ambient, directed;
	vec4 sources[12];
	vec4 axis[3];
	vec4 modelGi[12];
};

void main() {
	// Decode the albedo sample to linear. texture0
	// is an sRGB-encoded colour texture (UNORM format, display-domain
	// byte content). Alpha stays raw (alpha is not sRGB-encoded).
	vec4 tex = texture(texture0, frag_tex_coord);
	vec3 base = sRGBToLinear(tex.rgb);
	if (paintTint.r >= 0.0) {
		base *= mix(vec3(1.0), sRGBToLinear(paintTint), tex.a);
		tex.a = 1.0;
	}
	vec3 n = normalize(frag_normal);
	vec3 light = lightPbr.xyz;
	vec3 orm = vec3(-1.0);
	uint flags = 5u;
	if (lightPbr.w > 0.5) {
		vec3 t = normalize(frag_tangent.xyz - n*dot(n,frag_tangent.xyz));
		vec3 b = -frag_tangent.w*cross(n,t);
		vec3 mapped = texture(normalMap,frag_tex_coord).xyz*2.0-1.0;
		n = normalize(mat3(t,b,n)*mapped);
		orm = texture(ormMap,frag_tex_coord).rgb;
		flags |= 131072u;
	}
	vec3 v = normalize(viewVector);
	vec3 lit = wired_iqm_light(base,flags,n,v,orm,ambientGrid,
		directedGrid*light.x,directedGrid*light.y,directedGrid*light.z);
	if (modelGi[0].w > 0.0) {
		mat3 basis = mat3(axis[0].xyz,axis[1].xyz,axis[2].xyz);
		vec3 position = basis * (eye.xyz-viewVector);
		vec3 normal = normalize(basis*n);
		vec4 gi = vec4(0.0);
		for (int i=0; i<12; i+=3) {
			if (modelGi[i].w <= 0.0) break;
			gi += wired_model_gi(modelGi[i],modelGi[i+1].xyz,modelGi[i+2].xyz,position,normal);
		}
		lit += base*gi.rgb/max(1.0,gi.w)*(orm.x < 0.0 ? 1.0 : orm.r*(1.0-orm.b));
	}
	for (int i=0; i<12; i+=3) {
		if (sources[i].w <= 0.0) break;
		lit += wired_surface_light(sources[i],sources[i+1],sources[i+2],
			eye.xyz-viewVector,n,v,base,orm);
	}
	out_color = vec4(lit,tex.a);
#ifdef USE_TEMPORAL_INVALIDATE
	out_temporal_velocity = vec2( 0.0 );
	out_temporal_validity = 0.0;
#endif
}
