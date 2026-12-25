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
override override_type_3_2: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_3: bool = (discard_mode == 1i);
override override_type_3_4: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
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

    let _e110 = (*hist)[1u];
    let _e111 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e110 * _e111) - 1f))));
    let _e118 = (*hist)[0u];
    raw = clamp(_e118, 0f, 1f);
    let _e120 = raw;
    let _e121 = raw;
    let _e125 = confidence;
    v = mix(1f, (_e120 * (0.35f + (0.65f * _e121))), _e125);
    let _e127 = (*tint);
    c = clamp(_e127, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e129 = c;
    let _e132 = v;
    let _e134 = c;
    let _e138 = v;
    let _e140 = c;
    let _e144 = v;
    bounce = (((((((((_e129 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e132) - (_e134 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e138) + (_e140 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e144);
    let _e146 = (*baked);
    light = dot(_e146, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e148 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e148)));
    let _e152 = weight;
    let _e154 = v;
    let _e156 = v;
    gain = (1f - (((0.72f * _e152) * _e154) * (1f - _e156)));
    let _e160 = gain;
    let _e161 = bounce;
    let _e162 = v;
    let _e165 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e161, vec3(_e162), vec3<f32>(1f, 1f, 1f)), vec3(_e165)) * _e160);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e100 = (*shell);
    filtered = (1f + ((_e100 - 1f) * 0.35f));
    let _e104 = (*opaque);
    let _e105 = filtered;
    let _e107 = (*opaque);
    let _e108 = filtered;
    return select(_e108, _e107, (_e104 < _e105));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e103 = (*receiver);
    let _e104 = (*bias);
    z = (_e103 - _e104);
    let _e106 = (*modelDepth);
    let _e107 = z;
    let _e108 = (_e106 >= _e107);
    phi_355_ = _e108;
    if !(_e108) {
        let _e110 = (*worldDepth);
        let _e111 = (*modelDepth);
        let _e113 = (*worldDepth);
        let _e114 = z;
        phi_355_ = ((_e110 > _e111) && (_e113 < _e114));
    }
    let _e118 = phi_355_;
    if _e118 {
        return 1f;
    }
    let _e119 = (*receiver);
    let _e120 = (*modelDepth);
    gap = ((_e119 - _e120) * 8192f);
    let _e123 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e123)));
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

    let _e133 = (*receiver_1);
    let _e134 = (*bias_1);
    z_1 = (_e133 - _e134);
    let _e136 = (*d00_);
    let _e137 = (*d10_);
    let _e139 = (*d01_);
    let _e140 = (*d11_);
    let _e143 = z_1;
    if (min(min(_e136, _e137), min(_e139, _e140)) >= _e143) {
        return 1f;
    }
    let _e145 = (*worldDepth_1);
    param = _e145;
    let _e146 = (*d00_);
    param_1 = _e146;
    let _e147 = (*receiver_1);
    param_2 = _e147;
    let _e148 = (*bias_1);
    param_3 = _e148;
    let _e149 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e149;
    let _e150 = (*worldDepth_1);
    param_4 = _e150;
    let _e151 = (*d10_);
    param_5 = _e151;
    let _e152 = (*receiver_1);
    param_6 = _e152;
    let _e153 = (*bias_1);
    param_7 = _e153;
    let _e154 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e154;
    let _e155 = (*worldDepth_1);
    param_8 = _e155;
    let _e156 = (*d01_);
    param_9 = _e156;
    let _e157 = (*receiver_1);
    param_10 = _e157;
    let _e158 = (*bias_1);
    param_11 = _e158;
    let _e159 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e159;
    let _e160 = (*worldDepth_1);
    param_12 = _e160;
    let _e161 = (*d11_);
    param_13 = _e161;
    let _e162 = (*receiver_1);
    param_14 = _e162;
    let _e163 = (*bias_1);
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
    let _e176 = c_1;
    let _e177 = d;
    let _e178 = c_1;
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
    let _e203 = c_1;
    let _e204 = c_1;
    let _e206 = d;
    let _e207 = d;
    let _e209 = c_1;
    let _e210 = c_1;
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

    let _e111 = (*q);
    let _e117 = textureLoad(shadowMap, vec2<i32>(_e111.x, _e111.y), i32(_e111.z), 0i);
    let _e118 = (*q);
    let _e119 = (_e118 + vec3<i32>(1i, 0i, 0i));
    let _e125 = textureLoad(shadowMap, vec2<i32>(_e119.x, _e119.y), i32(_e119.z), 0i);
    let _e126 = (*q);
    let _e127 = (_e126 + vec3<i32>(0i, 1i, 0i));
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(1i, 1i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*world);
    param_16 = _e142;
    param_17 = _e117.x;
    param_18 = _e125.x;
    param_19 = _e133.x;
    param_20 = _e141.x;
    let _e148 = (*f)[0u];
    param_21 = _e148;
    let _e150 = (*f)[1u];
    param_22 = _e150;
    let _e151 = (*z_2);
    param_23 = _e151;
    let _e152 = (*bias_2);
    param_24 = _e152;
    let _e153 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e153;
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
        let _e122 = c_2;
        if (_e122 < 3i) {
            let _e124 = c_2;
            let _e127 = unnamed.cascadeMVP[_e124];
            let _e128 = (*worldPos);
            p = (_e127 * vec4<f32>(_e128.x, _e128.y, _e128.z, 1f)).xyz;
            let _e136 = p[0u];
            let _e139 = p[1u];
            let _e142 = (max(abs(_e136), abs(_e139)) >= 0.99f);
            phi_607_ = _e142;
            if !(_e142) {
                let _e145 = p[2u];
                phi_607_ = (_e145 <= 0f);
            }
            let _e148 = phi_607_;
            phi_614_ = _e148;
            if !(_e148) {
                let _e151 = p[2u];
                phi_614_ = (_e151 >= 1f);
            }
            let _e154 = phi_614_;
            if _e154 {
                continue;
            }
            let _e155 = c_2;
            (*outCascade) = _e155;
            let _e156 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e156).y;
            let _e159 = p;
            let _e163 = edge;
            texel = ((_e159.xy + vec2(1f)) * (0.5f * f32(_e163)));
            let _e167 = texel;
            let _e168 = vec2<i32>(_e167);
            let _e169 = c_2;
            let _e172 = vec3<i32>(_e168.x, _e168.y, _e169);
            let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
            world_1 = _e178.x;
            let _e180 = texel;
            let _e183 = vec2<i32>((_e180 - vec2(0.5f)));
            let _e184 = c_2;
            let _e188 = edge;
            q_1 = (vec3<i32>(_e183.x, _e183.y, _e184) + vec3<i32>(_e188, 0i, 0i));
            let _e191 = texel;
            f_1 = fract((_e191 - vec2(0.5f)));
            let _e195 = c_2;
            let _e196 = c_2;
            bias_3 = ((1.5f + (f32((_e195 * _e196)) * 2f)) / 8192f);
            let _e202 = q_1;
            param_25 = _e202;
            let _e203 = f_1;
            param_26 = _e203;
            let _e204 = world_1;
            param_27 = _e204;
            let _e206 = p[2u];
            param_28 = _e206;
            let _e207 = bias_3;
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
            let _e219 = world_1;
            param_32 = _e219;
            let _e221 = p[2u];
            param_33 = _e221;
            let _e222 = bias_3;
            param_34 = _e222;
            let _e223 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e223;
            let _e224 = opaque_1;
            param_35 = _e224;
            let _e225 = shell_1;
            param_36 = _e225;
            let _e226 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e226;
        } else {
            break;
        }
        continuing {
            let _e227 = c_2;
            c_2 = (_e227 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e103 = (*rgb);
    let _e104 = shadowData_1;
    param_37 = _e104.xyz;
    let _e107 = shadowData_1[3u];
    param_38 = _e107;
    let _e108 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e109 = param_39;
    ignoredCascade = _e109;
    return (_e103 * _e108);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e98 = (*staticLighting);
    return (_e98 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;

    param_40 = lightmap_slot;
    let _e101 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e101) {
        let _e103 = (*rgb_1);
        return _e103;
    }
    if override_type_3_ {
        let _e104 = (*rgb_1);
        param_41 = _e104;
        let _e105 = frag_tex_coord0_1;
        param_42 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e106;
    }
    let _e107 = (*rgb_1);
    return _e107;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb_2);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_3);
    (*c_3) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_3);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_3);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_3);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_4 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_4;
        param_43 = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_43));
        c_4[0u] = _e134.x;
        c_4[1u] = _e134.y;
        c_4[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_4;
        param_44 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_44));
        c_4[0u] = _e146.x;
        c_4[1u] = _e146.y;
        c_4[2u] = _e146.z;
    }
    let _e153 = c_4;
    return _e153;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_45: u32;
    var param_46: vec2<f32>;
    var param_47: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_48: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;
    var param_52: f32;
    var fogAmount: f32;
    var phi_875_: bool;
    var phi_949_: bool;

    param_45 = 0u;
    let _e114 = frag_tex_coord0_1;
    param_46 = _e114;
    param_47 = 0i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    sampledColor0_ = _e115;
    let _e116 = sampledColor0_;
    color0_ = _e116;
    let _e117 = color0_;
    base = _e117;
    let _e118 = color0_;
    base = _e118;
    let _e119 = base;
    param_48 = _e119.xyz;
    let _e121 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_48));
    base[0u] = _e121.x;
    base[1u] = _e121.y;
    base[2u] = _e121.z;
    phi_875_ = override_type_3_1;
    if override_type_3_1 {
        let _e129 = unnamed.worldLightParams;
        phi_875_ = any((_e129.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e134 = phi_875_;
    if _e134 {
        let _e137 = unnamed.worldLightParams[1u];
        wetness = clamp(_e137, 0f, 1f);
        let _e141 = unnamed.worldLightParams[2u];
        frost = clamp(_e141, 0f, 1f);
        let _e143 = base;
        luminance = dot(_e143.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e146 = wetness;
        let _e148 = base;
        let _e150 = (_e148.xyz * mix(1f, 0.82f, _e146));
        base[0u] = _e150.x;
        base[1u] = _e150.y;
        base[2u] = _e150.z;
        let _e157 = base;
        let _e159 = luminance;
        let _e161 = luminance;
        let _e163 = luminance;
        let _e165 = frost;
        let _e168 = mix(_e157.xyz, vec3<f32>((_e159 * 0.88f), (_e161 * 0.94f), _e163), vec3((_e165 * 0.55f)));
        base[0u] = _e168.x;
        base[1u] = _e168.y;
        base[2u] = _e168.z;
    }
    let _e177 = unnamed.materialFactors[0u];
    if (_e177 >= 0f) {
        let _e180 = unnamed.materialBaseColor;
        let _e181 = base;
        base = (_e181 * _e180);
    }
    let _e186 = unnamed.packed_indices[2i][3u];
    let _e188 = ((_e186 != 0u) && override_type_3_2);
    phi_949_ = _e188;
    if _e188 {
        let _e189 = textureDimensions(gtaoMap, 0i);
        phi_949_ = (vec2<i32>(_e189).x > 8i);
    }
    let _e194 = phi_949_;
    if _e194 {
        let _e195 = sampledColor0_;
        tint_1 = _e195.xyz;
        let _e197 = sampledColor0_;
        baked_1 = _e197.xyz;
        let _e199 = gl_FragCoord_1;
        let _e202 = textureLoad(gtaoMap, vec2<i32>(_e199.xy), 0i);
        let _e203 = tint_1;
        param_49 = _e203;
        let _e204 = baked_1;
        param_50 = _e204;
        param_51 = _e202.xy;
        let _e207 = gl_FragCoord_1[3u];
        param_52 = _e207;
        let _e208 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_49), (&param_50), (&param_51), (&param_52));
        let _e209 = base;
        let _e211 = (_e209.xyz * _e208);
        base[0u] = _e211.x;
        base[1u] = _e211.y;
        base[2u] = _e211.z;
    }
    let _e218 = color0_;
    let _e221 = unnamed.emissionRadiance;
    let _e224 = base;
    let _e226 = (_e224.xyz + (_e218.xyz * _e221.xyz));
    base[0u] = _e226.x;
    base[1u] = _e226.y;
    base[2u] = _e226.z;
    let _e233 = wired_advanced_fog_enabled_u0028_();
    if _e233 {
        let _e234 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e234;
        let _e235 = base;
        let _e238 = unnamed.advancedFogColorDensity;
        let _e240 = fogAmount;
        let _e242 = mix(_e235.xyz, _e238.xyz, vec3(_e240));
        base[0u] = _e242.x;
        base[1u] = _e242.y;
        base[2u] = _e242.z;
    }
    if override_type_3_3 {
        let _e250 = base[3u];
        if (_e250 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e252 = base;
            let _e254 = base;
            if (dot(_e252.xyz, _e254.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e258 = base;
    out_color = _e258;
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
