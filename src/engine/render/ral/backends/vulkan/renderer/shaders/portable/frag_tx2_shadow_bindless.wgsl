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
override override_type_3_5: bool = (lightmap_slot != 0i);
override override_type_3_6: bool = (lightmap_slot != 0i);
override override_type_3_7: bool = (lightmap_slot == 1i);
override override_type_3_8: bool = (lightmap_slot == 2i);
override override_type_3_9: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_10: bool = (discard_mode == 1i);
override override_type_3_11: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e111 + 0.5f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e118 = fogType;
    let _e121 = fogType;
    return (((_e116 > 0.5f) && (_e118 >= 1i)) && (_e121 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e111 = wired_advanced_fog_enabled_u0028_();
    if !(_e111) {
        return 0f;
    }
    let _e114 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e114, 0.000001f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e119 + 0.5f));
    let _e122 = fogType_1;
    if (_e122 == 1i) {
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e126 <= 0f) {
            return 0f;
        }
        let _e128 = viewDepth;
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e128 / _e131), 0f, 1f);
    }
    let _e136 = unnamed.advancedFogColorDensity[3u];
    let _e138 = viewDepth;
    opticalDepth = (max(_e136, 0f) * _e138);
    let _e140 = fogType_1;
    if (_e140 == 2i) {
        let _e142 = opticalDepth;
        return clamp((1f - exp(-(_e142))), 0f, 1f);
    }
    let _e147 = opticalDepth;
    let _e148 = opticalDepth;
    return clamp((1f - exp(-((_e147 * _e148)))), 0f, 1f);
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

    let _e121 = (*hist)[1u];
    let _e122 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e121 * _e122) - 1f))));
    let _e129 = (*hist)[0u];
    raw = clamp(_e129, 0f, 1f);
    let _e131 = raw;
    let _e132 = raw;
    let _e136 = confidence;
    v = mix(1f, (_e131 * (0.35f + (0.65f * _e132))), _e136);
    let _e138 = (*tint);
    c = clamp(_e138, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e140 = c;
    let _e143 = v;
    let _e145 = c;
    let _e149 = v;
    let _e151 = c;
    let _e155 = v;
    bounce = (((((((((_e140 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e143) - (_e145 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e149) + (_e151 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e155);
    let _e157 = (*baked);
    light = dot(_e157, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e159 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e159)));
    let _e163 = weight;
    let _e165 = v;
    let _e167 = v;
    gain = (1f - (((0.72f * _e163) * _e165) * (1f - _e167)));
    let _e171 = gain;
    let _e172 = bounce;
    let _e173 = v;
    let _e176 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e172, vec3(_e173), vec3<f32>(1f, 1f, 1f)), vec3(_e176)) * _e171);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e111 = (*shell);
    filtered = (1f + ((_e111 - 1f) * 0.35f));
    let _e115 = (*opaque);
    let _e116 = filtered;
    let _e118 = (*opaque);
    let _e119 = filtered;
    return select(_e119, _e118, (_e115 < _e116));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_355_: bool;

    let _e114 = (*receiver);
    let _e115 = (*bias);
    z = (_e114 - _e115);
    let _e117 = (*modelDepth);
    let _e118 = z;
    let _e119 = (_e117 >= _e118);
    phi_355_ = _e119;
    if !(_e119) {
        let _e121 = (*worldDepth);
        let _e122 = (*modelDepth);
        let _e124 = (*worldDepth);
        let _e125 = z;
        phi_355_ = ((_e121 > _e122) && (_e124 < _e125));
    }
    let _e129 = phi_355_;
    if _e129 {
        return 1f;
    }
    let _e130 = (*receiver);
    let _e131 = (*modelDepth);
    gap = ((_e130 - _e131) * 8192f);
    let _e134 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e134)));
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

    let _e144 = (*receiver_1);
    let _e145 = (*bias_1);
    z_1 = (_e144 - _e145);
    let _e147 = (*d00_);
    let _e148 = (*d10_);
    let _e150 = (*d01_);
    let _e151 = (*d11_);
    let _e154 = z_1;
    if (min(min(_e147, _e148), min(_e150, _e151)) >= _e154) {
        return 1f;
    }
    let _e156 = (*worldDepth_1);
    param = _e156;
    let _e157 = (*d00_);
    param_1 = _e157;
    let _e158 = (*receiver_1);
    param_2 = _e158;
    let _e159 = (*bias_1);
    param_3 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e160;
    let _e161 = (*worldDepth_1);
    param_4 = _e161;
    let _e162 = (*d10_);
    param_5 = _e162;
    let _e163 = (*receiver_1);
    param_6 = _e163;
    let _e164 = (*bias_1);
    param_7 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e165;
    let _e166 = (*worldDepth_1);
    param_8 = _e166;
    let _e167 = (*d01_);
    param_9 = _e167;
    let _e168 = (*receiver_1);
    param_10 = _e168;
    let _e169 = (*bias_1);
    param_11 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e170;
    let _e171 = (*worldDepth_1);
    param_12 = _e171;
    let _e172 = (*d11_);
    param_13 = _e172;
    let _e173 = (*receiver_1);
    param_14 = _e173;
    let _e174 = (*bias_1);
    param_15 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e175;
    let _e176 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e176);
    let _e178 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e178);
    let _e180 = a;
    let _e181 = b;
    let _e182 = a;
    let _e184 = (*x);
    row0_ = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = c_1;
    let _e188 = d;
    let _e189 = c_1;
    let _e191 = (*x);
    row1_ = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = row0_;
    let _e195 = row1_;
    let _e196 = row0_;
    let _e198 = (*y);
    mean = (_e194 + ((_e195 - _e196) * _e198));
    let _e201 = a;
    let _e202 = a;
    let _e204 = b;
    let _e205 = b;
    let _e207 = a;
    let _e208 = a;
    let _e211 = (*x);
    sq0_ = ((_e201 * _e202) + (((_e204 * _e205) - (_e207 * _e208)) * _e211));
    let _e214 = c_1;
    let _e215 = c_1;
    let _e217 = d;
    let _e218 = d;
    let _e220 = c_1;
    let _e221 = c_1;
    let _e224 = (*x);
    sq1_ = ((_e214 * _e215) + (((_e217 * _e218) - (_e220 * _e221)) * _e224));
    let _e227 = sq0_;
    let _e228 = sq1_;
    let _e229 = sq0_;
    let _e231 = (*y);
    let _e234 = mean;
    let _e235 = mean;
    variance = ((_e227 + ((_e228 - _e229) * _e231)) - (_e234 * _e235));
    let _e238 = mean;
    let _e239 = variance;
    return (_e238 - (1.75f * _e239));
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

    let _e122 = (*q);
    let _e128 = textureLoad(shadowMap, vec2<i32>(_e122.x, _e122.y), i32(_e122.z), 0i);
    let _e129 = (*q);
    let _e130 = (_e129 + vec3<i32>(1i, 0i, 0i));
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(0i, 1i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*q);
    let _e146 = (_e145 + vec3<i32>(1i, 1i, 0i));
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*world);
    param_16 = _e153;
    param_17 = _e128.x;
    param_18 = _e136.x;
    param_19 = _e144.x;
    param_20 = _e152.x;
    let _e159 = (*f)[0u];
    param_21 = _e159;
    let _e161 = (*f)[1u];
    param_22 = _e161;
    let _e162 = (*z_2);
    param_23 = _e162;
    let _e163 = (*bias_2);
    param_24 = _e163;
    let _e164 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e164;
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
        let _e133 = c_2;
        if (_e133 < 3i) {
            let _e135 = c_2;
            let _e138 = unnamed.cascadeMVP[_e135];
            let _e139 = (*worldPos);
            p = (_e138 * vec4<f32>(_e139.x, _e139.y, _e139.z, 1f)).xyz;
            let _e147 = p[0u];
            let _e150 = p[1u];
            let _e153 = (max(abs(_e147), abs(_e150)) >= 0.99f);
            phi_607_ = _e153;
            if !(_e153) {
                let _e156 = p[2u];
                phi_607_ = (_e156 <= 0f);
            }
            let _e159 = phi_607_;
            phi_614_ = _e159;
            if !(_e159) {
                let _e162 = p[2u];
                phi_614_ = (_e162 >= 1f);
            }
            let _e165 = phi_614_;
            if _e165 {
                continue;
            }
            let _e166 = c_2;
            (*outCascade) = _e166;
            let _e167 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e167).y;
            let _e170 = p;
            let _e174 = edge;
            texel = ((_e170.xy + vec2(1f)) * (0.5f * f32(_e174)));
            let _e178 = texel;
            let _e179 = vec2<i32>(_e178);
            let _e180 = c_2;
            let _e183 = vec3<i32>(_e179.x, _e179.y, _e180);
            let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
            world_1 = _e189.x;
            let _e191 = texel;
            let _e194 = vec2<i32>((_e191 - vec2(0.5f)));
            let _e195 = c_2;
            let _e199 = edge;
            q_1 = (vec3<i32>(_e194.x, _e194.y, _e195) + vec3<i32>(_e199, 0i, 0i));
            let _e202 = texel;
            f_1 = fract((_e202 - vec2(0.5f)));
            let _e206 = c_2;
            let _e207 = c_2;
            bias_3 = ((1.5f + (f32((_e206 * _e207)) * 2f)) / 8192f);
            let _e213 = q_1;
            param_25 = _e213;
            let _e214 = f_1;
            param_26 = _e214;
            let _e215 = world_1;
            param_27 = _e215;
            let _e217 = p[2u];
            param_28 = _e217;
            let _e218 = bias_3;
            param_29 = _e218;
            let _e219 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e219;
            let _e222 = unnamed.cascadeSplits[3u];
            if (_e222 <= 0f) {
                let _e224 = opaque_1;
                return _e224;
            }
            let _e225 = q_1;
            let _e226 = edge;
            param_30 = (_e225 + vec3<i32>(_e226, 0i, 0i));
            let _e229 = f_1;
            param_31 = _e229;
            let _e230 = world_1;
            param_32 = _e230;
            let _e232 = p[2u];
            param_33 = _e232;
            let _e233 = bias_3;
            param_34 = _e233;
            let _e234 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e234;
            let _e235 = opaque_1;
            param_35 = _e235;
            let _e236 = shell_1;
            param_36 = _e236;
            let _e237 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e237;
        } else {
            break;
        }
        continuing {
            let _e238 = c_2;
            c_2 = (_e238 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e114 = (*rgb);
    let _e115 = shadowData_1;
    param_37 = _e115.xyz;
    let _e118 = shadowData_1[3u];
    param_38 = _e118;
    let _e119 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e120 = param_39;
    ignoredCascade = _e120;
    return (_e114 * _e119);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e109 = (*staticLighting);
    return (_e109 > 0i);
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
    let _e116 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e116) {
        let _e118 = (*rgb_1);
        return _e118;
    }
    if override_type_3_ {
        let _e119 = (*rgb_1);
        param_41 = _e119;
        let _e120 = frag_tex_coord0_1;
        param_42 = _e120;
        let _e121 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e121;
    }
    if override_type_3_1 {
        let _e122 = (*rgb_1);
        param_43 = _e122;
        let _e123 = frag_tex_coord1_1;
        param_44 = _e123;
        let _e124 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e124;
    }
    if override_type_3_2 {
        let _e125 = (*rgb_1);
        param_45 = _e125;
        let _e126 = frag_tex_coord2_1;
        param_46 = _e126;
        let _e127 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e127;
    }
    let _e128 = (*rgb_1);
    return _e128;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e111 = (*rgb_2);
    let _e114 = unnamed.worldLightParams[0u];
    boosted = (_e111 * _e114);
    let _e117 = boosted[0u];
    let _e119 = boosted[1u];
    let _e121 = boosted[2u];
    peak = max(_e117, max(_e119, _e121));
    let _e124 = peak;
    if (_e124 > 1f) {
        let _e126 = peak;
        let _e127 = boosted;
        boosted = (_e127 / vec3(_e126));
    }
    let _e130 = boosted;
    return _e130;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e112 = (*c_3);
    (*c_3) = max(_e112, vec3<f32>(0f, 0f, 0f));
    let _e114 = (*c_3);
    cutoff = (_e114 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e116 = (*c_3);
    lo = (_e116 / vec3(12.92f));
    let _e119 = (*c_3);
    hi = pow(((_e119 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e124 = hi;
    let _e125 = lo;
    let _e126 = cutoff;
    return mix(_e124, _e125, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e126));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e124 = (*role);
    let _e126 = (*role);
    let _e131 = unnamed.packed_indices[(_e124 / 4u)][(_e126 % 4u)];
    let _e136 = (*uv);
    let _e137 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    c_4 = _e137;
    let _e138 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e138))) == 0i) {
        let _e143 = c_4;
        param_47 = _e143.xyz;
        let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e145.x;
        c_4[1u] = _e145.y;
        c_4[2u] = _e145.z;
    }
    let _e152 = (*slot);
    if (lightmap_slot == (_e152 + 1i)) {
        let _e155 = c_4;
        param_48 = _e155.xyz;
        let _e157 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e157.x;
        c_4[1u] = _e157.y;
        c_4[2u] = _e157.z;
    }
    let _e164 = c_4;
    return _e164;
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
    var phi_1007_: bool;
    var phi_1081_: bool;

    let _e141 = frag_color0In_1;
    param_49 = _e141.xyz;
    let _e143 = sRGBToLinear_u0028_vf3_u003b((&param_49));
    let _e145 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e143.x, _e143.y, _e143.z, _e145);
    param_50 = 0u;
    let _e150 = frag_tex_coord0_1;
    param_51 = _e150;
    param_52 = 0i;
    let _e151 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor0_ = _e151;
    param_53 = 1u;
    let _e152 = frag_tex_coord1_1;
    param_54 = _e152;
    param_55 = 1i;
    let _e153 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor1_ = _e153;
    param_56 = 2u;
    let _e154 = frag_tex_coord2_1;
    param_57 = _e154;
    param_58 = 2i;
    let _e155 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor2_ = _e155;
    let _e156 = sampledColor0_;
    let _e157 = frag_color0_;
    color0_ = (_e156 * _e157);
    if override_type_3_3 {
        let _e159 = sampledColor1_;
        color1_ = _e159;
        let _e160 = sampledColor2_;
        color2_ = _e160;
        let _e161 = color0_;
        let _e163 = color1_;
        let _e166 = color2_;
        let _e168 = ((_e161.xyz + _e163.xyz) + _e166.xyz);
        let _e170 = color0_[3u];
        let _e172 = color1_[3u];
        let _e175 = color2_[3u];
        base = vec4<f32>(_e168.x, _e168.y, _e168.z, ((_e170 * _e172) * _e175));
    } else {
        if override_type_3_4 {
            let _e181 = sampledColor1_;
            let _e182 = frag_color0_;
            color1_1 = (_e181 * _e182);
            let _e184 = sampledColor2_;
            let _e185 = frag_color0_;
            color2_1 = (_e184 * _e185);
            let _e187 = color0_;
            let _e189 = color1_1;
            let _e192 = color2_1;
            let _e194 = ((_e187.xyz + _e189.xyz) + _e192.xyz);
            let _e196 = color0_[3u];
            let _e198 = color1_1[3u];
            let _e201 = color2_1[3u];
            base = vec4<f32>(_e194.x, _e194.y, _e194.z, ((_e196 * _e198) * _e201));
        } else {
            let _e207 = sampledColor1_;
            color1_2 = _e207;
            let _e208 = sampledColor2_;
            color2_2 = _e208;
            let _e209 = color0_;
            let _e211 = color1_2;
            let _e214 = color2_2;
            let _e216 = ((_e209.xyz * _e211.xyz) * _e214.xyz);
            base[0u] = _e216.x;
            base[1u] = _e216.y;
            base[2u] = _e216.z;
            let _e224 = color0_[3u];
            let _e226 = color1_2[3u];
            let _e229 = color2_2[3u];
            base[3u] = ((_e224 * _e226) * _e229);
        }
    }
    let _e232 = base;
    param_59 = _e232.xyz;
    let _e234 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_59));
    base[0u] = _e234.x;
    base[1u] = _e234.y;
    base[2u] = _e234.z;
    phi_1007_ = override_type_3_5;
    if override_type_3_5 {
        let _e242 = unnamed.worldLightParams;
        phi_1007_ = any((_e242.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e247 = phi_1007_;
    if _e247 {
        let _e250 = unnamed.worldLightParams[1u];
        wetness = clamp(_e250, 0f, 1f);
        let _e254 = unnamed.worldLightParams[2u];
        frost = clamp(_e254, 0f, 1f);
        let _e256 = base;
        luminance = dot(_e256.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e259 = wetness;
        let _e261 = base;
        let _e263 = (_e261.xyz * mix(1f, 0.82f, _e259));
        base[0u] = _e263.x;
        base[1u] = _e263.y;
        base[2u] = _e263.z;
        let _e270 = base;
        let _e272 = luminance;
        let _e274 = luminance;
        let _e276 = luminance;
        let _e278 = frost;
        let _e281 = mix(_e270.xyz, vec3<f32>((_e272 * 0.88f), (_e274 * 0.94f), _e276), vec3((_e278 * 0.55f)));
        base[0u] = _e281.x;
        base[1u] = _e281.y;
        base[2u] = _e281.z;
    }
    let _e290 = unnamed.materialFactors[0u];
    if (_e290 >= 0f) {
        let _e293 = unnamed.materialBaseColor;
        let _e294 = base;
        base = (_e294 * _e293);
    }
    let _e299 = unnamed.packed_indices[2i][3u];
    let _e301 = ((_e299 != 0u) && override_type_3_6);
    phi_1081_ = _e301;
    if _e301 {
        let _e302 = textureDimensions(gtaoMap, 0i);
        phi_1081_ = (vec2<i32>(_e302).x > 8i);
    }
    let _e307 = phi_1081_;
    if _e307 {
        let _e308 = sampledColor0_;
        tint_1 = _e308.xyz;
        if override_type_3_7 {
            let _e310 = sampledColor1_;
            tint_1 = _e310.xyz;
        }
        let _e312 = sampledColor0_;
        baked_1 = _e312.xyz;
        if override_type_3_8 {
            let _e314 = sampledColor1_;
            baked_1 = _e314.xyz;
        }
        if override_type_3_9 {
            let _e316 = sampledColor2_;
            baked_1 = _e316.xyz;
        }
        let _e318 = gl_FragCoord_1;
        let _e321 = textureLoad(gtaoMap, vec2<i32>(_e318.xy), 0i);
        let _e322 = tint_1;
        param_60 = _e322;
        let _e323 = baked_1;
        param_61 = _e323;
        param_62 = _e321.xy;
        let _e326 = gl_FragCoord_1[3u];
        param_63 = _e326;
        let _e327 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_60), (&param_61), (&param_62), (&param_63));
        let _e328 = base;
        let _e330 = (_e328.xyz * _e327);
        base[0u] = _e330.x;
        base[1u] = _e330.y;
        base[2u] = _e330.z;
    }
    let _e337 = color0_;
    let _e340 = unnamed.emissionRadiance;
    let _e343 = base;
    let _e345 = (_e343.xyz + (_e337.xyz * _e340.xyz));
    base[0u] = _e345.x;
    base[1u] = _e345.y;
    base[2u] = _e345.z;
    let _e352 = wired_advanced_fog_enabled_u0028_();
    if _e352 {
        let _e353 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e353;
        let _e354 = base;
        let _e357 = unnamed.advancedFogColorDensity;
        let _e359 = fogAmount;
        let _e361 = mix(_e354.xyz, _e357.xyz, vec3(_e359));
        base[0u] = _e361.x;
        base[1u] = _e361.y;
        base[2u] = _e361.z;
    }
    if override_type_3_10 {
        let _e369 = base[3u];
        if (_e369 == 0f) {
            discard;
        }
    } else {
        if override_type_3_11 {
            let _e371 = base;
            let _e373 = base;
            if (dot(_e371.xyz, _e373.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e377 = base;
    out_color = _e377;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
