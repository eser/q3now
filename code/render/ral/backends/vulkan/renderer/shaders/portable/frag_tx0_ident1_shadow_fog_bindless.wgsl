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
        let _e87 = c;
        if (_e87 < 3i) {
            let _e89 = c;
            let _e92 = unnamed.cascadeMVP[_e89];
            let _e93 = (*worldPos);
            p = (_e92 * vec4<f32>(_e93.x, _e93.y, _e93.z, 1f)).xyz;
            let _e101 = p[0u];
            let _e104 = p[1u];
            let _e107 = (max(abs(_e101), abs(_e104)) >= 0.99f);
            phi_325_ = _e107;
            if !(_e107) {
                let _e110 = p[2u];
                phi_325_ = (_e110 <= 0f);
            }
            let _e113 = phi_325_;
            phi_332_ = _e113;
            if !(_e113) {
                let _e116 = p[2u];
                phi_332_ = (_e116 >= 1f);
            }
            let _e119 = phi_332_;
            if _e119 {
                continue;
            }
            let _e120 = c;
            (*outCascade) = _e120;
            let _e121 = p;
            let _e126 = vec2<i32>(((_e121.xy * 128f) + vec2(128f)));
            let _e127 = c;
            xy = vec3<i32>(_e126.x, _e126.y, _e127);
            let _e132 = p[2u];
            let _e133 = c;
            let _e134 = c;
            z = (_e132 - ((1.5f + (f32((_e133 * _e134)) * 2f)) / 8192f));
            let _e141 = xy;
            let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
            let _e149 = z;
            world = select(1f, 0.88f, (_e147.x < _e149));
            let _e152 = xy;
            let _e153 = (_e152 + vec3<i32>(256i, 0i, 0i));
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            let _e161 = z;
            model = select(1f, 0.48f, (_e159.x < _e161));
            let _e164 = world;
            let _e165 = model;
            return (_e164 * _e165);
        } else {
            break;
        }
        continuing {
            let _e167 = c;
            c = (_e167 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e84 = (*rgb);
    let _e85 = shadowData_1;
    param = _e85.xyz;
    let _e88 = shadowData_1[3u];
    param_1 = _e88;
    let _e89 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e90 = param_2;
    ignoredCascade = _e90;
    return (_e84 * _e89);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_3_ {
        let _e81 = (*rgb_1);
        param_3 = _e81;
        let _e82 = frag_tex_coord0_1;
        param_4 = _e82;
        let _e83 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e83;
    }
    let _e84 = (*rgb_1);
    return _e84;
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

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e82 = (*c_1);
    (*c_1) = max(_e82, vec3<f32>(0f, 0f, 0f));
    let _e84 = (*c_1);
    cutoff = (_e84 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e86 = (*c_1);
    lo = (_e86 / vec3(12.92f));
    let _e89 = (*c_1);
    hi = pow(((_e89 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e94 = hi;
    let _e95 = lo;
    let _e96 = cutoff;
    return mix(_e94, _e95, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e96));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e106 = (*uv);
    let _e107 = textureSample(wired_bindless_images[(_e91 & 4095u)], wired_bindless_samplers[((_e101 >> bitcast<u32>(12i)) & 255u)], _e106);
    c_2 = _e107;
    let _e108 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e108))) == 0i) {
        let _e113 = c_2;
        param_5 = _e113.xyz;
        let _e115 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e115.x;
        c_2[1u] = _e115.y;
        c_2[2u] = _e115.z;
    }
    let _e122 = (*slot);
    if (lightmap_slot == (_e122 + 1i)) {
        let _e125 = c_2;
        param_6 = _e125.xyz;
        let _e127 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = c_2;
    return _e134;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_10: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e93 = unnamed.packed_indices[0i][3u];
    let _e99 = unnamed.packed_indices[0i][3u];
    let _e104 = fog_tex_coord_1;
    let _e105 = textureSample(wired_bindless_images[(_e93 & 4095u)], wired_bindless_samplers[((_e99 >> bitcast<u32>(12i)) & 255u)], _e104);
    fog = _e105;
    param_7 = 0u;
    let _e106 = frag_tex_coord0_1;
    param_8 = _e106;
    param_9 = 0i;
    let _e107 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e107;
    let _e108 = sampledColor0_;
    color0_ = _e108;
    let _e109 = color0_;
    base = _e109;
    let _e110 = color0_;
    base = _e110;
    let _e111 = base;
    param_10 = _e111.xyz;
    let _e113 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e113.x;
    base[1u] = _e113.y;
    base[2u] = _e113.z;
    if override_type_3_1 {
        let _e122 = unnamed.worldLightParams[1u];
        wetness = clamp(_e122, 0f, 1f);
        let _e126 = unnamed.worldLightParams[2u];
        frost = clamp(_e126, 0f, 1f);
        let _e128 = base;
        luminance = dot(_e128.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e131 = wetness;
        let _e133 = base;
        let _e135 = (_e133.xyz * mix(1f, 0.82f, _e131));
        base[0u] = _e135.x;
        base[1u] = _e135.y;
        base[2u] = _e135.z;
        let _e142 = base;
        let _e144 = luminance;
        let _e146 = luminance;
        let _e148 = luminance;
        let _e150 = frost;
        let _e153 = mix(_e142.xyz, vec3<f32>((_e144 * 0.88f), (_e146 * 0.94f), _e148), vec3((_e150 * 0.55f)));
        base[0u] = _e153.x;
        base[1u] = _e153.y;
        base[2u] = _e153.z;
    }
    let _e162 = unnamed.materialFactors[0u];
    if (_e162 >= 0f) {
        let _e165 = unnamed.materialBaseColor;
        let _e166 = base;
        base = (_e166 * _e165);
    }
    let _e168 = color0_;
    let _e171 = unnamed.emissionRadiance;
    let _e174 = base;
    let _e176 = (_e174.xyz + (_e168.xyz * _e171.xyz));
    base[0u] = _e176.x;
    base[1u] = _e176.y;
    base[2u] = _e176.z;
    let _e183 = wired_advanced_fog_enabled_u0028_();
    if _e183 {
        let _e184 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e184;
        if override_type_3_2 {
            let _e185 = fogAmount;
            let _e187 = base;
            let _e189 = (_e187.xyz * (1f - _e185));
            base[0u] = _e189.x;
            base[1u] = _e189.y;
            base[2u] = _e189.z;
        } else {
            if override_type_3_3 {
                let _e196 = fogAmount;
                let _e198 = base;
                base = (_e198 * (1f - _e196));
            } else {
                if override_type_3_4 {
                    let _e200 = fogAmount;
                    let _e203 = base[3u];
                    base[3u] = (_e203 * (1f - _e200));
                } else {
                    let _e206 = base;
                    let _e209 = unnamed.advancedFogColorDensity;
                    let _e211 = fogAmount;
                    let _e213 = mix(_e206.xyz, _e209.xyz, vec3(_e211));
                    base[0u] = _e213.x;
                    base[1u] = _e213.y;
                    base[2u] = _e213.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e220 = base;
            let _e223 = fog[3u];
            let _e225 = (_e220.xyz * (1f - _e223));
            base[0u] = _e225.x;
            base[1u] = _e225.y;
            base[2u] = _e225.z;
        } else {
            if override_type_3_6 {
                let _e232 = base;
                let _e234 = fog[3u];
                base = (_e232 * (1f - _e234));
            } else {
                if override_type_3_7 {
                    let _e238 = base[3u];
                    let _e240 = fog[3u];
                    base[3u] = (_e238 * (1f - _e240));
                } else {
                    let _e244 = base;
                    let _e245 = fog;
                    let _e247 = unnamed.fogColor;
                    let _e250 = fog[3u];
                    base = mix(_e244, (_e245 * _e247), vec4(_e250));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e254 = base[3u];
        if (_e254 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e256 = base;
            let _e258 = base;
            if (dot(_e256.xyz, _e258.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e262 = base;
    out_color = _e262;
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
