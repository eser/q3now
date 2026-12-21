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
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e97 + 0.5f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e104 = fogType;
    let _e107 = fogType;
    return (((_e102 > 0.5f) && (_e104 >= 1i)) && (_e107 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e97 = wired_advanced_fog_enabled_u0028_();
    if !(_e97) {
        return 0f;
    }
    let _e100 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e100, 0.000001f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e105 + 0.5f));
    let _e108 = fogType_1;
    if (_e108 == 1i) {
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e112 <= 0f) {
            return 0f;
        }
        let _e114 = viewDepth;
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e114 / _e117), 0f, 1f);
    }
    let _e122 = unnamed.advancedFogColorDensity[3u];
    let _e124 = viewDepth;
    opticalDepth = (max(_e122, 0f) * _e124);
    let _e126 = fogType_1;
    if (_e126 == 2i) {
        let _e128 = opticalDepth;
        return clamp((1f - exp(-(_e128))), 0f, 1f);
    }
    let _e133 = opticalDepth;
    let _e134 = opticalDepth;
    return clamp((1f - exp(-((_e133 * _e134)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e101 = (*worldDepth);
    let _e102 = (*receiver);
    let _e103 = (*bias);
    world = select(1f, 0.88f, (_e101 < (_e102 - _e103)));
    let _e107 = world;
    let _e108 = (*shell);
    let _e109 = world;
    filtered = (_e107 + ((_e108 - _e109) * 0.35f));
    let _e113 = (*opaque);
    let _e114 = filtered;
    let _e116 = (*opaque);
    let _e117 = filtered;
    return select(_e117, _e116, (_e113 < _e114));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_349_: bool;

    let _e101 = (*receiver_1);
    let _e102 = (*bias_1);
    z = (_e101 - _e102);
    let _e104 = (*worldDepth_1);
    let _e105 = z;
    world_1 = select(1f, 0.88f, (_e104 < _e105));
    let _e108 = (*modelDepth);
    let _e109 = z;
    let _e110 = (_e108 >= _e109);
    phi_349_ = _e110;
    if !(_e110) {
        let _e112 = (*worldDepth_1);
        let _e113 = (*modelDepth);
        let _e115 = (*worldDepth_1);
        let _e116 = z;
        phi_349_ = ((_e112 > _e113) && (_e115 < _e116));
    }
    let _e120 = phi_349_;
    if _e120 {
        let _e121 = world_1;
        return _e121;
    }
    let _e122 = (*receiver_1);
    let _e123 = (*modelDepth);
    gap = ((_e122 - _e123) * 8192f);
    let _e126 = world_1;
    let _e127 = gap;
    return (_e126 * (0.48f + (0.52f * smoothstep(80f, 112f, _e127))));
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

    let _e130 = (*receiver_2);
    let _e131 = (*bias_2);
    z_1 = (_e130 - _e131);
    let _e133 = (*d00_);
    let _e134 = z_1;
    let _e136 = (*d10_);
    let _e137 = z_1;
    let _e140 = (*d01_);
    let _e141 = z_1;
    let _e144 = (*d11_);
    let _e145 = z_1;
    if ((((_e133 >= _e134) && (_e136 >= _e137)) && (_e140 >= _e141)) && (_e144 >= _e145)) {
        let _e148 = (*worldDepth_2);
        let _e149 = z_1;
        return select(1f, 0.88f, (_e148 < _e149));
    }
    let _e152 = (*worldDepth_2);
    param = _e152;
    let _e153 = (*d00_);
    param_1 = _e153;
    let _e154 = (*receiver_2);
    param_2 = _e154;
    let _e155 = (*bias_2);
    param_3 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e156;
    let _e157 = (*worldDepth_2);
    param_4 = _e157;
    let _e158 = (*d10_);
    param_5 = _e158;
    let _e159 = (*receiver_2);
    param_6 = _e159;
    let _e160 = (*bias_2);
    param_7 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e161;
    let _e162 = (*worldDepth_2);
    param_8 = _e162;
    let _e163 = (*d01_);
    param_9 = _e163;
    let _e164 = (*receiver_2);
    param_10 = _e164;
    let _e165 = (*bias_2);
    param_11 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e166;
    let _e167 = (*worldDepth_2);
    param_12 = _e167;
    let _e168 = (*d11_);
    param_13 = _e168;
    let _e169 = (*receiver_2);
    param_14 = _e169;
    let _e170 = (*bias_2);
    param_15 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e171;
    let _e172 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e172);
    let _e174 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e174);
    let _e176 = a;
    let _e177 = b;
    let _e178 = a;
    let _e180 = (*x);
    row0_ = (_e176 + ((_e177 - _e178) * _e180));
    let _e183 = c;
    let _e184 = d;
    let _e185 = c;
    let _e187 = (*x);
    row1_ = (_e183 + ((_e184 - _e185) * _e187));
    let _e190 = row0_;
    let _e191 = row1_;
    let _e192 = row0_;
    let _e194 = (*y);
    mean = (_e190 + ((_e191 - _e192) * _e194));
    let _e197 = a;
    let _e198 = a;
    let _e200 = b;
    let _e201 = b;
    let _e203 = a;
    let _e204 = a;
    let _e207 = (*x);
    sq0_ = ((_e197 * _e198) + (((_e200 * _e201) - (_e203 * _e204)) * _e207));
    let _e210 = c;
    let _e211 = c;
    let _e213 = d;
    let _e214 = d;
    let _e216 = c;
    let _e217 = c;
    let _e220 = (*x);
    sq1_ = ((_e210 * _e211) + (((_e213 * _e214) - (_e216 * _e217)) * _e220));
    let _e223 = sq0_;
    let _e224 = sq1_;
    let _e225 = sq0_;
    let _e227 = (*y);
    let _e230 = mean;
    let _e231 = mean;
    variance = ((_e223 + ((_e224 - _e225) * _e227)) - (_e230 * _e231));
    let _e234 = mean;
    let _e235 = variance;
    return (_e234 - (1.75f * _e235));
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

    let _e108 = (*q);
    let _e114 = textureLoad(shadowMap, vec2<i32>(_e108.x, _e108.y), i32(_e108.z), 0i);
    let _e115 = (*q);
    let _e116 = (_e115 + vec3<i32>(1i, 0i, 0i));
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*q);
    let _e124 = (_e123 + vec3<i32>(0i, 1i, 0i));
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*q);
    let _e132 = (_e131 + vec3<i32>(1i, 1i, 0i));
    let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
    let _e139 = (*world_2);
    param_16 = _e139;
    param_17 = _e114.x;
    param_18 = _e122.x;
    param_19 = _e130.x;
    param_20 = _e138.x;
    let _e145 = (*f)[0u];
    param_21 = _e145;
    let _e147 = (*f)[1u];
    param_22 = _e147;
    let _e148 = (*z_2);
    param_23 = _e148;
    let _e149 = (*bias_3);
    param_24 = _e149;
    let _e150 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e150;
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
        let _e122 = c_1;
        if (_e122 < 3i) {
            let _e124 = c_1;
            let _e127 = unnamed.cascadeMVP[_e124];
            let _e128 = (*worldPos);
            p = (_e127 * vec4<f32>(_e128.x, _e128.y, _e128.z, 1f)).xyz;
            let _e136 = p[0u];
            let _e139 = p[1u];
            let _e142 = (max(abs(_e136), abs(_e139)) >= 0.99f);
            phi_623_ = _e142;
            if !(_e142) {
                let _e145 = p[2u];
                phi_623_ = (_e145 <= 0f);
            }
            let _e148 = phi_623_;
            phi_630_ = _e148;
            if !(_e148) {
                let _e151 = p[2u];
                phi_630_ = (_e151 >= 1f);
            }
            let _e154 = phi_630_;
            if _e154 {
                continue;
            }
            let _e155 = c_1;
            (*outCascade) = _e155;
            let _e156 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e156).y;
            let _e159 = p;
            let _e163 = edge;
            texel = ((_e159.xy + vec2(1f)) * (0.5f * f32(_e163)));
            let _e167 = texel;
            let _e168 = vec2<i32>(_e167);
            let _e169 = c_1;
            let _e172 = vec3<i32>(_e168.x, _e168.y, _e169);
            let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
            world_3 = _e178.x;
            let _e180 = texel;
            let _e183 = vec2<i32>((_e180 - vec2(0.5f)));
            let _e184 = c_1;
            let _e188 = edge;
            q_1 = (vec3<i32>(_e183.x, _e183.y, _e184) + vec3<i32>(_e188, 0i, 0i));
            let _e191 = texel;
            f_1 = fract((_e191 - vec2(0.5f)));
            let _e195 = c_1;
            let _e196 = c_1;
            bias_4 = ((1.5f + (f32((_e195 * _e196)) * 2f)) / 8192f);
            let _e202 = q_1;
            param_25 = _e202;
            let _e203 = f_1;
            param_26 = _e203;
            let _e204 = world_3;
            param_27 = _e204;
            let _e206 = p[2u];
            param_28 = _e206;
            let _e207 = bias_4;
            param_29 = _e207;
            let _e208 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e208;
            let _e211 = unnamed.cascadeSplits[3u];
            if (_e211 <= 0f) {
                let _e213 = opaque_1;
                return _e213;
            }
            let _e214 = q_1;
            let _e215 = edge;
            param_30 = (_e214 + vec3<i32>(_e215, 0i, 0i));
            let _e218 = f_1;
            param_31 = _e218;
            let _e219 = world_3;
            param_32 = _e219;
            let _e221 = p[2u];
            param_33 = _e221;
            let _e222 = bias_4;
            param_34 = _e222;
            let _e223 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e223;
            let _e224 = opaque_1;
            param_35 = _e224;
            let _e225 = shell_1;
            param_36 = _e225;
            let _e226 = world_3;
            param_37 = _e226;
            let _e228 = p[2u];
            param_38 = _e228;
            let _e229 = bias_4;
            param_39 = _e229;
            let _e230 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e230;
        } else {
            break;
        }
        continuing {
            let _e231 = c_1;
            c_1 = (_e231 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e100 = (*rgb);
    let _e101 = shadowData_1;
    param_40 = _e101.xyz;
    let _e104 = shadowData_1[3u];
    param_41 = _e104;
    let _e105 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e106 = param_42;
    ignoredCascade = _e106;
    return (_e100 * _e105);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;
    var param_47: vec3<f32>;
    var param_48: vec2<f32>;

    if override_type_3_ {
        let _e101 = (*rgb_1);
        param_43 = _e101;
        let _e102 = frag_tex_coord0_1;
        param_44 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e103;
    }
    if override_type_3_1 {
        let _e104 = (*rgb_1);
        param_45 = _e104;
        let _e105 = frag_tex_coord1_1;
        param_46 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e106;
    }
    if override_type_3_2 {
        let _e107 = (*rgb_1);
        param_47 = _e107;
        let _e108 = frag_tex_coord2_1;
        param_48 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_47), (&param_48));
        return _e109;
    }
    let _e110 = (*rgb_1);
    return _e110;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e97 = (*rgb_2);
    let _e100 = unnamed.worldLightParams[0u];
    boosted = (_e97 * _e100);
    let _e103 = boosted[0u];
    let _e105 = boosted[1u];
    let _e107 = boosted[2u];
    peak = max(_e103, max(_e105, _e107));
    let _e110 = peak;
    if (_e110 > 1f) {
        let _e112 = peak;
        let _e113 = boosted;
        boosted = (_e113 / vec3(_e112));
    }
    let _e116 = boosted;
    return _e116;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c_2);
    (*c_2) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c_2);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c_2);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c_2);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_3 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_3;
        param_49 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e131.x;
        c_3[1u] = _e131.y;
        c_3[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_3;
        param_50 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e143.x;
        c_3[1u] = _e143.y;
        c_3[2u] = _e143.z;
    }
    let _e150 = c_3;
    return _e150;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_51: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var sampledColor1_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor2_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_61: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e125 = unnamed.packed_indices[0i][3u];
    let _e131 = unnamed.packed_indices[0i][3u];
    let _e136 = fog_tex_coord_1;
    let _e137 = textureSample(wired_bindless_images[(_e125 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    fog = _e137;
    let _e138 = frag_color0In_1;
    param_51 = _e138.xyz;
    let _e140 = sRGBToLinear_u0028_vf3_u003b((&param_51));
    let _e142 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e140.x, _e140.y, _e140.z, _e142);
    param_52 = 0u;
    let _e147 = frag_tex_coord0_1;
    param_53 = _e147;
    param_54 = 0i;
    let _e148 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e148;
    param_55 = 1u;
    let _e149 = frag_tex_coord1_1;
    param_56 = _e149;
    param_57 = 1i;
    let _e150 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor1_ = _e150;
    param_58 = 2u;
    let _e151 = frag_tex_coord2_1;
    param_59 = _e151;
    param_60 = 2i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor2_ = _e152;
    let _e153 = sampledColor0_;
    let _e154 = frag_color0_;
    color0_ = (_e153 * _e154);
    if override_type_3_3 {
        let _e156 = sampledColor1_;
        color1_ = _e156;
        let _e157 = sampledColor2_;
        color2_ = _e157;
        let _e158 = color0_;
        let _e160 = color1_;
        let _e163 = color2_;
        let _e165 = ((_e158.xyz + _e160.xyz) + _e163.xyz);
        let _e167 = color0_[3u];
        let _e169 = color1_[3u];
        let _e172 = color2_[3u];
        base = vec4<f32>(_e165.x, _e165.y, _e165.z, ((_e167 * _e169) * _e172));
    } else {
        if override_type_3_4 {
            let _e178 = sampledColor1_;
            let _e179 = frag_color0_;
            color1_1 = (_e178 * _e179);
            let _e181 = sampledColor2_;
            let _e182 = frag_color0_;
            color2_1 = (_e181 * _e182);
            let _e184 = color0_;
            let _e186 = color1_1;
            let _e189 = color2_1;
            let _e191 = ((_e184.xyz + _e186.xyz) + _e189.xyz);
            let _e193 = color0_[3u];
            let _e195 = color1_1[3u];
            let _e198 = color2_1[3u];
            base = vec4<f32>(_e191.x, _e191.y, _e191.z, ((_e193 * _e195) * _e198));
        } else {
            let _e204 = sampledColor1_;
            color1_2 = _e204;
            let _e205 = sampledColor2_;
            color2_2 = _e205;
            let _e206 = color0_;
            let _e208 = color1_2;
            let _e211 = color2_2;
            let _e213 = ((_e206.xyz * _e208.xyz) * _e211.xyz);
            base[0u] = _e213.x;
            base[1u] = _e213.y;
            base[2u] = _e213.z;
            let _e221 = color0_[3u];
            let _e223 = color1_2[3u];
            let _e226 = color2_2[3u];
            base[3u] = ((_e221 * _e223) * _e226);
        }
    }
    let _e229 = base;
    param_61 = _e229.xyz;
    let _e231 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e231.x;
    base[1u] = _e231.y;
    base[2u] = _e231.z;
    if override_type_3_5 {
        let _e240 = unnamed.worldLightParams[1u];
        wetness = clamp(_e240, 0f, 1f);
        let _e244 = unnamed.worldLightParams[2u];
        frost = clamp(_e244, 0f, 1f);
        let _e246 = base;
        luminance = dot(_e246.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e249 = wetness;
        let _e251 = base;
        let _e253 = (_e251.xyz * mix(1f, 0.82f, _e249));
        base[0u] = _e253.x;
        base[1u] = _e253.y;
        base[2u] = _e253.z;
        let _e260 = base;
        let _e262 = luminance;
        let _e264 = luminance;
        let _e266 = luminance;
        let _e268 = frost;
        let _e271 = mix(_e260.xyz, vec3<f32>((_e262 * 0.88f), (_e264 * 0.94f), _e266), vec3((_e268 * 0.55f)));
        base[0u] = _e271.x;
        base[1u] = _e271.y;
        base[2u] = _e271.z;
    }
    let _e280 = unnamed.materialFactors[0u];
    if (_e280 >= 0f) {
        let _e283 = unnamed.materialBaseColor;
        let _e284 = base;
        base = (_e284 * _e283);
    }
    let _e286 = color0_;
    let _e289 = unnamed.emissionRadiance;
    let _e292 = base;
    let _e294 = (_e292.xyz + (_e286.xyz * _e289.xyz));
    base[0u] = _e294.x;
    base[1u] = _e294.y;
    base[2u] = _e294.z;
    let _e301 = wired_advanced_fog_enabled_u0028_();
    if _e301 {
        let _e302 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e302;
        if override_type_3_6 {
            let _e303 = fogAmount;
            let _e305 = base;
            let _e307 = (_e305.xyz * (1f - _e303));
            base[0u] = _e307.x;
            base[1u] = _e307.y;
            base[2u] = _e307.z;
        } else {
            if override_type_3_7 {
                let _e314 = fogAmount;
                let _e316 = base;
                base = (_e316 * (1f - _e314));
            } else {
                if override_type_3_8 {
                    let _e318 = fogAmount;
                    let _e321 = base[3u];
                    base[3u] = (_e321 * (1f - _e318));
                } else {
                    let _e324 = base;
                    let _e327 = unnamed.advancedFogColorDensity;
                    let _e329 = fogAmount;
                    let _e331 = mix(_e324.xyz, _e327.xyz, vec3(_e329));
                    base[0u] = _e331.x;
                    base[1u] = _e331.y;
                    base[2u] = _e331.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e338 = base;
            let _e341 = fog[3u];
            let _e343 = (_e338.xyz * (1f - _e341));
            base[0u] = _e343.x;
            base[1u] = _e343.y;
            base[2u] = _e343.z;
        } else {
            if override_type_3_10 {
                let _e350 = base;
                let _e352 = fog[3u];
                base = (_e350 * (1f - _e352));
            } else {
                if override_type_3_11 {
                    let _e356 = base[3u];
                    let _e358 = fog[3u];
                    base[3u] = (_e356 * (1f - _e358));
                } else {
                    let _e362 = base;
                    let _e363 = fog;
                    let _e365 = unnamed.fogColor;
                    let _e368 = fog[3u];
                    base = mix(_e362, (_e363 * _e365), vec4(_e368));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e372 = base[3u];
        if (_e372 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e374 = base;
            let _e376 = base;
            if (dot(_e374.xyz, _e376.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e380 = base;
    out_color = _e380;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e15 = out_color;
    return _e15;
}
