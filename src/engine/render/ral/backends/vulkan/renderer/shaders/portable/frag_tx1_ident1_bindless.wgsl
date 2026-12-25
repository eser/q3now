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
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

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

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e95 = (*hist)[1u];
    let _e96 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e95 * _e96) - 1f))));
    let _e103 = (*hist)[0u];
    raw = clamp(_e103, 0f, 1f);
    let _e105 = raw;
    let _e106 = raw;
    let _e110 = confidence;
    v = mix(1f, (_e105 * (0.35f + (0.65f * _e106))), _e110);
    let _e112 = (*tint);
    c = clamp(_e112, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e114 = c;
    let _e117 = v;
    let _e119 = c;
    let _e123 = v;
    let _e125 = c;
    let _e129 = v;
    bounce = (((((((((_e114 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e117) - (_e119 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e123) + (_e125 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e129);
    let _e131 = (*baked);
    light = dot(_e131, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e133 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e133)));
    let _e137 = weight;
    let _e139 = v;
    let _e141 = v;
    gain = (1f - (((0.72f * _e137) * _e139) * (1f - _e141)));
    let _e145 = gain;
    let _e146 = bounce;
    let _e147 = v;
    let _e150 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e146, vec3(_e147), vec3<f32>(1f, 1f, 1f)), vec3(_e150)) * _e145);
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

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c_1);
    (*c_1) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c_1);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c_1);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c_1);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_2 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_2;
        param = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e119.x;
        c_2[1u] = _e119.y;
        c_2[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_2;
        param_1 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = c_2;
    return _e138;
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
    var phi_459_: bool;
    var phi_534_: bool;

    param_2 = 0u;
    let _e105 = frag_tex_coord0_1;
    param_3 = _e105;
    param_4 = 0i;
    let _e106 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e106;
    param_5 = 1u;
    let _e107 = frag_tex_coord1_1;
    param_6 = _e107;
    param_7 = 1i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e108;
    let _e109 = sampledColor0_;
    color0_ = _e109;
    if override_type_3_ {
        let _e110 = sampledColor1_;
        color1_ = _e110;
        let _e111 = color0_;
        let _e113 = color1_;
        let _e115 = (_e111.xyz + _e113.xyz);
        let _e117 = color0_[3u];
        let _e119 = color1_[3u];
        base = vec4<f32>(_e115.x, _e115.y, _e115.z, (_e117 * _e119));
    } else {
        if override_type_3_1 {
            let _e125 = sampledColor1_;
            color1_1 = _e125;
            let _e126 = color0_;
            let _e128 = color1_1;
            let _e130 = (_e126.xyz + _e128.xyz);
            let _e132 = color0_[3u];
            let _e134 = color1_1[3u];
            base = vec4<f32>(_e130.x, _e130.y, _e130.z, (_e132 * _e134));
        } else {
            let _e140 = sampledColor1_;
            color1_2 = _e140;
            let _e141 = color0_;
            let _e143 = color1_2;
            let _e145 = (_e141.xyz * _e143.xyz);
            base[0u] = _e145.x;
            base[1u] = _e145.y;
            base[2u] = _e145.z;
            let _e153 = color0_[3u];
            let _e155 = color1_2[3u];
            base[3u] = (_e153 * _e155);
        }
    }
    phi_459_ = override_type_3_2;
    if override_type_3_2 {
        let _e159 = unnamed.worldLightParams;
        phi_459_ = any((_e159.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e164 = phi_459_;
    if _e164 {
        let _e167 = unnamed.worldLightParams[1u];
        wetness = clamp(_e167, 0f, 1f);
        let _e171 = unnamed.worldLightParams[2u];
        frost = clamp(_e171, 0f, 1f);
        let _e173 = base;
        luminance = dot(_e173.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e176 = wetness;
        let _e178 = base;
        let _e180 = (_e178.xyz * mix(1f, 0.82f, _e176));
        base[0u] = _e180.x;
        base[1u] = _e180.y;
        base[2u] = _e180.z;
        let _e187 = base;
        let _e189 = luminance;
        let _e191 = luminance;
        let _e193 = luminance;
        let _e195 = frost;
        let _e198 = mix(_e187.xyz, vec3<f32>((_e189 * 0.88f), (_e191 * 0.94f), _e193), vec3((_e195 * 0.55f)));
        base[0u] = _e198.x;
        base[1u] = _e198.y;
        base[2u] = _e198.z;
    }
    let _e207 = unnamed.materialFactors[0u];
    if (_e207 >= 0f) {
        let _e210 = unnamed.materialBaseColor;
        let _e211 = base;
        base = (_e211 * _e210);
    }
    let _e216 = unnamed.packed_indices[2i][3u];
    let _e218 = ((_e216 != 0u) && override_type_3_3);
    phi_534_ = _e218;
    if _e218 {
        let _e219 = textureDimensions(gtaoMap, 0i);
        phi_534_ = (vec2<i32>(_e219).x > 8i);
    }
    let _e224 = phi_534_;
    if _e224 {
        let _e225 = sampledColor0_;
        tint_1 = _e225.xyz;
        if override_type_3_4 {
            let _e227 = sampledColor1_;
            tint_1 = _e227.xyz;
        }
        let _e229 = sampledColor0_;
        baked_1 = _e229.xyz;
        if override_type_3_5 {
            let _e231 = sampledColor1_;
            baked_1 = _e231.xyz;
        }
        let _e233 = gl_FragCoord_1;
        let _e236 = textureLoad(gtaoMap, vec2<i32>(_e233.xy), 0i);
        let _e237 = tint_1;
        param_8 = _e237;
        let _e238 = baked_1;
        param_9 = _e238;
        param_10 = _e236.xy;
        let _e241 = gl_FragCoord_1[3u];
        param_11 = _e241;
        let _e242 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        let _e243 = base;
        let _e245 = (_e243.xyz * _e242);
        base[0u] = _e245.x;
        base[1u] = _e245.y;
        base[2u] = _e245.z;
    }
    let _e252 = color0_;
    let _e255 = unnamed.emissionRadiance;
    let _e258 = base;
    let _e260 = (_e258.xyz + (_e252.xyz * _e255.xyz));
    base[0u] = _e260.x;
    base[1u] = _e260.y;
    base[2u] = _e260.z;
    let _e267 = wired_advanced_fog_enabled_u0028_();
    if _e267 {
        let _e268 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e268;
        let _e269 = base;
        let _e272 = unnamed.advancedFogColorDensity;
        let _e274 = fogAmount;
        let _e276 = mix(_e269.xyz, _e272.xyz, vec3(_e274));
        base[0u] = _e276.x;
        base[1u] = _e276.y;
        base[2u] = _e276.z;
    }
    if override_type_3_6 {
        let _e284 = base[3u];
        if (_e284 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e286 = base;
            let _e288 = base;
            if (dot(_e286.xyz, _e288.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e292 = base;
    out_color = _e292;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
