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
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (lightmap_slot != 0i);
override override_type_6_6: bool = (lightmap_slot != 0i);
override override_type_6_7: bool = (lightmap_slot == 1i);
override override_type_6_8: bool = (lightmap_slot == 2i);
override override_type_6_9: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_10: bool = (discard_mode == 1i);
override override_type_6_11: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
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
    let _e118 = (*sceneColor)[0u];
    let _e120 = (*sceneColor)[1u];
    let _e122 = (*sceneColor)[2u];
    let _e127 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e118, max(_e120, _e122)), 0f, 1f), 0f, 0f, clamp(_e127, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e118 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e118 + 0.5f));
    let _e123 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e125 = fogType;
    let _e128 = fogType;
    return (((_e123 > 0.5f) && (_e125 >= 1i)) && (_e128 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e118 = wired_advanced_fog_enabled_u0028_();
    if !(_e118) {
        return 0f;
    }
    let _e121 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e121, 0.000001f));
    let _e126 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e126 + 0.5f));
    let _e129 = fogType_1;
    if (_e129 == 1i) {
        let _e133 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e133 <= 0f) {
            return 0f;
        }
        let _e135 = viewDepth;
        let _e138 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e135 / _e138), 0f, 1f);
    }
    let _e143 = unnamed.advancedFogColorDensity[3u];
    let _e145 = viewDepth;
    opticalDepth = (max(_e143, 0f) * _e145);
    let _e147 = fogType_1;
    if (_e147 == 2i) {
        let _e149 = opticalDepth;
        return clamp((1f - exp(-(_e149))), 0f, 1f);
    }
    let _e154 = opticalDepth;
    let _e155 = opticalDepth;
    return clamp((1f - exp(-((_e154 * _e155)))), 0f, 1f);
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

    let _e128 = (*hist)[1u];
    let _e129 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e128 * _e129) - 1f))));
    let _e136 = (*hist)[0u];
    raw = clamp(_e136, 0f, 1f);
    let _e138 = raw;
    let _e139 = raw;
    let _e143 = confidence;
    v = mix(1f, (_e138 * (0.35f + (0.65f * _e139))), _e143);
    let _e145 = (*tint);
    c = clamp(_e145, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e147 = c;
    let _e150 = v;
    let _e152 = c;
    let _e156 = v;
    let _e158 = c;
    let _e162 = v;
    bounce = (((((((((_e147 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e150) - (_e152 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e156) + (_e158 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e162);
    let _e164 = (*baked);
    light = dot(_e164, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e166 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e166)));
    let _e170 = weight;
    let _e172 = v;
    let _e174 = v;
    gain = (1f - (((0.72f * _e170) * _e172) * (1f - _e174)));
    let _e178 = gain;
    let _e179 = bounce;
    let _e180 = v;
    let _e183 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e179, vec3(_e180), vec3<f32>(1f, 1f, 1f)), vec3(_e183)) * _e178);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e118 = (*shell);
    filtered = (1f + ((_e118 - 1f) * 0.35f));
    let _e122 = (*opaque);
    let _e123 = filtered;
    let _e125 = (*opaque);
    let _e126 = filtered;
    return select(_e126, _e125, (_e122 < _e123));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_379_: bool;

    let _e121 = (*receiver);
    let _e122 = (*bias);
    z = (_e121 - _e122);
    let _e124 = (*modelDepth);
    let _e125 = z;
    let _e126 = (_e124 >= _e125);
    phi_379_ = _e126;
    if !(_e126) {
        let _e128 = (*worldDepth);
        let _e129 = (*modelDepth);
        let _e131 = (*worldDepth);
        let _e132 = z;
        phi_379_ = ((_e128 > _e129) && (_e131 < _e132));
    }
    let _e136 = phi_379_;
    if _e136 {
        return 1f;
    }
    let _e137 = (*receiver);
    let _e138 = (*modelDepth);
    gap = ((_e137 - _e138) * 8192f);
    let _e141 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e141)));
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

    let _e151 = (*receiver_1);
    let _e152 = (*bias_1);
    z_1 = (_e151 - _e152);
    let _e154 = (*d00_);
    let _e155 = (*d10_);
    let _e157 = (*d01_);
    let _e158 = (*d11_);
    let _e161 = z_1;
    if (min(min(_e154, _e155), min(_e157, _e158)) >= _e161) {
        return 1f;
    }
    let _e163 = (*worldDepth_1);
    param = _e163;
    let _e164 = (*d00_);
    param_1 = _e164;
    let _e165 = (*receiver_1);
    param_2 = _e165;
    let _e166 = (*bias_1);
    param_3 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e167;
    let _e168 = (*worldDepth_1);
    param_4 = _e168;
    let _e169 = (*d10_);
    param_5 = _e169;
    let _e170 = (*receiver_1);
    param_6 = _e170;
    let _e171 = (*bias_1);
    param_7 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e172;
    let _e173 = (*worldDepth_1);
    param_8 = _e173;
    let _e174 = (*d01_);
    param_9 = _e174;
    let _e175 = (*receiver_1);
    param_10 = _e175;
    let _e176 = (*bias_1);
    param_11 = _e176;
    let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e177;
    let _e178 = (*worldDepth_1);
    param_12 = _e178;
    let _e179 = (*d11_);
    param_13 = _e179;
    let _e180 = (*receiver_1);
    param_14 = _e180;
    let _e181 = (*bias_1);
    param_15 = _e181;
    let _e182 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e182;
    let _e183 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e183);
    let _e185 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e185);
    let _e187 = a;
    let _e188 = b;
    let _e189 = a;
    let _e191 = (*x);
    row0_ = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = c_1;
    let _e195 = d;
    let _e196 = c_1;
    let _e198 = (*x);
    row1_ = (_e194 + ((_e195 - _e196) * _e198));
    let _e201 = row0_;
    let _e202 = row1_;
    let _e203 = row0_;
    let _e205 = (*y);
    mean = (_e201 + ((_e202 - _e203) * _e205));
    let _e208 = a;
    let _e209 = a;
    let _e211 = b;
    let _e212 = b;
    let _e214 = a;
    let _e215 = a;
    let _e218 = (*x);
    sq0_ = ((_e208 * _e209) + (((_e211 * _e212) - (_e214 * _e215)) * _e218));
    let _e221 = c_1;
    let _e222 = c_1;
    let _e224 = d;
    let _e225 = d;
    let _e227 = c_1;
    let _e228 = c_1;
    let _e231 = (*x);
    sq1_ = ((_e221 * _e222) + (((_e224 * _e225) - (_e227 * _e228)) * _e231));
    let _e234 = sq0_;
    let _e235 = sq1_;
    let _e236 = sq0_;
    let _e238 = (*y);
    let _e241 = mean;
    let _e242 = mean;
    variance = ((_e234 + ((_e235 - _e236) * _e238)) - (_e241 * _e242));
    let _e245 = mean;
    let _e246 = variance;
    return (_e245 - (1.75f * _e246));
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

    let _e129 = (*q);
    let _e135 = textureLoad(shadowMap, vec2<i32>(_e129.x, _e129.y), i32(_e129.z), 0i);
    let _e136 = (*q);
    let _e137 = (_e136 + vec3<i32>(1i, 0i, 0i));
    let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
    let _e144 = (*q);
    let _e145 = (_e144 + vec3<i32>(0i, 1i, 0i));
    let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
    let _e152 = (*q);
    let _e153 = (_e152 + vec3<i32>(1i, 1i, 0i));
    let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
    let _e160 = (*world);
    param_16 = _e160;
    param_17 = _e135.x;
    param_18 = _e143.x;
    param_19 = _e151.x;
    param_20 = _e159.x;
    let _e166 = (*f)[0u];
    param_21 = _e166;
    let _e168 = (*f)[1u];
    param_22 = _e168;
    let _e169 = (*z_2);
    param_23 = _e169;
    let _e170 = (*bias_2);
    param_24 = _e170;
    let _e171 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e171;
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
        let _e140 = c_2;
        if (_e140 < 3i) {
            let _e142 = c_2;
            let _e145 = unnamed.cascadeMVP[_e142];
            let _e146 = (*worldPos);
            p = (_e145 * vec4<f32>(_e146.x, _e146.y, _e146.z, 1f)).xyz;
            let _e154 = p[0u];
            let _e157 = p[1u];
            let _e160 = (max(abs(_e154), abs(_e157)) >= 0.99f);
            phi_631_ = _e160;
            if !(_e160) {
                let _e163 = p[2u];
                phi_631_ = (_e163 <= 0f);
            }
            let _e166 = phi_631_;
            phi_638_ = _e166;
            if !(_e166) {
                let _e169 = p[2u];
                phi_638_ = (_e169 >= 1f);
            }
            let _e172 = phi_638_;
            if _e172 {
                continue;
            }
            let _e173 = c_2;
            (*outCascade) = _e173;
            let _e174 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e174).y;
            let _e177 = p;
            let _e181 = edge;
            texel = ((_e177.xy + vec2(1f)) * (0.5f * f32(_e181)));
            let _e185 = texel;
            let _e186 = vec2<i32>(_e185);
            let _e187 = c_2;
            let _e190 = vec3<i32>(_e186.x, _e186.y, _e187);
            let _e196 = textureLoad(shadowMap, vec2<i32>(_e190.x, _e190.y), i32(_e190.z), 0i);
            world_1 = _e196.x;
            let _e198 = texel;
            let _e201 = vec2<i32>((_e198 - vec2(0.5f)));
            let _e202 = c_2;
            let _e206 = edge;
            q_1 = (vec3<i32>(_e201.x, _e201.y, _e202) + vec3<i32>(_e206, 0i, 0i));
            let _e209 = texel;
            f_1 = fract((_e209 - vec2(0.5f)));
            let _e213 = c_2;
            let _e214 = c_2;
            bias_3 = ((1.5f + (f32((_e213 * _e214)) * 2f)) / 8192f);
            let _e220 = q_1;
            param_25 = _e220;
            let _e221 = f_1;
            param_26 = _e221;
            let _e222 = world_1;
            param_27 = _e222;
            let _e224 = p[2u];
            param_28 = _e224;
            let _e225 = bias_3;
            param_29 = _e225;
            let _e226 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e226;
            let _e229 = unnamed.cascadeSplits[3u];
            if (_e229 <= 0f) {
                let _e231 = opaque_1;
                return _e231;
            }
            let _e232 = q_1;
            let _e233 = edge;
            param_30 = (_e232 + vec3<i32>(_e233, 0i, 0i));
            let _e236 = f_1;
            param_31 = _e236;
            let _e237 = world_1;
            param_32 = _e237;
            let _e239 = p[2u];
            param_33 = _e239;
            let _e240 = bias_3;
            param_34 = _e240;
            let _e241 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e241;
            let _e242 = opaque_1;
            param_35 = _e242;
            let _e243 = shell_1;
            param_36 = _e243;
            let _e244 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e244;
        } else {
            break;
        }
        continuing {
            let _e245 = c_2;
            c_2 = (_e245 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e121 = (*rgb);
    let _e122 = shadowData_1;
    param_37 = _e122.xyz;
    let _e125 = shadowData_1[3u];
    param_38 = _e125;
    let _e126 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e127 = param_39;
    ignoredCascade = _e127;
    return (_e121 * _e126);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e116 = (*staticLighting);
    return (_e116 > 0i);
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
    let _e123 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e123) {
        let _e125 = (*rgb_1);
        return _e125;
    }
    if override_type_6_ {
        let _e126 = (*rgb_1);
        param_41 = _e126;
        let _e127 = frag_tex_coord0_1;
        param_42 = _e127;
        let _e128 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e128;
    }
    if override_type_6_1 {
        let _e129 = (*rgb_1);
        param_43 = _e129;
        let _e130 = frag_tex_coord1_1;
        param_44 = _e130;
        let _e131 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e131;
    }
    if override_type_6_2 {
        let _e132 = (*rgb_1);
        param_45 = _e132;
        let _e133 = frag_tex_coord2_1;
        param_46 = _e133;
        let _e134 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e134;
    }
    let _e135 = (*rgb_1);
    return _e135;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e118 = (*rgb_2);
    let _e121 = unnamed.worldLightParams[0u];
    boosted = (_e118 * _e121);
    let _e124 = boosted[0u];
    let _e126 = boosted[1u];
    let _e128 = boosted[2u];
    peak = max(_e124, max(_e126, _e128));
    let _e131 = peak;
    if (_e131 > 1f) {
        let _e133 = peak;
        let _e134 = boosted;
        boosted = (_e134 / vec3(_e133));
    }
    let _e137 = boosted;
    return _e137;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e119 = (*c_3);
    (*c_3) = max(_e119, vec3<f32>(0f, 0f, 0f));
    let _e121 = (*c_3);
    cutoff = (_e121 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e123 = (*c_3);
    lo = (_e123 / vec3(12.92f));
    let _e126 = (*c_3);
    hi = pow(((_e126 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e131 = hi;
    let _e132 = lo;
    let _e133 = cutoff;
    return mix(_e131, _e132, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e133));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e121 = (*role);
    let _e123 = (*role);
    let _e128 = unnamed.packed_indices[(_e121 / 4u)][(_e123 % 4u)];
    let _e131 = (*role);
    let _e133 = (*role);
    let _e138 = unnamed.packed_indices[(_e131 / 4u)][(_e133 % 4u)];
    let _e143 = (*uv);
    let _e144 = textureSample(wired_bindless_images[(_e128 & 4095u)], wired_bindless_samplers[((_e138 >> bitcast<u32>(12i)) & 255u)], _e143);
    c_4 = _e144;
    let _e145 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e145))) == 0i) {
        let _e150 = c_4;
        param_47 = _e150.xyz;
        let _e152 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e152.x;
        c_4[1u] = _e152.y;
        c_4[2u] = _e152.z;
    }
    let _e159 = (*slot);
    if (lightmap_slot == (_e159 + 1i)) {
        let _e162 = c_4;
        param_48 = _e162.xyz;
        let _e164 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e164.x;
        c_4[1u] = _e164.y;
        c_4[2u] = _e164.z;
    }
    let _e171 = c_4;
    return _e171;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_49: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_50: u32;
    var param_51: vec2<f32>;
    var param_52: i32;
    var sampledColor1_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var sampledColor2_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_59: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: vec3<f32>;
    var param_62: vec2<f32>;
    var param_63: f32;
    var fogAmount: f32;
    var param_64: f32;
    var param_65: vec4<f32>;
    var phi_1031_: bool;
    var phi_1105_: bool;

    let _e150 = frag_color0In_1;
    param_49 = _e150.xyz;
    let _e152 = sRGBToLinear_u0028_vf3_u003b((&param_49));
    let _e154 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e152.x, _e152.y, _e152.z, _e154);
    param_50 = 0u;
    let _e159 = frag_tex_coord0_1;
    param_51 = _e159;
    param_52 = 0i;
    let _e160 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor0_ = _e160;
    param_53 = 1u;
    let _e161 = frag_tex_coord1_1;
    param_54 = _e161;
    param_55 = 1i;
    let _e162 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor1_ = _e162;
    param_56 = 2u;
    let _e163 = frag_tex_coord2_1;
    param_57 = _e163;
    param_58 = 2i;
    let _e164 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor2_ = _e164;
    let _e165 = sampledColor0_;
    let _e166 = frag_color0_;
    color0_ = (_e165 * _e166);
    if override_type_6_3 {
        let _e168 = sampledColor1_;
        color1_ = _e168;
        let _e169 = sampledColor2_;
        color2_ = _e169;
        let _e170 = color0_;
        let _e172 = color1_;
        let _e175 = color2_;
        let _e177 = ((_e170.xyz + _e172.xyz) + _e175.xyz);
        let _e179 = color0_[3u];
        let _e181 = color1_[3u];
        let _e184 = color2_[3u];
        base = vec4<f32>(_e177.x, _e177.y, _e177.z, ((_e179 * _e181) * _e184));
    } else {
        if override_type_6_4 {
            let _e190 = sampledColor1_;
            let _e191 = frag_color0_;
            color1_1 = (_e190 * _e191);
            let _e193 = sampledColor2_;
            let _e194 = frag_color0_;
            color2_1 = (_e193 * _e194);
            let _e196 = color0_;
            let _e198 = color1_1;
            let _e201 = color2_1;
            let _e203 = ((_e196.xyz + _e198.xyz) + _e201.xyz);
            let _e205 = color0_[3u];
            let _e207 = color1_1[3u];
            let _e210 = color2_1[3u];
            base = vec4<f32>(_e203.x, _e203.y, _e203.z, ((_e205 * _e207) * _e210));
        } else {
            let _e216 = sampledColor1_;
            color1_2 = _e216;
            let _e217 = sampledColor2_;
            color2_2 = _e217;
            let _e218 = color0_;
            let _e220 = color1_2;
            let _e223 = color2_2;
            let _e225 = ((_e218.xyz * _e220.xyz) * _e223.xyz);
            base[0u] = _e225.x;
            base[1u] = _e225.y;
            base[2u] = _e225.z;
            let _e233 = color0_[3u];
            let _e235 = color1_2[3u];
            let _e238 = color2_2[3u];
            base[3u] = ((_e233 * _e235) * _e238);
        }
    }
    let _e241 = base;
    param_59 = _e241.xyz;
    let _e243 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_59));
    base[0u] = _e243.x;
    base[1u] = _e243.y;
    base[2u] = _e243.z;
    phi_1031_ = override_type_6_5;
    if override_type_6_5 {
        let _e251 = unnamed.worldLightParams;
        phi_1031_ = any((_e251.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e256 = phi_1031_;
    if _e256 {
        let _e259 = unnamed.worldLightParams[1u];
        wetness = clamp(_e259, 0f, 1f);
        let _e263 = unnamed.worldLightParams[2u];
        frost = clamp(_e263, 0f, 1f);
        let _e265 = base;
        luminance = dot(_e265.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e268 = wetness;
        let _e270 = base;
        let _e272 = (_e270.xyz * mix(1f, 0.82f, _e268));
        base[0u] = _e272.x;
        base[1u] = _e272.y;
        base[2u] = _e272.z;
        let _e279 = base;
        let _e281 = luminance;
        let _e283 = luminance;
        let _e285 = luminance;
        let _e287 = frost;
        let _e290 = mix(_e279.xyz, vec3<f32>((_e281 * 0.88f), (_e283 * 0.94f), _e285), vec3((_e287 * 0.55f)));
        base[0u] = _e290.x;
        base[1u] = _e290.y;
        base[2u] = _e290.z;
    }
    let _e299 = unnamed.materialFactors[0u];
    if (_e299 >= 0f) {
        let _e302 = unnamed.materialBaseColor;
        let _e303 = base;
        base = (_e303 * _e302);
    }
    let _e308 = unnamed.packed_indices[2i][3u];
    let _e310 = ((_e308 != 0u) && override_type_6_6);
    phi_1105_ = _e310;
    if _e310 {
        let _e311 = textureDimensions(gtaoMap, 0i);
        phi_1105_ = (vec2<i32>(_e311).x > 8i);
    }
    let _e316 = phi_1105_;
    if _e316 {
        let _e317 = sampledColor0_;
        tint_1 = _e317.xyz;
        if override_type_6_7 {
            let _e319 = sampledColor1_;
            tint_1 = _e319.xyz;
        }
        let _e321 = sampledColor0_;
        baked_1 = _e321.xyz;
        if override_type_6_8 {
            let _e323 = sampledColor1_;
            baked_1 = _e323.xyz;
        }
        if override_type_6_9 {
            let _e325 = sampledColor2_;
            baked_1 = _e325.xyz;
        }
        let _e327 = gl_FragCoord_1;
        let _e330 = textureLoad(gtaoMap, vec2<i32>(_e327.xy), 0i);
        let _e331 = tint_1;
        param_60 = _e331;
        let _e332 = baked_1;
        param_61 = _e332;
        param_62 = _e330.xy;
        let _e335 = gl_FragCoord_1[3u];
        param_63 = _e335;
        let _e336 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_60), (&param_61), (&param_62), (&param_63));
        let _e337 = base;
        let _e339 = (_e337.xyz * _e336);
        base[0u] = _e339.x;
        base[1u] = _e339.y;
        base[2u] = _e339.z;
    }
    let _e346 = color0_;
    let _e349 = unnamed.emissionRadiance;
    let _e352 = base;
    let _e354 = (_e352.xyz + (_e346.xyz * _e349.xyz));
    base[0u] = _e354.x;
    base[1u] = _e354.y;
    base[2u] = _e354.z;
    let _e361 = wired_advanced_fog_enabled_u0028_();
    if _e361 {
        let _e362 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e362;
        let _e363 = base;
        let _e366 = unnamed.advancedFogColorDensity;
        let _e368 = fogAmount;
        let _e370 = mix(_e363.xyz, _e366.xyz, vec3(_e368));
        base[0u] = _e370.x;
        base[1u] = _e370.y;
        base[2u] = _e370.z;
    }
    if override_type_6_10 {
        let _e378 = base[3u];
        if (_e378 == 0f) {
            discard;
        }
    } else {
        if override_type_6_11 {
            let _e380 = base;
            let _e382 = base;
            if (dot(_e380.xyz, _e382.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e386 = base;
    out_color = _e386;
    param_64 = 1f;
    let _e387 = base;
    param_65 = _e387;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_64), (&param_65));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
