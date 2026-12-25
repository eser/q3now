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
    let _e115 = (*sceneColor)[0u];
    let _e117 = (*sceneColor)[1u];
    let _e119 = (*sceneColor)[2u];
    let _e124 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e115, max(_e117, _e119)), 0f, 1f), 0f, 0f, clamp(_e124, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e115 + 0.5f));
    let _e120 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e122 = fogType;
    let _e125 = fogType;
    return (((_e120 > 0.5f) && (_e122 >= 1i)) && (_e125 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e115 = wired_advanced_fog_enabled_u0028_();
    if !(_e115) {
        return 0f;
    }
    let _e118 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e118, 0.000001f));
    let _e123 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e123 + 0.5f));
    let _e126 = fogType_1;
    if (_e126 == 1i) {
        let _e130 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e130 <= 0f) {
            return 0f;
        }
        let _e132 = viewDepth;
        let _e135 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e132 / _e135), 0f, 1f);
    }
    let _e140 = unnamed.advancedFogColorDensity[3u];
    let _e142 = viewDepth;
    opticalDepth = (max(_e140, 0f) * _e142);
    let _e144 = fogType_1;
    if (_e144 == 2i) {
        let _e146 = opticalDepth;
        return clamp((1f - exp(-(_e146))), 0f, 1f);
    }
    let _e151 = opticalDepth;
    let _e152 = opticalDepth;
    return clamp((1f - exp(-((_e151 * _e152)))), 0f, 1f);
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

    let _e125 = (*hist)[1u];
    let _e126 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e125 * _e126) - 1f))));
    let _e133 = (*hist)[0u];
    raw = clamp(_e133, 0f, 1f);
    let _e135 = raw;
    let _e136 = raw;
    let _e140 = confidence;
    v = mix(1f, (_e135 * (0.35f + (0.65f * _e136))), _e140);
    let _e142 = (*tint);
    c = clamp(_e142, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e144 = c;
    let _e147 = v;
    let _e149 = c;
    let _e153 = v;
    let _e155 = c;
    let _e159 = v;
    bounce = (((((((((_e144 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e147) - (_e149 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e153) + (_e155 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e159);
    let _e161 = (*baked);
    light = dot(_e161, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e163 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e163)));
    let _e167 = weight;
    let _e169 = v;
    let _e171 = v;
    gain = (1f - (((0.72f * _e167) * _e169) * (1f - _e171)));
    let _e175 = gain;
    let _e176 = bounce;
    let _e177 = v;
    let _e180 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e176, vec3(_e177), vec3<f32>(1f, 1f, 1f)), vec3(_e180)) * _e175);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e115 = (*shell);
    filtered = (1f + ((_e115 - 1f) * 0.35f));
    let _e119 = (*opaque);
    let _e120 = filtered;
    let _e122 = (*opaque);
    let _e123 = filtered;
    return select(_e123, _e122, (_e119 < _e120));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_379_: bool;

    let _e118 = (*receiver);
    let _e119 = (*bias);
    z = (_e118 - _e119);
    let _e121 = (*modelDepth);
    let _e122 = z;
    let _e123 = (_e121 >= _e122);
    phi_379_ = _e123;
    if !(_e123) {
        let _e125 = (*worldDepth);
        let _e126 = (*modelDepth);
        let _e128 = (*worldDepth);
        let _e129 = z;
        phi_379_ = ((_e125 > _e126) && (_e128 < _e129));
    }
    let _e133 = phi_379_;
    if _e133 {
        return 1f;
    }
    let _e134 = (*receiver);
    let _e135 = (*modelDepth);
    gap = ((_e134 - _e135) * 8192f);
    let _e138 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e138)));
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

    let _e148 = (*receiver_1);
    let _e149 = (*bias_1);
    z_1 = (_e148 - _e149);
    let _e151 = (*d00_);
    let _e152 = (*d10_);
    let _e154 = (*d01_);
    let _e155 = (*d11_);
    let _e158 = z_1;
    if (min(min(_e151, _e152), min(_e154, _e155)) >= _e158) {
        return 1f;
    }
    let _e160 = (*worldDepth_1);
    param = _e160;
    let _e161 = (*d00_);
    param_1 = _e161;
    let _e162 = (*receiver_1);
    param_2 = _e162;
    let _e163 = (*bias_1);
    param_3 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e164;
    let _e165 = (*worldDepth_1);
    param_4 = _e165;
    let _e166 = (*d10_);
    param_5 = _e166;
    let _e167 = (*receiver_1);
    param_6 = _e167;
    let _e168 = (*bias_1);
    param_7 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e169;
    let _e170 = (*worldDepth_1);
    param_8 = _e170;
    let _e171 = (*d01_);
    param_9 = _e171;
    let _e172 = (*receiver_1);
    param_10 = _e172;
    let _e173 = (*bias_1);
    param_11 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e174;
    let _e175 = (*worldDepth_1);
    param_12 = _e175;
    let _e176 = (*d11_);
    param_13 = _e176;
    let _e177 = (*receiver_1);
    param_14 = _e177;
    let _e178 = (*bias_1);
    param_15 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e179;
    let _e180 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e180);
    let _e182 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e182);
    let _e184 = a;
    let _e185 = b;
    let _e186 = a;
    let _e188 = (*x);
    row0_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = c_1;
    let _e192 = d;
    let _e193 = c_1;
    let _e195 = (*x);
    row1_ = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = row0_;
    let _e199 = row1_;
    let _e200 = row0_;
    let _e202 = (*y);
    mean = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = a;
    let _e206 = a;
    let _e208 = b;
    let _e209 = b;
    let _e211 = a;
    let _e212 = a;
    let _e215 = (*x);
    sq0_ = ((_e205 * _e206) + (((_e208 * _e209) - (_e211 * _e212)) * _e215));
    let _e218 = c_1;
    let _e219 = c_1;
    let _e221 = d;
    let _e222 = d;
    let _e224 = c_1;
    let _e225 = c_1;
    let _e228 = (*x);
    sq1_ = ((_e218 * _e219) + (((_e221 * _e222) - (_e224 * _e225)) * _e228));
    let _e231 = sq0_;
    let _e232 = sq1_;
    let _e233 = sq0_;
    let _e235 = (*y);
    let _e238 = mean;
    let _e239 = mean;
    variance = ((_e231 + ((_e232 - _e233) * _e235)) - (_e238 * _e239));
    let _e242 = mean;
    let _e243 = variance;
    return (_e242 - (1.75f * _e243));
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

    let _e126 = (*q);
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*q);
    let _e134 = (_e133 + vec3<i32>(1i, 0i, 0i));
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*q);
    let _e142 = (_e141 + vec3<i32>(0i, 1i, 0i));
    let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
    let _e149 = (*q);
    let _e150 = (_e149 + vec3<i32>(1i, 1i, 0i));
    let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
    let _e157 = (*world);
    param_16 = _e157;
    param_17 = _e132.x;
    param_18 = _e140.x;
    param_19 = _e148.x;
    param_20 = _e156.x;
    let _e163 = (*f)[0u];
    param_21 = _e163;
    let _e165 = (*f)[1u];
    param_22 = _e165;
    let _e166 = (*z_2);
    param_23 = _e166;
    let _e167 = (*bias_2);
    param_24 = _e167;
    let _e168 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e168;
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
        let _e137 = c_2;
        if (_e137 < 3i) {
            let _e139 = c_2;
            let _e142 = unnamed.cascadeMVP[_e139];
            let _e143 = (*worldPos);
            p = (_e142 * vec4<f32>(_e143.x, _e143.y, _e143.z, 1f)).xyz;
            let _e151 = p[0u];
            let _e154 = p[1u];
            let _e157 = (max(abs(_e151), abs(_e154)) >= 0.99f);
            phi_631_ = _e157;
            if !(_e157) {
                let _e160 = p[2u];
                phi_631_ = (_e160 <= 0f);
            }
            let _e163 = phi_631_;
            phi_638_ = _e163;
            if !(_e163) {
                let _e166 = p[2u];
                phi_638_ = (_e166 >= 1f);
            }
            let _e169 = phi_638_;
            if _e169 {
                continue;
            }
            let _e170 = c_2;
            (*outCascade) = _e170;
            let _e171 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e171).y;
            let _e174 = p;
            let _e178 = edge;
            texel = ((_e174.xy + vec2(1f)) * (0.5f * f32(_e178)));
            let _e182 = texel;
            let _e183 = vec2<i32>(_e182);
            let _e184 = c_2;
            let _e187 = vec3<i32>(_e183.x, _e183.y, _e184);
            let _e193 = textureLoad(shadowMap, vec2<i32>(_e187.x, _e187.y), i32(_e187.z), 0i);
            world_1 = _e193.x;
            let _e195 = texel;
            let _e198 = vec2<i32>((_e195 - vec2(0.5f)));
            let _e199 = c_2;
            let _e203 = edge;
            q_1 = (vec3<i32>(_e198.x, _e198.y, _e199) + vec3<i32>(_e203, 0i, 0i));
            let _e206 = texel;
            f_1 = fract((_e206 - vec2(0.5f)));
            let _e210 = c_2;
            let _e211 = c_2;
            bias_3 = ((1.5f + (f32((_e210 * _e211)) * 2f)) / 8192f);
            let _e217 = q_1;
            param_25 = _e217;
            let _e218 = f_1;
            param_26 = _e218;
            let _e219 = world_1;
            param_27 = _e219;
            let _e221 = p[2u];
            param_28 = _e221;
            let _e222 = bias_3;
            param_29 = _e222;
            let _e223 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e223;
            let _e226 = unnamed.cascadeSplits[3u];
            if (_e226 <= 0f) {
                let _e228 = opaque_1;
                return _e228;
            }
            let _e229 = q_1;
            let _e230 = edge;
            param_30 = (_e229 + vec3<i32>(_e230, 0i, 0i));
            let _e233 = f_1;
            param_31 = _e233;
            let _e234 = world_1;
            param_32 = _e234;
            let _e236 = p[2u];
            param_33 = _e236;
            let _e237 = bias_3;
            param_34 = _e237;
            let _e238 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e238;
            let _e239 = opaque_1;
            param_35 = _e239;
            let _e240 = shell_1;
            param_36 = _e240;
            let _e241 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e241;
        } else {
            break;
        }
        continuing {
            let _e242 = c_2;
            c_2 = (_e242 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e118 = (*rgb);
    let _e119 = shadowData_1;
    param_37 = _e119.xyz;
    let _e122 = shadowData_1[3u];
    param_38 = _e122;
    let _e123 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e124 = param_39;
    ignoredCascade = _e124;
    return (_e118 * _e123);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e113 = (*staticLighting);
    return (_e113 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e118 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e118) {
        let _e120 = (*rgb_1);
        return _e120;
    }
    if override_type_6_ {
        let _e121 = (*rgb_1);
        param_41 = _e121;
        let _e122 = frag_tex_coord0_1;
        param_42 = _e122;
        let _e123 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e123;
    }
    if override_type_6_1 {
        let _e124 = (*rgb_1);
        param_43 = _e124;
        let _e125 = frag_tex_coord1_1;
        param_44 = _e125;
        let _e126 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e126;
    }
    let _e127 = (*rgb_1);
    return _e127;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e115 = (*rgb_2);
    let _e118 = unnamed.worldLightParams[0u];
    boosted = (_e115 * _e118);
    let _e121 = boosted[0u];
    let _e123 = boosted[1u];
    let _e125 = boosted[2u];
    peak = max(_e121, max(_e123, _e125));
    let _e128 = peak;
    if (_e128 > 1f) {
        let _e130 = peak;
        let _e131 = boosted;
        boosted = (_e131 / vec3(_e130));
    }
    let _e134 = boosted;
    return _e134;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e116 = (*c_3);
    (*c_3) = max(_e116, vec3<f32>(0f, 0f, 0f));
    let _e118 = (*c_3);
    cutoff = (_e118 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e120 = (*c_3);
    lo = (_e120 / vec3(12.92f));
    let _e123 = (*c_3);
    hi = pow(((_e123 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e128 = hi;
    let _e129 = lo;
    let _e130 = cutoff;
    return mix(_e128, _e129, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e130));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e118 = (*role);
    let _e120 = (*role);
    let _e125 = unnamed.packed_indices[(_e118 / 4u)][(_e120 % 4u)];
    let _e128 = (*role);
    let _e130 = (*role);
    let _e135 = unnamed.packed_indices[(_e128 / 4u)][(_e130 % 4u)];
    let _e140 = (*uv);
    let _e141 = textureSample(wired_bindless_images[(_e125 & 4095u)], wired_bindless_samplers[((_e135 >> bitcast<u32>(12i)) & 255u)], _e140);
    c_4 = _e141;
    let _e142 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e142))) == 0i) {
        let _e147 = c_4;
        param_45 = _e147.xyz;
        let _e149 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e149.x;
        c_4[1u] = _e149.y;
        c_4[2u] = _e149.z;
    }
    let _e156 = (*slot);
    if (lightmap_slot == (_e156 + 1i)) {
        let _e159 = c_4;
        param_46 = _e159.xyz;
        let _e161 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e161.x;
        c_4[1u] = _e161.y;
        c_4[2u] = _e161.z;
    }
    let _e168 = c_4;
    return _e168;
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
    var param_59: f32;
    var param_60: vec4<f32>;
    var phi_989_: bool;
    var phi_1063_: bool;

    let _e140 = frag_color0In_1;
    param_47 = _e140.xyz;
    let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_47));
    let _e144 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e142.x, _e142.y, _e142.z, _e144);
    param_48 = 0u;
    let _e149 = frag_tex_coord0_1;
    param_49 = _e149;
    param_50 = 0i;
    let _e150 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_48), (&param_49), (&param_50));
    sampledColor0_ = _e150;
    param_51 = 1u;
    let _e151 = frag_tex_coord1_1;
    param_52 = _e151;
    param_53 = 1i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor1_ = _e152;
    let _e153 = sampledColor0_;
    let _e154 = frag_color0_;
    color0_ = (_e153 * _e154);
    if override_type_6_2 {
        let _e156 = sampledColor1_;
        color1_ = _e156;
        let _e157 = color0_;
        let _e159 = color1_;
        let _e161 = (_e157.xyz + _e159.xyz);
        let _e163 = color0_[3u];
        let _e165 = color1_[3u];
        base = vec4<f32>(_e161.x, _e161.y, _e161.z, (_e163 * _e165));
    } else {
        if override_type_6_3 {
            let _e171 = sampledColor1_;
            let _e172 = frag_color0_;
            color1_1 = (_e171 * _e172);
            let _e174 = color0_;
            let _e176 = color1_1;
            let _e178 = (_e174.xyz + _e176.xyz);
            let _e180 = color0_[3u];
            let _e182 = color1_1[3u];
            base = vec4<f32>(_e178.x, _e178.y, _e178.z, (_e180 * _e182));
        } else {
            let _e188 = sampledColor1_;
            color1_2 = _e188;
            let _e189 = color0_;
            let _e191 = color1_2;
            let _e193 = (_e189.xyz * _e191.xyz);
            base[0u] = _e193.x;
            base[1u] = _e193.y;
            base[2u] = _e193.z;
            let _e201 = color0_[3u];
            let _e203 = color1_2[3u];
            base[3u] = (_e201 * _e203);
        }
    }
    let _e206 = base;
    param_54 = _e206.xyz;
    let _e208 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_54));
    base[0u] = _e208.x;
    base[1u] = _e208.y;
    base[2u] = _e208.z;
    phi_989_ = override_type_6_4;
    if override_type_6_4 {
        let _e216 = unnamed.worldLightParams;
        phi_989_ = any((_e216.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e221 = phi_989_;
    if _e221 {
        let _e224 = unnamed.worldLightParams[1u];
        wetness = clamp(_e224, 0f, 1f);
        let _e228 = unnamed.worldLightParams[2u];
        frost = clamp(_e228, 0f, 1f);
        let _e230 = base;
        luminance = dot(_e230.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e233 = wetness;
        let _e235 = base;
        let _e237 = (_e235.xyz * mix(1f, 0.82f, _e233));
        base[0u] = _e237.x;
        base[1u] = _e237.y;
        base[2u] = _e237.z;
        let _e244 = base;
        let _e246 = luminance;
        let _e248 = luminance;
        let _e250 = luminance;
        let _e252 = frost;
        let _e255 = mix(_e244.xyz, vec3<f32>((_e246 * 0.88f), (_e248 * 0.94f), _e250), vec3((_e252 * 0.55f)));
        base[0u] = _e255.x;
        base[1u] = _e255.y;
        base[2u] = _e255.z;
    }
    let _e264 = unnamed.materialFactors[0u];
    if (_e264 >= 0f) {
        let _e267 = unnamed.materialBaseColor;
        let _e268 = base;
        base = (_e268 * _e267);
    }
    let _e273 = unnamed.packed_indices[2i][3u];
    let _e275 = ((_e273 != 0u) && override_type_6_5);
    phi_1063_ = _e275;
    if _e275 {
        let _e276 = textureDimensions(gtaoMap, 0i);
        phi_1063_ = (vec2<i32>(_e276).x > 8i);
    }
    let _e281 = phi_1063_;
    if _e281 {
        let _e282 = sampledColor0_;
        tint_1 = _e282.xyz;
        if override_type_6_6 {
            let _e284 = sampledColor1_;
            tint_1 = _e284.xyz;
        }
        let _e286 = sampledColor0_;
        baked_1 = _e286.xyz;
        if override_type_6_7 {
            let _e288 = sampledColor1_;
            baked_1 = _e288.xyz;
        }
        let _e290 = gl_FragCoord_1;
        let _e293 = textureLoad(gtaoMap, vec2<i32>(_e290.xy), 0i);
        let _e294 = tint_1;
        param_55 = _e294;
        let _e295 = baked_1;
        param_56 = _e295;
        param_57 = _e293.xy;
        let _e298 = gl_FragCoord_1[3u];
        param_58 = _e298;
        let _e299 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_55), (&param_56), (&param_57), (&param_58));
        let _e300 = base;
        let _e302 = (_e300.xyz * _e299);
        base[0u] = _e302.x;
        base[1u] = _e302.y;
        base[2u] = _e302.z;
    }
    let _e309 = color0_;
    let _e312 = unnamed.emissionRadiance;
    let _e315 = base;
    let _e317 = (_e315.xyz + (_e309.xyz * _e312.xyz));
    base[0u] = _e317.x;
    base[1u] = _e317.y;
    base[2u] = _e317.z;
    let _e324 = wired_advanced_fog_enabled_u0028_();
    if _e324 {
        let _e325 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e325;
        let _e326 = base;
        let _e329 = unnamed.advancedFogColorDensity;
        let _e331 = fogAmount;
        let _e333 = mix(_e326.xyz, _e329.xyz, vec3(_e331));
        base[0u] = _e333.x;
        base[1u] = _e333.y;
        base[2u] = _e333.z;
    }
    if override_type_6_8 {
        let _e341 = base[3u];
        if (_e341 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e343 = base;
            let _e345 = base;
            if (dot(_e343.xyz, _e345.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e349 = base;
    out_color = _e349;
    param_59 = 1f;
    let _e350 = base;
    param_60 = _e350;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_59), (&param_60));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
