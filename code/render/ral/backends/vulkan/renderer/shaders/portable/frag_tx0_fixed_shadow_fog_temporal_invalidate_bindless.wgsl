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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_2: bool = (acff == 1i);
override override_type_6_3: bool = (acff == 2i);
override override_type_6_4: bool = (acff == 3i);
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e98 = (*sceneColor)[0u];
    let _e100 = (*sceneColor)[1u];
    let _e102 = (*sceneColor)[2u];
    let _e107 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e98, max(_e100, _e102)), 0f, 1f), 0f, 0f, clamp(_e107, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e98 + 0.5f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e105 = fogType;
    let _e108 = fogType;
    return (((_e103 > 0.5f) && (_e105 >= 1i)) && (_e108 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e98 = wired_advanced_fog_enabled_u0028_();
    if !(_e98) {
        return 0f;
    }
    let _e101 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e101, 0.000001f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e106 + 0.5f));
    let _e109 = fogType_1;
    if (_e109 == 1i) {
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e113 <= 0f) {
            return 0f;
        }
        let _e115 = viewDepth;
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e115 / _e118), 0f, 1f);
    }
    let _e123 = unnamed.advancedFogColorDensity[3u];
    let _e125 = viewDepth;
    opticalDepth = (max(_e123, 0f) * _e125);
    let _e127 = fogType_1;
    if (_e127 == 2i) {
        let _e129 = opticalDepth;
        return clamp((1f - exp(-(_e129))), 0f, 1f);
    }
    let _e134 = opticalDepth;
    let _e135 = opticalDepth;
    return clamp((1f - exp(-((_e134 * _e135)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e102 = (*worldDepth);
    let _e103 = (*receiver);
    let _e104 = (*bias);
    world = select(1f, 0.88f, (_e102 < (_e103 - _e104)));
    let _e108 = world;
    let _e109 = (*shell);
    let _e110 = world;
    filtered = (_e108 + ((_e109 - _e110) * 0.35f));
    let _e114 = (*opaque);
    let _e115 = filtered;
    let _e117 = (*opaque);
    let _e118 = filtered;
    return select(_e118, _e117, (_e114 < _e115));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_373_: bool;

    let _e102 = (*receiver_1);
    let _e103 = (*bias_1);
    z = (_e102 - _e103);
    let _e105 = (*worldDepth_1);
    let _e106 = z;
    world_1 = select(1f, 0.88f, (_e105 < _e106));
    let _e109 = (*modelDepth);
    let _e110 = z;
    let _e111 = (_e109 >= _e110);
    phi_373_ = _e111;
    if !(_e111) {
        let _e113 = (*worldDepth_1);
        let _e114 = (*modelDepth);
        let _e116 = (*worldDepth_1);
        let _e117 = z;
        phi_373_ = ((_e113 > _e114) && (_e116 < _e117));
    }
    let _e121 = phi_373_;
    if _e121 {
        let _e122 = world_1;
        return _e122;
    }
    let _e123 = (*receiver_1);
    let _e124 = (*modelDepth);
    gap = ((_e123 - _e124) * 8192f);
    let _e127 = world_1;
    let _e128 = gap;
    return (_e127 * (0.48f + (0.52f * smoothstep(80f, 112f, _e128))));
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

    let _e131 = (*receiver_2);
    let _e132 = (*bias_2);
    z_1 = (_e131 - _e132);
    let _e134 = (*d00_);
    let _e135 = z_1;
    let _e137 = (*d10_);
    let _e138 = z_1;
    let _e141 = (*d01_);
    let _e142 = z_1;
    let _e145 = (*d11_);
    let _e146 = z_1;
    if ((((_e134 >= _e135) && (_e137 >= _e138)) && (_e141 >= _e142)) && (_e145 >= _e146)) {
        let _e149 = (*worldDepth_2);
        let _e150 = z_1;
        return select(1f, 0.88f, (_e149 < _e150));
    }
    let _e153 = (*worldDepth_2);
    param = _e153;
    let _e154 = (*d00_);
    param_1 = _e154;
    let _e155 = (*receiver_2);
    param_2 = _e155;
    let _e156 = (*bias_2);
    param_3 = _e156;
    let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e157;
    let _e158 = (*worldDepth_2);
    param_4 = _e158;
    let _e159 = (*d10_);
    param_5 = _e159;
    let _e160 = (*receiver_2);
    param_6 = _e160;
    let _e161 = (*bias_2);
    param_7 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e162;
    let _e163 = (*worldDepth_2);
    param_8 = _e163;
    let _e164 = (*d01_);
    param_9 = _e164;
    let _e165 = (*receiver_2);
    param_10 = _e165;
    let _e166 = (*bias_2);
    param_11 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e167;
    let _e168 = (*worldDepth_2);
    param_12 = _e168;
    let _e169 = (*d11_);
    param_13 = _e169;
    let _e170 = (*receiver_2);
    param_14 = _e170;
    let _e171 = (*bias_2);
    param_15 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e172;
    let _e173 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e173);
    let _e175 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e175);
    let _e177 = a;
    let _e178 = b;
    let _e179 = a;
    let _e181 = (*x);
    row0_ = (_e177 + ((_e178 - _e179) * _e181));
    let _e184 = c;
    let _e185 = d;
    let _e186 = c;
    let _e188 = (*x);
    row1_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = row0_;
    let _e192 = row1_;
    let _e193 = row0_;
    let _e195 = (*y);
    mean = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = a;
    let _e199 = a;
    let _e201 = b;
    let _e202 = b;
    let _e204 = a;
    let _e205 = a;
    let _e208 = (*x);
    sq0_ = ((_e198 * _e199) + (((_e201 * _e202) - (_e204 * _e205)) * _e208));
    let _e211 = c;
    let _e212 = c;
    let _e214 = d;
    let _e215 = d;
    let _e217 = c;
    let _e218 = c;
    let _e221 = (*x);
    sq1_ = ((_e211 * _e212) + (((_e214 * _e215) - (_e217 * _e218)) * _e221));
    let _e224 = sq0_;
    let _e225 = sq1_;
    let _e226 = sq0_;
    let _e228 = (*y);
    let _e231 = mean;
    let _e232 = mean;
    variance = ((_e224 + ((_e225 - _e226) * _e228)) - (_e231 * _e232));
    let _e235 = mean;
    let _e236 = variance;
    return (_e235 - (1.75f * _e236));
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

    let _e109 = (*q);
    let _e115 = textureLoad(shadowMap, vec2<i32>(_e109.x, _e109.y), i32(_e109.z), 0i);
    let _e116 = (*q);
    let _e117 = (_e116 + vec3<i32>(1i, 0i, 0i));
    let _e123 = textureLoad(shadowMap, vec2<i32>(_e117.x, _e117.y), i32(_e117.z), 0i);
    let _e124 = (*q);
    let _e125 = (_e124 + vec3<i32>(0i, 1i, 0i));
    let _e131 = textureLoad(shadowMap, vec2<i32>(_e125.x, _e125.y), i32(_e125.z), 0i);
    let _e132 = (*q);
    let _e133 = (_e132 + vec3<i32>(1i, 1i, 0i));
    let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
    let _e140 = (*world_2);
    param_16 = _e140;
    param_17 = _e115.x;
    param_18 = _e123.x;
    param_19 = _e131.x;
    param_20 = _e139.x;
    let _e146 = (*f)[0u];
    param_21 = _e146;
    let _e148 = (*f)[1u];
    param_22 = _e148;
    let _e149 = (*z_2);
    param_23 = _e149;
    let _e150 = (*bias_3);
    param_24 = _e150;
    let _e151 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e151;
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
        let _e123 = c_1;
        if (_e123 < 3i) {
            let _e125 = c_1;
            let _e128 = unnamed.cascadeMVP[_e125];
            let _e129 = (*worldPos);
            p = (_e128 * vec4<f32>(_e129.x, _e129.y, _e129.z, 1f)).xyz;
            let _e137 = p[0u];
            let _e140 = p[1u];
            let _e143 = (max(abs(_e137), abs(_e140)) >= 0.99f);
            phi_647_ = _e143;
            if !(_e143) {
                let _e146 = p[2u];
                phi_647_ = (_e146 <= 0f);
            }
            let _e149 = phi_647_;
            phi_654_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_654_ = (_e152 >= 1f);
            }
            let _e155 = phi_654_;
            if _e155 {
                continue;
            }
            let _e156 = c_1;
            (*outCascade) = _e156;
            let _e157 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e157).y;
            let _e160 = p;
            let _e164 = edge;
            texel = ((_e160.xy + vec2(1f)) * (0.5f * f32(_e164)));
            let _e168 = texel;
            let _e169 = vec2<i32>(_e168);
            let _e170 = c_1;
            let _e173 = vec3<i32>(_e169.x, _e169.y, _e170);
            let _e179 = textureLoad(shadowMap, vec2<i32>(_e173.x, _e173.y), i32(_e173.z), 0i);
            world_3 = _e179.x;
            let _e181 = texel;
            let _e184 = vec2<i32>((_e181 - vec2(0.5f)));
            let _e185 = c_1;
            let _e189 = edge;
            q_1 = (vec3<i32>(_e184.x, _e184.y, _e185) + vec3<i32>(_e189, 0i, 0i));
            let _e192 = texel;
            f_1 = fract((_e192 - vec2(0.5f)));
            let _e196 = c_1;
            let _e197 = c_1;
            bias_4 = ((1.5f + (f32((_e196 * _e197)) * 2f)) / 8192f);
            let _e203 = q_1;
            param_25 = _e203;
            let _e204 = f_1;
            param_26 = _e204;
            let _e205 = world_3;
            param_27 = _e205;
            let _e207 = p[2u];
            param_28 = _e207;
            let _e208 = bias_4;
            param_29 = _e208;
            let _e209 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e209;
            let _e212 = unnamed.cascadeSplits[3u];
            if (_e212 <= 0f) {
                let _e214 = opaque_1;
                return _e214;
            }
            let _e215 = q_1;
            let _e216 = edge;
            param_30 = (_e215 + vec3<i32>(_e216, 0i, 0i));
            let _e219 = f_1;
            param_31 = _e219;
            let _e220 = world_3;
            param_32 = _e220;
            let _e222 = p[2u];
            param_33 = _e222;
            let _e223 = bias_4;
            param_34 = _e223;
            let _e224 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e224;
            let _e225 = opaque_1;
            param_35 = _e225;
            let _e226 = shell_1;
            param_36 = _e226;
            let _e227 = world_3;
            param_37 = _e227;
            let _e229 = p[2u];
            param_38 = _e229;
            let _e230 = bias_4;
            param_39 = _e230;
            let _e231 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e231;
        } else {
            break;
        }
        continuing {
            let _e232 = c_1;
            c_1 = (_e232 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e101 = (*rgb);
    let _e102 = shadowData_1;
    param_40 = _e102.xyz;
    let _e105 = shadowData_1[3u];
    param_41 = _e105;
    let _e106 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e107 = param_42;
    ignoredCascade = _e107;
    return (_e101 * _e106);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    if override_type_6_ {
        let _e98 = (*rgb_1);
        param_43 = _e98;
        let _e99 = frag_tex_coord0_1;
        param_44 = _e99;
        let _e100 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e100;
    }
    let _e101 = (*rgb_1);
    return _e101;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb_2);
    let _e101 = unnamed.worldLightParams[0u];
    boosted = (_e98 * _e101);
    let _e104 = boosted[0u];
    let _e106 = boosted[1u];
    let _e108 = boosted[2u];
    peak = max(_e104, max(_e106, _e108));
    let _e111 = peak;
    if (_e111 > 1f) {
        let _e113 = peak;
        let _e114 = boosted;
        boosted = (_e114 / vec3(_e113));
    }
    let _e117 = boosted;
    return _e117;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e99 = (*c_2);
    (*c_2) = max(_e99, vec3<f32>(0f, 0f, 0f));
    let _e101 = (*c_2);
    cutoff = (_e101 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e103 = (*c_2);
    lo = (_e103 / vec3(12.92f));
    let _e106 = (*c_2);
    hi = pow(((_e106 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e111 = hi;
    let _e112 = lo;
    let _e113 = cutoff;
    return mix(_e111, _e112, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e113));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e123 = (*uv);
    let _e124 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    c_3 = _e124;
    let _e125 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e125))) == 0i) {
        let _e130 = c_3;
        param_45 = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_3[0u] = _e132.x;
        c_3[1u] = _e132.y;
        c_3[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_3;
        param_46 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e144.x;
        c_3[1u] = _e144.y;
        c_3[2u] = _e144.z;
    }
    let _e151 = c_3;
    return _e151;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_47: u32;
    var param_48: vec2<f32>;
    var param_49: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_50: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_51: f32;
    var param_52: vec4<f32>;

    let _e113 = unnamed.packed_indices[0i][3u];
    let _e119 = unnamed.packed_indices[0i][3u];
    let _e124 = fog_tex_coord_1;
    let _e125 = textureSample(wired_bindless_images[(_e113 & 4095u)], wired_bindless_samplers[((_e119 >> bitcast<u32>(12i)) & 255u)], _e124);
    fog = _e125;
    param_47 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_48 = _e126;
    param_49 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e127;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e132 = sampledColor0_;
    let _e133 = frag_color;
    color0_ = (_e132 * _e133);
    let _e135 = color0_;
    base = _e135;
    let _e136 = color0_;
    base = _e136;
    let _e137 = base;
    param_50 = _e137.xyz;
    let _e139 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_50));
    base[0u] = _e139.x;
    base[1u] = _e139.y;
    base[2u] = _e139.z;
    if override_type_6_1 {
        let _e148 = unnamed.worldLightParams[1u];
        wetness = clamp(_e148, 0f, 1f);
        let _e152 = unnamed.worldLightParams[2u];
        frost = clamp(_e152, 0f, 1f);
        let _e154 = base;
        luminance = dot(_e154.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e157 = wetness;
        let _e159 = base;
        let _e161 = (_e159.xyz * mix(1f, 0.82f, _e157));
        base[0u] = _e161.x;
        base[1u] = _e161.y;
        base[2u] = _e161.z;
        let _e168 = base;
        let _e170 = luminance;
        let _e172 = luminance;
        let _e174 = luminance;
        let _e176 = frost;
        let _e179 = mix(_e168.xyz, vec3<f32>((_e170 * 0.88f), (_e172 * 0.94f), _e174), vec3((_e176 * 0.55f)));
        base[0u] = _e179.x;
        base[1u] = _e179.y;
        base[2u] = _e179.z;
    }
    let _e188 = unnamed.materialFactors[0u];
    if (_e188 >= 0f) {
        let _e191 = unnamed.materialBaseColor;
        let _e192 = base;
        base = (_e192 * _e191);
    }
    let _e194 = color0_;
    let _e197 = unnamed.emissionRadiance;
    let _e200 = base;
    let _e202 = (_e200.xyz + (_e194.xyz * _e197.xyz));
    base[0u] = _e202.x;
    base[1u] = _e202.y;
    base[2u] = _e202.z;
    let _e209 = wired_advanced_fog_enabled_u0028_();
    if _e209 {
        let _e210 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e210;
        if override_type_6_2 {
            let _e211 = fogAmount;
            let _e213 = base;
            let _e215 = (_e213.xyz * (1f - _e211));
            base[0u] = _e215.x;
            base[1u] = _e215.y;
            base[2u] = _e215.z;
        } else {
            if override_type_6_3 {
                let _e222 = fogAmount;
                let _e224 = base;
                base = (_e224 * (1f - _e222));
            } else {
                if override_type_6_4 {
                    let _e226 = fogAmount;
                    let _e229 = base[3u];
                    base[3u] = (_e229 * (1f - _e226));
                } else {
                    let _e232 = base;
                    let _e235 = unnamed.advancedFogColorDensity;
                    let _e237 = fogAmount;
                    let _e239 = mix(_e232.xyz, _e235.xyz, vec3(_e237));
                    base[0u] = _e239.x;
                    base[1u] = _e239.y;
                    base[2u] = _e239.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e246 = base;
            let _e249 = fog[3u];
            let _e251 = (_e246.xyz * (1f - _e249));
            base[0u] = _e251.x;
            base[1u] = _e251.y;
            base[2u] = _e251.z;
        } else {
            if override_type_6_6 {
                let _e258 = base;
                let _e260 = fog[3u];
                base = (_e258 * (1f - _e260));
            } else {
                if override_type_6_7 {
                    let _e264 = base[3u];
                    let _e266 = fog[3u];
                    base[3u] = (_e264 * (1f - _e266));
                } else {
                    let _e270 = base;
                    let _e271 = fog;
                    let _e273 = unnamed.fogColor;
                    let _e276 = fog[3u];
                    base = mix(_e270, (_e271 * _e273), vec4(_e276));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e280 = base[3u];
        if (_e280 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e282 = base;
            let _e284 = base;
            if (dot(_e282.xyz, _e284.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e288 = base;
    out_color = _e288;
    param_51 = 1f;
    let _e289 = base;
    param_52 = _e289;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_51), (&param_52));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
