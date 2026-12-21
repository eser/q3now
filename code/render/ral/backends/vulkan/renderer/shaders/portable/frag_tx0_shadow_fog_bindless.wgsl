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
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e90 + 0.5f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e97 = fogType;
    let _e100 = fogType;
    return (((_e95 > 0.5f) && (_e97 >= 1i)) && (_e100 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e90 = wired_advanced_fog_enabled_u0028_();
    if !(_e90) {
        return 0f;
    }
    let _e93 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e93, 0.000001f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e98 + 0.5f));
    let _e101 = fogType_1;
    if (_e101 == 1i) {
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e105 <= 0f) {
            return 0f;
        }
        let _e107 = viewDepth;
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e107 / _e110), 0f, 1f);
    }
    let _e115 = unnamed.advancedFogColorDensity[3u];
    let _e117 = viewDepth;
    opticalDepth = (max(_e115, 0f) * _e117);
    let _e119 = fogType_1;
    if (_e119 == 2i) {
        let _e121 = opticalDepth;
        return clamp((1f - exp(-(_e121))), 0f, 1f);
    }
    let _e126 = opticalDepth;
    let _e127 = opticalDepth;
    return clamp((1f - exp(-((_e126 * _e127)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e94 = (*worldDepth);
    let _e95 = (*receiver);
    let _e96 = (*bias);
    world = select(1f, 0.88f, (_e94 < (_e95 - _e96)));
    let _e100 = world;
    let _e101 = (*shell);
    let _e102 = world;
    filtered = (_e100 + ((_e101 - _e102) * 0.35f));
    let _e106 = (*opaque);
    let _e107 = filtered;
    let _e109 = (*opaque);
    let _e110 = filtered;
    return select(_e110, _e109, (_e106 < _e107));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_349_: bool;

    let _e94 = (*receiver_1);
    let _e95 = (*bias_1);
    z = (_e94 - _e95);
    let _e97 = (*worldDepth_1);
    let _e98 = z;
    world_1 = select(1f, 0.88f, (_e97 < _e98));
    let _e101 = (*modelDepth);
    let _e102 = z;
    let _e103 = (_e101 >= _e102);
    phi_349_ = _e103;
    if !(_e103) {
        let _e105 = (*worldDepth_1);
        let _e106 = (*modelDepth);
        let _e108 = (*worldDepth_1);
        let _e109 = z;
        phi_349_ = ((_e105 > _e106) && (_e108 < _e109));
    }
    let _e113 = phi_349_;
    if _e113 {
        let _e114 = world_1;
        return _e114;
    }
    let _e115 = (*receiver_1);
    let _e116 = (*modelDepth);
    gap = ((_e115 - _e116) * 8192f);
    let _e119 = world_1;
    let _e120 = gap;
    return (_e119 * (0.48f + (0.52f * smoothstep(80f, 112f, _e120))));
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

    let _e123 = (*receiver_2);
    let _e124 = (*bias_2);
    z_1 = (_e123 - _e124);
    let _e126 = (*d00_);
    let _e127 = z_1;
    let _e129 = (*d10_);
    let _e130 = z_1;
    let _e133 = (*d01_);
    let _e134 = z_1;
    let _e137 = (*d11_);
    let _e138 = z_1;
    if ((((_e126 >= _e127) && (_e129 >= _e130)) && (_e133 >= _e134)) && (_e137 >= _e138)) {
        let _e141 = (*worldDepth_2);
        let _e142 = z_1;
        return select(1f, 0.88f, (_e141 < _e142));
    }
    let _e145 = (*worldDepth_2);
    param = _e145;
    let _e146 = (*d00_);
    param_1 = _e146;
    let _e147 = (*receiver_2);
    param_2 = _e147;
    let _e148 = (*bias_2);
    param_3 = _e148;
    let _e149 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e149;
    let _e150 = (*worldDepth_2);
    param_4 = _e150;
    let _e151 = (*d10_);
    param_5 = _e151;
    let _e152 = (*receiver_2);
    param_6 = _e152;
    let _e153 = (*bias_2);
    param_7 = _e153;
    let _e154 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e154;
    let _e155 = (*worldDepth_2);
    param_8 = _e155;
    let _e156 = (*d01_);
    param_9 = _e156;
    let _e157 = (*receiver_2);
    param_10 = _e157;
    let _e158 = (*bias_2);
    param_11 = _e158;
    let _e159 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e159;
    let _e160 = (*worldDepth_2);
    param_12 = _e160;
    let _e161 = (*d11_);
    param_13 = _e161;
    let _e162 = (*receiver_2);
    param_14 = _e162;
    let _e163 = (*bias_2);
    param_15 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e164;
    let _e165 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e165);
    let _e167 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e167);
    let _e169 = a;
    let _e170 = b;
    let _e171 = a;
    let _e173 = (*x);
    row0_ = (_e169 + ((_e170 - _e171) * _e173));
    let _e176 = c;
    let _e177 = d;
    let _e178 = c;
    let _e180 = (*x);
    row1_ = (_e176 + ((_e177 - _e178) * _e180));
    let _e183 = row0_;
    let _e184 = row1_;
    let _e185 = row0_;
    let _e187 = (*y);
    mean = (_e183 + ((_e184 - _e185) * _e187));
    let _e190 = a;
    let _e191 = a;
    let _e193 = b;
    let _e194 = b;
    let _e196 = a;
    let _e197 = a;
    let _e200 = (*x);
    sq0_ = ((_e190 * _e191) + (((_e193 * _e194) - (_e196 * _e197)) * _e200));
    let _e203 = c;
    let _e204 = c;
    let _e206 = d;
    let _e207 = d;
    let _e209 = c;
    let _e210 = c;
    let _e213 = (*x);
    sq1_ = ((_e203 * _e204) + (((_e206 * _e207) - (_e209 * _e210)) * _e213));
    let _e216 = sq0_;
    let _e217 = sq1_;
    let _e218 = sq0_;
    let _e220 = (*y);
    let _e223 = mean;
    let _e224 = mean;
    variance = ((_e216 + ((_e217 - _e218) * _e220)) - (_e223 * _e224));
    let _e227 = mean;
    let _e228 = variance;
    return (_e227 - (1.75f * _e228));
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

    let _e101 = (*q);
    let _e107 = textureLoad(shadowMap, vec2<i32>(_e101.x, _e101.y), i32(_e101.z), 0i);
    let _e108 = (*q);
    let _e109 = (_e108 + vec3<i32>(1i, 0i, 0i));
    let _e115 = textureLoad(shadowMap, vec2<i32>(_e109.x, _e109.y), i32(_e109.z), 0i);
    let _e116 = (*q);
    let _e117 = (_e116 + vec3<i32>(0i, 1i, 0i));
    let _e123 = textureLoad(shadowMap, vec2<i32>(_e117.x, _e117.y), i32(_e117.z), 0i);
    let _e124 = (*q);
    let _e125 = (_e124 + vec3<i32>(1i, 1i, 0i));
    let _e131 = textureLoad(shadowMap, vec2<i32>(_e125.x, _e125.y), i32(_e125.z), 0i);
    let _e132 = (*world_2);
    param_16 = _e132;
    param_17 = _e107.x;
    param_18 = _e115.x;
    param_19 = _e123.x;
    param_20 = _e131.x;
    let _e138 = (*f)[0u];
    param_21 = _e138;
    let _e140 = (*f)[1u];
    param_22 = _e140;
    let _e141 = (*z_2);
    param_23 = _e141;
    let _e142 = (*bias_3);
    param_24 = _e142;
    let _e143 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e143;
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
    var phi_623_: bool;
    var phi_630_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e115 = c_1;
        if (_e115 < 3i) {
            let _e117 = c_1;
            let _e120 = unnamed.cascadeMVP[_e117];
            let _e121 = (*worldPos);
            p = (_e120 * vec4<f32>(_e121.x, _e121.y, _e121.z, 1f)).xyz;
            let _e129 = p[0u];
            let _e132 = p[1u];
            let _e135 = (max(abs(_e129), abs(_e132)) >= 0.99f);
            phi_623_ = _e135;
            if !(_e135) {
                let _e138 = p[2u];
                phi_623_ = (_e138 <= 0f);
            }
            let _e141 = phi_623_;
            phi_630_ = _e141;
            if !(_e141) {
                let _e144 = p[2u];
                phi_630_ = (_e144 >= 1f);
            }
            let _e147 = phi_630_;
            if _e147 {
                continue;
            }
            let _e148 = c_1;
            (*outCascade) = _e148;
            let _e149 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e149).y;
            let _e152 = p;
            let _e156 = edge;
            texel = ((_e152.xy + vec2(1f)) * (0.5f * f32(_e156)));
            let _e160 = texel;
            let _e161 = vec2<i32>(_e160);
            let _e162 = c_1;
            let _e165 = vec3<i32>(_e161.x, _e161.y, _e162);
            let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
            world_3 = _e171.x;
            let _e173 = texel;
            let _e176 = vec2<i32>((_e173 - vec2(0.5f)));
            let _e177 = c_1;
            let _e181 = edge;
            q_1 = (vec3<i32>(_e176.x, _e176.y, _e177) + vec3<i32>(_e181, 0i, 0i));
            let _e184 = texel;
            f_1 = fract((_e184 - vec2(0.5f)));
            let _e188 = c_1;
            let _e189 = c_1;
            bias_4 = ((1.5f + (f32((_e188 * _e189)) * 2f)) / 8192f);
            let _e195 = q_1;
            param_25 = _e195;
            let _e196 = f_1;
            param_26 = _e196;
            let _e197 = world_3;
            param_27 = _e197;
            let _e199 = p[2u];
            param_28 = _e199;
            let _e200 = bias_4;
            param_29 = _e200;
            let _e201 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e201;
            let _e204 = unnamed.cascadeSplits[3u];
            if (_e204 <= 0f) {
                let _e206 = opaque_1;
                return _e206;
            }
            let _e207 = q_1;
            let _e208 = edge;
            param_30 = (_e207 + vec3<i32>(_e208, 0i, 0i));
            let _e211 = f_1;
            param_31 = _e211;
            let _e212 = world_3;
            param_32 = _e212;
            let _e214 = p[2u];
            param_33 = _e214;
            let _e215 = bias_4;
            param_34 = _e215;
            let _e216 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e216;
            let _e217 = opaque_1;
            param_35 = _e217;
            let _e218 = shell_1;
            param_36 = _e218;
            let _e219 = world_3;
            param_37 = _e219;
            let _e221 = p[2u];
            param_38 = _e221;
            let _e222 = bias_4;
            param_39 = _e222;
            let _e223 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e223;
        } else {
            break;
        }
        continuing {
            let _e224 = c_1;
            c_1 = (_e224 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e93 = (*rgb);
    let _e94 = shadowData_1;
    param_40 = _e94.xyz;
    let _e97 = shadowData_1[3u];
    param_41 = _e97;
    let _e98 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e99 = param_42;
    ignoredCascade = _e99;
    return (_e93 * _e98);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    if override_type_3_ {
        let _e90 = (*rgb_1);
        param_43 = _e90;
        let _e91 = frag_tex_coord0_1;
        param_44 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e92;
    }
    let _e93 = (*rgb_1);
    return _e93;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e90 = (*rgb_2);
    let _e93 = unnamed.worldLightParams[0u];
    boosted = (_e90 * _e93);
    let _e96 = boosted[0u];
    let _e98 = boosted[1u];
    let _e100 = boosted[2u];
    peak = max(_e96, max(_e98, _e100));
    let _e103 = peak;
    if (_e103 > 1f) {
        let _e105 = peak;
        let _e106 = boosted;
        boosted = (_e106 / vec3(_e105));
    }
    let _e109 = boosted;
    return _e109;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e91 = (*c_2);
    (*c_2) = max(_e91, vec3<f32>(0f, 0f, 0f));
    let _e93 = (*c_2);
    cutoff = (_e93 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e95 = (*c_2);
    lo = (_e95 / vec3(12.92f));
    let _e98 = (*c_2);
    hi = pow(((_e98 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e103 = hi;
    let _e104 = lo;
    let _e105 = cutoff;
    return mix(_e103, _e104, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e105));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e93 = (*role);
    let _e95 = (*role);
    let _e100 = unnamed.packed_indices[(_e93 / 4u)][(_e95 % 4u)];
    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e115 = (*uv);
    let _e116 = textureSample(wired_bindless_images[(_e100 & 4095u)], wired_bindless_samplers[((_e110 >> bitcast<u32>(12i)) & 255u)], _e115);
    c_3 = _e116;
    let _e117 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e117))) == 0i) {
        let _e122 = c_3;
        param_45 = _e122.xyz;
        let _e124 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_3[0u] = _e124.x;
        c_3[1u] = _e124.y;
        c_3[2u] = _e124.z;
    }
    let _e131 = (*slot);
    if (lightmap_slot == (_e131 + 1i)) {
        let _e134 = c_3;
        param_46 = _e134.xyz;
        let _e136 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e136.x;
        c_3[1u] = _e136.y;
        c_3[2u] = _e136.z;
    }
    let _e143 = c_3;
    return _e143;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_47: vec3<f32>;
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

    let _e104 = unnamed.packed_indices[0i][3u];
    let _e110 = unnamed.packed_indices[0i][3u];
    let _e115 = fog_tex_coord_1;
    let _e116 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e110 >> bitcast<u32>(12i)) & 255u)], _e115);
    fog = _e116;
    let _e117 = frag_color0In_1;
    param_47 = _e117.xyz;
    let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_47));
    let _e121 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e119.x, _e119.y, _e119.z, _e121);
    param_48 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_49 = _e126;
    param_50 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_48), (&param_49), (&param_50));
    sampledColor0_ = _e127;
    let _e128 = sampledColor0_;
    let _e129 = frag_color0_;
    color0_ = (_e128 * _e129);
    let _e131 = color0_;
    base = _e131;
    let _e132 = color0_;
    base = _e132;
    let _e133 = base;
    param_51 = _e133.xyz;
    let _e135 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_51));
    base[0u] = _e135.x;
    base[1u] = _e135.y;
    base[2u] = _e135.z;
    if override_type_3_1 {
        let _e144 = unnamed.worldLightParams[1u];
        wetness = clamp(_e144, 0f, 1f);
        let _e148 = unnamed.worldLightParams[2u];
        frost = clamp(_e148, 0f, 1f);
        let _e150 = base;
        luminance = dot(_e150.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e153 = wetness;
        let _e155 = base;
        let _e157 = (_e155.xyz * mix(1f, 0.82f, _e153));
        base[0u] = _e157.x;
        base[1u] = _e157.y;
        base[2u] = _e157.z;
        let _e164 = base;
        let _e166 = luminance;
        let _e168 = luminance;
        let _e170 = luminance;
        let _e172 = frost;
        let _e175 = mix(_e164.xyz, vec3<f32>((_e166 * 0.88f), (_e168 * 0.94f), _e170), vec3((_e172 * 0.55f)));
        base[0u] = _e175.x;
        base[1u] = _e175.y;
        base[2u] = _e175.z;
    }
    let _e184 = unnamed.materialFactors[0u];
    if (_e184 >= 0f) {
        let _e187 = unnamed.materialBaseColor;
        let _e188 = base;
        base = (_e188 * _e187);
    }
    let _e190 = color0_;
    let _e193 = unnamed.emissionRadiance;
    let _e196 = base;
    let _e198 = (_e196.xyz + (_e190.xyz * _e193.xyz));
    base[0u] = _e198.x;
    base[1u] = _e198.y;
    base[2u] = _e198.z;
    let _e205 = wired_advanced_fog_enabled_u0028_();
    if _e205 {
        let _e206 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e206;
        if override_type_3_2 {
            let _e207 = fogAmount;
            let _e209 = base;
            let _e211 = (_e209.xyz * (1f - _e207));
            base[0u] = _e211.x;
            base[1u] = _e211.y;
            base[2u] = _e211.z;
        } else {
            if override_type_3_3 {
                let _e218 = fogAmount;
                let _e220 = base;
                base = (_e220 * (1f - _e218));
            } else {
                if override_type_3_4 {
                    let _e222 = fogAmount;
                    let _e225 = base[3u];
                    base[3u] = (_e225 * (1f - _e222));
                } else {
                    let _e228 = base;
                    let _e231 = unnamed.advancedFogColorDensity;
                    let _e233 = fogAmount;
                    let _e235 = mix(_e228.xyz, _e231.xyz, vec3(_e233));
                    base[0u] = _e235.x;
                    base[1u] = _e235.y;
                    base[2u] = _e235.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e242 = base;
            let _e245 = fog[3u];
            let _e247 = (_e242.xyz * (1f - _e245));
            base[0u] = _e247.x;
            base[1u] = _e247.y;
            base[2u] = _e247.z;
        } else {
            if override_type_3_6 {
                let _e254 = base;
                let _e256 = fog[3u];
                base = (_e254 * (1f - _e256));
            } else {
                if override_type_3_7 {
                    let _e260 = base[3u];
                    let _e262 = fog[3u];
                    base[3u] = (_e260 * (1f - _e262));
                } else {
                    let _e266 = base;
                    let _e267 = fog;
                    let _e269 = unnamed.fogColor;
                    let _e272 = fog[3u];
                    base = mix(_e266, (_e267 * _e269), vec4(_e272));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e276 = base[3u];
        if (_e276 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e278 = base;
            let _e280 = base;
            if (dot(_e278.xyz, _e280.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e284 = base;
    out_color = _e284;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
