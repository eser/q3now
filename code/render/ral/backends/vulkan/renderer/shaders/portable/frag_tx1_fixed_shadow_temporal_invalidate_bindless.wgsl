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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_5: bool = (discard_mode == 1i);
override override_type_6_6: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e94 = (*sceneColor)[0u];
    let _e96 = (*sceneColor)[1u];
    let _e98 = (*sceneColor)[2u];
    let _e103 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e94, max(_e96, _e98)), 0f, 1f), 0f, 0f, clamp(_e103, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e94 + 0.5f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e101 = fogType;
    let _e104 = fogType;
    return (((_e99 > 0.5f) && (_e101 >= 1i)) && (_e104 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e94 = wired_advanced_fog_enabled_u0028_();
    if !(_e94) {
        return 0f;
    }
    let _e97 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e97, 0.000001f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e102 + 0.5f));
    let _e105 = fogType_1;
    if (_e105 == 1i) {
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e109 <= 0f) {
            return 0f;
        }
        let _e111 = viewDepth;
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e111 / _e114), 0f, 1f);
    }
    let _e119 = unnamed.advancedFogColorDensity[3u];
    let _e121 = viewDepth;
    opticalDepth = (max(_e119, 0f) * _e121);
    let _e123 = fogType_1;
    if (_e123 == 2i) {
        let _e125 = opticalDepth;
        return clamp((1f - exp(-(_e125))), 0f, 1f);
    }
    let _e130 = opticalDepth;
    let _e131 = opticalDepth;
    return clamp((1f - exp(-((_e130 * _e131)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e98 = (*worldDepth);
    let _e99 = (*receiver);
    let _e100 = (*bias);
    world = select(1f, 0.88f, (_e98 < (_e99 - _e100)));
    let _e104 = world;
    let _e105 = (*shell);
    let _e106 = world;
    filtered = (_e104 + ((_e105 - _e106) * 0.35f));
    let _e110 = (*opaque);
    let _e111 = filtered;
    let _e113 = (*opaque);
    let _e114 = filtered;
    return select(_e114, _e113, (_e110 < _e111));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_381_: bool;

    let _e98 = (*receiver_1);
    let _e99 = (*bias_1);
    z = (_e98 - _e99);
    let _e101 = (*worldDepth_1);
    let _e102 = z;
    world_1 = select(1f, 0.88f, (_e101 < _e102));
    let _e105 = (*modelDepth);
    let _e106 = z;
    let _e107 = (_e105 >= _e106);
    phi_381_ = _e107;
    if !(_e107) {
        let _e109 = (*worldDepth_1);
        let _e110 = (*modelDepth);
        let _e112 = (*worldDepth_1);
        let _e113 = z;
        phi_381_ = ((_e109 > _e110) && (_e112 < _e113));
    }
    let _e117 = phi_381_;
    if _e117 {
        let _e118 = world_1;
        return _e118;
    }
    let _e119 = (*receiver_1);
    let _e120 = (*modelDepth);
    gap = ((_e119 - _e120) * 8192f);
    let _e123 = world_1;
    let _e124 = gap;
    return (_e123 * (0.48f + (0.52f * smoothstep(80f, 112f, _e124))));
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

    let _e127 = (*receiver_2);
    let _e128 = (*bias_2);
    z_1 = (_e127 - _e128);
    let _e130 = (*d00_);
    let _e131 = z_1;
    let _e133 = (*d10_);
    let _e134 = z_1;
    let _e137 = (*d01_);
    let _e138 = z_1;
    let _e141 = (*d11_);
    let _e142 = z_1;
    if ((((_e130 >= _e131) && (_e133 >= _e134)) && (_e137 >= _e138)) && (_e141 >= _e142)) {
        let _e145 = (*worldDepth_2);
        let _e146 = z_1;
        return select(1f, 0.88f, (_e145 < _e146));
    }
    let _e149 = (*worldDepth_2);
    param = _e149;
    let _e150 = (*d00_);
    param_1 = _e150;
    let _e151 = (*receiver_2);
    param_2 = _e151;
    let _e152 = (*bias_2);
    param_3 = _e152;
    let _e153 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e153;
    let _e154 = (*worldDepth_2);
    param_4 = _e154;
    let _e155 = (*d10_);
    param_5 = _e155;
    let _e156 = (*receiver_2);
    param_6 = _e156;
    let _e157 = (*bias_2);
    param_7 = _e157;
    let _e158 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e158;
    let _e159 = (*worldDepth_2);
    param_8 = _e159;
    let _e160 = (*d01_);
    param_9 = _e160;
    let _e161 = (*receiver_2);
    param_10 = _e161;
    let _e162 = (*bias_2);
    param_11 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e163;
    let _e164 = (*worldDepth_2);
    param_12 = _e164;
    let _e165 = (*d11_);
    param_13 = _e165;
    let _e166 = (*receiver_2);
    param_14 = _e166;
    let _e167 = (*bias_2);
    param_15 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e168;
    let _e169 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e169);
    let _e171 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e171);
    let _e173 = a;
    let _e174 = b;
    let _e175 = a;
    let _e177 = (*x);
    row0_ = (_e173 + ((_e174 - _e175) * _e177));
    let _e180 = c;
    let _e181 = d;
    let _e182 = c;
    let _e184 = (*x);
    row1_ = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = row0_;
    let _e188 = row1_;
    let _e189 = row0_;
    let _e191 = (*y);
    mean = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = a;
    let _e195 = a;
    let _e197 = b;
    let _e198 = b;
    let _e200 = a;
    let _e201 = a;
    let _e204 = (*x);
    sq0_ = ((_e194 * _e195) + (((_e197 * _e198) - (_e200 * _e201)) * _e204));
    let _e207 = c;
    let _e208 = c;
    let _e210 = d;
    let _e211 = d;
    let _e213 = c;
    let _e214 = c;
    let _e217 = (*x);
    sq1_ = ((_e207 * _e208) + (((_e210 * _e211) - (_e213 * _e214)) * _e217));
    let _e220 = sq0_;
    let _e221 = sq1_;
    let _e222 = sq0_;
    let _e224 = (*y);
    let _e227 = mean;
    let _e228 = mean;
    variance = ((_e220 + ((_e221 - _e222) * _e224)) - (_e227 * _e228));
    let _e231 = mean;
    let _e232 = variance;
    return (_e231 - (1.75f * _e232));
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

    let _e105 = (*q);
    let _e111 = textureLoad(shadowMap, vec2<i32>(_e105.x, _e105.y), i32(_e105.z), 0i);
    let _e112 = (*q);
    let _e113 = (_e112 + vec3<i32>(1i, 0i, 0i));
    let _e119 = textureLoad(shadowMap, vec2<i32>(_e113.x, _e113.y), i32(_e113.z), 0i);
    let _e120 = (*q);
    let _e121 = (_e120 + vec3<i32>(0i, 1i, 0i));
    let _e127 = textureLoad(shadowMap, vec2<i32>(_e121.x, _e121.y), i32(_e121.z), 0i);
    let _e128 = (*q);
    let _e129 = (_e128 + vec3<i32>(1i, 1i, 0i));
    let _e135 = textureLoad(shadowMap, vec2<i32>(_e129.x, _e129.y), i32(_e129.z), 0i);
    let _e136 = (*world_2);
    param_16 = _e136;
    param_17 = _e111.x;
    param_18 = _e119.x;
    param_19 = _e127.x;
    param_20 = _e135.x;
    let _e142 = (*f)[0u];
    param_21 = _e142;
    let _e144 = (*f)[1u];
    param_22 = _e144;
    let _e145 = (*z_2);
    param_23 = _e145;
    let _e146 = (*bias_3);
    param_24 = _e146;
    let _e147 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e147;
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
        let _e119 = c_1;
        if (_e119 < 3i) {
            let _e121 = c_1;
            let _e124 = unnamed.cascadeMVP[_e121];
            let _e125 = (*worldPos);
            p = (_e124 * vec4<f32>(_e125.x, _e125.y, _e125.z, 1f)).xyz;
            let _e133 = p[0u];
            let _e136 = p[1u];
            let _e139 = (max(abs(_e133), abs(_e136)) >= 0.99f);
            phi_655_ = _e139;
            if !(_e139) {
                let _e142 = p[2u];
                phi_655_ = (_e142 <= 0f);
            }
            let _e145 = phi_655_;
            phi_662_ = _e145;
            if !(_e145) {
                let _e148 = p[2u];
                phi_662_ = (_e148 >= 1f);
            }
            let _e151 = phi_662_;
            if _e151 {
                continue;
            }
            let _e152 = c_1;
            (*outCascade) = _e152;
            let _e153 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e153).y;
            let _e156 = p;
            let _e160 = edge;
            texel = ((_e156.xy + vec2(1f)) * (0.5f * f32(_e160)));
            let _e164 = texel;
            let _e165 = vec2<i32>(_e164);
            let _e166 = c_1;
            let _e169 = vec3<i32>(_e165.x, _e165.y, _e166);
            let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
            world_3 = _e175.x;
            let _e177 = texel;
            let _e180 = vec2<i32>((_e177 - vec2(0.5f)));
            let _e181 = c_1;
            let _e185 = edge;
            q_1 = (vec3<i32>(_e180.x, _e180.y, _e181) + vec3<i32>(_e185, 0i, 0i));
            let _e188 = texel;
            f_1 = fract((_e188 - vec2(0.5f)));
            let _e192 = c_1;
            let _e193 = c_1;
            bias_4 = ((1.5f + (f32((_e192 * _e193)) * 2f)) / 8192f);
            let _e199 = q_1;
            param_25 = _e199;
            let _e200 = f_1;
            param_26 = _e200;
            let _e201 = world_3;
            param_27 = _e201;
            let _e203 = p[2u];
            param_28 = _e203;
            let _e204 = bias_4;
            param_29 = _e204;
            let _e205 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e205;
            let _e208 = unnamed.cascadeSplits[3u];
            if (_e208 <= 0f) {
                let _e210 = opaque_1;
                return _e210;
            }
            let _e211 = q_1;
            let _e212 = edge;
            param_30 = (_e211 + vec3<i32>(_e212, 0i, 0i));
            let _e215 = f_1;
            param_31 = _e215;
            let _e216 = world_3;
            param_32 = _e216;
            let _e218 = p[2u];
            param_33 = _e218;
            let _e219 = bias_4;
            param_34 = _e219;
            let _e220 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e220;
            let _e221 = opaque_1;
            param_35 = _e221;
            let _e222 = shell_1;
            param_36 = _e222;
            let _e223 = world_3;
            param_37 = _e223;
            let _e225 = p[2u];
            param_38 = _e225;
            let _e226 = bias_4;
            param_39 = _e226;
            let _e227 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e227;
        } else {
            break;
        }
        continuing {
            let _e228 = c_1;
            c_1 = (_e228 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e97 = (*rgb);
    let _e98 = shadowData_1;
    param_40 = _e98.xyz;
    let _e101 = shadowData_1[3u];
    param_41 = _e101;
    let _e102 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e103 = param_42;
    ignoredCascade = _e103;
    return (_e97 * _e102);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e92 = (*staticLighting);
    return (_e92 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e97 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e97) {
        let _e99 = (*rgb_1);
        return _e99;
    }
    if override_type_6_ {
        let _e100 = (*rgb_1);
        param_44 = _e100;
        let _e101 = frag_tex_coord0_1;
        param_45 = _e101;
        let _e102 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e102;
    }
    if override_type_6_1 {
        let _e103 = (*rgb_1);
        param_46 = _e103;
        let _e104 = frag_tex_coord1_1;
        param_47 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e105;
    }
    let _e106 = (*rgb_1);
    return _e106;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e94 = (*rgb_2);
    let _e97 = unnamed.worldLightParams[0u];
    boosted = (_e94 * _e97);
    let _e100 = boosted[0u];
    let _e102 = boosted[1u];
    let _e104 = boosted[2u];
    peak = max(_e100, max(_e102, _e104));
    let _e107 = peak;
    if (_e107 > 1f) {
        let _e109 = peak;
        let _e110 = boosted;
        boosted = (_e110 / vec3(_e109));
    }
    let _e113 = boosted;
    return _e113;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e95 = (*c_2);
    (*c_2) = max(_e95, vec3<f32>(0f, 0f, 0f));
    let _e97 = (*c_2);
    cutoff = (_e97 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e99 = (*c_2);
    lo = (_e99 / vec3(12.92f));
    let _e102 = (*c_2);
    hi = pow(((_e102 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e107 = hi;
    let _e108 = lo;
    let _e109 = cutoff;
    return mix(_e107, _e108, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e109));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e119 = (*uv);
    let _e120 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    c_3 = _e120;
    let _e121 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e121))) == 0i) {
        let _e126 = c_3;
        param_48 = _e126.xyz;
        let _e128 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e128.x;
        c_3[1u] = _e128.y;
        c_3[2u] = _e128.z;
    }
    let _e135 = (*slot);
    if (lightmap_slot == (_e135 + 1i)) {
        let _e138 = c_3;
        param_49 = _e138.xyz;
        let _e140 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e140.x;
        c_3[1u] = _e140.y;
        c_3[2u] = _e140.z;
    }
    let _e147 = c_3;
    return _e147;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_50: u32;
    var param_51: vec2<f32>;
    var param_52: i32;
    var sampledColor1_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_56: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_57: f32;
    var param_58: vec4<f32>;
    var phi_927_: bool;

    param_50 = 0u;
    let _e112 = frag_tex_coord0_1;
    param_51 = _e112;
    param_52 = 0i;
    let _e113 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor0_ = _e113;
    param_53 = 1u;
    let _e114 = frag_tex_coord1_1;
    param_54 = _e114;
    param_55 = 1i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor1_ = _e115;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e120 = sampledColor0_;
    let _e121 = frag_color;
    color0_ = (_e120 * _e121);
    if override_type_6_2 {
        let _e123 = sampledColor1_;
        color1_ = _e123;
        let _e124 = color0_;
        let _e126 = color1_;
        let _e128 = (_e124.xyz + _e126.xyz);
        let _e130 = color0_[3u];
        let _e132 = color1_[3u];
        base = vec4<f32>(_e128.x, _e128.y, _e128.z, (_e130 * _e132));
    } else {
        if override_type_6_3 {
            let _e138 = sampledColor1_;
            let _e139 = frag_color;
            color1_1 = (_e138 * _e139);
            let _e141 = color0_;
            let _e143 = color1_1;
            let _e145 = (_e141.xyz + _e143.xyz);
            let _e147 = color0_[3u];
            let _e149 = color1_1[3u];
            base = vec4<f32>(_e145.x, _e145.y, _e145.z, (_e147 * _e149));
        } else {
            let _e155 = sampledColor1_;
            let _e156 = frag_color;
            color1_2 = (_e155 * _e156);
            let _e158 = color0_;
            let _e160 = color1_2;
            let _e162 = (_e158.xyz * _e160.xyz);
            base[0u] = _e162.x;
            base[1u] = _e162.y;
            base[2u] = _e162.z;
            let _e170 = color0_[3u];
            let _e172 = color1_2[3u];
            base[3u] = (_e170 * _e172);
        }
    }
    let _e175 = base;
    param_56 = _e175.xyz;
    let _e177 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e177.x;
    base[1u] = _e177.y;
    base[2u] = _e177.z;
    phi_927_ = override_type_6_4;
    if override_type_6_4 {
        let _e185 = unnamed.worldLightParams;
        phi_927_ = any((_e185.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e190 = phi_927_;
    if _e190 {
        let _e193 = unnamed.worldLightParams[1u];
        wetness = clamp(_e193, 0f, 1f);
        let _e197 = unnamed.worldLightParams[2u];
        frost = clamp(_e197, 0f, 1f);
        let _e199 = base;
        luminance = dot(_e199.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e202 = wetness;
        let _e204 = base;
        let _e206 = (_e204.xyz * mix(1f, 0.82f, _e202));
        base[0u] = _e206.x;
        base[1u] = _e206.y;
        base[2u] = _e206.z;
        let _e213 = base;
        let _e215 = luminance;
        let _e217 = luminance;
        let _e219 = luminance;
        let _e221 = frost;
        let _e224 = mix(_e213.xyz, vec3<f32>((_e215 * 0.88f), (_e217 * 0.94f), _e219), vec3((_e221 * 0.55f)));
        base[0u] = _e224.x;
        base[1u] = _e224.y;
        base[2u] = _e224.z;
    }
    let _e233 = unnamed.materialFactors[0u];
    if (_e233 >= 0f) {
        let _e236 = unnamed.materialBaseColor;
        let _e237 = base;
        base = (_e237 * _e236);
    }
    let _e239 = color0_;
    let _e242 = unnamed.emissionRadiance;
    let _e245 = base;
    let _e247 = (_e245.xyz + (_e239.xyz * _e242.xyz));
    base[0u] = _e247.x;
    base[1u] = _e247.y;
    base[2u] = _e247.z;
    let _e254 = wired_advanced_fog_enabled_u0028_();
    if _e254 {
        let _e255 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e255;
        let _e256 = base;
        let _e259 = unnamed.advancedFogColorDensity;
        let _e261 = fogAmount;
        let _e263 = mix(_e256.xyz, _e259.xyz, vec3(_e261));
        base[0u] = _e263.x;
        base[1u] = _e263.y;
        base[2u] = _e263.z;
    }
    if override_type_6_5 {
        let _e271 = base[3u];
        if (_e271 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e273 = base;
            let _e275 = base;
            if (dot(_e273.xyz, _e275.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e279 = base;
    out_color = _e279;
    param_57 = 1f;
    let _e280 = base;
    param_58 = _e280;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_57), (&param_58));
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
