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
override override_type_3_1: bool = (lightmap_slot == 2i);
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e104 = (*worldDepth);
    let _e105 = (*receiver);
    let _e106 = (*bias);
    world = select(1f, 0.88f, (_e104 < (_e105 - _e106)));
    let _e110 = world;
    let _e111 = (*shell);
    let _e112 = world;
    filtered = (_e110 + ((_e111 - _e112) * 0.35f));
    let _e116 = (*opaque);
    let _e117 = filtered;
    let _e119 = (*opaque);
    let _e120 = filtered;
    return select(_e120, _e119, (_e116 < _e117));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_357_: bool;

    let _e104 = (*receiver_1);
    let _e105 = (*bias_1);
    z = (_e104 - _e105);
    let _e107 = (*worldDepth_1);
    let _e108 = z;
    world_1 = select(1f, 0.88f, (_e107 < _e108));
    let _e111 = (*modelDepth);
    let _e112 = z;
    let _e113 = (_e111 >= _e112);
    phi_357_ = _e113;
    if !(_e113) {
        let _e115 = (*worldDepth_1);
        let _e116 = (*modelDepth);
        let _e118 = (*worldDepth_1);
        let _e119 = z;
        phi_357_ = ((_e115 > _e116) && (_e118 < _e119));
    }
    let _e123 = phi_357_;
    if _e123 {
        let _e124 = world_1;
        return _e124;
    }
    let _e125 = (*receiver_1);
    let _e126 = (*modelDepth);
    gap = ((_e125 - _e126) * 8192f);
    let _e129 = world_1;
    let _e130 = gap;
    return (_e129 * (0.48f + (0.52f * smoothstep(80f, 112f, _e130))));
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

    let _e133 = (*receiver_2);
    let _e134 = (*bias_2);
    z_1 = (_e133 - _e134);
    let _e136 = (*d00_);
    let _e137 = z_1;
    let _e139 = (*d10_);
    let _e140 = z_1;
    let _e143 = (*d01_);
    let _e144 = z_1;
    let _e147 = (*d11_);
    let _e148 = z_1;
    if ((((_e136 >= _e137) && (_e139 >= _e140)) && (_e143 >= _e144)) && (_e147 >= _e148)) {
        let _e151 = (*worldDepth_2);
        let _e152 = z_1;
        return select(1f, 0.88f, (_e151 < _e152));
    }
    let _e155 = (*worldDepth_2);
    param = _e155;
    let _e156 = (*d00_);
    param_1 = _e156;
    let _e157 = (*receiver_2);
    param_2 = _e157;
    let _e158 = (*bias_2);
    param_3 = _e158;
    let _e159 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e159;
    let _e160 = (*worldDepth_2);
    param_4 = _e160;
    let _e161 = (*d10_);
    param_5 = _e161;
    let _e162 = (*receiver_2);
    param_6 = _e162;
    let _e163 = (*bias_2);
    param_7 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e164;
    let _e165 = (*worldDepth_2);
    param_8 = _e165;
    let _e166 = (*d01_);
    param_9 = _e166;
    let _e167 = (*receiver_2);
    param_10 = _e167;
    let _e168 = (*bias_2);
    param_11 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e169;
    let _e170 = (*worldDepth_2);
    param_12 = _e170;
    let _e171 = (*d11_);
    param_13 = _e171;
    let _e172 = (*receiver_2);
    param_14 = _e172;
    let _e173 = (*bias_2);
    param_15 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e174;
    let _e175 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e175);
    let _e177 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e177);
    let _e179 = a;
    let _e180 = b;
    let _e181 = a;
    let _e183 = (*x);
    row0_ = (_e179 + ((_e180 - _e181) * _e183));
    let _e186 = c;
    let _e187 = d;
    let _e188 = c;
    let _e190 = (*x);
    row1_ = (_e186 + ((_e187 - _e188) * _e190));
    let _e193 = row0_;
    let _e194 = row1_;
    let _e195 = row0_;
    let _e197 = (*y);
    mean = (_e193 + ((_e194 - _e195) * _e197));
    let _e200 = a;
    let _e201 = a;
    let _e203 = b;
    let _e204 = b;
    let _e206 = a;
    let _e207 = a;
    let _e210 = (*x);
    sq0_ = ((_e200 * _e201) + (((_e203 * _e204) - (_e206 * _e207)) * _e210));
    let _e213 = c;
    let _e214 = c;
    let _e216 = d;
    let _e217 = d;
    let _e219 = c;
    let _e220 = c;
    let _e223 = (*x);
    sq1_ = ((_e213 * _e214) + (((_e216 * _e217) - (_e219 * _e220)) * _e223));
    let _e226 = sq0_;
    let _e227 = sq1_;
    let _e228 = sq0_;
    let _e230 = (*y);
    let _e233 = mean;
    let _e234 = mean;
    variance = ((_e226 + ((_e227 - _e228) * _e230)) - (_e233 * _e234));
    let _e237 = mean;
    let _e238 = variance;
    return (_e237 - (1.75f * _e238));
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

    let _e111 = (*q);
    let _e117 = textureLoad(shadowMap, vec2<i32>(_e111.x, _e111.y), i32(_e111.z), 0i);
    let _e118 = (*q);
    let _e119 = (_e118 + vec3<i32>(1i, 0i, 0i));
    let _e125 = textureLoad(shadowMap, vec2<i32>(_e119.x, _e119.y), i32(_e119.z), 0i);
    let _e126 = (*q);
    let _e127 = (_e126 + vec3<i32>(0i, 1i, 0i));
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(1i, 1i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*world_2);
    param_16 = _e142;
    param_17 = _e117.x;
    param_18 = _e125.x;
    param_19 = _e133.x;
    param_20 = _e141.x;
    let _e148 = (*f)[0u];
    param_21 = _e148;
    let _e150 = (*f)[1u];
    param_22 = _e150;
    let _e151 = (*z_2);
    param_23 = _e151;
    let _e152 = (*bias_3);
    param_24 = _e152;
    let _e153 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e153;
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
        let _e125 = c_1;
        if (_e125 < 3i) {
            let _e127 = c_1;
            let _e130 = unnamed.cascadeMVP[_e127];
            let _e131 = (*worldPos);
            p = (_e130 * vec4<f32>(_e131.x, _e131.y, _e131.z, 1f)).xyz;
            let _e139 = p[0u];
            let _e142 = p[1u];
            let _e145 = (max(abs(_e139), abs(_e142)) >= 0.99f);
            phi_631_ = _e145;
            if !(_e145) {
                let _e148 = p[2u];
                phi_631_ = (_e148 <= 0f);
            }
            let _e151 = phi_631_;
            phi_638_ = _e151;
            if !(_e151) {
                let _e154 = p[2u];
                phi_638_ = (_e154 >= 1f);
            }
            let _e157 = phi_638_;
            if _e157 {
                continue;
            }
            let _e158 = c_1;
            (*outCascade) = _e158;
            let _e159 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e159).y;
            let _e162 = p;
            let _e166 = edge;
            texel = ((_e162.xy + vec2(1f)) * (0.5f * f32(_e166)));
            let _e170 = texel;
            let _e171 = vec2<i32>(_e170);
            let _e172 = c_1;
            let _e175 = vec3<i32>(_e171.x, _e171.y, _e172);
            let _e181 = textureLoad(shadowMap, vec2<i32>(_e175.x, _e175.y), i32(_e175.z), 0i);
            world_3 = _e181.x;
            let _e183 = texel;
            let _e186 = vec2<i32>((_e183 - vec2(0.5f)));
            let _e187 = c_1;
            let _e191 = edge;
            q_1 = (vec3<i32>(_e186.x, _e186.y, _e187) + vec3<i32>(_e191, 0i, 0i));
            let _e194 = texel;
            f_1 = fract((_e194 - vec2(0.5f)));
            let _e198 = c_1;
            let _e199 = c_1;
            bias_4 = ((1.5f + (f32((_e198 * _e199)) * 2f)) / 8192f);
            let _e205 = q_1;
            param_25 = _e205;
            let _e206 = f_1;
            param_26 = _e206;
            let _e207 = world_3;
            param_27 = _e207;
            let _e209 = p[2u];
            param_28 = _e209;
            let _e210 = bias_4;
            param_29 = _e210;
            let _e211 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e211;
            let _e214 = unnamed.cascadeSplits[3u];
            if (_e214 <= 0f) {
                let _e216 = opaque_1;
                return _e216;
            }
            let _e217 = q_1;
            let _e218 = edge;
            param_30 = (_e217 + vec3<i32>(_e218, 0i, 0i));
            let _e221 = f_1;
            param_31 = _e221;
            let _e222 = world_3;
            param_32 = _e222;
            let _e224 = p[2u];
            param_33 = _e224;
            let _e225 = bias_4;
            param_34 = _e225;
            let _e226 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e226;
            let _e227 = opaque_1;
            param_35 = _e227;
            let _e228 = shell_1;
            param_36 = _e228;
            let _e229 = world_3;
            param_37 = _e229;
            let _e231 = p[2u];
            param_38 = _e231;
            let _e232 = bias_4;
            param_39 = _e232;
            let _e233 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e233;
        } else {
            break;
        }
        continuing {
            let _e234 = c_1;
            c_1 = (_e234 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e103 = (*rgb);
    let _e104 = shadowData_1;
    param_40 = _e104.xyz;
    let _e107 = shadowData_1[3u];
    param_41 = _e107;
    let _e108 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e109 = param_42;
    ignoredCascade = _e109;
    return (_e103 * _e108);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e98 = (*staticLighting);
    return (_e98 > 0i);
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
    let _e105 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e105) {
        let _e107 = (*rgb_1);
        return _e107;
    }
    if override_type_3_ {
        let _e108 = (*rgb_1);
        param_44 = _e108;
        let _e109 = frag_tex_coord0_1;
        param_45 = _e109;
        let _e110 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e110;
    }
    if override_type_3_1 {
        let _e111 = (*rgb_1);
        param_46 = _e111;
        let _e112 = frag_tex_coord1_1;
        param_47 = _e112;
        let _e113 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e113;
    }
    if override_type_3_2 {
        let _e114 = (*rgb_1);
        param_48 = _e114;
        let _e115 = frag_tex_coord2_1;
        param_49 = _e115;
        let _e116 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e116;
    }
    let _e117 = (*rgb_1);
    return _e117;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb_2);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_2);
    (*c_2) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_2);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_2);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_2);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_3 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_3;
        param_50 = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e134.x;
        c_3[1u] = _e134.y;
        c_3[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_3;
        param_51 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e146.x;
        c_3[1u] = _e146.y;
        c_3[2u] = _e146.z;
    }
    let _e153 = c_3;
    return _e153;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_52: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_53: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_54: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor1_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor2_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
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
    var param_64: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1116_: bool;

    let _e136 = frag_color0In_1;
    param_52 = _e136.xyz;
    let _e138 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e140 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e138.x, _e138.y, _e138.z, _e140);
    let _e145 = frag_color1In_1;
    param_53 = _e145.xyz;
    let _e147 = sRGBToLinear_u0028_vf3_u003b((&param_53));
    let _e149 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e147.x, _e147.y, _e147.z, _e149);
    let _e154 = frag_color2In_1;
    param_54 = _e154.xyz;
    let _e156 = sRGBToLinear_u0028_vf3_u003b((&param_54));
    let _e158 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e156.x, _e156.y, _e156.z, _e158);
    param_55 = 0u;
    let _e163 = frag_tex_coord0_1;
    param_56 = _e163;
    param_57 = 0i;
    let _e164 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e164;
    param_58 = 1u;
    let _e165 = frag_tex_coord1_1;
    param_59 = _e165;
    param_60 = 1i;
    let _e166 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e166;
    param_61 = 2u;
    let _e167 = frag_tex_coord2_1;
    param_62 = _e167;
    param_63 = 2i;
    let _e168 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor2_ = _e168;
    let _e169 = sampledColor0_;
    let _e170 = frag_color0_;
    color0_ = (_e169 * _e170);
    if override_type_3_5 {
        let _e172 = sampledColor1_;
        let _e173 = frag_color1_;
        color1_ = (_e172 * _e173);
        let _e175 = sampledColor2_;
        let _e176 = frag_color2_;
        color2_ = (_e175 * _e176);
        let _e178 = color0_;
        let _e180 = color1_;
        let _e183 = color2_;
        let _e185 = ((_e178.xyz + _e180.xyz) + _e183.xyz);
        let _e187 = color0_[3u];
        let _e189 = color1_[3u];
        let _e192 = color2_[3u];
        base = vec4<f32>(_e185.x, _e185.y, _e185.z, ((_e187 * _e189) * _e192));
    } else {
        if override_type_3_6 {
            let _e198 = sampledColor1_;
            let _e199 = frag_color1_;
            color1_1 = (_e198 * _e199);
            let _e201 = sampledColor2_;
            let _e202 = frag_color2_;
            color2_1 = (_e201 * _e202);
            let _e205 = color0_[3u];
            let _e206 = color0_;
            color0_ = (_e206 * _e205);
            let _e209 = color1_1[3u];
            let _e210 = color1_1;
            color1_1 = (_e210 * _e209);
            let _e213 = color2_1[3u];
            let _e214 = color2_1;
            color2_1 = (_e214 * _e213);
            let _e216 = color0_;
            let _e218 = color1_1;
            let _e221 = color2_1;
            let _e223 = ((_e216.xyz + _e218.xyz) + _e221.xyz);
            let _e225 = color0_[3u];
            let _e227 = color1_1[3u];
            let _e230 = color2_1[3u];
            base = vec4<f32>(_e223.x, _e223.y, _e223.z, ((_e225 * _e227) * _e230));
        } else {
            if override_type_3_7 {
                let _e236 = sampledColor1_;
                let _e237 = frag_color1_;
                color1_2 = (_e236 * _e237);
                let _e239 = sampledColor2_;
                let _e240 = frag_color2_;
                color2_2 = (_e239 * _e240);
                let _e243 = color0_[3u];
                let _e245 = color0_;
                color0_ = (_e245 * (1f - _e243));
                let _e248 = color1_2[3u];
                let _e250 = color1_2;
                color1_2 = (_e250 * (1f - _e248));
                let _e253 = color2_2[3u];
                let _e255 = color2_2;
                color2_2 = (_e255 * (1f - _e253));
                let _e257 = color0_;
                let _e259 = color1_2;
                let _e262 = color2_2;
                let _e264 = ((_e257.xyz + _e259.xyz) + _e262.xyz);
                let _e266 = color0_[3u];
                let _e268 = color1_2[3u];
                let _e271 = color2_2[3u];
                base = vec4<f32>(_e264.x, _e264.y, _e264.z, ((_e266 * _e268) * _e271));
            } else {
                if override_type_3_8 {
                    let _e277 = sampledColor1_;
                    let _e278 = frag_color1_;
                    color1_3 = (_e277 * _e278);
                    let _e280 = sampledColor2_;
                    let _e281 = frag_color2_;
                    color2_3 = (_e280 * _e281);
                    let _e283 = color0_;
                    let _e284 = color1_3;
                    let _e286 = color1_3[3u];
                    let _e289 = color2_3;
                    let _e291 = color2_3[3u];
                    base = mix(mix(_e283, _e284, vec4(_e286)), _e289, vec4(_e291));
                } else {
                    if override_type_3_9 {
                        let _e294 = sampledColor1_;
                        let _e295 = frag_color1_;
                        color1_4 = (_e294 * _e295);
                        let _e297 = sampledColor2_;
                        let _e298 = frag_color2_;
                        color2_4 = (_e297 * _e298);
                        let _e300 = color2_4;
                        let _e301 = color1_4;
                        let _e302 = color0_;
                        let _e304 = color1_4[3u];
                        let _e308 = color2_4[3u];
                        base = mix(_e300, mix(_e301, _e302, vec4(_e304)), vec4(_e308));
                    } else {
                        if override_type_3_10 {
                            let _e311 = sampledColor1_;
                            let _e312 = frag_color1_;
                            color1_5 = (_e311 * _e312);
                            let _e314 = sampledColor2_;
                            let _e315 = frag_color2_;
                            color2_5 = (_e314 * _e315);
                            let _e317 = color2_5;
                            let _e319 = color2_5[3u];
                            let _e322 = color1_5;
                            let _e324 = color1_5[3u];
                            let _e328 = color0_;
                            base = (((_e317 + vec4(_e319)) * (_e322 + vec4(_e324))) * _e328);
                        } else {
                            let _e330 = sampledColor1_;
                            let _e331 = frag_color1_;
                            color1_6 = (_e330 * _e331);
                            let _e333 = sampledColor2_;
                            let _e334 = frag_color2_;
                            color2_6 = (_e333 * _e334);
                            let _e336 = color0_;
                            let _e338 = color1_6;
                            let _e341 = color2_6;
                            let _e343 = ((_e336.xyz * _e338.xyz) * _e341.xyz);
                            base[0u] = _e343.x;
                            base[1u] = _e343.y;
                            base[2u] = _e343.z;
                            let _e351 = color0_[3u];
                            let _e353 = color1_6[3u];
                            let _e356 = color2_6[3u];
                            base[3u] = ((_e351 * _e353) * _e356);
                        }
                    }
                }
            }
        }
    }
    let _e359 = base;
    param_64 = _e359.xyz;
    let _e361 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e361.x;
    base[1u] = _e361.y;
    base[2u] = _e361.z;
    phi_1116_ = override_type_3_11;
    if override_type_3_11 {
        let _e369 = unnamed.worldLightParams;
        phi_1116_ = any((_e369.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e374 = phi_1116_;
    if _e374 {
        let _e377 = unnamed.worldLightParams[1u];
        wetness = clamp(_e377, 0f, 1f);
        let _e381 = unnamed.worldLightParams[2u];
        frost = clamp(_e381, 0f, 1f);
        let _e383 = base;
        luminance = dot(_e383.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e386 = wetness;
        let _e388 = base;
        let _e390 = (_e388.xyz * mix(1f, 0.82f, _e386));
        base[0u] = _e390.x;
        base[1u] = _e390.y;
        base[2u] = _e390.z;
        let _e397 = base;
        let _e399 = luminance;
        let _e401 = luminance;
        let _e403 = luminance;
        let _e405 = frost;
        let _e408 = mix(_e397.xyz, vec3<f32>((_e399 * 0.88f), (_e401 * 0.94f), _e403), vec3((_e405 * 0.55f)));
        base[0u] = _e408.x;
        base[1u] = _e408.y;
        base[2u] = _e408.z;
    }
    let _e417 = unnamed.materialFactors[0u];
    if (_e417 >= 0f) {
        let _e420 = unnamed.materialBaseColor;
        let _e421 = base;
        base = (_e421 * _e420);
    }
    let _e423 = color0_;
    let _e426 = unnamed.emissionRadiance;
    let _e429 = base;
    let _e431 = (_e429.xyz + (_e423.xyz * _e426.xyz));
    base[0u] = _e431.x;
    base[1u] = _e431.y;
    base[2u] = _e431.z;
    let _e438 = wired_advanced_fog_enabled_u0028_();
    if _e438 {
        let _e439 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e439;
        let _e440 = base;
        let _e443 = unnamed.advancedFogColorDensity;
        let _e445 = fogAmount;
        let _e447 = mix(_e440.xyz, _e443.xyz, vec3(_e445));
        base[0u] = _e447.x;
        base[1u] = _e447.y;
        base[2u] = _e447.z;
    }
    if override_type_3_12 {
        let _e455 = base[3u];
        if (_e455 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e457 = base;
            let _e459 = base;
            if (dot(_e457.xyz, _e459.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e463 = base;
    out_color = _e463;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e17 = out_color;
    return _e17;
}
