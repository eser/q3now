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
var<private> frag_color2In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_79_: bool;

    let _e85 = (*value);
    let _e86 = (*value);
    let _e88 = all((_e85 == _e86));
    phi_79_ = _e88;
    if _e88 {
        let _e89 = (*value);
        phi_79_ = all((abs(_e89) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e94 = phi_79_;
    return _e94;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_64_: bool;

    let _e85 = (*value_1);
    let _e86 = (*value_1);
    let _e88 = all((_e85 == _e86));
    phi_64_ = _e88;
    if _e88 {
        let _e89 = (*value_1);
        phi_64_ = all((abs(_e89) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e94 = phi_64_;
    return _e94;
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
    let _e96 = temporalOutcome_1;
    let _e97 = (_e96 != 1u);
    phi_103_ = _e97;
    if !(_e97) {
        let _e99 = temporalCurrentClip_1;
        param = _e99;
        let _e100 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_103_ = !(_e100);
    }
    let _e103 = phi_103_;
    phi_112_ = _e103;
    if !(_e103) {
        let _e105 = temporalPreviousClip_1;
        param_1 = _e105;
        let _e106 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_112_ = !(_e106);
    }
    let _e109 = phi_112_;
    phi_122_ = _e109;
    if !(_e109) {
        let _e112 = temporalCurrentClip_1[3u];
        phi_122_ = (_e112 <= 0.000001f);
    }
    let _e115 = phi_122_;
    phi_129_ = _e115;
    if !(_e115) {
        let _e118 = temporalPreviousClip_1[3u];
        phi_129_ = (_e118 <= 0.000001f);
    }
    let _e121 = phi_129_;
    if _e121 {
        return;
    }
    let _e122 = temporalCurrentClip_1;
    let _e125 = temporalCurrentClip_1[3u];
    currentNdc = (_e122.xy / vec2(_e125));
    let _e128 = temporalPreviousClip_1;
    let _e131 = temporalPreviousClip_1[3u];
    previousNdc = (_e128.xy / vec2(_e131));
    let _e134 = currentNdc;
    param_2 = _e134;
    let _e135 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e136 = !(_e135);
    phi_158_ = _e136;
    if !(_e136) {
        let _e138 = previousNdc;
        param_3 = _e138;
        let _e139 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_158_ = !(_e139);
    }
    let _e142 = phi_158_;
    if _e142 {
        return;
    }
    let _e143 = currentNdc;
    currentUv = ((_e143 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e146 = previousNdc;
    previousUv = ((_e146 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e149 = currentUv;
    let _e150 = previousUv;
    velocity = (_e149 - _e150);
    let _e152 = velocity;
    param_4 = _e152;
    let _e153 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e153) {
        return;
    }
    let _e155 = velocity;
    out_temporal_velocity = _e155;
    let _e156 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e156, 0f, 1f), 0f, 0f, 1f);
    return;
}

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

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e87 = (*rgb);
    let _e90 = unnamed.worldLightParams[0u];
    boosted = (_e87 * _e90);
    let _e93 = boosted[0u];
    let _e95 = boosted[1u];
    let _e97 = boosted[2u];
    peak = max(_e93, max(_e95, _e97));
    let _e100 = peak;
    if (_e100 > 1f) {
        let _e102 = peak;
        let _e103 = boosted;
        boosted = (_e103 / vec3(_e102));
    }
    let _e106 = boosted;
    return _e106;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c);
    (*c) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e112 = (*uv);
    let _e113 = textureSample(wired_bindless_images[(_e97 & 4095u)], wired_bindless_samplers[((_e107 >> bitcast<u32>(12i)) & 255u)], _e112);
    c_1 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) == 0i) {
        let _e119 = c_1;
        param_5 = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e121.x;
        c_1[1u] = _e121.y;
        c_1[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_1;
        param_6 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e133.x;
        c_1[1u] = _e133.y;
        c_1[2u] = _e133.z;
    }
    let _e140 = c_1;
    return _e140;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_8: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_9: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var sampledColor1_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor2_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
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
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_19: f32;
    var param_20: vec4<f32>;
    var phi_720_: bool;

    let _e124 = frag_color0In_1;
    param_7 = _e124.xyz;
    let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e128 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e126.x, _e126.y, _e126.z, _e128);
    let _e133 = frag_color1In_1;
    param_8 = _e133.xyz;
    let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    let _e137 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e135.x, _e135.y, _e135.z, _e137);
    let _e142 = frag_color2In_1;
    param_9 = _e142.xyz;
    let _e144 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    let _e146 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e144.x, _e144.y, _e144.z, _e146);
    param_10 = 0u;
    let _e151 = frag_tex_coord0_1;
    param_11 = _e151;
    param_12 = 0i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e152;
    param_13 = 1u;
    let _e153 = frag_tex_coord1_1;
    param_14 = _e153;
    param_15 = 1i;
    let _e154 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e154;
    param_16 = 2u;
    let _e155 = frag_tex_coord2_1;
    param_17 = _e155;
    param_18 = 2i;
    let _e156 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor2_ = _e156;
    let _e157 = sampledColor0_;
    let _e158 = frag_color0_;
    color0_ = (_e157 * _e158);
    if override_type_3_2 {
        let _e160 = sampledColor1_;
        let _e161 = frag_color1_;
        color1_ = (_e160 * _e161);
        let _e163 = sampledColor2_;
        let _e164 = frag_color2_;
        color2_ = (_e163 * _e164);
        let _e166 = color0_;
        let _e168 = color1_;
        let _e171 = color2_;
        let _e173 = ((_e166.xyz + _e168.xyz) + _e171.xyz);
        let _e175 = color0_[3u];
        let _e177 = color1_[3u];
        let _e180 = color2_[3u];
        base = vec4<f32>(_e173.x, _e173.y, _e173.z, ((_e175 * _e177) * _e180));
    } else {
        if override_type_3_3 {
            let _e186 = sampledColor1_;
            let _e187 = frag_color1_;
            color1_1 = (_e186 * _e187);
            let _e189 = sampledColor2_;
            let _e190 = frag_color2_;
            color2_1 = (_e189 * _e190);
            let _e193 = color0_[3u];
            let _e194 = color0_;
            color0_ = (_e194 * _e193);
            let _e197 = color1_1[3u];
            let _e198 = color1_1;
            color1_1 = (_e198 * _e197);
            let _e201 = color2_1[3u];
            let _e202 = color2_1;
            color2_1 = (_e202 * _e201);
            let _e204 = color0_;
            let _e206 = color1_1;
            let _e209 = color2_1;
            let _e211 = ((_e204.xyz + _e206.xyz) + _e209.xyz);
            let _e213 = color0_[3u];
            let _e215 = color1_1[3u];
            let _e218 = color2_1[3u];
            base = vec4<f32>(_e211.x, _e211.y, _e211.z, ((_e213 * _e215) * _e218));
        } else {
            if override_type_3_4 {
                let _e224 = sampledColor1_;
                let _e225 = frag_color1_;
                color1_2 = (_e224 * _e225);
                let _e227 = sampledColor2_;
                let _e228 = frag_color2_;
                color2_2 = (_e227 * _e228);
                let _e231 = color0_[3u];
                let _e233 = color0_;
                color0_ = (_e233 * (1f - _e231));
                let _e236 = color1_2[3u];
                let _e238 = color1_2;
                color1_2 = (_e238 * (1f - _e236));
                let _e241 = color2_2[3u];
                let _e243 = color2_2;
                color2_2 = (_e243 * (1f - _e241));
                let _e245 = color0_;
                let _e247 = color1_2;
                let _e250 = color2_2;
                let _e252 = ((_e245.xyz + _e247.xyz) + _e250.xyz);
                let _e254 = color0_[3u];
                let _e256 = color1_2[3u];
                let _e259 = color2_2[3u];
                base = vec4<f32>(_e252.x, _e252.y, _e252.z, ((_e254 * _e256) * _e259));
            } else {
                if override_type_3_5 {
                    let _e265 = sampledColor1_;
                    let _e266 = frag_color1_;
                    color1_3 = (_e265 * _e266);
                    let _e268 = sampledColor2_;
                    let _e269 = frag_color2_;
                    color2_3 = (_e268 * _e269);
                    let _e271 = color0_;
                    let _e272 = color1_3;
                    let _e274 = color1_3[3u];
                    let _e277 = color2_3;
                    let _e279 = color2_3[3u];
                    base = mix(mix(_e271, _e272, vec4(_e274)), _e277, vec4(_e279));
                } else {
                    if override_type_3_6 {
                        let _e282 = sampledColor1_;
                        let _e283 = frag_color1_;
                        color1_4 = (_e282 * _e283);
                        let _e285 = sampledColor2_;
                        let _e286 = frag_color2_;
                        color2_4 = (_e285 * _e286);
                        let _e288 = color2_4;
                        let _e289 = color1_4;
                        let _e290 = color0_;
                        let _e292 = color1_4[3u];
                        let _e296 = color2_4[3u];
                        base = mix(_e288, mix(_e289, _e290, vec4(_e292)), vec4(_e296));
                    } else {
                        if override_type_3_7 {
                            let _e299 = sampledColor1_;
                            let _e300 = frag_color1_;
                            color1_5 = (_e299 * _e300);
                            let _e302 = sampledColor2_;
                            let _e303 = frag_color2_;
                            color2_5 = (_e302 * _e303);
                            let _e305 = color2_5;
                            let _e307 = color2_5[3u];
                            let _e310 = color1_5;
                            let _e312 = color1_5[3u];
                            let _e316 = color0_;
                            base = (((_e305 + vec4(_e307)) * (_e310 + vec4(_e312))) * _e316);
                        } else {
                            let _e318 = sampledColor1_;
                            let _e319 = frag_color1_;
                            color1_6 = (_e318 * _e319);
                            let _e321 = sampledColor2_;
                            let _e322 = frag_color2_;
                            color2_6 = (_e321 * _e322);
                            let _e324 = color0_;
                            let _e326 = color1_6;
                            let _e329 = color2_6;
                            let _e331 = ((_e324.xyz * _e326.xyz) * _e329.xyz);
                            base[0u] = _e331.x;
                            base[1u] = _e331.y;
                            base[2u] = _e331.z;
                            let _e339 = color0_[3u];
                            let _e341 = color1_6[3u];
                            let _e344 = color2_6[3u];
                            base[3u] = ((_e339 * _e341) * _e344);
                        }
                    }
                }
            }
        }
    }
    phi_720_ = override_type_3_8;
    if override_type_3_8 {
        let _e348 = unnamed.worldLightParams;
        phi_720_ = any((_e348.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e353 = phi_720_;
    if _e353 {
        let _e356 = unnamed.worldLightParams[1u];
        wetness = clamp(_e356, 0f, 1f);
        let _e360 = unnamed.worldLightParams[2u];
        frost = clamp(_e360, 0f, 1f);
        let _e362 = base;
        luminance = dot(_e362.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e365 = wetness;
        let _e367 = base;
        let _e369 = (_e367.xyz * mix(1f, 0.82f, _e365));
        base[0u] = _e369.x;
        base[1u] = _e369.y;
        base[2u] = _e369.z;
        let _e376 = base;
        let _e378 = luminance;
        let _e380 = luminance;
        let _e382 = luminance;
        let _e384 = frost;
        let _e387 = mix(_e376.xyz, vec3<f32>((_e378 * 0.88f), (_e380 * 0.94f), _e382), vec3((_e384 * 0.55f)));
        base[0u] = _e387.x;
        base[1u] = _e387.y;
        base[2u] = _e387.z;
    }
    let _e396 = unnamed.materialFactors[0u];
    if (_e396 >= 0f) {
        let _e399 = unnamed.materialBaseColor;
        let _e400 = base;
        base = (_e400 * _e399);
    }
    let _e402 = color0_;
    let _e405 = unnamed.emissionRadiance;
    let _e408 = base;
    let _e410 = (_e408.xyz + (_e402.xyz * _e405.xyz));
    base[0u] = _e410.x;
    base[1u] = _e410.y;
    base[2u] = _e410.z;
    let _e417 = wired_advanced_fog_enabled_u0028_();
    if _e417 {
        let _e418 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e418;
        let _e419 = base;
        let _e422 = unnamed.advancedFogColorDensity;
        let _e424 = fogAmount;
        let _e426 = mix(_e419.xyz, _e422.xyz, vec3(_e424));
        base[0u] = _e426.x;
        base[1u] = _e426.y;
        base[2u] = _e426.z;
    }
    if override_type_3_9 {
        let _e434 = base[3u];
        if (_e434 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e436 = base;
            let _e438 = base;
            if (dot(_e436.xyz, _e438.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e442 = base;
    out_color = _e442;
    param_19 = 1f;
    let _e443 = base;
    param_20 = _e443;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_19), (&param_20));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
