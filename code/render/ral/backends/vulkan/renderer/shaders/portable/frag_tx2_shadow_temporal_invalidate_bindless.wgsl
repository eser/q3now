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
override override_type_6_5: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_6: bool = (discard_mode == 1i);
override override_type_6_7: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e95 = (*sceneColor)[0u];
    let _e97 = (*sceneColor)[1u];
    let _e99 = (*sceneColor)[2u];
    let _e104 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e95, max(_e97, _e99)), 0f, 1f), 0f, 0f, clamp(_e104, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e95 + 0.5f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e102 = fogType;
    let _e105 = fogType;
    return (((_e100 > 0.5f) && (_e102 >= 1i)) && (_e105 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e95 = wired_advanced_fog_enabled_u0028_();
    if !(_e95) {
        return 0f;
    }
    let _e98 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e98, 0.000001f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e103 + 0.5f));
    let _e106 = fogType_1;
    if (_e106 == 1i) {
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e110 <= 0f) {
            return 0f;
        }
        let _e112 = viewDepth;
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e112 / _e115), 0f, 1f);
    }
    let _e120 = unnamed.advancedFogColorDensity[3u];
    let _e122 = viewDepth;
    opticalDepth = (max(_e120, 0f) * _e122);
    let _e124 = fogType_1;
    if (_e124 == 2i) {
        let _e126 = opticalDepth;
        return clamp((1f - exp(-(_e126))), 0f, 1f);
    }
    let _e131 = opticalDepth;
    let _e132 = opticalDepth;
    return clamp((1f - exp(-((_e131 * _e132)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e99 = (*worldDepth);
    let _e100 = (*receiver);
    let _e101 = (*bias);
    world = select(1f, 0.88f, (_e99 < (_e100 - _e101)));
    let _e105 = world;
    let _e106 = (*shell);
    let _e107 = world;
    filtered = (_e105 + ((_e106 - _e107) * 0.35f));
    let _e111 = (*opaque);
    let _e112 = filtered;
    let _e114 = (*opaque);
    let _e115 = filtered;
    return select(_e115, _e114, (_e111 < _e112));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_381_: bool;

    let _e99 = (*receiver_1);
    let _e100 = (*bias_1);
    z = (_e99 - _e100);
    let _e102 = (*worldDepth_1);
    let _e103 = z;
    world_1 = select(1f, 0.88f, (_e102 < _e103));
    let _e106 = (*modelDepth);
    let _e107 = z;
    let _e108 = (_e106 >= _e107);
    phi_381_ = _e108;
    if !(_e108) {
        let _e110 = (*worldDepth_1);
        let _e111 = (*modelDepth);
        let _e113 = (*worldDepth_1);
        let _e114 = z;
        phi_381_ = ((_e110 > _e111) && (_e113 < _e114));
    }
    let _e118 = phi_381_;
    if _e118 {
        let _e119 = world_1;
        return _e119;
    }
    let _e120 = (*receiver_1);
    let _e121 = (*modelDepth);
    gap = ((_e120 - _e121) * 8192f);
    let _e124 = world_1;
    let _e125 = gap;
    return (_e124 * (0.48f + (0.52f * smoothstep(80f, 112f, _e125))));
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

    let _e128 = (*receiver_2);
    let _e129 = (*bias_2);
    z_1 = (_e128 - _e129);
    let _e131 = (*d00_);
    let _e132 = z_1;
    let _e134 = (*d10_);
    let _e135 = z_1;
    let _e138 = (*d01_);
    let _e139 = z_1;
    let _e142 = (*d11_);
    let _e143 = z_1;
    if ((((_e131 >= _e132) && (_e134 >= _e135)) && (_e138 >= _e139)) && (_e142 >= _e143)) {
        let _e146 = (*worldDepth_2);
        let _e147 = z_1;
        return select(1f, 0.88f, (_e146 < _e147));
    }
    let _e150 = (*worldDepth_2);
    param = _e150;
    let _e151 = (*d00_);
    param_1 = _e151;
    let _e152 = (*receiver_2);
    param_2 = _e152;
    let _e153 = (*bias_2);
    param_3 = _e153;
    let _e154 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e154;
    let _e155 = (*worldDepth_2);
    param_4 = _e155;
    let _e156 = (*d10_);
    param_5 = _e156;
    let _e157 = (*receiver_2);
    param_6 = _e157;
    let _e158 = (*bias_2);
    param_7 = _e158;
    let _e159 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e159;
    let _e160 = (*worldDepth_2);
    param_8 = _e160;
    let _e161 = (*d01_);
    param_9 = _e161;
    let _e162 = (*receiver_2);
    param_10 = _e162;
    let _e163 = (*bias_2);
    param_11 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e164;
    let _e165 = (*worldDepth_2);
    param_12 = _e165;
    let _e166 = (*d11_);
    param_13 = _e166;
    let _e167 = (*receiver_2);
    param_14 = _e167;
    let _e168 = (*bias_2);
    param_15 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e169;
    let _e170 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e170);
    let _e172 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e172);
    let _e174 = a;
    let _e175 = b;
    let _e176 = a;
    let _e178 = (*x);
    row0_ = (_e174 + ((_e175 - _e176) * _e178));
    let _e181 = c;
    let _e182 = d;
    let _e183 = c;
    let _e185 = (*x);
    row1_ = (_e181 + ((_e182 - _e183) * _e185));
    let _e188 = row0_;
    let _e189 = row1_;
    let _e190 = row0_;
    let _e192 = (*y);
    mean = (_e188 + ((_e189 - _e190) * _e192));
    let _e195 = a;
    let _e196 = a;
    let _e198 = b;
    let _e199 = b;
    let _e201 = a;
    let _e202 = a;
    let _e205 = (*x);
    sq0_ = ((_e195 * _e196) + (((_e198 * _e199) - (_e201 * _e202)) * _e205));
    let _e208 = c;
    let _e209 = c;
    let _e211 = d;
    let _e212 = d;
    let _e214 = c;
    let _e215 = c;
    let _e218 = (*x);
    sq1_ = ((_e208 * _e209) + (((_e211 * _e212) - (_e214 * _e215)) * _e218));
    let _e221 = sq0_;
    let _e222 = sq1_;
    let _e223 = sq0_;
    let _e225 = (*y);
    let _e228 = mean;
    let _e229 = mean;
    variance = ((_e221 + ((_e222 - _e223) * _e225)) - (_e228 * _e229));
    let _e232 = mean;
    let _e233 = variance;
    return (_e232 - (1.75f * _e233));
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

    let _e106 = (*q);
    let _e112 = textureLoad(shadowMap, vec2<i32>(_e106.x, _e106.y), i32(_e106.z), 0i);
    let _e113 = (*q);
    let _e114 = (_e113 + vec3<i32>(1i, 0i, 0i));
    let _e120 = textureLoad(shadowMap, vec2<i32>(_e114.x, _e114.y), i32(_e114.z), 0i);
    let _e121 = (*q);
    let _e122 = (_e121 + vec3<i32>(0i, 1i, 0i));
    let _e128 = textureLoad(shadowMap, vec2<i32>(_e122.x, _e122.y), i32(_e122.z), 0i);
    let _e129 = (*q);
    let _e130 = (_e129 + vec3<i32>(1i, 1i, 0i));
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*world_2);
    param_16 = _e137;
    param_17 = _e112.x;
    param_18 = _e120.x;
    param_19 = _e128.x;
    param_20 = _e136.x;
    let _e143 = (*f)[0u];
    param_21 = _e143;
    let _e145 = (*f)[1u];
    param_22 = _e145;
    let _e146 = (*z_2);
    param_23 = _e146;
    let _e147 = (*bias_3);
    param_24 = _e147;
    let _e148 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e148;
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
        let _e120 = c_1;
        if (_e120 < 3i) {
            let _e122 = c_1;
            let _e125 = unnamed.cascadeMVP[_e122];
            let _e126 = (*worldPos);
            p = (_e125 * vec4<f32>(_e126.x, _e126.y, _e126.z, 1f)).xyz;
            let _e134 = p[0u];
            let _e137 = p[1u];
            let _e140 = (max(abs(_e134), abs(_e137)) >= 0.99f);
            phi_655_ = _e140;
            if !(_e140) {
                let _e143 = p[2u];
                phi_655_ = (_e143 <= 0f);
            }
            let _e146 = phi_655_;
            phi_662_ = _e146;
            if !(_e146) {
                let _e149 = p[2u];
                phi_662_ = (_e149 >= 1f);
            }
            let _e152 = phi_662_;
            if _e152 {
                continue;
            }
            let _e153 = c_1;
            (*outCascade) = _e153;
            let _e154 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e154).y;
            let _e157 = p;
            let _e161 = edge;
            texel = ((_e157.xy + vec2(1f)) * (0.5f * f32(_e161)));
            let _e165 = texel;
            let _e166 = vec2<i32>(_e165);
            let _e167 = c_1;
            let _e170 = vec3<i32>(_e166.x, _e166.y, _e167);
            let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
            world_3 = _e176.x;
            let _e178 = texel;
            let _e181 = vec2<i32>((_e178 - vec2(0.5f)));
            let _e182 = c_1;
            let _e186 = edge;
            q_1 = (vec3<i32>(_e181.x, _e181.y, _e182) + vec3<i32>(_e186, 0i, 0i));
            let _e189 = texel;
            f_1 = fract((_e189 - vec2(0.5f)));
            let _e193 = c_1;
            let _e194 = c_1;
            bias_4 = ((1.5f + (f32((_e193 * _e194)) * 2f)) / 8192f);
            let _e200 = q_1;
            param_25 = _e200;
            let _e201 = f_1;
            param_26 = _e201;
            let _e202 = world_3;
            param_27 = _e202;
            let _e204 = p[2u];
            param_28 = _e204;
            let _e205 = bias_4;
            param_29 = _e205;
            let _e206 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e206;
            let _e209 = unnamed.cascadeSplits[3u];
            if (_e209 <= 0f) {
                let _e211 = opaque_1;
                return _e211;
            }
            let _e212 = q_1;
            let _e213 = edge;
            param_30 = (_e212 + vec3<i32>(_e213, 0i, 0i));
            let _e216 = f_1;
            param_31 = _e216;
            let _e217 = world_3;
            param_32 = _e217;
            let _e219 = p[2u];
            param_33 = _e219;
            let _e220 = bias_4;
            param_34 = _e220;
            let _e221 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e221;
            let _e222 = opaque_1;
            param_35 = _e222;
            let _e223 = shell_1;
            param_36 = _e223;
            let _e224 = world_3;
            param_37 = _e224;
            let _e226 = p[2u];
            param_38 = _e226;
            let _e227 = bias_4;
            param_39 = _e227;
            let _e228 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e228;
        } else {
            break;
        }
        continuing {
            let _e229 = c_1;
            c_1 = (_e229 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e98 = (*rgb);
    let _e99 = shadowData_1;
    param_40 = _e99.xyz;
    let _e102 = shadowData_1[3u];
    param_41 = _e102;
    let _e103 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e104 = param_42;
    ignoredCascade = _e104;
    return (_e98 * _e103);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e93 = (*staticLighting);
    return (_e93 > 0i);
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
    let _e100 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e100) {
        let _e102 = (*rgb_1);
        return _e102;
    }
    if override_type_6_ {
        let _e103 = (*rgb_1);
        param_44 = _e103;
        let _e104 = frag_tex_coord0_1;
        param_45 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e105;
    }
    if override_type_6_1 {
        let _e106 = (*rgb_1);
        param_46 = _e106;
        let _e107 = frag_tex_coord1_1;
        param_47 = _e107;
        let _e108 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e108;
    }
    if override_type_6_2 {
        let _e109 = (*rgb_1);
        param_48 = _e109;
        let _e110 = frag_tex_coord2_1;
        param_49 = _e110;
        let _e111 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e111;
    }
    let _e112 = (*rgb_1);
    return _e112;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e95 = (*rgb_2);
    let _e98 = unnamed.worldLightParams[0u];
    boosted = (_e95 * _e98);
    let _e101 = boosted[0u];
    let _e103 = boosted[1u];
    let _e105 = boosted[2u];
    peak = max(_e101, max(_e103, _e105));
    let _e108 = peak;
    if (_e108 > 1f) {
        let _e110 = peak;
        let _e111 = boosted;
        boosted = (_e111 / vec3(_e110));
    }
    let _e114 = boosted;
    return _e114;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e96 = (*c_2);
    (*c_2) = max(_e96, vec3<f32>(0f, 0f, 0f));
    let _e98 = (*c_2);
    cutoff = (_e98 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e100 = (*c_2);
    lo = (_e100 / vec3(12.92f));
    let _e103 = (*c_2);
    hi = pow(((_e103 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e108 = hi;
    let _e109 = lo;
    let _e110 = cutoff;
    return mix(_e108, _e109, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e110));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e120 = (*uv);
    let _e121 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    c_3 = _e121;
    let _e122 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e122))) == 0i) {
        let _e127 = c_3;
        param_50 = _e127.xyz;
        let _e129 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e129.x;
        c_3[1u] = _e129.y;
        c_3[2u] = _e129.z;
    }
    let _e136 = (*slot);
    if (lightmap_slot == (_e136 + 1i)) {
        let _e139 = c_3;
        param_51 = _e139.xyz;
        let _e141 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e141.x;
        c_3[1u] = _e141.y;
        c_3[2u] = _e141.z;
    }
    let _e148 = c_3;
    return _e148;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_52: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var sampledColor1_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var sampledColor2_: vec4<f32>;
    var param_59: u32;
    var param_60: vec2<f32>;
    var param_61: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_62: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_63: f32;
    var param_64: vec4<f32>;
    var phi_972_: bool;

    let _e121 = frag_color0In_1;
    param_52 = _e121.xyz;
    let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e125 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e123.x, _e123.y, _e123.z, _e125);
    param_53 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_54 = _e130;
    param_55 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e131;
    param_56 = 1u;
    let _e132 = frag_tex_coord1_1;
    param_57 = _e132;
    param_58 = 1i;
    let _e133 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor1_ = _e133;
    param_59 = 2u;
    let _e134 = frag_tex_coord2_1;
    param_60 = _e134;
    param_61 = 2i;
    let _e135 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor2_ = _e135;
    let _e136 = sampledColor0_;
    let _e137 = frag_color0_;
    color0_ = (_e136 * _e137);
    if override_type_6_3 {
        let _e139 = sampledColor1_;
        color1_ = _e139;
        let _e140 = sampledColor2_;
        color2_ = _e140;
        let _e141 = color0_;
        let _e143 = color1_;
        let _e146 = color2_;
        let _e148 = ((_e141.xyz + _e143.xyz) + _e146.xyz);
        let _e150 = color0_[3u];
        let _e152 = color1_[3u];
        let _e155 = color2_[3u];
        base = vec4<f32>(_e148.x, _e148.y, _e148.z, ((_e150 * _e152) * _e155));
    } else {
        if override_type_6_4 {
            let _e161 = sampledColor1_;
            let _e162 = frag_color0_;
            color1_1 = (_e161 * _e162);
            let _e164 = sampledColor2_;
            let _e165 = frag_color0_;
            color2_1 = (_e164 * _e165);
            let _e167 = color0_;
            let _e169 = color1_1;
            let _e172 = color2_1;
            let _e174 = ((_e167.xyz + _e169.xyz) + _e172.xyz);
            let _e176 = color0_[3u];
            let _e178 = color1_1[3u];
            let _e181 = color2_1[3u];
            base = vec4<f32>(_e174.x, _e174.y, _e174.z, ((_e176 * _e178) * _e181));
        } else {
            let _e187 = sampledColor1_;
            color1_2 = _e187;
            let _e188 = sampledColor2_;
            color2_2 = _e188;
            let _e189 = color0_;
            let _e191 = color1_2;
            let _e194 = color2_2;
            let _e196 = ((_e189.xyz * _e191.xyz) * _e194.xyz);
            base[0u] = _e196.x;
            base[1u] = _e196.y;
            base[2u] = _e196.z;
            let _e204 = color0_[3u];
            let _e206 = color1_2[3u];
            let _e209 = color2_2[3u];
            base[3u] = ((_e204 * _e206) * _e209);
        }
    }
    let _e212 = base;
    param_62 = _e212.xyz;
    let _e214 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_62));
    base[0u] = _e214.x;
    base[1u] = _e214.y;
    base[2u] = _e214.z;
    phi_972_ = override_type_6_5;
    if override_type_6_5 {
        let _e222 = unnamed.worldLightParams;
        phi_972_ = any((_e222.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e227 = phi_972_;
    if _e227 {
        let _e230 = unnamed.worldLightParams[1u];
        wetness = clamp(_e230, 0f, 1f);
        let _e234 = unnamed.worldLightParams[2u];
        frost = clamp(_e234, 0f, 1f);
        let _e236 = base;
        luminance = dot(_e236.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e239 = wetness;
        let _e241 = base;
        let _e243 = (_e241.xyz * mix(1f, 0.82f, _e239));
        base[0u] = _e243.x;
        base[1u] = _e243.y;
        base[2u] = _e243.z;
        let _e250 = base;
        let _e252 = luminance;
        let _e254 = luminance;
        let _e256 = luminance;
        let _e258 = frost;
        let _e261 = mix(_e250.xyz, vec3<f32>((_e252 * 0.88f), (_e254 * 0.94f), _e256), vec3((_e258 * 0.55f)));
        base[0u] = _e261.x;
        base[1u] = _e261.y;
        base[2u] = _e261.z;
    }
    let _e270 = unnamed.materialFactors[0u];
    if (_e270 >= 0f) {
        let _e273 = unnamed.materialBaseColor;
        let _e274 = base;
        base = (_e274 * _e273);
    }
    let _e276 = color0_;
    let _e279 = unnamed.emissionRadiance;
    let _e282 = base;
    let _e284 = (_e282.xyz + (_e276.xyz * _e279.xyz));
    base[0u] = _e284.x;
    base[1u] = _e284.y;
    base[2u] = _e284.z;
    let _e291 = wired_advanced_fog_enabled_u0028_();
    if _e291 {
        let _e292 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e292;
        let _e293 = base;
        let _e296 = unnamed.advancedFogColorDensity;
        let _e298 = fogAmount;
        let _e300 = mix(_e293.xyz, _e296.xyz, vec3(_e298));
        base[0u] = _e300.x;
        base[1u] = _e300.y;
        base[2u] = _e300.z;
    }
    if override_type_6_6 {
        let _e308 = base[3u];
        if (_e308 == 0f) {
            discard;
        }
    } else {
        if override_type_6_7 {
            let _e310 = base;
            let _e312 = base;
            if (dot(_e310.xyz, _e312.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e316 = base;
    out_color = _e316;
    param_63 = 1f;
    let _e317 = base;
    param_64 = _e317;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_63), (&param_64));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
