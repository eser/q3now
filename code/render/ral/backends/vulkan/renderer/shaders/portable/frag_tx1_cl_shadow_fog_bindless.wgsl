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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_11: bool = (acff == 1i);
override override_type_3_12: bool = (acff == 2i);
override override_type_3_13: bool = (acff == 3i);
override override_type_3_14: bool = (acff == 1i);
override override_type_3_15: bool = (acff == 2i);
override override_type_3_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_17: bool = (discard_mode == 1i);
override override_type_3_18: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e105 + 0.5f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e112 = fogType;
    let _e115 = fogType;
    return (((_e110 > 0.5f) && (_e112 >= 1i)) && (_e115 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e105 = wired_advanced_fog_enabled_u0028_();
    if !(_e105) {
        return 0f;
    }
    let _e108 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e108, 0.000001f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e113 + 0.5f));
    let _e116 = fogType_1;
    if (_e116 == 1i) {
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e120 <= 0f) {
            return 0f;
        }
        let _e122 = viewDepth;
        let _e125 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e122 / _e125), 0f, 1f);
    }
    let _e130 = unnamed.advancedFogColorDensity[3u];
    let _e132 = viewDepth;
    opticalDepth = (max(_e130, 0f) * _e132);
    let _e134 = fogType_1;
    if (_e134 == 2i) {
        let _e136 = opticalDepth;
        return clamp((1f - exp(-(_e136))), 0f, 1f);
    }
    let _e141 = opticalDepth;
    let _e142 = opticalDepth;
    return clamp((1f - exp(-((_e141 * _e142)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e109 = (*worldDepth);
    let _e110 = (*receiver);
    let _e111 = (*bias);
    world = select(1f, 0.88f, (_e109 < (_e110 - _e111)));
    let _e115 = world;
    let _e116 = (*shell);
    let _e117 = world;
    filtered = (_e115 + ((_e116 - _e117) * 0.35f));
    let _e121 = (*opaque);
    let _e122 = filtered;
    let _e124 = (*opaque);
    let _e125 = filtered;
    return select(_e125, _e124, (_e121 < _e122));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_349_: bool;

    let _e109 = (*receiver_1);
    let _e110 = (*bias_1);
    z = (_e109 - _e110);
    let _e112 = (*worldDepth_1);
    let _e113 = z;
    world_1 = select(1f, 0.88f, (_e112 < _e113));
    let _e116 = (*modelDepth);
    let _e117 = z;
    let _e118 = (_e116 >= _e117);
    phi_349_ = _e118;
    if !(_e118) {
        let _e120 = (*worldDepth_1);
        let _e121 = (*modelDepth);
        let _e123 = (*worldDepth_1);
        let _e124 = z;
        phi_349_ = ((_e120 > _e121) && (_e123 < _e124));
    }
    let _e128 = phi_349_;
    if _e128 {
        let _e129 = world_1;
        return _e129;
    }
    let _e130 = (*receiver_1);
    let _e131 = (*modelDepth);
    gap = ((_e130 - _e131) * 8192f);
    let _e134 = world_1;
    let _e135 = gap;
    return (_e134 * (0.48f + (0.52f * smoothstep(80f, 112f, _e135))));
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

    let _e138 = (*receiver_2);
    let _e139 = (*bias_2);
    z_1 = (_e138 - _e139);
    let _e141 = (*d00_);
    let _e142 = z_1;
    let _e144 = (*d10_);
    let _e145 = z_1;
    let _e148 = (*d01_);
    let _e149 = z_1;
    let _e152 = (*d11_);
    let _e153 = z_1;
    if ((((_e141 >= _e142) && (_e144 >= _e145)) && (_e148 >= _e149)) && (_e152 >= _e153)) {
        let _e156 = (*worldDepth_2);
        let _e157 = z_1;
        return select(1f, 0.88f, (_e156 < _e157));
    }
    let _e160 = (*worldDepth_2);
    param = _e160;
    let _e161 = (*d00_);
    param_1 = _e161;
    let _e162 = (*receiver_2);
    param_2 = _e162;
    let _e163 = (*bias_2);
    param_3 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e164;
    let _e165 = (*worldDepth_2);
    param_4 = _e165;
    let _e166 = (*d10_);
    param_5 = _e166;
    let _e167 = (*receiver_2);
    param_6 = _e167;
    let _e168 = (*bias_2);
    param_7 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e169;
    let _e170 = (*worldDepth_2);
    param_8 = _e170;
    let _e171 = (*d01_);
    param_9 = _e171;
    let _e172 = (*receiver_2);
    param_10 = _e172;
    let _e173 = (*bias_2);
    param_11 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e174;
    let _e175 = (*worldDepth_2);
    param_12 = _e175;
    let _e176 = (*d11_);
    param_13 = _e176;
    let _e177 = (*receiver_2);
    param_14 = _e177;
    let _e178 = (*bias_2);
    param_15 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e179;
    let _e180 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e180);
    let _e182 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e182);
    let _e184 = a;
    let _e185 = b;
    let _e186 = a;
    let _e188 = (*x);
    row0_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = c;
    let _e192 = d;
    let _e193 = c;
    let _e195 = (*x);
    row1_ = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = row0_;
    let _e199 = row1_;
    let _e200 = row0_;
    let _e202 = (*y);
    mean = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = a;
    let _e206 = a;
    let _e208 = b;
    let _e209 = b;
    let _e211 = a;
    let _e212 = a;
    let _e215 = (*x);
    sq0_ = ((_e205 * _e206) + (((_e208 * _e209) - (_e211 * _e212)) * _e215));
    let _e218 = c;
    let _e219 = c;
    let _e221 = d;
    let _e222 = d;
    let _e224 = c;
    let _e225 = c;
    let _e228 = (*x);
    sq1_ = ((_e218 * _e219) + (((_e221 * _e222) - (_e224 * _e225)) * _e228));
    let _e231 = sq0_;
    let _e232 = sq1_;
    let _e233 = sq0_;
    let _e235 = (*y);
    let _e238 = mean;
    let _e239 = mean;
    variance = ((_e231 + ((_e232 - _e233) * _e235)) - (_e238 * _e239));
    let _e242 = mean;
    let _e243 = variance;
    return (_e242 - (1.75f * _e243));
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

    let _e116 = (*q);
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*q);
    let _e124 = (_e123 + vec3<i32>(1i, 0i, 0i));
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*q);
    let _e132 = (_e131 + vec3<i32>(0i, 1i, 0i));
    let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
    let _e139 = (*q);
    let _e140 = (_e139 + vec3<i32>(1i, 1i, 0i));
    let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
    let _e147 = (*world_2);
    param_16 = _e147;
    param_17 = _e122.x;
    param_18 = _e130.x;
    param_19 = _e138.x;
    param_20 = _e146.x;
    let _e153 = (*f)[0u];
    param_21 = _e153;
    let _e155 = (*f)[1u];
    param_22 = _e155;
    let _e156 = (*z_2);
    param_23 = _e156;
    let _e157 = (*bias_3);
    param_24 = _e157;
    let _e158 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e158;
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
        let _e130 = c_1;
        if (_e130 < 3i) {
            let _e132 = c_1;
            let _e135 = unnamed.cascadeMVP[_e132];
            let _e136 = (*worldPos);
            p = (_e135 * vec4<f32>(_e136.x, _e136.y, _e136.z, 1f)).xyz;
            let _e144 = p[0u];
            let _e147 = p[1u];
            let _e150 = (max(abs(_e144), abs(_e147)) >= 0.99f);
            phi_623_ = _e150;
            if !(_e150) {
                let _e153 = p[2u];
                phi_623_ = (_e153 <= 0f);
            }
            let _e156 = phi_623_;
            phi_630_ = _e156;
            if !(_e156) {
                let _e159 = p[2u];
                phi_630_ = (_e159 >= 1f);
            }
            let _e162 = phi_630_;
            if _e162 {
                continue;
            }
            let _e163 = c_1;
            (*outCascade) = _e163;
            let _e164 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e164).y;
            let _e167 = p;
            let _e171 = edge;
            texel = ((_e167.xy + vec2(1f)) * (0.5f * f32(_e171)));
            let _e175 = texel;
            let _e176 = vec2<i32>(_e175);
            let _e177 = c_1;
            let _e180 = vec3<i32>(_e176.x, _e176.y, _e177);
            let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
            world_3 = _e186.x;
            let _e188 = texel;
            let _e191 = vec2<i32>((_e188 - vec2(0.5f)));
            let _e192 = c_1;
            let _e196 = edge;
            q_1 = (vec3<i32>(_e191.x, _e191.y, _e192) + vec3<i32>(_e196, 0i, 0i));
            let _e199 = texel;
            f_1 = fract((_e199 - vec2(0.5f)));
            let _e203 = c_1;
            let _e204 = c_1;
            bias_4 = ((1.5f + (f32((_e203 * _e204)) * 2f)) / 8192f);
            let _e210 = q_1;
            param_25 = _e210;
            let _e211 = f_1;
            param_26 = _e211;
            let _e212 = world_3;
            param_27 = _e212;
            let _e214 = p[2u];
            param_28 = _e214;
            let _e215 = bias_4;
            param_29 = _e215;
            let _e216 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e216;
            let _e219 = unnamed.cascadeSplits[3u];
            if (_e219 <= 0f) {
                let _e221 = opaque_1;
                return _e221;
            }
            let _e222 = q_1;
            let _e223 = edge;
            param_30 = (_e222 + vec3<i32>(_e223, 0i, 0i));
            let _e226 = f_1;
            param_31 = _e226;
            let _e227 = world_3;
            param_32 = _e227;
            let _e229 = p[2u];
            param_33 = _e229;
            let _e230 = bias_4;
            param_34 = _e230;
            let _e231 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e231;
            let _e232 = opaque_1;
            param_35 = _e232;
            let _e233 = shell_1;
            param_36 = _e233;
            let _e234 = world_3;
            param_37 = _e234;
            let _e236 = p[2u];
            param_38 = _e236;
            let _e237 = bias_4;
            param_39 = _e237;
            let _e238 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e238;
        } else {
            break;
        }
        continuing {
            let _e239 = c_1;
            c_1 = (_e239 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e108 = (*rgb);
    let _e109 = shadowData_1;
    param_40 = _e109.xyz;
    let _e112 = shadowData_1[3u];
    param_41 = _e112;
    let _e113 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e114 = param_42;
    ignoredCascade = _e114;
    return (_e108 * _e113);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;

    if override_type_3_ {
        let _e107 = (*rgb_1);
        param_43 = _e107;
        let _e108 = frag_tex_coord0_1;
        param_44 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e109;
    }
    if override_type_3_1 {
        let _e110 = (*rgb_1);
        param_45 = _e110;
        let _e111 = frag_tex_coord1_1;
        param_46 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e112;
    }
    let _e113 = (*rgb_1);
    return _e113;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e105 = (*rgb_2);
    let _e108 = unnamed.worldLightParams[0u];
    boosted = (_e105 * _e108);
    let _e111 = boosted[0u];
    let _e113 = boosted[1u];
    let _e115 = boosted[2u];
    peak = max(_e111, max(_e113, _e115));
    let _e118 = peak;
    if (_e118 > 1f) {
        let _e120 = peak;
        let _e121 = boosted;
        boosted = (_e121 / vec3(_e120));
    }
    let _e124 = boosted;
    return _e124;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e106 = (*c_2);
    (*c_2) = max(_e106, vec3<f32>(0f, 0f, 0f));
    let _e108 = (*c_2);
    cutoff = (_e108 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e110 = (*c_2);
    lo = (_e110 / vec3(12.92f));
    let _e113 = (*c_2);
    hi = pow(((_e113 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e118 = hi;
    let _e119 = lo;
    let _e120 = cutoff;
    return mix(_e118, _e119, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e120));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e118 = (*role);
    let _e120 = (*role);
    let _e125 = unnamed.packed_indices[(_e118 / 4u)][(_e120 % 4u)];
    let _e130 = (*uv);
    let _e131 = textureSample(wired_bindless_images[(_e115 & 4095u)], wired_bindless_samplers[((_e125 >> bitcast<u32>(12i)) & 255u)], _e130);
    c_3 = _e131;
    let _e132 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e132))) == 0i) {
        let _e137 = c_3;
        param_47 = _e137.xyz;
        let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e139.x;
        c_3[1u] = _e139.y;
        c_3[2u] = _e139.z;
    }
    let _e146 = (*slot);
    if (lightmap_slot == (_e146 + 1i)) {
        let _e149 = c_3;
        param_48 = _e149.xyz;
        let _e151 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e151.x;
        c_3[1u] = _e151.y;
        c_3[2u] = _e151.z;
    }
    let _e158 = c_3;
    return _e158;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_49: vec3<f32>;
    var frag_color1_: vec4<f32>;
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
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_57: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e132 = unnamed.packed_indices[0i][3u];
    let _e138 = unnamed.packed_indices[0i][3u];
    let _e143 = fog_tex_coord_1;
    let _e144 = textureSample(wired_bindless_images[(_e132 & 4095u)], wired_bindless_samplers[((_e138 >> bitcast<u32>(12i)) & 255u)], _e143);
    fog = _e144;
    let _e145 = frag_color0In_1;
    param_49 = _e145.xyz;
    let _e147 = sRGBToLinear_u0028_vf3_u003b((&param_49));
    let _e149 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e147.x, _e147.y, _e147.z, _e149);
    let _e154 = frag_color1In_1;
    param_50 = _e154.xyz;
    let _e156 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e158 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e156.x, _e156.y, _e156.z, _e158);
    param_51 = 0u;
    let _e163 = frag_tex_coord0_1;
    param_52 = _e163;
    param_53 = 0i;
    let _e164 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor0_ = _e164;
    param_54 = 1u;
    let _e165 = frag_tex_coord1_1;
    param_55 = _e165;
    param_56 = 1i;
    let _e166 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor1_ = _e166;
    let _e167 = sampledColor0_;
    let _e168 = frag_color0_;
    color0_ = (_e167 * _e168);
    if override_type_3_4 {
        let _e170 = sampledColor1_;
        let _e171 = frag_color1_;
        color1_ = (_e170 * _e171);
        let _e173 = color0_;
        let _e175 = color1_;
        let _e177 = (_e173.xyz + _e175.xyz);
        let _e179 = color0_[3u];
        let _e181 = color1_[3u];
        base = vec4<f32>(_e177.x, _e177.y, _e177.z, (_e179 * _e181));
    } else {
        if override_type_3_5 {
            let _e187 = sampledColor1_;
            let _e188 = frag_color1_;
            color1_1 = (_e187 * _e188);
            let _e191 = color0_[3u];
            let _e192 = color0_;
            color0_ = (_e192 * _e191);
            let _e195 = color1_1[3u];
            let _e196 = color1_1;
            color1_1 = (_e196 * _e195);
            let _e198 = color0_;
            let _e200 = color1_1;
            let _e202 = (_e198.xyz + _e200.xyz);
            let _e204 = color0_[3u];
            let _e206 = color1_1[3u];
            base = vec4<f32>(_e202.x, _e202.y, _e202.z, (_e204 * _e206));
        } else {
            if override_type_3_6 {
                let _e212 = sampledColor1_;
                let _e213 = frag_color1_;
                color1_2 = (_e212 * _e213);
                let _e216 = color0_[3u];
                let _e218 = color0_;
                color0_ = (_e218 * (1f - _e216));
                let _e221 = color1_2[3u];
                let _e223 = color1_2;
                color1_2 = (_e223 * (1f - _e221));
                let _e225 = color0_;
                let _e227 = color1_2;
                let _e229 = (_e225.xyz + _e227.xyz);
                let _e231 = color0_[3u];
                let _e233 = color1_2[3u];
                base = vec4<f32>(_e229.x, _e229.y, _e229.z, (_e231 * _e233));
            } else {
                if override_type_3_7 {
                    let _e239 = sampledColor1_;
                    let _e240 = frag_color1_;
                    color1_3 = (_e239 * _e240);
                    let _e242 = color0_;
                    let _e243 = color1_3;
                    let _e245 = color1_3[3u];
                    base = mix(_e242, _e243, vec4(_e245));
                } else {
                    if override_type_3_8 {
                        let _e248 = sampledColor1_;
                        let _e249 = frag_color1_;
                        color1_4 = (_e248 * _e249);
                        let _e251 = color1_4;
                        let _e252 = color0_;
                        let _e254 = color1_4[3u];
                        base = mix(_e251, _e252, vec4(_e254));
                    } else {
                        if override_type_3_9 {
                            let _e257 = sampledColor1_;
                            let _e258 = frag_color1_;
                            color1_5 = (_e257 * _e258);
                            let _e260 = color1_5;
                            let _e262 = color1_5[3u];
                            let _e265 = color0_;
                            base = ((_e260 + vec4(_e262)) * _e265);
                        } else {
                            let _e267 = sampledColor1_;
                            let _e268 = frag_color1_;
                            color1_6 = (_e267 * _e268);
                            let _e270 = color0_;
                            let _e272 = color1_6;
                            let _e274 = (_e270.xyz * _e272.xyz);
                            base[0u] = _e274.x;
                            base[1u] = _e274.y;
                            base[2u] = _e274.z;
                            let _e282 = color0_[3u];
                            let _e284 = color1_6[3u];
                            base[3u] = (_e282 * _e284);
                        }
                    }
                }
            }
        }
    }
    let _e287 = base;
    param_57 = _e287.xyz;
    let _e289 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_57));
    base[0u] = _e289.x;
    base[1u] = _e289.y;
    base[2u] = _e289.z;
    if override_type_3_10 {
        let _e298 = unnamed.worldLightParams[1u];
        wetness = clamp(_e298, 0f, 1f);
        let _e302 = unnamed.worldLightParams[2u];
        frost = clamp(_e302, 0f, 1f);
        let _e304 = base;
        luminance = dot(_e304.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e307 = wetness;
        let _e309 = base;
        let _e311 = (_e309.xyz * mix(1f, 0.82f, _e307));
        base[0u] = _e311.x;
        base[1u] = _e311.y;
        base[2u] = _e311.z;
        let _e318 = base;
        let _e320 = luminance;
        let _e322 = luminance;
        let _e324 = luminance;
        let _e326 = frost;
        let _e329 = mix(_e318.xyz, vec3<f32>((_e320 * 0.88f), (_e322 * 0.94f), _e324), vec3((_e326 * 0.55f)));
        base[0u] = _e329.x;
        base[1u] = _e329.y;
        base[2u] = _e329.z;
    }
    let _e338 = unnamed.materialFactors[0u];
    if (_e338 >= 0f) {
        let _e341 = unnamed.materialBaseColor;
        let _e342 = base;
        base = (_e342 * _e341);
    }
    let _e344 = color0_;
    let _e347 = unnamed.emissionRadiance;
    let _e350 = base;
    let _e352 = (_e350.xyz + (_e344.xyz * _e347.xyz));
    base[0u] = _e352.x;
    base[1u] = _e352.y;
    base[2u] = _e352.z;
    let _e359 = wired_advanced_fog_enabled_u0028_();
    if _e359 {
        let _e360 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e360;
        if override_type_3_11 {
            let _e361 = fogAmount;
            let _e363 = base;
            let _e365 = (_e363.xyz * (1f - _e361));
            base[0u] = _e365.x;
            base[1u] = _e365.y;
            base[2u] = _e365.z;
        } else {
            if override_type_3_12 {
                let _e372 = fogAmount;
                let _e374 = base;
                base = (_e374 * (1f - _e372));
            } else {
                if override_type_3_13 {
                    let _e376 = fogAmount;
                    let _e379 = base[3u];
                    base[3u] = (_e379 * (1f - _e376));
                } else {
                    let _e382 = base;
                    let _e385 = unnamed.advancedFogColorDensity;
                    let _e387 = fogAmount;
                    let _e389 = mix(_e382.xyz, _e385.xyz, vec3(_e387));
                    base[0u] = _e389.x;
                    base[1u] = _e389.y;
                    base[2u] = _e389.z;
                }
            }
        }
    } else {
        if override_type_3_14 {
            let _e396 = base;
            let _e399 = fog[3u];
            let _e401 = (_e396.xyz * (1f - _e399));
            base[0u] = _e401.x;
            base[1u] = _e401.y;
            base[2u] = _e401.z;
        } else {
            if override_type_3_15 {
                let _e408 = base;
                let _e410 = fog[3u];
                base = (_e408 * (1f - _e410));
            } else {
                if override_type_3_16 {
                    let _e414 = base[3u];
                    let _e416 = fog[3u];
                    base[3u] = (_e414 * (1f - _e416));
                } else {
                    let _e420 = base;
                    let _e421 = fog;
                    let _e423 = unnamed.fogColor;
                    let _e426 = fog[3u];
                    base = mix(_e420, (_e421 * _e423), vec4(_e426));
                }
            }
        }
    }
    if override_type_3_17 {
        let _e430 = base[3u];
        if (_e430 == 0f) {
            discard;
        }
    } else {
        if override_type_3_18 {
            let _e432 = base;
            let _e434 = base;
            if (dot(_e432.xyz, _e434.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e438 = base;
    out_color = _e438;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e15 = out_color;
    return _e15;
}
