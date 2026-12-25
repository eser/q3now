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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
override override_type_6_5: bool = (lightmap_slot != 0i);
override override_type_6_6: bool = (lightmap_slot == 1i);
override override_type_6_7: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_8: bool = (discard_mode == 1i);
override override_type_6_9: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e116 = (*sceneColor)[0u];
    let _e118 = (*sceneColor)[1u];
    let _e120 = (*sceneColor)[2u];
    let _e125 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e116, max(_e118, _e120)), 0f, 1f), 0f, 0f, clamp(_e125, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e116 + 0.5f));
    let _e121 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e123 = fogType;
    let _e126 = fogType;
    return (((_e121 > 0.5f) && (_e123 >= 1i)) && (_e126 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e116 = wired_advanced_fog_enabled_u0028_();
    if !(_e116) {
        return 0f;
    }
    let _e119 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e119, 0.000001f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e124 + 0.5f));
    let _e127 = fogType_1;
    if (_e127 == 1i) {
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e131 <= 0f) {
            return 0f;
        }
        let _e133 = viewDepth;
        let _e136 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e133 / _e136), 0f, 1f);
    }
    let _e141 = unnamed.advancedFogColorDensity[3u];
    let _e143 = viewDepth;
    opticalDepth = (max(_e141, 0f) * _e143);
    let _e145 = fogType_1;
    if (_e145 == 2i) {
        let _e147 = opticalDepth;
        return clamp((1f - exp(-(_e147))), 0f, 1f);
    }
    let _e152 = opticalDepth;
    let _e153 = opticalDepth;
    return clamp((1f - exp(-((_e152 * _e153)))), 0f, 1f);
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

    let _e126 = (*hist)[1u];
    let _e127 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e126 * _e127) - 1f))));
    let _e134 = (*hist)[0u];
    raw = clamp(_e134, 0f, 1f);
    let _e136 = raw;
    let _e137 = raw;
    let _e141 = confidence;
    v = mix(1f, (_e136 * (0.35f + (0.65f * _e137))), _e141);
    let _e143 = (*tint);
    c = clamp(_e143, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e145 = c;
    let _e148 = v;
    let _e150 = c;
    let _e154 = v;
    let _e156 = c;
    let _e160 = v;
    bounce = (((((((((_e145 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e148) - (_e150 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e154) + (_e156 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e160);
    let _e162 = (*baked);
    light = dot(_e162, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e164 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e164)));
    let _e168 = weight;
    let _e170 = v;
    let _e172 = v;
    gain = (1f - (((0.72f * _e168) * _e170) * (1f - _e172)));
    let _e176 = gain;
    let _e177 = bounce;
    let _e178 = v;
    let _e181 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e177, vec3(_e178), vec3<f32>(1f, 1f, 1f)), vec3(_e181)) * _e176);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e116 = (*shell);
    filtered = (1f + ((_e116 - 1f) * 0.35f));
    let _e120 = (*opaque);
    let _e121 = filtered;
    let _e123 = (*opaque);
    let _e124 = filtered;
    return select(_e124, _e123, (_e120 < _e121));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_379_: bool;

    let _e119 = (*receiver);
    let _e120 = (*bias);
    z = (_e119 - _e120);
    let _e122 = (*modelDepth);
    let _e123 = z;
    let _e124 = (_e122 >= _e123);
    phi_379_ = _e124;
    if !(_e124) {
        let _e126 = (*worldDepth);
        let _e127 = (*modelDepth);
        let _e129 = (*worldDepth);
        let _e130 = z;
        phi_379_ = ((_e126 > _e127) && (_e129 < _e130));
    }
    let _e134 = phi_379_;
    if _e134 {
        return 1f;
    }
    let _e135 = (*receiver);
    let _e136 = (*modelDepth);
    gap = ((_e135 - _e136) * 8192f);
    let _e139 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e139)));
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

    let _e149 = (*receiver_1);
    let _e150 = (*bias_1);
    z_1 = (_e149 - _e150);
    let _e152 = (*d00_);
    let _e153 = (*d10_);
    let _e155 = (*d01_);
    let _e156 = (*d11_);
    let _e159 = z_1;
    if (min(min(_e152, _e153), min(_e155, _e156)) >= _e159) {
        return 1f;
    }
    let _e161 = (*worldDepth_1);
    param = _e161;
    let _e162 = (*d00_);
    param_1 = _e162;
    let _e163 = (*receiver_1);
    param_2 = _e163;
    let _e164 = (*bias_1);
    param_3 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e165;
    let _e166 = (*worldDepth_1);
    param_4 = _e166;
    let _e167 = (*d10_);
    param_5 = _e167;
    let _e168 = (*receiver_1);
    param_6 = _e168;
    let _e169 = (*bias_1);
    param_7 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e170;
    let _e171 = (*worldDepth_1);
    param_8 = _e171;
    let _e172 = (*d01_);
    param_9 = _e172;
    let _e173 = (*receiver_1);
    param_10 = _e173;
    let _e174 = (*bias_1);
    param_11 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e175;
    let _e176 = (*worldDepth_1);
    param_12 = _e176;
    let _e177 = (*d11_);
    param_13 = _e177;
    let _e178 = (*receiver_1);
    param_14 = _e178;
    let _e179 = (*bias_1);
    param_15 = _e179;
    let _e180 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e180;
    let _e181 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e181);
    let _e183 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e183);
    let _e185 = a;
    let _e186 = b;
    let _e187 = a;
    let _e189 = (*x);
    row0_ = (_e185 + ((_e186 - _e187) * _e189));
    let _e192 = c_1;
    let _e193 = d;
    let _e194 = c_1;
    let _e196 = (*x);
    row1_ = (_e192 + ((_e193 - _e194) * _e196));
    let _e199 = row0_;
    let _e200 = row1_;
    let _e201 = row0_;
    let _e203 = (*y);
    mean = (_e199 + ((_e200 - _e201) * _e203));
    let _e206 = a;
    let _e207 = a;
    let _e209 = b;
    let _e210 = b;
    let _e212 = a;
    let _e213 = a;
    let _e216 = (*x);
    sq0_ = ((_e206 * _e207) + (((_e209 * _e210) - (_e212 * _e213)) * _e216));
    let _e219 = c_1;
    let _e220 = c_1;
    let _e222 = d;
    let _e223 = d;
    let _e225 = c_1;
    let _e226 = c_1;
    let _e229 = (*x);
    sq1_ = ((_e219 * _e220) + (((_e222 * _e223) - (_e225 * _e226)) * _e229));
    let _e232 = sq0_;
    let _e233 = sq1_;
    let _e234 = sq0_;
    let _e236 = (*y);
    let _e239 = mean;
    let _e240 = mean;
    variance = ((_e232 + ((_e233 - _e234) * _e236)) - (_e239 * _e240));
    let _e243 = mean;
    let _e244 = variance;
    return (_e243 - (1.75f * _e244));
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

    let _e127 = (*q);
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(1i, 0i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*q);
    let _e143 = (_e142 + vec3<i32>(0i, 1i, 0i));
    let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
    let _e150 = (*q);
    let _e151 = (_e150 + vec3<i32>(1i, 1i, 0i));
    let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
    let _e158 = (*world);
    param_16 = _e158;
    param_17 = _e133.x;
    param_18 = _e141.x;
    param_19 = _e149.x;
    param_20 = _e157.x;
    let _e164 = (*f)[0u];
    param_21 = _e164;
    let _e166 = (*f)[1u];
    param_22 = _e166;
    let _e167 = (*z_2);
    param_23 = _e167;
    let _e168 = (*bias_2);
    param_24 = _e168;
    let _e169 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e169;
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
    var phi_631_: bool;
    var phi_638_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e138 = c_2;
        if (_e138 < 3i) {
            let _e140 = c_2;
            let _e143 = unnamed.cascadeMVP[_e140];
            let _e144 = (*worldPos);
            p = (_e143 * vec4<f32>(_e144.x, _e144.y, _e144.z, 1f)).xyz;
            let _e152 = p[0u];
            let _e155 = p[1u];
            let _e158 = (max(abs(_e152), abs(_e155)) >= 0.99f);
            phi_631_ = _e158;
            if !(_e158) {
                let _e161 = p[2u];
                phi_631_ = (_e161 <= 0f);
            }
            let _e164 = phi_631_;
            phi_638_ = _e164;
            if !(_e164) {
                let _e167 = p[2u];
                phi_638_ = (_e167 >= 1f);
            }
            let _e170 = phi_638_;
            if _e170 {
                continue;
            }
            let _e171 = c_2;
            (*outCascade) = _e171;
            let _e172 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e172).y;
            let _e175 = p;
            let _e179 = edge;
            texel = ((_e175.xy + vec2(1f)) * (0.5f * f32(_e179)));
            let _e183 = texel;
            let _e184 = vec2<i32>(_e183);
            let _e185 = c_2;
            let _e188 = vec3<i32>(_e184.x, _e184.y, _e185);
            let _e194 = textureLoad(shadowMap, vec2<i32>(_e188.x, _e188.y), i32(_e188.z), 0i);
            world_1 = _e194.x;
            let _e196 = texel;
            let _e199 = vec2<i32>((_e196 - vec2(0.5f)));
            let _e200 = c_2;
            let _e204 = edge;
            q_1 = (vec3<i32>(_e199.x, _e199.y, _e200) + vec3<i32>(_e204, 0i, 0i));
            let _e207 = texel;
            f_1 = fract((_e207 - vec2(0.5f)));
            let _e211 = c_2;
            let _e212 = c_2;
            bias_3 = ((1.5f + (f32((_e211 * _e212)) * 2f)) / 8192f);
            let _e218 = q_1;
            param_25 = _e218;
            let _e219 = f_1;
            param_26 = _e219;
            let _e220 = world_1;
            param_27 = _e220;
            let _e222 = p[2u];
            param_28 = _e222;
            let _e223 = bias_3;
            param_29 = _e223;
            let _e224 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e224;
            let _e227 = unnamed.cascadeSplits[3u];
            if (_e227 <= 0f) {
                let _e229 = opaque_1;
                return _e229;
            }
            let _e230 = q_1;
            let _e231 = edge;
            param_30 = (_e230 + vec3<i32>(_e231, 0i, 0i));
            let _e234 = f_1;
            param_31 = _e234;
            let _e235 = world_1;
            param_32 = _e235;
            let _e237 = p[2u];
            param_33 = _e237;
            let _e238 = bias_3;
            param_34 = _e238;
            let _e239 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e239;
            let _e240 = opaque_1;
            param_35 = _e240;
            let _e241 = shell_1;
            param_36 = _e241;
            let _e242 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e242;
        } else {
            break;
        }
        continuing {
            let _e243 = c_2;
            c_2 = (_e243 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e119 = (*rgb);
    let _e120 = shadowData_1;
    param_37 = _e120.xyz;
    let _e123 = shadowData_1[3u];
    param_38 = _e123;
    let _e124 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e125 = param_39;
    ignoredCascade = _e125;
    return (_e119 * _e124);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e114 = (*staticLighting);
    return (_e114 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e119 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e119) {
        let _e121 = (*rgb_1);
        return _e121;
    }
    if override_type_6_ {
        let _e122 = (*rgb_1);
        param_41 = _e122;
        let _e123 = frag_tex_coord0_1;
        param_42 = _e123;
        let _e124 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e124;
    }
    if override_type_6_1 {
        let _e125 = (*rgb_1);
        param_43 = _e125;
        let _e126 = frag_tex_coord1_1;
        param_44 = _e126;
        let _e127 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e127;
    }
    let _e128 = (*rgb_1);
    return _e128;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e116 = (*rgb_2);
    let _e119 = unnamed.worldLightParams[0u];
    boosted = (_e116 * _e119);
    let _e122 = boosted[0u];
    let _e124 = boosted[1u];
    let _e126 = boosted[2u];
    peak = max(_e122, max(_e124, _e126));
    let _e129 = peak;
    if (_e129 > 1f) {
        let _e131 = peak;
        let _e132 = boosted;
        boosted = (_e132 / vec3(_e131));
    }
    let _e135 = boosted;
    return _e135;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e117 = (*c_3);
    (*c_3) = max(_e117, vec3<f32>(0f, 0f, 0f));
    let _e119 = (*c_3);
    cutoff = (_e119 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e121 = (*c_3);
    lo = (_e121 / vec3(12.92f));
    let _e124 = (*c_3);
    hi = pow(((_e124 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e129 = hi;
    let _e130 = lo;
    let _e131 = cutoff;
    return mix(_e129, _e130, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e131));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e119 = (*role);
    let _e121 = (*role);
    let _e126 = unnamed.packed_indices[(_e119 / 4u)][(_e121 % 4u)];
    let _e129 = (*role);
    let _e131 = (*role);
    let _e136 = unnamed.packed_indices[(_e129 / 4u)][(_e131 % 4u)];
    let _e141 = (*uv);
    let _e142 = textureSample(wired_bindless_images[(_e126 & 4095u)], wired_bindless_samplers[((_e136 >> bitcast<u32>(12i)) & 255u)], _e141);
    c_4 = _e142;
    let _e143 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e143))) == 0i) {
        let _e148 = c_4;
        param_45 = _e148.xyz;
        let _e150 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e150.x;
        c_4[1u] = _e150.y;
        c_4[2u] = _e150.z;
    }
    let _e157 = (*slot);
    if (lightmap_slot == (_e157 + 1i)) {
        let _e160 = c_4;
        param_46 = _e160.xyz;
        let _e162 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e162.x;
        c_4[1u] = _e162.y;
        c_4[2u] = _e162.z;
    }
    let _e169 = c_4;
    return _e169;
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
    var param_58: f32;
    var param_59: vec4<f32>;
    var phi_986_: bool;
    var phi_1060_: bool;

    param_47 = 0u;
    let _e140 = frag_tex_coord0_1;
    param_48 = _e140;
    param_49 = 0i;
    let _e141 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e141;
    param_50 = 1u;
    let _e142 = frag_tex_coord1_1;
    param_51 = _e142;
    param_52 = 1i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor1_ = _e143;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e148 = sampledColor0_;
    let _e149 = frag_color;
    color0_ = (_e148 * _e149);
    if override_type_6_2 {
        let _e151 = sampledColor1_;
        color1_ = _e151;
        let _e152 = color0_;
        let _e154 = color1_;
        let _e156 = (_e152.xyz + _e154.xyz);
        let _e158 = color0_[3u];
        let _e160 = color1_[3u];
        base = vec4<f32>(_e156.x, _e156.y, _e156.z, (_e158 * _e160));
    } else {
        if override_type_6_3 {
            let _e166 = sampledColor1_;
            let _e167 = frag_color;
            color1_1 = (_e166 * _e167);
            let _e169 = color0_;
            let _e171 = color1_1;
            let _e173 = (_e169.xyz + _e171.xyz);
            let _e175 = color0_[3u];
            let _e177 = color1_1[3u];
            base = vec4<f32>(_e173.x, _e173.y, _e173.z, (_e175 * _e177));
        } else {
            let _e183 = sampledColor1_;
            let _e184 = frag_color;
            color1_2 = (_e183 * _e184);
            let _e186 = color0_;
            let _e188 = color1_2;
            let _e190 = (_e186.xyz * _e188.xyz);
            base[0u] = _e190.x;
            base[1u] = _e190.y;
            base[2u] = _e190.z;
            let _e198 = color0_[3u];
            let _e200 = color1_2[3u];
            base[3u] = (_e198 * _e200);
        }
    }
    let _e203 = base;
    param_53 = _e203.xyz;
    let _e205 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_53));
    base[0u] = _e205.x;
    base[1u] = _e205.y;
    base[2u] = _e205.z;
    phi_986_ = override_type_6_4;
    if override_type_6_4 {
        let _e213 = unnamed.worldLightParams;
        phi_986_ = any((_e213.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e218 = phi_986_;
    if _e218 {
        let _e221 = unnamed.worldLightParams[1u];
        wetness = clamp(_e221, 0f, 1f);
        let _e225 = unnamed.worldLightParams[2u];
        frost = clamp(_e225, 0f, 1f);
        let _e227 = base;
        luminance = dot(_e227.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e230 = wetness;
        let _e232 = base;
        let _e234 = (_e232.xyz * mix(1f, 0.82f, _e230));
        base[0u] = _e234.x;
        base[1u] = _e234.y;
        base[2u] = _e234.z;
        let _e241 = base;
        let _e243 = luminance;
        let _e245 = luminance;
        let _e247 = luminance;
        let _e249 = frost;
        let _e252 = mix(_e241.xyz, vec3<f32>((_e243 * 0.88f), (_e245 * 0.94f), _e247), vec3((_e249 * 0.55f)));
        base[0u] = _e252.x;
        base[1u] = _e252.y;
        base[2u] = _e252.z;
    }
    let _e261 = unnamed.materialFactors[0u];
    if (_e261 >= 0f) {
        let _e264 = unnamed.materialBaseColor;
        let _e265 = base;
        base = (_e265 * _e264);
    }
    let _e270 = unnamed.packed_indices[2i][3u];
    let _e272 = ((_e270 != 0u) && override_type_6_5);
    phi_1060_ = _e272;
    if _e272 {
        let _e273 = textureDimensions(gtaoMap, 0i);
        phi_1060_ = (vec2<i32>(_e273).x > 8i);
    }
    let _e278 = phi_1060_;
    if _e278 {
        let _e279 = sampledColor0_;
        tint_1 = _e279.xyz;
        if override_type_6_6 {
            let _e281 = sampledColor1_;
            tint_1 = _e281.xyz;
        }
        let _e283 = sampledColor0_;
        baked_1 = _e283.xyz;
        if override_type_6_7 {
            let _e285 = sampledColor1_;
            baked_1 = _e285.xyz;
        }
        let _e287 = gl_FragCoord_1;
        let _e290 = textureLoad(gtaoMap, vec2<i32>(_e287.xy), 0i);
        let _e291 = tint_1;
        param_54 = _e291;
        let _e292 = baked_1;
        param_55 = _e292;
        param_56 = _e290.xy;
        let _e295 = gl_FragCoord_1[3u];
        param_57 = _e295;
        let _e296 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_54), (&param_55), (&param_56), (&param_57));
        let _e297 = base;
        let _e299 = (_e297.xyz * _e296);
        base[0u] = _e299.x;
        base[1u] = _e299.y;
        base[2u] = _e299.z;
    }
    let _e306 = color0_;
    let _e309 = unnamed.emissionRadiance;
    let _e312 = base;
    let _e314 = (_e312.xyz + (_e306.xyz * _e309.xyz));
    base[0u] = _e314.x;
    base[1u] = _e314.y;
    base[2u] = _e314.z;
    let _e321 = wired_advanced_fog_enabled_u0028_();
    if _e321 {
        let _e322 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e322;
        let _e323 = base;
        let _e326 = unnamed.advancedFogColorDensity;
        let _e328 = fogAmount;
        let _e330 = mix(_e323.xyz, _e326.xyz, vec3(_e328));
        base[0u] = _e330.x;
        base[1u] = _e330.y;
        base[2u] = _e330.z;
    }
    if override_type_6_8 {
        let _e338 = base[3u];
        if (_e338 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e340 = base;
            let _e342 = base;
            if (dot(_e340.xyz, _e342.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e346 = base;
    out_color = _e346;
    param_58 = 1f;
    let _e347 = base;
    param_59 = _e347;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_58), (&param_59));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
