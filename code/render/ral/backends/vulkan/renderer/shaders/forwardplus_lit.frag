// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#version 450
// Forward+ world-space lit fragment shader (the tiled-lighting consumer).
//
// Computes the fragment's screen tile from gl_FragCoord, reads that tile's light-
// index list (the tile-classification compute's output SSBO), and for EACH light
// evaluates the same surface lighting as the portable paths. The base colour is
// the SAME `base` light_frag uses — NOT a lightmap modulate (the additive dlight
// pass adds `(base*diffuse + spec)*intens`; the lightmap is the base pass's job).
//
// WebGPU lens: storage-buffer reads + a bounded per-fragment loop, set-based (no
// push-constants for tile data).

#extension GL_EXT_nonuniform_qualifier : require

#define TILE_SIZE 16
#define MAX_LIGHTS_PER_TILE 32
#define TILELIGHT_STRIDE ( 1 + MAX_LIGHTS_PER_TILE )

// set 0 — per-draw UBO (the bindless table at offset 544, same as gen_frag/light_frag).
layout(set = 0, binding = 0) uniform UBO {
	vec4 eyePos;
	vec4 _pad_light[3];
	vec4 fogDistanceVector;
	vec4 fogDepthVector;
	vec4 fogEyeT;
	vec4 fogColor;
	vec4 _pad_to_packed_indices[26];   // 128 -> 544
	uvec4 packed_indices[3];           // offset 544
	vec4 _pad_worldLightParams;        // offset 592, unused in this pass
	vec4 advancedFogColorDensity;      // offset 608: rgb + density
	vec4 advancedFogTypeFarEnabled;    // offset 624: type + farClip + enabled + pad
};

// set 1 — bindless 2D textures.
layout(set = 1, binding = 0) uniform texture2D wired_bindless_images[];
layout(set = 1, binding = 1) uniform sampler   wired_bindless_samplers[];
#define WIRED_BINDLESS_PACKED(role) packed_indices[ (role) / 4u ][ (role) % 4u ]
#define WIRED_BINDLESS_TEX(role) sampler2D( \
	wired_bindless_images  [ nonuniformEXT(   WIRED_BINDLESS_PACKED( role )         & 0xFFFu ) ], \
	wired_bindless_samplers[ nonuniformEXT( ( WIRED_BINDLESS_PACKED( role ) >> 12 ) & 0xFFu  ) ] )
#define texture0 0u

// set 2 — Forward+ resources: the tile light list (4) + dlight params (5) + the
// tile-grid params (6). Alongside the existing engine-resources bindings (0/1/2/3)
// in layout terms, but the fp pipeline binds only this dedicated set.
struct Light {
	vec4 posRadius;   // xyz = world origin, w = radius
	vec4 color;       // rgb = linear color, w = 1/r^2 falloff (== lightColorRadius.w)
	vec4 posRadius2;  // point: x = shadow slot + 1 or zero. Tube/spot: xyz = endpoint/direction.
};
layout(std430, set = 2, binding = 4) readonly buffer TileLights {
	uint tileLights[];   // per tile: [count, idx0, ...] stride TILELIGHT_STRIDE
};
layout(std430, set = 2, binding = 5) readonly buffer DLightParams {
	Light dlights[];
};
layout(set = 2, binding = 6, std140) uniform TileParams {
	vec4 tileParams;   // x=screenW, y=screenH, z=tilesX, w=tilesY
};
#include "../../../../core/ral_hybrid_light.glsl"

// Light L occupies columns [L*6, L*6+6) in both atlas rows. One face
// matrix projects onto the opaque row and the transmitting row below it.
// shadowMeta.x is the number of selected lights. Face masks guard reads
// from unrefreshed lower tiles.
#define DLIGHT_SHADOW_K_MAX 4
layout(set = 2, binding = 7) uniform texture2D dlightShadowAtlas;
layout(set = 2, binding = 8) uniform sampler   dlightShadowSampler;
layout(set = 2, binding = 9, std140) uniform DlightShadowParams {
	mat4 shadowFaceMVP[6 * DLIGHT_SHADOW_K_MAX];   // light L face f at index L*6+f
	vec4 shadowLights[DLIGHT_SHADOW_K_MAX];        // x=lightIndex, y=valid, z=bias, w=shell face mask
	vec4 shadowMeta;                               // x=numShadowLights, y=column count (6*K)
};

// r_unbakeStaticLights WORLD-space cluster grid (bindings 10/11). Static BSP lights are
// binned at map load into a uniform 3D world grid; a fragment gathers its static set
// from the grid CELL its world position falls in — NOT from its screen tile — so the
// set depends only on world geometry, never the camera (fixes the view-dependent
// "flashlight"). Each cell holds [count, idx0..] absolute dlights[] slots (stride
// CLUSTER_STRIDE). When the cvar is off / no static lights, the empty fallback grid
// (dims=(1,1,1), count=0) is bound → the cluster loop iterates zero times (byte-identical).
#define MAX_LIGHTS_PER_CLUSTER 32
#define CLUSTER_STRIDE ( 1 + MAX_LIGHTS_PER_CLUSTER )
layout(std430, set = 2, binding = 10) readonly buffer ClusterLights {
	uint clusterLights[];   // per cell: [count, idx0..] stride CLUSTER_STRIDE
};
layout(set = 2, binding = 11, std140) uniform ClusterGridParams {
	vec4  gridOrigin;   // xyz = world-space grid origin, w = cell size
	ivec4 gridDims;     // xyz = cell counts per axis, w = pad
};

// Manual cube-face-select + atlas sample (2D atlas, NOT samplerCube — WebGPU portable).
// From the world→light vector, pick the dominant axis → face index, project world_pos by
// that light's face MVP → NDC → atlas-column UV → depth-compare for occlusion. lightSlot
// selects the light's columns ([lightSlot*6 .. lightSlot*6+6)) of the 6*K-wide strip.
// Returns 1.0 (lit) when unshadowed / out of the face, 0.0 (shadowed) when occluded.
float dlightShadowOcclusion( vec3 worldPos, vec3 lightToFrag, int lightSlot ) {
	vec3 a = abs( lightToFrag );
	int face;
	if ( a.x >= a.y && a.x >= a.z )      face = ( lightToFrag.x >= 0.0 ) ? 0 : 1;
	else if ( a.y >= a.z )               face = ( lightToFrag.y >= 0.0 ) ? 2 : 3;
	else                                 face = ( lightToFrag.z >= 0.0 ) ? 4 : 5;

	int col = lightSlot * 6 + face;
	vec4 clip = shadowFaceMVP[col] * vec4( worldPos, 1.0 );
	if ( clip.w <= 0.0 ) return 1.0;            // behind the face plane → not in this face
	vec3 ndc = clip.xyz / clip.w;
	if ( ndc.x < -1.0 || ndc.x > 1.0 || ndc.y < -1.0 || ndc.y > 1.0 || ndc.z > 1.0 ) return 1.0;

	vec2 faceUV = ndc.xy * 0.5 + 0.5;           // [0,1] within the face
	// Gather at the centre of the footprint, clamped inside one cube face.
	ivec2 size = textureSize(sampler2D(dlightShadowAtlas, dlightShadowSampler), 0);
	int edge = size.y / 2;
	vec2 local = clamp(faceUV * float(edge) - 0.5, 0.0, float(edge-1));
	ivec2 base = min(ivec2(local), ivec2(edge-2));
	vec2 weight = local - vec2(base);
	vec2 uv = vec2(base + ivec2(col*edge+1,1)) / vec2(size);
	float z = ndc.z - shadowLights[lightSlot].z;
	vec4 depths = textureGather(sampler2D(dlightShadowAtlas,dlightShadowSampler),uv).wzxy;
	float solid = wired_point_pcf(depths,weight,z);
	if ((uint(shadowLights[lightSlot].w) & (1u << face)) == 0u) return solid;
	depths = textureGather(sampler2D(dlightShadowAtlas,dlightShadowSampler),uv+vec2(0,0.5)).wzxy;
	return wired_point_transmission(solid,wired_point_pcf(depths,weight,z));
}

layout(location = 0) in vec2 frag_tex_coord;
layout(location = 1) in vec3 world_pos;
layout(location = 2) in vec3 world_normal;
layout(location = 3) in vec3 world_view;

layout(location = 0) out vec4 out_color;

#include "colorspace.glsl"
#include "advanced_fog.glsl"

// Per-light contribution — the SAME classic-Phong falloff + BRDF the PMLIGHT additive
// pass computes (byte-for-byte light_frag.tmpl:350-355 intens + 427-453 base*diffuse+spec).
// Shared by BOTH the screen-tile loop (runtime dlights) and the world-cluster loop
// (static lights) so their per-light math is identical — the only difference is which
// index list drives them (screen tile vs world cell).
vec3 fp_light_contrib( uint li, vec3 Np, vec3 nV, vec4 base, vec3 world_pos ) {
	Light L = dlights[ li ];
	vec3 contribution = wired_surface_light(L.posRadius, L.color, L.posRadius2,
		world_pos, Np, nV, base.rgb, vec3(-1.0));

	// Omni shadow: only budgeted shadow-casting lights are occluded; others ×1.0.
	float occ = 1.0;
	// Resolve the common point case once per light at upload. Tube and
	// spot records need all three endpoint components.
	if ( L.posRadius2.w == 0.0 ) {
		int slot = int( L.posRadius2.x ) - 1;
		if ( slot >= 0 && slot < int( shadowMeta.x ) )
			occ = dlightShadowOcclusion( world_pos, world_pos - L.posRadius.xyz, slot );
		return contribution * occ;
	}
	int numShadowLights = int( shadowMeta.x + 0.5 );
	for ( int s = 0; s < numShadowLights; s++ ) {
		if ( shadowLights[s].y > 0.5 && uint( shadowLights[s].x + 0.5 ) == li ) {
			occ = dlightShadowOcclusion( world_pos, world_pos - L.posRadius.xyz, s );
			break;
		}
	}
	return contribution * occ;
}

void main() {
	// base = the single diffuse texture, sRGB→linear (light_frag's sampleColorTex).
	vec4 base = texture( WIRED_BINDLESS_TEX( texture0 ), frag_tex_coord );
	base.rgb = sRGBToLinear( base.rgb );

	// tile index from the fragment's screen position (matches the compute's grid).
	uint tx = uint( gl_FragCoord.x ) / uint( TILE_SIZE );
	uint ty = uint( gl_FragCoord.y ) / uint( TILE_SIZE );
	uint tilesX = uint( tileParams.z );
	uint tilesY = uint( tileParams.w );
	if ( tilesX == 0u ) tilesX = 1u;
	if ( tx >= tilesX ) tx = tilesX - 1u;
	if ( ty >= tilesY ) ty = tilesY - 1u;
	uint tileBase = ( ty * tilesX + tx ) * uint( TILELIGHT_STRIDE );

	uint count = tileLights[ tileBase ];
	if ( count > uint( MAX_LIGHTS_PER_TILE ) ) count = uint( MAX_LIGHTS_PER_TILE );

	vec3 Np = normalize( world_normal );
	vec3 nV = normalize( world_view );

	vec3 lit = vec3( 0.0 );

	// Runtime dlights: the fragment's SCREEN tile's light list (per-frame, view-dependent
	// membership — correct for genuinely dynamic lights).
	for ( uint k = 0u; k < count; k++ )
		lit += fp_light_contrib( tileLights[ tileBase + 1u + k ], Np, nV, base, world_pos );

	// Static BSP lights (r_unbakeStaticLights): the fragment's WORLD cluster cell's light
	// list (built once at map load — membership depends only on world position, so it is
	// identical from every camera angle → no "flashlight"). Empty fallback grid → cN=0.
	float cs = gridOrigin.w;
	if ( cs > 0.0 ) {
		ivec3 cell = ivec3( floor( ( world_pos - gridOrigin.xyz ) / cs ) );
		if ( all( greaterThanEqual( cell, ivec3( 0 ) ) ) && all( lessThan( cell, gridDims.xyz ) ) ) {
			int  ci    = ( cell.z * gridDims.y + cell.y ) * gridDims.x + cell.x;
			uint cBase = uint( ci ) * uint( CLUSTER_STRIDE );
			uint cN    = clusterLights[ cBase ];
			if ( cN > uint( MAX_LIGHTS_PER_CLUSTER ) ) cN = uint( MAX_LIGHTS_PER_CLUSTER );
			for ( uint k = 0u; k < cN; k++ )
				lit += fp_light_contrib( clusterLights[ cBase + 1u + k ], Np, nV, base, world_pos );
		}
	}

	// This is an additive pass: fog attenuates the accumulated direct light but
	// never contributes its colour here. The base pass owns the one colour mix.
	lit *= 1.0 - wired_advanced_fog_amount();
	out_color = vec4( lit, base.a );
}
