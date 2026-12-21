enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    _pad_to_cascadeMVP: array<vec4<f32>, 5>,
    cascadeMVP: array<mat4x4<f32>, 4>,
    cascadeSplits: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 8>,
    packed_indices: array<vec4<u32>, 3>,
    _pad_worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_10_: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_10_1: bool = (alpha_test_func == 1i);
override override_type_10_2: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_10_3: bool = (alpha_test_func == 3i);
override override_type_10_4: bool = (alpha_test_func == 1i);
override override_type_10_5: bool = (alpha_test_func == 2i);
override override_type_10_6: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_10_7: bool = (abs_light != 0i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;

@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> shadowData_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e87 + 0.5f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e94 = fogType;
    let _e97 = fogType;
    return (((_e92 > 0.5f) && (_e94 >= 1i)) && (_e97 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e87 = wired_advanced_fog_enabled_u0028_();
    if !(_e87) {
        return 0f;
    }
    let _e90 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e90, 0.000001f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e95 + 0.5f));
    let _e98 = fogType_1;
    if (_e98 == 1i) {
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e102 <= 0f) {
            return 0f;
        }
        let _e104 = viewDepth;
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e104 / _e107), 0f, 1f);
    }
    let _e112 = unnamed.advancedFogColorDensity[3u];
    let _e114 = viewDepth;
    opticalDepth = (max(_e112, 0f) * _e114);
    let _e116 = fogType_1;
    if (_e116 == 2i) {
        let _e118 = opticalDepth;
        return clamp((1f - exp(-(_e118))), 0f, 1f);
    }
    let _e123 = opticalDepth;
    let _e124 = opticalDepth;
    return clamp((1f - exp(-((_e123 * _e124)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e91 = (*worldDepth);
    let _e92 = (*receiver);
    let _e93 = (*bias);
    world = select(1f, 0.88f, (_e91 < (_e92 - _e93)));
    let _e97 = world;
    let _e98 = (*shell);
    let _e99 = world;
    filtered = (_e97 + ((_e98 - _e99) * 0.35f));
    let _e103 = (*opaque);
    let _e104 = filtered;
    let _e106 = (*opaque);
    let _e107 = filtered;
    return select(_e107, _e106, (_e103 < _e104));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_107_: bool;

    let _e91 = (*receiver_1);
    let _e92 = (*bias_1);
    z = (_e91 - _e92);
    let _e94 = (*worldDepth_1);
    let _e95 = z;
    world_1 = select(1f, 0.88f, (_e94 < _e95));
    let _e98 = (*modelDepth);
    let _e99 = z;
    let _e100 = (_e98 >= _e99);
    phi_107_ = _e100;
    if !(_e100) {
        let _e102 = (*worldDepth_1);
        let _e103 = (*modelDepth);
        let _e105 = (*worldDepth_1);
        let _e106 = z;
        phi_107_ = ((_e102 > _e103) && (_e105 < _e106));
    }
    let _e110 = phi_107_;
    if _e110 {
        let _e111 = world_1;
        return _e111;
    }
    let _e112 = (*receiver_1);
    let _e113 = (*modelDepth);
    gap = ((_e112 - _e113) * 8192f);
    let _e116 = world_1;
    let _e117 = gap;
    return (_e116 * (0.48f + (0.52f * smoothstep(80f, 112f, _e117))));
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

    let _e120 = (*receiver_2);
    let _e121 = (*bias_2);
    z_1 = (_e120 - _e121);
    let _e123 = (*d00_);
    let _e124 = z_1;
    let _e126 = (*d10_);
    let _e127 = z_1;
    let _e130 = (*d01_);
    let _e131 = z_1;
    let _e134 = (*d11_);
    let _e135 = z_1;
    if ((((_e123 >= _e124) && (_e126 >= _e127)) && (_e130 >= _e131)) && (_e134 >= _e135)) {
        let _e138 = (*worldDepth_2);
        let _e139 = z_1;
        return select(1f, 0.88f, (_e138 < _e139));
    }
    let _e142 = (*worldDepth_2);
    param = _e142;
    let _e143 = (*d00_);
    param_1 = _e143;
    let _e144 = (*receiver_2);
    param_2 = _e144;
    let _e145 = (*bias_2);
    param_3 = _e145;
    let _e146 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e146;
    let _e147 = (*worldDepth_2);
    param_4 = _e147;
    let _e148 = (*d10_);
    param_5 = _e148;
    let _e149 = (*receiver_2);
    param_6 = _e149;
    let _e150 = (*bias_2);
    param_7 = _e150;
    let _e151 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e151;
    let _e152 = (*worldDepth_2);
    param_8 = _e152;
    let _e153 = (*d01_);
    param_9 = _e153;
    let _e154 = (*receiver_2);
    param_10 = _e154;
    let _e155 = (*bias_2);
    param_11 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e156;
    let _e157 = (*worldDepth_2);
    param_12 = _e157;
    let _e158 = (*d11_);
    param_13 = _e158;
    let _e159 = (*receiver_2);
    param_14 = _e159;
    let _e160 = (*bias_2);
    param_15 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e161;
    let _e162 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e162);
    let _e164 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e164);
    let _e166 = a;
    let _e167 = b;
    let _e168 = a;
    let _e170 = (*x);
    row0_ = (_e166 + ((_e167 - _e168) * _e170));
    let _e173 = c;
    let _e174 = d;
    let _e175 = c;
    let _e177 = (*x);
    row1_ = (_e173 + ((_e174 - _e175) * _e177));
    let _e180 = row0_;
    let _e181 = row1_;
    let _e182 = row0_;
    let _e184 = (*y);
    mean = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = a;
    let _e188 = a;
    let _e190 = b;
    let _e191 = b;
    let _e193 = a;
    let _e194 = a;
    let _e197 = (*x);
    sq0_ = ((_e187 * _e188) + (((_e190 * _e191) - (_e193 * _e194)) * _e197));
    let _e200 = c;
    let _e201 = c;
    let _e203 = d;
    let _e204 = d;
    let _e206 = c;
    let _e207 = c;
    let _e210 = (*x);
    sq1_ = ((_e200 * _e201) + (((_e203 * _e204) - (_e206 * _e207)) * _e210));
    let _e213 = sq0_;
    let _e214 = sq1_;
    let _e215 = sq0_;
    let _e217 = (*y);
    let _e220 = mean;
    let _e221 = mean;
    variance = ((_e213 + ((_e214 - _e215) * _e217)) - (_e220 * _e221));
    let _e224 = mean;
    let _e225 = variance;
    return (_e224 - (1.75f * _e225));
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

    let _e98 = (*q);
    let _e104 = textureLoad(shadowMap, vec2<i32>(_e98.x, _e98.y), i32(_e98.z), 0i);
    let _e105 = (*q);
    let _e106 = (_e105 + vec3<i32>(1i, 0i, 0i));
    let _e112 = textureLoad(shadowMap, vec2<i32>(_e106.x, _e106.y), i32(_e106.z), 0i);
    let _e113 = (*q);
    let _e114 = (_e113 + vec3<i32>(0i, 1i, 0i));
    let _e120 = textureLoad(shadowMap, vec2<i32>(_e114.x, _e114.y), i32(_e114.z), 0i);
    let _e121 = (*q);
    let _e122 = (_e121 + vec3<i32>(1i, 1i, 0i));
    let _e128 = textureLoad(shadowMap, vec2<i32>(_e122.x, _e122.y), i32(_e122.z), 0i);
    let _e129 = (*world_2);
    param_16 = _e129;
    param_17 = _e104.x;
    param_18 = _e112.x;
    param_19 = _e120.x;
    param_20 = _e128.x;
    let _e135 = (*f)[0u];
    param_21 = _e135;
    let _e137 = (*f)[1u];
    param_22 = _e137;
    let _e138 = (*z_2);
    param_23 = _e138;
    let _e139 = (*bias_3);
    param_24 = _e139;
    let _e140 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e140;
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
    var phi_401_: bool;
    var phi_408_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e112 = c_1;
        if (_e112 < 3i) {
            let _e114 = c_1;
            let _e117 = unnamed.cascadeMVP[_e114];
            let _e118 = (*worldPos);
            p = (_e117 * vec4<f32>(_e118.x, _e118.y, _e118.z, 1f)).xyz;
            let _e126 = p[0u];
            let _e129 = p[1u];
            let _e132 = (max(abs(_e126), abs(_e129)) >= 0.99f);
            phi_401_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_401_ = (_e135 <= 0f);
            }
            let _e138 = phi_401_;
            phi_408_ = _e138;
            if !(_e138) {
                let _e141 = p[2u];
                phi_408_ = (_e141 >= 1f);
            }
            let _e144 = phi_408_;
            if _e144 {
                continue;
            }
            let _e145 = c_1;
            (*outCascade) = _e145;
            let _e146 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e146).y;
            let _e149 = p;
            let _e153 = edge;
            texel = ((_e149.xy + vec2(1f)) * (0.5f * f32(_e153)));
            let _e157 = texel;
            let _e158 = vec2<i32>(_e157);
            let _e159 = c_1;
            let _e162 = vec3<i32>(_e158.x, _e158.y, _e159);
            let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
            world_3 = _e168.x;
            let _e170 = texel;
            let _e173 = vec2<i32>((_e170 - vec2(0.5f)));
            let _e174 = c_1;
            let _e178 = edge;
            q_1 = (vec3<i32>(_e173.x, _e173.y, _e174) + vec3<i32>(_e178, 0i, 0i));
            let _e181 = texel;
            f_1 = fract((_e181 - vec2(0.5f)));
            let _e185 = c_1;
            let _e186 = c_1;
            bias_4 = ((1.5f + (f32((_e185 * _e186)) * 2f)) / 8192f);
            let _e192 = q_1;
            param_25 = _e192;
            let _e193 = f_1;
            param_26 = _e193;
            let _e194 = world_3;
            param_27 = _e194;
            let _e196 = p[2u];
            param_28 = _e196;
            let _e197 = bias_4;
            param_29 = _e197;
            let _e198 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e198;
            let _e201 = unnamed.cascadeSplits[3u];
            if (_e201 <= 0f) {
                let _e203 = opaque_1;
                return _e203;
            }
            let _e204 = q_1;
            let _e205 = edge;
            param_30 = (_e204 + vec3<i32>(_e205, 0i, 0i));
            let _e208 = f_1;
            param_31 = _e208;
            let _e209 = world_3;
            param_32 = _e209;
            let _e211 = p[2u];
            param_33 = _e211;
            let _e212 = bias_4;
            param_34 = _e212;
            let _e213 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e213;
            let _e214 = opaque_1;
            param_35 = _e214;
            let _e215 = shell_1;
            param_36 = _e215;
            let _e216 = world_3;
            param_37 = _e216;
            let _e218 = p[2u];
            param_38 = _e218;
            let _e219 = bias_4;
            param_39 = _e219;
            let _e220 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e220;
        } else {
            break;
        }
        continuing {
            let _e221 = c_1;
            c_1 = (_e221 + 1i);
        }
    }
    return 1f;
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e96 = unnamed.packed_indices[0i][0u];
    let _e102 = unnamed.packed_indices[0i][0u];
    let _e107 = textureDimensions(wired_bindless_images[(_e96 & 4095u)], 0i);
    ts = vec2<i32>(_e107);
    let _e110 = (*tc)[0u];
    let _e112 = ts[0u];
    let _e115 = dpdx((_e110 * f32(_e112)));
    dx = max(abs(_e115), 0.001f);
    let _e119 = (*tc)[1u];
    let _e121 = ts[1u];
    let _e124 = dpdy((_e119 * f32(_e121)));
    dy = max(abs(_e124), 0.001f);
    let _e127 = dx;
    let _e128 = dy;
    dxy = max(_e127, _e128);
    let _e130 = dxy;
    scale = max((1f / _e130), 1f);
    let _e133 = (*threshold);
    let _e134 = (*alpha);
    let _e135 = (*threshold);
    let _e137 = scale;
    ac = (_e133 + ((_e134 - _e135) * _e137));
    let _e140 = ac;
    return _e140;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c_2);
    (*c_2) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c_2);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c_2);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c_2);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_40: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_3 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) != 0i) {
        let _e118 = c_3;
        return _e118;
    }
    let _e119 = c_3;
    param_40 = _e119.xyz;
    let _e121 = sRGBToLinear_u0028_vf3_u003b((&param_40));
    c_3[0u] = _e121.x;
    c_3[1u] = _e121.y;
    c_3[2u] = _e121.z;
    let _e128 = c_3;
    return _e128;
}

fn main_1() {
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_41: u32;
    var param_42: vec2<f32>;
    var param_43: i32;
    var param_44: f32;
    var param_45: f32;
    var param_46: vec2<f32>;
    var param_47: f32;
    var param_48: f32;
    var param_49: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_50: vec3<f32>;
    var param_51: f32;
    var param_52: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local: vec3<f32>;
    var local_1: vec3<f32>;

    let _e112 = frag_tex_coord_1;
    parallax_tc = _e112;
    let _e113 = N_1;
    Np = _e113;
    param_41 = 0u;
    let _e114 = parallax_tc;
    param_42 = _e114;
    param_43 = 0i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_41), (&param_42), (&param_43));
    base = _e115;
    if override_type_10_ {
        if override_type_10_1 {
            let _e117 = base[3u];
            base[3u] = select(0f, 1f, (_e117 > 0f));
        } else {
            if override_type_10_2 {
                let _e122 = base[3u];
                param_44 = alpha_test_value;
                param_45 = (1f - _e122);
                let _e124 = frag_tex_coord_1;
                param_46 = _e124;
                let _e125 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_44), (&param_45), (&param_46));
                base[3u] = _e125;
            } else {
                if override_type_10_3 {
                    param_47 = alpha_test_value;
                    let _e128 = base[3u];
                    param_48 = _e128;
                    let _e129 = frag_tex_coord_1;
                    param_49 = _e129;
                    let _e130 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_47), (&param_48), (&param_49));
                    base[3u] = _e130;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e133 = base[3u];
            if (_e133 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e136 = base[3u];
                if (_e136 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e139 = base[3u];
                    if (_e139 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e142 = unnamed.lightColor;
    lightColorRadius = _e142;
    let _e143 = L_1;
    nL = normalize(_e143.xyz);
    let _e146 = V_1;
    nV = normalize(_e146.xyz);
    let _e149 = L_1;
    let _e151 = L_1;
    let _e155 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e149.xyz, _e151.xyz) * _e155));
    let _e158 = intensFactor;
    if (_e158 <= 0f) {
        discard;
    }
    let _e160 = lightColorRadius;
    let _e162 = intensFactor;
    intens = (_e160.xyz * _e162);
    dbgCascade = 0i;
    let _e164 = shadowData_1;
    param_50 = _e164.xyz;
    let _e167 = shadowData_1[3u];
    param_51 = _e167;
    let _e168 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    let _e169 = param_52;
    dbgCascade = _e169;
    let _e170 = intens;
    intens = (_e170 * _e168);
    let _e172 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e172;
    let _e173 = fogAmount;
    let _e175 = base;
    let _e177 = (_e175.xyz * (1f - _e173));
    base[0u] = _e177.x;
    base[1u] = _e177.y;
    base[2u] = _e177.z;
    let _e184 = Np;
    let _e185 = nL;
    diffuse = dot(_e184, _e185);
    let _e187 = Np;
    let _e188 = nL;
    let _e189 = nV;
    specFactor = dot(_e187, normalize((_e188 + _e189)));
    if override_type_10_7 {
        let _e193 = diffuse;
        let _e194 = Np;
        let _e195 = nV;
        if ((_e193 * dot(_e194, _e195)) <= 0f) {
            discard;
        }
        let _e199 = diffuse;
        diffuse = abs(_e199);
        let _e201 = specFactor;
        specFactor = abs(_e201);
    } else {
        let _e203 = diffuse;
        diffuse = max(_e203, 0f);
        let _e205 = specFactor;
        specFactor = max(_e205, 0f);
    }
    let _e207 = specFactor;
    let _e211 = base;
    spec = ((vec4((pow(_e207, 10f) * 0.25f)) * _e211) * 0.8f);
    let _e214 = base;
    let _e215 = diffuse;
    let _e218 = spec;
    let _e220 = intens;
    out_color = (((_e214 * vec4(_e215)) + _e218) * vec4<f32>(_e220.x, _e220.y, _e220.z, 1f));
    let _e228 = unnamed.eyePos[3u];
    if (_e228 > 0.5f) {
        let _e230 = dbgCascade;
        if (_e230 == 0i) {
            local = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e232 = dbgCascade;
            if (_e232 == 1i) {
                local_1 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e234 = dbgCascade;
                local_1 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e234 == 2i)));
            }
            let _e238 = local_1;
            local = _e238;
        }
        let _e239 = local;
        tint = _e239;
        let _e240 = tint;
        let _e241 = out_color;
        let _e243 = (_e241.xyz * _e240);
        out_color[0u] = _e243.x;
        out_color[1u] = _e243.y;
        out_color[2u] = _e243.z;
    }
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>, @location(6) shadowData: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    shadowData_1 = shadowData;
    main_1();
    let _e13 = out_color;
    return _e13;
}
