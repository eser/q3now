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

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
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

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_79_: bool;

    let _e83 = (*value);
    let _e84 = (*value);
    let _e86 = all((_e83 == _e84));
    phi_79_ = _e86;
    if _e86 {
        let _e87 = (*value);
        phi_79_ = all((abs(_e87) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e92 = phi_79_;
    return _e92;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_64_: bool;

    let _e83 = (*value_1);
    let _e84 = (*value_1);
    let _e86 = all((_e83 == _e84));
    phi_64_ = _e86;
    if _e86 {
        let _e87 = (*value_1);
        phi_64_ = all((abs(_e87) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e92 = phi_64_;
    return _e92;
}

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    var param: vec4<f32>;
    var param_1: vec4<f32>;
    var currentNdc: vec2<f32>;
    var previousNdc: vec2<f32>;
    var param_2: vec2<f32>;
    var param_3: vec2<f32>;
    var currentUv: vec2<f32>;
    var previousUv: vec2<f32>;
    var velocity: vec2<f32>;
    var param_4: vec2<f32>;
    var phi_103_: bool;
    var phi_112_: bool;
    var phi_122_: bool;
    var phi_129_: bool;
    var phi_158_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e94 = temporalOutcome_1;
    let _e95 = (_e94 != 1u);
    phi_103_ = _e95;
    if !(_e95) {
        let _e97 = temporalCurrentClip_1;
        param = _e97;
        let _e98 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_103_ = !(_e98);
    }
    let _e101 = phi_103_;
    phi_112_ = _e101;
    if !(_e101) {
        let _e103 = temporalPreviousClip_1;
        param_1 = _e103;
        let _e104 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_112_ = !(_e104);
    }
    let _e107 = phi_112_;
    phi_122_ = _e107;
    if !(_e107) {
        let _e110 = temporalCurrentClip_1[3u];
        phi_122_ = (_e110 <= 0.000001f);
    }
    let _e113 = phi_122_;
    phi_129_ = _e113;
    if !(_e113) {
        let _e116 = temporalPreviousClip_1[3u];
        phi_129_ = (_e116 <= 0.000001f);
    }
    let _e119 = phi_129_;
    if _e119 {
        return;
    }
    let _e120 = temporalCurrentClip_1;
    let _e123 = temporalCurrentClip_1[3u];
    currentNdc = (_e120.xy / vec2(_e123));
    let _e126 = temporalPreviousClip_1;
    let _e129 = temporalPreviousClip_1[3u];
    previousNdc = (_e126.xy / vec2(_e129));
    let _e132 = currentNdc;
    param_2 = _e132;
    let _e133 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e134 = !(_e133);
    phi_158_ = _e134;
    if !(_e134) {
        let _e136 = previousNdc;
        param_3 = _e136;
        let _e137 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_158_ = !(_e137);
    }
    let _e140 = phi_158_;
    if _e140 {
        return;
    }
    let _e141 = currentNdc;
    currentUv = ((_e141 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e144 = previousNdc;
    previousUv = ((_e144 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e147 = currentUv;
    let _e148 = previousUv;
    velocity = (_e147 - _e148);
    let _e150 = velocity;
    param_4 = _e150;
    let _e151 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e151) {
        return;
    }
    let _e153 = velocity;
    out_temporal_velocity = _e153;
    let _e154 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e154, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e85 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e85 + 0.5f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e92 = fogType;
    let _e95 = fogType;
    return (((_e90 > 0.5f) && (_e92 >= 1i)) && (_e95 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e85 = wired_advanced_fog_enabled_u0028_();
    if !(_e85) {
        return 0f;
    }
    let _e88 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e88, 0.000001f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e93 + 0.5f));
    let _e96 = fogType_1;
    if (_e96 == 1i) {
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e100 <= 0f) {
            return 0f;
        }
        let _e102 = viewDepth;
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e102 / _e105), 0f, 1f);
    }
    let _e110 = unnamed.advancedFogColorDensity[3u];
    let _e112 = viewDepth;
    opticalDepth = (max(_e110, 0f) * _e112);
    let _e114 = fogType_1;
    if (_e114 == 2i) {
        let _e116 = opticalDepth;
        return clamp((1f - exp(-(_e116))), 0f, 1f);
    }
    let _e121 = opticalDepth;
    let _e122 = opticalDepth;
    return clamp((1f - exp(-((_e121 * _e122)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e85 = (*rgb);
    let _e88 = unnamed.worldLightParams[0u];
    boosted = (_e85 * _e88);
    let _e91 = boosted[0u];
    let _e93 = boosted[1u];
    let _e95 = boosted[2u];
    peak = max(_e91, max(_e93, _e95));
    let _e98 = peak;
    if (_e98 > 1f) {
        let _e100 = peak;
        let _e101 = boosted;
        boosted = (_e101 / vec3(_e100));
    }
    let _e104 = boosted;
    return _e104;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c);
    (*c) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_1 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_1;
        param_5 = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e119.x;
        c_1[1u] = _e119.y;
        c_1[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_1;
        param_6 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e131.x;
        c_1[1u] = _e131.y;
        c_1[2u] = _e131.z;
    }
    let _e138 = c_1;
    return _e138;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_8: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var sampledColor1_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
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
    var param_15: f32;
    var param_16: vec4<f32>;
    var phi_624_: bool;

    let _e109 = frag_color0In_1;
    param_7 = _e109.xyz;
    let _e111 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e113 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e111.x, _e111.y, _e111.z, _e113);
    let _e118 = frag_color1In_1;
    param_8 = _e118.xyz;
    let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    let _e122 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e120.x, _e120.y, _e120.z, _e122);
    param_9 = 0u;
    let _e127 = frag_tex_coord0_1;
    param_10 = _e127;
    param_11 = 0i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e128;
    param_12 = 1u;
    let _e129 = frag_tex_coord1_1;
    param_13 = _e129;
    param_14 = 1i;
    let _e130 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e130;
    let _e131 = sampledColor0_;
    let _e132 = frag_color0_;
    color0_ = (_e131 * _e132);
    if override_type_3_2 {
        let _e134 = sampledColor1_;
        let _e135 = frag_color1_;
        color1_ = (_e134 * _e135);
        let _e137 = color0_;
        let _e139 = color1_;
        let _e141 = (_e137.xyz + _e139.xyz);
        let _e143 = color0_[3u];
        let _e145 = color1_[3u];
        base = vec4<f32>(_e141.x, _e141.y, _e141.z, (_e143 * _e145));
    } else {
        if override_type_3_3 {
            let _e151 = sampledColor1_;
            let _e152 = frag_color1_;
            color1_1 = (_e151 * _e152);
            let _e155 = color0_[3u];
            let _e156 = color0_;
            color0_ = (_e156 * _e155);
            let _e159 = color1_1[3u];
            let _e160 = color1_1;
            color1_1 = (_e160 * _e159);
            let _e162 = color0_;
            let _e164 = color1_1;
            let _e166 = (_e162.xyz + _e164.xyz);
            let _e168 = color0_[3u];
            let _e170 = color1_1[3u];
            base = vec4<f32>(_e166.x, _e166.y, _e166.z, (_e168 * _e170));
        } else {
            if override_type_3_4 {
                let _e176 = sampledColor1_;
                let _e177 = frag_color1_;
                color1_2 = (_e176 * _e177);
                let _e180 = color0_[3u];
                let _e182 = color0_;
                color0_ = (_e182 * (1f - _e180));
                let _e185 = color1_2[3u];
                let _e187 = color1_2;
                color1_2 = (_e187 * (1f - _e185));
                let _e189 = color0_;
                let _e191 = color1_2;
                let _e193 = (_e189.xyz + _e191.xyz);
                let _e195 = color0_[3u];
                let _e197 = color1_2[3u];
                base = vec4<f32>(_e193.x, _e193.y, _e193.z, (_e195 * _e197));
            } else {
                if override_type_3_5 {
                    let _e203 = sampledColor1_;
                    let _e204 = frag_color1_;
                    color1_3 = (_e203 * _e204);
                    let _e206 = color0_;
                    let _e207 = color1_3;
                    let _e209 = color1_3[3u];
                    base = mix(_e206, _e207, vec4(_e209));
                } else {
                    if override_type_3_6 {
                        let _e212 = sampledColor1_;
                        let _e213 = frag_color1_;
                        color1_4 = (_e212 * _e213);
                        let _e215 = color1_4;
                        let _e216 = color0_;
                        let _e218 = color1_4[3u];
                        base = mix(_e215, _e216, vec4(_e218));
                    } else {
                        if override_type_3_7 {
                            let _e221 = sampledColor1_;
                            let _e222 = frag_color1_;
                            color1_5 = (_e221 * _e222);
                            let _e224 = color1_5;
                            let _e226 = color1_5[3u];
                            let _e229 = color0_;
                            base = ((_e224 + vec4(_e226)) * _e229);
                        } else {
                            let _e231 = sampledColor1_;
                            let _e232 = frag_color1_;
                            color1_6 = (_e231 * _e232);
                            let _e234 = color0_;
                            let _e236 = color1_6;
                            let _e238 = (_e234.xyz * _e236.xyz);
                            base[0u] = _e238.x;
                            base[1u] = _e238.y;
                            base[2u] = _e238.z;
                            let _e246 = color0_[3u];
                            let _e248 = color1_6[3u];
                            base[3u] = (_e246 * _e248);
                        }
                    }
                }
            }
        }
    }
    phi_624_ = override_type_3_8;
    if override_type_3_8 {
        let _e252 = unnamed.worldLightParams;
        phi_624_ = any((_e252.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e257 = phi_624_;
    if _e257 {
        let _e260 = unnamed.worldLightParams[1u];
        wetness = clamp(_e260, 0f, 1f);
        let _e264 = unnamed.worldLightParams[2u];
        frost = clamp(_e264, 0f, 1f);
        let _e266 = base;
        luminance = dot(_e266.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e269 = wetness;
        let _e271 = base;
        let _e273 = (_e271.xyz * mix(1f, 0.82f, _e269));
        base[0u] = _e273.x;
        base[1u] = _e273.y;
        base[2u] = _e273.z;
        let _e280 = base;
        let _e282 = luminance;
        let _e284 = luminance;
        let _e286 = luminance;
        let _e288 = frost;
        let _e291 = mix(_e280.xyz, vec3<f32>((_e282 * 0.88f), (_e284 * 0.94f), _e286), vec3((_e288 * 0.55f)));
        base[0u] = _e291.x;
        base[1u] = _e291.y;
        base[2u] = _e291.z;
    }
    let _e300 = unnamed.materialFactors[0u];
    if (_e300 >= 0f) {
        let _e303 = unnamed.materialBaseColor;
        let _e304 = base;
        base = (_e304 * _e303);
    }
    let _e306 = color0_;
    let _e309 = unnamed.emissionRadiance;
    let _e312 = base;
    let _e314 = (_e312.xyz + (_e306.xyz * _e309.xyz));
    base[0u] = _e314.x;
    base[1u] = _e314.y;
    base[2u] = _e314.z;
    let _e321 = wired_advanced_fog_enabled_u0028_();
    if _e321 {
        let _e322 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e322;
        let _e323 = base;
        let _e326 = unnamed.advancedFogColorDensity;
        let _e328 = fogAmount;
        let _e330 = mix(_e323.xyz, _e326.xyz, vec3(_e328));
        base[0u] = _e330.x;
        base[1u] = _e330.y;
        base[2u] = _e330.z;
    }
    if override_type_3_9 {
        let _e338 = base[3u];
        if (_e338 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e340 = base;
            let _e342 = base;
            if (dot(_e340.xyz, _e342.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e346 = base;
    out_color = _e346;
    param_15 = 1f;
    let _e347 = base;
    param_16 = _e347;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_15), (&param_16));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
