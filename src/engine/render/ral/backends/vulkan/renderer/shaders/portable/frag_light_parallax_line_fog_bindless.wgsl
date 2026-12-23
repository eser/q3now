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

@id(15) override normal_format: i32 = 0i;
override override_type_8_: bool = (normal_format == 0i);
override override_type_8_1: bool = (normal_format == 1i);
@id(4) override tex_domain: i32 = 0i;
@id(13) override parallax_steps: i32 = 8i;
@id(12) override parallax_scale: f32 = 0.03f;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_8_2: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_8_3: bool = (alpha_test_func == 1i);
override override_type_8_4: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_8_5: bool = (alpha_test_func == 3i);
override override_type_8_6: bool = (alpha_test_func == 1i);
override override_type_8_7: bool = (alpha_test_func == 2i);
override override_type_8_8: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_8_9: bool = (abs_light != 0i);

@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_position_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> V_1: vec4<f32>;
var<private> L_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e134 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e134 + 0.5f));
    let _e139 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e141 = fogType;
    let _e144 = fogType;
    return (((_e139 > 0.5f) && (_e141 >= 1i)) && (_e144 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e134 = wired_advanced_fog_enabled_u0028_();
    if !(_e134) {
        return 0f;
    }
    let _e137 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e137, 0.000001f));
    let _e142 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e142 + 0.5f));
    let _e145 = fogType_1;
    if (_e145 == 1i) {
        let _e149 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e149 <= 0f) {
            return 0f;
        }
        let _e151 = viewDepth;
        let _e154 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e151 / _e154), 0f, 1f);
    }
    let _e159 = unnamed.advancedFogColorDensity[3u];
    let _e161 = viewDepth;
    opticalDepth = (max(_e159, 0f) * _e161);
    let _e163 = fogType_1;
    if (_e163 == 2i) {
        let _e165 = opticalDepth;
        return clamp((1f - exp(-(_e165))), 0f, 1f);
    }
    let _e170 = opticalDepth;
    let _e171 = opticalDepth;
    return clamp((1f - exp(-((_e170 * _e171)))), 0f, 1f);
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

    let _e154 = (*tag);
    bits = (u32(-(_e154)) - 1u);
    let _e158 = bits;
    inner = (f32((_e158 & 63u)) / 63f);
    let _e162 = bits;
    outer = (f32(((_e162 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e168 = bits;
    fill = (f32(((_e168 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e174 = bits;
    curve = ((_e174 >> bitcast<u32>(16u)) & 3u);
    let _e178 = bits;
    cookie = ((_e178 >> bitcast<u32>(18u)) & 3u);
    let _e182 = bits;
    bounce = (f32(((_e182 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e188 = (*toLight);
    let _e190 = (*axis);
    cosine = dot(-(_e188), _e190);
    let _e192 = outer;
    let _e193 = inner;
    let _e194 = cosine;
    cone = smoothstep(_e192, _e193, _e194);
    let _e196 = cookie;
    let _e198 = cone;
    if ((_e196 != 0u) && (_e198 > 0f)) {
        let _e202 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e202) < 0.99f)));
        let _e207 = up;
        let _e208 = (*axis);
        right = normalize(cross(_e207, _e208));
        let _e211 = (*toLight);
        let _e212 = right;
        let _e214 = (*toLight);
        let _e215 = (*axis);
        let _e216 = right;
        let _e220 = cosine;
        uv = (vec2<f32>(dot(_e211, _e212), dot(_e214, cross(_e215, _e216))) / vec2(max(_e220, 0.05f)));
        let _e224 = cookie;
        if (_e224 == 1u) {
            let _e227 = uv[0u];
            let _e230 = uv[1u];
            local = min(abs(_e227), abs(_e230));
        } else {
            let _e233 = cookie;
            if (_e233 == 2u) {
                let _e235 = uv;
                let _e236 = uv;
                local_1 = abs((dot(_e235, _e236) - 0.24f));
            } else {
                let _e241 = uv[0u];
                local_1 = abs((abs(_e241) - 0.32f));
            }
            let _e245 = local_1;
            local = _e245;
        }
        let _e246 = local;
        pattern = _e246;
        let _e247 = pattern;
        let _e251 = cone;
        cone = (_e251 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e247))));
    }
    let _e253 = (*distance2_);
    edge = max((1f - _e253), 0f);
    let _e256 = curve;
    if (_e256 == 0u) {
        let _e258 = edge;
        local_2 = _e258;
    } else {
        let _e259 = curve;
        if (_e259 == 1u) {
            let _e261 = edge;
            let _e262 = edge;
            local_3 = (_e261 * _e262);
        } else {
            let _e264 = edge;
            let _e265 = edge;
            let _e267 = curve;
            let _e270 = (*distance2_);
            local_3 = ((_e264 * _e265) / (1f + (select(12f, 4f, (_e267 == 2u)) * _e270)));
        }
        let _e274 = local_3;
        local_2 = _e274;
    }
    let _e275 = local_2;
    radial = _e275;
    let _e276 = radial;
    let _e277 = fill;
    let _e278 = cone;
    let _e281 = bounce;
    let _e282 = edge;
    let _e284 = edge;
    return vec2<f32>((_e276 * mix(_e277, 1f, _e278)), ((_e281 * _e282) * _e284));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e143 = unnamed.packed_indices[0i][0u];
    let _e149 = unnamed.packed_indices[0i][0u];
    let _e154 = textureDimensions(wired_bindless_images[(_e143 & 4095u)], 0i);
    ts = vec2<i32>(_e154);
    let _e157 = (*tc)[0u];
    let _e159 = ts[0u];
    let _e162 = dpdx((_e157 * f32(_e159)));
    dx = max(abs(_e162), 0.001f);
    let _e166 = (*tc)[1u];
    let _e168 = ts[1u];
    let _e171 = dpdy((_e166 * f32(_e168)));
    dy = max(abs(_e171), 0.001f);
    let _e174 = dx;
    let _e175 = dy;
    dxy = max(_e174, _e175);
    let _e177 = dxy;
    scale = max((1f / _e177), 1f);
    let _e180 = (*threshold);
    let _e181 = (*alpha);
    let _e182 = (*threshold);
    let _e184 = scale;
    ac = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = ac;
    return _e187;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e135 = (*c);
    (*c) = max(_e135, vec3<f32>(0f, 0f, 0f));
    let _e137 = (*c);
    cutoff = (_e137 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e139 = (*c);
    lo = (_e139 / vec3(12.92f));
    let _e142 = (*c);
    hi = pow(((_e142 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e147 = hi;
    let _e148 = lo;
    let _e149 = cutoff;
    return mix(_e147, _e148, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e149));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;

    let _e136 = (*role);
    let _e138 = (*role);
    let _e143 = unnamed.packed_indices[(_e136 / 4u)][(_e138 % 4u)];
    let _e146 = (*role);
    let _e148 = (*role);
    let _e153 = unnamed.packed_indices[(_e146 / 4u)][(_e148 % 4u)];
    let _e158 = (*uv_1);
    let _e159 = textureSample(wired_bindless_images[(_e143 & 4095u)], wired_bindless_samplers[((_e153 >> bitcast<u32>(12i)) & 255u)], _e158);
    c_1 = _e159;
    let _e160 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e160))) != 0i) {
        let _e165 = c_1;
        return _e165;
    }
    let _e166 = c_1;
    param = _e166.xyz;
    let _e168 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_1[0u] = _e168.x;
    c_1[1u] = _e168.y;
    c_1[2u] = _e168.z;
    let _e175 = c_1;
    return _e175;
}

fn wired_bl_sample_normal_u0028_u1_u003b_vf2_u003b(role_1: ptr<function, u32>, uv_2: ptr<function, vec2<f32>>) -> vec3<f32> {
    var xy: vec2<f32>;
    var local_4: vec2<f32>;

    if override_type_8_ {
        let _e135 = (*role_1);
        let _e137 = (*role_1);
        let _e142 = unnamed.packed_indices[(_e135 / 4u)][(_e137 % 4u)];
        let _e145 = (*role_1);
        let _e147 = (*role_1);
        let _e152 = unnamed.packed_indices[(_e145 / 4u)][(_e147 % 4u)];
        let _e157 = (*uv_2);
        let _e158 = textureSample(wired_bindless_images[(_e142 & 4095u)], wired_bindless_samplers[((_e152 >> bitcast<u32>(12i)) & 255u)], _e157);
        return ((_e158.xyz * 2f) - vec3(1f));
    }
    if override_type_8_1 {
        let _e163 = (*role_1);
        let _e165 = (*role_1);
        let _e170 = unnamed.packed_indices[(_e163 / 4u)][(_e165 % 4u)];
        let _e173 = (*role_1);
        let _e175 = (*role_1);
        let _e180 = unnamed.packed_indices[(_e173 / 4u)][(_e175 % 4u)];
        let _e185 = (*uv_2);
        let _e186 = textureSample(wired_bindless_images[(_e170 & 4095u)], wired_bindless_samplers[((_e180 >> bitcast<u32>(12i)) & 255u)], _e185);
        local_4 = ((_e186.xy * 2f) - vec2(1f));
    } else {
        let _e191 = (*role_1);
        let _e193 = (*role_1);
        let _e198 = unnamed.packed_indices[(_e191 / 4u)][(_e193 % 4u)];
        let _e201 = (*role_1);
        let _e203 = (*role_1);
        let _e208 = unnamed.packed_indices[(_e201 / 4u)][(_e203 % 4u)];
        let _e213 = (*uv_2);
        let _e214 = textureSample(wired_bindless_images[(_e198 & 4095u)], wired_bindless_samplers[((_e208 >> bitcast<u32>(12i)) & 255u)], _e213);
        local_4 = _e214.xy;
    }
    let _e216 = local_4;
    xy = _e216;
    let _e217 = xy;
    let _e218 = xy;
    let _e219 = xy;
    return vec3<f32>(_e217.x, _e217.y, sqrt(max(0f, (1f - dot(_e218, _e219)))));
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
    var uv_3: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x: i32;
    var a0_: f32;
    var local_5: f32;
    var a1_: f32;
    var local_6: f32;
    var packedBits: vec4<f32>;
    var bits_1: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial_1: f32;
    var mu: f32;
    var denom: f32;
    var phase: f32;
    var phi_966_: bool;

    let _e199 = (*lower);
    lo_1 = _e199.xyz;
    let _e201 = (*upper);
    hi_1 = _e201.xyz;
    let _e203 = (*ray);
    let _e206 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e203)) / max(abs(_e206), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e210 = lo_1;
    let _e211 = (*eye);
    let _e213 = inv;
    a = ((_e210 - _e211) * _e213);
    let _e215 = hi_1;
    let _e216 = (*eye);
    let _e218 = inv;
    b = ((_e215 - _e216) * _e218);
    let _e220 = a;
    let _e221 = b;
    nearT = min(_e220, _e221);
    let _e223 = a;
    let _e224 = b;
    farT = max(_e223, _e224);
    let _e227 = nearT[0u];
    let _e229 = nearT[1u];
    let _e231 = nearT[2u];
    enter = max(0f, max(_e227, max(_e229, _e231)));
    let _e236 = farT[0u];
    let _e238 = farT[1u];
    let _e240 = farT[2u];
    leave = min(1f, min(_e236, min(_e238, _e240)));
    let _e244 = leave;
    let _e245 = enter;
    if (_e244 <= _e245) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e248 = (*lower)[3u];
    let _e250 = scale_1;
    p = floor((vec4(_e248) / _e250));
    let _e254 = (*upper)[3u];
    let _e256 = scale_1;
    q = floor((vec4(_e254) / _e256));
    let _e259 = p;
    let _e260 = p;
    p = ((_e259 - (floor((_e260 / vec4(64f))) * 64f)) / vec4(63f));
    let _e268 = q;
    let _e269 = q;
    q = ((_e268 - (floor((_e269 / vec4(64f))) * 64f)) / vec4(63f));
    let _e277 = hi_1;
    let _e278 = lo_1;
    extent = ((_e277 - _e278) + vec3<f32>(0f, 0f, 128f));
    let _e281 = lo_1;
    let _e282 = p;
    let _e284 = extent;
    lightA = (_e281 + (_e282.xyz * _e284));
    let _e287 = lo_1;
    let _e288 = q;
    let _e290 = extent;
    lightB = (_e287 + (_e288.xyz * _e290));
    let _e294 = hi_1[2u];
    let _e296 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e294 - _e296) * 0.4f)));
    let _e301 = (*ray);
    distanceToSurface = max(length(_e301), 0.0001f);
    let _e304 = (*ray);
    let _e305 = distanceToSurface;
    direction = (_e304 / vec3(_e305));
    let _e308 = leave;
    let _e309 = enter;
    strideT = ((_e308 - _e309) * 0.25f);
    let _e312 = distanceToSurface;
    let _e313 = strideT;
    let _e315 = (*extinction);
    stepStops = ((_e312 * _e313) * _e315);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e317 = lo_1;
    let _e318 = (*lamp);
    let _e321 = (*lamp)[3u];
    gridLo = max(_e317, (_e318.xyz - vec3(_e321)));
    let _e325 = hi_1;
    let _e326 = (*lamp);
    let _e329 = (*lamp)[3u];
    gridHi = min(_e325, (_e326.xyz + vec3(_e329)));
    let _e333 = gridHi;
    let _e334 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e333 - _e334), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e338 = i;
        if (_e338 < 4i) {
            let _e340 = (*eye);
            let _e341 = (*ray);
            let _e342 = enter;
            let _e343 = i;
            let _e346 = strideT;
            pos = (_e340 + (_e341 * (_e342 + ((f32(_e343) + 0.5f) * _e346))));
            let _e352 = hi_1[2u];
            let _e354 = pos[2u];
            height = max((_e352 - _e354), 0f);
            let _e357 = pos;
            fold = sin(dot(_e357, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e360 = fold;
            let _e361 = pos;
            let _e363 = fold;
            strata = (_e360 * sin((dot(_e361, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e363)));
            let _e367 = height;
            let _e368 = strata;
            layer = max(0f, (_e367 * (1f + (0.32f * _e368))));
            let _e373 = edge_1;
            let _e374 = layer;
            let _e376 = height;
            let _e382 = strata;
            density = ((smoothstep(0f, _e373, _e374) * (0.78f + (0.42f * min((_e376 / 64f), 1f)))) * (1f + (0.22f * _e382)));
            let _e386 = transmission;
            let _e387 = stepStops;
            let _e389 = density;
            nextT = (_e386 * exp2((-(_e387) * _e389)));
            let _e393 = lightA;
            let _e394 = pos;
            da = (_e393 - _e394);
            let _e396 = lightB;
            let _e397 = pos;
            db = (_e396 - _e397);
            let _e399 = da;
            let _e400 = da;
            fallA = (16384f / (16384f + dot(_e399, _e400)));
            let _e404 = db;
            let _e405 = db;
            fallB = (16384f / (16384f + dot(_e404, _e405)));
            let _e410 = p[3u];
            let _e411 = fallA;
            let _e413 = direction;
            let _e414 = da;
            let _e417 = fallA;
            let _e424 = q[3u];
            let _e425 = fallB;
            let _e427 = direction;
            let _e428 = db;
            let _e431 = fallB;
            direct = (((_e410 * _e411) * (1f + (((0.65f * dot(_e413, _e414)) * sqrt(_e417)) / 128f))) + ((_e424 * _e425) * (1f + (((0.65f * dot(_e427, _e428)) * sqrt(_e431)) / 128f))));
            let _e439 = p[3u];
            let _e441 = q[3u];
            let _e445 = direct;
            source = ((1f - (0.12f * max(_e439, _e441))) + (1.1f * _e445));
            let _e448 = transmission;
            let _e449 = nextT;
            let _e451 = source;
            let _e453 = scatter;
            scatter = (_e453 + ((_e448 - _e449) * _e451));
            let _e455 = (*lamp);
            let _e457 = pos;
            toLamp = (_e455.xyz - _e457);
            let _e459 = toLamp;
            let _e460 = toLamp;
            d2_ = dot(_e459, _e460);
            let _e463 = (*lamp)[3u];
            let _e464 = (_e463 > 0f);
            phi_966_ = _e464;
            if _e464 {
                let _e465 = d2_;
                let _e467 = (*lamp)[3u];
                let _e469 = (*lamp)[3u];
                phi_966_ = (_e465 < (_e467 * _e469));
            }
            let _e473 = phi_966_;
            if _e473 {
                let _e474 = pos;
                let _e475 = gridLo;
                let _e477 = gridScale;
                uv_3 = clamp((((_e474 - _e475) * _e477) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e481 = uv_3;
                cell = min(floor(_e481), vec3<f32>(6f, 6f, 1f));
                let _e484 = uv_3;
                let _e485 = cell;
                w = (_e484 - _e485);
                let _e488 = cell[0u];
                x = i32(_e488);
                let _e490 = x;
                if (_e490 < 4i) {
                    let _e492 = x;
                    let _e495 = (*maskA)[(_e492 & 3i)];
                    local_5 = _e495;
                } else {
                    let _e496 = x;
                    let _e499 = (*maskB)[(_e496 & 3i)];
                    local_5 = _e499;
                }
                let _e500 = local_5;
                a0_ = _e500;
                let _e501 = x;
                if (_e501 < 3i) {
                    let _e503 = x;
                    let _e507 = (*maskA)[((_e503 + 1i) & 3i)];
                    local_6 = _e507;
                } else {
                    let _e508 = x;
                    let _e512 = (*maskB)[((_e508 + 1i) & 3i)];
                    local_6 = _e512;
                }
                let _e513 = local_6;
                a1_ = _e513;
                let _e514 = a0_;
                let _e515 = a1_;
                let _e516 = a0_;
                let _e517 = a1_;
                let _e520 = cell[1u];
                let _e523 = cell[2u];
                packedBits = ((vec4<f32>(_e514, _e515, _e516, _e517) * exp2((-(_e520) - (8f * _e523)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e529 = packedBits;
                bits_1 = floor(_e529);
                let _e531 = bits_1;
                shifted = floor((_e531 * 0.5f));
                let _e534 = bits_1;
                let _e535 = shifted;
                let _e538 = shifted;
                let _e539 = shifted;
                let _e545 = w[1u];
                vis = mix((_e534 - (_e535 * 2f)), (_e538 - (floor((_e539 * 0.5f)) * 2f)), vec4(_e545));
                let _e548 = vis;
                let _e550 = vis;
                let _e553 = w[0u];
                slices = mix(_e548.xz, _e550.yw, vec2(_e553));
                let _e557 = slices[0u];
                let _e559 = slices[1u];
                let _e561 = w[2u];
                visibility = mix(_e557, _e559, _e561);
                let _e563 = d2_;
                let _e565 = (*lamp)[3u];
                let _e567 = (*lamp)[3u];
                radial_1 = (1f - (_e563 / (_e565 * _e567)));
                let _e571 = direction;
                let _e572 = toLamp;
                let _e574 = d2_;
                mu = (dot(_e571, _e572) / sqrt((_e574 + 64f)));
                let _e578 = mu;
                denom = (1.2025f - (0.9f * _e578));
                let _e581 = denom;
                let _e582 = denom;
                phase = (0.7975f / (_e581 * sqrt(_e582)));
                let _e586 = transmission;
                let _e587 = nextT;
                let _e589 = visibility;
                let _e591 = radial_1;
                let _e593 = radial_1;
                let _e595 = phase;
                let _e597 = shaft;
                shaft = (_e597 + (((((_e586 - _e587) * _e589) * _e591) * _e593) * _e595));
            }
            let _e599 = nextT;
            transmission = _e599;
            continue;
        } else {
            break;
        }
        continuing {
            let _e600 = i;
            i = (_e600 + 1i);
        }
    }
    let _e602 = transmission;
    let _e603 = scatter;
    let _e604 = shaft;
    return vec3<f32>(_e602, _e603, _e604);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_1: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: vec4<f32>;
    var param_4: vec4<f32>;
    var param_5: f32;
    var param_6: vec4<f32>;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var dp1_: vec3<f32>;
    var dp2_: vec3<f32>;
    var duv1_: vec2<f32>;
    var duv2_: vec2<f32>;
    var dp2perp: vec3<f32>;
    var dp1perp: vec3<f32>;
    var T: vec3<f32>;
    var B: vec3<f32>;
    var invmax: f32;
    var TBN: mat3x3<f32>;
    var viewTS: vec3<f32>;
    var layerDepth: f32;
    var currentDepth: f32;
    var deltaUV: vec2<f32>;
    var currentUV: vec2<f32>;
    var currentMapDepth: f32;
    var i_1: i32;
    var i_2: i32;
    var parallax_tc: vec2<f32>;
    var mapNormal: vec3<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var param_14: f32;
    var param_15: f32;
    var param_16: vec2<f32>;
    var param_17: f32;
    var param_18: f32;
    var param_19: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_2: f32;
    var local_7: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_20: f32;
    var param_21: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;

    let _e195 = unnamed.fogEyeT[3u];
    if (_e195 > 0f) {
        let _e197 = fog_tex_coord_1;
        let _e199 = unnamed.fogEyeT;
        let _e203 = unnamed.fogEyeT;
        param_1 = _e203.xyz;
        param_2 = (_e197 - _e199.xyz);
        let _e206 = unnamed.fogDistanceVector;
        param_3 = _e206;
        let _e208 = unnamed.fogDepthVector;
        param_4 = _e208;
        let _e211 = unnamed.fogEyeT[3u];
        param_5 = _e211;
        param_6 = vec4<f32>(0f, 0f, 0f, 0f);
        param_7 = vec4<f32>(0f, 0f, 0f, 0f);
        param_8 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e212 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_1), (&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        transfer = _e212;
        let _e214 = transfer[0u];
        opacity = (1f - _e214);
        let _e217 = transfer[1u];
        let _e218 = opacity;
        let _e221 = vec3((_e217 / max(_e218, 0.000001f)));
        let _e222 = opacity;
        fog = vec4<f32>(_e221.x, _e221.y, _e221.z, _e222);
    } else {
        let _e230 = unnamed.packed_indices[0i][1u];
        let _e236 = unnamed.packed_indices[0i][1u];
        let _e241 = fog_tex_coord_1;
        let _e243 = textureSample(wired_bindless_images[(_e230 & 4095u)], wired_bindless_samplers[((_e236 >> bitcast<u32>(12i)) & 255u)], _e241.xy);
        fog = _e243;
    }
    let _e244 = frag_position_1;
    let _e245 = dpdx(_e244);
    dp1_ = _e245;
    let _e246 = frag_position_1;
    let _e247 = dpdy(_e246);
    dp2_ = _e247;
    let _e248 = frag_tex_coord_1;
    let _e249 = dpdx(_e248);
    duv1_ = _e249;
    let _e250 = frag_tex_coord_1;
    let _e251 = dpdy(_e250);
    duv2_ = _e251;
    let _e252 = dp2_;
    let _e253 = N_1;
    dp2perp = cross(_e252, _e253);
    let _e255 = N_1;
    let _e256 = dp1_;
    dp1perp = cross(_e255, _e256);
    let _e258 = dp2perp;
    let _e260 = duv1_[0u];
    let _e262 = dp1perp;
    let _e264 = duv2_[0u];
    T = ((_e258 * _e260) + (_e262 * _e264));
    let _e267 = dp2perp;
    let _e269 = duv1_[1u];
    let _e271 = dp1perp;
    let _e273 = duv2_[1u];
    B = ((_e267 * _e269) + (_e271 * _e273));
    let _e276 = T;
    let _e277 = T;
    let _e279 = B;
    let _e280 = B;
    invmax = inverseSqrt(max(dot(_e276, _e277), dot(_e279, _e280)));
    let _e284 = T;
    let _e285 = invmax;
    let _e286 = (_e284 * _e285);
    let _e287 = B;
    let _e288 = invmax;
    let _e289 = (_e287 * _e288);
    let _e290 = N_1;
    TBN = mat3x3<f32>(vec3<f32>(_e286.x, _e286.y, _e286.z), vec3<f32>(_e289.x, _e289.y, _e289.z), vec3<f32>(_e290.x, _e290.y, _e290.z));
    let _e304 = TBN;
    let _e306 = V_1;
    viewTS = normalize((transpose(_e304) * normalize(_e306.xyz)));
    layerDepth = (1f / f32(parallax_steps));
    currentDepth = 0f;
    let _e313 = viewTS;
    let _e317 = viewTS[2u];
    deltaUV = ((_e313.xy * parallax_scale) / vec2((_e317 + 0.42f)));
    let _e322 = deltaUV;
    deltaUV = (_e322 / vec2(f32(parallax_steps)));
    let _e325 = frag_tex_coord_1;
    currentUV = _e325;
    let _e329 = unnamed.packed_indices[1i][1u];
    let _e335 = unnamed.packed_indices[1i][1u];
    let _e340 = currentUV;
    let _e341 = textureSample(wired_bindless_images[(_e329 & 4095u)], wired_bindless_samplers[((_e335 >> bitcast<u32>(12i)) & 255u)], _e340);
    currentMapDepth = (1f - _e341.w);
    i_1 = 0i;
    loop {
        let _e344 = i_1;
        let _e346 = currentDepth;
        let _e347 = currentMapDepth;
        if ((_e344 < parallax_steps) && (_e346 < _e347)) {
            let _e350 = deltaUV;
            let _e351 = currentUV;
            currentUV = (_e351 - _e350);
            let _e356 = unnamed.packed_indices[1i][1u];
            let _e362 = unnamed.packed_indices[1i][1u];
            let _e367 = currentUV;
            let _e368 = textureSample(wired_bindless_images[(_e356 & 4095u)], wired_bindless_samplers[((_e362 >> bitcast<u32>(12i)) & 255u)], _e367);
            currentMapDepth = (1f - _e368.w);
            let _e371 = layerDepth;
            let _e372 = currentDepth;
            currentDepth = (_e372 + _e371);
            continue;
        } else {
            break;
        }
        continuing {
            let _e374 = i_1;
            i_1 = (_e374 + 1i);
        }
    }
    i_2 = 0i;
    loop {
        let _e376 = i_2;
        if (_e376 < 2i) {
            let _e378 = deltaUV;
            deltaUV = (_e378 * 0.5f);
            let _e380 = layerDepth;
            layerDepth = (_e380 * 0.5f);
            let _e382 = currentDepth;
            let _e383 = currentMapDepth;
            if (_e382 > _e383) {
                let _e385 = deltaUV;
                let _e386 = currentUV;
                currentUV = (_e386 + _e385);
                let _e388 = layerDepth;
                let _e389 = currentDepth;
                currentDepth = (_e389 - _e388);
            } else {
                let _e391 = deltaUV;
                let _e392 = currentUV;
                currentUV = (_e392 - _e391);
                let _e394 = layerDepth;
                let _e395 = currentDepth;
                currentDepth = (_e395 + _e394);
            }
            let _e400 = unnamed.packed_indices[1i][1u];
            let _e406 = unnamed.packed_indices[1i][1u];
            let _e411 = currentUV;
            let _e412 = textureSample(wired_bindless_images[(_e400 & 4095u)], wired_bindless_samplers[((_e406 >> bitcast<u32>(12i)) & 255u)], _e411);
            currentMapDepth = (1f - _e412.w);
            continue;
        } else {
            break;
        }
        continuing {
            let _e415 = i_2;
            i_2 = (_e415 + 1i);
        }
    }
    let _e417 = currentUV;
    parallax_tc = _e417;
    param_9 = 5u;
    let _e418 = parallax_tc;
    param_10 = _e418;
    let _e419 = wired_bl_sample_normal_u0028_u1_u003b_vf2_u003b((&param_9), (&param_10));
    mapNormal = _e419;
    let _e420 = TBN;
    let _e421 = mapNormal;
    Np = normalize((_e420 * _e421));
    param_11 = 0u;
    let _e424 = parallax_tc;
    param_12 = _e424;
    param_13 = 0i;
    let _e425 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    base = _e425;
    if override_type_8_2 {
        if override_type_8_3 {
            let _e427 = base[3u];
            base[3u] = select(0f, 1f, (_e427 > 0f));
        } else {
            if override_type_8_4 {
                let _e432 = base[3u];
                param_14 = alpha_test_value;
                param_15 = (1f - _e432);
                let _e434 = frag_tex_coord_1;
                param_16 = _e434;
                let _e435 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_14), (&param_15), (&param_16));
                base[3u] = _e435;
            } else {
                if override_type_8_5 {
                    param_17 = alpha_test_value;
                    let _e438 = base[3u];
                    param_18 = _e438;
                    let _e439 = frag_tex_coord_1;
                    param_19 = _e439;
                    let _e440 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_17), (&param_18), (&param_19));
                    base[3u] = _e440;
                }
            }
        }
    } else {
        if override_type_8_6 {
            let _e443 = base[3u];
            if (_e443 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_7 {
                let _e446 = base[3u];
                if (_e446 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_8 {
                    let _e449 = base[3u];
                    if (_e449 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e452 = unnamed.lightColor;
    lightColorRadius = _e452;
    let _e455 = unnamed.lightVector[3u];
    if (_e455 < 0f) {
        local_7 = 0f;
    } else {
        let _e457 = L_1;
        let _e461 = unnamed.lightVector;
        let _e466 = unnamed.lightVector[3u];
        local_7 = clamp((dot(-(_e457.xyz), _e461.xyz) * _e466), 0f, 1f);
    }
    let _e469 = local_7;
    scale_2 = _e469;
    let _e471 = unnamed.lightVector;
    let _e472 = scale_2;
    let _e474 = L_1;
    LL = ((_e471 * _e472) + _e474);
    let _e476 = LL;
    nL = normalize(_e476.xyz);
    let _e479 = V_1;
    nV = normalize(_e479.xyz);
    let _e482 = LL;
    let _e484 = LL;
    let _e488 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e482.xyz, _e484.xyz) * _e488));
    let _e491 = intensFactor;
    if (_e491 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e495 = unnamed.lightVector[3u];
    if (_e495 < 0f) {
        let _e497 = intensFactor;
        let _e501 = unnamed.lightVector[3u];
        param_20 = _e501;
        let _e503 = unnamed.lightVector;
        param_21 = _e503.xyz;
        let _e505 = nL;
        param_22 = _e505;
        param_23 = (1f - _e497);
        let _e506 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_20), (&param_21), (&param_22), (&param_23));
        weights = _e506;
        let _e508 = weights[0u];
        intensFactor = _e508;
        let _e510 = weights[1u];
        spill = _e510;
    }
    let _e511 = lightColorRadius;
    let _e513 = intensFactor;
    intens = (_e511.xyz * _e513);
    let _e515 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e515;
    let _e516 = wired_advanced_fog_enabled_u0028_();
    if !(_e516) {
        let _e519 = fog[3u];
        fogAmount = _e519;
    }
    let _e520 = fogAmount;
    let _e522 = base;
    let _e524 = (_e522.xyz * (1f - _e520));
    base[0u] = _e524.x;
    base[1u] = _e524.y;
    base[2u] = _e524.z;
    let _e531 = Np;
    let _e532 = nL;
    diffuse = dot(_e531, _e532);
    let _e534 = Np;
    let _e535 = nL;
    let _e536 = nV;
    specFactor = dot(_e534, normalize((_e535 + _e536)));
    if override_type_8_9 {
        let _e540 = diffuse;
        let _e541 = Np;
        let _e542 = nV;
        if ((_e540 * dot(_e541, _e542)) <= 0f) {
            discard;
        }
        let _e546 = diffuse;
        diffuse = abs(_e546);
        let _e548 = specFactor;
        specFactor = abs(_e548);
    } else {
        let _e550 = diffuse;
        diffuse = max(_e550, 0f);
        let _e552 = specFactor;
        specFactor = max(_e552, 0f);
    }
    let _e554 = specFactor;
    let _e558 = base;
    spec = ((vec4((pow(_e554, 10f) * 0.25f)) * _e558) * 0.8f);
    let _e561 = base;
    let _e562 = diffuse;
    let _e565 = spec;
    let _e567 = intens;
    out_color = (((_e561 * vec4(_e562)) + _e565) * vec4<f32>(_e567.x, _e567.y, _e567.z, 1f));
    let _e573 = base;
    let _e575 = lightColorRadius;
    let _e578 = spill;
    let _e580 = out_color;
    let _e582 = (_e580.xyz + ((_e573.xyz * _e575.xyz) * _e578));
    out_color[0u] = _e582.x;
    out_color[1u] = _e582.y;
    out_color[2u] = _e582.z;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(5) frag_position: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(3) V: vec4<f32>, @location(2) L: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_position_1 = frag_position;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    V_1 = V;
    L_1 = L;
    main_1();
    let _e15 = out_color;
    return _e15;
}
