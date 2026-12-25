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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (lightmap_slot != 0i);
override override_type_6_3: bool = (lightmap_slot != 0i);
override override_type_6_4: bool = (lightmap_slot == 1i);
override override_type_6_5: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_6: bool = (discard_mode == 1i);
override override_type_6_7: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e94 = (*sceneColor)[0u];
    let _e96 = (*sceneColor)[1u];
    let _e98 = (*sceneColor)[2u];
    let _e103 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e94, max(_e96, _e98)), 0f, 1f), 0f, 0f, clamp(_e103, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e94 + 0.5f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e101 = fogType;
    let _e104 = fogType;
    return (((_e99 > 0.5f) && (_e101 >= 1i)) && (_e104 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e94 = wired_advanced_fog_enabled_u0028_();
    if !(_e94) {
        return 0f;
    }
    let _e97 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e97, 0.000001f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e102 + 0.5f));
    let _e105 = fogType_1;
    if (_e105 == 1i) {
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e109 <= 0f) {
            return 0f;
        }
        let _e111 = viewDepth;
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e111 / _e114), 0f, 1f);
    }
    let _e119 = unnamed.advancedFogColorDensity[3u];
    let _e121 = viewDepth;
    opticalDepth = (max(_e119, 0f) * _e121);
    let _e123 = fogType_1;
    if (_e123 == 2i) {
        let _e125 = opticalDepth;
        return clamp((1f - exp(-(_e125))), 0f, 1f);
    }
    let _e130 = opticalDepth;
    let _e131 = opticalDepth;
    return clamp((1f - exp(-((_e130 * _e131)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e104 = (*hist)[1u];
    let _e105 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e104 * _e105) - 1f))));
    let _e112 = (*hist)[0u];
    raw = clamp(_e112, 0f, 1f);
    let _e114 = raw;
    let _e115 = raw;
    let _e119 = confidence;
    v = mix(1f, (_e114 * (0.35f + (0.65f * _e115))), _e119);
    let _e121 = (*tint);
    c = clamp(_e121, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e123 = c;
    let _e126 = v;
    let _e128 = c;
    let _e132 = v;
    let _e134 = c;
    let _e138 = v;
    bounce = (((((((((_e123 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e126) - (_e128 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e132) + (_e134 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e138);
    let _e140 = (*baked);
    light = dot(_e140, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e142 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e142)));
    let _e146 = weight;
    let _e148 = v;
    let _e150 = v;
    gain = (1f - (((0.72f * _e146) * _e148) * (1f - _e150)));
    let _e154 = gain;
    let _e155 = bounce;
    let _e156 = v;
    let _e159 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e155, vec3(_e156), vec3<f32>(1f, 1f, 1f)), vec3(_e159)) * _e154);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e94 = (*rgb);
    let _e97 = unnamed.worldLightParams[0u];
    boosted = (_e94 * _e97);
    let _e100 = boosted[0u];
    let _e102 = boosted[1u];
    let _e104 = boosted[2u];
    peak = max(_e100, max(_e102, _e104));
    let _e107 = peak;
    if (_e107 > 1f) {
        let _e109 = peak;
        let _e110 = boosted;
        boosted = (_e110 / vec3(_e109));
    }
    let _e113 = boosted;
    return _e113;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e95 = (*c_1);
    (*c_1) = max(_e95, vec3<f32>(0f, 0f, 0f));
    let _e97 = (*c_1);
    cutoff = (_e97 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e99 = (*c_1);
    lo = (_e99 / vec3(12.92f));
    let _e102 = (*c_1);
    hi = pow(((_e102 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e107 = hi;
    let _e108 = lo;
    let _e109 = cutoff;
    return mix(_e107, _e108, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e109));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e119 = (*uv);
    let _e120 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    c_2 = _e120;
    let _e121 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e121))) == 0i) {
        let _e126 = c_2;
        param = _e126.xyz;
        let _e128 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = (*slot);
    if (lightmap_slot == (_e135 + 1i)) {
        let _e138 = c_2;
        param_1 = _e138.xyz;
        let _e140 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = c_2;
    return _e147;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var sampledColor1_: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: f32;
    var fogAmount: f32;
    var param_12: f32;
    var param_13: vec4<f32>;
    var phi_496_: bool;
    var phi_571_: bool;

    param_2 = 0u;
    let _e117 = frag_tex_coord0_1;
    param_3 = _e117;
    param_4 = 0i;
    let _e118 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e118;
    param_5 = 1u;
    let _e119 = frag_tex_coord1_1;
    param_6 = _e119;
    param_7 = 1i;
    let _e120 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e120;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e125 = sampledColor0_;
    let _e126 = frag_color;
    color0_ = (_e125 * _e126);
    if override_type_6_ {
        let _e128 = sampledColor1_;
        color1_ = _e128;
        let _e129 = color0_;
        let _e131 = color1_;
        let _e133 = (_e129.xyz + _e131.xyz);
        let _e135 = color0_[3u];
        let _e137 = color1_[3u];
        base = vec4<f32>(_e133.x, _e133.y, _e133.z, (_e135 * _e137));
    } else {
        if override_type_6_1 {
            let _e143 = sampledColor1_;
            let _e144 = frag_color;
            color1_1 = (_e143 * _e144);
            let _e146 = color0_;
            let _e148 = color1_1;
            let _e150 = (_e146.xyz + _e148.xyz);
            let _e152 = color0_[3u];
            let _e154 = color1_1[3u];
            base = vec4<f32>(_e150.x, _e150.y, _e150.z, (_e152 * _e154));
        } else {
            let _e160 = sampledColor1_;
            let _e161 = frag_color;
            color1_2 = (_e160 * _e161);
            let _e163 = color0_;
            let _e165 = color1_2;
            let _e167 = (_e163.xyz * _e165.xyz);
            base[0u] = _e167.x;
            base[1u] = _e167.y;
            base[2u] = _e167.z;
            let _e175 = color0_[3u];
            let _e177 = color1_2[3u];
            base[3u] = (_e175 * _e177);
        }
    }
    phi_496_ = override_type_6_2;
    if override_type_6_2 {
        let _e181 = unnamed.worldLightParams;
        phi_496_ = any((_e181.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e186 = phi_496_;
    if _e186 {
        let _e189 = unnamed.worldLightParams[1u];
        wetness = clamp(_e189, 0f, 1f);
        let _e193 = unnamed.worldLightParams[2u];
        frost = clamp(_e193, 0f, 1f);
        let _e195 = base;
        luminance = dot(_e195.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e198 = wetness;
        let _e200 = base;
        let _e202 = (_e200.xyz * mix(1f, 0.82f, _e198));
        base[0u] = _e202.x;
        base[1u] = _e202.y;
        base[2u] = _e202.z;
        let _e209 = base;
        let _e211 = luminance;
        let _e213 = luminance;
        let _e215 = luminance;
        let _e217 = frost;
        let _e220 = mix(_e209.xyz, vec3<f32>((_e211 * 0.88f), (_e213 * 0.94f), _e215), vec3((_e217 * 0.55f)));
        base[0u] = _e220.x;
        base[1u] = _e220.y;
        base[2u] = _e220.z;
    }
    let _e229 = unnamed.materialFactors[0u];
    if (_e229 >= 0f) {
        let _e232 = unnamed.materialBaseColor;
        let _e233 = base;
        base = (_e233 * _e232);
    }
    let _e238 = unnamed.packed_indices[2i][3u];
    let _e240 = ((_e238 != 0u) && override_type_6_3);
    phi_571_ = _e240;
    if _e240 {
        let _e241 = textureDimensions(gtaoMap, 0i);
        phi_571_ = (vec2<i32>(_e241).x > 8i);
    }
    let _e246 = phi_571_;
    if _e246 {
        let _e247 = sampledColor0_;
        tint_1 = _e247.xyz;
        if override_type_6_4 {
            let _e249 = sampledColor1_;
            tint_1 = _e249.xyz;
        }
        let _e251 = sampledColor0_;
        baked_1 = _e251.xyz;
        if override_type_6_5 {
            let _e253 = sampledColor1_;
            baked_1 = _e253.xyz;
        }
        let _e255 = gl_FragCoord_1;
        let _e258 = textureLoad(gtaoMap, vec2<i32>(_e255.xy), 0i);
        let _e259 = tint_1;
        param_8 = _e259;
        let _e260 = baked_1;
        param_9 = _e260;
        param_10 = _e258.xy;
        let _e263 = gl_FragCoord_1[3u];
        param_11 = _e263;
        let _e264 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        let _e265 = base;
        let _e267 = (_e265.xyz * _e264);
        base[0u] = _e267.x;
        base[1u] = _e267.y;
        base[2u] = _e267.z;
    }
    let _e274 = color0_;
    let _e277 = unnamed.emissionRadiance;
    let _e280 = base;
    let _e282 = (_e280.xyz + (_e274.xyz * _e277.xyz));
    base[0u] = _e282.x;
    base[1u] = _e282.y;
    base[2u] = _e282.z;
    let _e289 = wired_advanced_fog_enabled_u0028_();
    if _e289 {
        let _e290 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e290;
        let _e291 = base;
        let _e294 = unnamed.advancedFogColorDensity;
        let _e296 = fogAmount;
        let _e298 = mix(_e291.xyz, _e294.xyz, vec3(_e296));
        base[0u] = _e298.x;
        base[1u] = _e298.y;
        base[2u] = _e298.z;
    }
    if override_type_6_6 {
        let _e306 = base[3u];
        if (_e306 == 0f) {
            discard;
        }
    } else {
        if override_type_6_7 {
            let _e308 = base;
            let _e310 = base;
            if (dot(_e308.xyz, _e310.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e314 = base;
    out_color = _e314;
    param_12 = 1f;
    let _e315 = base;
    param_13 = _e315;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_12), (&param_13));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
