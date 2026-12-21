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
override override_type_6_5: bool = (override_type_6_3 || override_type_6_4);
override override_type_6_6: bool = (tex_mode == 3i);
override override_type_6_7: bool = (tex_mode == 4i);
override override_type_6_8: bool = (tex_mode == 5i);
override override_type_6_9: bool = (tex_mode == 6i);
override override_type_6_10: bool = (tex_mode == 7i);
override override_type_6_11: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e107 = (*sceneColor)[0u];
    let _e109 = (*sceneColor)[1u];
    let _e111 = (*sceneColor)[2u];
    let _e116 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e107, max(_e109, _e111)), 0f, 1f), 0f, 0f, clamp(_e116, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e107 + 0.5f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e114 = fogType;
    let _e117 = fogType;
    return (((_e112 > 0.5f) && (_e114 >= 1i)) && (_e117 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e107 = wired_advanced_fog_enabled_u0028_();
    if !(_e107) {
        return 0f;
    }
    let _e110 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e110, 0.000001f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e115 + 0.5f));
    let _e118 = fogType_1;
    if (_e118 == 1i) {
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e122 <= 0f) {
            return 0f;
        }
        let _e124 = viewDepth;
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e124 / _e127), 0f, 1f);
    }
    let _e132 = unnamed.advancedFogColorDensity[3u];
    let _e134 = viewDepth;
    opticalDepth = (max(_e132, 0f) * _e134);
    let _e136 = fogType_1;
    if (_e136 == 2i) {
        let _e138 = opticalDepth;
        return clamp((1f - exp(-(_e138))), 0f, 1f);
    }
    let _e143 = opticalDepth;
    let _e144 = opticalDepth;
    return clamp((1f - exp(-((_e143 * _e144)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e111 = (*worldDepth);
    let _e112 = (*receiver);
    let _e113 = (*bias);
    world = select(1f, 0.88f, (_e111 < (_e112 - _e113)));
    let _e117 = world;
    let _e118 = (*shell);
    let _e119 = world;
    filtered = (_e117 + ((_e118 - _e119) * 0.35f));
    let _e123 = (*opaque);
    let _e124 = filtered;
    let _e126 = (*opaque);
    let _e127 = filtered;
    return select(_e127, _e126, (_e123 < _e124));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_381_: bool;

    let _e111 = (*receiver_1);
    let _e112 = (*bias_1);
    z = (_e111 - _e112);
    let _e114 = (*worldDepth_1);
    let _e115 = z;
    world_1 = select(1f, 0.88f, (_e114 < _e115));
    let _e118 = (*modelDepth);
    let _e119 = z;
    let _e120 = (_e118 >= _e119);
    phi_381_ = _e120;
    if !(_e120) {
        let _e122 = (*worldDepth_1);
        let _e123 = (*modelDepth);
        let _e125 = (*worldDepth_1);
        let _e126 = z;
        phi_381_ = ((_e122 > _e123) && (_e125 < _e126));
    }
    let _e130 = phi_381_;
    if _e130 {
        let _e131 = world_1;
        return _e131;
    }
    let _e132 = (*receiver_1);
    let _e133 = (*modelDepth);
    gap = ((_e132 - _e133) * 8192f);
    let _e136 = world_1;
    let _e137 = gap;
    return (_e136 * (0.48f + (0.52f * smoothstep(80f, 112f, _e137))));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_2: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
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
    var c: f32;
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

    let _e140 = (*receiver_2);
    let _e141 = (*bias_2);
    z_1 = (_e140 - _e141);
    let _e143 = (*d00_);
    let _e144 = z_1;
    let _e146 = (*d10_);
    let _e147 = z_1;
    let _e150 = (*d01_);
    let _e151 = z_1;
    let _e154 = (*d11_);
    let _e155 = z_1;
    if ((((_e143 >= _e144) && (_e146 >= _e147)) && (_e150 >= _e151)) && (_e154 >= _e155)) {
        let _e158 = (*worldDepth_2);
        let _e159 = z_1;
        return select(1f, 0.88f, (_e158 < _e159));
    }
    let _e162 = (*worldDepth_2);
    param = _e162;
    let _e163 = (*d00_);
    param_1 = _e163;
    let _e164 = (*receiver_2);
    param_2 = _e164;
    let _e165 = (*bias_2);
    param_3 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e166;
    let _e167 = (*worldDepth_2);
    param_4 = _e167;
    let _e168 = (*d10_);
    param_5 = _e168;
    let _e169 = (*receiver_2);
    param_6 = _e169;
    let _e170 = (*bias_2);
    param_7 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e171;
    let _e172 = (*worldDepth_2);
    param_8 = _e172;
    let _e173 = (*d01_);
    param_9 = _e173;
    let _e174 = (*receiver_2);
    param_10 = _e174;
    let _e175 = (*bias_2);
    param_11 = _e175;
    let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e176;
    let _e177 = (*worldDepth_2);
    param_12 = _e177;
    let _e178 = (*d11_);
    param_13 = _e178;
    let _e179 = (*receiver_2);
    param_14 = _e179;
    let _e180 = (*bias_2);
    param_15 = _e180;
    let _e181 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e181;
    let _e182 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e182);
    let _e184 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e184);
    let _e186 = a;
    let _e187 = b;
    let _e188 = a;
    let _e190 = (*x);
    row0_ = (_e186 + ((_e187 - _e188) * _e190));
    let _e193 = c;
    let _e194 = d;
    let _e195 = c;
    let _e197 = (*x);
    row1_ = (_e193 + ((_e194 - _e195) * _e197));
    let _e200 = row0_;
    let _e201 = row1_;
    let _e202 = row0_;
    let _e204 = (*y);
    mean = (_e200 + ((_e201 - _e202) * _e204));
    let _e207 = a;
    let _e208 = a;
    let _e210 = b;
    let _e211 = b;
    let _e213 = a;
    let _e214 = a;
    let _e217 = (*x);
    sq0_ = ((_e207 * _e208) + (((_e210 * _e211) - (_e213 * _e214)) * _e217));
    let _e220 = c;
    let _e221 = c;
    let _e223 = d;
    let _e224 = d;
    let _e226 = c;
    let _e227 = c;
    let _e230 = (*x);
    sq1_ = ((_e220 * _e221) + (((_e223 * _e224) - (_e226 * _e227)) * _e230));
    let _e233 = sq0_;
    let _e234 = sq1_;
    let _e235 = sq0_;
    let _e237 = (*y);
    let _e240 = mean;
    let _e241 = mean;
    variance = ((_e233 + ((_e234 - _e235) * _e237)) - (_e240 * _e241));
    let _e244 = mean;
    let _e245 = variance;
    return (_e244 - (1.75f * _e245));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world_2: ptr<function, f32>, z_2: ptr<function, f32>, bias_3: ptr<function, f32>) -> f32 {
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

    let _e118 = (*q);
    let _e124 = textureLoad(shadowMap, vec2<i32>(_e118.x, _e118.y), i32(_e118.z), 0i);
    let _e125 = (*q);
    let _e126 = (_e125 + vec3<i32>(1i, 0i, 0i));
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*q);
    let _e134 = (_e133 + vec3<i32>(0i, 1i, 0i));
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*q);
    let _e142 = (_e141 + vec3<i32>(1i, 1i, 0i));
    let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
    let _e149 = (*world_2);
    param_16 = _e149;
    param_17 = _e124.x;
    param_18 = _e132.x;
    param_19 = _e140.x;
    param_20 = _e148.x;
    let _e155 = (*f)[0u];
    param_21 = _e155;
    let _e157 = (*f)[1u];
    param_22 = _e157;
    let _e158 = (*z_2);
    param_23 = _e158;
    let _e159 = (*bias_3);
    param_24 = _e159;
    let _e160 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e160;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_1: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_3: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_4: f32;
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
    var param_37: f32;
    var param_38: f32;
    var param_39: f32;
    var phi_655_: bool;
    var phi_662_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e132 = c_1;
        if (_e132 < 3i) {
            let _e134 = c_1;
            let _e137 = unnamed.cascadeMVP[_e134];
            let _e138 = (*worldPos);
            p = (_e137 * vec4<f32>(_e138.x, _e138.y, _e138.z, 1f)).xyz;
            let _e146 = p[0u];
            let _e149 = p[1u];
            let _e152 = (max(abs(_e146), abs(_e149)) >= 0.99f);
            phi_655_ = _e152;
            if !(_e152) {
                let _e155 = p[2u];
                phi_655_ = (_e155 <= 0f);
            }
            let _e158 = phi_655_;
            phi_662_ = _e158;
            if !(_e158) {
                let _e161 = p[2u];
                phi_662_ = (_e161 >= 1f);
            }
            let _e164 = phi_662_;
            if _e164 {
                continue;
            }
            let _e165 = c_1;
            (*outCascade) = _e165;
            let _e166 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e166).y;
            let _e169 = p;
            let _e173 = edge;
            texel = ((_e169.xy + vec2(1f)) * (0.5f * f32(_e173)));
            let _e177 = texel;
            let _e178 = vec2<i32>(_e177);
            let _e179 = c_1;
            let _e182 = vec3<i32>(_e178.x, _e178.y, _e179);
            let _e188 = textureLoad(shadowMap, vec2<i32>(_e182.x, _e182.y), i32(_e182.z), 0i);
            world_3 = _e188.x;
            let _e190 = texel;
            let _e193 = vec2<i32>((_e190 - vec2(0.5f)));
            let _e194 = c_1;
            let _e198 = edge;
            q_1 = (vec3<i32>(_e193.x, _e193.y, _e194) + vec3<i32>(_e198, 0i, 0i));
            let _e201 = texel;
            f_1 = fract((_e201 - vec2(0.5f)));
            let _e205 = c_1;
            let _e206 = c_1;
            bias_4 = ((1.5f + (f32((_e205 * _e206)) * 2f)) / 8192f);
            let _e212 = q_1;
            param_25 = _e212;
            let _e213 = f_1;
            param_26 = _e213;
            let _e214 = world_3;
            param_27 = _e214;
            let _e216 = p[2u];
            param_28 = _e216;
            let _e217 = bias_4;
            param_29 = _e217;
            let _e218 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e218;
            let _e221 = unnamed.cascadeSplits[3u];
            if (_e221 <= 0f) {
                let _e223 = opaque_1;
                return _e223;
            }
            let _e224 = q_1;
            let _e225 = edge;
            param_30 = (_e224 + vec3<i32>(_e225, 0i, 0i));
            let _e228 = f_1;
            param_31 = _e228;
            let _e229 = world_3;
            param_32 = _e229;
            let _e231 = p[2u];
            param_33 = _e231;
            let _e232 = bias_4;
            param_34 = _e232;
            let _e233 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e233;
            let _e234 = opaque_1;
            param_35 = _e234;
            let _e235 = shell_1;
            param_36 = _e235;
            let _e236 = world_3;
            param_37 = _e236;
            let _e238 = p[2u];
            param_38 = _e238;
            let _e239 = bias_4;
            param_39 = _e239;
            let _e240 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e240;
        } else {
            break;
        }
        continuing {
            let _e241 = c_1;
            c_1 = (_e241 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e110 = (*rgb);
    let _e111 = shadowData_1;
    param_40 = _e111.xyz;
    let _e114 = shadowData_1[3u];
    param_41 = _e114;
    let _e115 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e116 = param_42;
    ignoredCascade = _e116;
    return (_e110 * _e115);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e105 = (*staticLighting);
    return (_e105 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_43 = lightmap_slot;
    let _e112 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e112) {
        let _e114 = (*rgb_1);
        return _e114;
    }
    if override_type_6_ {
        let _e115 = (*rgb_1);
        param_44 = _e115;
        let _e116 = frag_tex_coord0_1;
        param_45 = _e116;
        let _e117 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e117;
    }
    if override_type_6_1 {
        let _e118 = (*rgb_1);
        param_46 = _e118;
        let _e119 = frag_tex_coord1_1;
        param_47 = _e119;
        let _e120 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e120;
    }
    if override_type_6_2 {
        let _e121 = (*rgb_1);
        param_48 = _e121;
        let _e122 = frag_tex_coord2_1;
        param_49 = _e122;
        let _e123 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e123;
    }
    let _e124 = (*rgb_1);
    return _e124;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e107 = (*rgb_2);
    let _e110 = unnamed.worldLightParams[0u];
    boosted = (_e107 * _e110);
    let _e113 = boosted[0u];
    let _e115 = boosted[1u];
    let _e117 = boosted[2u];
    peak = max(_e113, max(_e115, _e117));
    let _e120 = peak;
    if (_e120 > 1f) {
        let _e122 = peak;
        let _e123 = boosted;
        boosted = (_e123 / vec3(_e122));
    }
    let _e126 = boosted;
    return _e126;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e108 = (*c_2);
    (*c_2) = max(_e108, vec3<f32>(0f, 0f, 0f));
    let _e110 = (*c_2);
    cutoff = (_e110 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e112 = (*c_2);
    lo = (_e112 / vec3(12.92f));
    let _e115 = (*c_2);
    hi = pow(((_e115 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e120 = hi;
    let _e121 = lo;
    let _e122 = cutoff;
    return mix(_e120, _e121, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e122));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e120 = (*role);
    let _e122 = (*role);
    let _e127 = unnamed.packed_indices[(_e120 / 4u)][(_e122 % 4u)];
    let _e132 = (*uv);
    let _e133 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    c_3 = _e133;
    let _e134 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e134))) == 0i) {
        let _e139 = c_3;
        param_50 = _e139.xyz;
        let _e141 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e141.x;
        c_3[1u] = _e141.y;
        c_3[2u] = _e141.z;
    }
    let _e148 = (*slot);
    if (lightmap_slot == (_e148 + 1i)) {
        let _e151 = c_3;
        param_51 = _e151.xyz;
        let _e153 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e153.x;
        c_3[1u] = _e153.y;
        c_3[2u] = _e153.z;
    }
    let _e160 = c_3;
    return _e160;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_52: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_53: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_54: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor1_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor2_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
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
    var param_64: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_65: f32;
    var param_66: vec4<f32>;
    var phi_1140_: bool;

    let _e145 = frag_color0In_1;
    param_52 = _e145.xyz;
    let _e147 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e149 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e147.x, _e147.y, _e147.z, _e149);
    let _e154 = frag_color1In_1;
    param_53 = _e154.xyz;
    let _e156 = sRGBToLinear_u0028_vf3_u003b((&param_53));
    let _e158 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e156.x, _e156.y, _e156.z, _e158);
    let _e163 = frag_color2In_1;
    param_54 = _e163.xyz;
    let _e165 = sRGBToLinear_u0028_vf3_u003b((&param_54));
    let _e167 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e165.x, _e165.y, _e165.z, _e167);
    param_55 = 0u;
    let _e172 = frag_tex_coord0_1;
    param_56 = _e172;
    param_57 = 0i;
    let _e173 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e173;
    param_58 = 1u;
    let _e174 = frag_tex_coord1_1;
    param_59 = _e174;
    param_60 = 1i;
    let _e175 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e175;
    param_61 = 2u;
    let _e176 = frag_tex_coord2_1;
    param_62 = _e176;
    param_63 = 2i;
    let _e177 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor2_ = _e177;
    let _e178 = sampledColor0_;
    let _e179 = frag_color0_;
    color0_ = (_e178 * _e179);
    if override_type_6_5 {
        let _e181 = sampledColor1_;
        let _e182 = frag_color1_;
        color1_ = (_e181 * _e182);
        let _e184 = sampledColor2_;
        let _e185 = frag_color2_;
        color2_ = (_e184 * _e185);
        let _e187 = color0_;
        let _e189 = color1_;
        let _e192 = color2_;
        let _e194 = ((_e187.xyz + _e189.xyz) + _e192.xyz);
        let _e196 = color0_[3u];
        let _e198 = color1_[3u];
        let _e201 = color2_[3u];
        base = vec4<f32>(_e194.x, _e194.y, _e194.z, ((_e196 * _e198) * _e201));
    } else {
        if override_type_6_6 {
            let _e207 = sampledColor1_;
            let _e208 = frag_color1_;
            color1_1 = (_e207 * _e208);
            let _e210 = sampledColor2_;
            let _e211 = frag_color2_;
            color2_1 = (_e210 * _e211);
            let _e214 = color0_[3u];
            let _e215 = color0_;
            color0_ = (_e215 * _e214);
            let _e218 = color1_1[3u];
            let _e219 = color1_1;
            color1_1 = (_e219 * _e218);
            let _e222 = color2_1[3u];
            let _e223 = color2_1;
            color2_1 = (_e223 * _e222);
            let _e225 = color0_;
            let _e227 = color1_1;
            let _e230 = color2_1;
            let _e232 = ((_e225.xyz + _e227.xyz) + _e230.xyz);
            let _e234 = color0_[3u];
            let _e236 = color1_1[3u];
            let _e239 = color2_1[3u];
            base = vec4<f32>(_e232.x, _e232.y, _e232.z, ((_e234 * _e236) * _e239));
        } else {
            if override_type_6_7 {
                let _e245 = sampledColor1_;
                let _e246 = frag_color1_;
                color1_2 = (_e245 * _e246);
                let _e248 = sampledColor2_;
                let _e249 = frag_color2_;
                color2_2 = (_e248 * _e249);
                let _e252 = color0_[3u];
                let _e254 = color0_;
                color0_ = (_e254 * (1f - _e252));
                let _e257 = color1_2[3u];
                let _e259 = color1_2;
                color1_2 = (_e259 * (1f - _e257));
                let _e262 = color2_2[3u];
                let _e264 = color2_2;
                color2_2 = (_e264 * (1f - _e262));
                let _e266 = color0_;
                let _e268 = color1_2;
                let _e271 = color2_2;
                let _e273 = ((_e266.xyz + _e268.xyz) + _e271.xyz);
                let _e275 = color0_[3u];
                let _e277 = color1_2[3u];
                let _e280 = color2_2[3u];
                base = vec4<f32>(_e273.x, _e273.y, _e273.z, ((_e275 * _e277) * _e280));
            } else {
                if override_type_6_8 {
                    let _e286 = sampledColor1_;
                    let _e287 = frag_color1_;
                    color1_3 = (_e286 * _e287);
                    let _e289 = sampledColor2_;
                    let _e290 = frag_color2_;
                    color2_3 = (_e289 * _e290);
                    let _e292 = color0_;
                    let _e293 = color1_3;
                    let _e295 = color1_3[3u];
                    let _e298 = color2_3;
                    let _e300 = color2_3[3u];
                    base = mix(mix(_e292, _e293, vec4(_e295)), _e298, vec4(_e300));
                } else {
                    if override_type_6_9 {
                        let _e303 = sampledColor1_;
                        let _e304 = frag_color1_;
                        color1_4 = (_e303 * _e304);
                        let _e306 = sampledColor2_;
                        let _e307 = frag_color2_;
                        color2_4 = (_e306 * _e307);
                        let _e309 = color2_4;
                        let _e310 = color1_4;
                        let _e311 = color0_;
                        let _e313 = color1_4[3u];
                        let _e317 = color2_4[3u];
                        base = mix(_e309, mix(_e310, _e311, vec4(_e313)), vec4(_e317));
                    } else {
                        if override_type_6_10 {
                            let _e320 = sampledColor1_;
                            let _e321 = frag_color1_;
                            color1_5 = (_e320 * _e321);
                            let _e323 = sampledColor2_;
                            let _e324 = frag_color2_;
                            color2_5 = (_e323 * _e324);
                            let _e326 = color2_5;
                            let _e328 = color2_5[3u];
                            let _e331 = color1_5;
                            let _e333 = color1_5[3u];
                            let _e337 = color0_;
                            base = (((_e326 + vec4(_e328)) * (_e331 + vec4(_e333))) * _e337);
                        } else {
                            let _e339 = sampledColor1_;
                            let _e340 = frag_color1_;
                            color1_6 = (_e339 * _e340);
                            let _e342 = sampledColor2_;
                            let _e343 = frag_color2_;
                            color2_6 = (_e342 * _e343);
                            let _e345 = color0_;
                            let _e347 = color1_6;
                            let _e350 = color2_6;
                            let _e352 = ((_e345.xyz * _e347.xyz) * _e350.xyz);
                            base[0u] = _e352.x;
                            base[1u] = _e352.y;
                            base[2u] = _e352.z;
                            let _e360 = color0_[3u];
                            let _e362 = color1_6[3u];
                            let _e365 = color2_6[3u];
                            base[3u] = ((_e360 * _e362) * _e365);
                        }
                    }
                }
            }
        }
    }
    let _e368 = base;
    param_64 = _e368.xyz;
    let _e370 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e370.x;
    base[1u] = _e370.y;
    base[2u] = _e370.z;
    phi_1140_ = override_type_6_11;
    if override_type_6_11 {
        let _e378 = unnamed.worldLightParams;
        phi_1140_ = any((_e378.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e383 = phi_1140_;
    if _e383 {
        let _e386 = unnamed.worldLightParams[1u];
        wetness = clamp(_e386, 0f, 1f);
        let _e390 = unnamed.worldLightParams[2u];
        frost = clamp(_e390, 0f, 1f);
        let _e392 = base;
        luminance = dot(_e392.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e395 = wetness;
        let _e397 = base;
        let _e399 = (_e397.xyz * mix(1f, 0.82f, _e395));
        base[0u] = _e399.x;
        base[1u] = _e399.y;
        base[2u] = _e399.z;
        let _e406 = base;
        let _e408 = luminance;
        let _e410 = luminance;
        let _e412 = luminance;
        let _e414 = frost;
        let _e417 = mix(_e406.xyz, vec3<f32>((_e408 * 0.88f), (_e410 * 0.94f), _e412), vec3((_e414 * 0.55f)));
        base[0u] = _e417.x;
        base[1u] = _e417.y;
        base[2u] = _e417.z;
    }
    let _e426 = unnamed.materialFactors[0u];
    if (_e426 >= 0f) {
        let _e429 = unnamed.materialBaseColor;
        let _e430 = base;
        base = (_e430 * _e429);
    }
    let _e432 = color0_;
    let _e435 = unnamed.emissionRadiance;
    let _e438 = base;
    let _e440 = (_e438.xyz + (_e432.xyz * _e435.xyz));
    base[0u] = _e440.x;
    base[1u] = _e440.y;
    base[2u] = _e440.z;
    let _e447 = wired_advanced_fog_enabled_u0028_();
    if _e447 {
        let _e448 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e448;
        let _e449 = base;
        let _e452 = unnamed.advancedFogColorDensity;
        let _e454 = fogAmount;
        let _e456 = mix(_e449.xyz, _e452.xyz, vec3(_e454));
        base[0u] = _e456.x;
        base[1u] = _e456.y;
        base[2u] = _e456.z;
    }
    if override_type_6_12 {
        let _e464 = base[3u];
        if (_e464 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e466 = base;
            let _e468 = base;
            if (dot(_e466.xyz, _e468.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e472 = base;
    out_color = _e472;
    param_65 = 1f;
    let _e473 = base;
    param_66 = _e473;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_65), (&param_66));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
