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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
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

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e96 = (*hist)[1u];
    let _e97 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e96 * _e97) - 1f))));
    let _e104 = (*hist)[0u];
    raw = clamp(_e104, 0f, 1f);
    let _e106 = raw;
    let _e107 = raw;
    let _e111 = confidence;
    v = mix(1f, (_e106 * (0.35f + (0.65f * _e107))), _e111);
    let _e113 = (*tint);
    c = clamp(_e113, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e115 = c;
    let _e118 = v;
    let _e120 = c;
    let _e124 = v;
    let _e126 = c;
    let _e130 = v;
    bounce = (((((((((_e115 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e118) - (_e120 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e124) + (_e126 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e130);
    let _e132 = (*baked);
    light = dot(_e132, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e134 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e134)));
    let _e138 = weight;
    let _e140 = v;
    let _e142 = v;
    gain = (1f - (((0.72f * _e138) * _e140) * (1f - _e142)));
    let _e146 = gain;
    let _e147 = bounce;
    let _e148 = v;
    let _e151 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e147, vec3(_e148), vec3<f32>(1f, 1f, 1f)), vec3(_e151)) * _e146);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e86 = (*rgb);
    let _e89 = unnamed.worldLightParams[0u];
    boosted = (_e86 * _e89);
    let _e92 = boosted[0u];
    let _e94 = boosted[1u];
    let _e96 = boosted[2u];
    peak = max(_e92, max(_e94, _e96));
    let _e99 = peak;
    if (_e99 > 1f) {
        let _e101 = peak;
        let _e102 = boosted;
        boosted = (_e102 / vec3(_e101));
    }
    let _e105 = boosted;
    return _e105;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_1);
    (*c_1) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_1);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_1);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_1);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_2 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_2;
        param = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_2;
        param_1 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = c_2;
    return _e139;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var sampledColor1_: vec4<f32>;
    var param_6: u32;
    var param_7: vec2<f32>;
    var param_8: i32;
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
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;
    var param_12: f32;
    var fogAmount: f32;
    var phi_475_: bool;
    var phi_550_: bool;

    let _e108 = frag_color0In_1;
    param_2 = _e108.xyz;
    let _e110 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e112 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e110.x, _e110.y, _e110.z, _e112);
    param_3 = 0u;
    let _e117 = frag_tex_coord0_1;
    param_4 = _e117;
    param_5 = 0i;
    let _e118 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e118;
    param_6 = 1u;
    let _e119 = frag_tex_coord1_1;
    param_7 = _e119;
    param_8 = 1i;
    let _e120 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e120;
    let _e121 = sampledColor0_;
    let _e122 = frag_color0_;
    color0_ = (_e121 * _e122);
    if override_type_3_ {
        let _e124 = sampledColor1_;
        color1_ = _e124;
        let _e125 = color0_;
        let _e127 = color1_;
        let _e129 = (_e125.xyz + _e127.xyz);
        let _e131 = color0_[3u];
        let _e133 = color1_[3u];
        base = vec4<f32>(_e129.x, _e129.y, _e129.z, (_e131 * _e133));
    } else {
        if override_type_3_1 {
            let _e139 = sampledColor1_;
            let _e140 = frag_color0_;
            color1_1 = (_e139 * _e140);
            let _e142 = color0_;
            let _e144 = color1_1;
            let _e146 = (_e142.xyz + _e144.xyz);
            let _e148 = color0_[3u];
            let _e150 = color1_1[3u];
            base = vec4<f32>(_e146.x, _e146.y, _e146.z, (_e148 * _e150));
        } else {
            let _e156 = sampledColor1_;
            color1_2 = _e156;
            let _e157 = color0_;
            let _e159 = color1_2;
            let _e161 = (_e157.xyz * _e159.xyz);
            base[0u] = _e161.x;
            base[1u] = _e161.y;
            base[2u] = _e161.z;
            let _e169 = color0_[3u];
            let _e171 = color1_2[3u];
            base[3u] = (_e169 * _e171);
        }
    }
    phi_475_ = override_type_3_2;
    if override_type_3_2 {
        let _e175 = unnamed.worldLightParams;
        phi_475_ = any((_e175.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e180 = phi_475_;
    if _e180 {
        let _e183 = unnamed.worldLightParams[1u];
        wetness = clamp(_e183, 0f, 1f);
        let _e187 = unnamed.worldLightParams[2u];
        frost = clamp(_e187, 0f, 1f);
        let _e189 = base;
        luminance = dot(_e189.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e192 = wetness;
        let _e194 = base;
        let _e196 = (_e194.xyz * mix(1f, 0.82f, _e192));
        base[0u] = _e196.x;
        base[1u] = _e196.y;
        base[2u] = _e196.z;
        let _e203 = base;
        let _e205 = luminance;
        let _e207 = luminance;
        let _e209 = luminance;
        let _e211 = frost;
        let _e214 = mix(_e203.xyz, vec3<f32>((_e205 * 0.88f), (_e207 * 0.94f), _e209), vec3((_e211 * 0.55f)));
        base[0u] = _e214.x;
        base[1u] = _e214.y;
        base[2u] = _e214.z;
    }
    let _e223 = unnamed.materialFactors[0u];
    if (_e223 >= 0f) {
        let _e226 = unnamed.materialBaseColor;
        let _e227 = base;
        base = (_e227 * _e226);
    }
    let _e232 = unnamed.packed_indices[2i][3u];
    let _e234 = ((_e232 != 0u) && override_type_3_3);
    phi_550_ = _e234;
    if _e234 {
        let _e235 = textureDimensions(gtaoMap, 0i);
        phi_550_ = (vec2<i32>(_e235).x > 8i);
    }
    let _e240 = phi_550_;
    if _e240 {
        let _e241 = sampledColor0_;
        tint_1 = _e241.xyz;
        if override_type_3_4 {
            let _e243 = sampledColor1_;
            tint_1 = _e243.xyz;
        }
        let _e245 = sampledColor0_;
        baked_1 = _e245.xyz;
        if override_type_3_5 {
            let _e247 = sampledColor1_;
            baked_1 = _e247.xyz;
        }
        let _e249 = gl_FragCoord_1;
        let _e252 = textureLoad(gtaoMap, vec2<i32>(_e249.xy), 0i);
        let _e253 = tint_1;
        param_9 = _e253;
        let _e254 = baked_1;
        param_10 = _e254;
        param_11 = _e252.xy;
        let _e257 = gl_FragCoord_1[3u];
        param_12 = _e257;
        let _e258 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
        let _e259 = base;
        let _e261 = (_e259.xyz * _e258);
        base[0u] = _e261.x;
        base[1u] = _e261.y;
        base[2u] = _e261.z;
    }
    let _e268 = color0_;
    let _e271 = unnamed.emissionRadiance;
    let _e274 = base;
    let _e276 = (_e274.xyz + (_e268.xyz * _e271.xyz));
    base[0u] = _e276.x;
    base[1u] = _e276.y;
    base[2u] = _e276.z;
    let _e283 = wired_advanced_fog_enabled_u0028_();
    if _e283 {
        let _e284 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e284;
        let _e285 = base;
        let _e288 = unnamed.advancedFogColorDensity;
        let _e290 = fogAmount;
        let _e292 = mix(_e285.xyz, _e288.xyz, vec3(_e290));
        base[0u] = _e292.x;
        base[1u] = _e292.y;
        base[2u] = _e292.z;
    }
    if override_type_3_6 {
        let _e300 = base[3u];
        if (_e300 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e302 = base;
            let _e304 = base;
            if (dot(_e302.xyz, _e304.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e308 = base;
    out_color = _e308;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
