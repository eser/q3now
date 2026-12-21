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
override override_type_6_5: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
override override_type_6_9: bool = (acff == 1i);
override override_type_6_10: bool = (acff == 2i);
override override_type_6_11: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e104 = (*sceneColor)[0u];
    let _e106 = (*sceneColor)[1u];
    let _e108 = (*sceneColor)[2u];
    let _e113 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e104, max(_e106, _e108)), 0f, 1f), 0f, 0f, clamp(_e113, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e104 + 0.5f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e111 = fogType;
    let _e114 = fogType;
    return (((_e109 > 0.5f) && (_e111 >= 1i)) && (_e114 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e104 = wired_advanced_fog_enabled_u0028_();
    if !(_e104) {
        return 0f;
    }
    let _e107 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e107, 0.000001f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e112 + 0.5f));
    let _e115 = fogType_1;
    if (_e115 == 1i) {
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e119 <= 0f) {
            return 0f;
        }
        let _e121 = viewDepth;
        let _e124 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e121 / _e124), 0f, 1f);
    }
    let _e129 = unnamed.advancedFogColorDensity[3u];
    let _e131 = viewDepth;
    opticalDepth = (max(_e129, 0f) * _e131);
    let _e133 = fogType_1;
    if (_e133 == 2i) {
        let _e135 = opticalDepth;
        return clamp((1f - exp(-(_e135))), 0f, 1f);
    }
    let _e140 = opticalDepth;
    let _e141 = opticalDepth;
    return clamp((1f - exp(-((_e140 * _e141)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e108 = (*worldDepth);
    let _e109 = (*receiver);
    let _e110 = (*bias);
    world = select(1f, 0.88f, (_e108 < (_e109 - _e110)));
    let _e114 = world;
    let _e115 = (*shell);
    let _e116 = world;
    filtered = (_e114 + ((_e115 - _e116) * 0.35f));
    let _e120 = (*opaque);
    let _e121 = filtered;
    let _e123 = (*opaque);
    let _e124 = filtered;
    return select(_e124, _e123, (_e120 < _e121));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_373_: bool;

    let _e108 = (*receiver_1);
    let _e109 = (*bias_1);
    z = (_e108 - _e109);
    let _e111 = (*worldDepth_1);
    let _e112 = z;
    world_1 = select(1f, 0.88f, (_e111 < _e112));
    let _e115 = (*modelDepth);
    let _e116 = z;
    let _e117 = (_e115 >= _e116);
    phi_373_ = _e117;
    if !(_e117) {
        let _e119 = (*worldDepth_1);
        let _e120 = (*modelDepth);
        let _e122 = (*worldDepth_1);
        let _e123 = z;
        phi_373_ = ((_e119 > _e120) && (_e122 < _e123));
    }
    let _e127 = phi_373_;
    if _e127 {
        let _e128 = world_1;
        return _e128;
    }
    let _e129 = (*receiver_1);
    let _e130 = (*modelDepth);
    gap = ((_e129 - _e130) * 8192f);
    let _e133 = world_1;
    let _e134 = gap;
    return (_e133 * (0.48f + (0.52f * smoothstep(80f, 112f, _e134))));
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

    let _e137 = (*receiver_2);
    let _e138 = (*bias_2);
    z_1 = (_e137 - _e138);
    let _e140 = (*d00_);
    let _e141 = z_1;
    let _e143 = (*d10_);
    let _e144 = z_1;
    let _e147 = (*d01_);
    let _e148 = z_1;
    let _e151 = (*d11_);
    let _e152 = z_1;
    if ((((_e140 >= _e141) && (_e143 >= _e144)) && (_e147 >= _e148)) && (_e151 >= _e152)) {
        let _e155 = (*worldDepth_2);
        let _e156 = z_1;
        return select(1f, 0.88f, (_e155 < _e156));
    }
    let _e159 = (*worldDepth_2);
    param = _e159;
    let _e160 = (*d00_);
    param_1 = _e160;
    let _e161 = (*receiver_2);
    param_2 = _e161;
    let _e162 = (*bias_2);
    param_3 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e163;
    let _e164 = (*worldDepth_2);
    param_4 = _e164;
    let _e165 = (*d10_);
    param_5 = _e165;
    let _e166 = (*receiver_2);
    param_6 = _e166;
    let _e167 = (*bias_2);
    param_7 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e168;
    let _e169 = (*worldDepth_2);
    param_8 = _e169;
    let _e170 = (*d01_);
    param_9 = _e170;
    let _e171 = (*receiver_2);
    param_10 = _e171;
    let _e172 = (*bias_2);
    param_11 = _e172;
    let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e173;
    let _e174 = (*worldDepth_2);
    param_12 = _e174;
    let _e175 = (*d11_);
    param_13 = _e175;
    let _e176 = (*receiver_2);
    param_14 = _e176;
    let _e177 = (*bias_2);
    param_15 = _e177;
    let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e178;
    let _e179 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e179);
    let _e181 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e181);
    let _e183 = a;
    let _e184 = b;
    let _e185 = a;
    let _e187 = (*x);
    row0_ = (_e183 + ((_e184 - _e185) * _e187));
    let _e190 = c;
    let _e191 = d;
    let _e192 = c;
    let _e194 = (*x);
    row1_ = (_e190 + ((_e191 - _e192) * _e194));
    let _e197 = row0_;
    let _e198 = row1_;
    let _e199 = row0_;
    let _e201 = (*y);
    mean = (_e197 + ((_e198 - _e199) * _e201));
    let _e204 = a;
    let _e205 = a;
    let _e207 = b;
    let _e208 = b;
    let _e210 = a;
    let _e211 = a;
    let _e214 = (*x);
    sq0_ = ((_e204 * _e205) + (((_e207 * _e208) - (_e210 * _e211)) * _e214));
    let _e217 = c;
    let _e218 = c;
    let _e220 = d;
    let _e221 = d;
    let _e223 = c;
    let _e224 = c;
    let _e227 = (*x);
    sq1_ = ((_e217 * _e218) + (((_e220 * _e221) - (_e223 * _e224)) * _e227));
    let _e230 = sq0_;
    let _e231 = sq1_;
    let _e232 = sq0_;
    let _e234 = (*y);
    let _e237 = mean;
    let _e238 = mean;
    variance = ((_e230 + ((_e231 - _e232) * _e234)) - (_e237 * _e238));
    let _e241 = mean;
    let _e242 = variance;
    return (_e241 - (1.75f * _e242));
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

    let _e115 = (*q);
    let _e121 = textureLoad(shadowMap, vec2<i32>(_e115.x, _e115.y), i32(_e115.z), 0i);
    let _e122 = (*q);
    let _e123 = (_e122 + vec3<i32>(1i, 0i, 0i));
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*q);
    let _e131 = (_e130 + vec3<i32>(0i, 1i, 0i));
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*q);
    let _e139 = (_e138 + vec3<i32>(1i, 1i, 0i));
    let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
    let _e146 = (*world_2);
    param_16 = _e146;
    param_17 = _e121.x;
    param_18 = _e129.x;
    param_19 = _e137.x;
    param_20 = _e145.x;
    let _e152 = (*f)[0u];
    param_21 = _e152;
    let _e154 = (*f)[1u];
    param_22 = _e154;
    let _e155 = (*z_2);
    param_23 = _e155;
    let _e156 = (*bias_3);
    param_24 = _e156;
    let _e157 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e157;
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
        let _e129 = c_1;
        if (_e129 < 3i) {
            let _e131 = c_1;
            let _e134 = unnamed.cascadeMVP[_e131];
            let _e135 = (*worldPos);
            p = (_e134 * vec4<f32>(_e135.x, _e135.y, _e135.z, 1f)).xyz;
            let _e143 = p[0u];
            let _e146 = p[1u];
            let _e149 = (max(abs(_e143), abs(_e146)) >= 0.99f);
            phi_647_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_647_ = (_e152 <= 0f);
            }
            let _e155 = phi_647_;
            phi_654_ = _e155;
            if !(_e155) {
                let _e158 = p[2u];
                phi_654_ = (_e158 >= 1f);
            }
            let _e161 = phi_654_;
            if _e161 {
                continue;
            }
            let _e162 = c_1;
            (*outCascade) = _e162;
            let _e163 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e163).y;
            let _e166 = p;
            let _e170 = edge;
            texel = ((_e166.xy + vec2(1f)) * (0.5f * f32(_e170)));
            let _e174 = texel;
            let _e175 = vec2<i32>(_e174);
            let _e176 = c_1;
            let _e179 = vec3<i32>(_e175.x, _e175.y, _e176);
            let _e185 = textureLoad(shadowMap, vec2<i32>(_e179.x, _e179.y), i32(_e179.z), 0i);
            world_3 = _e185.x;
            let _e187 = texel;
            let _e190 = vec2<i32>((_e187 - vec2(0.5f)));
            let _e191 = c_1;
            let _e195 = edge;
            q_1 = (vec3<i32>(_e190.x, _e190.y, _e191) + vec3<i32>(_e195, 0i, 0i));
            let _e198 = texel;
            f_1 = fract((_e198 - vec2(0.5f)));
            let _e202 = c_1;
            let _e203 = c_1;
            bias_4 = ((1.5f + (f32((_e202 * _e203)) * 2f)) / 8192f);
            let _e209 = q_1;
            param_25 = _e209;
            let _e210 = f_1;
            param_26 = _e210;
            let _e211 = world_3;
            param_27 = _e211;
            let _e213 = p[2u];
            param_28 = _e213;
            let _e214 = bias_4;
            param_29 = _e214;
            let _e215 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e215;
            let _e218 = unnamed.cascadeSplits[3u];
            if (_e218 <= 0f) {
                let _e220 = opaque_1;
                return _e220;
            }
            let _e221 = q_1;
            let _e222 = edge;
            param_30 = (_e221 + vec3<i32>(_e222, 0i, 0i));
            let _e225 = f_1;
            param_31 = _e225;
            let _e226 = world_3;
            param_32 = _e226;
            let _e228 = p[2u];
            param_33 = _e228;
            let _e229 = bias_4;
            param_34 = _e229;
            let _e230 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e230;
            let _e231 = opaque_1;
            param_35 = _e231;
            let _e232 = shell_1;
            param_36 = _e232;
            let _e233 = world_3;
            param_37 = _e233;
            let _e235 = p[2u];
            param_38 = _e235;
            let _e236 = bias_4;
            param_39 = _e236;
            let _e237 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e237;
        } else {
            break;
        }
        continuing {
            let _e238 = c_1;
            c_1 = (_e238 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e107 = (*rgb);
    let _e108 = shadowData_1;
    param_40 = _e108.xyz;
    let _e111 = shadowData_1[3u];
    param_41 = _e111;
    let _e112 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e113 = param_42;
    ignoredCascade = _e113;
    return (_e107 * _e112);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;
    var param_47: vec3<f32>;
    var param_48: vec2<f32>;

    if override_type_6_ {
        let _e108 = (*rgb_1);
        param_43 = _e108;
        let _e109 = frag_tex_coord0_1;
        param_44 = _e109;
        let _e110 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e110;
    }
    if override_type_6_1 {
        let _e111 = (*rgb_1);
        param_45 = _e111;
        let _e112 = frag_tex_coord1_1;
        param_46 = _e112;
        let _e113 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e113;
    }
    if override_type_6_2 {
        let _e114 = (*rgb_1);
        param_47 = _e114;
        let _e115 = frag_tex_coord2_1;
        param_48 = _e115;
        let _e116 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_47), (&param_48));
        return _e116;
    }
    let _e117 = (*rgb_1);
    return _e117;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e104 = (*rgb_2);
    let _e107 = unnamed.worldLightParams[0u];
    boosted = (_e104 * _e107);
    let _e110 = boosted[0u];
    let _e112 = boosted[1u];
    let _e114 = boosted[2u];
    peak = max(_e110, max(_e112, _e114));
    let _e117 = peak;
    if (_e117 > 1f) {
        let _e119 = peak;
        let _e120 = boosted;
        boosted = (_e120 / vec3(_e119));
    }
    let _e123 = boosted;
    return _e123;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e105 = (*c_2);
    (*c_2) = max(_e105, vec3<f32>(0f, 0f, 0f));
    let _e107 = (*c_2);
    cutoff = (_e107 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e109 = (*c_2);
    lo = (_e109 / vec3(12.92f));
    let _e112 = (*c_2);
    hi = pow(((_e112 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e117 = hi;
    let _e118 = lo;
    let _e119 = cutoff;
    return mix(_e117, _e118, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e119));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;

    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e117 = (*role);
    let _e119 = (*role);
    let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
    let _e129 = (*uv);
    let _e130 = textureSample(wired_bindless_images[(_e114 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    c_3 = _e130;
    let _e131 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e131))) == 0i) {
        let _e136 = c_3;
        param_49 = _e136.xyz;
        let _e138 = sRGBToLinear_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e138.x;
        c_3[1u] = _e138.y;
        c_3[2u] = _e138.z;
    }
    let _e145 = (*slot);
    if (lightmap_slot == (_e145 + 1i)) {
        let _e148 = c_3;
        param_50 = _e148.xyz;
        let _e150 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e150.x;
        c_3[1u] = _e150.y;
        c_3[2u] = _e150.z;
    }
    let _e157 = c_3;
    return _e157;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_51: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var sampledColor1_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor2_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_61: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_62: f32;
    var param_63: vec4<f32>;

    let _e134 = unnamed.packed_indices[0i][3u];
    let _e140 = unnamed.packed_indices[0i][3u];
    let _e145 = fog_tex_coord_1;
    let _e146 = textureSample(wired_bindless_images[(_e134 & 4095u)], wired_bindless_samplers[((_e140 >> bitcast<u32>(12i)) & 255u)], _e145);
    fog = _e146;
    let _e147 = frag_color0In_1;
    param_51 = _e147.xyz;
    let _e149 = sRGBToLinear_u0028_vf3_u003b((&param_51));
    let _e151 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e149.x, _e149.y, _e149.z, _e151);
    param_52 = 0u;
    let _e156 = frag_tex_coord0_1;
    param_53 = _e156;
    param_54 = 0i;
    let _e157 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e157;
    param_55 = 1u;
    let _e158 = frag_tex_coord1_1;
    param_56 = _e158;
    param_57 = 1i;
    let _e159 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor1_ = _e159;
    param_58 = 2u;
    let _e160 = frag_tex_coord2_1;
    param_59 = _e160;
    param_60 = 2i;
    let _e161 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor2_ = _e161;
    let _e162 = sampledColor0_;
    let _e163 = frag_color0_;
    color0_ = (_e162 * _e163);
    if override_type_6_3 {
        let _e165 = sampledColor1_;
        color1_ = _e165;
        let _e166 = sampledColor2_;
        color2_ = _e166;
        let _e167 = color0_;
        let _e169 = color1_;
        let _e172 = color2_;
        let _e174 = ((_e167.xyz + _e169.xyz) + _e172.xyz);
        let _e176 = color0_[3u];
        let _e178 = color1_[3u];
        let _e181 = color2_[3u];
        base = vec4<f32>(_e174.x, _e174.y, _e174.z, ((_e176 * _e178) * _e181));
    } else {
        if override_type_6_4 {
            let _e187 = sampledColor1_;
            let _e188 = frag_color0_;
            color1_1 = (_e187 * _e188);
            let _e190 = sampledColor2_;
            let _e191 = frag_color0_;
            color2_1 = (_e190 * _e191);
            let _e193 = color0_;
            let _e195 = color1_1;
            let _e198 = color2_1;
            let _e200 = ((_e193.xyz + _e195.xyz) + _e198.xyz);
            let _e202 = color0_[3u];
            let _e204 = color1_1[3u];
            let _e207 = color2_1[3u];
            base = vec4<f32>(_e200.x, _e200.y, _e200.z, ((_e202 * _e204) * _e207));
        } else {
            let _e213 = sampledColor1_;
            color1_2 = _e213;
            let _e214 = sampledColor2_;
            color2_2 = _e214;
            let _e215 = color0_;
            let _e217 = color1_2;
            let _e220 = color2_2;
            let _e222 = ((_e215.xyz * _e217.xyz) * _e220.xyz);
            base[0u] = _e222.x;
            base[1u] = _e222.y;
            base[2u] = _e222.z;
            let _e230 = color0_[3u];
            let _e232 = color1_2[3u];
            let _e235 = color2_2[3u];
            base[3u] = ((_e230 * _e232) * _e235);
        }
    }
    let _e238 = base;
    param_61 = _e238.xyz;
    let _e240 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e240.x;
    base[1u] = _e240.y;
    base[2u] = _e240.z;
    if override_type_6_5 {
        let _e249 = unnamed.worldLightParams[1u];
        wetness = clamp(_e249, 0f, 1f);
        let _e253 = unnamed.worldLightParams[2u];
        frost = clamp(_e253, 0f, 1f);
        let _e255 = base;
        luminance = dot(_e255.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e258 = wetness;
        let _e260 = base;
        let _e262 = (_e260.xyz * mix(1f, 0.82f, _e258));
        base[0u] = _e262.x;
        base[1u] = _e262.y;
        base[2u] = _e262.z;
        let _e269 = base;
        let _e271 = luminance;
        let _e273 = luminance;
        let _e275 = luminance;
        let _e277 = frost;
        let _e280 = mix(_e269.xyz, vec3<f32>((_e271 * 0.88f), (_e273 * 0.94f), _e275), vec3((_e277 * 0.55f)));
        base[0u] = _e280.x;
        base[1u] = _e280.y;
        base[2u] = _e280.z;
    }
    let _e289 = unnamed.materialFactors[0u];
    if (_e289 >= 0f) {
        let _e292 = unnamed.materialBaseColor;
        let _e293 = base;
        base = (_e293 * _e292);
    }
    let _e295 = color0_;
    let _e298 = unnamed.emissionRadiance;
    let _e301 = base;
    let _e303 = (_e301.xyz + (_e295.xyz * _e298.xyz));
    base[0u] = _e303.x;
    base[1u] = _e303.y;
    base[2u] = _e303.z;
    let _e310 = wired_advanced_fog_enabled_u0028_();
    if _e310 {
        let _e311 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e311;
        if override_type_6_6 {
            let _e312 = fogAmount;
            let _e314 = base;
            let _e316 = (_e314.xyz * (1f - _e312));
            base[0u] = _e316.x;
            base[1u] = _e316.y;
            base[2u] = _e316.z;
        } else {
            if override_type_6_7 {
                let _e323 = fogAmount;
                let _e325 = base;
                base = (_e325 * (1f - _e323));
            } else {
                if override_type_6_8 {
                    let _e327 = fogAmount;
                    let _e330 = base[3u];
                    base[3u] = (_e330 * (1f - _e327));
                } else {
                    let _e333 = base;
                    let _e336 = unnamed.advancedFogColorDensity;
                    let _e338 = fogAmount;
                    let _e340 = mix(_e333.xyz, _e336.xyz, vec3(_e338));
                    base[0u] = _e340.x;
                    base[1u] = _e340.y;
                    base[2u] = _e340.z;
                }
            }
        }
    } else {
        if override_type_6_9 {
            let _e347 = base;
            let _e350 = fog[3u];
            let _e352 = (_e347.xyz * (1f - _e350));
            base[0u] = _e352.x;
            base[1u] = _e352.y;
            base[2u] = _e352.z;
        } else {
            if override_type_6_10 {
                let _e359 = base;
                let _e361 = fog[3u];
                base = (_e359 * (1f - _e361));
            } else {
                if override_type_6_11 {
                    let _e365 = base[3u];
                    let _e367 = fog[3u];
                    base[3u] = (_e365 * (1f - _e367));
                } else {
                    let _e371 = base;
                    let _e372 = fog;
                    let _e374 = unnamed.fogColor;
                    let _e377 = fog[3u];
                    base = mix(_e371, (_e372 * _e374), vec4(_e377));
                }
            }
        }
    }
    if override_type_6_12 {
        let _e381 = base[3u];
        if (_e381 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e383 = base;
            let _e385 = base;
            if (dot(_e383.xyz, _e385.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e389 = base;
    out_color = _e389;
    param_62 = 1f;
    let _e390 = base;
    param_63 = _e390;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_62), (&param_63));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
