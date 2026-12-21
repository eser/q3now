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

    let _e160 = (*l);
    let _e161 = (*v);
    let _e163 = (*l);
    let _e164 = (*v);
    let _e166 = (*l);
    let _e167 = (*v);
    h = ((_e160 + _e161) / vec3(sqrt(max(dot((_e163 + _e164), (_e166 + _e167)), 0.0000000001f))));
    let _e174 = (*n);
    let _e175 = (*l);
    nl = clamp(dot(_e174, _e175), 0f, 1f);
    let _e178 = (*n);
    let _e179 = (*v);
    nv = max(dot(_e178, _e179), 0.001f);
    let _e182 = (*n);
    let _e183 = h;
    nh = clamp(dot(_e182, _e183), 0f, 1f);
    let _e187 = (*orm)[1u];
    r = clamp(_e187, 0.08f, 1f);
    let _e189 = r;
    let _e190 = r;
    let _e192 = r;
    let _e194 = r;
    a2_ = (((_e189 * _e190) * _e192) * _e194);
    let _e196 = nh;
    let _e197 = nh;
    let _e199 = a2_;
    d = (((_e196 * _e197) * (_e199 - 1f)) + 1f);
    let _e203 = r;
    let _e205 = r;
    k = (((_e203 + 1f) * (_e205 + 1f)) * 0.125f);
    let _e209 = (*base);
    let _e211 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e209, vec3(_e211));
    let _e214 = f0_;
    let _e215 = f0_;
    let _e218 = (*v);
    let _e219 = h;
    F = (_e214 + ((vec3(1f) - _e215) * pow((1f - clamp(dot(_e218, _e219), 0f, 1f)), 5f)));
    let _e226 = F;
    let _e230 = (*orm)[2u];
    let _e233 = (*base);
    let _e235 = F;
    let _e236 = a2_;
    let _e238 = d;
    let _e240 = d;
    let _e242 = nv;
    let _e243 = k;
    let _e246 = nl;
    let _e247 = k;
    return ((((vec3(1f) - _e226) * (1f - _e230)) * _e233) + ((_e235 * _e236) / vec3(((((4f * _e238) * _e240) * mix(_e242, 1f, _e243)) * mix(_e246, 1f, _e247)))));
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

    let _e168 = (*tag);
    bits = (u32(-(_e168)) - 1u);
    let _e172 = bits;
    inner = (f32((_e172 & 63u)) / 63f);
    let _e176 = bits;
    outer = (f32(((_e176 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e182 = bits;
    fill = (f32(((_e182 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e188 = bits;
    curve = ((_e188 >> bitcast<u32>(16u)) & 3u);
    let _e192 = bits;
    cookie = ((_e192 >> bitcast<u32>(18u)) & 3u);
    let _e196 = bits;
    bounce = (f32(((_e196 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e202 = (*toLight);
    let _e204 = (*axis);
    cosine = dot(-(_e202), _e204);
    let _e206 = outer;
    let _e207 = inner;
    let _e208 = cosine;
    cone = smoothstep(_e206, _e207, _e208);
    let _e210 = cookie;
    let _e212 = cone;
    if ((_e210 != 0u) && (_e212 > 0f)) {
        let _e216 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e216) < 0.99f)));
        let _e221 = up;
        let _e222 = (*axis);
        right = normalize(cross(_e221, _e222));
        let _e225 = (*toLight);
        let _e226 = right;
        let _e228 = (*toLight);
        let _e229 = (*axis);
        let _e230 = right;
        let _e234 = cosine;
        uv = (vec2<f32>(dot(_e225, _e226), dot(_e228, cross(_e229, _e230))) / vec2(max(_e234, 0.05f)));
        let _e238 = cookie;
        if (_e238 == 1u) {
            let _e241 = uv[0u];
            let _e244 = uv[1u];
            local = min(abs(_e241), abs(_e244));
        } else {
            let _e247 = cookie;
            if (_e247 == 2u) {
                let _e249 = uv;
                let _e250 = uv;
                local_1 = abs((dot(_e249, _e250) - 0.24f));
            } else {
                let _e255 = uv[0u];
                local_1 = abs((abs(_e255) - 0.32f));
            }
            let _e259 = local_1;
            local = _e259;
        }
        let _e260 = local;
        pattern = _e260;
        let _e261 = pattern;
        let _e265 = cone;
        cone = (_e265 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e261))));
    }
    let _e267 = (*distance2_);
    edge = max((1f - _e267), 0f);
    let _e270 = curve;
    if (_e270 == 0u) {
        let _e272 = edge;
        local_2 = _e272;
    } else {
        let _e273 = curve;
        if (_e273 == 1u) {
            let _e275 = edge;
            let _e276 = edge;
            local_3 = (_e275 * _e276);
        } else {
            let _e278 = edge;
            let _e279 = edge;
            let _e281 = curve;
            let _e284 = (*distance2_);
            local_3 = ((_e278 * _e279) / (1f + (select(12f, 4f, (_e281 == 2u)) * _e284)));
        }
        let _e288 = local_3;
        local_2 = _e288;
    }
    let _e289 = local_2;
    radial = _e289;
    let _e290 = radial;
    let _e291 = fill;
    let _e292 = cone;
    let _e295 = bounce;
    let _e296 = edge;
    let _e298 = edge;
    return vec2<f32>((_e290 * mix(_e291, 1f, _e292)), ((_e295 * _e296) * _e298));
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

    let _e172 = (*source);
    let _e174 = (*position);
    delta = (_e172.xyz - _e174);
    let _e177 = (*endpoint)[3u];
    if (_e177 > 0.5f) {
        let _e179 = (*endpoint);
        let _e181 = (*source);
        segment = (_e179.xyz - _e181.xyz);
        let _e184 = segment;
        let _e185 = segment;
        len2_ = dot(_e184, _e185);
        let _e187 = len2_;
        if (_e187 > 0.000001f) {
            let _e189 = segment;
            let _e190 = delta;
            let _e191 = segment;
            let _e194 = len2_;
            let _e198 = delta;
            delta = (_e198 + (_e189 * clamp((-(dot(_e190, _e191)) / _e194), 0f, 1f)));
        }
    }
    let _e200 = delta;
    let _e201 = delta;
    d2_ = dot(_e200, _e201);
    let _e203 = d2_;
    let _e205 = (*radiance)[3u];
    fraction = (_e203 * _e205);
    let _e207 = fraction;
    let _e209 = d2_;
    if ((_e207 >= 1f) || (_e209 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e212 = delta;
    dir = normalize(_e212);
    let _e214 = fraction;
    weights = vec2<f32>((1f - _e214), 0f);
    let _e218 = (*endpoint)[3u];
    if (_e218 < 0f) {
        let _e221 = (*endpoint)[3u];
        param = _e221;
        let _e222 = (*endpoint);
        param_1 = _e222.xyz;
        let _e224 = dir;
        param_2 = _e224;
        let _e225 = fraction;
        param_3 = _e225;
        let _e226 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
        weights = _e226;
    }
    let _e228 = (*orm_1)[0u];
    if (_e228 >= 0f) {
        let _e230 = (*radiance);
        let _e232 = (*normal);
        param_4 = _e232;
        let _e233 = (*viewDir);
        param_5 = _e233;
        let _e234 = dir;
        param_6 = _e234;
        let _e235 = (*albedo);
        param_7 = _e235;
        let _e236 = (*orm_1);
        param_8 = _e236;
        let _e237 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        let _e238 = (*normal);
        let _e239 = dir;
        let _e244 = weights[0u];
        let _e246 = (*albedo);
        let _e248 = weights[1u];
        return (_e230.xyz * (((_e237 * max(dot(_e238, _e239), 0f)) * _e244) + (_e246 * _e248)));
    }
    let _e252 = dir;
    let _e253 = (*viewDir);
    halfDir = (_e252 + _e253);
    let _e255 = (*normal);
    let _e256 = halfDir;
    let _e258 = halfDir;
    let _e259 = halfDir;
    spec = max((dot(_e255, _e256) / sqrt(max(dot(_e258, _e259), 0.0000000001f))), 0f);
    let _e265 = (*normal);
    let _e266 = dir;
    diffuse = max(dot(_e265, _e266), 0f);
    let _e269 = (*albedo);
    let _e270 = (*radiance);
    let _e273 = diffuse;
    let _e274 = spec;
    let _e279 = weights[0u];
    let _e282 = weights[1u];
    return ((_e269 * _e270.xyz) * (((_e273 + (0.2f * pow(_e274, 10f))) * _e279) + _e282));
}

fn wired_shadow_lookup_u0028_vf3_u003b_f1_u003b_f1_u003b(delta_1: ptr<function, vec3<f32>>, slot: ptr<function, f32>, edge_1: ptr<function, f32>) -> vec2<f32> {
    var a: vec3<f32>;
    var depth: f32;
    var face: f32;
    var uv_1: vec2<f32>;
    var receiver: f32;
    var phi_699_: bool;

    let _e153 = (*delta_1);
    a = abs(_e153);
    let _e156 = a[0u];
    let _e158 = a[1u];
    let _e161 = a[2u];
    depth = max(max(_e156, _e158), _e161);
    face = 0f;
    let _e164 = a[0u];
    let _e166 = a[1u];
    let _e167 = (_e164 >= _e166);
    phi_699_ = _e167;
    if _e167 {
        let _e169 = a[0u];
        let _e171 = a[2u];
        phi_699_ = (_e169 >= _e171);
    }
    let _e174 = phi_699_;
    if _e174 {
        let _e176 = (*delta_1)[0u];
        face = select(0f, 1f, (_e176 < 0f));
        let _e179 = (*delta_1);
        uv_1 = _e179.yz;
    } else {
        let _e182 = a[1u];
        let _e184 = a[2u];
        if (_e182 >= _e184) {
            let _e187 = (*delta_1)[1u];
            face = select(2f, 3f, (_e187 < 0f));
            let _e190 = (*delta_1);
            uv_1 = _e190.zx;
        } else {
            let _e193 = (*delta_1)[2u];
            face = select(4f, 5f, (_e193 < 0f));
            let _e196 = (*delta_1);
            uv_1 = _e196.xy;
        }
    }
    let _e198 = uv_1;
    let _e199 = (*edge_1);
    let _e201 = depth;
    let _e205 = (*edge_1);
    let _e209 = (*edge_1);
    uv_1 = floor(clamp(((_e198 * ((0.5f * _e199) / max(_e201, 0.001f))) + vec2((0.5f * _e205))), vec2(0f), vec2((_e209 - 1f))));
    let _e215 = depth;
    let _e216 = depth;
    receiver = (1f - (4f / max(4f, (_e215 - max(1f, (_e216 * 0.025f))))));
    let _e223 = (*slot);
    let _e225 = face;
    let _e229 = uv_1[1u];
    let _e230 = (*edge_1);
    let _e234 = uv_1[0u];
    let _e236 = receiver;
    return vec2<f32>((((((_e223 * 6f) + _e225) * 65536f) + (_e229 * _e230)) + _e234), _e236);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_221_: bool;

    let _e152 = (*receiver_1);
    let _e153 = (*bias);
    z = (_e152 - _e153);
    let _e155 = (*worldDepth);
    let _e156 = z;
    world = select(1f, 0.88f, (_e155 < _e156));
    let _e159 = (*modelDepth);
    let _e160 = z;
    let _e161 = (_e159 >= _e160);
    phi_221_ = _e161;
    if !(_e161) {
        let _e163 = (*worldDepth);
        let _e164 = (*modelDepth);
        let _e166 = (*worldDepth);
        let _e167 = z;
        phi_221_ = ((_e163 > _e164) && (_e166 < _e167));
    }
    let _e171 = phi_221_;
    if _e171 {
        let _e172 = world;
        return _e172;
    }
    let _e173 = (*receiver_1);
    let _e174 = (*modelDepth);
    gap = ((_e173 - _e174) * 8192f);
    let _e177 = world;
    let _e178 = gap;
    return (_e177 * (0.48f + (0.52f * smoothstep(80f, 112f, _e178))));
}

fn wired_iqm_linear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e146 = (*c);
    let _e152 = (*c);
    let _e155 = (*c);
    return select(pow(((_e146 + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e152 / vec3(12.92f)), (_e155 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
}

fn wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(base_1: ptr<function, vec3<f32>>, flags: ptr<function, u32>, n_1: ptr<function, vec3<f32>>, v_1: ptr<function, vec3<f32>>, orm_2: ptr<function, vec3<f32>>, grid: ptr<function, vec3<f32>>, x: ptr<function, vec3<f32>>, y: ptr<function, vec3<f32>>, z_1: ptr<function, vec3<f32>>) -> vec3<f32> {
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
    let _e167 = (*flags);
    if ((_e167 & 1u) != 0u) {
        let _e170 = (*grid);
        ambient = max(_e170, vec3<f32>(0f, 0f, 0f));
        let _e172 = (*x);
        let _e174 = (*n_1)[0u];
        let _e176 = (*y);
        let _e178 = (*n_1)[1u];
        let _e181 = (*z_1);
        let _e183 = (*n_1)[2u];
        direct = max((((_e172 * _e174) + (_e176 * _e178)) + (_e181 * _e183)), vec3<f32>(0f, 0f, 0f));
        let _e187 = (*flags);
        if ((_e187 & 4u) != 0u) {
            let _e190 = ambient;
            let _e191 = direct;
            param_9 = clamp((_e190 + _e191), vec3(0f), vec3(1f));
            let _e196 = wired_iqm_linear_u0028_vf3_u003b((&param_9));
            direct = _e196;
            let _e197 = ambient;
            param_10 = clamp(_e197, vec3(0f), vec3(1f));
            let _e201 = wired_iqm_linear_u0028_vf3_u003b((&param_10));
            ambient = _e201;
            let _e202 = ambient;
            let _e203 = direct;
            direct = (_e203 - _e202);
        }
    }
    let _e205 = (*flags);
    if ((_e205 & 131072u) == 0u) {
        let _e208 = (*base_1);
        let _e209 = ambient;
        let _e210 = direct;
        return (_e208 * (_e209 + _e210));
    }
    let _e213 = (*base_1);
    let _e215 = (*orm_2)[2u];
    f0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e213, vec3(_e215));
    let _e218 = (*base_1);
    let _e220 = (*orm_2)[2u];
    let _e223 = f0_1;
    let _e225 = (*orm_2)[1u];
    let _e230 = ambient;
    let _e233 = (*orm_2)[0u];
    lit = ((((_e218 * (1f - _e220)) + (_e223 * (1f - (_e225 * 0.5f)))) * _e230) * _e233);
    luma = vec3<f32>(0.2126f, 0.7152f, 0.0722f);
    let _e235 = (*x);
    let _e236 = luma;
    let _e238 = (*y);
    let _e239 = luma;
    let _e241 = (*z_1);
    let _e242 = luma;
    l_1 = vec3<f32>(dot(_e235, _e236), dot(_e238, _e239), dot(_e241, _e242));
    let _e245 = l_1;
    let _e246 = l_1;
    if (dot(_e245, _e246) <= 0.0000000001f) {
        let _e249 = lit;
        return _e249;
    }
    let _e250 = l_1;
    l_1 = normalize(_e250);
    let _e252 = lit;
    let _e253 = (*n_1);
    param_11 = _e253;
    let _e254 = (*v_1);
    param_12 = _e254;
    let _e255 = l_1;
    param_13 = _e255;
    let _e256 = (*base_1);
    param_14 = _e256;
    let _e257 = (*orm_2);
    param_15 = _e257;
    let _e258 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
    let _e259 = direct;
    return (_e252 + (_e258 * _e259));
}

fn wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b(n_2: ptr<function, vec3<f32>>, mapped: ptr<function, vec3<f32>>, dx: ptr<function, vec3<f32>>, dy: ptr<function, vec3<f32>>, du: ptr<function, vec2<f32>>, dv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var orient: f32;
    var t: vec3<f32>;
    var b: vec3<f32>;

    let _e155 = (*du)[0u];
    let _e157 = (*dv)[1u];
    let _e160 = (*du)[1u];
    let _e162 = (*dv)[0u];
    orient = sign(((_e155 * _e157) - (_e160 * _e162)));
    let _e166 = (*dx);
    let _e168 = (*dv)[1u];
    let _e170 = (*dy);
    let _e172 = (*du)[1u];
    let _e175 = orient;
    t = (((_e166 * _e168) - (_e170 * _e172)) * _e175);
    let _e177 = (*n_2);
    let _e178 = (*n_2);
    let _e179 = t;
    let _e182 = t;
    t = (_e182 - (_e177 * dot(_e178, _e179)));
    let _e184 = t;
    let _e185 = t;
    if (dot(_e184, _e185) <= 0.0000000000000001f) {
        let _e188 = (*n_2);
        return _e188;
    }
    let _e189 = t;
    t = normalize(_e189);
    let _e191 = (*n_2);
    let _e192 = t;
    b = cross(_e191, _e192);
    let _e194 = b;
    let _e195 = (*dy);
    let _e197 = (*du)[0u];
    let _e199 = (*dx);
    let _e201 = (*dv)[0u];
    let _e204 = orient;
    let _e209 = b;
    b = (_e209 * -(sign(dot(_e194, (((_e195 * _e197) - (_e199 * _e201)) * _e204)))));
    let _e211 = t;
    let _e213 = (*mapped)[0u];
    let _e215 = b;
    let _e217 = (*mapped)[1u];
    let _e220 = (*n_2);
    let _e222 = (*mapped)[2u];
    return normalize((((_e211 * _e213) + (_e215 * _e217)) + (_e220 * _e222)));
}

fn wired_lighting_decode_oct_u0028_vf2_u003b(encoded: ptr<function, vec2<f32>>) -> vec3<f32> {
    var f: vec2<f32>;
    var n_3: vec3<f32>;
    var folded: vec2<f32>;

    let _e149 = (*encoded);
    f = ((_e149 * 2f) - vec2(1f));
    let _e153 = f;
    let _e155 = f[0u];
    let _e159 = f[1u];
    n_3 = vec3<f32>(_e153.x, _e153.y, ((1f - abs(_e155)) - abs(_e159)));
    let _e166 = n_3[2u];
    if (_e166 < 0f) {
        let _e168 = n_3;
        let _e173 = n_3;
        folded = ((vec2(1f) - abs(_e168.yx)) * sign(_e173.xy));
        let _e177 = folded;
        n_3[0u] = _e177.x;
        n_3[1u] = _e177.y;
    }
    let _e182 = n_3;
    return normalize(_e182);
}

fn wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b(radiance_1: ptr<function, vec3<f32>>, encodedDirection: ptr<function, vec2<f32>>, materialNormal: ptr<function, vec3<f32>>) -> vec3<f32> {
    var dominantDirection: vec3<f32>;
    var param_16: vec2<f32>;

    let _e150 = (*encodedDirection);
    param_16 = _e150;
    let _e151 = wired_lighting_decode_oct_u0028_vf2_u003b((&param_16));
    dominantDirection = _e151;
    let _e152 = (*radiance_1);
    let _e154 = (*materialNormal);
    let _e156 = dominantDirection;
    return (max(_e152, vec3<f32>(0f, 0f, 0f)) * max(dot(normalize(_e154), _e156), 0f));
}

fn wired_iqm_paint_u0028_vf4_u003b_vf3_u003b(texel: ptr<function, vec4<f32>>, tint: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_17: vec3<f32>;

    let _e148 = (*texel);
    let _e150 = (*tint);
    param_17 = _e150;
    let _e151 = wired_iqm_linear_u0028_vf3_u003b((&param_17));
    let _e153 = (*texel)[3u];
    return (_e148.xyz * mix(vec3<f32>(1f, 1f, 1f), _e151, vec3(_e153)));
}

fn wired_display_visibility_u0028_vf3_u003b(sceneColor: ptr<function, vec3<f32>>) -> vec3<f32> {
    var exposed: vec3<f32>;
    var luminance: f32;
    var curved: f32;
    var phi_397_: bool;
    var phi_404_: bool;

    let _e149 = (*sceneColor);
    let _e153 = productDraw.viewForward[3u];
    exposed = (max(_e149, vec3<f32>(0f, 0f, 0f)) * _e153);
    let _e155 = exposed;
    luminance = dot(_e155, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e157 = luminance;
    let _e158 = (_e157 > 0f);
    phi_397_ = _e158;
    if _e158 {
        let _e159 = luminance;
        let _e162 = productDraw.viewUp[3u];
        phi_397_ = (_e159 < _e162);
    }
    let _e165 = phi_397_;
    phi_404_ = _e165;
    if _e165 {
        let _e168 = productDraw.viewLeft[3u];
        phi_404_ = (_e168 != 1f);
    }
    let _e171 = phi_404_;
    if _e171 {
        let _e172 = luminance;
        let _e175 = productDraw.viewUp[3u];
        let _e179 = productDraw.viewLeft[3u];
        let _e183 = productDraw.viewUp[3u];
        curved = (pow((_e172 / _e175), _e179) * _e183);
        let _e185 = curved;
        let _e186 = luminance;
        let _e188 = exposed;
        exposed = (_e188 * (_e185 / _e186));
    }
    let _e190 = exposed;
    return _e190;
}

fn wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b(authored: ptr<function, vec3<f32>>, physical: ptr<function, vec3<f32>>, blend: ptr<function, f32>) -> vec3<f32> {
    var authoredEnergy: f32;
    var physicalEnergy: f32;
    var scale: f32;
    var physicalTint: vec3<f32>;
    var local_4: vec3<f32>;
    var relit: vec3<f32>;

    let _e154 = (*authored);
    authoredEnergy = dot(max(_e154, vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e157 = (*physical);
    physicalEnergy = dot(max(_e157, vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e160 = authoredEnergy;
    if (_e160 <= 0.00001f) {
        let _e162 = (*authored);
        let _e163 = (*physical);
        let _e164 = (*blend);
        return mix(_e162, _e163, vec3(_e164));
    }
    let _e167 = physicalEnergy;
    let _e168 = authoredEnergy;
    scale = clamp((_e167 / max(_e168, 0.18f)), 0.65f, 1.75f);
    let _e172 = physicalEnergy;
    if (_e172 > 0.00001f) {
        let _e174 = (*physical);
        let _e175 = physicalEnergy;
        local_4 = (_e174 / vec3(_e175));
    } else {
        local_4 = vec3<f32>(1f, 1f, 1f);
    }
    let _e178 = local_4;
    physicalTint = _e178;
    let _e179 = (*authored);
    let _e180 = scale;
    let _e182 = physicalTint;
    let _e187 = (*physical);
    relit = (((_e179 * _e180) * mix(vec3<f32>(1f, 1f, 1f), clamp(_e182, vec3<f32>(0.5f, 0.5f, 0.5f), vec3<f32>(2f, 2f, 2f)), vec3(0.12f))) + (_e187 * 0.08f));
    let _e190 = (*authored);
    let _e191 = relit;
    let _e192 = (*blend);
    return mix(_e190, _e191, vec3(_e192));
}

fn wired_sky_cube_uv_layer_u0028_vf3_u003b(dir_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var a_1: vec3<f32>;
    var face_1: u32;
    var uv_2: vec2<f32>;
    var phi_259_: bool;

    let _e149 = (*dir_1);
    a_1 = abs(_e149);
    let _e152 = a_1[0u];
    let _e154 = a_1[1u];
    let _e155 = (_e152 >= _e154);
    phi_259_ = _e155;
    if _e155 {
        let _e157 = a_1[0u];
        let _e159 = a_1[2u];
        phi_259_ = (_e157 >= _e159);
    }
    let _e162 = phi_259_;
    if _e162 {
        let _e164 = (*dir_1)[0u];
        if (_e164 >= 0f) {
            face_1 = 0u;
            let _e167 = (*dir_1)[2u];
            let _e170 = (*dir_1)[1u];
            let _e174 = a_1[0u];
            uv_2 = (vec2<f32>(-(_e167), -(_e170)) / vec2(_e174));
        } else {
            face_1 = 1u;
            let _e178 = (*dir_1)[2u];
            let _e180 = (*dir_1)[1u];
            let _e184 = a_1[0u];
            uv_2 = (vec2<f32>(_e178, -(_e180)) / vec2(_e184));
        }
    } else {
        let _e188 = a_1[1u];
        let _e190 = a_1[2u];
        if (_e188 >= _e190) {
            let _e193 = (*dir_1)[1u];
            if (_e193 >= 0f) {
                face_1 = 2u;
                let _e196 = (*dir_1)[0u];
                let _e198 = (*dir_1)[2u];
                let _e201 = a_1[1u];
                uv_2 = (vec2<f32>(_e196, _e198) / vec2(_e201));
            } else {
                face_1 = 3u;
                let _e205 = (*dir_1)[0u];
                let _e207 = (*dir_1)[2u];
                let _e211 = a_1[1u];
                uv_2 = (vec2<f32>(_e205, -(_e207)) / vec2(_e211));
            }
        } else {
            let _e215 = (*dir_1)[2u];
            if (_e215 >= 0f) {
                face_1 = 4u;
                let _e218 = (*dir_1)[0u];
                let _e220 = (*dir_1)[1u];
                let _e224 = a_1[2u];
                uv_2 = (vec2<f32>(_e218, -(_e220)) / vec2(_e224));
            } else {
                face_1 = 5u;
                let _e228 = (*dir_1)[0u];
                let _e231 = (*dir_1)[1u];
                let _e235 = a_1[2u];
                uv_2 = (vec2<f32>(-(_e228), -(_e231)) / vec2(_e235));
            }
        }
    }
    let _e238 = uv_2;
    let _e241 = ((_e238 * 0.5f) + vec2(0.5f));
    let _e242 = face_1;
    return vec3<f32>(_e241.x, _e241.y, f32(_e242));
}

fn wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(skyTexture: texture_2d_array<f32>, skySampler: sampler, direction: ptr<function, vec3<f32>>, lod: ptr<function, f32>) -> vec3<f32> {
    var param_18: vec3<f32>;

    let _e150 = (*direction);
    param_18 = _e150;
    let _e151 = wired_sky_cube_uv_layer_u0028_vf3_u003b((&param_18));
    let _e152 = (*lod);
    let _e158 = textureSampleLevel(skyTexture, skySampler, vec2<f32>(_e151.x, _e151.y), i32(_e151.z), _e152);
    return _e158.xyz;
}

fn wiredWriteTrust_u0028_vf4_u003b(sceneColor_1: ptr<function, vec4<f32>>) {
    var marking: bool;
    var blended: bool;

    let _e150 = productMaterial.beamFlags[2u];
    marking = (_e150 != 0u);
    let _e154 = productMaterial.beamFlags[3u];
    blended = (_e154 != 0u);
    let _e156 = blended;
    if !(_e156) {
        let _e158 = marking;
        outCoverage = vec4<f32>(select(1f, 0f, _e158), 0f, 0f, 1f);
    } else {
        let _e161 = marking;
        if _e161 {
            let _e163 = (*sceneColor_1)[0u];
            let _e165 = (*sceneColor_1)[1u];
            let _e167 = (*sceneColor_1)[2u];
            let _e172 = (*sceneColor_1)[3u];
            outCoverage = vec4<f32>(clamp(max(_e163, max(_e165, _e167)), 0f, 1f), 0f, 0f, clamp(_e172, 0f, 1f));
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

    let _e166 = productDraw.atmosphereFroxelGrid[3u];
    packedHaze = _e166;
    let _e167 = packedHaze;
    aerial = (f32((_e167 >> bitcast<u32>(24u))) / 255f);
    let _e172 = aerial;
    if (_e172 <= 0f) {
        let _e174 = (*mediaColor);
        return _e174;
    }
    let _e177 = productDraw.atmosphereHeightSky[2u];
    if (_e177 > 0f) {
        let _e180 = (*viewDir_1)[1u];
        let _e182 = (*viewDir_1)[0u];
        let _e188 = (*viewDir_1)[2u];
        skyViewUv = vec2<f32>(fract(((atan2(_e180, _e182) / 6.2831855f) + 0.5f)), clamp(((asin(clamp(_e188, -1f, 1f)) / 3.1415927f) + 0.5f), 0f, 1f));
        let _e195 = skyViewUv;
        let _e196 = textureSampleLevel(physicalSkyTexture, physicalSkySampler, _e195, 0f);
        skyIn = _e196.xyz;
    } else {
        let _e198 = (*viewDir_1);
        param_19 = _e198;
        param_20 = 4f;
        let _e199 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_19), (&param_20));
        skyIn = _e199;
    }
    skySum = vec3<f32>(0f, 0f, 0f);
    face_2 = 0i;
    loop {
        let _e200 = face_2;
        if (_e200 < 6i) {
            axis_1 = vec3<f32>(0f, 0f, 0f);
            let _e202 = face_2;
            let _e204 = face_2;
            axis_1[(_e202 / 2i)] = select(1f, -1f, ((_e204 & 1i) != 0i));
            let _e209 = axis_1;
            param_21 = _e209;
            param_22 = 7f;
            let _e210 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_21), (&param_22));
            let _e211 = skySum;
            skySum = (_e211 + _e210);
            continue;
        } else {
            break;
        }
        continuing {
            let _e213 = face_2;
            face_2 = (_e213 + 1i);
        }
    }
    let _e215 = skySum;
    skyMean = max(dot((_e215 / vec3(6f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f)), 0.0001f);
    let _e220 = skyIn;
    let _e221 = skyMean;
    directional = (_e220 / vec3(_e221));
    let _e224 = packedHaze;
    sunDir = normalize((unpack4x8snorm(_e224).xyz + vec3<f32>(0.000001f, 0.000001f, 0.000001f)));
    let _e229 = (*viewDir_1);
    let _e230 = sunDir;
    cosT = dot(_e229, _e230);
    let _e232 = cosT;
    hg = (0.6975f / max(pow((1.3025f - (1.1f * _e232)), 1.5f), 0.0001f));
    let _e238 = (*mediaColor);
    let _e239 = directional;
    let _e241 = aerial;
    tinted = (_e238 * mix(vec3<f32>(1f, 1f, 1f), clamp(_e239, vec3<f32>(0.35f, 0.35f, 0.35f), vec3<f32>(3f, 3f, 3f)), vec3(_e241)));
    let _e245 = tinted;
    let _e246 = hg;
    let _e249 = aerial;
    return (_e245 * mix(1f, (0.75f + (0.25f * _e246)), _e249));
}

fn wired_atmosphere_sample_u0028_() -> vec4<f32> {
    var grid_1: vec3<u32>;
    var x_1: u32;
    var y_1: u32;
    var farDistance: f32;
    var viewDistance: f32;
    var slice: f32;
    var z_2: u32;
    var density: f32;
    var distanceToEye: f32;
    var heightWeight: f32;
    var transmittance: f32;
    var inscatter: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec3<f32>;

    let _e161 = productDraw.viewOriginDrawSpace[3u];
    if (_e161 >= 0.5f) {
        return vec4<f32>(0f, 0f, 0f, 1f);
    }
    let _e165 = productDraw.atmosphereFroxelGrid[2u];
    if (_e165 > 0u) {
        let _e168 = productDraw.atmosphereFroxelGrid;
        grid_1 = _e168.xyz;
        let _e171 = gl_FragCoord_1[0u];
        let _e175 = grid_1[0u];
        x_1 = min((u32(_e171) / 16u), (_e175 - 1u));
        let _e179 = gl_FragCoord_1[1u];
        let _e183 = grid_1[1u];
        y_1 = min((u32(_e179) / 16u), (_e183 - 1u));
        let _e188 = productDraw.atmosphereColorVisibility[3u];
        farDistance = max(_e188, 4.01f);
        let _e190 = worldPosition_1;
        let _e192 = productDraw.atmosphereEyeDensity;
        let _e196 = productDraw.viewForward;
        viewDistance = dot((_e190 - _e192.xyz), _e196.xyz);
        let _e199 = viewDistance;
        let _e203 = farDistance;
        slice = clamp((log((max(_e199, 4f) / 4f)) / log((_e203 / 4f))), 0f, 0.9999f);
        let _e208 = slice;
        let _e210 = grid_1[2u];
        let _e215 = grid_1[2u];
        z_2 = min(u32((_e208 * f32(_e210))), (_e215 - 1u));
        let _e220 = productDraw.atmosphereFroxelGrid[3u];
        let _e221 = z_2;
        let _e223 = grid_1[1u];
        let _e225 = y_1;
        let _e228 = grid_1[0u];
        let _e231 = x_1;
        let _e235 = atmosphereFroxels.values[((_e220 + (((_e221 * _e223) + _e225) * _e228)) + _e231)];
        return _e235;
    }
    let _e238 = productDraw.atmosphereEyeDensity[3u];
    density = _e238;
    let _e241 = productDraw.atmosphereColorVisibility[3u];
    if (_e241 > 0f) {
        let _e243 = density;
        let _e246 = productDraw.atmosphereColorVisibility[3u];
        density = max(_e243, (3.912023f / _e246));
    }
    let _e249 = density;
    if (_e249 <= 0f) {
        return vec4<f32>(0f, 0f, 0f, 1f);
    }
    let _e251 = worldPosition_1;
    let _e253 = productDraw.atmosphereEyeDensity;
    distanceToEye = length((_e251 - _e253.xyz));
    let _e259 = productDraw.atmosphereHeightSky[1u];
    let _e262 = worldPosition_1[2u];
    let _e265 = productDraw.atmosphereHeightSky[0u];
    heightWeight = exp((-(_e259) * max((_e262 - _e265), 0f)));
    let _e270 = density;
    let _e272 = heightWeight;
    let _e274 = distanceToEye;
    transmittance = clamp(exp(((-(_e270) * _e272) * _e274)), 0f, 1f);
    let _e278 = worldPosition_1;
    let _e280 = productDraw.atmosphereEyeDensity;
    let _e285 = productDraw.atmosphereColorVisibility;
    param_23 = _e285.xyz;
    param_24 = normalize((_e278 - _e280.xyz));
    let _e287 = wired_aerial_inscatter_u0028_vf3_u003b_vf3_u003b((&param_23), (&param_24));
    inscatter = _e287;
    let _e288 = inscatter;
    let _e289 = transmittance;
    let _e291 = (_e288 * (1f - _e289));
    let _e292 = transmittance;
    return vec4<f32>(_e291.x, _e291.y, _e291.z, _e292);
}

fn wired_ui_coverage_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> f32 {
    var d_1: f32;

    let _e148 = (*rgb)[0u];
    let _e150 = (*rgb)[1u];
    let _e153 = (*rgb)[0u];
    let _e155 = (*rgb)[1u];
    let _e158 = (*rgb)[2u];
    d_1 = (max(min(_e148, _e150), min(max(_e153, _e155), _e158)) - 0.5f);
    let _e162 = d_1;
    let _e163 = d_1;
    let _e164 = fwidth(_e163);
    return clamp(((_e162 / max(_e164, 0.0009765625f)) + 0.5f), 0f, 1f);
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
    var model: f32;
    var local_6: f32;
    var param_62: f32;
    var param_63: f32;
    var param_64: f32;
    var param_65: f32;
    var viewDir_2: vec3<f32>;
    var n_4: vec3<f32>;
    var i: i32;
    var source_1: vec4<f32>;
    var endpoint_1: vec4<f32>;
    var q: vec2<f32>;
    var param_66: vec3<f32>;
    var param_67: f32;
    var param_68: f32;
    var param_69: vec4<f32>;
    var param_70: vec4<f32>;
    var param_71: vec4<f32>;
    var param_72: vec3<f32>;
    var param_73: vec3<f32>;
    var param_74: vec3<f32>;
    var param_75: vec3<f32>;
    var param_76: vec3<f32>;
    var media: vec4<f32>;
    var local_7: vec3<f32>;
    var param_77: vec3<f32>;
    var local_8: f32;
    var param_78: vec4<f32>;
    var phi_1746_: bool;
    var phi_1787_: bool;
    var phi_1847_: bool;
    var phi_1909_: bool;
    var phi_2016_: bool;
    var phi_2295_: bool;
    var phi_2332_: bool;
    var phi_2339_: bool;
    var phi_2453_: bool;
    var phi_2496_: bool;
    var phi_2497_: bool;

    let _e254 = texCoord_1;
    let _e255 = textureSample(baseTexture, baseSampler, _e254);
    base_2 = _e255;
    let _e258 = productMaterial.beamFlags[1u];
    if (_e258 != 0u) {
        let _e260 = base_2;
        param_25 = _e260.xyz;
        let _e262 = wired_ui_coverage_u0028_vf3_u003b((&param_25));
        base_2 = vec4<f32>(1f, 1f, 1f, _e262);
    }
    let _e266 = productMaterial.beamFlags[0u];
    if (_e266 != 0u) {
        let _e268 = color_1;
        let _e275 = color_1;
        let _e279 = color_1;
        linearColor = select(pow(((_e268.xyz + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e275.xyz / vec3(12.92f)), (_e279.xyz <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
        let _e283 = base_2;
        let _e285 = linearColor;
        let _e287 = wired_atmosphere_sample_u0028_();
        let _e289 = ((_e283.xyz * _e285) * _e287.w);
        let _e291 = base_2[3u];
        let _e293 = color_1[3u];
        outColor = vec4<f32>(_e289.x, _e289.y, _e289.z, (_e291 * _e293));
        let _e299 = outColor;
        param_26 = _e299;
        wiredWriteTrust_u0028_vf4_u003b((&param_26));
        return;
    }
    let _e302 = productDraw.atmosphereHeightSky[3u];
    let _e303 = (_e302 > 0.5f);
    phi_1746_ = _e303;
    if _e303 {
        let _e306 = productDraw.emissiveRadiance[3u];
        phi_1746_ = (_e306 >= 0f);
    }
    let _e309 = phi_1746_;
    if _e309 {
        let _e310 = worldPosition_1;
        let _e312 = productDraw.atmosphereEyeDensity;
        direction_1 = normalize((_e310 - _e312.xyz));
        let _e316 = direction_1;
        param_27 = _e316;
        param_28 = 0f;
        let _e317 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_27), (&param_28));
        current = _e317;
        let _e318 = direction_1;
        param_29 = _e318;
        param_30 = 0f;
        let _e319 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_29), (&param_30));
        previous = _e319;
        let _e320 = previous;
        let _e321 = current;
        let _e324 = productDraw.emissiveRadiance[3u];
        let _e327 = mix(_e320, _e321, vec3(clamp(_e324, 0f, 1f)));
        base_2 = vec4<f32>(_e327.x, _e327.y, _e327.z, 1f);
    }
    let _e334 = productDraw.atmosphereHeightSky[3u];
    let _e335 = (_e334 > 0.5f);
    phi_1787_ = _e335;
    if _e335 {
        let _e338 = productDraw.atmosphereHeightSky[2u];
        phi_1787_ = (_e338 > 0f);
    }
    let _e341 = phi_1787_;
    if _e341 {
        let _e342 = worldPosition_1;
        let _e344 = productDraw.atmosphereEyeDensity;
        direction_2 = normalize((_e342 - _e344.xyz));
        let _e349 = direction_2[1u];
        let _e351 = direction_2[0u];
        let _e356 = direction_2[2u];
        physicalUv = vec2<f32>(((atan2(_e349, _e351) / 6.2831855f) + 0.5f), ((asin(clamp(_e356, -1f, 1f)) / 3.1415927f) + 0.5f));
        let _e362 = physicalUv;
        let _e363 = textureSample(physicalSkyTexture, physicalSkySampler, _e362);
        physical_1 = _e363.xyz;
        let _e367 = productDraw.atmosphereHeightSky[2u];
        let _e369 = base_2;
        param_31 = _e369.xyz;
        let _e371 = physical_1;
        param_32 = _e371;
        param_33 = clamp(_e367, 0f, 1f);
        let _e372 = wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_31), (&param_32), (&param_33));
        param_34 = _e372;
        let _e373 = wired_display_visibility_u0028_vf3_u003b((&param_34));
        outColor = vec4<f32>(_e373.x, _e373.y, _e373.z, 1f);
        let _e378 = outColor;
        param_35 = _e378;
        wiredWriteTrust_u0028_vf4_u003b((&param_35));
        return;
    }
    let _e381 = productDraw.atmosphereHeightSky[3u];
    let _e382 = (_e381 > 0.5f);
    phi_1847_ = _e382;
    if _e382 {
        let _e385 = productDraw.emissiveRadiance[3u];
        phi_1847_ = (_e385 >= 0f);
    }
    let _e388 = phi_1847_;
    if _e388 {
        let _e389 = base_2;
        param_36 = _e389.xyz;
        let _e391 = wired_display_visibility_u0028_vf3_u003b((&param_36));
        outColor = vec4<f32>(_e391.x, _e391.y, _e391.z, 1f);
        let _e396 = outColor;
        param_37 = _e396;
        wiredWriteTrust_u0028_vf4_u003b((&param_37));
        return;
    }
    let _e399 = productDraw.viewportAlpha[2u];
    alphaMode = i32((_e399 + 0.5f));
    let _e405 = productDraw.localSh[0i][3u];
    iqmFlags = u32(_e405);
    let _e407 = iqmFlags;
    if ((_e407 & 65536u) != 0u) {
        let _e413 = productDraw.localSh[1i][3u];
        let _e417 = productDraw.localSh[2i][3u];
        let _e421 = productDraw.localSh[3i][3u];
        tint_1 = vec3<f32>(_e413, _e417, _e421);
        let _e423 = base_2;
        param_38 = _e423;
        let _e424 = tint_1;
        param_39 = _e424;
        let _e425 = wired_iqm_paint_u0028_vf4_u003b_vf3_u003b((&param_38), (&param_39));
        base_2 = vec4<f32>(_e425.x, _e425.y, _e425.z, 1f);
    } else {
        let _e431 = productMaterial.baseColor;
        let _e432 = base_2;
        base_2 = (_e432 * _e431);
    }
    let _e434 = alphaMode;
    let _e435 = (_e434 == 1i);
    phi_1909_ = _e435;
    if _e435 {
        let _e437 = base_2[3u];
        let _e440 = productDraw.viewportAlpha[3u];
        phi_1909_ = (_e437 < _e440);
    }
    let _e443 = phi_1909_;
    if _e443 {
        discard;
    }
    let _e446 = productDraw.localSh[0i];
    let _e450 = productDraw.localSh[1i];
    let _e453 = worldNormal_1[0u];
    let _e458 = productDraw.localSh[2i];
    let _e461 = worldNormal_1[1u];
    let _e466 = productDraw.localSh[3i];
    let _e469 = worldNormal_1[2u];
    localSh = max((((_e446.xyz + (_e450.xyz * _e453)) + (_e458.xyz * _e461)) + (_e466.xyz * _e469)), vec3<f32>(0f, 0f, 0f));
    let _e475 = productDraw.staticLighting[0u];
    if (_e475 == 2u) {
        let _e477 = lightmapCoord_1;
        let _e480 = productDraw.staticLighting[1u];
        address = vec3<f32>(_e477.x, _e477.y, f32(_e480));
        let _e485 = address;
        let _e491 = textureSample(staticRadianceTexture, staticRadianceSampler, vec2<f32>(_e485.x, _e485.y), i32(_e485.z));
        radiance_2 = _e491.xyz;
        let _e493 = address;
        let _e499 = textureSample(staticDirectionTexture, staticDirectionSampler, vec2<f32>(_e493.x, _e493.y), i32(_e493.z));
        encodedDirection_1 = _e499.xy;
        let _e503 = productDraw.staticLighting[2u];
        if (_e503 == 2u) {
            let _e505 = encodedDirection_1;
            encodedDirection_1 = ((_e505 * 0.5f) + vec2(0.5f));
        }
        let _e509 = radiance_2;
        param_40 = _e509;
        let _e510 = encodedDirection_1;
        param_41 = _e510;
        let _e511 = worldNormal_1;
        param_42 = _e511;
        let _e512 = wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b((&param_40), (&param_41), (&param_42));
        lighting = _e512;
        let _e515 = productDraw.staticLighting[3u];
        if (_e515 != 0u) {
            let _e517 = address;
            let _e523 = textureSample(staticVisibilityTexture, staticVisibilitySampler, vec2<f32>(_e517.x, _e517.y), i32(_e517.z));
            let _e525 = lighting;
            lighting = (_e525 * _e523.x);
        }
    } else {
        let _e529 = productDraw.staticLighting[0u];
        let _e530 = (_e529 == 1u);
        phi_2016_ = _e530;
        if !(_e530) {
            let _e534 = productDraw.projectionLightmap[3u];
            phi_2016_ = (_e534 >= 0.5f);
        }
        let _e537 = phi_2016_;
        if _e537 {
            let _e538 = lightmapCoord_1;
            let _e539 = textureSample(lightmapTexture, lightmapSampler, _e538);
            let _e543 = productDraw.projectionLightmap[3u];
            boosted = (_e539.xyz * max(_e543, 1f));
            let _e547 = boosted[0u];
            let _e549 = boosted[1u];
            let _e551 = boosted[2u];
            peak = max(_e547, max(_e549, _e551));
            let _e554 = peak;
            if (_e554 > 1f) {
                let _e556 = boosted;
                let _e557 = peak;
                local_5 = (_e556 / vec3(_e557));
            } else {
                let _e560 = boosted;
                local_5 = _e560;
            }
            let _e561 = local_5;
            lighting = _e561;
        } else {
            let _e565 = productDraw.localSh[0i][3u];
            let _e567 = localSh;
            lighting = select(vec3<f32>(1f, 1f, 1f), _e567, vec3((_e565 >= 0.5f)));
        }
    }
    let _e570 = base_2;
    let _e572 = lighting;
    let _e574 = color_1;
    let _e577 = base_2;
    let _e580 = productDraw.emissiveRadiance;
    lit_1 = (((_e570.xyz * _e572) * _e574.xyz) + (_e577.xyz * _e580.xyz));
    let _e584 = worldNormal_1;
    surfaceNormal = normalize(_e584);
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    let _e586 = iqmFlags;
    if ((_e586 & 262144u) != 0u) {
        let _e589 = iqmFlags;
        if ((_e589 & 131072u) != 0u) {
            let _e592 = texCoord_1;
            let _e593 = dpdx(_e592);
            du_1 = _e593;
            let _e594 = texCoord_1;
            let _e595 = dpdy(_e594);
            dv_1 = _e595;
            scale_1 = vec2<f32>(0.5f, 1f);
            let _e596 = texCoord_1;
            let _e598 = scale_1;
            uv_3 = (fract(_e596) * _e598);
            let _e600 = uv_3;
            let _e601 = du_1;
            let _e602 = scale_1;
            let _e604 = dv_1;
            let _e605 = scale_1;
            let _e607 = textureSampleGrad(lightmapTexture, lightmapSampler, _e600, (_e601 * _e602), (_e604 * _e605));
            mapped_1 = ((_e607.xyz * 2f) - vec3(1f));
            let _e612 = uv_3;
            let _e614 = du_1;
            let _e615 = scale_1;
            let _e617 = dv_1;
            let _e618 = scale_1;
            let _e620 = textureSampleGrad(lightmapTexture, lightmapSampler, (_e612 + vec2<f32>(0.5f, 0f)), (_e614 * _e615), (_e617 * _e618));
            orm_3 = _e620.xyz;
            let _e622 = worldPosition_1;
            let _e623 = dpdx(_e622);
            let _e624 = worldPosition_1;
            let _e625 = dpdy(_e624);
            let _e626 = surfaceNormal;
            param_43 = _e626;
            let _e627 = mapped_1;
            param_44 = _e627;
            param_45 = _e623;
            param_46 = _e625;
            let _e628 = du_1;
            param_47 = _e628;
            let _e629 = dv_1;
            param_48 = _e629;
            let _e630 = wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b((&param_43), (&param_44), (&param_45), (&param_46), (&param_47), (&param_48));
            surfaceNormal = _e630;
        }
        let _e632 = productDraw.viewOriginDrawSpace;
        let _e634 = worldPosition_1;
        let _e637 = base_2;
        param_49 = _e637.xyz;
        let _e639 = iqmFlags;
        param_50 = _e639;
        let _e640 = surfaceNormal;
        param_51 = _e640;
        param_52 = normalize((_e632.xyz - _e634));
        let _e641 = orm_3;
        param_53 = _e641;
        let _e644 = productDraw.localSh[0i];
        param_54 = _e644.xyz;
        let _e648 = productDraw.localSh[1i];
        param_55 = _e648.xyz;
        let _e652 = productDraw.localSh[2i];
        param_56 = _e652.xyz;
        let _e656 = productDraw.localSh[3i];
        param_57 = _e656.xyz;
        let _e658 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        lit_1 = _e658;
    }
    let _e661 = productMaterial.factors[0u];
    if (_e661 >= 0f) {
        let _e665 = productMaterial.factors[0u];
        metallic = clamp(_e665, 0f, 1f);
        let _e669 = productMaterial.factors[1u];
        roughness = clamp(_e669, 0f, 1f);
        let _e673 = productMaterial.factors[2u];
        occlusion = clamp(_e673, 0f, 1f);
        let _e677 = productMaterial.factors[3u];
        environmentBlend = clamp(_e677, 0f, 1f);
        let _e679 = worldNormal_1;
        normal_1 = normalize(_e679);
        let _e682 = productDraw.atmosphereEyeDensity;
        let _e684 = worldPosition_1;
        viewDirection = normalize((_e682.xyz - _e684));
        let _e687 = viewDirection;
        let _e689 = normal_1;
        reflected = reflect(-(_e687), _e689);
        let _e691 = roughness;
        let _e692 = textureNumLevels(currentSkyRadianceTexture);
        let _e697 = reflected;
        param_58 = _e697;
        param_59 = (_e691 * f32((i32(_e692) - 1i)));
        let _e698 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_58), (&param_59));
        currentSpecular = _e698;
        let _e699 = roughness;
        let _e700 = textureNumLevels(previousSkyRadianceTexture);
        let _e705 = reflected;
        param_60 = _e705;
        param_61 = (_e699 * f32((i32(_e700) - 1i)));
        let _e706 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_60), (&param_61));
        previousSpecular = _e706;
        let _e707 = base_2;
        let _e709 = metallic;
        f0_2 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e707.xyz, vec3(_e709));
        let _e712 = normal_1;
        let _e713 = viewDirection;
        nDotV = max(dot(_e712, _e713), 0f);
        let _e716 = f0_2;
        let _e717 = f0_2;
        let _e720 = nDotV;
        fresnel = (_e716 + ((vec3(1f) - _e717) * pow((1f - _e720), 5f)));
        let _e725 = previousSpecular;
        let _e726 = currentSpecular;
        let _e727 = environmentBlend;
        let _e730 = fresnel;
        specularIbl = (mix(_e725, _e726, vec3(_e727)) * _e730);
        let _e732 = specularIbl;
        let _e733 = occlusion;
        let _e735 = lit_1;
        lit_1 = (_e735 + (_e732 * _e733));
    }
    let _e739 = productDraw.viewOriginDrawSpace[3u];
    let _e740 = (_e739 < 0.5f);
    phi_2295_ = _e740;
    if _e740 {
        let _e743 = pointDepth.config[2u];
        phi_2295_ = (_e743 > 0f);
    }
    let _e746 = phi_2295_;
    if _e746 {
        c_1 = 0i;
        loop {
            let _e747 = c_1;
            if (_e747 < 3i) {
                let _e749 = c_1;
                let _e752 = pointDepth.cascade[_e749];
                let _e753 = worldPosition_1;
                p = (_e752 * vec4<f32>(_e753.x, _e753.y, _e753.z, 1f)).xyz;
                let _e761 = p[0u];
                let _e764 = p[1u];
                let _e767 = (max(abs(_e761), abs(_e764)) >= 0.99f);
                phi_2332_ = _e767;
                if !(_e767) {
                    let _e770 = p[2u];
                    phi_2332_ = (_e770 <= 0f);
                }
                let _e773 = phi_2332_;
                phi_2339_ = _e773;
                if !(_e773) {
                    let _e776 = p[2u];
                    phi_2339_ = (_e776 >= 1f);
                }
                let _e779 = phi_2339_;
                if _e779 {
                    continue;
                }
                let _e781 = p[0u];
                let _e783 = p[1u];
                xy = vec2<u32>(((vec2<f32>(_e781, -(_e783)) * 128f) + vec2(128f)));
                let _e790 = c_1;
                let _e795 = xy[1u];
                let _e799 = xy[0u];
                ix = ((((48u + bitcast<u32>(_e790)) * 65536u) + (_e795 * 256u)) + _e799);
                let _e803 = pointDepth.config[1u];
                if (_e803 > 0f) {
                    let _e805 = ix;
                    let _e809 = pointDepth.data[(_e805 + 196608u)];
                    local_6 = _e809;
                } else {
                    local_6 = 1f;
                }
                let _e810 = local_6;
                model = _e810;
                let _e811 = ix;
                let _e812 = c_1;
                let _e813 = c_1;
                let _e821 = pointDepth.data[_e811];
                param_62 = _e821;
                let _e822 = model;
                param_63 = _e822;
                let _e824 = p[2u];
                param_64 = _e824;
                param_65 = ((1.5f + (f32((_e812 * _e813)) * 2f)) / 8192f);
                let _e825 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
                let _e826 = lit_1;
                lit_1 = (_e826 * _e825);
                break;
            } else {
                break;
            }
            continuing {
                let _e828 = c_1;
                c_1 = (_e828 + 1i);
            }
        }
    }
    let _e833 = productMaterial.directLights[0i][3u];
    if (_e833 > 0f) {
        let _e836 = productDraw.viewOriginDrawSpace;
        let _e838 = worldPosition_1;
        viewDir_2 = normalize((_e836.xyz - _e838));
        let _e841 = surfaceNormal;
        n_4 = _e841;
        i = 0i;
        loop {
            let _e842 = i;
            if (_e842 < 12i) {
                let _e844 = i;
                let _e847 = productMaterial.directLights[_e844];
                source_1 = _e847;
                let _e849 = source_1[3u];
                if (_e849 <= 0f) {
                    break;
                }
                let _e851 = i;
                let _e855 = productMaterial.directLights[(_e851 + 2i)];
                endpoint_1 = _e855;
                let _e857 = endpoint_1[3u];
                let _e858 = (_e857 == 0f);
                phi_2453_ = _e858;
                if _e858 {
                    let _e860 = endpoint_1[0u];
                    phi_2453_ = (_e860 > 0f);
                }
                let _e863 = phi_2453_;
                if _e863 {
                    let _e864 = worldPosition_1;
                    let _e865 = source_1;
                    let _e869 = endpoint_1[0u];
                    param_66 = (_e864 - _e865.xyz);
                    param_67 = (_e869 - 1f);
                    let _e873 = pointDepth.config[0u];
                    param_68 = _e873;
                    let _e874 = wired_shadow_lookup_u0028_vf3_u003b_f1_u003b_f1_u003b((&param_66), (&param_67), (&param_68));
                    q = _e874;
                    let _e876 = q[0u];
                    let _e880 = pointDepth.data[u32(_e876)];
                    let _e882 = q[1u];
                    let _e883 = (_e880 < _e882);
                    phi_2497_ = _e883;
                    if !(_e883) {
                        let _e887 = pointDepth.config[1u];
                        let _e888 = (_e887 > 0f);
                        phi_2496_ = _e888;
                        if _e888 {
                            let _e890 = q[0u];
                            let _e895 = pointDepth.data[(1572864u + u32(_e890))];
                            let _e897 = q[1u];
                            phi_2496_ = (_e895 < _e897);
                        }
                        let _e900 = phi_2496_;
                        phi_2497_ = _e900;
                    }
                    let _e902 = phi_2497_;
                    if _e902 {
                        continue;
                    }
                }
                let _e903 = i;
                let _e905 = i;
                let _e907 = source_1;
                param_69 = _e907;
                let _e910 = productMaterial.directLights[(_e903 + 1i)];
                param_70 = _e910;
                let _e913 = productMaterial.directLights[(_e905 + 2i)];
                param_71 = _e913;
                let _e914 = worldPosition_1;
                param_72 = _e914;
                let _e915 = n_4;
                param_73 = _e915;
                let _e916 = viewDir_2;
                param_74 = _e916;
                let _e917 = base_2;
                param_75 = _e917.xyz;
                let _e919 = orm_3;
                param_76 = _e919;
                let _e920 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_69), (&param_70), (&param_71), (&param_72), (&param_73), (&param_74), (&param_75), (&param_76));
                let _e921 = lit_1;
                lit_1 = (_e921 + _e920);
                continue;
            } else {
                break;
            }
            continuing {
                let _e923 = i;
                i = (_e923 + 3i);
            }
        }
    }
    let _e925 = wired_atmosphere_sample_u0028_();
    media = _e925;
    let _e926 = lit_1;
    let _e928 = media[3u];
    let _e930 = alphaMode;
    let _e932 = alphaMode;
    if ((_e930 == 3i) || (_e932 == 4i)) {
        local_7 = vec3<f32>(0f, 0f, 0f);
    } else {
        let _e935 = media;
        local_7 = _e935.xyz;
    }
    let _e937 = local_7;
    lit_1 = ((_e926 * _e928) + _e937);
    let _e941 = productDraw.viewOriginDrawSpace[3u];
    if (_e941 < 0.5f) {
        let _e943 = lit_1;
        param_77 = _e943;
        let _e944 = wired_display_visibility_u0028_vf3_u003b((&param_77));
        lit_1 = _e944;
    }
    let _e945 = lit_1;
    let _e946 = iqmFlags;
    if ((_e946 & 65536u) != 0u) {
        local_8 = 1f;
    } else {
        let _e950 = base_2[3u];
        let _e952 = color_1[3u];
        local_8 = (_e950 * _e952);
    }
    let _e954 = local_8;
    outColor = vec4<f32>(_e945.x, _e945.y, _e945.z, _e954);
    let _e959 = outColor;
    param_78 = _e959;
    wiredWriteTrust_u0028_vf4_u003b((&param_78));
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
