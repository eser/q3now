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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
override override_type_3_12: bool = (lightmap_slot != 0i);
override override_type_3_13: bool = (lightmap_slot == 1i);
override override_type_3_14: bool = (lightmap_slot == 2i);
override override_type_3_15: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_16: bool = (discard_mode == 1i);
override override_type_3_17: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e123 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e123 + 0.5f));
    let _e128 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e130 = fogType;
    let _e133 = fogType;
    return (((_e128 > 0.5f) && (_e130 >= 1i)) && (_e133 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e123 = wired_advanced_fog_enabled_u0028_();
    if !(_e123) {
        return 0f;
    }
    let _e126 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e126, 0.000001f));
    let _e131 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e131 + 0.5f));
    let _e134 = fogType_1;
    if (_e134 == 1i) {
        let _e138 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e138 <= 0f) {
            return 0f;
        }
        let _e140 = viewDepth;
        let _e143 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e140 / _e143), 0f, 1f);
    }
    let _e148 = unnamed.advancedFogColorDensity[3u];
    let _e150 = viewDepth;
    opticalDepth = (max(_e148, 0f) * _e150);
    let _e152 = fogType_1;
    if (_e152 == 2i) {
        let _e154 = opticalDepth;
        return clamp((1f - exp(-(_e154))), 0f, 1f);
    }
    let _e159 = opticalDepth;
    let _e160 = opticalDepth;
    return clamp((1f - exp(-((_e159 * _e160)))), 0f, 1f);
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

    let _e133 = (*hist)[1u];
    let _e134 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e133 * _e134) - 1f))));
    let _e141 = (*hist)[0u];
    raw = clamp(_e141, 0f, 1f);
    let _e143 = raw;
    let _e144 = raw;
    let _e148 = confidence;
    v = mix(1f, (_e143 * (0.35f + (0.65f * _e144))), _e148);
    let _e150 = (*tint);
    c = clamp(_e150, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e152 = c;
    let _e155 = v;
    let _e157 = c;
    let _e161 = v;
    let _e163 = c;
    let _e167 = v;
    bounce = (((((((((_e152 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e155) - (_e157 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e161) + (_e163 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e167);
    let _e169 = (*baked);
    light = dot(_e169, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e171 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e171)));
    let _e175 = weight;
    let _e177 = v;
    let _e179 = v;
    gain = (1f - (((0.72f * _e175) * _e177) * (1f - _e179)));
    let _e183 = gain;
    let _e184 = bounce;
    let _e185 = v;
    let _e188 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e184, vec3(_e185), vec3<f32>(1f, 1f, 1f)), vec3(_e188)) * _e183);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e123 = (*shell);
    filtered = (1f + ((_e123 - 1f) * 0.35f));
    let _e127 = (*opaque);
    let _e128 = filtered;
    let _e130 = (*opaque);
    let _e131 = filtered;
    return select(_e131, _e130, (_e127 < _e128));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e126 = (*receiver);
    let _e127 = (*bias);
    z = (_e126 - _e127);
    let _e129 = (*modelDepth);
    let _e130 = z;
    let _e131 = (_e129 >= _e130);
    phi_355_ = _e131;
    if !(_e131) {
        let _e133 = (*worldDepth);
        let _e134 = (*modelDepth);
        let _e136 = (*worldDepth);
        let _e137 = z;
        phi_355_ = ((_e133 > _e134) && (_e136 < _e137));
    }
    let _e141 = phi_355_;
    if _e141 {
        return 1f;
    }
    let _e142 = (*receiver);
    let _e143 = (*modelDepth);
    gap = ((_e142 - _e143) * 8192f);
    let _e146 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e146)));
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

    let _e156 = (*receiver_1);
    let _e157 = (*bias_1);
    z_1 = (_e156 - _e157);
    let _e159 = (*d00_);
    let _e160 = (*d10_);
    let _e162 = (*d01_);
    let _e163 = (*d11_);
    let _e166 = z_1;
    if (min(min(_e159, _e160), min(_e162, _e163)) >= _e166) {
        return 1f;
    }
    let _e168 = (*worldDepth_1);
    param = _e168;
    let _e169 = (*d00_);
    param_1 = _e169;
    let _e170 = (*receiver_1);
    param_2 = _e170;
    let _e171 = (*bias_1);
    param_3 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e172;
    let _e173 = (*worldDepth_1);
    param_4 = _e173;
    let _e174 = (*d10_);
    param_5 = _e174;
    let _e175 = (*receiver_1);
    param_6 = _e175;
    let _e176 = (*bias_1);
    param_7 = _e176;
    let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e177;
    let _e178 = (*worldDepth_1);
    param_8 = _e178;
    let _e179 = (*d01_);
    param_9 = _e179;
    let _e180 = (*receiver_1);
    param_10 = _e180;
    let _e181 = (*bias_1);
    param_11 = _e181;
    let _e182 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e182;
    let _e183 = (*worldDepth_1);
    param_12 = _e183;
    let _e184 = (*d11_);
    param_13 = _e184;
    let _e185 = (*receiver_1);
    param_14 = _e185;
    let _e186 = (*bias_1);
    param_15 = _e186;
    let _e187 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e187;
    let _e188 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e188);
    let _e190 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e190);
    let _e192 = a;
    let _e193 = b;
    let _e194 = a;
    let _e196 = (*x);
    row0_ = (_e192 + ((_e193 - _e194) * _e196));
    let _e199 = c_1;
    let _e200 = d;
    let _e201 = c_1;
    let _e203 = (*x);
    row1_ = (_e199 + ((_e200 - _e201) * _e203));
    let _e206 = row0_;
    let _e207 = row1_;
    let _e208 = row0_;
    let _e210 = (*y);
    mean = (_e206 + ((_e207 - _e208) * _e210));
    let _e213 = a;
    let _e214 = a;
    let _e216 = b;
    let _e217 = b;
    let _e219 = a;
    let _e220 = a;
    let _e223 = (*x);
    sq0_ = ((_e213 * _e214) + (((_e216 * _e217) - (_e219 * _e220)) * _e223));
    let _e226 = c_1;
    let _e227 = c_1;
    let _e229 = d;
    let _e230 = d;
    let _e232 = c_1;
    let _e233 = c_1;
    let _e236 = (*x);
    sq1_ = ((_e226 * _e227) + (((_e229 * _e230) - (_e232 * _e233)) * _e236));
    let _e239 = sq0_;
    let _e240 = sq1_;
    let _e241 = sq0_;
    let _e243 = (*y);
    let _e246 = mean;
    let _e247 = mean;
    variance = ((_e239 + ((_e240 - _e241) * _e243)) - (_e246 * _e247));
    let _e250 = mean;
    let _e251 = variance;
    return (_e250 - (1.75f * _e251));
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

    let _e134 = (*q);
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*q);
    let _e142 = (_e141 + vec3<i32>(1i, 0i, 0i));
    let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
    let _e149 = (*q);
    let _e150 = (_e149 + vec3<i32>(0i, 1i, 0i));
    let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
    let _e157 = (*q);
    let _e158 = (_e157 + vec3<i32>(1i, 1i, 0i));
    let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
    let _e165 = (*world);
    param_16 = _e165;
    param_17 = _e140.x;
    param_18 = _e148.x;
    param_19 = _e156.x;
    param_20 = _e164.x;
    let _e171 = (*f)[0u];
    param_21 = _e171;
    let _e173 = (*f)[1u];
    param_22 = _e173;
    let _e174 = (*z_2);
    param_23 = _e174;
    let _e175 = (*bias_2);
    param_24 = _e175;
    let _e176 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e176;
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
        let _e145 = c_2;
        if (_e145 < 3i) {
            let _e147 = c_2;
            let _e150 = unnamed.cascadeMVP[_e147];
            let _e151 = (*worldPos);
            p = (_e150 * vec4<f32>(_e151.x, _e151.y, _e151.z, 1f)).xyz;
            let _e159 = p[0u];
            let _e162 = p[1u];
            let _e165 = (max(abs(_e159), abs(_e162)) >= 0.99f);
            phi_607_ = _e165;
            if !(_e165) {
                let _e168 = p[2u];
                phi_607_ = (_e168 <= 0f);
            }
            let _e171 = phi_607_;
            phi_614_ = _e171;
            if !(_e171) {
                let _e174 = p[2u];
                phi_614_ = (_e174 >= 1f);
            }
            let _e177 = phi_614_;
            if _e177 {
                continue;
            }
            let _e178 = c_2;
            (*outCascade) = _e178;
            let _e179 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e179).y;
            let _e182 = p;
            let _e186 = edge;
            texel = ((_e182.xy + vec2(1f)) * (0.5f * f32(_e186)));
            let _e190 = texel;
            let _e191 = vec2<i32>(_e190);
            let _e192 = c_2;
            let _e195 = vec3<i32>(_e191.x, _e191.y, _e192);
            let _e201 = textureLoad(shadowMap, vec2<i32>(_e195.x, _e195.y), i32(_e195.z), 0i);
            world_1 = _e201.x;
            let _e203 = texel;
            let _e206 = vec2<i32>((_e203 - vec2(0.5f)));
            let _e207 = c_2;
            let _e211 = edge;
            q_1 = (vec3<i32>(_e206.x, _e206.y, _e207) + vec3<i32>(_e211, 0i, 0i));
            let _e214 = texel;
            f_1 = fract((_e214 - vec2(0.5f)));
            let _e218 = c_2;
            let _e219 = c_2;
            bias_3 = ((1.5f + (f32((_e218 * _e219)) * 2f)) / 8192f);
            let _e225 = q_1;
            param_25 = _e225;
            let _e226 = f_1;
            param_26 = _e226;
            let _e227 = world_1;
            param_27 = _e227;
            let _e229 = p[2u];
            param_28 = _e229;
            let _e230 = bias_3;
            param_29 = _e230;
            let _e231 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e231;
            let _e234 = unnamed.cascadeSplits[3u];
            if (_e234 <= 0f) {
                let _e236 = opaque_1;
                return _e236;
            }
            let _e237 = q_1;
            let _e238 = edge;
            param_30 = (_e237 + vec3<i32>(_e238, 0i, 0i));
            let _e241 = f_1;
            param_31 = _e241;
            let _e242 = world_1;
            param_32 = _e242;
            let _e244 = p[2u];
            param_33 = _e244;
            let _e245 = bias_3;
            param_34 = _e245;
            let _e246 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e246;
            let _e247 = opaque_1;
            param_35 = _e247;
            let _e248 = shell_1;
            param_36 = _e248;
            let _e249 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e249;
        } else {
            break;
        }
        continuing {
            let _e250 = c_2;
            c_2 = (_e250 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e126 = (*rgb);
    let _e127 = shadowData_1;
    param_37 = _e127.xyz;
    let _e130 = shadowData_1[3u];
    param_38 = _e130;
    let _e131 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e132 = param_39;
    ignoredCascade = _e132;
    return (_e126 * _e131);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e121 = (*staticLighting);
    return (_e121 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;

    param_40 = lightmap_slot;
    let _e128 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e128) {
        let _e130 = (*rgb_1);
        return _e130;
    }
    if override_type_3_ {
        let _e131 = (*rgb_1);
        param_41 = _e131;
        let _e132 = frag_tex_coord0_1;
        param_42 = _e132;
        let _e133 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e133;
    }
    if override_type_3_1 {
        let _e134 = (*rgb_1);
        param_43 = _e134;
        let _e135 = frag_tex_coord1_1;
        param_44 = _e135;
        let _e136 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e136;
    }
    if override_type_3_2 {
        let _e137 = (*rgb_1);
        param_45 = _e137;
        let _e138 = frag_tex_coord2_1;
        param_46 = _e138;
        let _e139 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e139;
    }
    let _e140 = (*rgb_1);
    return _e140;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e123 = (*rgb_2);
    let _e126 = unnamed.worldLightParams[0u];
    boosted = (_e123 * _e126);
    let _e129 = boosted[0u];
    let _e131 = boosted[1u];
    let _e133 = boosted[2u];
    peak = max(_e129, max(_e131, _e133));
    let _e136 = peak;
    if (_e136 > 1f) {
        let _e138 = peak;
        let _e139 = boosted;
        boosted = (_e139 / vec3(_e138));
    }
    let _e142 = boosted;
    return _e142;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e124 = (*c_3);
    (*c_3) = max(_e124, vec3<f32>(0f, 0f, 0f));
    let _e126 = (*c_3);
    cutoff = (_e126 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e128 = (*c_3);
    lo = (_e128 / vec3(12.92f));
    let _e131 = (*c_3);
    hi = pow(((_e131 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e136 = hi;
    let _e137 = lo;
    let _e138 = cutoff;
    return mix(_e136, _e137, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e138));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e126 = (*role);
    let _e128 = (*role);
    let _e133 = unnamed.packed_indices[(_e126 / 4u)][(_e128 % 4u)];
    let _e136 = (*role);
    let _e138 = (*role);
    let _e143 = unnamed.packed_indices[(_e136 / 4u)][(_e138 % 4u)];
    let _e148 = (*uv);
    let _e149 = textureSample(wired_bindless_images[(_e133 & 4095u)], wired_bindless_samplers[((_e143 >> bitcast<u32>(12i)) & 255u)], _e148);
    c_4 = _e149;
    let _e150 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e150))) == 0i) {
        let _e155 = c_4;
        param_47 = _e155.xyz;
        let _e157 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e157.x;
        c_4[1u] = _e157.y;
        c_4[2u] = _e157.z;
    }
    let _e164 = (*slot);
    if (lightmap_slot == (_e164 + 1i)) {
        let _e167 = c_4;
        param_48 = _e167.xyz;
        let _e169 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e169.x;
        c_4[1u] = _e169.y;
        c_4[2u] = _e169.z;
    }
    let _e176 = c_4;
    return _e176;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_49: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_50: vec3<f32>;
    var frag_color2_: vec4<f32>;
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
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_61: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_62: vec3<f32>;
    var param_63: vec3<f32>;
    var param_64: vec2<f32>;
    var param_65: f32;
    var fogAmount: f32;
    var phi_1175_: bool;
    var phi_1249_: bool;

    let _e165 = frag_color0In_1;
    param_49 = _e165.xyz;
    let _e167 = sRGBToLinear_u0028_vf3_u003b((&param_49));
    let _e169 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e167.x, _e167.y, _e167.z, _e169);
    let _e174 = frag_color1In_1;
    param_50 = _e174.xyz;
    let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e178 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e176.x, _e176.y, _e176.z, _e178);
    let _e183 = frag_color2In_1;
    param_51 = _e183.xyz;
    let _e185 = sRGBToLinear_u0028_vf3_u003b((&param_51));
    let _e187 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e185.x, _e185.y, _e185.z, _e187);
    param_52 = 0u;
    let _e192 = frag_tex_coord0_1;
    param_53 = _e192;
    param_54 = 0i;
    let _e193 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e193;
    param_55 = 1u;
    let _e194 = frag_tex_coord1_1;
    param_56 = _e194;
    param_57 = 1i;
    let _e195 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor1_ = _e195;
    param_58 = 2u;
    let _e196 = frag_tex_coord2_1;
    param_59 = _e196;
    param_60 = 2i;
    let _e197 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor2_ = _e197;
    let _e198 = sampledColor0_;
    let _e199 = frag_color0_;
    color0_ = (_e198 * _e199);
    if override_type_3_5 {
        let _e201 = sampledColor1_;
        let _e202 = frag_color1_;
        color1_ = (_e201 * _e202);
        let _e204 = sampledColor2_;
        let _e205 = frag_color2_;
        color2_ = (_e204 * _e205);
        let _e207 = color0_;
        let _e209 = color1_;
        let _e212 = color2_;
        let _e214 = ((_e207.xyz + _e209.xyz) + _e212.xyz);
        let _e216 = color0_[3u];
        let _e218 = color1_[3u];
        let _e221 = color2_[3u];
        base = vec4<f32>(_e214.x, _e214.y, _e214.z, ((_e216 * _e218) * _e221));
    } else {
        if override_type_3_6 {
            let _e227 = sampledColor1_;
            let _e228 = frag_color1_;
            color1_1 = (_e227 * _e228);
            let _e230 = sampledColor2_;
            let _e231 = frag_color2_;
            color2_1 = (_e230 * _e231);
            let _e234 = color0_[3u];
            let _e235 = color0_;
            color0_ = (_e235 * _e234);
            let _e238 = color1_1[3u];
            let _e239 = color1_1;
            color1_1 = (_e239 * _e238);
            let _e242 = color2_1[3u];
            let _e243 = color2_1;
            color2_1 = (_e243 * _e242);
            let _e245 = color0_;
            let _e247 = color1_1;
            let _e250 = color2_1;
            let _e252 = ((_e245.xyz + _e247.xyz) + _e250.xyz);
            let _e254 = color0_[3u];
            let _e256 = color1_1[3u];
            let _e259 = color2_1[3u];
            base = vec4<f32>(_e252.x, _e252.y, _e252.z, ((_e254 * _e256) * _e259));
        } else {
            if override_type_3_7 {
                let _e265 = sampledColor1_;
                let _e266 = frag_color1_;
                color1_2 = (_e265 * _e266);
                let _e268 = sampledColor2_;
                let _e269 = frag_color2_;
                color2_2 = (_e268 * _e269);
                let _e272 = color0_[3u];
                let _e274 = color0_;
                color0_ = (_e274 * (1f - _e272));
                let _e277 = color1_2[3u];
                let _e279 = color1_2;
                color1_2 = (_e279 * (1f - _e277));
                let _e282 = color2_2[3u];
                let _e284 = color2_2;
                color2_2 = (_e284 * (1f - _e282));
                let _e286 = color0_;
                let _e288 = color1_2;
                let _e291 = color2_2;
                let _e293 = ((_e286.xyz + _e288.xyz) + _e291.xyz);
                let _e295 = color0_[3u];
                let _e297 = color1_2[3u];
                let _e300 = color2_2[3u];
                base = vec4<f32>(_e293.x, _e293.y, _e293.z, ((_e295 * _e297) * _e300));
            } else {
                if override_type_3_8 {
                    let _e306 = sampledColor1_;
                    let _e307 = frag_color1_;
                    color1_3 = (_e306 * _e307);
                    let _e309 = sampledColor2_;
                    let _e310 = frag_color2_;
                    color2_3 = (_e309 * _e310);
                    let _e312 = color0_;
                    let _e313 = color1_3;
                    let _e315 = color1_3[3u];
                    let _e318 = color2_3;
                    let _e320 = color2_3[3u];
                    base = mix(mix(_e312, _e313, vec4(_e315)), _e318, vec4(_e320));
                } else {
                    if override_type_3_9 {
                        let _e323 = sampledColor1_;
                        let _e324 = frag_color1_;
                        color1_4 = (_e323 * _e324);
                        let _e326 = sampledColor2_;
                        let _e327 = frag_color2_;
                        color2_4 = (_e326 * _e327);
                        let _e329 = color2_4;
                        let _e330 = color1_4;
                        let _e331 = color0_;
                        let _e333 = color1_4[3u];
                        let _e337 = color2_4[3u];
                        base = mix(_e329, mix(_e330, _e331, vec4(_e333)), vec4(_e337));
                    } else {
                        if override_type_3_10 {
                            let _e340 = sampledColor1_;
                            let _e341 = frag_color1_;
                            color1_5 = (_e340 * _e341);
                            let _e343 = sampledColor2_;
                            let _e344 = frag_color2_;
                            color2_5 = (_e343 * _e344);
                            let _e346 = color2_5;
                            let _e348 = color2_5[3u];
                            let _e351 = color1_5;
                            let _e353 = color1_5[3u];
                            let _e357 = color0_;
                            base = (((_e346 + vec4(_e348)) * (_e351 + vec4(_e353))) * _e357);
                        } else {
                            let _e359 = sampledColor1_;
                            let _e360 = frag_color1_;
                            color1_6 = (_e359 * _e360);
                            let _e362 = sampledColor2_;
                            let _e363 = frag_color2_;
                            color2_6 = (_e362 * _e363);
                            let _e365 = color0_;
                            let _e367 = color1_6;
                            let _e370 = color2_6;
                            let _e372 = ((_e365.xyz * _e367.xyz) * _e370.xyz);
                            base[0u] = _e372.x;
                            base[1u] = _e372.y;
                            base[2u] = _e372.z;
                            let _e380 = color0_[3u];
                            let _e382 = color1_6[3u];
                            let _e385 = color2_6[3u];
                            base[3u] = ((_e380 * _e382) * _e385);
                        }
                    }
                }
            }
        }
    }
    let _e388 = base;
    param_61 = _e388.xyz;
    let _e390 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e390.x;
    base[1u] = _e390.y;
    base[2u] = _e390.z;
    phi_1175_ = override_type_3_11;
    if override_type_3_11 {
        let _e398 = unnamed.worldLightParams;
        phi_1175_ = any((_e398.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e403 = phi_1175_;
    if _e403 {
        let _e406 = unnamed.worldLightParams[1u];
        wetness = clamp(_e406, 0f, 1f);
        let _e410 = unnamed.worldLightParams[2u];
        frost = clamp(_e410, 0f, 1f);
        let _e412 = base;
        luminance = dot(_e412.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e415 = wetness;
        let _e417 = base;
        let _e419 = (_e417.xyz * mix(1f, 0.82f, _e415));
        base[0u] = _e419.x;
        base[1u] = _e419.y;
        base[2u] = _e419.z;
        let _e426 = base;
        let _e428 = luminance;
        let _e430 = luminance;
        let _e432 = luminance;
        let _e434 = frost;
        let _e437 = mix(_e426.xyz, vec3<f32>((_e428 * 0.88f), (_e430 * 0.94f), _e432), vec3((_e434 * 0.55f)));
        base[0u] = _e437.x;
        base[1u] = _e437.y;
        base[2u] = _e437.z;
    }
    let _e446 = unnamed.materialFactors[0u];
    if (_e446 >= 0f) {
        let _e449 = unnamed.materialBaseColor;
        let _e450 = base;
        base = (_e450 * _e449);
    }
    let _e455 = unnamed.packed_indices[2i][3u];
    let _e457 = ((_e455 != 0u) && override_type_3_12);
    phi_1249_ = _e457;
    if _e457 {
        let _e458 = textureDimensions(gtaoMap, 0i);
        phi_1249_ = (vec2<i32>(_e458).x > 8i);
    }
    let _e463 = phi_1249_;
    if _e463 {
        let _e464 = sampledColor0_;
        tint_1 = _e464.xyz;
        if override_type_3_13 {
            let _e466 = sampledColor1_;
            tint_1 = _e466.xyz;
        }
        let _e468 = sampledColor0_;
        baked_1 = _e468.xyz;
        if override_type_3_14 {
            let _e470 = sampledColor1_;
            baked_1 = _e470.xyz;
        }
        if override_type_3_15 {
            let _e472 = sampledColor2_;
            baked_1 = _e472.xyz;
        }
        let _e474 = gl_FragCoord_1;
        let _e477 = textureLoad(gtaoMap, vec2<i32>(_e474.xy), 0i);
        let _e478 = tint_1;
        param_62 = _e478;
        let _e479 = baked_1;
        param_63 = _e479;
        param_64 = _e477.xy;
        let _e482 = gl_FragCoord_1[3u];
        param_65 = _e482;
        let _e483 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
        let _e484 = base;
        let _e486 = (_e484.xyz * _e483);
        base[0u] = _e486.x;
        base[1u] = _e486.y;
        base[2u] = _e486.z;
    }
    let _e493 = color0_;
    let _e496 = unnamed.emissionRadiance;
    let _e499 = base;
    let _e501 = (_e499.xyz + (_e493.xyz * _e496.xyz));
    base[0u] = _e501.x;
    base[1u] = _e501.y;
    base[2u] = _e501.z;
    let _e508 = wired_advanced_fog_enabled_u0028_();
    if _e508 {
        let _e509 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e509;
        let _e510 = base;
        let _e513 = unnamed.advancedFogColorDensity;
        let _e515 = fogAmount;
        let _e517 = mix(_e510.xyz, _e513.xyz, vec3(_e515));
        base[0u] = _e517.x;
        base[1u] = _e517.y;
        base[2u] = _e517.z;
    }
    if override_type_3_16 {
        let _e525 = base[3u];
        if (_e525 == 0f) {
            discard;
        }
    } else {
        if override_type_3_17 {
            let _e527 = base;
            let _e529 = base;
            if (dot(_e527.xyz, _e529.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e533 = base;
    out_color = _e533;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e17 = out_color;
    return _e17;
}
