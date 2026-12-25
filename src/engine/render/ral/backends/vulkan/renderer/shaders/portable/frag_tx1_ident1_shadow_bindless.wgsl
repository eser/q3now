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
override override_type_3_5: bool = (lightmap_slot != 0i);
override override_type_3_6: bool = (lightmap_slot == 1i);
override override_type_3_7: bool = (lightmap_slot == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e107 + 0.5f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e114 = fogType;
    let _e117 = fogType;
    return (((_e112 > 0.5f) && (_e114 >= 1i)) && (_e117 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e107 = wired_advanced_fog_enabled_u0028_();
    if !(_e107) {
        return 0f;
    }
    let _e110 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e110, 0.000001f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e115 + 0.5f));
    let _e118 = fogType_1;
    if (_e118 == 1i) {
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e122 <= 0f) {
            return 0f;
        }
        let _e124 = viewDepth;
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e124 / _e127), 0f, 1f);
    }
    let _e132 = unnamed.advancedFogColorDensity[3u];
    let _e134 = viewDepth;
    opticalDepth = (max(_e132, 0f) * _e134);
    let _e136 = fogType_1;
    if (_e136 == 2i) {
        let _e138 = opticalDepth;
        return clamp((1f - exp(-(_e138))), 0f, 1f);
    }
    let _e143 = opticalDepth;
    let _e144 = opticalDepth;
    return clamp((1f - exp(-((_e143 * _e144)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e117 = (*hist)[1u];
    let _e118 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e117 * _e118) - 1f))));
    let _e125 = (*hist)[0u];
    raw = clamp(_e125, 0f, 1f);
    let _e127 = raw;
    let _e128 = raw;
    let _e132 = confidence;
    v = mix(1f, (_e127 * (0.35f + (0.65f * _e128))), _e132);
    let _e134 = (*tint);
    c = clamp(_e134, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e136 = c;
    let _e139 = v;
    let _e141 = c;
    let _e145 = v;
    let _e147 = c;
    let _e151 = v;
    bounce = (((((((((_e136 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e139) - (_e141 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e145) + (_e147 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e151);
    let _e153 = (*baked);
    light = dot(_e153, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e155 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e155)));
    let _e159 = weight;
    let _e161 = v;
    let _e163 = v;
    gain = (1f - (((0.72f * _e159) * _e161) * (1f - _e163)));
    let _e167 = gain;
    let _e168 = bounce;
    let _e169 = v;
    let _e172 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e168, vec3(_e169), vec3<f32>(1f, 1f, 1f)), vec3(_e172)) * _e167);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e107 = (*shell);
    filtered = (1f + ((_e107 - 1f) * 0.35f));
    let _e111 = (*opaque);
    let _e112 = filtered;
    let _e114 = (*opaque);
    let _e115 = filtered;
    return select(_e115, _e114, (_e111 < _e112));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e110 = (*receiver);
    let _e111 = (*bias);
    z = (_e110 - _e111);
    let _e113 = (*modelDepth);
    let _e114 = z;
    let _e115 = (_e113 >= _e114);
    phi_355_ = _e115;
    if !(_e115) {
        let _e117 = (*worldDepth);
        let _e118 = (*modelDepth);
        let _e120 = (*worldDepth);
        let _e121 = z;
        phi_355_ = ((_e117 > _e118) && (_e120 < _e121));
    }
    let _e125 = phi_355_;
    if _e125 {
        return 1f;
    }
    let _e126 = (*receiver);
    let _e127 = (*modelDepth);
    gap = ((_e126 - _e127) * 8192f);
    let _e130 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e130)));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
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
    var c_1: f32;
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

    let _e140 = (*receiver_1);
    let _e141 = (*bias_1);
    z_1 = (_e140 - _e141);
    let _e143 = (*d00_);
    let _e144 = (*d10_);
    let _e146 = (*d01_);
    let _e147 = (*d11_);
    let _e150 = z_1;
    if (min(min(_e143, _e144), min(_e146, _e147)) >= _e150) {
        return 1f;
    }
    let _e152 = (*worldDepth_1);
    param = _e152;
    let _e153 = (*d00_);
    param_1 = _e153;
    let _e154 = (*receiver_1);
    param_2 = _e154;
    let _e155 = (*bias_1);
    param_3 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e156;
    let _e157 = (*worldDepth_1);
    param_4 = _e157;
    let _e158 = (*d10_);
    param_5 = _e158;
    let _e159 = (*receiver_1);
    param_6 = _e159;
    let _e160 = (*bias_1);
    param_7 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e161;
    let _e162 = (*worldDepth_1);
    param_8 = _e162;
    let _e163 = (*d01_);
    param_9 = _e163;
    let _e164 = (*receiver_1);
    param_10 = _e164;
    let _e165 = (*bias_1);
    param_11 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e166;
    let _e167 = (*worldDepth_1);
    param_12 = _e167;
    let _e168 = (*d11_);
    param_13 = _e168;
    let _e169 = (*receiver_1);
    param_14 = _e169;
    let _e170 = (*bias_1);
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
    let _e183 = c_1;
    let _e184 = d;
    let _e185 = c_1;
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
    let _e210 = c_1;
    let _e211 = c_1;
    let _e213 = d;
    let _e214 = d;
    let _e216 = c_1;
    let _e217 = c_1;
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

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world: ptr<function, f32>, z_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

    let _e118 = (*q);
    let _e124 = textureLoad(shadowMap, vec2<i32>(_e118.x, _e118.y), i32(_e118.z), 0i);
    let _e125 = (*q);
    let _e126 = (_e125 + vec3<i32>(1i, 0i, 0i));
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*q);
    let _e134 = (_e133 + vec3<i32>(0i, 1i, 0i));
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*q);
    let _e142 = (_e141 + vec3<i32>(1i, 1i, 0i));
    let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
    let _e149 = (*world);
    param_16 = _e149;
    param_17 = _e124.x;
    param_18 = _e132.x;
    param_19 = _e140.x;
    param_20 = _e148.x;
    let _e155 = (*f)[0u];
    param_21 = _e155;
    let _e157 = (*f)[1u];
    param_22 = _e157;
    let _e158 = (*z_2);
    param_23 = _e158;
    let _e159 = (*bias_2);
    param_24 = _e159;
    let _e160 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e160;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_2: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_1: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_3: f32;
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
    var phi_607_: bool;
    var phi_614_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e129 = c_2;
        if (_e129 < 3i) {
            let _e131 = c_2;
            let _e134 = unnamed.cascadeMVP[_e131];
            let _e135 = (*worldPos);
            p = (_e134 * vec4<f32>(_e135.x, _e135.y, _e135.z, 1f)).xyz;
            let _e143 = p[0u];
            let _e146 = p[1u];
            let _e149 = (max(abs(_e143), abs(_e146)) >= 0.99f);
            phi_607_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_607_ = (_e152 <= 0f);
            }
            let _e155 = phi_607_;
            phi_614_ = _e155;
            if !(_e155) {
                let _e158 = p[2u];
                phi_614_ = (_e158 >= 1f);
            }
            let _e161 = phi_614_;
            if _e161 {
                continue;
            }
            let _e162 = c_2;
            (*outCascade) = _e162;
            let _e163 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e163).y;
            let _e166 = p;
            let _e170 = edge;
            texel = ((_e166.xy + vec2(1f)) * (0.5f * f32(_e170)));
            let _e174 = texel;
            let _e175 = vec2<i32>(_e174);
            let _e176 = c_2;
            let _e179 = vec3<i32>(_e175.x, _e175.y, _e176);
            let _e185 = textureLoad(shadowMap, vec2<i32>(_e179.x, _e179.y), i32(_e179.z), 0i);
            world_1 = _e185.x;
            let _e187 = texel;
            let _e190 = vec2<i32>((_e187 - vec2(0.5f)));
            let _e191 = c_2;
            let _e195 = edge;
            q_1 = (vec3<i32>(_e190.x, _e190.y, _e191) + vec3<i32>(_e195, 0i, 0i));
            let _e198 = texel;
            f_1 = fract((_e198 - vec2(0.5f)));
            let _e202 = c_2;
            let _e203 = c_2;
            bias_3 = ((1.5f + (f32((_e202 * _e203)) * 2f)) / 8192f);
            let _e209 = q_1;
            param_25 = _e209;
            let _e210 = f_1;
            param_26 = _e210;
            let _e211 = world_1;
            param_27 = _e211;
            let _e213 = p[2u];
            param_28 = _e213;
            let _e214 = bias_3;
            param_29 = _e214;
            let _e215 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e215;
            let _e218 = unnamed.cascadeSplits[3u];
            if (_e218 <= 0f) {
                let _e220 = opaque_1;
                return _e220;
            }
            let _e221 = q_1;
            let _e222 = edge;
            param_30 = (_e221 + vec3<i32>(_e222, 0i, 0i));
            let _e225 = f_1;
            param_31 = _e225;
            let _e226 = world_1;
            param_32 = _e226;
            let _e228 = p[2u];
            param_33 = _e228;
            let _e229 = bias_3;
            param_34 = _e229;
            let _e230 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e230;
            let _e231 = opaque_1;
            param_35 = _e231;
            let _e232 = shell_1;
            param_36 = _e232;
            let _e233 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e233;
        } else {
            break;
        }
        continuing {
            let _e234 = c_2;
            c_2 = (_e234 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e110 = (*rgb);
    let _e111 = shadowData_1;
    param_37 = _e111.xyz;
    let _e114 = shadowData_1[3u];
    param_38 = _e114;
    let _e115 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e116 = param_39;
    ignoredCascade = _e116;
    return (_e110 * _e115);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e105 = (*staticLighting);
    return (_e105 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e110 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e110) {
        let _e112 = (*rgb_1);
        return _e112;
    }
    if override_type_3_ {
        let _e113 = (*rgb_1);
        param_41 = _e113;
        let _e114 = frag_tex_coord0_1;
        param_42 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e115;
    }
    if override_type_3_1 {
        let _e116 = (*rgb_1);
        param_43 = _e116;
        let _e117 = frag_tex_coord1_1;
        param_44 = _e117;
        let _e118 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e118;
    }
    let _e119 = (*rgb_1);
    return _e119;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e107 = (*rgb_2);
    let _e110 = unnamed.worldLightParams[0u];
    boosted = (_e107 * _e110);
    let _e113 = boosted[0u];
    let _e115 = boosted[1u];
    let _e117 = boosted[2u];
    peak = max(_e113, max(_e115, _e117));
    let _e120 = peak;
    if (_e120 > 1f) {
        let _e122 = peak;
        let _e123 = boosted;
        boosted = (_e123 / vec3(_e122));
    }
    let _e126 = boosted;
    return _e126;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e108 = (*c_3);
    (*c_3) = max(_e108, vec3<f32>(0f, 0f, 0f));
    let _e110 = (*c_3);
    cutoff = (_e110 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e112 = (*c_3);
    lo = (_e112 / vec3(12.92f));
    let _e115 = (*c_3);
    hi = pow(((_e115 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e120 = hi;
    let _e121 = lo;
    let _e122 = cutoff;
    return mix(_e120, _e121, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e122));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e120 = (*role);
    let _e122 = (*role);
    let _e127 = unnamed.packed_indices[(_e120 / 4u)][(_e122 % 4u)];
    let _e132 = (*uv);
    let _e133 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    c_4 = _e133;
    let _e134 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e134))) == 0i) {
        let _e139 = c_4;
        param_45 = _e139.xyz;
        let _e141 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e141.x;
        c_4[1u] = _e141.y;
        c_4[2u] = _e141.z;
    }
    let _e148 = (*slot);
    if (lightmap_slot == (_e148 + 1i)) {
        let _e151 = c_4;
        param_46 = _e151.xyz;
        let _e153 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e153.x;
        c_4[1u] = _e153.y;
        c_4[2u] = _e153.z;
    }
    let _e160 = c_4;
    return _e160;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_47: u32;
    var param_48: vec2<f32>;
    var param_49: i32;
    var sampledColor1_: vec4<f32>;
    var param_50: u32;
    var param_51: vec2<f32>;
    var param_52: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_53: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec2<f32>;
    var param_57: f32;
    var fogAmount: f32;
    var phi_949_: bool;
    var phi_1023_: bool;

    param_47 = 0u;
    let _e128 = frag_tex_coord0_1;
    param_48 = _e128;
    param_49 = 0i;
    let _e129 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e129;
    param_50 = 1u;
    let _e130 = frag_tex_coord1_1;
    param_51 = _e130;
    param_52 = 1i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor1_ = _e131;
    let _e132 = sampledColor0_;
    color0_ = _e132;
    if override_type_3_2 {
        let _e133 = sampledColor1_;
        color1_ = _e133;
        let _e134 = color0_;
        let _e136 = color1_;
        let _e138 = (_e134.xyz + _e136.xyz);
        let _e140 = color0_[3u];
        let _e142 = color1_[3u];
        base = vec4<f32>(_e138.x, _e138.y, _e138.z, (_e140 * _e142));
    } else {
        if override_type_3_3 {
            let _e148 = sampledColor1_;
            color1_1 = _e148;
            let _e149 = color0_;
            let _e151 = color1_1;
            let _e153 = (_e149.xyz + _e151.xyz);
            let _e155 = color0_[3u];
            let _e157 = color1_1[3u];
            base = vec4<f32>(_e153.x, _e153.y, _e153.z, (_e155 * _e157));
        } else {
            let _e163 = sampledColor1_;
            color1_2 = _e163;
            let _e164 = color0_;
            let _e166 = color1_2;
            let _e168 = (_e164.xyz * _e166.xyz);
            base[0u] = _e168.x;
            base[1u] = _e168.y;
            base[2u] = _e168.z;
            let _e176 = color0_[3u];
            let _e178 = color1_2[3u];
            base[3u] = (_e176 * _e178);
        }
    }
    let _e181 = base;
    param_53 = _e181.xyz;
    let _e183 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_53));
    base[0u] = _e183.x;
    base[1u] = _e183.y;
    base[2u] = _e183.z;
    phi_949_ = override_type_3_4;
    if override_type_3_4 {
        let _e191 = unnamed.worldLightParams;
        phi_949_ = any((_e191.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e196 = phi_949_;
    if _e196 {
        let _e199 = unnamed.worldLightParams[1u];
        wetness = clamp(_e199, 0f, 1f);
        let _e203 = unnamed.worldLightParams[2u];
        frost = clamp(_e203, 0f, 1f);
        let _e205 = base;
        luminance = dot(_e205.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e208 = wetness;
        let _e210 = base;
        let _e212 = (_e210.xyz * mix(1f, 0.82f, _e208));
        base[0u] = _e212.x;
        base[1u] = _e212.y;
        base[2u] = _e212.z;
        let _e219 = base;
        let _e221 = luminance;
        let _e223 = luminance;
        let _e225 = luminance;
        let _e227 = frost;
        let _e230 = mix(_e219.xyz, vec3<f32>((_e221 * 0.88f), (_e223 * 0.94f), _e225), vec3((_e227 * 0.55f)));
        base[0u] = _e230.x;
        base[1u] = _e230.y;
        base[2u] = _e230.z;
    }
    let _e239 = unnamed.materialFactors[0u];
    if (_e239 >= 0f) {
        let _e242 = unnamed.materialBaseColor;
        let _e243 = base;
        base = (_e243 * _e242);
    }
    let _e248 = unnamed.packed_indices[2i][3u];
    let _e250 = ((_e248 != 0u) && override_type_3_5);
    phi_1023_ = _e250;
    if _e250 {
        let _e251 = textureDimensions(gtaoMap, 0i);
        phi_1023_ = (vec2<i32>(_e251).x > 8i);
    }
    let _e256 = phi_1023_;
    if _e256 {
        let _e257 = sampledColor0_;
        tint_1 = _e257.xyz;
        if override_type_3_6 {
            let _e259 = sampledColor1_;
            tint_1 = _e259.xyz;
        }
        let _e261 = sampledColor0_;
        baked_1 = _e261.xyz;
        if override_type_3_7 {
            let _e263 = sampledColor1_;
            baked_1 = _e263.xyz;
        }
        let _e265 = gl_FragCoord_1;
        let _e268 = textureLoad(gtaoMap, vec2<i32>(_e265.xy), 0i);
        let _e269 = tint_1;
        param_54 = _e269;
        let _e270 = baked_1;
        param_55 = _e270;
        param_56 = _e268.xy;
        let _e273 = gl_FragCoord_1[3u];
        param_57 = _e273;
        let _e274 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_54), (&param_55), (&param_56), (&param_57));
        let _e275 = base;
        let _e277 = (_e275.xyz * _e274);
        base[0u] = _e277.x;
        base[1u] = _e277.y;
        base[2u] = _e277.z;
    }
    let _e284 = color0_;
    let _e287 = unnamed.emissionRadiance;
    let _e290 = base;
    let _e292 = (_e290.xyz + (_e284.xyz * _e287.xyz));
    base[0u] = _e292.x;
    base[1u] = _e292.y;
    base[2u] = _e292.z;
    let _e299 = wired_advanced_fog_enabled_u0028_();
    if _e299 {
        let _e300 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e300;
        let _e301 = base;
        let _e304 = unnamed.advancedFogColorDensity;
        let _e306 = fogAmount;
        let _e308 = mix(_e301.xyz, _e304.xyz, vec3(_e306));
        base[0u] = _e308.x;
        base[1u] = _e308.y;
        base[2u] = _e308.z;
    }
    if override_type_3_8 {
        let _e316 = base[3u];
        if (_e316 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e318 = base;
            let _e320 = base;
            if (dot(_e318.xyz, _e320.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e324 = base;
    out_color = _e324;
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
