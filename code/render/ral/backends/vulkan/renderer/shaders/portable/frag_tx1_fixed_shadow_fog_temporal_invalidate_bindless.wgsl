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
    _pad_to_packed_indices: array<vec4<f32>, 8>,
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
@id(10) override acff: i32 = 0i;
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_11: bool = (discard_mode == 1i);
override override_type_6_12: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e103 = (*sceneColor)[0u];
    let _e105 = (*sceneColor)[1u];
    let _e107 = (*sceneColor)[2u];
    let _e112 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e103, max(_e105, _e107)), 0f, 1f), 0f, 0f, clamp(_e112, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e103 + 0.5f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e110 = fogType;
    let _e113 = fogType;
    return (((_e108 > 0.5f) && (_e110 >= 1i)) && (_e113 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e103 = wired_advanced_fog_enabled_u0028_();
    if !(_e103) {
        return 0f;
    }
    let _e106 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e106, 0.000001f));
    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e111 + 0.5f));
    let _e114 = fogType_1;
    if (_e114 == 1i) {
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e118 <= 0f) {
            return 0f;
        }
        let _e120 = viewDepth;
        let _e123 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e120 / _e123), 0f, 1f);
    }
    let _e128 = unnamed.advancedFogColorDensity[3u];
    let _e130 = viewDepth;
    opticalDepth = (max(_e128, 0f) * _e130);
    let _e132 = fogType_1;
    if (_e132 == 2i) {
        let _e134 = opticalDepth;
        return clamp((1f - exp(-(_e134))), 0f, 1f);
    }
    let _e139 = opticalDepth;
    let _e140 = opticalDepth;
    return clamp((1f - exp(-((_e139 * _e140)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e107 = (*worldDepth);
    let _e108 = (*receiver);
    let _e109 = (*bias);
    world = select(1f, 0.88f, (_e107 < (_e108 - _e109)));
    let _e113 = world;
    let _e114 = (*shell);
    let _e115 = world;
    filtered = (_e113 + ((_e114 - _e115) * 0.35f));
    let _e119 = (*opaque);
    let _e120 = filtered;
    let _e122 = (*opaque);
    let _e123 = filtered;
    return select(_e123, _e122, (_e119 < _e120));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_373_: bool;

    let _e107 = (*receiver_1);
    let _e108 = (*bias_1);
    z = (_e107 - _e108);
    let _e110 = (*worldDepth_1);
    let _e111 = z;
    world_1 = select(1f, 0.88f, (_e110 < _e111));
    let _e114 = (*modelDepth);
    let _e115 = z;
    let _e116 = (_e114 >= _e115);
    phi_373_ = _e116;
    if !(_e116) {
        let _e118 = (*worldDepth_1);
        let _e119 = (*modelDepth);
        let _e121 = (*worldDepth_1);
        let _e122 = z;
        phi_373_ = ((_e118 > _e119) && (_e121 < _e122));
    }
    let _e126 = phi_373_;
    if _e126 {
        let _e127 = world_1;
        return _e127;
    }
    let _e128 = (*receiver_1);
    let _e129 = (*modelDepth);
    gap = ((_e128 - _e129) * 8192f);
    let _e132 = world_1;
    let _e133 = gap;
    return (_e132 * (0.48f + (0.52f * smoothstep(80f, 112f, _e133))));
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

    let _e136 = (*receiver_2);
    let _e137 = (*bias_2);
    z_1 = (_e136 - _e137);
    let _e139 = (*d00_);
    let _e140 = z_1;
    let _e142 = (*d10_);
    let _e143 = z_1;
    let _e146 = (*d01_);
    let _e147 = z_1;
    let _e150 = (*d11_);
    let _e151 = z_1;
    if ((((_e139 >= _e140) && (_e142 >= _e143)) && (_e146 >= _e147)) && (_e150 >= _e151)) {
        let _e154 = (*worldDepth_2);
        let _e155 = z_1;
        return select(1f, 0.88f, (_e154 < _e155));
    }
    let _e158 = (*worldDepth_2);
    param = _e158;
    let _e159 = (*d00_);
    param_1 = _e159;
    let _e160 = (*receiver_2);
    param_2 = _e160;
    let _e161 = (*bias_2);
    param_3 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e162;
    let _e163 = (*worldDepth_2);
    param_4 = _e163;
    let _e164 = (*d10_);
    param_5 = _e164;
    let _e165 = (*receiver_2);
    param_6 = _e165;
    let _e166 = (*bias_2);
    param_7 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e167;
    let _e168 = (*worldDepth_2);
    param_8 = _e168;
    let _e169 = (*d01_);
    param_9 = _e169;
    let _e170 = (*receiver_2);
    param_10 = _e170;
    let _e171 = (*bias_2);
    param_11 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e172;
    let _e173 = (*worldDepth_2);
    param_12 = _e173;
    let _e174 = (*d11_);
    param_13 = _e174;
    let _e175 = (*receiver_2);
    param_14 = _e175;
    let _e176 = (*bias_2);
    param_15 = _e176;
    let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e177;
    let _e178 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e178);
    let _e180 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e180);
    let _e182 = a;
    let _e183 = b;
    let _e184 = a;
    let _e186 = (*x);
    row0_ = (_e182 + ((_e183 - _e184) * _e186));
    let _e189 = c;
    let _e190 = d;
    let _e191 = c;
    let _e193 = (*x);
    row1_ = (_e189 + ((_e190 - _e191) * _e193));
    let _e196 = row0_;
    let _e197 = row1_;
    let _e198 = row0_;
    let _e200 = (*y);
    mean = (_e196 + ((_e197 - _e198) * _e200));
    let _e203 = a;
    let _e204 = a;
    let _e206 = b;
    let _e207 = b;
    let _e209 = a;
    let _e210 = a;
    let _e213 = (*x);
    sq0_ = ((_e203 * _e204) + (((_e206 * _e207) - (_e209 * _e210)) * _e213));
    let _e216 = c;
    let _e217 = c;
    let _e219 = d;
    let _e220 = d;
    let _e222 = c;
    let _e223 = c;
    let _e226 = (*x);
    sq1_ = ((_e216 * _e217) + (((_e219 * _e220) - (_e222 * _e223)) * _e226));
    let _e229 = sq0_;
    let _e230 = sq1_;
    let _e231 = sq0_;
    let _e233 = (*y);
    let _e236 = mean;
    let _e237 = mean;
    variance = ((_e229 + ((_e230 - _e231) * _e233)) - (_e236 * _e237));
    let _e240 = mean;
    let _e241 = variance;
    return (_e240 - (1.75f * _e241));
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

    let _e114 = (*q);
    let _e120 = textureLoad(shadowMap, vec2<i32>(_e114.x, _e114.y), i32(_e114.z), 0i);
    let _e121 = (*q);
    let _e122 = (_e121 + vec3<i32>(1i, 0i, 0i));
    let _e128 = textureLoad(shadowMap, vec2<i32>(_e122.x, _e122.y), i32(_e122.z), 0i);
    let _e129 = (*q);
    let _e130 = (_e129 + vec3<i32>(0i, 1i, 0i));
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(1i, 1i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*world_2);
    param_16 = _e145;
    param_17 = _e120.x;
    param_18 = _e128.x;
    param_19 = _e136.x;
    param_20 = _e144.x;
    let _e151 = (*f)[0u];
    param_21 = _e151;
    let _e153 = (*f)[1u];
    param_22 = _e153;
    let _e154 = (*z_2);
    param_23 = _e154;
    let _e155 = (*bias_3);
    param_24 = _e155;
    let _e156 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e156;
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
    var phi_647_: bool;
    var phi_654_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e128 = c_1;
        if (_e128 < 3i) {
            let _e130 = c_1;
            let _e133 = unnamed.cascadeMVP[_e130];
            let _e134 = (*worldPos);
            p = (_e133 * vec4<f32>(_e134.x, _e134.y, _e134.z, 1f)).xyz;
            let _e142 = p[0u];
            let _e145 = p[1u];
            let _e148 = (max(abs(_e142), abs(_e145)) >= 0.99f);
            phi_647_ = _e148;
            if !(_e148) {
                let _e151 = p[2u];
                phi_647_ = (_e151 <= 0f);
            }
            let _e154 = phi_647_;
            phi_654_ = _e154;
            if !(_e154) {
                let _e157 = p[2u];
                phi_654_ = (_e157 >= 1f);
            }
            let _e160 = phi_654_;
            if _e160 {
                continue;
            }
            let _e161 = c_1;
            (*outCascade) = _e161;
            let _e162 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e162).y;
            let _e165 = p;
            let _e169 = edge;
            texel = ((_e165.xy + vec2(1f)) * (0.5f * f32(_e169)));
            let _e173 = texel;
            let _e174 = vec2<i32>(_e173);
            let _e175 = c_1;
            let _e178 = vec3<i32>(_e174.x, _e174.y, _e175);
            let _e184 = textureLoad(shadowMap, vec2<i32>(_e178.x, _e178.y), i32(_e178.z), 0i);
            world_3 = _e184.x;
            let _e186 = texel;
            let _e189 = vec2<i32>((_e186 - vec2(0.5f)));
            let _e190 = c_1;
            let _e194 = edge;
            q_1 = (vec3<i32>(_e189.x, _e189.y, _e190) + vec3<i32>(_e194, 0i, 0i));
            let _e197 = texel;
            f_1 = fract((_e197 - vec2(0.5f)));
            let _e201 = c_1;
            let _e202 = c_1;
            bias_4 = ((1.5f + (f32((_e201 * _e202)) * 2f)) / 8192f);
            let _e208 = q_1;
            param_25 = _e208;
            let _e209 = f_1;
            param_26 = _e209;
            let _e210 = world_3;
            param_27 = _e210;
            let _e212 = p[2u];
            param_28 = _e212;
            let _e213 = bias_4;
            param_29 = _e213;
            let _e214 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e214;
            let _e217 = unnamed.cascadeSplits[3u];
            if (_e217 <= 0f) {
                let _e219 = opaque_1;
                return _e219;
            }
            let _e220 = q_1;
            let _e221 = edge;
            param_30 = (_e220 + vec3<i32>(_e221, 0i, 0i));
            let _e224 = f_1;
            param_31 = _e224;
            let _e225 = world_3;
            param_32 = _e225;
            let _e227 = p[2u];
            param_33 = _e227;
            let _e228 = bias_4;
            param_34 = _e228;
            let _e229 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e229;
            let _e230 = opaque_1;
            param_35 = _e230;
            let _e231 = shell_1;
            param_36 = _e231;
            let _e232 = world_3;
            param_37 = _e232;
            let _e234 = p[2u];
            param_38 = _e234;
            let _e235 = bias_4;
            param_39 = _e235;
            let _e236 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e236;
        } else {
            break;
        }
        continuing {
            let _e237 = c_1;
            c_1 = (_e237 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e106 = (*rgb);
    let _e107 = shadowData_1;
    param_40 = _e107.xyz;
    let _e110 = shadowData_1[3u];
    param_41 = _e110;
    let _e111 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e112 = param_42;
    ignoredCascade = _e112;
    return (_e106 * _e111);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;

    if override_type_6_ {
        let _e105 = (*rgb_1);
        param_43 = _e105;
        let _e106 = frag_tex_coord0_1;
        param_44 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e107;
    }
    if override_type_6_1 {
        let _e108 = (*rgb_1);
        param_45 = _e108;
        let _e109 = frag_tex_coord1_1;
        param_46 = _e109;
        let _e110 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e110;
    }
    let _e111 = (*rgb_1);
    return _e111;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e103 = (*rgb_2);
    let _e106 = unnamed.worldLightParams[0u];
    boosted = (_e103 * _e106);
    let _e109 = boosted[0u];
    let _e111 = boosted[1u];
    let _e113 = boosted[2u];
    peak = max(_e109, max(_e111, _e113));
    let _e116 = peak;
    if (_e116 > 1f) {
        let _e118 = peak;
        let _e119 = boosted;
        boosted = (_e119 / vec3(_e118));
    }
    let _e122 = boosted;
    return _e122;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e104 = (*c_2);
    (*c_2) = max(_e104, vec3<f32>(0f, 0f, 0f));
    let _e106 = (*c_2);
    cutoff = (_e106 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e108 = (*c_2);
    lo = (_e108 / vec3(12.92f));
    let _e111 = (*c_2);
    hi = pow(((_e111 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e116 = hi;
    let _e117 = lo;
    let _e118 = cutoff;
    return mix(_e116, _e117, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e118));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e116 = (*role);
    let _e118 = (*role);
    let _e123 = unnamed.packed_indices[(_e116 / 4u)][(_e118 % 4u)];
    let _e128 = (*uv);
    let _e129 = textureSample(wired_bindless_images[(_e113 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    c_3 = _e129;
    let _e130 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e130))) == 0i) {
        let _e135 = c_3;
        param_47 = _e135.xyz;
        let _e137 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e137.x;
        c_3[1u] = _e137.y;
        c_3[2u] = _e137.z;
    }
    let _e144 = (*slot);
    if (lightmap_slot == (_e144 + 1i)) {
        let _e147 = c_3;
        param_48 = _e147.xyz;
        let _e149 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e149.x;
        c_3[1u] = _e149.y;
        c_3[2u] = _e149.z;
    }
    let _e156 = c_3;
    return _e156;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_49: u32;
    var param_50: vec2<f32>;
    var param_51: i32;
    var sampledColor1_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_55: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_56: f32;
    var param_57: vec4<f32>;

    let _e125 = unnamed.packed_indices[0i][3u];
    let _e131 = unnamed.packed_indices[0i][3u];
    let _e136 = fog_tex_coord_1;
    let _e137 = textureSample(wired_bindless_images[(_e125 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    fog = _e137;
    param_49 = 0u;
    let _e138 = frag_tex_coord0_1;
    param_50 = _e138;
    param_51 = 0i;
    let _e139 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    sampledColor0_ = _e139;
    param_52 = 1u;
    let _e140 = frag_tex_coord1_1;
    param_53 = _e140;
    param_54 = 1i;
    let _e141 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor1_ = _e141;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e146 = sampledColor0_;
    let _e147 = frag_color;
    color0_ = (_e146 * _e147);
    if override_type_6_2 {
        let _e149 = sampledColor1_;
        color1_ = _e149;
        let _e150 = color0_;
        let _e152 = color1_;
        let _e154 = (_e150.xyz + _e152.xyz);
        let _e156 = color0_[3u];
        let _e158 = color1_[3u];
        base = vec4<f32>(_e154.x, _e154.y, _e154.z, (_e156 * _e158));
    } else {
        if override_type_6_3 {
            let _e164 = sampledColor1_;
            let _e165 = frag_color;
            color1_1 = (_e164 * _e165);
            let _e167 = color0_;
            let _e169 = color1_1;
            let _e171 = (_e167.xyz + _e169.xyz);
            let _e173 = color0_[3u];
            let _e175 = color1_1[3u];
            base = vec4<f32>(_e171.x, _e171.y, _e171.z, (_e173 * _e175));
        } else {
            let _e181 = sampledColor1_;
            let _e182 = frag_color;
            color1_2 = (_e181 * _e182);
            let _e184 = color0_;
            let _e186 = color1_2;
            let _e188 = (_e184.xyz * _e186.xyz);
            base[0u] = _e188.x;
            base[1u] = _e188.y;
            base[2u] = _e188.z;
            let _e196 = color0_[3u];
            let _e198 = color1_2[3u];
            base[3u] = (_e196 * _e198);
        }
    }
    let _e201 = base;
    param_55 = _e201.xyz;
    let _e203 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_55));
    base[0u] = _e203.x;
    base[1u] = _e203.y;
    base[2u] = _e203.z;
    if override_type_6_4 {
        let _e212 = unnamed.worldLightParams[1u];
        wetness = clamp(_e212, 0f, 1f);
        let _e216 = unnamed.worldLightParams[2u];
        frost = clamp(_e216, 0f, 1f);
        let _e218 = base;
        luminance = dot(_e218.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e221 = wetness;
        let _e223 = base;
        let _e225 = (_e223.xyz * mix(1f, 0.82f, _e221));
        base[0u] = _e225.x;
        base[1u] = _e225.y;
        base[2u] = _e225.z;
        let _e232 = base;
        let _e234 = luminance;
        let _e236 = luminance;
        let _e238 = luminance;
        let _e240 = frost;
        let _e243 = mix(_e232.xyz, vec3<f32>((_e234 * 0.88f), (_e236 * 0.94f), _e238), vec3((_e240 * 0.55f)));
        base[0u] = _e243.x;
        base[1u] = _e243.y;
        base[2u] = _e243.z;
    }
    let _e252 = unnamed.materialFactors[0u];
    if (_e252 >= 0f) {
        let _e255 = unnamed.materialBaseColor;
        let _e256 = base;
        base = (_e256 * _e255);
    }
    let _e258 = color0_;
    let _e261 = unnamed.emissionRadiance;
    let _e264 = base;
    let _e266 = (_e264.xyz + (_e258.xyz * _e261.xyz));
    base[0u] = _e266.x;
    base[1u] = _e266.y;
    base[2u] = _e266.z;
    let _e273 = wired_advanced_fog_enabled_u0028_();
    if _e273 {
        let _e274 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e274;
        if override_type_6_5 {
            let _e275 = fogAmount;
            let _e277 = base;
            let _e279 = (_e277.xyz * (1f - _e275));
            base[0u] = _e279.x;
            base[1u] = _e279.y;
            base[2u] = _e279.z;
        } else {
            if override_type_6_6 {
                let _e286 = fogAmount;
                let _e288 = base;
                base = (_e288 * (1f - _e286));
            } else {
                if override_type_6_7 {
                    let _e290 = fogAmount;
                    let _e293 = base[3u];
                    base[3u] = (_e293 * (1f - _e290));
                } else {
                    let _e296 = base;
                    let _e299 = unnamed.advancedFogColorDensity;
                    let _e301 = fogAmount;
                    let _e303 = mix(_e296.xyz, _e299.xyz, vec3(_e301));
                    base[0u] = _e303.x;
                    base[1u] = _e303.y;
                    base[2u] = _e303.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e310 = base;
            let _e313 = fog[3u];
            let _e315 = (_e310.xyz * (1f - _e313));
            base[0u] = _e315.x;
            base[1u] = _e315.y;
            base[2u] = _e315.z;
        } else {
            if override_type_6_9 {
                let _e322 = base;
                let _e324 = fog[3u];
                base = (_e322 * (1f - _e324));
            } else {
                if override_type_6_10 {
                    let _e328 = base[3u];
                    let _e330 = fog[3u];
                    base[3u] = (_e328 * (1f - _e330));
                } else {
                    let _e334 = base;
                    let _e335 = fog;
                    let _e337 = unnamed.fogColor;
                    let _e340 = fog[3u];
                    base = mix(_e334, (_e335 * _e337), vec4(_e340));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e344 = base[3u];
        if (_e344 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e346 = base;
            let _e348 = base;
            if (dot(_e346.xyz, _e348.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e352 = base;
    out_color = _e352;
    param_56 = 1f;
    let _e353 = base;
    param_57 = _e353;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_56), (&param_57));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
