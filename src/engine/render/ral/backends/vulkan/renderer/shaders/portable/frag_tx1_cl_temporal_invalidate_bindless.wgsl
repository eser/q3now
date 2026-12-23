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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (override_type_6_ || override_type_6_1);
override override_type_6_3: bool = (tex_mode == 3i);
override override_type_6_4: bool = (tex_mode == 4i);
override override_type_6_5: bool = (tex_mode == 5i);
override override_type_6_6: bool = (tex_mode == 6i);
override override_type_6_7: bool = (tex_mode == 7i);
override override_type_6_8: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_9: bool = (discard_mode == 1i);
override override_type_6_10: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e81 = (*sceneColor)[0u];
    let _e83 = (*sceneColor)[1u];
    let _e85 = (*sceneColor)[2u];
    let _e90 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e81, max(_e83, _e85)), 0f, 1f), 0f, 0f, clamp(_e90, 0f, 1f));
    return;
}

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

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e81 = (*rgb);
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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e82 = (*c);
    (*c) = max(_e82, vec3<f32>(0f, 0f, 0f));
    let _e84 = (*c);
    cutoff = (_e84 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e86 = (*c);
    lo = (_e86 / vec3(12.92f));
    let _e89 = (*c);
    hi = pow(((_e89 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e94 = hi;
    let _e95 = lo;
    let _e96 = cutoff;
    return mix(_e94, _e95, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e96));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e106 = (*uv);
    let _e107 = textureSample(wired_bindless_images[(_e91 & 4095u)], wired_bindless_samplers[((_e101 >> bitcast<u32>(12i)) & 255u)], _e106);
    c_1 = _e107;
    let _e108 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e108))) == 0i) {
        let _e113 = c_1;
        param = _e113.xyz;
        let _e115 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e115.x;
        c_1[1u] = _e115.y;
        c_1[2u] = _e115.z;
    }
    let _e122 = (*slot);
    if (lightmap_slot == (_e122 + 1i)) {
        let _e125 = c_1;
        param_1 = _e125.xyz;
        let _e127 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e127.x;
        c_1[1u] = _e127.y;
        c_1[2u] = _e127.z;
    }
    let _e134 = c_1;
    return _e134;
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
    var param_10: f32;
    var param_11: vec4<f32>;
    var phi_506_: bool;

    let _e105 = frag_color0In_1;
    param_2 = _e105.xyz;
    let _e107 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e109 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e107.x, _e107.y, _e107.z, _e109);
    let _e114 = frag_color1In_1;
    param_3 = _e114.xyz;
    let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e118 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e116.x, _e116.y, _e116.z, _e118);
    param_4 = 0u;
    let _e123 = frag_tex_coord0_1;
    param_5 = _e123;
    param_6 = 0i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    sampledColor0_ = _e124;
    param_7 = 1u;
    let _e125 = frag_tex_coord1_1;
    param_8 = _e125;
    param_9 = 1i;
    let _e126 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor1_ = _e126;
    let _e127 = sampledColor0_;
    let _e128 = frag_color0_;
    color0_ = (_e127 * _e128);
    if override_type_6_2 {
        let _e130 = sampledColor1_;
        let _e131 = frag_color1_;
        color1_ = (_e130 * _e131);
        let _e133 = color0_;
        let _e135 = color1_;
        let _e137 = (_e133.xyz + _e135.xyz);
        let _e139 = color0_[3u];
        let _e141 = color1_[3u];
        base = vec4<f32>(_e137.x, _e137.y, _e137.z, (_e139 * _e141));
    } else {
        if override_type_6_3 {
            let _e147 = sampledColor1_;
            let _e148 = frag_color1_;
            color1_1 = (_e147 * _e148);
            let _e151 = color0_[3u];
            let _e152 = color0_;
            color0_ = (_e152 * _e151);
            let _e155 = color1_1[3u];
            let _e156 = color1_1;
            color1_1 = (_e156 * _e155);
            let _e158 = color0_;
            let _e160 = color1_1;
            let _e162 = (_e158.xyz + _e160.xyz);
            let _e164 = color0_[3u];
            let _e166 = color1_1[3u];
            base = vec4<f32>(_e162.x, _e162.y, _e162.z, (_e164 * _e166));
        } else {
            if override_type_6_4 {
                let _e172 = sampledColor1_;
                let _e173 = frag_color1_;
                color1_2 = (_e172 * _e173);
                let _e176 = color0_[3u];
                let _e178 = color0_;
                color0_ = (_e178 * (1f - _e176));
                let _e181 = color1_2[3u];
                let _e183 = color1_2;
                color1_2 = (_e183 * (1f - _e181));
                let _e185 = color0_;
                let _e187 = color1_2;
                let _e189 = (_e185.xyz + _e187.xyz);
                let _e191 = color0_[3u];
                let _e193 = color1_2[3u];
                base = vec4<f32>(_e189.x, _e189.y, _e189.z, (_e191 * _e193));
            } else {
                if override_type_6_5 {
                    let _e199 = sampledColor1_;
                    let _e200 = frag_color1_;
                    color1_3 = (_e199 * _e200);
                    let _e202 = color0_;
                    let _e203 = color1_3;
                    let _e205 = color1_3[3u];
                    base = mix(_e202, _e203, vec4(_e205));
                } else {
                    if override_type_6_6 {
                        let _e208 = sampledColor1_;
                        let _e209 = frag_color1_;
                        color1_4 = (_e208 * _e209);
                        let _e211 = color1_4;
                        let _e212 = color0_;
                        let _e214 = color1_4[3u];
                        base = mix(_e211, _e212, vec4(_e214));
                    } else {
                        if override_type_6_7 {
                            let _e217 = sampledColor1_;
                            let _e218 = frag_color1_;
                            color1_5 = (_e217 * _e218);
                            let _e220 = color1_5;
                            let _e222 = color1_5[3u];
                            let _e225 = color0_;
                            base = ((_e220 + vec4(_e222)) * _e225);
                        } else {
                            let _e227 = sampledColor1_;
                            let _e228 = frag_color1_;
                            color1_6 = (_e227 * _e228);
                            let _e230 = color0_;
                            let _e232 = color1_6;
                            let _e234 = (_e230.xyz * _e232.xyz);
                            base[0u] = _e234.x;
                            base[1u] = _e234.y;
                            base[2u] = _e234.z;
                            let _e242 = color0_[3u];
                            let _e244 = color1_6[3u];
                            base[3u] = (_e242 * _e244);
                        }
                    }
                }
            }
        }
    }
    phi_506_ = override_type_6_8;
    if override_type_6_8 {
        let _e248 = unnamed.worldLightParams;
        phi_506_ = any((_e248.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e253 = phi_506_;
    if _e253 {
        let _e256 = unnamed.worldLightParams[1u];
        wetness = clamp(_e256, 0f, 1f);
        let _e260 = unnamed.worldLightParams[2u];
        frost = clamp(_e260, 0f, 1f);
        let _e262 = base;
        luminance = dot(_e262.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e265 = wetness;
        let _e267 = base;
        let _e269 = (_e267.xyz * mix(1f, 0.82f, _e265));
        base[0u] = _e269.x;
        base[1u] = _e269.y;
        base[2u] = _e269.z;
        let _e276 = base;
        let _e278 = luminance;
        let _e280 = luminance;
        let _e282 = luminance;
        let _e284 = frost;
        let _e287 = mix(_e276.xyz, vec3<f32>((_e278 * 0.88f), (_e280 * 0.94f), _e282), vec3((_e284 * 0.55f)));
        base[0u] = _e287.x;
        base[1u] = _e287.y;
        base[2u] = _e287.z;
    }
    let _e296 = unnamed.materialFactors[0u];
    if (_e296 >= 0f) {
        let _e299 = unnamed.materialBaseColor;
        let _e300 = base;
        base = (_e300 * _e299);
    }
    let _e302 = color0_;
    let _e305 = unnamed.emissionRadiance;
    let _e308 = base;
    let _e310 = (_e308.xyz + (_e302.xyz * _e305.xyz));
    base[0u] = _e310.x;
    base[1u] = _e310.y;
    base[2u] = _e310.z;
    let _e317 = wired_advanced_fog_enabled_u0028_();
    if _e317 {
        let _e318 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e318;
        let _e319 = base;
        let _e322 = unnamed.advancedFogColorDensity;
        let _e324 = fogAmount;
        let _e326 = mix(_e319.xyz, _e322.xyz, vec3(_e324));
        base[0u] = _e326.x;
        base[1u] = _e326.y;
        base[2u] = _e326.z;
    }
    if override_type_6_9 {
        let _e334 = base[3u];
        if (_e334 == 0f) {
            discard;
        }
    } else {
        if override_type_6_10 {
            let _e336 = base;
            let _e338 = base;
            if (dot(_e336.xyz, _e338.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e342 = base;
    out_color = _e342;
    param_10 = 1f;
    let _e343 = base;
    param_11 = _e343;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_10), (&param_11));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
