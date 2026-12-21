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
override override_type_3_3: bool = (override_type_3_1 || override_type_3_2);
override override_type_3_4: bool = (tex_mode == 3i);
override override_type_3_5: bool = (tex_mode == 4i);
override override_type_3_6: bool = (tex_mode == 5i);
override override_type_3_7: bool = (tex_mode == 6i);
override override_type_3_8: bool = (tex_mode == 7i);
override override_type_3_9: bool = (lightmap_slot != 0i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_10: bool = (ibl_enabled != 0i);
override override_type_3_11: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> ibl_N_1: vec3<f32>;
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e156 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e156 + 0.5f));
    let _e161 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e163 = fogType;
    let _e166 = fogType;
    return (((_e161 > 0.5f) && (_e163 >= 1i)) && (_e166 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e156 = wired_advanced_fog_enabled_u0028_();
    if !(_e156) {
        return 0f;
    }
    let _e159 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e159, 0.000001f));
    let _e164 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e164 + 0.5f));
    let _e167 = fogType_1;
    if (_e167 == 1i) {
        let _e171 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e171 <= 0f) {
            return 0f;
        }
        let _e173 = viewDepth;
        let _e176 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e173 / _e176), 0f, 1f);
    }
    let _e181 = unnamed.advancedFogColorDensity[3u];
    let _e183 = viewDepth;
    opticalDepth = (max(_e181, 0f) * _e183);
    let _e185 = fogType_1;
    if (_e185 == 2i) {
        let _e187 = opticalDepth;
        return clamp((1f - exp(-(_e187))), 0f, 1f);
    }
    let _e192 = opticalDepth;
    let _e193 = opticalDepth;
    return clamp((1f - exp(-((_e192 * _e193)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e159 = (*cosTheta);
    t = (1f - _e159);
    let _e161 = t;
    let _e162 = t;
    t2_ = (_e161 * _e162);
    let _e164 = (*roughness);
    let _e167 = (*F0_);
    Fmax = max(vec3((1f - _e164)), _e167);
    let _e169 = (*F0_);
    let _e170 = Fmax;
    let _e171 = (*F0_);
    let _e173 = t2_;
    let _e174 = t2_;
    let _e176 = t;
    return (_e169 + ((_e170 - _e171) * ((_e173 * _e174) * _e176)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e156 = (*rgb);
    let _e159 = unnamed.worldLightParams[0u];
    boosted = (_e156 * _e159);
    let _e162 = boosted[0u];
    let _e164 = boosted[1u];
    let _e166 = boosted[2u];
    peak = max(_e162, max(_e164, _e166));
    let _e169 = peak;
    if (_e169 > 1f) {
        let _e171 = peak;
        let _e172 = boosted;
        boosted = (_e172 / vec3(_e171));
    }
    let _e175 = boosted;
    return _e175;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e157 = (*c);
    (*c) = max(_e157, vec3<f32>(0f, 0f, 0f));
    let _e159 = (*c);
    cutoff = (_e159 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e161 = (*c);
    lo = (_e161 / vec3(12.92f));
    let _e164 = (*c);
    hi = pow(((_e164 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e169 = hi;
    let _e170 = lo;
    let _e171 = cutoff;
    return mix(_e169, _e170, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e171));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e169 = (*role);
    let _e171 = (*role);
    let _e176 = unnamed.packed_indices[(_e169 / 4u)][(_e171 % 4u)];
    let _e181 = (*uv);
    let _e182 = textureSample(wired_bindless_images[(_e166 & 4095u)], wired_bindless_samplers[((_e176 >> bitcast<u32>(12i)) & 255u)], _e181);
    c_1 = _e182;
    let _e183 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e183))) == 0i) {
        let _e188 = c_1;
        param = _e188.xyz;
        let _e190 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e190.x;
        c_1[1u] = _e190.y;
        c_1[2u] = _e190.z;
    }
    let _e197 = (*slot);
    if (lightmap_slot == (_e197 + 1i)) {
        let _e200 = c_1;
        param_1 = _e200.xyz;
        let _e202 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e202.x;
        c_1[1u] = _e202.y;
        c_1[2u] = _e202.z;
    }
    let _e209 = c_1;
    return _e209;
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
    var phi_680_: bool;

    let _e221 = (*lower);
    lo_1 = _e221.xyz;
    let _e223 = (*upper);
    hi_1 = _e223.xyz;
    let _e225 = (*ray);
    let _e228 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e225)) / max(abs(_e228), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e232 = lo_1;
    let _e233 = (*eye);
    let _e235 = inv;
    a = ((_e232 - _e233) * _e235);
    let _e237 = hi_1;
    let _e238 = (*eye);
    let _e240 = inv;
    b = ((_e237 - _e238) * _e240);
    let _e242 = a;
    let _e243 = b;
    nearT = min(_e242, _e243);
    let _e245 = a;
    let _e246 = b;
    farT = max(_e245, _e246);
    let _e249 = nearT[0u];
    let _e251 = nearT[1u];
    let _e253 = nearT[2u];
    enter = max(0f, max(_e249, max(_e251, _e253)));
    let _e258 = farT[0u];
    let _e260 = farT[1u];
    let _e262 = farT[2u];
    leave = min(1f, min(_e258, min(_e260, _e262)));
    let _e266 = leave;
    let _e267 = enter;
    if (_e266 <= _e267) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e270 = (*lower)[3u];
    let _e272 = scale;
    p = floor((vec4(_e270) / _e272));
    let _e276 = (*upper)[3u];
    let _e278 = scale;
    q = floor((vec4(_e276) / _e278));
    let _e281 = p;
    let _e282 = p;
    p = ((_e281 - (floor((_e282 / vec4(64f))) * 64f)) / vec4(63f));
    let _e290 = q;
    let _e291 = q;
    q = ((_e290 - (floor((_e291 / vec4(64f))) * 64f)) / vec4(63f));
    let _e299 = hi_1;
    let _e300 = lo_1;
    extent = ((_e299 - _e300) + vec3<f32>(0f, 0f, 128f));
    let _e303 = lo_1;
    let _e304 = p;
    let _e306 = extent;
    lightA = (_e303 + (_e304.xyz * _e306));
    let _e309 = lo_1;
    let _e310 = q;
    let _e312 = extent;
    lightB = (_e309 + (_e310.xyz * _e312));
    let _e316 = hi_1[2u];
    let _e318 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e316 - _e318) * 0.4f)));
    let _e323 = (*ray);
    distanceToSurface = max(length(_e323), 0.0001f);
    let _e326 = (*ray);
    let _e327 = distanceToSurface;
    direction = (_e326 / vec3(_e327));
    let _e330 = leave;
    let _e331 = enter;
    strideT = ((_e330 - _e331) * 0.25f);
    let _e334 = distanceToSurface;
    let _e335 = strideT;
    let _e337 = (*extinction);
    stepStops = ((_e334 * _e335) * _e337);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e339 = lo_1;
    let _e340 = (*lamp);
    let _e343 = (*lamp)[3u];
    gridLo = max(_e339, (_e340.xyz - vec3(_e343)));
    let _e347 = hi_1;
    let _e348 = (*lamp);
    let _e351 = (*lamp)[3u];
    gridHi = min(_e347, (_e348.xyz + vec3(_e351)));
    let _e355 = gridHi;
    let _e356 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e355 - _e356), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e360 = i;
        if (_e360 < 4i) {
            let _e362 = (*eye);
            let _e363 = (*ray);
            let _e364 = enter;
            let _e365 = i;
            let _e368 = strideT;
            pos = (_e362 + (_e363 * (_e364 + ((f32(_e365) + 0.5f) * _e368))));
            let _e374 = hi_1[2u];
            let _e376 = pos[2u];
            height = max((_e374 - _e376), 0f);
            let _e379 = pos;
            fold = sin(dot(_e379, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e382 = fold;
            let _e383 = pos;
            let _e385 = fold;
            strata = (_e382 * sin((dot(_e383, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e385)));
            let _e389 = height;
            let _e390 = strata;
            layer = max(0f, (_e389 * (1f + (0.32f * _e390))));
            let _e395 = edge;
            let _e396 = layer;
            let _e398 = height;
            let _e404 = strata;
            density = ((smoothstep(0f, _e395, _e396) * (0.78f + (0.42f * min((_e398 / 64f), 1f)))) * (1f + (0.22f * _e404)));
            let _e408 = transmission;
            let _e409 = stepStops;
            let _e411 = density;
            nextT = (_e408 * exp2((-(_e409) * _e411)));
            let _e415 = lightA;
            let _e416 = pos;
            da = (_e415 - _e416);
            let _e418 = lightB;
            let _e419 = pos;
            db = (_e418 - _e419);
            let _e421 = da;
            let _e422 = da;
            fallA = (16384f / (16384f + dot(_e421, _e422)));
            let _e426 = db;
            let _e427 = db;
            fallB = (16384f / (16384f + dot(_e426, _e427)));
            let _e432 = p[3u];
            let _e433 = fallA;
            let _e435 = direction;
            let _e436 = da;
            let _e439 = fallA;
            let _e446 = q[3u];
            let _e447 = fallB;
            let _e449 = direction;
            let _e450 = db;
            let _e453 = fallB;
            direct = (((_e432 * _e433) * (1f + (((0.65f * dot(_e435, _e436)) * sqrt(_e439)) / 128f))) + ((_e446 * _e447) * (1f + (((0.65f * dot(_e449, _e450)) * sqrt(_e453)) / 128f))));
            let _e461 = p[3u];
            let _e463 = q[3u];
            let _e467 = direct;
            source = ((1f - (0.12f * max(_e461, _e463))) + (1.1f * _e467));
            let _e470 = transmission;
            let _e471 = nextT;
            let _e473 = source;
            let _e475 = scatter;
            scatter = (_e475 + ((_e470 - _e471) * _e473));
            let _e477 = (*lamp);
            let _e479 = pos;
            toLamp = (_e477.xyz - _e479);
            let _e481 = toLamp;
            let _e482 = toLamp;
            d2_ = dot(_e481, _e482);
            let _e485 = (*lamp)[3u];
            let _e486 = (_e485 > 0f);
            phi_680_ = _e486;
            if _e486 {
                let _e487 = d2_;
                let _e489 = (*lamp)[3u];
                let _e491 = (*lamp)[3u];
                phi_680_ = (_e487 < (_e489 * _e491));
            }
            let _e495 = phi_680_;
            if _e495 {
                let _e496 = pos;
                let _e497 = gridLo;
                let _e499 = gridScale;
                uv_1 = clamp((((_e496 - _e497) * _e499) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e503 = uv_1;
                cell = min(floor(_e503), vec3<f32>(6f, 6f, 1f));
                let _e506 = uv_1;
                let _e507 = cell;
                w = (_e506 - _e507);
                let _e510 = cell[0u];
                x = i32(_e510);
                let _e512 = x;
                if (_e512 < 4i) {
                    let _e514 = x;
                    let _e517 = (*maskA)[(_e514 & 3i)];
                    local = _e517;
                } else {
                    let _e518 = x;
                    let _e521 = (*maskB)[(_e518 & 3i)];
                    local = _e521;
                }
                let _e522 = local;
                a0_ = _e522;
                let _e523 = x;
                if (_e523 < 3i) {
                    let _e525 = x;
                    let _e529 = (*maskA)[((_e525 + 1i) & 3i)];
                    local_1 = _e529;
                } else {
                    let _e530 = x;
                    let _e534 = (*maskB)[((_e530 + 1i) & 3i)];
                    local_1 = _e534;
                }
                let _e535 = local_1;
                a1_ = _e535;
                let _e536 = a0_;
                let _e537 = a1_;
                let _e538 = a0_;
                let _e539 = a1_;
                let _e542 = cell[1u];
                let _e545 = cell[2u];
                packedBits = ((vec4<f32>(_e536, _e537, _e538, _e539) * exp2((-(_e542) - (8f * _e545)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e551 = packedBits;
                bits = floor(_e551);
                let _e553 = bits;
                shifted = floor((_e553 * 0.5f));
                let _e556 = bits;
                let _e557 = shifted;
                let _e560 = shifted;
                let _e561 = shifted;
                let _e567 = w[1u];
                vis = mix((_e556 - (_e557 * 2f)), (_e560 - (floor((_e561 * 0.5f)) * 2f)), vec4(_e567));
                let _e570 = vis;
                let _e572 = vis;
                let _e575 = w[0u];
                slices = mix(_e570.xz, _e572.yw, vec2(_e575));
                let _e579 = slices[0u];
                let _e581 = slices[1u];
                let _e583 = w[2u];
                visibility = mix(_e579, _e581, _e583);
                let _e585 = d2_;
                let _e587 = (*lamp)[3u];
                let _e589 = (*lamp)[3u];
                radial = (1f - (_e585 / (_e587 * _e589)));
                let _e593 = direction;
                let _e594 = toLamp;
                let _e596 = d2_;
                mu = (dot(_e593, _e594) / sqrt((_e596 + 64f)));
                let _e600 = mu;
                denom = (1.2025f - (0.9f * _e600));
                let _e603 = denom;
                let _e604 = denom;
                phase = (0.7975f / (_e603 * sqrt(_e604)));
                let _e608 = transmission;
                let _e609 = nextT;
                let _e611 = visibility;
                let _e613 = radial;
                let _e615 = radial;
                let _e617 = phase;
                let _e619 = shaft;
                shaft = (_e619 + (((((_e608 - _e609) * _e611) * _e613) * _e615) * _e617));
            }
            let _e621 = nextT;
            transmission = _e621;
            continue;
        } else {
            break;
        }
        continuing {
            let _e622 = i;
            i = (_e622 + 1i);
        }
    }
    let _e624 = transmission;
    let _e625 = scatter;
    let _e626 = shaft;
    return vec3<f32>(_e624, _e625, _e626);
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
    var frag_color0_: vec4<f32>;
    var param_10: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_11: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor2_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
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
    var upward: f32;
    var snowCoverage: f32;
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
    var param_22: f32;
    var param_23: vec3<f32>;
    var param_24: f32;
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
    var fogAmount: f32;
    var phi_1257_: bool;

    let _e231 = unnamed.fogEyeT[3u];
    if (_e231 > 0f) {
        let _e233 = fog_tex_coord_1;
        let _e235 = unnamed.fogEyeT;
        let _e239 = unnamed.fogEyeT;
        param_2 = _e239.xyz;
        param_3 = (_e233 - _e235.xyz);
        let _e242 = unnamed.fogDistanceVector;
        param_4 = _e242;
        let _e244 = unnamed.fogDepthVector;
        param_5 = _e244;
        let _e247 = unnamed.fogEyeT[3u];
        param_6 = _e247;
        let _e249 = unnamed.fogLamp;
        param_7 = _e249;
        let _e251 = unnamed.fogMaskA;
        param_8 = _e251;
        let _e253 = unnamed.fogMaskB;
        param_9 = _e253;
        let _e254 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e254;
        let _e256 = transfer[0u];
        opacity = (1f - _e256);
        let _e259 = unnamed.fogColor;
        let _e262 = transfer[1u];
        let _e265 = unnamed.fogRgb;
        let _e268 = transfer[2u];
        let _e271 = opacity;
        let _e274 = (((_e259.xyz * _e262) + (_e265.xyz * _e268)) / vec3(max(_e271, 0.000001f)));
        let _e275 = opacity;
        let _e278 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e274.x, _e274.y, _e274.z, (_e275 * _e278));
    } else {
        let _e287 = unnamed.packed_indices[0i][3u];
        let _e293 = unnamed.packed_indices[0i][3u];
        let _e298 = fog_tex_coord_1;
        let _e300 = textureSample(wired_bindless_images[(_e287 & 4095u)], wired_bindless_samplers[((_e293 >> bitcast<u32>(12i)) & 255u)], _e298.xy);
        let _e302 = unnamed.fogColor;
        fog = (_e300 * _e302);
    }
    let _e304 = frag_color0In_1;
    param_10 = _e304.xyz;
    let _e306 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e308 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e306.x, _e306.y, _e306.z, _e308);
    let _e313 = frag_color1In_1;
    param_11 = _e313.xyz;
    let _e315 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e317 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e315.x, _e315.y, _e315.z, _e317);
    let _e322 = frag_color2In_1;
    param_12 = _e322.xyz;
    let _e324 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e326 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e324.x, _e324.y, _e324.z, _e326);
    param_13 = 0u;
    let _e331 = frag_tex_coord0_1;
    param_14 = _e331;
    param_15 = 0i;
    let _e332 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e332;
    param_16 = 1u;
    let _e333 = frag_tex_coord1_1;
    param_17 = _e333;
    param_18 = 1i;
    let _e334 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e334;
    param_19 = 2u;
    let _e335 = frag_tex_coord2_1;
    param_20 = _e335;
    param_21 = 2i;
    let _e336 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor2_ = _e336;
    if override_type_3_ {
        let _e337 = sampledColor1_;
        local_2 = _e337.xyz;
    } else {
        let _e339 = sampledColor0_;
        local_2 = _e339.xyz;
    }
    let _e341 = local_2;
    materialAlbedo = _e341;
    let _e342 = sampledColor0_;
    let _e343 = frag_color0_;
    color0_ = (_e342 * _e343);
    if override_type_3_3 {
        let _e345 = sampledColor1_;
        let _e346 = frag_color1_;
        color1_ = (_e345 * _e346);
        let _e348 = sampledColor2_;
        let _e349 = frag_color2_;
        color2_ = (_e348 * _e349);
        let _e351 = color0_;
        let _e353 = color1_;
        let _e356 = color2_;
        let _e358 = ((_e351.xyz + _e353.xyz) + _e356.xyz);
        let _e360 = color0_[3u];
        let _e362 = color1_[3u];
        let _e365 = color2_[3u];
        base = vec4<f32>(_e358.x, _e358.y, _e358.z, ((_e360 * _e362) * _e365));
    } else {
        if override_type_3_4 {
            let _e371 = sampledColor1_;
            let _e372 = frag_color1_;
            color1_1 = (_e371 * _e372);
            let _e374 = sampledColor2_;
            let _e375 = frag_color2_;
            color2_1 = (_e374 * _e375);
            let _e378 = color0_[3u];
            let _e379 = color0_;
            color0_ = (_e379 * _e378);
            let _e382 = color1_1[3u];
            let _e383 = color1_1;
            color1_1 = (_e383 * _e382);
            let _e386 = color2_1[3u];
            let _e387 = color2_1;
            color2_1 = (_e387 * _e386);
            let _e389 = color0_;
            let _e391 = color1_1;
            let _e394 = color2_1;
            let _e396 = ((_e389.xyz + _e391.xyz) + _e394.xyz);
            let _e398 = color0_[3u];
            let _e400 = color1_1[3u];
            let _e403 = color2_1[3u];
            base = vec4<f32>(_e396.x, _e396.y, _e396.z, ((_e398 * _e400) * _e403));
        } else {
            if override_type_3_5 {
                let _e409 = sampledColor1_;
                let _e410 = frag_color1_;
                color1_2 = (_e409 * _e410);
                let _e412 = sampledColor2_;
                let _e413 = frag_color2_;
                color2_2 = (_e412 * _e413);
                let _e416 = color0_[3u];
                let _e418 = color0_;
                color0_ = (_e418 * (1f - _e416));
                let _e421 = color1_2[3u];
                let _e423 = color1_2;
                color1_2 = (_e423 * (1f - _e421));
                let _e426 = color2_2[3u];
                let _e428 = color2_2;
                color2_2 = (_e428 * (1f - _e426));
                let _e430 = color0_;
                let _e432 = color1_2;
                let _e435 = color2_2;
                let _e437 = ((_e430.xyz + _e432.xyz) + _e435.xyz);
                let _e439 = color0_[3u];
                let _e441 = color1_2[3u];
                let _e444 = color2_2[3u];
                base = vec4<f32>(_e437.x, _e437.y, _e437.z, ((_e439 * _e441) * _e444));
            } else {
                if override_type_3_6 {
                    let _e450 = sampledColor1_;
                    let _e451 = frag_color1_;
                    color1_3 = (_e450 * _e451);
                    let _e453 = sampledColor2_;
                    let _e454 = frag_color2_;
                    color2_3 = (_e453 * _e454);
                    let _e456 = color0_;
                    let _e457 = color1_3;
                    let _e459 = color1_3[3u];
                    let _e462 = color2_3;
                    let _e464 = color2_3[3u];
                    base = mix(mix(_e456, _e457, vec4(_e459)), _e462, vec4(_e464));
                } else {
                    if override_type_3_7 {
                        let _e467 = sampledColor1_;
                        let _e468 = frag_color1_;
                        color1_4 = (_e467 * _e468);
                        let _e470 = sampledColor2_;
                        let _e471 = frag_color2_;
                        color2_4 = (_e470 * _e471);
                        let _e473 = color2_4;
                        let _e474 = color1_4;
                        let _e475 = color0_;
                        let _e477 = color1_4[3u];
                        let _e481 = color2_4[3u];
                        base = mix(_e473, mix(_e474, _e475, vec4(_e477)), vec4(_e481));
                    } else {
                        if override_type_3_8 {
                            let _e484 = sampledColor1_;
                            let _e485 = frag_color1_;
                            color1_5 = (_e484 * _e485);
                            let _e487 = sampledColor2_;
                            let _e488 = frag_color2_;
                            color2_5 = (_e487 * _e488);
                            let _e490 = color2_5;
                            let _e492 = color2_5[3u];
                            let _e495 = color1_5;
                            let _e497 = color1_5[3u];
                            let _e501 = color0_;
                            base = (((_e490 + vec4(_e492)) * (_e495 + vec4(_e497))) * _e501);
                        } else {
                            let _e503 = sampledColor1_;
                            let _e504 = frag_color1_;
                            color1_6 = (_e503 * _e504);
                            let _e506 = sampledColor2_;
                            let _e507 = frag_color2_;
                            color2_6 = (_e506 * _e507);
                            let _e509 = color0_;
                            let _e511 = color1_6;
                            let _e514 = color2_6;
                            let _e516 = ((_e509.xyz * _e511.xyz) * _e514.xyz);
                            base[0u] = _e516.x;
                            base[1u] = _e516.y;
                            base[2u] = _e516.z;
                            let _e524 = color0_[3u];
                            let _e526 = color1_6[3u];
                            let _e529 = color2_6[3u];
                            base[3u] = ((_e524 * _e526) * _e529);
                        }
                    }
                }
            }
        }
    }
    phi_1257_ = override_type_3_9;
    if override_type_3_9 {
        let _e533 = unnamed.worldLightParams;
        phi_1257_ = any((_e533.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e538 = phi_1257_;
    if _e538 {
        let _e541 = unnamed.worldLightParams[1u];
        wetness = clamp(_e541, 0f, 1f);
        let _e545 = unnamed.worldLightParams[2u];
        frost = clamp(_e545, 0f, 1f);
        let _e547 = base;
        luminance = dot(_e547.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e550 = wetness;
        let _e552 = base;
        let _e554 = (_e552.xyz * mix(1f, 0.82f, _e550));
        base[0u] = _e554.x;
        base[1u] = _e554.y;
        base[2u] = _e554.z;
        let _e561 = base;
        let _e563 = luminance;
        let _e565 = luminance;
        let _e567 = luminance;
        let _e569 = frost;
        let _e572 = mix(_e561.xyz, vec3<f32>((_e563 * 0.88f), (_e565 * 0.94f), _e567), vec3((_e569 * 0.55f)));
        base[0u] = _e572.x;
        base[1u] = _e572.y;
        base[2u] = _e572.z;
        let _e579 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e579).z);
        let _e585 = unnamed.worldLightParams[3u];
        let _e587 = upward;
        snowCoverage = (clamp(_e585, 0f, 1f) * _e587);
        let _e589 = base;
        let _e591 = snowCoverage;
        let _e594 = mix(_e589.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e591 * 0.82f)));
        base[0u] = _e594.x;
        base[1u] = _e594.y;
        base[2u] = _e594.z;
    }
    let _e603 = unnamed.materialFactors[0u];
    if (_e603 >= 0f) {
        let _e606 = unnamed.materialBaseColor;
        let _e607 = base;
        base = (_e607 * _e606);
    }
    let _e609 = color0_;
    let _e612 = unnamed.emissionRadiance;
    let _e615 = base;
    let _e617 = (_e615.xyz + (_e609.xyz * _e612.xyz));
    base[0u] = _e617.x;
    base[1u] = _e617.y;
    base[2u] = _e617.z;
    if override_type_3_10 {
        if override_type_3_11 {
            let _e627 = unnamed.packed_indices[2i][0u];
            let _e633 = unnamed.packed_indices[2i][0u];
            let _e638 = frag_tex_coord0_1;
            let _e639 = textureSample(wired_bindless_images[(_e627 & 4095u)], wired_bindless_samplers[((_e633 >> bitcast<u32>(12i)) & 255u)], _e638);
            local_3 = _e639.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e641 = local_3;
        orm = _e641;
        let _e643 = orm[0u];
        let _e646 = unnamed.materialFactors[2u];
        ao = mix(1f, _e643, clamp(_e646, 0f, 1f));
        let _e650 = orm[1u];
        let _e653 = unnamed.materialFactors[1u];
        let _e657 = unnamed.worldLightParams[1u];
        let _e662 = unnamed.worldLightParams[2u];
        let _e667 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e650 * _e653) - (0.35f * _e657)) + (0.3f * _e662)) + (0.4f * _e667)), 0.04f, 1f);
        let _e672 = orm[2u];
        let _e675 = unnamed.materialFactors[0u];
        metalness = clamp((_e672 * _e675), 0f, 1f);
        let _e678 = ibl_N_1;
        ibl_n = normalize(_e678);
        let _e680 = ibl_V_1;
        ibl_v = normalize(_e680);
        let _e682 = materialAlbedo;
        let _e684 = unnamed.materialBaseColor;
        let _e687 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e682 * _e684.xyz), vec3(_e687));
        let _e690 = ibl_n;
        let _e691 = ibl_v;
        NdotV = max(dot(_e690, _e691), 0f);
        let _e694 = NdotV;
        param_22 = _e694;
        let _e695 = F0_1;
        param_23 = _e695;
        let _e696 = roughness_1;
        param_24 = _e696;
        let _e697 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_22), (&param_23), (&param_24));
        F_amb = _e697;
        let _e698 = ibl_v;
        let _e700 = ibl_n;
        R = reflect(-(_e698), _e700);
        let _e704 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e704, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e706 = environmentBlend;
        if (_e706 < 1f) {
            let _e708 = R;
            let _e709 = roughness_1;
            let _e710 = textureNumLevels(previousRadianceCube);
            let _e715 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e708, (_e709 * f32((i32(_e710) - 1i))));
            previousPrefiltered = _e715.xyz;
        }
        let _e717 = previousPrefiltered;
        prefiltered = _e717;
        let _e718 = environmentBlend;
        if (_e718 > 0f) {
            let _e720 = R;
            let _e721 = roughness_1;
            let _e722 = textureNumLevels(radianceCube);
            let _e727 = textureSampleLevel(radianceCube, radianceCube_sampler, _e720, (_e721 * f32((i32(_e722) - 1i))));
            currentPrefiltered = _e727.xyz;
            let _e729 = environmentBlend;
            if (_e729 == 1f) {
                let _e731 = currentPrefiltered;
                local_4 = _e731;
            } else {
                let _e732 = previousPrefiltered;
                let _e733 = currentPrefiltered;
                let _e734 = environmentBlend;
                local_4 = mix(_e732, _e733, vec3(_e734));
            }
            let _e737 = local_4;
            prefiltered = _e737;
        }
        let _e738 = NdotV;
        let _e739 = roughness_1;
        let _e741 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e738, _e739), 0f);
        envBRDF = _e741.xy;
        let _e743 = prefiltered;
        let _e744 = F_amb;
        let _e746 = envBRDF[0u];
        let _e749 = envBRDF[1u];
        let _e753 = ao;
        specularIBL = ((_e743 * ((_e744 * _e746) + vec3(_e749))) * _e753);
        let _e755 = gl_FragCoord_1;
        let _e757 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e755.xy / vec2<f32>(vec2<i32>(_e757)));
        let _e761 = gtaoUV;
        let _e762 = textureSample(gtaoMap, gtaoMap_sampler, _e761);
        gtao_vis = _e762.x;
        let _e764 = gtao_vis;
        let _e765 = specularIBL;
        specularIBL = (_e765 * _e764);
        let _e767 = specularIBL;
        let _e768 = base;
        let _e770 = (_e768.xyz + _e767);
        base[0u] = _e770.x;
        base[1u] = _e770.y;
        base[2u] = _e770.z;
    }
    let _e777 = wired_advanced_fog_enabled_u0028_();
    if _e777 {
        let _e778 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e778;
        if override_type_3_12 {
            let _e779 = fogAmount;
            let _e781 = base;
            let _e783 = (_e781.xyz * (1f - _e779));
            base[0u] = _e783.x;
            base[1u] = _e783.y;
            base[2u] = _e783.z;
        } else {
            if override_type_3_13 {
                let _e790 = fogAmount;
                let _e792 = base;
                base = (_e792 * (1f - _e790));
            } else {
                if override_type_3_14 {
                    let _e794 = fogAmount;
                    let _e797 = base[3u];
                    base[3u] = (_e797 * (1f - _e794));
                } else {
                    let _e800 = base;
                    let _e803 = unnamed.advancedFogColorDensity;
                    let _e805 = fogAmount;
                    let _e807 = mix(_e800.xyz, _e803.xyz, vec3(_e805));
                    base[0u] = _e807.x;
                    base[1u] = _e807.y;
                    base[2u] = _e807.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e814 = base;
            let _e817 = fog[3u];
            let _e819 = (_e814.xyz * (1f - _e817));
            base[0u] = _e819.x;
            base[1u] = _e819.y;
            base[2u] = _e819.z;
        } else {
            if override_type_3_16 {
                let _e826 = base;
                let _e828 = fog[3u];
                base = (_e826 * (1f - _e828));
            } else {
                if override_type_3_17 {
                    let _e832 = base[3u];
                    let _e834 = fog[3u];
                    base[3u] = (_e832 * (1f - _e834));
                } else {
                    let _e838 = base;
                    let _e839 = fog;
                    let _e841 = fog[3u];
                    base = mix(_e838, _e839, vec4(_e841));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e845 = base[3u];
        if (_e845 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e847 = base;
            let _e849 = base;
            if (dot(_e847.xyz, _e849.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e853 = base;
    out_color = _e853;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e21 = out_color;
    return _e21;
}
