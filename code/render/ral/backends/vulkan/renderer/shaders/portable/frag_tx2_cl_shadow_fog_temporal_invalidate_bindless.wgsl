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
@id(10) override acff: i32 = 0i;
override override_type_6_12: bool = (acff == 1i);
override override_type_6_13: bool = (acff == 2i);
override override_type_6_14: bool = (acff == 3i);
override override_type_6_15: bool = (acff == 1i);
override override_type_6_16: bool = (acff == 2i);
override override_type_6_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_18: bool = (discard_mode == 1i);
override override_type_6_19: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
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
    let _e115 = (*sceneColor)[0u];
    let _e117 = (*sceneColor)[1u];
    let _e119 = (*sceneColor)[2u];
    let _e124 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e115, max(_e117, _e119)), 0f, 1f), 0f, 0f, clamp(_e124, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e115 + 0.5f));
    let _e120 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e122 = fogType;
    let _e125 = fogType;
    return (((_e120 > 0.5f) && (_e122 >= 1i)) && (_e125 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e115 = wired_advanced_fog_enabled_u0028_();
    if !(_e115) {
        return 0f;
    }
    let _e118 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e118, 0.000001f));
    let _e123 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e123 + 0.5f));
    let _e126 = fogType_1;
    if (_e126 == 1i) {
        let _e130 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e130 <= 0f) {
            return 0f;
        }
        let _e132 = viewDepth;
        let _e135 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e132 / _e135), 0f, 1f);
    }
    let _e140 = unnamed.advancedFogColorDensity[3u];
    let _e142 = viewDepth;
    opticalDepth = (max(_e140, 0f) * _e142);
    let _e144 = fogType_1;
    if (_e144 == 2i) {
        let _e146 = opticalDepth;
        return clamp((1f - exp(-(_e146))), 0f, 1f);
    }
    let _e151 = opticalDepth;
    let _e152 = opticalDepth;
    return clamp((1f - exp(-((_e151 * _e152)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e119 = (*worldDepth);
    let _e120 = (*receiver);
    let _e121 = (*bias);
    world = select(1f, 0.88f, (_e119 < (_e120 - _e121)));
    let _e125 = world;
    let _e126 = (*shell);
    let _e127 = world;
    filtered = (_e125 + ((_e126 - _e127) * 0.35f));
    let _e131 = (*opaque);
    let _e132 = filtered;
    let _e134 = (*opaque);
    let _e135 = filtered;
    return select(_e135, _e134, (_e131 < _e132));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_373_: bool;

    let _e119 = (*receiver_1);
    let _e120 = (*bias_1);
    z = (_e119 - _e120);
    let _e122 = (*worldDepth_1);
    let _e123 = z;
    world_1 = select(1f, 0.88f, (_e122 < _e123));
    let _e126 = (*modelDepth);
    let _e127 = z;
    let _e128 = (_e126 >= _e127);
    phi_373_ = _e128;
    if !(_e128) {
        let _e130 = (*worldDepth_1);
        let _e131 = (*modelDepth);
        let _e133 = (*worldDepth_1);
        let _e134 = z;
        phi_373_ = ((_e130 > _e131) && (_e133 < _e134));
    }
    let _e138 = phi_373_;
    if _e138 {
        let _e139 = world_1;
        return _e139;
    }
    let _e140 = (*receiver_1);
    let _e141 = (*modelDepth);
    gap = ((_e140 - _e141) * 8192f);
    let _e144 = world_1;
    let _e145 = gap;
    return (_e144 * (0.48f + (0.52f * smoothstep(80f, 112f, _e145))));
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

    let _e148 = (*receiver_2);
    let _e149 = (*bias_2);
    z_1 = (_e148 - _e149);
    let _e151 = (*d00_);
    let _e152 = z_1;
    let _e154 = (*d10_);
    let _e155 = z_1;
    let _e158 = (*d01_);
    let _e159 = z_1;
    let _e162 = (*d11_);
    let _e163 = z_1;
    if ((((_e151 >= _e152) && (_e154 >= _e155)) && (_e158 >= _e159)) && (_e162 >= _e163)) {
        let _e166 = (*worldDepth_2);
        let _e167 = z_1;
        return select(1f, 0.88f, (_e166 < _e167));
    }
    let _e170 = (*worldDepth_2);
    param = _e170;
    let _e171 = (*d00_);
    param_1 = _e171;
    let _e172 = (*receiver_2);
    param_2 = _e172;
    let _e173 = (*bias_2);
    param_3 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e174;
    let _e175 = (*worldDepth_2);
    param_4 = _e175;
    let _e176 = (*d10_);
    param_5 = _e176;
    let _e177 = (*receiver_2);
    param_6 = _e177;
    let _e178 = (*bias_2);
    param_7 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e179;
    let _e180 = (*worldDepth_2);
    param_8 = _e180;
    let _e181 = (*d01_);
    param_9 = _e181;
    let _e182 = (*receiver_2);
    param_10 = _e182;
    let _e183 = (*bias_2);
    param_11 = _e183;
    let _e184 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e184;
    let _e185 = (*worldDepth_2);
    param_12 = _e185;
    let _e186 = (*d11_);
    param_13 = _e186;
    let _e187 = (*receiver_2);
    param_14 = _e187;
    let _e188 = (*bias_2);
    param_15 = _e188;
    let _e189 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e189;
    let _e190 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e190);
    let _e192 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e192);
    let _e194 = a;
    let _e195 = b;
    let _e196 = a;
    let _e198 = (*x);
    row0_ = (_e194 + ((_e195 - _e196) * _e198));
    let _e201 = c;
    let _e202 = d;
    let _e203 = c;
    let _e205 = (*x);
    row1_ = (_e201 + ((_e202 - _e203) * _e205));
    let _e208 = row0_;
    let _e209 = row1_;
    let _e210 = row0_;
    let _e212 = (*y);
    mean = (_e208 + ((_e209 - _e210) * _e212));
    let _e215 = a;
    let _e216 = a;
    let _e218 = b;
    let _e219 = b;
    let _e221 = a;
    let _e222 = a;
    let _e225 = (*x);
    sq0_ = ((_e215 * _e216) + (((_e218 * _e219) - (_e221 * _e222)) * _e225));
    let _e228 = c;
    let _e229 = c;
    let _e231 = d;
    let _e232 = d;
    let _e234 = c;
    let _e235 = c;
    let _e238 = (*x);
    sq1_ = ((_e228 * _e229) + (((_e231 * _e232) - (_e234 * _e235)) * _e238));
    let _e241 = sq0_;
    let _e242 = sq1_;
    let _e243 = sq0_;
    let _e245 = (*y);
    let _e248 = mean;
    let _e249 = mean;
    variance = ((_e241 + ((_e242 - _e243) * _e245)) - (_e248 * _e249));
    let _e252 = mean;
    let _e253 = variance;
    return (_e252 - (1.75f * _e253));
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

    let _e126 = (*q);
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*q);
    let _e134 = (_e133 + vec3<i32>(1i, 0i, 0i));
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*q);
    let _e142 = (_e141 + vec3<i32>(0i, 1i, 0i));
    let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
    let _e149 = (*q);
    let _e150 = (_e149 + vec3<i32>(1i, 1i, 0i));
    let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
    let _e157 = (*world_2);
    param_16 = _e157;
    param_17 = _e132.x;
    param_18 = _e140.x;
    param_19 = _e148.x;
    param_20 = _e156.x;
    let _e163 = (*f)[0u];
    param_21 = _e163;
    let _e165 = (*f)[1u];
    param_22 = _e165;
    let _e166 = (*z_2);
    param_23 = _e166;
    let _e167 = (*bias_3);
    param_24 = _e167;
    let _e168 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e168;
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
        let _e140 = c_1;
        if (_e140 < 3i) {
            let _e142 = c_1;
            let _e145 = unnamed.cascadeMVP[_e142];
            let _e146 = (*worldPos);
            p = (_e145 * vec4<f32>(_e146.x, _e146.y, _e146.z, 1f)).xyz;
            let _e154 = p[0u];
            let _e157 = p[1u];
            let _e160 = (max(abs(_e154), abs(_e157)) >= 0.99f);
            phi_647_ = _e160;
            if !(_e160) {
                let _e163 = p[2u];
                phi_647_ = (_e163 <= 0f);
            }
            let _e166 = phi_647_;
            phi_654_ = _e166;
            if !(_e166) {
                let _e169 = p[2u];
                phi_654_ = (_e169 >= 1f);
            }
            let _e172 = phi_654_;
            if _e172 {
                continue;
            }
            let _e173 = c_1;
            (*outCascade) = _e173;
            let _e174 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e174).y;
            let _e177 = p;
            let _e181 = edge;
            texel = ((_e177.xy + vec2(1f)) * (0.5f * f32(_e181)));
            let _e185 = texel;
            let _e186 = vec2<i32>(_e185);
            let _e187 = c_1;
            let _e190 = vec3<i32>(_e186.x, _e186.y, _e187);
            let _e196 = textureLoad(shadowMap, vec2<i32>(_e190.x, _e190.y), i32(_e190.z), 0i);
            world_3 = _e196.x;
            let _e198 = texel;
            let _e201 = vec2<i32>((_e198 - vec2(0.5f)));
            let _e202 = c_1;
            let _e206 = edge;
            q_1 = (vec3<i32>(_e201.x, _e201.y, _e202) + vec3<i32>(_e206, 0i, 0i));
            let _e209 = texel;
            f_1 = fract((_e209 - vec2(0.5f)));
            let _e213 = c_1;
            let _e214 = c_1;
            bias_4 = ((1.5f + (f32((_e213 * _e214)) * 2f)) / 8192f);
            let _e220 = q_1;
            param_25 = _e220;
            let _e221 = f_1;
            param_26 = _e221;
            let _e222 = world_3;
            param_27 = _e222;
            let _e224 = p[2u];
            param_28 = _e224;
            let _e225 = bias_4;
            param_29 = _e225;
            let _e226 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e226;
            let _e229 = unnamed.cascadeSplits[3u];
            if (_e229 <= 0f) {
                let _e231 = opaque_1;
                return _e231;
            }
            let _e232 = q_1;
            let _e233 = edge;
            param_30 = (_e232 + vec3<i32>(_e233, 0i, 0i));
            let _e236 = f_1;
            param_31 = _e236;
            let _e237 = world_3;
            param_32 = _e237;
            let _e239 = p[2u];
            param_33 = _e239;
            let _e240 = bias_4;
            param_34 = _e240;
            let _e241 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e241;
            let _e242 = opaque_1;
            param_35 = _e242;
            let _e243 = shell_1;
            param_36 = _e243;
            let _e244 = world_3;
            param_37 = _e244;
            let _e246 = p[2u];
            param_38 = _e246;
            let _e247 = bias_4;
            param_39 = _e247;
            let _e248 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e248;
        } else {
            break;
        }
        continuing {
            let _e249 = c_1;
            c_1 = (_e249 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e118 = (*rgb);
    let _e119 = shadowData_1;
    param_40 = _e119.xyz;
    let _e122 = shadowData_1[3u];
    param_41 = _e122;
    let _e123 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e124 = param_42;
    ignoredCascade = _e124;
    return (_e118 * _e123);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;
    var param_47: vec3<f32>;
    var param_48: vec2<f32>;

    if override_type_6_ {
        let _e119 = (*rgb_1);
        param_43 = _e119;
        let _e120 = frag_tex_coord0_1;
        param_44 = _e120;
        let _e121 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e121;
    }
    if override_type_6_1 {
        let _e122 = (*rgb_1);
        param_45 = _e122;
        let _e123 = frag_tex_coord1_1;
        param_46 = _e123;
        let _e124 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e124;
    }
    if override_type_6_2 {
        let _e125 = (*rgb_1);
        param_47 = _e125;
        let _e126 = frag_tex_coord2_1;
        param_48 = _e126;
        let _e127 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_47), (&param_48));
        return _e127;
    }
    let _e128 = (*rgb_1);
    return _e128;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e115 = (*rgb_2);
    let _e118 = unnamed.worldLightParams[0u];
    boosted = (_e115 * _e118);
    let _e121 = boosted[0u];
    let _e123 = boosted[1u];
    let _e125 = boosted[2u];
    peak = max(_e121, max(_e123, _e125));
    let _e128 = peak;
    if (_e128 > 1f) {
        let _e130 = peak;
        let _e131 = boosted;
        boosted = (_e131 / vec3(_e130));
    }
    let _e134 = boosted;
    return _e134;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e116 = (*c_2);
    (*c_2) = max(_e116, vec3<f32>(0f, 0f, 0f));
    let _e118 = (*c_2);
    cutoff = (_e118 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e120 = (*c_2);
    lo = (_e120 / vec3(12.92f));
    let _e123 = (*c_2);
    hi = pow(((_e123 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e128 = hi;
    let _e129 = lo;
    let _e130 = cutoff;
    return mix(_e128, _e129, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e130));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;

    let _e118 = (*role);
    let _e120 = (*role);
    let _e125 = unnamed.packed_indices[(_e118 / 4u)][(_e120 % 4u)];
    let _e128 = (*role);
    let _e130 = (*role);
    let _e135 = unnamed.packed_indices[(_e128 / 4u)][(_e130 % 4u)];
    let _e140 = (*uv);
    let _e141 = textureSample(wired_bindless_images[(_e125 & 4095u)], wired_bindless_samplers[((_e135 >> bitcast<u32>(12i)) & 255u)], _e140);
    c_3 = _e141;
    let _e142 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e142))) == 0i) {
        let _e147 = c_3;
        param_49 = _e147.xyz;
        let _e149 = sRGBToLinear_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e149.x;
        c_3[1u] = _e149.y;
        c_3[2u] = _e149.z;
    }
    let _e156 = (*slot);
    if (lightmap_slot == (_e156 + 1i)) {
        let _e159 = c_3;
        param_50 = _e159.xyz;
        let _e161 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e161.x;
        c_3[1u] = _e161.y;
        c_3[2u] = _e161.z;
    }
    let _e168 = c_3;
    return _e168;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_51: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_52: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_53: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var sampledColor1_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var sampledColor2_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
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
    var param_63: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_64: f32;
    var param_65: vec4<f32>;

    let _e157 = unnamed.packed_indices[0i][3u];
    let _e163 = unnamed.packed_indices[0i][3u];
    let _e168 = fog_tex_coord_1;
    let _e169 = textureSample(wired_bindless_images[(_e157 & 4095u)], wired_bindless_samplers[((_e163 >> bitcast<u32>(12i)) & 255u)], _e168);
    fog = _e169;
    let _e170 = frag_color0In_1;
    param_51 = _e170.xyz;
    let _e172 = sRGBToLinear_u0028_vf3_u003b((&param_51));
    let _e174 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e172.x, _e172.y, _e172.z, _e174);
    let _e179 = frag_color1In_1;
    param_52 = _e179.xyz;
    let _e181 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e183 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e181.x, _e181.y, _e181.z, _e183);
    let _e188 = frag_color2In_1;
    param_53 = _e188.xyz;
    let _e190 = sRGBToLinear_u0028_vf3_u003b((&param_53));
    let _e192 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e190.x, _e190.y, _e190.z, _e192);
    param_54 = 0u;
    let _e197 = frag_tex_coord0_1;
    param_55 = _e197;
    param_56 = 0i;
    let _e198 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor0_ = _e198;
    param_57 = 1u;
    let _e199 = frag_tex_coord1_1;
    param_58 = _e199;
    param_59 = 1i;
    let _e200 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor1_ = _e200;
    param_60 = 2u;
    let _e201 = frag_tex_coord2_1;
    param_61 = _e201;
    param_62 = 2i;
    let _e202 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor2_ = _e202;
    let _e203 = sampledColor0_;
    let _e204 = frag_color0_;
    color0_ = (_e203 * _e204);
    if override_type_6_5 {
        let _e206 = sampledColor1_;
        let _e207 = frag_color1_;
        color1_ = (_e206 * _e207);
        let _e209 = sampledColor2_;
        let _e210 = frag_color2_;
        color2_ = (_e209 * _e210);
        let _e212 = color0_;
        let _e214 = color1_;
        let _e217 = color2_;
        let _e219 = ((_e212.xyz + _e214.xyz) + _e217.xyz);
        let _e221 = color0_[3u];
        let _e223 = color1_[3u];
        let _e226 = color2_[3u];
        base = vec4<f32>(_e219.x, _e219.y, _e219.z, ((_e221 * _e223) * _e226));
    } else {
        if override_type_6_6 {
            let _e232 = sampledColor1_;
            let _e233 = frag_color1_;
            color1_1 = (_e232 * _e233);
            let _e235 = sampledColor2_;
            let _e236 = frag_color2_;
            color2_1 = (_e235 * _e236);
            let _e239 = color0_[3u];
            let _e240 = color0_;
            color0_ = (_e240 * _e239);
            let _e243 = color1_1[3u];
            let _e244 = color1_1;
            color1_1 = (_e244 * _e243);
            let _e247 = color2_1[3u];
            let _e248 = color2_1;
            color2_1 = (_e248 * _e247);
            let _e250 = color0_;
            let _e252 = color1_1;
            let _e255 = color2_1;
            let _e257 = ((_e250.xyz + _e252.xyz) + _e255.xyz);
            let _e259 = color0_[3u];
            let _e261 = color1_1[3u];
            let _e264 = color2_1[3u];
            base = vec4<f32>(_e257.x, _e257.y, _e257.z, ((_e259 * _e261) * _e264));
        } else {
            if override_type_6_7 {
                let _e270 = sampledColor1_;
                let _e271 = frag_color1_;
                color1_2 = (_e270 * _e271);
                let _e273 = sampledColor2_;
                let _e274 = frag_color2_;
                color2_2 = (_e273 * _e274);
                let _e277 = color0_[3u];
                let _e279 = color0_;
                color0_ = (_e279 * (1f - _e277));
                let _e282 = color1_2[3u];
                let _e284 = color1_2;
                color1_2 = (_e284 * (1f - _e282));
                let _e287 = color2_2[3u];
                let _e289 = color2_2;
                color2_2 = (_e289 * (1f - _e287));
                let _e291 = color0_;
                let _e293 = color1_2;
                let _e296 = color2_2;
                let _e298 = ((_e291.xyz + _e293.xyz) + _e296.xyz);
                let _e300 = color0_[3u];
                let _e302 = color1_2[3u];
                let _e305 = color2_2[3u];
                base = vec4<f32>(_e298.x, _e298.y, _e298.z, ((_e300 * _e302) * _e305));
            } else {
                if override_type_6_8 {
                    let _e311 = sampledColor1_;
                    let _e312 = frag_color1_;
                    color1_3 = (_e311 * _e312);
                    let _e314 = sampledColor2_;
                    let _e315 = frag_color2_;
                    color2_3 = (_e314 * _e315);
                    let _e317 = color0_;
                    let _e318 = color1_3;
                    let _e320 = color1_3[3u];
                    let _e323 = color2_3;
                    let _e325 = color2_3[3u];
                    base = mix(mix(_e317, _e318, vec4(_e320)), _e323, vec4(_e325));
                } else {
                    if override_type_6_9 {
                        let _e328 = sampledColor1_;
                        let _e329 = frag_color1_;
                        color1_4 = (_e328 * _e329);
                        let _e331 = sampledColor2_;
                        let _e332 = frag_color2_;
                        color2_4 = (_e331 * _e332);
                        let _e334 = color2_4;
                        let _e335 = color1_4;
                        let _e336 = color0_;
                        let _e338 = color1_4[3u];
                        let _e342 = color2_4[3u];
                        base = mix(_e334, mix(_e335, _e336, vec4(_e338)), vec4(_e342));
                    } else {
                        if override_type_6_10 {
                            let _e345 = sampledColor1_;
                            let _e346 = frag_color1_;
                            color1_5 = (_e345 * _e346);
                            let _e348 = sampledColor2_;
                            let _e349 = frag_color2_;
                            color2_5 = (_e348 * _e349);
                            let _e351 = color2_5;
                            let _e353 = color2_5[3u];
                            let _e356 = color1_5;
                            let _e358 = color1_5[3u];
                            let _e362 = color0_;
                            base = (((_e351 + vec4(_e353)) * (_e356 + vec4(_e358))) * _e362);
                        } else {
                            let _e364 = sampledColor1_;
                            let _e365 = frag_color1_;
                            color1_6 = (_e364 * _e365);
                            let _e367 = sampledColor2_;
                            let _e368 = frag_color2_;
                            color2_6 = (_e367 * _e368);
                            let _e370 = color0_;
                            let _e372 = color1_6;
                            let _e375 = color2_6;
                            let _e377 = ((_e370.xyz * _e372.xyz) * _e375.xyz);
                            base[0u] = _e377.x;
                            base[1u] = _e377.y;
                            base[2u] = _e377.z;
                            let _e385 = color0_[3u];
                            let _e387 = color1_6[3u];
                            let _e390 = color2_6[3u];
                            base[3u] = ((_e385 * _e387) * _e390);
                        }
                    }
                }
            }
        }
    }
    let _e393 = base;
    param_63 = _e393.xyz;
    let _e395 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_63));
    base[0u] = _e395.x;
    base[1u] = _e395.y;
    base[2u] = _e395.z;
    if override_type_6_11 {
        let _e404 = unnamed.worldLightParams[1u];
        wetness = clamp(_e404, 0f, 1f);
        let _e408 = unnamed.worldLightParams[2u];
        frost = clamp(_e408, 0f, 1f);
        let _e410 = base;
        luminance = dot(_e410.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e413 = wetness;
        let _e415 = base;
        let _e417 = (_e415.xyz * mix(1f, 0.82f, _e413));
        base[0u] = _e417.x;
        base[1u] = _e417.y;
        base[2u] = _e417.z;
        let _e424 = base;
        let _e426 = luminance;
        let _e428 = luminance;
        let _e430 = luminance;
        let _e432 = frost;
        let _e435 = mix(_e424.xyz, vec3<f32>((_e426 * 0.88f), (_e428 * 0.94f), _e430), vec3((_e432 * 0.55f)));
        base[0u] = _e435.x;
        base[1u] = _e435.y;
        base[2u] = _e435.z;
    }
    let _e444 = unnamed.materialFactors[0u];
    if (_e444 >= 0f) {
        let _e447 = unnamed.materialBaseColor;
        let _e448 = base;
        base = (_e448 * _e447);
    }
    let _e450 = color0_;
    let _e453 = unnamed.emissionRadiance;
    let _e456 = base;
    let _e458 = (_e456.xyz + (_e450.xyz * _e453.xyz));
    base[0u] = _e458.x;
    base[1u] = _e458.y;
    base[2u] = _e458.z;
    let _e465 = wired_advanced_fog_enabled_u0028_();
    if _e465 {
        let _e466 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e466;
        if override_type_6_12 {
            let _e467 = fogAmount;
            let _e469 = base;
            let _e471 = (_e469.xyz * (1f - _e467));
            base[0u] = _e471.x;
            base[1u] = _e471.y;
            base[2u] = _e471.z;
        } else {
            if override_type_6_13 {
                let _e478 = fogAmount;
                let _e480 = base;
                base = (_e480 * (1f - _e478));
            } else {
                if override_type_6_14 {
                    let _e482 = fogAmount;
                    let _e485 = base[3u];
                    base[3u] = (_e485 * (1f - _e482));
                } else {
                    let _e488 = base;
                    let _e491 = unnamed.advancedFogColorDensity;
                    let _e493 = fogAmount;
                    let _e495 = mix(_e488.xyz, _e491.xyz, vec3(_e493));
                    base[0u] = _e495.x;
                    base[1u] = _e495.y;
                    base[2u] = _e495.z;
                }
            }
        }
    } else {
        if override_type_6_15 {
            let _e502 = base;
            let _e505 = fog[3u];
            let _e507 = (_e502.xyz * (1f - _e505));
            base[0u] = _e507.x;
            base[1u] = _e507.y;
            base[2u] = _e507.z;
        } else {
            if override_type_6_16 {
                let _e514 = base;
                let _e516 = fog[3u];
                base = (_e514 * (1f - _e516));
            } else {
                if override_type_6_17 {
                    let _e520 = base[3u];
                    let _e522 = fog[3u];
                    base[3u] = (_e520 * (1f - _e522));
                } else {
                    let _e526 = base;
                    let _e527 = fog;
                    let _e529 = unnamed.fogColor;
                    let _e532 = fog[3u];
                    base = mix(_e526, (_e527 * _e529), vec4(_e532));
                }
            }
        }
    }
    if override_type_6_18 {
        let _e536 = base[3u];
        if (_e536 == 0f) {
            discard;
        }
    } else {
        if override_type_6_19 {
            let _e538 = base;
            let _e540 = base;
            if (dot(_e538.xyz, _e540.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e544 = base;
    out_color = _e544;
    param_64 = 1f;
    let _e545 = base;
    param_65 = _e545;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_64), (&param_65));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
