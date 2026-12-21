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

    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e154 + 0.5f));
    let _e159 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e161 = fogType;
    let _e164 = fogType;
    return (((_e159 > 0.5f) && (_e161 >= 1i)) && (_e164 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e154 = wired_advanced_fog_enabled_u0028_();
    if !(_e154) {
        return 0f;
    }
    let _e157 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e157, 0.000001f));
    let _e162 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e162 + 0.5f));
    let _e165 = fogType_1;
    if (_e165 == 1i) {
        let _e169 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e169 <= 0f) {
            return 0f;
        }
        let _e171 = viewDepth;
        let _e174 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e171 / _e174), 0f, 1f);
    }
    let _e179 = unnamed.advancedFogColorDensity[3u];
    let _e181 = viewDepth;
    opticalDepth = (max(_e179, 0f) * _e181);
    let _e183 = fogType_1;
    if (_e183 == 2i) {
        let _e185 = opticalDepth;
        return clamp((1f - exp(-(_e185))), 0f, 1f);
    }
    let _e190 = opticalDepth;
    let _e191 = opticalDepth;
    return clamp((1f - exp(-((_e190 * _e191)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e157 = (*cosTheta);
    t = (1f - _e157);
    let _e159 = t;
    let _e160 = t;
    t2_ = (_e159 * _e160);
    let _e162 = (*roughness);
    let _e165 = (*F0_);
    Fmax = max(vec3((1f - _e162)), _e165);
    let _e167 = (*F0_);
    let _e168 = Fmax;
    let _e169 = (*F0_);
    let _e171 = t2_;
    let _e172 = t2_;
    let _e174 = t;
    return (_e167 + ((_e168 - _e169) * ((_e171 * _e172) * _e174)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e154 = (*rgb);
    let _e157 = unnamed.worldLightParams[0u];
    boosted = (_e154 * _e157);
    let _e160 = boosted[0u];
    let _e162 = boosted[1u];
    let _e164 = boosted[2u];
    peak = max(_e160, max(_e162, _e164));
    let _e167 = peak;
    if (_e167 > 1f) {
        let _e169 = peak;
        let _e170 = boosted;
        boosted = (_e170 / vec3(_e169));
    }
    let _e173 = boosted;
    return _e173;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e155 = (*c);
    (*c) = max(_e155, vec3<f32>(0f, 0f, 0f));
    let _e157 = (*c);
    cutoff = (_e157 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e159 = (*c);
    lo = (_e159 / vec3(12.92f));
    let _e162 = (*c);
    hi = pow(((_e162 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e167 = hi;
    let _e168 = lo;
    let _e169 = cutoff;
    return mix(_e167, _e168, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e169));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e157 = (*role);
    let _e159 = (*role);
    let _e164 = unnamed.packed_indices[(_e157 / 4u)][(_e159 % 4u)];
    let _e167 = (*role);
    let _e169 = (*role);
    let _e174 = unnamed.packed_indices[(_e167 / 4u)][(_e169 % 4u)];
    let _e179 = (*uv);
    let _e180 = textureSample(wired_bindless_images[(_e164 & 4095u)], wired_bindless_samplers[((_e174 >> bitcast<u32>(12i)) & 255u)], _e179);
    c_1 = _e180;
    let _e181 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e181))) == 0i) {
        let _e186 = c_1;
        param = _e186.xyz;
        let _e188 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e188.x;
        c_1[1u] = _e188.y;
        c_1[2u] = _e188.z;
    }
    let _e195 = (*slot);
    if (lightmap_slot == (_e195 + 1i)) {
        let _e198 = c_1;
        param_1 = _e198.xyz;
        let _e200 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e200.x;
        c_1[1u] = _e200.y;
        c_1[2u] = _e200.z;
    }
    let _e207 = c_1;
    return _e207;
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

    let _e219 = (*lower);
    lo_1 = _e219.xyz;
    let _e221 = (*upper);
    hi_1 = _e221.xyz;
    let _e223 = (*ray);
    let _e226 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e223)) / max(abs(_e226), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e230 = lo_1;
    let _e231 = (*eye);
    let _e233 = inv;
    a = ((_e230 - _e231) * _e233);
    let _e235 = hi_1;
    let _e236 = (*eye);
    let _e238 = inv;
    b = ((_e235 - _e236) * _e238);
    let _e240 = a;
    let _e241 = b;
    nearT = min(_e240, _e241);
    let _e243 = a;
    let _e244 = b;
    farT = max(_e243, _e244);
    let _e247 = nearT[0u];
    let _e249 = nearT[1u];
    let _e251 = nearT[2u];
    enter = max(0f, max(_e247, max(_e249, _e251)));
    let _e256 = farT[0u];
    let _e258 = farT[1u];
    let _e260 = farT[2u];
    leave = min(1f, min(_e256, min(_e258, _e260)));
    let _e264 = leave;
    let _e265 = enter;
    if (_e264 <= _e265) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e268 = (*lower)[3u];
    let _e270 = scale;
    p = floor((vec4(_e268) / _e270));
    let _e274 = (*upper)[3u];
    let _e276 = scale;
    q = floor((vec4(_e274) / _e276));
    let _e279 = p;
    let _e280 = p;
    p = ((_e279 - (floor((_e280 / vec4(64f))) * 64f)) / vec4(63f));
    let _e288 = q;
    let _e289 = q;
    q = ((_e288 - (floor((_e289 / vec4(64f))) * 64f)) / vec4(63f));
    let _e297 = hi_1;
    let _e298 = lo_1;
    extent = ((_e297 - _e298) + vec3<f32>(0f, 0f, 128f));
    let _e301 = lo_1;
    let _e302 = p;
    let _e304 = extent;
    lightA = (_e301 + (_e302.xyz * _e304));
    let _e307 = lo_1;
    let _e308 = q;
    let _e310 = extent;
    lightB = (_e307 + (_e308.xyz * _e310));
    let _e314 = hi_1[2u];
    let _e316 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e314 - _e316) * 0.4f)));
    let _e321 = (*ray);
    distanceToSurface = max(length(_e321), 0.0001f);
    let _e324 = (*ray);
    let _e325 = distanceToSurface;
    direction = (_e324 / vec3(_e325));
    let _e328 = leave;
    let _e329 = enter;
    strideT = ((_e328 - _e329) * 0.25f);
    let _e332 = distanceToSurface;
    let _e333 = strideT;
    let _e335 = (*extinction);
    stepStops = ((_e332 * _e333) * _e335);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e337 = lo_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridLo = max(_e337, (_e338.xyz - vec3(_e341)));
    let _e345 = hi_1;
    let _e346 = (*lamp);
    let _e349 = (*lamp)[3u];
    gridHi = min(_e345, (_e346.xyz + vec3(_e349)));
    let _e353 = gridHi;
    let _e354 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e353 - _e354), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e358 = i;
        if (_e358 < 4i) {
            let _e360 = (*eye);
            let _e361 = (*ray);
            let _e362 = enter;
            let _e363 = i;
            let _e366 = strideT;
            pos = (_e360 + (_e361 * (_e362 + ((f32(_e363) + 0.5f) * _e366))));
            let _e372 = hi_1[2u];
            let _e374 = pos[2u];
            height = max((_e372 - _e374), 0f);
            let _e377 = pos;
            fold = sin(dot(_e377, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e380 = fold;
            let _e381 = pos;
            let _e383 = fold;
            strata = (_e380 * sin((dot(_e381, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e383)));
            let _e387 = height;
            let _e388 = strata;
            layer = max(0f, (_e387 * (1f + (0.32f * _e388))));
            let _e393 = edge;
            let _e394 = layer;
            let _e396 = height;
            let _e402 = strata;
            density = ((smoothstep(0f, _e393, _e394) * (0.78f + (0.42f * min((_e396 / 64f), 1f)))) * (1f + (0.22f * _e402)));
            let _e406 = transmission;
            let _e407 = stepStops;
            let _e409 = density;
            nextT = (_e406 * exp2((-(_e407) * _e409)));
            let _e413 = lightA;
            let _e414 = pos;
            da = (_e413 - _e414);
            let _e416 = lightB;
            let _e417 = pos;
            db = (_e416 - _e417);
            let _e419 = da;
            let _e420 = da;
            fallA = (16384f / (16384f + dot(_e419, _e420)));
            let _e424 = db;
            let _e425 = db;
            fallB = (16384f / (16384f + dot(_e424, _e425)));
            let _e430 = p[3u];
            let _e431 = fallA;
            let _e433 = direction;
            let _e434 = da;
            let _e437 = fallA;
            let _e444 = q[3u];
            let _e445 = fallB;
            let _e447 = direction;
            let _e448 = db;
            let _e451 = fallB;
            direct = (((_e430 * _e431) * (1f + (((0.65f * dot(_e433, _e434)) * sqrt(_e437)) / 128f))) + ((_e444 * _e445) * (1f + (((0.65f * dot(_e447, _e448)) * sqrt(_e451)) / 128f))));
            let _e459 = p[3u];
            let _e461 = q[3u];
            let _e465 = direct;
            source = ((1f - (0.12f * max(_e459, _e461))) + (1.1f * _e465));
            let _e468 = transmission;
            let _e469 = nextT;
            let _e471 = source;
            let _e473 = scatter;
            scatter = (_e473 + ((_e468 - _e469) * _e471));
            let _e475 = (*lamp);
            let _e477 = pos;
            toLamp = (_e475.xyz - _e477);
            let _e479 = toLamp;
            let _e480 = toLamp;
            d2_ = dot(_e479, _e480);
            let _e483 = (*lamp)[3u];
            let _e484 = (_e483 > 0f);
            phi_680_ = _e484;
            if _e484 {
                let _e485 = d2_;
                let _e487 = (*lamp)[3u];
                let _e489 = (*lamp)[3u];
                phi_680_ = (_e485 < (_e487 * _e489));
            }
            let _e493 = phi_680_;
            if _e493 {
                let _e494 = pos;
                let _e495 = gridLo;
                let _e497 = gridScale;
                uv_1 = clamp((((_e494 - _e495) * _e497) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e501 = uv_1;
                cell = min(floor(_e501), vec3<f32>(6f, 6f, 1f));
                let _e504 = uv_1;
                let _e505 = cell;
                w = (_e504 - _e505);
                let _e508 = cell[0u];
                x = i32(_e508);
                let _e510 = x;
                if (_e510 < 4i) {
                    let _e512 = x;
                    let _e515 = (*maskA)[(_e512 & 3i)];
                    local = _e515;
                } else {
                    let _e516 = x;
                    let _e519 = (*maskB)[(_e516 & 3i)];
                    local = _e519;
                }
                let _e520 = local;
                a0_ = _e520;
                let _e521 = x;
                if (_e521 < 3i) {
                    let _e523 = x;
                    let _e527 = (*maskA)[((_e523 + 1i) & 3i)];
                    local_1 = _e527;
                } else {
                    let _e528 = x;
                    let _e532 = (*maskB)[((_e528 + 1i) & 3i)];
                    local_1 = _e532;
                }
                let _e533 = local_1;
                a1_ = _e533;
                let _e534 = a0_;
                let _e535 = a1_;
                let _e536 = a0_;
                let _e537 = a1_;
                let _e540 = cell[1u];
                let _e543 = cell[2u];
                packedBits = ((vec4<f32>(_e534, _e535, _e536, _e537) * exp2((-(_e540) - (8f * _e543)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e549 = packedBits;
                bits = floor(_e549);
                let _e551 = bits;
                shifted = floor((_e551 * 0.5f));
                let _e554 = bits;
                let _e555 = shifted;
                let _e558 = shifted;
                let _e559 = shifted;
                let _e565 = w[1u];
                vis = mix((_e554 - (_e555 * 2f)), (_e558 - (floor((_e559 * 0.5f)) * 2f)), vec4(_e565));
                let _e568 = vis;
                let _e570 = vis;
                let _e573 = w[0u];
                slices = mix(_e568.xz, _e570.yw, vec2(_e573));
                let _e577 = slices[0u];
                let _e579 = slices[1u];
                let _e581 = w[2u];
                visibility = mix(_e577, _e579, _e581);
                let _e583 = d2_;
                let _e585 = (*lamp)[3u];
                let _e587 = (*lamp)[3u];
                radial = (1f - (_e583 / (_e585 * _e587)));
                let _e591 = direction;
                let _e592 = toLamp;
                let _e594 = d2_;
                mu = (dot(_e591, _e592) / sqrt((_e594 + 64f)));
                let _e598 = mu;
                denom = (1.2025f - (0.9f * _e598));
                let _e601 = denom;
                let _e602 = denom;
                phase = (0.7975f / (_e601 * sqrt(_e602)));
                let _e606 = transmission;
                let _e607 = nextT;
                let _e609 = visibility;
                let _e611 = radial;
                let _e613 = radial;
                let _e615 = phase;
                let _e617 = shaft;
                shaft = (_e617 + (((((_e606 - _e607) * _e609) * _e611) * _e613) * _e615));
            }
            let _e619 = nextT;
            transmission = _e619;
            continue;
        } else {
            break;
        }
        continuing {
            let _e620 = i;
            i = (_e620 + 1i);
        }
    }
    let _e622 = transmission;
    let _e623 = scatter;
    let _e624 = shaft;
    return vec3<f32>(_e622, _e623, _e624);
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
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var sampledColor1_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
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
    var param_18: f32;
    var param_19: vec3<f32>;
    var param_20: f32;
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
    var phi_1161_: bool;

    let _e216 = unnamed.fogEyeT[3u];
    if (_e216 > 0f) {
        let _e218 = fog_tex_coord_1;
        let _e220 = unnamed.fogEyeT;
        let _e224 = unnamed.fogEyeT;
        param_2 = _e224.xyz;
        param_3 = (_e218 - _e220.xyz);
        let _e227 = unnamed.fogDistanceVector;
        param_4 = _e227;
        let _e229 = unnamed.fogDepthVector;
        param_5 = _e229;
        let _e232 = unnamed.fogEyeT[3u];
        param_6 = _e232;
        let _e234 = unnamed.fogLamp;
        param_7 = _e234;
        let _e236 = unnamed.fogMaskA;
        param_8 = _e236;
        let _e238 = unnamed.fogMaskB;
        param_9 = _e238;
        let _e239 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e239;
        let _e241 = transfer[0u];
        opacity = (1f - _e241);
        let _e244 = unnamed.fogColor;
        let _e247 = transfer[1u];
        let _e250 = unnamed.fogRgb;
        let _e253 = transfer[2u];
        let _e256 = opacity;
        let _e259 = (((_e244.xyz * _e247) + (_e250.xyz * _e253)) / vec3(max(_e256, 0.000001f)));
        let _e260 = opacity;
        let _e263 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e259.x, _e259.y, _e259.z, (_e260 * _e263));
    } else {
        let _e272 = unnamed.packed_indices[0i][3u];
        let _e278 = unnamed.packed_indices[0i][3u];
        let _e283 = fog_tex_coord_1;
        let _e285 = textureSample(wired_bindless_images[(_e272 & 4095u)], wired_bindless_samplers[((_e278 >> bitcast<u32>(12i)) & 255u)], _e283.xy);
        let _e287 = unnamed.fogColor;
        fog = (_e285 * _e287);
    }
    let _e289 = frag_color0In_1;
    param_10 = _e289.xyz;
    let _e291 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e293 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e291.x, _e291.y, _e291.z, _e293);
    let _e298 = frag_color1In_1;
    param_11 = _e298.xyz;
    let _e300 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e302 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e300.x, _e300.y, _e300.z, _e302);
    param_12 = 0u;
    let _e307 = frag_tex_coord0_1;
    param_13 = _e307;
    param_14 = 0i;
    let _e308 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e308;
    param_15 = 1u;
    let _e309 = frag_tex_coord1_1;
    param_16 = _e309;
    param_17 = 1i;
    let _e310 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e310;
    if override_type_3_ {
        let _e311 = sampledColor1_;
        local_2 = _e311.xyz;
    } else {
        let _e313 = sampledColor0_;
        local_2 = _e313.xyz;
    }
    let _e315 = local_2;
    materialAlbedo = _e315;
    let _e316 = sampledColor0_;
    let _e317 = frag_color0_;
    color0_ = (_e316 * _e317);
    if override_type_3_3 {
        let _e319 = sampledColor1_;
        let _e320 = frag_color1_;
        color1_ = (_e319 * _e320);
        let _e322 = color0_;
        let _e324 = color1_;
        let _e326 = (_e322.xyz + _e324.xyz);
        let _e328 = color0_[3u];
        let _e330 = color1_[3u];
        base = vec4<f32>(_e326.x, _e326.y, _e326.z, (_e328 * _e330));
    } else {
        if override_type_3_4 {
            let _e336 = sampledColor1_;
            let _e337 = frag_color1_;
            color1_1 = (_e336 * _e337);
            let _e340 = color0_[3u];
            let _e341 = color0_;
            color0_ = (_e341 * _e340);
            let _e344 = color1_1[3u];
            let _e345 = color1_1;
            color1_1 = (_e345 * _e344);
            let _e347 = color0_;
            let _e349 = color1_1;
            let _e351 = (_e347.xyz + _e349.xyz);
            let _e353 = color0_[3u];
            let _e355 = color1_1[3u];
            base = vec4<f32>(_e351.x, _e351.y, _e351.z, (_e353 * _e355));
        } else {
            if override_type_3_5 {
                let _e361 = sampledColor1_;
                let _e362 = frag_color1_;
                color1_2 = (_e361 * _e362);
                let _e365 = color0_[3u];
                let _e367 = color0_;
                color0_ = (_e367 * (1f - _e365));
                let _e370 = color1_2[3u];
                let _e372 = color1_2;
                color1_2 = (_e372 * (1f - _e370));
                let _e374 = color0_;
                let _e376 = color1_2;
                let _e378 = (_e374.xyz + _e376.xyz);
                let _e380 = color0_[3u];
                let _e382 = color1_2[3u];
                base = vec4<f32>(_e378.x, _e378.y, _e378.z, (_e380 * _e382));
            } else {
                if override_type_3_6 {
                    let _e388 = sampledColor1_;
                    let _e389 = frag_color1_;
                    color1_3 = (_e388 * _e389);
                    let _e391 = color0_;
                    let _e392 = color1_3;
                    let _e394 = color1_3[3u];
                    base = mix(_e391, _e392, vec4(_e394));
                } else {
                    if override_type_3_7 {
                        let _e397 = sampledColor1_;
                        let _e398 = frag_color1_;
                        color1_4 = (_e397 * _e398);
                        let _e400 = color1_4;
                        let _e401 = color0_;
                        let _e403 = color1_4[3u];
                        base = mix(_e400, _e401, vec4(_e403));
                    } else {
                        if override_type_3_8 {
                            let _e406 = sampledColor1_;
                            let _e407 = frag_color1_;
                            color1_5 = (_e406 * _e407);
                            let _e409 = color1_5;
                            let _e411 = color1_5[3u];
                            let _e414 = color0_;
                            base = ((_e409 + vec4(_e411)) * _e414);
                        } else {
                            let _e416 = sampledColor1_;
                            let _e417 = frag_color1_;
                            color1_6 = (_e416 * _e417);
                            let _e419 = color0_;
                            let _e421 = color1_6;
                            let _e423 = (_e419.xyz * _e421.xyz);
                            base[0u] = _e423.x;
                            base[1u] = _e423.y;
                            base[2u] = _e423.z;
                            let _e431 = color0_[3u];
                            let _e433 = color1_6[3u];
                            base[3u] = (_e431 * _e433);
                        }
                    }
                }
            }
        }
    }
    phi_1161_ = override_type_3_9;
    if override_type_3_9 {
        let _e437 = unnamed.worldLightParams;
        phi_1161_ = any((_e437.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e442 = phi_1161_;
    if _e442 {
        let _e445 = unnamed.worldLightParams[1u];
        wetness = clamp(_e445, 0f, 1f);
        let _e449 = unnamed.worldLightParams[2u];
        frost = clamp(_e449, 0f, 1f);
        let _e451 = base;
        luminance = dot(_e451.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e454 = wetness;
        let _e456 = base;
        let _e458 = (_e456.xyz * mix(1f, 0.82f, _e454));
        base[0u] = _e458.x;
        base[1u] = _e458.y;
        base[2u] = _e458.z;
        let _e465 = base;
        let _e467 = luminance;
        let _e469 = luminance;
        let _e471 = luminance;
        let _e473 = frost;
        let _e476 = mix(_e465.xyz, vec3<f32>((_e467 * 0.88f), (_e469 * 0.94f), _e471), vec3((_e473 * 0.55f)));
        base[0u] = _e476.x;
        base[1u] = _e476.y;
        base[2u] = _e476.z;
        let _e483 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e483).z);
        let _e489 = unnamed.worldLightParams[3u];
        let _e491 = upward;
        snowCoverage = (clamp(_e489, 0f, 1f) * _e491);
        let _e493 = base;
        let _e495 = snowCoverage;
        let _e498 = mix(_e493.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e495 * 0.82f)));
        base[0u] = _e498.x;
        base[1u] = _e498.y;
        base[2u] = _e498.z;
    }
    let _e507 = unnamed.materialFactors[0u];
    if (_e507 >= 0f) {
        let _e510 = unnamed.materialBaseColor;
        let _e511 = base;
        base = (_e511 * _e510);
    }
    let _e513 = color0_;
    let _e516 = unnamed.emissionRadiance;
    let _e519 = base;
    let _e521 = (_e519.xyz + (_e513.xyz * _e516.xyz));
    base[0u] = _e521.x;
    base[1u] = _e521.y;
    base[2u] = _e521.z;
    if override_type_3_10 {
        if override_type_3_11 {
            let _e531 = unnamed.packed_indices[2i][0u];
            let _e537 = unnamed.packed_indices[2i][0u];
            let _e542 = frag_tex_coord0_1;
            let _e543 = textureSample(wired_bindless_images[(_e531 & 4095u)], wired_bindless_samplers[((_e537 >> bitcast<u32>(12i)) & 255u)], _e542);
            local_3 = _e543.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e545 = local_3;
        orm = _e545;
        let _e547 = orm[0u];
        let _e550 = unnamed.materialFactors[2u];
        ao = mix(1f, _e547, clamp(_e550, 0f, 1f));
        let _e554 = orm[1u];
        let _e557 = unnamed.materialFactors[1u];
        let _e561 = unnamed.worldLightParams[1u];
        let _e566 = unnamed.worldLightParams[2u];
        let _e571 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e554 * _e557) - (0.35f * _e561)) + (0.3f * _e566)) + (0.4f * _e571)), 0.04f, 1f);
        let _e576 = orm[2u];
        let _e579 = unnamed.materialFactors[0u];
        metalness = clamp((_e576 * _e579), 0f, 1f);
        let _e582 = ibl_N_1;
        ibl_n = normalize(_e582);
        let _e584 = ibl_V_1;
        ibl_v = normalize(_e584);
        let _e586 = materialAlbedo;
        let _e588 = unnamed.materialBaseColor;
        let _e591 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e586 * _e588.xyz), vec3(_e591));
        let _e594 = ibl_n;
        let _e595 = ibl_v;
        NdotV = max(dot(_e594, _e595), 0f);
        let _e598 = NdotV;
        param_18 = _e598;
        let _e599 = F0_1;
        param_19 = _e599;
        let _e600 = roughness_1;
        param_20 = _e600;
        let _e601 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_18), (&param_19), (&param_20));
        F_amb = _e601;
        let _e602 = ibl_v;
        let _e604 = ibl_n;
        R = reflect(-(_e602), _e604);
        let _e608 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e608, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e610 = environmentBlend;
        if (_e610 < 1f) {
            let _e612 = R;
            let _e613 = roughness_1;
            let _e614 = textureNumLevels(previousRadianceCube);
            let _e619 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e612, (_e613 * f32((i32(_e614) - 1i))));
            previousPrefiltered = _e619.xyz;
        }
        let _e621 = previousPrefiltered;
        prefiltered = _e621;
        let _e622 = environmentBlend;
        if (_e622 > 0f) {
            let _e624 = R;
            let _e625 = roughness_1;
            let _e626 = textureNumLevels(radianceCube);
            let _e631 = textureSampleLevel(radianceCube, radianceCube_sampler, _e624, (_e625 * f32((i32(_e626) - 1i))));
            currentPrefiltered = _e631.xyz;
            let _e633 = environmentBlend;
            if (_e633 == 1f) {
                let _e635 = currentPrefiltered;
                local_4 = _e635;
            } else {
                let _e636 = previousPrefiltered;
                let _e637 = currentPrefiltered;
                let _e638 = environmentBlend;
                local_4 = mix(_e636, _e637, vec3(_e638));
            }
            let _e641 = local_4;
            prefiltered = _e641;
        }
        let _e642 = NdotV;
        let _e643 = roughness_1;
        let _e645 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e642, _e643), 0f);
        envBRDF = _e645.xy;
        let _e647 = prefiltered;
        let _e648 = F_amb;
        let _e650 = envBRDF[0u];
        let _e653 = envBRDF[1u];
        let _e657 = ao;
        specularIBL = ((_e647 * ((_e648 * _e650) + vec3(_e653))) * _e657);
        let _e659 = gl_FragCoord_1;
        let _e661 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e659.xy / vec2<f32>(vec2<i32>(_e661)));
        let _e665 = gtaoUV;
        let _e666 = textureSample(gtaoMap, gtaoMap_sampler, _e665);
        gtao_vis = _e666.x;
        let _e668 = gtao_vis;
        let _e669 = specularIBL;
        specularIBL = (_e669 * _e668);
        let _e671 = specularIBL;
        let _e672 = base;
        let _e674 = (_e672.xyz + _e671);
        base[0u] = _e674.x;
        base[1u] = _e674.y;
        base[2u] = _e674.z;
    }
    let _e681 = wired_advanced_fog_enabled_u0028_();
    if _e681 {
        let _e682 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e682;
        if override_type_3_12 {
            let _e683 = fogAmount;
            let _e685 = base;
            let _e687 = (_e685.xyz * (1f - _e683));
            base[0u] = _e687.x;
            base[1u] = _e687.y;
            base[2u] = _e687.z;
        } else {
            if override_type_3_13 {
                let _e694 = fogAmount;
                let _e696 = base;
                base = (_e696 * (1f - _e694));
            } else {
                if override_type_3_14 {
                    let _e698 = fogAmount;
                    let _e701 = base[3u];
                    base[3u] = (_e701 * (1f - _e698));
                } else {
                    let _e704 = base;
                    let _e707 = unnamed.advancedFogColorDensity;
                    let _e709 = fogAmount;
                    let _e711 = mix(_e704.xyz, _e707.xyz, vec3(_e709));
                    base[0u] = _e711.x;
                    base[1u] = _e711.y;
                    base[2u] = _e711.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e718 = base;
            let _e721 = fog[3u];
            let _e723 = (_e718.xyz * (1f - _e721));
            base[0u] = _e723.x;
            base[1u] = _e723.y;
            base[2u] = _e723.z;
        } else {
            if override_type_3_16 {
                let _e730 = base;
                let _e732 = fog[3u];
                base = (_e730 * (1f - _e732));
            } else {
                if override_type_3_17 {
                    let _e736 = base[3u];
                    let _e738 = fog[3u];
                    base[3u] = (_e736 * (1f - _e738));
                } else {
                    let _e742 = base;
                    let _e743 = fog;
                    let _e745 = fog[3u];
                    base = mix(_e742, _e743, vec4(_e745));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e749 = base[3u];
        if (_e749 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e751 = base;
            let _e753 = base;
            if (dot(_e751.xyz, _e753.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e757 = base;
    out_color = _e757;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e17 = out_color;
    return _e17;
}
