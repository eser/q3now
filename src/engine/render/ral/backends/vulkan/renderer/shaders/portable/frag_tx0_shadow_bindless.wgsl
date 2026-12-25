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
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e101 + 0.5f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e108 = fogType;
    let _e111 = fogType;
    return (((_e106 > 0.5f) && (_e108 >= 1i)) && (_e111 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e101 = wired_advanced_fog_enabled_u0028_();
    if !(_e101) {
        return 0f;
    }
    let _e104 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e104, 0.000001f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e109 + 0.5f));
    let _e112 = fogType_1;
    if (_e112 == 1i) {
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e116 <= 0f) {
            return 0f;
        }
        let _e118 = viewDepth;
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e118 / _e121), 0f, 1f);
    }
    let _e126 = unnamed.advancedFogColorDensity[3u];
    let _e128 = viewDepth;
    opticalDepth = (max(_e126, 0f) * _e128);
    let _e130 = fogType_1;
    if (_e130 == 2i) {
        let _e132 = opticalDepth;
        return clamp((1f - exp(-(_e132))), 0f, 1f);
    }
    let _e137 = opticalDepth;
    let _e138 = opticalDepth;
    return clamp((1f - exp(-((_e137 * _e138)))), 0f, 1f);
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

    let _e111 = (*hist)[1u];
    let _e112 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e111 * _e112) - 1f))));
    let _e119 = (*hist)[0u];
    raw = clamp(_e119, 0f, 1f);
    let _e121 = raw;
    let _e122 = raw;
    let _e126 = confidence;
    v = mix(1f, (_e121 * (0.35f + (0.65f * _e122))), _e126);
    let _e128 = (*tint);
    c = clamp(_e128, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e130 = c;
    let _e133 = v;
    let _e135 = c;
    let _e139 = v;
    let _e141 = c;
    let _e145 = v;
    bounce = (((((((((_e130 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e133) - (_e135 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e139) + (_e141 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e145);
    let _e147 = (*baked);
    light = dot(_e147, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e149 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e149)));
    let _e153 = weight;
    let _e155 = v;
    let _e157 = v;
    gain = (1f - (((0.72f * _e153) * _e155) * (1f - _e157)));
    let _e161 = gain;
    let _e162 = bounce;
    let _e163 = v;
    let _e166 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e162, vec3(_e163), vec3<f32>(1f, 1f, 1f)), vec3(_e166)) * _e161);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e101 = (*shell);
    filtered = (1f + ((_e101 - 1f) * 0.35f));
    let _e105 = (*opaque);
    let _e106 = filtered;
    let _e108 = (*opaque);
    let _e109 = filtered;
    return select(_e109, _e108, (_e105 < _e106));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e104 = (*receiver);
    let _e105 = (*bias);
    z = (_e104 - _e105);
    let _e107 = (*modelDepth);
    let _e108 = z;
    let _e109 = (_e107 >= _e108);
    phi_355_ = _e109;
    if !(_e109) {
        let _e111 = (*worldDepth);
        let _e112 = (*modelDepth);
        let _e114 = (*worldDepth);
        let _e115 = z;
        phi_355_ = ((_e111 > _e112) && (_e114 < _e115));
    }
    let _e119 = phi_355_;
    if _e119 {
        return 1f;
    }
    let _e120 = (*receiver);
    let _e121 = (*modelDepth);
    gap = ((_e120 - _e121) * 8192f);
    let _e124 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e124)));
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

    let _e134 = (*receiver_1);
    let _e135 = (*bias_1);
    z_1 = (_e134 - _e135);
    let _e137 = (*d00_);
    let _e138 = (*d10_);
    let _e140 = (*d01_);
    let _e141 = (*d11_);
    let _e144 = z_1;
    if (min(min(_e137, _e138), min(_e140, _e141)) >= _e144) {
        return 1f;
    }
    let _e146 = (*worldDepth_1);
    param = _e146;
    let _e147 = (*d00_);
    param_1 = _e147;
    let _e148 = (*receiver_1);
    param_2 = _e148;
    let _e149 = (*bias_1);
    param_3 = _e149;
    let _e150 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e150;
    let _e151 = (*worldDepth_1);
    param_4 = _e151;
    let _e152 = (*d10_);
    param_5 = _e152;
    let _e153 = (*receiver_1);
    param_6 = _e153;
    let _e154 = (*bias_1);
    param_7 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e155;
    let _e156 = (*worldDepth_1);
    param_8 = _e156;
    let _e157 = (*d01_);
    param_9 = _e157;
    let _e158 = (*receiver_1);
    param_10 = _e158;
    let _e159 = (*bias_1);
    param_11 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e160;
    let _e161 = (*worldDepth_1);
    param_12 = _e161;
    let _e162 = (*d11_);
    param_13 = _e162;
    let _e163 = (*receiver_1);
    param_14 = _e163;
    let _e164 = (*bias_1);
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
    let _e177 = c_1;
    let _e178 = d;
    let _e179 = c_1;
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
    let _e204 = c_1;
    let _e205 = c_1;
    let _e207 = d;
    let _e208 = d;
    let _e210 = c_1;
    let _e211 = c_1;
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

    let _e112 = (*q);
    let _e118 = textureLoad(shadowMap, vec2<i32>(_e112.x, _e112.y), i32(_e112.z), 0i);
    let _e119 = (*q);
    let _e120 = (_e119 + vec3<i32>(1i, 0i, 0i));
    let _e126 = textureLoad(shadowMap, vec2<i32>(_e120.x, _e120.y), i32(_e120.z), 0i);
    let _e127 = (*q);
    let _e128 = (_e127 + vec3<i32>(0i, 1i, 0i));
    let _e134 = textureLoad(shadowMap, vec2<i32>(_e128.x, _e128.y), i32(_e128.z), 0i);
    let _e135 = (*q);
    let _e136 = (_e135 + vec3<i32>(1i, 1i, 0i));
    let _e142 = textureLoad(shadowMap, vec2<i32>(_e136.x, _e136.y), i32(_e136.z), 0i);
    let _e143 = (*world);
    param_16 = _e143;
    param_17 = _e118.x;
    param_18 = _e126.x;
    param_19 = _e134.x;
    param_20 = _e142.x;
    let _e149 = (*f)[0u];
    param_21 = _e149;
    let _e151 = (*f)[1u];
    param_22 = _e151;
    let _e152 = (*z_2);
    param_23 = _e152;
    let _e153 = (*bias_2);
    param_24 = _e153;
    let _e154 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e154;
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
        let _e123 = c_2;
        if (_e123 < 3i) {
            let _e125 = c_2;
            let _e128 = unnamed.cascadeMVP[_e125];
            let _e129 = (*worldPos);
            p = (_e128 * vec4<f32>(_e129.x, _e129.y, _e129.z, 1f)).xyz;
            let _e137 = p[0u];
            let _e140 = p[1u];
            let _e143 = (max(abs(_e137), abs(_e140)) >= 0.99f);
            phi_607_ = _e143;
            if !(_e143) {
                let _e146 = p[2u];
                phi_607_ = (_e146 <= 0f);
            }
            let _e149 = phi_607_;
            phi_614_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_614_ = (_e152 >= 1f);
            }
            let _e155 = phi_614_;
            if _e155 {
                continue;
            }
            let _e156 = c_2;
            (*outCascade) = _e156;
            let _e157 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e157).y;
            let _e160 = p;
            let _e164 = edge;
            texel = ((_e160.xy + vec2(1f)) * (0.5f * f32(_e164)));
            let _e168 = texel;
            let _e169 = vec2<i32>(_e168);
            let _e170 = c_2;
            let _e173 = vec3<i32>(_e169.x, _e169.y, _e170);
            let _e179 = textureLoad(shadowMap, vec2<i32>(_e173.x, _e173.y), i32(_e173.z), 0i);
            world_1 = _e179.x;
            let _e181 = texel;
            let _e184 = vec2<i32>((_e181 - vec2(0.5f)));
            let _e185 = c_2;
            let _e189 = edge;
            q_1 = (vec3<i32>(_e184.x, _e184.y, _e185) + vec3<i32>(_e189, 0i, 0i));
            let _e192 = texel;
            f_1 = fract((_e192 - vec2(0.5f)));
            let _e196 = c_2;
            let _e197 = c_2;
            bias_3 = ((1.5f + (f32((_e196 * _e197)) * 2f)) / 8192f);
            let _e203 = q_1;
            param_25 = _e203;
            let _e204 = f_1;
            param_26 = _e204;
            let _e205 = world_1;
            param_27 = _e205;
            let _e207 = p[2u];
            param_28 = _e207;
            let _e208 = bias_3;
            param_29 = _e208;
            let _e209 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e209;
            let _e212 = unnamed.cascadeSplits[3u];
            if (_e212 <= 0f) {
                let _e214 = opaque_1;
                return _e214;
            }
            let _e215 = q_1;
            let _e216 = edge;
            param_30 = (_e215 + vec3<i32>(_e216, 0i, 0i));
            let _e219 = f_1;
            param_31 = _e219;
            let _e220 = world_1;
            param_32 = _e220;
            let _e222 = p[2u];
            param_33 = _e222;
            let _e223 = bias_3;
            param_34 = _e223;
            let _e224 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e224;
            let _e225 = opaque_1;
            param_35 = _e225;
            let _e226 = shell_1;
            param_36 = _e226;
            let _e227 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e227;
        } else {
            break;
        }
        continuing {
            let _e228 = c_2;
            c_2 = (_e228 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e104 = (*rgb);
    let _e105 = shadowData_1;
    param_37 = _e105.xyz;
    let _e108 = shadowData_1[3u];
    param_38 = _e108;
    let _e109 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e110 = param_39;
    ignoredCascade = _e110;
    return (_e104 * _e109);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e99 = (*staticLighting);
    return (_e99 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;

    param_40 = lightmap_slot;
    let _e102 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e102) {
        let _e104 = (*rgb_1);
        return _e104;
    }
    if override_type_3_ {
        let _e105 = (*rgb_1);
        param_41 = _e105;
        let _e106 = frag_tex_coord0_1;
        param_42 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e107;
    }
    let _e108 = (*rgb_1);
    return _e108;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e101 = (*rgb_2);
    let _e104 = unnamed.worldLightParams[0u];
    boosted = (_e101 * _e104);
    let _e107 = boosted[0u];
    let _e109 = boosted[1u];
    let _e111 = boosted[2u];
    peak = max(_e107, max(_e109, _e111));
    let _e114 = peak;
    if (_e114 > 1f) {
        let _e116 = peak;
        let _e117 = boosted;
        boosted = (_e117 / vec3(_e116));
    }
    let _e120 = boosted;
    return _e120;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e102 = (*c_3);
    (*c_3) = max(_e102, vec3<f32>(0f, 0f, 0f));
    let _e104 = (*c_3);
    cutoff = (_e104 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e106 = (*c_3);
    lo = (_e106 / vec3(12.92f));
    let _e109 = (*c_3);
    hi = pow(((_e109 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e114 = hi;
    let _e115 = lo;
    let _e116 = cutoff;
    return mix(_e114, _e115, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e116));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;

    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e126 = (*uv);
    let _e127 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e121 >> bitcast<u32>(12i)) & 255u)], _e126);
    c_4 = _e127;
    let _e128 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e128))) == 0i) {
        let _e133 = c_4;
        param_43 = _e133.xyz;
        let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_43));
        c_4[0u] = _e135.x;
        c_4[1u] = _e135.y;
        c_4[2u] = _e135.z;
    }
    let _e142 = (*slot);
    if (lightmap_slot == (_e142 + 1i)) {
        let _e145 = c_4;
        param_44 = _e145.xyz;
        let _e147 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_44));
        c_4[0u] = _e147.x;
        c_4[1u] = _e147.y;
        c_4[2u] = _e147.z;
    }
    let _e154 = c_4;
    return _e154;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_45: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_46: u32;
    var param_47: vec2<f32>;
    var param_48: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_49: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;
    var param_53: f32;
    var fogAmount: f32;
    var phi_889_: bool;
    var phi_963_: bool;

    let _e117 = frag_color0In_1;
    param_45 = _e117.xyz;
    let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_45));
    let _e121 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e119.x, _e119.y, _e119.z, _e121);
    param_46 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_47 = _e126;
    param_48 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_46), (&param_47), (&param_48));
    sampledColor0_ = _e127;
    let _e128 = sampledColor0_;
    let _e129 = frag_color0_;
    color0_ = (_e128 * _e129);
    let _e131 = color0_;
    base = _e131;
    let _e132 = color0_;
    base = _e132;
    let _e133 = base;
    param_49 = _e133.xyz;
    let _e135 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_49));
    base[0u] = _e135.x;
    base[1u] = _e135.y;
    base[2u] = _e135.z;
    phi_889_ = override_type_3_1;
    if override_type_3_1 {
        let _e143 = unnamed.worldLightParams;
        phi_889_ = any((_e143.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e148 = phi_889_;
    if _e148 {
        let _e151 = unnamed.worldLightParams[1u];
        wetness = clamp(_e151, 0f, 1f);
        let _e155 = unnamed.worldLightParams[2u];
        frost = clamp(_e155, 0f, 1f);
        let _e157 = base;
        luminance = dot(_e157.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e160 = wetness;
        let _e162 = base;
        let _e164 = (_e162.xyz * mix(1f, 0.82f, _e160));
        base[0u] = _e164.x;
        base[1u] = _e164.y;
        base[2u] = _e164.z;
        let _e171 = base;
        let _e173 = luminance;
        let _e175 = luminance;
        let _e177 = luminance;
        let _e179 = frost;
        let _e182 = mix(_e171.xyz, vec3<f32>((_e173 * 0.88f), (_e175 * 0.94f), _e177), vec3((_e179 * 0.55f)));
        base[0u] = _e182.x;
        base[1u] = _e182.y;
        base[2u] = _e182.z;
    }
    let _e191 = unnamed.materialFactors[0u];
    if (_e191 >= 0f) {
        let _e194 = unnamed.materialBaseColor;
        let _e195 = base;
        base = (_e195 * _e194);
    }
    let _e200 = unnamed.packed_indices[2i][3u];
    let _e202 = ((_e200 != 0u) && override_type_3_2);
    phi_963_ = _e202;
    if _e202 {
        let _e203 = textureDimensions(gtaoMap, 0i);
        phi_963_ = (vec2<i32>(_e203).x > 8i);
    }
    let _e208 = phi_963_;
    if _e208 {
        let _e209 = sampledColor0_;
        tint_1 = _e209.xyz;
        let _e211 = sampledColor0_;
        baked_1 = _e211.xyz;
        let _e213 = gl_FragCoord_1;
        let _e216 = textureLoad(gtaoMap, vec2<i32>(_e213.xy), 0i);
        let _e217 = tint_1;
        param_50 = _e217;
        let _e218 = baked_1;
        param_51 = _e218;
        param_52 = _e216.xy;
        let _e221 = gl_FragCoord_1[3u];
        param_53 = _e221;
        let _e222 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_50), (&param_51), (&param_52), (&param_53));
        let _e223 = base;
        let _e225 = (_e223.xyz * _e222);
        base[0u] = _e225.x;
        base[1u] = _e225.y;
        base[2u] = _e225.z;
    }
    let _e232 = color0_;
    let _e235 = unnamed.emissionRadiance;
    let _e238 = base;
    let _e240 = (_e238.xyz + (_e232.xyz * _e235.xyz));
    base[0u] = _e240.x;
    base[1u] = _e240.y;
    base[2u] = _e240.z;
    let _e247 = wired_advanced_fog_enabled_u0028_();
    if _e247 {
        let _e248 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e248;
        let _e249 = base;
        let _e252 = unnamed.advancedFogColorDensity;
        let _e254 = fogAmount;
        let _e256 = mix(_e249.xyz, _e252.xyz, vec3(_e254));
        base[0u] = _e256.x;
        base[1u] = _e256.y;
        base[2u] = _e256.z;
    }
    if override_type_3_3 {
        let _e264 = base[3u];
        if (_e264 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e266 = base;
            let _e268 = base;
            if (dot(_e266.xyz, _e268.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e272 = base;
    out_color = _e272;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e9 = out_color;
    return _e9;
}
