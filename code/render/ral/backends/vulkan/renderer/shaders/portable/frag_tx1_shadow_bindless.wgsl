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
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e86 + 0.5f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e93 = fogType;
    let _e96 = fogType;
    return (((_e91 > 0.5f) && (_e93 >= 1i)) && (_e96 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e86 = wired_advanced_fog_enabled_u0028_();
    if !(_e86) {
        return 0f;
    }
    let _e89 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e89, 0.000001f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e94 + 0.5f));
    let _e97 = fogType_1;
    if (_e97 == 1i) {
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e101 <= 0f) {
            return 0f;
        }
        let _e103 = viewDepth;
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e103 / _e106), 0f, 1f);
    }
    let _e111 = unnamed.advancedFogColorDensity[3u];
    let _e113 = viewDepth;
    opticalDepth = (max(_e111, 0f) * _e113);
    let _e115 = fogType_1;
    if (_e115 == 2i) {
        let _e117 = opticalDepth;
        return clamp((1f - exp(-(_e117))), 0f, 1f);
    }
    let _e122 = opticalDepth;
    let _e123 = opticalDepth;
    return clamp((1f - exp(-((_e122 * _e123)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e90 = (*worldDepth);
    let _e91 = (*receiver);
    let _e92 = (*bias);
    world = select(1f, 0.88f, (_e90 < (_e91 - _e92)));
    let _e96 = world;
    let _e97 = (*shell);
    let _e98 = world;
    filtered = (_e96 + ((_e97 - _e98) * 0.35f));
    let _e102 = (*opaque);
    let _e103 = filtered;
    let _e105 = (*opaque);
    let _e106 = filtered;
    return select(_e106, _e105, (_e102 < _e103));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_357_: bool;

    let _e90 = (*receiver_1);
    let _e91 = (*bias_1);
    z = (_e90 - _e91);
    let _e93 = (*worldDepth_1);
    let _e94 = z;
    world_1 = select(1f, 0.88f, (_e93 < _e94));
    let _e97 = (*modelDepth);
    let _e98 = z;
    let _e99 = (_e97 >= _e98);
    phi_357_ = _e99;
    if !(_e99) {
        let _e101 = (*worldDepth_1);
        let _e102 = (*modelDepth);
        let _e104 = (*worldDepth_1);
        let _e105 = z;
        phi_357_ = ((_e101 > _e102) && (_e104 < _e105));
    }
    let _e109 = phi_357_;
    if _e109 {
        let _e110 = world_1;
        return _e110;
    }
    let _e111 = (*receiver_1);
    let _e112 = (*modelDepth);
    gap = ((_e111 - _e112) * 8192f);
    let _e115 = world_1;
    let _e116 = gap;
    return (_e115 * (0.48f + (0.52f * smoothstep(80f, 112f, _e116))));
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

    let _e119 = (*receiver_2);
    let _e120 = (*bias_2);
    z_1 = (_e119 - _e120);
    let _e122 = (*d00_);
    let _e123 = z_1;
    let _e125 = (*d10_);
    let _e126 = z_1;
    let _e129 = (*d01_);
    let _e130 = z_1;
    let _e133 = (*d11_);
    let _e134 = z_1;
    if ((((_e122 >= _e123) && (_e125 >= _e126)) && (_e129 >= _e130)) && (_e133 >= _e134)) {
        let _e137 = (*worldDepth_2);
        let _e138 = z_1;
        return select(1f, 0.88f, (_e137 < _e138));
    }
    let _e141 = (*worldDepth_2);
    param = _e141;
    let _e142 = (*d00_);
    param_1 = _e142;
    let _e143 = (*receiver_2);
    param_2 = _e143;
    let _e144 = (*bias_2);
    param_3 = _e144;
    let _e145 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e145;
    let _e146 = (*worldDepth_2);
    param_4 = _e146;
    let _e147 = (*d10_);
    param_5 = _e147;
    let _e148 = (*receiver_2);
    param_6 = _e148;
    let _e149 = (*bias_2);
    param_7 = _e149;
    let _e150 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e150;
    let _e151 = (*worldDepth_2);
    param_8 = _e151;
    let _e152 = (*d01_);
    param_9 = _e152;
    let _e153 = (*receiver_2);
    param_10 = _e153;
    let _e154 = (*bias_2);
    param_11 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e155;
    let _e156 = (*worldDepth_2);
    param_12 = _e156;
    let _e157 = (*d11_);
    param_13 = _e157;
    let _e158 = (*receiver_2);
    param_14 = _e158;
    let _e159 = (*bias_2);
    param_15 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e160;
    let _e161 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e161);
    let _e163 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e163);
    let _e165 = a;
    let _e166 = b;
    let _e167 = a;
    let _e169 = (*x);
    row0_ = (_e165 + ((_e166 - _e167) * _e169));
    let _e172 = c;
    let _e173 = d;
    let _e174 = c;
    let _e176 = (*x);
    row1_ = (_e172 + ((_e173 - _e174) * _e176));
    let _e179 = row0_;
    let _e180 = row1_;
    let _e181 = row0_;
    let _e183 = (*y);
    mean = (_e179 + ((_e180 - _e181) * _e183));
    let _e186 = a;
    let _e187 = a;
    let _e189 = b;
    let _e190 = b;
    let _e192 = a;
    let _e193 = a;
    let _e196 = (*x);
    sq0_ = ((_e186 * _e187) + (((_e189 * _e190) - (_e192 * _e193)) * _e196));
    let _e199 = c;
    let _e200 = c;
    let _e202 = d;
    let _e203 = d;
    let _e205 = c;
    let _e206 = c;
    let _e209 = (*x);
    sq1_ = ((_e199 * _e200) + (((_e202 * _e203) - (_e205 * _e206)) * _e209));
    let _e212 = sq0_;
    let _e213 = sq1_;
    let _e214 = sq0_;
    let _e216 = (*y);
    let _e219 = mean;
    let _e220 = mean;
    variance = ((_e212 + ((_e213 - _e214) * _e216)) - (_e219 * _e220));
    let _e223 = mean;
    let _e224 = variance;
    return (_e223 - (1.75f * _e224));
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

    let _e97 = (*q);
    let _e103 = textureLoad(shadowMap, vec2<i32>(_e97.x, _e97.y), i32(_e97.z), 0i);
    let _e104 = (*q);
    let _e105 = (_e104 + vec3<i32>(1i, 0i, 0i));
    let _e111 = textureLoad(shadowMap, vec2<i32>(_e105.x, _e105.y), i32(_e105.z), 0i);
    let _e112 = (*q);
    let _e113 = (_e112 + vec3<i32>(0i, 1i, 0i));
    let _e119 = textureLoad(shadowMap, vec2<i32>(_e113.x, _e113.y), i32(_e113.z), 0i);
    let _e120 = (*q);
    let _e121 = (_e120 + vec3<i32>(1i, 1i, 0i));
    let _e127 = textureLoad(shadowMap, vec2<i32>(_e121.x, _e121.y), i32(_e121.z), 0i);
    let _e128 = (*world_2);
    param_16 = _e128;
    param_17 = _e103.x;
    param_18 = _e111.x;
    param_19 = _e119.x;
    param_20 = _e127.x;
    let _e134 = (*f)[0u];
    param_21 = _e134;
    let _e136 = (*f)[1u];
    param_22 = _e136;
    let _e137 = (*z_2);
    param_23 = _e137;
    let _e138 = (*bias_3);
    param_24 = _e138;
    let _e139 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e139;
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
        let _e111 = c_1;
        if (_e111 < 3i) {
            let _e113 = c_1;
            let _e116 = unnamed.cascadeMVP[_e113];
            let _e117 = (*worldPos);
            p = (_e116 * vec4<f32>(_e117.x, _e117.y, _e117.z, 1f)).xyz;
            let _e125 = p[0u];
            let _e128 = p[1u];
            let _e131 = (max(abs(_e125), abs(_e128)) >= 0.99f);
            phi_631_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_631_ = (_e134 <= 0f);
            }
            let _e137 = phi_631_;
            phi_638_ = _e137;
            if !(_e137) {
                let _e140 = p[2u];
                phi_638_ = (_e140 >= 1f);
            }
            let _e143 = phi_638_;
            if _e143 {
                continue;
            }
            let _e144 = c_1;
            (*outCascade) = _e144;
            let _e145 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e145).y;
            let _e148 = p;
            let _e152 = edge;
            texel = ((_e148.xy + vec2(1f)) * (0.5f * f32(_e152)));
            let _e156 = texel;
            let _e157 = vec2<i32>(_e156);
            let _e158 = c_1;
            let _e161 = vec3<i32>(_e157.x, _e157.y, _e158);
            let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
            world_3 = _e167.x;
            let _e169 = texel;
            let _e172 = vec2<i32>((_e169 - vec2(0.5f)));
            let _e173 = c_1;
            let _e177 = edge;
            q_1 = (vec3<i32>(_e172.x, _e172.y, _e173) + vec3<i32>(_e177, 0i, 0i));
            let _e180 = texel;
            f_1 = fract((_e180 - vec2(0.5f)));
            let _e184 = c_1;
            let _e185 = c_1;
            bias_4 = ((1.5f + (f32((_e184 * _e185)) * 2f)) / 8192f);
            let _e191 = q_1;
            param_25 = _e191;
            let _e192 = f_1;
            param_26 = _e192;
            let _e193 = world_3;
            param_27 = _e193;
            let _e195 = p[2u];
            param_28 = _e195;
            let _e196 = bias_4;
            param_29 = _e196;
            let _e197 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e197;
            let _e200 = unnamed.cascadeSplits[3u];
            if (_e200 <= 0f) {
                let _e202 = opaque_1;
                return _e202;
            }
            let _e203 = q_1;
            let _e204 = edge;
            param_30 = (_e203 + vec3<i32>(_e204, 0i, 0i));
            let _e207 = f_1;
            param_31 = _e207;
            let _e208 = world_3;
            param_32 = _e208;
            let _e210 = p[2u];
            param_33 = _e210;
            let _e211 = bias_4;
            param_34 = _e211;
            let _e212 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e212;
            let _e213 = opaque_1;
            param_35 = _e213;
            let _e214 = shell_1;
            param_36 = _e214;
            let _e215 = world_3;
            param_37 = _e215;
            let _e217 = p[2u];
            param_38 = _e217;
            let _e218 = bias_4;
            param_39 = _e218;
            let _e219 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e219;
        } else {
            break;
        }
        continuing {
            let _e220 = c_1;
            c_1 = (_e220 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e89 = (*rgb);
    let _e90 = shadowData_1;
    param_40 = _e90.xyz;
    let _e93 = shadowData_1[3u];
    param_41 = _e93;
    let _e94 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e95 = param_42;
    ignoredCascade = _e95;
    return (_e89 * _e94);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e84 = (*staticLighting);
    return (_e84 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e89 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e89) {
        let _e91 = (*rgb_1);
        return _e91;
    }
    if override_type_3_ {
        let _e92 = (*rgb_1);
        param_44 = _e92;
        let _e93 = frag_tex_coord0_1;
        param_45 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e94;
    }
    if override_type_3_1 {
        let _e95 = (*rgb_1);
        param_46 = _e95;
        let _e96 = frag_tex_coord1_1;
        param_47 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e97;
    }
    let _e98 = (*rgb_1);
    return _e98;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e86 = (*rgb_2);
    let _e89 = unnamed.worldLightParams[0u];
    boosted = (_e86 * _e89);
    let _e92 = boosted[0u];
    let _e94 = boosted[1u];
    let _e96 = boosted[2u];
    peak = max(_e92, max(_e94, _e96));
    let _e99 = peak;
    if (_e99 > 1f) {
        let _e101 = peak;
        let _e102 = boosted;
        boosted = (_e102 / vec3(_e101));
    }
    let _e105 = boosted;
    return _e105;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_2);
    (*c_2) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_2);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_2);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_2);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_3 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_3;
        param_48 = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e120.x;
        c_3[1u] = _e120.y;
        c_3[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_3;
        param_49 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e132.x;
        c_3[1u] = _e132.y;
        c_3[2u] = _e132.z;
    }
    let _e139 = c_3;
    return _e139;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_50: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_51: u32;
    var param_52: vec2<f32>;
    var param_53: i32;
    var sampledColor1_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_57: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_906_: bool;

    let _e103 = frag_color0In_1;
    param_50 = _e103.xyz;
    let _e105 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e107 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e105.x, _e105.y, _e105.z, _e107);
    param_51 = 0u;
    let _e112 = frag_tex_coord0_1;
    param_52 = _e112;
    param_53 = 0i;
    let _e113 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor0_ = _e113;
    param_54 = 1u;
    let _e114 = frag_tex_coord1_1;
    param_55 = _e114;
    param_56 = 1i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor1_ = _e115;
    let _e116 = sampledColor0_;
    let _e117 = frag_color0_;
    color0_ = (_e116 * _e117);
    if override_type_3_2 {
        let _e119 = sampledColor1_;
        color1_ = _e119;
        let _e120 = color0_;
        let _e122 = color1_;
        let _e124 = (_e120.xyz + _e122.xyz);
        let _e126 = color0_[3u];
        let _e128 = color1_[3u];
        base = vec4<f32>(_e124.x, _e124.y, _e124.z, (_e126 * _e128));
    } else {
        if override_type_3_3 {
            let _e134 = sampledColor1_;
            let _e135 = frag_color0_;
            color1_1 = (_e134 * _e135);
            let _e137 = color0_;
            let _e139 = color1_1;
            let _e141 = (_e137.xyz + _e139.xyz);
            let _e143 = color0_[3u];
            let _e145 = color1_1[3u];
            base = vec4<f32>(_e141.x, _e141.y, _e141.z, (_e143 * _e145));
        } else {
            let _e151 = sampledColor1_;
            color1_2 = _e151;
            let _e152 = color0_;
            let _e154 = color1_2;
            let _e156 = (_e152.xyz * _e154.xyz);
            base[0u] = _e156.x;
            base[1u] = _e156.y;
            base[2u] = _e156.z;
            let _e164 = color0_[3u];
            let _e166 = color1_2[3u];
            base[3u] = (_e164 * _e166);
        }
    }
    let _e169 = base;
    param_57 = _e169.xyz;
    let _e171 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_57));
    base[0u] = _e171.x;
    base[1u] = _e171.y;
    base[2u] = _e171.z;
    phi_906_ = override_type_3_4;
    if override_type_3_4 {
        let _e179 = unnamed.worldLightParams;
        phi_906_ = any((_e179.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e184 = phi_906_;
    if _e184 {
        let _e187 = unnamed.worldLightParams[1u];
        wetness = clamp(_e187, 0f, 1f);
        let _e191 = unnamed.worldLightParams[2u];
        frost = clamp(_e191, 0f, 1f);
        let _e193 = base;
        luminance = dot(_e193.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e196 = wetness;
        let _e198 = base;
        let _e200 = (_e198.xyz * mix(1f, 0.82f, _e196));
        base[0u] = _e200.x;
        base[1u] = _e200.y;
        base[2u] = _e200.z;
        let _e207 = base;
        let _e209 = luminance;
        let _e211 = luminance;
        let _e213 = luminance;
        let _e215 = frost;
        let _e218 = mix(_e207.xyz, vec3<f32>((_e209 * 0.88f), (_e211 * 0.94f), _e213), vec3((_e215 * 0.55f)));
        base[0u] = _e218.x;
        base[1u] = _e218.y;
        base[2u] = _e218.z;
    }
    let _e227 = unnamed.materialFactors[0u];
    if (_e227 >= 0f) {
        let _e230 = unnamed.materialBaseColor;
        let _e231 = base;
        base = (_e231 * _e230);
    }
    let _e233 = color0_;
    let _e236 = unnamed.emissionRadiance;
    let _e239 = base;
    let _e241 = (_e239.xyz + (_e233.xyz * _e236.xyz));
    base[0u] = _e241.x;
    base[1u] = _e241.y;
    base[2u] = _e241.z;
    let _e248 = wired_advanced_fog_enabled_u0028_();
    if _e248 {
        let _e249 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e249;
        let _e250 = base;
        let _e253 = unnamed.advancedFogColorDensity;
        let _e255 = fogAmount;
        let _e257 = mix(_e250.xyz, _e253.xyz, vec3(_e255));
        base[0u] = _e257.x;
        base[1u] = _e257.y;
        base[2u] = _e257.z;
    }
    if override_type_3_5 {
        let _e265 = base[3u];
        if (_e265 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e267 = base;
            let _e269 = base;
            if (dot(_e267.xyz, _e269.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e273 = base;
    out_color = _e273;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
