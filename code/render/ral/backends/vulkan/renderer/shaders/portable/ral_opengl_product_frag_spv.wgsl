struct ProductDraw {
    viewOriginDrawSpace: vec4<f32>,
    viewForward: vec4<f32>,
    viewLeft: vec4<f32>,
    viewUp: vec4<f32>,
    projectionLightmap: vec4<f32>,
    viewportAlpha: vec4<f32>,
    atmosphereEyeDensity: vec4<f32>,
    atmosphereColorVisibility: vec4<f32>,
    atmosphereHeightSky: vec4<f32>,
    atmosphereFroxelGrid: vec4<u32>,
    localSh: array<vec4<f32>, 4>,
    staticLighting: vec4<u32>,
    emissiveRadiance: vec4<f32>,
}

struct AtmosphereFroxels {
    values: array<vec4<f32>>,
}

struct ProductMaterialFactors {
    baseColor: vec4<f32>,
    factors: vec4<f32>,
    beamStartColor: vec4<f32>,
    beamEndColor: vec4<f32>,
    beamScaleOffset: vec4<f32>,
    beamFlags: vec4<u32>,
    directLights: array<vec4<f32>, 12>,
}

struct PointDepth {
    config: vec4<f32>,
    cascade: array<mat4x4<f32>, 3>,
    data: array<f32>,
}

struct FragmentOutput {
    @location(1) member: vec4<f32>,
    @location(0) member_1: vec4<f32>,
}

@group(0) @binding(0)
var<uniform> productDraw: ProductDraw;
@group(1) @binding(10)
var physicalSkyTexture: texture_2d<f32>;
@group(1) @binding(11)
var physicalSkySampler: sampler;
@group(1) @binding(12)
var currentSkyRadianceTexture: texture_2d_array<f32>;
@group(1) @binding(13)
var currentSkyRadianceSampler: sampler;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> worldPosition_1: vec3<f32>;
@group(2) @binding(0)
var<storage> atmosphereFroxels: AtmosphereFroxels;
@group(2) @binding(1)
var<uniform> productMaterial: ProductMaterialFactors;
var<private> outCoverage: vec4<f32>;
@group(1) @binding(0)
var baseTexture: texture_2d<f32>;
@group(1) @binding(1)
var baseSampler: sampler;
var<private> texCoord_1: vec2<f32>;
var<private> color_1: vec4<f32>;
var<private> outColor: vec4<f32>;
@group(1) @binding(14)
var previousSkyRadianceTexture: texture_2d_array<f32>;
@group(1) @binding(15)
var previousSkyRadianceSampler: sampler;
var<private> worldNormal_1: vec3<f32>;
var<private> lightmapCoord_1: vec2<f32>;
@group(1) @binding(4)
var staticRadianceTexture: texture_2d_array<f32>;
@group(1) @binding(5)
var staticRadianceSampler: sampler;
@group(1) @binding(6)
var staticDirectionTexture: texture_2d_array<f32>;
@group(1) @binding(7)
var staticDirectionSampler: sampler;
@group(1) @binding(8)
var staticVisibilityTexture: texture_2d_array<f32>;
@group(1) @binding(9)
var staticVisibilitySampler: sampler;
@group(1) @binding(2)
var lightmapTexture: texture_2d<f32>;
@group(1) @binding(3)
var lightmapSampler: sampler;
@group(2) @binding(2)
var<storage> pointDepth: PointDepth;

fn wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(n: ptr<function, vec3<f32>>, v: ptr<function, vec3<f32>>, l: ptr<function, vec3<f32>>, base: ptr<function, vec3<f32>>, orm: ptr<function, vec3<f32>>) -> vec3<f32> {
    var h: vec3<f32>;
    var nl: f32;
    var nv: f32;
    var nh: f32;
    var r: f32;
    var a2_: f32;
    var d: f32;
    var k: f32;
    var f0_: vec3<f32>;
    var F: vec3<f32>;

    let _e157 = (*l);
    let _e158 = (*v);
    let _e160 = (*l);
    let _e161 = (*v);
    let _e163 = (*l);
    let _e164 = (*v);
    h = ((_e157 + _e158) / vec3(sqrt(max(dot((_e160 + _e161), (_e163 + _e164)), 0.0000000001f))));
    let _e171 = (*n);
    let _e172 = (*l);
    nl = clamp(dot(_e171, _e172), 0f, 1f);
    let _e175 = (*n);
    let _e176 = (*v);
    nv = max(dot(_e175, _e176), 0.001f);
    let _e179 = (*n);
    let _e180 = h;
    nh = clamp(dot(_e179, _e180), 0f, 1f);
    let _e184 = (*orm)[1u];
    r = clamp(_e184, 0.08f, 1f);
    let _e186 = r;
    let _e187 = r;
    let _e189 = r;
    let _e191 = r;
    a2_ = (((_e186 * _e187) * _e189) * _e191);
    let _e193 = nh;
    let _e194 = nh;
    let _e196 = a2_;
    d = (((_e193 * _e194) * (_e196 - 1f)) + 1f);
    let _e200 = r;
    let _e202 = r;
    k = (((_e200 + 1f) * (_e202 + 1f)) * 0.125f);
    let _e206 = (*base);
    let _e208 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e206, vec3(_e208));
    let _e211 = f0_;
    let _e212 = f0_;
    let _e215 = (*v);
    let _e216 = h;
    F = (_e211 + ((vec3(1f) - _e212) * pow((1f - clamp(dot(_e215, _e216), 0f, 1f)), 5f)));
    let _e223 = F;
    let _e227 = (*orm)[2u];
    let _e230 = (*base);
    let _e232 = F;
    let _e233 = a2_;
    let _e235 = d;
    let _e237 = d;
    let _e239 = nv;
    let _e240 = k;
    let _e243 = nl;
    let _e244 = k;
    return ((((vec3(1f) - _e223) * (1f - _e227)) * _e230) + ((_e232 * _e233) / vec3(((((4f * _e235) * _e237) * mix(_e239, 1f, _e240)) * mix(_e243, 1f, _e244)))));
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

    let _e165 = (*tag);
    bits = (u32(-(_e165)) - 1u);
    let _e169 = bits;
    inner = (f32((_e169 & 63u)) / 63f);
    let _e173 = bits;
    outer = (f32(((_e173 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e179 = bits;
    fill = (f32(((_e179 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e185 = bits;
    curve = ((_e185 >> bitcast<u32>(16u)) & 3u);
    let _e189 = bits;
    cookie = ((_e189 >> bitcast<u32>(18u)) & 3u);
    let _e193 = bits;
    bounce = (f32(((_e193 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e199 = (*toLight);
    let _e201 = (*axis);
    cosine = dot(-(_e199), _e201);
    let _e203 = outer;
    let _e204 = inner;
    let _e205 = cosine;
    cone = smoothstep(_e203, _e204, _e205);
    let _e207 = cookie;
    let _e209 = cone;
    if ((_e207 != 0u) && (_e209 > 0f)) {
        let _e213 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e213) < 0.99f)));
        let _e218 = up;
        let _e219 = (*axis);
        right = normalize(cross(_e218, _e219));
        let _e222 = (*toLight);
        let _e223 = right;
        let _e225 = (*toLight);
        let _e226 = (*axis);
        let _e227 = right;
        let _e231 = cosine;
        uv = (vec2<f32>(dot(_e222, _e223), dot(_e225, cross(_e226, _e227))) / vec2(max(_e231, 0.05f)));
        let _e235 = cookie;
        if (_e235 == 1u) {
            let _e238 = uv[0u];
            let _e241 = uv[1u];
            local = min(abs(_e238), abs(_e241));
        } else {
            let _e244 = cookie;
            if (_e244 == 2u) {
                let _e246 = uv;
                let _e247 = uv;
                local_1 = abs((dot(_e246, _e247) - 0.24f));
            } else {
                let _e252 = uv[0u];
                local_1 = abs((abs(_e252) - 0.32f));
            }
            let _e256 = local_1;
            local = _e256;
        }
        let _e257 = local;
        pattern = _e257;
        let _e258 = pattern;
        let _e262 = cone;
        cone = (_e262 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e258))));
    }
    let _e264 = (*distance2_);
    edge = max((1f - _e264), 0f);
    let _e267 = curve;
    if (_e267 == 0u) {
        let _e269 = edge;
        local_2 = _e269;
    } else {
        let _e270 = curve;
        if (_e270 == 1u) {
            let _e272 = edge;
            let _e273 = edge;
            local_3 = (_e272 * _e273);
        } else {
            let _e275 = edge;
            let _e276 = edge;
            let _e278 = curve;
            let _e281 = (*distance2_);
            local_3 = ((_e275 * _e276) / (1f + (select(12f, 4f, (_e278 == 2u)) * _e281)));
        }
        let _e285 = local_3;
        local_2 = _e285;
    }
    let _e286 = local_2;
    radial = _e286;
    let _e287 = radial;
    let _e288 = fill;
    let _e289 = cone;
    let _e292 = bounce;
    let _e293 = edge;
    let _e295 = edge;
    return vec2<f32>((_e287 * mix(_e288, 1f, _e289)), ((_e292 * _e293) * _e295));
}

fn wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(source: ptr<function, vec4<f32>>, radiance: ptr<function, vec4<f32>>, endpoint: ptr<function, vec4<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>, viewDir: ptr<function, vec3<f32>>, albedo: ptr<function, vec3<f32>>, orm_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var delta: vec3<f32>;
    var segment: vec3<f32>;
    var len2_: f32;
    var d2_: f32;
    var fraction: f32;
    var dir: vec3<f32>;
    var weights: vec2<f32>;
    var param: f32;
    var param_1: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: f32;
    var param_4: vec3<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;
    var halfDir: vec3<f32>;
    var spec: f32;
    var diffuse: f32;

    let _e169 = (*source);
    let _e171 = (*position);
    delta = (_e169.xyz - _e171);
    let _e174 = (*endpoint)[3u];
    if (_e174 > 0.5f) {
        let _e176 = (*endpoint);
        let _e178 = (*source);
        segment = (_e176.xyz - _e178.xyz);
        let _e181 = segment;
        let _e182 = segment;
        len2_ = dot(_e181, _e182);
        let _e184 = len2_;
        if (_e184 > 0.000001f) {
            let _e186 = segment;
            let _e187 = delta;
            let _e188 = segment;
            let _e191 = len2_;
            let _e195 = delta;
            delta = (_e195 + (_e186 * clamp((-(dot(_e187, _e188)) / _e191), 0f, 1f)));
        }
    }
    let _e197 = delta;
    let _e198 = delta;
    d2_ = dot(_e197, _e198);
    let _e200 = d2_;
    let _e202 = (*radiance)[3u];
    fraction = (_e200 * _e202);
    let _e204 = fraction;
    let _e206 = d2_;
    if ((_e204 >= 1f) || (_e206 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e209 = delta;
    dir = normalize(_e209);
    let _e211 = fraction;
    weights = vec2<f32>((1f - _e211), 0f);
    let _e215 = (*endpoint)[3u];
    if (_e215 < 0f) {
        let _e218 = (*endpoint)[3u];
        param = _e218;
        let _e219 = (*endpoint);
        param_1 = _e219.xyz;
        let _e221 = dir;
        param_2 = _e221;
        let _e222 = fraction;
        param_3 = _e222;
        let _e223 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
        weights = _e223;
    }
    let _e225 = (*orm_1)[0u];
    if (_e225 >= 0f) {
        let _e227 = (*radiance);
        let _e229 = (*normal);
        param_4 = _e229;
        let _e230 = (*viewDir);
        param_5 = _e230;
        let _e231 = dir;
        param_6 = _e231;
        let _e232 = (*albedo);
        param_7 = _e232;
        let _e233 = (*orm_1);
        param_8 = _e233;
        let _e234 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        let _e235 = (*normal);
        let _e236 = dir;
        let _e241 = weights[0u];
        let _e243 = (*albedo);
        let _e245 = weights[1u];
        return (_e227.xyz * (((_e234 * max(dot(_e235, _e236), 0f)) * _e241) + (_e243 * _e245)));
    }
    let _e249 = dir;
    let _e250 = (*viewDir);
    halfDir = (_e249 + _e250);
    let _e252 = (*normal);
    let _e253 = halfDir;
    let _e255 = halfDir;
    let _e256 = halfDir;
    spec = max((dot(_e252, _e253) / sqrt(max(dot(_e255, _e256), 0.0000000001f))), 0f);
    let _e262 = (*normal);
    let _e263 = dir;
    diffuse = max(dot(_e262, _e263), 0f);
    let _e266 = (*albedo);
    let _e267 = (*radiance);
    let _e270 = diffuse;
    let _e271 = spec;
    let _e276 = weights[0u];
    let _e279 = weights[1u];
    return ((_e266 * _e267.xyz) * (((_e270 + (0.2f * pow(_e271, 10f))) * _e276) + _e279));
}

fn wired_shadow_lookup_u0028_vf3_u003b_f1_u003b_f1_u003b(delta_1: ptr<function, vec3<f32>>, slot: ptr<function, f32>, edge_1: ptr<function, f32>) -> vec2<f32> {
    var a: vec3<f32>;
    var depth: f32;
    var face: f32;
    var uv_1: vec2<f32>;
    var receiver: f32;
    var phi_646_: bool;

    let _e150 = (*delta_1);
    a = abs(_e150);
    let _e153 = a[0u];
    let _e155 = a[1u];
    let _e158 = a[2u];
    depth = max(max(_e153, _e155), _e158);
    face = 0f;
    let _e161 = a[0u];
    let _e163 = a[1u];
    let _e164 = (_e161 >= _e163);
    phi_646_ = _e164;
    if _e164 {
        let _e166 = a[0u];
        let _e168 = a[2u];
        phi_646_ = (_e166 >= _e168);
    }
    let _e171 = phi_646_;
    if _e171 {
        let _e173 = (*delta_1)[0u];
        face = select(0f, 1f, (_e173 < 0f));
        let _e176 = (*delta_1);
        uv_1 = _e176.yz;
    } else {
        let _e179 = a[1u];
        let _e181 = a[2u];
        if (_e179 >= _e181) {
            let _e184 = (*delta_1)[1u];
            face = select(2f, 3f, (_e184 < 0f));
            let _e187 = (*delta_1);
            uv_1 = _e187.zx;
        } else {
            let _e190 = (*delta_1)[2u];
            face = select(4f, 5f, (_e190 < 0f));
            let _e193 = (*delta_1);
            uv_1 = _e193.xy;
        }
    }
    let _e195 = uv_1;
    let _e196 = (*edge_1);
    let _e198 = depth;
    let _e202 = (*edge_1);
    let _e206 = (*edge_1);
    uv_1 = floor(clamp(((_e195 * ((0.5f * _e196) / max(_e198, 0.001f))) + vec2((0.5f * _e202))), vec2(0f), vec2((_e206 - 1f))));
    let _e212 = depth;
    let _e213 = depth;
    receiver = (1f - (4f / max(4f, (_e212 - max(1f, (_e213 * 0.025f))))));
    let _e220 = (*slot);
    let _e222 = face;
    let _e226 = uv_1[1u];
    let _e227 = (*edge_1);
    let _e231 = uv_1[0u];
    let _e233 = receiver;
    return vec2<f32>((((((_e220 * 6f) + _e222) * 65536f) + (_e226 * _e227)) + _e231), _e233);
}

fn wired_iqm_linear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e143 = (*c);
    let _e149 = (*c);
    let _e152 = (*c);
    return select(pow(((_e143 + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e149 / vec3(12.92f)), (_e152 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
}

fn wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(base_1: ptr<function, vec3<f32>>, flags: ptr<function, u32>, n_1: ptr<function, vec3<f32>>, v_1: ptr<function, vec3<f32>>, orm_2: ptr<function, vec3<f32>>, grid: ptr<function, vec3<f32>>, x: ptr<function, vec3<f32>>, y: ptr<function, vec3<f32>>, z: ptr<function, vec3<f32>>) -> vec3<f32> {
    var ambient: vec3<f32>;
    var direct: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var f0_1: vec3<f32>;
    var lit: vec3<f32>;
    var luma: vec3<f32>;
    var l_1: vec3<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    ambient = vec3<f32>(1f, 1f, 1f);
    direct = vec3<f32>(0f, 0f, 0f);
    let _e164 = (*flags);
    if ((_e164 & 1u) != 0u) {
        let _e167 = (*grid);
        ambient = max(_e167, vec3<f32>(0f, 0f, 0f));
        let _e169 = (*x);
        let _e171 = (*n_1)[0u];
        let _e173 = (*y);
        let _e175 = (*n_1)[1u];
        let _e178 = (*z);
        let _e180 = (*n_1)[2u];
        direct = max((((_e169 * _e171) + (_e173 * _e175)) + (_e178 * _e180)), vec3<f32>(0f, 0f, 0f));
        let _e184 = (*flags);
        if ((_e184 & 4u) != 0u) {
            let _e187 = ambient;
            let _e188 = direct;
            param_9 = clamp((_e187 + _e188), vec3(0f), vec3(1f));
            let _e193 = wired_iqm_linear_u0028_vf3_u003b((&param_9));
            direct = _e193;
            let _e194 = ambient;
            param_10 = clamp(_e194, vec3(0f), vec3(1f));
            let _e198 = wired_iqm_linear_u0028_vf3_u003b((&param_10));
            ambient = _e198;
            let _e199 = ambient;
            let _e200 = direct;
            direct = (_e200 - _e199);
        }
    }
    let _e202 = (*flags);
    if ((_e202 & 131072u) == 0u) {
        let _e205 = (*base_1);
        let _e206 = ambient;
        let _e207 = direct;
        return (_e205 * (_e206 + _e207));
    }
    let _e210 = (*base_1);
    let _e212 = (*orm_2)[2u];
    f0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e210, vec3(_e212));
    let _e215 = (*base_1);
    let _e217 = (*orm_2)[2u];
    let _e220 = f0_1;
    let _e222 = (*orm_2)[1u];
    let _e227 = ambient;
    let _e230 = (*orm_2)[0u];
    lit = ((((_e215 * (1f - _e217)) + (_e220 * (1f - (_e222 * 0.5f)))) * _e227) * _e230);
    luma = vec3<f32>(0.2126f, 0.7152f, 0.0722f);
    let _e232 = (*x);
    let _e233 = luma;
    let _e235 = (*y);
    let _e236 = luma;
    let _e238 = (*z);
    let _e239 = luma;
    l_1 = vec3<f32>(dot(_e232, _e233), dot(_e235, _e236), dot(_e238, _e239));
    let _e242 = l_1;
    let _e243 = l_1;
    if (dot(_e242, _e243) <= 0.0000000001f) {
        let _e246 = lit;
        return _e246;
    }
    let _e247 = l_1;
    l_1 = normalize(_e247);
    let _e249 = lit;
    let _e250 = (*n_1);
    param_11 = _e250;
    let _e251 = (*v_1);
    param_12 = _e251;
    let _e252 = l_1;
    param_13 = _e252;
    let _e253 = (*base_1);
    param_14 = _e253;
    let _e254 = (*orm_2);
    param_15 = _e254;
    let _e255 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
    let _e256 = direct;
    return (_e249 + (_e255 * _e256));
}

fn wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b(n_2: ptr<function, vec3<f32>>, mapped: ptr<function, vec3<f32>>, dx: ptr<function, vec3<f32>>, dy: ptr<function, vec3<f32>>, du: ptr<function, vec2<f32>>, dv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var orient: f32;
    var t: vec3<f32>;
    var b: vec3<f32>;

    let _e152 = (*du)[0u];
    let _e154 = (*dv)[1u];
    let _e157 = (*du)[1u];
    let _e159 = (*dv)[0u];
    orient = sign(((_e152 * _e154) - (_e157 * _e159)));
    let _e163 = (*dx);
    let _e165 = (*dv)[1u];
    let _e167 = (*dy);
    let _e169 = (*du)[1u];
    let _e172 = orient;
    t = (((_e163 * _e165) - (_e167 * _e169)) * _e172);
    let _e174 = (*n_2);
    let _e175 = (*n_2);
    let _e176 = t;
    let _e179 = t;
    t = (_e179 - (_e174 * dot(_e175, _e176)));
    let _e181 = t;
    let _e182 = t;
    if (dot(_e181, _e182) <= 0.0000000000000001f) {
        let _e185 = (*n_2);
        return _e185;
    }
    let _e186 = t;
    t = normalize(_e186);
    let _e188 = (*n_2);
    let _e189 = t;
    b = cross(_e188, _e189);
    let _e191 = b;
    let _e192 = (*dy);
    let _e194 = (*du)[0u];
    let _e196 = (*dx);
    let _e198 = (*dv)[0u];
    let _e201 = orient;
    let _e206 = b;
    b = (_e206 * -(sign(dot(_e191, (((_e192 * _e194) - (_e196 * _e198)) * _e201)))));
    let _e208 = t;
    let _e210 = (*mapped)[0u];
    let _e212 = b;
    let _e214 = (*mapped)[1u];
    let _e217 = (*n_2);
    let _e219 = (*mapped)[2u];
    return normalize((((_e208 * _e210) + (_e212 * _e214)) + (_e217 * _e219)));
}

fn wired_lighting_decode_oct_u0028_vf2_u003b(encoded: ptr<function, vec2<f32>>) -> vec3<f32> {
    var f: vec2<f32>;
    var n_3: vec3<f32>;
    var folded: vec2<f32>;

    let _e146 = (*encoded);
    f = ((_e146 * 2f) - vec2(1f));
    let _e150 = f;
    let _e152 = f[0u];
    let _e156 = f[1u];
    n_3 = vec3<f32>(_e150.x, _e150.y, ((1f - abs(_e152)) - abs(_e156)));
    let _e163 = n_3[2u];
    if (_e163 < 0f) {
        let _e165 = n_3;
        let _e170 = n_3;
        folded = ((vec2(1f) - abs(_e165.yx)) * sign(_e170.xy));
        let _e174 = folded;
        n_3[0u] = _e174.x;
        n_3[1u] = _e174.y;
    }
    let _e179 = n_3;
    return normalize(_e179);
}

fn wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b(radiance_1: ptr<function, vec3<f32>>, encodedDirection: ptr<function, vec2<f32>>, materialNormal: ptr<function, vec3<f32>>) -> vec3<f32> {
    var dominantDirection: vec3<f32>;
    var param_16: vec2<f32>;

    let _e147 = (*encodedDirection);
    param_16 = _e147;
    let _e148 = wired_lighting_decode_oct_u0028_vf2_u003b((&param_16));
    dominantDirection = _e148;
    let _e149 = (*radiance_1);
    let _e151 = (*materialNormal);
    let _e153 = dominantDirection;
    return (max(_e149, vec3<f32>(0f, 0f, 0f)) * max(dot(normalize(_e151), _e153), 0f));
}

fn wired_iqm_paint_u0028_vf4_u003b_vf3_u003b(texel: ptr<function, vec4<f32>>, tint: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_17: vec3<f32>;

    let _e145 = (*texel);
    let _e147 = (*tint);
    param_17 = _e147;
    let _e148 = wired_iqm_linear_u0028_vf3_u003b((&param_17));
    let _e150 = (*texel)[3u];
    return (_e145.xyz * mix(vec3<f32>(1f, 1f, 1f), _e148, vec3(_e150)));
}

fn wired_display_visibility_u0028_vf3_u003b(sceneColor: ptr<function, vec3<f32>>) -> vec3<f32> {
    var exposed: vec3<f32>;
    var luminance: f32;
    var curved: f32;
    var phi_344_: bool;
    var phi_351_: bool;

    let _e146 = (*sceneColor);
    let _e150 = productDraw.viewForward[3u];
    exposed = (max(_e146, vec3<f32>(0f, 0f, 0f)) * _e150);
    let _e152 = exposed;
    luminance = dot(_e152, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e154 = luminance;
    let _e155 = (_e154 > 0f);
    phi_344_ = _e155;
    if _e155 {
        let _e156 = luminance;
        let _e159 = productDraw.viewUp[3u];
        phi_344_ = (_e156 < _e159);
    }
    let _e162 = phi_344_;
    phi_351_ = _e162;
    if _e162 {
        let _e165 = productDraw.viewLeft[3u];
        phi_351_ = (_e165 != 1f);
    }
    let _e168 = phi_351_;
    if _e168 {
        let _e169 = luminance;
        let _e172 = productDraw.viewUp[3u];
        let _e176 = productDraw.viewLeft[3u];
        let _e180 = productDraw.viewUp[3u];
        curved = (pow((_e169 / _e172), _e176) * _e180);
        let _e182 = curved;
        let _e183 = luminance;
        let _e185 = exposed;
        exposed = (_e185 * (_e182 / _e183));
    }
    let _e187 = exposed;
    return _e187;
}

fn wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b(authored: ptr<function, vec3<f32>>, physical: ptr<function, vec3<f32>>, blend: ptr<function, f32>) -> vec3<f32> {
    var authoredEnergy: f32;
    var physicalEnergy: f32;
    var scale: f32;
    var physicalTint: vec3<f32>;
    var local_4: vec3<f32>;
    var relit: vec3<f32>;

    let _e151 = (*authored);
    authoredEnergy = dot(max(_e151, vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e154 = (*physical);
    physicalEnergy = dot(max(_e154, vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e157 = authoredEnergy;
    if (_e157 <= 0.00001f) {
        let _e159 = (*authored);
        let _e160 = (*physical);
        let _e161 = (*blend);
        return mix(_e159, _e160, vec3(_e161));
    }
    let _e164 = physicalEnergy;
    let _e165 = authoredEnergy;
    scale = clamp((_e164 / max(_e165, 0.18f)), 0.65f, 1.75f);
    let _e169 = physicalEnergy;
    if (_e169 > 0.00001f) {
        let _e171 = (*physical);
        let _e172 = physicalEnergy;
        local_4 = (_e171 / vec3(_e172));
    } else {
        local_4 = vec3<f32>(1f, 1f, 1f);
    }
    let _e175 = local_4;
    physicalTint = _e175;
    let _e176 = (*authored);
    let _e177 = scale;
    let _e179 = physicalTint;
    let _e184 = (*physical);
    relit = (((_e176 * _e177) * mix(vec3<f32>(1f, 1f, 1f), clamp(_e179, vec3<f32>(0.5f, 0.5f, 0.5f), vec3<f32>(2f, 2f, 2f)), vec3(0.12f))) + (_e184 * 0.08f));
    let _e187 = (*authored);
    let _e188 = relit;
    let _e189 = (*blend);
    return mix(_e187, _e188, vec3(_e189));
}

fn wired_sky_cube_uv_layer_u0028_vf3_u003b(dir_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var a_1: vec3<f32>;
    var face_1: u32;
    var uv_2: vec2<f32>;
    var phi_206_: bool;

    let _e146 = (*dir_1);
    a_1 = abs(_e146);
    let _e149 = a_1[0u];
    let _e151 = a_1[1u];
    let _e152 = (_e149 >= _e151);
    phi_206_ = _e152;
    if _e152 {
        let _e154 = a_1[0u];
        let _e156 = a_1[2u];
        phi_206_ = (_e154 >= _e156);
    }
    let _e159 = phi_206_;
    if _e159 {
        let _e161 = (*dir_1)[0u];
        if (_e161 >= 0f) {
            face_1 = 0u;
            let _e164 = (*dir_1)[2u];
            let _e167 = (*dir_1)[1u];
            let _e171 = a_1[0u];
            uv_2 = (vec2<f32>(-(_e164), -(_e167)) / vec2(_e171));
        } else {
            face_1 = 1u;
            let _e175 = (*dir_1)[2u];
            let _e177 = (*dir_1)[1u];
            let _e181 = a_1[0u];
            uv_2 = (vec2<f32>(_e175, -(_e177)) / vec2(_e181));
        }
    } else {
        let _e185 = a_1[1u];
        let _e187 = a_1[2u];
        if (_e185 >= _e187) {
            let _e190 = (*dir_1)[1u];
            if (_e190 >= 0f) {
                face_1 = 2u;
                let _e193 = (*dir_1)[0u];
                let _e195 = (*dir_1)[2u];
                let _e198 = a_1[1u];
                uv_2 = (vec2<f32>(_e193, _e195) / vec2(_e198));
            } else {
                face_1 = 3u;
                let _e202 = (*dir_1)[0u];
                let _e204 = (*dir_1)[2u];
                let _e208 = a_1[1u];
                uv_2 = (vec2<f32>(_e202, -(_e204)) / vec2(_e208));
            }
        } else {
            let _e212 = (*dir_1)[2u];
            if (_e212 >= 0f) {
                face_1 = 4u;
                let _e215 = (*dir_1)[0u];
                let _e217 = (*dir_1)[1u];
                let _e221 = a_1[2u];
                uv_2 = (vec2<f32>(_e215, -(_e217)) / vec2(_e221));
            } else {
                face_1 = 5u;
                let _e225 = (*dir_1)[0u];
                let _e228 = (*dir_1)[1u];
                let _e232 = a_1[2u];
                uv_2 = (vec2<f32>(-(_e225), -(_e228)) / vec2(_e232));
            }
        }
    }
    let _e235 = uv_2;
    let _e238 = ((_e235 * 0.5f) + vec2(0.5f));
    let _e239 = face_1;
    return vec3<f32>(_e238.x, _e238.y, f32(_e239));
}

fn wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(skyTexture: texture_2d_array<f32>, skySampler: sampler, direction: ptr<function, vec3<f32>>, lod: ptr<function, f32>) -> vec3<f32> {
    var param_18: vec3<f32>;

    let _e147 = (*direction);
    param_18 = _e147;
    let _e148 = wired_sky_cube_uv_layer_u0028_vf3_u003b((&param_18));
    let _e149 = (*lod);
    let _e155 = textureSampleLevel(skyTexture, skySampler, vec2<f32>(_e148.x, _e148.y), i32(_e148.z), _e149);
    return _e155.xyz;
}

fn wiredWriteTrust_u0028_vf4_u003b(sceneColor_1: ptr<function, vec4<f32>>) {
    var marking: bool;
    var blended: bool;

    let _e147 = productMaterial.beamFlags[2u];
    marking = (_e147 != 0u);
    let _e151 = productMaterial.beamFlags[3u];
    blended = (_e151 != 0u);
    let _e153 = blended;
    if !(_e153) {
        let _e155 = marking;
        outCoverage = vec4<f32>(select(1f, 0f, _e155), 0f, 0f, 1f);
    } else {
        let _e158 = marking;
        if _e158 {
            let _e160 = (*sceneColor_1)[0u];
            let _e162 = (*sceneColor_1)[1u];
            let _e164 = (*sceneColor_1)[2u];
            let _e169 = (*sceneColor_1)[3u];
            outCoverage = vec4<f32>(clamp(max(_e160, max(_e162, _e164)), 0f, 1f), 0f, 0f, clamp(_e169, 0f, 1f));
        } else {
            outCoverage = vec4<f32>(0f, 0f, 0f, 0f);
        }
    }
    return;
}

fn wired_aerial_inscatter_u0028_vf3_u003b_vf3_u003b(mediaColor: ptr<function, vec3<f32>>, viewDir_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var packedHaze: u32;
    var aerial: f32;
    var skyViewUv: vec2<f32>;
    var skyIn: vec3<f32>;
    var param_19: vec3<f32>;
    var param_20: f32;
    var skySum: vec3<f32>;
    var face_2: i32;
    var axis_1: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: f32;
    var skyMean: f32;
    var directional: vec3<f32>;
    var sunDir: vec3<f32>;
    var cosT: f32;
    var hg: f32;
    var tinted: vec3<f32>;

    let _e163 = productDraw.atmosphereFroxelGrid[3u];
    packedHaze = _e163;
    let _e164 = packedHaze;
    aerial = (f32((_e164 >> bitcast<u32>(24u))) / 255f);
    let _e169 = aerial;
    if (_e169 <= 0f) {
        let _e171 = (*mediaColor);
        return _e171;
    }
    let _e174 = productDraw.atmosphereHeightSky[2u];
    if (_e174 > 0f) {
        let _e177 = (*viewDir_1)[1u];
        let _e179 = (*viewDir_1)[0u];
        let _e185 = (*viewDir_1)[2u];
        skyViewUv = vec2<f32>(fract(((atan2(_e177, _e179) / 6.2831855f) + 0.5f)), clamp(((asin(clamp(_e185, -1f, 1f)) / 3.1415927f) + 0.5f), 0f, 1f));
        let _e192 = skyViewUv;
        let _e193 = textureSampleLevel(physicalSkyTexture, physicalSkySampler, _e192, 0f);
        skyIn = _e193.xyz;
    } else {
        let _e195 = (*viewDir_1);
        param_19 = _e195;
        param_20 = 4f;
        let _e196 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_19), (&param_20));
        skyIn = _e196;
    }
    skySum = vec3<f32>(0f, 0f, 0f);
    face_2 = 0i;
    loop {
        let _e197 = face_2;
        if (_e197 < 6i) {
            axis_1 = vec3<f32>(0f, 0f, 0f);
            let _e199 = face_2;
            let _e201 = face_2;
            axis_1[(_e199 / 2i)] = select(1f, -1f, ((_e201 & 1i) != 0i));
            let _e206 = axis_1;
            param_21 = _e206;
            param_22 = 7f;
            let _e207 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_21), (&param_22));
            let _e208 = skySum;
            skySum = (_e208 + _e207);
            continue;
        } else {
            break;
        }
        continuing {
            let _e210 = face_2;
            face_2 = (_e210 + 1i);
        }
    }
    let _e212 = skySum;
    skyMean = max(dot((_e212 / vec3(6f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f)), 0.0001f);
    let _e217 = skyIn;
    let _e218 = skyMean;
    directional = (_e217 / vec3(_e218));
    let _e221 = packedHaze;
    sunDir = normalize((unpack4x8snorm(_e221).xyz + vec3<f32>(0.000001f, 0.000001f, 0.000001f)));
    let _e226 = (*viewDir_1);
    let _e227 = sunDir;
    cosT = dot(_e226, _e227);
    let _e229 = cosT;
    hg = (0.6975f / max(pow((1.3025f - (1.1f * _e229)), 1.5f), 0.0001f));
    let _e235 = (*mediaColor);
    let _e236 = directional;
    let _e238 = aerial;
    tinted = (_e235 * mix(vec3<f32>(1f, 1f, 1f), clamp(_e236, vec3<f32>(0.35f, 0.35f, 0.35f), vec3<f32>(3f, 3f, 3f)), vec3(_e238)));
    let _e242 = tinted;
    let _e243 = hg;
    let _e246 = aerial;
    return (_e242 * mix(1f, (0.75f + (0.25f * _e243)), _e246));
}

fn wired_atmosphere_sample_u0028_() -> vec4<f32> {
    var grid_1: vec3<u32>;
    var x_1: u32;
    var y_1: u32;
    var farDistance: f32;
    var viewDistance: f32;
    var slice: f32;
    var z_1: u32;
    var density: f32;
    var distanceToEye: f32;
    var heightWeight: f32;
    var transmittance: f32;
    var inscatter: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec3<f32>;

    let _e158 = productDraw.viewOriginDrawSpace[3u];
    if (_e158 >= 0.5f) {
        return vec4<f32>(0f, 0f, 0f, 1f);
    }
    let _e162 = productDraw.atmosphereFroxelGrid[2u];
    if (_e162 > 0u) {
        let _e165 = productDraw.atmosphereFroxelGrid;
        grid_1 = _e165.xyz;
        let _e168 = gl_FragCoord_1[0u];
        let _e172 = grid_1[0u];
        x_1 = min((u32(_e168) / 16u), (_e172 - 1u));
        let _e176 = gl_FragCoord_1[1u];
        let _e180 = grid_1[1u];
        y_1 = min((u32(_e176) / 16u), (_e180 - 1u));
        let _e185 = productDraw.atmosphereColorVisibility[3u];
        farDistance = max(_e185, 4.01f);
        let _e187 = worldPosition_1;
        let _e189 = productDraw.atmosphereEyeDensity;
        let _e193 = productDraw.viewForward;
        viewDistance = dot((_e187 - _e189.xyz), _e193.xyz);
        let _e196 = viewDistance;
        let _e200 = farDistance;
        slice = clamp((log((max(_e196, 4f) / 4f)) / log((_e200 / 4f))), 0f, 0.9999f);
        let _e205 = slice;
        let _e207 = grid_1[2u];
        let _e212 = grid_1[2u];
        z_1 = min(u32((_e205 * f32(_e207))), (_e212 - 1u));
        let _e217 = productDraw.atmosphereFroxelGrid[3u];
        let _e218 = z_1;
        let _e220 = grid_1[1u];
        let _e222 = y_1;
        let _e225 = grid_1[0u];
        let _e228 = x_1;
        let _e232 = atmosphereFroxels.values[((_e217 + (((_e218 * _e220) + _e222) * _e225)) + _e228)];
        return _e232;
    }
    let _e235 = productDraw.atmosphereEyeDensity[3u];
    density = _e235;
    let _e238 = productDraw.atmosphereColorVisibility[3u];
    if (_e238 > 0f) {
        let _e240 = density;
        let _e243 = productDraw.atmosphereColorVisibility[3u];
        density = max(_e240, (3.912023f / _e243));
    }
    let _e246 = density;
    if (_e246 <= 0f) {
        return vec4<f32>(0f, 0f, 0f, 1f);
    }
    let _e248 = worldPosition_1;
    let _e250 = productDraw.atmosphereEyeDensity;
    distanceToEye = length((_e248 - _e250.xyz));
    let _e256 = productDraw.atmosphereHeightSky[1u];
    let _e259 = worldPosition_1[2u];
    let _e262 = productDraw.atmosphereHeightSky[0u];
    heightWeight = exp((-(_e256) * max((_e259 - _e262), 0f)));
    let _e267 = density;
    let _e269 = heightWeight;
    let _e271 = distanceToEye;
    transmittance = clamp(exp(((-(_e267) * _e269) * _e271)), 0f, 1f);
    let _e275 = worldPosition_1;
    let _e277 = productDraw.atmosphereEyeDensity;
    let _e282 = productDraw.atmosphereColorVisibility;
    param_23 = _e282.xyz;
    param_24 = normalize((_e275 - _e277.xyz));
    let _e284 = wired_aerial_inscatter_u0028_vf3_u003b_vf3_u003b((&param_23), (&param_24));
    inscatter = _e284;
    let _e285 = inscatter;
    let _e286 = transmittance;
    let _e288 = (_e285 * (1f - _e286));
    let _e289 = transmittance;
    return vec4<f32>(_e288.x, _e288.y, _e288.z, _e289);
}

fn wired_ui_coverage_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> f32 {
    var d_1: f32;

    let _e145 = (*rgb)[0u];
    let _e147 = (*rgb)[1u];
    let _e150 = (*rgb)[0u];
    let _e152 = (*rgb)[1u];
    let _e155 = (*rgb)[2u];
    d_1 = (max(min(_e145, _e147), min(max(_e150, _e152), _e155)) - 0.5f);
    let _e159 = d_1;
    let _e160 = d_1;
    let _e161 = fwidth(_e160);
    return clamp(((_e159 / max(_e161, 0.0009765625f)) + 0.5f), 0f, 1f);
}

fn main_1() {
    var base_2: vec4<f32>;
    var param_25: vec3<f32>;
    var linearColor: vec3<f32>;
    var param_26: vec4<f32>;
    var direction_1: vec3<f32>;
    var current: vec3<f32>;
    var param_27: vec3<f32>;
    var param_28: f32;
    var previous: vec3<f32>;
    var param_29: vec3<f32>;
    var param_30: f32;
    var direction_2: vec3<f32>;
    var physicalUv: vec2<f32>;
    var physical_1: vec3<f32>;
    var param_31: vec3<f32>;
    var param_32: vec3<f32>;
    var param_33: f32;
    var param_34: vec3<f32>;
    var param_35: vec4<f32>;
    var param_36: vec3<f32>;
    var param_37: vec4<f32>;
    var alphaMode: i32;
    var iqmFlags: u32;
    var tint_1: vec3<f32>;
    var param_38: vec4<f32>;
    var param_39: vec3<f32>;
    var localSh: vec3<f32>;
    var address: vec3<f32>;
    var radiance_2: vec3<f32>;
    var encodedDirection_1: vec2<f32>;
    var lighting: vec3<f32>;
    var param_40: vec3<f32>;
    var param_41: vec2<f32>;
    var param_42: vec3<f32>;
    var boosted: vec3<f32>;
    var peak: f32;
    var local_5: vec3<f32>;
    var lit_1: vec3<f32>;
    var surfaceNormal: vec3<f32>;
    var orm_3: vec3<f32>;
    var du_1: vec2<f32>;
    var dv_1: vec2<f32>;
    var scale_1: vec2<f32>;
    var uv_3: vec2<f32>;
    var mapped_1: vec3<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec2<f32>;
    var param_49: vec3<f32>;
    var param_50: u32;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: vec3<f32>;
    var metallic: f32;
    var roughness: f32;
    var occlusion: f32;
    var environmentBlend: f32;
    var normal_1: vec3<f32>;
    var viewDirection: vec3<f32>;
    var reflected: vec3<f32>;
    var currentSpecular: vec3<f32>;
    var param_58: vec3<f32>;
    var param_59: f32;
    var previousSpecular: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: f32;
    var f0_2: vec3<f32>;
    var nDotV: f32;
    var fresnel: vec3<f32>;
    var specularIbl: vec3<f32>;
    var c_1: i32;
    var p: vec3<f32>;
    var xy: vec2<u32>;
    var ix: u32;
    var z_2: f32;
    var viewDir_2: vec3<f32>;
    var n_4: vec3<f32>;
    var i: i32;
    var source_1: vec4<f32>;
    var endpoint_1: vec4<f32>;
    var q: vec2<f32>;
    var param_62: vec3<f32>;
    var param_63: f32;
    var param_64: f32;
    var param_65: vec4<f32>;
    var param_66: vec4<f32>;
    var param_67: vec4<f32>;
    var param_68: vec3<f32>;
    var param_69: vec3<f32>;
    var param_70: vec3<f32>;
    var param_71: vec3<f32>;
    var param_72: vec3<f32>;
    var media: vec4<f32>;
    var local_6: vec3<f32>;
    var param_73: vec3<f32>;
    var local_7: f32;
    var param_74: vec4<f32>;
    var phi_1693_: bool;
    var phi_1734_: bool;
    var phi_1794_: bool;
    var phi_1856_: bool;
    var phi_1963_: bool;
    var phi_2242_: bool;
    var phi_2279_: bool;
    var phi_2286_: bool;
    var phi_2352_: bool;
    var phi_2406_: bool;
    var phi_2449_: bool;
    var phi_2450_: bool;

    let _e246 = texCoord_1;
    let _e247 = textureSample(baseTexture, baseSampler, _e246);
    base_2 = _e247;
    let _e250 = productMaterial.beamFlags[1u];
    if (_e250 != 0u) {
        let _e252 = base_2;
        param_25 = _e252.xyz;
        let _e254 = wired_ui_coverage_u0028_vf3_u003b((&param_25));
        base_2 = vec4<f32>(1f, 1f, 1f, _e254);
    }
    let _e258 = productMaterial.beamFlags[0u];
    if (_e258 != 0u) {
        let _e260 = color_1;
        let _e267 = color_1;
        let _e271 = color_1;
        linearColor = select(pow(((_e260.xyz + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e267.xyz / vec3(12.92f)), (_e271.xyz <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
        let _e275 = base_2;
        let _e277 = linearColor;
        let _e279 = wired_atmosphere_sample_u0028_();
        let _e281 = ((_e275.xyz * _e277) * _e279.w);
        let _e283 = base_2[3u];
        let _e285 = color_1[3u];
        outColor = vec4<f32>(_e281.x, _e281.y, _e281.z, (_e283 * _e285));
        let _e291 = outColor;
        param_26 = _e291;
        wiredWriteTrust_u0028_vf4_u003b((&param_26));
        return;
    }
    let _e294 = productDraw.atmosphereHeightSky[3u];
    let _e295 = (_e294 > 0.5f);
    phi_1693_ = _e295;
    if _e295 {
        let _e298 = productDraw.emissiveRadiance[3u];
        phi_1693_ = (_e298 >= 0f);
    }
    let _e301 = phi_1693_;
    if _e301 {
        let _e302 = worldPosition_1;
        let _e304 = productDraw.atmosphereEyeDensity;
        direction_1 = normalize((_e302 - _e304.xyz));
        let _e308 = direction_1;
        param_27 = _e308;
        param_28 = 0f;
        let _e309 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_27), (&param_28));
        current = _e309;
        let _e310 = direction_1;
        param_29 = _e310;
        param_30 = 0f;
        let _e311 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_29), (&param_30));
        previous = _e311;
        let _e312 = previous;
        let _e313 = current;
        let _e316 = productDraw.emissiveRadiance[3u];
        let _e319 = mix(_e312, _e313, vec3(clamp(_e316, 0f, 1f)));
        base_2 = vec4<f32>(_e319.x, _e319.y, _e319.z, 1f);
    }
    let _e326 = productDraw.atmosphereHeightSky[3u];
    let _e327 = (_e326 > 0.5f);
    phi_1734_ = _e327;
    if _e327 {
        let _e330 = productDraw.atmosphereHeightSky[2u];
        phi_1734_ = (_e330 > 0f);
    }
    let _e333 = phi_1734_;
    if _e333 {
        let _e334 = worldPosition_1;
        let _e336 = productDraw.atmosphereEyeDensity;
        direction_2 = normalize((_e334 - _e336.xyz));
        let _e341 = direction_2[1u];
        let _e343 = direction_2[0u];
        let _e348 = direction_2[2u];
        physicalUv = vec2<f32>(((atan2(_e341, _e343) / 6.2831855f) + 0.5f), ((asin(clamp(_e348, -1f, 1f)) / 3.1415927f) + 0.5f));
        let _e354 = physicalUv;
        let _e355 = textureSample(physicalSkyTexture, physicalSkySampler, _e354);
        physical_1 = _e355.xyz;
        let _e359 = productDraw.atmosphereHeightSky[2u];
        let _e361 = base_2;
        param_31 = _e361.xyz;
        let _e363 = physical_1;
        param_32 = _e363;
        param_33 = clamp(_e359, 0f, 1f);
        let _e364 = wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_31), (&param_32), (&param_33));
        param_34 = _e364;
        let _e365 = wired_display_visibility_u0028_vf3_u003b((&param_34));
        outColor = vec4<f32>(_e365.x, _e365.y, _e365.z, 1f);
        let _e370 = outColor;
        param_35 = _e370;
        wiredWriteTrust_u0028_vf4_u003b((&param_35));
        return;
    }
    let _e373 = productDraw.atmosphereHeightSky[3u];
    let _e374 = (_e373 > 0.5f);
    phi_1794_ = _e374;
    if _e374 {
        let _e377 = productDraw.emissiveRadiance[3u];
        phi_1794_ = (_e377 >= 0f);
    }
    let _e380 = phi_1794_;
    if _e380 {
        let _e381 = base_2;
        param_36 = _e381.xyz;
        let _e383 = wired_display_visibility_u0028_vf3_u003b((&param_36));
        outColor = vec4<f32>(_e383.x, _e383.y, _e383.z, 1f);
        let _e388 = outColor;
        param_37 = _e388;
        wiredWriteTrust_u0028_vf4_u003b((&param_37));
        return;
    }
    let _e391 = productDraw.viewportAlpha[2u];
    alphaMode = i32((_e391 + 0.5f));
    let _e397 = productDraw.localSh[0i][3u];
    iqmFlags = u32(_e397);
    let _e399 = iqmFlags;
    if ((_e399 & 65536u) != 0u) {
        let _e405 = productDraw.localSh[1i][3u];
        let _e409 = productDraw.localSh[2i][3u];
        let _e413 = productDraw.localSh[3i][3u];
        tint_1 = vec3<f32>(_e405, _e409, _e413);
        let _e415 = base_2;
        param_38 = _e415;
        let _e416 = tint_1;
        param_39 = _e416;
        let _e417 = wired_iqm_paint_u0028_vf4_u003b_vf3_u003b((&param_38), (&param_39));
        base_2 = vec4<f32>(_e417.x, _e417.y, _e417.z, 1f);
    } else {
        let _e423 = productMaterial.baseColor;
        let _e424 = base_2;
        base_2 = (_e424 * _e423);
    }
    let _e426 = alphaMode;
    let _e427 = (_e426 == 1i);
    phi_1856_ = _e427;
    if _e427 {
        let _e429 = base_2[3u];
        let _e432 = productDraw.viewportAlpha[3u];
        phi_1856_ = (_e429 < _e432);
    }
    let _e435 = phi_1856_;
    if _e435 {
        discard;
    }
    let _e438 = productDraw.localSh[0i];
    let _e442 = productDraw.localSh[1i];
    let _e445 = worldNormal_1[0u];
    let _e450 = productDraw.localSh[2i];
    let _e453 = worldNormal_1[1u];
    let _e458 = productDraw.localSh[3i];
    let _e461 = worldNormal_1[2u];
    localSh = max((((_e438.xyz + (_e442.xyz * _e445)) + (_e450.xyz * _e453)) + (_e458.xyz * _e461)), vec3<f32>(0f, 0f, 0f));
    let _e467 = productDraw.staticLighting[0u];
    if (_e467 == 2u) {
        let _e469 = lightmapCoord_1;
        let _e472 = productDraw.staticLighting[1u];
        address = vec3<f32>(_e469.x, _e469.y, f32(_e472));
        let _e477 = address;
        let _e483 = textureSample(staticRadianceTexture, staticRadianceSampler, vec2<f32>(_e477.x, _e477.y), i32(_e477.z));
        radiance_2 = _e483.xyz;
        let _e485 = address;
        let _e491 = textureSample(staticDirectionTexture, staticDirectionSampler, vec2<f32>(_e485.x, _e485.y), i32(_e485.z));
        encodedDirection_1 = _e491.xy;
        let _e495 = productDraw.staticLighting[2u];
        if (_e495 == 2u) {
            let _e497 = encodedDirection_1;
            encodedDirection_1 = ((_e497 * 0.5f) + vec2(0.5f));
        }
        let _e501 = radiance_2;
        param_40 = _e501;
        let _e502 = encodedDirection_1;
        param_41 = _e502;
        let _e503 = worldNormal_1;
        param_42 = _e503;
        let _e504 = wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b((&param_40), (&param_41), (&param_42));
        lighting = _e504;
        let _e507 = productDraw.staticLighting[3u];
        if (_e507 != 0u) {
            let _e509 = address;
            let _e515 = textureSample(staticVisibilityTexture, staticVisibilitySampler, vec2<f32>(_e509.x, _e509.y), i32(_e509.z));
            let _e517 = lighting;
            lighting = (_e517 * _e515.x);
        }
    } else {
        let _e521 = productDraw.staticLighting[0u];
        let _e522 = (_e521 == 1u);
        phi_1963_ = _e522;
        if !(_e522) {
            let _e526 = productDraw.projectionLightmap[3u];
            phi_1963_ = (_e526 >= 0.5f);
        }
        let _e529 = phi_1963_;
        if _e529 {
            let _e530 = lightmapCoord_1;
            let _e531 = textureSample(lightmapTexture, lightmapSampler, _e530);
            let _e535 = productDraw.projectionLightmap[3u];
            boosted = (_e531.xyz * max(_e535, 1f));
            let _e539 = boosted[0u];
            let _e541 = boosted[1u];
            let _e543 = boosted[2u];
            peak = max(_e539, max(_e541, _e543));
            let _e546 = peak;
            if (_e546 > 1f) {
                let _e548 = boosted;
                let _e549 = peak;
                local_5 = (_e548 / vec3(_e549));
            } else {
                let _e552 = boosted;
                local_5 = _e552;
            }
            let _e553 = local_5;
            lighting = _e553;
        } else {
            let _e557 = productDraw.localSh[0i][3u];
            let _e559 = localSh;
            lighting = select(vec3<f32>(1f, 1f, 1f), _e559, vec3((_e557 >= 0.5f)));
        }
    }
    let _e562 = base_2;
    let _e564 = lighting;
    let _e566 = color_1;
    let _e569 = base_2;
    let _e572 = productDraw.emissiveRadiance;
    lit_1 = (((_e562.xyz * _e564) * _e566.xyz) + (_e569.xyz * _e572.xyz));
    let _e576 = worldNormal_1;
    surfaceNormal = normalize(_e576);
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    let _e578 = iqmFlags;
    if ((_e578 & 262144u) != 0u) {
        let _e581 = iqmFlags;
        if ((_e581 & 131072u) != 0u) {
            let _e584 = texCoord_1;
            let _e585 = dpdx(_e584);
            du_1 = _e585;
            let _e586 = texCoord_1;
            let _e587 = dpdy(_e586);
            dv_1 = _e587;
            scale_1 = vec2<f32>(0.5f, 1f);
            let _e588 = texCoord_1;
            let _e590 = scale_1;
            uv_3 = (fract(_e588) * _e590);
            let _e592 = uv_3;
            let _e593 = du_1;
            let _e594 = scale_1;
            let _e596 = dv_1;
            let _e597 = scale_1;
            let _e599 = textureSampleGrad(lightmapTexture, lightmapSampler, _e592, (_e593 * _e594), (_e596 * _e597));
            mapped_1 = ((_e599.xyz * 2f) - vec3(1f));
            let _e604 = uv_3;
            let _e606 = du_1;
            let _e607 = scale_1;
            let _e609 = dv_1;
            let _e610 = scale_1;
            let _e612 = textureSampleGrad(lightmapTexture, lightmapSampler, (_e604 + vec2<f32>(0.5f, 0f)), (_e606 * _e607), (_e609 * _e610));
            orm_3 = _e612.xyz;
            let _e614 = worldPosition_1;
            let _e615 = dpdx(_e614);
            let _e616 = worldPosition_1;
            let _e617 = dpdy(_e616);
            let _e618 = surfaceNormal;
            param_43 = _e618;
            let _e619 = mapped_1;
            param_44 = _e619;
            param_45 = _e615;
            param_46 = _e617;
            let _e620 = du_1;
            param_47 = _e620;
            let _e621 = dv_1;
            param_48 = _e621;
            let _e622 = wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b((&param_43), (&param_44), (&param_45), (&param_46), (&param_47), (&param_48));
            surfaceNormal = _e622;
        }
        let _e624 = productDraw.viewOriginDrawSpace;
        let _e626 = worldPosition_1;
        let _e629 = base_2;
        param_49 = _e629.xyz;
        let _e631 = iqmFlags;
        param_50 = _e631;
        let _e632 = surfaceNormal;
        param_51 = _e632;
        param_52 = normalize((_e624.xyz - _e626));
        let _e633 = orm_3;
        param_53 = _e633;
        let _e636 = productDraw.localSh[0i];
        param_54 = _e636.xyz;
        let _e640 = productDraw.localSh[1i];
        param_55 = _e640.xyz;
        let _e644 = productDraw.localSh[2i];
        param_56 = _e644.xyz;
        let _e648 = productDraw.localSh[3i];
        param_57 = _e648.xyz;
        let _e650 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        lit_1 = _e650;
    }
    let _e653 = productMaterial.factors[0u];
    if (_e653 >= 0f) {
        let _e657 = productMaterial.factors[0u];
        metallic = clamp(_e657, 0f, 1f);
        let _e661 = productMaterial.factors[1u];
        roughness = clamp(_e661, 0f, 1f);
        let _e665 = productMaterial.factors[2u];
        occlusion = clamp(_e665, 0f, 1f);
        let _e669 = productMaterial.factors[3u];
        environmentBlend = clamp(_e669, 0f, 1f);
        let _e671 = worldNormal_1;
        normal_1 = normalize(_e671);
        let _e674 = productDraw.atmosphereEyeDensity;
        let _e676 = worldPosition_1;
        viewDirection = normalize((_e674.xyz - _e676));
        let _e679 = viewDirection;
        let _e681 = normal_1;
        reflected = reflect(-(_e679), _e681);
        let _e683 = roughness;
        let _e684 = textureNumLevels(currentSkyRadianceTexture);
        let _e689 = reflected;
        param_58 = _e689;
        param_59 = (_e683 * f32((i32(_e684) - 1i)));
        let _e690 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_58), (&param_59));
        currentSpecular = _e690;
        let _e691 = roughness;
        let _e692 = textureNumLevels(previousSkyRadianceTexture);
        let _e697 = reflected;
        param_60 = _e697;
        param_61 = (_e691 * f32((i32(_e692) - 1i)));
        let _e698 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_60), (&param_61));
        previousSpecular = _e698;
        let _e699 = base_2;
        let _e701 = metallic;
        f0_2 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e699.xyz, vec3(_e701));
        let _e704 = normal_1;
        let _e705 = viewDirection;
        nDotV = max(dot(_e704, _e705), 0f);
        let _e708 = f0_2;
        let _e709 = f0_2;
        let _e712 = nDotV;
        fresnel = (_e708 + ((vec3(1f) - _e709) * pow((1f - _e712), 5f)));
        let _e717 = previousSpecular;
        let _e718 = currentSpecular;
        let _e719 = environmentBlend;
        let _e722 = fresnel;
        specularIbl = (mix(_e717, _e718, vec3(_e719)) * _e722);
        let _e724 = specularIbl;
        let _e725 = occlusion;
        let _e727 = lit_1;
        lit_1 = (_e727 + (_e724 * _e725));
    }
    let _e731 = productDraw.viewOriginDrawSpace[3u];
    let _e732 = (_e731 < 0.5f);
    phi_2242_ = _e732;
    if _e732 {
        let _e735 = pointDepth.config[2u];
        phi_2242_ = (_e735 > 0f);
    }
    let _e738 = phi_2242_;
    if _e738 {
        c_1 = 0i;
        loop {
            let _e739 = c_1;
            if (_e739 < 3i) {
                let _e741 = c_1;
                let _e744 = pointDepth.cascade[_e741];
                let _e745 = worldPosition_1;
                p = (_e744 * vec4<f32>(_e745.x, _e745.y, _e745.z, 1f)).xyz;
                let _e753 = p[0u];
                let _e756 = p[1u];
                let _e759 = (max(abs(_e753), abs(_e756)) >= 0.99f);
                phi_2279_ = _e759;
                if !(_e759) {
                    let _e762 = p[2u];
                    phi_2279_ = (_e762 <= 0f);
                }
                let _e765 = phi_2279_;
                phi_2286_ = _e765;
                if !(_e765) {
                    let _e768 = p[2u];
                    phi_2286_ = (_e768 >= 1f);
                }
                let _e771 = phi_2286_;
                if _e771 {
                    continue;
                }
                let _e773 = p[0u];
                let _e775 = p[1u];
                xy = vec2<u32>(((vec2<f32>(_e773, -(_e775)) * 128f) + vec2(128f)));
                let _e782 = c_1;
                let _e787 = xy[1u];
                let _e791 = xy[0u];
                ix = ((((48u + bitcast<u32>(_e782)) * 65536u) + (_e787 * 256u)) + _e791);
                let _e794 = p[2u];
                let _e795 = c_1;
                let _e796 = c_1;
                z_2 = (_e794 - ((1.5f + (f32((_e795 * _e796)) * 2f)) / 8192f));
                let _e803 = ix;
                let _e806 = pointDepth.data[_e803];
                let _e807 = z_2;
                if (_e806 < _e807) {
                    let _e809 = lit_1;
                    lit_1 = (_e809 * 0.88f);
                }
                let _e813 = pointDepth.config[1u];
                let _e814 = (_e813 > 0f);
                phi_2352_ = _e814;
                if _e814 {
                    let _e815 = ix;
                    let _e819 = pointDepth.data[(_e815 + 196608u)];
                    let _e820 = z_2;
                    phi_2352_ = (_e819 < _e820);
                }
                let _e823 = phi_2352_;
                if _e823 {
                    let _e824 = lit_1;
                    lit_1 = (_e824 * 0.48f);
                }
                break;
            } else {
                break;
            }
            continuing {
                let _e826 = c_1;
                c_1 = (_e826 + 1i);
            }
        }
    }
    let _e831 = productMaterial.directLights[0i][3u];
    if (_e831 > 0f) {
        let _e834 = productDraw.viewOriginDrawSpace;
        let _e836 = worldPosition_1;
        viewDir_2 = normalize((_e834.xyz - _e836));
        let _e839 = surfaceNormal;
        n_4 = _e839;
        i = 0i;
        loop {
            let _e840 = i;
            if (_e840 < 12i) {
                let _e842 = i;
                let _e845 = productMaterial.directLights[_e842];
                source_1 = _e845;
                let _e847 = source_1[3u];
                if (_e847 <= 0f) {
                    break;
                }
                let _e849 = i;
                let _e853 = productMaterial.directLights[(_e849 + 2i)];
                endpoint_1 = _e853;
                let _e855 = endpoint_1[3u];
                let _e856 = (_e855 == 0f);
                phi_2406_ = _e856;
                if _e856 {
                    let _e858 = endpoint_1[0u];
                    phi_2406_ = (_e858 > 0f);
                }
                let _e861 = phi_2406_;
                if _e861 {
                    let _e862 = worldPosition_1;
                    let _e863 = source_1;
                    let _e867 = endpoint_1[0u];
                    param_62 = (_e862 - _e863.xyz);
                    param_63 = (_e867 - 1f);
                    let _e871 = pointDepth.config[0u];
                    param_64 = _e871;
                    let _e872 = wired_shadow_lookup_u0028_vf3_u003b_f1_u003b_f1_u003b((&param_62), (&param_63), (&param_64));
                    q = _e872;
                    let _e874 = q[0u];
                    let _e878 = pointDepth.data[u32(_e874)];
                    let _e880 = q[1u];
                    let _e881 = (_e878 < _e880);
                    phi_2450_ = _e881;
                    if !(_e881) {
                        let _e885 = pointDepth.config[1u];
                        let _e886 = (_e885 > 0f);
                        phi_2449_ = _e886;
                        if _e886 {
                            let _e888 = q[0u];
                            let _e893 = pointDepth.data[(1572864u + u32(_e888))];
                            let _e895 = q[1u];
                            phi_2449_ = (_e893 < _e895);
                        }
                        let _e898 = phi_2449_;
                        phi_2450_ = _e898;
                    }
                    let _e900 = phi_2450_;
                    if _e900 {
                        continue;
                    }
                }
                let _e901 = i;
                let _e903 = i;
                let _e905 = source_1;
                param_65 = _e905;
                let _e908 = productMaterial.directLights[(_e901 + 1i)];
                param_66 = _e908;
                let _e911 = productMaterial.directLights[(_e903 + 2i)];
                param_67 = _e911;
                let _e912 = worldPosition_1;
                param_68 = _e912;
                let _e913 = n_4;
                param_69 = _e913;
                let _e914 = viewDir_2;
                param_70 = _e914;
                let _e915 = base_2;
                param_71 = _e915.xyz;
                let _e917 = orm_3;
                param_72 = _e917;
                let _e918 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_65), (&param_66), (&param_67), (&param_68), (&param_69), (&param_70), (&param_71), (&param_72));
                let _e919 = lit_1;
                lit_1 = (_e919 + _e918);
                continue;
            } else {
                break;
            }
            continuing {
                let _e921 = i;
                i = (_e921 + 3i);
            }
        }
    }
    let _e923 = wired_atmosphere_sample_u0028_();
    media = _e923;
    let _e924 = lit_1;
    let _e926 = media[3u];
    let _e928 = alphaMode;
    let _e930 = alphaMode;
    if ((_e928 == 3i) || (_e930 == 4i)) {
        local_6 = vec3<f32>(0f, 0f, 0f);
    } else {
        let _e933 = media;
        local_6 = _e933.xyz;
    }
    let _e935 = local_6;
    lit_1 = ((_e924 * _e926) + _e935);
    let _e939 = productDraw.viewOriginDrawSpace[3u];
    if (_e939 < 0.5f) {
        let _e941 = lit_1;
        param_73 = _e941;
        let _e942 = wired_display_visibility_u0028_vf3_u003b((&param_73));
        lit_1 = _e942;
    }
    let _e943 = lit_1;
    let _e944 = iqmFlags;
    if ((_e944 & 65536u) != 0u) {
        local_7 = 1f;
    } else {
        let _e948 = base_2[3u];
        let _e950 = color_1[3u];
        local_7 = (_e948 * _e950);
    }
    let _e952 = local_7;
    outColor = vec4<f32>(_e943.x, _e943.y, _e943.z, _e952);
    let _e957 = outColor;
    param_74 = _e957;
    wiredWriteTrust_u0028_vf4_u003b((&param_74));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(3) worldPosition: vec3<f32>, @location(0) texCoord: vec2<f32>, @location(2) color: vec4<f32>, @location(4) worldNormal: vec3<f32>, @location(1) lightmapCoord: vec2<f32>) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    worldPosition_1 = worldPosition;
    texCoord_1 = texCoord;
    color_1 = color;
    worldNormal_1 = worldNormal;
    lightmapCoord_1 = lightmapCoord;
    main_1();
    let _e14 = outCoverage;
    let _e15 = outColor;
    return FragmentOutput(_e14, _e15);
}
