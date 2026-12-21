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
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_2: bool = (discard_mode == 1i);
override override_type_6_3: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e89 = (*sceneColor)[0u];
    let _e91 = (*sceneColor)[1u];
    let _e93 = (*sceneColor)[2u];
    let _e98 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e89, max(_e91, _e93)), 0f, 1f), 0f, 0f, clamp(_e98, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e89 + 0.5f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e96 = fogType;
    let _e99 = fogType;
    return (((_e94 > 0.5f) && (_e96 >= 1i)) && (_e99 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e89 = wired_advanced_fog_enabled_u0028_();
    if !(_e89) {
        return 0f;
    }
    let _e92 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e92, 0.000001f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e97 + 0.5f));
    let _e100 = fogType_1;
    if (_e100 == 1i) {
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e104 <= 0f) {
            return 0f;
        }
        let _e106 = viewDepth;
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e106 / _e109), 0f, 1f);
    }
    let _e114 = unnamed.advancedFogColorDensity[3u];
    let _e116 = viewDepth;
    opticalDepth = (max(_e114, 0f) * _e116);
    let _e118 = fogType_1;
    if (_e118 == 2i) {
        let _e120 = opticalDepth;
        return clamp((1f - exp(-(_e120))), 0f, 1f);
    }
    let _e125 = opticalDepth;
    let _e126 = opticalDepth;
    return clamp((1f - exp(-((_e125 * _e126)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e93 = (*worldDepth);
    let _e94 = (*receiver);
    let _e95 = (*bias);
    world = select(1f, 0.88f, (_e93 < (_e94 - _e95)));
    let _e99 = world;
    let _e100 = (*shell);
    let _e101 = world;
    filtered = (_e99 + ((_e100 - _e101) * 0.35f));
    let _e105 = (*opaque);
    let _e106 = filtered;
    let _e108 = (*opaque);
    let _e109 = filtered;
    return select(_e109, _e108, (_e105 < _e106));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_381_: bool;

    let _e93 = (*receiver_1);
    let _e94 = (*bias_1);
    z = (_e93 - _e94);
    let _e96 = (*worldDepth_1);
    let _e97 = z;
    world_1 = select(1f, 0.88f, (_e96 < _e97));
    let _e100 = (*modelDepth);
    let _e101 = z;
    let _e102 = (_e100 >= _e101);
    phi_381_ = _e102;
    if !(_e102) {
        let _e104 = (*worldDepth_1);
        let _e105 = (*modelDepth);
        let _e107 = (*worldDepth_1);
        let _e108 = z;
        phi_381_ = ((_e104 > _e105) && (_e107 < _e108));
    }
    let _e112 = phi_381_;
    if _e112 {
        let _e113 = world_1;
        return _e113;
    }
    let _e114 = (*receiver_1);
    let _e115 = (*modelDepth);
    gap = ((_e114 - _e115) * 8192f);
    let _e118 = world_1;
    let _e119 = gap;
    return (_e118 * (0.48f + (0.52f * smoothstep(80f, 112f, _e119))));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_2: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var a: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var b: f32;
    var param_4: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var c: f32;
    var param_8: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: f32;
    var d: f32;
    var param_12: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: f32;
    var row0_: f32;
    var row1_: f32;
    var mean: f32;
    var sq0_: f32;
    var sq1_: f32;
    var variance: f32;

    let _e122 = (*receiver_2);
    let _e123 = (*bias_2);
    z_1 = (_e122 - _e123);
    let _e125 = (*d00_);
    let _e126 = z_1;
    let _e128 = (*d10_);
    let _e129 = z_1;
    let _e132 = (*d01_);
    let _e133 = z_1;
    let _e136 = (*d11_);
    let _e137 = z_1;
    if ((((_e125 >= _e126) && (_e128 >= _e129)) && (_e132 >= _e133)) && (_e136 >= _e137)) {
        let _e140 = (*worldDepth_2);
        let _e141 = z_1;
        return select(1f, 0.88f, (_e140 < _e141));
    }
    let _e144 = (*worldDepth_2);
    param = _e144;
    let _e145 = (*d00_);
    param_1 = _e145;
    let _e146 = (*receiver_2);
    param_2 = _e146;
    let _e147 = (*bias_2);
    param_3 = _e147;
    let _e148 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e148;
    let _e149 = (*worldDepth_2);
    param_4 = _e149;
    let _e150 = (*d10_);
    param_5 = _e150;
    let _e151 = (*receiver_2);
    param_6 = _e151;
    let _e152 = (*bias_2);
    param_7 = _e152;
    let _e153 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e153;
    let _e154 = (*worldDepth_2);
    param_8 = _e154;
    let _e155 = (*d01_);
    param_9 = _e155;
    let _e156 = (*receiver_2);
    param_10 = _e156;
    let _e157 = (*bias_2);
    param_11 = _e157;
    let _e158 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e158;
    let _e159 = (*worldDepth_2);
    param_12 = _e159;
    let _e160 = (*d11_);
    param_13 = _e160;
    let _e161 = (*receiver_2);
    param_14 = _e161;
    let _e162 = (*bias_2);
    param_15 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e163;
    let _e164 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e164);
    let _e166 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e166);
    let _e168 = a;
    let _e169 = b;
    let _e170 = a;
    let _e172 = (*x);
    row0_ = (_e168 + ((_e169 - _e170) * _e172));
    let _e175 = c;
    let _e176 = d;
    let _e177 = c;
    let _e179 = (*x);
    row1_ = (_e175 + ((_e176 - _e177) * _e179));
    let _e182 = row0_;
    let _e183 = row1_;
    let _e184 = row0_;
    let _e186 = (*y);
    mean = (_e182 + ((_e183 - _e184) * _e186));
    let _e189 = a;
    let _e190 = a;
    let _e192 = b;
    let _e193 = b;
    let _e195 = a;
    let _e196 = a;
    let _e199 = (*x);
    sq0_ = ((_e189 * _e190) + (((_e192 * _e193) - (_e195 * _e196)) * _e199));
    let _e202 = c;
    let _e203 = c;
    let _e205 = d;
    let _e206 = d;
    let _e208 = c;
    let _e209 = c;
    let _e212 = (*x);
    sq1_ = ((_e202 * _e203) + (((_e205 * _e206) - (_e208 * _e209)) * _e212));
    let _e215 = sq0_;
    let _e216 = sq1_;
    let _e217 = sq0_;
    let _e219 = (*y);
    let _e222 = mean;
    let _e223 = mean;
    variance = ((_e215 + ((_e216 - _e217) * _e219)) - (_e222 * _e223));
    let _e226 = mean;
    let _e227 = variance;
    return (_e226 - (1.75f * _e227));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world_2: ptr<function, f32>, z_2: ptr<function, f32>, bias_3: ptr<function, f32>) -> f32 {
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

    let _e100 = (*q);
    let _e106 = textureLoad(shadowMap, vec2<i32>(_e100.x, _e100.y), i32(_e100.z), 0i);
    let _e107 = (*q);
    let _e108 = (_e107 + vec3<i32>(1i, 0i, 0i));
    let _e114 = textureLoad(shadowMap, vec2<i32>(_e108.x, _e108.y), i32(_e108.z), 0i);
    let _e115 = (*q);
    let _e116 = (_e115 + vec3<i32>(0i, 1i, 0i));
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*q);
    let _e124 = (_e123 + vec3<i32>(1i, 1i, 0i));
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*world_2);
    param_16 = _e131;
    param_17 = _e106.x;
    param_18 = _e114.x;
    param_19 = _e122.x;
    param_20 = _e130.x;
    let _e137 = (*f)[0u];
    param_21 = _e137;
    let _e139 = (*f)[1u];
    param_22 = _e139;
    let _e140 = (*z_2);
    param_23 = _e140;
    let _e141 = (*bias_3);
    param_24 = _e141;
    let _e142 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e142;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_1: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_3: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_4: f32;
    var opaque_1: f32;
    var param_25: vec3<i32>;
    var param_26: vec2<f32>;
    var param_27: f32;
    var param_28: f32;
    var param_29: f32;
    var shell_1: f32;
    var param_30: vec3<i32>;
    var param_31: vec2<f32>;
    var param_32: f32;
    var param_33: f32;
    var param_34: f32;
    var param_35: f32;
    var param_36: f32;
    var param_37: f32;
    var param_38: f32;
    var param_39: f32;
    var phi_655_: bool;
    var phi_662_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e114 = c_1;
        if (_e114 < 3i) {
            let _e116 = c_1;
            let _e119 = unnamed.cascadeMVP[_e116];
            let _e120 = (*worldPos);
            p = (_e119 * vec4<f32>(_e120.x, _e120.y, _e120.z, 1f)).xyz;
            let _e128 = p[0u];
            let _e131 = p[1u];
            let _e134 = (max(abs(_e128), abs(_e131)) >= 0.99f);
            phi_655_ = _e134;
            if !(_e134) {
                let _e137 = p[2u];
                phi_655_ = (_e137 <= 0f);
            }
            let _e140 = phi_655_;
            phi_662_ = _e140;
            if !(_e140) {
                let _e143 = p[2u];
                phi_662_ = (_e143 >= 1f);
            }
            let _e146 = phi_662_;
            if _e146 {
                continue;
            }
            let _e147 = c_1;
            (*outCascade) = _e147;
            let _e148 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e148).y;
            let _e151 = p;
            let _e155 = edge;
            texel = ((_e151.xy + vec2(1f)) * (0.5f * f32(_e155)));
            let _e159 = texel;
            let _e160 = vec2<i32>(_e159);
            let _e161 = c_1;
            let _e164 = vec3<i32>(_e160.x, _e160.y, _e161);
            let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
            world_3 = _e170.x;
            let _e172 = texel;
            let _e175 = vec2<i32>((_e172 - vec2(0.5f)));
            let _e176 = c_1;
            let _e180 = edge;
            q_1 = (vec3<i32>(_e175.x, _e175.y, _e176) + vec3<i32>(_e180, 0i, 0i));
            let _e183 = texel;
            f_1 = fract((_e183 - vec2(0.5f)));
            let _e187 = c_1;
            let _e188 = c_1;
            bias_4 = ((1.5f + (f32((_e187 * _e188)) * 2f)) / 8192f);
            let _e194 = q_1;
            param_25 = _e194;
            let _e195 = f_1;
            param_26 = _e195;
            let _e196 = world_3;
            param_27 = _e196;
            let _e198 = p[2u];
            param_28 = _e198;
            let _e199 = bias_4;
            param_29 = _e199;
            let _e200 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e200;
            let _e203 = unnamed.cascadeSplits[3u];
            if (_e203 <= 0f) {
                let _e205 = opaque_1;
                return _e205;
            }
            let _e206 = q_1;
            let _e207 = edge;
            param_30 = (_e206 + vec3<i32>(_e207, 0i, 0i));
            let _e210 = f_1;
            param_31 = _e210;
            let _e211 = world_3;
            param_32 = _e211;
            let _e213 = p[2u];
            param_33 = _e213;
            let _e214 = bias_4;
            param_34 = _e214;
            let _e215 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e215;
            let _e216 = opaque_1;
            param_35 = _e216;
            let _e217 = shell_1;
            param_36 = _e217;
            let _e218 = world_3;
            param_37 = _e218;
            let _e220 = p[2u];
            param_38 = _e220;
            let _e221 = bias_4;
            param_39 = _e221;
            let _e222 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e222;
        } else {
            break;
        }
        continuing {
            let _e223 = c_1;
            c_1 = (_e223 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e92 = (*rgb);
    let _e93 = shadowData_1;
    param_40 = _e93.xyz;
    let _e96 = shadowData_1[3u];
    param_41 = _e96;
    let _e97 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e98 = param_42;
    ignoredCascade = _e98;
    return (_e92 * _e97);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e87 = (*staticLighting);
    return (_e87 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e90 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e90) {
        let _e92 = (*rgb_1);
        return _e92;
    }
    if override_type_6_ {
        let _e93 = (*rgb_1);
        param_44 = _e93;
        let _e94 = frag_tex_coord0_1;
        param_45 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e95;
    }
    let _e96 = (*rgb_1);
    return _e96;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e89 = (*rgb_2);
    let _e92 = unnamed.worldLightParams[0u];
    boosted = (_e89 * _e92);
    let _e95 = boosted[0u];
    let _e97 = boosted[1u];
    let _e99 = boosted[2u];
    peak = max(_e95, max(_e97, _e99));
    let _e102 = peak;
    if (_e102 > 1f) {
        let _e104 = peak;
        let _e105 = boosted;
        boosted = (_e105 / vec3(_e104));
    }
    let _e108 = boosted;
    return _e108;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e90 = (*c_2);
    (*c_2) = max(_e90, vec3<f32>(0f, 0f, 0f));
    let _e92 = (*c_2);
    cutoff = (_e92 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e94 = (*c_2);
    lo = (_e94 / vec3(12.92f));
    let _e97 = (*c_2);
    hi = pow(((_e97 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e102 = hi;
    let _e103 = lo;
    let _e104 = cutoff;
    return mix(_e102, _e103, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e104));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e114 = (*uv);
    let _e115 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e109 >> bitcast<u32>(12i)) & 255u)], _e114);
    c_3 = _e115;
    let _e116 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e116))) == 0i) {
        let _e121 = c_3;
        param_46 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e123.x;
        c_3[1u] = _e123.y;
        c_3[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_3;
        param_47 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e135.x;
        c_3[1u] = _e135.y;
        c_3[2u] = _e135.z;
    }
    let _e142 = c_3;
    return _e142;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_48: u32;
    var param_49: vec2<f32>;
    var param_50: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_51: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_52: f32;
    var param_53: vec4<f32>;
    var phi_849_: bool;

    param_48 = 0u;
    let _e100 = frag_tex_coord0_1;
    param_49 = _e100;
    param_50 = 0i;
    let _e101 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_48), (&param_49), (&param_50));
    sampledColor0_ = _e101;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e106 = sampledColor0_;
    let _e107 = frag_color;
    color0_ = (_e106 * _e107);
    let _e109 = color0_;
    base = _e109;
    let _e110 = color0_;
    base = _e110;
    let _e111 = base;
    param_51 = _e111.xyz;
    let _e113 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_51));
    base[0u] = _e113.x;
    base[1u] = _e113.y;
    base[2u] = _e113.z;
    phi_849_ = override_type_6_1;
    if override_type_6_1 {
        let _e121 = unnamed.worldLightParams;
        phi_849_ = any((_e121.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e126 = phi_849_;
    if _e126 {
        let _e129 = unnamed.worldLightParams[1u];
        wetness = clamp(_e129, 0f, 1f);
        let _e133 = unnamed.worldLightParams[2u];
        frost = clamp(_e133, 0f, 1f);
        let _e135 = base;
        luminance = dot(_e135.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e138 = wetness;
        let _e140 = base;
        let _e142 = (_e140.xyz * mix(1f, 0.82f, _e138));
        base[0u] = _e142.x;
        base[1u] = _e142.y;
        base[2u] = _e142.z;
        let _e149 = base;
        let _e151 = luminance;
        let _e153 = luminance;
        let _e155 = luminance;
        let _e157 = frost;
        let _e160 = mix(_e149.xyz, vec3<f32>((_e151 * 0.88f), (_e153 * 0.94f), _e155), vec3((_e157 * 0.55f)));
        base[0u] = _e160.x;
        base[1u] = _e160.y;
        base[2u] = _e160.z;
    }
    let _e169 = unnamed.materialFactors[0u];
    if (_e169 >= 0f) {
        let _e172 = unnamed.materialBaseColor;
        let _e173 = base;
        base = (_e173 * _e172);
    }
    let _e175 = color0_;
    let _e178 = unnamed.emissionRadiance;
    let _e181 = base;
    let _e183 = (_e181.xyz + (_e175.xyz * _e178.xyz));
    base[0u] = _e183.x;
    base[1u] = _e183.y;
    base[2u] = _e183.z;
    let _e190 = wired_advanced_fog_enabled_u0028_();
    if _e190 {
        let _e191 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e191;
        let _e192 = base;
        let _e195 = unnamed.advancedFogColorDensity;
        let _e197 = fogAmount;
        let _e199 = mix(_e192.xyz, _e195.xyz, vec3(_e197));
        base[0u] = _e199.x;
        base[1u] = _e199.y;
        base[2u] = _e199.z;
    }
    if override_type_6_2 {
        let _e207 = base[3u];
        if (_e207 == 0f) {
            discard;
        }
    } else {
        if override_type_6_3 {
            let _e209 = base;
            let _e211 = base;
            if (dot(_e209.xyz, _e211.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e215 = base;
    out_color = _e215;
    param_52 = 1f;
    let _e216 = base;
    param_53 = _e216;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_52), (&param_53));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
