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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e82 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e82 + 0.5f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e89 = fogType;
    let _e92 = fogType;
    return (((_e87 > 0.5f) && (_e89 >= 1i)) && (_e92 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e82 = wired_advanced_fog_enabled_u0028_();
    if !(_e82) {
        return 0f;
    }
    let _e85 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e85, 0.000001f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e90 + 0.5f));
    let _e93 = fogType_1;
    if (_e93 == 1i) {
        let _e97 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e97 <= 0f) {
            return 0f;
        }
        let _e99 = viewDepth;
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e99 / _e102), 0f, 1f);
    }
    let _e107 = unnamed.advancedFogColorDensity[3u];
    let _e109 = viewDepth;
    opticalDepth = (max(_e107, 0f) * _e109);
    let _e111 = fogType_1;
    if (_e111 == 2i) {
        let _e113 = opticalDepth;
        return clamp((1f - exp(-(_e113))), 0f, 1f);
    }
    let _e118 = opticalDepth;
    let _e119 = opticalDepth;
    return clamp((1f - exp(-((_e118 * _e119)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e86 = (*worldDepth);
    let _e87 = (*receiver);
    let _e88 = (*bias);
    world = select(1f, 0.88f, (_e86 < (_e87 - _e88)));
    let _e92 = world;
    let _e93 = (*shell);
    let _e94 = world;
    filtered = (_e92 + ((_e93 - _e94) * 0.35f));
    let _e98 = (*opaque);
    let _e99 = filtered;
    let _e101 = (*opaque);
    let _e102 = filtered;
    return select(_e102, _e101, (_e98 < _e99));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_357_: bool;

    let _e86 = (*receiver_1);
    let _e87 = (*bias_1);
    z = (_e86 - _e87);
    let _e89 = (*worldDepth_1);
    let _e90 = z;
    world_1 = select(1f, 0.88f, (_e89 < _e90));
    let _e93 = (*modelDepth);
    let _e94 = z;
    let _e95 = (_e93 >= _e94);
    phi_357_ = _e95;
    if !(_e95) {
        let _e97 = (*worldDepth_1);
        let _e98 = (*modelDepth);
        let _e100 = (*worldDepth_1);
        let _e101 = z;
        phi_357_ = ((_e97 > _e98) && (_e100 < _e101));
    }
    let _e105 = phi_357_;
    if _e105 {
        let _e106 = world_1;
        return _e106;
    }
    let _e107 = (*receiver_1);
    let _e108 = (*modelDepth);
    gap = ((_e107 - _e108) * 8192f);
    let _e111 = world_1;
    let _e112 = gap;
    return (_e111 * (0.48f + (0.52f * smoothstep(80f, 112f, _e112))));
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

    let _e115 = (*receiver_2);
    let _e116 = (*bias_2);
    z_1 = (_e115 - _e116);
    let _e118 = (*d00_);
    let _e119 = z_1;
    let _e121 = (*d10_);
    let _e122 = z_1;
    let _e125 = (*d01_);
    let _e126 = z_1;
    let _e129 = (*d11_);
    let _e130 = z_1;
    if ((((_e118 >= _e119) && (_e121 >= _e122)) && (_e125 >= _e126)) && (_e129 >= _e130)) {
        let _e133 = (*worldDepth_2);
        let _e134 = z_1;
        return select(1f, 0.88f, (_e133 < _e134));
    }
    let _e137 = (*worldDepth_2);
    param = _e137;
    let _e138 = (*d00_);
    param_1 = _e138;
    let _e139 = (*receiver_2);
    param_2 = _e139;
    let _e140 = (*bias_2);
    param_3 = _e140;
    let _e141 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e141;
    let _e142 = (*worldDepth_2);
    param_4 = _e142;
    let _e143 = (*d10_);
    param_5 = _e143;
    let _e144 = (*receiver_2);
    param_6 = _e144;
    let _e145 = (*bias_2);
    param_7 = _e145;
    let _e146 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e146;
    let _e147 = (*worldDepth_2);
    param_8 = _e147;
    let _e148 = (*d01_);
    param_9 = _e148;
    let _e149 = (*receiver_2);
    param_10 = _e149;
    let _e150 = (*bias_2);
    param_11 = _e150;
    let _e151 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e151;
    let _e152 = (*worldDepth_2);
    param_12 = _e152;
    let _e153 = (*d11_);
    param_13 = _e153;
    let _e154 = (*receiver_2);
    param_14 = _e154;
    let _e155 = (*bias_2);
    param_15 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e156;
    let _e157 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e157);
    let _e159 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e159);
    let _e161 = a;
    let _e162 = b;
    let _e163 = a;
    let _e165 = (*x);
    row0_ = (_e161 + ((_e162 - _e163) * _e165));
    let _e168 = c;
    let _e169 = d;
    let _e170 = c;
    let _e172 = (*x);
    row1_ = (_e168 + ((_e169 - _e170) * _e172));
    let _e175 = row0_;
    let _e176 = row1_;
    let _e177 = row0_;
    let _e179 = (*y);
    mean = (_e175 + ((_e176 - _e177) * _e179));
    let _e182 = a;
    let _e183 = a;
    let _e185 = b;
    let _e186 = b;
    let _e188 = a;
    let _e189 = a;
    let _e192 = (*x);
    sq0_ = ((_e182 * _e183) + (((_e185 * _e186) - (_e188 * _e189)) * _e192));
    let _e195 = c;
    let _e196 = c;
    let _e198 = d;
    let _e199 = d;
    let _e201 = c;
    let _e202 = c;
    let _e205 = (*x);
    sq1_ = ((_e195 * _e196) + (((_e198 * _e199) - (_e201 * _e202)) * _e205));
    let _e208 = sq0_;
    let _e209 = sq1_;
    let _e210 = sq0_;
    let _e212 = (*y);
    let _e215 = mean;
    let _e216 = mean;
    variance = ((_e208 + ((_e209 - _e210) * _e212)) - (_e215 * _e216));
    let _e219 = mean;
    let _e220 = variance;
    return (_e219 - (1.75f * _e220));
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

    let _e93 = (*q);
    let _e99 = textureLoad(shadowMap, vec2<i32>(_e93.x, _e93.y), i32(_e93.z), 0i);
    let _e100 = (*q);
    let _e101 = (_e100 + vec3<i32>(1i, 0i, 0i));
    let _e107 = textureLoad(shadowMap, vec2<i32>(_e101.x, _e101.y), i32(_e101.z), 0i);
    let _e108 = (*q);
    let _e109 = (_e108 + vec3<i32>(0i, 1i, 0i));
    let _e115 = textureLoad(shadowMap, vec2<i32>(_e109.x, _e109.y), i32(_e109.z), 0i);
    let _e116 = (*q);
    let _e117 = (_e116 + vec3<i32>(1i, 1i, 0i));
    let _e123 = textureLoad(shadowMap, vec2<i32>(_e117.x, _e117.y), i32(_e117.z), 0i);
    let _e124 = (*world_2);
    param_16 = _e124;
    param_17 = _e99.x;
    param_18 = _e107.x;
    param_19 = _e115.x;
    param_20 = _e123.x;
    let _e130 = (*f)[0u];
    param_21 = _e130;
    let _e132 = (*f)[1u];
    param_22 = _e132;
    let _e133 = (*z_2);
    param_23 = _e133;
    let _e134 = (*bias_3);
    param_24 = _e134;
    let _e135 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e135;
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
    var phi_631_: bool;
    var phi_638_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e107 = c_1;
        if (_e107 < 3i) {
            let _e109 = c_1;
            let _e112 = unnamed.cascadeMVP[_e109];
            let _e113 = (*worldPos);
            p = (_e112 * vec4<f32>(_e113.x, _e113.y, _e113.z, 1f)).xyz;
            let _e121 = p[0u];
            let _e124 = p[1u];
            let _e127 = (max(abs(_e121), abs(_e124)) >= 0.99f);
            phi_631_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_631_ = (_e130 <= 0f);
            }
            let _e133 = phi_631_;
            phi_638_ = _e133;
            if !(_e133) {
                let _e136 = p[2u];
                phi_638_ = (_e136 >= 1f);
            }
            let _e139 = phi_638_;
            if _e139 {
                continue;
            }
            let _e140 = c_1;
            (*outCascade) = _e140;
            let _e141 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e141).y;
            let _e144 = p;
            let _e148 = edge;
            texel = ((_e144.xy + vec2(1f)) * (0.5f * f32(_e148)));
            let _e152 = texel;
            let _e153 = vec2<i32>(_e152);
            let _e154 = c_1;
            let _e157 = vec3<i32>(_e153.x, _e153.y, _e154);
            let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
            world_3 = _e163.x;
            let _e165 = texel;
            let _e168 = vec2<i32>((_e165 - vec2(0.5f)));
            let _e169 = c_1;
            let _e173 = edge;
            q_1 = (vec3<i32>(_e168.x, _e168.y, _e169) + vec3<i32>(_e173, 0i, 0i));
            let _e176 = texel;
            f_1 = fract((_e176 - vec2(0.5f)));
            let _e180 = c_1;
            let _e181 = c_1;
            bias_4 = ((1.5f + (f32((_e180 * _e181)) * 2f)) / 8192f);
            let _e187 = q_1;
            param_25 = _e187;
            let _e188 = f_1;
            param_26 = _e188;
            let _e189 = world_3;
            param_27 = _e189;
            let _e191 = p[2u];
            param_28 = _e191;
            let _e192 = bias_4;
            param_29 = _e192;
            let _e193 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e193;
            let _e196 = unnamed.cascadeSplits[3u];
            if (_e196 <= 0f) {
                let _e198 = opaque_1;
                return _e198;
            }
            let _e199 = q_1;
            let _e200 = edge;
            param_30 = (_e199 + vec3<i32>(_e200, 0i, 0i));
            let _e203 = f_1;
            param_31 = _e203;
            let _e204 = world_3;
            param_32 = _e204;
            let _e206 = p[2u];
            param_33 = _e206;
            let _e207 = bias_4;
            param_34 = _e207;
            let _e208 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e208;
            let _e209 = opaque_1;
            param_35 = _e209;
            let _e210 = shell_1;
            param_36 = _e210;
            let _e211 = world_3;
            param_37 = _e211;
            let _e213 = p[2u];
            param_38 = _e213;
            let _e214 = bias_4;
            param_39 = _e214;
            let _e215 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e215;
        } else {
            break;
        }
        continuing {
            let _e216 = c_1;
            c_1 = (_e216 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e85 = (*rgb);
    let _e86 = shadowData_1;
    param_40 = _e86.xyz;
    let _e89 = shadowData_1[3u];
    param_41 = _e89;
    let _e90 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e91 = param_42;
    ignoredCascade = _e91;
    return (_e85 * _e90);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e80 = (*staticLighting);
    return (_e80 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e83 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e83) {
        let _e85 = (*rgb_1);
        return _e85;
    }
    if override_type_3_ {
        let _e86 = (*rgb_1);
        param_44 = _e86;
        let _e87 = frag_tex_coord0_1;
        param_45 = _e87;
        let _e88 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e88;
    }
    let _e89 = (*rgb_1);
    return _e89;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e82 = (*rgb_2);
    let _e85 = unnamed.worldLightParams[0u];
    boosted = (_e82 * _e85);
    let _e88 = boosted[0u];
    let _e90 = boosted[1u];
    let _e92 = boosted[2u];
    peak = max(_e88, max(_e90, _e92));
    let _e95 = peak;
    if (_e95 > 1f) {
        let _e97 = peak;
        let _e98 = boosted;
        boosted = (_e98 / vec3(_e97));
    }
    let _e101 = boosted;
    return _e101;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e83 = (*c_2);
    (*c_2) = max(_e83, vec3<f32>(0f, 0f, 0f));
    let _e85 = (*c_2);
    cutoff = (_e85 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e87 = (*c_2);
    lo = (_e87 / vec3(12.92f));
    let _e90 = (*c_2);
    hi = pow(((_e90 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e95 = hi;
    let _e96 = lo;
    let _e97 = cutoff;
    return mix(_e95, _e96, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e97));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e85 = (*role);
    let _e87 = (*role);
    let _e92 = unnamed.packed_indices[(_e85 / 4u)][(_e87 % 4u)];
    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e107 = (*uv);
    let _e108 = textureSample(wired_bindless_images[(_e92 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    c_3 = _e108;
    let _e109 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e109))) == 0i) {
        let _e114 = c_3;
        param_46 = _e114.xyz;
        let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e116.x;
        c_3[1u] = _e116.y;
        c_3[2u] = _e116.z;
    }
    let _e123 = (*slot);
    if (lightmap_slot == (_e123 + 1i)) {
        let _e126 = c_3;
        param_47 = _e126.xyz;
        let _e128 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e128.x;
        c_3[1u] = _e128.y;
        c_3[2u] = _e128.z;
    }
    let _e135 = c_3;
    return _e135;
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
    var phi_825_: bool;

    param_48 = 0u;
    let _e91 = frag_tex_coord0_1;
    param_49 = _e91;
    param_50 = 0i;
    let _e92 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_48), (&param_49), (&param_50));
    sampledColor0_ = _e92;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e97 = sampledColor0_;
    let _e98 = frag_color;
    color0_ = (_e97 * _e98);
    let _e100 = color0_;
    base = _e100;
    let _e101 = color0_;
    base = _e101;
    let _e102 = base;
    param_51 = _e102.xyz;
    let _e104 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_51));
    base[0u] = _e104.x;
    base[1u] = _e104.y;
    base[2u] = _e104.z;
    phi_825_ = override_type_3_1;
    if override_type_3_1 {
        let _e112 = unnamed.worldLightParams;
        phi_825_ = any((_e112.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e117 = phi_825_;
    if _e117 {
        let _e120 = unnamed.worldLightParams[1u];
        wetness = clamp(_e120, 0f, 1f);
        let _e124 = unnamed.worldLightParams[2u];
        frost = clamp(_e124, 0f, 1f);
        let _e126 = base;
        luminance = dot(_e126.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e129 = wetness;
        let _e131 = base;
        let _e133 = (_e131.xyz * mix(1f, 0.82f, _e129));
        base[0u] = _e133.x;
        base[1u] = _e133.y;
        base[2u] = _e133.z;
        let _e140 = base;
        let _e142 = luminance;
        let _e144 = luminance;
        let _e146 = luminance;
        let _e148 = frost;
        let _e151 = mix(_e140.xyz, vec3<f32>((_e142 * 0.88f), (_e144 * 0.94f), _e146), vec3((_e148 * 0.55f)));
        base[0u] = _e151.x;
        base[1u] = _e151.y;
        base[2u] = _e151.z;
    }
    let _e160 = unnamed.materialFactors[0u];
    if (_e160 >= 0f) {
        let _e163 = unnamed.materialBaseColor;
        let _e164 = base;
        base = (_e164 * _e163);
    }
    let _e166 = color0_;
    let _e169 = unnamed.emissionRadiance;
    let _e172 = base;
    let _e174 = (_e172.xyz + (_e166.xyz * _e169.xyz));
    base[0u] = _e174.x;
    base[1u] = _e174.y;
    base[2u] = _e174.z;
    let _e181 = wired_advanced_fog_enabled_u0028_();
    if _e181 {
        let _e182 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e182;
        let _e183 = base;
        let _e186 = unnamed.advancedFogColorDensity;
        let _e188 = fogAmount;
        let _e190 = mix(_e183.xyz, _e186.xyz, vec3(_e188));
        base[0u] = _e190.x;
        base[1u] = _e190.y;
        base[2u] = _e190.z;
    }
    if override_type_3_2 {
        let _e198 = base[3u];
        if (_e198 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e200 = base;
            let _e202 = base;
            if (dot(_e200.xyz, _e202.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e206 = base;
    out_color = _e206;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
