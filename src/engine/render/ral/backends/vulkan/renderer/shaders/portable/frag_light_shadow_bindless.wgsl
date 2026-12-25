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

    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e86 + 0.5f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e93 = fogType;
    let _e96 = fogType;
    return (((_e91 > 0.5f) && (_e93 >= 1i)) && (_e96 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e86 = wired_advanced_fog_enabled_u0028_();
    if !(_e86) {
        return 0f;
    }
    let _e89 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e89, 0.000001f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e94 + 0.5f));
    let _e97 = fogType_1;
    if (_e97 == 1i) {
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e101 <= 0f) {
            return 0f;
        }
        let _e103 = viewDepth;
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e103 / _e106), 0f, 1f);
    }
    let _e111 = unnamed.advancedFogColorDensity[3u];
    let _e113 = viewDepth;
    opticalDepth = (max(_e111, 0f) * _e113);
    let _e115 = fogType_1;
    if (_e115 == 2i) {
        let _e117 = opticalDepth;
        return clamp((1f - exp(-(_e117))), 0f, 1f);
    }
    let _e122 = opticalDepth;
    let _e123 = opticalDepth;
    return clamp((1f - exp(-((_e122 * _e123)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e86 = (*shell);
    filtered = (1f + ((_e86 - 1f) * 0.35f));
    let _e90 = (*opaque);
    let _e91 = filtered;
    let _e93 = (*opaque);
    let _e94 = filtered;
    return select(_e94, _e93, (_e90 < _e91));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_97_: bool;

    let _e89 = (*receiver);
    let _e90 = (*bias);
    z = (_e89 - _e90);
    let _e92 = (*modelDepth);
    let _e93 = z;
    let _e94 = (_e92 >= _e93);
    phi_97_ = _e94;
    if !(_e94) {
        let _e96 = (*worldDepth);
        let _e97 = (*modelDepth);
        let _e99 = (*worldDepth);
        let _e100 = z;
        phi_97_ = ((_e96 > _e97) && (_e99 < _e100));
    }
    let _e104 = phi_97_;
    if _e104 {
        return 1f;
    }
    let _e105 = (*receiver);
    let _e106 = (*modelDepth);
    gap = ((_e105 - _e106) * 8192f);
    let _e109 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e109)));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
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

    let _e119 = (*receiver_1);
    let _e120 = (*bias_1);
    z_1 = (_e119 - _e120);
    let _e122 = (*d00_);
    let _e123 = (*d10_);
    let _e125 = (*d01_);
    let _e126 = (*d11_);
    let _e129 = z_1;
    if (min(min(_e122, _e123), min(_e125, _e126)) >= _e129) {
        return 1f;
    }
    let _e131 = (*worldDepth_1);
    param = _e131;
    let _e132 = (*d00_);
    param_1 = _e132;
    let _e133 = (*receiver_1);
    param_2 = _e133;
    let _e134 = (*bias_1);
    param_3 = _e134;
    let _e135 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e135;
    let _e136 = (*worldDepth_1);
    param_4 = _e136;
    let _e137 = (*d10_);
    param_5 = _e137;
    let _e138 = (*receiver_1);
    param_6 = _e138;
    let _e139 = (*bias_1);
    param_7 = _e139;
    let _e140 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e140;
    let _e141 = (*worldDepth_1);
    param_8 = _e141;
    let _e142 = (*d01_);
    param_9 = _e142;
    let _e143 = (*receiver_1);
    param_10 = _e143;
    let _e144 = (*bias_1);
    param_11 = _e144;
    let _e145 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e145;
    let _e146 = (*worldDepth_1);
    param_12 = _e146;
    let _e147 = (*d11_);
    param_13 = _e147;
    let _e148 = (*receiver_1);
    param_14 = _e148;
    let _e149 = (*bias_1);
    param_15 = _e149;
    let _e150 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e150;
    let _e151 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e151);
    let _e153 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e153);
    let _e155 = a;
    let _e156 = b;
    let _e157 = a;
    let _e159 = (*x);
    row0_ = (_e155 + ((_e156 - _e157) * _e159));
    let _e162 = c;
    let _e163 = d;
    let _e164 = c;
    let _e166 = (*x);
    row1_ = (_e162 + ((_e163 - _e164) * _e166));
    let _e169 = row0_;
    let _e170 = row1_;
    let _e171 = row0_;
    let _e173 = (*y);
    mean = (_e169 + ((_e170 - _e171) * _e173));
    let _e176 = a;
    let _e177 = a;
    let _e179 = b;
    let _e180 = b;
    let _e182 = a;
    let _e183 = a;
    let _e186 = (*x);
    sq0_ = ((_e176 * _e177) + (((_e179 * _e180) - (_e182 * _e183)) * _e186));
    let _e189 = c;
    let _e190 = c;
    let _e192 = d;
    let _e193 = d;
    let _e195 = c;
    let _e196 = c;
    let _e199 = (*x);
    sq1_ = ((_e189 * _e190) + (((_e192 * _e193) - (_e195 * _e196)) * _e199));
    let _e202 = sq0_;
    let _e203 = sq1_;
    let _e204 = sq0_;
    let _e206 = (*y);
    let _e209 = mean;
    let _e210 = mean;
    variance = ((_e202 + ((_e203 - _e204) * _e206)) - (_e209 * _e210));
    let _e213 = mean;
    let _e214 = variance;
    return (_e213 - (1.75f * _e214));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world: ptr<function, f32>, z_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

    let _e97 = (*q);
    let _e103 = textureLoad(shadowMap, vec2<i32>(_e97.x, _e97.y), i32(_e97.z), 0i);
    let _e104 = (*q);
    let _e105 = (_e104 + vec3<i32>(1i, 0i, 0i));
    let _e111 = textureLoad(shadowMap, vec2<i32>(_e105.x, _e105.y), i32(_e105.z), 0i);
    let _e112 = (*q);
    let _e113 = (_e112 + vec3<i32>(0i, 1i, 0i));
    let _e119 = textureLoad(shadowMap, vec2<i32>(_e113.x, _e113.y), i32(_e113.z), 0i);
    let _e120 = (*q);
    let _e121 = (_e120 + vec3<i32>(1i, 1i, 0i));
    let _e127 = textureLoad(shadowMap, vec2<i32>(_e121.x, _e121.y), i32(_e121.z), 0i);
    let _e128 = (*world);
    param_16 = _e128;
    param_17 = _e103.x;
    param_18 = _e111.x;
    param_19 = _e119.x;
    param_20 = _e127.x;
    let _e134 = (*f)[0u];
    param_21 = _e134;
    let _e136 = (*f)[1u];
    param_22 = _e136;
    let _e137 = (*z_2);
    param_23 = _e137;
    let _e138 = (*bias_2);
    param_24 = _e138;
    let _e139 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e139;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_1: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_1: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_3: f32;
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
    var phi_370_: bool;
    var phi_377_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e108 = c_1;
        if (_e108 < 3i) {
            let _e110 = c_1;
            let _e113 = unnamed.cascadeMVP[_e110];
            let _e114 = (*worldPos);
            p = (_e113 * vec4<f32>(_e114.x, _e114.y, _e114.z, 1f)).xyz;
            let _e122 = p[0u];
            let _e125 = p[1u];
            let _e128 = (max(abs(_e122), abs(_e125)) >= 0.99f);
            phi_370_ = _e128;
            if !(_e128) {
                let _e131 = p[2u];
                phi_370_ = (_e131 <= 0f);
            }
            let _e134 = phi_370_;
            phi_377_ = _e134;
            if !(_e134) {
                let _e137 = p[2u];
                phi_377_ = (_e137 >= 1f);
            }
            let _e140 = phi_377_;
            if _e140 {
                continue;
            }
            let _e141 = c_1;
            (*outCascade) = _e141;
            let _e142 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e142).y;
            let _e145 = p;
            let _e149 = edge;
            texel = ((_e145.xy + vec2(1f)) * (0.5f * f32(_e149)));
            let _e153 = texel;
            let _e154 = vec2<i32>(_e153);
            let _e155 = c_1;
            let _e158 = vec3<i32>(_e154.x, _e154.y, _e155);
            let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
            world_1 = _e164.x;
            let _e166 = texel;
            let _e169 = vec2<i32>((_e166 - vec2(0.5f)));
            let _e170 = c_1;
            let _e174 = edge;
            q_1 = (vec3<i32>(_e169.x, _e169.y, _e170) + vec3<i32>(_e174, 0i, 0i));
            let _e177 = texel;
            f_1 = fract((_e177 - vec2(0.5f)));
            let _e181 = c_1;
            let _e182 = c_1;
            bias_3 = ((1.5f + (f32((_e181 * _e182)) * 2f)) / 8192f);
            let _e188 = q_1;
            param_25 = _e188;
            let _e189 = f_1;
            param_26 = _e189;
            let _e190 = world_1;
            param_27 = _e190;
            let _e192 = p[2u];
            param_28 = _e192;
            let _e193 = bias_3;
            param_29 = _e193;
            let _e194 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e194;
            let _e197 = unnamed.cascadeSplits[3u];
            if (_e197 <= 0f) {
                let _e199 = opaque_1;
                return _e199;
            }
            let _e200 = q_1;
            let _e201 = edge;
            param_30 = (_e200 + vec3<i32>(_e201, 0i, 0i));
            let _e204 = f_1;
            param_31 = _e204;
            let _e205 = world_1;
            param_32 = _e205;
            let _e207 = p[2u];
            param_33 = _e207;
            let _e208 = bias_3;
            param_34 = _e208;
            let _e209 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e209;
            let _e210 = opaque_1;
            param_35 = _e210;
            let _e211 = shell_1;
            param_36 = _e211;
            let _e212 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e212;
        } else {
            break;
        }
        continuing {
            let _e213 = c_1;
            c_1 = (_e213 + 1i);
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

    let _e95 = unnamed.packed_indices[0i][0u];
    let _e101 = unnamed.packed_indices[0i][0u];
    let _e106 = textureDimensions(wired_bindless_images[(_e95 & 4095u)], 0i);
    ts = vec2<i32>(_e106);
    let _e109 = (*tc)[0u];
    let _e111 = ts[0u];
    let _e114 = dpdx((_e109 * f32(_e111)));
    dx = max(abs(_e114), 0.001f);
    let _e118 = (*tc)[1u];
    let _e120 = ts[1u];
    let _e123 = dpdy((_e118 * f32(_e120)));
    dy = max(abs(_e123), 0.001f);
    let _e126 = dx;
    let _e127 = dy;
    dxy = max(_e126, _e127);
    let _e129 = dxy;
    scale = max((1f / _e129), 1f);
    let _e132 = (*threshold);
    let _e133 = (*alpha);
    let _e134 = (*threshold);
    let _e136 = scale;
    ac = (_e132 + ((_e133 - _e134) * _e136));
    let _e139 = ac;
    return _e139;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_2);
    (*c_2) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_2);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_2);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_2);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_37: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_3 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) != 0i) {
        let _e117 = c_3;
        return _e117;
    }
    let _e118 = c_3;
    param_37 = _e118.xyz;
    let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_37));
    c_3[0u] = _e120.x;
    c_3[1u] = _e120.y;
    c_3[2u] = _e120.z;
    let _e127 = c_3;
    return _e127;
}

fn main_1() {
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_38: u32;
    var param_39: vec2<f32>;
    var param_40: i32;
    var param_41: f32;
    var param_42: f32;
    var param_43: vec2<f32>;
    var param_44: f32;
    var param_45: f32;
    var param_46: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_47: vec3<f32>;
    var param_48: f32;
    var param_49: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local: vec3<f32>;
    var local_1: vec3<f32>;

    let _e111 = frag_tex_coord_1;
    parallax_tc = _e111;
    let _e112 = N_1;
    Np = _e112;
    param_38 = 0u;
    let _e113 = parallax_tc;
    param_39 = _e113;
    param_40 = 0i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_38), (&param_39), (&param_40));
    base = _e114;
    if override_type_10_ {
        if override_type_10_1 {
            let _e116 = base[3u];
            base[3u] = select(0f, 1f, (_e116 > 0f));
        } else {
            if override_type_10_2 {
                let _e121 = base[3u];
                param_41 = alpha_test_value;
                param_42 = (1f - _e121);
                let _e123 = frag_tex_coord_1;
                param_43 = _e123;
                let _e124 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_41), (&param_42), (&param_43));
                base[3u] = _e124;
            } else {
                if override_type_10_3 {
                    param_44 = alpha_test_value;
                    let _e127 = base[3u];
                    param_45 = _e127;
                    let _e128 = frag_tex_coord_1;
                    param_46 = _e128;
                    let _e129 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_44), (&param_45), (&param_46));
                    base[3u] = _e129;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e132 = base[3u];
            if (_e132 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e135 = base[3u];
                if (_e135 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e138 = base[3u];
                    if (_e138 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e141 = unnamed.lightColor;
    lightColorRadius = _e141;
    let _e142 = L_1;
    nL = normalize(_e142.xyz);
    let _e145 = V_1;
    nV = normalize(_e145.xyz);
    let _e148 = L_1;
    let _e150 = L_1;
    let _e154 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e148.xyz, _e150.xyz) * _e154));
    let _e157 = intensFactor;
    if (_e157 <= 0f) {
        discard;
    }
    let _e159 = lightColorRadius;
    let _e161 = intensFactor;
    intens = (_e159.xyz * _e161);
    dbgCascade = 0i;
    let _e163 = shadowData_1;
    param_47 = _e163.xyz;
    let _e166 = shadowData_1[3u];
    param_48 = _e166;
    let _e167 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_47), (&param_48), (&param_49));
    let _e168 = param_49;
    dbgCascade = _e168;
    let _e169 = intens;
    intens = (_e169 * _e167);
    let _e171 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e171;
    let _e172 = fogAmount;
    let _e174 = base;
    let _e176 = (_e174.xyz * (1f - _e172));
    base[0u] = _e176.x;
    base[1u] = _e176.y;
    base[2u] = _e176.z;
    let _e183 = Np;
    let _e184 = nL;
    diffuse = dot(_e183, _e184);
    let _e186 = Np;
    let _e187 = nL;
    let _e188 = nV;
    specFactor = dot(_e186, normalize((_e187 + _e188)));
    if override_type_10_7 {
        let _e192 = diffuse;
        let _e193 = Np;
        let _e194 = nV;
        if ((_e192 * dot(_e193, _e194)) <= 0f) {
            discard;
        }
        let _e198 = diffuse;
        diffuse = abs(_e198);
        let _e200 = specFactor;
        specFactor = abs(_e200);
    } else {
        let _e202 = diffuse;
        diffuse = max(_e202, 0f);
        let _e204 = specFactor;
        specFactor = max(_e204, 0f);
    }
    let _e206 = specFactor;
    let _e210 = base;
    spec = ((vec4((pow(_e206, 10f) * 0.25f)) * _e210) * 0.8f);
    let _e213 = base;
    let _e214 = diffuse;
    let _e217 = spec;
    let _e219 = intens;
    out_color = (((_e213 * vec4(_e214)) + _e217) * vec4<f32>(_e219.x, _e219.y, _e219.z, 1f));
    let _e227 = unnamed.eyePos[3u];
    if (_e227 > 0.5f) {
        let _e229 = dbgCascade;
        if (_e229 == 0i) {
            local = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e231 = dbgCascade;
            if (_e231 == 1i) {
                local_1 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e233 = dbgCascade;
                local_1 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e233 == 2i)));
            }
            let _e237 = local_1;
            local = _e237;
        }
        let _e238 = local;
        tint = _e238;
        let _e239 = tint;
        let _e240 = out_color;
        let _e242 = (_e240.xyz * _e239);
        out_color[0u] = _e242.x;
        out_color[1u] = _e242.y;
        out_color[2u] = _e242.z;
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
