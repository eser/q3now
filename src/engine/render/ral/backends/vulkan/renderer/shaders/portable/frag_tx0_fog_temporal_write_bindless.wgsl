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

@id(0) override alpha_test_func: i32 = 0i;
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_5_3: bool = (alpha_test_func == 1i);
override override_type_5_4: bool = (alpha_test_func == 2i);
override override_type_5_5: bool = (alpha_test_func == 3i);
override override_type_5_6: bool = (lightmap_slot != 0i);
override override_type_5_7: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_5_8: bool = (acff == 1i);
override override_type_5_9: bool = (acff == 2i);
override override_type_5_10: bool = (acff == 3i);
override override_type_5_11: bool = (acff == 1i);
override override_type_5_12: bool = (acff == 2i);
override override_type_5_13: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_14: bool = (discard_mode == 1i);
override override_type_5_15: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_143_: bool;

    let _e159 = (*value);
    let _e160 = (*value);
    let _e162 = all((_e159 == _e160));
    phi_143_ = _e162;
    if _e162 {
        let _e163 = (*value);
        phi_143_ = all((abs(_e163) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e168 = phi_143_;
    return _e168;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_128_: bool;

    let _e159 = (*value_1);
    let _e160 = (*value_1);
    let _e162 = all((_e159 == _e160));
    phi_128_ = _e162;
    if _e162 {
        let _e163 = (*value_1);
        phi_128_ = all((abs(_e163) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e168 = phi_128_;
    return _e168;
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
    var phi_166_: bool;
    var phi_175_: bool;
    var phi_184_: bool;
    var phi_191_: bool;
    var phi_220_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e170 = temporalOutcome_1;
    let _e171 = (_e170 != 1u);
    phi_166_ = _e171;
    if !(_e171) {
        let _e173 = temporalCurrentClip_1;
        param = _e173;
        let _e174 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_166_ = !(_e174);
    }
    let _e177 = phi_166_;
    phi_175_ = _e177;
    if !(_e177) {
        let _e179 = temporalPreviousClip_1;
        param_1 = _e179;
        let _e180 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_175_ = !(_e180);
    }
    let _e183 = phi_175_;
    phi_184_ = _e183;
    if !(_e183) {
        let _e186 = temporalCurrentClip_1[3u];
        phi_184_ = (_e186 <= 0.000001f);
    }
    let _e189 = phi_184_;
    phi_191_ = _e189;
    if !(_e189) {
        let _e192 = temporalPreviousClip_1[3u];
        phi_191_ = (_e192 <= 0.000001f);
    }
    let _e195 = phi_191_;
    if _e195 {
        return;
    }
    let _e196 = temporalCurrentClip_1;
    let _e199 = temporalCurrentClip_1[3u];
    currentNdc = (_e196.xy / vec2(_e199));
    let _e202 = temporalPreviousClip_1;
    let _e205 = temporalPreviousClip_1[3u];
    previousNdc = (_e202.xy / vec2(_e205));
    let _e208 = currentNdc;
    param_2 = _e208;
    let _e209 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e210 = !(_e209);
    phi_220_ = _e210;
    if !(_e210) {
        let _e212 = previousNdc;
        param_3 = _e212;
        let _e213 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_220_ = !(_e213);
    }
    let _e216 = phi_220_;
    if _e216 {
        return;
    }
    let _e217 = currentNdc;
    currentUv = ((_e217 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e220 = previousNdc;
    previousUv = ((_e220 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e223 = currentUv;
    let _e224 = previousUv;
    velocity = (_e223 - _e224);
    let _e226 = velocity;
    param_4 = _e226;
    let _e227 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e227) {
        return;
    }
    let _e229 = velocity;
    out_temporal_velocity = _e229;
    let _e230 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e230, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_5_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e163 = (*alpha);
        let _e166 = span;
        return clamp((abs((_e163 - alpha_test_value)) / _e166), 0f, 1f);
    } else {
        if override_type_5_1 {
            let _e169 = (*alpha);
            return clamp(((alpha_test_value - _e169) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_5_2 {
                let _e174 = (*alpha);
                return clamp(((_e174 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e161 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e161 + 0.5f));
    let _e166 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e168 = fogType;
    let _e171 = fogType;
    return (((_e166 > 0.5f) && (_e168 >= 1i)) && (_e171 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e161 = wired_advanced_fog_enabled_u0028_();
    if !(_e161) {
        return 0f;
    }
    let _e164 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e164, 0.000001f));
    let _e169 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e169 + 0.5f));
    let _e172 = fogType_1;
    if (_e172 == 1i) {
        let _e176 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e176 <= 0f) {
            return 0f;
        }
        let _e178 = viewDepth;
        let _e181 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e178 / _e181), 0f, 1f);
    }
    let _e186 = unnamed.advancedFogColorDensity[3u];
    let _e188 = viewDepth;
    opticalDepth = (max(_e186, 0f) * _e188);
    let _e190 = fogType_1;
    if (_e190 == 2i) {
        let _e192 = opticalDepth;
        return clamp((1f - exp(-(_e192))), 0f, 1f);
    }
    let _e197 = opticalDepth;
    let _e198 = opticalDepth;
    return clamp((1f - exp(-((_e197 * _e198)))), 0f, 1f);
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

    let _e171 = (*hist)[1u];
    let _e172 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e171 * _e172) - 1f))));
    let _e179 = (*hist)[0u];
    raw = clamp(_e179, 0f, 1f);
    let _e181 = raw;
    let _e182 = raw;
    let _e186 = confidence;
    v = mix(1f, (_e181 * (0.35f + (0.65f * _e182))), _e186);
    let _e188 = (*tint);
    c = clamp(_e188, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e190 = c;
    let _e193 = v;
    let _e195 = c;
    let _e199 = v;
    let _e201 = c;
    let _e205 = v;
    bounce = (((((((((_e190 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e193) - (_e195 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e199) + (_e201 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e205);
    let _e207 = (*baked);
    light = dot(_e207, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e209 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e209)));
    let _e213 = weight;
    let _e215 = v;
    let _e217 = v;
    gain = (1f - (((0.72f * _e213) * _e215) * (1f - _e217)));
    let _e221 = gain;
    let _e222 = bounce;
    let _e223 = v;
    let _e226 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e222, vec3(_e223), vec3<f32>(1f, 1f, 1f)), vec3(_e226)) * _e221);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e166 = (*position);
    let _e167 = (*anchor);
    delta = (_e166 - _e167.xyz);
    let _e170 = (*axis);
    let _e171 = (*normal);
    facing = max(dot(_e170, _e171), 0f);
    let _e174 = facing;
    let _e175 = delta;
    let _e176 = delta;
    let _e179 = (*anchor)[3u];
    w = (_e174 / (1f + (dot(_e175, _e176) * _e179)));
    let _e183 = (*irradiance);
    let _e188 = w;
    let _e189 = w;
    return (vec4<f32>(_e183.x, _e183.y, _e183.z, 1f) * (_e188 * _e189));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e161 = (*rgb);
    let _e164 = unnamed.worldLightParams[0u];
    boosted = (_e161 * _e164);
    let _e167 = boosted[0u];
    let _e169 = boosted[1u];
    let _e171 = boosted[2u];
    peak = max(_e167, max(_e169, _e171));
    let _e174 = peak;
    if (_e174 > 1f) {
        let _e176 = peak;
        let _e177 = boosted;
        boosted = (_e177 / vec3(_e176));
    }
    let _e180 = boosted;
    return _e180;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e162 = (*c_1);
    (*c_1) = max(_e162, vec3<f32>(0f, 0f, 0f));
    let _e164 = (*c_1);
    cutoff = (_e164 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e166 = (*c_1);
    lo = (_e166 / vec3(12.92f));
    let _e169 = (*c_1);
    hi = pow(((_e169 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e174 = hi;
    let _e175 = lo;
    let _e176 = cutoff;
    return mix(_e174, _e175, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e176));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e164 = (*role);
    let _e166 = (*role);
    let _e171 = unnamed.packed_indices[(_e164 / 4u)][(_e166 % 4u)];
    let _e174 = (*role);
    let _e176 = (*role);
    let _e181 = unnamed.packed_indices[(_e174 / 4u)][(_e176 % 4u)];
    let _e186 = (*uv);
    let _e187 = textureSample(wired_bindless_images[(_e171 & 4095u)], wired_bindless_samplers[((_e181 >> bitcast<u32>(12i)) & 255u)], _e186);
    c_2 = _e187;
    let _e188 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e188))) == 0i) {
        let _e193 = c_2;
        param_5 = _e193.xyz;
        let _e195 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e195.x;
        c_2[1u] = _e195.y;
        c_2[2u] = _e195.z;
    }
    let _e202 = (*slot);
    if (lightmap_slot == (_e202 + 1i)) {
        let _e205 = c_2;
        param_6 = _e205.xyz;
        let _e207 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e207.x;
        c_2[1u] = _e207.y;
        c_2[2u] = _e207.z;
    }
    let _e214 = c_2;
    return _e214;
}

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo_1: vec3<f32>;
    var hi_1: vec3<f32>;
    var inv: vec3<f32>;
    var a: vec3<f32>;
    var b: vec3<f32>;
    var nearT: vec3<f32>;
    var farT: vec3<f32>;
    var enter: f32;
    var leave: f32;
    var scale: vec4<f32>;
    var p: vec4<f32>;
    var q: vec4<f32>;
    var extent: vec3<f32>;
    var lightA: vec3<f32>;
    var lightB: vec3<f32>;
    var edge: f32;
    var distanceToSurface: f32;
    var direction: vec3<f32>;
    var strideT: f32;
    var stepStops: f32;
    var transmission: f32;
    var scatter: f32;
    var shaft: f32;
    var gridLo: vec3<f32>;
    var gridHi: vec3<f32>;
    var gridScale: vec3<f32>;
    var i: i32;
    var pos: vec3<f32>;
    var height: f32;
    var fold: f32;
    var strata: f32;
    var layer: f32;
    var density: f32;
    var nextT: f32;
    var da: vec3<f32>;
    var db: vec3<f32>;
    var fallA: f32;
    var fallB: f32;
    var direct: f32;
    var source: f32;
    var toLamp: vec3<f32>;
    var d2_: f32;
    var uv_1: vec3<f32>;
    var cell: vec3<f32>;
    var w_1: vec3<f32>;
    var x: i32;
    var a0_: f32;
    var local: f32;
    var a1_: f32;
    var local_1: f32;
    var packedBits: vec4<f32>;
    var bits: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial: f32;
    var mu: f32;
    var denom: f32;
    var phase: f32;
    var phi_879_: bool;

    let _e226 = (*lower);
    lo_1 = _e226.xyz;
    let _e228 = (*upper);
    hi_1 = _e228.xyz;
    let _e230 = (*ray);
    let _e233 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e230)) / max(abs(_e233), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e237 = lo_1;
    let _e238 = (*eye);
    let _e240 = inv;
    a = ((_e237 - _e238) * _e240);
    let _e242 = hi_1;
    let _e243 = (*eye);
    let _e245 = inv;
    b = ((_e242 - _e243) * _e245);
    let _e247 = a;
    let _e248 = b;
    nearT = min(_e247, _e248);
    let _e250 = a;
    let _e251 = b;
    farT = max(_e250, _e251);
    let _e254 = nearT[0u];
    let _e256 = nearT[1u];
    let _e258 = nearT[2u];
    enter = max(0f, max(_e254, max(_e256, _e258)));
    let _e263 = farT[0u];
    let _e265 = farT[1u];
    let _e267 = farT[2u];
    leave = min(1f, min(_e263, min(_e265, _e267)));
    let _e271 = leave;
    let _e272 = enter;
    if (_e271 <= _e272) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e275 = (*lower)[3u];
    let _e277 = scale;
    p = floor((vec4(_e275) / _e277));
    let _e281 = (*upper)[3u];
    let _e283 = scale;
    q = floor((vec4(_e281) / _e283));
    let _e286 = p;
    let _e287 = p;
    p = ((_e286 - (floor((_e287 / vec4(64f))) * 64f)) / vec4(63f));
    let _e295 = q;
    let _e296 = q;
    q = ((_e295 - (floor((_e296 / vec4(64f))) * 64f)) / vec4(63f));
    let _e304 = hi_1;
    let _e305 = lo_1;
    extent = ((_e304 - _e305) + vec3<f32>(0f, 0f, 128f));
    let _e308 = lo_1;
    let _e309 = p;
    let _e311 = extent;
    lightA = (_e308 + (_e309.xyz * _e311));
    let _e314 = lo_1;
    let _e315 = q;
    let _e317 = extent;
    lightB = (_e314 + (_e315.xyz * _e317));
    let _e321 = hi_1[2u];
    let _e323 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e321 - _e323) * 0.4f)));
    let _e328 = (*ray);
    distanceToSurface = max(length(_e328), 0.0001f);
    let _e331 = (*ray);
    let _e332 = distanceToSurface;
    direction = (_e331 / vec3(_e332));
    let _e335 = leave;
    let _e336 = enter;
    strideT = ((_e335 - _e336) * 0.25f);
    let _e339 = distanceToSurface;
    let _e340 = strideT;
    let _e342 = (*extinction);
    stepStops = ((_e339 * _e340) * _e342);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e344 = lo_1;
    let _e345 = (*lamp);
    let _e348 = (*lamp)[3u];
    gridLo = max(_e344, (_e345.xyz - vec3(_e348)));
    let _e352 = hi_1;
    let _e353 = (*lamp);
    let _e356 = (*lamp)[3u];
    gridHi = min(_e352, (_e353.xyz + vec3(_e356)));
    let _e360 = gridHi;
    let _e361 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e360 - _e361), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e365 = i;
        if (_e365 < 4i) {
            let _e367 = (*eye);
            let _e368 = (*ray);
            let _e369 = enter;
            let _e370 = i;
            let _e373 = strideT;
            pos = (_e367 + (_e368 * (_e369 + ((f32(_e370) + 0.5f) * _e373))));
            let _e379 = hi_1[2u];
            let _e381 = pos[2u];
            height = max((_e379 - _e381), 0f);
            let _e384 = pos;
            fold = sin(dot(_e384, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e387 = fold;
            let _e388 = pos;
            let _e390 = fold;
            strata = (_e387 * sin((dot(_e388, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e390)));
            let _e394 = height;
            let _e395 = strata;
            layer = max(0f, (_e394 * (1f + (0.32f * _e395))));
            let _e400 = edge;
            let _e401 = layer;
            let _e403 = height;
            let _e409 = strata;
            density = ((smoothstep(0f, _e400, _e401) * (0.78f + (0.42f * min((_e403 / 64f), 1f)))) * (1f + (0.22f * _e409)));
            let _e413 = transmission;
            let _e414 = stepStops;
            let _e416 = density;
            nextT = (_e413 * exp2((-(_e414) * _e416)));
            let _e420 = lightA;
            let _e421 = pos;
            da = (_e420 - _e421);
            let _e423 = lightB;
            let _e424 = pos;
            db = (_e423 - _e424);
            let _e426 = da;
            let _e427 = da;
            fallA = (16384f / (16384f + dot(_e426, _e427)));
            let _e431 = db;
            let _e432 = db;
            fallB = (16384f / (16384f + dot(_e431, _e432)));
            let _e437 = p[3u];
            let _e438 = fallA;
            let _e440 = direction;
            let _e441 = da;
            let _e444 = fallA;
            let _e451 = q[3u];
            let _e452 = fallB;
            let _e454 = direction;
            let _e455 = db;
            let _e458 = fallB;
            direct = (((_e437 * _e438) * (1f + (((0.65f * dot(_e440, _e441)) * sqrt(_e444)) / 128f))) + ((_e451 * _e452) * (1f + (((0.65f * dot(_e454, _e455)) * sqrt(_e458)) / 128f))));
            let _e466 = p[3u];
            let _e468 = q[3u];
            let _e472 = direct;
            source = ((1f - (0.12f * max(_e466, _e468))) + (1.1f * _e472));
            let _e475 = transmission;
            let _e476 = nextT;
            let _e478 = source;
            let _e480 = scatter;
            scatter = (_e480 + ((_e475 - _e476) * _e478));
            let _e482 = (*lamp);
            let _e484 = pos;
            toLamp = (_e482.xyz - _e484);
            let _e486 = toLamp;
            let _e487 = toLamp;
            d2_ = dot(_e486, _e487);
            let _e490 = (*lamp)[3u];
            let _e491 = (_e490 > 0f);
            phi_879_ = _e491;
            if _e491 {
                let _e492 = d2_;
                let _e494 = (*lamp)[3u];
                let _e496 = (*lamp)[3u];
                phi_879_ = (_e492 < (_e494 * _e496));
            }
            let _e500 = phi_879_;
            if _e500 {
                let _e501 = pos;
                let _e502 = gridLo;
                let _e504 = gridScale;
                uv_1 = clamp((((_e501 - _e502) * _e504) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e508 = uv_1;
                cell = min(floor(_e508), vec3<f32>(6f, 6f, 1f));
                let _e511 = uv_1;
                let _e512 = cell;
                w_1 = (_e511 - _e512);
                let _e515 = cell[0u];
                x = i32(_e515);
                let _e517 = x;
                if (_e517 < 4i) {
                    let _e519 = x;
                    let _e522 = (*maskA)[(_e519 & 3i)];
                    local = _e522;
                } else {
                    let _e523 = x;
                    let _e526 = (*maskB)[(_e523 & 3i)];
                    local = _e526;
                }
                let _e527 = local;
                a0_ = _e527;
                let _e528 = x;
                if (_e528 < 3i) {
                    let _e530 = x;
                    let _e534 = (*maskA)[((_e530 + 1i) & 3i)];
                    local_1 = _e534;
                } else {
                    let _e535 = x;
                    let _e539 = (*maskB)[((_e535 + 1i) & 3i)];
                    local_1 = _e539;
                }
                let _e540 = local_1;
                a1_ = _e540;
                let _e541 = a0_;
                let _e542 = a1_;
                let _e543 = a0_;
                let _e544 = a1_;
                let _e547 = cell[1u];
                let _e550 = cell[2u];
                packedBits = ((vec4<f32>(_e541, _e542, _e543, _e544) * exp2((-(_e547) - (8f * _e550)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e556 = packedBits;
                bits = floor(_e556);
                let _e558 = bits;
                shifted = floor((_e558 * 0.5f));
                let _e561 = bits;
                let _e562 = shifted;
                let _e565 = shifted;
                let _e566 = shifted;
                let _e572 = w_1[1u];
                vis = mix((_e561 - (_e562 * 2f)), (_e565 - (floor((_e566 * 0.5f)) * 2f)), vec4(_e572));
                let _e575 = vis;
                let _e577 = vis;
                let _e580 = w_1[0u];
                slices = mix(_e575.xz, _e577.yw, vec2(_e580));
                let _e584 = slices[0u];
                let _e586 = slices[1u];
                let _e588 = w_1[2u];
                visibility = mix(_e584, _e586, _e588);
                let _e590 = d2_;
                let _e592 = (*lamp)[3u];
                let _e594 = (*lamp)[3u];
                radial = (1f - (_e590 / (_e592 * _e594)));
                let _e598 = direction;
                let _e599 = toLamp;
                let _e601 = d2_;
                mu = (dot(_e598, _e599) / sqrt((_e601 + 64f)));
                let _e605 = mu;
                denom = (1.2025f - (0.9f * _e605));
                let _e608 = denom;
                let _e609 = denom;
                phase = (0.7975f / (_e608 * sqrt(_e609)));
                let _e613 = transmission;
                let _e614 = nextT;
                let _e616 = visibility;
                let _e618 = radial;
                let _e620 = radial;
                let _e622 = phase;
                let _e624 = shaft;
                shaft = (_e624 + (((((_e613 - _e614) * _e616) * _e618) * _e620) * _e622));
            }
            let _e626 = nextT;
            transmission = _e626;
            continue;
        } else {
            break;
        }
        continuing {
            let _e627 = i;
            i = (_e627 + 1i);
        }
    }
    let _e629 = transmission;
    let _e630 = scatter;
    let _e631 = shaft;
    return vec3<f32>(_e629, _e630, _e631);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec4<f32>;
    var param_10: vec4<f32>;
    var param_11: f32;
    var param_12: vec4<f32>;
    var param_13: vec4<f32>;
    var param_14: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i_1: i32;
    var param_19: vec4<f32>;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_24: vec3<f32>;
    var param_25: vec3<f32>;
    var param_26: vec2<f32>;
    var param_27: f32;
    var fogAmount: f32;
    var param_28: f32;
    var param_29: f32;
    var param_30: vec4<f32>;
    var phi_1421_: bool;
    var phi_1495_: bool;

    let _e202 = unnamed.fogEyeT[3u];
    if (_e202 > 0f) {
        let _e204 = fog_tex_coord_1;
        let _e206 = unnamed.fogEyeT;
        let _e210 = unnamed.fogEyeT;
        param_7 = _e210.xyz;
        param_8 = (_e204 - _e206.xyz);
        let _e213 = unnamed.fogDistanceVector;
        param_9 = _e213;
        let _e215 = unnamed.fogDepthVector;
        param_10 = _e215;
        let _e218 = unnamed.fogEyeT[3u];
        param_11 = _e218;
        let _e220 = unnamed.fogLamp;
        param_12 = _e220;
        let _e222 = unnamed.fogMaskA;
        param_13 = _e222;
        let _e224 = unnamed.fogMaskB;
        param_14 = _e224;
        let _e225 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e225;
        let _e227 = transfer[0u];
        opacity = (1f - _e227);
        let _e230 = unnamed.fogColor;
        let _e233 = transfer[1u];
        let _e236 = unnamed.fogRgb;
        let _e239 = transfer[2u];
        let _e242 = opacity;
        let _e245 = (((_e230.xyz * _e233) + (_e236.xyz * _e239)) / vec3(max(_e242, 0.000001f)));
        let _e246 = opacity;
        let _e249 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e245.x, _e245.y, _e245.z, (_e246 * _e249));
    } else {
        let _e258 = unnamed.packed_indices[0i][3u];
        let _e264 = unnamed.packed_indices[0i][3u];
        let _e269 = fog_tex_coord_1;
        let _e271 = textureSample(wired_bindless_images[(_e258 & 4095u)], wired_bindless_samplers[((_e264 >> bitcast<u32>(12i)) & 255u)], _e269.xy);
        let _e273 = unnamed.fogColor;
        fog = (_e271 * _e273);
    }
    let _e275 = frag_color0In_1;
    param_15 = _e275.xyz;
    let _e277 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e279 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e277.x, _e277.y, _e277.z, _e279);
    param_16 = 0u;
    let _e284 = frag_tex_coord0_1;
    param_17 = _e284;
    param_18 = 0i;
    let _e285 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e285;
    let _e286 = sampledColor0_;
    let _e287 = frag_color0_;
    color0_ = (_e286 * _e287);
    let _e291 = unnamed.emissionRadiance[3u];
    if (_e291 == 1f) {
        let _e295 = unnamed._pad_to_fog_light[13i];
        let _e296 = _e295.xyz;
        let _e299 = unnamed._pad_to_fog_light[14i];
        let _e300 = _e299.xyz;
        let _e303 = unnamed._pad_to_fog_light[15i];
        let _e304 = _e303.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e296.x, _e296.y, _e296.z), vec3<f32>(_e300.x, _e300.y, _e300.z), vec3<f32>(_e304.x, _e304.y, _e304.z));
        let _e318 = basis;
        let _e319 = modelPosition_1;
        position_1 = (_e318 * _e319);
        let _e321 = position_1;
        let _e322 = dpdx(_e321);
        let _e323 = position_1;
        let _e324 = dpdy(_e323);
        n = cross(_e322, _e324);
        let _e326 = n;
        let _e327 = n;
        let _e331 = n;
        n = (_e331 * inverseSqrt(max(dot(_e326, _e327), 0.00000000000000000001f)));
        let _e333 = n;
        let _e336 = unnamed._pad_to_fog_light[16i];
        let _e338 = position_1;
        if (dot(_e333, (_e336.xyz - _e338)) < 0f) {
            let _e342 = n;
            n = -(_e342);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e344 = i_1;
            if (_e344 < 13i) {
                let _e346 = i_1;
                let _e350 = unnamed._pad_to_fog_light[_e346][3u];
                if (_e350 <= 0f) {
                    break;
                }
                let _e352 = i_1;
                let _e353 = i_1;
                let _e355 = i_1;
                let _e359 = unnamed._pad_to_fog_light[_e352];
                param_19 = _e359;
                let _e362 = unnamed._pad_to_fog_light[(_e353 + 1i)];
                param_20 = _e362.xyz;
                let _e366 = unnamed._pad_to_fog_light[(_e355 + 2i)];
                param_21 = _e366.xyz;
                let _e368 = position_1;
                param_22 = _e368;
                let _e369 = n;
                param_23 = _e369;
                let _e370 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_19), (&param_20), (&param_21), (&param_22), (&param_23));
                let _e371 = gi;
                gi = (_e371 + _e370);
                continue;
            } else {
                break;
            }
            continuing {
                let _e373 = i_1;
                i_1 = (_e373 + 3i);
            }
        }
        let _e375 = sampledColor0_;
        let _e377 = gi;
        let _e381 = gi[3u];
        let _e385 = color0_;
        let _e387 = (_e385.xyz + ((_e375.xyz * _e377.xyz) / vec3(max(1f, _e381))));
        color0_[0u] = _e387.x;
        color0_[1u] = _e387.y;
        color0_[2u] = _e387.z;
    }
    let _e394 = color0_;
    base = _e394;
    if override_type_5_3 {
        let _e396 = color0_[3u];
        if (_e396 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_4 {
            let _e399 = color0_[3u];
            if (_e399 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_5 {
                let _e402 = color0_[3u];
                if (_e402 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e404 = color0_;
    base = _e404;
    phi_1421_ = override_type_5_6;
    if override_type_5_6 {
        let _e406 = unnamed.worldLightParams;
        phi_1421_ = any((_e406.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e411 = phi_1421_;
    if _e411 {
        let _e414 = unnamed.worldLightParams[1u];
        wetness = clamp(_e414, 0f, 1f);
        let _e418 = unnamed.worldLightParams[2u];
        frost = clamp(_e418, 0f, 1f);
        let _e420 = base;
        luminance = dot(_e420.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e423 = wetness;
        let _e425 = base;
        let _e427 = (_e425.xyz * mix(1f, 0.82f, _e423));
        base[0u] = _e427.x;
        base[1u] = _e427.y;
        base[2u] = _e427.z;
        let _e434 = base;
        let _e436 = luminance;
        let _e438 = luminance;
        let _e440 = luminance;
        let _e442 = frost;
        let _e445 = mix(_e434.xyz, vec3<f32>((_e436 * 0.88f), (_e438 * 0.94f), _e440), vec3((_e442 * 0.55f)));
        base[0u] = _e445.x;
        base[1u] = _e445.y;
        base[2u] = _e445.z;
    }
    let _e454 = unnamed.materialFactors[0u];
    if (_e454 >= 0f) {
        let _e457 = unnamed.materialBaseColor;
        let _e458 = base;
        base = (_e458 * _e457);
    }
    let _e463 = unnamed.packed_indices[2i][3u];
    let _e465 = ((_e463 != 0u) && override_type_5_7);
    phi_1495_ = _e465;
    if _e465 {
        let _e466 = textureDimensions(gtaoMap, 0i);
        phi_1495_ = (vec2<i32>(_e466).x > 8i);
    }
    let _e471 = phi_1495_;
    if _e471 {
        let _e472 = sampledColor0_;
        tint_1 = _e472.xyz;
        let _e474 = sampledColor0_;
        baked_1 = _e474.xyz;
        let _e476 = gl_FragCoord_1;
        let _e479 = textureLoad(gtaoMap, vec2<i32>(_e476.xy), 0i);
        let _e480 = tint_1;
        param_24 = _e480;
        let _e481 = baked_1;
        param_25 = _e481;
        param_26 = _e479.xy;
        let _e484 = gl_FragCoord_1[3u];
        param_27 = _e484;
        let _e485 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_24), (&param_25), (&param_26), (&param_27));
        let _e486 = base;
        let _e488 = (_e486.xyz * _e485);
        base[0u] = _e488.x;
        base[1u] = _e488.y;
        base[2u] = _e488.z;
    }
    let _e495 = color0_;
    let _e498 = unnamed.emissionRadiance;
    let _e501 = base;
    let _e503 = (_e501.xyz + (_e495.xyz * _e498.xyz));
    base[0u] = _e503.x;
    base[1u] = _e503.y;
    base[2u] = _e503.z;
    let _e510 = wired_advanced_fog_enabled_u0028_();
    if _e510 {
        let _e511 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e511;
        if override_type_5_8 {
            let _e512 = fogAmount;
            let _e514 = base;
            let _e516 = (_e514.xyz * (1f - _e512));
            base[0u] = _e516.x;
            base[1u] = _e516.y;
            base[2u] = _e516.z;
        } else {
            if override_type_5_9 {
                let _e523 = fogAmount;
                let _e525 = base;
                base = (_e525 * (1f - _e523));
            } else {
                if override_type_5_10 {
                    let _e527 = fogAmount;
                    let _e530 = base[3u];
                    base[3u] = (_e530 * (1f - _e527));
                } else {
                    let _e533 = base;
                    let _e536 = unnamed.advancedFogColorDensity;
                    let _e538 = fogAmount;
                    let _e540 = mix(_e533.xyz, _e536.xyz, vec3(_e538));
                    base[0u] = _e540.x;
                    base[1u] = _e540.y;
                    base[2u] = _e540.z;
                }
            }
        }
    } else {
        if override_type_5_11 {
            let _e547 = base;
            let _e550 = fog[3u];
            let _e552 = (_e547.xyz * (1f - _e550));
            base[0u] = _e552.x;
            base[1u] = _e552.y;
            base[2u] = _e552.z;
        } else {
            if override_type_5_12 {
                let _e559 = base;
                let _e561 = fog[3u];
                base = (_e559 * (1f - _e561));
            } else {
                if override_type_5_13 {
                    let _e565 = base[3u];
                    let _e567 = fog[3u];
                    base[3u] = (_e565 * (1f - _e567));
                } else {
                    let _e571 = base;
                    let _e572 = fog;
                    let _e574 = fog[3u];
                    base = mix(_e571, _e572, vec4(_e574));
                }
            }
        }
    }
    if override_type_5_14 {
        let _e578 = base[3u];
        if (_e578 == 0f) {
            discard;
        }
    } else {
        if override_type_5_15 {
            let _e580 = base;
            let _e582 = base;
            if (dot(_e580.xyz, _e582.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e586 = base;
    out_color = _e586;
    let _e588 = color0_[3u];
    param_28 = _e588;
    let _e589 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_28));
    param_29 = _e589;
    let _e590 = base;
    param_30 = _e590;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_29), (&param_30));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
