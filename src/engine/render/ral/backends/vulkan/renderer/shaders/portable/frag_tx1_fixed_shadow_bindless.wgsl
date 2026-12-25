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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e109 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e109 + 0.5f));
    let _e114 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e116 = fogType;
    let _e119 = fogType;
    return (((_e114 > 0.5f) && (_e116 >= 1i)) && (_e119 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e109 = wired_advanced_fog_enabled_u0028_();
    if !(_e109) {
        return 0f;
    }
    let _e112 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e112, 0.000001f));
    let _e117 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e117 + 0.5f));
    let _e120 = fogType_1;
    if (_e120 == 1i) {
        let _e124 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e124 <= 0f) {
            return 0f;
        }
        let _e126 = viewDepth;
        let _e129 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e126 / _e129), 0f, 1f);
    }
    let _e134 = unnamed.advancedFogColorDensity[3u];
    let _e136 = viewDepth;
    opticalDepth = (max(_e134, 0f) * _e136);
    let _e138 = fogType_1;
    if (_e138 == 2i) {
        let _e140 = opticalDepth;
        return clamp((1f - exp(-(_e140))), 0f, 1f);
    }
    let _e145 = opticalDepth;
    let _e146 = opticalDepth;
    return clamp((1f - exp(-((_e145 * _e146)))), 0f, 1f);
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

    let _e119 = (*hist)[1u];
    let _e120 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e119 * _e120) - 1f))));
    let _e127 = (*hist)[0u];
    raw = clamp(_e127, 0f, 1f);
    let _e129 = raw;
    let _e130 = raw;
    let _e134 = confidence;
    v = mix(1f, (_e129 * (0.35f + (0.65f * _e130))), _e134);
    let _e136 = (*tint);
    c = clamp(_e136, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e138 = c;
    let _e141 = v;
    let _e143 = c;
    let _e147 = v;
    let _e149 = c;
    let _e153 = v;
    bounce = (((((((((_e138 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e141) - (_e143 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e147) + (_e149 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e153);
    let _e155 = (*baked);
    light = dot(_e155, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e157 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e157)));
    let _e161 = weight;
    let _e163 = v;
    let _e165 = v;
    gain = (1f - (((0.72f * _e161) * _e163) * (1f - _e165)));
    let _e169 = gain;
    let _e170 = bounce;
    let _e171 = v;
    let _e174 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e170, vec3(_e171), vec3<f32>(1f, 1f, 1f)), vec3(_e174)) * _e169);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e109 = (*shell);
    filtered = (1f + ((_e109 - 1f) * 0.35f));
    let _e113 = (*opaque);
    let _e114 = filtered;
    let _e116 = (*opaque);
    let _e117 = filtered;
    return select(_e117, _e116, (_e113 < _e114));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e112 = (*receiver);
    let _e113 = (*bias);
    z = (_e112 - _e113);
    let _e115 = (*modelDepth);
    let _e116 = z;
    let _e117 = (_e115 >= _e116);
    phi_355_ = _e117;
    if !(_e117) {
        let _e119 = (*worldDepth);
        let _e120 = (*modelDepth);
        let _e122 = (*worldDepth);
        let _e123 = z;
        phi_355_ = ((_e119 > _e120) && (_e122 < _e123));
    }
    let _e127 = phi_355_;
    if _e127 {
        return 1f;
    }
    let _e128 = (*receiver);
    let _e129 = (*modelDepth);
    gap = ((_e128 - _e129) * 8192f);
    let _e132 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e132)));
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

    let _e142 = (*receiver_1);
    let _e143 = (*bias_1);
    z_1 = (_e142 - _e143);
    let _e145 = (*d00_);
    let _e146 = (*d10_);
    let _e148 = (*d01_);
    let _e149 = (*d11_);
    let _e152 = z_1;
    if (min(min(_e145, _e146), min(_e148, _e149)) >= _e152) {
        return 1f;
    }
    let _e154 = (*worldDepth_1);
    param = _e154;
    let _e155 = (*d00_);
    param_1 = _e155;
    let _e156 = (*receiver_1);
    param_2 = _e156;
    let _e157 = (*bias_1);
    param_3 = _e157;
    let _e158 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e158;
    let _e159 = (*worldDepth_1);
    param_4 = _e159;
    let _e160 = (*d10_);
    param_5 = _e160;
    let _e161 = (*receiver_1);
    param_6 = _e161;
    let _e162 = (*bias_1);
    param_7 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e163;
    let _e164 = (*worldDepth_1);
    param_8 = _e164;
    let _e165 = (*d01_);
    param_9 = _e165;
    let _e166 = (*receiver_1);
    param_10 = _e166;
    let _e167 = (*bias_1);
    param_11 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e168;
    let _e169 = (*worldDepth_1);
    param_12 = _e169;
    let _e170 = (*d11_);
    param_13 = _e170;
    let _e171 = (*receiver_1);
    param_14 = _e171;
    let _e172 = (*bias_1);
    param_15 = _e172;
    let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e173;
    let _e174 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e174);
    let _e176 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e176);
    let _e178 = a;
    let _e179 = b;
    let _e180 = a;
    let _e182 = (*x);
    row0_ = (_e178 + ((_e179 - _e180) * _e182));
    let _e185 = c_1;
    let _e186 = d;
    let _e187 = c_1;
    let _e189 = (*x);
    row1_ = (_e185 + ((_e186 - _e187) * _e189));
    let _e192 = row0_;
    let _e193 = row1_;
    let _e194 = row0_;
    let _e196 = (*y);
    mean = (_e192 + ((_e193 - _e194) * _e196));
    let _e199 = a;
    let _e200 = a;
    let _e202 = b;
    let _e203 = b;
    let _e205 = a;
    let _e206 = a;
    let _e209 = (*x);
    sq0_ = ((_e199 * _e200) + (((_e202 * _e203) - (_e205 * _e206)) * _e209));
    let _e212 = c_1;
    let _e213 = c_1;
    let _e215 = d;
    let _e216 = d;
    let _e218 = c_1;
    let _e219 = c_1;
    let _e222 = (*x);
    sq1_ = ((_e212 * _e213) + (((_e215 * _e216) - (_e218 * _e219)) * _e222));
    let _e225 = sq0_;
    let _e226 = sq1_;
    let _e227 = sq0_;
    let _e229 = (*y);
    let _e232 = mean;
    let _e233 = mean;
    variance = ((_e225 + ((_e226 - _e227) * _e229)) - (_e232 * _e233));
    let _e236 = mean;
    let _e237 = variance;
    return (_e236 - (1.75f * _e237));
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

    let _e120 = (*q);
    let _e126 = textureLoad(shadowMap, vec2<i32>(_e120.x, _e120.y), i32(_e120.z), 0i);
    let _e127 = (*q);
    let _e128 = (_e127 + vec3<i32>(1i, 0i, 0i));
    let _e134 = textureLoad(shadowMap, vec2<i32>(_e128.x, _e128.y), i32(_e128.z), 0i);
    let _e135 = (*q);
    let _e136 = (_e135 + vec3<i32>(0i, 1i, 0i));
    let _e142 = textureLoad(shadowMap, vec2<i32>(_e136.x, _e136.y), i32(_e136.z), 0i);
    let _e143 = (*q);
    let _e144 = (_e143 + vec3<i32>(1i, 1i, 0i));
    let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
    let _e151 = (*world);
    param_16 = _e151;
    param_17 = _e126.x;
    param_18 = _e134.x;
    param_19 = _e142.x;
    param_20 = _e150.x;
    let _e157 = (*f)[0u];
    param_21 = _e157;
    let _e159 = (*f)[1u];
    param_22 = _e159;
    let _e160 = (*z_2);
    param_23 = _e160;
    let _e161 = (*bias_2);
    param_24 = _e161;
    let _e162 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e162;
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
        let _e131 = c_2;
        if (_e131 < 3i) {
            let _e133 = c_2;
            let _e136 = unnamed.cascadeMVP[_e133];
            let _e137 = (*worldPos);
            p = (_e136 * vec4<f32>(_e137.x, _e137.y, _e137.z, 1f)).xyz;
            let _e145 = p[0u];
            let _e148 = p[1u];
            let _e151 = (max(abs(_e145), abs(_e148)) >= 0.99f);
            phi_607_ = _e151;
            if !(_e151) {
                let _e154 = p[2u];
                phi_607_ = (_e154 <= 0f);
            }
            let _e157 = phi_607_;
            phi_614_ = _e157;
            if !(_e157) {
                let _e160 = p[2u];
                phi_614_ = (_e160 >= 1f);
            }
            let _e163 = phi_614_;
            if _e163 {
                continue;
            }
            let _e164 = c_2;
            (*outCascade) = _e164;
            let _e165 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e165).y;
            let _e168 = p;
            let _e172 = edge;
            texel = ((_e168.xy + vec2(1f)) * (0.5f * f32(_e172)));
            let _e176 = texel;
            let _e177 = vec2<i32>(_e176);
            let _e178 = c_2;
            let _e181 = vec3<i32>(_e177.x, _e177.y, _e178);
            let _e187 = textureLoad(shadowMap, vec2<i32>(_e181.x, _e181.y), i32(_e181.z), 0i);
            world_1 = _e187.x;
            let _e189 = texel;
            let _e192 = vec2<i32>((_e189 - vec2(0.5f)));
            let _e193 = c_2;
            let _e197 = edge;
            q_1 = (vec3<i32>(_e192.x, _e192.y, _e193) + vec3<i32>(_e197, 0i, 0i));
            let _e200 = texel;
            f_1 = fract((_e200 - vec2(0.5f)));
            let _e204 = c_2;
            let _e205 = c_2;
            bias_3 = ((1.5f + (f32((_e204 * _e205)) * 2f)) / 8192f);
            let _e211 = q_1;
            param_25 = _e211;
            let _e212 = f_1;
            param_26 = _e212;
            let _e213 = world_1;
            param_27 = _e213;
            let _e215 = p[2u];
            param_28 = _e215;
            let _e216 = bias_3;
            param_29 = _e216;
            let _e217 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e217;
            let _e220 = unnamed.cascadeSplits[3u];
            if (_e220 <= 0f) {
                let _e222 = opaque_1;
                return _e222;
            }
            let _e223 = q_1;
            let _e224 = edge;
            param_30 = (_e223 + vec3<i32>(_e224, 0i, 0i));
            let _e227 = f_1;
            param_31 = _e227;
            let _e228 = world_1;
            param_32 = _e228;
            let _e230 = p[2u];
            param_33 = _e230;
            let _e231 = bias_3;
            param_34 = _e231;
            let _e232 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e232;
            let _e233 = opaque_1;
            param_35 = _e233;
            let _e234 = shell_1;
            param_36 = _e234;
            let _e235 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e235;
        } else {
            break;
        }
        continuing {
            let _e236 = c_2;
            c_2 = (_e236 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e112 = (*rgb);
    let _e113 = shadowData_1;
    param_37 = _e113.xyz;
    let _e116 = shadowData_1[3u];
    param_38 = _e116;
    let _e117 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e118 = param_39;
    ignoredCascade = _e118;
    return (_e112 * _e117);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e107 = (*staticLighting);
    return (_e107 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e112 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e112) {
        let _e114 = (*rgb_1);
        return _e114;
    }
    if override_type_3_ {
        let _e115 = (*rgb_1);
        param_41 = _e115;
        let _e116 = frag_tex_coord0_1;
        param_42 = _e116;
        let _e117 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e117;
    }
    if override_type_3_1 {
        let _e118 = (*rgb_1);
        param_43 = _e118;
        let _e119 = frag_tex_coord1_1;
        param_44 = _e119;
        let _e120 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e120;
    }
    let _e121 = (*rgb_1);
    return _e121;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e109 = (*rgb_2);
    let _e112 = unnamed.worldLightParams[0u];
    boosted = (_e109 * _e112);
    let _e115 = boosted[0u];
    let _e117 = boosted[1u];
    let _e119 = boosted[2u];
    peak = max(_e115, max(_e117, _e119));
    let _e122 = peak;
    if (_e122 > 1f) {
        let _e124 = peak;
        let _e125 = boosted;
        boosted = (_e125 / vec3(_e124));
    }
    let _e128 = boosted;
    return _e128;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e110 = (*c_3);
    (*c_3) = max(_e110, vec3<f32>(0f, 0f, 0f));
    let _e112 = (*c_3);
    cutoff = (_e112 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e114 = (*c_3);
    lo = (_e114 / vec3(12.92f));
    let _e117 = (*c_3);
    hi = pow(((_e117 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e122 = hi;
    let _e123 = lo;
    let _e124 = cutoff;
    return mix(_e122, _e123, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e124));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e112 = (*role);
    let _e114 = (*role);
    let _e119 = unnamed.packed_indices[(_e112 / 4u)][(_e114 % 4u)];
    let _e122 = (*role);
    let _e124 = (*role);
    let _e129 = unnamed.packed_indices[(_e122 / 4u)][(_e124 % 4u)];
    let _e134 = (*uv);
    let _e135 = textureSample(wired_bindless_images[(_e119 & 4095u)], wired_bindless_samplers[((_e129 >> bitcast<u32>(12i)) & 255u)], _e134);
    c_4 = _e135;
    let _e136 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e136))) == 0i) {
        let _e141 = c_4;
        param_45 = _e141.xyz;
        let _e143 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e143.x;
        c_4[1u] = _e143.y;
        c_4[2u] = _e143.z;
    }
    let _e150 = (*slot);
    if (lightmap_slot == (_e150 + 1i)) {
        let _e153 = c_4;
        param_46 = _e153.xyz;
        let _e155 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e155.x;
        c_4[1u] = _e155.y;
        c_4[2u] = _e155.z;
    }
    let _e162 = c_4;
    return _e162;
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
    var frag_color: vec4<f32>;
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
    var phi_962_: bool;
    var phi_1036_: bool;

    param_47 = 0u;
    let _e131 = frag_tex_coord0_1;
    param_48 = _e131;
    param_49 = 0i;
    let _e132 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e132;
    param_50 = 1u;
    let _e133 = frag_tex_coord1_1;
    param_51 = _e133;
    param_52 = 1i;
    let _e134 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor1_ = _e134;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e139 = sampledColor0_;
    let _e140 = frag_color;
    color0_ = (_e139 * _e140);
    if override_type_3_2 {
        let _e142 = sampledColor1_;
        color1_ = _e142;
        let _e143 = color0_;
        let _e145 = color1_;
        let _e147 = (_e143.xyz + _e145.xyz);
        let _e149 = color0_[3u];
        let _e151 = color1_[3u];
        base = vec4<f32>(_e147.x, _e147.y, _e147.z, (_e149 * _e151));
    } else {
        if override_type_3_3 {
            let _e157 = sampledColor1_;
            let _e158 = frag_color;
            color1_1 = (_e157 * _e158);
            let _e160 = color0_;
            let _e162 = color1_1;
            let _e164 = (_e160.xyz + _e162.xyz);
            let _e166 = color0_[3u];
            let _e168 = color1_1[3u];
            base = vec4<f32>(_e164.x, _e164.y, _e164.z, (_e166 * _e168));
        } else {
            let _e174 = sampledColor1_;
            let _e175 = frag_color;
            color1_2 = (_e174 * _e175);
            let _e177 = color0_;
            let _e179 = color1_2;
            let _e181 = (_e177.xyz * _e179.xyz);
            base[0u] = _e181.x;
            base[1u] = _e181.y;
            base[2u] = _e181.z;
            let _e189 = color0_[3u];
            let _e191 = color1_2[3u];
            base[3u] = (_e189 * _e191);
        }
    }
    let _e194 = base;
    param_53 = _e194.xyz;
    let _e196 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_53));
    base[0u] = _e196.x;
    base[1u] = _e196.y;
    base[2u] = _e196.z;
    phi_962_ = override_type_3_4;
    if override_type_3_4 {
        let _e204 = unnamed.worldLightParams;
        phi_962_ = any((_e204.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e209 = phi_962_;
    if _e209 {
        let _e212 = unnamed.worldLightParams[1u];
        wetness = clamp(_e212, 0f, 1f);
        let _e216 = unnamed.worldLightParams[2u];
        frost = clamp(_e216, 0f, 1f);
        let _e218 = base;
        luminance = dot(_e218.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e221 = wetness;
        let _e223 = base;
        let _e225 = (_e223.xyz * mix(1f, 0.82f, _e221));
        base[0u] = _e225.x;
        base[1u] = _e225.y;
        base[2u] = _e225.z;
        let _e232 = base;
        let _e234 = luminance;
        let _e236 = luminance;
        let _e238 = luminance;
        let _e240 = frost;
        let _e243 = mix(_e232.xyz, vec3<f32>((_e234 * 0.88f), (_e236 * 0.94f), _e238), vec3((_e240 * 0.55f)));
        base[0u] = _e243.x;
        base[1u] = _e243.y;
        base[2u] = _e243.z;
    }
    let _e252 = unnamed.materialFactors[0u];
    if (_e252 >= 0f) {
        let _e255 = unnamed.materialBaseColor;
        let _e256 = base;
        base = (_e256 * _e255);
    }
    let _e261 = unnamed.packed_indices[2i][3u];
    let _e263 = ((_e261 != 0u) && override_type_3_5);
    phi_1036_ = _e263;
    if _e263 {
        let _e264 = textureDimensions(gtaoMap, 0i);
        phi_1036_ = (vec2<i32>(_e264).x > 8i);
    }
    let _e269 = phi_1036_;
    if _e269 {
        let _e270 = sampledColor0_;
        tint_1 = _e270.xyz;
        if override_type_3_6 {
            let _e272 = sampledColor1_;
            tint_1 = _e272.xyz;
        }
        let _e274 = sampledColor0_;
        baked_1 = _e274.xyz;
        if override_type_3_7 {
            let _e276 = sampledColor1_;
            baked_1 = _e276.xyz;
        }
        let _e278 = gl_FragCoord_1;
        let _e281 = textureLoad(gtaoMap, vec2<i32>(_e278.xy), 0i);
        let _e282 = tint_1;
        param_54 = _e282;
        let _e283 = baked_1;
        param_55 = _e283;
        param_56 = _e281.xy;
        let _e286 = gl_FragCoord_1[3u];
        param_57 = _e286;
        let _e287 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_54), (&param_55), (&param_56), (&param_57));
        let _e288 = base;
        let _e290 = (_e288.xyz * _e287);
        base[0u] = _e290.x;
        base[1u] = _e290.y;
        base[2u] = _e290.z;
    }
    let _e297 = color0_;
    let _e300 = unnamed.emissionRadiance;
    let _e303 = base;
    let _e305 = (_e303.xyz + (_e297.xyz * _e300.xyz));
    base[0u] = _e305.x;
    base[1u] = _e305.y;
    base[2u] = _e305.z;
    let _e312 = wired_advanced_fog_enabled_u0028_();
    if _e312 {
        let _e313 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e313;
        let _e314 = base;
        let _e317 = unnamed.advancedFogColorDensity;
        let _e319 = fogAmount;
        let _e321 = mix(_e314.xyz, _e317.xyz, vec3(_e319));
        base[0u] = _e321.x;
        base[1u] = _e321.y;
        base[2u] = _e321.z;
    }
    if override_type_3_8 {
        let _e329 = base[3u];
        if (_e329 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e331 = base;
            let _e333 = base;
            if (dot(_e331.xyz, _e333.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e337 = base;
    out_color = _e337;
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
