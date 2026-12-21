enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    fogDistanceVector: vec4<f32>,
    fogDepthVector: vec4<f32>,
    fogEyeT: vec4<f32>,
    fogColor: vec4<f32>,
    _pad_to_cascadeMVP: array<vec4<f32>, 1>,
    cascadeMVP: array<mat4x4<f32>, 4>,
    cascadeSplits: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 8>,
    packed_indices: array<vec4<u32>, 3>,
    worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
    emissionRadiance: vec4<f32>,
    materialBaseColor: vec4<f32>,
    materialFactors: vec4<f32>,
}

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (override_type_6_3 || override_type_6_4);
override override_type_6_6: bool = (tex_mode == 3i);
override override_type_6_7: bool = (tex_mode == 4i);
override override_type_6_8: bool = (tex_mode == 5i);
override override_type_6_9: bool = (tex_mode == 6i);
override override_type_6_10: bool = (tex_mode == 7i);
override override_type_6_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_12: bool = (acff == 1i);
override override_type_6_13: bool = (acff == 2i);
override override_type_6_14: bool = (acff == 3i);
override override_type_6_15: bool = (acff == 1i);
override override_type_6_16: bool = (acff == 2i);
override override_type_6_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_18: bool = (discard_mode == 1i);
override override_type_6_19: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
var<private> shadowData_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e110 = (*sceneColor)[0u];
    let _e112 = (*sceneColor)[1u];
    let _e114 = (*sceneColor)[2u];
    let _e119 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e110, max(_e112, _e114)), 0f, 1f), 0f, 0f, clamp(_e119, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e110 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e110 + 0.5f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e117 = fogType;
    let _e120 = fogType;
    return (((_e115 > 0.5f) && (_e117 >= 1i)) && (_e120 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e110 = wired_advanced_fog_enabled_u0028_();
    if !(_e110) {
        return 0f;
    }
    let _e113 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e113, 0.000001f));
    let _e118 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e118 + 0.5f));
    let _e121 = fogType_1;
    if (_e121 == 1i) {
        let _e125 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e125 <= 0f) {
            return 0f;
        }
        let _e127 = viewDepth;
        let _e130 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e127 / _e130), 0f, 1f);
    }
    let _e135 = unnamed.advancedFogColorDensity[3u];
    let _e137 = viewDepth;
    opticalDepth = (max(_e135, 0f) * _e137);
    let _e139 = fogType_1;
    if (_e139 == 2i) {
        let _e141 = opticalDepth;
        return clamp((1f - exp(-(_e141))), 0f, 1f);
    }
    let _e146 = opticalDepth;
    let _e147 = opticalDepth;
    return clamp((1f - exp(-((_e146 * _e147)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e114 = (*receiver);
    let _e115 = (*bias);
    z = (_e114 - _e115);
    let _e117 = (*worldDepth);
    let _e118 = z;
    world = select(1f, 0.88f, (_e117 < _e118));
    let _e121 = (*modelDepth);
    let _e122 = z;
    let _e123 = (_e121 >= _e122);
    phi_343_ = _e123;
    if !(_e123) {
        let _e125 = (*worldDepth);
        let _e126 = (*modelDepth);
        let _e128 = (*worldDepth);
        let _e129 = z;
        phi_343_ = ((_e125 > _e126) && (_e128 < _e129));
    }
    let _e133 = phi_343_;
    if _e133 {
        let _e134 = world;
        return _e134;
    }
    let _e135 = (*receiver);
    let _e136 = (*modelDepth);
    gap = ((_e135 - _e136) * 8192f);
    let _e139 = world;
    let _e140 = gap;
    return (_e139 * (0.48f + (0.52f * smoothstep(80f, 112f, _e140))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var phi_402_: bool;
    var phi_409_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e119 = c;
        if (_e119 < 3i) {
            let _e121 = c;
            let _e124 = unnamed.cascadeMVP[_e121];
            let _e125 = (*worldPos);
            p = (_e124 * vec4<f32>(_e125.x, _e125.y, _e125.z, 1f)).xyz;
            let _e133 = p[0u];
            let _e136 = p[1u];
            let _e139 = (max(abs(_e133), abs(_e136)) >= 0.99f);
            phi_402_ = _e139;
            if !(_e139) {
                let _e142 = p[2u];
                phi_402_ = (_e142 <= 0f);
            }
            let _e145 = phi_402_;
            phi_409_ = _e145;
            if !(_e145) {
                let _e148 = p[2u];
                phi_409_ = (_e148 >= 1f);
            }
            let _e151 = phi_409_;
            if _e151 {
                continue;
            }
            let _e152 = c;
            (*outCascade) = _e152;
            let _e153 = p;
            let _e158 = vec2<i32>(((_e153.xy * 128f) + vec2(128f)));
            let _e159 = c;
            xy = vec3<i32>(_e158.x, _e158.y, _e159);
            let _e163 = xy;
            let _e169 = textureLoad(shadowMap, vec2<i32>(_e163.x, _e163.y), i32(_e163.z), 0i);
            world_1 = _e169.x;
            let _e171 = xy;
            let _e172 = (_e171 + vec3<i32>(256i, 0i, 0i));
            let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
            model = _e178.x;
            let _e180 = c;
            let _e181 = c;
            let _e187 = world_1;
            param = _e187;
            let _e188 = model;
            param_1 = _e188;
            let _e190 = p[2u];
            param_2 = _e190;
            param_3 = ((1.5f + (f32((_e180 * _e181)) * 2f)) / 8192f);
            let _e191 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e191;
        } else {
            break;
        }
        continuing {
            let _e192 = c;
            c = (_e192 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e113 = (*rgb);
    let _e114 = shadowData_1;
    param_4 = _e114.xyz;
    let _e117 = shadowData_1[3u];
    param_5 = _e117;
    let _e118 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e119 = param_6;
    ignoredCascade = _e119;
    return (_e113 * _e118);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_6_ {
        let _e114 = (*rgb_1);
        param_7 = _e114;
        let _e115 = frag_tex_coord0_1;
        param_8 = _e115;
        let _e116 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e116;
    }
    if override_type_6_1 {
        let _e117 = (*rgb_1);
        param_9 = _e117;
        let _e118 = frag_tex_coord1_1;
        param_10 = _e118;
        let _e119 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e119;
    }
    if override_type_6_2 {
        let _e120 = (*rgb_1);
        param_11 = _e120;
        let _e121 = frag_tex_coord2_1;
        param_12 = _e121;
        let _e122 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e122;
    }
    let _e123 = (*rgb_1);
    return _e123;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e110 = (*rgb_2);
    let _e113 = unnamed.worldLightParams[0u];
    boosted = (_e110 * _e113);
    let _e116 = boosted[0u];
    let _e118 = boosted[1u];
    let _e120 = boosted[2u];
    peak = max(_e116, max(_e118, _e120));
    let _e123 = peak;
    if (_e123 > 1f) {
        let _e125 = peak;
        let _e126 = boosted;
        boosted = (_e126 / vec3(_e125));
    }
    let _e129 = boosted;
    return _e129;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e111 = (*c_1);
    (*c_1) = max(_e111, vec3<f32>(0f, 0f, 0f));
    let _e113 = (*c_1);
    cutoff = (_e113 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e115 = (*c_1);
    lo = (_e115 / vec3(12.92f));
    let _e118 = (*c_1);
    hi = pow(((_e118 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e123 = hi;
    let _e124 = lo;
    let _e125 = cutoff;
    return mix(_e123, _e124, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e125));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e123 = (*role);
    let _e125 = (*role);
    let _e130 = unnamed.packed_indices[(_e123 / 4u)][(_e125 % 4u)];
    let _e135 = (*uv);
    let _e136 = textureSample(wired_bindless_images[(_e120 & 4095u)], wired_bindless_samplers[((_e130 >> bitcast<u32>(12i)) & 255u)], _e135);
    c_2 = _e136;
    let _e137 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e137))) == 0i) {
        let _e142 = c_2;
        param_13 = _e142.xyz;
        let _e144 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e144.x;
        c_2[1u] = _e144.y;
        c_2[2u] = _e144.z;
    }
    let _e151 = (*slot);
    if (lightmap_slot == (_e151 + 1i)) {
        let _e154 = c_2;
        param_14 = _e154.xyz;
        let _e156 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e156.x;
        c_2[1u] = _e156.y;
        c_2[2u] = _e156.z;
    }
    let _e163 = c_2;
    return _e163;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_16: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_17: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var sampledColor2_: vec4<f32>;
    var param_24: u32;
    var param_25: vec2<f32>;
    var param_26: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_27: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_28: f32;
    var param_29: vec4<f32>;

    let _e152 = unnamed.packed_indices[0i][3u];
    let _e158 = unnamed.packed_indices[0i][3u];
    let _e163 = fog_tex_coord_1;
    let _e164 = textureSample(wired_bindless_images[(_e152 & 4095u)], wired_bindless_samplers[((_e158 >> bitcast<u32>(12i)) & 255u)], _e163);
    fog = _e164;
    let _e165 = frag_color0In_1;
    param_15 = _e165.xyz;
    let _e167 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e169 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e167.x, _e167.y, _e167.z, _e169);
    let _e174 = frag_color1In_1;
    param_16 = _e174.xyz;
    let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e178 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e176.x, _e176.y, _e176.z, _e178);
    let _e183 = frag_color2In_1;
    param_17 = _e183.xyz;
    let _e185 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e187 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e185.x, _e185.y, _e185.z, _e187);
    param_18 = 0u;
    let _e192 = frag_tex_coord0_1;
    param_19 = _e192;
    param_20 = 0i;
    let _e193 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e193;
    param_21 = 1u;
    let _e194 = frag_tex_coord1_1;
    param_22 = _e194;
    param_23 = 1i;
    let _e195 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e195;
    param_24 = 2u;
    let _e196 = frag_tex_coord2_1;
    param_25 = _e196;
    param_26 = 2i;
    let _e197 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor2_ = _e197;
    let _e198 = sampledColor0_;
    let _e199 = frag_color0_;
    color0_ = (_e198 * _e199);
    if override_type_6_5 {
        let _e201 = sampledColor1_;
        let _e202 = frag_color1_;
        color1_ = (_e201 * _e202);
        let _e204 = sampledColor2_;
        let _e205 = frag_color2_;
        color2_ = (_e204 * _e205);
        let _e207 = color0_;
        let _e209 = color1_;
        let _e212 = color2_;
        let _e214 = ((_e207.xyz + _e209.xyz) + _e212.xyz);
        let _e216 = color0_[3u];
        let _e218 = color1_[3u];
        let _e221 = color2_[3u];
        base = vec4<f32>(_e214.x, _e214.y, _e214.z, ((_e216 * _e218) * _e221));
    } else {
        if override_type_6_6 {
            let _e227 = sampledColor1_;
            let _e228 = frag_color1_;
            color1_1 = (_e227 * _e228);
            let _e230 = sampledColor2_;
            let _e231 = frag_color2_;
            color2_1 = (_e230 * _e231);
            let _e234 = color0_[3u];
            let _e235 = color0_;
            color0_ = (_e235 * _e234);
            let _e238 = color1_1[3u];
            let _e239 = color1_1;
            color1_1 = (_e239 * _e238);
            let _e242 = color2_1[3u];
            let _e243 = color2_1;
            color2_1 = (_e243 * _e242);
            let _e245 = color0_;
            let _e247 = color1_1;
            let _e250 = color2_1;
            let _e252 = ((_e245.xyz + _e247.xyz) + _e250.xyz);
            let _e254 = color0_[3u];
            let _e256 = color1_1[3u];
            let _e259 = color2_1[3u];
            base = vec4<f32>(_e252.x, _e252.y, _e252.z, ((_e254 * _e256) * _e259));
        } else {
            if override_type_6_7 {
                let _e265 = sampledColor1_;
                let _e266 = frag_color1_;
                color1_2 = (_e265 * _e266);
                let _e268 = sampledColor2_;
                let _e269 = frag_color2_;
                color2_2 = (_e268 * _e269);
                let _e272 = color0_[3u];
                let _e274 = color0_;
                color0_ = (_e274 * (1f - _e272));
                let _e277 = color1_2[3u];
                let _e279 = color1_2;
                color1_2 = (_e279 * (1f - _e277));
                let _e282 = color2_2[3u];
                let _e284 = color2_2;
                color2_2 = (_e284 * (1f - _e282));
                let _e286 = color0_;
                let _e288 = color1_2;
                let _e291 = color2_2;
                let _e293 = ((_e286.xyz + _e288.xyz) + _e291.xyz);
                let _e295 = color0_[3u];
                let _e297 = color1_2[3u];
                let _e300 = color2_2[3u];
                base = vec4<f32>(_e293.x, _e293.y, _e293.z, ((_e295 * _e297) * _e300));
            } else {
                if override_type_6_8 {
                    let _e306 = sampledColor1_;
                    let _e307 = frag_color1_;
                    color1_3 = (_e306 * _e307);
                    let _e309 = sampledColor2_;
                    let _e310 = frag_color2_;
                    color2_3 = (_e309 * _e310);
                    let _e312 = color0_;
                    let _e313 = color1_3;
                    let _e315 = color1_3[3u];
                    let _e318 = color2_3;
                    let _e320 = color2_3[3u];
                    base = mix(mix(_e312, _e313, vec4(_e315)), _e318, vec4(_e320));
                } else {
                    if override_type_6_9 {
                        let _e323 = sampledColor1_;
                        let _e324 = frag_color1_;
                        color1_4 = (_e323 * _e324);
                        let _e326 = sampledColor2_;
                        let _e327 = frag_color2_;
                        color2_4 = (_e326 * _e327);
                        let _e329 = color2_4;
                        let _e330 = color1_4;
                        let _e331 = color0_;
                        let _e333 = color1_4[3u];
                        let _e337 = color2_4[3u];
                        base = mix(_e329, mix(_e330, _e331, vec4(_e333)), vec4(_e337));
                    } else {
                        if override_type_6_10 {
                            let _e340 = sampledColor1_;
                            let _e341 = frag_color1_;
                            color1_5 = (_e340 * _e341);
                            let _e343 = sampledColor2_;
                            let _e344 = frag_color2_;
                            color2_5 = (_e343 * _e344);
                            let _e346 = color2_5;
                            let _e348 = color2_5[3u];
                            let _e351 = color1_5;
                            let _e353 = color1_5[3u];
                            let _e357 = color0_;
                            base = (((_e346 + vec4(_e348)) * (_e351 + vec4(_e353))) * _e357);
                        } else {
                            let _e359 = sampledColor1_;
                            let _e360 = frag_color1_;
                            color1_6 = (_e359 * _e360);
                            let _e362 = sampledColor2_;
                            let _e363 = frag_color2_;
                            color2_6 = (_e362 * _e363);
                            let _e365 = color0_;
                            let _e367 = color1_6;
                            let _e370 = color2_6;
                            let _e372 = ((_e365.xyz * _e367.xyz) * _e370.xyz);
                            base[0u] = _e372.x;
                            base[1u] = _e372.y;
                            base[2u] = _e372.z;
                            let _e380 = color0_[3u];
                            let _e382 = color1_6[3u];
                            let _e385 = color2_6[3u];
                            base[3u] = ((_e380 * _e382) * _e385);
                        }
                    }
                }
            }
        }
    }
    let _e388 = base;
    param_27 = _e388.xyz;
    let _e390 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_27));
    base[0u] = _e390.x;
    base[1u] = _e390.y;
    base[2u] = _e390.z;
    if override_type_6_11 {
        let _e399 = unnamed.worldLightParams[1u];
        wetness = clamp(_e399, 0f, 1f);
        let _e403 = unnamed.worldLightParams[2u];
        frost = clamp(_e403, 0f, 1f);
        let _e405 = base;
        luminance = dot(_e405.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e408 = wetness;
        let _e410 = base;
        let _e412 = (_e410.xyz * mix(1f, 0.82f, _e408));
        base[0u] = _e412.x;
        base[1u] = _e412.y;
        base[2u] = _e412.z;
        let _e419 = base;
        let _e421 = luminance;
        let _e423 = luminance;
        let _e425 = luminance;
        let _e427 = frost;
        let _e430 = mix(_e419.xyz, vec3<f32>((_e421 * 0.88f), (_e423 * 0.94f), _e425), vec3((_e427 * 0.55f)));
        base[0u] = _e430.x;
        base[1u] = _e430.y;
        base[2u] = _e430.z;
    }
    let _e439 = unnamed.materialFactors[0u];
    if (_e439 >= 0f) {
        let _e442 = unnamed.materialBaseColor;
        let _e443 = base;
        base = (_e443 * _e442);
    }
    let _e445 = color0_;
    let _e448 = unnamed.emissionRadiance;
    let _e451 = base;
    let _e453 = (_e451.xyz + (_e445.xyz * _e448.xyz));
    base[0u] = _e453.x;
    base[1u] = _e453.y;
    base[2u] = _e453.z;
    let _e460 = wired_advanced_fog_enabled_u0028_();
    if _e460 {
        let _e461 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e461;
        if override_type_6_12 {
            let _e462 = fogAmount;
            let _e464 = base;
            let _e466 = (_e464.xyz * (1f - _e462));
            base[0u] = _e466.x;
            base[1u] = _e466.y;
            base[2u] = _e466.z;
        } else {
            if override_type_6_13 {
                let _e473 = fogAmount;
                let _e475 = base;
                base = (_e475 * (1f - _e473));
            } else {
                if override_type_6_14 {
                    let _e477 = fogAmount;
                    let _e480 = base[3u];
                    base[3u] = (_e480 * (1f - _e477));
                } else {
                    let _e483 = base;
                    let _e486 = unnamed.advancedFogColorDensity;
                    let _e488 = fogAmount;
                    let _e490 = mix(_e483.xyz, _e486.xyz, vec3(_e488));
                    base[0u] = _e490.x;
                    base[1u] = _e490.y;
                    base[2u] = _e490.z;
                }
            }
        }
    } else {
        if override_type_6_15 {
            let _e497 = base;
            let _e500 = fog[3u];
            let _e502 = (_e497.xyz * (1f - _e500));
            base[0u] = _e502.x;
            base[1u] = _e502.y;
            base[2u] = _e502.z;
        } else {
            if override_type_6_16 {
                let _e509 = base;
                let _e511 = fog[3u];
                base = (_e509 * (1f - _e511));
            } else {
                if override_type_6_17 {
                    let _e515 = base[3u];
                    let _e517 = fog[3u];
                    base[3u] = (_e515 * (1f - _e517));
                } else {
                    let _e521 = base;
                    let _e522 = fog;
                    let _e524 = unnamed.fogColor;
                    let _e527 = fog[3u];
                    base = mix(_e521, (_e522 * _e524), vec4(_e527));
                }
            }
        }
    }
    if override_type_6_18 {
        let _e531 = base[3u];
        if (_e531 == 0f) {
            discard;
        }
    } else {
        if override_type_6_19 {
            let _e533 = base;
            let _e535 = base;
            if (dot(_e533.xyz, _e535.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e539 = base;
    out_color = _e539;
    param_28 = 1f;
    let _e540 = base;
    param_29 = _e540;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_28), (&param_29));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
