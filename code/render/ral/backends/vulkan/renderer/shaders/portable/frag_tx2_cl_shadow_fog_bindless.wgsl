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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot == 2i);
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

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

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e103 + 0.5f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e110 = fogType;
    let _e113 = fogType;
    return (((_e108 > 0.5f) && (_e110 >= 1i)) && (_e113 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e103 = wired_advanced_fog_enabled_u0028_();
    if !(_e103) {
        return 0f;
    }
    let _e106 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e106, 0.000001f));
    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e111 + 0.5f));
    let _e114 = fogType_1;
    if (_e114 == 1i) {
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e118 <= 0f) {
            return 0f;
        }
        let _e120 = viewDepth;
        let _e123 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e120 / _e123), 0f, 1f);
    }
    let _e128 = unnamed.advancedFogColorDensity[3u];
    let _e130 = viewDepth;
    opticalDepth = (max(_e128, 0f) * _e130);
    let _e132 = fogType_1;
    if (_e132 == 2i) {
        let _e134 = opticalDepth;
        return clamp((1f - exp(-(_e134))), 0f, 1f);
    }
    let _e139 = opticalDepth;
    let _e140 = opticalDepth;
    return clamp((1f - exp(-((_e139 * _e140)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e107 = (*receiver);
    let _e108 = (*bias);
    z = (_e107 - _e108);
    let _e110 = (*worldDepth);
    let _e111 = z;
    world = select(1f, 0.88f, (_e110 < _e111));
    let _e114 = (*modelDepth);
    let _e115 = z;
    let _e116 = (_e114 >= _e115);
    phi_319_ = _e116;
    if !(_e116) {
        let _e118 = (*worldDepth);
        let _e119 = (*modelDepth);
        let _e121 = (*worldDepth);
        let _e122 = z;
        phi_319_ = ((_e118 > _e119) && (_e121 < _e122));
    }
    let _e126 = phi_319_;
    if _e126 {
        let _e127 = world;
        return _e127;
    }
    let _e128 = (*receiver);
    let _e129 = (*modelDepth);
    gap = ((_e128 - _e129) * 8192f);
    let _e132 = world;
    let _e133 = gap;
    return (_e132 * (0.48f + (0.52f * smoothstep(80f, 112f, _e133))));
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
    var phi_378_: bool;
    var phi_385_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e112 = c;
        if (_e112 < 3i) {
            let _e114 = c;
            let _e117 = unnamed.cascadeMVP[_e114];
            let _e118 = (*worldPos);
            p = (_e117 * vec4<f32>(_e118.x, _e118.y, _e118.z, 1f)).xyz;
            let _e126 = p[0u];
            let _e129 = p[1u];
            let _e132 = (max(abs(_e126), abs(_e129)) >= 0.99f);
            phi_378_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_378_ = (_e135 <= 0f);
            }
            let _e138 = phi_378_;
            phi_385_ = _e138;
            if !(_e138) {
                let _e141 = p[2u];
                phi_385_ = (_e141 >= 1f);
            }
            let _e144 = phi_385_;
            if _e144 {
                continue;
            }
            let _e145 = c;
            (*outCascade) = _e145;
            let _e146 = p;
            let _e151 = vec2<i32>(((_e146.xy * 128f) + vec2(128f)));
            let _e152 = c;
            xy = vec3<i32>(_e151.x, _e151.y, _e152);
            let _e156 = xy;
            let _e162 = textureLoad(shadowMap, vec2<i32>(_e156.x, _e156.y), i32(_e156.z), 0i);
            world_1 = _e162.x;
            let _e164 = xy;
            let _e165 = (_e164 + vec3<i32>(256i, 0i, 0i));
            let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
            model = _e171.x;
            let _e173 = c;
            let _e174 = c;
            let _e180 = world_1;
            param = _e180;
            let _e181 = model;
            param_1 = _e181;
            let _e183 = p[2u];
            param_2 = _e183;
            param_3 = ((1.5f + (f32((_e173 * _e174)) * 2f)) / 8192f);
            let _e184 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e184;
        } else {
            break;
        }
        continuing {
            let _e185 = c;
            c = (_e185 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e106 = (*rgb);
    let _e107 = shadowData_1;
    param_4 = _e107.xyz;
    let _e110 = shadowData_1[3u];
    param_5 = _e110;
    let _e111 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e112 = param_6;
    ignoredCascade = _e112;
    return (_e106 * _e111);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_3_ {
        let _e107 = (*rgb_1);
        param_7 = _e107;
        let _e108 = frag_tex_coord0_1;
        param_8 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e109;
    }
    if override_type_3_1 {
        let _e110 = (*rgb_1);
        param_9 = _e110;
        let _e111 = frag_tex_coord1_1;
        param_10 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e112;
    }
    if override_type_3_2 {
        let _e113 = (*rgb_1);
        param_11 = _e113;
        let _e114 = frag_tex_coord2_1;
        param_12 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e115;
    }
    let _e116 = (*rgb_1);
    return _e116;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e103 = (*rgb_2);
    let _e106 = unnamed.worldLightParams[0u];
    boosted = (_e103 * _e106);
    let _e109 = boosted[0u];
    let _e111 = boosted[1u];
    let _e113 = boosted[2u];
    peak = max(_e109, max(_e111, _e113));
    let _e116 = peak;
    if (_e116 > 1f) {
        let _e118 = peak;
        let _e119 = boosted;
        boosted = (_e119 / vec3(_e118));
    }
    let _e122 = boosted;
    return _e122;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e104 = (*c_1);
    (*c_1) = max(_e104, vec3<f32>(0f, 0f, 0f));
    let _e106 = (*c_1);
    cutoff = (_e106 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e108 = (*c_1);
    lo = (_e108 / vec3(12.92f));
    let _e111 = (*c_1);
    hi = pow(((_e111 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e116 = hi;
    let _e117 = lo;
    let _e118 = cutoff;
    return mix(_e116, _e117, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e118));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e116 = (*role);
    let _e118 = (*role);
    let _e123 = unnamed.packed_indices[(_e116 / 4u)][(_e118 % 4u)];
    let _e128 = (*uv);
    let _e129 = textureSample(wired_bindless_images[(_e113 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    c_2 = _e129;
    let _e130 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e130))) == 0i) {
        let _e135 = c_2;
        param_13 = _e135.xyz;
        let _e137 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = (*slot);
    if (lightmap_slot == (_e144 + 1i)) {
        let _e147 = c_2;
        param_14 = _e147.xyz;
        let _e149 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e149.x;
        c_2[1u] = _e149.y;
        c_2[2u] = _e149.z;
    }
    let _e156 = c_2;
    return _e156;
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

    let _e143 = unnamed.packed_indices[0i][3u];
    let _e149 = unnamed.packed_indices[0i][3u];
    let _e154 = fog_tex_coord_1;
    let _e155 = textureSample(wired_bindless_images[(_e143 & 4095u)], wired_bindless_samplers[((_e149 >> bitcast<u32>(12i)) & 255u)], _e154);
    fog = _e155;
    let _e156 = frag_color0In_1;
    param_15 = _e156.xyz;
    let _e158 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e160 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e158.x, _e158.y, _e158.z, _e160);
    let _e165 = frag_color1In_1;
    param_16 = _e165.xyz;
    let _e167 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e169 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e167.x, _e167.y, _e167.z, _e169);
    let _e174 = frag_color2In_1;
    param_17 = _e174.xyz;
    let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e178 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e176.x, _e176.y, _e176.z, _e178);
    param_18 = 0u;
    let _e183 = frag_tex_coord0_1;
    param_19 = _e183;
    param_20 = 0i;
    let _e184 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e184;
    param_21 = 1u;
    let _e185 = frag_tex_coord1_1;
    param_22 = _e185;
    param_23 = 1i;
    let _e186 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e186;
    param_24 = 2u;
    let _e187 = frag_tex_coord2_1;
    param_25 = _e187;
    param_26 = 2i;
    let _e188 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor2_ = _e188;
    let _e189 = sampledColor0_;
    let _e190 = frag_color0_;
    color0_ = (_e189 * _e190);
    if override_type_3_5 {
        let _e192 = sampledColor1_;
        let _e193 = frag_color1_;
        color1_ = (_e192 * _e193);
        let _e195 = sampledColor2_;
        let _e196 = frag_color2_;
        color2_ = (_e195 * _e196);
        let _e198 = color0_;
        let _e200 = color1_;
        let _e203 = color2_;
        let _e205 = ((_e198.xyz + _e200.xyz) + _e203.xyz);
        let _e207 = color0_[3u];
        let _e209 = color1_[3u];
        let _e212 = color2_[3u];
        base = vec4<f32>(_e205.x, _e205.y, _e205.z, ((_e207 * _e209) * _e212));
    } else {
        if override_type_3_6 {
            let _e218 = sampledColor1_;
            let _e219 = frag_color1_;
            color1_1 = (_e218 * _e219);
            let _e221 = sampledColor2_;
            let _e222 = frag_color2_;
            color2_1 = (_e221 * _e222);
            let _e225 = color0_[3u];
            let _e226 = color0_;
            color0_ = (_e226 * _e225);
            let _e229 = color1_1[3u];
            let _e230 = color1_1;
            color1_1 = (_e230 * _e229);
            let _e233 = color2_1[3u];
            let _e234 = color2_1;
            color2_1 = (_e234 * _e233);
            let _e236 = color0_;
            let _e238 = color1_1;
            let _e241 = color2_1;
            let _e243 = ((_e236.xyz + _e238.xyz) + _e241.xyz);
            let _e245 = color0_[3u];
            let _e247 = color1_1[3u];
            let _e250 = color2_1[3u];
            base = vec4<f32>(_e243.x, _e243.y, _e243.z, ((_e245 * _e247) * _e250));
        } else {
            if override_type_3_7 {
                let _e256 = sampledColor1_;
                let _e257 = frag_color1_;
                color1_2 = (_e256 * _e257);
                let _e259 = sampledColor2_;
                let _e260 = frag_color2_;
                color2_2 = (_e259 * _e260);
                let _e263 = color0_[3u];
                let _e265 = color0_;
                color0_ = (_e265 * (1f - _e263));
                let _e268 = color1_2[3u];
                let _e270 = color1_2;
                color1_2 = (_e270 * (1f - _e268));
                let _e273 = color2_2[3u];
                let _e275 = color2_2;
                color2_2 = (_e275 * (1f - _e273));
                let _e277 = color0_;
                let _e279 = color1_2;
                let _e282 = color2_2;
                let _e284 = ((_e277.xyz + _e279.xyz) + _e282.xyz);
                let _e286 = color0_[3u];
                let _e288 = color1_2[3u];
                let _e291 = color2_2[3u];
                base = vec4<f32>(_e284.x, _e284.y, _e284.z, ((_e286 * _e288) * _e291));
            } else {
                if override_type_3_8 {
                    let _e297 = sampledColor1_;
                    let _e298 = frag_color1_;
                    color1_3 = (_e297 * _e298);
                    let _e300 = sampledColor2_;
                    let _e301 = frag_color2_;
                    color2_3 = (_e300 * _e301);
                    let _e303 = color0_;
                    let _e304 = color1_3;
                    let _e306 = color1_3[3u];
                    let _e309 = color2_3;
                    let _e311 = color2_3[3u];
                    base = mix(mix(_e303, _e304, vec4(_e306)), _e309, vec4(_e311));
                } else {
                    if override_type_3_9 {
                        let _e314 = sampledColor1_;
                        let _e315 = frag_color1_;
                        color1_4 = (_e314 * _e315);
                        let _e317 = sampledColor2_;
                        let _e318 = frag_color2_;
                        color2_4 = (_e317 * _e318);
                        let _e320 = color2_4;
                        let _e321 = color1_4;
                        let _e322 = color0_;
                        let _e324 = color1_4[3u];
                        let _e328 = color2_4[3u];
                        base = mix(_e320, mix(_e321, _e322, vec4(_e324)), vec4(_e328));
                    } else {
                        if override_type_3_10 {
                            let _e331 = sampledColor1_;
                            let _e332 = frag_color1_;
                            color1_5 = (_e331 * _e332);
                            let _e334 = sampledColor2_;
                            let _e335 = frag_color2_;
                            color2_5 = (_e334 * _e335);
                            let _e337 = color2_5;
                            let _e339 = color2_5[3u];
                            let _e342 = color1_5;
                            let _e344 = color1_5[3u];
                            let _e348 = color0_;
                            base = (((_e337 + vec4(_e339)) * (_e342 + vec4(_e344))) * _e348);
                        } else {
                            let _e350 = sampledColor1_;
                            let _e351 = frag_color1_;
                            color1_6 = (_e350 * _e351);
                            let _e353 = sampledColor2_;
                            let _e354 = frag_color2_;
                            color2_6 = (_e353 * _e354);
                            let _e356 = color0_;
                            let _e358 = color1_6;
                            let _e361 = color2_6;
                            let _e363 = ((_e356.xyz * _e358.xyz) * _e361.xyz);
                            base[0u] = _e363.x;
                            base[1u] = _e363.y;
                            base[2u] = _e363.z;
                            let _e371 = color0_[3u];
                            let _e373 = color1_6[3u];
                            let _e376 = color2_6[3u];
                            base[3u] = ((_e371 * _e373) * _e376);
                        }
                    }
                }
            }
        }
    }
    let _e379 = base;
    param_27 = _e379.xyz;
    let _e381 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_27));
    base[0u] = _e381.x;
    base[1u] = _e381.y;
    base[2u] = _e381.z;
    if override_type_3_11 {
        let _e390 = unnamed.worldLightParams[1u];
        wetness = clamp(_e390, 0f, 1f);
        let _e394 = unnamed.worldLightParams[2u];
        frost = clamp(_e394, 0f, 1f);
        let _e396 = base;
        luminance = dot(_e396.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e399 = wetness;
        let _e401 = base;
        let _e403 = (_e401.xyz * mix(1f, 0.82f, _e399));
        base[0u] = _e403.x;
        base[1u] = _e403.y;
        base[2u] = _e403.z;
        let _e410 = base;
        let _e412 = luminance;
        let _e414 = luminance;
        let _e416 = luminance;
        let _e418 = frost;
        let _e421 = mix(_e410.xyz, vec3<f32>((_e412 * 0.88f), (_e414 * 0.94f), _e416), vec3((_e418 * 0.55f)));
        base[0u] = _e421.x;
        base[1u] = _e421.y;
        base[2u] = _e421.z;
    }
    let _e430 = unnamed.materialFactors[0u];
    if (_e430 >= 0f) {
        let _e433 = unnamed.materialBaseColor;
        let _e434 = base;
        base = (_e434 * _e433);
    }
    let _e436 = color0_;
    let _e439 = unnamed.emissionRadiance;
    let _e442 = base;
    let _e444 = (_e442.xyz + (_e436.xyz * _e439.xyz));
    base[0u] = _e444.x;
    base[1u] = _e444.y;
    base[2u] = _e444.z;
    let _e451 = wired_advanced_fog_enabled_u0028_();
    if _e451 {
        let _e452 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e452;
        if override_type_3_12 {
            let _e453 = fogAmount;
            let _e455 = base;
            let _e457 = (_e455.xyz * (1f - _e453));
            base[0u] = _e457.x;
            base[1u] = _e457.y;
            base[2u] = _e457.z;
        } else {
            if override_type_3_13 {
                let _e464 = fogAmount;
                let _e466 = base;
                base = (_e466 * (1f - _e464));
            } else {
                if override_type_3_14 {
                    let _e468 = fogAmount;
                    let _e471 = base[3u];
                    base[3u] = (_e471 * (1f - _e468));
                } else {
                    let _e474 = base;
                    let _e477 = unnamed.advancedFogColorDensity;
                    let _e479 = fogAmount;
                    let _e481 = mix(_e474.xyz, _e477.xyz, vec3(_e479));
                    base[0u] = _e481.x;
                    base[1u] = _e481.y;
                    base[2u] = _e481.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e488 = base;
            let _e491 = fog[3u];
            let _e493 = (_e488.xyz * (1f - _e491));
            base[0u] = _e493.x;
            base[1u] = _e493.y;
            base[2u] = _e493.z;
        } else {
            if override_type_3_16 {
                let _e500 = base;
                let _e502 = fog[3u];
                base = (_e500 * (1f - _e502));
            } else {
                if override_type_3_17 {
                    let _e506 = base[3u];
                    let _e508 = fog[3u];
                    base[3u] = (_e506 * (1f - _e508));
                } else {
                    let _e512 = base;
                    let _e513 = fog;
                    let _e515 = unnamed.fogColor;
                    let _e518 = fog[3u];
                    base = mix(_e512, (_e513 * _e515), vec4(_e518));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e522 = base[3u];
        if (_e522 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e524 = base;
            let _e526 = base;
            if (dot(_e524.xyz, _e526.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e530 = base;
    out_color = _e530;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e19 = out_color;
    return _e19;
}
