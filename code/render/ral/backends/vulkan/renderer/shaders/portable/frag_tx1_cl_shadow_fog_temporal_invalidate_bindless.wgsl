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
@id(10) override acff: i32 = 0i;
override override_type_6_11: bool = (acff == 1i);
override override_type_6_12: bool = (acff == 2i);
override override_type_6_13: bool = (acff == 3i);
override override_type_6_14: bool = (acff == 1i);
override override_type_6_15: bool = (acff == 2i);
override override_type_6_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_17: bool = (discard_mode == 1i);
override override_type_6_18: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e112 = (*sceneColor)[0u];
    let _e114 = (*sceneColor)[1u];
    let _e116 = (*sceneColor)[2u];
    let _e121 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e112, max(_e114, _e116)), 0f, 1f), 0f, 0f, clamp(_e121, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e112 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e112 + 0.5f));
    let _e117 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e119 = fogType;
    let _e122 = fogType;
    return (((_e117 > 0.5f) && (_e119 >= 1i)) && (_e122 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e112 = wired_advanced_fog_enabled_u0028_();
    if !(_e112) {
        return 0f;
    }
    let _e115 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e115, 0.000001f));
    let _e120 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e120 + 0.5f));
    let _e123 = fogType_1;
    if (_e123 == 1i) {
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e127 <= 0f) {
            return 0f;
        }
        let _e129 = viewDepth;
        let _e132 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e129 / _e132), 0f, 1f);
    }
    let _e137 = unnamed.advancedFogColorDensity[3u];
    let _e139 = viewDepth;
    opticalDepth = (max(_e137, 0f) * _e139);
    let _e141 = fogType_1;
    if (_e141 == 2i) {
        let _e143 = opticalDepth;
        return clamp((1f - exp(-(_e143))), 0f, 1f);
    }
    let _e148 = opticalDepth;
    let _e149 = opticalDepth;
    return clamp((1f - exp(-((_e148 * _e149)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e116 = (*worldDepth);
    let _e117 = (*receiver);
    let _e118 = (*bias);
    world = select(1f, 0.88f, (_e116 < (_e117 - _e118)));
    let _e122 = world;
    let _e123 = (*shell);
    let _e124 = world;
    filtered = (_e122 + ((_e123 - _e124) * 0.35f));
    let _e128 = (*opaque);
    let _e129 = filtered;
    let _e131 = (*opaque);
    let _e132 = filtered;
    return select(_e132, _e131, (_e128 < _e129));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_373_: bool;

    let _e116 = (*receiver_1);
    let _e117 = (*bias_1);
    z = (_e116 - _e117);
    let _e119 = (*worldDepth_1);
    let _e120 = z;
    world_1 = select(1f, 0.88f, (_e119 < _e120));
    let _e123 = (*modelDepth);
    let _e124 = z;
    let _e125 = (_e123 >= _e124);
    phi_373_ = _e125;
    if !(_e125) {
        let _e127 = (*worldDepth_1);
        let _e128 = (*modelDepth);
        let _e130 = (*worldDepth_1);
        let _e131 = z;
        phi_373_ = ((_e127 > _e128) && (_e130 < _e131));
    }
    let _e135 = phi_373_;
    if _e135 {
        let _e136 = world_1;
        return _e136;
    }
    let _e137 = (*receiver_1);
    let _e138 = (*modelDepth);
    gap = ((_e137 - _e138) * 8192f);
    let _e141 = world_1;
    let _e142 = gap;
    return (_e141 * (0.48f + (0.52f * smoothstep(80f, 112f, _e142))));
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

    let _e145 = (*receiver_2);
    let _e146 = (*bias_2);
    z_1 = (_e145 - _e146);
    let _e148 = (*d00_);
    let _e149 = z_1;
    let _e151 = (*d10_);
    let _e152 = z_1;
    let _e155 = (*d01_);
    let _e156 = z_1;
    let _e159 = (*d11_);
    let _e160 = z_1;
    if ((((_e148 >= _e149) && (_e151 >= _e152)) && (_e155 >= _e156)) && (_e159 >= _e160)) {
        let _e163 = (*worldDepth_2);
        let _e164 = z_1;
        return select(1f, 0.88f, (_e163 < _e164));
    }
    let _e167 = (*worldDepth_2);
    param = _e167;
    let _e168 = (*d00_);
    param_1 = _e168;
    let _e169 = (*receiver_2);
    param_2 = _e169;
    let _e170 = (*bias_2);
    param_3 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e171;
    let _e172 = (*worldDepth_2);
    param_4 = _e172;
    let _e173 = (*d10_);
    param_5 = _e173;
    let _e174 = (*receiver_2);
    param_6 = _e174;
    let _e175 = (*bias_2);
    param_7 = _e175;
    let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e176;
    let _e177 = (*worldDepth_2);
    param_8 = _e177;
    let _e178 = (*d01_);
    param_9 = _e178;
    let _e179 = (*receiver_2);
    param_10 = _e179;
    let _e180 = (*bias_2);
    param_11 = _e180;
    let _e181 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e181;
    let _e182 = (*worldDepth_2);
    param_12 = _e182;
    let _e183 = (*d11_);
    param_13 = _e183;
    let _e184 = (*receiver_2);
    param_14 = _e184;
    let _e185 = (*bias_2);
    param_15 = _e185;
    let _e186 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e186;
    let _e187 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e187);
    let _e189 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e189);
    let _e191 = a;
    let _e192 = b;
    let _e193 = a;
    let _e195 = (*x);
    row0_ = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = c;
    let _e199 = d;
    let _e200 = c;
    let _e202 = (*x);
    row1_ = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = row0_;
    let _e206 = row1_;
    let _e207 = row0_;
    let _e209 = (*y);
    mean = (_e205 + ((_e206 - _e207) * _e209));
    let _e212 = a;
    let _e213 = a;
    let _e215 = b;
    let _e216 = b;
    let _e218 = a;
    let _e219 = a;
    let _e222 = (*x);
    sq0_ = ((_e212 * _e213) + (((_e215 * _e216) - (_e218 * _e219)) * _e222));
    let _e225 = c;
    let _e226 = c;
    let _e228 = d;
    let _e229 = d;
    let _e231 = c;
    let _e232 = c;
    let _e235 = (*x);
    sq1_ = ((_e225 * _e226) + (((_e228 * _e229) - (_e231 * _e232)) * _e235));
    let _e238 = sq0_;
    let _e239 = sq1_;
    let _e240 = sq0_;
    let _e242 = (*y);
    let _e245 = mean;
    let _e246 = mean;
    variance = ((_e238 + ((_e239 - _e240) * _e242)) - (_e245 * _e246));
    let _e249 = mean;
    let _e250 = variance;
    return (_e249 - (1.75f * _e250));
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

    let _e123 = (*q);
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*q);
    let _e131 = (_e130 + vec3<i32>(1i, 0i, 0i));
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*q);
    let _e139 = (_e138 + vec3<i32>(0i, 1i, 0i));
    let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
    let _e146 = (*q);
    let _e147 = (_e146 + vec3<i32>(1i, 1i, 0i));
    let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
    let _e154 = (*world_2);
    param_16 = _e154;
    param_17 = _e129.x;
    param_18 = _e137.x;
    param_19 = _e145.x;
    param_20 = _e153.x;
    let _e160 = (*f)[0u];
    param_21 = _e160;
    let _e162 = (*f)[1u];
    param_22 = _e162;
    let _e163 = (*z_2);
    param_23 = _e163;
    let _e164 = (*bias_3);
    param_24 = _e164;
    let _e165 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e165;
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
        let _e137 = c_1;
        if (_e137 < 3i) {
            let _e139 = c_1;
            let _e142 = unnamed.cascadeMVP[_e139];
            let _e143 = (*worldPos);
            p = (_e142 * vec4<f32>(_e143.x, _e143.y, _e143.z, 1f)).xyz;
            let _e151 = p[0u];
            let _e154 = p[1u];
            let _e157 = (max(abs(_e151), abs(_e154)) >= 0.99f);
            phi_647_ = _e157;
            if !(_e157) {
                let _e160 = p[2u];
                phi_647_ = (_e160 <= 0f);
            }
            let _e163 = phi_647_;
            phi_654_ = _e163;
            if !(_e163) {
                let _e166 = p[2u];
                phi_654_ = (_e166 >= 1f);
            }
            let _e169 = phi_654_;
            if _e169 {
                continue;
            }
            let _e170 = c_1;
            (*outCascade) = _e170;
            let _e171 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e171).y;
            let _e174 = p;
            let _e178 = edge;
            texel = ((_e174.xy + vec2(1f)) * (0.5f * f32(_e178)));
            let _e182 = texel;
            let _e183 = vec2<i32>(_e182);
            let _e184 = c_1;
            let _e187 = vec3<i32>(_e183.x, _e183.y, _e184);
            let _e193 = textureLoad(shadowMap, vec2<i32>(_e187.x, _e187.y), i32(_e187.z), 0i);
            world_3 = _e193.x;
            let _e195 = texel;
            let _e198 = vec2<i32>((_e195 - vec2(0.5f)));
            let _e199 = c_1;
            let _e203 = edge;
            q_1 = (vec3<i32>(_e198.x, _e198.y, _e199) + vec3<i32>(_e203, 0i, 0i));
            let _e206 = texel;
            f_1 = fract((_e206 - vec2(0.5f)));
            let _e210 = c_1;
            let _e211 = c_1;
            bias_4 = ((1.5f + (f32((_e210 * _e211)) * 2f)) / 8192f);
            let _e217 = q_1;
            param_25 = _e217;
            let _e218 = f_1;
            param_26 = _e218;
            let _e219 = world_3;
            param_27 = _e219;
            let _e221 = p[2u];
            param_28 = _e221;
            let _e222 = bias_4;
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
            let _e234 = world_3;
            param_32 = _e234;
            let _e236 = p[2u];
            param_33 = _e236;
            let _e237 = bias_4;
            param_34 = _e237;
            let _e238 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e238;
            let _e239 = opaque_1;
            param_35 = _e239;
            let _e240 = shell_1;
            param_36 = _e240;
            let _e241 = world_3;
            param_37 = _e241;
            let _e243 = p[2u];
            param_38 = _e243;
            let _e244 = bias_4;
            param_39 = _e244;
            let _e245 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e245;
        } else {
            break;
        }
        continuing {
            let _e246 = c_1;
            c_1 = (_e246 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e115 = (*rgb);
    let _e116 = shadowData_1;
    param_40 = _e116.xyz;
    let _e119 = shadowData_1[3u];
    param_41 = _e119;
    let _e120 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e121 = param_42;
    ignoredCascade = _e121;
    return (_e115 * _e120);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;

    if override_type_6_ {
        let _e114 = (*rgb_1);
        param_43 = _e114;
        let _e115 = frag_tex_coord0_1;
        param_44 = _e115;
        let _e116 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e116;
    }
    if override_type_6_1 {
        let _e117 = (*rgb_1);
        param_45 = _e117;
        let _e118 = frag_tex_coord1_1;
        param_46 = _e118;
        let _e119 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e119;
    }
    let _e120 = (*rgb_1);
    return _e120;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e112 = (*rgb_2);
    let _e115 = unnamed.worldLightParams[0u];
    boosted = (_e112 * _e115);
    let _e118 = boosted[0u];
    let _e120 = boosted[1u];
    let _e122 = boosted[2u];
    peak = max(_e118, max(_e120, _e122));
    let _e125 = peak;
    if (_e125 > 1f) {
        let _e127 = peak;
        let _e128 = boosted;
        boosted = (_e128 / vec3(_e127));
    }
    let _e131 = boosted;
    return _e131;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e113 = (*c_2);
    (*c_2) = max(_e113, vec3<f32>(0f, 0f, 0f));
    let _e115 = (*c_2);
    cutoff = (_e115 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e117 = (*c_2);
    lo = (_e117 / vec3(12.92f));
    let _e120 = (*c_2);
    hi = pow(((_e120 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e125 = hi;
    let _e126 = lo;
    let _e127 = cutoff;
    return mix(_e125, _e126, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e127));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e115 = (*role);
    let _e117 = (*role);
    let _e122 = unnamed.packed_indices[(_e115 / 4u)][(_e117 % 4u)];
    let _e125 = (*role);
    let _e127 = (*role);
    let _e132 = unnamed.packed_indices[(_e125 / 4u)][(_e127 % 4u)];
    let _e137 = (*uv);
    let _e138 = textureSample(wired_bindless_images[(_e122 & 4095u)], wired_bindless_samplers[((_e132 >> bitcast<u32>(12i)) & 255u)], _e137);
    c_3 = _e138;
    let _e139 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e139))) == 0i) {
        let _e144 = c_3;
        param_47 = _e144.xyz;
        let _e146 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e146.x;
        c_3[1u] = _e146.y;
        c_3[2u] = _e146.z;
    }
    let _e153 = (*slot);
    if (lightmap_slot == (_e153 + 1i)) {
        let _e156 = c_3;
        param_48 = _e156.xyz;
        let _e158 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e158.x;
        c_3[1u] = _e158.y;
        c_3[2u] = _e158.z;
    }
    let _e165 = c_3;
    return _e165;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_49: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_50: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_51: u32;
    var param_52: vec2<f32>;
    var param_53: i32;
    var sampledColor1_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_57: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_58: f32;
    var param_59: vec4<f32>;

    let _e141 = unnamed.packed_indices[0i][3u];
    let _e147 = unnamed.packed_indices[0i][3u];
    let _e152 = fog_tex_coord_1;
    let _e153 = textureSample(wired_bindless_images[(_e141 & 4095u)], wired_bindless_samplers[((_e147 >> bitcast<u32>(12i)) & 255u)], _e152);
    fog = _e153;
    let _e154 = frag_color0In_1;
    param_49 = _e154.xyz;
    let _e156 = sRGBToLinear_u0028_vf3_u003b((&param_49));
    let _e158 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e156.x, _e156.y, _e156.z, _e158);
    let _e163 = frag_color1In_1;
    param_50 = _e163.xyz;
    let _e165 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e167 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e165.x, _e165.y, _e165.z, _e167);
    param_51 = 0u;
    let _e172 = frag_tex_coord0_1;
    param_52 = _e172;
    param_53 = 0i;
    let _e173 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor0_ = _e173;
    param_54 = 1u;
    let _e174 = frag_tex_coord1_1;
    param_55 = _e174;
    param_56 = 1i;
    let _e175 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor1_ = _e175;
    let _e176 = sampledColor0_;
    let _e177 = frag_color0_;
    color0_ = (_e176 * _e177);
    if override_type_6_4 {
        let _e179 = sampledColor1_;
        let _e180 = frag_color1_;
        color1_ = (_e179 * _e180);
        let _e182 = color0_;
        let _e184 = color1_;
        let _e186 = (_e182.xyz + _e184.xyz);
        let _e188 = color0_[3u];
        let _e190 = color1_[3u];
        base = vec4<f32>(_e186.x, _e186.y, _e186.z, (_e188 * _e190));
    } else {
        if override_type_6_5 {
            let _e196 = sampledColor1_;
            let _e197 = frag_color1_;
            color1_1 = (_e196 * _e197);
            let _e200 = color0_[3u];
            let _e201 = color0_;
            color0_ = (_e201 * _e200);
            let _e204 = color1_1[3u];
            let _e205 = color1_1;
            color1_1 = (_e205 * _e204);
            let _e207 = color0_;
            let _e209 = color1_1;
            let _e211 = (_e207.xyz + _e209.xyz);
            let _e213 = color0_[3u];
            let _e215 = color1_1[3u];
            base = vec4<f32>(_e211.x, _e211.y, _e211.z, (_e213 * _e215));
        } else {
            if override_type_6_6 {
                let _e221 = sampledColor1_;
                let _e222 = frag_color1_;
                color1_2 = (_e221 * _e222);
                let _e225 = color0_[3u];
                let _e227 = color0_;
                color0_ = (_e227 * (1f - _e225));
                let _e230 = color1_2[3u];
                let _e232 = color1_2;
                color1_2 = (_e232 * (1f - _e230));
                let _e234 = color0_;
                let _e236 = color1_2;
                let _e238 = (_e234.xyz + _e236.xyz);
                let _e240 = color0_[3u];
                let _e242 = color1_2[3u];
                base = vec4<f32>(_e238.x, _e238.y, _e238.z, (_e240 * _e242));
            } else {
                if override_type_6_7 {
                    let _e248 = sampledColor1_;
                    let _e249 = frag_color1_;
                    color1_3 = (_e248 * _e249);
                    let _e251 = color0_;
                    let _e252 = color1_3;
                    let _e254 = color1_3[3u];
                    base = mix(_e251, _e252, vec4(_e254));
                } else {
                    if override_type_6_8 {
                        let _e257 = sampledColor1_;
                        let _e258 = frag_color1_;
                        color1_4 = (_e257 * _e258);
                        let _e260 = color1_4;
                        let _e261 = color0_;
                        let _e263 = color1_4[3u];
                        base = mix(_e260, _e261, vec4(_e263));
                    } else {
                        if override_type_6_9 {
                            let _e266 = sampledColor1_;
                            let _e267 = frag_color1_;
                            color1_5 = (_e266 * _e267);
                            let _e269 = color1_5;
                            let _e271 = color1_5[3u];
                            let _e274 = color0_;
                            base = ((_e269 + vec4(_e271)) * _e274);
                        } else {
                            let _e276 = sampledColor1_;
                            let _e277 = frag_color1_;
                            color1_6 = (_e276 * _e277);
                            let _e279 = color0_;
                            let _e281 = color1_6;
                            let _e283 = (_e279.xyz * _e281.xyz);
                            base[0u] = _e283.x;
                            base[1u] = _e283.y;
                            base[2u] = _e283.z;
                            let _e291 = color0_[3u];
                            let _e293 = color1_6[3u];
                            base[3u] = (_e291 * _e293);
                        }
                    }
                }
            }
        }
    }
    let _e296 = base;
    param_57 = _e296.xyz;
    let _e298 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_57));
    base[0u] = _e298.x;
    base[1u] = _e298.y;
    base[2u] = _e298.z;
    if override_type_6_10 {
        let _e307 = unnamed.worldLightParams[1u];
        wetness = clamp(_e307, 0f, 1f);
        let _e311 = unnamed.worldLightParams[2u];
        frost = clamp(_e311, 0f, 1f);
        let _e313 = base;
        luminance = dot(_e313.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e316 = wetness;
        let _e318 = base;
        let _e320 = (_e318.xyz * mix(1f, 0.82f, _e316));
        base[0u] = _e320.x;
        base[1u] = _e320.y;
        base[2u] = _e320.z;
        let _e327 = base;
        let _e329 = luminance;
        let _e331 = luminance;
        let _e333 = luminance;
        let _e335 = frost;
        let _e338 = mix(_e327.xyz, vec3<f32>((_e329 * 0.88f), (_e331 * 0.94f), _e333), vec3((_e335 * 0.55f)));
        base[0u] = _e338.x;
        base[1u] = _e338.y;
        base[2u] = _e338.z;
    }
    let _e347 = unnamed.materialFactors[0u];
    if (_e347 >= 0f) {
        let _e350 = unnamed.materialBaseColor;
        let _e351 = base;
        base = (_e351 * _e350);
    }
    let _e353 = color0_;
    let _e356 = unnamed.emissionRadiance;
    let _e359 = base;
    let _e361 = (_e359.xyz + (_e353.xyz * _e356.xyz));
    base[0u] = _e361.x;
    base[1u] = _e361.y;
    base[2u] = _e361.z;
    let _e368 = wired_advanced_fog_enabled_u0028_();
    if _e368 {
        let _e369 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e369;
        if override_type_6_11 {
            let _e370 = fogAmount;
            let _e372 = base;
            let _e374 = (_e372.xyz * (1f - _e370));
            base[0u] = _e374.x;
            base[1u] = _e374.y;
            base[2u] = _e374.z;
        } else {
            if override_type_6_12 {
                let _e381 = fogAmount;
                let _e383 = base;
                base = (_e383 * (1f - _e381));
            } else {
                if override_type_6_13 {
                    let _e385 = fogAmount;
                    let _e388 = base[3u];
                    base[3u] = (_e388 * (1f - _e385));
                } else {
                    let _e391 = base;
                    let _e394 = unnamed.advancedFogColorDensity;
                    let _e396 = fogAmount;
                    let _e398 = mix(_e391.xyz, _e394.xyz, vec3(_e396));
                    base[0u] = _e398.x;
                    base[1u] = _e398.y;
                    base[2u] = _e398.z;
                }
            }
        }
    } else {
        if override_type_6_14 {
            let _e405 = base;
            let _e408 = fog[3u];
            let _e410 = (_e405.xyz * (1f - _e408));
            base[0u] = _e410.x;
            base[1u] = _e410.y;
            base[2u] = _e410.z;
        } else {
            if override_type_6_15 {
                let _e417 = base;
                let _e419 = fog[3u];
                base = (_e417 * (1f - _e419));
            } else {
                if override_type_6_16 {
                    let _e423 = base[3u];
                    let _e425 = fog[3u];
                    base[3u] = (_e423 * (1f - _e425));
                } else {
                    let _e429 = base;
                    let _e430 = fog;
                    let _e432 = unnamed.fogColor;
                    let _e435 = fog[3u];
                    base = mix(_e429, (_e430 * _e432), vec4(_e435));
                }
            }
        }
    }
    if override_type_6_17 {
        let _e439 = base[3u];
        if (_e439 == 0f) {
            discard;
        }
    } else {
        if override_type_6_18 {
            let _e441 = base;
            let _e443 = base;
            if (dot(_e441.xyz, _e443.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e447 = base;
    out_color = _e447;
    param_58 = 1f;
    let _e448 = base;
    param_59 = _e448;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_58), (&param_59));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
