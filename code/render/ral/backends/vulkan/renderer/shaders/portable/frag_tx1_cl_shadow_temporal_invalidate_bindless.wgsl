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
override override_type_6_4: bool = (override_type_6_2 || override_type_6_3);
override override_type_6_5: bool = (tex_mode == 3i);
override override_type_6_6: bool = (tex_mode == 4i);
override override_type_6_7: bool = (tex_mode == 5i);
override override_type_6_8: bool = (tex_mode == 6i);
override override_type_6_9: bool = (tex_mode == 7i);
override override_type_6_10: bool = (lightmap_slot != 0i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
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
    var phi_381_: bool;

    let _e108 = (*receiver_1);
    let _e109 = (*bias_1);
    z = (_e108 - _e109);
    let _e111 = (*worldDepth_1);
    let _e112 = z;
    world_1 = select(1f, 0.88f, (_e111 < _e112));
    let _e115 = (*modelDepth);
    let _e116 = z;
    let _e117 = (_e115 >= _e116);
    phi_381_ = _e117;
    if !(_e117) {
        let _e119 = (*worldDepth_1);
        let _e120 = (*modelDepth);
        let _e122 = (*worldDepth_1);
        let _e123 = z;
        phi_381_ = ((_e119 > _e120) && (_e122 < _e123));
    }
    let _e127 = phi_381_;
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
    var phi_655_: bool;
    var phi_662_: bool;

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
            phi_655_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_655_ = (_e152 <= 0f);
            }
            let _e155 = phi_655_;
            phi_662_ = _e155;
            if !(_e155) {
                let _e158 = p[2u];
                phi_662_ = (_e158 >= 1f);
            }
            let _e161 = phi_662_;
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

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e102 = (*staticLighting);
    return (_e102 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e107 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e107) {
        let _e109 = (*rgb_1);
        return _e109;
    }
    if override_type_6_ {
        let _e110 = (*rgb_1);
        param_44 = _e110;
        let _e111 = frag_tex_coord0_1;
        param_45 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e112;
    }
    if override_type_6_1 {
        let _e113 = (*rgb_1);
        param_46 = _e113;
        let _e114 = frag_tex_coord1_1;
        param_47 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e115;
    }
    let _e116 = (*rgb_1);
    return _e116;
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
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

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
        param_48 = _e136.xyz;
        let _e138 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e138.x;
        c_3[1u] = _e138.y;
        c_3[2u] = _e138.z;
    }
    let _e145 = (*slot);
    if (lightmap_slot == (_e145 + 1i)) {
        let _e148 = c_3;
        param_49 = _e148.xyz;
        let _e150 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e150.x;
        c_3[1u] = _e150.y;
        c_3[2u] = _e150.z;
    }
    let _e157 = c_3;
    return _e157;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_50: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_51: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var sampledColor1_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_58: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_59: f32;
    var param_60: vec4<f32>;
    var phi_1035_: bool;

    let _e129 = frag_color0In_1;
    param_50 = _e129.xyz;
    let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e133 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e131.x, _e131.y, _e131.z, _e133);
    let _e138 = frag_color1In_1;
    param_51 = _e138.xyz;
    let _e140 = sRGBToLinear_u0028_vf3_u003b((&param_51));
    let _e142 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e140.x, _e140.y, _e140.z, _e142);
    param_52 = 0u;
    let _e147 = frag_tex_coord0_1;
    param_53 = _e147;
    param_54 = 0i;
    let _e148 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e148;
    param_55 = 1u;
    let _e149 = frag_tex_coord1_1;
    param_56 = _e149;
    param_57 = 1i;
    let _e150 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor1_ = _e150;
    let _e151 = sampledColor0_;
    let _e152 = frag_color0_;
    color0_ = (_e151 * _e152);
    if override_type_6_4 {
        let _e154 = sampledColor1_;
        let _e155 = frag_color1_;
        color1_ = (_e154 * _e155);
        let _e157 = color0_;
        let _e159 = color1_;
        let _e161 = (_e157.xyz + _e159.xyz);
        let _e163 = color0_[3u];
        let _e165 = color1_[3u];
        base = vec4<f32>(_e161.x, _e161.y, _e161.z, (_e163 * _e165));
    } else {
        if override_type_6_5 {
            let _e171 = sampledColor1_;
            let _e172 = frag_color1_;
            color1_1 = (_e171 * _e172);
            let _e175 = color0_[3u];
            let _e176 = color0_;
            color0_ = (_e176 * _e175);
            let _e179 = color1_1[3u];
            let _e180 = color1_1;
            color1_1 = (_e180 * _e179);
            let _e182 = color0_;
            let _e184 = color1_1;
            let _e186 = (_e182.xyz + _e184.xyz);
            let _e188 = color0_[3u];
            let _e190 = color1_1[3u];
            base = vec4<f32>(_e186.x, _e186.y, _e186.z, (_e188 * _e190));
        } else {
            if override_type_6_6 {
                let _e196 = sampledColor1_;
                let _e197 = frag_color1_;
                color1_2 = (_e196 * _e197);
                let _e200 = color0_[3u];
                let _e202 = color0_;
                color0_ = (_e202 * (1f - _e200));
                let _e205 = color1_2[3u];
                let _e207 = color1_2;
                color1_2 = (_e207 * (1f - _e205));
                let _e209 = color0_;
                let _e211 = color1_2;
                let _e213 = (_e209.xyz + _e211.xyz);
                let _e215 = color0_[3u];
                let _e217 = color1_2[3u];
                base = vec4<f32>(_e213.x, _e213.y, _e213.z, (_e215 * _e217));
            } else {
                if override_type_6_7 {
                    let _e223 = sampledColor1_;
                    let _e224 = frag_color1_;
                    color1_3 = (_e223 * _e224);
                    let _e226 = color0_;
                    let _e227 = color1_3;
                    let _e229 = color1_3[3u];
                    base = mix(_e226, _e227, vec4(_e229));
                } else {
                    if override_type_6_8 {
                        let _e232 = sampledColor1_;
                        let _e233 = frag_color1_;
                        color1_4 = (_e232 * _e233);
                        let _e235 = color1_4;
                        let _e236 = color0_;
                        let _e238 = color1_4[3u];
                        base = mix(_e235, _e236, vec4(_e238));
                    } else {
                        if override_type_6_9 {
                            let _e241 = sampledColor1_;
                            let _e242 = frag_color1_;
                            color1_5 = (_e241 * _e242);
                            let _e244 = color1_5;
                            let _e246 = color1_5[3u];
                            let _e249 = color0_;
                            base = ((_e244 + vec4(_e246)) * _e249);
                        } else {
                            let _e251 = sampledColor1_;
                            let _e252 = frag_color1_;
                            color1_6 = (_e251 * _e252);
                            let _e254 = color0_;
                            let _e256 = color1_6;
                            let _e258 = (_e254.xyz * _e256.xyz);
                            base[0u] = _e258.x;
                            base[1u] = _e258.y;
                            base[2u] = _e258.z;
                            let _e266 = color0_[3u];
                            let _e268 = color1_6[3u];
                            base[3u] = (_e266 * _e268);
                        }
                    }
                }
            }
        }
    }
    let _e271 = base;
    param_58 = _e271.xyz;
    let _e273 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_58));
    base[0u] = _e273.x;
    base[1u] = _e273.y;
    base[2u] = _e273.z;
    phi_1035_ = override_type_6_10;
    if override_type_6_10 {
        let _e281 = unnamed.worldLightParams;
        phi_1035_ = any((_e281.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e286 = phi_1035_;
    if _e286 {
        let _e289 = unnamed.worldLightParams[1u];
        wetness = clamp(_e289, 0f, 1f);
        let _e293 = unnamed.worldLightParams[2u];
        frost = clamp(_e293, 0f, 1f);
        let _e295 = base;
        luminance = dot(_e295.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e298 = wetness;
        let _e300 = base;
        let _e302 = (_e300.xyz * mix(1f, 0.82f, _e298));
        base[0u] = _e302.x;
        base[1u] = _e302.y;
        base[2u] = _e302.z;
        let _e309 = base;
        let _e311 = luminance;
        let _e313 = luminance;
        let _e315 = luminance;
        let _e317 = frost;
        let _e320 = mix(_e309.xyz, vec3<f32>((_e311 * 0.88f), (_e313 * 0.94f), _e315), vec3((_e317 * 0.55f)));
        base[0u] = _e320.x;
        base[1u] = _e320.y;
        base[2u] = _e320.z;
    }
    let _e329 = unnamed.materialFactors[0u];
    if (_e329 >= 0f) {
        let _e332 = unnamed.materialBaseColor;
        let _e333 = base;
        base = (_e333 * _e332);
    }
    let _e335 = color0_;
    let _e338 = unnamed.emissionRadiance;
    let _e341 = base;
    let _e343 = (_e341.xyz + (_e335.xyz * _e338.xyz));
    base[0u] = _e343.x;
    base[1u] = _e343.y;
    base[2u] = _e343.z;
    let _e350 = wired_advanced_fog_enabled_u0028_();
    if _e350 {
        let _e351 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e351;
        let _e352 = base;
        let _e355 = unnamed.advancedFogColorDensity;
        let _e357 = fogAmount;
        let _e359 = mix(_e352.xyz, _e355.xyz, vec3(_e357));
        base[0u] = _e359.x;
        base[1u] = _e359.y;
        base[2u] = _e359.z;
    }
    if override_type_6_11 {
        let _e367 = base[3u];
        if (_e367 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e369 = base;
            let _e371 = base;
            if (dot(_e369.xyz, _e371.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e375 = base;
    out_color = _e375;
    param_59 = 1f;
    let _e376 = base;
    param_60 = _e376;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_59), (&param_60));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
