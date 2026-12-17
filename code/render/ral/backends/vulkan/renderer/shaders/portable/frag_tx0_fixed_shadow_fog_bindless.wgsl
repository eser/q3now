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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e83 + 0.5f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e90 = fogType;
    let _e93 = fogType;
    return (((_e88 > 0.5f) && (_e90 >= 1i)) && (_e93 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e83 = wired_advanced_fog_enabled_u0028_();
    if !(_e83) {
        return 0f;
    }
    let _e86 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e86, 0.000001f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e91 + 0.5f));
    let _e94 = fogType_1;
    if (_e94 == 1i) {
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e98 <= 0f) {
            return 0f;
        }
        let _e100 = viewDepth;
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e100 / _e103), 0f, 1f);
    }
    let _e108 = unnamed.advancedFogColorDensity[3u];
    let _e110 = viewDepth;
    opticalDepth = (max(_e108, 0f) * _e110);
    let _e112 = fogType_1;
    if (_e112 == 2i) {
        let _e114 = opticalDepth;
        return clamp((1f - exp(-(_e114))), 0f, 1f);
    }
    let _e119 = opticalDepth;
    let _e120 = opticalDepth;
    return clamp((1f - exp(-((_e119 * _e120)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_325_: bool;
    var phi_332_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e89 = c;
        if (_e89 < 3i) {
            let _e91 = c;
            let _e94 = unnamed.cascadeMVP[_e91];
            let _e95 = (*worldPos);
            p = (_e94 * vec4<f32>(_e95.x, _e95.y, _e95.z, 1f)).xyz;
            let _e103 = p[0u];
            let _e106 = p[1u];
            let _e109 = (max(abs(_e103), abs(_e106)) >= 0.99f);
            phi_325_ = _e109;
            if !(_e109) {
                let _e112 = p[2u];
                phi_325_ = (_e112 <= 0f);
            }
            let _e115 = phi_325_;
            phi_332_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_332_ = (_e118 >= 1f);
            }
            let _e121 = phi_332_;
            if _e121 {
                continue;
            }
            let _e122 = c;
            (*outCascade) = _e122;
            let _e123 = p;
            let _e128 = vec2<i32>(((_e123.xy * 128f) + vec2(128f)));
            let _e129 = c;
            xy = vec3<i32>(_e128.x, _e128.y, _e129);
            let _e134 = p[2u];
            let _e135 = c;
            let _e136 = c;
            z = (_e134 - ((1.5f + (f32((_e135 * _e136)) * 2f)) / 8192f));
            let _e143 = xy;
            let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
            let _e151 = z;
            world = select(1f, 0.88f, (_e149.x < _e151));
            let _e154 = xy;
            let _e155 = (_e154 + vec3<i32>(256i, 0i, 0i));
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            let _e163 = z;
            model = select(1f, 0.48f, (_e161.x < _e163));
            let _e166 = world;
            let _e167 = model;
            return (_e166 * _e167);
        } else {
            break;
        }
        continuing {
            let _e169 = c;
            c = (_e169 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e86 = (*rgb);
    let _e87 = shadowData_1;
    param = _e87.xyz;
    let _e90 = shadowData_1[3u];
    param_1 = _e90;
    let _e91 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e92 = param_2;
    ignoredCascade = _e92;
    return (_e86 * _e91);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_3_ {
        let _e83 = (*rgb_1);
        param_3 = _e83;
        let _e84 = frag_tex_coord0_1;
        param_4 = _e84;
        let _e85 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e85;
    }
    let _e86 = (*rgb_1);
    return _e86;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e83 = (*rgb_2);
    let _e86 = unnamed.worldLightParams[0u];
    boosted = (_e83 * _e86);
    let _e89 = boosted[0u];
    let _e91 = boosted[1u];
    let _e93 = boosted[2u];
    peak = max(_e89, max(_e91, _e93));
    let _e96 = peak;
    if (_e96 > 1f) {
        let _e98 = peak;
        let _e99 = boosted;
        boosted = (_e99 / vec3(_e98));
    }
    let _e102 = boosted;
    return _e102;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e84 = (*c_1);
    (*c_1) = max(_e84, vec3<f32>(0f, 0f, 0f));
    let _e86 = (*c_1);
    cutoff = (_e86 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e88 = (*c_1);
    lo = (_e88 / vec3(12.92f));
    let _e91 = (*c_1);
    hi = pow(((_e91 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e96 = hi;
    let _e97 = lo;
    let _e98 = cutoff;
    return mix(_e96, _e97, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e98));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e86 = (*role);
    let _e88 = (*role);
    let _e93 = unnamed.packed_indices[(_e86 / 4u)][(_e88 % 4u)];
    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e108 = (*uv);
    let _e109 = textureSample(wired_bindless_images[(_e93 & 4095u)], wired_bindless_samplers[((_e103 >> bitcast<u32>(12i)) & 255u)], _e108);
    c_2 = _e109;
    let _e110 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e110))) == 0i) {
        let _e115 = c_2;
        param_5 = _e115.xyz;
        let _e117 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e117.x;
        c_2[1u] = _e117.y;
        c_2[2u] = _e117.z;
    }
    let _e124 = (*slot);
    if (lightmap_slot == (_e124 + 1i)) {
        let _e127 = c_2;
        param_6 = _e127.xyz;
        let _e129 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = c_2;
    return _e136;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_10: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e96 = unnamed.packed_indices[0i][3u];
    let _e102 = unnamed.packed_indices[0i][3u];
    let _e107 = fog_tex_coord_1;
    let _e108 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    fog = _e108;
    param_7 = 0u;
    let _e109 = frag_tex_coord0_1;
    param_8 = _e109;
    param_9 = 0i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e110;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e115 = sampledColor0_;
    let _e116 = frag_color;
    color0_ = (_e115 * _e116);
    let _e118 = color0_;
    base = _e118;
    let _e119 = color0_;
    base = _e119;
    let _e120 = base;
    param_10 = _e120.xyz;
    let _e122 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e122.x;
    base[1u] = _e122.y;
    base[2u] = _e122.z;
    if override_type_3_1 {
        let _e131 = unnamed.worldLightParams[1u];
        wetness = clamp(_e131, 0f, 1f);
        let _e135 = unnamed.worldLightParams[2u];
        frost = clamp(_e135, 0f, 1f);
        let _e137 = base;
        luminance = dot(_e137.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e140 = wetness;
        let _e142 = base;
        let _e144 = (_e142.xyz * mix(1f, 0.82f, _e140));
        base[0u] = _e144.x;
        base[1u] = _e144.y;
        base[2u] = _e144.z;
        let _e151 = base;
        let _e153 = luminance;
        let _e155 = luminance;
        let _e157 = luminance;
        let _e159 = frost;
        let _e162 = mix(_e151.xyz, vec3<f32>((_e153 * 0.88f), (_e155 * 0.94f), _e157), vec3((_e159 * 0.55f)));
        base[0u] = _e162.x;
        base[1u] = _e162.y;
        base[2u] = _e162.z;
    }
    let _e171 = unnamed.materialFactors[0u];
    if (_e171 >= 0f) {
        let _e174 = unnamed.materialBaseColor;
        let _e175 = base;
        base = (_e175 * _e174);
    }
    let _e177 = color0_;
    let _e180 = unnamed.emissionRadiance;
    let _e183 = base;
    let _e185 = (_e183.xyz + (_e177.xyz * _e180.xyz));
    base[0u] = _e185.x;
    base[1u] = _e185.y;
    base[2u] = _e185.z;
    let _e192 = wired_advanced_fog_enabled_u0028_();
    if _e192 {
        let _e193 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e193;
        if override_type_3_2 {
            let _e194 = fogAmount;
            let _e196 = base;
            let _e198 = (_e196.xyz * (1f - _e194));
            base[0u] = _e198.x;
            base[1u] = _e198.y;
            base[2u] = _e198.z;
        } else {
            if override_type_3_3 {
                let _e205 = fogAmount;
                let _e207 = base;
                base = (_e207 * (1f - _e205));
            } else {
                if override_type_3_4 {
                    let _e209 = fogAmount;
                    let _e212 = base[3u];
                    base[3u] = (_e212 * (1f - _e209));
                } else {
                    let _e215 = base;
                    let _e218 = unnamed.advancedFogColorDensity;
                    let _e220 = fogAmount;
                    let _e222 = mix(_e215.xyz, _e218.xyz, vec3(_e220));
                    base[0u] = _e222.x;
                    base[1u] = _e222.y;
                    base[2u] = _e222.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e229 = base;
            let _e232 = fog[3u];
            let _e234 = (_e229.xyz * (1f - _e232));
            base[0u] = _e234.x;
            base[1u] = _e234.y;
            base[2u] = _e234.z;
        } else {
            if override_type_3_6 {
                let _e241 = base;
                let _e243 = fog[3u];
                base = (_e241 * (1f - _e243));
            } else {
                if override_type_3_7 {
                    let _e247 = base[3u];
                    let _e249 = fog[3u];
                    base[3u] = (_e247 * (1f - _e249));
                } else {
                    let _e253 = base;
                    let _e254 = fog;
                    let _e256 = unnamed.fogColor;
                    let _e259 = fog[3u];
                    base = mix(_e253, (_e254 * _e256), vec4(_e259));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e263 = base[3u];
        if (_e263 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e265 = base;
            let _e267 = base;
            if (dot(_e265.xyz, _e267.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e271 = base;
    out_color = _e271;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e9 = out_color;
    return _e9;
}
