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
    let _e96 = (*sceneColor)[0u];
    let _e98 = (*sceneColor)[1u];
    let _e100 = (*sceneColor)[2u];
    let _e105 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e96, max(_e98, _e100)), 0f, 1f), 0f, 0f, clamp(_e105, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e96 + 0.5f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e103 = fogType;
    let _e106 = fogType;
    return (((_e101 > 0.5f) && (_e103 >= 1i)) && (_e106 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e96 = wired_advanced_fog_enabled_u0028_();
    if !(_e96) {
        return 0f;
    }
    let _e99 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e99, 0.000001f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e104 + 0.5f));
    let _e107 = fogType_1;
    if (_e107 == 1i) {
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e111 <= 0f) {
            return 0f;
        }
        let _e113 = viewDepth;
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e113 / _e116), 0f, 1f);
    }
    let _e121 = unnamed.advancedFogColorDensity[3u];
    let _e123 = viewDepth;
    opticalDepth = (max(_e121, 0f) * _e123);
    let _e125 = fogType_1;
    if (_e125 == 2i) {
        let _e127 = opticalDepth;
        return clamp((1f - exp(-(_e127))), 0f, 1f);
    }
    let _e132 = opticalDepth;
    let _e133 = opticalDepth;
    return clamp((1f - exp(-((_e132 * _e133)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e100 = (*worldDepth);
    let _e101 = (*receiver);
    let _e102 = (*bias);
    world = select(1f, 0.88f, (_e100 < (_e101 - _e102)));
    let _e106 = world;
    let _e107 = (*shell);
    let _e108 = world;
    filtered = (_e106 + ((_e107 - _e108) * 0.35f));
    let _e112 = (*opaque);
    let _e113 = filtered;
    let _e115 = (*opaque);
    let _e116 = filtered;
    return select(_e116, _e115, (_e112 < _e113));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_373_: bool;

    let _e100 = (*receiver_1);
    let _e101 = (*bias_1);
    z = (_e100 - _e101);
    let _e103 = (*worldDepth_1);
    let _e104 = z;
    world_1 = select(1f, 0.88f, (_e103 < _e104));
    let _e107 = (*modelDepth);
    let _e108 = z;
    let _e109 = (_e107 >= _e108);
    phi_373_ = _e109;
    if !(_e109) {
        let _e111 = (*worldDepth_1);
        let _e112 = (*modelDepth);
        let _e114 = (*worldDepth_1);
        let _e115 = z;
        phi_373_ = ((_e111 > _e112) && (_e114 < _e115));
    }
    let _e119 = phi_373_;
    if _e119 {
        let _e120 = world_1;
        return _e120;
    }
    let _e121 = (*receiver_1);
    let _e122 = (*modelDepth);
    gap = ((_e121 - _e122) * 8192f);
    let _e125 = world_1;
    let _e126 = gap;
    return (_e125 * (0.48f + (0.52f * smoothstep(80f, 112f, _e126))));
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

    let _e129 = (*receiver_2);
    let _e130 = (*bias_2);
    z_1 = (_e129 - _e130);
    let _e132 = (*d00_);
    let _e133 = z_1;
    let _e135 = (*d10_);
    let _e136 = z_1;
    let _e139 = (*d01_);
    let _e140 = z_1;
    let _e143 = (*d11_);
    let _e144 = z_1;
    if ((((_e132 >= _e133) && (_e135 >= _e136)) && (_e139 >= _e140)) && (_e143 >= _e144)) {
        let _e147 = (*worldDepth_2);
        let _e148 = z_1;
        return select(1f, 0.88f, (_e147 < _e148));
    }
    let _e151 = (*worldDepth_2);
    param = _e151;
    let _e152 = (*d00_);
    param_1 = _e152;
    let _e153 = (*receiver_2);
    param_2 = _e153;
    let _e154 = (*bias_2);
    param_3 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e155;
    let _e156 = (*worldDepth_2);
    param_4 = _e156;
    let _e157 = (*d10_);
    param_5 = _e157;
    let _e158 = (*receiver_2);
    param_6 = _e158;
    let _e159 = (*bias_2);
    param_7 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e160;
    let _e161 = (*worldDepth_2);
    param_8 = _e161;
    let _e162 = (*d01_);
    param_9 = _e162;
    let _e163 = (*receiver_2);
    param_10 = _e163;
    let _e164 = (*bias_2);
    param_11 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e165;
    let _e166 = (*worldDepth_2);
    param_12 = _e166;
    let _e167 = (*d11_);
    param_13 = _e167;
    let _e168 = (*receiver_2);
    param_14 = _e168;
    let _e169 = (*bias_2);
    param_15 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e170;
    let _e171 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e171);
    let _e173 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e173);
    let _e175 = a;
    let _e176 = b;
    let _e177 = a;
    let _e179 = (*x);
    row0_ = (_e175 + ((_e176 - _e177) * _e179));
    let _e182 = c;
    let _e183 = d;
    let _e184 = c;
    let _e186 = (*x);
    row1_ = (_e182 + ((_e183 - _e184) * _e186));
    let _e189 = row0_;
    let _e190 = row1_;
    let _e191 = row0_;
    let _e193 = (*y);
    mean = (_e189 + ((_e190 - _e191) * _e193));
    let _e196 = a;
    let _e197 = a;
    let _e199 = b;
    let _e200 = b;
    let _e202 = a;
    let _e203 = a;
    let _e206 = (*x);
    sq0_ = ((_e196 * _e197) + (((_e199 * _e200) - (_e202 * _e203)) * _e206));
    let _e209 = c;
    let _e210 = c;
    let _e212 = d;
    let _e213 = d;
    let _e215 = c;
    let _e216 = c;
    let _e219 = (*x);
    sq1_ = ((_e209 * _e210) + (((_e212 * _e213) - (_e215 * _e216)) * _e219));
    let _e222 = sq0_;
    let _e223 = sq1_;
    let _e224 = sq0_;
    let _e226 = (*y);
    let _e229 = mean;
    let _e230 = mean;
    variance = ((_e222 + ((_e223 - _e224) * _e226)) - (_e229 * _e230));
    let _e233 = mean;
    let _e234 = variance;
    return (_e233 - (1.75f * _e234));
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

    let _e107 = (*q);
    let _e113 = textureLoad(shadowMap, vec2<i32>(_e107.x, _e107.y), i32(_e107.z), 0i);
    let _e114 = (*q);
    let _e115 = (_e114 + vec3<i32>(1i, 0i, 0i));
    let _e121 = textureLoad(shadowMap, vec2<i32>(_e115.x, _e115.y), i32(_e115.z), 0i);
    let _e122 = (*q);
    let _e123 = (_e122 + vec3<i32>(0i, 1i, 0i));
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*q);
    let _e131 = (_e130 + vec3<i32>(1i, 1i, 0i));
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*world_2);
    param_16 = _e138;
    param_17 = _e113.x;
    param_18 = _e121.x;
    param_19 = _e129.x;
    param_20 = _e137.x;
    let _e144 = (*f)[0u];
    param_21 = _e144;
    let _e146 = (*f)[1u];
    param_22 = _e146;
    let _e147 = (*z_2);
    param_23 = _e147;
    let _e148 = (*bias_3);
    param_24 = _e148;
    let _e149 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e149;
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
        let _e121 = c_1;
        if (_e121 < 3i) {
            let _e123 = c_1;
            let _e126 = unnamed.cascadeMVP[_e123];
            let _e127 = (*worldPos);
            p = (_e126 * vec4<f32>(_e127.x, _e127.y, _e127.z, 1f)).xyz;
            let _e135 = p[0u];
            let _e138 = p[1u];
            let _e141 = (max(abs(_e135), abs(_e138)) >= 0.99f);
            phi_647_ = _e141;
            if !(_e141) {
                let _e144 = p[2u];
                phi_647_ = (_e144 <= 0f);
            }
            let _e147 = phi_647_;
            phi_654_ = _e147;
            if !(_e147) {
                let _e150 = p[2u];
                phi_654_ = (_e150 >= 1f);
            }
            let _e153 = phi_654_;
            if _e153 {
                continue;
            }
            let _e154 = c_1;
            (*outCascade) = _e154;
            let _e155 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e155).y;
            let _e158 = p;
            let _e162 = edge;
            texel = ((_e158.xy + vec2(1f)) * (0.5f * f32(_e162)));
            let _e166 = texel;
            let _e167 = vec2<i32>(_e166);
            let _e168 = c_1;
            let _e171 = vec3<i32>(_e167.x, _e167.y, _e168);
            let _e177 = textureLoad(shadowMap, vec2<i32>(_e171.x, _e171.y), i32(_e171.z), 0i);
            world_3 = _e177.x;
            let _e179 = texel;
            let _e182 = vec2<i32>((_e179 - vec2(0.5f)));
            let _e183 = c_1;
            let _e187 = edge;
            q_1 = (vec3<i32>(_e182.x, _e182.y, _e183) + vec3<i32>(_e187, 0i, 0i));
            let _e190 = texel;
            f_1 = fract((_e190 - vec2(0.5f)));
            let _e194 = c_1;
            let _e195 = c_1;
            bias_4 = ((1.5f + (f32((_e194 * _e195)) * 2f)) / 8192f);
            let _e201 = q_1;
            param_25 = _e201;
            let _e202 = f_1;
            param_26 = _e202;
            let _e203 = world_3;
            param_27 = _e203;
            let _e205 = p[2u];
            param_28 = _e205;
            let _e206 = bias_4;
            param_29 = _e206;
            let _e207 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e207;
            let _e210 = unnamed.cascadeSplits[3u];
            if (_e210 <= 0f) {
                let _e212 = opaque_1;
                return _e212;
            }
            let _e213 = q_1;
            let _e214 = edge;
            param_30 = (_e213 + vec3<i32>(_e214, 0i, 0i));
            let _e217 = f_1;
            param_31 = _e217;
            let _e218 = world_3;
            param_32 = _e218;
            let _e220 = p[2u];
            param_33 = _e220;
            let _e221 = bias_4;
            param_34 = _e221;
            let _e222 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e222;
            let _e223 = opaque_1;
            param_35 = _e223;
            let _e224 = shell_1;
            param_36 = _e224;
            let _e225 = world_3;
            param_37 = _e225;
            let _e227 = p[2u];
            param_38 = _e227;
            let _e228 = bias_4;
            param_39 = _e228;
            let _e229 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e229;
        } else {
            break;
        }
        continuing {
            let _e230 = c_1;
            c_1 = (_e230 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e99 = (*rgb);
    let _e100 = shadowData_1;
    param_40 = _e100.xyz;
    let _e103 = shadowData_1[3u];
    param_41 = _e103;
    let _e104 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e105 = param_42;
    ignoredCascade = _e105;
    return (_e99 * _e104);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    if override_type_6_ {
        let _e96 = (*rgb_1);
        param_43 = _e96;
        let _e97 = frag_tex_coord0_1;
        param_44 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e98;
    }
    let _e99 = (*rgb_1);
    return _e99;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e96 = (*rgb_2);
    let _e99 = unnamed.worldLightParams[0u];
    boosted = (_e96 * _e99);
    let _e102 = boosted[0u];
    let _e104 = boosted[1u];
    let _e106 = boosted[2u];
    peak = max(_e102, max(_e104, _e106));
    let _e109 = peak;
    if (_e109 > 1f) {
        let _e111 = peak;
        let _e112 = boosted;
        boosted = (_e112 / vec3(_e111));
    }
    let _e115 = boosted;
    return _e115;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e97 = (*c_2);
    (*c_2) = max(_e97, vec3<f32>(0f, 0f, 0f));
    let _e99 = (*c_2);
    cutoff = (_e99 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e101 = (*c_2);
    lo = (_e101 / vec3(12.92f));
    let _e104 = (*c_2);
    hi = pow(((_e104 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e109 = hi;
    let _e110 = lo;
    let _e111 = cutoff;
    return mix(_e109, _e110, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e111));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e121 = (*uv);
    let _e122 = textureSample(wired_bindless_images[(_e106 & 4095u)], wired_bindless_samplers[((_e116 >> bitcast<u32>(12i)) & 255u)], _e121);
    c_3 = _e122;
    let _e123 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e123))) == 0i) {
        let _e128 = c_3;
        param_45 = _e128.xyz;
        let _e130 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_3[0u] = _e130.x;
        c_3[1u] = _e130.y;
        c_3[2u] = _e130.z;
    }
    let _e137 = (*slot);
    if (lightmap_slot == (_e137 + 1i)) {
        let _e140 = c_3;
        param_46 = _e140.xyz;
        let _e142 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e142.x;
        c_3[1u] = _e142.y;
        c_3[2u] = _e142.z;
    }
    let _e149 = c_3;
    return _e149;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_47: u32;
    var param_48: vec2<f32>;
    var param_49: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_50: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_51: f32;
    var param_52: vec4<f32>;

    let _e110 = unnamed.packed_indices[0i][3u];
    let _e116 = unnamed.packed_indices[0i][3u];
    let _e121 = fog_tex_coord_1;
    let _e122 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e116 >> bitcast<u32>(12i)) & 255u)], _e121);
    fog = _e122;
    param_47 = 0u;
    let _e123 = frag_tex_coord0_1;
    param_48 = _e123;
    param_49 = 0i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    sampledColor0_ = _e124;
    let _e125 = sampledColor0_;
    color0_ = _e125;
    let _e126 = color0_;
    base = _e126;
    let _e127 = color0_;
    base = _e127;
    let _e128 = base;
    param_50 = _e128.xyz;
    let _e130 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_50));
    base[0u] = _e130.x;
    base[1u] = _e130.y;
    base[2u] = _e130.z;
    if override_type_6_1 {
        let _e139 = unnamed.worldLightParams[1u];
        wetness = clamp(_e139, 0f, 1f);
        let _e143 = unnamed.worldLightParams[2u];
        frost = clamp(_e143, 0f, 1f);
        let _e145 = base;
        luminance = dot(_e145.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e148 = wetness;
        let _e150 = base;
        let _e152 = (_e150.xyz * mix(1f, 0.82f, _e148));
        base[0u] = _e152.x;
        base[1u] = _e152.y;
        base[2u] = _e152.z;
        let _e159 = base;
        let _e161 = luminance;
        let _e163 = luminance;
        let _e165 = luminance;
        let _e167 = frost;
        let _e170 = mix(_e159.xyz, vec3<f32>((_e161 * 0.88f), (_e163 * 0.94f), _e165), vec3((_e167 * 0.55f)));
        base[0u] = _e170.x;
        base[1u] = _e170.y;
        base[2u] = _e170.z;
    }
    let _e179 = unnamed.materialFactors[0u];
    if (_e179 >= 0f) {
        let _e182 = unnamed.materialBaseColor;
        let _e183 = base;
        base = (_e183 * _e182);
    }
    let _e185 = color0_;
    let _e188 = unnamed.emissionRadiance;
    let _e191 = base;
    let _e193 = (_e191.xyz + (_e185.xyz * _e188.xyz));
    base[0u] = _e193.x;
    base[1u] = _e193.y;
    base[2u] = _e193.z;
    let _e200 = wired_advanced_fog_enabled_u0028_();
    if _e200 {
        let _e201 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e201;
        if override_type_6_2 {
            let _e202 = fogAmount;
            let _e204 = base;
            let _e206 = (_e204.xyz * (1f - _e202));
            base[0u] = _e206.x;
            base[1u] = _e206.y;
            base[2u] = _e206.z;
        } else {
            if override_type_6_3 {
                let _e213 = fogAmount;
                let _e215 = base;
                base = (_e215 * (1f - _e213));
            } else {
                if override_type_6_4 {
                    let _e217 = fogAmount;
                    let _e220 = base[3u];
                    base[3u] = (_e220 * (1f - _e217));
                } else {
                    let _e223 = base;
                    let _e226 = unnamed.advancedFogColorDensity;
                    let _e228 = fogAmount;
                    let _e230 = mix(_e223.xyz, _e226.xyz, vec3(_e228));
                    base[0u] = _e230.x;
                    base[1u] = _e230.y;
                    base[2u] = _e230.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e237 = base;
            let _e240 = fog[3u];
            let _e242 = (_e237.xyz * (1f - _e240));
            base[0u] = _e242.x;
            base[1u] = _e242.y;
            base[2u] = _e242.z;
        } else {
            if override_type_6_6 {
                let _e249 = base;
                let _e251 = fog[3u];
                base = (_e249 * (1f - _e251));
            } else {
                if override_type_6_7 {
                    let _e255 = base[3u];
                    let _e257 = fog[3u];
                    base[3u] = (_e255 * (1f - _e257));
                } else {
                    let _e261 = base;
                    let _e262 = fog;
                    let _e264 = unnamed.fogColor;
                    let _e267 = fog[3u];
                    base = mix(_e261, (_e262 * _e264), vec4(_e267));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e271 = base[3u];
        if (_e271 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e273 = base;
            let _e275 = base;
            if (dot(_e273.xyz, _e275.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e279 = base;
    out_color = _e279;
    param_51 = 1f;
    let _e280 = base;
    param_52 = _e280;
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
