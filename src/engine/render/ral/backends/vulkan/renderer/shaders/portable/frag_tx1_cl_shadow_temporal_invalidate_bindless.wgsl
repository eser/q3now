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
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (override_type_6_2 || override_type_6_3);
override override_type_6_5: bool = (tex_mode == 3i);
override override_type_6_6: bool = (tex_mode == 4i);
override override_type_6_7: bool = (tex_mode == 5i);
override override_type_6_8: bool = (tex_mode == 6i);
override override_type_6_9: bool = (tex_mode == 7i);
override override_type_6_10: bool = (lightmap_slot != 0i);
override override_type_6_11: bool = (lightmap_slot != 0i);
override override_type_6_12: bool = (lightmap_slot == 1i);
override override_type_6_13: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_14: bool = (discard_mode == 1i);
override override_type_6_15: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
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
    let _e126 = (*sceneColor)[0u];
    let _e128 = (*sceneColor)[1u];
    let _e130 = (*sceneColor)[2u];
    let _e135 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e126, max(_e128, _e130)), 0f, 1f), 0f, 0f, clamp(_e135, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e126 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e126 + 0.5f));
    let _e131 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e133 = fogType;
    let _e136 = fogType;
    return (((_e131 > 0.5f) && (_e133 >= 1i)) && (_e136 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e126 = wired_advanced_fog_enabled_u0028_();
    if !(_e126) {
        return 0f;
    }
    let _e129 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e129, 0.000001f));
    let _e134 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e134 + 0.5f));
    let _e137 = fogType_1;
    if (_e137 == 1i) {
        let _e141 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e141 <= 0f) {
            return 0f;
        }
        let _e143 = viewDepth;
        let _e146 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e143 / _e146), 0f, 1f);
    }
    let _e151 = unnamed.advancedFogColorDensity[3u];
    let _e153 = viewDepth;
    opticalDepth = (max(_e151, 0f) * _e153);
    let _e155 = fogType_1;
    if (_e155 == 2i) {
        let _e157 = opticalDepth;
        return clamp((1f - exp(-(_e157))), 0f, 1f);
    }
    let _e162 = opticalDepth;
    let _e163 = opticalDepth;
    return clamp((1f - exp(-((_e162 * _e163)))), 0f, 1f);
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

    let _e136 = (*hist)[1u];
    let _e137 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e136 * _e137) - 1f))));
    let _e144 = (*hist)[0u];
    raw = clamp(_e144, 0f, 1f);
    let _e146 = raw;
    let _e147 = raw;
    let _e151 = confidence;
    v = mix(1f, (_e146 * (0.35f + (0.65f * _e147))), _e151);
    let _e153 = (*tint);
    c = clamp(_e153, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e155 = c;
    let _e158 = v;
    let _e160 = c;
    let _e164 = v;
    let _e166 = c;
    let _e170 = v;
    bounce = (((((((((_e155 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e158) - (_e160 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e164) + (_e166 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e170);
    let _e172 = (*baked);
    light = dot(_e172, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e174 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e174)));
    let _e178 = weight;
    let _e180 = v;
    let _e182 = v;
    gain = (1f - (((0.72f * _e178) * _e180) * (1f - _e182)));
    let _e186 = gain;
    let _e187 = bounce;
    let _e188 = v;
    let _e191 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e187, vec3(_e188), vec3<f32>(1f, 1f, 1f)), vec3(_e191)) * _e186);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e126 = (*shell);
    filtered = (1f + ((_e126 - 1f) * 0.35f));
    let _e130 = (*opaque);
    let _e131 = filtered;
    let _e133 = (*opaque);
    let _e134 = filtered;
    return select(_e134, _e133, (_e130 < _e131));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_379_: bool;

    let _e129 = (*receiver);
    let _e130 = (*bias);
    z = (_e129 - _e130);
    let _e132 = (*modelDepth);
    let _e133 = z;
    let _e134 = (_e132 >= _e133);
    phi_379_ = _e134;
    if !(_e134) {
        let _e136 = (*worldDepth);
        let _e137 = (*modelDepth);
        let _e139 = (*worldDepth);
        let _e140 = z;
        phi_379_ = ((_e136 > _e137) && (_e139 < _e140));
    }
    let _e144 = phi_379_;
    if _e144 {
        return 1f;
    }
    let _e145 = (*receiver);
    let _e146 = (*modelDepth);
    gap = ((_e145 - _e146) * 8192f);
    let _e149 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e149)));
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

    let _e159 = (*receiver_1);
    let _e160 = (*bias_1);
    z_1 = (_e159 - _e160);
    let _e162 = (*d00_);
    let _e163 = (*d10_);
    let _e165 = (*d01_);
    let _e166 = (*d11_);
    let _e169 = z_1;
    if (min(min(_e162, _e163), min(_e165, _e166)) >= _e169) {
        return 1f;
    }
    let _e171 = (*worldDepth_1);
    param = _e171;
    let _e172 = (*d00_);
    param_1 = _e172;
    let _e173 = (*receiver_1);
    param_2 = _e173;
    let _e174 = (*bias_1);
    param_3 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e175;
    let _e176 = (*worldDepth_1);
    param_4 = _e176;
    let _e177 = (*d10_);
    param_5 = _e177;
    let _e178 = (*receiver_1);
    param_6 = _e178;
    let _e179 = (*bias_1);
    param_7 = _e179;
    let _e180 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e180;
    let _e181 = (*worldDepth_1);
    param_8 = _e181;
    let _e182 = (*d01_);
    param_9 = _e182;
    let _e183 = (*receiver_1);
    param_10 = _e183;
    let _e184 = (*bias_1);
    param_11 = _e184;
    let _e185 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e185;
    let _e186 = (*worldDepth_1);
    param_12 = _e186;
    let _e187 = (*d11_);
    param_13 = _e187;
    let _e188 = (*receiver_1);
    param_14 = _e188;
    let _e189 = (*bias_1);
    param_15 = _e189;
    let _e190 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e190;
    let _e191 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e191);
    let _e193 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e193);
    let _e195 = a;
    let _e196 = b;
    let _e197 = a;
    let _e199 = (*x);
    row0_ = (_e195 + ((_e196 - _e197) * _e199));
    let _e202 = c_1;
    let _e203 = d;
    let _e204 = c_1;
    let _e206 = (*x);
    row1_ = (_e202 + ((_e203 - _e204) * _e206));
    let _e209 = row0_;
    let _e210 = row1_;
    let _e211 = row0_;
    let _e213 = (*y);
    mean = (_e209 + ((_e210 - _e211) * _e213));
    let _e216 = a;
    let _e217 = a;
    let _e219 = b;
    let _e220 = b;
    let _e222 = a;
    let _e223 = a;
    let _e226 = (*x);
    sq0_ = ((_e216 * _e217) + (((_e219 * _e220) - (_e222 * _e223)) * _e226));
    let _e229 = c_1;
    let _e230 = c_1;
    let _e232 = d;
    let _e233 = d;
    let _e235 = c_1;
    let _e236 = c_1;
    let _e239 = (*x);
    sq1_ = ((_e229 * _e230) + (((_e232 * _e233) - (_e235 * _e236)) * _e239));
    let _e242 = sq0_;
    let _e243 = sq1_;
    let _e244 = sq0_;
    let _e246 = (*y);
    let _e249 = mean;
    let _e250 = mean;
    variance = ((_e242 + ((_e243 - _e244) * _e246)) - (_e249 * _e250));
    let _e253 = mean;
    let _e254 = variance;
    return (_e253 - (1.75f * _e254));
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

    let _e137 = (*q);
    let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
    let _e144 = (*q);
    let _e145 = (_e144 + vec3<i32>(1i, 0i, 0i));
    let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
    let _e152 = (*q);
    let _e153 = (_e152 + vec3<i32>(0i, 1i, 0i));
    let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
    let _e160 = (*q);
    let _e161 = (_e160 + vec3<i32>(1i, 1i, 0i));
    let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
    let _e168 = (*world);
    param_16 = _e168;
    param_17 = _e143.x;
    param_18 = _e151.x;
    param_19 = _e159.x;
    param_20 = _e167.x;
    let _e174 = (*f)[0u];
    param_21 = _e174;
    let _e176 = (*f)[1u];
    param_22 = _e176;
    let _e177 = (*z_2);
    param_23 = _e177;
    let _e178 = (*bias_2);
    param_24 = _e178;
    let _e179 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e179;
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
        let _e148 = c_2;
        if (_e148 < 3i) {
            let _e150 = c_2;
            let _e153 = unnamed.cascadeMVP[_e150];
            let _e154 = (*worldPos);
            p = (_e153 * vec4<f32>(_e154.x, _e154.y, _e154.z, 1f)).xyz;
            let _e162 = p[0u];
            let _e165 = p[1u];
            let _e168 = (max(abs(_e162), abs(_e165)) >= 0.99f);
            phi_631_ = _e168;
            if !(_e168) {
                let _e171 = p[2u];
                phi_631_ = (_e171 <= 0f);
            }
            let _e174 = phi_631_;
            phi_638_ = _e174;
            if !(_e174) {
                let _e177 = p[2u];
                phi_638_ = (_e177 >= 1f);
            }
            let _e180 = phi_638_;
            if _e180 {
                continue;
            }
            let _e181 = c_2;
            (*outCascade) = _e181;
            let _e182 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e182).y;
            let _e185 = p;
            let _e189 = edge;
            texel = ((_e185.xy + vec2(1f)) * (0.5f * f32(_e189)));
            let _e193 = texel;
            let _e194 = vec2<i32>(_e193);
            let _e195 = c_2;
            let _e198 = vec3<i32>(_e194.x, _e194.y, _e195);
            let _e204 = textureLoad(shadowMap, vec2<i32>(_e198.x, _e198.y), i32(_e198.z), 0i);
            world_1 = _e204.x;
            let _e206 = texel;
            let _e209 = vec2<i32>((_e206 - vec2(0.5f)));
            let _e210 = c_2;
            let _e214 = edge;
            q_1 = (vec3<i32>(_e209.x, _e209.y, _e210) + vec3<i32>(_e214, 0i, 0i));
            let _e217 = texel;
            f_1 = fract((_e217 - vec2(0.5f)));
            let _e221 = c_2;
            let _e222 = c_2;
            bias_3 = ((1.5f + (f32((_e221 * _e222)) * 2f)) / 8192f);
            let _e228 = q_1;
            param_25 = _e228;
            let _e229 = f_1;
            param_26 = _e229;
            let _e230 = world_1;
            param_27 = _e230;
            let _e232 = p[2u];
            param_28 = _e232;
            let _e233 = bias_3;
            param_29 = _e233;
            let _e234 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e234;
            let _e237 = unnamed.cascadeSplits[3u];
            if (_e237 <= 0f) {
                let _e239 = opaque_1;
                return _e239;
            }
            let _e240 = q_1;
            let _e241 = edge;
            param_30 = (_e240 + vec3<i32>(_e241, 0i, 0i));
            let _e244 = f_1;
            param_31 = _e244;
            let _e245 = world_1;
            param_32 = _e245;
            let _e247 = p[2u];
            param_33 = _e247;
            let _e248 = bias_3;
            param_34 = _e248;
            let _e249 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e249;
            let _e250 = opaque_1;
            param_35 = _e250;
            let _e251 = shell_1;
            param_36 = _e251;
            let _e252 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e252;
        } else {
            break;
        }
        continuing {
            let _e253 = c_2;
            c_2 = (_e253 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e129 = (*rgb);
    let _e130 = shadowData_1;
    param_37 = _e130.xyz;
    let _e133 = shadowData_1[3u];
    param_38 = _e133;
    let _e134 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e135 = param_39;
    ignoredCascade = _e135;
    return (_e129 * _e134);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e124 = (*staticLighting);
    return (_e124 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e129 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e129) {
        let _e131 = (*rgb_1);
        return _e131;
    }
    if override_type_6_ {
        let _e132 = (*rgb_1);
        param_41 = _e132;
        let _e133 = frag_tex_coord0_1;
        param_42 = _e133;
        let _e134 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e134;
    }
    if override_type_6_1 {
        let _e135 = (*rgb_1);
        param_43 = _e135;
        let _e136 = frag_tex_coord1_1;
        param_44 = _e136;
        let _e137 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e137;
    }
    let _e138 = (*rgb_1);
    return _e138;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e126 = (*rgb_2);
    let _e129 = unnamed.worldLightParams[0u];
    boosted = (_e126 * _e129);
    let _e132 = boosted[0u];
    let _e134 = boosted[1u];
    let _e136 = boosted[2u];
    peak = max(_e132, max(_e134, _e136));
    let _e139 = peak;
    if (_e139 > 1f) {
        let _e141 = peak;
        let _e142 = boosted;
        boosted = (_e142 / vec3(_e141));
    }
    let _e145 = boosted;
    return _e145;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e127 = (*c_3);
    (*c_3) = max(_e127, vec3<f32>(0f, 0f, 0f));
    let _e129 = (*c_3);
    cutoff = (_e129 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e131 = (*c_3);
    lo = (_e131 / vec3(12.92f));
    let _e134 = (*c_3);
    hi = pow(((_e134 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e139 = hi;
    let _e140 = lo;
    let _e141 = cutoff;
    return mix(_e139, _e140, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e141));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e129 = (*role);
    let _e131 = (*role);
    let _e136 = unnamed.packed_indices[(_e129 / 4u)][(_e131 % 4u)];
    let _e139 = (*role);
    let _e141 = (*role);
    let _e146 = unnamed.packed_indices[(_e139 / 4u)][(_e141 % 4u)];
    let _e151 = (*uv);
    let _e152 = textureSample(wired_bindless_images[(_e136 & 4095u)], wired_bindless_samplers[((_e146 >> bitcast<u32>(12i)) & 255u)], _e151);
    c_4 = _e152;
    let _e153 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e153))) == 0i) {
        let _e158 = c_4;
        param_45 = _e158.xyz;
        let _e160 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e160.x;
        c_4[1u] = _e160.y;
        c_4[2u] = _e160.z;
    }
    let _e167 = (*slot);
    if (lightmap_slot == (_e167 + 1i)) {
        let _e170 = c_4;
        param_46 = _e170.xyz;
        let _e172 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e172.x;
        c_4[1u] = _e172.y;
        c_4[2u] = _e172.z;
    }
    let _e179 = c_4;
    return _e179;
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
    var param_60: f32;
    var param_61: vec4<f32>;
    var phi_1094_: bool;
    var phi_1168_: bool;

    let _e157 = frag_color0In_1;
    param_47 = _e157.xyz;
    let _e159 = sRGBToLinear_u0028_vf3_u003b((&param_47));
    let _e161 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e159.x, _e159.y, _e159.z, _e161);
    let _e166 = frag_color1In_1;
    param_48 = _e166.xyz;
    let _e168 = sRGBToLinear_u0028_vf3_u003b((&param_48));
    let _e170 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e168.x, _e168.y, _e168.z, _e170);
    param_49 = 0u;
    let _e175 = frag_tex_coord0_1;
    param_50 = _e175;
    param_51 = 0i;
    let _e176 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    sampledColor0_ = _e176;
    param_52 = 1u;
    let _e177 = frag_tex_coord1_1;
    param_53 = _e177;
    param_54 = 1i;
    let _e178 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor1_ = _e178;
    let _e179 = sampledColor0_;
    let _e180 = frag_color0_;
    color0_ = (_e179 * _e180);
    if override_type_6_4 {
        let _e182 = sampledColor1_;
        let _e183 = frag_color1_;
        color1_ = (_e182 * _e183);
        let _e185 = color0_;
        let _e187 = color1_;
        let _e189 = (_e185.xyz + _e187.xyz);
        let _e191 = color0_[3u];
        let _e193 = color1_[3u];
        base = vec4<f32>(_e189.x, _e189.y, _e189.z, (_e191 * _e193));
    } else {
        if override_type_6_5 {
            let _e199 = sampledColor1_;
            let _e200 = frag_color1_;
            color1_1 = (_e199 * _e200);
            let _e203 = color0_[3u];
            let _e204 = color0_;
            color0_ = (_e204 * _e203);
            let _e207 = color1_1[3u];
            let _e208 = color1_1;
            color1_1 = (_e208 * _e207);
            let _e210 = color0_;
            let _e212 = color1_1;
            let _e214 = (_e210.xyz + _e212.xyz);
            let _e216 = color0_[3u];
            let _e218 = color1_1[3u];
            base = vec4<f32>(_e214.x, _e214.y, _e214.z, (_e216 * _e218));
        } else {
            if override_type_6_6 {
                let _e224 = sampledColor1_;
                let _e225 = frag_color1_;
                color1_2 = (_e224 * _e225);
                let _e228 = color0_[3u];
                let _e230 = color0_;
                color0_ = (_e230 * (1f - _e228));
                let _e233 = color1_2[3u];
                let _e235 = color1_2;
                color1_2 = (_e235 * (1f - _e233));
                let _e237 = color0_;
                let _e239 = color1_2;
                let _e241 = (_e237.xyz + _e239.xyz);
                let _e243 = color0_[3u];
                let _e245 = color1_2[3u];
                base = vec4<f32>(_e241.x, _e241.y, _e241.z, (_e243 * _e245));
            } else {
                if override_type_6_7 {
                    let _e251 = sampledColor1_;
                    let _e252 = frag_color1_;
                    color1_3 = (_e251 * _e252);
                    let _e254 = color0_;
                    let _e255 = color1_3;
                    let _e257 = color1_3[3u];
                    base = mix(_e254, _e255, vec4(_e257));
                } else {
                    if override_type_6_8 {
                        let _e260 = sampledColor1_;
                        let _e261 = frag_color1_;
                        color1_4 = (_e260 * _e261);
                        let _e263 = color1_4;
                        let _e264 = color0_;
                        let _e266 = color1_4[3u];
                        base = mix(_e263, _e264, vec4(_e266));
                    } else {
                        if override_type_6_9 {
                            let _e269 = sampledColor1_;
                            let _e270 = frag_color1_;
                            color1_5 = (_e269 * _e270);
                            let _e272 = color1_5;
                            let _e274 = color1_5[3u];
                            let _e277 = color0_;
                            base = ((_e272 + vec4(_e274)) * _e277);
                        } else {
                            let _e279 = sampledColor1_;
                            let _e280 = frag_color1_;
                            color1_6 = (_e279 * _e280);
                            let _e282 = color0_;
                            let _e284 = color1_6;
                            let _e286 = (_e282.xyz * _e284.xyz);
                            base[0u] = _e286.x;
                            base[1u] = _e286.y;
                            base[2u] = _e286.z;
                            let _e294 = color0_[3u];
                            let _e296 = color1_6[3u];
                            base[3u] = (_e294 * _e296);
                        }
                    }
                }
            }
        }
    }
    let _e299 = base;
    param_55 = _e299.xyz;
    let _e301 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_55));
    base[0u] = _e301.x;
    base[1u] = _e301.y;
    base[2u] = _e301.z;
    phi_1094_ = override_type_6_10;
    if override_type_6_10 {
        let _e309 = unnamed.worldLightParams;
        phi_1094_ = any((_e309.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e314 = phi_1094_;
    if _e314 {
        let _e317 = unnamed.worldLightParams[1u];
        wetness = clamp(_e317, 0f, 1f);
        let _e321 = unnamed.worldLightParams[2u];
        frost = clamp(_e321, 0f, 1f);
        let _e323 = base;
        luminance = dot(_e323.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e326 = wetness;
        let _e328 = base;
        let _e330 = (_e328.xyz * mix(1f, 0.82f, _e326));
        base[0u] = _e330.x;
        base[1u] = _e330.y;
        base[2u] = _e330.z;
        let _e337 = base;
        let _e339 = luminance;
        let _e341 = luminance;
        let _e343 = luminance;
        let _e345 = frost;
        let _e348 = mix(_e337.xyz, vec3<f32>((_e339 * 0.88f), (_e341 * 0.94f), _e343), vec3((_e345 * 0.55f)));
        base[0u] = _e348.x;
        base[1u] = _e348.y;
        base[2u] = _e348.z;
    }
    let _e357 = unnamed.materialFactors[0u];
    if (_e357 >= 0f) {
        let _e360 = unnamed.materialBaseColor;
        let _e361 = base;
        base = (_e361 * _e360);
    }
    let _e366 = unnamed.packed_indices[2i][3u];
    let _e368 = ((_e366 != 0u) && override_type_6_11);
    phi_1168_ = _e368;
    if _e368 {
        let _e369 = textureDimensions(gtaoMap, 0i);
        phi_1168_ = (vec2<i32>(_e369).x > 8i);
    }
    let _e374 = phi_1168_;
    if _e374 {
        let _e375 = sampledColor0_;
        tint_1 = _e375.xyz;
        if override_type_6_12 {
            let _e377 = sampledColor1_;
            tint_1 = _e377.xyz;
        }
        let _e379 = sampledColor0_;
        baked_1 = _e379.xyz;
        if override_type_6_13 {
            let _e381 = sampledColor1_;
            baked_1 = _e381.xyz;
        }
        let _e383 = gl_FragCoord_1;
        let _e386 = textureLoad(gtaoMap, vec2<i32>(_e383.xy), 0i);
        let _e387 = tint_1;
        param_56 = _e387;
        let _e388 = baked_1;
        param_57 = _e388;
        param_58 = _e386.xy;
        let _e391 = gl_FragCoord_1[3u];
        param_59 = _e391;
        let _e392 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_56), (&param_57), (&param_58), (&param_59));
        let _e393 = base;
        let _e395 = (_e393.xyz * _e392);
        base[0u] = _e395.x;
        base[1u] = _e395.y;
        base[2u] = _e395.z;
    }
    let _e402 = color0_;
    let _e405 = unnamed.emissionRadiance;
    let _e408 = base;
    let _e410 = (_e408.xyz + (_e402.xyz * _e405.xyz));
    base[0u] = _e410.x;
    base[1u] = _e410.y;
    base[2u] = _e410.z;
    let _e417 = wired_advanced_fog_enabled_u0028_();
    if _e417 {
        let _e418 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e418;
        let _e419 = base;
        let _e422 = unnamed.advancedFogColorDensity;
        let _e424 = fogAmount;
        let _e426 = mix(_e419.xyz, _e422.xyz, vec3(_e424));
        base[0u] = _e426.x;
        base[1u] = _e426.y;
        base[2u] = _e426.z;
    }
    if override_type_6_14 {
        let _e434 = base[3u];
        if (_e434 == 0f) {
            discard;
        }
    } else {
        if override_type_6_15 {
            let _e436 = base;
            let _e438 = base;
            if (dot(_e436.xyz, _e438.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e442 = base;
    out_color = _e442;
    param_60 = 1f;
    let _e443 = base;
    param_61 = _e443;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_60), (&param_61));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
