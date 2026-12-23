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
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_4: bool = (ibl_enabled != 0i);
override override_type_3_5: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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

    let _e146 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e146 + 0.5f));
    let _e151 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e153 = fogType;
    let _e156 = fogType;
    return (((_e151 > 0.5f) && (_e153 >= 1i)) && (_e156 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e146 = wired_advanced_fog_enabled_u0028_();
    if !(_e146) {
        return 0f;
    }
    let _e149 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e149, 0.000001f));
    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e154 + 0.5f));
    let _e157 = fogType_1;
    if (_e157 == 1i) {
        let _e161 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e161 <= 0f) {
            return 0f;
        }
        let _e163 = viewDepth;
        let _e166 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e163 / _e166), 0f, 1f);
    }
    let _e171 = unnamed.advancedFogColorDensity[3u];
    let _e173 = viewDepth;
    opticalDepth = (max(_e171, 0f) * _e173);
    let _e175 = fogType_1;
    if (_e175 == 2i) {
        let _e177 = opticalDepth;
        return clamp((1f - exp(-(_e177))), 0f, 1f);
    }
    let _e182 = opticalDepth;
    let _e183 = opticalDepth;
    return clamp((1f - exp(-((_e182 * _e183)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e149 = (*cosTheta);
    t = (1f - _e149);
    let _e151 = t;
    let _e152 = t;
    t2_ = (_e151 * _e152);
    let _e154 = (*roughness);
    let _e157 = (*F0_);
    Fmax = max(vec3((1f - _e154)), _e157);
    let _e159 = (*F0_);
    let _e160 = Fmax;
    let _e161 = (*F0_);
    let _e163 = t2_;
    let _e164 = t2_;
    let _e166 = t;
    return (_e159 + ((_e160 - _e161) * ((_e163 * _e164) * _e166)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e146 = (*rgb);
    let _e149 = unnamed.worldLightParams[0u];
    boosted = (_e146 * _e149);
    let _e152 = boosted[0u];
    let _e154 = boosted[1u];
    let _e156 = boosted[2u];
    peak = max(_e152, max(_e154, _e156));
    let _e159 = peak;
    if (_e159 > 1f) {
        let _e161 = peak;
        let _e162 = boosted;
        boosted = (_e162 / vec3(_e161));
    }
    let _e165 = boosted;
    return _e165;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e147 = (*c);
    (*c) = max(_e147, vec3<f32>(0f, 0f, 0f));
    let _e149 = (*c);
    cutoff = (_e149 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e151 = (*c);
    lo = (_e151 / vec3(12.92f));
    let _e154 = (*c);
    hi = pow(((_e154 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e159 = hi;
    let _e160 = lo;
    let _e161 = cutoff;
    return mix(_e159, _e160, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e161));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e149 = (*role);
    let _e151 = (*role);
    let _e156 = unnamed.packed_indices[(_e149 / 4u)][(_e151 % 4u)];
    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e171 = (*uv);
    let _e172 = textureSample(wired_bindless_images[(_e156 & 4095u)], wired_bindless_samplers[((_e166 >> bitcast<u32>(12i)) & 255u)], _e171);
    c_1 = _e172;
    let _e173 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e173))) == 0i) {
        let _e178 = c_1;
        param = _e178.xyz;
        let _e180 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e180.x;
        c_1[1u] = _e180.y;
        c_1[2u] = _e180.z;
    }
    let _e187 = (*slot);
    if (lightmap_slot == (_e187 + 1i)) {
        let _e190 = c_1;
        param_1 = _e190.xyz;
        let _e192 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e192.x;
        c_1[1u] = _e192.y;
        c_1[2u] = _e192.z;
    }
    let _e199 = c_1;
    return _e199;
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

    let _e211 = (*lower);
    lo_1 = _e211.xyz;
    let _e213 = (*upper);
    hi_1 = _e213.xyz;
    let _e215 = (*ray);
    let _e218 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e215)) / max(abs(_e218), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e222 = lo_1;
    let _e223 = (*eye);
    let _e225 = inv;
    a = ((_e222 - _e223) * _e225);
    let _e227 = hi_1;
    let _e228 = (*eye);
    let _e230 = inv;
    b = ((_e227 - _e228) * _e230);
    let _e232 = a;
    let _e233 = b;
    nearT = min(_e232, _e233);
    let _e235 = a;
    let _e236 = b;
    farT = max(_e235, _e236);
    let _e239 = nearT[0u];
    let _e241 = nearT[1u];
    let _e243 = nearT[2u];
    enter = max(0f, max(_e239, max(_e241, _e243)));
    let _e248 = farT[0u];
    let _e250 = farT[1u];
    let _e252 = farT[2u];
    leave = min(1f, min(_e248, min(_e250, _e252)));
    let _e256 = leave;
    let _e257 = enter;
    if (_e256 <= _e257) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e260 = (*lower)[3u];
    let _e262 = scale;
    p = floor((vec4(_e260) / _e262));
    let _e266 = (*upper)[3u];
    let _e268 = scale;
    q = floor((vec4(_e266) / _e268));
    let _e271 = p;
    let _e272 = p;
    p = ((_e271 - (floor((_e272 / vec4(64f))) * 64f)) / vec4(63f));
    let _e280 = q;
    let _e281 = q;
    q = ((_e280 - (floor((_e281 / vec4(64f))) * 64f)) / vec4(63f));
    let _e289 = hi_1;
    let _e290 = lo_1;
    extent = ((_e289 - _e290) + vec3<f32>(0f, 0f, 128f));
    let _e293 = lo_1;
    let _e294 = p;
    let _e296 = extent;
    lightA = (_e293 + (_e294.xyz * _e296));
    let _e299 = lo_1;
    let _e300 = q;
    let _e302 = extent;
    lightB = (_e299 + (_e300.xyz * _e302));
    let _e306 = hi_1[2u];
    let _e308 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e306 - _e308) * 0.4f)));
    let _e313 = (*ray);
    distanceToSurface = max(length(_e313), 0.0001f);
    let _e316 = (*ray);
    let _e317 = distanceToSurface;
    direction = (_e316 / vec3(_e317));
    let _e320 = leave;
    let _e321 = enter;
    strideT = ((_e320 - _e321) * 0.25f);
    let _e324 = distanceToSurface;
    let _e325 = strideT;
    let _e327 = (*extinction);
    stepStops = ((_e324 * _e325) * _e327);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e329 = lo_1;
    let _e330 = (*lamp);
    let _e333 = (*lamp)[3u];
    gridLo = max(_e329, (_e330.xyz - vec3(_e333)));
    let _e337 = hi_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridHi = min(_e337, (_e338.xyz + vec3(_e341)));
    let _e345 = gridHi;
    let _e346 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e345 - _e346), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e350 = i;
        if (_e350 < 4i) {
            let _e352 = (*eye);
            let _e353 = (*ray);
            let _e354 = enter;
            let _e355 = i;
            let _e358 = strideT;
            pos = (_e352 + (_e353 * (_e354 + ((f32(_e355) + 0.5f) * _e358))));
            let _e364 = hi_1[2u];
            let _e366 = pos[2u];
            height = max((_e364 - _e366), 0f);
            let _e369 = pos;
            fold = sin(dot(_e369, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e372 = fold;
            let _e373 = pos;
            let _e375 = fold;
            strata = (_e372 * sin((dot(_e373, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e375)));
            let _e379 = height;
            let _e380 = strata;
            layer = max(0f, (_e379 * (1f + (0.32f * _e380))));
            let _e385 = edge;
            let _e386 = layer;
            let _e388 = height;
            let _e394 = strata;
            density = ((smoothstep(0f, _e385, _e386) * (0.78f + (0.42f * min((_e388 / 64f), 1f)))) * (1f + (0.22f * _e394)));
            let _e398 = transmission;
            let _e399 = stepStops;
            let _e401 = density;
            nextT = (_e398 * exp2((-(_e399) * _e401)));
            let _e405 = lightA;
            let _e406 = pos;
            da = (_e405 - _e406);
            let _e408 = lightB;
            let _e409 = pos;
            db = (_e408 - _e409);
            let _e411 = da;
            let _e412 = da;
            fallA = (16384f / (16384f + dot(_e411, _e412)));
            let _e416 = db;
            let _e417 = db;
            fallB = (16384f / (16384f + dot(_e416, _e417)));
            let _e422 = p[3u];
            let _e423 = fallA;
            let _e425 = direction;
            let _e426 = da;
            let _e429 = fallA;
            let _e436 = q[3u];
            let _e437 = fallB;
            let _e439 = direction;
            let _e440 = db;
            let _e443 = fallB;
            direct = (((_e422 * _e423) * (1f + (((0.65f * dot(_e425, _e426)) * sqrt(_e429)) / 128f))) + ((_e436 * _e437) * (1f + (((0.65f * dot(_e439, _e440)) * sqrt(_e443)) / 128f))));
            let _e451 = p[3u];
            let _e453 = q[3u];
            let _e457 = direct;
            source = ((1f - (0.12f * max(_e451, _e453))) + (1.1f * _e457));
            let _e460 = transmission;
            let _e461 = nextT;
            let _e463 = source;
            let _e465 = scatter;
            scatter = (_e465 + ((_e460 - _e461) * _e463));
            let _e467 = (*lamp);
            let _e469 = pos;
            toLamp = (_e467.xyz - _e469);
            let _e471 = toLamp;
            let _e472 = toLamp;
            d2_ = dot(_e471, _e472);
            let _e475 = (*lamp)[3u];
            let _e476 = (_e475 > 0f);
            phi_680_ = _e476;
            if _e476 {
                let _e477 = d2_;
                let _e479 = (*lamp)[3u];
                let _e481 = (*lamp)[3u];
                phi_680_ = (_e477 < (_e479 * _e481));
            }
            let _e485 = phi_680_;
            if _e485 {
                let _e486 = pos;
                let _e487 = gridLo;
                let _e489 = gridScale;
                uv_1 = clamp((((_e486 - _e487) * _e489) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e493 = uv_1;
                cell = min(floor(_e493), vec3<f32>(6f, 6f, 1f));
                let _e496 = uv_1;
                let _e497 = cell;
                w = (_e496 - _e497);
                let _e500 = cell[0u];
                x = i32(_e500);
                let _e502 = x;
                if (_e502 < 4i) {
                    let _e504 = x;
                    let _e507 = (*maskA)[(_e504 & 3i)];
                    local = _e507;
                } else {
                    let _e508 = x;
                    let _e511 = (*maskB)[(_e508 & 3i)];
                    local = _e511;
                }
                let _e512 = local;
                a0_ = _e512;
                let _e513 = x;
                if (_e513 < 3i) {
                    let _e515 = x;
                    let _e519 = (*maskA)[((_e515 + 1i) & 3i)];
                    local_1 = _e519;
                } else {
                    let _e520 = x;
                    let _e524 = (*maskB)[((_e520 + 1i) & 3i)];
                    local_1 = _e524;
                }
                let _e525 = local_1;
                a1_ = _e525;
                let _e526 = a0_;
                let _e527 = a1_;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e532 = cell[1u];
                let _e535 = cell[2u];
                packedBits = ((vec4<f32>(_e526, _e527, _e528, _e529) * exp2((-(_e532) - (8f * _e535)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e541 = packedBits;
                bits = floor(_e541);
                let _e543 = bits;
                shifted = floor((_e543 * 0.5f));
                let _e546 = bits;
                let _e547 = shifted;
                let _e550 = shifted;
                let _e551 = shifted;
                let _e557 = w[1u];
                vis = mix((_e546 - (_e547 * 2f)), (_e550 - (floor((_e551 * 0.5f)) * 2f)), vec4(_e557));
                let _e560 = vis;
                let _e562 = vis;
                let _e565 = w[0u];
                slices = mix(_e560.xz, _e562.yw, vec2(_e565));
                let _e569 = slices[0u];
                let _e571 = slices[1u];
                let _e573 = w[2u];
                visibility = mix(_e569, _e571, _e573);
                let _e575 = d2_;
                let _e577 = (*lamp)[3u];
                let _e579 = (*lamp)[3u];
                radial = (1f - (_e575 / (_e577 * _e579)));
                let _e583 = direction;
                let _e584 = toLamp;
                let _e586 = d2_;
                mu = (dot(_e583, _e584) / sqrt((_e586 + 64f)));
                let _e590 = mu;
                denom = (1.2025f - (0.9f * _e590));
                let _e593 = denom;
                let _e594 = denom;
                phase = (0.7975f / (_e593 * sqrt(_e594)));
                let _e598 = transmission;
                let _e599 = nextT;
                let _e601 = visibility;
                let _e603 = radial;
                let _e605 = radial;
                let _e607 = phase;
                let _e609 = shaft;
                shaft = (_e609 + (((((_e598 - _e599) * _e601) * _e603) * _e605) * _e607));
            }
            let _e611 = nextT;
            transmission = _e611;
            continue;
        } else {
            break;
        }
        continuing {
            let _e612 = i;
            i = (_e612 + 1i);
        }
    }
    let _e614 = transmission;
    let _e615 = scatter;
    let _e616 = shaft;
    return vec3<f32>(_e614, _e615, _e616);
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
    var param_16: f32;
    var param_17: vec3<f32>;
    var param_18: f32;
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
    var phi_1044_: bool;

    let _e200 = unnamed.fogEyeT[3u];
    if (_e200 > 0f) {
        let _e202 = fog_tex_coord_1;
        let _e204 = unnamed.fogEyeT;
        let _e208 = unnamed.fogEyeT;
        param_2 = _e208.xyz;
        param_3 = (_e202 - _e204.xyz);
        let _e211 = unnamed.fogDistanceVector;
        param_4 = _e211;
        let _e213 = unnamed.fogDepthVector;
        param_5 = _e213;
        let _e216 = unnamed.fogEyeT[3u];
        param_6 = _e216;
        let _e218 = unnamed.fogLamp;
        param_7 = _e218;
        let _e220 = unnamed.fogMaskA;
        param_8 = _e220;
        let _e222 = unnamed.fogMaskB;
        param_9 = _e222;
        let _e223 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e223;
        let _e225 = transfer[0u];
        opacity = (1f - _e225);
        let _e228 = unnamed.fogColor;
        let _e231 = transfer[1u];
        let _e234 = unnamed.fogRgb;
        let _e237 = transfer[2u];
        let _e240 = opacity;
        let _e243 = (((_e228.xyz * _e231) + (_e234.xyz * _e237)) / vec3(max(_e240, 0.000001f)));
        let _e244 = opacity;
        let _e247 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e243.x, _e243.y, _e243.z, (_e244 * _e247));
    } else {
        let _e256 = unnamed.packed_indices[0i][3u];
        let _e262 = unnamed.packed_indices[0i][3u];
        let _e267 = fog_tex_coord_1;
        let _e269 = textureSample(wired_bindless_images[(_e256 & 4095u)], wired_bindless_samplers[((_e262 >> bitcast<u32>(12i)) & 255u)], _e267.xy);
        let _e271 = unnamed.fogColor;
        fog = (_e269 * _e271);
    }
    param_10 = 0u;
    let _e273 = frag_tex_coord0_1;
    param_11 = _e273;
    param_12 = 0i;
    let _e274 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e274;
    param_13 = 1u;
    let _e275 = frag_tex_coord1_1;
    param_14 = _e275;
    param_15 = 1i;
    let _e276 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e276;
    if override_type_3_ {
        let _e277 = sampledColor1_;
        local_2 = _e277.xyz;
    } else {
        let _e279 = sampledColor0_;
        local_2 = _e279.xyz;
    }
    let _e281 = local_2;
    materialAlbedo = _e281;
    let _e282 = sampledColor0_;
    color0_ = _e282;
    if override_type_3_1 {
        let _e283 = sampledColor1_;
        color1_ = _e283;
        let _e284 = color0_;
        let _e286 = color1_;
        let _e288 = (_e284.xyz + _e286.xyz);
        let _e290 = color0_[3u];
        let _e292 = color1_[3u];
        base = vec4<f32>(_e288.x, _e288.y, _e288.z, (_e290 * _e292));
    } else {
        if override_type_3_2 {
            let _e298 = sampledColor1_;
            color1_1 = _e298;
            let _e299 = color0_;
            let _e301 = color1_1;
            let _e303 = (_e299.xyz + _e301.xyz);
            let _e305 = color0_[3u];
            let _e307 = color1_1[3u];
            base = vec4<f32>(_e303.x, _e303.y, _e303.z, (_e305 * _e307));
        } else {
            let _e313 = sampledColor1_;
            color1_2 = _e313;
            let _e314 = color0_;
            let _e316 = color1_2;
            let _e318 = (_e314.xyz * _e316.xyz);
            base[0u] = _e318.x;
            base[1u] = _e318.y;
            base[2u] = _e318.z;
            let _e326 = color0_[3u];
            let _e328 = color1_2[3u];
            base[3u] = (_e326 * _e328);
        }
    }
    phi_1044_ = override_type_3_3;
    if override_type_3_3 {
        let _e332 = unnamed.worldLightParams;
        phi_1044_ = any((_e332.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e337 = phi_1044_;
    if _e337 {
        let _e340 = unnamed.worldLightParams[1u];
        wetness = clamp(_e340, 0f, 1f);
        let _e344 = unnamed.worldLightParams[2u];
        frost = clamp(_e344, 0f, 1f);
        let _e346 = base;
        luminance = dot(_e346.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e349 = wetness;
        let _e351 = base;
        let _e353 = (_e351.xyz * mix(1f, 0.82f, _e349));
        base[0u] = _e353.x;
        base[1u] = _e353.y;
        base[2u] = _e353.z;
        let _e360 = base;
        let _e362 = luminance;
        let _e364 = luminance;
        let _e366 = luminance;
        let _e368 = frost;
        let _e371 = mix(_e360.xyz, vec3<f32>((_e362 * 0.88f), (_e364 * 0.94f), _e366), vec3((_e368 * 0.55f)));
        base[0u] = _e371.x;
        base[1u] = _e371.y;
        base[2u] = _e371.z;
        let _e378 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e378).z);
        let _e384 = unnamed.worldLightParams[3u];
        let _e386 = upward;
        snowCoverage = (clamp(_e384, 0f, 1f) * _e386);
        let _e388 = base;
        let _e390 = snowCoverage;
        let _e393 = mix(_e388.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e390 * 0.82f)));
        base[0u] = _e393.x;
        base[1u] = _e393.y;
        base[2u] = _e393.z;
    }
    let _e402 = unnamed.materialFactors[0u];
    if (_e402 >= 0f) {
        let _e405 = unnamed.materialBaseColor;
        let _e406 = base;
        base = (_e406 * _e405);
    }
    let _e408 = color0_;
    let _e411 = unnamed.emissionRadiance;
    let _e414 = base;
    let _e416 = (_e414.xyz + (_e408.xyz * _e411.xyz));
    base[0u] = _e416.x;
    base[1u] = _e416.y;
    base[2u] = _e416.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e426 = unnamed.packed_indices[2i][0u];
            let _e432 = unnamed.packed_indices[2i][0u];
            let _e437 = frag_tex_coord0_1;
            let _e438 = textureSample(wired_bindless_images[(_e426 & 4095u)], wired_bindless_samplers[((_e432 >> bitcast<u32>(12i)) & 255u)], _e437);
            local_3 = _e438.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e440 = local_3;
        orm = _e440;
        let _e442 = orm[0u];
        let _e445 = unnamed.materialFactors[2u];
        ao = mix(1f, _e442, clamp(_e445, 0f, 1f));
        let _e449 = orm[1u];
        let _e452 = unnamed.materialFactors[1u];
        let _e456 = unnamed.worldLightParams[1u];
        let _e461 = unnamed.worldLightParams[2u];
        let _e466 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e449 * _e452) - (0.35f * _e456)) + (0.3f * _e461)) + (0.4f * _e466)), 0.04f, 1f);
        let _e471 = orm[2u];
        let _e474 = unnamed.materialFactors[0u];
        metalness = clamp((_e471 * _e474), 0f, 1f);
        let _e477 = ibl_N_1;
        ibl_n = normalize(_e477);
        let _e479 = ibl_V_1;
        ibl_v = normalize(_e479);
        let _e481 = materialAlbedo;
        let _e483 = unnamed.materialBaseColor;
        let _e486 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e481 * _e483.xyz), vec3(_e486));
        let _e489 = ibl_n;
        let _e490 = ibl_v;
        NdotV = max(dot(_e489, _e490), 0f);
        let _e493 = NdotV;
        param_16 = _e493;
        let _e494 = F0_1;
        param_17 = _e494;
        let _e495 = roughness_1;
        param_18 = _e495;
        let _e496 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_16), (&param_17), (&param_18));
        F_amb = _e496;
        let _e497 = ibl_v;
        let _e499 = ibl_n;
        R = reflect(-(_e497), _e499);
        let _e503 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e503, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e505 = environmentBlend;
        if (_e505 < 1f) {
            let _e507 = R;
            let _e508 = roughness_1;
            let _e509 = textureNumLevels(previousRadianceCube);
            let _e514 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e507, (_e508 * f32((i32(_e509) - 1i))));
            previousPrefiltered = _e514.xyz;
        }
        let _e516 = previousPrefiltered;
        prefiltered = _e516;
        let _e517 = environmentBlend;
        if (_e517 > 0f) {
            let _e519 = R;
            let _e520 = roughness_1;
            let _e521 = textureNumLevels(radianceCube);
            let _e526 = textureSampleLevel(radianceCube, radianceCube_sampler, _e519, (_e520 * f32((i32(_e521) - 1i))));
            currentPrefiltered = _e526.xyz;
            let _e528 = environmentBlend;
            if (_e528 == 1f) {
                let _e530 = currentPrefiltered;
                local_4 = _e530;
            } else {
                let _e531 = previousPrefiltered;
                let _e532 = currentPrefiltered;
                let _e533 = environmentBlend;
                local_4 = mix(_e531, _e532, vec3(_e533));
            }
            let _e536 = local_4;
            prefiltered = _e536;
        }
        let _e537 = NdotV;
        let _e538 = roughness_1;
        let _e540 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e537, _e538), 0f);
        envBRDF = _e540.xy;
        let _e542 = prefiltered;
        let _e543 = F_amb;
        let _e545 = envBRDF[0u];
        let _e548 = envBRDF[1u];
        let _e552 = ao;
        specularIBL = ((_e542 * ((_e543 * _e545) + vec3(_e548))) * _e552);
        let _e554 = gl_FragCoord_1;
        let _e556 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e554.xy / vec2<f32>(vec2<i32>(_e556)));
        let _e560 = gtaoUV;
        let _e561 = textureSample(gtaoMap, gtaoMap_sampler, _e560);
        gtao_vis = _e561.x;
        let _e563 = gtao_vis;
        let _e564 = specularIBL;
        specularIBL = (_e564 * _e563);
        let _e566 = specularIBL;
        let _e567 = base;
        let _e569 = (_e567.xyz + _e566);
        base[0u] = _e569.x;
        base[1u] = _e569.y;
        base[2u] = _e569.z;
    }
    let _e576 = wired_advanced_fog_enabled_u0028_();
    if _e576 {
        let _e577 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e577;
        if override_type_3_6 {
            let _e578 = fogAmount;
            let _e580 = base;
            let _e582 = (_e580.xyz * (1f - _e578));
            base[0u] = _e582.x;
            base[1u] = _e582.y;
            base[2u] = _e582.z;
        } else {
            if override_type_3_7 {
                let _e589 = fogAmount;
                let _e591 = base;
                base = (_e591 * (1f - _e589));
            } else {
                if override_type_3_8 {
                    let _e593 = fogAmount;
                    let _e596 = base[3u];
                    base[3u] = (_e596 * (1f - _e593));
                } else {
                    let _e599 = base;
                    let _e602 = unnamed.advancedFogColorDensity;
                    let _e604 = fogAmount;
                    let _e606 = mix(_e599.xyz, _e602.xyz, vec3(_e604));
                    base[0u] = _e606.x;
                    base[1u] = _e606.y;
                    base[2u] = _e606.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e613 = base;
            let _e616 = fog[3u];
            let _e618 = (_e613.xyz * (1f - _e616));
            base[0u] = _e618.x;
            base[1u] = _e618.y;
            base[2u] = _e618.z;
        } else {
            if override_type_3_10 {
                let _e625 = base;
                let _e627 = fog[3u];
                base = (_e625 * (1f - _e627));
            } else {
                if override_type_3_11 {
                    let _e631 = base[3u];
                    let _e633 = fog[3u];
                    base[3u] = (_e631 * (1f - _e633));
                } else {
                    let _e637 = base;
                    let _e638 = fog;
                    let _e640 = fog[3u];
                    base = mix(_e637, _e638, vec4(_e640));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e644 = base[3u];
        if (_e644 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e646 = base;
            let _e648 = base;
            if (dot(_e646.xyz, _e648.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e652 = base;
    out_color = _e652;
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
