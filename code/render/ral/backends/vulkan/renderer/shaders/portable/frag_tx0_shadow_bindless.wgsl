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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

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

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e81 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e81 + 0.5f));
    let _e86 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e88 = fogType;
    let _e91 = fogType;
    return (((_e86 > 0.5f) && (_e88 >= 1i)) && (_e91 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e81 = wired_advanced_fog_enabled_u0028_();
    if !(_e81) {
        return 0f;
    }
    let _e84 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e84, 0.000001f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e89 + 0.5f));
    let _e92 = fogType_1;
    if (_e92 == 1i) {
        let _e96 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e96 <= 0f) {
            return 0f;
        }
        let _e98 = viewDepth;
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e98 / _e101), 0f, 1f);
    }
    let _e106 = unnamed.advancedFogColorDensity[3u];
    let _e108 = viewDepth;
    opticalDepth = (max(_e106, 0f) * _e108);
    let _e110 = fogType_1;
    if (_e110 == 2i) {
        let _e112 = opticalDepth;
        return clamp((1f - exp(-(_e112))), 0f, 1f);
    }
    let _e117 = opticalDepth;
    let _e118 = opticalDepth;
    return clamp((1f - exp(-((_e117 * _e118)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e85 = (*worldDepth);
    let _e86 = (*receiver);
    let _e87 = (*bias);
    world = select(1f, 0.88f, (_e85 < (_e86 - _e87)));
    let _e91 = world;
    let _e92 = (*shell);
    let _e93 = world;
    filtered = (_e91 + ((_e92 - _e93) * 0.35f));
    let _e97 = (*opaque);
    let _e98 = filtered;
    let _e100 = (*opaque);
    let _e101 = filtered;
    return select(_e101, _e100, (_e97 < _e98));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_357_: bool;

    let _e85 = (*receiver_1);
    let _e86 = (*bias_1);
    z = (_e85 - _e86);
    let _e88 = (*worldDepth_1);
    let _e89 = z;
    world_1 = select(1f, 0.88f, (_e88 < _e89));
    let _e92 = (*modelDepth);
    let _e93 = z;
    let _e94 = (_e92 >= _e93);
    phi_357_ = _e94;
    if !(_e94) {
        let _e96 = (*worldDepth_1);
        let _e97 = (*modelDepth);
        let _e99 = (*worldDepth_1);
        let _e100 = z;
        phi_357_ = ((_e96 > _e97) && (_e99 < _e100));
    }
    let _e104 = phi_357_;
    if _e104 {
        let _e105 = world_1;
        return _e105;
    }
    let _e106 = (*receiver_1);
    let _e107 = (*modelDepth);
    gap = ((_e106 - _e107) * 8192f);
    let _e110 = world_1;
    let _e111 = gap;
    return (_e110 * (0.48f + (0.52f * smoothstep(80f, 112f, _e111))));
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

    let _e114 = (*receiver_2);
    let _e115 = (*bias_2);
    z_1 = (_e114 - _e115);
    let _e117 = (*d00_);
    let _e118 = z_1;
    let _e120 = (*d10_);
    let _e121 = z_1;
    let _e124 = (*d01_);
    let _e125 = z_1;
    let _e128 = (*d11_);
    let _e129 = z_1;
    if ((((_e117 >= _e118) && (_e120 >= _e121)) && (_e124 >= _e125)) && (_e128 >= _e129)) {
        let _e132 = (*worldDepth_2);
        let _e133 = z_1;
        return select(1f, 0.88f, (_e132 < _e133));
    }
    let _e136 = (*worldDepth_2);
    param = _e136;
    let _e137 = (*d00_);
    param_1 = _e137;
    let _e138 = (*receiver_2);
    param_2 = _e138;
    let _e139 = (*bias_2);
    param_3 = _e139;
    let _e140 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e140;
    let _e141 = (*worldDepth_2);
    param_4 = _e141;
    let _e142 = (*d10_);
    param_5 = _e142;
    let _e143 = (*receiver_2);
    param_6 = _e143;
    let _e144 = (*bias_2);
    param_7 = _e144;
    let _e145 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e145;
    let _e146 = (*worldDepth_2);
    param_8 = _e146;
    let _e147 = (*d01_);
    param_9 = _e147;
    let _e148 = (*receiver_2);
    param_10 = _e148;
    let _e149 = (*bias_2);
    param_11 = _e149;
    let _e150 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e150;
    let _e151 = (*worldDepth_2);
    param_12 = _e151;
    let _e152 = (*d11_);
    param_13 = _e152;
    let _e153 = (*receiver_2);
    param_14 = _e153;
    let _e154 = (*bias_2);
    param_15 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e155;
    let _e156 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e156);
    let _e158 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e158);
    let _e160 = a;
    let _e161 = b;
    let _e162 = a;
    let _e164 = (*x);
    row0_ = (_e160 + ((_e161 - _e162) * _e164));
    let _e167 = c;
    let _e168 = d;
    let _e169 = c;
    let _e171 = (*x);
    row1_ = (_e167 + ((_e168 - _e169) * _e171));
    let _e174 = row0_;
    let _e175 = row1_;
    let _e176 = row0_;
    let _e178 = (*y);
    mean = (_e174 + ((_e175 - _e176) * _e178));
    let _e181 = a;
    let _e182 = a;
    let _e184 = b;
    let _e185 = b;
    let _e187 = a;
    let _e188 = a;
    let _e191 = (*x);
    sq0_ = ((_e181 * _e182) + (((_e184 * _e185) - (_e187 * _e188)) * _e191));
    let _e194 = c;
    let _e195 = c;
    let _e197 = d;
    let _e198 = d;
    let _e200 = c;
    let _e201 = c;
    let _e204 = (*x);
    sq1_ = ((_e194 * _e195) + (((_e197 * _e198) - (_e200 * _e201)) * _e204));
    let _e207 = sq0_;
    let _e208 = sq1_;
    let _e209 = sq0_;
    let _e211 = (*y);
    let _e214 = mean;
    let _e215 = mean;
    variance = ((_e207 + ((_e208 - _e209) * _e211)) - (_e214 * _e215));
    let _e218 = mean;
    let _e219 = variance;
    return (_e218 - (1.75f * _e219));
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

    let _e92 = (*q);
    let _e98 = textureLoad(shadowMap, vec2<i32>(_e92.x, _e92.y), i32(_e92.z), 0i);
    let _e99 = (*q);
    let _e100 = (_e99 + vec3<i32>(1i, 0i, 0i));
    let _e106 = textureLoad(shadowMap, vec2<i32>(_e100.x, _e100.y), i32(_e100.z), 0i);
    let _e107 = (*q);
    let _e108 = (_e107 + vec3<i32>(0i, 1i, 0i));
    let _e114 = textureLoad(shadowMap, vec2<i32>(_e108.x, _e108.y), i32(_e108.z), 0i);
    let _e115 = (*q);
    let _e116 = (_e115 + vec3<i32>(1i, 1i, 0i));
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*world_2);
    param_16 = _e123;
    param_17 = _e98.x;
    param_18 = _e106.x;
    param_19 = _e114.x;
    param_20 = _e122.x;
    let _e129 = (*f)[0u];
    param_21 = _e129;
    let _e131 = (*f)[1u];
    param_22 = _e131;
    let _e132 = (*z_2);
    param_23 = _e132;
    let _e133 = (*bias_3);
    param_24 = _e133;
    let _e134 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e134;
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
    var phi_631_: bool;
    var phi_638_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e106 = c_1;
        if (_e106 < 3i) {
            let _e108 = c_1;
            let _e111 = unnamed.cascadeMVP[_e108];
            let _e112 = (*worldPos);
            p = (_e111 * vec4<f32>(_e112.x, _e112.y, _e112.z, 1f)).xyz;
            let _e120 = p[0u];
            let _e123 = p[1u];
            let _e126 = (max(abs(_e120), abs(_e123)) >= 0.99f);
            phi_631_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_631_ = (_e129 <= 0f);
            }
            let _e132 = phi_631_;
            phi_638_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_638_ = (_e135 >= 1f);
            }
            let _e138 = phi_638_;
            if _e138 {
                continue;
            }
            let _e139 = c_1;
            (*outCascade) = _e139;
            let _e140 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e140).y;
            let _e143 = p;
            let _e147 = edge;
            texel = ((_e143.xy + vec2(1f)) * (0.5f * f32(_e147)));
            let _e151 = texel;
            let _e152 = vec2<i32>(_e151);
            let _e153 = c_1;
            let _e156 = vec3<i32>(_e152.x, _e152.y, _e153);
            let _e162 = textureLoad(shadowMap, vec2<i32>(_e156.x, _e156.y), i32(_e156.z), 0i);
            world_3 = _e162.x;
            let _e164 = texel;
            let _e167 = vec2<i32>((_e164 - vec2(0.5f)));
            let _e168 = c_1;
            let _e172 = edge;
            q_1 = (vec3<i32>(_e167.x, _e167.y, _e168) + vec3<i32>(_e172, 0i, 0i));
            let _e175 = texel;
            f_1 = fract((_e175 - vec2(0.5f)));
            let _e179 = c_1;
            let _e180 = c_1;
            bias_4 = ((1.5f + (f32((_e179 * _e180)) * 2f)) / 8192f);
            let _e186 = q_1;
            param_25 = _e186;
            let _e187 = f_1;
            param_26 = _e187;
            let _e188 = world_3;
            param_27 = _e188;
            let _e190 = p[2u];
            param_28 = _e190;
            let _e191 = bias_4;
            param_29 = _e191;
            let _e192 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e192;
            let _e195 = unnamed.cascadeSplits[3u];
            if (_e195 <= 0f) {
                let _e197 = opaque_1;
                return _e197;
            }
            let _e198 = q_1;
            let _e199 = edge;
            param_30 = (_e198 + vec3<i32>(_e199, 0i, 0i));
            let _e202 = f_1;
            param_31 = _e202;
            let _e203 = world_3;
            param_32 = _e203;
            let _e205 = p[2u];
            param_33 = _e205;
            let _e206 = bias_4;
            param_34 = _e206;
            let _e207 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e207;
            let _e208 = opaque_1;
            param_35 = _e208;
            let _e209 = shell_1;
            param_36 = _e209;
            let _e210 = world_3;
            param_37 = _e210;
            let _e212 = p[2u];
            param_38 = _e212;
            let _e213 = bias_4;
            param_39 = _e213;
            let _e214 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e214;
        } else {
            break;
        }
        continuing {
            let _e215 = c_1;
            c_1 = (_e215 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e84 = (*rgb);
    let _e85 = shadowData_1;
    param_40 = _e85.xyz;
    let _e88 = shadowData_1[3u];
    param_41 = _e88;
    let _e89 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e90 = param_42;
    ignoredCascade = _e90;
    return (_e84 * _e89);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e79 = (*staticLighting);
    return (_e79 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e82 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e82) {
        let _e84 = (*rgb_1);
        return _e84;
    }
    if override_type_3_ {
        let _e85 = (*rgb_1);
        param_44 = _e85;
        let _e86 = frag_tex_coord0_1;
        param_45 = _e86;
        let _e87 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e87;
    }
    let _e88 = (*rgb_1);
    return _e88;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e81 = (*rgb_2);
    let _e84 = unnamed.worldLightParams[0u];
    boosted = (_e81 * _e84);
    let _e87 = boosted[0u];
    let _e89 = boosted[1u];
    let _e91 = boosted[2u];
    peak = max(_e87, max(_e89, _e91));
    let _e94 = peak;
    if (_e94 > 1f) {
        let _e96 = peak;
        let _e97 = boosted;
        boosted = (_e97 / vec3(_e96));
    }
    let _e100 = boosted;
    return _e100;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e82 = (*c_2);
    (*c_2) = max(_e82, vec3<f32>(0f, 0f, 0f));
    let _e84 = (*c_2);
    cutoff = (_e84 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e86 = (*c_2);
    lo = (_e86 / vec3(12.92f));
    let _e89 = (*c_2);
    hi = pow(((_e89 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e94 = hi;
    let _e95 = lo;
    let _e96 = cutoff;
    return mix(_e94, _e95, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e96));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e106 = (*uv);
    let _e107 = textureSample(wired_bindless_images[(_e91 & 4095u)], wired_bindless_samplers[((_e101 >> bitcast<u32>(12i)) & 255u)], _e106);
    c_3 = _e107;
    let _e108 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e108))) == 0i) {
        let _e113 = c_3;
        param_46 = _e113.xyz;
        let _e115 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e115.x;
        c_3[1u] = _e115.y;
        c_3[2u] = _e115.z;
    }
    let _e122 = (*slot);
    if (lightmap_slot == (_e122 + 1i)) {
        let _e125 = c_3;
        param_47 = _e125.xyz;
        let _e127 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e127.x;
        c_3[1u] = _e127.y;
        c_3[2u] = _e127.z;
    }
    let _e134 = c_3;
    return _e134;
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
    var phi_830_: bool;

    let _e91 = frag_color0In_1;
    param_48 = _e91.xyz;
    let _e93 = sRGBToLinear_u0028_vf3_u003b((&param_48));
    let _e95 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e93.x, _e93.y, _e93.z, _e95);
    param_49 = 0u;
    let _e100 = frag_tex_coord0_1;
    param_50 = _e100;
    param_51 = 0i;
    let _e101 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    sampledColor0_ = _e101;
    let _e102 = sampledColor0_;
    let _e103 = frag_color0_;
    color0_ = (_e102 * _e103);
    let _e105 = color0_;
    base = _e105;
    let _e106 = color0_;
    base = _e106;
    let _e107 = base;
    param_52 = _e107.xyz;
    let _e109 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_52));
    base[0u] = _e109.x;
    base[1u] = _e109.y;
    base[2u] = _e109.z;
    phi_830_ = override_type_3_1;
    if override_type_3_1 {
        let _e117 = unnamed.worldLightParams;
        phi_830_ = any((_e117.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e122 = phi_830_;
    if _e122 {
        let _e125 = unnamed.worldLightParams[1u];
        wetness = clamp(_e125, 0f, 1f);
        let _e129 = unnamed.worldLightParams[2u];
        frost = clamp(_e129, 0f, 1f);
        let _e131 = base;
        luminance = dot(_e131.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e134 = wetness;
        let _e136 = base;
        let _e138 = (_e136.xyz * mix(1f, 0.82f, _e134));
        base[0u] = _e138.x;
        base[1u] = _e138.y;
        base[2u] = _e138.z;
        let _e145 = base;
        let _e147 = luminance;
        let _e149 = luminance;
        let _e151 = luminance;
        let _e153 = frost;
        let _e156 = mix(_e145.xyz, vec3<f32>((_e147 * 0.88f), (_e149 * 0.94f), _e151), vec3((_e153 * 0.55f)));
        base[0u] = _e156.x;
        base[1u] = _e156.y;
        base[2u] = _e156.z;
    }
    let _e165 = unnamed.materialFactors[0u];
    if (_e165 >= 0f) {
        let _e168 = unnamed.materialBaseColor;
        let _e169 = base;
        base = (_e169 * _e168);
    }
    let _e171 = color0_;
    let _e174 = unnamed.emissionRadiance;
    let _e177 = base;
    let _e179 = (_e177.xyz + (_e171.xyz * _e174.xyz));
    base[0u] = _e179.x;
    base[1u] = _e179.y;
    base[2u] = _e179.z;
    let _e186 = wired_advanced_fog_enabled_u0028_();
    if _e186 {
        let _e187 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e187;
        let _e188 = base;
        let _e191 = unnamed.advancedFogColorDensity;
        let _e193 = fogAmount;
        let _e195 = mix(_e188.xyz, _e191.xyz, vec3(_e193));
        base[0u] = _e195.x;
        base[1u] = _e195.y;
        base[2u] = _e195.z;
    }
    if override_type_3_2 {
        let _e203 = base[3u];
        if (_e203 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e205 = base;
            let _e207 = base;
            if (dot(_e205.xyz, _e207.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e211 = base;
    out_color = _e211;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e9 = out_color;
    return _e9;
}
