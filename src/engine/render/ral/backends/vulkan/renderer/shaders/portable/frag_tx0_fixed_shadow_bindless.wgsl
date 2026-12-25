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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e102 + 0.5f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e109 = fogType;
    let _e112 = fogType;
    return (((_e107 > 0.5f) && (_e109 >= 1i)) && (_e112 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e102 = wired_advanced_fog_enabled_u0028_();
    if !(_e102) {
        return 0f;
    }
    let _e105 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e105, 0.000001f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e110 + 0.5f));
    let _e113 = fogType_1;
    if (_e113 == 1i) {
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e117 <= 0f) {
            return 0f;
        }
        let _e119 = viewDepth;
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e119 / _e122), 0f, 1f);
    }
    let _e127 = unnamed.advancedFogColorDensity[3u];
    let _e129 = viewDepth;
    opticalDepth = (max(_e127, 0f) * _e129);
    let _e131 = fogType_1;
    if (_e131 == 2i) {
        let _e133 = opticalDepth;
        return clamp((1f - exp(-(_e133))), 0f, 1f);
    }
    let _e138 = opticalDepth;
    let _e139 = opticalDepth;
    return clamp((1f - exp(-((_e138 * _e139)))), 0f, 1f);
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

    let _e112 = (*hist)[1u];
    let _e113 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e112 * _e113) - 1f))));
    let _e120 = (*hist)[0u];
    raw = clamp(_e120, 0f, 1f);
    let _e122 = raw;
    let _e123 = raw;
    let _e127 = confidence;
    v = mix(1f, (_e122 * (0.35f + (0.65f * _e123))), _e127);
    let _e129 = (*tint);
    c = clamp(_e129, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e131 = c;
    let _e134 = v;
    let _e136 = c;
    let _e140 = v;
    let _e142 = c;
    let _e146 = v;
    bounce = (((((((((_e131 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e134) - (_e136 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e140) + (_e142 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e146);
    let _e148 = (*baked);
    light = dot(_e148, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e150 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e150)));
    let _e154 = weight;
    let _e156 = v;
    let _e158 = v;
    gain = (1f - (((0.72f * _e154) * _e156) * (1f - _e158)));
    let _e162 = gain;
    let _e163 = bounce;
    let _e164 = v;
    let _e167 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e163, vec3(_e164), vec3<f32>(1f, 1f, 1f)), vec3(_e167)) * _e162);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e102 = (*shell);
    filtered = (1f + ((_e102 - 1f) * 0.35f));
    let _e106 = (*opaque);
    let _e107 = filtered;
    let _e109 = (*opaque);
    let _e110 = filtered;
    return select(_e110, _e109, (_e106 < _e107));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e105 = (*receiver);
    let _e106 = (*bias);
    z = (_e105 - _e106);
    let _e108 = (*modelDepth);
    let _e109 = z;
    let _e110 = (_e108 >= _e109);
    phi_355_ = _e110;
    if !(_e110) {
        let _e112 = (*worldDepth);
        let _e113 = (*modelDepth);
        let _e115 = (*worldDepth);
        let _e116 = z;
        phi_355_ = ((_e112 > _e113) && (_e115 < _e116));
    }
    let _e120 = phi_355_;
    if _e120 {
        return 1f;
    }
    let _e121 = (*receiver);
    let _e122 = (*modelDepth);
    gap = ((_e121 - _e122) * 8192f);
    let _e125 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e125)));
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

    let _e135 = (*receiver_1);
    let _e136 = (*bias_1);
    z_1 = (_e135 - _e136);
    let _e138 = (*d00_);
    let _e139 = (*d10_);
    let _e141 = (*d01_);
    let _e142 = (*d11_);
    let _e145 = z_1;
    if (min(min(_e138, _e139), min(_e141, _e142)) >= _e145) {
        return 1f;
    }
    let _e147 = (*worldDepth_1);
    param = _e147;
    let _e148 = (*d00_);
    param_1 = _e148;
    let _e149 = (*receiver_1);
    param_2 = _e149;
    let _e150 = (*bias_1);
    param_3 = _e150;
    let _e151 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e151;
    let _e152 = (*worldDepth_1);
    param_4 = _e152;
    let _e153 = (*d10_);
    param_5 = _e153;
    let _e154 = (*receiver_1);
    param_6 = _e154;
    let _e155 = (*bias_1);
    param_7 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e156;
    let _e157 = (*worldDepth_1);
    param_8 = _e157;
    let _e158 = (*d01_);
    param_9 = _e158;
    let _e159 = (*receiver_1);
    param_10 = _e159;
    let _e160 = (*bias_1);
    param_11 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e161;
    let _e162 = (*worldDepth_1);
    param_12 = _e162;
    let _e163 = (*d11_);
    param_13 = _e163;
    let _e164 = (*receiver_1);
    param_14 = _e164;
    let _e165 = (*bias_1);
    param_15 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e166;
    let _e167 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e167);
    let _e169 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e169);
    let _e171 = a;
    let _e172 = b;
    let _e173 = a;
    let _e175 = (*x);
    row0_ = (_e171 + ((_e172 - _e173) * _e175));
    let _e178 = c_1;
    let _e179 = d;
    let _e180 = c_1;
    let _e182 = (*x);
    row1_ = (_e178 + ((_e179 - _e180) * _e182));
    let _e185 = row0_;
    let _e186 = row1_;
    let _e187 = row0_;
    let _e189 = (*y);
    mean = (_e185 + ((_e186 - _e187) * _e189));
    let _e192 = a;
    let _e193 = a;
    let _e195 = b;
    let _e196 = b;
    let _e198 = a;
    let _e199 = a;
    let _e202 = (*x);
    sq0_ = ((_e192 * _e193) + (((_e195 * _e196) - (_e198 * _e199)) * _e202));
    let _e205 = c_1;
    let _e206 = c_1;
    let _e208 = d;
    let _e209 = d;
    let _e211 = c_1;
    let _e212 = c_1;
    let _e215 = (*x);
    sq1_ = ((_e205 * _e206) + (((_e208 * _e209) - (_e211 * _e212)) * _e215));
    let _e218 = sq0_;
    let _e219 = sq1_;
    let _e220 = sq0_;
    let _e222 = (*y);
    let _e225 = mean;
    let _e226 = mean;
    variance = ((_e218 + ((_e219 - _e220) * _e222)) - (_e225 * _e226));
    let _e229 = mean;
    let _e230 = variance;
    return (_e229 - (1.75f * _e230));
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

    let _e113 = (*q);
    let _e119 = textureLoad(shadowMap, vec2<i32>(_e113.x, _e113.y), i32(_e113.z), 0i);
    let _e120 = (*q);
    let _e121 = (_e120 + vec3<i32>(1i, 0i, 0i));
    let _e127 = textureLoad(shadowMap, vec2<i32>(_e121.x, _e121.y), i32(_e121.z), 0i);
    let _e128 = (*q);
    let _e129 = (_e128 + vec3<i32>(0i, 1i, 0i));
    let _e135 = textureLoad(shadowMap, vec2<i32>(_e129.x, _e129.y), i32(_e129.z), 0i);
    let _e136 = (*q);
    let _e137 = (_e136 + vec3<i32>(1i, 1i, 0i));
    let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
    let _e144 = (*world);
    param_16 = _e144;
    param_17 = _e119.x;
    param_18 = _e127.x;
    param_19 = _e135.x;
    param_20 = _e143.x;
    let _e150 = (*f)[0u];
    param_21 = _e150;
    let _e152 = (*f)[1u];
    param_22 = _e152;
    let _e153 = (*z_2);
    param_23 = _e153;
    let _e154 = (*bias_2);
    param_24 = _e154;
    let _e155 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e155;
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
        let _e124 = c_2;
        if (_e124 < 3i) {
            let _e126 = c_2;
            let _e129 = unnamed.cascadeMVP[_e126];
            let _e130 = (*worldPos);
            p = (_e129 * vec4<f32>(_e130.x, _e130.y, _e130.z, 1f)).xyz;
            let _e138 = p[0u];
            let _e141 = p[1u];
            let _e144 = (max(abs(_e138), abs(_e141)) >= 0.99f);
            phi_607_ = _e144;
            if !(_e144) {
                let _e147 = p[2u];
                phi_607_ = (_e147 <= 0f);
            }
            let _e150 = phi_607_;
            phi_614_ = _e150;
            if !(_e150) {
                let _e153 = p[2u];
                phi_614_ = (_e153 >= 1f);
            }
            let _e156 = phi_614_;
            if _e156 {
                continue;
            }
            let _e157 = c_2;
            (*outCascade) = _e157;
            let _e158 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e158).y;
            let _e161 = p;
            let _e165 = edge;
            texel = ((_e161.xy + vec2(1f)) * (0.5f * f32(_e165)));
            let _e169 = texel;
            let _e170 = vec2<i32>(_e169);
            let _e171 = c_2;
            let _e174 = vec3<i32>(_e170.x, _e170.y, _e171);
            let _e180 = textureLoad(shadowMap, vec2<i32>(_e174.x, _e174.y), i32(_e174.z), 0i);
            world_1 = _e180.x;
            let _e182 = texel;
            let _e185 = vec2<i32>((_e182 - vec2(0.5f)));
            let _e186 = c_2;
            let _e190 = edge;
            q_1 = (vec3<i32>(_e185.x, _e185.y, _e186) + vec3<i32>(_e190, 0i, 0i));
            let _e193 = texel;
            f_1 = fract((_e193 - vec2(0.5f)));
            let _e197 = c_2;
            let _e198 = c_2;
            bias_3 = ((1.5f + (f32((_e197 * _e198)) * 2f)) / 8192f);
            let _e204 = q_1;
            param_25 = _e204;
            let _e205 = f_1;
            param_26 = _e205;
            let _e206 = world_1;
            param_27 = _e206;
            let _e208 = p[2u];
            param_28 = _e208;
            let _e209 = bias_3;
            param_29 = _e209;
            let _e210 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e210;
            let _e213 = unnamed.cascadeSplits[3u];
            if (_e213 <= 0f) {
                let _e215 = opaque_1;
                return _e215;
            }
            let _e216 = q_1;
            let _e217 = edge;
            param_30 = (_e216 + vec3<i32>(_e217, 0i, 0i));
            let _e220 = f_1;
            param_31 = _e220;
            let _e221 = world_1;
            param_32 = _e221;
            let _e223 = p[2u];
            param_33 = _e223;
            let _e224 = bias_3;
            param_34 = _e224;
            let _e225 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e225;
            let _e226 = opaque_1;
            param_35 = _e226;
            let _e227 = shell_1;
            param_36 = _e227;
            let _e228 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e228;
        } else {
            break;
        }
        continuing {
            let _e229 = c_2;
            c_2 = (_e229 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e105 = (*rgb);
    let _e106 = shadowData_1;
    param_37 = _e106.xyz;
    let _e109 = shadowData_1[3u];
    param_38 = _e109;
    let _e110 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e111 = param_39;
    ignoredCascade = _e111;
    return (_e105 * _e110);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e100 = (*staticLighting);
    return (_e100 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;

    param_40 = lightmap_slot;
    let _e103 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e103) {
        let _e105 = (*rgb_1);
        return _e105;
    }
    if override_type_3_ {
        let _e106 = (*rgb_1);
        param_41 = _e106;
        let _e107 = frag_tex_coord0_1;
        param_42 = _e107;
        let _e108 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e108;
    }
    let _e109 = (*rgb_1);
    return _e109;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e102 = (*rgb_2);
    let _e105 = unnamed.worldLightParams[0u];
    boosted = (_e102 * _e105);
    let _e108 = boosted[0u];
    let _e110 = boosted[1u];
    let _e112 = boosted[2u];
    peak = max(_e108, max(_e110, _e112));
    let _e115 = peak;
    if (_e115 > 1f) {
        let _e117 = peak;
        let _e118 = boosted;
        boosted = (_e118 / vec3(_e117));
    }
    let _e121 = boosted;
    return _e121;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e103 = (*c_3);
    (*c_3) = max(_e103, vec3<f32>(0f, 0f, 0f));
    let _e105 = (*c_3);
    cutoff = (_e105 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e107 = (*c_3);
    lo = (_e107 / vec3(12.92f));
    let _e110 = (*c_3);
    hi = pow(((_e110 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e115 = hi;
    let _e116 = lo;
    let _e117 = cutoff;
    return mix(_e115, _e116, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e117));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;

    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e115 = (*role);
    let _e117 = (*role);
    let _e122 = unnamed.packed_indices[(_e115 / 4u)][(_e117 % 4u)];
    let _e127 = (*uv);
    let _e128 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e122 >> bitcast<u32>(12i)) & 255u)], _e127);
    c_4 = _e128;
    let _e129 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e129))) == 0i) {
        let _e134 = c_4;
        param_43 = _e134.xyz;
        let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_43));
        c_4[0u] = _e136.x;
        c_4[1u] = _e136.y;
        c_4[2u] = _e136.z;
    }
    let _e143 = (*slot);
    if (lightmap_slot == (_e143 + 1i)) {
        let _e146 = c_4;
        param_44 = _e146.xyz;
        let _e148 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_44));
        c_4[0u] = _e148.x;
        c_4[1u] = _e148.y;
        c_4[2u] = _e148.z;
    }
    let _e155 = c_4;
    return _e155;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_45: u32;
    var param_46: vec2<f32>;
    var param_47: i32;
    var frag_color: vec4<f32>;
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
    var phi_884_: bool;
    var phi_958_: bool;

    param_45 = 0u;
    let _e117 = frag_tex_coord0_1;
    param_46 = _e117;
    param_47 = 0i;
    let _e118 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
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
    param_48 = _e128.xyz;
    let _e130 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_48));
    base[0u] = _e130.x;
    base[1u] = _e130.y;
    base[2u] = _e130.z;
    phi_884_ = override_type_3_1;
    if override_type_3_1 {
        let _e138 = unnamed.worldLightParams;
        phi_884_ = any((_e138.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e143 = phi_884_;
    if _e143 {
        let _e146 = unnamed.worldLightParams[1u];
        wetness = clamp(_e146, 0f, 1f);
        let _e150 = unnamed.worldLightParams[2u];
        frost = clamp(_e150, 0f, 1f);
        let _e152 = base;
        luminance = dot(_e152.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e155 = wetness;
        let _e157 = base;
        let _e159 = (_e157.xyz * mix(1f, 0.82f, _e155));
        base[0u] = _e159.x;
        base[1u] = _e159.y;
        base[2u] = _e159.z;
        let _e166 = base;
        let _e168 = luminance;
        let _e170 = luminance;
        let _e172 = luminance;
        let _e174 = frost;
        let _e177 = mix(_e166.xyz, vec3<f32>((_e168 * 0.88f), (_e170 * 0.94f), _e172), vec3((_e174 * 0.55f)));
        base[0u] = _e177.x;
        base[1u] = _e177.y;
        base[2u] = _e177.z;
    }
    let _e186 = unnamed.materialFactors[0u];
    if (_e186 >= 0f) {
        let _e189 = unnamed.materialBaseColor;
        let _e190 = base;
        base = (_e190 * _e189);
    }
    let _e195 = unnamed.packed_indices[2i][3u];
    let _e197 = ((_e195 != 0u) && override_type_3_2);
    phi_958_ = _e197;
    if _e197 {
        let _e198 = textureDimensions(gtaoMap, 0i);
        phi_958_ = (vec2<i32>(_e198).x > 8i);
    }
    let _e203 = phi_958_;
    if _e203 {
        let _e204 = sampledColor0_;
        tint_1 = _e204.xyz;
        let _e206 = sampledColor0_;
        baked_1 = _e206.xyz;
        let _e208 = gl_FragCoord_1;
        let _e211 = textureLoad(gtaoMap, vec2<i32>(_e208.xy), 0i);
        let _e212 = tint_1;
        param_49 = _e212;
        let _e213 = baked_1;
        param_50 = _e213;
        param_51 = _e211.xy;
        let _e216 = gl_FragCoord_1[3u];
        param_52 = _e216;
        let _e217 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_49), (&param_50), (&param_51), (&param_52));
        let _e218 = base;
        let _e220 = (_e218.xyz * _e217);
        base[0u] = _e220.x;
        base[1u] = _e220.y;
        base[2u] = _e220.z;
    }
    let _e227 = color0_;
    let _e230 = unnamed.emissionRadiance;
    let _e233 = base;
    let _e235 = (_e233.xyz + (_e227.xyz * _e230.xyz));
    base[0u] = _e235.x;
    base[1u] = _e235.y;
    base[2u] = _e235.z;
    let _e242 = wired_advanced_fog_enabled_u0028_();
    if _e242 {
        let _e243 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e243;
        let _e244 = base;
        let _e247 = unnamed.advancedFogColorDensity;
        let _e249 = fogAmount;
        let _e251 = mix(_e244.xyz, _e247.xyz, vec3(_e249));
        base[0u] = _e251.x;
        base[1u] = _e251.y;
        base[2u] = _e251.z;
    }
    if override_type_3_3 {
        let _e259 = base[3u];
        if (_e259 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e261 = base;
            let _e263 = base;
            if (dot(_e261.xyz, _e263.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e267 = base;
    out_color = _e267;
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
