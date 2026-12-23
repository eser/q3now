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
    _pad_to_fog_light: array<vec4<f32>, 18>,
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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (override_type_3_ || override_type_3_1);
override override_type_3_3: bool = (tex_mode == 3i);
override override_type_3_4: bool = (tex_mode == 4i);
override override_type_3_5: bool = (tex_mode == 5i);
override override_type_3_6: bool = (tex_mode == 6i);
override override_type_3_7: bool = (tex_mode == 7i);
override override_type_3_8: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_9: bool = (discard_mode == 1i);
override override_type_3_10: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e74 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e74 + 0.5f));
    let _e79 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e81 = fogType;
    let _e84 = fogType;
    return (((_e79 > 0.5f) && (_e81 >= 1i)) && (_e84 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e74 = wired_advanced_fog_enabled_u0028_();
    if !(_e74) {
        return 0f;
    }
    let _e77 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e77, 0.000001f));
    let _e82 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e82 + 0.5f));
    let _e85 = fogType_1;
    if (_e85 == 1i) {
        let _e89 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e89 <= 0f) {
            return 0f;
        }
        let _e91 = viewDepth;
        let _e94 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e91 / _e94), 0f, 1f);
    }
    let _e99 = unnamed.advancedFogColorDensity[3u];
    let _e101 = viewDepth;
    opticalDepth = (max(_e99, 0f) * _e101);
    let _e103 = fogType_1;
    if (_e103 == 2i) {
        let _e105 = opticalDepth;
        return clamp((1f - exp(-(_e105))), 0f, 1f);
    }
    let _e110 = opticalDepth;
    let _e111 = opticalDepth;
    return clamp((1f - exp(-((_e110 * _e111)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e74 = (*rgb);
    let _e77 = unnamed.worldLightParams[0u];
    boosted = (_e74 * _e77);
    let _e80 = boosted[0u];
    let _e82 = boosted[1u];
    let _e84 = boosted[2u];
    peak = max(_e80, max(_e82, _e84));
    let _e87 = peak;
    if (_e87 > 1f) {
        let _e89 = peak;
        let _e90 = boosted;
        boosted = (_e90 / vec3(_e89));
    }
    let _e93 = boosted;
    return _e93;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e75 = (*c);
    (*c) = max(_e75, vec3<f32>(0f, 0f, 0f));
    let _e77 = (*c);
    cutoff = (_e77 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e79 = (*c);
    lo = (_e79 / vec3(12.92f));
    let _e82 = (*c);
    hi = pow(((_e82 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e87 = hi;
    let _e88 = lo;
    let _e89 = cutoff;
    return mix(_e87, _e88, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e89));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e77 = (*role);
    let _e79 = (*role);
    let _e84 = unnamed.packed_indices[(_e77 / 4u)][(_e79 % 4u)];
    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e99 = (*uv);
    let _e100 = textureSample(wired_bindless_images[(_e84 & 4095u)], wired_bindless_samplers[((_e94 >> bitcast<u32>(12i)) & 255u)], _e99);
    c_1 = _e100;
    let _e101 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e101))) == 0i) {
        let _e106 = c_1;
        param = _e106.xyz;
        let _e108 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e108.x;
        c_1[1u] = _e108.y;
        c_1[2u] = _e108.z;
    }
    let _e115 = (*slot);
    if (lightmap_slot == (_e115 + 1i)) {
        let _e118 = c_1;
        param_1 = _e118.xyz;
        let _e120 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e120.x;
        c_1[1u] = _e120.y;
        c_1[2u] = _e120.z;
    }
    let _e127 = c_1;
    return _e127;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_3: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_4: u32;
    var param_5: vec2<f32>;
    var param_6: i32;
    var sampledColor1_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_482_: bool;

    let _e96 = frag_color0In_1;
    param_2 = _e96.xyz;
    let _e98 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e100 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e98.x, _e98.y, _e98.z, _e100);
    let _e105 = frag_color1In_1;
    param_3 = _e105.xyz;
    let _e107 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e109 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e107.x, _e107.y, _e107.z, _e109);
    param_4 = 0u;
    let _e114 = frag_tex_coord0_1;
    param_5 = _e114;
    param_6 = 0i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    sampledColor0_ = _e115;
    param_7 = 1u;
    let _e116 = frag_tex_coord1_1;
    param_8 = _e116;
    param_9 = 1i;
    let _e117 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor1_ = _e117;
    let _e118 = sampledColor0_;
    let _e119 = frag_color0_;
    color0_ = (_e118 * _e119);
    if override_type_3_2 {
        let _e121 = sampledColor1_;
        let _e122 = frag_color1_;
        color1_ = (_e121 * _e122);
        let _e124 = color0_;
        let _e126 = color1_;
        let _e128 = (_e124.xyz + _e126.xyz);
        let _e130 = color0_[3u];
        let _e132 = color1_[3u];
        base = vec4<f32>(_e128.x, _e128.y, _e128.z, (_e130 * _e132));
    } else {
        if override_type_3_3 {
            let _e138 = sampledColor1_;
            let _e139 = frag_color1_;
            color1_1 = (_e138 * _e139);
            let _e142 = color0_[3u];
            let _e143 = color0_;
            color0_ = (_e143 * _e142);
            let _e146 = color1_1[3u];
            let _e147 = color1_1;
            color1_1 = (_e147 * _e146);
            let _e149 = color0_;
            let _e151 = color1_1;
            let _e153 = (_e149.xyz + _e151.xyz);
            let _e155 = color0_[3u];
            let _e157 = color1_1[3u];
            base = vec4<f32>(_e153.x, _e153.y, _e153.z, (_e155 * _e157));
        } else {
            if override_type_3_4 {
                let _e163 = sampledColor1_;
                let _e164 = frag_color1_;
                color1_2 = (_e163 * _e164);
                let _e167 = color0_[3u];
                let _e169 = color0_;
                color0_ = (_e169 * (1f - _e167));
                let _e172 = color1_2[3u];
                let _e174 = color1_2;
                color1_2 = (_e174 * (1f - _e172));
                let _e176 = color0_;
                let _e178 = color1_2;
                let _e180 = (_e176.xyz + _e178.xyz);
                let _e182 = color0_[3u];
                let _e184 = color1_2[3u];
                base = vec4<f32>(_e180.x, _e180.y, _e180.z, (_e182 * _e184));
            } else {
                if override_type_3_5 {
                    let _e190 = sampledColor1_;
                    let _e191 = frag_color1_;
                    color1_3 = (_e190 * _e191);
                    let _e193 = color0_;
                    let _e194 = color1_3;
                    let _e196 = color1_3[3u];
                    base = mix(_e193, _e194, vec4(_e196));
                } else {
                    if override_type_3_6 {
                        let _e199 = sampledColor1_;
                        let _e200 = frag_color1_;
                        color1_4 = (_e199 * _e200);
                        let _e202 = color1_4;
                        let _e203 = color0_;
                        let _e205 = color1_4[3u];
                        base = mix(_e202, _e203, vec4(_e205));
                    } else {
                        if override_type_3_7 {
                            let _e208 = sampledColor1_;
                            let _e209 = frag_color1_;
                            color1_5 = (_e208 * _e209);
                            let _e211 = color1_5;
                            let _e213 = color1_5[3u];
                            let _e216 = color0_;
                            base = ((_e211 + vec4(_e213)) * _e216);
                        } else {
                            let _e218 = sampledColor1_;
                            let _e219 = frag_color1_;
                            color1_6 = (_e218 * _e219);
                            let _e221 = color0_;
                            let _e223 = color1_6;
                            let _e225 = (_e221.xyz * _e223.xyz);
                            base[0u] = _e225.x;
                            base[1u] = _e225.y;
                            base[2u] = _e225.z;
                            let _e233 = color0_[3u];
                            let _e235 = color1_6[3u];
                            base[3u] = (_e233 * _e235);
                        }
                    }
                }
            }
        }
    }
    phi_482_ = override_type_3_8;
    if override_type_3_8 {
        let _e239 = unnamed.worldLightParams;
        phi_482_ = any((_e239.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e244 = phi_482_;
    if _e244 {
        let _e247 = unnamed.worldLightParams[1u];
        wetness = clamp(_e247, 0f, 1f);
        let _e251 = unnamed.worldLightParams[2u];
        frost = clamp(_e251, 0f, 1f);
        let _e253 = base;
        luminance = dot(_e253.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e256 = wetness;
        let _e258 = base;
        let _e260 = (_e258.xyz * mix(1f, 0.82f, _e256));
        base[0u] = _e260.x;
        base[1u] = _e260.y;
        base[2u] = _e260.z;
        let _e267 = base;
        let _e269 = luminance;
        let _e271 = luminance;
        let _e273 = luminance;
        let _e275 = frost;
        let _e278 = mix(_e267.xyz, vec3<f32>((_e269 * 0.88f), (_e271 * 0.94f), _e273), vec3((_e275 * 0.55f)));
        base[0u] = _e278.x;
        base[1u] = _e278.y;
        base[2u] = _e278.z;
    }
    let _e287 = unnamed.materialFactors[0u];
    if (_e287 >= 0f) {
        let _e290 = unnamed.materialBaseColor;
        let _e291 = base;
        base = (_e291 * _e290);
    }
    let _e293 = color0_;
    let _e296 = unnamed.emissionRadiance;
    let _e299 = base;
    let _e301 = (_e299.xyz + (_e293.xyz * _e296.xyz));
    base[0u] = _e301.x;
    base[1u] = _e301.y;
    base[2u] = _e301.z;
    let _e308 = wired_advanced_fog_enabled_u0028_();
    if _e308 {
        let _e309 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e309;
        let _e310 = base;
        let _e313 = unnamed.advancedFogColorDensity;
        let _e315 = fogAmount;
        let _e317 = mix(_e310.xyz, _e313.xyz, vec3(_e315));
        base[0u] = _e317.x;
        base[1u] = _e317.y;
        base[2u] = _e317.z;
    }
    if override_type_3_9 {
        let _e325 = base[3u];
        if (_e325 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e327 = base;
            let _e329 = base;
            if (dot(_e327.xyz, _e329.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e333 = base;
    out_color = _e333;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e11 = out_color;
    return _e11;
}
