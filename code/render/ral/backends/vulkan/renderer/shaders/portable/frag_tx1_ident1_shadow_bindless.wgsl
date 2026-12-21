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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e85 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e85 + 0.5f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e92 = fogType;
    let _e95 = fogType;
    return (((_e90 > 0.5f) && (_e92 >= 1i)) && (_e95 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e85 = wired_advanced_fog_enabled_u0028_();
    if !(_e85) {
        return 0f;
    }
    let _e88 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e88, 0.000001f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e93 + 0.5f));
    let _e96 = fogType_1;
    if (_e96 == 1i) {
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e100 <= 0f) {
            return 0f;
        }
        let _e102 = viewDepth;
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e102 / _e105), 0f, 1f);
    }
    let _e110 = unnamed.advancedFogColorDensity[3u];
    let _e112 = viewDepth;
    opticalDepth = (max(_e110, 0f) * _e112);
    let _e114 = fogType_1;
    if (_e114 == 2i) {
        let _e116 = opticalDepth;
        return clamp((1f - exp(-(_e116))), 0f, 1f);
    }
    let _e121 = opticalDepth;
    let _e122 = opticalDepth;
    return clamp((1f - exp(-((_e121 * _e122)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e89 = (*worldDepth);
    let _e90 = (*receiver);
    let _e91 = (*bias);
    world = select(1f, 0.88f, (_e89 < (_e90 - _e91)));
    let _e95 = world;
    let _e96 = (*shell);
    let _e97 = world;
    filtered = (_e95 + ((_e96 - _e97) * 0.35f));
    let _e101 = (*opaque);
    let _e102 = filtered;
    let _e104 = (*opaque);
    let _e105 = filtered;
    return select(_e105, _e104, (_e101 < _e102));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_357_: bool;

    let _e89 = (*receiver_1);
    let _e90 = (*bias_1);
    z = (_e89 - _e90);
    let _e92 = (*worldDepth_1);
    let _e93 = z;
    world_1 = select(1f, 0.88f, (_e92 < _e93));
    let _e96 = (*modelDepth);
    let _e97 = z;
    let _e98 = (_e96 >= _e97);
    phi_357_ = _e98;
    if !(_e98) {
        let _e100 = (*worldDepth_1);
        let _e101 = (*modelDepth);
        let _e103 = (*worldDepth_1);
        let _e104 = z;
        phi_357_ = ((_e100 > _e101) && (_e103 < _e104));
    }
    let _e108 = phi_357_;
    if _e108 {
        let _e109 = world_1;
        return _e109;
    }
    let _e110 = (*receiver_1);
    let _e111 = (*modelDepth);
    gap = ((_e110 - _e111) * 8192f);
    let _e114 = world_1;
    let _e115 = gap;
    return (_e114 * (0.48f + (0.52f * smoothstep(80f, 112f, _e115))));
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

    let _e118 = (*receiver_2);
    let _e119 = (*bias_2);
    z_1 = (_e118 - _e119);
    let _e121 = (*d00_);
    let _e122 = z_1;
    let _e124 = (*d10_);
    let _e125 = z_1;
    let _e128 = (*d01_);
    let _e129 = z_1;
    let _e132 = (*d11_);
    let _e133 = z_1;
    if ((((_e121 >= _e122) && (_e124 >= _e125)) && (_e128 >= _e129)) && (_e132 >= _e133)) {
        let _e136 = (*worldDepth_2);
        let _e137 = z_1;
        return select(1f, 0.88f, (_e136 < _e137));
    }
    let _e140 = (*worldDepth_2);
    param = _e140;
    let _e141 = (*d00_);
    param_1 = _e141;
    let _e142 = (*receiver_2);
    param_2 = _e142;
    let _e143 = (*bias_2);
    param_3 = _e143;
    let _e144 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e144;
    let _e145 = (*worldDepth_2);
    param_4 = _e145;
    let _e146 = (*d10_);
    param_5 = _e146;
    let _e147 = (*receiver_2);
    param_6 = _e147;
    let _e148 = (*bias_2);
    param_7 = _e148;
    let _e149 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e149;
    let _e150 = (*worldDepth_2);
    param_8 = _e150;
    let _e151 = (*d01_);
    param_9 = _e151;
    let _e152 = (*receiver_2);
    param_10 = _e152;
    let _e153 = (*bias_2);
    param_11 = _e153;
    let _e154 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e154;
    let _e155 = (*worldDepth_2);
    param_12 = _e155;
    let _e156 = (*d11_);
    param_13 = _e156;
    let _e157 = (*receiver_2);
    param_14 = _e157;
    let _e158 = (*bias_2);
    param_15 = _e158;
    let _e159 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e159;
    let _e160 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e160);
    let _e162 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e162);
    let _e164 = a;
    let _e165 = b;
    let _e166 = a;
    let _e168 = (*x);
    row0_ = (_e164 + ((_e165 - _e166) * _e168));
    let _e171 = c;
    let _e172 = d;
    let _e173 = c;
    let _e175 = (*x);
    row1_ = (_e171 + ((_e172 - _e173) * _e175));
    let _e178 = row0_;
    let _e179 = row1_;
    let _e180 = row0_;
    let _e182 = (*y);
    mean = (_e178 + ((_e179 - _e180) * _e182));
    let _e185 = a;
    let _e186 = a;
    let _e188 = b;
    let _e189 = b;
    let _e191 = a;
    let _e192 = a;
    let _e195 = (*x);
    sq0_ = ((_e185 * _e186) + (((_e188 * _e189) - (_e191 * _e192)) * _e195));
    let _e198 = c;
    let _e199 = c;
    let _e201 = d;
    let _e202 = d;
    let _e204 = c;
    let _e205 = c;
    let _e208 = (*x);
    sq1_ = ((_e198 * _e199) + (((_e201 * _e202) - (_e204 * _e205)) * _e208));
    let _e211 = sq0_;
    let _e212 = sq1_;
    let _e213 = sq0_;
    let _e215 = (*y);
    let _e218 = mean;
    let _e219 = mean;
    variance = ((_e211 + ((_e212 - _e213) * _e215)) - (_e218 * _e219));
    let _e222 = mean;
    let _e223 = variance;
    return (_e222 - (1.75f * _e223));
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

    let _e96 = (*q);
    let _e102 = textureLoad(shadowMap, vec2<i32>(_e96.x, _e96.y), i32(_e96.z), 0i);
    let _e103 = (*q);
    let _e104 = (_e103 + vec3<i32>(1i, 0i, 0i));
    let _e110 = textureLoad(shadowMap, vec2<i32>(_e104.x, _e104.y), i32(_e104.z), 0i);
    let _e111 = (*q);
    let _e112 = (_e111 + vec3<i32>(0i, 1i, 0i));
    let _e118 = textureLoad(shadowMap, vec2<i32>(_e112.x, _e112.y), i32(_e112.z), 0i);
    let _e119 = (*q);
    let _e120 = (_e119 + vec3<i32>(1i, 1i, 0i));
    let _e126 = textureLoad(shadowMap, vec2<i32>(_e120.x, _e120.y), i32(_e120.z), 0i);
    let _e127 = (*world_2);
    param_16 = _e127;
    param_17 = _e102.x;
    param_18 = _e110.x;
    param_19 = _e118.x;
    param_20 = _e126.x;
    let _e133 = (*f)[0u];
    param_21 = _e133;
    let _e135 = (*f)[1u];
    param_22 = _e135;
    let _e136 = (*z_2);
    param_23 = _e136;
    let _e137 = (*bias_3);
    param_24 = _e137;
    let _e138 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e138;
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
        let _e110 = c_1;
        if (_e110 < 3i) {
            let _e112 = c_1;
            let _e115 = unnamed.cascadeMVP[_e112];
            let _e116 = (*worldPos);
            p = (_e115 * vec4<f32>(_e116.x, _e116.y, _e116.z, 1f)).xyz;
            let _e124 = p[0u];
            let _e127 = p[1u];
            let _e130 = (max(abs(_e124), abs(_e127)) >= 0.99f);
            phi_631_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_631_ = (_e133 <= 0f);
            }
            let _e136 = phi_631_;
            phi_638_ = _e136;
            if !(_e136) {
                let _e139 = p[2u];
                phi_638_ = (_e139 >= 1f);
            }
            let _e142 = phi_638_;
            if _e142 {
                continue;
            }
            let _e143 = c_1;
            (*outCascade) = _e143;
            let _e144 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e144).y;
            let _e147 = p;
            let _e151 = edge;
            texel = ((_e147.xy + vec2(1f)) * (0.5f * f32(_e151)));
            let _e155 = texel;
            let _e156 = vec2<i32>(_e155);
            let _e157 = c_1;
            let _e160 = vec3<i32>(_e156.x, _e156.y, _e157);
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            world_3 = _e166.x;
            let _e168 = texel;
            let _e171 = vec2<i32>((_e168 - vec2(0.5f)));
            let _e172 = c_1;
            let _e176 = edge;
            q_1 = (vec3<i32>(_e171.x, _e171.y, _e172) + vec3<i32>(_e176, 0i, 0i));
            let _e179 = texel;
            f_1 = fract((_e179 - vec2(0.5f)));
            let _e183 = c_1;
            let _e184 = c_1;
            bias_4 = ((1.5f + (f32((_e183 * _e184)) * 2f)) / 8192f);
            let _e190 = q_1;
            param_25 = _e190;
            let _e191 = f_1;
            param_26 = _e191;
            let _e192 = world_3;
            param_27 = _e192;
            let _e194 = p[2u];
            param_28 = _e194;
            let _e195 = bias_4;
            param_29 = _e195;
            let _e196 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e196;
            let _e199 = unnamed.cascadeSplits[3u];
            if (_e199 <= 0f) {
                let _e201 = opaque_1;
                return _e201;
            }
            let _e202 = q_1;
            let _e203 = edge;
            param_30 = (_e202 + vec3<i32>(_e203, 0i, 0i));
            let _e206 = f_1;
            param_31 = _e206;
            let _e207 = world_3;
            param_32 = _e207;
            let _e209 = p[2u];
            param_33 = _e209;
            let _e210 = bias_4;
            param_34 = _e210;
            let _e211 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e211;
            let _e212 = opaque_1;
            param_35 = _e212;
            let _e213 = shell_1;
            param_36 = _e213;
            let _e214 = world_3;
            param_37 = _e214;
            let _e216 = p[2u];
            param_38 = _e216;
            let _e217 = bias_4;
            param_39 = _e217;
            let _e218 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e218;
        } else {
            break;
        }
        continuing {
            let _e219 = c_1;
            c_1 = (_e219 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e88 = (*rgb);
    let _e89 = shadowData_1;
    param_40 = _e89.xyz;
    let _e92 = shadowData_1[3u];
    param_41 = _e92;
    let _e93 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e94 = param_42;
    ignoredCascade = _e94;
    return (_e88 * _e93);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e83 = (*staticLighting);
    return (_e83 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e88 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e88) {
        let _e90 = (*rgb_1);
        return _e90;
    }
    if override_type_3_ {
        let _e91 = (*rgb_1);
        param_44 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_45 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e93;
    }
    if override_type_3_1 {
        let _e94 = (*rgb_1);
        param_46 = _e94;
        let _e95 = frag_tex_coord1_1;
        param_47 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e96;
    }
    let _e97 = (*rgb_1);
    return _e97;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e85 = (*rgb_2);
    let _e88 = unnamed.worldLightParams[0u];
    boosted = (_e85 * _e88);
    let _e91 = boosted[0u];
    let _e93 = boosted[1u];
    let _e95 = boosted[2u];
    peak = max(_e91, max(_e93, _e95));
    let _e98 = peak;
    if (_e98 > 1f) {
        let _e100 = peak;
        let _e101 = boosted;
        boosted = (_e101 / vec3(_e100));
    }
    let _e104 = boosted;
    return _e104;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c_2);
    (*c_2) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c_2);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c_2);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c_2);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_3 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_3;
        param_48 = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e119.x;
        c_3[1u] = _e119.y;
        c_3[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_3;
        param_49 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e131.x;
        c_3[1u] = _e131.y;
        c_3[2u] = _e131.z;
    }
    let _e138 = c_3;
    return _e138;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_50: u32;
    var param_51: vec2<f32>;
    var param_52: i32;
    var sampledColor1_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_56: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_890_: bool;

    param_50 = 0u;
    let _e100 = frag_tex_coord0_1;
    param_51 = _e100;
    param_52 = 0i;
    let _e101 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor0_ = _e101;
    param_53 = 1u;
    let _e102 = frag_tex_coord1_1;
    param_54 = _e102;
    param_55 = 1i;
    let _e103 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor1_ = _e103;
    let _e104 = sampledColor0_;
    color0_ = _e104;
    if override_type_3_2 {
        let _e105 = sampledColor1_;
        color1_ = _e105;
        let _e106 = color0_;
        let _e108 = color1_;
        let _e110 = (_e106.xyz + _e108.xyz);
        let _e112 = color0_[3u];
        let _e114 = color1_[3u];
        base = vec4<f32>(_e110.x, _e110.y, _e110.z, (_e112 * _e114));
    } else {
        if override_type_3_3 {
            let _e120 = sampledColor1_;
            color1_1 = _e120;
            let _e121 = color0_;
            let _e123 = color1_1;
            let _e125 = (_e121.xyz + _e123.xyz);
            let _e127 = color0_[3u];
            let _e129 = color1_1[3u];
            base = vec4<f32>(_e125.x, _e125.y, _e125.z, (_e127 * _e129));
        } else {
            let _e135 = sampledColor1_;
            color1_2 = _e135;
            let _e136 = color0_;
            let _e138 = color1_2;
            let _e140 = (_e136.xyz * _e138.xyz);
            base[0u] = _e140.x;
            base[1u] = _e140.y;
            base[2u] = _e140.z;
            let _e148 = color0_[3u];
            let _e150 = color1_2[3u];
            base[3u] = (_e148 * _e150);
        }
    }
    let _e153 = base;
    param_56 = _e153.xyz;
    let _e155 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e155.x;
    base[1u] = _e155.y;
    base[2u] = _e155.z;
    phi_890_ = override_type_3_4;
    if override_type_3_4 {
        let _e163 = unnamed.worldLightParams;
        phi_890_ = any((_e163.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e168 = phi_890_;
    if _e168 {
        let _e171 = unnamed.worldLightParams[1u];
        wetness = clamp(_e171, 0f, 1f);
        let _e175 = unnamed.worldLightParams[2u];
        frost = clamp(_e175, 0f, 1f);
        let _e177 = base;
        luminance = dot(_e177.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e180 = wetness;
        let _e182 = base;
        let _e184 = (_e182.xyz * mix(1f, 0.82f, _e180));
        base[0u] = _e184.x;
        base[1u] = _e184.y;
        base[2u] = _e184.z;
        let _e191 = base;
        let _e193 = luminance;
        let _e195 = luminance;
        let _e197 = luminance;
        let _e199 = frost;
        let _e202 = mix(_e191.xyz, vec3<f32>((_e193 * 0.88f), (_e195 * 0.94f), _e197), vec3((_e199 * 0.55f)));
        base[0u] = _e202.x;
        base[1u] = _e202.y;
        base[2u] = _e202.z;
    }
    let _e211 = unnamed.materialFactors[0u];
    if (_e211 >= 0f) {
        let _e214 = unnamed.materialBaseColor;
        let _e215 = base;
        base = (_e215 * _e214);
    }
    let _e217 = color0_;
    let _e220 = unnamed.emissionRadiance;
    let _e223 = base;
    let _e225 = (_e223.xyz + (_e217.xyz * _e220.xyz));
    base[0u] = _e225.x;
    base[1u] = _e225.y;
    base[2u] = _e225.z;
    let _e232 = wired_advanced_fog_enabled_u0028_();
    if _e232 {
        let _e233 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e233;
        let _e234 = base;
        let _e237 = unnamed.advancedFogColorDensity;
        let _e239 = fogAmount;
        let _e241 = mix(_e234.xyz, _e237.xyz, vec3(_e239));
        base[0u] = _e241.x;
        base[1u] = _e241.y;
        base[2u] = _e241.z;
    }
    if override_type_3_5 {
        let _e249 = base[3u];
        if (_e249 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e251 = base;
            let _e253 = base;
            if (dot(_e251.xyz, _e253.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e257 = base;
    out_color = _e257;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
