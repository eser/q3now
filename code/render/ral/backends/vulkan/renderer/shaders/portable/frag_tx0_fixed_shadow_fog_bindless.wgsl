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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e91 + 0.5f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e98 = fogType;
    let _e101 = fogType;
    return (((_e96 > 0.5f) && (_e98 >= 1i)) && (_e101 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e91 = wired_advanced_fog_enabled_u0028_();
    if !(_e91) {
        return 0f;
    }
    let _e94 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e94, 0.000001f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e99 + 0.5f));
    let _e102 = fogType_1;
    if (_e102 == 1i) {
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e106 <= 0f) {
            return 0f;
        }
        let _e108 = viewDepth;
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e108 / _e111), 0f, 1f);
    }
    let _e116 = unnamed.advancedFogColorDensity[3u];
    let _e118 = viewDepth;
    opticalDepth = (max(_e116, 0f) * _e118);
    let _e120 = fogType_1;
    if (_e120 == 2i) {
        let _e122 = opticalDepth;
        return clamp((1f - exp(-(_e122))), 0f, 1f);
    }
    let _e127 = opticalDepth;
    let _e128 = opticalDepth;
    return clamp((1f - exp(-((_e127 * _e128)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e95 = (*worldDepth);
    let _e96 = (*receiver);
    let _e97 = (*bias);
    world = select(1f, 0.88f, (_e95 < (_e96 - _e97)));
    let _e101 = world;
    let _e102 = (*shell);
    let _e103 = world;
    filtered = (_e101 + ((_e102 - _e103) * 0.35f));
    let _e107 = (*opaque);
    let _e108 = filtered;
    let _e110 = (*opaque);
    let _e111 = filtered;
    return select(_e111, _e110, (_e107 < _e108));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_349_: bool;

    let _e95 = (*receiver_1);
    let _e96 = (*bias_1);
    z = (_e95 - _e96);
    let _e98 = (*worldDepth_1);
    let _e99 = z;
    world_1 = select(1f, 0.88f, (_e98 < _e99));
    let _e102 = (*modelDepth);
    let _e103 = z;
    let _e104 = (_e102 >= _e103);
    phi_349_ = _e104;
    if !(_e104) {
        let _e106 = (*worldDepth_1);
        let _e107 = (*modelDepth);
        let _e109 = (*worldDepth_1);
        let _e110 = z;
        phi_349_ = ((_e106 > _e107) && (_e109 < _e110));
    }
    let _e114 = phi_349_;
    if _e114 {
        let _e115 = world_1;
        return _e115;
    }
    let _e116 = (*receiver_1);
    let _e117 = (*modelDepth);
    gap = ((_e116 - _e117) * 8192f);
    let _e120 = world_1;
    let _e121 = gap;
    return (_e120 * (0.48f + (0.52f * smoothstep(80f, 112f, _e121))));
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

    let _e124 = (*receiver_2);
    let _e125 = (*bias_2);
    z_1 = (_e124 - _e125);
    let _e127 = (*d00_);
    let _e128 = z_1;
    let _e130 = (*d10_);
    let _e131 = z_1;
    let _e134 = (*d01_);
    let _e135 = z_1;
    let _e138 = (*d11_);
    let _e139 = z_1;
    if ((((_e127 >= _e128) && (_e130 >= _e131)) && (_e134 >= _e135)) && (_e138 >= _e139)) {
        let _e142 = (*worldDepth_2);
        let _e143 = z_1;
        return select(1f, 0.88f, (_e142 < _e143));
    }
    let _e146 = (*worldDepth_2);
    param = _e146;
    let _e147 = (*d00_);
    param_1 = _e147;
    let _e148 = (*receiver_2);
    param_2 = _e148;
    let _e149 = (*bias_2);
    param_3 = _e149;
    let _e150 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e150;
    let _e151 = (*worldDepth_2);
    param_4 = _e151;
    let _e152 = (*d10_);
    param_5 = _e152;
    let _e153 = (*receiver_2);
    param_6 = _e153;
    let _e154 = (*bias_2);
    param_7 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e155;
    let _e156 = (*worldDepth_2);
    param_8 = _e156;
    let _e157 = (*d01_);
    param_9 = _e157;
    let _e158 = (*receiver_2);
    param_10 = _e158;
    let _e159 = (*bias_2);
    param_11 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e160;
    let _e161 = (*worldDepth_2);
    param_12 = _e161;
    let _e162 = (*d11_);
    param_13 = _e162;
    let _e163 = (*receiver_2);
    param_14 = _e163;
    let _e164 = (*bias_2);
    param_15 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e165;
    let _e166 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e166);
    let _e168 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e168);
    let _e170 = a;
    let _e171 = b;
    let _e172 = a;
    let _e174 = (*x);
    row0_ = (_e170 + ((_e171 - _e172) * _e174));
    let _e177 = c;
    let _e178 = d;
    let _e179 = c;
    let _e181 = (*x);
    row1_ = (_e177 + ((_e178 - _e179) * _e181));
    let _e184 = row0_;
    let _e185 = row1_;
    let _e186 = row0_;
    let _e188 = (*y);
    mean = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = a;
    let _e192 = a;
    let _e194 = b;
    let _e195 = b;
    let _e197 = a;
    let _e198 = a;
    let _e201 = (*x);
    sq0_ = ((_e191 * _e192) + (((_e194 * _e195) - (_e197 * _e198)) * _e201));
    let _e204 = c;
    let _e205 = c;
    let _e207 = d;
    let _e208 = d;
    let _e210 = c;
    let _e211 = c;
    let _e214 = (*x);
    sq1_ = ((_e204 * _e205) + (((_e207 * _e208) - (_e210 * _e211)) * _e214));
    let _e217 = sq0_;
    let _e218 = sq1_;
    let _e219 = sq0_;
    let _e221 = (*y);
    let _e224 = mean;
    let _e225 = mean;
    variance = ((_e217 + ((_e218 - _e219) * _e221)) - (_e224 * _e225));
    let _e228 = mean;
    let _e229 = variance;
    return (_e228 - (1.75f * _e229));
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

    let _e102 = (*q);
    let _e108 = textureLoad(shadowMap, vec2<i32>(_e102.x, _e102.y), i32(_e102.z), 0i);
    let _e109 = (*q);
    let _e110 = (_e109 + vec3<i32>(1i, 0i, 0i));
    let _e116 = textureLoad(shadowMap, vec2<i32>(_e110.x, _e110.y), i32(_e110.z), 0i);
    let _e117 = (*q);
    let _e118 = (_e117 + vec3<i32>(0i, 1i, 0i));
    let _e124 = textureLoad(shadowMap, vec2<i32>(_e118.x, _e118.y), i32(_e118.z), 0i);
    let _e125 = (*q);
    let _e126 = (_e125 + vec3<i32>(1i, 1i, 0i));
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*world_2);
    param_16 = _e133;
    param_17 = _e108.x;
    param_18 = _e116.x;
    param_19 = _e124.x;
    param_20 = _e132.x;
    let _e139 = (*f)[0u];
    param_21 = _e139;
    let _e141 = (*f)[1u];
    param_22 = _e141;
    let _e142 = (*z_2);
    param_23 = _e142;
    let _e143 = (*bias_3);
    param_24 = _e143;
    let _e144 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e144;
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
        let _e116 = c_1;
        if (_e116 < 3i) {
            let _e118 = c_1;
            let _e121 = unnamed.cascadeMVP[_e118];
            let _e122 = (*worldPos);
            p = (_e121 * vec4<f32>(_e122.x, _e122.y, _e122.z, 1f)).xyz;
            let _e130 = p[0u];
            let _e133 = p[1u];
            let _e136 = (max(abs(_e130), abs(_e133)) >= 0.99f);
            phi_623_ = _e136;
            if !(_e136) {
                let _e139 = p[2u];
                phi_623_ = (_e139 <= 0f);
            }
            let _e142 = phi_623_;
            phi_630_ = _e142;
            if !(_e142) {
                let _e145 = p[2u];
                phi_630_ = (_e145 >= 1f);
            }
            let _e148 = phi_630_;
            if _e148 {
                continue;
            }
            let _e149 = c_1;
            (*outCascade) = _e149;
            let _e150 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e150).y;
            let _e153 = p;
            let _e157 = edge;
            texel = ((_e153.xy + vec2(1f)) * (0.5f * f32(_e157)));
            let _e161 = texel;
            let _e162 = vec2<i32>(_e161);
            let _e163 = c_1;
            let _e166 = vec3<i32>(_e162.x, _e162.y, _e163);
            let _e172 = textureLoad(shadowMap, vec2<i32>(_e166.x, _e166.y), i32(_e166.z), 0i);
            world_3 = _e172.x;
            let _e174 = texel;
            let _e177 = vec2<i32>((_e174 - vec2(0.5f)));
            let _e178 = c_1;
            let _e182 = edge;
            q_1 = (vec3<i32>(_e177.x, _e177.y, _e178) + vec3<i32>(_e182, 0i, 0i));
            let _e185 = texel;
            f_1 = fract((_e185 - vec2(0.5f)));
            let _e189 = c_1;
            let _e190 = c_1;
            bias_4 = ((1.5f + (f32((_e189 * _e190)) * 2f)) / 8192f);
            let _e196 = q_1;
            param_25 = _e196;
            let _e197 = f_1;
            param_26 = _e197;
            let _e198 = world_3;
            param_27 = _e198;
            let _e200 = p[2u];
            param_28 = _e200;
            let _e201 = bias_4;
            param_29 = _e201;
            let _e202 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e202;
            let _e205 = unnamed.cascadeSplits[3u];
            if (_e205 <= 0f) {
                let _e207 = opaque_1;
                return _e207;
            }
            let _e208 = q_1;
            let _e209 = edge;
            param_30 = (_e208 + vec3<i32>(_e209, 0i, 0i));
            let _e212 = f_1;
            param_31 = _e212;
            let _e213 = world_3;
            param_32 = _e213;
            let _e215 = p[2u];
            param_33 = _e215;
            let _e216 = bias_4;
            param_34 = _e216;
            let _e217 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e217;
            let _e218 = opaque_1;
            param_35 = _e218;
            let _e219 = shell_1;
            param_36 = _e219;
            let _e220 = world_3;
            param_37 = _e220;
            let _e222 = p[2u];
            param_38 = _e222;
            let _e223 = bias_4;
            param_39 = _e223;
            let _e224 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e224;
        } else {
            break;
        }
        continuing {
            let _e225 = c_1;
            c_1 = (_e225 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e94 = (*rgb);
    let _e95 = shadowData_1;
    param_40 = _e95.xyz;
    let _e98 = shadowData_1[3u];
    param_41 = _e98;
    let _e99 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e100 = param_42;
    ignoredCascade = _e100;
    return (_e94 * _e99);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    if override_type_3_ {
        let _e91 = (*rgb_1);
        param_43 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_44 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e93;
    }
    let _e94 = (*rgb_1);
    return _e94;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e91 = (*rgb_2);
    let _e94 = unnamed.worldLightParams[0u];
    boosted = (_e91 * _e94);
    let _e97 = boosted[0u];
    let _e99 = boosted[1u];
    let _e101 = boosted[2u];
    peak = max(_e97, max(_e99, _e101));
    let _e104 = peak;
    if (_e104 > 1f) {
        let _e106 = peak;
        let _e107 = boosted;
        boosted = (_e107 / vec3(_e106));
    }
    let _e110 = boosted;
    return _e110;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e92 = (*c_2);
    (*c_2) = max(_e92, vec3<f32>(0f, 0f, 0f));
    let _e94 = (*c_2);
    cutoff = (_e94 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e96 = (*c_2);
    lo = (_e96 / vec3(12.92f));
    let _e99 = (*c_2);
    hi = pow(((_e99 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e104 = hi;
    let _e105 = lo;
    let _e106 = cutoff;
    return mix(_e104, _e105, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e106));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e116 = (*uv);
    let _e117 = textureSample(wired_bindless_images[(_e101 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    c_3 = _e117;
    let _e118 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e118))) == 0i) {
        let _e123 = c_3;
        param_45 = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_3[0u] = _e125.x;
        c_3[1u] = _e125.y;
        c_3[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_3;
        param_46 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e137.x;
        c_3[1u] = _e137.y;
        c_3[2u] = _e137.z;
    }
    let _e144 = c_3;
    return _e144;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_47: u32;
    var param_48: vec2<f32>;
    var param_49: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_50: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e104 = unnamed.packed_indices[0i][3u];
    let _e110 = unnamed.packed_indices[0i][3u];
    let _e115 = fog_tex_coord_1;
    let _e116 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e110 >> bitcast<u32>(12i)) & 255u)], _e115);
    fog = _e116;
    param_47 = 0u;
    let _e117 = frag_tex_coord0_1;
    param_48 = _e117;
    param_49 = 0i;
    let _e118 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e118;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e123 = sampledColor0_;
    let _e124 = frag_color;
    color0_ = (_e123 * _e124);
    let _e126 = color0_;
    base = _e126;
    let _e127 = color0_;
    base = _e127;
    let _e128 = base;
    param_50 = _e128.xyz;
    let _e130 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_50));
    base[0u] = _e130.x;
    base[1u] = _e130.y;
    base[2u] = _e130.z;
    if override_type_3_1 {
        let _e139 = unnamed.worldLightParams[1u];
        wetness = clamp(_e139, 0f, 1f);
        let _e143 = unnamed.worldLightParams[2u];
        frost = clamp(_e143, 0f, 1f);
        let _e145 = base;
        luminance = dot(_e145.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e148 = wetness;
        let _e150 = base;
        let _e152 = (_e150.xyz * mix(1f, 0.82f, _e148));
        base[0u] = _e152.x;
        base[1u] = _e152.y;
        base[2u] = _e152.z;
        let _e159 = base;
        let _e161 = luminance;
        let _e163 = luminance;
        let _e165 = luminance;
        let _e167 = frost;
        let _e170 = mix(_e159.xyz, vec3<f32>((_e161 * 0.88f), (_e163 * 0.94f), _e165), vec3((_e167 * 0.55f)));
        base[0u] = _e170.x;
        base[1u] = _e170.y;
        base[2u] = _e170.z;
    }
    let _e179 = unnamed.materialFactors[0u];
    if (_e179 >= 0f) {
        let _e182 = unnamed.materialBaseColor;
        let _e183 = base;
        base = (_e183 * _e182);
    }
    let _e185 = color0_;
    let _e188 = unnamed.emissionRadiance;
    let _e191 = base;
    let _e193 = (_e191.xyz + (_e185.xyz * _e188.xyz));
    base[0u] = _e193.x;
    base[1u] = _e193.y;
    base[2u] = _e193.z;
    let _e200 = wired_advanced_fog_enabled_u0028_();
    if _e200 {
        let _e201 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e201;
        if override_type_3_2 {
            let _e202 = fogAmount;
            let _e204 = base;
            let _e206 = (_e204.xyz * (1f - _e202));
            base[0u] = _e206.x;
            base[1u] = _e206.y;
            base[2u] = _e206.z;
        } else {
            if override_type_3_3 {
                let _e213 = fogAmount;
                let _e215 = base;
                base = (_e215 * (1f - _e213));
            } else {
                if override_type_3_4 {
                    let _e217 = fogAmount;
                    let _e220 = base[3u];
                    base[3u] = (_e220 * (1f - _e217));
                } else {
                    let _e223 = base;
                    let _e226 = unnamed.advancedFogColorDensity;
                    let _e228 = fogAmount;
                    let _e230 = mix(_e223.xyz, _e226.xyz, vec3(_e228));
                    base[0u] = _e230.x;
                    base[1u] = _e230.y;
                    base[2u] = _e230.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e237 = base;
            let _e240 = fog[3u];
            let _e242 = (_e237.xyz * (1f - _e240));
            base[0u] = _e242.x;
            base[1u] = _e242.y;
            base[2u] = _e242.z;
        } else {
            if override_type_3_6 {
                let _e249 = base;
                let _e251 = fog[3u];
                base = (_e249 * (1f - _e251));
            } else {
                if override_type_3_7 {
                    let _e255 = base[3u];
                    let _e257 = fog[3u];
                    base[3u] = (_e255 * (1f - _e257));
                } else {
                    let _e261 = base;
                    let _e262 = fog;
                    let _e264 = unnamed.fogColor;
                    let _e267 = fog[3u];
                    base = mix(_e261, (_e262 * _e264), vec4(_e267));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e271 = base[3u];
        if (_e271 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e273 = base;
            let _e275 = base;
            if (dot(_e273.xyz, _e275.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e279 = base;
    out_color = _e279;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e9 = out_color;
    return _e9;
}
