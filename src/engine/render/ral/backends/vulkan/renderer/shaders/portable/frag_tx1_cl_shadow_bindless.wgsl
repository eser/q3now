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
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
override override_type_3_11: bool = (lightmap_slot != 0i);
override override_type_3_12: bool = (lightmap_slot == 1i);
override override_type_3_13: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_14: bool = (discard_mode == 1i);
override override_type_3_15: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e119 + 0.5f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e126 = fogType;
    let _e129 = fogType;
    return (((_e124 > 0.5f) && (_e126 >= 1i)) && (_e129 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e119 = wired_advanced_fog_enabled_u0028_();
    if !(_e119) {
        return 0f;
    }
    let _e122 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e122, 0.000001f));
    let _e127 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e127 + 0.5f));
    let _e130 = fogType_1;
    if (_e130 == 1i) {
        let _e134 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e134 <= 0f) {
            return 0f;
        }
        let _e136 = viewDepth;
        let _e139 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e136 / _e139), 0f, 1f);
    }
    let _e144 = unnamed.advancedFogColorDensity[3u];
    let _e146 = viewDepth;
    opticalDepth = (max(_e144, 0f) * _e146);
    let _e148 = fogType_1;
    if (_e148 == 2i) {
        let _e150 = opticalDepth;
        return clamp((1f - exp(-(_e150))), 0f, 1f);
    }
    let _e155 = opticalDepth;
    let _e156 = opticalDepth;
    return clamp((1f - exp(-((_e155 * _e156)))), 0f, 1f);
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

    let _e129 = (*hist)[1u];
    let _e130 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e129 * _e130) - 1f))));
    let _e137 = (*hist)[0u];
    raw = clamp(_e137, 0f, 1f);
    let _e139 = raw;
    let _e140 = raw;
    let _e144 = confidence;
    v = mix(1f, (_e139 * (0.35f + (0.65f * _e140))), _e144);
    let _e146 = (*tint);
    c = clamp(_e146, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e148 = c;
    let _e151 = v;
    let _e153 = c;
    let _e157 = v;
    let _e159 = c;
    let _e163 = v;
    bounce = (((((((((_e148 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e151) - (_e153 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e157) + (_e159 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e163);
    let _e165 = (*baked);
    light = dot(_e165, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e167 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e167)));
    let _e171 = weight;
    let _e173 = v;
    let _e175 = v;
    gain = (1f - (((0.72f * _e171) * _e173) * (1f - _e175)));
    let _e179 = gain;
    let _e180 = bounce;
    let _e181 = v;
    let _e184 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e180, vec3(_e181), vec3<f32>(1f, 1f, 1f)), vec3(_e184)) * _e179);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e119 = (*shell);
    filtered = (1f + ((_e119 - 1f) * 0.35f));
    let _e123 = (*opaque);
    let _e124 = filtered;
    let _e126 = (*opaque);
    let _e127 = filtered;
    return select(_e127, _e126, (_e123 < _e124));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e122 = (*receiver);
    let _e123 = (*bias);
    z = (_e122 - _e123);
    let _e125 = (*modelDepth);
    let _e126 = z;
    let _e127 = (_e125 >= _e126);
    phi_355_ = _e127;
    if !(_e127) {
        let _e129 = (*worldDepth);
        let _e130 = (*modelDepth);
        let _e132 = (*worldDepth);
        let _e133 = z;
        phi_355_ = ((_e129 > _e130) && (_e132 < _e133));
    }
    let _e137 = phi_355_;
    if _e137 {
        return 1f;
    }
    let _e138 = (*receiver);
    let _e139 = (*modelDepth);
    gap = ((_e138 - _e139) * 8192f);
    let _e142 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e142)));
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

    let _e152 = (*receiver_1);
    let _e153 = (*bias_1);
    z_1 = (_e152 - _e153);
    let _e155 = (*d00_);
    let _e156 = (*d10_);
    let _e158 = (*d01_);
    let _e159 = (*d11_);
    let _e162 = z_1;
    if (min(min(_e155, _e156), min(_e158, _e159)) >= _e162) {
        return 1f;
    }
    let _e164 = (*worldDepth_1);
    param = _e164;
    let _e165 = (*d00_);
    param_1 = _e165;
    let _e166 = (*receiver_1);
    param_2 = _e166;
    let _e167 = (*bias_1);
    param_3 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e168;
    let _e169 = (*worldDepth_1);
    param_4 = _e169;
    let _e170 = (*d10_);
    param_5 = _e170;
    let _e171 = (*receiver_1);
    param_6 = _e171;
    let _e172 = (*bias_1);
    param_7 = _e172;
    let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e173;
    let _e174 = (*worldDepth_1);
    param_8 = _e174;
    let _e175 = (*d01_);
    param_9 = _e175;
    let _e176 = (*receiver_1);
    param_10 = _e176;
    let _e177 = (*bias_1);
    param_11 = _e177;
    let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e178;
    let _e179 = (*worldDepth_1);
    param_12 = _e179;
    let _e180 = (*d11_);
    param_13 = _e180;
    let _e181 = (*receiver_1);
    param_14 = _e181;
    let _e182 = (*bias_1);
    param_15 = _e182;
    let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e183;
    let _e184 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e184);
    let _e186 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e186);
    let _e188 = a;
    let _e189 = b;
    let _e190 = a;
    let _e192 = (*x);
    row0_ = (_e188 + ((_e189 - _e190) * _e192));
    let _e195 = c_1;
    let _e196 = d;
    let _e197 = c_1;
    let _e199 = (*x);
    row1_ = (_e195 + ((_e196 - _e197) * _e199));
    let _e202 = row0_;
    let _e203 = row1_;
    let _e204 = row0_;
    let _e206 = (*y);
    mean = (_e202 + ((_e203 - _e204) * _e206));
    let _e209 = a;
    let _e210 = a;
    let _e212 = b;
    let _e213 = b;
    let _e215 = a;
    let _e216 = a;
    let _e219 = (*x);
    sq0_ = ((_e209 * _e210) + (((_e212 * _e213) - (_e215 * _e216)) * _e219));
    let _e222 = c_1;
    let _e223 = c_1;
    let _e225 = d;
    let _e226 = d;
    let _e228 = c_1;
    let _e229 = c_1;
    let _e232 = (*x);
    sq1_ = ((_e222 * _e223) + (((_e225 * _e226) - (_e228 * _e229)) * _e232));
    let _e235 = sq0_;
    let _e236 = sq1_;
    let _e237 = sq0_;
    let _e239 = (*y);
    let _e242 = mean;
    let _e243 = mean;
    variance = ((_e235 + ((_e236 - _e237) * _e239)) - (_e242 * _e243));
    let _e246 = mean;
    let _e247 = variance;
    return (_e246 - (1.75f * _e247));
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

    let _e130 = (*q);
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(1i, 0i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*q);
    let _e146 = (_e145 + vec3<i32>(0i, 1i, 0i));
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*q);
    let _e154 = (_e153 + vec3<i32>(1i, 1i, 0i));
    let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
    let _e161 = (*world);
    param_16 = _e161;
    param_17 = _e136.x;
    param_18 = _e144.x;
    param_19 = _e152.x;
    param_20 = _e160.x;
    let _e167 = (*f)[0u];
    param_21 = _e167;
    let _e169 = (*f)[1u];
    param_22 = _e169;
    let _e170 = (*z_2);
    param_23 = _e170;
    let _e171 = (*bias_2);
    param_24 = _e171;
    let _e172 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e172;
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
        let _e141 = c_2;
        if (_e141 < 3i) {
            let _e143 = c_2;
            let _e146 = unnamed.cascadeMVP[_e143];
            let _e147 = (*worldPos);
            p = (_e146 * vec4<f32>(_e147.x, _e147.y, _e147.z, 1f)).xyz;
            let _e155 = p[0u];
            let _e158 = p[1u];
            let _e161 = (max(abs(_e155), abs(_e158)) >= 0.99f);
            phi_607_ = _e161;
            if !(_e161) {
                let _e164 = p[2u];
                phi_607_ = (_e164 <= 0f);
            }
            let _e167 = phi_607_;
            phi_614_ = _e167;
            if !(_e167) {
                let _e170 = p[2u];
                phi_614_ = (_e170 >= 1f);
            }
            let _e173 = phi_614_;
            if _e173 {
                continue;
            }
            let _e174 = c_2;
            (*outCascade) = _e174;
            let _e175 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e175).y;
            let _e178 = p;
            let _e182 = edge;
            texel = ((_e178.xy + vec2(1f)) * (0.5f * f32(_e182)));
            let _e186 = texel;
            let _e187 = vec2<i32>(_e186);
            let _e188 = c_2;
            let _e191 = vec3<i32>(_e187.x, _e187.y, _e188);
            let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
            world_1 = _e197.x;
            let _e199 = texel;
            let _e202 = vec2<i32>((_e199 - vec2(0.5f)));
            let _e203 = c_2;
            let _e207 = edge;
            q_1 = (vec3<i32>(_e202.x, _e202.y, _e203) + vec3<i32>(_e207, 0i, 0i));
            let _e210 = texel;
            f_1 = fract((_e210 - vec2(0.5f)));
            let _e214 = c_2;
            let _e215 = c_2;
            bias_3 = ((1.5f + (f32((_e214 * _e215)) * 2f)) / 8192f);
            let _e221 = q_1;
            param_25 = _e221;
            let _e222 = f_1;
            param_26 = _e222;
            let _e223 = world_1;
            param_27 = _e223;
            let _e225 = p[2u];
            param_28 = _e225;
            let _e226 = bias_3;
            param_29 = _e226;
            let _e227 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e227;
            let _e230 = unnamed.cascadeSplits[3u];
            if (_e230 <= 0f) {
                let _e232 = opaque_1;
                return _e232;
            }
            let _e233 = q_1;
            let _e234 = edge;
            param_30 = (_e233 + vec3<i32>(_e234, 0i, 0i));
            let _e237 = f_1;
            param_31 = _e237;
            let _e238 = world_1;
            param_32 = _e238;
            let _e240 = p[2u];
            param_33 = _e240;
            let _e241 = bias_3;
            param_34 = _e241;
            let _e242 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e242;
            let _e243 = opaque_1;
            param_35 = _e243;
            let _e244 = shell_1;
            param_36 = _e244;
            let _e245 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e245;
        } else {
            break;
        }
        continuing {
            let _e246 = c_2;
            c_2 = (_e246 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e122 = (*rgb);
    let _e123 = shadowData_1;
    param_37 = _e123.xyz;
    let _e126 = shadowData_1[3u];
    param_38 = _e126;
    let _e127 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e128 = param_39;
    ignoredCascade = _e128;
    return (_e122 * _e127);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e117 = (*staticLighting);
    return (_e117 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e122 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e122) {
        let _e124 = (*rgb_1);
        return _e124;
    }
    if override_type_3_ {
        let _e125 = (*rgb_1);
        param_41 = _e125;
        let _e126 = frag_tex_coord0_1;
        param_42 = _e126;
        let _e127 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e127;
    }
    if override_type_3_1 {
        let _e128 = (*rgb_1);
        param_43 = _e128;
        let _e129 = frag_tex_coord1_1;
        param_44 = _e129;
        let _e130 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e130;
    }
    let _e131 = (*rgb_1);
    return _e131;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e119 = (*rgb_2);
    let _e122 = unnamed.worldLightParams[0u];
    boosted = (_e119 * _e122);
    let _e125 = boosted[0u];
    let _e127 = boosted[1u];
    let _e129 = boosted[2u];
    peak = max(_e125, max(_e127, _e129));
    let _e132 = peak;
    if (_e132 > 1f) {
        let _e134 = peak;
        let _e135 = boosted;
        boosted = (_e135 / vec3(_e134));
    }
    let _e138 = boosted;
    return _e138;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e120 = (*c_3);
    (*c_3) = max(_e120, vec3<f32>(0f, 0f, 0f));
    let _e122 = (*c_3);
    cutoff = (_e122 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e124 = (*c_3);
    lo = (_e124 / vec3(12.92f));
    let _e127 = (*c_3);
    hi = pow(((_e127 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e132 = hi;
    let _e133 = lo;
    let _e134 = cutoff;
    return mix(_e132, _e133, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e134));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e122 = (*role);
    let _e124 = (*role);
    let _e129 = unnamed.packed_indices[(_e122 / 4u)][(_e124 % 4u)];
    let _e132 = (*role);
    let _e134 = (*role);
    let _e139 = unnamed.packed_indices[(_e132 / 4u)][(_e134 % 4u)];
    let _e144 = (*uv);
    let _e145 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e139 >> bitcast<u32>(12i)) & 255u)], _e144);
    c_4 = _e145;
    let _e146 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e146))) == 0i) {
        let _e151 = c_4;
        param_45 = _e151.xyz;
        let _e153 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e153.x;
        c_4[1u] = _e153.y;
        c_4[2u] = _e153.z;
    }
    let _e160 = (*slot);
    if (lightmap_slot == (_e160 + 1i)) {
        let _e163 = c_4;
        param_46 = _e163.xyz;
        let _e165 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e165.x;
        c_4[1u] = _e165.y;
        c_4[2u] = _e165.z;
    }
    let _e172 = c_4;
    return _e172;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_47: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_48: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_49: u32;
    var param_50: vec2<f32>;
    var param_51: i32;
    var sampledColor1_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_55: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: vec3<f32>;
    var param_58: vec2<f32>;
    var param_59: f32;
    var fogAmount: f32;
    var phi_1070_: bool;
    var phi_1144_: bool;

    let _e148 = frag_color0In_1;
    param_47 = _e148.xyz;
    let _e150 = sRGBToLinear_u0028_vf3_u003b((&param_47));
    let _e152 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e150.x, _e150.y, _e150.z, _e152);
    let _e157 = frag_color1In_1;
    param_48 = _e157.xyz;
    let _e159 = sRGBToLinear_u0028_vf3_u003b((&param_48));
    let _e161 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e159.x, _e159.y, _e159.z, _e161);
    param_49 = 0u;
    let _e166 = frag_tex_coord0_1;
    param_50 = _e166;
    param_51 = 0i;
    let _e167 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    sampledColor0_ = _e167;
    param_52 = 1u;
    let _e168 = frag_tex_coord1_1;
    param_53 = _e168;
    param_54 = 1i;
    let _e169 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor1_ = _e169;
    let _e170 = sampledColor0_;
    let _e171 = frag_color0_;
    color0_ = (_e170 * _e171);
    if override_type_3_4 {
        let _e173 = sampledColor1_;
        let _e174 = frag_color1_;
        color1_ = (_e173 * _e174);
        let _e176 = color0_;
        let _e178 = color1_;
        let _e180 = (_e176.xyz + _e178.xyz);
        let _e182 = color0_[3u];
        let _e184 = color1_[3u];
        base = vec4<f32>(_e180.x, _e180.y, _e180.z, (_e182 * _e184));
    } else {
        if override_type_3_5 {
            let _e190 = sampledColor1_;
            let _e191 = frag_color1_;
            color1_1 = (_e190 * _e191);
            let _e194 = color0_[3u];
            let _e195 = color0_;
            color0_ = (_e195 * _e194);
            let _e198 = color1_1[3u];
            let _e199 = color1_1;
            color1_1 = (_e199 * _e198);
            let _e201 = color0_;
            let _e203 = color1_1;
            let _e205 = (_e201.xyz + _e203.xyz);
            let _e207 = color0_[3u];
            let _e209 = color1_1[3u];
            base = vec4<f32>(_e205.x, _e205.y, _e205.z, (_e207 * _e209));
        } else {
            if override_type_3_6 {
                let _e215 = sampledColor1_;
                let _e216 = frag_color1_;
                color1_2 = (_e215 * _e216);
                let _e219 = color0_[3u];
                let _e221 = color0_;
                color0_ = (_e221 * (1f - _e219));
                let _e224 = color1_2[3u];
                let _e226 = color1_2;
                color1_2 = (_e226 * (1f - _e224));
                let _e228 = color0_;
                let _e230 = color1_2;
                let _e232 = (_e228.xyz + _e230.xyz);
                let _e234 = color0_[3u];
                let _e236 = color1_2[3u];
                base = vec4<f32>(_e232.x, _e232.y, _e232.z, (_e234 * _e236));
            } else {
                if override_type_3_7 {
                    let _e242 = sampledColor1_;
                    let _e243 = frag_color1_;
                    color1_3 = (_e242 * _e243);
                    let _e245 = color0_;
                    let _e246 = color1_3;
                    let _e248 = color1_3[3u];
                    base = mix(_e245, _e246, vec4(_e248));
                } else {
                    if override_type_3_8 {
                        let _e251 = sampledColor1_;
                        let _e252 = frag_color1_;
                        color1_4 = (_e251 * _e252);
                        let _e254 = color1_4;
                        let _e255 = color0_;
                        let _e257 = color1_4[3u];
                        base = mix(_e254, _e255, vec4(_e257));
                    } else {
                        if override_type_3_9 {
                            let _e260 = sampledColor1_;
                            let _e261 = frag_color1_;
                            color1_5 = (_e260 * _e261);
                            let _e263 = color1_5;
                            let _e265 = color1_5[3u];
                            let _e268 = color0_;
                            base = ((_e263 + vec4(_e265)) * _e268);
                        } else {
                            let _e270 = sampledColor1_;
                            let _e271 = frag_color1_;
                            color1_6 = (_e270 * _e271);
                            let _e273 = color0_;
                            let _e275 = color1_6;
                            let _e277 = (_e273.xyz * _e275.xyz);
                            base[0u] = _e277.x;
                            base[1u] = _e277.y;
                            base[2u] = _e277.z;
                            let _e285 = color0_[3u];
                            let _e287 = color1_6[3u];
                            base[3u] = (_e285 * _e287);
                        }
                    }
                }
            }
        }
    }
    let _e290 = base;
    param_55 = _e290.xyz;
    let _e292 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_55));
    base[0u] = _e292.x;
    base[1u] = _e292.y;
    base[2u] = _e292.z;
    phi_1070_ = override_type_3_10;
    if override_type_3_10 {
        let _e300 = unnamed.worldLightParams;
        phi_1070_ = any((_e300.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e305 = phi_1070_;
    if _e305 {
        let _e308 = unnamed.worldLightParams[1u];
        wetness = clamp(_e308, 0f, 1f);
        let _e312 = unnamed.worldLightParams[2u];
        frost = clamp(_e312, 0f, 1f);
        let _e314 = base;
        luminance = dot(_e314.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e317 = wetness;
        let _e319 = base;
        let _e321 = (_e319.xyz * mix(1f, 0.82f, _e317));
        base[0u] = _e321.x;
        base[1u] = _e321.y;
        base[2u] = _e321.z;
        let _e328 = base;
        let _e330 = luminance;
        let _e332 = luminance;
        let _e334 = luminance;
        let _e336 = frost;
        let _e339 = mix(_e328.xyz, vec3<f32>((_e330 * 0.88f), (_e332 * 0.94f), _e334), vec3((_e336 * 0.55f)));
        base[0u] = _e339.x;
        base[1u] = _e339.y;
        base[2u] = _e339.z;
    }
    let _e348 = unnamed.materialFactors[0u];
    if (_e348 >= 0f) {
        let _e351 = unnamed.materialBaseColor;
        let _e352 = base;
        base = (_e352 * _e351);
    }
    let _e357 = unnamed.packed_indices[2i][3u];
    let _e359 = ((_e357 != 0u) && override_type_3_11);
    phi_1144_ = _e359;
    if _e359 {
        let _e360 = textureDimensions(gtaoMap, 0i);
        phi_1144_ = (vec2<i32>(_e360).x > 8i);
    }
    let _e365 = phi_1144_;
    if _e365 {
        let _e366 = sampledColor0_;
        tint_1 = _e366.xyz;
        if override_type_3_12 {
            let _e368 = sampledColor1_;
            tint_1 = _e368.xyz;
        }
        let _e370 = sampledColor0_;
        baked_1 = _e370.xyz;
        if override_type_3_13 {
            let _e372 = sampledColor1_;
            baked_1 = _e372.xyz;
        }
        let _e374 = gl_FragCoord_1;
        let _e377 = textureLoad(gtaoMap, vec2<i32>(_e374.xy), 0i);
        let _e378 = tint_1;
        param_56 = _e378;
        let _e379 = baked_1;
        param_57 = _e379;
        param_58 = _e377.xy;
        let _e382 = gl_FragCoord_1[3u];
        param_59 = _e382;
        let _e383 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_56), (&param_57), (&param_58), (&param_59));
        let _e384 = base;
        let _e386 = (_e384.xyz * _e383);
        base[0u] = _e386.x;
        base[1u] = _e386.y;
        base[2u] = _e386.z;
    }
    let _e393 = color0_;
    let _e396 = unnamed.emissionRadiance;
    let _e399 = base;
    let _e401 = (_e399.xyz + (_e393.xyz * _e396.xyz));
    base[0u] = _e401.x;
    base[1u] = _e401.y;
    base[2u] = _e401.z;
    let _e408 = wired_advanced_fog_enabled_u0028_();
    if _e408 {
        let _e409 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e409;
        let _e410 = base;
        let _e413 = unnamed.advancedFogColorDensity;
        let _e415 = fogAmount;
        let _e417 = mix(_e410.xyz, _e413.xyz, vec3(_e415));
        base[0u] = _e417.x;
        base[1u] = _e417.y;
        base[2u] = _e417.z;
    }
    if override_type_3_14 {
        let _e425 = base[3u];
        if (_e425 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e427 = base;
            let _e429 = base;
            if (dot(_e427.xyz, _e429.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e433 = base;
    out_color = _e433;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
