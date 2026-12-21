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
}

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> fog_tex_coord_1: vec3<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> out_color: vec4<f32>;

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo: vec3<f32>;
    var hi: vec3<f32>;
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
    var uv: vec3<f32>;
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
    var phi_400_: bool;

    let _e147 = (*lower);
    lo = _e147.xyz;
    let _e149 = (*upper);
    hi = _e149.xyz;
    let _e151 = (*ray);
    let _e154 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e151)) / max(abs(_e154), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e158 = lo;
    let _e159 = (*eye);
    let _e161 = inv;
    a = ((_e158 - _e159) * _e161);
    let _e163 = hi;
    let _e164 = (*eye);
    let _e166 = inv;
    b = ((_e163 - _e164) * _e166);
    let _e168 = a;
    let _e169 = b;
    nearT = min(_e168, _e169);
    let _e171 = a;
    let _e172 = b;
    farT = max(_e171, _e172);
    let _e175 = nearT[0u];
    let _e177 = nearT[1u];
    let _e179 = nearT[2u];
    enter = max(0f, max(_e175, max(_e177, _e179)));
    let _e184 = farT[0u];
    let _e186 = farT[1u];
    let _e188 = farT[2u];
    leave = min(1f, min(_e184, min(_e186, _e188)));
    let _e192 = leave;
    let _e193 = enter;
    if (_e192 <= _e193) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e196 = (*lower)[3u];
    let _e198 = scale;
    p = floor((vec4(_e196) / _e198));
    let _e202 = (*upper)[3u];
    let _e204 = scale;
    q = floor((vec4(_e202) / _e204));
    let _e207 = p;
    let _e208 = p;
    p = ((_e207 - (floor((_e208 / vec4(64f))) * 64f)) / vec4(63f));
    let _e216 = q;
    let _e217 = q;
    q = ((_e216 - (floor((_e217 / vec4(64f))) * 64f)) / vec4(63f));
    let _e225 = hi;
    let _e226 = lo;
    extent = ((_e225 - _e226) + vec3<f32>(0f, 0f, 128f));
    let _e229 = lo;
    let _e230 = p;
    let _e232 = extent;
    lightA = (_e229 + (_e230.xyz * _e232));
    let _e235 = lo;
    let _e236 = q;
    let _e238 = extent;
    lightB = (_e235 + (_e236.xyz * _e238));
    let _e242 = hi[2u];
    let _e244 = lo[2u];
    edge = max(0.001f, min(28f, ((_e242 - _e244) * 0.4f)));
    let _e249 = (*ray);
    distanceToSurface = max(length(_e249), 0.0001f);
    let _e252 = (*ray);
    let _e253 = distanceToSurface;
    direction = (_e252 / vec3(_e253));
    let _e256 = leave;
    let _e257 = enter;
    strideT = ((_e256 - _e257) * 0.25f);
    let _e260 = distanceToSurface;
    let _e261 = strideT;
    let _e263 = (*extinction);
    stepStops = ((_e260 * _e261) * _e263);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e265 = lo;
    let _e266 = (*lamp);
    let _e269 = (*lamp)[3u];
    gridLo = max(_e265, (_e266.xyz - vec3(_e269)));
    let _e273 = hi;
    let _e274 = (*lamp);
    let _e277 = (*lamp)[3u];
    gridHi = min(_e273, (_e274.xyz + vec3(_e277)));
    let _e281 = gridHi;
    let _e282 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e281 - _e282), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e286 = i;
        if (_e286 < 4i) {
            let _e288 = (*eye);
            let _e289 = (*ray);
            let _e290 = enter;
            let _e291 = i;
            let _e294 = strideT;
            pos = (_e288 + (_e289 * (_e290 + ((f32(_e291) + 0.5f) * _e294))));
            let _e300 = hi[2u];
            let _e302 = pos[2u];
            height = max((_e300 - _e302), 0f);
            let _e305 = pos;
            fold = sin(dot(_e305, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e308 = fold;
            let _e309 = pos;
            let _e311 = fold;
            strata = (_e308 * sin((dot(_e309, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e311)));
            let _e315 = height;
            let _e316 = strata;
            layer = max(0f, (_e315 * (1f + (0.32f * _e316))));
            let _e321 = edge;
            let _e322 = layer;
            let _e324 = height;
            let _e330 = strata;
            density = ((smoothstep(0f, _e321, _e322) * (0.78f + (0.42f * min((_e324 / 64f), 1f)))) * (1f + (0.22f * _e330)));
            let _e334 = transmission;
            let _e335 = stepStops;
            let _e337 = density;
            nextT = (_e334 * exp2((-(_e335) * _e337)));
            let _e341 = lightA;
            let _e342 = pos;
            da = (_e341 - _e342);
            let _e344 = lightB;
            let _e345 = pos;
            db = (_e344 - _e345);
            let _e347 = da;
            let _e348 = da;
            fallA = (16384f / (16384f + dot(_e347, _e348)));
            let _e352 = db;
            let _e353 = db;
            fallB = (16384f / (16384f + dot(_e352, _e353)));
            let _e358 = p[3u];
            let _e359 = fallA;
            let _e361 = direction;
            let _e362 = da;
            let _e365 = fallA;
            let _e372 = q[3u];
            let _e373 = fallB;
            let _e375 = direction;
            let _e376 = db;
            let _e379 = fallB;
            direct = (((_e358 * _e359) * (1f + (((0.65f * dot(_e361, _e362)) * sqrt(_e365)) / 128f))) + ((_e372 * _e373) * (1f + (((0.65f * dot(_e375, _e376)) * sqrt(_e379)) / 128f))));
            let _e387 = p[3u];
            let _e389 = q[3u];
            let _e393 = direct;
            source = ((1f - (0.12f * max(_e387, _e389))) + (1.1f * _e393));
            let _e396 = transmission;
            let _e397 = nextT;
            let _e399 = source;
            let _e401 = scatter;
            scatter = (_e401 + ((_e396 - _e397) * _e399));
            let _e403 = (*lamp);
            let _e405 = pos;
            toLamp = (_e403.xyz - _e405);
            let _e407 = toLamp;
            let _e408 = toLamp;
            d2_ = dot(_e407, _e408);
            let _e411 = (*lamp)[3u];
            let _e412 = (_e411 > 0f);
            phi_400_ = _e412;
            if _e412 {
                let _e413 = d2_;
                let _e415 = (*lamp)[3u];
                let _e417 = (*lamp)[3u];
                phi_400_ = (_e413 < (_e415 * _e417));
            }
            let _e421 = phi_400_;
            if _e421 {
                let _e422 = pos;
                let _e423 = gridLo;
                let _e425 = gridScale;
                uv = clamp((((_e422 - _e423) * _e425) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e429 = uv;
                cell = min(floor(_e429), vec3<f32>(6f, 6f, 1f));
                let _e432 = uv;
                let _e433 = cell;
                w = (_e432 - _e433);
                let _e436 = cell[0u];
                x = i32(_e436);
                let _e438 = x;
                if (_e438 < 4i) {
                    let _e440 = x;
                    let _e443 = (*maskA)[(_e440 & 3i)];
                    local = _e443;
                } else {
                    let _e444 = x;
                    let _e447 = (*maskB)[(_e444 & 3i)];
                    local = _e447;
                }
                let _e448 = local;
                a0_ = _e448;
                let _e449 = x;
                if (_e449 < 3i) {
                    let _e451 = x;
                    let _e455 = (*maskA)[((_e451 + 1i) & 3i)];
                    local_1 = _e455;
                } else {
                    let _e456 = x;
                    let _e460 = (*maskB)[((_e456 + 1i) & 3i)];
                    local_1 = _e460;
                }
                let _e461 = local_1;
                a1_ = _e461;
                let _e462 = a0_;
                let _e463 = a1_;
                let _e464 = a0_;
                let _e465 = a1_;
                let _e468 = cell[1u];
                let _e471 = cell[2u];
                packedBits = ((vec4<f32>(_e462, _e463, _e464, _e465) * exp2((-(_e468) - (8f * _e471)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e477 = packedBits;
                bits = floor(_e477);
                let _e479 = bits;
                shifted = floor((_e479 * 0.5f));
                let _e482 = bits;
                let _e483 = shifted;
                let _e486 = shifted;
                let _e487 = shifted;
                let _e493 = w[1u];
                vis = mix((_e482 - (_e483 * 2f)), (_e486 - (floor((_e487 * 0.5f)) * 2f)), vec4(_e493));
                let _e496 = vis;
                let _e498 = vis;
                let _e501 = w[0u];
                slices = mix(_e496.xz, _e498.yw, vec2(_e501));
                let _e505 = slices[0u];
                let _e507 = slices[1u];
                let _e509 = w[2u];
                visibility = mix(_e505, _e507, _e509);
                let _e511 = d2_;
                let _e513 = (*lamp)[3u];
                let _e515 = (*lamp)[3u];
                radial = (1f - (_e511 / (_e513 * _e515)));
                let _e519 = direction;
                let _e520 = toLamp;
                let _e522 = d2_;
                mu = (dot(_e519, _e520) / sqrt((_e522 + 64f)));
                let _e526 = mu;
                denom = (1.2025f - (0.9f * _e526));
                let _e529 = denom;
                let _e530 = denom;
                phase = (0.7975f / (_e529 * sqrt(_e530)));
                let _e534 = transmission;
                let _e535 = nextT;
                let _e537 = visibility;
                let _e539 = radial;
                let _e541 = radial;
                let _e543 = phase;
                let _e545 = shaft;
                shaft = (_e545 + (((((_e534 - _e535) * _e537) * _e539) * _e541) * _e543));
            }
            let _e547 = nextT;
            transmission = _e547;
            continue;
        } else {
            break;
        }
        continuing {
            let _e548 = i;
            i = (_e548 + 1i);
        }
    }
    let _e550 = transmission;
    let _e551 = scatter;
    let _e552 = shaft;
    return vec3<f32>(_e550, _e551, _e552);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;
    var param_2: vec4<f32>;
    var param_3: vec4<f32>;
    var param_4: f32;
    var param_5: vec4<f32>;
    var param_6: vec4<f32>;
    var param_7: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;

    let _e92 = unnamed.fogEyeT[3u];
    if (_e92 > 0f) {
        let _e94 = fog_tex_coord_1;
        let _e96 = unnamed.fogEyeT;
        let _e100 = unnamed.fogEyeT;
        param = _e100.xyz;
        param_1 = (_e94 - _e96.xyz);
        let _e103 = unnamed.fogDistanceVector;
        param_2 = _e103;
        let _e105 = unnamed.fogDepthVector;
        param_3 = _e105;
        let _e108 = unnamed.fogEyeT[3u];
        param_4 = _e108;
        let _e110 = unnamed.fogLamp;
        param_5 = _e110;
        let _e112 = unnamed.fogMaskA;
        param_6 = _e112;
        let _e114 = unnamed.fogMaskB;
        param_7 = _e114;
        let _e115 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param), (&param_1), (&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7));
        transfer = _e115;
        let _e117 = transfer[0u];
        opacity = (1f - _e117);
        let _e120 = unnamed.fogColor;
        let _e123 = transfer[1u];
        let _e126 = unnamed.fogRgb;
        let _e129 = transfer[2u];
        let _e132 = opacity;
        let _e135 = (((_e120.xyz * _e123) + (_e126.xyz * _e129)) / vec3(max(_e132, 0.000001f)));
        let _e136 = opacity;
        let _e139 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e135.x, _e135.y, _e135.z, (_e136 * _e139));
    } else {
        let _e148 = unnamed.packed_indices[0i][3u];
        let _e154 = unnamed.packed_indices[0i][3u];
        let _e159 = fog_tex_coord_1;
        let _e161 = textureSample(wired_bindless_images[(_e148 & 4095u)], wired_bindless_samplers[((_e154 >> bitcast<u32>(12i)) & 255u)], _e159.xy);
        let _e163 = unnamed.fogColor;
        fog = (_e161 * _e163);
    }
    let _e165 = fog;
    out_color = _e165;
    return;
}

@fragment
fn main(@location(4) fog_tex_coord: vec3<f32>) -> @location(0) vec4<f32> {
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e3 = out_color;
    return _e3;
}
