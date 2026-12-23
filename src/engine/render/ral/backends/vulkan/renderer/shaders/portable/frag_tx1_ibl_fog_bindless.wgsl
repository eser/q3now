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
var<private> frag_color0In_1: vec4<f32>;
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

    let _e147 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e147 + 0.5f));
    let _e152 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e154 = fogType;
    let _e157 = fogType;
    return (((_e152 > 0.5f) && (_e154 >= 1i)) && (_e157 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e147 = wired_advanced_fog_enabled_u0028_();
    if !(_e147) {
        return 0f;
    }
    let _e150 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e150, 0.000001f));
    let _e155 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e155 + 0.5f));
    let _e158 = fogType_1;
    if (_e158 == 1i) {
        let _e162 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e162 <= 0f) {
            return 0f;
        }
        let _e164 = viewDepth;
        let _e167 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e164 / _e167), 0f, 1f);
    }
    let _e172 = unnamed.advancedFogColorDensity[3u];
    let _e174 = viewDepth;
    opticalDepth = (max(_e172, 0f) * _e174);
    let _e176 = fogType_1;
    if (_e176 == 2i) {
        let _e178 = opticalDepth;
        return clamp((1f - exp(-(_e178))), 0f, 1f);
    }
    let _e183 = opticalDepth;
    let _e184 = opticalDepth;
    return clamp((1f - exp(-((_e183 * _e184)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e150 = (*cosTheta);
    t = (1f - _e150);
    let _e152 = t;
    let _e153 = t;
    t2_ = (_e152 * _e153);
    let _e155 = (*roughness);
    let _e158 = (*F0_);
    Fmax = max(vec3((1f - _e155)), _e158);
    let _e160 = (*F0_);
    let _e161 = Fmax;
    let _e162 = (*F0_);
    let _e164 = t2_;
    let _e165 = t2_;
    let _e167 = t;
    return (_e160 + ((_e161 - _e162) * ((_e164 * _e165) * _e167)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e147 = (*rgb);
    let _e150 = unnamed.worldLightParams[0u];
    boosted = (_e147 * _e150);
    let _e153 = boosted[0u];
    let _e155 = boosted[1u];
    let _e157 = boosted[2u];
    peak = max(_e153, max(_e155, _e157));
    let _e160 = peak;
    if (_e160 > 1f) {
        let _e162 = peak;
        let _e163 = boosted;
        boosted = (_e163 / vec3(_e162));
    }
    let _e166 = boosted;
    return _e166;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e148 = (*c);
    (*c) = max(_e148, vec3<f32>(0f, 0f, 0f));
    let _e150 = (*c);
    cutoff = (_e150 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e152 = (*c);
    lo = (_e152 / vec3(12.92f));
    let _e155 = (*c);
    hi = pow(((_e155 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e160 = hi;
    let _e161 = lo;
    let _e162 = cutoff;
    return mix(_e160, _e161, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e162));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e150 = (*role);
    let _e152 = (*role);
    let _e157 = unnamed.packed_indices[(_e150 / 4u)][(_e152 % 4u)];
    let _e160 = (*role);
    let _e162 = (*role);
    let _e167 = unnamed.packed_indices[(_e160 / 4u)][(_e162 % 4u)];
    let _e172 = (*uv);
    let _e173 = textureSample(wired_bindless_images[(_e157 & 4095u)], wired_bindless_samplers[((_e167 >> bitcast<u32>(12i)) & 255u)], _e172);
    c_1 = _e173;
    let _e174 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e174))) == 0i) {
        let _e179 = c_1;
        param = _e179.xyz;
        let _e181 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e181.x;
        c_1[1u] = _e181.y;
        c_1[2u] = _e181.z;
    }
    let _e188 = (*slot);
    if (lightmap_slot == (_e188 + 1i)) {
        let _e191 = c_1;
        param_1 = _e191.xyz;
        let _e193 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e193.x;
        c_1[1u] = _e193.y;
        c_1[2u] = _e193.z;
    }
    let _e200 = c_1;
    return _e200;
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

    let _e212 = (*lower);
    lo_1 = _e212.xyz;
    let _e214 = (*upper);
    hi_1 = _e214.xyz;
    let _e216 = (*ray);
    let _e219 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e216)) / max(abs(_e219), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e223 = lo_1;
    let _e224 = (*eye);
    let _e226 = inv;
    a = ((_e223 - _e224) * _e226);
    let _e228 = hi_1;
    let _e229 = (*eye);
    let _e231 = inv;
    b = ((_e228 - _e229) * _e231);
    let _e233 = a;
    let _e234 = b;
    nearT = min(_e233, _e234);
    let _e236 = a;
    let _e237 = b;
    farT = max(_e236, _e237);
    let _e240 = nearT[0u];
    let _e242 = nearT[1u];
    let _e244 = nearT[2u];
    enter = max(0f, max(_e240, max(_e242, _e244)));
    let _e249 = farT[0u];
    let _e251 = farT[1u];
    let _e253 = farT[2u];
    leave = min(1f, min(_e249, min(_e251, _e253)));
    let _e257 = leave;
    let _e258 = enter;
    if (_e257 <= _e258) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e261 = (*lower)[3u];
    let _e263 = scale;
    p = floor((vec4(_e261) / _e263));
    let _e267 = (*upper)[3u];
    let _e269 = scale;
    q = floor((vec4(_e267) / _e269));
    let _e272 = p;
    let _e273 = p;
    p = ((_e272 - (floor((_e273 / vec4(64f))) * 64f)) / vec4(63f));
    let _e281 = q;
    let _e282 = q;
    q = ((_e281 - (floor((_e282 / vec4(64f))) * 64f)) / vec4(63f));
    let _e290 = hi_1;
    let _e291 = lo_1;
    extent = ((_e290 - _e291) + vec3<f32>(0f, 0f, 128f));
    let _e294 = lo_1;
    let _e295 = p;
    let _e297 = extent;
    lightA = (_e294 + (_e295.xyz * _e297));
    let _e300 = lo_1;
    let _e301 = q;
    let _e303 = extent;
    lightB = (_e300 + (_e301.xyz * _e303));
    let _e307 = hi_1[2u];
    let _e309 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e307 - _e309) * 0.4f)));
    let _e314 = (*ray);
    distanceToSurface = max(length(_e314), 0.0001f);
    let _e317 = (*ray);
    let _e318 = distanceToSurface;
    direction = (_e317 / vec3(_e318));
    let _e321 = leave;
    let _e322 = enter;
    strideT = ((_e321 - _e322) * 0.25f);
    let _e325 = distanceToSurface;
    let _e326 = strideT;
    let _e328 = (*extinction);
    stepStops = ((_e325 * _e326) * _e328);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e330 = lo_1;
    let _e331 = (*lamp);
    let _e334 = (*lamp)[3u];
    gridLo = max(_e330, (_e331.xyz - vec3(_e334)));
    let _e338 = hi_1;
    let _e339 = (*lamp);
    let _e342 = (*lamp)[3u];
    gridHi = min(_e338, (_e339.xyz + vec3(_e342)));
    let _e346 = gridHi;
    let _e347 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e346 - _e347), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e351 = i;
        if (_e351 < 4i) {
            let _e353 = (*eye);
            let _e354 = (*ray);
            let _e355 = enter;
            let _e356 = i;
            let _e359 = strideT;
            pos = (_e353 + (_e354 * (_e355 + ((f32(_e356) + 0.5f) * _e359))));
            let _e365 = hi_1[2u];
            let _e367 = pos[2u];
            height = max((_e365 - _e367), 0f);
            let _e370 = pos;
            fold = sin(dot(_e370, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e373 = fold;
            let _e374 = pos;
            let _e376 = fold;
            strata = (_e373 * sin((dot(_e374, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e376)));
            let _e380 = height;
            let _e381 = strata;
            layer = max(0f, (_e380 * (1f + (0.32f * _e381))));
            let _e386 = edge;
            let _e387 = layer;
            let _e389 = height;
            let _e395 = strata;
            density = ((smoothstep(0f, _e386, _e387) * (0.78f + (0.42f * min((_e389 / 64f), 1f)))) * (1f + (0.22f * _e395)));
            let _e399 = transmission;
            let _e400 = stepStops;
            let _e402 = density;
            nextT = (_e399 * exp2((-(_e400) * _e402)));
            let _e406 = lightA;
            let _e407 = pos;
            da = (_e406 - _e407);
            let _e409 = lightB;
            let _e410 = pos;
            db = (_e409 - _e410);
            let _e412 = da;
            let _e413 = da;
            fallA = (16384f / (16384f + dot(_e412, _e413)));
            let _e417 = db;
            let _e418 = db;
            fallB = (16384f / (16384f + dot(_e417, _e418)));
            let _e423 = p[3u];
            let _e424 = fallA;
            let _e426 = direction;
            let _e427 = da;
            let _e430 = fallA;
            let _e437 = q[3u];
            let _e438 = fallB;
            let _e440 = direction;
            let _e441 = db;
            let _e444 = fallB;
            direct = (((_e423 * _e424) * (1f + (((0.65f * dot(_e426, _e427)) * sqrt(_e430)) / 128f))) + ((_e437 * _e438) * (1f + (((0.65f * dot(_e440, _e441)) * sqrt(_e444)) / 128f))));
            let _e452 = p[3u];
            let _e454 = q[3u];
            let _e458 = direct;
            source = ((1f - (0.12f * max(_e452, _e454))) + (1.1f * _e458));
            let _e461 = transmission;
            let _e462 = nextT;
            let _e464 = source;
            let _e466 = scatter;
            scatter = (_e466 + ((_e461 - _e462) * _e464));
            let _e468 = (*lamp);
            let _e470 = pos;
            toLamp = (_e468.xyz - _e470);
            let _e472 = toLamp;
            let _e473 = toLamp;
            d2_ = dot(_e472, _e473);
            let _e476 = (*lamp)[3u];
            let _e477 = (_e476 > 0f);
            phi_680_ = _e477;
            if _e477 {
                let _e478 = d2_;
                let _e480 = (*lamp)[3u];
                let _e482 = (*lamp)[3u];
                phi_680_ = (_e478 < (_e480 * _e482));
            }
            let _e486 = phi_680_;
            if _e486 {
                let _e487 = pos;
                let _e488 = gridLo;
                let _e490 = gridScale;
                uv_1 = clamp((((_e487 - _e488) * _e490) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e494 = uv_1;
                cell = min(floor(_e494), vec3<f32>(6f, 6f, 1f));
                let _e497 = uv_1;
                let _e498 = cell;
                w = (_e497 - _e498);
                let _e501 = cell[0u];
                x = i32(_e501);
                let _e503 = x;
                if (_e503 < 4i) {
                    let _e505 = x;
                    let _e508 = (*maskA)[(_e505 & 3i)];
                    local = _e508;
                } else {
                    let _e509 = x;
                    let _e512 = (*maskB)[(_e509 & 3i)];
                    local = _e512;
                }
                let _e513 = local;
                a0_ = _e513;
                let _e514 = x;
                if (_e514 < 3i) {
                    let _e516 = x;
                    let _e520 = (*maskA)[((_e516 + 1i) & 3i)];
                    local_1 = _e520;
                } else {
                    let _e521 = x;
                    let _e525 = (*maskB)[((_e521 + 1i) & 3i)];
                    local_1 = _e525;
                }
                let _e526 = local_1;
                a1_ = _e526;
                let _e527 = a0_;
                let _e528 = a1_;
                let _e529 = a0_;
                let _e530 = a1_;
                let _e533 = cell[1u];
                let _e536 = cell[2u];
                packedBits = ((vec4<f32>(_e527, _e528, _e529, _e530) * exp2((-(_e533) - (8f * _e536)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e542 = packedBits;
                bits = floor(_e542);
                let _e544 = bits;
                shifted = floor((_e544 * 0.5f));
                let _e547 = bits;
                let _e548 = shifted;
                let _e551 = shifted;
                let _e552 = shifted;
                let _e558 = w[1u];
                vis = mix((_e547 - (_e548 * 2f)), (_e551 - (floor((_e552 * 0.5f)) * 2f)), vec4(_e558));
                let _e561 = vis;
                let _e563 = vis;
                let _e566 = w[0u];
                slices = mix(_e561.xz, _e563.yw, vec2(_e566));
                let _e570 = slices[0u];
                let _e572 = slices[1u];
                let _e574 = w[2u];
                visibility = mix(_e570, _e572, _e574);
                let _e576 = d2_;
                let _e578 = (*lamp)[3u];
                let _e580 = (*lamp)[3u];
                radial = (1f - (_e576 / (_e578 * _e580)));
                let _e584 = direction;
                let _e585 = toLamp;
                let _e587 = d2_;
                mu = (dot(_e584, _e585) / sqrt((_e587 + 64f)));
                let _e591 = mu;
                denom = (1.2025f - (0.9f * _e591));
                let _e594 = denom;
                let _e595 = denom;
                phase = (0.7975f / (_e594 * sqrt(_e595)));
                let _e599 = transmission;
                let _e600 = nextT;
                let _e602 = visibility;
                let _e604 = radial;
                let _e606 = radial;
                let _e608 = phase;
                let _e610 = shaft;
                shaft = (_e610 + (((((_e599 - _e600) * _e602) * _e604) * _e606) * _e608));
            }
            let _e612 = nextT;
            transmission = _e612;
            continue;
        } else {
            break;
        }
        continuing {
            let _e613 = i;
            i = (_e613 + 1i);
        }
    }
    let _e615 = transmission;
    let _e616 = scatter;
    let _e617 = shaft;
    return vec3<f32>(_e615, _e616, _e617);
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
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var sampledColor1_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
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
    var param_17: f32;
    var param_18: vec3<f32>;
    var param_19: f32;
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
    var phi_1060_: bool;

    let _e203 = unnamed.fogEyeT[3u];
    if (_e203 > 0f) {
        let _e205 = fog_tex_coord_1;
        let _e207 = unnamed.fogEyeT;
        let _e211 = unnamed.fogEyeT;
        param_2 = _e211.xyz;
        param_3 = (_e205 - _e207.xyz);
        let _e214 = unnamed.fogDistanceVector;
        param_4 = _e214;
        let _e216 = unnamed.fogDepthVector;
        param_5 = _e216;
        let _e219 = unnamed.fogEyeT[3u];
        param_6 = _e219;
        let _e221 = unnamed.fogLamp;
        param_7 = _e221;
        let _e223 = unnamed.fogMaskA;
        param_8 = _e223;
        let _e225 = unnamed.fogMaskB;
        param_9 = _e225;
        let _e226 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e226;
        let _e228 = transfer[0u];
        opacity = (1f - _e228);
        let _e231 = unnamed.fogColor;
        let _e234 = transfer[1u];
        let _e237 = unnamed.fogRgb;
        let _e240 = transfer[2u];
        let _e243 = opacity;
        let _e246 = (((_e231.xyz * _e234) + (_e237.xyz * _e240)) / vec3(max(_e243, 0.000001f)));
        let _e247 = opacity;
        let _e250 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e246.x, _e246.y, _e246.z, (_e247 * _e250));
    } else {
        let _e259 = unnamed.packed_indices[0i][3u];
        let _e265 = unnamed.packed_indices[0i][3u];
        let _e270 = fog_tex_coord_1;
        let _e272 = textureSample(wired_bindless_images[(_e259 & 4095u)], wired_bindless_samplers[((_e265 >> bitcast<u32>(12i)) & 255u)], _e270.xy);
        let _e274 = unnamed.fogColor;
        fog = (_e272 * _e274);
    }
    let _e276 = frag_color0In_1;
    param_10 = _e276.xyz;
    let _e278 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e280 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e278.x, _e278.y, _e278.z, _e280);
    param_11 = 0u;
    let _e285 = frag_tex_coord0_1;
    param_12 = _e285;
    param_13 = 0i;
    let _e286 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e286;
    param_14 = 1u;
    let _e287 = frag_tex_coord1_1;
    param_15 = _e287;
    param_16 = 1i;
    let _e288 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e288;
    if override_type_3_ {
        let _e289 = sampledColor1_;
        local_2 = _e289.xyz;
    } else {
        let _e291 = sampledColor0_;
        local_2 = _e291.xyz;
    }
    let _e293 = local_2;
    materialAlbedo = _e293;
    let _e294 = sampledColor0_;
    let _e295 = frag_color0_;
    color0_ = (_e294 * _e295);
    if override_type_3_1 {
        let _e297 = sampledColor1_;
        color1_ = _e297;
        let _e298 = color0_;
        let _e300 = color1_;
        let _e302 = (_e298.xyz + _e300.xyz);
        let _e304 = color0_[3u];
        let _e306 = color1_[3u];
        base = vec4<f32>(_e302.x, _e302.y, _e302.z, (_e304 * _e306));
    } else {
        if override_type_3_2 {
            let _e312 = sampledColor1_;
            let _e313 = frag_color0_;
            color1_1 = (_e312 * _e313);
            let _e315 = color0_;
            let _e317 = color1_1;
            let _e319 = (_e315.xyz + _e317.xyz);
            let _e321 = color0_[3u];
            let _e323 = color1_1[3u];
            base = vec4<f32>(_e319.x, _e319.y, _e319.z, (_e321 * _e323));
        } else {
            let _e329 = sampledColor1_;
            color1_2 = _e329;
            let _e330 = color0_;
            let _e332 = color1_2;
            let _e334 = (_e330.xyz * _e332.xyz);
            base[0u] = _e334.x;
            base[1u] = _e334.y;
            base[2u] = _e334.z;
            let _e342 = color0_[3u];
            let _e344 = color1_2[3u];
            base[3u] = (_e342 * _e344);
        }
    }
    phi_1060_ = override_type_3_3;
    if override_type_3_3 {
        let _e348 = unnamed.worldLightParams;
        phi_1060_ = any((_e348.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e353 = phi_1060_;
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
        let _e394 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e394).z);
        let _e400 = unnamed.worldLightParams[3u];
        let _e402 = upward;
        snowCoverage = (clamp(_e400, 0f, 1f) * _e402);
        let _e404 = base;
        let _e406 = snowCoverage;
        let _e409 = mix(_e404.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e406 * 0.82f)));
        base[0u] = _e409.x;
        base[1u] = _e409.y;
        base[2u] = _e409.z;
    }
    let _e418 = unnamed.materialFactors[0u];
    if (_e418 >= 0f) {
        let _e421 = unnamed.materialBaseColor;
        let _e422 = base;
        base = (_e422 * _e421);
    }
    let _e424 = color0_;
    let _e427 = unnamed.emissionRadiance;
    let _e430 = base;
    let _e432 = (_e430.xyz + (_e424.xyz * _e427.xyz));
    base[0u] = _e432.x;
    base[1u] = _e432.y;
    base[2u] = _e432.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e442 = unnamed.packed_indices[2i][0u];
            let _e448 = unnamed.packed_indices[2i][0u];
            let _e453 = frag_tex_coord0_1;
            let _e454 = textureSample(wired_bindless_images[(_e442 & 4095u)], wired_bindless_samplers[((_e448 >> bitcast<u32>(12i)) & 255u)], _e453);
            local_3 = _e454.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e456 = local_3;
        orm = _e456;
        let _e458 = orm[0u];
        let _e461 = unnamed.materialFactors[2u];
        ao = mix(1f, _e458, clamp(_e461, 0f, 1f));
        let _e465 = orm[1u];
        let _e468 = unnamed.materialFactors[1u];
        let _e472 = unnamed.worldLightParams[1u];
        let _e477 = unnamed.worldLightParams[2u];
        let _e482 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e465 * _e468) - (0.35f * _e472)) + (0.3f * _e477)) + (0.4f * _e482)), 0.04f, 1f);
        let _e487 = orm[2u];
        let _e490 = unnamed.materialFactors[0u];
        metalness = clamp((_e487 * _e490), 0f, 1f);
        let _e493 = ibl_N_1;
        ibl_n = normalize(_e493);
        let _e495 = ibl_V_1;
        ibl_v = normalize(_e495);
        let _e497 = materialAlbedo;
        let _e499 = unnamed.materialBaseColor;
        let _e502 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e497 * _e499.xyz), vec3(_e502));
        let _e505 = ibl_n;
        let _e506 = ibl_v;
        NdotV = max(dot(_e505, _e506), 0f);
        let _e509 = NdotV;
        param_17 = _e509;
        let _e510 = F0_1;
        param_18 = _e510;
        let _e511 = roughness_1;
        param_19 = _e511;
        let _e512 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_17), (&param_18), (&param_19));
        F_amb = _e512;
        let _e513 = ibl_v;
        let _e515 = ibl_n;
        R = reflect(-(_e513), _e515);
        let _e519 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e519, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e521 = environmentBlend;
        if (_e521 < 1f) {
            let _e523 = R;
            let _e524 = roughness_1;
            let _e525 = textureNumLevels(previousRadianceCube);
            let _e530 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e523, (_e524 * f32((i32(_e525) - 1i))));
            previousPrefiltered = _e530.xyz;
        }
        let _e532 = previousPrefiltered;
        prefiltered = _e532;
        let _e533 = environmentBlend;
        if (_e533 > 0f) {
            let _e535 = R;
            let _e536 = roughness_1;
            let _e537 = textureNumLevels(radianceCube);
            let _e542 = textureSampleLevel(radianceCube, radianceCube_sampler, _e535, (_e536 * f32((i32(_e537) - 1i))));
            currentPrefiltered = _e542.xyz;
            let _e544 = environmentBlend;
            if (_e544 == 1f) {
                let _e546 = currentPrefiltered;
                local_4 = _e546;
            } else {
                let _e547 = previousPrefiltered;
                let _e548 = currentPrefiltered;
                let _e549 = environmentBlend;
                local_4 = mix(_e547, _e548, vec3(_e549));
            }
            let _e552 = local_4;
            prefiltered = _e552;
        }
        let _e553 = NdotV;
        let _e554 = roughness_1;
        let _e556 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e553, _e554), 0f);
        envBRDF = _e556.xy;
        let _e558 = prefiltered;
        let _e559 = F_amb;
        let _e561 = envBRDF[0u];
        let _e564 = envBRDF[1u];
        let _e568 = ao;
        specularIBL = ((_e558 * ((_e559 * _e561) + vec3(_e564))) * _e568);
        let _e570 = gl_FragCoord_1;
        let _e572 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e570.xy / vec2<f32>(vec2<i32>(_e572)));
        let _e576 = gtaoUV;
        let _e577 = textureSample(gtaoMap, gtaoMap_sampler, _e576);
        gtao_vis = _e577.x;
        let _e579 = gtao_vis;
        let _e580 = specularIBL;
        specularIBL = (_e580 * _e579);
        let _e582 = specularIBL;
        let _e583 = base;
        let _e585 = (_e583.xyz + _e582);
        base[0u] = _e585.x;
        base[1u] = _e585.y;
        base[2u] = _e585.z;
    }
    let _e592 = wired_advanced_fog_enabled_u0028_();
    if _e592 {
        let _e593 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e593;
        if override_type_3_6 {
            let _e594 = fogAmount;
            let _e596 = base;
            let _e598 = (_e596.xyz * (1f - _e594));
            base[0u] = _e598.x;
            base[1u] = _e598.y;
            base[2u] = _e598.z;
        } else {
            if override_type_3_7 {
                let _e605 = fogAmount;
                let _e607 = base;
                base = (_e607 * (1f - _e605));
            } else {
                if override_type_3_8 {
                    let _e609 = fogAmount;
                    let _e612 = base[3u];
                    base[3u] = (_e612 * (1f - _e609));
                } else {
                    let _e615 = base;
                    let _e618 = unnamed.advancedFogColorDensity;
                    let _e620 = fogAmount;
                    let _e622 = mix(_e615.xyz, _e618.xyz, vec3(_e620));
                    base[0u] = _e622.x;
                    base[1u] = _e622.y;
                    base[2u] = _e622.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e629 = base;
            let _e632 = fog[3u];
            let _e634 = (_e629.xyz * (1f - _e632));
            base[0u] = _e634.x;
            base[1u] = _e634.y;
            base[2u] = _e634.z;
        } else {
            if override_type_3_10 {
                let _e641 = base;
                let _e643 = fog[3u];
                base = (_e641 * (1f - _e643));
            } else {
                if override_type_3_11 {
                    let _e647 = base[3u];
                    let _e649 = fog[3u];
                    base[3u] = (_e647 * (1f - _e649));
                } else {
                    let _e653 = base;
                    let _e654 = fog;
                    let _e656 = fog[3u];
                    base = mix(_e653, _e654, vec4(_e656));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e660 = base[3u];
        if (_e660 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e662 = base;
            let _e664 = base;
            if (dot(_e662.xyz, _e664.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e668 = base;
    out_color = _e668;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e15 = out_color;
    return _e15;
}
