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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e93 = (*sceneColor)[0u];
    let _e95 = (*sceneColor)[1u];
    let _e97 = (*sceneColor)[2u];
    let _e102 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e93, max(_e95, _e97)), 0f, 1f), 0f, 0f, clamp(_e102, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e93 + 0.5f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e100 = fogType;
    let _e103 = fogType;
    return (((_e98 > 0.5f) && (_e100 >= 1i)) && (_e103 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e93 = wired_advanced_fog_enabled_u0028_();
    if !(_e93) {
        return 0f;
    }
    let _e96 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e96, 0.000001f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e101 + 0.5f));
    let _e104 = fogType_1;
    if (_e104 == 1i) {
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e108 <= 0f) {
            return 0f;
        }
        let _e110 = viewDepth;
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e110 / _e113), 0f, 1f);
    }
    let _e118 = unnamed.advancedFogColorDensity[3u];
    let _e120 = viewDepth;
    opticalDepth = (max(_e118, 0f) * _e120);
    let _e122 = fogType_1;
    if (_e122 == 2i) {
        let _e124 = opticalDepth;
        return clamp((1f - exp(-(_e124))), 0f, 1f);
    }
    let _e129 = opticalDepth;
    let _e130 = opticalDepth;
    return clamp((1f - exp(-((_e129 * _e130)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e97 = (*worldDepth);
    let _e98 = (*receiver);
    let _e99 = (*bias);
    world = select(1f, 0.88f, (_e97 < (_e98 - _e99)));
    let _e103 = world;
    let _e104 = (*shell);
    let _e105 = world;
    filtered = (_e103 + ((_e104 - _e105) * 0.35f));
    let _e109 = (*opaque);
    let _e110 = filtered;
    let _e112 = (*opaque);
    let _e113 = filtered;
    return select(_e113, _e112, (_e109 < _e110));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_381_: bool;

    let _e97 = (*receiver_1);
    let _e98 = (*bias_1);
    z = (_e97 - _e98);
    let _e100 = (*worldDepth_1);
    let _e101 = z;
    world_1 = select(1f, 0.88f, (_e100 < _e101));
    let _e104 = (*modelDepth);
    let _e105 = z;
    let _e106 = (_e104 >= _e105);
    phi_381_ = _e106;
    if !(_e106) {
        let _e108 = (*worldDepth_1);
        let _e109 = (*modelDepth);
        let _e111 = (*worldDepth_1);
        let _e112 = z;
        phi_381_ = ((_e108 > _e109) && (_e111 < _e112));
    }
    let _e116 = phi_381_;
    if _e116 {
        let _e117 = world_1;
        return _e117;
    }
    let _e118 = (*receiver_1);
    let _e119 = (*modelDepth);
    gap = ((_e118 - _e119) * 8192f);
    let _e122 = world_1;
    let _e123 = gap;
    return (_e122 * (0.48f + (0.52f * smoothstep(80f, 112f, _e123))));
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

    let _e126 = (*receiver_2);
    let _e127 = (*bias_2);
    z_1 = (_e126 - _e127);
    let _e129 = (*d00_);
    let _e130 = z_1;
    let _e132 = (*d10_);
    let _e133 = z_1;
    let _e136 = (*d01_);
    let _e137 = z_1;
    let _e140 = (*d11_);
    let _e141 = z_1;
    if ((((_e129 >= _e130) && (_e132 >= _e133)) && (_e136 >= _e137)) && (_e140 >= _e141)) {
        let _e144 = (*worldDepth_2);
        let _e145 = z_1;
        return select(1f, 0.88f, (_e144 < _e145));
    }
    let _e148 = (*worldDepth_2);
    param = _e148;
    let _e149 = (*d00_);
    param_1 = _e149;
    let _e150 = (*receiver_2);
    param_2 = _e150;
    let _e151 = (*bias_2);
    param_3 = _e151;
    let _e152 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e152;
    let _e153 = (*worldDepth_2);
    param_4 = _e153;
    let _e154 = (*d10_);
    param_5 = _e154;
    let _e155 = (*receiver_2);
    param_6 = _e155;
    let _e156 = (*bias_2);
    param_7 = _e156;
    let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e157;
    let _e158 = (*worldDepth_2);
    param_8 = _e158;
    let _e159 = (*d01_);
    param_9 = _e159;
    let _e160 = (*receiver_2);
    param_10 = _e160;
    let _e161 = (*bias_2);
    param_11 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e162;
    let _e163 = (*worldDepth_2);
    param_12 = _e163;
    let _e164 = (*d11_);
    param_13 = _e164;
    let _e165 = (*receiver_2);
    param_14 = _e165;
    let _e166 = (*bias_2);
    param_15 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e167;
    let _e168 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e168);
    let _e170 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e170);
    let _e172 = a;
    let _e173 = b;
    let _e174 = a;
    let _e176 = (*x);
    row0_ = (_e172 + ((_e173 - _e174) * _e176));
    let _e179 = c;
    let _e180 = d;
    let _e181 = c;
    let _e183 = (*x);
    row1_ = (_e179 + ((_e180 - _e181) * _e183));
    let _e186 = row0_;
    let _e187 = row1_;
    let _e188 = row0_;
    let _e190 = (*y);
    mean = (_e186 + ((_e187 - _e188) * _e190));
    let _e193 = a;
    let _e194 = a;
    let _e196 = b;
    let _e197 = b;
    let _e199 = a;
    let _e200 = a;
    let _e203 = (*x);
    sq0_ = ((_e193 * _e194) + (((_e196 * _e197) - (_e199 * _e200)) * _e203));
    let _e206 = c;
    let _e207 = c;
    let _e209 = d;
    let _e210 = d;
    let _e212 = c;
    let _e213 = c;
    let _e216 = (*x);
    sq1_ = ((_e206 * _e207) + (((_e209 * _e210) - (_e212 * _e213)) * _e216));
    let _e219 = sq0_;
    let _e220 = sq1_;
    let _e221 = sq0_;
    let _e223 = (*y);
    let _e226 = mean;
    let _e227 = mean;
    variance = ((_e219 + ((_e220 - _e221) * _e223)) - (_e226 * _e227));
    let _e230 = mean;
    let _e231 = variance;
    return (_e230 - (1.75f * _e231));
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

    let _e104 = (*q);
    let _e110 = textureLoad(shadowMap, vec2<i32>(_e104.x, _e104.y), i32(_e104.z), 0i);
    let _e111 = (*q);
    let _e112 = (_e111 + vec3<i32>(1i, 0i, 0i));
    let _e118 = textureLoad(shadowMap, vec2<i32>(_e112.x, _e112.y), i32(_e112.z), 0i);
    let _e119 = (*q);
    let _e120 = (_e119 + vec3<i32>(0i, 1i, 0i));
    let _e126 = textureLoad(shadowMap, vec2<i32>(_e120.x, _e120.y), i32(_e120.z), 0i);
    let _e127 = (*q);
    let _e128 = (_e127 + vec3<i32>(1i, 1i, 0i));
    let _e134 = textureLoad(shadowMap, vec2<i32>(_e128.x, _e128.y), i32(_e128.z), 0i);
    let _e135 = (*world_2);
    param_16 = _e135;
    param_17 = _e110.x;
    param_18 = _e118.x;
    param_19 = _e126.x;
    param_20 = _e134.x;
    let _e141 = (*f)[0u];
    param_21 = _e141;
    let _e143 = (*f)[1u];
    param_22 = _e143;
    let _e144 = (*z_2);
    param_23 = _e144;
    let _e145 = (*bias_3);
    param_24 = _e145;
    let _e146 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e146;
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
        let _e118 = c_1;
        if (_e118 < 3i) {
            let _e120 = c_1;
            let _e123 = unnamed.cascadeMVP[_e120];
            let _e124 = (*worldPos);
            p = (_e123 * vec4<f32>(_e124.x, _e124.y, _e124.z, 1f)).xyz;
            let _e132 = p[0u];
            let _e135 = p[1u];
            let _e138 = (max(abs(_e132), abs(_e135)) >= 0.99f);
            phi_655_ = _e138;
            if !(_e138) {
                let _e141 = p[2u];
                phi_655_ = (_e141 <= 0f);
            }
            let _e144 = phi_655_;
            phi_662_ = _e144;
            if !(_e144) {
                let _e147 = p[2u];
                phi_662_ = (_e147 >= 1f);
            }
            let _e150 = phi_662_;
            if _e150 {
                continue;
            }
            let _e151 = c_1;
            (*outCascade) = _e151;
            let _e152 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e152).y;
            let _e155 = p;
            let _e159 = edge;
            texel = ((_e155.xy + vec2(1f)) * (0.5f * f32(_e159)));
            let _e163 = texel;
            let _e164 = vec2<i32>(_e163);
            let _e165 = c_1;
            let _e168 = vec3<i32>(_e164.x, _e164.y, _e165);
            let _e174 = textureLoad(shadowMap, vec2<i32>(_e168.x, _e168.y), i32(_e168.z), 0i);
            world_3 = _e174.x;
            let _e176 = texel;
            let _e179 = vec2<i32>((_e176 - vec2(0.5f)));
            let _e180 = c_1;
            let _e184 = edge;
            q_1 = (vec3<i32>(_e179.x, _e179.y, _e180) + vec3<i32>(_e184, 0i, 0i));
            let _e187 = texel;
            f_1 = fract((_e187 - vec2(0.5f)));
            let _e191 = c_1;
            let _e192 = c_1;
            bias_4 = ((1.5f + (f32((_e191 * _e192)) * 2f)) / 8192f);
            let _e198 = q_1;
            param_25 = _e198;
            let _e199 = f_1;
            param_26 = _e199;
            let _e200 = world_3;
            param_27 = _e200;
            let _e202 = p[2u];
            param_28 = _e202;
            let _e203 = bias_4;
            param_29 = _e203;
            let _e204 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e204;
            let _e207 = unnamed.cascadeSplits[3u];
            if (_e207 <= 0f) {
                let _e209 = opaque_1;
                return _e209;
            }
            let _e210 = q_1;
            let _e211 = edge;
            param_30 = (_e210 + vec3<i32>(_e211, 0i, 0i));
            let _e214 = f_1;
            param_31 = _e214;
            let _e215 = world_3;
            param_32 = _e215;
            let _e217 = p[2u];
            param_33 = _e217;
            let _e218 = bias_4;
            param_34 = _e218;
            let _e219 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e219;
            let _e220 = opaque_1;
            param_35 = _e220;
            let _e221 = shell_1;
            param_36 = _e221;
            let _e222 = world_3;
            param_37 = _e222;
            let _e224 = p[2u];
            param_38 = _e224;
            let _e225 = bias_4;
            param_39 = _e225;
            let _e226 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e226;
        } else {
            break;
        }
        continuing {
            let _e227 = c_1;
            c_1 = (_e227 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e96 = (*rgb);
    let _e97 = shadowData_1;
    param_40 = _e97.xyz;
    let _e100 = shadowData_1[3u];
    param_41 = _e100;
    let _e101 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e102 = param_42;
    ignoredCascade = _e102;
    return (_e96 * _e101);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e91 = (*staticLighting);
    return (_e91 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e96 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e96) {
        let _e98 = (*rgb_1);
        return _e98;
    }
    if override_type_6_ {
        let _e99 = (*rgb_1);
        param_44 = _e99;
        let _e100 = frag_tex_coord0_1;
        param_45 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e101;
    }
    if override_type_6_1 {
        let _e102 = (*rgb_1);
        param_46 = _e102;
        let _e103 = frag_tex_coord1_1;
        param_47 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e104;
    }
    let _e105 = (*rgb_1);
    return _e105;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e93 = (*rgb_2);
    let _e96 = unnamed.worldLightParams[0u];
    boosted = (_e93 * _e96);
    let _e99 = boosted[0u];
    let _e101 = boosted[1u];
    let _e103 = boosted[2u];
    peak = max(_e99, max(_e101, _e103));
    let _e106 = peak;
    if (_e106 > 1f) {
        let _e108 = peak;
        let _e109 = boosted;
        boosted = (_e109 / vec3(_e108));
    }
    let _e112 = boosted;
    return _e112;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e94 = (*c_2);
    (*c_2) = max(_e94, vec3<f32>(0f, 0f, 0f));
    let _e96 = (*c_2);
    cutoff = (_e96 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e98 = (*c_2);
    lo = (_e98 / vec3(12.92f));
    let _e101 = (*c_2);
    hi = pow(((_e101 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e106 = hi;
    let _e107 = lo;
    let _e108 = cutoff;
    return mix(_e106, _e107, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e108));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e118 = (*uv);
    let _e119 = textureSample(wired_bindless_images[(_e103 & 4095u)], wired_bindless_samplers[((_e113 >> bitcast<u32>(12i)) & 255u)], _e118);
    c_3 = _e119;
    let _e120 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e120))) == 0i) {
        let _e125 = c_3;
        param_48 = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e127.x;
        c_3[1u] = _e127.y;
        c_3[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_3;
        param_49 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e139.x;
        c_3[1u] = _e139.y;
        c_3[2u] = _e139.z;
    }
    let _e146 = c_3;
    return _e146;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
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
    var param_57: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_58: f32;
    var param_59: vec4<f32>;
    var phi_930_: bool;

    let _e112 = frag_color0In_1;
    param_50 = _e112.xyz;
    let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e116 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e114.x, _e114.y, _e114.z, _e116);
    param_51 = 0u;
    let _e121 = frag_tex_coord0_1;
    param_52 = _e121;
    param_53 = 0i;
    let _e122 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor0_ = _e122;
    param_54 = 1u;
    let _e123 = frag_tex_coord1_1;
    param_55 = _e123;
    param_56 = 1i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor1_ = _e124;
    let _e125 = sampledColor0_;
    let _e126 = frag_color0_;
    color0_ = (_e125 * _e126);
    if override_type_6_2 {
        let _e128 = sampledColor1_;
        color1_ = _e128;
        let _e129 = color0_;
        let _e131 = color1_;
        let _e133 = (_e129.xyz + _e131.xyz);
        let _e135 = color0_[3u];
        let _e137 = color1_[3u];
        base = vec4<f32>(_e133.x, _e133.y, _e133.z, (_e135 * _e137));
    } else {
        if override_type_6_3 {
            let _e143 = sampledColor1_;
            let _e144 = frag_color0_;
            color1_1 = (_e143 * _e144);
            let _e146 = color0_;
            let _e148 = color1_1;
            let _e150 = (_e146.xyz + _e148.xyz);
            let _e152 = color0_[3u];
            let _e154 = color1_1[3u];
            base = vec4<f32>(_e150.x, _e150.y, _e150.z, (_e152 * _e154));
        } else {
            let _e160 = sampledColor1_;
            color1_2 = _e160;
            let _e161 = color0_;
            let _e163 = color1_2;
            let _e165 = (_e161.xyz * _e163.xyz);
            base[0u] = _e165.x;
            base[1u] = _e165.y;
            base[2u] = _e165.z;
            let _e173 = color0_[3u];
            let _e175 = color1_2[3u];
            base[3u] = (_e173 * _e175);
        }
    }
    let _e178 = base;
    param_57 = _e178.xyz;
    let _e180 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_57));
    base[0u] = _e180.x;
    base[1u] = _e180.y;
    base[2u] = _e180.z;
    phi_930_ = override_type_6_4;
    if override_type_6_4 {
        let _e188 = unnamed.worldLightParams;
        phi_930_ = any((_e188.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e193 = phi_930_;
    if _e193 {
        let _e196 = unnamed.worldLightParams[1u];
        wetness = clamp(_e196, 0f, 1f);
        let _e200 = unnamed.worldLightParams[2u];
        frost = clamp(_e200, 0f, 1f);
        let _e202 = base;
        luminance = dot(_e202.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e205 = wetness;
        let _e207 = base;
        let _e209 = (_e207.xyz * mix(1f, 0.82f, _e205));
        base[0u] = _e209.x;
        base[1u] = _e209.y;
        base[2u] = _e209.z;
        let _e216 = base;
        let _e218 = luminance;
        let _e220 = luminance;
        let _e222 = luminance;
        let _e224 = frost;
        let _e227 = mix(_e216.xyz, vec3<f32>((_e218 * 0.88f), (_e220 * 0.94f), _e222), vec3((_e224 * 0.55f)));
        base[0u] = _e227.x;
        base[1u] = _e227.y;
        base[2u] = _e227.z;
    }
    let _e236 = unnamed.materialFactors[0u];
    if (_e236 >= 0f) {
        let _e239 = unnamed.materialBaseColor;
        let _e240 = base;
        base = (_e240 * _e239);
    }
    let _e242 = color0_;
    let _e245 = unnamed.emissionRadiance;
    let _e248 = base;
    let _e250 = (_e248.xyz + (_e242.xyz * _e245.xyz));
    base[0u] = _e250.x;
    base[1u] = _e250.y;
    base[2u] = _e250.z;
    let _e257 = wired_advanced_fog_enabled_u0028_();
    if _e257 {
        let _e258 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e258;
        let _e259 = base;
        let _e262 = unnamed.advancedFogColorDensity;
        let _e264 = fogAmount;
        let _e266 = mix(_e259.xyz, _e262.xyz, vec3(_e264));
        base[0u] = _e266.x;
        base[1u] = _e266.y;
        base[2u] = _e266.z;
    }
    if override_type_6_5 {
        let _e274 = base[3u];
        if (_e274 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e276 = base;
            let _e278 = base;
            if (dot(_e276.xyz, _e278.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e282 = base;
    out_color = _e282;
    param_58 = 1f;
    let _e283 = base;
    param_59 = _e283;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_58), (&param_59));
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
