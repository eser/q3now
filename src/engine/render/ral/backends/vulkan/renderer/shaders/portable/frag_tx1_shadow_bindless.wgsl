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
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e108 + 0.5f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e115 = fogType;
    let _e118 = fogType;
    return (((_e113 > 0.5f) && (_e115 >= 1i)) && (_e118 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e108 = wired_advanced_fog_enabled_u0028_();
    if !(_e108) {
        return 0f;
    }
    let _e111 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e111, 0.000001f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e116 + 0.5f));
    let _e119 = fogType_1;
    if (_e119 == 1i) {
        let _e123 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e123 <= 0f) {
            return 0f;
        }
        let _e125 = viewDepth;
        let _e128 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e125 / _e128), 0f, 1f);
    }
    let _e133 = unnamed.advancedFogColorDensity[3u];
    let _e135 = viewDepth;
    opticalDepth = (max(_e133, 0f) * _e135);
    let _e137 = fogType_1;
    if (_e137 == 2i) {
        let _e139 = opticalDepth;
        return clamp((1f - exp(-(_e139))), 0f, 1f);
    }
    let _e144 = opticalDepth;
    let _e145 = opticalDepth;
    return clamp((1f - exp(-((_e144 * _e145)))), 0f, 1f);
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

    let _e118 = (*hist)[1u];
    let _e119 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e118 * _e119) - 1f))));
    let _e126 = (*hist)[0u];
    raw = clamp(_e126, 0f, 1f);
    let _e128 = raw;
    let _e129 = raw;
    let _e133 = confidence;
    v = mix(1f, (_e128 * (0.35f + (0.65f * _e129))), _e133);
    let _e135 = (*tint);
    c = clamp(_e135, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e137 = c;
    let _e140 = v;
    let _e142 = c;
    let _e146 = v;
    let _e148 = c;
    let _e152 = v;
    bounce = (((((((((_e137 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e140) - (_e142 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e146) + (_e148 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e152);
    let _e154 = (*baked);
    light = dot(_e154, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e156 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e156)));
    let _e160 = weight;
    let _e162 = v;
    let _e164 = v;
    gain = (1f - (((0.72f * _e160) * _e162) * (1f - _e164)));
    let _e168 = gain;
    let _e169 = bounce;
    let _e170 = v;
    let _e173 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e169, vec3(_e170), vec3<f32>(1f, 1f, 1f)), vec3(_e173)) * _e168);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e108 = (*shell);
    filtered = (1f + ((_e108 - 1f) * 0.35f));
    let _e112 = (*opaque);
    let _e113 = filtered;
    let _e115 = (*opaque);
    let _e116 = filtered;
    return select(_e116, _e115, (_e112 < _e113));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e111 = (*receiver);
    let _e112 = (*bias);
    z = (_e111 - _e112);
    let _e114 = (*modelDepth);
    let _e115 = z;
    let _e116 = (_e114 >= _e115);
    phi_355_ = _e116;
    if !(_e116) {
        let _e118 = (*worldDepth);
        let _e119 = (*modelDepth);
        let _e121 = (*worldDepth);
        let _e122 = z;
        phi_355_ = ((_e118 > _e119) && (_e121 < _e122));
    }
    let _e126 = phi_355_;
    if _e126 {
        return 1f;
    }
    let _e127 = (*receiver);
    let _e128 = (*modelDepth);
    gap = ((_e127 - _e128) * 8192f);
    let _e131 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e131)));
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

    let _e141 = (*receiver_1);
    let _e142 = (*bias_1);
    z_1 = (_e141 - _e142);
    let _e144 = (*d00_);
    let _e145 = (*d10_);
    let _e147 = (*d01_);
    let _e148 = (*d11_);
    let _e151 = z_1;
    if (min(min(_e144, _e145), min(_e147, _e148)) >= _e151) {
        return 1f;
    }
    let _e153 = (*worldDepth_1);
    param = _e153;
    let _e154 = (*d00_);
    param_1 = _e154;
    let _e155 = (*receiver_1);
    param_2 = _e155;
    let _e156 = (*bias_1);
    param_3 = _e156;
    let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e157;
    let _e158 = (*worldDepth_1);
    param_4 = _e158;
    let _e159 = (*d10_);
    param_5 = _e159;
    let _e160 = (*receiver_1);
    param_6 = _e160;
    let _e161 = (*bias_1);
    param_7 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e162;
    let _e163 = (*worldDepth_1);
    param_8 = _e163;
    let _e164 = (*d01_);
    param_9 = _e164;
    let _e165 = (*receiver_1);
    param_10 = _e165;
    let _e166 = (*bias_1);
    param_11 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e167;
    let _e168 = (*worldDepth_1);
    param_12 = _e168;
    let _e169 = (*d11_);
    param_13 = _e169;
    let _e170 = (*receiver_1);
    param_14 = _e170;
    let _e171 = (*bias_1);
    param_15 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e172;
    let _e173 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e173);
    let _e175 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e175);
    let _e177 = a;
    let _e178 = b;
    let _e179 = a;
    let _e181 = (*x);
    row0_ = (_e177 + ((_e178 - _e179) * _e181));
    let _e184 = c_1;
    let _e185 = d;
    let _e186 = c_1;
    let _e188 = (*x);
    row1_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = row0_;
    let _e192 = row1_;
    let _e193 = row0_;
    let _e195 = (*y);
    mean = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = a;
    let _e199 = a;
    let _e201 = b;
    let _e202 = b;
    let _e204 = a;
    let _e205 = a;
    let _e208 = (*x);
    sq0_ = ((_e198 * _e199) + (((_e201 * _e202) - (_e204 * _e205)) * _e208));
    let _e211 = c_1;
    let _e212 = c_1;
    let _e214 = d;
    let _e215 = d;
    let _e217 = c_1;
    let _e218 = c_1;
    let _e221 = (*x);
    sq1_ = ((_e211 * _e212) + (((_e214 * _e215) - (_e217 * _e218)) * _e221));
    let _e224 = sq0_;
    let _e225 = sq1_;
    let _e226 = sq0_;
    let _e228 = (*y);
    let _e231 = mean;
    let _e232 = mean;
    variance = ((_e224 + ((_e225 - _e226) * _e228)) - (_e231 * _e232));
    let _e235 = mean;
    let _e236 = variance;
    return (_e235 - (1.75f * _e236));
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

    let _e119 = (*q);
    let _e125 = textureLoad(shadowMap, vec2<i32>(_e119.x, _e119.y), i32(_e119.z), 0i);
    let _e126 = (*q);
    let _e127 = (_e126 + vec3<i32>(1i, 0i, 0i));
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(0i, 1i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*q);
    let _e143 = (_e142 + vec3<i32>(1i, 1i, 0i));
    let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
    let _e150 = (*world);
    param_16 = _e150;
    param_17 = _e125.x;
    param_18 = _e133.x;
    param_19 = _e141.x;
    param_20 = _e149.x;
    let _e156 = (*f)[0u];
    param_21 = _e156;
    let _e158 = (*f)[1u];
    param_22 = _e158;
    let _e159 = (*z_2);
    param_23 = _e159;
    let _e160 = (*bias_2);
    param_24 = _e160;
    let _e161 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e161;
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
        let _e130 = c_2;
        if (_e130 < 3i) {
            let _e132 = c_2;
            let _e135 = unnamed.cascadeMVP[_e132];
            let _e136 = (*worldPos);
            p = (_e135 * vec4<f32>(_e136.x, _e136.y, _e136.z, 1f)).xyz;
            let _e144 = p[0u];
            let _e147 = p[1u];
            let _e150 = (max(abs(_e144), abs(_e147)) >= 0.99f);
            phi_607_ = _e150;
            if !(_e150) {
                let _e153 = p[2u];
                phi_607_ = (_e153 <= 0f);
            }
            let _e156 = phi_607_;
            phi_614_ = _e156;
            if !(_e156) {
                let _e159 = p[2u];
                phi_614_ = (_e159 >= 1f);
            }
            let _e162 = phi_614_;
            if _e162 {
                continue;
            }
            let _e163 = c_2;
            (*outCascade) = _e163;
            let _e164 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e164).y;
            let _e167 = p;
            let _e171 = edge;
            texel = ((_e167.xy + vec2(1f)) * (0.5f * f32(_e171)));
            let _e175 = texel;
            let _e176 = vec2<i32>(_e175);
            let _e177 = c_2;
            let _e180 = vec3<i32>(_e176.x, _e176.y, _e177);
            let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
            world_1 = _e186.x;
            let _e188 = texel;
            let _e191 = vec2<i32>((_e188 - vec2(0.5f)));
            let _e192 = c_2;
            let _e196 = edge;
            q_1 = (vec3<i32>(_e191.x, _e191.y, _e192) + vec3<i32>(_e196, 0i, 0i));
            let _e199 = texel;
            f_1 = fract((_e199 - vec2(0.5f)));
            let _e203 = c_2;
            let _e204 = c_2;
            bias_3 = ((1.5f + (f32((_e203 * _e204)) * 2f)) / 8192f);
            let _e210 = q_1;
            param_25 = _e210;
            let _e211 = f_1;
            param_26 = _e211;
            let _e212 = world_1;
            param_27 = _e212;
            let _e214 = p[2u];
            param_28 = _e214;
            let _e215 = bias_3;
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
            let _e227 = world_1;
            param_32 = _e227;
            let _e229 = p[2u];
            param_33 = _e229;
            let _e230 = bias_3;
            param_34 = _e230;
            let _e231 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e231;
            let _e232 = opaque_1;
            param_35 = _e232;
            let _e233 = shell_1;
            param_36 = _e233;
            let _e234 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e234;
        } else {
            break;
        }
        continuing {
            let _e235 = c_2;
            c_2 = (_e235 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e111 = (*rgb);
    let _e112 = shadowData_1;
    param_37 = _e112.xyz;
    let _e115 = shadowData_1[3u];
    param_38 = _e115;
    let _e116 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e117 = param_39;
    ignoredCascade = _e117;
    return (_e111 * _e116);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e106 = (*staticLighting);
    return (_e106 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e111 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e111) {
        let _e113 = (*rgb_1);
        return _e113;
    }
    if override_type_3_ {
        let _e114 = (*rgb_1);
        param_41 = _e114;
        let _e115 = frag_tex_coord0_1;
        param_42 = _e115;
        let _e116 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e116;
    }
    if override_type_3_1 {
        let _e117 = (*rgb_1);
        param_43 = _e117;
        let _e118 = frag_tex_coord1_1;
        param_44 = _e118;
        let _e119 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e119;
    }
    let _e120 = (*rgb_1);
    return _e120;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e108 = (*rgb_2);
    let _e111 = unnamed.worldLightParams[0u];
    boosted = (_e108 * _e111);
    let _e114 = boosted[0u];
    let _e116 = boosted[1u];
    let _e118 = boosted[2u];
    peak = max(_e114, max(_e116, _e118));
    let _e121 = peak;
    if (_e121 > 1f) {
        let _e123 = peak;
        let _e124 = boosted;
        boosted = (_e124 / vec3(_e123));
    }
    let _e127 = boosted;
    return _e127;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e109 = (*c_3);
    (*c_3) = max(_e109, vec3<f32>(0f, 0f, 0f));
    let _e111 = (*c_3);
    cutoff = (_e111 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e113 = (*c_3);
    lo = (_e113 / vec3(12.92f));
    let _e116 = (*c_3);
    hi = pow(((_e116 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e121 = hi;
    let _e122 = lo;
    let _e123 = cutoff;
    return mix(_e121, _e122, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e123));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e121 = (*role);
    let _e123 = (*role);
    let _e128 = unnamed.packed_indices[(_e121 / 4u)][(_e123 % 4u)];
    let _e133 = (*uv);
    let _e134 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e128 >> bitcast<u32>(12i)) & 255u)], _e133);
    c_4 = _e134;
    let _e135 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e135))) == 0i) {
        let _e140 = c_4;
        param_45 = _e140.xyz;
        let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e142.x;
        c_4[1u] = _e142.y;
        c_4[2u] = _e142.z;
    }
    let _e149 = (*slot);
    if (lightmap_slot == (_e149 + 1i)) {
        let _e152 = c_4;
        param_46 = _e152.xyz;
        let _e154 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e154.x;
        c_4[1u] = _e154.y;
        c_4[2u] = _e154.z;
    }
    let _e161 = c_4;
    return _e161;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_47: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_48: u32;
    var param_49: vec2<f32>;
    var param_50: i32;
    var sampledColor1_: vec4<f32>;
    var param_51: u32;
    var param_52: vec2<f32>;
    var param_53: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_54: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: vec2<f32>;
    var param_58: f32;
    var fogAmount: f32;
    var phi_965_: bool;
    var phi_1039_: bool;

    let _e131 = frag_color0In_1;
    param_47 = _e131.xyz;
    let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_47));
    let _e135 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e133.x, _e133.y, _e133.z, _e135);
    param_48 = 0u;
    let _e140 = frag_tex_coord0_1;
    param_49 = _e140;
    param_50 = 0i;
    let _e141 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_48), (&param_49), (&param_50));
    sampledColor0_ = _e141;
    param_51 = 1u;
    let _e142 = frag_tex_coord1_1;
    param_52 = _e142;
    param_53 = 1i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor1_ = _e143;
    let _e144 = sampledColor0_;
    let _e145 = frag_color0_;
    color0_ = (_e144 * _e145);
    if override_type_3_2 {
        let _e147 = sampledColor1_;
        color1_ = _e147;
        let _e148 = color0_;
        let _e150 = color1_;
        let _e152 = (_e148.xyz + _e150.xyz);
        let _e154 = color0_[3u];
        let _e156 = color1_[3u];
        base = vec4<f32>(_e152.x, _e152.y, _e152.z, (_e154 * _e156));
    } else {
        if override_type_3_3 {
            let _e162 = sampledColor1_;
            let _e163 = frag_color0_;
            color1_1 = (_e162 * _e163);
            let _e165 = color0_;
            let _e167 = color1_1;
            let _e169 = (_e165.xyz + _e167.xyz);
            let _e171 = color0_[3u];
            let _e173 = color1_1[3u];
            base = vec4<f32>(_e169.x, _e169.y, _e169.z, (_e171 * _e173));
        } else {
            let _e179 = sampledColor1_;
            color1_2 = _e179;
            let _e180 = color0_;
            let _e182 = color1_2;
            let _e184 = (_e180.xyz * _e182.xyz);
            base[0u] = _e184.x;
            base[1u] = _e184.y;
            base[2u] = _e184.z;
            let _e192 = color0_[3u];
            let _e194 = color1_2[3u];
            base[3u] = (_e192 * _e194);
        }
    }
    let _e197 = base;
    param_54 = _e197.xyz;
    let _e199 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_54));
    base[0u] = _e199.x;
    base[1u] = _e199.y;
    base[2u] = _e199.z;
    phi_965_ = override_type_3_4;
    if override_type_3_4 {
        let _e207 = unnamed.worldLightParams;
        phi_965_ = any((_e207.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e212 = phi_965_;
    if _e212 {
        let _e215 = unnamed.worldLightParams[1u];
        wetness = clamp(_e215, 0f, 1f);
        let _e219 = unnamed.worldLightParams[2u];
        frost = clamp(_e219, 0f, 1f);
        let _e221 = base;
        luminance = dot(_e221.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e224 = wetness;
        let _e226 = base;
        let _e228 = (_e226.xyz * mix(1f, 0.82f, _e224));
        base[0u] = _e228.x;
        base[1u] = _e228.y;
        base[2u] = _e228.z;
        let _e235 = base;
        let _e237 = luminance;
        let _e239 = luminance;
        let _e241 = luminance;
        let _e243 = frost;
        let _e246 = mix(_e235.xyz, vec3<f32>((_e237 * 0.88f), (_e239 * 0.94f), _e241), vec3((_e243 * 0.55f)));
        base[0u] = _e246.x;
        base[1u] = _e246.y;
        base[2u] = _e246.z;
    }
    let _e255 = unnamed.materialFactors[0u];
    if (_e255 >= 0f) {
        let _e258 = unnamed.materialBaseColor;
        let _e259 = base;
        base = (_e259 * _e258);
    }
    let _e264 = unnamed.packed_indices[2i][3u];
    let _e266 = ((_e264 != 0u) && override_type_3_5);
    phi_1039_ = _e266;
    if _e266 {
        let _e267 = textureDimensions(gtaoMap, 0i);
        phi_1039_ = (vec2<i32>(_e267).x > 8i);
    }
    let _e272 = phi_1039_;
    if _e272 {
        let _e273 = sampledColor0_;
        tint_1 = _e273.xyz;
        if override_type_3_6 {
            let _e275 = sampledColor1_;
            tint_1 = _e275.xyz;
        }
        let _e277 = sampledColor0_;
        baked_1 = _e277.xyz;
        if override_type_3_7 {
            let _e279 = sampledColor1_;
            baked_1 = _e279.xyz;
        }
        let _e281 = gl_FragCoord_1;
        let _e284 = textureLoad(gtaoMap, vec2<i32>(_e281.xy), 0i);
        let _e285 = tint_1;
        param_55 = _e285;
        let _e286 = baked_1;
        param_56 = _e286;
        param_57 = _e284.xy;
        let _e289 = gl_FragCoord_1[3u];
        param_58 = _e289;
        let _e290 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_55), (&param_56), (&param_57), (&param_58));
        let _e291 = base;
        let _e293 = (_e291.xyz * _e290);
        base[0u] = _e293.x;
        base[1u] = _e293.y;
        base[2u] = _e293.z;
    }
    let _e300 = color0_;
    let _e303 = unnamed.emissionRadiance;
    let _e306 = base;
    let _e308 = (_e306.xyz + (_e300.xyz * _e303.xyz));
    base[0u] = _e308.x;
    base[1u] = _e308.y;
    base[2u] = _e308.z;
    let _e315 = wired_advanced_fog_enabled_u0028_();
    if _e315 {
        let _e316 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e316;
        let _e317 = base;
        let _e320 = unnamed.advancedFogColorDensity;
        let _e322 = fogAmount;
        let _e324 = mix(_e317.xyz, _e320.xyz, vec3(_e322));
        base[0u] = _e324.x;
        base[1u] = _e324.y;
        base[2u] = _e324.z;
    }
    if override_type_3_8 {
        let _e332 = base[3u];
        if (_e332 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e334 = base;
            let _e336 = base;
            if (dot(_e334.xyz, _e336.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e340 = base;
    out_color = _e340;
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
