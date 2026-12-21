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
override override_type_6_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_2: bool = (discard_mode == 1i);
override override_type_6_3: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e88 = (*sceneColor)[0u];
    let _e90 = (*sceneColor)[1u];
    let _e92 = (*sceneColor)[2u];
    let _e97 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e88, max(_e90, _e92)), 0f, 1f), 0f, 0f, clamp(_e97, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e88 + 0.5f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e95 = fogType;
    let _e98 = fogType;
    return (((_e93 > 0.5f) && (_e95 >= 1i)) && (_e98 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e88 = wired_advanced_fog_enabled_u0028_();
    if !(_e88) {
        return 0f;
    }
    let _e91 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e91, 0.000001f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e96 + 0.5f));
    let _e99 = fogType_1;
    if (_e99 == 1i) {
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e103 <= 0f) {
            return 0f;
        }
        let _e105 = viewDepth;
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e105 / _e108), 0f, 1f);
    }
    let _e113 = unnamed.advancedFogColorDensity[3u];
    let _e115 = viewDepth;
    opticalDepth = (max(_e113, 0f) * _e115);
    let _e117 = fogType_1;
    if (_e117 == 2i) {
        let _e119 = opticalDepth;
        return clamp((1f - exp(-(_e119))), 0f, 1f);
    }
    let _e124 = opticalDepth;
    let _e125 = opticalDepth;
    return clamp((1f - exp(-((_e124 * _e125)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e92 = (*worldDepth);
    let _e93 = (*receiver);
    let _e94 = (*bias);
    world = select(1f, 0.88f, (_e92 < (_e93 - _e94)));
    let _e98 = world;
    let _e99 = (*shell);
    let _e100 = world;
    filtered = (_e98 + ((_e99 - _e100) * 0.35f));
    let _e104 = (*opaque);
    let _e105 = filtered;
    let _e107 = (*opaque);
    let _e108 = filtered;
    return select(_e108, _e107, (_e104 < _e105));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_381_: bool;

    let _e92 = (*receiver_1);
    let _e93 = (*bias_1);
    z = (_e92 - _e93);
    let _e95 = (*worldDepth_1);
    let _e96 = z;
    world_1 = select(1f, 0.88f, (_e95 < _e96));
    let _e99 = (*modelDepth);
    let _e100 = z;
    let _e101 = (_e99 >= _e100);
    phi_381_ = _e101;
    if !(_e101) {
        let _e103 = (*worldDepth_1);
        let _e104 = (*modelDepth);
        let _e106 = (*worldDepth_1);
        let _e107 = z;
        phi_381_ = ((_e103 > _e104) && (_e106 < _e107));
    }
    let _e111 = phi_381_;
    if _e111 {
        let _e112 = world_1;
        return _e112;
    }
    let _e113 = (*receiver_1);
    let _e114 = (*modelDepth);
    gap = ((_e113 - _e114) * 8192f);
    let _e117 = world_1;
    let _e118 = gap;
    return (_e117 * (0.48f + (0.52f * smoothstep(80f, 112f, _e118))));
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

    let _e121 = (*receiver_2);
    let _e122 = (*bias_2);
    z_1 = (_e121 - _e122);
    let _e124 = (*d00_);
    let _e125 = z_1;
    let _e127 = (*d10_);
    let _e128 = z_1;
    let _e131 = (*d01_);
    let _e132 = z_1;
    let _e135 = (*d11_);
    let _e136 = z_1;
    if ((((_e124 >= _e125) && (_e127 >= _e128)) && (_e131 >= _e132)) && (_e135 >= _e136)) {
        let _e139 = (*worldDepth_2);
        let _e140 = z_1;
        return select(1f, 0.88f, (_e139 < _e140));
    }
    let _e143 = (*worldDepth_2);
    param = _e143;
    let _e144 = (*d00_);
    param_1 = _e144;
    let _e145 = (*receiver_2);
    param_2 = _e145;
    let _e146 = (*bias_2);
    param_3 = _e146;
    let _e147 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e147;
    let _e148 = (*worldDepth_2);
    param_4 = _e148;
    let _e149 = (*d10_);
    param_5 = _e149;
    let _e150 = (*receiver_2);
    param_6 = _e150;
    let _e151 = (*bias_2);
    param_7 = _e151;
    let _e152 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e152;
    let _e153 = (*worldDepth_2);
    param_8 = _e153;
    let _e154 = (*d01_);
    param_9 = _e154;
    let _e155 = (*receiver_2);
    param_10 = _e155;
    let _e156 = (*bias_2);
    param_11 = _e156;
    let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e157;
    let _e158 = (*worldDepth_2);
    param_12 = _e158;
    let _e159 = (*d11_);
    param_13 = _e159;
    let _e160 = (*receiver_2);
    param_14 = _e160;
    let _e161 = (*bias_2);
    param_15 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e162;
    let _e163 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e163);
    let _e165 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e165);
    let _e167 = a;
    let _e168 = b;
    let _e169 = a;
    let _e171 = (*x);
    row0_ = (_e167 + ((_e168 - _e169) * _e171));
    let _e174 = c;
    let _e175 = d;
    let _e176 = c;
    let _e178 = (*x);
    row1_ = (_e174 + ((_e175 - _e176) * _e178));
    let _e181 = row0_;
    let _e182 = row1_;
    let _e183 = row0_;
    let _e185 = (*y);
    mean = (_e181 + ((_e182 - _e183) * _e185));
    let _e188 = a;
    let _e189 = a;
    let _e191 = b;
    let _e192 = b;
    let _e194 = a;
    let _e195 = a;
    let _e198 = (*x);
    sq0_ = ((_e188 * _e189) + (((_e191 * _e192) - (_e194 * _e195)) * _e198));
    let _e201 = c;
    let _e202 = c;
    let _e204 = d;
    let _e205 = d;
    let _e207 = c;
    let _e208 = c;
    let _e211 = (*x);
    sq1_ = ((_e201 * _e202) + (((_e204 * _e205) - (_e207 * _e208)) * _e211));
    let _e214 = sq0_;
    let _e215 = sq1_;
    let _e216 = sq0_;
    let _e218 = (*y);
    let _e221 = mean;
    let _e222 = mean;
    variance = ((_e214 + ((_e215 - _e216) * _e218)) - (_e221 * _e222));
    let _e225 = mean;
    let _e226 = variance;
    return (_e225 - (1.75f * _e226));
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

    let _e99 = (*q);
    let _e105 = textureLoad(shadowMap, vec2<i32>(_e99.x, _e99.y), i32(_e99.z), 0i);
    let _e106 = (*q);
    let _e107 = (_e106 + vec3<i32>(1i, 0i, 0i));
    let _e113 = textureLoad(shadowMap, vec2<i32>(_e107.x, _e107.y), i32(_e107.z), 0i);
    let _e114 = (*q);
    let _e115 = (_e114 + vec3<i32>(0i, 1i, 0i));
    let _e121 = textureLoad(shadowMap, vec2<i32>(_e115.x, _e115.y), i32(_e115.z), 0i);
    let _e122 = (*q);
    let _e123 = (_e122 + vec3<i32>(1i, 1i, 0i));
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*world_2);
    param_16 = _e130;
    param_17 = _e105.x;
    param_18 = _e113.x;
    param_19 = _e121.x;
    param_20 = _e129.x;
    let _e136 = (*f)[0u];
    param_21 = _e136;
    let _e138 = (*f)[1u];
    param_22 = _e138;
    let _e139 = (*z_2);
    param_23 = _e139;
    let _e140 = (*bias_3);
    param_24 = _e140;
    let _e141 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e141;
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
        let _e113 = c_1;
        if (_e113 < 3i) {
            let _e115 = c_1;
            let _e118 = unnamed.cascadeMVP[_e115];
            let _e119 = (*worldPos);
            p = (_e118 * vec4<f32>(_e119.x, _e119.y, _e119.z, 1f)).xyz;
            let _e127 = p[0u];
            let _e130 = p[1u];
            let _e133 = (max(abs(_e127), abs(_e130)) >= 0.99f);
            phi_655_ = _e133;
            if !(_e133) {
                let _e136 = p[2u];
                phi_655_ = (_e136 <= 0f);
            }
            let _e139 = phi_655_;
            phi_662_ = _e139;
            if !(_e139) {
                let _e142 = p[2u];
                phi_662_ = (_e142 >= 1f);
            }
            let _e145 = phi_662_;
            if _e145 {
                continue;
            }
            let _e146 = c_1;
            (*outCascade) = _e146;
            let _e147 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e147).y;
            let _e150 = p;
            let _e154 = edge;
            texel = ((_e150.xy + vec2(1f)) * (0.5f * f32(_e154)));
            let _e158 = texel;
            let _e159 = vec2<i32>(_e158);
            let _e160 = c_1;
            let _e163 = vec3<i32>(_e159.x, _e159.y, _e160);
            let _e169 = textureLoad(shadowMap, vec2<i32>(_e163.x, _e163.y), i32(_e163.z), 0i);
            world_3 = _e169.x;
            let _e171 = texel;
            let _e174 = vec2<i32>((_e171 - vec2(0.5f)));
            let _e175 = c_1;
            let _e179 = edge;
            q_1 = (vec3<i32>(_e174.x, _e174.y, _e175) + vec3<i32>(_e179, 0i, 0i));
            let _e182 = texel;
            f_1 = fract((_e182 - vec2(0.5f)));
            let _e186 = c_1;
            let _e187 = c_1;
            bias_4 = ((1.5f + (f32((_e186 * _e187)) * 2f)) / 8192f);
            let _e193 = q_1;
            param_25 = _e193;
            let _e194 = f_1;
            param_26 = _e194;
            let _e195 = world_3;
            param_27 = _e195;
            let _e197 = p[2u];
            param_28 = _e197;
            let _e198 = bias_4;
            param_29 = _e198;
            let _e199 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e199;
            let _e202 = unnamed.cascadeSplits[3u];
            if (_e202 <= 0f) {
                let _e204 = opaque_1;
                return _e204;
            }
            let _e205 = q_1;
            let _e206 = edge;
            param_30 = (_e205 + vec3<i32>(_e206, 0i, 0i));
            let _e209 = f_1;
            param_31 = _e209;
            let _e210 = world_3;
            param_32 = _e210;
            let _e212 = p[2u];
            param_33 = _e212;
            let _e213 = bias_4;
            param_34 = _e213;
            let _e214 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e214;
            let _e215 = opaque_1;
            param_35 = _e215;
            let _e216 = shell_1;
            param_36 = _e216;
            let _e217 = world_3;
            param_37 = _e217;
            let _e219 = p[2u];
            param_38 = _e219;
            let _e220 = bias_4;
            param_39 = _e220;
            let _e221 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e221;
        } else {
            break;
        }
        continuing {
            let _e222 = c_1;
            c_1 = (_e222 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e91 = (*rgb);
    let _e92 = shadowData_1;
    param_40 = _e92.xyz;
    let _e95 = shadowData_1[3u];
    param_41 = _e95;
    let _e96 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e97 = param_42;
    ignoredCascade = _e97;
    return (_e91 * _e96);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e86 = (*staticLighting);
    return (_e86 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e89 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e89) {
        let _e91 = (*rgb_1);
        return _e91;
    }
    if override_type_6_ {
        let _e92 = (*rgb_1);
        param_44 = _e92;
        let _e93 = frag_tex_coord0_1;
        param_45 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e94;
    }
    let _e95 = (*rgb_1);
    return _e95;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e88 = (*rgb_2);
    let _e91 = unnamed.worldLightParams[0u];
    boosted = (_e88 * _e91);
    let _e94 = boosted[0u];
    let _e96 = boosted[1u];
    let _e98 = boosted[2u];
    peak = max(_e94, max(_e96, _e98));
    let _e101 = peak;
    if (_e101 > 1f) {
        let _e103 = peak;
        let _e104 = boosted;
        boosted = (_e104 / vec3(_e103));
    }
    let _e107 = boosted;
    return _e107;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e89 = (*c_2);
    (*c_2) = max(_e89, vec3<f32>(0f, 0f, 0f));
    let _e91 = (*c_2);
    cutoff = (_e91 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e93 = (*c_2);
    lo = (_e93 / vec3(12.92f));
    let _e96 = (*c_2);
    hi = pow(((_e96 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e101 = hi;
    let _e102 = lo;
    let _e103 = cutoff;
    return mix(_e101, _e102, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e103));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e113 = (*uv);
    let _e114 = textureSample(wired_bindless_images[(_e98 & 4095u)], wired_bindless_samplers[((_e108 >> bitcast<u32>(12i)) & 255u)], _e113);
    c_3 = _e114;
    let _e115 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e115))) == 0i) {
        let _e120 = c_3;
        param_46 = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e122.x;
        c_3[1u] = _e122.y;
        c_3[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_3;
        param_47 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e134.x;
        c_3[1u] = _e134.y;
        c_3[2u] = _e134.z;
    }
    let _e141 = c_3;
    return _e141;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_48: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_49: u32;
    var param_50: vec2<f32>;
    var param_51: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_52: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_53: f32;
    var param_54: vec4<f32>;
    var phi_854_: bool;

    let _e100 = frag_color0In_1;
    param_48 = _e100.xyz;
    let _e102 = sRGBToLinear_u0028_vf3_u003b((&param_48));
    let _e104 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e102.x, _e102.y, _e102.z, _e104);
    param_49 = 0u;
    let _e109 = frag_tex_coord0_1;
    param_50 = _e109;
    param_51 = 0i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    sampledColor0_ = _e110;
    let _e111 = sampledColor0_;
    let _e112 = frag_color0_;
    color0_ = (_e111 * _e112);
    let _e114 = color0_;
    base = _e114;
    let _e115 = color0_;
    base = _e115;
    let _e116 = base;
    param_52 = _e116.xyz;
    let _e118 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_52));
    base[0u] = _e118.x;
    base[1u] = _e118.y;
    base[2u] = _e118.z;
    phi_854_ = override_type_6_1;
    if override_type_6_1 {
        let _e126 = unnamed.worldLightParams;
        phi_854_ = any((_e126.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e131 = phi_854_;
    if _e131 {
        let _e134 = unnamed.worldLightParams[1u];
        wetness = clamp(_e134, 0f, 1f);
        let _e138 = unnamed.worldLightParams[2u];
        frost = clamp(_e138, 0f, 1f);
        let _e140 = base;
        luminance = dot(_e140.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e143 = wetness;
        let _e145 = base;
        let _e147 = (_e145.xyz * mix(1f, 0.82f, _e143));
        base[0u] = _e147.x;
        base[1u] = _e147.y;
        base[2u] = _e147.z;
        let _e154 = base;
        let _e156 = luminance;
        let _e158 = luminance;
        let _e160 = luminance;
        let _e162 = frost;
        let _e165 = mix(_e154.xyz, vec3<f32>((_e156 * 0.88f), (_e158 * 0.94f), _e160), vec3((_e162 * 0.55f)));
        base[0u] = _e165.x;
        base[1u] = _e165.y;
        base[2u] = _e165.z;
    }
    let _e174 = unnamed.materialFactors[0u];
    if (_e174 >= 0f) {
        let _e177 = unnamed.materialBaseColor;
        let _e178 = base;
        base = (_e178 * _e177);
    }
    let _e180 = color0_;
    let _e183 = unnamed.emissionRadiance;
    let _e186 = base;
    let _e188 = (_e186.xyz + (_e180.xyz * _e183.xyz));
    base[0u] = _e188.x;
    base[1u] = _e188.y;
    base[2u] = _e188.z;
    let _e195 = wired_advanced_fog_enabled_u0028_();
    if _e195 {
        let _e196 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e196;
        let _e197 = base;
        let _e200 = unnamed.advancedFogColorDensity;
        let _e202 = fogAmount;
        let _e204 = mix(_e197.xyz, _e200.xyz, vec3(_e202));
        base[0u] = _e204.x;
        base[1u] = _e204.y;
        base[2u] = _e204.z;
    }
    if override_type_6_2 {
        let _e212 = base[3u];
        if (_e212 == 0f) {
            discard;
        }
    } else {
        if override_type_6_3 {
            let _e214 = base;
            let _e216 = base;
            if (dot(_e214.xyz, _e216.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e220 = base;
    out_color = _e220;
    param_53 = 1f;
    let _e221 = base;
    param_54 = _e221;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_53), (&param_54));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
