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
    let _e114 = (*sceneColor)[0u];
    let _e116 = (*sceneColor)[1u];
    let _e118 = (*sceneColor)[2u];
    let _e123 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e114, max(_e116, _e118)), 0f, 1f), 0f, 0f, clamp(_e123, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e114 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e114 + 0.5f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e121 = fogType;
    let _e124 = fogType;
    return (((_e119 > 0.5f) && (_e121 >= 1i)) && (_e124 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e114 = wired_advanced_fog_enabled_u0028_();
    if !(_e114) {
        return 0f;
    }
    let _e117 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e117, 0.000001f));
    let _e122 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e122 + 0.5f));
    let _e125 = fogType_1;
    if (_e125 == 1i) {
        let _e129 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e129 <= 0f) {
            return 0f;
        }
        let _e131 = viewDepth;
        let _e134 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e131 / _e134), 0f, 1f);
    }
    let _e139 = unnamed.advancedFogColorDensity[3u];
    let _e141 = viewDepth;
    opticalDepth = (max(_e139, 0f) * _e141);
    let _e143 = fogType_1;
    if (_e143 == 2i) {
        let _e145 = opticalDepth;
        return clamp((1f - exp(-(_e145))), 0f, 1f);
    }
    let _e150 = opticalDepth;
    let _e151 = opticalDepth;
    return clamp((1f - exp(-((_e150 * _e151)))), 0f, 1f);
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

    let _e124 = (*hist)[1u];
    let _e125 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e124 * _e125) - 1f))));
    let _e132 = (*hist)[0u];
    raw = clamp(_e132, 0f, 1f);
    let _e134 = raw;
    let _e135 = raw;
    let _e139 = confidence;
    v = mix(1f, (_e134 * (0.35f + (0.65f * _e135))), _e139);
    let _e141 = (*tint);
    c = clamp(_e141, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e143 = c;
    let _e146 = v;
    let _e148 = c;
    let _e152 = v;
    let _e154 = c;
    let _e158 = v;
    bounce = (((((((((_e143 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e146) - (_e148 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e152) + (_e154 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e158);
    let _e160 = (*baked);
    light = dot(_e160, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e162 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e162)));
    let _e166 = weight;
    let _e168 = v;
    let _e170 = v;
    gain = (1f - (((0.72f * _e166) * _e168) * (1f - _e170)));
    let _e174 = gain;
    let _e175 = bounce;
    let _e176 = v;
    let _e179 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e175, vec3(_e176), vec3<f32>(1f, 1f, 1f)), vec3(_e179)) * _e174);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e114 = (*shell);
    filtered = (1f + ((_e114 - 1f) * 0.35f));
    let _e118 = (*opaque);
    let _e119 = filtered;
    let _e121 = (*opaque);
    let _e122 = filtered;
    return select(_e122, _e121, (_e118 < _e119));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_379_: bool;

    let _e117 = (*receiver);
    let _e118 = (*bias);
    z = (_e117 - _e118);
    let _e120 = (*modelDepth);
    let _e121 = z;
    let _e122 = (_e120 >= _e121);
    phi_379_ = _e122;
    if !(_e122) {
        let _e124 = (*worldDepth);
        let _e125 = (*modelDepth);
        let _e127 = (*worldDepth);
        let _e128 = z;
        phi_379_ = ((_e124 > _e125) && (_e127 < _e128));
    }
    let _e132 = phi_379_;
    if _e132 {
        return 1f;
    }
    let _e133 = (*receiver);
    let _e134 = (*modelDepth);
    gap = ((_e133 - _e134) * 8192f);
    let _e137 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e137)));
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

    let _e147 = (*receiver_1);
    let _e148 = (*bias_1);
    z_1 = (_e147 - _e148);
    let _e150 = (*d00_);
    let _e151 = (*d10_);
    let _e153 = (*d01_);
    let _e154 = (*d11_);
    let _e157 = z_1;
    if (min(min(_e150, _e151), min(_e153, _e154)) >= _e157) {
        return 1f;
    }
    let _e159 = (*worldDepth_1);
    param = _e159;
    let _e160 = (*d00_);
    param_1 = _e160;
    let _e161 = (*receiver_1);
    param_2 = _e161;
    let _e162 = (*bias_1);
    param_3 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e163;
    let _e164 = (*worldDepth_1);
    param_4 = _e164;
    let _e165 = (*d10_);
    param_5 = _e165;
    let _e166 = (*receiver_1);
    param_6 = _e166;
    let _e167 = (*bias_1);
    param_7 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e168;
    let _e169 = (*worldDepth_1);
    param_8 = _e169;
    let _e170 = (*d01_);
    param_9 = _e170;
    let _e171 = (*receiver_1);
    param_10 = _e171;
    let _e172 = (*bias_1);
    param_11 = _e172;
    let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e173;
    let _e174 = (*worldDepth_1);
    param_12 = _e174;
    let _e175 = (*d11_);
    param_13 = _e175;
    let _e176 = (*receiver_1);
    param_14 = _e176;
    let _e177 = (*bias_1);
    param_15 = _e177;
    let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e178;
    let _e179 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e179);
    let _e181 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e181);
    let _e183 = a;
    let _e184 = b;
    let _e185 = a;
    let _e187 = (*x);
    row0_ = (_e183 + ((_e184 - _e185) * _e187));
    let _e190 = c_1;
    let _e191 = d;
    let _e192 = c_1;
    let _e194 = (*x);
    row1_ = (_e190 + ((_e191 - _e192) * _e194));
    let _e197 = row0_;
    let _e198 = row1_;
    let _e199 = row0_;
    let _e201 = (*y);
    mean = (_e197 + ((_e198 - _e199) * _e201));
    let _e204 = a;
    let _e205 = a;
    let _e207 = b;
    let _e208 = b;
    let _e210 = a;
    let _e211 = a;
    let _e214 = (*x);
    sq0_ = ((_e204 * _e205) + (((_e207 * _e208) - (_e210 * _e211)) * _e214));
    let _e217 = c_1;
    let _e218 = c_1;
    let _e220 = d;
    let _e221 = d;
    let _e223 = c_1;
    let _e224 = c_1;
    let _e227 = (*x);
    sq1_ = ((_e217 * _e218) + (((_e220 * _e221) - (_e223 * _e224)) * _e227));
    let _e230 = sq0_;
    let _e231 = sq1_;
    let _e232 = sq0_;
    let _e234 = (*y);
    let _e237 = mean;
    let _e238 = mean;
    variance = ((_e230 + ((_e231 - _e232) * _e234)) - (_e237 * _e238));
    let _e241 = mean;
    let _e242 = variance;
    return (_e241 - (1.75f * _e242));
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

    let _e125 = (*q);
    let _e131 = textureLoad(shadowMap, vec2<i32>(_e125.x, _e125.y), i32(_e125.z), 0i);
    let _e132 = (*q);
    let _e133 = (_e132 + vec3<i32>(1i, 0i, 0i));
    let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
    let _e140 = (*q);
    let _e141 = (_e140 + vec3<i32>(0i, 1i, 0i));
    let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
    let _e148 = (*q);
    let _e149 = (_e148 + vec3<i32>(1i, 1i, 0i));
    let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
    let _e156 = (*world);
    param_16 = _e156;
    param_17 = _e131.x;
    param_18 = _e139.x;
    param_19 = _e147.x;
    param_20 = _e155.x;
    let _e162 = (*f)[0u];
    param_21 = _e162;
    let _e164 = (*f)[1u];
    param_22 = _e164;
    let _e165 = (*z_2);
    param_23 = _e165;
    let _e166 = (*bias_2);
    param_24 = _e166;
    let _e167 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e167;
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
        let _e136 = c_2;
        if (_e136 < 3i) {
            let _e138 = c_2;
            let _e141 = unnamed.cascadeMVP[_e138];
            let _e142 = (*worldPos);
            p = (_e141 * vec4<f32>(_e142.x, _e142.y, _e142.z, 1f)).xyz;
            let _e150 = p[0u];
            let _e153 = p[1u];
            let _e156 = (max(abs(_e150), abs(_e153)) >= 0.99f);
            phi_631_ = _e156;
            if !(_e156) {
                let _e159 = p[2u];
                phi_631_ = (_e159 <= 0f);
            }
            let _e162 = phi_631_;
            phi_638_ = _e162;
            if !(_e162) {
                let _e165 = p[2u];
                phi_638_ = (_e165 >= 1f);
            }
            let _e168 = phi_638_;
            if _e168 {
                continue;
            }
            let _e169 = c_2;
            (*outCascade) = _e169;
            let _e170 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e170).y;
            let _e173 = p;
            let _e177 = edge;
            texel = ((_e173.xy + vec2(1f)) * (0.5f * f32(_e177)));
            let _e181 = texel;
            let _e182 = vec2<i32>(_e181);
            let _e183 = c_2;
            let _e186 = vec3<i32>(_e182.x, _e182.y, _e183);
            let _e192 = textureLoad(shadowMap, vec2<i32>(_e186.x, _e186.y), i32(_e186.z), 0i);
            world_1 = _e192.x;
            let _e194 = texel;
            let _e197 = vec2<i32>((_e194 - vec2(0.5f)));
            let _e198 = c_2;
            let _e202 = edge;
            q_1 = (vec3<i32>(_e197.x, _e197.y, _e198) + vec3<i32>(_e202, 0i, 0i));
            let _e205 = texel;
            f_1 = fract((_e205 - vec2(0.5f)));
            let _e209 = c_2;
            let _e210 = c_2;
            bias_3 = ((1.5f + (f32((_e209 * _e210)) * 2f)) / 8192f);
            let _e216 = q_1;
            param_25 = _e216;
            let _e217 = f_1;
            param_26 = _e217;
            let _e218 = world_1;
            param_27 = _e218;
            let _e220 = p[2u];
            param_28 = _e220;
            let _e221 = bias_3;
            param_29 = _e221;
            let _e222 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e222;
            let _e225 = unnamed.cascadeSplits[3u];
            if (_e225 <= 0f) {
                let _e227 = opaque_1;
                return _e227;
            }
            let _e228 = q_1;
            let _e229 = edge;
            param_30 = (_e228 + vec3<i32>(_e229, 0i, 0i));
            let _e232 = f_1;
            param_31 = _e232;
            let _e233 = world_1;
            param_32 = _e233;
            let _e235 = p[2u];
            param_33 = _e235;
            let _e236 = bias_3;
            param_34 = _e236;
            let _e237 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e237;
            let _e238 = opaque_1;
            param_35 = _e238;
            let _e239 = shell_1;
            param_36 = _e239;
            let _e240 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e240;
        } else {
            break;
        }
        continuing {
            let _e241 = c_2;
            c_2 = (_e241 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e117 = (*rgb);
    let _e118 = shadowData_1;
    param_37 = _e118.xyz;
    let _e121 = shadowData_1[3u];
    param_38 = _e121;
    let _e122 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e123 = param_39;
    ignoredCascade = _e123;
    return (_e117 * _e122);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e112 = (*staticLighting);
    return (_e112 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e117 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e117) {
        let _e119 = (*rgb_1);
        return _e119;
    }
    if override_type_6_ {
        let _e120 = (*rgb_1);
        param_41 = _e120;
        let _e121 = frag_tex_coord0_1;
        param_42 = _e121;
        let _e122 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e122;
    }
    if override_type_6_1 {
        let _e123 = (*rgb_1);
        param_43 = _e123;
        let _e124 = frag_tex_coord1_1;
        param_44 = _e124;
        let _e125 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e125;
    }
    let _e126 = (*rgb_1);
    return _e126;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e114 = (*rgb_2);
    let _e117 = unnamed.worldLightParams[0u];
    boosted = (_e114 * _e117);
    let _e120 = boosted[0u];
    let _e122 = boosted[1u];
    let _e124 = boosted[2u];
    peak = max(_e120, max(_e122, _e124));
    let _e127 = peak;
    if (_e127 > 1f) {
        let _e129 = peak;
        let _e130 = boosted;
        boosted = (_e130 / vec3(_e129));
    }
    let _e133 = boosted;
    return _e133;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e115 = (*c_3);
    (*c_3) = max(_e115, vec3<f32>(0f, 0f, 0f));
    let _e117 = (*c_3);
    cutoff = (_e117 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e119 = (*c_3);
    lo = (_e119 / vec3(12.92f));
    let _e122 = (*c_3);
    hi = pow(((_e122 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e127 = hi;
    let _e128 = lo;
    let _e129 = cutoff;
    return mix(_e127, _e128, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e129));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e117 = (*role);
    let _e119 = (*role);
    let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
    let _e127 = (*role);
    let _e129 = (*role);
    let _e134 = unnamed.packed_indices[(_e127 / 4u)][(_e129 % 4u)];
    let _e139 = (*uv);
    let _e140 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e134 >> bitcast<u32>(12i)) & 255u)], _e139);
    c_4 = _e140;
    let _e141 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e141))) == 0i) {
        let _e146 = c_4;
        param_45 = _e146.xyz;
        let _e148 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e148.x;
        c_4[1u] = _e148.y;
        c_4[2u] = _e148.z;
    }
    let _e155 = (*slot);
    if (lightmap_slot == (_e155 + 1i)) {
        let _e158 = c_4;
        param_46 = _e158.xyz;
        let _e160 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e160.x;
        c_4[1u] = _e160.y;
        c_4[2u] = _e160.z;
    }
    let _e167 = c_4;
    return _e167;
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
    var phi_973_: bool;
    var phi_1047_: bool;

    param_47 = 0u;
    let _e137 = frag_tex_coord0_1;
    param_48 = _e137;
    param_49 = 0i;
    let _e138 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e138;
    param_50 = 1u;
    let _e139 = frag_tex_coord1_1;
    param_51 = _e139;
    param_52 = 1i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor1_ = _e140;
    let _e141 = sampledColor0_;
    color0_ = _e141;
    if override_type_6_2 {
        let _e142 = sampledColor1_;
        color1_ = _e142;
        let _e143 = color0_;
        let _e145 = color1_;
        let _e147 = (_e143.xyz + _e145.xyz);
        let _e149 = color0_[3u];
        let _e151 = color1_[3u];
        base = vec4<f32>(_e147.x, _e147.y, _e147.z, (_e149 * _e151));
    } else {
        if override_type_6_3 {
            let _e157 = sampledColor1_;
            color1_1 = _e157;
            let _e158 = color0_;
            let _e160 = color1_1;
            let _e162 = (_e158.xyz + _e160.xyz);
            let _e164 = color0_[3u];
            let _e166 = color1_1[3u];
            base = vec4<f32>(_e162.x, _e162.y, _e162.z, (_e164 * _e166));
        } else {
            let _e172 = sampledColor1_;
            color1_2 = _e172;
            let _e173 = color0_;
            let _e175 = color1_2;
            let _e177 = (_e173.xyz * _e175.xyz);
            base[0u] = _e177.x;
            base[1u] = _e177.y;
            base[2u] = _e177.z;
            let _e185 = color0_[3u];
            let _e187 = color1_2[3u];
            base[3u] = (_e185 * _e187);
        }
    }
    let _e190 = base;
    param_53 = _e190.xyz;
    let _e192 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_53));
    base[0u] = _e192.x;
    base[1u] = _e192.y;
    base[2u] = _e192.z;
    phi_973_ = override_type_6_4;
    if override_type_6_4 {
        let _e200 = unnamed.worldLightParams;
        phi_973_ = any((_e200.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e205 = phi_973_;
    if _e205 {
        let _e208 = unnamed.worldLightParams[1u];
        wetness = clamp(_e208, 0f, 1f);
        let _e212 = unnamed.worldLightParams[2u];
        frost = clamp(_e212, 0f, 1f);
        let _e214 = base;
        luminance = dot(_e214.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e217 = wetness;
        let _e219 = base;
        let _e221 = (_e219.xyz * mix(1f, 0.82f, _e217));
        base[0u] = _e221.x;
        base[1u] = _e221.y;
        base[2u] = _e221.z;
        let _e228 = base;
        let _e230 = luminance;
        let _e232 = luminance;
        let _e234 = luminance;
        let _e236 = frost;
        let _e239 = mix(_e228.xyz, vec3<f32>((_e230 * 0.88f), (_e232 * 0.94f), _e234), vec3((_e236 * 0.55f)));
        base[0u] = _e239.x;
        base[1u] = _e239.y;
        base[2u] = _e239.z;
    }
    let _e248 = unnamed.materialFactors[0u];
    if (_e248 >= 0f) {
        let _e251 = unnamed.materialBaseColor;
        let _e252 = base;
        base = (_e252 * _e251);
    }
    let _e257 = unnamed.packed_indices[2i][3u];
    let _e259 = ((_e257 != 0u) && override_type_6_5);
    phi_1047_ = _e259;
    if _e259 {
        let _e260 = textureDimensions(gtaoMap, 0i);
        phi_1047_ = (vec2<i32>(_e260).x > 8i);
    }
    let _e265 = phi_1047_;
    if _e265 {
        let _e266 = sampledColor0_;
        tint_1 = _e266.xyz;
        if override_type_6_6 {
            let _e268 = sampledColor1_;
            tint_1 = _e268.xyz;
        }
        let _e270 = sampledColor0_;
        baked_1 = _e270.xyz;
        if override_type_6_7 {
            let _e272 = sampledColor1_;
            baked_1 = _e272.xyz;
        }
        let _e274 = gl_FragCoord_1;
        let _e277 = textureLoad(gtaoMap, vec2<i32>(_e274.xy), 0i);
        let _e278 = tint_1;
        param_54 = _e278;
        let _e279 = baked_1;
        param_55 = _e279;
        param_56 = _e277.xy;
        let _e282 = gl_FragCoord_1[3u];
        param_57 = _e282;
        let _e283 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_54), (&param_55), (&param_56), (&param_57));
        let _e284 = base;
        let _e286 = (_e284.xyz * _e283);
        base[0u] = _e286.x;
        base[1u] = _e286.y;
        base[2u] = _e286.z;
    }
    let _e293 = color0_;
    let _e296 = unnamed.emissionRadiance;
    let _e299 = base;
    let _e301 = (_e299.xyz + (_e293.xyz * _e296.xyz));
    base[0u] = _e301.x;
    base[1u] = _e301.y;
    base[2u] = _e301.z;
    let _e308 = wired_advanced_fog_enabled_u0028_();
    if _e308 {
        let _e309 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e309;
        let _e310 = base;
        let _e313 = unnamed.advancedFogColorDensity;
        let _e315 = fogAmount;
        let _e317 = mix(_e310.xyz, _e313.xyz, vec3(_e315));
        base[0u] = _e317.x;
        base[1u] = _e317.y;
        base[2u] = _e317.z;
    }
    if override_type_6_8 {
        let _e325 = base[3u];
        if (_e325 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e327 = base;
            let _e329 = base;
            if (dot(_e327.xyz, _e329.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e333 = base;
    out_color = _e333;
    param_58 = 1f;
    let _e334 = base;
    param_59 = _e334;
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
