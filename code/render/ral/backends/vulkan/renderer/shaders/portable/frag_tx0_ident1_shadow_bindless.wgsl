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

    let _e80 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e80 + 0.5f));
    let _e85 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e87 = fogType;
    let _e90 = fogType;
    return (((_e85 > 0.5f) && (_e87 >= 1i)) && (_e90 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e80 = wired_advanced_fog_enabled_u0028_();
    if !(_e80) {
        return 0f;
    }
    let _e83 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e83, 0.000001f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e88 + 0.5f));
    let _e91 = fogType_1;
    if (_e91 == 1i) {
        let _e95 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e95 <= 0f) {
            return 0f;
        }
        let _e97 = viewDepth;
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e97 / _e100), 0f, 1f);
    }
    let _e105 = unnamed.advancedFogColorDensity[3u];
    let _e107 = viewDepth;
    opticalDepth = (max(_e105, 0f) * _e107);
    let _e109 = fogType_1;
    if (_e109 == 2i) {
        let _e111 = opticalDepth;
        return clamp((1f - exp(-(_e111))), 0f, 1f);
    }
    let _e116 = opticalDepth;
    let _e117 = opticalDepth;
    return clamp((1f - exp(-((_e116 * _e117)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e84 = (*worldDepth);
    let _e85 = (*receiver);
    let _e86 = (*bias);
    world = select(1f, 0.88f, (_e84 < (_e85 - _e86)));
    let _e90 = world;
    let _e91 = (*shell);
    let _e92 = world;
    filtered = (_e90 + ((_e91 - _e92) * 0.35f));
    let _e96 = (*opaque);
    let _e97 = filtered;
    let _e99 = (*opaque);
    let _e100 = filtered;
    return select(_e100, _e99, (_e96 < _e97));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_357_: bool;

    let _e84 = (*receiver_1);
    let _e85 = (*bias_1);
    z = (_e84 - _e85);
    let _e87 = (*worldDepth_1);
    let _e88 = z;
    world_1 = select(1f, 0.88f, (_e87 < _e88));
    let _e91 = (*modelDepth);
    let _e92 = z;
    let _e93 = (_e91 >= _e92);
    phi_357_ = _e93;
    if !(_e93) {
        let _e95 = (*worldDepth_1);
        let _e96 = (*modelDepth);
        let _e98 = (*worldDepth_1);
        let _e99 = z;
        phi_357_ = ((_e95 > _e96) && (_e98 < _e99));
    }
    let _e103 = phi_357_;
    if _e103 {
        let _e104 = world_1;
        return _e104;
    }
    let _e105 = (*receiver_1);
    let _e106 = (*modelDepth);
    gap = ((_e105 - _e106) * 8192f);
    let _e109 = world_1;
    let _e110 = gap;
    return (_e109 * (0.48f + (0.52f * smoothstep(80f, 112f, _e110))));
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

    let _e113 = (*receiver_2);
    let _e114 = (*bias_2);
    z_1 = (_e113 - _e114);
    let _e116 = (*d00_);
    let _e117 = z_1;
    let _e119 = (*d10_);
    let _e120 = z_1;
    let _e123 = (*d01_);
    let _e124 = z_1;
    let _e127 = (*d11_);
    let _e128 = z_1;
    if ((((_e116 >= _e117) && (_e119 >= _e120)) && (_e123 >= _e124)) && (_e127 >= _e128)) {
        let _e131 = (*worldDepth_2);
        let _e132 = z_1;
        return select(1f, 0.88f, (_e131 < _e132));
    }
    let _e135 = (*worldDepth_2);
    param = _e135;
    let _e136 = (*d00_);
    param_1 = _e136;
    let _e137 = (*receiver_2);
    param_2 = _e137;
    let _e138 = (*bias_2);
    param_3 = _e138;
    let _e139 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e139;
    let _e140 = (*worldDepth_2);
    param_4 = _e140;
    let _e141 = (*d10_);
    param_5 = _e141;
    let _e142 = (*receiver_2);
    param_6 = _e142;
    let _e143 = (*bias_2);
    param_7 = _e143;
    let _e144 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e144;
    let _e145 = (*worldDepth_2);
    param_8 = _e145;
    let _e146 = (*d01_);
    param_9 = _e146;
    let _e147 = (*receiver_2);
    param_10 = _e147;
    let _e148 = (*bias_2);
    param_11 = _e148;
    let _e149 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e149;
    let _e150 = (*worldDepth_2);
    param_12 = _e150;
    let _e151 = (*d11_);
    param_13 = _e151;
    let _e152 = (*receiver_2);
    param_14 = _e152;
    let _e153 = (*bias_2);
    param_15 = _e153;
    let _e154 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e154;
    let _e155 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e155);
    let _e157 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e157);
    let _e159 = a;
    let _e160 = b;
    let _e161 = a;
    let _e163 = (*x);
    row0_ = (_e159 + ((_e160 - _e161) * _e163));
    let _e166 = c;
    let _e167 = d;
    let _e168 = c;
    let _e170 = (*x);
    row1_ = (_e166 + ((_e167 - _e168) * _e170));
    let _e173 = row0_;
    let _e174 = row1_;
    let _e175 = row0_;
    let _e177 = (*y);
    mean = (_e173 + ((_e174 - _e175) * _e177));
    let _e180 = a;
    let _e181 = a;
    let _e183 = b;
    let _e184 = b;
    let _e186 = a;
    let _e187 = a;
    let _e190 = (*x);
    sq0_ = ((_e180 * _e181) + (((_e183 * _e184) - (_e186 * _e187)) * _e190));
    let _e193 = c;
    let _e194 = c;
    let _e196 = d;
    let _e197 = d;
    let _e199 = c;
    let _e200 = c;
    let _e203 = (*x);
    sq1_ = ((_e193 * _e194) + (((_e196 * _e197) - (_e199 * _e200)) * _e203));
    let _e206 = sq0_;
    let _e207 = sq1_;
    let _e208 = sq0_;
    let _e210 = (*y);
    let _e213 = mean;
    let _e214 = mean;
    variance = ((_e206 + ((_e207 - _e208) * _e210)) - (_e213 * _e214));
    let _e217 = mean;
    let _e218 = variance;
    return (_e217 - (1.75f * _e218));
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

    let _e91 = (*q);
    let _e97 = textureLoad(shadowMap, vec2<i32>(_e91.x, _e91.y), i32(_e91.z), 0i);
    let _e98 = (*q);
    let _e99 = (_e98 + vec3<i32>(1i, 0i, 0i));
    let _e105 = textureLoad(shadowMap, vec2<i32>(_e99.x, _e99.y), i32(_e99.z), 0i);
    let _e106 = (*q);
    let _e107 = (_e106 + vec3<i32>(0i, 1i, 0i));
    let _e113 = textureLoad(shadowMap, vec2<i32>(_e107.x, _e107.y), i32(_e107.z), 0i);
    let _e114 = (*q);
    let _e115 = (_e114 + vec3<i32>(1i, 1i, 0i));
    let _e121 = textureLoad(shadowMap, vec2<i32>(_e115.x, _e115.y), i32(_e115.z), 0i);
    let _e122 = (*world_2);
    param_16 = _e122;
    param_17 = _e97.x;
    param_18 = _e105.x;
    param_19 = _e113.x;
    param_20 = _e121.x;
    let _e128 = (*f)[0u];
    param_21 = _e128;
    let _e130 = (*f)[1u];
    param_22 = _e130;
    let _e131 = (*z_2);
    param_23 = _e131;
    let _e132 = (*bias_3);
    param_24 = _e132;
    let _e133 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e133;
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
        let _e105 = c_1;
        if (_e105 < 3i) {
            let _e107 = c_1;
            let _e110 = unnamed.cascadeMVP[_e107];
            let _e111 = (*worldPos);
            p = (_e110 * vec4<f32>(_e111.x, _e111.y, _e111.z, 1f)).xyz;
            let _e119 = p[0u];
            let _e122 = p[1u];
            let _e125 = (max(abs(_e119), abs(_e122)) >= 0.99f);
            phi_631_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_631_ = (_e128 <= 0f);
            }
            let _e131 = phi_631_;
            phi_638_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_638_ = (_e134 >= 1f);
            }
            let _e137 = phi_638_;
            if _e137 {
                continue;
            }
            let _e138 = c_1;
            (*outCascade) = _e138;
            let _e139 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e139).y;
            let _e142 = p;
            let _e146 = edge;
            texel = ((_e142.xy + vec2(1f)) * (0.5f * f32(_e146)));
            let _e150 = texel;
            let _e151 = vec2<i32>(_e150);
            let _e152 = c_1;
            let _e155 = vec3<i32>(_e151.x, _e151.y, _e152);
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            world_3 = _e161.x;
            let _e163 = texel;
            let _e166 = vec2<i32>((_e163 - vec2(0.5f)));
            let _e167 = c_1;
            let _e171 = edge;
            q_1 = (vec3<i32>(_e166.x, _e166.y, _e167) + vec3<i32>(_e171, 0i, 0i));
            let _e174 = texel;
            f_1 = fract((_e174 - vec2(0.5f)));
            let _e178 = c_1;
            let _e179 = c_1;
            bias_4 = ((1.5f + (f32((_e178 * _e179)) * 2f)) / 8192f);
            let _e185 = q_1;
            param_25 = _e185;
            let _e186 = f_1;
            param_26 = _e186;
            let _e187 = world_3;
            param_27 = _e187;
            let _e189 = p[2u];
            param_28 = _e189;
            let _e190 = bias_4;
            param_29 = _e190;
            let _e191 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e191;
            let _e194 = unnamed.cascadeSplits[3u];
            if (_e194 <= 0f) {
                let _e196 = opaque_1;
                return _e196;
            }
            let _e197 = q_1;
            let _e198 = edge;
            param_30 = (_e197 + vec3<i32>(_e198, 0i, 0i));
            let _e201 = f_1;
            param_31 = _e201;
            let _e202 = world_3;
            param_32 = _e202;
            let _e204 = p[2u];
            param_33 = _e204;
            let _e205 = bias_4;
            param_34 = _e205;
            let _e206 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e206;
            let _e207 = opaque_1;
            param_35 = _e207;
            let _e208 = shell_1;
            param_36 = _e208;
            let _e209 = world_3;
            param_37 = _e209;
            let _e211 = p[2u];
            param_38 = _e211;
            let _e212 = bias_4;
            param_39 = _e212;
            let _e213 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e213;
        } else {
            break;
        }
        continuing {
            let _e214 = c_1;
            c_1 = (_e214 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e83 = (*rgb);
    let _e84 = shadowData_1;
    param_40 = _e84.xyz;
    let _e87 = shadowData_1[3u];
    param_41 = _e87;
    let _e88 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e89 = param_42;
    ignoredCascade = _e89;
    return (_e83 * _e88);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e78 = (*staticLighting);
    return (_e78 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e81 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e81) {
        let _e83 = (*rgb_1);
        return _e83;
    }
    if override_type_3_ {
        let _e84 = (*rgb_1);
        param_44 = _e84;
        let _e85 = frag_tex_coord0_1;
        param_45 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e86;
    }
    let _e87 = (*rgb_1);
    return _e87;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e80 = (*rgb_2);
    let _e83 = unnamed.worldLightParams[0u];
    boosted = (_e80 * _e83);
    let _e86 = boosted[0u];
    let _e88 = boosted[1u];
    let _e90 = boosted[2u];
    peak = max(_e86, max(_e88, _e90));
    let _e93 = peak;
    if (_e93 > 1f) {
        let _e95 = peak;
        let _e96 = boosted;
        boosted = (_e96 / vec3(_e95));
    }
    let _e99 = boosted;
    return _e99;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e81 = (*c_2);
    (*c_2) = max(_e81, vec3<f32>(0f, 0f, 0f));
    let _e83 = (*c_2);
    cutoff = (_e83 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e85 = (*c_2);
    lo = (_e85 / vec3(12.92f));
    let _e88 = (*c_2);
    hi = pow(((_e88 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e93 = hi;
    let _e94 = lo;
    let _e95 = cutoff;
    return mix(_e93, _e94, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e95));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e83 = (*role);
    let _e85 = (*role);
    let _e90 = unnamed.packed_indices[(_e83 / 4u)][(_e85 % 4u)];
    let _e93 = (*role);
    let _e95 = (*role);
    let _e100 = unnamed.packed_indices[(_e93 / 4u)][(_e95 % 4u)];
    let _e105 = (*uv);
    let _e106 = textureSample(wired_bindless_images[(_e90 & 4095u)], wired_bindless_samplers[((_e100 >> bitcast<u32>(12i)) & 255u)], _e105);
    c_3 = _e106;
    let _e107 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e107))) == 0i) {
        let _e112 = c_3;
        param_46 = _e112.xyz;
        let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e114.x;
        c_3[1u] = _e114.y;
        c_3[2u] = _e114.z;
    }
    let _e121 = (*slot);
    if (lightmap_slot == (_e121 + 1i)) {
        let _e124 = c_3;
        param_47 = _e124.xyz;
        let _e126 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e126.x;
        c_3[1u] = _e126.y;
        c_3[2u] = _e126.z;
    }
    let _e133 = c_3;
    return _e133;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_48: u32;
    var param_49: vec2<f32>;
    var param_50: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_51: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_816_: bool;

    param_48 = 0u;
    let _e88 = frag_tex_coord0_1;
    param_49 = _e88;
    param_50 = 0i;
    let _e89 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_48), (&param_49), (&param_50));
    sampledColor0_ = _e89;
    let _e90 = sampledColor0_;
    color0_ = _e90;
    let _e91 = color0_;
    base = _e91;
    let _e92 = color0_;
    base = _e92;
    let _e93 = base;
    param_51 = _e93.xyz;
    let _e95 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_51));
    base[0u] = _e95.x;
    base[1u] = _e95.y;
    base[2u] = _e95.z;
    phi_816_ = override_type_3_1;
    if override_type_3_1 {
        let _e103 = unnamed.worldLightParams;
        phi_816_ = any((_e103.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e108 = phi_816_;
    if _e108 {
        let _e111 = unnamed.worldLightParams[1u];
        wetness = clamp(_e111, 0f, 1f);
        let _e115 = unnamed.worldLightParams[2u];
        frost = clamp(_e115, 0f, 1f);
        let _e117 = base;
        luminance = dot(_e117.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e120 = wetness;
        let _e122 = base;
        let _e124 = (_e122.xyz * mix(1f, 0.82f, _e120));
        base[0u] = _e124.x;
        base[1u] = _e124.y;
        base[2u] = _e124.z;
        let _e131 = base;
        let _e133 = luminance;
        let _e135 = luminance;
        let _e137 = luminance;
        let _e139 = frost;
        let _e142 = mix(_e131.xyz, vec3<f32>((_e133 * 0.88f), (_e135 * 0.94f), _e137), vec3((_e139 * 0.55f)));
        base[0u] = _e142.x;
        base[1u] = _e142.y;
        base[2u] = _e142.z;
    }
    let _e151 = unnamed.materialFactors[0u];
    if (_e151 >= 0f) {
        let _e154 = unnamed.materialBaseColor;
        let _e155 = base;
        base = (_e155 * _e154);
    }
    let _e157 = color0_;
    let _e160 = unnamed.emissionRadiance;
    let _e163 = base;
    let _e165 = (_e163.xyz + (_e157.xyz * _e160.xyz));
    base[0u] = _e165.x;
    base[1u] = _e165.y;
    base[2u] = _e165.z;
    let _e172 = wired_advanced_fog_enabled_u0028_();
    if _e172 {
        let _e173 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e173;
        let _e174 = base;
        let _e177 = unnamed.advancedFogColorDensity;
        let _e179 = fogAmount;
        let _e181 = mix(_e174.xyz, _e177.xyz, vec3(_e179));
        base[0u] = _e181.x;
        base[1u] = _e181.y;
        base[2u] = _e181.z;
    }
    if override_type_3_2 {
        let _e189 = base[3u];
        if (_e189 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e191 = base;
            let _e193 = base;
            if (dot(_e191.xyz, _e193.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e197 = base;
    out_color = _e197;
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
