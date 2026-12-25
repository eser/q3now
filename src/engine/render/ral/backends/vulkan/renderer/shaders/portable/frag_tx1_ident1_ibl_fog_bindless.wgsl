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
override override_type_3_: bool = (lightmap_slot == 1i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_1: bool = (tex_mode == 1i);
override override_type_3_2: bool = (tex_mode == 2i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot != 0i);
override override_type_3_5: bool = (lightmap_slot == 1i);
override override_type_3_6: bool = (lightmap_slot == 2i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_7: bool = (ibl_enabled != 0i);
override override_type_3_8: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_15: bool = (discard_mode == 1i);
override override_type_3_16: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> ibl_N_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> ibl_V_1: vec3<f32>;
@group(2) @binding(6)
var previousRadianceCube: texture_cube<f32>;
@group(2) @binding(38)
var previousRadianceCube_sampler: sampler;
@group(2) @binding(3)
var radianceCube: texture_cube<f32>;
@group(2) @binding(35)
var radianceCube_sampler: sampler;
@group(2) @binding(1)
var brdfLut: texture_2d<f32>;
@group(2) @binding(33)
var brdfLut_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e162 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e162 + 0.5f));
    let _e167 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e169 = fogType;
    let _e172 = fogType;
    return (((_e167 > 0.5f) && (_e169 >= 1i)) && (_e172 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e162 = wired_advanced_fog_enabled_u0028_();
    if !(_e162) {
        return 0f;
    }
    let _e165 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e165, 0.000001f));
    let _e170 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e170 + 0.5f));
    let _e173 = fogType_1;
    if (_e173 == 1i) {
        let _e177 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e177 <= 0f) {
            return 0f;
        }
        let _e179 = viewDepth;
        let _e182 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e179 / _e182), 0f, 1f);
    }
    let _e187 = unnamed.advancedFogColorDensity[3u];
    let _e189 = viewDepth;
    opticalDepth = (max(_e187, 0f) * _e189);
    let _e191 = fogType_1;
    if (_e191 == 2i) {
        let _e193 = opticalDepth;
        return clamp((1f - exp(-(_e193))), 0f, 1f);
    }
    let _e198 = opticalDepth;
    let _e199 = opticalDepth;
    return clamp((1f - exp(-((_e198 * _e199)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e165 = (*cosTheta);
    t = (1f - _e165);
    let _e167 = t;
    let _e168 = t;
    t2_ = (_e167 * _e168);
    let _e170 = (*roughness);
    let _e173 = (*F0_);
    Fmax = max(vec3((1f - _e170)), _e173);
    let _e175 = (*F0_);
    let _e176 = Fmax;
    let _e177 = (*F0_);
    let _e179 = t2_;
    let _e180 = t2_;
    let _e182 = t;
    return (_e175 + ((_e176 - _e177) * ((_e179 * _e180) * _e182)));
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

    let _e172 = (*hist)[1u];
    let _e173 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e172 * _e173) - 1f))));
    let _e180 = (*hist)[0u];
    raw = clamp(_e180, 0f, 1f);
    let _e182 = raw;
    let _e183 = raw;
    let _e187 = confidence;
    v = mix(1f, (_e182 * (0.35f + (0.65f * _e183))), _e187);
    let _e189 = (*tint);
    c = clamp(_e189, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e191 = c;
    let _e194 = v;
    let _e196 = c;
    let _e200 = v;
    let _e202 = c;
    let _e206 = v;
    bounce = (((((((((_e191 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e194) - (_e196 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e200) + (_e202 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e206);
    let _e208 = (*baked);
    light = dot(_e208, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e210 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e210)));
    let _e214 = weight;
    let _e216 = v;
    let _e218 = v;
    gain = (1f - (((0.72f * _e214) * _e216) * (1f - _e218)));
    let _e222 = gain;
    let _e223 = bounce;
    let _e224 = v;
    let _e227 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e223, vec3(_e224), vec3<f32>(1f, 1f, 1f)), vec3(_e227)) * _e222);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e162 = (*rgb);
    let _e165 = unnamed.worldLightParams[0u];
    boosted = (_e162 * _e165);
    let _e168 = boosted[0u];
    let _e170 = boosted[1u];
    let _e172 = boosted[2u];
    peak = max(_e168, max(_e170, _e172));
    let _e175 = peak;
    if (_e175 > 1f) {
        let _e177 = peak;
        let _e178 = boosted;
        boosted = (_e178 / vec3(_e177));
    }
    let _e181 = boosted;
    return _e181;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e163 = (*c_1);
    (*c_1) = max(_e163, vec3<f32>(0f, 0f, 0f));
    let _e165 = (*c_1);
    cutoff = (_e165 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e167 = (*c_1);
    lo = (_e167 / vec3(12.92f));
    let _e170 = (*c_1);
    hi = pow(((_e170 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e175 = hi;
    let _e176 = lo;
    let _e177 = cutoff;
    return mix(_e175, _e176, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e177));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e165 = (*role);
    let _e167 = (*role);
    let _e172 = unnamed.packed_indices[(_e165 / 4u)][(_e167 % 4u)];
    let _e175 = (*role);
    let _e177 = (*role);
    let _e182 = unnamed.packed_indices[(_e175 / 4u)][(_e177 % 4u)];
    let _e187 = (*uv);
    let _e188 = textureSample(wired_bindless_images[(_e172 & 4095u)], wired_bindless_samplers[((_e182 >> bitcast<u32>(12i)) & 255u)], _e187);
    c_2 = _e188;
    let _e189 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e189))) == 0i) {
        let _e194 = c_2;
        param = _e194.xyz;
        let _e196 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e196.x;
        c_2[1u] = _e196.y;
        c_2[2u] = _e196.z;
    }
    let _e203 = (*slot);
    if (lightmap_slot == (_e203 + 1i)) {
        let _e206 = c_2;
        param_1 = _e206.xyz;
        let _e208 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e208.x;
        c_2[1u] = _e208.y;
        c_2[2u] = _e208.z;
    }
    let _e215 = c_2;
    return _e215;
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
    var w: vec3<f32>;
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
    var phi_687_: bool;

    let _e227 = (*lower);
    lo_1 = _e227.xyz;
    let _e229 = (*upper);
    hi_1 = _e229.xyz;
    let _e231 = (*ray);
    let _e234 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e231)) / max(abs(_e234), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e238 = lo_1;
    let _e239 = (*eye);
    let _e241 = inv;
    a = ((_e238 - _e239) * _e241);
    let _e243 = hi_1;
    let _e244 = (*eye);
    let _e246 = inv;
    b = ((_e243 - _e244) * _e246);
    let _e248 = a;
    let _e249 = b;
    nearT = min(_e248, _e249);
    let _e251 = a;
    let _e252 = b;
    farT = max(_e251, _e252);
    let _e255 = nearT[0u];
    let _e257 = nearT[1u];
    let _e259 = nearT[2u];
    enter = max(0f, max(_e255, max(_e257, _e259)));
    let _e264 = farT[0u];
    let _e266 = farT[1u];
    let _e268 = farT[2u];
    leave = min(1f, min(_e264, min(_e266, _e268)));
    let _e272 = leave;
    let _e273 = enter;
    if (_e272 <= _e273) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e276 = (*lower)[3u];
    let _e278 = scale;
    p = floor((vec4(_e276) / _e278));
    let _e282 = (*upper)[3u];
    let _e284 = scale;
    q = floor((vec4(_e282) / _e284));
    let _e287 = p;
    let _e288 = p;
    p = ((_e287 - (floor((_e288 / vec4(64f))) * 64f)) / vec4(63f));
    let _e296 = q;
    let _e297 = q;
    q = ((_e296 - (floor((_e297 / vec4(64f))) * 64f)) / vec4(63f));
    let _e305 = hi_1;
    let _e306 = lo_1;
    extent = ((_e305 - _e306) + vec3<f32>(0f, 0f, 128f));
    let _e309 = lo_1;
    let _e310 = p;
    let _e312 = extent;
    lightA = (_e309 + (_e310.xyz * _e312));
    let _e315 = lo_1;
    let _e316 = q;
    let _e318 = extent;
    lightB = (_e315 + (_e316.xyz * _e318));
    let _e322 = hi_1[2u];
    let _e324 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e322 - _e324) * 0.4f)));
    let _e329 = (*ray);
    distanceToSurface = max(length(_e329), 0.0001f);
    let _e332 = (*ray);
    let _e333 = distanceToSurface;
    direction = (_e332 / vec3(_e333));
    let _e336 = leave;
    let _e337 = enter;
    strideT = ((_e336 - _e337) * 0.25f);
    let _e340 = distanceToSurface;
    let _e341 = strideT;
    let _e343 = (*extinction);
    stepStops = ((_e340 * _e341) * _e343);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e345 = lo_1;
    let _e346 = (*lamp);
    let _e349 = (*lamp)[3u];
    gridLo = max(_e345, (_e346.xyz - vec3(_e349)));
    let _e353 = hi_1;
    let _e354 = (*lamp);
    let _e357 = (*lamp)[3u];
    gridHi = min(_e353, (_e354.xyz + vec3(_e357)));
    let _e361 = gridHi;
    let _e362 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e361 - _e362), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e366 = i;
        if (_e366 < 4i) {
            let _e368 = (*eye);
            let _e369 = (*ray);
            let _e370 = enter;
            let _e371 = i;
            let _e374 = strideT;
            pos = (_e368 + (_e369 * (_e370 + ((f32(_e371) + 0.5f) * _e374))));
            let _e380 = hi_1[2u];
            let _e382 = pos[2u];
            height = max((_e380 - _e382), 0f);
            let _e385 = pos;
            fold = sin(dot(_e385, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e388 = fold;
            let _e389 = pos;
            let _e391 = fold;
            strata = (_e388 * sin((dot(_e389, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e391)));
            let _e395 = height;
            let _e396 = strata;
            layer = max(0f, (_e395 * (1f + (0.32f * _e396))));
            let _e401 = edge;
            let _e402 = layer;
            let _e404 = height;
            let _e410 = strata;
            density = ((smoothstep(0f, _e401, _e402) * (0.78f + (0.42f * min((_e404 / 64f), 1f)))) * (1f + (0.22f * _e410)));
            let _e414 = transmission;
            let _e415 = stepStops;
            let _e417 = density;
            nextT = (_e414 * exp2((-(_e415) * _e417)));
            let _e421 = lightA;
            let _e422 = pos;
            da = (_e421 - _e422);
            let _e424 = lightB;
            let _e425 = pos;
            db = (_e424 - _e425);
            let _e427 = da;
            let _e428 = da;
            fallA = (16384f / (16384f + dot(_e427, _e428)));
            let _e432 = db;
            let _e433 = db;
            fallB = (16384f / (16384f + dot(_e432, _e433)));
            let _e438 = p[3u];
            let _e439 = fallA;
            let _e441 = direction;
            let _e442 = da;
            let _e445 = fallA;
            let _e452 = q[3u];
            let _e453 = fallB;
            let _e455 = direction;
            let _e456 = db;
            let _e459 = fallB;
            direct = (((_e438 * _e439) * (1f + (((0.65f * dot(_e441, _e442)) * sqrt(_e445)) / 128f))) + ((_e452 * _e453) * (1f + (((0.65f * dot(_e455, _e456)) * sqrt(_e459)) / 128f))));
            let _e467 = p[3u];
            let _e469 = q[3u];
            let _e473 = direct;
            source = ((1f - (0.12f * max(_e467, _e469))) + (1.1f * _e473));
            let _e476 = transmission;
            let _e477 = nextT;
            let _e479 = source;
            let _e481 = scatter;
            scatter = (_e481 + ((_e476 - _e477) * _e479));
            let _e483 = (*lamp);
            let _e485 = pos;
            toLamp = (_e483.xyz - _e485);
            let _e487 = toLamp;
            let _e488 = toLamp;
            d2_ = dot(_e487, _e488);
            let _e491 = (*lamp)[3u];
            let _e492 = (_e491 > 0f);
            phi_687_ = _e492;
            if _e492 {
                let _e493 = d2_;
                let _e495 = (*lamp)[3u];
                let _e497 = (*lamp)[3u];
                phi_687_ = (_e493 < (_e495 * _e497));
            }
            let _e501 = phi_687_;
            if _e501 {
                let _e502 = pos;
                let _e503 = gridLo;
                let _e505 = gridScale;
                uv_1 = clamp((((_e502 - _e503) * _e505) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e509 = uv_1;
                cell = min(floor(_e509), vec3<f32>(6f, 6f, 1f));
                let _e512 = uv_1;
                let _e513 = cell;
                w = (_e512 - _e513);
                let _e516 = cell[0u];
                x = i32(_e516);
                let _e518 = x;
                if (_e518 < 4i) {
                    let _e520 = x;
                    let _e523 = (*maskA)[(_e520 & 3i)];
                    local = _e523;
                } else {
                    let _e524 = x;
                    let _e527 = (*maskB)[(_e524 & 3i)];
                    local = _e527;
                }
                let _e528 = local;
                a0_ = _e528;
                let _e529 = x;
                if (_e529 < 3i) {
                    let _e531 = x;
                    let _e535 = (*maskA)[((_e531 + 1i) & 3i)];
                    local_1 = _e535;
                } else {
                    let _e536 = x;
                    let _e540 = (*maskB)[((_e536 + 1i) & 3i)];
                    local_1 = _e540;
                }
                let _e541 = local_1;
                a1_ = _e541;
                let _e542 = a0_;
                let _e543 = a1_;
                let _e544 = a0_;
                let _e545 = a1_;
                let _e548 = cell[1u];
                let _e551 = cell[2u];
                packedBits = ((vec4<f32>(_e542, _e543, _e544, _e545) * exp2((-(_e548) - (8f * _e551)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e557 = packedBits;
                bits = floor(_e557);
                let _e559 = bits;
                shifted = floor((_e559 * 0.5f));
                let _e562 = bits;
                let _e563 = shifted;
                let _e566 = shifted;
                let _e567 = shifted;
                let _e573 = w[1u];
                vis = mix((_e562 - (_e563 * 2f)), (_e566 - (floor((_e567 * 0.5f)) * 2f)), vec4(_e573));
                let _e576 = vis;
                let _e578 = vis;
                let _e581 = w[0u];
                slices = mix(_e576.xz, _e578.yw, vec2(_e581));
                let _e585 = slices[0u];
                let _e587 = slices[1u];
                let _e589 = w[2u];
                visibility = mix(_e585, _e587, _e589);
                let _e591 = d2_;
                let _e593 = (*lamp)[3u];
                let _e595 = (*lamp)[3u];
                radial = (1f - (_e591 / (_e593 * _e595)));
                let _e599 = direction;
                let _e600 = toLamp;
                let _e602 = d2_;
                mu = (dot(_e599, _e600) / sqrt((_e602 + 64f)));
                let _e606 = mu;
                denom = (1.2025f - (0.9f * _e606));
                let _e609 = denom;
                let _e610 = denom;
                phase = (0.7975f / (_e609 * sqrt(_e610)));
                let _e614 = transmission;
                let _e615 = nextT;
                let _e617 = visibility;
                let _e619 = radial;
                let _e621 = radial;
                let _e623 = phase;
                let _e625 = shaft;
                shaft = (_e625 + (((((_e614 - _e615) * _e617) * _e619) * _e621) * _e623));
            }
            let _e627 = nextT;
            transmission = _e627;
            continue;
        } else {
            break;
        }
        continuing {
            let _e628 = i;
            i = (_e628 + 1i);
        }
    }
    let _e630 = transmission;
    let _e631 = scatter;
    let _e632 = shaft;
    return vec3<f32>(_e630, _e631, _e632);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: vec3<f32>;
    var param_4: vec4<f32>;
    var param_5: vec4<f32>;
    var param_6: f32;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var param_9: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var sampledColor1_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var upward: f32;
    var snowCoverage: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec2<f32>;
    var param_19: f32;
    var orm: vec3<f32>;
    var local_3: vec3<f32>;
    var ao: f32;
    var roughness_1: f32;
    var metalness: f32;
    var ibl_n: vec3<f32>;
    var ibl_v: vec3<f32>;
    var F0_1: vec3<f32>;
    var NdotV: f32;
    var F_amb: vec3<f32>;
    var param_20: f32;
    var param_21: vec3<f32>;
    var param_22: f32;
    var R: vec3<f32>;
    var environmentBlend: f32;
    var previousPrefiltered: vec3<f32>;
    var prefiltered: vec3<f32>;
    var currentPrefiltered: vec3<f32>;
    var local_4: vec3<f32>;
    var envBRDF: vec2<f32>;
    var specularIBL: vec3<f32>;
    var gtaoUV: vec2<f32>;
    var gtao_vis: f32;
    var local_5: f32;
    var fogAmount: f32;
    var phi_1138_: bool;
    var phi_1240_: bool;

    let _e223 = unnamed.fogEyeT[3u];
    if (_e223 > 0f) {
        let _e225 = fog_tex_coord_1;
        let _e227 = unnamed.fogEyeT;
        let _e231 = unnamed.fogEyeT;
        param_2 = _e231.xyz;
        param_3 = (_e225 - _e227.xyz);
        let _e234 = unnamed.fogDistanceVector;
        param_4 = _e234;
        let _e236 = unnamed.fogDepthVector;
        param_5 = _e236;
        let _e239 = unnamed.fogEyeT[3u];
        param_6 = _e239;
        let _e241 = unnamed.fogLamp;
        param_7 = _e241;
        let _e243 = unnamed.fogMaskA;
        param_8 = _e243;
        let _e245 = unnamed.fogMaskB;
        param_9 = _e245;
        let _e246 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e246;
        let _e248 = transfer[0u];
        opacity = (1f - _e248);
        let _e251 = unnamed.fogColor;
        let _e254 = transfer[1u];
        let _e257 = unnamed.fogRgb;
        let _e260 = transfer[2u];
        let _e263 = opacity;
        let _e266 = (((_e251.xyz * _e254) + (_e257.xyz * _e260)) / vec3(max(_e263, 0.000001f)));
        let _e267 = opacity;
        let _e270 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e266.x, _e266.y, _e266.z, (_e267 * _e270));
    } else {
        let _e279 = unnamed.packed_indices[0i][3u];
        let _e285 = unnamed.packed_indices[0i][3u];
        let _e290 = fog_tex_coord_1;
        let _e292 = textureSample(wired_bindless_images[(_e279 & 4095u)], wired_bindless_samplers[((_e285 >> bitcast<u32>(12i)) & 255u)], _e290.xy);
        let _e294 = unnamed.fogColor;
        fog = (_e292 * _e294);
    }
    param_10 = 0u;
    let _e296 = frag_tex_coord0_1;
    param_11 = _e296;
    param_12 = 0i;
    let _e297 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e297;
    param_13 = 1u;
    let _e298 = frag_tex_coord1_1;
    param_14 = _e298;
    param_15 = 1i;
    let _e299 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e299;
    if override_type_3_ {
        let _e300 = sampledColor1_;
        local_2 = _e300.xyz;
    } else {
        let _e302 = sampledColor0_;
        local_2 = _e302.xyz;
    }
    let _e304 = local_2;
    materialAlbedo = _e304;
    let _e305 = sampledColor0_;
    color0_ = _e305;
    if override_type_3_1 {
        let _e306 = sampledColor1_;
        color1_ = _e306;
        let _e307 = color0_;
        let _e309 = color1_;
        let _e311 = (_e307.xyz + _e309.xyz);
        let _e313 = color0_[3u];
        let _e315 = color1_[3u];
        base = vec4<f32>(_e311.x, _e311.y, _e311.z, (_e313 * _e315));
    } else {
        if override_type_3_2 {
            let _e321 = sampledColor1_;
            color1_1 = _e321;
            let _e322 = color0_;
            let _e324 = color1_1;
            let _e326 = (_e322.xyz + _e324.xyz);
            let _e328 = color0_[3u];
            let _e330 = color1_1[3u];
            base = vec4<f32>(_e326.x, _e326.y, _e326.z, (_e328 * _e330));
        } else {
            let _e336 = sampledColor1_;
            color1_2 = _e336;
            let _e337 = color0_;
            let _e339 = color1_2;
            let _e341 = (_e337.xyz * _e339.xyz);
            base[0u] = _e341.x;
            base[1u] = _e341.y;
            base[2u] = _e341.z;
            let _e349 = color0_[3u];
            let _e351 = color1_2[3u];
            base[3u] = (_e349 * _e351);
        }
    }
    phi_1138_ = override_type_3_3;
    if override_type_3_3 {
        let _e355 = unnamed.worldLightParams;
        phi_1138_ = any((_e355.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e360 = phi_1138_;
    if _e360 {
        let _e363 = unnamed.worldLightParams[1u];
        wetness = clamp(_e363, 0f, 1f);
        let _e367 = unnamed.worldLightParams[2u];
        frost = clamp(_e367, 0f, 1f);
        let _e369 = base;
        luminance = dot(_e369.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e372 = wetness;
        let _e374 = base;
        let _e376 = (_e374.xyz * mix(1f, 0.82f, _e372));
        base[0u] = _e376.x;
        base[1u] = _e376.y;
        base[2u] = _e376.z;
        let _e383 = base;
        let _e385 = luminance;
        let _e387 = luminance;
        let _e389 = luminance;
        let _e391 = frost;
        let _e394 = mix(_e383.xyz, vec3<f32>((_e385 * 0.88f), (_e387 * 0.94f), _e389), vec3((_e391 * 0.55f)));
        base[0u] = _e394.x;
        base[1u] = _e394.y;
        base[2u] = _e394.z;
        let _e401 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e401).z);
        let _e407 = unnamed.worldLightParams[3u];
        let _e409 = upward;
        snowCoverage = (clamp(_e407, 0f, 1f) * _e409);
        let _e411 = base;
        let _e413 = snowCoverage;
        let _e416 = mix(_e411.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e413 * 0.82f)));
        base[0u] = _e416.x;
        base[1u] = _e416.y;
        base[2u] = _e416.z;
    }
    let _e425 = unnamed.materialFactors[0u];
    if (_e425 >= 0f) {
        let _e428 = unnamed.materialBaseColor;
        let _e429 = base;
        base = (_e429 * _e428);
    }
    let _e434 = unnamed.packed_indices[2i][3u];
    let _e436 = ((_e434 != 0u) && override_type_3_4);
    phi_1240_ = _e436;
    if _e436 {
        let _e437 = textureDimensions(gtaoMap, 0i);
        phi_1240_ = (vec2<i32>(_e437).x > 8i);
    }
    let _e442 = phi_1240_;
    if _e442 {
        let _e443 = sampledColor0_;
        tint_1 = _e443.xyz;
        if override_type_3_5 {
            let _e445 = sampledColor1_;
            tint_1 = _e445.xyz;
        }
        let _e447 = sampledColor0_;
        baked_1 = _e447.xyz;
        if override_type_3_6 {
            let _e449 = sampledColor1_;
            baked_1 = _e449.xyz;
        }
        let _e451 = gl_FragCoord_1;
        let _e454 = textureLoad(gtaoMap, vec2<i32>(_e451.xy), 0i);
        let _e455 = tint_1;
        param_16 = _e455;
        let _e456 = baked_1;
        param_17 = _e456;
        param_18 = _e454.xy;
        let _e459 = gl_FragCoord_1[3u];
        param_19 = _e459;
        let _e460 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19));
        let _e461 = base;
        let _e463 = (_e461.xyz * _e460);
        base[0u] = _e463.x;
        base[1u] = _e463.y;
        base[2u] = _e463.z;
    }
    let _e470 = color0_;
    let _e473 = unnamed.emissionRadiance;
    let _e476 = base;
    let _e478 = (_e476.xyz + (_e470.xyz * _e473.xyz));
    base[0u] = _e478.x;
    base[1u] = _e478.y;
    base[2u] = _e478.z;
    if override_type_3_7 {
        if override_type_3_8 {
            let _e488 = unnamed.packed_indices[2i][0u];
            let _e494 = unnamed.packed_indices[2i][0u];
            let _e499 = frag_tex_coord0_1;
            let _e500 = textureSample(wired_bindless_images[(_e488 & 4095u)], wired_bindless_samplers[((_e494 >> bitcast<u32>(12i)) & 255u)], _e499);
            local_3 = _e500.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e502 = local_3;
        orm = _e502;
        let _e504 = orm[0u];
        let _e507 = unnamed.materialFactors[2u];
        ao = mix(1f, _e504, clamp(_e507, 0f, 1f));
        let _e511 = orm[1u];
        let _e514 = unnamed.materialFactors[1u];
        let _e518 = unnamed.worldLightParams[1u];
        let _e523 = unnamed.worldLightParams[2u];
        let _e528 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e511 * _e514) - (0.35f * _e518)) + (0.3f * _e523)) + (0.4f * _e528)), 0.04f, 1f);
        let _e533 = orm[2u];
        let _e536 = unnamed.materialFactors[0u];
        metalness = clamp((_e533 * _e536), 0f, 1f);
        let _e539 = ibl_N_1;
        ibl_n = normalize(_e539);
        let _e541 = ibl_V_1;
        ibl_v = normalize(_e541);
        let _e543 = materialAlbedo;
        let _e545 = unnamed.materialBaseColor;
        let _e548 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e543 * _e545.xyz), vec3(_e548));
        let _e551 = ibl_n;
        let _e552 = ibl_v;
        NdotV = max(dot(_e551, _e552), 0f);
        let _e555 = NdotV;
        param_20 = _e555;
        let _e556 = F0_1;
        param_21 = _e556;
        let _e557 = roughness_1;
        param_22 = _e557;
        let _e558 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_20), (&param_21), (&param_22));
        F_amb = _e558;
        let _e559 = ibl_v;
        let _e561 = ibl_n;
        R = reflect(-(_e559), _e561);
        let _e565 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e565, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e567 = environmentBlend;
        if (_e567 < 1f) {
            let _e569 = R;
            let _e570 = roughness_1;
            let _e571 = textureNumLevels(previousRadianceCube);
            let _e576 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e569, (_e570 * f32((i32(_e571) - 1i))));
            previousPrefiltered = _e576.xyz;
        }
        let _e578 = previousPrefiltered;
        prefiltered = _e578;
        let _e579 = environmentBlend;
        if (_e579 > 0f) {
            let _e581 = R;
            let _e582 = roughness_1;
            let _e583 = textureNumLevels(radianceCube);
            let _e588 = textureSampleLevel(radianceCube, radianceCube_sampler, _e581, (_e582 * f32((i32(_e583) - 1i))));
            currentPrefiltered = _e588.xyz;
            let _e590 = environmentBlend;
            if (_e590 == 1f) {
                let _e592 = currentPrefiltered;
                local_4 = _e592;
            } else {
                let _e593 = previousPrefiltered;
                let _e594 = currentPrefiltered;
                let _e595 = environmentBlend;
                local_4 = mix(_e593, _e594, vec3(_e595));
            }
            let _e598 = local_4;
            prefiltered = _e598;
        }
        let _e599 = NdotV;
        let _e600 = roughness_1;
        let _e602 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e599, _e600), 0f);
        envBRDF = _e602.xy;
        let _e604 = prefiltered;
        let _e605 = F_amb;
        let _e607 = envBRDF[0u];
        let _e610 = envBRDF[1u];
        let _e614 = ao;
        specularIBL = ((_e604 * ((_e605 * _e607) + vec3(_e610))) * _e614);
        let _e616 = gl_FragCoord_1;
        let _e618 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e616.xy / vec2<f32>(vec2<i32>(_e618)));
        let _e625 = unnamed.packed_indices[2i][3u];
        if (_e625 != 0u) {
            let _e627 = gtaoUV;
            let _e628 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e627, 0f);
            local_5 = _e628.x;
        } else {
            local_5 = 1f;
        }
        let _e630 = local_5;
        gtao_vis = _e630;
        let _e631 = gtao_vis;
        let _e632 = specularIBL;
        specularIBL = (_e632 * _e631);
        let _e634 = specularIBL;
        let _e635 = base;
        let _e637 = (_e635.xyz + _e634);
        base[0u] = _e637.x;
        base[1u] = _e637.y;
        base[2u] = _e637.z;
    }
    let _e644 = wired_advanced_fog_enabled_u0028_();
    if _e644 {
        let _e645 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e645;
        if override_type_3_9 {
            let _e646 = fogAmount;
            let _e648 = base;
            let _e650 = (_e648.xyz * (1f - _e646));
            base[0u] = _e650.x;
            base[1u] = _e650.y;
            base[2u] = _e650.z;
        } else {
            if override_type_3_10 {
                let _e657 = fogAmount;
                let _e659 = base;
                base = (_e659 * (1f - _e657));
            } else {
                if override_type_3_11 {
                    let _e661 = fogAmount;
                    let _e664 = base[3u];
                    base[3u] = (_e664 * (1f - _e661));
                } else {
                    let _e667 = base;
                    let _e670 = unnamed.advancedFogColorDensity;
                    let _e672 = fogAmount;
                    let _e674 = mix(_e667.xyz, _e670.xyz, vec3(_e672));
                    base[0u] = _e674.x;
                    base[1u] = _e674.y;
                    base[2u] = _e674.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e681 = base;
            let _e684 = fog[3u];
            let _e686 = (_e681.xyz * (1f - _e684));
            base[0u] = _e686.x;
            base[1u] = _e686.y;
            base[2u] = _e686.z;
        } else {
            if override_type_3_13 {
                let _e693 = base;
                let _e695 = fog[3u];
                base = (_e693 * (1f - _e695));
            } else {
                if override_type_3_14 {
                    let _e699 = base[3u];
                    let _e701 = fog[3u];
                    base[3u] = (_e699 * (1f - _e701));
                } else {
                    let _e705 = base;
                    let _e706 = fog;
                    let _e708 = fog[3u];
                    base = mix(_e705, _e706, vec4(_e708));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e712 = base[3u];
        if (_e712 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e714 = base;
            let _e716 = base;
            if (dot(_e714.xyz, _e716.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e720 = base;
    out_color = _e720;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
