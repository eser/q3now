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
    _pad_to_packed_indices: array<vec4<f32>, 26>,
    packed_indices: array<vec4<u32>, 3>,
    _pad_worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_6_: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_1: bool = (alpha_test_func == 1i);
override override_type_6_2: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_3: bool = (alpha_test_func == 3i);
override override_type_6_4: bool = (alpha_test_func == 1i);
override override_type_6_5: bool = (alpha_test_func == 2i);
override override_type_6_6: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_6_7: bool = (abs_light != 0i);

@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn FresnelSchlick_u0028_f1_u003b_vf3_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;

    let _e129 = (*cosTheta);
    t = (1f - _e129);
    let _e131 = t;
    let _e132 = t;
    t2_ = (_e131 * _e132);
    let _e134 = (*F0_);
    let _e135 = (*F0_);
    let _e138 = t2_;
    let _e139 = t2_;
    let _e141 = t;
    return (_e134 + ((vec3(1f) - _e135) * ((_e138 * _e139) * _e141)));
}

fn GeometrySchlickGGX_u0028_f1_u003b_f1_u003b(NdotV: ptr<function, f32>, roughness: ptr<function, f32>) -> f32 {
    var r: f32;
    var k: f32;

    let _e129 = (*roughness);
    r = (_e129 + 1f);
    let _e131 = r;
    let _e132 = r;
    k = ((_e131 * _e132) / 8f);
    let _e135 = (*NdotV);
    let _e136 = (*NdotV);
    let _e137 = k;
    let _e140 = k;
    return (_e135 / ((_e136 * (1f - _e137)) + _e140));
}

fn GeometrySmith_u0028_f1_u003b_f1_u003b_f1_u003b(NdotV_1: ptr<function, f32>, NdotL: ptr<function, f32>, roughness_1: ptr<function, f32>) -> f32 {
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;

    let _e132 = (*NdotV_1);
    param = _e132;
    let _e133 = (*roughness_1);
    param_1 = _e133;
    let _e134 = GeometrySchlickGGX_u0028_f1_u003b_f1_u003b((&param), (&param_1));
    let _e135 = (*NdotL);
    param_2 = _e135;
    let _e136 = (*roughness_1);
    param_3 = _e136;
    let _e137 = GeometrySchlickGGX_u0028_f1_u003b_f1_u003b((&param_2), (&param_3));
    return (_e134 * _e137);
}

fn DistributionGGX_u0028_f1_u003b_f1_u003b(NdotH: ptr<function, f32>, roughness_2: ptr<function, f32>) -> f32 {
    var a: f32;
    var a2_: f32;
    var denom: f32;

    let _e130 = (*roughness_2);
    let _e131 = (*roughness_2);
    a = (_e130 * _e131);
    let _e133 = a;
    let _e134 = a;
    a2_ = (_e133 * _e134);
    let _e136 = (*NdotH);
    let _e137 = (*NdotH);
    let _e139 = a2_;
    denom = (((_e136 * _e137) * (_e139 - 1f)) + 1f);
    let _e143 = a2_;
    let _e144 = denom;
    let _e146 = denom;
    return (_e143 / ((3.1415927f * _e144) * _e146));
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e128 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e128 + 0.5f));
    let _e133 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e135 = fogType;
    let _e138 = fogType;
    return (((_e133 > 0.5f) && (_e135 >= 1i)) && (_e138 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e128 = wired_advanced_fog_enabled_u0028_();
    if !(_e128) {
        return 0f;
    }
    let _e131 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e131, 0.000001f));
    let _e136 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e136 + 0.5f));
    let _e139 = fogType_1;
    if (_e139 == 1i) {
        let _e143 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e143 <= 0f) {
            return 0f;
        }
        let _e145 = viewDepth;
        let _e148 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e145 / _e148), 0f, 1f);
    }
    let _e153 = unnamed.advancedFogColorDensity[3u];
    let _e155 = viewDepth;
    opticalDepth = (max(_e153, 0f) * _e155);
    let _e157 = fogType_1;
    if (_e157 == 2i) {
        let _e159 = opticalDepth;
        return clamp((1f - exp(-(_e159))), 0f, 1f);
    }
    let _e164 = opticalDepth;
    let _e165 = opticalDepth;
    return clamp((1f - exp(-((_e164 * _e165)))), 0f, 1f);
}

fn wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b(tag: ptr<function, f32>, axis: ptr<function, vec3<f32>>, toLight: ptr<function, vec3<f32>>, distance2_: ptr<function, f32>) -> vec2<f32> {
    var bits: u32;
    var inner: f32;
    var outer: f32;
    var fill: f32;
    var curve: u32;
    var cookie: u32;
    var bounce: f32;
    var cosine: f32;
    var cone: f32;
    var up: vec3<f32>;
    var right: vec3<f32>;
    var uv: vec2<f32>;
    var pattern: f32;
    var local: f32;
    var local_1: f32;
    var edge: f32;
    var radial: f32;
    var local_2: f32;
    var local_3: f32;

    let _e148 = (*tag);
    bits = (u32(-(_e148)) - 1u);
    let _e152 = bits;
    inner = (f32((_e152 & 63u)) / 63f);
    let _e156 = bits;
    outer = (f32(((_e156 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e162 = bits;
    fill = (f32(((_e162 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e168 = bits;
    curve = ((_e168 >> bitcast<u32>(16u)) & 3u);
    let _e172 = bits;
    cookie = ((_e172 >> bitcast<u32>(18u)) & 3u);
    let _e176 = bits;
    bounce = (f32(((_e176 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e182 = (*toLight);
    let _e184 = (*axis);
    cosine = dot(-(_e182), _e184);
    let _e186 = outer;
    let _e187 = inner;
    let _e188 = cosine;
    cone = smoothstep(_e186, _e187, _e188);
    let _e190 = cookie;
    let _e192 = cone;
    if ((_e190 != 0u) && (_e192 > 0f)) {
        let _e196 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e196) < 0.99f)));
        let _e201 = up;
        let _e202 = (*axis);
        right = normalize(cross(_e201, _e202));
        let _e205 = (*toLight);
        let _e206 = right;
        let _e208 = (*toLight);
        let _e209 = (*axis);
        let _e210 = right;
        let _e214 = cosine;
        uv = (vec2<f32>(dot(_e205, _e206), dot(_e208, cross(_e209, _e210))) / vec2(max(_e214, 0.05f)));
        let _e218 = cookie;
        if (_e218 == 1u) {
            let _e221 = uv[0u];
            let _e224 = uv[1u];
            local = min(abs(_e221), abs(_e224));
        } else {
            let _e227 = cookie;
            if (_e227 == 2u) {
                let _e229 = uv;
                let _e230 = uv;
                local_1 = abs((dot(_e229, _e230) - 0.24f));
            } else {
                let _e235 = uv[0u];
                local_1 = abs((abs(_e235) - 0.32f));
            }
            let _e239 = local_1;
            local = _e239;
        }
        let _e240 = local;
        pattern = _e240;
        let _e241 = pattern;
        let _e245 = cone;
        cone = (_e245 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e241))));
    }
    let _e247 = (*distance2_);
    edge = max((1f - _e247), 0f);
    let _e250 = curve;
    if (_e250 == 0u) {
        let _e252 = edge;
        local_2 = _e252;
    } else {
        let _e253 = curve;
        if (_e253 == 1u) {
            let _e255 = edge;
            let _e256 = edge;
            local_3 = (_e255 * _e256);
        } else {
            let _e258 = edge;
            let _e259 = edge;
            let _e261 = curve;
            let _e264 = (*distance2_);
            local_3 = ((_e258 * _e259) / (1f + (select(12f, 4f, (_e261 == 2u)) * _e264)));
        }
        let _e268 = local_3;
        local_2 = _e268;
    }
    let _e269 = local_2;
    radial = _e269;
    let _e270 = radial;
    let _e271 = fill;
    let _e272 = cone;
    let _e275 = bounce;
    let _e276 = edge;
    let _e278 = edge;
    return vec2<f32>((_e270 * mix(_e271, 1f, _e272)), ((_e275 * _e276) * _e278));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e137 = unnamed.packed_indices[0i][0u];
    let _e143 = unnamed.packed_indices[0i][0u];
    let _e148 = textureDimensions(wired_bindless_images[(_e137 & 4095u)], 0i);
    ts = vec2<i32>(_e148);
    let _e151 = (*tc)[0u];
    let _e153 = ts[0u];
    let _e156 = dpdx((_e151 * f32(_e153)));
    dx = max(abs(_e156), 0.001f);
    let _e160 = (*tc)[1u];
    let _e162 = ts[1u];
    let _e165 = dpdy((_e160 * f32(_e162)));
    dy = max(abs(_e165), 0.001f);
    let _e168 = dx;
    let _e169 = dy;
    dxy = max(_e168, _e169);
    let _e171 = dxy;
    scale = max((1f / _e171), 1f);
    let _e174 = (*threshold);
    let _e175 = (*alpha);
    let _e176 = (*threshold);
    let _e178 = scale;
    ac = (_e174 + ((_e175 - _e176) * _e178));
    let _e181 = ac;
    return _e181;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e129 = (*c);
    (*c) = max(_e129, vec3<f32>(0f, 0f, 0f));
    let _e131 = (*c);
    cutoff = (_e131 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e133 = (*c);
    lo = (_e133 / vec3(12.92f));
    let _e136 = (*c);
    hi = pow(((_e136 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e141 = hi;
    let _e142 = lo;
    let _e143 = cutoff;
    return mix(_e141, _e142, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e143));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_4: vec3<f32>;

    let _e130 = (*role);
    let _e132 = (*role);
    let _e137 = unnamed.packed_indices[(_e130 / 4u)][(_e132 % 4u)];
    let _e140 = (*role);
    let _e142 = (*role);
    let _e147 = unnamed.packed_indices[(_e140 / 4u)][(_e142 % 4u)];
    let _e152 = (*uv_1);
    let _e153 = textureSample(wired_bindless_images[(_e137 & 4095u)], wired_bindless_samplers[((_e147 >> bitcast<u32>(12i)) & 255u)], _e152);
    c_1 = _e153;
    let _e154 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e154))) != 0i) {
        let _e159 = c_1;
        return _e159;
    }
    let _e160 = c_1;
    param_4 = _e160.xyz;
    let _e162 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_1[0u] = _e162.x;
    c_1[1u] = _e162.y;
    c_1[2u] = _e162.z;
    let _e169 = c_1;
    return _e169;
}

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo_1: vec3<f32>;
    var hi_1: vec3<f32>;
    var inv: vec3<f32>;
    var a_1: vec3<f32>;
    var b: vec3<f32>;
    var nearT: vec3<f32>;
    var farT: vec3<f32>;
    var enter: f32;
    var leave: f32;
    var scale_1: vec4<f32>;
    var p: vec4<f32>;
    var q: vec4<f32>;
    var extent: vec3<f32>;
    var lightA: vec3<f32>;
    var lightB: vec3<f32>;
    var edge_1: f32;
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
    var uv_2: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x: i32;
    var a0_: f32;
    var local_4: f32;
    var a1_: f32;
    var local_5: f32;
    var packedBits: vec4<f32>;
    var bits_1: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial_1: f32;
    var mu: f32;
    var denom_1: f32;
    var phase: f32;
    var phi_951_: bool;

    let _e193 = (*lower);
    lo_1 = _e193.xyz;
    let _e195 = (*upper);
    hi_1 = _e195.xyz;
    let _e197 = (*ray);
    let _e200 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e197)) / max(abs(_e200), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e204 = lo_1;
    let _e205 = (*eye);
    let _e207 = inv;
    a_1 = ((_e204 - _e205) * _e207);
    let _e209 = hi_1;
    let _e210 = (*eye);
    let _e212 = inv;
    b = ((_e209 - _e210) * _e212);
    let _e214 = a_1;
    let _e215 = b;
    nearT = min(_e214, _e215);
    let _e217 = a_1;
    let _e218 = b;
    farT = max(_e217, _e218);
    let _e221 = nearT[0u];
    let _e223 = nearT[1u];
    let _e225 = nearT[2u];
    enter = max(0f, max(_e221, max(_e223, _e225)));
    let _e230 = farT[0u];
    let _e232 = farT[1u];
    let _e234 = farT[2u];
    leave = min(1f, min(_e230, min(_e232, _e234)));
    let _e238 = leave;
    let _e239 = enter;
    if (_e238 <= _e239) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e242 = (*lower)[3u];
    let _e244 = scale_1;
    p = floor((vec4(_e242) / _e244));
    let _e248 = (*upper)[3u];
    let _e250 = scale_1;
    q = floor((vec4(_e248) / _e250));
    let _e253 = p;
    let _e254 = p;
    p = ((_e253 - (floor((_e254 / vec4(64f))) * 64f)) / vec4(63f));
    let _e262 = q;
    let _e263 = q;
    q = ((_e262 - (floor((_e263 / vec4(64f))) * 64f)) / vec4(63f));
    let _e271 = hi_1;
    let _e272 = lo_1;
    extent = ((_e271 - _e272) + vec3<f32>(0f, 0f, 128f));
    let _e275 = lo_1;
    let _e276 = p;
    let _e278 = extent;
    lightA = (_e275 + (_e276.xyz * _e278));
    let _e281 = lo_1;
    let _e282 = q;
    let _e284 = extent;
    lightB = (_e281 + (_e282.xyz * _e284));
    let _e288 = hi_1[2u];
    let _e290 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e288 - _e290) * 0.4f)));
    let _e295 = (*ray);
    distanceToSurface = max(length(_e295), 0.0001f);
    let _e298 = (*ray);
    let _e299 = distanceToSurface;
    direction = (_e298 / vec3(_e299));
    let _e302 = leave;
    let _e303 = enter;
    strideT = ((_e302 - _e303) * 0.25f);
    let _e306 = distanceToSurface;
    let _e307 = strideT;
    let _e309 = (*extinction);
    stepStops = ((_e306 * _e307) * _e309);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e311 = lo_1;
    let _e312 = (*lamp);
    let _e315 = (*lamp)[3u];
    gridLo = max(_e311, (_e312.xyz - vec3(_e315)));
    let _e319 = hi_1;
    let _e320 = (*lamp);
    let _e323 = (*lamp)[3u];
    gridHi = min(_e319, (_e320.xyz + vec3(_e323)));
    let _e327 = gridHi;
    let _e328 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e327 - _e328), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e332 = i;
        if (_e332 < 4i) {
            let _e334 = (*eye);
            let _e335 = (*ray);
            let _e336 = enter;
            let _e337 = i;
            let _e340 = strideT;
            pos = (_e334 + (_e335 * (_e336 + ((f32(_e337) + 0.5f) * _e340))));
            let _e346 = hi_1[2u];
            let _e348 = pos[2u];
            height = max((_e346 - _e348), 0f);
            let _e351 = pos;
            fold = sin(dot(_e351, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e354 = fold;
            let _e355 = pos;
            let _e357 = fold;
            strata = (_e354 * sin((dot(_e355, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e357)));
            let _e361 = height;
            let _e362 = strata;
            layer = max(0f, (_e361 * (1f + (0.32f * _e362))));
            let _e367 = edge_1;
            let _e368 = layer;
            let _e370 = height;
            let _e376 = strata;
            density = ((smoothstep(0f, _e367, _e368) * (0.78f + (0.42f * min((_e370 / 64f), 1f)))) * (1f + (0.22f * _e376)));
            let _e380 = transmission;
            let _e381 = stepStops;
            let _e383 = density;
            nextT = (_e380 * exp2((-(_e381) * _e383)));
            let _e387 = lightA;
            let _e388 = pos;
            da = (_e387 - _e388);
            let _e390 = lightB;
            let _e391 = pos;
            db = (_e390 - _e391);
            let _e393 = da;
            let _e394 = da;
            fallA = (16384f / (16384f + dot(_e393, _e394)));
            let _e398 = db;
            let _e399 = db;
            fallB = (16384f / (16384f + dot(_e398, _e399)));
            let _e404 = p[3u];
            let _e405 = fallA;
            let _e407 = direction;
            let _e408 = da;
            let _e411 = fallA;
            let _e418 = q[3u];
            let _e419 = fallB;
            let _e421 = direction;
            let _e422 = db;
            let _e425 = fallB;
            direct = (((_e404 * _e405) * (1f + (((0.65f * dot(_e407, _e408)) * sqrt(_e411)) / 128f))) + ((_e418 * _e419) * (1f + (((0.65f * dot(_e421, _e422)) * sqrt(_e425)) / 128f))));
            let _e433 = p[3u];
            let _e435 = q[3u];
            let _e439 = direct;
            source = ((1f - (0.12f * max(_e433, _e435))) + (1.1f * _e439));
            let _e442 = transmission;
            let _e443 = nextT;
            let _e445 = source;
            let _e447 = scatter;
            scatter = (_e447 + ((_e442 - _e443) * _e445));
            let _e449 = (*lamp);
            let _e451 = pos;
            toLamp = (_e449.xyz - _e451);
            let _e453 = toLamp;
            let _e454 = toLamp;
            d2_ = dot(_e453, _e454);
            let _e457 = (*lamp)[3u];
            let _e458 = (_e457 > 0f);
            phi_951_ = _e458;
            if _e458 {
                let _e459 = d2_;
                let _e461 = (*lamp)[3u];
                let _e463 = (*lamp)[3u];
                phi_951_ = (_e459 < (_e461 * _e463));
            }
            let _e467 = phi_951_;
            if _e467 {
                let _e468 = pos;
                let _e469 = gridLo;
                let _e471 = gridScale;
                uv_2 = clamp((((_e468 - _e469) * _e471) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e475 = uv_2;
                cell = min(floor(_e475), vec3<f32>(6f, 6f, 1f));
                let _e478 = uv_2;
                let _e479 = cell;
                w = (_e478 - _e479);
                let _e482 = cell[0u];
                x = i32(_e482);
                let _e484 = x;
                if (_e484 < 4i) {
                    let _e486 = x;
                    let _e489 = (*maskA)[(_e486 & 3i)];
                    local_4 = _e489;
                } else {
                    let _e490 = x;
                    let _e493 = (*maskB)[(_e490 & 3i)];
                    local_4 = _e493;
                }
                let _e494 = local_4;
                a0_ = _e494;
                let _e495 = x;
                if (_e495 < 3i) {
                    let _e497 = x;
                    let _e501 = (*maskA)[((_e497 + 1i) & 3i)];
                    local_5 = _e501;
                } else {
                    let _e502 = x;
                    let _e506 = (*maskB)[((_e502 + 1i) & 3i)];
                    local_5 = _e506;
                }
                let _e507 = local_5;
                a1_ = _e507;
                let _e508 = a0_;
                let _e509 = a1_;
                let _e510 = a0_;
                let _e511 = a1_;
                let _e514 = cell[1u];
                let _e517 = cell[2u];
                packedBits = ((vec4<f32>(_e508, _e509, _e510, _e511) * exp2((-(_e514) - (8f * _e517)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e523 = packedBits;
                bits_1 = floor(_e523);
                let _e525 = bits_1;
                shifted = floor((_e525 * 0.5f));
                let _e528 = bits_1;
                let _e529 = shifted;
                let _e532 = shifted;
                let _e533 = shifted;
                let _e539 = w[1u];
                vis = mix((_e528 - (_e529 * 2f)), (_e532 - (floor((_e533 * 0.5f)) * 2f)), vec4(_e539));
                let _e542 = vis;
                let _e544 = vis;
                let _e547 = w[0u];
                slices = mix(_e542.xz, _e544.yw, vec2(_e547));
                let _e551 = slices[0u];
                let _e553 = slices[1u];
                let _e555 = w[2u];
                visibility = mix(_e551, _e553, _e555);
                let _e557 = d2_;
                let _e559 = (*lamp)[3u];
                let _e561 = (*lamp)[3u];
                radial_1 = (1f - (_e557 / (_e559 * _e561)));
                let _e565 = direction;
                let _e566 = toLamp;
                let _e568 = d2_;
                mu = (dot(_e565, _e566) / sqrt((_e568 + 64f)));
                let _e572 = mu;
                denom_1 = (1.2025f - (0.9f * _e572));
                let _e575 = denom_1;
                let _e576 = denom_1;
                phase = (0.7975f / (_e575 * sqrt(_e576)));
                let _e580 = transmission;
                let _e581 = nextT;
                let _e583 = visibility;
                let _e585 = radial_1;
                let _e587 = radial_1;
                let _e589 = phase;
                let _e591 = shaft;
                shaft = (_e591 + (((((_e580 - _e581) * _e583) * _e585) * _e587) * _e589));
            }
            let _e593 = nextT;
            transmission = _e593;
            continue;
        } else {
            break;
        }
        continuing {
            let _e594 = i;
            i = (_e594 + 1i);
        }
    }
    let _e596 = transmission;
    let _e597 = scatter;
    let _e598 = shaft;
    return vec3<f32>(_e596, _e597, _e598);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var param_9: f32;
    var param_10: vec4<f32>;
    var param_11: vec4<f32>;
    var param_12: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var param_16: f32;
    var param_17: f32;
    var param_18: vec2<f32>;
    var param_19: f32;
    var param_20: f32;
    var param_21: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_2: f32;
    var local_6: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_22: f32;
    var param_23: vec3<f32>;
    var param_24: vec3<f32>;
    var param_25: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var pbr: vec3<f32>;
    var ao: f32;
    var roughness_3: f32;
    var metalness: f32;
    var halfVec: vec3<f32>;
    var NdotL_1: f32;
    var NdotV_2: f32;
    var NdotH_1: f32;
    var HdotV: f32;
    var F0_1: vec3<f32>;
    var D: f32;
    var param_26: f32;
    var param_27: f32;
    var G: f32;
    var param_28: f32;
    var param_29: f32;
    var param_30: f32;
    var F: vec3<f32>;
    var param_31: f32;
    var param_32: vec3<f32>;
    var specular: vec3<f32>;
    var kD: vec3<f32>;
    var diffuseColor: vec3<f32>;

    let _e188 = unnamed.fogEyeT[3u];
    if (_e188 > 0f) {
        let _e190 = fog_tex_coord_1;
        let _e192 = unnamed.fogEyeT;
        let _e196 = unnamed.fogEyeT;
        param_5 = _e196.xyz;
        param_6 = (_e190 - _e192.xyz);
        let _e199 = unnamed.fogDistanceVector;
        param_7 = _e199;
        let _e201 = unnamed.fogDepthVector;
        param_8 = _e201;
        let _e204 = unnamed.fogEyeT[3u];
        param_9 = _e204;
        param_10 = vec4<f32>(0f, 0f, 0f, 0f);
        param_11 = vec4<f32>(0f, 0f, 0f, 0f);
        param_12 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e205 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_5), (&param_6), (&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12));
        transfer = _e205;
        let _e207 = transfer[0u];
        opacity = (1f - _e207);
        let _e210 = transfer[1u];
        let _e211 = opacity;
        let _e214 = vec3((_e210 / max(_e211, 0.000001f)));
        let _e215 = opacity;
        fog = vec4<f32>(_e214.x, _e214.y, _e214.z, _e215);
    } else {
        let _e223 = unnamed.packed_indices[0i][1u];
        let _e229 = unnamed.packed_indices[0i][1u];
        let _e234 = fog_tex_coord_1;
        let _e236 = textureSample(wired_bindless_images[(_e223 & 4095u)], wired_bindless_samplers[((_e229 >> bitcast<u32>(12i)) & 255u)], _e234.xy);
        fog = _e236;
    }
    let _e237 = frag_tex_coord_1;
    parallax_tc = _e237;
    let _e238 = N_1;
    Np = _e238;
    param_13 = 0u;
    let _e239 = parallax_tc;
    param_14 = _e239;
    param_15 = 0i;
    let _e240 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    base = _e240;
    if override_type_6_ {
        if override_type_6_1 {
            let _e242 = base[3u];
            base[3u] = select(0f, 1f, (_e242 > 0f));
        } else {
            if override_type_6_2 {
                let _e247 = base[3u];
                param_16 = alpha_test_value;
                param_17 = (1f - _e247);
                let _e249 = frag_tex_coord_1;
                param_18 = _e249;
                let _e250 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_16), (&param_17), (&param_18));
                base[3u] = _e250;
            } else {
                if override_type_6_3 {
                    param_19 = alpha_test_value;
                    let _e253 = base[3u];
                    param_20 = _e253;
                    let _e254 = frag_tex_coord_1;
                    param_21 = _e254;
                    let _e255 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_19), (&param_20), (&param_21));
                    base[3u] = _e255;
                }
            }
        }
    } else {
        if override_type_6_4 {
            let _e258 = base[3u];
            if (_e258 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e261 = base[3u];
                if (_e261 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_6_6 {
                    let _e264 = base[3u];
                    if (_e264 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e267 = unnamed.lightColor;
    lightColorRadius = _e267;
    let _e270 = unnamed.lightVector[3u];
    if (_e270 < 0f) {
        local_6 = 0f;
    } else {
        let _e272 = L_1;
        let _e276 = unnamed.lightVector;
        let _e281 = unnamed.lightVector[3u];
        local_6 = clamp((dot(-(_e272.xyz), _e276.xyz) * _e281), 0f, 1f);
    }
    let _e284 = local_6;
    scale_2 = _e284;
    let _e286 = unnamed.lightVector;
    let _e287 = scale_2;
    let _e289 = L_1;
    LL = ((_e286 * _e287) + _e289);
    let _e291 = LL;
    nL = normalize(_e291.xyz);
    let _e294 = V_1;
    nV = normalize(_e294.xyz);
    let _e297 = LL;
    let _e299 = LL;
    let _e303 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e297.xyz, _e299.xyz) * _e303));
    let _e306 = intensFactor;
    if (_e306 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e310 = unnamed.lightVector[3u];
    if (_e310 < 0f) {
        let _e312 = intensFactor;
        let _e316 = unnamed.lightVector[3u];
        param_22 = _e316;
        let _e318 = unnamed.lightVector;
        param_23 = _e318.xyz;
        let _e320 = nL;
        param_24 = _e320;
        param_25 = (1f - _e312);
        let _e321 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_22), (&param_23), (&param_24), (&param_25));
        weights = _e321;
        let _e323 = weights[0u];
        intensFactor = _e323;
        let _e325 = weights[1u];
        spill = _e325;
    }
    let _e326 = lightColorRadius;
    let _e328 = intensFactor;
    intens = (_e326.xyz * _e328);
    let _e330 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e330;
    let _e331 = wired_advanced_fog_enabled_u0028_();
    if !(_e331) {
        let _e334 = fog[3u];
        fogAmount = _e334;
    }
    let _e335 = fogAmount;
    let _e337 = base;
    let _e339 = (_e337.xyz * (1f - _e335));
    base[0u] = _e339.x;
    base[1u] = _e339.y;
    base[2u] = _e339.z;
    let _e349 = unnamed.packed_indices[0i][3u];
    let _e355 = unnamed.packed_indices[0i][3u];
    let _e360 = parallax_tc;
    let _e361 = textureSample(wired_bindless_images[(_e349 & 4095u)], wired_bindless_samplers[((_e355 >> bitcast<u32>(12i)) & 255u)], _e360);
    pbr = _e361.xyz;
    let _e364 = pbr[0u];
    ao = _e364;
    let _e366 = pbr[1u];
    roughness_3 = clamp(_e366, 0.04f, 1f);
    let _e369 = pbr[2u];
    metalness = _e369;
    let _e370 = nL;
    let _e371 = nV;
    halfVec = normalize((_e370 + _e371));
    let _e374 = Np;
    let _e375 = nL;
    NdotL_1 = max(dot(_e374, _e375), 0f);
    let _e378 = Np;
    let _e379 = nV;
    NdotV_2 = max(dot(_e378, _e379), 0.001f);
    let _e382 = Np;
    let _e383 = halfVec;
    NdotH_1 = max(dot(_e382, _e383), 0f);
    let _e386 = halfVec;
    let _e387 = nV;
    HdotV = max(dot(_e386, _e387), 0f);
    if override_type_6_7 {
        let _e390 = NdotL_1;
        let _e391 = NdotV_2;
        if ((_e390 * _e391) <= 0f) {
            discard;
        }
        let _e394 = NdotL_1;
        NdotL_1 = abs(_e394);
        let _e396 = NdotV_2;
        NdotV_2 = abs(_e396);
    }
    let _e398 = base;
    let _e400 = metalness;
    F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e398.xyz, vec3(_e400));
    let _e403 = NdotH_1;
    param_26 = _e403;
    let _e404 = roughness_3;
    param_27 = _e404;
    let _e405 = DistributionGGX_u0028_f1_u003b_f1_u003b((&param_26), (&param_27));
    D = _e405;
    let _e406 = NdotV_2;
    param_28 = _e406;
    let _e407 = NdotL_1;
    param_29 = _e407;
    let _e408 = roughness_3;
    param_30 = _e408;
    let _e409 = GeometrySmith_u0028_f1_u003b_f1_u003b_f1_u003b((&param_28), (&param_29), (&param_30));
    G = _e409;
    let _e410 = HdotV;
    param_31 = _e410;
    let _e411 = F0_1;
    param_32 = _e411;
    let _e412 = FresnelSchlick_u0028_f1_u003b_vf3_u003b((&param_31), (&param_32));
    F = _e412;
    let _e413 = D;
    let _e414 = G;
    let _e416 = F;
    let _e418 = NdotV_2;
    let _e420 = NdotL_1;
    specular = ((_e416 * (_e413 * _e414)) / vec3(max(((4f * _e418) * _e420), 0.001f)));
    let _e425 = F;
    let _e427 = metalness;
    kD = ((vec3<f32>(1f, 1f, 1f) - _e425) * (1f - _e427));
    let _e430 = kD;
    let _e431 = base;
    diffuseColor = ((_e430 * _e431.xyz) / vec3(3.1415927f));
    let _e436 = diffuseColor;
    let _e437 = specular;
    let _e439 = NdotL_1;
    let _e441 = intens;
    let _e442 = (((_e436 + _e437) * _e439) * _e441);
    let _e444 = base[3u];
    out_color = vec4<f32>(_e442.x, _e442.y, _e442.z, _e444);
    let _e449 = base;
    let _e451 = lightColorRadius;
    let _e454 = spill;
    let _e456 = out_color;
    let _e458 = (_e456.xyz + ((_e449.xyz * _e451.xyz) * _e454));
    out_color[0u] = _e458.x;
    out_color[1u] = _e458.y;
    out_color[2u] = _e458.z;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
