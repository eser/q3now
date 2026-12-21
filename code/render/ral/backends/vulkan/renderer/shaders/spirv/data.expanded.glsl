#version 450

#ifdef USE_TX2
#define USE_TX1
#endif

#ifdef USE_CL2
#define USE_CL1
#endif

#if defined(USE_TEMPORAL_MOTION) && (defined(USE_DEPTH_FADE) || defined(USE_DF) || defined(USE_IBL))
#error USE_TEMPORAL_MOTION is limited to the admitted depth-authoritative generic cohort
#endif

// The set-0 UBO is unconditional: even with no light/fog/shadow consumer it
// still carries packed_indices (the per-draw bindless table) at offset 544.
// The light/env + fog prefix is a fixed 128 B (eyePos + 3-vec4 union + 4 fog),
// declared in every permutation so the cascade / pad offsets are stable. The
// fog vec4s are always present (they back the vertex-stage fog factor).
layout(set = 0, binding = 0) uniform UBO {
	// light/env parameters:
	vec4 eyePos;				// vertex
#ifdef USE_ENT_COLOR
	vec4 ent_color0;			// fragment: ent.color[0]
	vec4 ent_color1;			// fragment: ent.color[1]
	vec4 ent_color2;			// fragment: ent.color[2]
#else
	vec4 lightPos;				// vertex: light origin
	vec4 lightColor;			// fragment: rgb + 1/(r*r)
	vec4 lightVector;			// fragment: linear dynamic light
#endif
	// fog parameters:
	vec4 fogDistanceVector;		// vertex
	vec4 fogDepthVector;		// vertex
	vec4 fogEyeT;				// vertex
	vec4 fogColor;				// fragment
#ifdef USE_SHADOWMAP
	// CSM cascade matrices / split distances at std140 offsets 144 / 400
	// (matches vkUniform_t, code/render/ral/backends/vulkan/renderer/vk.h). The prefix above is a fixed
	// 128 B, so one vec4 pad reaches 144. Fragment-stage only; consumed by
	// sampleShadow below.
	vec4 _pad_to_cascadeMVP[1];   // 128 -> 144
	mat4 cascadeMVP[4];           // offset 144, 256 bytes
	vec4 cascadeSplits;           // offset 400,  16 bytes
	// World fog reuses the unused model transform at 416. Skip MVP at 480.
	vec4 fogLamp, fogRgb, fogMaskA, fogMaskB;
	vec4 _pad_to_packed_indices[4]; // 480 -> 544
#else
	// No shadow cascades: pad from fogColor (128) over the host's cascade /
	// modelMatrix / mvp span to the bindless table at 544.
	vec4 _pad_to_fog_light[18]; // 128 -> 416
	vec4 fogLamp, fogRgb, fogMaskA, fogMaskB;
	vec4 _pad_to_packed_indices[4]; // 480 -> 544
#endif
	// Per-draw bindless index table (std140 uvec4[3] = 48 B). Roles 0..7 are
	// filled by the host packing loop; 8..11 are reserved capacity. See
	// vkUniform_t::packed_indices and WIRED_BINDLESS_PACK in vk.h.
	uvec4 packed_indices[3];      // offset 544, 48 bytes
	// World/material globals (vkUniform_t::worldLightParams). .x = r_lightmapBoost;
	// .yzw = wetness/frost/snow. The host folds melt into wetness and stamps all
	// channels into every ring item, so climate changes are live without a pipeline
	// rebuild. Appended at the end so all offsets above hold.
	vec4 worldLightParams;        // offset 592, 16 bytes
	// Enhanced fog state is a permanent part of the portable UBO ABI.
	vec4 advancedFogColorDensity; // offset 608: rgb + density
	vec4 advancedFogTypeFarEnabled; // offset 624: type + farClip + enabled + pad
	vec4 emissionRadiance;        // offset 640: typed linear surface emission
	vec4 materialBaseColor;       // offset 656: immutable cooked base-color factor
	vec4 materialFactors;         // offset 672: metallic, roughness, occlusion, sky blend
};

// gen_frag is bindless-only. 2D texture slots route through set 1 (image array
// @ binding 0, sampler array @ binding 1, populated host-side as images
// register and samplers are created). The per-draw packed index table lives in
// the set-0 UBO (packed_indices above): one uint32 per role, packed
// (tex:12 | sampler:8) — see WIRED_BINDLESS_PACK in vk.h. Role indices:
// role 0 = T0, 1 = T1, 2 = T2, 3 = fog, 4 = depth_fade, 5 = normalmap
// (unused in this template).
#extension GL_EXT_nonuniform_qualifier : require

layout(set = 1, binding = 0) uniform texture2D wired_bindless_images[];
layout(set = 1, binding = 1) uniform sampler   wired_bindless_samplers[];

// Per-role packed index is uint32 (sampler-slot field 8 bits, covers
// MAX_VK_SAMPLERS). The std140 UBO stores them as uvec4[3]; role N reads
// component N%4 of vec4 N/4. role is always a literal, so the index folds.
#define WIRED_BINDLESS_PACKED(role) packed_indices[ (role) / 4u ][ (role) % 4u ]

// Macros (not a function) — GLSL disallows sampler/image as a function return
// type when targeting SPIR-V. Each `textureN` call site inline-expands to the
// sampler2D ctor; glslang's CSE folds the duplicate packed_indices load. The
// `role` argument is always a literal (texture0=0u, texture1=1u …), so the
// preprocessor flattens the shift constants.
#define WIRED_BINDLESS_TEX(role) sampler2D( \
	wired_bindless_images  [ nonuniformEXT(   WIRED_BINDLESS_PACKED( role )         & 0xFFFu ) ], \
	wired_bindless_samplers[ nonuniformEXT( ( WIRED_BINDLESS_PACKED( role ) >> 12 ) & 0xFFu  ) ] )

// Identifiers `textureN` / `fog_texture` / `depth_texture` expand to a uint
// role index instead of a sampler2D global. All consumers go through the
// dispatch macros below.
#define texture0      0u
#define texture1      1u
#define texture2      2u
#define fog_texture   3u
#define depth_texture 4u

// Dispatch macros. GLSL disallows passing a sampler2D() ctor to a user
// function, so `sampleColorTex(s, uv, slot)` is rerouted through the inline
// wired_bl_sample_domain helper that does the texture()+sRGB decode at point
// of use.
#define sampleColorTex(role, uv, slot)  wired_bl_sample_domain( role, uv, slot )
#define wired_tex_raw(role, uv)         texture( WIRED_BINDLESS_TEX( role ), uv )
#define wired_tex_size(role, lod)       textureSize( WIRED_BINDLESS_TEX( role ), lod )

#ifdef USE_SHADOWMAP
// 7.4.10.4 R3 — sun-shadow receiver state. shadowMap (CSM depth 2D-array) is
// the same descriptor (set 2 / binding 0) that PMLIGHT's light_frag.tmpl uses.
// The sun-mask atlas rides the bindless 2D table at role 7.
layout(set = 2, binding = 0) uniform sampler2DArray shadowMap;
#define WIRED_BINDLESS_SUNMASK_ROLE 7u
layout (constant_id = 28) const int   shadow_pcf  = 5;       // 1 / 5 / 9 PCF taps
layout (constant_id = 29) const float shadow_bias = 0.005;
#endif

#ifdef USE_IBL
// Base-pass image-based-lighting ambient. The probe cubes + split-sum LUT live
// on the engine-resources descriptor set (set 2) alongside the CSM shadowMap at
// binding 0 — the set is born with seven bindings, so declaring 1..6 is
// layout-clean. An optional pbrMap (ORM) rides the bindless 2D table at role 8.
layout(set = 2, binding = 1) uniform sampler2D   brdfLut;        // split-sum env-BRDF LUT (RG)
layout(set = 2, binding = 3) uniform samplerCube radianceCube;   // prefiltered specular env (mips)
// The denoised screen-space AO visibility buffer (R8, 1 = open .. 0 = occluded),
// sampled by screen-space UV to occlude the additive indirect IBL-specular term.
// binding 4 of the engine-resources set; written with AO's own sampler. When AO
// is off the AO image is cleared to 1.0 (no effect).
layout(set = 2, binding = 4) uniform sampler2D   gtaoMap;        // screen-space AO visibility (R8)
layout(set = 2, binding = 6) uniform samplerCube previousRadianceCube;
#define WIRED_BINDLESS_PBRMAP_ROLE 8u
// World-space normal + view vector from gen_vert.
layout(location = 8) in vec3 ibl_N;
layout(location = 9) in vec3 ibl_V;
// Runtime route: 0 disables IBL, 1 consumes a pbrMap ORM texture, and 2 consumes
// only the immutable cooked scalar material factors. Both active routes consume
// the same sky-radiance receipt and current/previous environment cohort.
layout (constant_id = 14) const int ibl_enabled = 0;
#endif


#ifdef USE_DEPTH_FADE
layout (constant_id = 11) const float depth_fade_scale = 2.0;
#endif

#if defined (USE_CLX_IDENT)
// fixed identity (1.0) color for all textures
#else
#if defined (USE_FIXED_COLOR) || defined(USE_ENT_COLOR)
// use fixed color from spec.constant.8 or entColor[0..2]
#else
// The rgbGen vertex colour arrives display-domain; main() decodes it
// into a linear local `frag_color0` (see below).
layout(location = 0) in vec4 frag_color0In;
#endif

#ifdef USE_CL1
layout(location = 5) in vec4 frag_color1In;   // m8: decoded to `frag_color1` in main()
#endif
#ifdef USE_CL2
layout(location = 6) in vec4 frag_color2In;   // m8: decoded to `frag_color2` in main()
#endif
#endif

layout(location = 1) centroid in vec2 frag_tex_coord0;
#ifdef USE_TX1
layout(location = 2) centroid in vec2 frag_tex_coord1;
#endif
#ifdef USE_TX2
layout(location = 3) centroid in vec2 frag_tex_coord2;
#endif
#ifdef USE_FOG
layout(location = 4) in vec3 fog_tex_coord;
#endif
#ifdef USE_SHADOWMAP
layout(location = 7) in vec4 shadowData;   // xyz = world position, w = view-space depth
#endif

#ifdef USE_TEMPORAL_MOTION
layout(location = 10) in vec4 temporalCurrentClip;
layout(location = 11) in vec4 temporalPreviousClip;
layout(location = 12) flat in uint temporalOutcome;
layout(location = 1) out vec2 out_temporal_velocity;
// vec4 so an INVALIDATE draw can hand the validity blend its contribution in .r and its alpha in .a (see
// VK_TemporalInvalidateAuxBlends); the attachment is R8, only .r is stored.
layout(location = 2) out vec4 out_temporal_validity;

bool wiredTemporalFinite4( vec4 value ) {
	return all( equal( value, value ) )
		&& all( lessThanEqual( abs( value ), vec4( 3.402823466e38 ) ) );
}
bool wiredTemporalFinite2( vec2 value ) {
	return all( equal( value, value ) )
		&& all( lessThanEqual( abs( value ), vec2( 3.402823466e38 ) ) );
}

void wiredTemporalWriteAux( float coverageConfidence, vec4 sceneColor ) {
	out_temporal_velocity = vec2( 0.0 );
	out_temporal_validity = vec4( 0.0 );
#ifdef USE_TEMPORAL_INVALIDATE
	// The pipeline's validity blend decides what this means: an opaque INVALIDATE blends it away to zero, a blended one
	// subtracts its visible contribution (max channel of what it adds, weighted by the scene's own blend factors).
	out_temporal_validity = vec4( clamp( max( sceneColor.r, max( sceneColor.g, sceneColor.b ) ), 0.0, 1.0 ), 0.0, 0.0,
		clamp( sceneColor.a, 0.0, 1.0 ) );
#else
	if ( temporalOutcome != 1u || !wiredTemporalFinite4( temporalCurrentClip )
			|| !wiredTemporalFinite4( temporalPreviousClip )
			|| temporalCurrentClip.w <= 1.0e-6
			|| temporalPreviousClip.w <= 1.0e-6 ) return;
	vec2 currentNdc = temporalCurrentClip.xy / temporalCurrentClip.w;
	vec2 previousNdc = temporalPreviousClip.xy / temporalPreviousClip.w;
	if ( !wiredTemporalFinite2( currentNdc )
			|| !wiredTemporalFinite2( previousNdc ) ) return;
	vec2 currentUv = currentNdc * 0.5 + vec2( 0.5 );
	vec2 previousUv = previousNdc * 0.5 + vec2( 0.5 );
	vec2 velocity = currentUv - previousUv;
	if ( !wiredTemporalFinite2( velocity ) ) return;
	out_temporal_velocity = velocity;
	out_temporal_validity = vec4( clamp( coverageConfidence, 0.0, 1.0 ), 0.0, 0.0, 1.0 );
#endif
}
#endif

#ifdef USE_DF
layout(depth_less) out float gl_FragDepth;
#else
layout(location = 0) out vec4 out_color;
#endif

#ifdef USE_ATEST
layout (constant_id = 0) const int alpha_test_func = 0;
layout (constant_id = 1) const float alpha_test_value = 0.0;
#ifdef USE_DF
layout (constant_id = 2) const float depth_fragment = 0.85;
#endif

#if defined(USE_TEMPORAL_MOTION) && defined(USE_ATEST)
float wiredTemporalAtestConfidence( float alpha ) {
	if ( alpha_test_func == 1 ) {
		float span = max( max( alpha_test_value, 1.0 - alpha_test_value ), 1.0e-6 );
		return clamp( abs( alpha - alpha_test_value ) / span, 0.0, 1.0 );
	} else if ( alpha_test_func == 2 ) {
		return clamp( ( alpha_test_value - alpha )
			/ max( alpha_test_value, 1.0e-6 ), 0.0, 1.0 );
	} else if ( alpha_test_func == 3 ) {
		return clamp( ( alpha - alpha_test_value )
			/ max( 1.0 - alpha_test_value, 1.0e-6 ), 0.0, 1.0 );
	}
	return 1.0;
}
#endif
#endif

layout (constant_id = 3) const int alpha_to_coverage = 0;
// Block 5d: per-slot colour-domain bitmask. Bit N set => texture slot N is
// CD_LINEAR and is fetched raw; bit N clear => CD_SRGB, decoded via
// sRGBToLinear at sample time. Host-filled from each stage's bundle images
// (Vk_Pipeline_Def.tex_domain). Reuses spec-constant id 4 (the ex-color_mode
// slot, which color.frag still uses for its own white/green/red mode — a
// pipeline is exactly one shader type, so the id is unambiguous).
layout (constant_id = 4) const int tex_domain = 0;
//layout (constant_id = 5) const int abs_light = 0;
#if defined (USE_TX1) || defined(USE_TX2)
layout (constant_id = 6) const int tex_mode = 0; // modulate, add (identity), add(non-identity) etc
#endif
layout (constant_id = 7) const int discard_mode = 0;
// Which colour-texture slot holds the lightmap: 0 = none, else (bundle index + 1)
// — 1 = slot0, 2 = slot1, 3 = slot2. Host-filled from bundle[N].lightmap !=
// LIGHTMAP_INDEX_NONE. The world overbright (LIGHTMAP_BOOST) is applied to exactly
// this operand at sample time (wired_bl_sample_domain), so it follows the lightmap
// through EVERY combine branch and the lone single-texture pass — not just the
// modulate-default branch. Gated on lightmap-PRESENCE, not the combine mode: a
// lightmap in an add/blend/single-texture pass finally gets boosted, and a
// non-lightmap operand in a modulate collapse no longer gets an erroneous boost.
// A spec constant, so the slot resolves at pipeline build (static branch, no
// per-fragment cost); the boost MAGNITUDE stays the live UBO worldLightParams.x.
layout (constant_id = 26) const int lightmap_slot = 0;

// The legacy per-map `srgb` spec constant (id 15) and the
// worldLinearize* opt-in are retired. The engine is now
// self-consistently linear end-to-end: sampleColorTex
// below decodes every colour texel unconditionally, and LIGHTMAP_BOOST
// is applied unconditionally. Spec-constant id 15 is left a hole (ids
// are not required contiguous; renumbering would risk drift in the
// host-side map).

// Linear-domain lightmap boost (world overbright). q3map2 emits lightmap bytes at
// half-intensity expecting an engine-side doubling. The byte-space `<< 1`
// (R_ColorShiftLightingBytes) was incorrect in sRGB (byte 128 doubled to 255 is ~4×
// linear light, not 2×); the lightmap-texel call sites store the byte verbatim and the
// boost happens in linear domain, AFTER sampleColorTex's sRGB → linear decode.
//
// The boost follows the lightmap OPERAND, not the combine mode: it is applied in
// wired_bl_sample_domain to whichever colour slot the lightmap_slot spec constant flags
// as the lightmap (see lightmap_slot above). So a lightmap that lands in an add/blend/
// single-texture pass — not just the modulate-default MUL2/MUL3 collapse — still gets
// boosted, and a non-lightmap operand in a modulate collapse does not. The combine
// branches below therefore no longer multiply by LIGHTMAP_BOOST themselves.
//
// The factor is r_lightmapBoost, fed live via the set-0 UBO (worldLightParams.x), NOT
// a baked constant — so it tunes with no pipeline rebuild. Default 4.6 ≈ 2^2.2 matches
// vanilla Quake 3's gamma-space ×2 overbright: a linear ×N reads as N^(1/2.2) once the
// result is sRGB-encoded for display, so a linear 2.0 would only reach ~1.37× and leave
// the world darker than vanilla. See r_lightmapBoost (tr_init.c).
#define LIGHTMAP_BOOST (worldLightParams.x)

// Legacy Q3 lightmaps are an LDR irradiance operand. Vanilla's byte-space
// overbright shift normalized RGB by the peak channel when it overflowed,
// preserving hue while keeping the result inside the LDR range. Keep that
// bounded behavior after moving the boost into linear shader space; authored
// emission remains a separate HDR term and is intentionally not bounded here.
vec3 wired_boost_legacy_lightmap( vec3 rgb ) {
	vec3 boosted = rgb * LIGHTMAP_BOOST;
	float peak = max( boosted.r, max( boosted.g, boosted.b ) );
	if ( peak > 1.0 )
		boosted /= peak;
	return boosted;
}

#ifdef USE_FIXED_COLOR
layout (constant_id = 8) const float identity_color = 1.0;
layout (constant_id = 9) const float identity_alpha = 1.0;
#endif

#ifdef USE_FOG
layout (constant_id = 10) const int acff = 0; // NONE, RGB, RGBA, ALPHA
#endif

#ifdef USE_ATEST
#if 0
float CorrectAlpha(float threshold, float alpha, vec2 tc)
{
	ivec2 ts = wired_tex_size(texture0, 0);
	float dx = max(abs(dFdx(tc.x * float(ts.x))), 0.001);
	float dy = max(abs(dFdy(tc.y * float(ts.y))), 0.001);
	float dxy = max(dx, dy); // apply the smallest boost
	float scale = max(1.0 / dxy, 1.0);
	float ac = threshold + (alpha - threshold) * scale;
	return ac;
}
#endif
#endif

// Precise piecewise sRGB <-> linear conversion — shared single source of truth
// with light_frag (the inline duplicate retired now that compile.mjs supports
// #include).
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// sRGB EOTF / OETF (exact piecewise, not the pow(x,2.2) approximation) — matches
// RBDOOM-3-BFG / Daemon convention and the renderer's CPU-side mipmap LUTs, so
// the colour-space pipeline stays precise end-to-end. The defensive max(c,0.0)
// guards against negatives that could reach these from a float-FBO read (a UNORM
// sample is already non-negative). Shared by gen_frag + light_frag via #include.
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

// Runtime-gated FT_LINEAR / FT_EXP / FT_EXP2 model. The same source is
// included by the additive-light and Forward+ paths for backend parity.
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Portable advanced-distance-fog model shared by the base, additive-light,
// and Forward+ fragment paths. gl_FragCoord.w is reciprocal clip W after
// interpolation; Wired's perspective projection makes its reciprocal the
// positive fragment view depth without another varying or backend-specific
// reconstruction.
bool wired_advanced_fog_enabled() {
	int fogType = int( advancedFogTypeFarEnabled.x + 0.5 );
	return advancedFogTypeFarEnabled.z > 0.5 && fogType >= 1 && fogType <= 3;
}

float wired_advanced_fog_amount() {
	if ( !wired_advanced_fog_enabled() )
		return 0.0;

	float viewDepth = 1.0 / max( gl_FragCoord.w, 0.000001 );
	int fogType = int( advancedFogTypeFarEnabled.x + 0.5 );

	// FT_LINEAR: Spearmint's fixed-function path uses start=0, end=farClip.
	if ( fogType == 1 ) {
		if ( advancedFogTypeFarEnabled.y <= 0.0 )
			return 0.0;
		return clamp( viewDepth / advancedFogTypeFarEnabled.y, 0.0, 1.0 );
	}

	float opticalDepth = max( advancedFogColorDensity.w, 0.0 ) * viewDepth;
	if ( fogType == 2 ) // FT_EXP
		return clamp( 1.0 - exp( -opticalDepth ), 0.0, 1.0 );

	// FT_EXP2
	return clamp( 1.0 - exp( -( opticalDepth * opticalDepth ) ), 0.0, 1.0 );
}

// Exact-once term arithmetic and directional-static normal response. Resource
// authority is selected by the backend-neutral RAL lighting composition receipt.
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Wired Engine contributors

// Backend-portable lighting decomposition. This file owns arithmetic only:
// descriptor/resource selection remains in the RAL backend and the CPU-side
// composition receipt decides which authority and terms are legal.

#define WIRED_LIGHTING_TERM_DYNAMIC_DIRECT  (1 << 0)
#define WIRED_LIGHTING_TERM_STATIC_INDIRECT (1 << 1)
#define WIRED_LIGHTING_TERM_LOCAL_SH        (1 << 2)
#define WIRED_LIGHTING_TERM_SPECULAR_IBL    (1 << 3)

#define WIRED_LIGHTING_DEBUG_FINAL           0
#define WIRED_LIGHTING_DEBUG_DYNAMIC_DIRECT  1
#define WIRED_LIGHTING_DEBUG_STATIC_INDIRECT 2
#define WIRED_LIGHTING_DEBUG_LOCAL_SH        3
#define WIRED_LIGHTING_DEBUG_SPECULAR_IBL    4

vec3 wired_lighting_decode_oct( vec2 encoded ) {
	vec2 f = encoded * 2.0 - 1.0;
	vec3 n = vec3( f, 1.0 - abs( f.x ) - abs( f.y ) );
	if ( n.z < 0.0 ) {
		vec2 folded = ( 1.0 - abs( n.yx ) ) * sign( n.xy );
		n.xy = folded;
	}
	return normalize( n );
}

// The directional product is diffuse indirect irradiance only. Material-normal
// response happens here; final direct light and specular never enter this value.
vec3 wired_lighting_directional_static_indirect( vec3 radiance,
		vec2 encodedDirection, vec3 materialNormal ) {
	vec3 dominantDirection = wired_lighting_decode_oct( encodedDirection );
	return max( radiance, vec3( 0.0 ) )
		* max( dot( normalize( materialNormal ), dominantDirection ), 0.0 );
}

vec3 wired_lighting_compose( vec3 dynamicDirect, vec3 staticIndirect,
		vec3 localSh, vec3 specularIbl, int activeTermMask, int debugView ) {
	if ( debugView == WIRED_LIGHTING_DEBUG_DYNAMIC_DIRECT ) return dynamicDirect;
	if ( debugView == WIRED_LIGHTING_DEBUG_STATIC_INDIRECT ) return staticIndirect;
	if ( debugView == WIRED_LIGHTING_DEBUG_LOCAL_SH ) return localSh;
	if ( debugView == WIRED_LIGHTING_DEBUG_SPECULAR_IBL ) return specularIbl;
	vec3 result = vec3( 0.0 );
	if ( ( activeTermMask & WIRED_LIGHTING_TERM_DYNAMIC_DIRECT ) != 0 )
		result += dynamicDirect;
	if ( ( activeTermMask & WIRED_LIGHTING_TERM_STATIC_INDIRECT ) != 0 )
		result += staticIndirect;
	if ( ( activeTermMask & WIRED_LIGHTING_TERM_LOCAL_SH ) != 0 )
		result += localSh;
	if ( ( activeTermMask & WIRED_LIGHTING_TERM_SPECULAR_IBL ) != 0 )
		result += specularIbl;
	return result;
}

#ifdef USE_IBL
// Split-sum image-based-lighting ambient assembly (binding-agnostic — the
// samplers declared above are passed in). Single source of truth shared with
// the (future) PMLIGHT IBL; the base pass is the always-on home of the light-
// independent ambient term.
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Image-based-lighting (split-sum, Karis 2013) AMBIENT helpers — the light-
// INDEPENDENT environment term that belongs in the base pass (always-on), not in
// any per-dynamic-light pass. Binding-agnostic: the split-sum assembly takes the
// IBL samplers as parameters, so this file declares no descriptors (the consumer
// — the base pass — owns the set-2 bindings). Self-contained (uses only GLSL
// builtins + the roughness-Fresnel below); it does NOT include pbr.glsl, since
// compile.mjs #include is single-level — a consumer that wants the direct-light
// BRDF includes pbr.glsl itself, alongside this.
//
// WGSL/WebGPU-translatable (W-48): the cube/LUT samples use textureLod (explicit
// LOD), never implicit-LOD texture(); no dFdx/dFdy in conditional control flow.

// Roughness-aware Schlick for the IBL ambient specular: the max(1-roughness)
// term keeps a rough surface's grazing edges from over-brightening (a plain
// FresnelSchlick drives F->1 at the edge, which on a pre-integrated environment
// reads as a hard rim). Ambient-only; the direct BRDF uses FresnelSchlick.
vec3 fresnelSchlickRoughness( float cosTheta, vec3 F0, float roughness ) {
	float t = 1.0 - cosTheta;
	float t2 = t * t;
	vec3  Fmax = max( vec3( 1.0 - roughness ), F0 );
	return F0 + ( Fmax - F0 ) * ( t2 * t2 * t ); // pow5
}

// Assemble the split-sum IBL ambient for one fragment. Binding-agnostic — the
// caller passes the three IBL samplers + the surface terms:
//   N            surface normal (world/object space, normalized)
//   V            view vector (fragment -> eye, normalized)
//   albedo       base colour (linear)
//   roughness    [0.04,1]   metalness [0,1]   ao [0,1]
//   irradiance   diffuse irradiance cube (cosine-convolved env)
//   radiance     prefiltered specular cube (mip = roughness)
//   brdfLut      2D split-sum env-BRDF LUT (R = F0 scale, G = bias)
//   maxRadianceLod  highest radiance mip index (radiance mip count - 1)
// Returns the linear-HDR ambient radiance to add to out_color.
vec3 iblAmbient( vec3 N, vec3 V, vec3 albedo, float roughness, float metalness, float ao,
                 samplerCube irradiance, samplerCube radiance, sampler2D brdfLut,
                 float maxRadianceLod )
{
	vec3 F0    = mix( vec3( 0.04 ), albedo, metalness );
	float NdotV = max( dot( N, V ), 0.0 );

	vec3 F_amb = fresnelSchlickRoughness( NdotV, F0, roughness );
	vec3 kD    = ( vec3( 1.0 ) - F_amb ) * ( 1.0 - metalness );

	// Diffuse irradiance along the normal.
	vec3 diffuseIBL = textureLod( irradiance, N, 0.0 ).rgb * albedo;

	// Prefiltered specular along the reflection vector; roughness picks the mip.
	vec3 R = reflect( -V, N );
	vec3 prefiltered = textureLod( radiance, R, roughness * maxRadianceLod ).rgb;
	vec2 envBRDF = textureLod( brdfLut, vec2( NdotV, roughness ), 0.0 ).rg;
	vec3 specularIBL = prefiltered * ( F_amb * envBRDF.x + envBRDF.y );

	return ( kD * diffuseIBL + specularIBL ) * ao;
}
#endif

// Block 5d: domain-aware colour-texture fetch. Each texture slot carries a
// colour-domain bit in the `tex_domain` spec constant (host-filled from
// image_t.colorDomain — auto-classified by filename suffix, overridable via
// the linearMap / srgbMap / gammaMap shader keywords). CD_SRGB texels (the
// default — normal diffuse/albedo/colour content) are sRGB display data and
// get decoded sRGB->linear here, before the call-site vertex/entity-colour
// multiply (which is itself linear). CD_LINEAR texels (normal/spec/roughness/
// metallic/AO/height masks, framebuffer reads) are linear data and are
// fetched raw — this replaces the Block-5c sampleColorTexRaw special case
// (tex_mode 7 spec masks) with a universal mechanism. Alpha is never an sRGB
// quantity; it always passes through unchanged.
// legacy-mainpath-retire STEP 3 — bindless-only sampleColorTex dispatch.
// The sampler2D is constructed inline via WIRED_BINDLESS_TEX at the texture()
// call (the only place a constructed sampler2D may appear per SPIR-V rules).
vec4 wired_bl_sample_domain( uint role, vec2 uv, int slot ) {
	vec4 c = texture( WIRED_BINDLESS_TEX( role ), uv );
	if ( ( tex_domain & ( 1 << slot ) ) == 0 )
		c.rgb = sRGBToLinear( c.rgb );	// CD_SRGB — decoded (CD_LINEAR is fetched raw)
	// World overbright follows the lightmap operand: when this slot IS the lightmap
	// (lightmap_slot is the bundle index + 1), apply the bounded legacy LDR boost.
	// Both lightmap_slot and slot are compile-time constants here, so this resolves to
	// a static lightmap-only path (or nothing) per pipeline. Applied once at sample time, so the
	// boost reaches the lightmap in every combine branch + the single-texture pass.
	if ( lightmap_slot == slot + 1 )
		c.rgb = wired_boost_legacy_lightmap( c.rgb );
	return c;
}

#ifdef USE_SHADOWMAP
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Depth grows away from the light. Only a world hit *between* the model
// and the biased receiver blocks the projection. A roof before the model
// must not erase indoor contact shadows. The nearest world hit can hide
// further floors, so fade distant projections over 80..112 world units.
float wired_csm_factor(float worldDepth, float modelDepth, float receiver, float bias) {
    float z = receiver - bias;
    float world = worldDepth < z ? 0.88 : 1.0;
    if (modelDepth >= z || (worldDepth > modelDepth && worldDepth < z))
        return world;
    float gap = (receiver - modelDepth) * 8192.0;
    return world * (0.48 + 0.52 * smoothstep(80.0, 112.0, gap));
}

// A thin shell attenuates 35% as much as an opaque caster. Retain the
// stronger shadow at overlaps and never attenuate the world term twice.
float wired_csm_shell(float opaque, float shell, float worldDepth, float receiver, float bias) {
    float world = worldDepth < receiver - bias ? 0.88 : 1.0;
    float filtered = world + (shell - world) * 0.35;
    return opaque < filtered ? opaque : filtered;
}

// Compare before interpolating. Keep the world test at the receiver's
// own texel so neighbouring surfaces do not darken sloped geometry.
// Callers stay inside the cascade's 1% guard band (>=1.28 texels).
float wired_csm_pcf(float worldDepth, float d00, float d10, float d01, float d11,
                    float x, float y, float receiver, float bias) {
    // Both model layers are sparse. When no tap can occlude the receiver,
    // all four comparisons reduce to the same world-only factor.
    float z = receiver - bias;
    if (d00 >= z && d10 >= z && d01 >= z && d11 >= z)
        return worldDepth < z ? 0.88 : 1.0;
    float a = wired_csm_factor(worldDepth, d00, receiver, bias);
    float b = wired_csm_factor(worldDepth, d10, receiver, bias);
    float c = wired_csm_factor(worldDepth, d01, receiver, bias);
    float d = wired_csm_factor(worldDepth, d11, receiver, bias);
    // Limit the transition to half a texel so a one-texel feature has
    // a fully shaded centre even between neighbouring sample centres.
    x = smoothstep(0.25, 0.75, x);
    y = smoothstep(0.25, 0.75, y);
    float row0 = a + (b - a) * x;
    float row1 = c + (d - c) * x;
    float mean = row0 + (row1 - row0) * y;
    // Recover thin silhouettes using weighted variance. Uniform samples
    // (including distance fade) stay unchanged. The factor range is at
    // most 0.52, so a gain below 1/0.52 cannot overshoot the darkest tap.
    float sq0 = a*a + (b*b - a*a) * x;
    float sq1 = c*c + (d*d - c*c) * x;
    float variance = sq0 + (sq1 - sq0) * y - mean*mean;
    return mean - 1.75 * variance;
}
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

// Apply the same world and model layers indoors and outdoors.
vec3 wired_apply_sun_shadow( vec3 rgb, vec2 lm_uv ) {
	int ignoredCascade;
	return rgb * sampleShadow(shadowData.xyz, shadowData.w, ignoredCascade);
}

// Operand-keyed sun-shadow apply. Like LIGHTMAP_BOOST (wired_bl_sample_domain),
// the sun shadow follows the lightmap OPERAND, not the combine mode: it lands wherever the lightmap is
// sampled — the bundle[1] MUL2/MUL3 collapse AND the lone single-texture lightmap
// pass of a separate-lightmap-pass surface (the inset/circuit floor whose lightmap
// is bundle[0] of its own stage). lightmap_slot (spec constant, bundle index + 1)
// selects the UV; 0 = no lightmap operand → no-op. Both operands are compile-time
// constants, so a non-lightmap pipeline pays nothing. This unifies the three
// bundle[1]-gated behaviours (r_lightmap whiten #213, LIGHTMAP_BOOST #215, sun
// shadow) onto one operand-keyed path.
vec3 wired_apply_sun_shadow_operand( vec3 rgb ) {
	if ( lightmap_slot == 1 )
		return wired_apply_sun_shadow( rgb, frag_tex_coord0 );
#if defined(USE_TX1)
	if ( lightmap_slot == 2 )
		return wired_apply_sun_shadow( rgb, frag_tex_coord1 );
#endif
#if defined(USE_TX2)
	if ( lightmap_slot == 3 )
		return wired_apply_sun_shadow( rgb, frag_tex_coord2 );
#endif
	return rgb;
}

#endif

#ifdef USE_FOG
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Returns transmission and single-scattered radiance relative to the authored tint.
// Eye and ray are world space. Each bound carries one packed irradiance probe.
vec3 wired_fog_stops(vec3 eye, vec3 ray, vec4 lower, vec4 upper, float extinction,
                     vec4 lamp, vec4 maskA, vec4 maskB) {
    vec3 lo = lower.xyz;
    vec3 hi = upper.xyz;
    vec3 inv = mix(vec3(-1.0), vec3(1.0), step(vec3(0.0), ray)) / max(abs(ray), vec3(0.00001));
    vec3 a = (lo - eye) * inv;
    vec3 b = (hi - eye) * inv;
    vec3 nearT = min(a, b);
    vec3 farT = max(a, b);
    float enter = max(0.0, max(nearT.x, max(nearT.y, nearT.z)));
    float leave = min(1.0, min(farT.x, min(farT.y, farT.z)));
    if (leave <= enter) return vec3(1.0, 0.0, 0.0);

    // Six bits each for xyz and energy, exactly representable in a float.
    vec4 scale = vec4(1.0, 64.0, 4096.0, 262144.0);
    vec4 p = floor(vec4(lower.w) / scale);
    vec4 q = floor(vec4(upper.w) / scale);
    p = (p - floor(p / 64.0) * 64.0) / 63.0;
    q = (q - floor(q / 64.0) * 64.0) / 63.0;
    vec3 extent = hi - lo + vec3(0.0, 0.0, 128.0);
    vec3 lightA = lo + p.xyz * extent;
    vec3 lightB = lo + q.xyz * extent;
    float edge = max(0.001, min(28.0, (hi.z - lo.z) * 0.4));
    float distanceToSurface = max(length(ray), 0.0001);
    vec3 direction = ray / distanceToSurface;
    float strideT = (leave - enter) * 0.25;
    float stepStops = distanceToSurface * strideT * extinction;
    float transmission = 1.0;
    float scatter = 0.0;
    float shaft = 0.0;
    vec3 gridLo = max(lo, lamp.xyz - vec3(lamp.w));
    vec3 gridHi = min(hi, lamp.xyz + vec3(lamp.w));
    vec3 gridScale = vec3(8.0, 8.0, 3.0) / max(gridHi - gridLo, vec3(0.001));
    for (int i = 0; i < 4; ++i) {
        vec3 pos = eye + ray * (enter + (float(i) + 0.5) * strideT);
        float height = max(hi.z - pos.z, 0.0);
        // Broad, world-anchored strata. Vary the falloff within the brush,
        // never its collision boundary. No temporal noise or history buffer.
        float fold = sin(dot(pos, vec3(0.023, 0.013, 0.017)));
        float strata = fold * sin(dot(pos, vec3(-0.009, 0.031, 0.012)) + fold);
        float layer = max(0.0, height * (1.0 + 0.32 * strata));
        float density = smoothstep(0.0, edge, layer) *
            (0.78 + 0.42 * min(height / 64.0, 1.0)) * (1.0 + 0.22 * strata);
        float nextT = transmission * exp2(-stepStops * density);
        vec3 da = lightA - pos;
        vec3 db = lightB - pos;
        // Soft finite emitters, forward-biased first-order phase function.
        float fallA = 16384.0 / (16384.0 + dot(da, da));
        float fallB = 16384.0 / (16384.0 + dot(db, db));
        float direct = p.w * fallA * (1.0 + 0.65 * dot(direction, da) * sqrt(fallA) / 128.0)
                     + q.w * fallB * (1.0 + 0.65 * dot(direction, db) * sqrt(fallB) / 128.0);
        float source = 1.0 - 0.12 * max(p.w, q.w) + 1.1 * direct;
        scatter += (transmission - nextT) * source;
        vec3 toLamp = lamp.xyz - pos;
        float d2 = dot(toLamp, toLamp);
        if (lamp.w > 0.0 && d2 < lamp.w * lamp.w) {
            // Trilinear reconstruction of the three BSP visibility slices.
            vec3 uv = clamp((pos - gridLo) * gridScale - vec3(0.5), vec3(0.0), vec3(7.0, 7.0, 2.0));
            vec3 cell = min(floor(uv), vec3(6.0, 6.0, 1.0));
            vec3 w = uv - cell;
            int x = int(cell.x);
            float a0 = x < 4 ? maskA[x & 3] : maskB[x & 3];
            float a1 = x < 3 ? maskA[(x+1) & 3] : maskB[(x+1) & 3];
            vec4 packedBits = vec4(a0, a1, a0, a1) * exp2(-cell.y - 8.0 * cell.z)
                            * vec4(1.0, 1.0, 0.00390625, 0.00390625);
            vec4 bits = floor(packedBits);
            vec4 shifted = floor(bits * 0.5);
            vec4 vis = mix(bits - shifted * 2.0, shifted - floor(shifted * 0.5) * 2.0, w.y);
            vec2 slices = mix(vis.xz, vis.yw, w.x);
            float visibility = mix(slices.x, slices.y, w.z);
            float radial = 1.0 - d2 / (lamp.w * lamp.w);
            float mu = dot(direction, toLamp) / sqrt(d2 + 64.0);
            // Henyey-Greenstein phase, g = 0.45, normalized to isotropic.
            float denom = 1.2025 - 0.9 * mu;
            float phase = 0.7975 / (denom * sqrt(denom));
            shaft += (transmission - nextT) * visibility * radial * radial * phase;
        }
        transmission = nextT;
    }
    return vec3(transmission, scatter, shaft);
}
#endif

void main() {
#ifdef USE_FOG
	vec4 fog;
	if (fogEyeT.w > 0.0) {
		vec3 transfer = wired_fog_stops(fogEyeT.xyz, fog_tex_coord - fogEyeT.xyz,
			fogDistanceVector, fogDepthVector, fogEyeT.w, fogLamp, fogMaskA, fogMaskB);
		float opacity = 1.0 - transfer.x;
		fog = vec4((fogColor.rgb * transfer.y + fogRgb.rgb * transfer.z) / max(opacity, 0.000001), opacity * fogColor.a);
	} else {
		fog = wired_tex_raw(fog_texture, fog_tex_coord.xy) * fogColor;
	}
#endif

	// Decode the rgbGen vertex colours (loc 0/5/6) to linear domain.
	// They are display-domain byte streams; every blend below
	// (modulate / add / mix / premultiplied-alpha) expects linear
	// operands — the texels are already linear via sampleColorTex,
	// so the vertex multiplier must match. Alpha is per-stage state
	// (alphaGen), never sRGB-encoded — left raw. (USE_FIXED_COLOR's
	// identity_color/identity_alpha and USE_ENT_COLOR's ent_color* are
	// handled elsewhere: the former is the per-pipeline fixed RGBA from
	// def->color (constant_id 8/9 — vk_create_pipeline writes
	// def->color.rgb/255 and def->color.alpha/255 into them), used in
	// the USE_FIXED_COLOR path; it is NOT 1.0 and must NOT be replaced
	// with a literal. The latter is decoded host-side at the UBO fill
	// site.)
#if !defined (USE_CLX_IDENT)
#if !( defined (USE_FIXED_COLOR) || defined (USE_ENT_COLOR) )
	vec4 frag_color0 = vec4( sRGBToLinear( frag_color0In.rgb ), frag_color0In.a );
#endif
#ifdef USE_CL1
	vec4 frag_color1 = vec4( sRGBToLinear( frag_color1In.rgb ), frag_color1In.a );
#endif
#ifdef USE_CL2
	vec4 frag_color2 = vec4( sRGBToLinear( frag_color2In.rgb ), frag_color2In.a );
#endif
#endif

	// tex_mode blend contracts (spec constant id 6).
	// All branches were authored with domain-agnostic math; once the
	// texel (sampleColorTex) and vertex/entity colour operands are
	// linear they become colorimetrically correct:
	//   0  modulate  — diffuse × lightmap[× detail], plus LIGHTMAP_BOOST
	//                  (2.0x) on the lightmap term (color1) — applied
	//                  unconditionally. The ONLY branch
	//                  that consumes a lightmap — add/mix/blend branches
	//                  collapse non-lightmap stages.
	//   1/2 add       — Σ colorN.rgb : linear radiance sum (physical).
	//   3  mod-by-a   — Σ (colorN × colorN.a) : premultiplied-alpha sum.
	//   4  mod-by-1-a — Σ (colorN × (1-colorN.a)).
	//   5  mix-by-a   — nested mix() : linear-domain alpha blend.
	//   6  mix-by-1-a — nested mix(), reversed.
	//   7  exact emulation of the fixed-function blend chain
	//      GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_SRC_ALPHA: for each stage N,
	//      fb' = (texN·colN)·fb + fb·(texN·colN).a = fb·((texN·colN)+(texN·colN).a),
	//      so the collapsed product is  color0 · Π_N (colorN + colorN.a)
	//      (the GLSL vec4+scalar broadcast also reproduces the blend's alpha,
	//      fb'.a = 2·src.a·fb.a). Domain-agnostic — correct in linear now that
	//      the operands are linear, just as it was correct in gamma when they
	//      were gamma; nothing here was "tuned" against any pipeline. Used by
	//      Team Arena "shiny/specular" stages (blendFunc GL_DST_COLOR GL_SRC_ALPHA
	//      + alphaGen lightingSpecular over a base/$lightmap stage) and a few
	//      liquid/effect surfaces — NOT detail maps, NOT a lightmap. Sampling
	//      follows explicit texture-domain metadata: ordinary Q3 colour stages
	//      decode sRGB; linearMap/data roles fetch raw via tex_domain. Names
	//      such as _shiny or _shiney do not override authored colour semantics.
	// No structural math change in m8 — only the operand decodes above.

// Sample each operand once, retaining its unlit colour independently of
	// rgbGen and the legacy stage/lightmap combine below.
	vec4 sampledColor0 = sampleColorTex(texture0, frag_tex_coord0, 0);
#ifdef USE_TX1
	vec4 sampledColor1 = sampleColorTex(texture1, frag_tex_coord1, 1);
#endif
#ifdef USE_TX2
	vec4 sampledColor2 = sampleColorTex(texture2, frag_tex_coord2, 2);
#endif
#ifdef USE_IBL
	// Collapsed MUL receivers may retain the lightmap in slot zero when
	// rgbGen differs. Select the first non-lightmap operand, not lit radiance.
	vec3 materialAlbedo = lightmap_slot == 1 ? sampledColor1.rgb : sampledColor0.rgb;
#endif

#if defined (USE_CLX_IDENT)
	vec4 color0 = sampledColor0;
#elif defined (USE_FIXED_COLOR)
vec4 frag_color;
frag_color.x = identity_color;
frag_color.y = identity_color;
frag_color.z = identity_color;
frag_color.w = identity_alpha;
	vec4 color0 = sampledColor0 * frag_color;
#elif defined (USE_ENT_COLOR)
	vec4 color0 = sampledColor0 * ent_color0;
#else
	vec4 color0 = sampledColor0 * frag_color0;
#endif
	vec4 base;

	// triple-texture with non-identity colors in color1 and color2
#if defined (USE_TX2)
#ifdef USE_CL2
	// special blend modes for non-identity colors
	if ( tex_mode == 1 || tex_mode == 2 )
	{
		// add
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif

		base = vec4( color0.rgb + color1.rgb + color2.rgb, color0.a * color1.a * color2.a );
	}
	else if ( tex_mode == 3 )
	{
		// modulate by alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif
		color0 *= color0.a;
		color1 *= color1.a;
		color2 *= color2.a;
		base = vec4( color0.rgb + color1.rgb + color2.rgb, color0.a * color1.a * color2.a );
	}
	else if ( tex_mode == 4 )
	{
		// modulate by 1.0-alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif
		color0 *= 1.0-color0.a;
		color1 *= 1.0-color1.a;
		color2 *= 1.0-color2.a;
		base = vec4( color0.rgb + color1.rgb + color2.rgb, color0.a * color1.a * color2.a );
	}
	else if ( tex_mode == 5 )
	{
		// mix by src alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif
		//base = mix( color0, color1, color1.a );
		//base = mix( base, color2, color2.a );
		base = mix( mix( color0, color1, color1.a ), color2, color2.a );
	}
	else if ( tex_mode == 6 )
	{
		// mix by 1-src alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif
		//base = mix( color1, color0, color1.a );
		//base = mix( color2, base, color2.a );
		base = mix( color2, mix( color1, color0, color1.a ), color2.a );
	}
	else if ( tex_mode == 7 ) // tex_mode 7: 3-stage GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_SRC_ALPHA chain
	{
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		// tex_mode 7: spec-mask modulator texels fetched raw (no sRGB
		// decode) — artist-authored in gamma space, co-tuned with the
		// linear lightingSpecular alpha carried in frag_color1/2.
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif
		base = (color2 + color2.a) * (color1 + color1.a) * color0;
	}
	else
	{
		// default case, modulate
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color1;
		vec4 color2 = sampledColor2 * frag_color2;
#endif
		// Lightmap boost on color1 only (MUL3 collapse — color1 =
		// lightmap, color2 = third stage). The lightmap texel is stored
		// byte-verbatim now (R_ColorShiftLightingBytes no longer << 1's
		// it); the 2.0x happens here, in linear domain.
		base.rgb = color0.rgb * color1.rgb * color2.rgb;
		base.a   = color0.a * color1.a * color2.a;
	}
#else // !USE_CL2
	// triple-texture with identity colors (1.0) in color1 and color2
	if ( tex_mode == 1 )
	{
		// add (identity color0 == 1.0)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
		base = vec4(color0.rgb + color1.rgb + color2.rgb, color0.a * color1.a * color2.a);
	}
	else if ( tex_mode == 2 )
	{
		// add (color0 != 1.0)
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
		vec4 color2 = sampledColor2 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
		vec4 color2 = sampledColor2 * ent_color2;
#else
		vec4 color1 = sampledColor1 * frag_color0;
		vec4 color2 = sampledColor2 * frag_color0;
#endif
		base = vec4(color0.rgb + color1.rgb + color2.rgb, color0.a * color1.a * color2.a);
	}
	else
	{
		// default case, modulate
		vec4 color1 = sampledColor1;
		vec4 color2 = sampledColor2;
		// Lightmap boost on color1 only (MUL3 collapse — color1 =
		// lightmap, color2 = third stage). The lightmap texel is stored
		// byte-verbatim now (R_ColorShiftLightingBytes no longer << 1's
		// it); the 2.0x happens here, in linear domain.
		base.rgb = color0.rgb * color1.rgb * color2.rgb;
		base.a   = color0.a * color1.a * color2.a;
	}
#endif // !USE_TX2
#elif defined(USE_TX1)
	// double-texture with non-identity colors in color1
#ifdef USE_CL1
	// special blend modes for non-identity colors
	if ( tex_mode == 1 || tex_mode == 2 )
	{
		// add
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		base = vec4( color0.rgb + color1.rgb, color0.a * color1.a );
	}
	else if ( tex_mode == 3 ) // 2x GLS_DSTBLEND_ONE | GLS_SRCBLEND_SRC_ALPHA
	{
		// modulate by alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		color0 *= color0.a;
		color1 *= color1.a;
		base = vec4( color0.rgb + color1.rgb, color0.a * color1.a );
	}
	else if ( tex_mode == 4 ) // 2x GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA
	{
		// modulate by 1.0-alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		color0 *= 1.0-color0.a;
		color1 *= 1.0-color1.a;
		base = vec4( color0.rgb + color1.rgb, color0.a * color1.a );
	}
	else if ( tex_mode == 5 ) // 0 + GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA | GLS_SRCBLEND_SRC_ALPHA
	{
		// mix by src alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		base = mix( color0, color1, color1.a );
	}
	else if ( tex_mode == 6 ) // 0 + GLS_DSTBLEND_SRC_ALPHA | GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA
	{
		// mix by 1-src alpha
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		base = mix( color1, color0, color1.a );
	}
	else if ( tex_mode == 7 ) // tex_mode 7: 2-stage GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_SRC_ALPHA chain
	{
		// tex_mode 7: fb = color0·(color1 + color1.a)
		//   — DST_COLOR|SRC_ALPHA blend of stage 1 over stage 0
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		// tex_mode 7: spec-mask modulator texel fetched raw (no sRGB
		// decode) — artist-authored in gamma space, co-tuned with the
		// linear lightingSpecular alpha carried in frag_color1.
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		base = (color1 + color1.a) * color0;
	}
	else
	{
		// default case, modulate
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color1;
#endif
		// Lightmap boost on color1 in linear domain. The lightmap texel
		// is stored byte-verbatim now (R_ColorShiftLightingBytes no
		// longer << 1's it); the 2.0x happens here, after
		// sampleColorTex's sRGB -> linear decode.
		base.rgb = color0.rgb * color1.rgb;
		base.a   = color0.a * color1.a;
	}
#else
	// double-texture with identity colors (1.0) in color1
	if ( tex_mode == 1 )
	{
		// add (identity)
		vec4 color1 = sampledColor1;
		base = vec4(color0.rgb + color1.rgb, color0.a * color1.a);
	}
	else if ( tex_mode == 2 )
	{
		// add
#if defined (USE_CLX_IDENT)
		vec4 color1 = sampledColor1;
#elif defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1 * frag_color0;
#endif
		base = vec4(color0.rgb + color1.rgb, color0.a * color1.a);
	}
	else // default case
	{
		// modulate
#if defined (USE_FIXED_COLOR)
		vec4 color1 = sampledColor1 * frag_color;
#elif defined (USE_ENT_COLOR)
		vec4 color1 = sampledColor1 * ent_color1;
#else
		vec4 color1 = sampledColor1;
#endif
		// Lightmap boost on color1 in linear domain. The lightmap texel
		// is stored byte-verbatim now (R_ColorShiftLightingBytes no
		// longer << 1's it); the 2.0x happens here, after
		// sampleColorTex's sRGB -> linear decode.
		base.rgb = color0.rgb * color1.rgb;
		base.a   = color0.a * color1.a;
	}
#endif // !USE_CL1
#endif // !USE_TX1

#if !defined(USE_TX1)
	base = color0;
#endif

#ifdef USE_ATEST
#if 0
	if (alpha_to_coverage != 0) {
		if (alpha_test_func == 1) {
			base.a =  base.a > 0.0 ? 1.0 : 0.0;
		} else if (alpha_test_func == 2) {
			base.a = CorrectAlpha(alpha_test_value, 1.0 - base.a, frag_tex_coord0);
		} else if (alpha_test_func == 3) {
			base.a = CorrectAlpha(alpha_test_value, base.a, frag_tex_coord0);
		}
	} else
#endif
	// specialization: alpha-test function
	if (alpha_test_func == 1) {
		if (color0.a == alpha_test_value) discard;
	} else if (alpha_test_func == 2) {
		if (color0.a >= alpha_test_value) discard;
	} else if (alpha_test_func == 3) {
		if (color0.a < alpha_test_value) discard;
	}
#endif

#if !defined(USE_TX1) && !defined(USE_TX2)
	base = color0;
#endif

#ifdef USE_SHADOWMAP
	// Operand-keyed sun-shadow apply (single site — all combine branches converge
	// here). Modulates the assembled lit colour by the CSM sun shadow, addressed by
	// the LIGHTMAP operand UV (lightmap_slot) — so it lands on the bundle[1] MUL2/MUL3
	// collapse AND the lone single-texture lightmap pass of a separate-lightmap-pass
	// surface. lightmap_slot == 0 (no lightmap operand) -> no-op. Applied before IBL
	// so the shadow sees the lit-lightmap base, identical ordering to the prior
	// in-branch calls. Shares #215's lightmap_slot: whiten+boost+sun-shadow now one
	// operand-keyed path.
	base.rgb = wired_apply_sun_shadow_operand( base.rgb );
#endif

	// Global surface-climate response is intentionally arithmetic-only: no extra
	// texture, descriptor, branch or per-pixel tile scan on the base path. OFF is
	// exact identity because all three channels are zero. Wetness darkens porous
	// diffuse response; frost cools/desaturates it. Snow is slope-gated below only
	// where a world-space material normal already exists, avoiding wall coverage.
	if ( lightmap_slot != 0 ) {
		float wetness = clamp( worldLightParams.y, 0.0, 1.0 );
		float frost = clamp( worldLightParams.z, 0.0, 1.0 );
		float luminance = dot( base.rgb, vec3( 0.2126, 0.7152, 0.0722 ) );
		base.rgb *= mix( 1.0, 0.82, wetness );
		base.rgb = mix( base.rgb, vec3( luminance * 0.88,
			luminance * 0.94, luminance ), frost * 0.55 );
#ifdef USE_IBL
		float upward = smoothstep( 0.35, 0.85, normalize( ibl_N ).z );
		float snowCoverage = clamp( worldLightParams.w, 0.0, 1.0 ) * upward;
		base.rgb = mix( base.rgb, vec3( 0.82, 0.86, 0.90 ), snowCoverage * 0.82 );
#endif
	}

	if ( materialFactors.x >= 0.0 ) base *= materialBaseColor;

	// Exact typed wiredLighting emission. The host emits a nonzero value only for
	// stage zero of world surfaces, so multi-stage materials cannot double-add it.
	// color0 is the linear diffuse/albedo sample; atmosphere and HDR bloom remain
	// downstream consumers of this single radiance source.
	base.rgb += color0.rgb * emissionRadiance.rgb;

#ifdef USE_IBL
	// Image-based lighting for a cooked-material worldspawn surface.
	// Light-INDEPENDENT (no dynamic light needed) — the analytic-sky probe cubes
	// + split-sum LUT supply soft directional environment lighting. Added in the
	// linear-HDR domain (tonemap is a downstream post-process), BEFORE fog so the
	// fog blend sees the lit colour. Tightly gated: the USE_IBL pipeline variant
	// is selected for admitted worldspawn lightmap surfaces. The specialization
	// route distinguishes optional ORM sampling from scalar-factor-only material
	// input, while non-admitted surfaces keep the ordinary hot base pass.
	if ( ibl_enabled != 0 ) {
		// Optional pbrMap (ORM) at bindless role 8 — glTF 2.0 packing, same channel
		// mapping as light_frag: R = ambient occlusion, G = roughness,
		// B = metalness (linear; fetched raw).
		vec3  orm       = ibl_enabled == 1
			? wired_tex_raw( WIRED_BINDLESS_PBRMAP_ROLE, frag_tex_coord0 ).rgb
			: vec3( 1.0 );
		float ao        = mix( 1.0, orm.r,
			clamp( materialFactors.z, 0.0, 1.0 ) );
		// Wet films narrow the specular lobe; frost/snow roughen it. This changes
		// only the already-admitted PBR cohort and adds no resource lookup.
		float roughness = clamp( orm.g * materialFactors.y
			- 0.35 * worldLightParams.y
			+ 0.30 * worldLightParams.z + 0.40 * worldLightParams.w,
			0.04, 1.0 );
		float metalness = clamp( orm.b * materialFactors.x, 0.0, 1.0 );
		// IBL specular reflection only. The lightmap (base.rgb above) already
		// carries baked diffuse ambient + direct + radiosity fused as a
		// multiplicative modulate, so the diffuse-IBL half (kD * diffuseIBL)
		// would re-add ambient the lightmap already provides — a visible
		// double-brightening. The lightmap stays the diffuse-ambient authority;
		// IBL supplies only the view-dependent specular environment reflection,
		// which is NOT baked into the lightmap and is therefore a genuine
		// physical supplement. (Mirrors how the per-dlight pass ceded its
		// ambient term to this base pass — see light_frag.) The irradianceCube
		// sample is intentionally dropped; this uses only the already-bound
		// radianceCube + brdfLut. The sampled view owns the roughness LOD range.
		vec3  ibl_n       = normalize( ibl_N );
		vec3  ibl_v       = normalize( ibl_V );
		vec3  F0          = mix( vec3( 0.04 ), materialAlbedo * materialBaseColor.rgb, metalness );
		float NdotV       = max( dot( ibl_n, ibl_v ), 0.0 );
		vec3  F_amb       = fresnelSchlickRoughness( NdotV, F0, roughness );
		vec3  R           = reflect( -ibl_v, ibl_n );
		float environmentBlend = clamp( materialFactors.w, 0.0, 1.0 );
		vec3 currentPrefiltered = textureLod( radianceCube, R,
			roughness * float( textureQueryLevels( radianceCube ) - 1 ) ).rgb;
		vec3 previousPrefiltered = textureLod( previousRadianceCube, R,
			roughness * float( textureQueryLevels( previousRadianceCube ) - 1 ) ).rgb;
		vec3 prefiltered = mix( previousPrefiltered, currentPrefiltered,
			environmentBlend );
		vec2  envBRDF     = textureLod( brdfLut, vec2( NdotV, roughness ), 0.0 ).rg;
		vec3  specularIBL = prefiltered * ( F_amb * envBRDF.x + envBRDF.y ) * ao;
		// Screen-space AO modulates ONLY this additive indirect (IBL-specular)
		// term — never the lightmap-baked diffuse-ambient (which carries its own
		// occlusion) and never direct light (the per-light passes are ambient-free).
		// The `ao` above is the texture-space ORM.r contact-AO; gtao_vis is the
		// larger-scale screen-space occlusion, an additional multiply. Screen UV from
		// gl_FragCoord; plain textureSize since gtaoMap is a real set-2 sampler2D, not
		// bindless. When AO is off the buffer is 1.0 (identity).
		vec2  gtaoUV      = gl_FragCoord.xy / vec2( textureSize( gtaoMap, 0 ) );
		float gtao_vis    = texture( gtaoMap, gtaoUV ).r;
		specularIBL      *= gtao_vis;
		base.rgb += specularIBL;
	}
#endif

	// Advanced and classic fog are mutually exclusive for a draw. Advanced fog
	// keeps the historical ACFF blend-stage semantics, while the default path
	// mixes only linear RGB so material alpha remains coverage, not atmosphere.
	if ( wired_advanced_fog_enabled() ) {
		float fogAmount = wired_advanced_fog_amount();
#ifdef USE_FOG
		if ( acff == 1 ) {
			base.rgb *= 1.0 - fogAmount; // ACFF_RGB
		} else if ( acff == 2 ) {
			base *= 1.0 - fogAmount;     // ACFF_RGBA
		} else if ( acff == 3 ) {
			base.a *= 1.0 - fogAmount;   // ACFF_ALPHA
		} else {
			base.rgb = mix( base.rgb, advancedFogColorDensity.rgb, fogAmount );
		}
#else
		base.rgb = mix( base.rgb, advancedFogColorDensity.rgb, fogAmount );
#endif
	}
#ifdef USE_FOG
	else {
		// fogColor is host-decoded to linear domain (VK_SetFogParams). `fog`
		// is the classic non-colour fogCollapse density ramp. This branch is
		// deliberately unreachable while advanced fog owns the draw.
		if ( acff == 1 ) {
			base.rgb = base.rgb * (1.0 - fog.w);
		} else if ( acff == 2 ) {
			base = base * (1.0 - fog.w);
		} else if ( acff == 3 ) {
			base.a = base.a * (1.0 - fog.w);
		} else {
			base = mix( base, fog, fog.a );
		}
	}
#endif

	if ( discard_mode == 1 ) {
		if ( base.a == 0.0 ) {
			discard;
		}
	} else if ( discard_mode == 2 ) {
		if ( dot( base.rgb, base.rgb ) == 0.0 ) {
			discard;
		}
	}

#ifdef USE_DEPTH_FADE
	{
		// soft particle depth fade: compare fragment depth with scene depth
		vec2 screenUV = gl_FragCoord.xy / vec2(wired_tex_size(depth_texture, 0));
		float sceneDepth = wired_tex_raw(depth_texture, screenUV).r;
		float fragDepth = gl_FragCoord.z;
		// the engine uses reversed depth UNCONDITIONALLY (#define
		// USE_REVERSED_DEPTH in vk.h:65 — a hard define, not a cvar), but that
		// macro was never -D'd into the shader build, so this branch used to
		// take the non-reversed `sceneDepth - fragDepth` form: with near≈1.0 /
		// far≈0.0 every visible soft-particle fragment yielded a NEGATIVE
		// depthDiff → smoothstep == 0 → the particle was fully transparent. Under
		// reversed depth a fragment IN FRONT of the scene has fragDepth >
		// sceneDepth, so the correctly-signed difference is fragDepth - sceneDepth.
		// Hard-coded to match the engine's unconditional reversed-depth invariant
		// (the dead #else removed). NOTE: tonemap.frag's sunrays sky test has the
		// same un-passed-USE_REVERSED_DEPTH latent issue but is outside this
		// lane's file set.
		float depthDiff = fragDepth - sceneDepth;
		float fadeFactor = smoothstep(0.0, depth_fade_scale * 0.0005, depthDiff);
		base.a *= fadeFactor;
		base.rgb *= fadeFactor;
	}
#endif

#ifdef USE_DF
	if ( base.a < depth_fragment )
		discard;

	gl_FragDepth = gl_FragCoord.z;
#else
	out_color = base;
#endif

#ifdef USE_TEMPORAL_MOTION
#ifdef USE_ATEST
	wiredTemporalWriteAux( wiredTemporalAtestConfidence( color0.a ), base );
#else
	wiredTemporalWriteAux( 1.0, base );
#endif
#endif

}
