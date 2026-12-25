#version 450
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#extension GL_GOOGLE_include_directive : require

#include "lighting_composition.glsl"
#include "../../../../core/ral_shadow_layout.h"
#include "../../../../core/ral_csm.glsl"
#include "../../../../core/ral_sky_cube.glsl"

#include "ral_product_draw.glsl"
#include "../../../../core/ral_hybrid_light.glsl"

layout(set = 2, binding = 2, std430) readonly buffer PointDepth { vec4 config; mat4 cascade[3]; float data[]; } pointDepth;
layout(set = 2, binding = 1, std140) uniform ProductMaterialFactors {
	vec4 baseColor;
	vec4 factors;
	vec4 beamStartColor;
	vec4 beamEndColor;
	vec4 beamScaleOffset;
	uvec4 beamFlags; // x: beam draw, y: MSDF text (the base texture is a multi-channel distance atlas), z: TAA coverage
	vec4 directLights[12];
	vec4 modelGi[12];
} productMaterial;

layout(set = 1, binding = 0) uniform texture2D baseTexture;
layout(set = 1, binding = 1) uniform sampler baseSampler;
layout(set = 1, binding = 2) uniform texture2D lightmapTexture;
layout(set = 1, binding = 3) uniform sampler lightmapSampler;
layout(set = 1, binding = 4) uniform texture2DArray staticRadianceTexture;
layout(set = 1, binding = 5) uniform sampler staticRadianceSampler;
layout(set = 1, binding = 6) uniform texture2DArray staticDirectionTexture;
layout(set = 1, binding = 7) uniform sampler staticDirectionSampler;
layout(set = 1, binding = 8) uniform texture2DArray staticVisibilityTexture;
layout(set = 1, binding = 9) uniform sampler staticVisibilitySampler;
layout(set = 1, binding = 10) uniform texture2D physicalSkyTexture;
layout(set = 1, binding = 11) uniform sampler physicalSkySampler;
layout(set = 1, binding = 12) uniform texture2DArray currentSkyRadianceTexture;
layout(set = 1, binding = 13) uniform sampler currentSkyRadianceSampler;
layout(set = 1, binding = 14) uniform texture2DArray previousSkyRadianceTexture;
layout(set = 1, binding = 15) uniform sampler previousSkyRadianceSampler;
layout(set = 2, binding = 0, std430) readonly buffer AtmosphereFroxels {
	vec4 values[];
} atmosphereFroxels;

layout(location = 0) in vec2 texCoord;
layout(location = 1) in vec2 lightmapCoord;
layout(location = 2) in vec4 color;
layout(location = 3) in vec3 worldPosition;
layout(location = 4) in vec3 worldNormal;
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outCoverage;


vec3 wired_sample_sky_radiance(texture2DArray skyTexture,
		sampler skySampler, vec3 direction, float lod) {
	return textureLod(sampler2DArray(skyTexture, skySampler),
		wired_sky_cube_uv_layer(direction), lod).rgb;
}

// Aerial-perspective haze, same semantics as the Vulkan product composite
// (sky_surface_composite.comp wiredAerialInscatter). The 256-byte product
// draw ABI has no free vec4, so the analytic tier packs sun direction
// (snorm8 xyz) and haze weight (unorm8, top byte) into
// atmosphereFroxelGrid.w, which only the FULL froxel tier consumes as an
// arena offset. Weight 0 returns the flat media colour bit-identically.
vec3 wired_aerial_inscatter(vec3 mediaColor, vec3 viewDir) {
	uint packedHaze = productDraw.atmosphereFroxelGrid.w;
	float aerial = float(packedHaze >> 24u) / 255.0;
	if (aerial <= 0.0) return mediaColor;
	vec3 skyIn;
	if (productDraw.atmosphereHeightSky.z > 0.0) {
		vec2 skyViewUv = vec2(fract(atan(viewDir.y, viewDir.x)
			/ (2.0 * 3.141592653589793) + 0.5),
			clamp(asin(clamp(viewDir.z, -1.0, 1.0))
			/ 3.141592653589793 + 0.5, 0.0, 1.0));
		skyIn = textureLod(sampler2D(physicalSkyTexture, physicalSkySampler),
			skyViewUv, 0.0).rgb;
	} else {
		skyIn = wired_sample_sky_radiance(currentSkyRadianceTexture,
			currentSkyRadianceSampler, viewDir, 4.0);
	}
	// Six face-centre taps of the coarsest prefiltered mip: backend-invariant
	// mean (cube and 2D-array sampling read the same texels there).
	const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
	vec3 skySum = vec3(0.0);
	for (int face = 0; face < 6; ++face) {
		vec3 axis = vec3(0.0);
		axis[face / 2] = (face & 1) != 0 ? -1.0 : 1.0;
		skySum += wired_sample_sky_radiance(currentSkyRadianceTexture,
			currentSkyRadianceSampler, axis, 7.0);
	}
	float skyMean = max(dot(skySum / 6.0, luma), 1e-4);
	vec3 directional = skyIn / skyMean;
	vec3 sunDir = normalize(unpackSnorm4x8(packedHaze).xyz + vec3(1e-6));
	float cosT = dot(viewDir, sunDir);
	const float g = 0.55;
	float hg = (1.0 - g * g) / max(pow(1.0 + g * g - 2.0 * g * cosT, 1.5), 1e-4);
	vec3 tinted = mediaColor * mix(vec3(1.0),
		clamp(directional, vec3(0.35), vec3(3.0)), aerial);
	return tinted * mix(1.0, 0.75 + 0.25 * hg, aerial);
}

// Shared medium sample: RGB is in-scattering, W is transmittance. Emissive
// beams consume W only; fog colour is not another additive light source.
vec4 wired_atmosphere_sample() {
	if (productDraw.viewOriginDrawSpace.w >= 0.5) return vec4(0.0, 0.0, 0.0, 1.0);
	if (productDraw.atmosphereFroxelGrid.z > 0u) {
		uvec3 grid = productDraw.atmosphereFroxelGrid.xyz;
		uint x = min(uint(gl_FragCoord.x) / 16u, grid.x - 1u);
		uint y = min(uint(gl_FragCoord.y) / 16u, grid.y - 1u);
		float farDistance = max(productDraw.atmosphereColorVisibility.w, 4.01);
		float viewDistance = dot(worldPosition
			- productDraw.atmosphereEyeDensity.xyz, productDraw.viewForward.xyz);
		float slice = clamp(log(max(viewDistance, 4.0) / 4.0)
			/ log(farDistance / 4.0), 0.0, 0.9999);
		uint z = min(uint(slice * float(grid.z)), grid.z - 1u);
		return atmosphereFroxels.values[productDraw.atmosphereFroxelGrid.w
			+ (z * grid.y + y) * grid.x + x];
	}
	float density = productDraw.atmosphereEyeDensity.w;
	if (productDraw.atmosphereColorVisibility.w > 0.0)
		density = max(density, 3.912023 / productDraw.atmosphereColorVisibility.w);
	if (density <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
	float distanceToEye = length(worldPosition - productDraw.atmosphereEyeDensity.xyz);
	float heightWeight = exp(-productDraw.atmosphereHeightSky.y
		* max(worldPosition.z - productDraw.atmosphereHeightSky.x, 0.0));
	float transmittance = clamp(exp(-density * heightWeight * distanceToEye), 0.0, 1.0);
	vec3 inscatter = wired_aerial_inscatter(productDraw.atmosphereColorVisibility.rgb,
		normalize(worldPosition - productDraw.atmosphereEyeDensity.xyz));
	return vec4(inscatter * (1.0 - transmittance), transmittance);
}

// TAA history trust (attachment 1, bound only while TAA runs; cleared to 1, blended with this draw's own factors under
// REVERSE_SUBTRACT: trust' = trust * dst - value * src). beamFlags.z marks entity/effect draws, beamFlags.w blended draws.
// - opaque world: 1 (blending off: it replaces what it covers, so an occluded entity's mark is gone);
// - opaque entity: 0 (no per-object motion here: its history is dropped);
// - blended entity/effect: (max(r, g, b), 0, 0, alpha) of its colour, so an additive effect subtracts the light it adds and an
//   alpha-blended one scales trust by (1 - alpha) - a faded effect leaves the history almost intact (the Vulkan validity rule);
// - blended world: 0, which leaves trust unchanged under all three product blend modes.
void wiredWriteTrust(vec4 sceneColor) {
	bool marking = productMaterial.beamFlags.z != 0u;
	bool blended = productMaterial.beamFlags.w != 0u;
	if (!blended) outCoverage = vec4(marking ? 0.0 : 1.0, 0.0, 0.0, 1.0);
	else if (marking) outCoverage = vec4(clamp(max(sceneColor.r, max(sceneColor.g, sceneColor.b)), 0.0, 1.0), 0.0, 0.0,
		clamp(sceneColor.a, 0.0, 1.0));
	else outCoverage = vec4(0.0);
}

vec3 wired_iqm_linear(vec3 c) {
	return mix(pow((c+0.055)/1.055,vec3(2.4)),c/12.92,lessThanEqual(c,vec3(0.04045)));
}

// These pure functions also generate the WebGPU entity shader via generate_surface_light.mjs.
vec3 wired_iqm_paint(vec4 texel, vec3 tint) {
	return texel.rgb*mix(vec3(1.0),wired_iqm_linear(tint),texel.a);
}

vec3 wired_iqm_normal(vec3 n, vec3 mapped, vec3 dx, vec3 dy, vec2 du, vec2 dv) {
	float orient = sign(du.x*dv.y-du.y*dv.x);
	vec3 t = (dx*dv.y-dy*du.y)*orient;
	t -= n*dot(n,t);
	if (dot(t,t)<=1e-16) return n;
	t = normalize(t);
	vec3 b = cross(n,t);
	b *= -sign(dot(b,(dy*du.x-dx*dv.x)*orient));
	return normalize(t*mapped.x+b*mapped.y+n*mapped.z);
}

#include "iqm_light.glsl"
#include "../../../../core/ral_ui_msdf.glsl"

vec4 pointTaps(uint i, uint stride) {
	return vec4(pointDepth.data[i], pointDepth.data[i+1u],
		pointDepth.data[i+stride], pointDepth.data[i+stride+1u]);
}

void main() {
	vec4 base = texture(sampler2D(baseTexture, baseSampler), texCoord);
	// ONE/ONE world layers have their own linear rgbGen, with no vertex light.
	if (productDraw.emissiveRadiance.w == -2.0) {
		vec3 layer = base.rgb * productMaterial.baseColor.rgb * wired_atmosphere_sample().w;
		outColor = vec4(wired_display_visibility(layer), base.a);
		wiredWriteTrust(outColor);
		return;
	}
	if (productMaterial.beamFlags.y != 0u) {
		base = vec4(1.0, 1.0, 1.0, wired_ui_coverage(base.rgb));
	}
	if (productMaterial.beamFlags.x != 0u) {
		// Canonical beam.frag: interpolate authored colour first; apply
		// texture/descriptor coverage once in the native SRC_ALPHA blend.
		vec3 linearColor = mix(pow((color.rgb + 0.055) / 1.055, vec3(2.4)),
			color.rgb / 12.92, lessThanEqual(color.rgb, vec3(0.04045)));
		outColor = vec4(base.rgb * linearColor * wired_atmosphere_sample().w, base.a * color.a);
		wiredWriteTrust(outColor);
		return;
	}
	if (productDraw.atmosphereHeightSky.w > 0.5
			&& productDraw.emissiveRadiance.w >= 0.0) {
		vec3 direction = normalize(worldPosition
			- productDraw.atmosphereEyeDensity.xyz);
		vec3 current = wired_sample_sky_radiance(currentSkyRadianceTexture,
			currentSkyRadianceSampler, direction, 0.0);
		vec3 previous = wired_sample_sky_radiance(previousSkyRadianceTexture,
			previousSkyRadianceSampler, direction, 0.0);
		base = vec4(mix(previous, current,
			clamp(productDraw.emissiveRadiance.w, 0.0, 1.0)), 1.0);
	}
	if (productDraw.atmosphereHeightSky.w > 0.5
			&& productDraw.atmosphereHeightSky.z > 0.0) {
		vec3 direction = normalize(worldPosition
			- productDraw.atmosphereEyeDensity.xyz);
		vec2 physicalUv = vec2(atan(direction.y, direction.x)
			/ (2.0 * 3.141592653589793) + 0.5,
			asin(clamp(direction.z, -1.0, 1.0))
			/ 3.141592653589793 + 0.5);
		vec3 physical = texture(sampler2D(physicalSkyTexture,
			physicalSkySampler), physicalUv).rgb;
		outColor = vec4(wired_display_visibility(
			wired_compose_authored_physical_sky(base.rgb, physical,
				clamp(productDraw.atmosphereHeightSky.z, 0.0, 1.0))), 1.0);
		wiredWriteTrust(outColor);
		return;
	}
	if (productDraw.atmosphereHeightSky.w > 0.5
			&& productDraw.emissiveRadiance.w >= 0.0) {
		outColor = vec4(wired_display_visibility(base.rgb), 1.0);
		wiredWriteTrust(outColor);
		return;
	}
	int alphaMode = int(productDraw.viewportAlpha.z + 0.5);
	uint iqmFlags = uint(productDraw.localSh[0].w);
	if ((iqmFlags & 65536u) != 0u) {
		vec3 tint = vec3(productDraw.localSh[1].w,productDraw.localSh[2].w,productDraw.localSh[3].w);
		base = vec4(wired_iqm_paint(base,tint),1.0);
	} else base *= productMaterial.baseColor;
	if (alphaMode == 1 && base.a < productDraw.viewportAlpha.w) discard;
	vec3 localSh = max(productDraw.localSh[0].rgb
		+ productDraw.localSh[1].rgb * worldNormal.x
		+ productDraw.localSh[2].rgb * worldNormal.y
		+ productDraw.localSh[3].rgb * worldNormal.z, vec3(0.0));
	vec3 lighting;
	if (productDraw.staticLighting.x == 2u) {
		vec3 address = vec3(lightmapCoord, float(productDraw.staticLighting.y));
		vec3 radiance = texture(sampler2DArray(staticRadianceTexture,
			staticRadianceSampler), address).rgb;
		vec2 encodedDirection = texture(sampler2DArray(staticDirectionTexture,
			staticDirectionSampler), address).rg;
		if (productDraw.staticLighting.z == 2u)
			encodedDirection = encodedDirection * 0.5 + 0.5;
		lighting = wired_lighting_directional_static_indirect(radiance,
			encodedDirection, worldNormal);
		if (productDraw.staticLighting.w != 0u)
			lighting *= texture(sampler2DArray(staticVisibilityTexture,
				staticVisibilitySampler), address).r;
	} else if (productDraw.staticLighting.x == 1u
			|| productDraw.projectionLightmap.w >= 0.5) {
		// r_lightmapBoost (projectionLightmap.w) in linear space with the established hue-preserving overflow, as the Metal
		// wired_boost_legacy_lightmap: scale, then normalise all channels by the peak when it exceeds one.
		vec3 boosted = wired_iqm_linear(texture(sampler2D(lightmapTexture, lightmapSampler), lightmapCoord).rgb)
			* max(productDraw.projectionLightmap.w, 1.0);
		float peak = max(boosted.r, max(boosted.g, boosted.b));
		lighting = peak > 1.0 ? boosted / peak : boosted;
	} else lighting = productDraw.localSh[0].w >= 0.5
		? localSh : vec3(1.0);
	// BSP draws use negative emissive.w to distinguish the world from
	// entities. Match the other paths: one lighting source per surface.
	vec3 modulation = color.rgb;
	if (productDraw.emissiveRadiance.w < 0.0)
		modulation = productDraw.staticLighting.x == 0u && productDraw.projectionLightmap.w < 0.5
			? wired_iqm_linear(color.rgb) : vec3(1.0);
	vec3 lit = base.rgb * lighting * modulation
		+ base.rgb * productDraw.emissiveRadiance.rgb;
	vec3 surfaceNormal = normalize(worldNormal);
	vec3 orm = vec3(-1.0);
	if ((iqmFlags & 262144u) != 0u) {
		if ((iqmFlags & 131072u) != 0u) {
			vec2 du = dFdx(texCoord), dv = dFdy(texCoord);
			vec2 scale = vec2(0.5,1.0);
			vec2 uv = fract(texCoord)*scale;
			vec3 mapped = textureGrad(sampler2D(lightmapTexture,lightmapSampler),uv,du*scale,dv*scale).rgb*2.0-1.0;
			orm = textureGrad(sampler2D(lightmapTexture,lightmapSampler),uv+vec2(0.5,0.0),du*scale,dv*scale).rgb;
			surfaceNormal = wired_iqm_normal(surfaceNormal,mapped,dFdx(worldPosition),dFdy(worldPosition),du,dv);
		}
		lit = wired_iqm_light(base.rgb,iqmFlags,surfaceNormal,normalize(productDraw.viewOriginDrawSpace.xyz-worldPosition),
			orm,productDraw.localSh[0].rgb,productDraw.localSh[1].rgb,productDraw.localSh[2].rgb,productDraw.localSh[3].rgb);
	}
	if (productMaterial.factors.x >= 0.0) {
		float metallic = clamp(productMaterial.factors.x, 0.0, 1.0);
		float roughness = clamp(productMaterial.factors.y, 0.0, 1.0);
		float occlusion = clamp(productMaterial.factors.z, 0.0, 1.0);
		float environmentBlend = clamp(productMaterial.factors.w, 0.0, 1.0);
		vec3 normal = normalize(worldNormal);
		vec3 viewDirection = normalize(productDraw.atmosphereEyeDensity.xyz
			- worldPosition);
		vec3 reflected = reflect(-viewDirection, normal);
		vec3 currentSpecular = wired_sample_sky_radiance(
			currentSkyRadianceTexture, currentSkyRadianceSampler,
			reflected, roughness * float(textureQueryLevels(sampler2DArray(
				currentSkyRadianceTexture, currentSkyRadianceSampler)) - 1));
		vec3 previousSpecular = wired_sample_sky_radiance(
			previousSkyRadianceTexture, previousSkyRadianceSampler,
			reflected, roughness * float(textureQueryLevels(sampler2DArray(
				previousSkyRadianceTexture, previousSkyRadianceSampler)) - 1));
		vec3 f0 = mix(vec3(0.04), base.rgb, metallic);
		float nDotV = max(dot(normal, viewDirection), 0.0);
		vec3 fresnel = f0 + (1.0 - f0) * pow(1.0 - nDotV, 5.0);
		vec3 specularIbl = mix(previousSpecular, currentSpecular,
			environmentBlend) * fresnel;
		// Lightmap/local SH/vertex lighting above owns diffuse. Environment
		// contributes only the independent view-dependent reflection term.
		lit += specularIbl * occlusion;
	}
	if (productDraw.viewOriginDrawSpace.w < 0.5 && wired_csm_receiver(int(productDraw.staticLighting.x))
			&& pointDepth.config.z > 0.0) {
		for (int c=0; c<3; ++c) {
			vec3 p = (pointDepth.cascade[c]*vec4(worldPosition,1.0)).xyz;
			if (max(abs(p.x),abs(p.y)) >= 0.99 || p.z <= 0.0 || p.z >= 1.0) continue;
			vec2 texel = (vec2(p.x,-p.y)+1.0)*(0.5*float(WIRED_CSM_EDGE));
			uvec2 xy = uvec2(texel);
			uint tile = WIRED_CSM_OFFSET + uint(c)*WIRED_CSM_TEXELS;
			float world = pointDepth.data[tile + xy.y*WIRED_CSM_EDGE + xy.x];
			float bias = (1.5 + float(c*c)*2.0)/8192.0;
			if (pointDepth.config.y > 0.0) {
				uvec2 q = uvec2(texel - 0.5);
				vec2 f = fract(texel - 0.5);
				uint i = tile + WIRED_CSM_PLANE + q.y*WIRED_CSM_EDGE + q.x;
				float opaque = wired_csm_pcf(world, pointDepth.data[i], pointDepth.data[i+1u],
					pointDepth.data[i+WIRED_CSM_EDGE], pointDepth.data[i+WIRED_CSM_EDGE+1u], f.x, f.y, p.z, bias);
				if (pointDepth.config.w > 0.0) {
					i += WIRED_CSM_PLANE;
					float shell = wired_csm_pcf(world, pointDepth.data[i], pointDepth.data[i+1u],
						pointDepth.data[i+WIRED_CSM_EDGE], pointDepth.data[i+WIRED_CSM_EDGE+1u], f.x, f.y, p.z, bias);
					opaque = wired_csm_shell(opaque, shell, world, p.z, bias);
				}
				lit *= opaque;
			} else {
				lit *= wired_csm_factor(world, 1.0, p.z, bias);
			}
			break;
		}
	}
	if (productMaterial.modelGi[0].w > 0.0) {
		vec4 gi = vec4(0.0);
		for (int i = 0; i < 12; i += 3) {
			vec4 anchor = productMaterial.modelGi[i];
			if (anchor.w <= 0.0) break;
			gi += wired_model_gi(anchor, productMaterial.modelGi[i+1].xyz,
				productMaterial.modelGi[i+2].xyz, worldPosition, surfaceNormal);
		}
		lit += base.rgb * gi.rgb / max(1.0, gi.w) * (orm.x < 0.0 ? 1.0 : orm.r*(1.0-orm.b));
	}
	if (productMaterial.directLights[0].w > 0.0) {
		vec3 viewDir = normalize(productDraw.viewOriginDrawSpace.xyz - worldPosition);
		vec3 n = surfaceNormal;
		for (int i = 0; i < 12; i += 3) {
			vec4 source = productMaterial.directLights[i];
			if (source.w <= 0.0) break;
			float transmission = 1.0;
			vec4 endpoint = productMaterial.directLights[i+2];
			if (endpoint.w == 0.0 && endpoint.x > 0.0) {
				float edge = pointDepth.config.x;
				vec4 q = wired_shadow_texel(worldPosition-source.xyz, endpoint.x-1.0, edge);
				vec2 base = min(floor(q.xy-0.5),vec2(edge-2.0));
				vec2 weight = q.xy-0.5-base;
				uint bit = 1u << uint(q.z);
				uint i0 = uint(q.z)*WIRED_POINT_TEXELS + uint(base.y*edge+base.x);
				uint posed = i0 + WIRED_POSED_OFFSET + uint(q.z)*WIRED_POINT_TEXELS;
				uint stride = uint(edge);
				vec4 depths = pointTaps(i0,stride);
				if ((uint(max(pointDepth.config.y-1.0,0.0)) & bit) != 0u)
					depths = min(depths,pointTaps(posed,stride));
				float solid = wired_point_pcf(depths,weight,q.w);
				float shell = 1.0;
				if ((uint(max(pointDepth.config.w-1.0,0.0)) & bit) != 0u)
					shell = wired_point_pcf(pointTaps(posed+stride*stride,stride),weight,q.w);
				transmission = wired_point_transmission(solid,shell);
			}
			lit += transmission * wired_surface_light(source, productMaterial.directLights[i+1],
				productMaterial.directLights[i+2], worldPosition, n, viewDir, base.rgb, orm);
		}
	}
	vec4 media = wired_atmosphere_sample();
	lit = lit * media.w + ((alphaMode == 3 || alphaMode == 4) ? vec3(0.0) : media.rgb);
	if (productDraw.viewOriginDrawSpace.w < 0.5)
		lit = wired_display_visibility(lit);
	outColor = vec4(lit, (iqmFlags & 65536u) != 0u ? 1.0 : base.a * color.a);
	wiredWriteTrust(outColor);
}
