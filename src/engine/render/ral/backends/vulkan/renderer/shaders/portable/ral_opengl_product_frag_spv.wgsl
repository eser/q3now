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
    modelGi: array<vec4<f32>, 12>,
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
@group(2) @binding(2)
var<storage> pointDepth: PointDepth;
@group(1) @binding(0)
var baseTexture: texture_2d<f32>;
@group(1) @binding(1)
var baseSampler: sampler;
var<private> texCoord_1: vec2<f32>;
var<private> outColor: vec4<f32>;
var<private> color_1: vec4<f32>;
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

    let _e161 = (*l);
    let _e162 = (*v);
    let _e164 = (*l);
    let _e165 = (*v);
    let _e167 = (*l);
    let _e168 = (*v);
    h = ((_e161 + _e162) / vec3(sqrt(max(dot((_e164 + _e165), (_e167 + _e168)), 0.0000000001f))));
    let _e175 = (*n);
    let _e176 = (*l);
    nl = clamp(dot(_e175, _e176), 0f, 1f);
    let _e179 = (*n);
    let _e180 = (*v);
    nv = max(dot(_e179, _e180), 0.001f);
    let _e183 = (*n);
    let _e184 = h;
    nh = clamp(dot(_e183, _e184), 0f, 1f);
    let _e188 = (*orm)[1u];
    r = clamp(_e188, 0.08f, 1f);
    let _e190 = r;
    let _e191 = r;
    let _e193 = r;
    let _e195 = r;
    a2_ = (((_e190 * _e191) * _e193) * _e195);
    let _e197 = nh;
    let _e198 = nh;
    let _e200 = a2_;
    d = (((_e197 * _e198) * (_e200 - 1f)) + 1f);
    let _e204 = r;
    let _e206 = r;
    k = (((_e204 + 1f) * (_e206 + 1f)) * 0.125f);
    let _e210 = (*base);
    let _e212 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e210, vec3(_e212));
    let _e215 = f0_;
    let _e216 = f0_;
    let _e219 = (*v);
    let _e220 = h;
    F = (_e215 + ((vec3(1f) - _e216) * pow((1f - clamp(dot(_e219, _e220), 0f, 1f)), 5f)));
    let _e227 = F;
    let _e231 = (*orm)[2u];
    let _e234 = (*base);
    let _e236 = F;
    let _e237 = a2_;
    let _e239 = d;
    let _e241 = d;
    let _e243 = nv;
    let _e244 = k;
    let _e247 = nl;
    let _e248 = k;
    return ((((vec3(1f) - _e227) * (1f - _e231)) * _e234) + ((_e236 * _e237) / vec3(((((4f * _e239) * _e241) * mix(_e243, 1f, _e244)) * mix(_e247, 1f, _e248)))));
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

    let _e169 = (*tag);
    bits = (u32(-(_e169)) - 1u);
    let _e173 = bits;
    inner = (f32((_e173 & 63u)) / 63f);
    let _e177 = bits;
    outer = (f32(((_e177 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e183 = bits;
    fill = (f32(((_e183 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e189 = bits;
    curve = ((_e189 >> bitcast<u32>(16u)) & 3u);
    let _e193 = bits;
    cookie = ((_e193 >> bitcast<u32>(18u)) & 3u);
    let _e197 = bits;
    bounce = (f32(((_e197 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e203 = (*toLight);
    let _e205 = (*axis);
    cosine = dot(-(_e203), _e205);
    let _e207 = outer;
    let _e208 = inner;
    let _e209 = cosine;
    cone = smoothstep(_e207, _e208, _e209);
    let _e211 = cookie;
    let _e213 = cone;
    if ((_e211 != 0u) && (_e213 > 0f)) {
        let _e217 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e217) < 0.99f)));
        let _e222 = up;
        let _e223 = (*axis);
        right = normalize(cross(_e222, _e223));
        let _e226 = (*toLight);
        let _e227 = right;
        let _e229 = (*toLight);
        let _e230 = (*axis);
        let _e231 = right;
        let _e235 = cosine;
        uv = (vec2<f32>(dot(_e226, _e227), dot(_e229, cross(_e230, _e231))) / vec2(max(_e235, 0.05f)));
        let _e239 = cookie;
        if (_e239 == 1u) {
            let _e242 = uv[0u];
            let _e245 = uv[1u];
            local = min(abs(_e242), abs(_e245));
        } else {
            let _e248 = cookie;
            if (_e248 == 2u) {
                let _e250 = uv;
                let _e251 = uv;
                local_1 = abs((dot(_e250, _e251) - 0.24f));
            } else {
                let _e256 = uv[0u];
                local_1 = abs((abs(_e256) - 0.32f));
            }
            let _e260 = local_1;
            local = _e260;
        }
        let _e261 = local;
        pattern = _e261;
        let _e262 = pattern;
        let _e266 = cone;
        cone = (_e266 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e262))));
    }
    let _e268 = (*distance2_);
    edge = max((1f - _e268), 0f);
    let _e271 = curve;
    if (_e271 == 0u) {
        let _e273 = edge;
        local_2 = _e273;
    } else {
        let _e274 = curve;
        if (_e274 == 1u) {
            let _e276 = edge;
            let _e277 = edge;
            local_3 = (_e276 * _e277);
        } else {
            let _e279 = edge;
            let _e280 = edge;
            let _e282 = curve;
            let _e285 = (*distance2_);
            local_3 = ((_e279 * _e280) / (1f + (select(12f, 4f, (_e282 == 2u)) * _e285)));
        }
        let _e289 = local_3;
        local_2 = _e289;
    }
    let _e290 = local_2;
    radial = _e290;
    let _e291 = radial;
    let _e292 = fill;
    let _e293 = cone;
    let _e296 = bounce;
    let _e297 = edge;
    let _e299 = edge;
    return vec2<f32>((_e291 * mix(_e292, 1f, _e293)), ((_e296 * _e297) * _e299));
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

    let _e173 = (*source);
    let _e175 = (*position);
    delta = (_e173.xyz - _e175);
    let _e178 = (*endpoint)[3u];
    if (_e178 > 0.5f) {
        let _e180 = (*endpoint);
        let _e182 = (*source);
        segment = (_e180.xyz - _e182.xyz);
        let _e185 = segment;
        let _e186 = segment;
        len2_ = dot(_e185, _e186);
        let _e188 = len2_;
        if (_e188 > 0.000001f) {
            let _e190 = segment;
            let _e191 = delta;
            let _e192 = segment;
            let _e195 = len2_;
            let _e199 = delta;
            delta = (_e199 + (_e190 * clamp((-(dot(_e191, _e192)) / _e195), 0f, 1f)));
        }
    }
    let _e201 = delta;
    let _e202 = delta;
    d2_ = dot(_e201, _e202);
    let _e204 = d2_;
    let _e206 = (*radiance)[3u];
    fraction = (_e204 * _e206);
    let _e208 = fraction;
    let _e210 = d2_;
    if ((_e208 >= 1f) || (_e210 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e213 = delta;
    dir = normalize(_e213);
    let _e215 = fraction;
    weights = vec2<f32>((1f - _e215), 0f);
    let _e219 = (*endpoint)[3u];
    if (_e219 < 0f) {
        let _e222 = (*endpoint)[3u];
        param = _e222;
        let _e223 = (*endpoint);
        param_1 = _e223.xyz;
        let _e225 = dir;
        param_2 = _e225;
        let _e226 = fraction;
        param_3 = _e226;
        let _e227 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
        weights = _e227;
    }
    let _e229 = (*orm_1)[0u];
    if (_e229 >= 0f) {
        let _e231 = (*radiance);
        let _e233 = (*normal);
        param_4 = _e233;
        let _e234 = (*viewDir);
        param_5 = _e234;
        let _e235 = dir;
        param_6 = _e235;
        let _e236 = (*albedo);
        param_7 = _e236;
        let _e237 = (*orm_1);
        param_8 = _e237;
        let _e238 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        let _e239 = (*normal);
        let _e240 = dir;
        let _e245 = weights[0u];
        let _e247 = (*albedo);
        let _e249 = weights[1u];
        return (_e231.xyz * (((_e238 * max(dot(_e239, _e240), 0f)) * _e245) + (_e247 * _e249)));
    }
    let _e253 = dir;
    let _e254 = (*viewDir);
    halfDir = (_e253 + _e254);
    let _e256 = (*normal);
    let _e257 = halfDir;
    let _e259 = halfDir;
    let _e260 = halfDir;
    spec = max((dot(_e256, _e257) / sqrt(max(dot(_e259, _e260), 0.0000000001f))), 0f);
    let _e266 = (*normal);
    let _e267 = dir;
    diffuse = max(dot(_e266, _e267), 0f);
    let _e270 = (*albedo);
    let _e271 = (*radiance);
    let _e274 = diffuse;
    let _e275 = spec;
    let _e280 = weights[0u];
    let _e283 = weights[1u];
    return ((_e270 * _e271.xyz) * (((_e274 + (0.2f * pow(_e275, 10f))) * _e280) + _e283));
}

fn wired_point_transmission_u0028_f1_u003b_f1_u003b(solid: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    let _e148 = (*solid);
    let _e149 = (*shell);
    return (_e148 * (0.65f + (0.35f * _e149)));
}

fn wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b(depths: ptr<function, vec4<f32>>, weight: ptr<function, vec2<f32>>, z: ptr<function, f32>) -> f32 {
    var a: f32;
    var b: f32;

    let _e151 = (*z);
    let _e153 = (*depths)[0u];
    let _e155 = (*z);
    let _e157 = (*depths)[1u];
    let _e160 = (*weight)[0u];
    a = mix(step(_e151, _e153), step(_e155, _e157), _e160);
    let _e162 = (*z);
    let _e164 = (*depths)[2u];
    let _e166 = (*z);
    let _e168 = (*depths)[3u];
    let _e171 = (*weight)[0u];
    b = mix(step(_e162, _e164), step(_e166, _e168), _e171);
    let _e173 = a;
    let _e174 = b;
    let _e176 = (*weight)[1u];
    return mix(_e173, _e174, _e176);
}

fn pointTaps_u0028_u1_u003b_u1_u003b(i: ptr<function, u32>, stride: ptr<function, u32>) -> vec4<f32> {
    let _e148 = (*i);
    let _e151 = pointDepth.data[_e148];
    let _e152 = (*i);
    let _e156 = pointDepth.data[(_e152 + 1u)];
    let _e157 = (*i);
    let _e158 = (*stride);
    let _e162 = pointDepth.data[(_e157 + _e158)];
    let _e163 = (*i);
    let _e164 = (*stride);
    let _e169 = pointDepth.data[((_e163 + _e164) + 1u)];
    return vec4<f32>(_e151, _e156, _e162, _e169);
}

fn wired_shadow_texel_u0028_vf3_u003b_f1_u003b_f1_u003b(delta_1: ptr<function, vec3<f32>>, slot: ptr<function, f32>, edge_1: ptr<function, f32>) -> vec4<f32> {
    var a_1: vec3<f32>;
    var depth: f32;
    var face: f32;
    var uv_1: vec2<f32>;
    var receiver: f32;
    var phi_918_: bool;

    let _e154 = (*delta_1);
    a_1 = abs(_e154);
    let _e157 = a_1[0u];
    let _e159 = a_1[1u];
    let _e162 = a_1[2u];
    depth = max(max(_e157, _e159), _e162);
    face = 0f;
    let _e165 = a_1[0u];
    let _e167 = a_1[1u];
    let _e168 = (_e165 >= _e167);
    phi_918_ = _e168;
    if _e168 {
        let _e170 = a_1[0u];
        let _e172 = a_1[2u];
        phi_918_ = (_e170 >= _e172);
    }
    let _e175 = phi_918_;
    if _e175 {
        let _e177 = (*delta_1)[0u];
        face = select(0f, 1f, (_e177 < 0f));
        let _e180 = (*delta_1);
        uv_1 = _e180.yz;
    } else {
        let _e183 = a_1[1u];
        let _e185 = a_1[2u];
        if (_e183 >= _e185) {
            let _e188 = (*delta_1)[1u];
            face = select(2f, 3f, (_e188 < 0f));
            let _e191 = (*delta_1);
            uv_1 = _e191.zx;
        } else {
            let _e194 = (*delta_1)[2u];
            face = select(4f, 5f, (_e194 < 0f));
            let _e197 = (*delta_1);
            uv_1 = _e197.xy;
        }
    }
    let _e199 = uv_1;
    let _e200 = (*edge_1);
    let _e202 = depth;
    let _e206 = (*edge_1);
    let _e210 = (*edge_1);
    uv_1 = clamp(((_e199 * ((0.5f * _e200) / max(_e202, 0.001f))) + vec2((0.5f * _e206))), vec2(0.5f), vec2((_e210 - 0.5f)));
    let _e215 = depth;
    let _e216 = depth;
    receiver = (1f - (4f / max(4f, (_e215 - max(1f, (_e216 * 0.025f))))));
    let _e223 = uv_1;
    let _e224 = (*slot);
    let _e226 = face;
    let _e228 = receiver;
    return vec4<f32>(_e223.x, _e223.y, ((_e224 * 6f) + _e226), _e228);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis_1: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position_1: ptr<function, vec3<f32>>, normal_1: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta_2: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e154 = (*position_1);
    let _e155 = (*anchor);
    delta_2 = (_e154 - _e155.xyz);
    let _e158 = (*axis_1);
    let _e159 = (*normal_1);
    facing = max(dot(_e158, _e159), 0f);
    let _e162 = facing;
    let _e163 = delta_2;
    let _e164 = delta_2;
    let _e167 = (*anchor)[3u];
    w = (_e162 / (1f + (dot(_e163, _e164) * _e167)));
    let _e171 = (*irradiance);
    let _e176 = w;
    let _e177 = w;
    return (vec4<f32>(_e171.x, _e171.y, _e171.z, 1f) * (_e176 * _e177));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var world: f32;
    var gap: f32;
    var phi_276_: bool;

    let _e153 = (*receiver_1);
    let _e154 = (*bias);
    z_1 = (_e153 - _e154);
    let _e156 = (*worldDepth);
    let _e157 = z_1;
    world = select(1f, 0.88f, (_e156 < _e157));
    let _e160 = (*modelDepth);
    let _e161 = z_1;
    let _e162 = (_e160 >= _e161);
    phi_276_ = _e162;
    if !(_e162) {
        let _e164 = (*worldDepth);
        let _e165 = (*modelDepth);
        let _e167 = (*worldDepth);
        let _e168 = z_1;
        phi_276_ = ((_e164 > _e165) && (_e167 < _e168));
    }
    let _e172 = phi_276_;
    if _e172 {
        let _e173 = world;
        return _e173;
    }
    let _e174 = (*receiver_1);
    let _e175 = (*modelDepth);
    gap = ((_e174 - _e175) * 8192f);
    let _e178 = world;
    let _e179 = gap;
    return (_e178 * (0.48f + (0.52f * smoothstep(80f, 112f, _e179))));
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell_1: ptr<function, f32>, worldDepth_1: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var world_1: f32;
    var filtered: f32;

    let _e153 = (*worldDepth_1);
    let _e154 = (*receiver_2);
    let _e155 = (*bias_1);
    world_1 = select(1f, 0.88f, (_e153 < (_e154 - _e155)));
    let _e159 = world_1;
    let _e160 = (*shell_1);
    let _e161 = world_1;
    filtered = (_e159 + ((_e160 - _e161) * 0.35f));
    let _e165 = (*opaque);
    let _e166 = filtered;
    let _e168 = (*opaque);
    let _e169 = filtered;
    return select(_e169, _e168, (_e165 < _e166));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_2: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_3: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var z_2: f32;
    var a_2: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: f32;
    var param_12: f32;
    var b_1: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: f32;
    var param_16: f32;
    var c: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var d_1: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;
    var row0_: f32;
    var row1_: f32;
    var mean: f32;
    var sq0_: f32;
    var sq1_: f32;
    var variance: f32;

    let _e182 = (*receiver_3);
    let _e183 = (*bias_2);
    z_2 = (_e182 - _e183);
    let _e185 = (*d00_);
    let _e186 = (*d10_);
    let _e188 = (*d01_);
    let _e189 = (*d11_);
    let _e192 = z_2;
    if (min(min(_e185, _e186), min(_e188, _e189)) >= _e192) {
        let _e194 = (*worldDepth_2);
        let _e195 = z_2;
        return select(1f, 0.88f, (_e194 < _e195));
    }
    let _e198 = (*worldDepth_2);
    param_9 = _e198;
    let _e199 = (*d00_);
    param_10 = _e199;
    let _e200 = (*receiver_3);
    param_11 = _e200;
    let _e201 = (*bias_2);
    param_12 = _e201;
    let _e202 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    a_2 = _e202;
    let _e203 = (*worldDepth_2);
    param_13 = _e203;
    let _e204 = (*d10_);
    param_14 = _e204;
    let _e205 = (*receiver_3);
    param_15 = _e205;
    let _e206 = (*bias_2);
    param_16 = _e206;
    let _e207 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    b_1 = _e207;
    let _e208 = (*worldDepth_2);
    param_17 = _e208;
    let _e209 = (*d01_);
    param_18 = _e209;
    let _e210 = (*receiver_3);
    param_19 = _e210;
    let _e211 = (*bias_2);
    param_20 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    c = _e212;
    let _e213 = (*worldDepth_2);
    param_21 = _e213;
    let _e214 = (*d11_);
    param_22 = _e214;
    let _e215 = (*receiver_3);
    param_23 = _e215;
    let _e216 = (*bias_2);
    param_24 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24));
    d_1 = _e217;
    let _e218 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e218);
    let _e220 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e220);
    let _e222 = a_2;
    let _e223 = b_1;
    let _e224 = a_2;
    let _e226 = (*x);
    row0_ = (_e222 + ((_e223 - _e224) * _e226));
    let _e229 = c;
    let _e230 = d_1;
    let _e231 = c;
    let _e233 = (*x);
    row1_ = (_e229 + ((_e230 - _e231) * _e233));
    let _e236 = row0_;
    let _e237 = row1_;
    let _e238 = row0_;
    let _e240 = (*y);
    mean = (_e236 + ((_e237 - _e238) * _e240));
    let _e243 = a_2;
    let _e244 = a_2;
    let _e246 = b_1;
    let _e247 = b_1;
    let _e249 = a_2;
    let _e250 = a_2;
    let _e253 = (*x);
    sq0_ = ((_e243 * _e244) + (((_e246 * _e247) - (_e249 * _e250)) * _e253));
    let _e256 = c;
    let _e257 = c;
    let _e259 = d_1;
    let _e260 = d_1;
    let _e262 = c;
    let _e263 = c;
    let _e266 = (*x);
    sq1_ = ((_e256 * _e257) + (((_e259 * _e260) - (_e262 * _e263)) * _e266));
    let _e269 = sq0_;
    let _e270 = sq1_;
    let _e271 = sq0_;
    let _e273 = (*y);
    let _e276 = mean;
    let _e277 = mean;
    variance = ((_e269 + ((_e270 - _e271) * _e273)) - (_e276 * _e277));
    let _e280 = mean;
    let _e281 = variance;
    return (_e280 - (1.75f * _e281));
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e147 = (*staticLighting);
    return (_e147 > 0i);
}

fn wired_iqm_linear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e147 = (*c_1);
    let _e153 = (*c_1);
    let _e156 = (*c_1);
    return select(pow(((_e147 + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e153 / vec3(12.92f)), (_e156 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
}

fn wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(base_1: ptr<function, vec3<f32>>, flags: ptr<function, u32>, n_1: ptr<function, vec3<f32>>, v_1: ptr<function, vec3<f32>>, orm_2: ptr<function, vec3<f32>>, grid: ptr<function, vec3<f32>>, x_1: ptr<function, vec3<f32>>, y_1: ptr<function, vec3<f32>>, z_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var ambient: vec3<f32>;
    var direct: vec3<f32>;
    var param_25: vec3<f32>;
    var param_26: vec3<f32>;
    var f0_1: vec3<f32>;
    var lit: vec3<f32>;
    var luma: vec3<f32>;
    var l_1: vec3<f32>;
    var param_27: vec3<f32>;
    var param_28: vec3<f32>;
    var param_29: vec3<f32>;
    var param_30: vec3<f32>;
    var param_31: vec3<f32>;

    ambient = vec3<f32>(1f, 1f, 1f);
    direct = vec3<f32>(0f, 0f, 0f);
    let _e168 = (*flags);
    if ((_e168 & 1u) != 0u) {
        let _e171 = (*grid);
        ambient = max(_e171, vec3<f32>(0f, 0f, 0f));
        let _e173 = (*x_1);
        let _e175 = (*n_1)[0u];
        let _e177 = (*y_1);
        let _e179 = (*n_1)[1u];
        let _e182 = (*z_3);
        let _e184 = (*n_1)[2u];
        direct = max((((_e173 * _e175) + (_e177 * _e179)) + (_e182 * _e184)), vec3<f32>(0f, 0f, 0f));
        let _e188 = (*flags);
        if ((_e188 & 4u) != 0u) {
            let _e191 = ambient;
            let _e192 = direct;
            param_25 = clamp((_e191 + _e192), vec3(0f), vec3(1f));
            let _e197 = wired_iqm_linear_u0028_vf3_u003b((&param_25));
            direct = _e197;
            let _e198 = ambient;
            param_26 = clamp(_e198, vec3(0f), vec3(1f));
            let _e202 = wired_iqm_linear_u0028_vf3_u003b((&param_26));
            ambient = _e202;
            let _e203 = ambient;
            let _e204 = direct;
            direct = (_e204 - _e203);
        }
    }
    let _e206 = (*flags);
    if ((_e206 & 131072u) == 0u) {
        let _e209 = (*base_1);
        let _e210 = ambient;
        let _e211 = direct;
        return (_e209 * (_e210 + _e211));
    }
    let _e214 = (*base_1);
    let _e216 = (*orm_2)[2u];
    f0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e214, vec3(_e216));
    let _e219 = (*base_1);
    let _e221 = (*orm_2)[2u];
    let _e224 = f0_1;
    let _e226 = (*orm_2)[1u];
    let _e231 = ambient;
    let _e234 = (*orm_2)[0u];
    lit = ((((_e219 * (1f - _e221)) + (_e224 * (1f - (_e226 * 0.5f)))) * _e231) * _e234);
    luma = vec3<f32>(0.2126f, 0.7152f, 0.0722f);
    let _e236 = (*x_1);
    let _e237 = luma;
    let _e239 = (*y_1);
    let _e240 = luma;
    let _e242 = (*z_3);
    let _e243 = luma;
    l_1 = vec3<f32>(dot(_e236, _e237), dot(_e239, _e240), dot(_e242, _e243));
    let _e246 = l_1;
    let _e247 = l_1;
    if (dot(_e246, _e247) <= 0.0000000001f) {
        let _e250 = lit;
        return _e250;
    }
    let _e251 = l_1;
    l_1 = normalize(_e251);
    let _e253 = lit;
    let _e254 = (*n_1);
    param_27 = _e254;
    let _e255 = (*v_1);
    param_28 = _e255;
    let _e256 = l_1;
    param_29 = _e256;
    let _e257 = (*base_1);
    param_30 = _e257;
    let _e258 = (*orm_2);
    param_31 = _e258;
    let _e259 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_27), (&param_28), (&param_29), (&param_30), (&param_31));
    let _e260 = direct;
    return (_e253 + (_e259 * _e260));
}

fn wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b(n_2: ptr<function, vec3<f32>>, mapped: ptr<function, vec3<f32>>, dx: ptr<function, vec3<f32>>, dy: ptr<function, vec3<f32>>, du: ptr<function, vec2<f32>>, dv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var orient: f32;
    var t: vec3<f32>;
    var b_2: vec3<f32>;

    let _e156 = (*du)[0u];
    let _e158 = (*dv)[1u];
    let _e161 = (*du)[1u];
    let _e163 = (*dv)[0u];
    orient = sign(((_e156 * _e158) - (_e161 * _e163)));
    let _e167 = (*dx);
    let _e169 = (*dv)[1u];
    let _e171 = (*dy);
    let _e173 = (*du)[1u];
    let _e176 = orient;
    t = (((_e167 * _e169) - (_e171 * _e173)) * _e176);
    let _e178 = (*n_2);
    let _e179 = (*n_2);
    let _e180 = t;
    let _e183 = t;
    t = (_e183 - (_e178 * dot(_e179, _e180)));
    let _e185 = t;
    let _e186 = t;
    if (dot(_e185, _e186) <= 0.0000000000000001f) {
        let _e189 = (*n_2);
        return _e189;
    }
    let _e190 = t;
    t = normalize(_e190);
    let _e192 = (*n_2);
    let _e193 = t;
    b_2 = cross(_e192, _e193);
    let _e195 = b_2;
    let _e196 = (*dy);
    let _e198 = (*du)[0u];
    let _e200 = (*dx);
    let _e202 = (*dv)[0u];
    let _e205 = orient;
    let _e210 = b_2;
    b_2 = (_e210 * -(sign(dot(_e195, (((_e196 * _e198) - (_e200 * _e202)) * _e205)))));
    let _e212 = t;
    let _e214 = (*mapped)[0u];
    let _e216 = b_2;
    let _e218 = (*mapped)[1u];
    let _e221 = (*n_2);
    let _e223 = (*mapped)[2u];
    return normalize((((_e212 * _e214) + (_e216 * _e218)) + (_e221 * _e223)));
}

fn wired_lighting_decode_oct_u0028_vf2_u003b(encoded: ptr<function, vec2<f32>>) -> vec3<f32> {
    var f: vec2<f32>;
    var n_3: vec3<f32>;
    var folded: vec2<f32>;

    let _e150 = (*encoded);
    f = ((_e150 * 2f) - vec2(1f));
    let _e154 = f;
    let _e156 = f[0u];
    let _e160 = f[1u];
    n_3 = vec3<f32>(_e154.x, _e154.y, ((1f - abs(_e156)) - abs(_e160)));
    let _e167 = n_3[2u];
    if (_e167 < 0f) {
        let _e169 = n_3;
        let _e174 = n_3;
        folded = ((vec2(1f) - abs(_e169.yx)) * sign(_e174.xy));
        let _e178 = folded;
        n_3[0u] = _e178.x;
        n_3[1u] = _e178.y;
    }
    let _e183 = n_3;
    return normalize(_e183);
}

fn wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b(radiance_1: ptr<function, vec3<f32>>, encodedDirection: ptr<function, vec2<f32>>, materialNormal: ptr<function, vec3<f32>>) -> vec3<f32> {
    var dominantDirection: vec3<f32>;
    var param_32: vec2<f32>;

    let _e151 = (*encodedDirection);
    param_32 = _e151;
    let _e152 = wired_lighting_decode_oct_u0028_vf2_u003b((&param_32));
    dominantDirection = _e152;
    let _e153 = (*radiance_1);
    let _e155 = (*materialNormal);
    let _e157 = dominantDirection;
    return (max(_e153, vec3<f32>(0f, 0f, 0f)) * max(dot(normalize(_e155), _e157), 0f));
}

fn wired_iqm_paint_u0028_vf4_u003b_vf3_u003b(texel: ptr<function, vec4<f32>>, tint: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_33: vec3<f32>;

    let _e149 = (*texel);
    let _e151 = (*tint);
    param_33 = _e151;
    let _e152 = wired_iqm_linear_u0028_vf3_u003b((&param_33));
    let _e154 = (*texel)[3u];
    return (_e149.xyz * mix(vec3<f32>(1f, 1f, 1f), _e152, vec3(_e154)));
}

fn wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b(authored: ptr<function, vec3<f32>>, physical: ptr<function, vec3<f32>>, blend: ptr<function, f32>) -> vec3<f32> {
    var authoredEnergy: f32;
    var physicalEnergy: f32;
    var scale: f32;
    var physicalTint: vec3<f32>;
    var local_4: vec3<f32>;
    var relit: vec3<f32>;

    let _e155 = (*authored);
    authoredEnergy = dot(max(_e155, vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e158 = (*physical);
    physicalEnergy = dot(max(_e158, vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e161 = authoredEnergy;
    if (_e161 <= 0.00001f) {
        let _e163 = (*authored);
        let _e164 = (*physical);
        let _e165 = (*blend);
        return mix(_e163, _e164, vec3(_e165));
    }
    let _e168 = physicalEnergy;
    let _e169 = authoredEnergy;
    scale = clamp((_e168 / max(_e169, 0.18f)), 0.65f, 1.75f);
    let _e173 = physicalEnergy;
    if (_e173 > 0.00001f) {
        let _e175 = (*physical);
        let _e176 = physicalEnergy;
        local_4 = (_e175 / vec3(_e176));
    } else {
        local_4 = vec3<f32>(1f, 1f, 1f);
    }
    let _e179 = local_4;
    physicalTint = _e179;
    let _e180 = (*authored);
    let _e181 = scale;
    let _e183 = physicalTint;
    let _e188 = (*physical);
    relit = (((_e180 * _e181) * mix(vec3<f32>(1f, 1f, 1f), clamp(_e183, vec3<f32>(0.5f, 0.5f, 0.5f), vec3<f32>(2f, 2f, 2f)), vec3(0.12f))) + (_e188 * 0.08f));
    let _e191 = (*authored);
    let _e192 = relit;
    let _e193 = (*blend);
    return mix(_e191, _e192, vec3(_e193));
}

fn wired_sky_cube_uv_layer_u0028_vf3_u003b(dir_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var a_3: vec3<f32>;
    var face_1: u32;
    var uv_2: vec2<f32>;
    var phi_474_: bool;

    let _e150 = (*dir_1);
    a_3 = abs(_e150);
    let _e153 = a_3[0u];
    let _e155 = a_3[1u];
    let _e156 = (_e153 >= _e155);
    phi_474_ = _e156;
    if _e156 {
        let _e158 = a_3[0u];
        let _e160 = a_3[2u];
        phi_474_ = (_e158 >= _e160);
    }
    let _e163 = phi_474_;
    if _e163 {
        let _e165 = (*dir_1)[0u];
        if (_e165 >= 0f) {
            face_1 = 0u;
            let _e168 = (*dir_1)[2u];
            let _e171 = (*dir_1)[1u];
            let _e175 = a_3[0u];
            uv_2 = (vec2<f32>(-(_e168), -(_e171)) / vec2(_e175));
        } else {
            face_1 = 1u;
            let _e179 = (*dir_1)[2u];
            let _e181 = (*dir_1)[1u];
            let _e185 = a_3[0u];
            uv_2 = (vec2<f32>(_e179, -(_e181)) / vec2(_e185));
        }
    } else {
        let _e189 = a_3[1u];
        let _e191 = a_3[2u];
        if (_e189 >= _e191) {
            let _e194 = (*dir_1)[1u];
            if (_e194 >= 0f) {
                face_1 = 2u;
                let _e197 = (*dir_1)[0u];
                let _e199 = (*dir_1)[2u];
                let _e202 = a_3[1u];
                uv_2 = (vec2<f32>(_e197, _e199) / vec2(_e202));
            } else {
                face_1 = 3u;
                let _e206 = (*dir_1)[0u];
                let _e208 = (*dir_1)[2u];
                let _e212 = a_3[1u];
                uv_2 = (vec2<f32>(_e206, -(_e208)) / vec2(_e212));
            }
        } else {
            let _e216 = (*dir_1)[2u];
            if (_e216 >= 0f) {
                face_1 = 4u;
                let _e219 = (*dir_1)[0u];
                let _e221 = (*dir_1)[1u];
                let _e225 = a_3[2u];
                uv_2 = (vec2<f32>(_e219, -(_e221)) / vec2(_e225));
            } else {
                face_1 = 5u;
                let _e229 = (*dir_1)[0u];
                let _e232 = (*dir_1)[1u];
                let _e236 = a_3[2u];
                uv_2 = (vec2<f32>(-(_e229), -(_e232)) / vec2(_e236));
            }
        }
    }
    let _e239 = uv_2;
    let _e242 = ((_e239 * 0.5f) + vec2(0.5f));
    let _e243 = face_1;
    return vec3<f32>(_e242.x, _e242.y, f32(_e243));
}

fn wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(skyTexture: texture_2d_array<f32>, skySampler: sampler, direction: ptr<function, vec3<f32>>, lod: ptr<function, f32>) -> vec3<f32> {
    var param_34: vec3<f32>;

    let _e151 = (*direction);
    param_34 = _e151;
    let _e152 = wired_sky_cube_uv_layer_u0028_vf3_u003b((&param_34));
    let _e153 = (*lod);
    let _e159 = textureSampleLevel(skyTexture, skySampler, vec2<f32>(_e152.x, _e152.y), i32(_e152.z), _e153);
    return _e159.xyz;
}

fn wired_ui_coverage_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> f32 {
    var d_2: f32;

    let _e149 = (*rgb)[0u];
    let _e151 = (*rgb)[1u];
    let _e154 = (*rgb)[0u];
    let _e156 = (*rgb)[1u];
    let _e159 = (*rgb)[2u];
    d_2 = (max(min(_e149, _e151), min(max(_e154, _e156), _e159)) - 0.5f);
    let _e163 = d_2;
    let _e164 = d_2;
    let _e165 = fwidth(_e164);
    return clamp(((_e163 / max(_e165, 0.0009765625f)) + 0.5f), 0f, 1f);
}

fn wiredWriteTrust_u0028_vf4_u003b(sceneColor: ptr<function, vec4<f32>>) {
    var marking: bool;
    var blended: bool;

    let _e151 = productMaterial.beamFlags[2u];
    marking = (_e151 != 0u);
    let _e155 = productMaterial.beamFlags[3u];
    blended = (_e155 != 0u);
    let _e157 = blended;
    if !(_e157) {
        let _e159 = marking;
        outCoverage = vec4<f32>(select(1f, 0f, _e159), 0f, 0f, 1f);
    } else {
        let _e162 = marking;
        if _e162 {
            let _e164 = (*sceneColor)[0u];
            let _e166 = (*sceneColor)[1u];
            let _e168 = (*sceneColor)[2u];
            let _e173 = (*sceneColor)[3u];
            outCoverage = vec4<f32>(clamp(max(_e164, max(_e166, _e168)), 0f, 1f), 0f, 0f, clamp(_e173, 0f, 1f));
        } else {
            outCoverage = vec4<f32>(0f, 0f, 0f, 0f);
        }
    }
    return;
}

fn wired_display_visibility_u0028_vf3_u003b(sceneColor_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var exposed: vec3<f32>;
    var luminance: f32;
    var curved: f32;
    var phi_611_: bool;
    var phi_618_: bool;

    let _e150 = (*sceneColor_1);
    let _e154 = productDraw.viewForward[3u];
    exposed = (max(_e150, vec3<f32>(0f, 0f, 0f)) * _e154);
    let _e156 = exposed;
    luminance = dot(_e156, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e158 = luminance;
    let _e159 = (_e158 > 0f);
    phi_611_ = _e159;
    if _e159 {
        let _e160 = luminance;
        let _e163 = productDraw.viewUp[3u];
        phi_611_ = (_e160 < _e163);
    }
    let _e166 = phi_611_;
    phi_618_ = _e166;
    if _e166 {
        let _e169 = productDraw.viewLeft[3u];
        phi_618_ = (_e169 != 1f);
    }
    let _e172 = phi_618_;
    if _e172 {
        let _e173 = luminance;
        let _e176 = productDraw.viewUp[3u];
        let _e180 = productDraw.viewLeft[3u];
        let _e184 = productDraw.viewUp[3u];
        curved = (pow((_e173 / _e176), _e180) * _e184);
        let _e186 = curved;
        let _e187 = luminance;
        let _e189 = exposed;
        exposed = (_e189 * (_e186 / _e187));
    }
    let _e191 = exposed;
    return _e191;
}

fn wired_aerial_inscatter_u0028_vf3_u003b_vf3_u003b(mediaColor: ptr<function, vec3<f32>>, viewDir_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var packedHaze: u32;
    var aerial: f32;
    var skyViewUv: vec2<f32>;
    var skyIn: vec3<f32>;
    var param_35: vec3<f32>;
    var param_36: f32;
    var skySum: vec3<f32>;
    var face_2: i32;
    var axis_2: vec3<f32>;
    var param_37: vec3<f32>;
    var param_38: f32;
    var skyMean: f32;
    var directional: vec3<f32>;
    var sunDir: vec3<f32>;
    var cosT: f32;
    var hg: f32;
    var tinted: vec3<f32>;

    let _e167 = productDraw.atmosphereFroxelGrid[3u];
    packedHaze = _e167;
    let _e168 = packedHaze;
    aerial = (f32((_e168 >> bitcast<u32>(24u))) / 255f);
    let _e173 = aerial;
    if (_e173 <= 0f) {
        let _e175 = (*mediaColor);
        return _e175;
    }
    let _e178 = productDraw.atmosphereHeightSky[2u];
    if (_e178 > 0f) {
        let _e181 = (*viewDir_1)[1u];
        let _e183 = (*viewDir_1)[0u];
        let _e189 = (*viewDir_1)[2u];
        skyViewUv = vec2<f32>(fract(((atan2(_e181, _e183) / 6.2831855f) + 0.5f)), clamp(((asin(clamp(_e189, -1f, 1f)) / 3.1415927f) + 0.5f), 0f, 1f));
        let _e196 = skyViewUv;
        let _e197 = textureSampleLevel(physicalSkyTexture, physicalSkySampler, _e196, 0f);
        skyIn = _e197.xyz;
    } else {
        let _e199 = (*viewDir_1);
        param_35 = _e199;
        param_36 = 4f;
        let _e200 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_35), (&param_36));
        skyIn = _e200;
    }
    skySum = vec3<f32>(0f, 0f, 0f);
    face_2 = 0i;
    loop {
        let _e201 = face_2;
        if (_e201 < 6i) {
            axis_2 = vec3<f32>(0f, 0f, 0f);
            let _e203 = face_2;
            let _e205 = face_2;
            axis_2[(_e203 / 2i)] = select(1f, -1f, ((_e205 & 1i) != 0i));
            let _e210 = axis_2;
            param_37 = _e210;
            param_38 = 7f;
            let _e211 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_37), (&param_38));
            let _e212 = skySum;
            skySum = (_e212 + _e211);
            continue;
        } else {
            break;
        }
        continuing {
            let _e214 = face_2;
            face_2 = (_e214 + 1i);
        }
    }
    let _e216 = skySum;
    skyMean = max(dot((_e216 / vec3(6f)), vec3<f32>(0.2126f, 0.7152f, 0.0722f)), 0.0001f);
    let _e221 = skyIn;
    let _e222 = skyMean;
    directional = (_e221 / vec3(_e222));
    let _e225 = packedHaze;
    sunDir = normalize((unpack4x8snorm(_e225).xyz + vec3<f32>(0.000001f, 0.000001f, 0.000001f)));
    let _e230 = (*viewDir_1);
    let _e231 = sunDir;
    cosT = dot(_e230, _e231);
    let _e233 = cosT;
    hg = (0.6975f / max(pow((1.3025f - (1.1f * _e233)), 1.5f), 0.0001f));
    let _e239 = (*mediaColor);
    let _e240 = directional;
    let _e242 = aerial;
    tinted = (_e239 * mix(vec3<f32>(1f, 1f, 1f), clamp(_e240, vec3<f32>(0.35f, 0.35f, 0.35f), vec3<f32>(3f, 3f, 3f)), vec3(_e242)));
    let _e246 = tinted;
    let _e247 = hg;
    let _e250 = aerial;
    return (_e246 * mix(1f, (0.75f + (0.25f * _e247)), _e250));
}

fn wired_atmosphere_sample_u0028_() -> vec4<f32> {
    var grid_1: vec3<u32>;
    var x_2: u32;
    var y_2: u32;
    var farDistance: f32;
    var viewDistance: f32;
    var slice: f32;
    var z_4: u32;
    var density: f32;
    var distanceToEye: f32;
    var heightWeight: f32;
    var transmittance: f32;
    var inscatter: vec3<f32>;
    var param_39: vec3<f32>;
    var param_40: vec3<f32>;

    let _e162 = productDraw.viewOriginDrawSpace[3u];
    if (_e162 >= 0.5f) {
        return vec4<f32>(0f, 0f, 0f, 1f);
    }
    let _e166 = productDraw.atmosphereFroxelGrid[2u];
    if (_e166 > 0u) {
        let _e169 = productDraw.atmosphereFroxelGrid;
        grid_1 = _e169.xyz;
        let _e172 = gl_FragCoord_1[0u];
        let _e176 = grid_1[0u];
        x_2 = min((u32(_e172) / 16u), (_e176 - 1u));
        let _e180 = gl_FragCoord_1[1u];
        let _e184 = grid_1[1u];
        y_2 = min((u32(_e180) / 16u), (_e184 - 1u));
        let _e189 = productDraw.atmosphereColorVisibility[3u];
        farDistance = max(_e189, 4.01f);
        let _e191 = worldPosition_1;
        let _e193 = productDraw.atmosphereEyeDensity;
        let _e197 = productDraw.viewForward;
        viewDistance = dot((_e191 - _e193.xyz), _e197.xyz);
        let _e200 = viewDistance;
        let _e204 = farDistance;
        slice = clamp((log((max(_e200, 4f) / 4f)) / log((_e204 / 4f))), 0f, 0.9999f);
        let _e209 = slice;
        let _e211 = grid_1[2u];
        let _e216 = grid_1[2u];
        z_4 = min(u32((_e209 * f32(_e211))), (_e216 - 1u));
        let _e221 = productDraw.atmosphereFroxelGrid[3u];
        let _e222 = z_4;
        let _e224 = grid_1[1u];
        let _e226 = y_2;
        let _e229 = grid_1[0u];
        let _e232 = x_2;
        let _e236 = atmosphereFroxels.values[((_e221 + (((_e222 * _e224) + _e226) * _e229)) + _e232)];
        return _e236;
    }
    let _e239 = productDraw.atmosphereEyeDensity[3u];
    density = _e239;
    let _e242 = productDraw.atmosphereColorVisibility[3u];
    if (_e242 > 0f) {
        let _e244 = density;
        let _e247 = productDraw.atmosphereColorVisibility[3u];
        density = max(_e244, (3.912023f / _e247));
    }
    let _e250 = density;
    if (_e250 <= 0f) {
        return vec4<f32>(0f, 0f, 0f, 1f);
    }
    let _e252 = worldPosition_1;
    let _e254 = productDraw.atmosphereEyeDensity;
    distanceToEye = length((_e252 - _e254.xyz));
    let _e260 = productDraw.atmosphereHeightSky[1u];
    let _e263 = worldPosition_1[2u];
    let _e266 = productDraw.atmosphereHeightSky[0u];
    heightWeight = exp((-(_e260) * max((_e263 - _e266), 0f)));
    let _e271 = density;
    let _e273 = heightWeight;
    let _e275 = distanceToEye;
    transmittance = clamp(exp(((-(_e271) * _e273) * _e275)), 0f, 1f);
    let _e279 = worldPosition_1;
    let _e281 = productDraw.atmosphereEyeDensity;
    let _e286 = productDraw.atmosphereColorVisibility;
    param_39 = _e286.xyz;
    param_40 = normalize((_e279 - _e281.xyz));
    let _e288 = wired_aerial_inscatter_u0028_vf3_u003b_vf3_u003b((&param_39), (&param_40));
    inscatter = _e288;
    let _e289 = inscatter;
    let _e290 = transmittance;
    let _e292 = (_e289 * (1f - _e290));
    let _e293 = transmittance;
    return vec4<f32>(_e292.x, _e292.y, _e292.z, _e293);
}

fn main_1() {
    var base_2: vec4<f32>;
    var layer: vec3<f32>;
    var param_41: vec3<f32>;
    var param_42: vec4<f32>;
    var param_43: vec3<f32>;
    var linearColor: vec3<f32>;
    var param_44: vec4<f32>;
    var direction_1: vec3<f32>;
    var current: vec3<f32>;
    var param_45: vec3<f32>;
    var param_46: f32;
    var previous: vec3<f32>;
    var param_47: vec3<f32>;
    var param_48: f32;
    var direction_2: vec3<f32>;
    var physicalUv: vec2<f32>;
    var physical_1: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: f32;
    var param_52: vec3<f32>;
    var param_53: vec4<f32>;
    var param_54: vec3<f32>;
    var param_55: vec4<f32>;
    var alphaMode: i32;
    var iqmFlags: u32;
    var tint_1: vec3<f32>;
    var param_56: vec4<f32>;
    var param_57: vec3<f32>;
    var localSh: vec3<f32>;
    var address: vec3<f32>;
    var radiance_2: vec3<f32>;
    var encodedDirection_1: vec2<f32>;
    var lighting: vec3<f32>;
    var param_58: vec3<f32>;
    var param_59: vec2<f32>;
    var param_60: vec3<f32>;
    var boosted: vec3<f32>;
    var param_61: vec3<f32>;
    var peak: f32;
    var local_5: vec3<f32>;
    var modulation: vec3<f32>;
    var local_6: vec3<f32>;
    var param_62: vec3<f32>;
    var lit_1: vec3<f32>;
    var surfaceNormal: vec3<f32>;
    var orm_3: vec3<f32>;
    var du_1: vec2<f32>;
    var dv_1: vec2<f32>;
    var scale_1: vec2<f32>;
    var uv_3: vec2<f32>;
    var mapped_1: vec3<f32>;
    var param_63: vec3<f32>;
    var param_64: vec3<f32>;
    var param_65: vec3<f32>;
    var param_66: vec3<f32>;
    var param_67: vec2<f32>;
    var param_68: vec2<f32>;
    var param_69: vec3<f32>;
    var param_70: u32;
    var param_71: vec3<f32>;
    var param_72: vec3<f32>;
    var param_73: vec3<f32>;
    var param_74: vec3<f32>;
    var param_75: vec3<f32>;
    var param_76: vec3<f32>;
    var param_77: vec3<f32>;
    var metallic: f32;
    var roughness: f32;
    var occlusion: f32;
    var environmentBlend: f32;
    var normal_2: vec3<f32>;
    var viewDirection: vec3<f32>;
    var reflected: vec3<f32>;
    var currentSpecular: vec3<f32>;
    var param_78: vec3<f32>;
    var param_79: f32;
    var previousSpecular: vec3<f32>;
    var param_80: vec3<f32>;
    var param_81: f32;
    var f0_2: vec3<f32>;
    var nDotV: f32;
    var fresnel: vec3<f32>;
    var specularIbl: vec3<f32>;
    var param_82: i32;
    var c_2: i32;
    var p: vec3<f32>;
    var texel_1: vec2<f32>;
    var xy: vec2<u32>;
    var tile: u32;
    var world_2: f32;
    var bias_3: f32;
    var q: vec2<u32>;
    var f_1: vec2<f32>;
    var i_1: u32;
    var opaque_1: f32;
    var param_83: f32;
    var param_84: f32;
    var param_85: f32;
    var param_86: f32;
    var param_87: f32;
    var param_88: f32;
    var param_89: f32;
    var param_90: f32;
    var param_91: f32;
    var shell_2: f32;
    var param_92: f32;
    var param_93: f32;
    var param_94: f32;
    var param_95: f32;
    var param_96: f32;
    var param_97: f32;
    var param_98: f32;
    var param_99: f32;
    var param_100: f32;
    var param_101: f32;
    var param_102: f32;
    var param_103: f32;
    var param_104: f32;
    var param_105: f32;
    var param_106: f32;
    var param_107: f32;
    var param_108: f32;
    var param_109: f32;
    var gi: vec4<f32>;
    var i_2: i32;
    var anchor_1: vec4<f32>;
    var param_110: vec4<f32>;
    var param_111: vec3<f32>;
    var param_112: vec3<f32>;
    var param_113: vec3<f32>;
    var param_114: vec3<f32>;
    var local_7: f32;
    var viewDir_2: vec3<f32>;
    var n_4: vec3<f32>;
    var i_3: i32;
    var source_1: vec4<f32>;
    var transmission: f32;
    var endpoint_1: vec4<f32>;
    var edge_2: f32;
    var q_1: vec4<f32>;
    var param_115: vec3<f32>;
    var param_116: f32;
    var param_117: f32;
    var base_3: vec2<f32>;
    var weight_1: vec2<f32>;
    var bit: u32;
    var i0_: u32;
    var posed: u32;
    var stride_1: u32;
    var depths_1: vec4<f32>;
    var param_118: u32;
    var param_119: u32;
    var param_120: u32;
    var param_121: u32;
    var solid_1: f32;
    var param_122: vec4<f32>;
    var param_123: vec2<f32>;
    var param_124: f32;
    var shell_3: f32;
    var param_125: u32;
    var param_126: u32;
    var param_127: vec4<f32>;
    var param_128: vec2<f32>;
    var param_129: f32;
    var param_130: f32;
    var param_131: f32;
    var param_132: vec4<f32>;
    var param_133: vec4<f32>;
    var param_134: vec4<f32>;
    var param_135: vec3<f32>;
    var param_136: vec3<f32>;
    var param_137: vec3<f32>;
    var param_138: vec3<f32>;
    var param_139: vec3<f32>;
    var media: vec4<f32>;
    var local_8: vec3<f32>;
    var param_140: vec3<f32>;
    var local_9: f32;
    var param_141: vec4<f32>;
    var phi_2073_: bool;
    var phi_2114_: bool;
    var phi_2174_: bool;
    var phi_2236_: bool;
    var phi_2343_: bool;
    var phi_2405_: bool;
    var phi_2644_: bool;
    var phi_2650_: bool;
    var phi_2687_: bool;
    var phi_2694_: bool;
    var phi_2993_: bool;

    let _e326 = texCoord_1;
    let _e327 = textureSample(baseTexture, baseSampler, _e326);
    base_2 = _e327;
    let _e330 = productDraw.emissiveRadiance[3u];
    if (_e330 == -2f) {
        let _e332 = base_2;
        let _e335 = productMaterial.baseColor;
        let _e338 = wired_atmosphere_sample_u0028_();
        layer = ((_e332.xyz * _e335.xyz) * _e338.w);
        let _e341 = layer;
        param_41 = _e341;
        let _e342 = wired_display_visibility_u0028_vf3_u003b((&param_41));
        let _e344 = base_2[3u];
        outColor = vec4<f32>(_e342.x, _e342.y, _e342.z, _e344);
        let _e349 = outColor;
        param_42 = _e349;
        wiredWriteTrust_u0028_vf4_u003b((&param_42));
        return;
    }
    let _e352 = productMaterial.beamFlags[1u];
    if (_e352 != 0u) {
        let _e354 = base_2;
        param_43 = _e354.xyz;
        let _e356 = wired_ui_coverage_u0028_vf3_u003b((&param_43));
        base_2 = vec4<f32>(1f, 1f, 1f, _e356);
    }
    let _e360 = productMaterial.beamFlags[0u];
    if (_e360 != 0u) {
        let _e362 = color_1;
        let _e369 = color_1;
        let _e373 = color_1;
        linearColor = select(pow(((_e362.xyz + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e369.xyz / vec3(12.92f)), (_e373.xyz <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
        let _e377 = base_2;
        let _e379 = linearColor;
        let _e381 = wired_atmosphere_sample_u0028_();
        let _e383 = ((_e377.xyz * _e379) * _e381.w);
        let _e385 = base_2[3u];
        let _e387 = color_1[3u];
        outColor = vec4<f32>(_e383.x, _e383.y, _e383.z, (_e385 * _e387));
        let _e393 = outColor;
        param_44 = _e393;
        wiredWriteTrust_u0028_vf4_u003b((&param_44));
        return;
    }
    let _e396 = productDraw.atmosphereHeightSky[3u];
    let _e397 = (_e396 > 0.5f);
    phi_2073_ = _e397;
    if _e397 {
        let _e400 = productDraw.emissiveRadiance[3u];
        phi_2073_ = (_e400 >= 0f);
    }
    let _e403 = phi_2073_;
    if _e403 {
        let _e404 = worldPosition_1;
        let _e406 = productDraw.atmosphereEyeDensity;
        direction_1 = normalize((_e404 - _e406.xyz));
        let _e410 = direction_1;
        param_45 = _e410;
        param_46 = 0f;
        let _e411 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_45), (&param_46));
        current = _e411;
        let _e412 = direction_1;
        param_47 = _e412;
        param_48 = 0f;
        let _e413 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_47), (&param_48));
        previous = _e413;
        let _e414 = previous;
        let _e415 = current;
        let _e418 = productDraw.emissiveRadiance[3u];
        let _e421 = mix(_e414, _e415, vec3(clamp(_e418, 0f, 1f)));
        base_2 = vec4<f32>(_e421.x, _e421.y, _e421.z, 1f);
    }
    let _e428 = productDraw.atmosphereHeightSky[3u];
    let _e429 = (_e428 > 0.5f);
    phi_2114_ = _e429;
    if _e429 {
        let _e432 = productDraw.atmosphereHeightSky[2u];
        phi_2114_ = (_e432 > 0f);
    }
    let _e435 = phi_2114_;
    if _e435 {
        let _e436 = worldPosition_1;
        let _e438 = productDraw.atmosphereEyeDensity;
        direction_2 = normalize((_e436 - _e438.xyz));
        let _e443 = direction_2[1u];
        let _e445 = direction_2[0u];
        let _e450 = direction_2[2u];
        physicalUv = vec2<f32>(((atan2(_e443, _e445) / 6.2831855f) + 0.5f), ((asin(clamp(_e450, -1f, 1f)) / 3.1415927f) + 0.5f));
        let _e456 = physicalUv;
        let _e457 = textureSample(physicalSkyTexture, physicalSkySampler, _e456);
        physical_1 = _e457.xyz;
        let _e461 = productDraw.atmosphereHeightSky[2u];
        let _e463 = base_2;
        param_49 = _e463.xyz;
        let _e465 = physical_1;
        param_50 = _e465;
        param_51 = clamp(_e461, 0f, 1f);
        let _e466 = wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_49), (&param_50), (&param_51));
        param_52 = _e466;
        let _e467 = wired_display_visibility_u0028_vf3_u003b((&param_52));
        outColor = vec4<f32>(_e467.x, _e467.y, _e467.z, 1f);
        let _e472 = outColor;
        param_53 = _e472;
        wiredWriteTrust_u0028_vf4_u003b((&param_53));
        return;
    }
    let _e475 = productDraw.atmosphereHeightSky[3u];
    let _e476 = (_e475 > 0.5f);
    phi_2174_ = _e476;
    if _e476 {
        let _e479 = productDraw.emissiveRadiance[3u];
        phi_2174_ = (_e479 >= 0f);
    }
    let _e482 = phi_2174_;
    if _e482 {
        let _e483 = base_2;
        param_54 = _e483.xyz;
        let _e485 = wired_display_visibility_u0028_vf3_u003b((&param_54));
        outColor = vec4<f32>(_e485.x, _e485.y, _e485.z, 1f);
        let _e490 = outColor;
        param_55 = _e490;
        wiredWriteTrust_u0028_vf4_u003b((&param_55));
        return;
    }
    let _e493 = productDraw.viewportAlpha[2u];
    alphaMode = i32((_e493 + 0.5f));
    let _e499 = productDraw.localSh[0i][3u];
    iqmFlags = u32(_e499);
    let _e501 = iqmFlags;
    if ((_e501 & 65536u) != 0u) {
        let _e507 = productDraw.localSh[1i][3u];
        let _e511 = productDraw.localSh[2i][3u];
        let _e515 = productDraw.localSh[3i][3u];
        tint_1 = vec3<f32>(_e507, _e511, _e515);
        let _e517 = base_2;
        param_56 = _e517;
        let _e518 = tint_1;
        param_57 = _e518;
        let _e519 = wired_iqm_paint_u0028_vf4_u003b_vf3_u003b((&param_56), (&param_57));
        base_2 = vec4<f32>(_e519.x, _e519.y, _e519.z, 1f);
    } else {
        let _e525 = productMaterial.baseColor;
        let _e526 = base_2;
        base_2 = (_e526 * _e525);
    }
    let _e528 = alphaMode;
    let _e529 = (_e528 == 1i);
    phi_2236_ = _e529;
    if _e529 {
        let _e531 = base_2[3u];
        let _e534 = productDraw.viewportAlpha[3u];
        phi_2236_ = (_e531 < _e534);
    }
    let _e537 = phi_2236_;
    if _e537 {
        discard;
    }
    let _e540 = productDraw.localSh[0i];
    let _e544 = productDraw.localSh[1i];
    let _e547 = worldNormal_1[0u];
    let _e552 = productDraw.localSh[2i];
    let _e555 = worldNormal_1[1u];
    let _e560 = productDraw.localSh[3i];
    let _e563 = worldNormal_1[2u];
    localSh = max((((_e540.xyz + (_e544.xyz * _e547)) + (_e552.xyz * _e555)) + (_e560.xyz * _e563)), vec3<f32>(0f, 0f, 0f));
    let _e569 = productDraw.staticLighting[0u];
    if (_e569 == 2u) {
        let _e571 = lightmapCoord_1;
        let _e574 = productDraw.staticLighting[1u];
        address = vec3<f32>(_e571.x, _e571.y, f32(_e574));
        let _e579 = address;
        let _e585 = textureSample(staticRadianceTexture, staticRadianceSampler, vec2<f32>(_e579.x, _e579.y), i32(_e579.z));
        radiance_2 = _e585.xyz;
        let _e587 = address;
        let _e593 = textureSample(staticDirectionTexture, staticDirectionSampler, vec2<f32>(_e587.x, _e587.y), i32(_e587.z));
        encodedDirection_1 = _e593.xy;
        let _e597 = productDraw.staticLighting[2u];
        if (_e597 == 2u) {
            let _e599 = encodedDirection_1;
            encodedDirection_1 = ((_e599 * 0.5f) + vec2(0.5f));
        }
        let _e603 = radiance_2;
        param_58 = _e603;
        let _e604 = encodedDirection_1;
        param_59 = _e604;
        let _e605 = worldNormal_1;
        param_60 = _e605;
        let _e606 = wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b((&param_58), (&param_59), (&param_60));
        lighting = _e606;
        let _e609 = productDraw.staticLighting[3u];
        if (_e609 != 0u) {
            let _e611 = address;
            let _e617 = textureSample(staticVisibilityTexture, staticVisibilitySampler, vec2<f32>(_e611.x, _e611.y), i32(_e611.z));
            let _e619 = lighting;
            lighting = (_e619 * _e617.x);
        }
    } else {
        let _e623 = productDraw.staticLighting[0u];
        let _e624 = (_e623 == 1u);
        phi_2343_ = _e624;
        if !(_e624) {
            let _e628 = productDraw.projectionLightmap[3u];
            phi_2343_ = (_e628 >= 0.5f);
        }
        let _e631 = phi_2343_;
        if _e631 {
            let _e632 = lightmapCoord_1;
            let _e633 = textureSample(lightmapTexture, lightmapSampler, _e632);
            param_61 = _e633.xyz;
            let _e635 = wired_iqm_linear_u0028_vf3_u003b((&param_61));
            let _e638 = productDraw.projectionLightmap[3u];
            boosted = (_e635 * max(_e638, 1f));
            let _e642 = boosted[0u];
            let _e644 = boosted[1u];
            let _e646 = boosted[2u];
            peak = max(_e642, max(_e644, _e646));
            let _e649 = peak;
            if (_e649 > 1f) {
                let _e651 = boosted;
                let _e652 = peak;
                local_5 = (_e651 / vec3(_e652));
            } else {
                let _e655 = boosted;
                local_5 = _e655;
            }
            let _e656 = local_5;
            lighting = _e656;
        } else {
            let _e660 = productDraw.localSh[0i][3u];
            let _e662 = localSh;
            lighting = select(vec3<f32>(1f, 1f, 1f), _e662, vec3((_e660 >= 0.5f)));
        }
    }
    let _e665 = color_1;
    modulation = _e665.xyz;
    let _e669 = productDraw.emissiveRadiance[3u];
    if (_e669 < 0f) {
        let _e673 = productDraw.staticLighting[0u];
        let _e674 = (_e673 == 0u);
        phi_2405_ = _e674;
        if _e674 {
            let _e677 = productDraw.projectionLightmap[3u];
            phi_2405_ = (_e677 < 0.5f);
        }
        let _e680 = phi_2405_;
        if _e680 {
            let _e681 = color_1;
            param_62 = _e681.xyz;
            let _e683 = wired_iqm_linear_u0028_vf3_u003b((&param_62));
            local_6 = _e683;
        } else {
            local_6 = vec3<f32>(1f, 1f, 1f);
        }
        let _e684 = local_6;
        modulation = _e684;
    }
    let _e685 = base_2;
    let _e687 = lighting;
    let _e689 = modulation;
    let _e691 = base_2;
    let _e694 = productDraw.emissiveRadiance;
    lit_1 = (((_e685.xyz * _e687) * _e689) + (_e691.xyz * _e694.xyz));
    let _e698 = worldNormal_1;
    surfaceNormal = normalize(_e698);
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    let _e700 = iqmFlags;
    if ((_e700 & 262144u) != 0u) {
        let _e703 = iqmFlags;
        if ((_e703 & 131072u) != 0u) {
            let _e706 = texCoord_1;
            let _e707 = dpdx(_e706);
            du_1 = _e707;
            let _e708 = texCoord_1;
            let _e709 = dpdy(_e708);
            dv_1 = _e709;
            scale_1 = vec2<f32>(0.5f, 1f);
            let _e710 = texCoord_1;
            let _e712 = scale_1;
            uv_3 = (fract(_e710) * _e712);
            let _e714 = uv_3;
            let _e715 = du_1;
            let _e716 = scale_1;
            let _e718 = dv_1;
            let _e719 = scale_1;
            let _e721 = textureSampleGrad(lightmapTexture, lightmapSampler, _e714, (_e715 * _e716), (_e718 * _e719));
            mapped_1 = ((_e721.xyz * 2f) - vec3(1f));
            let _e726 = uv_3;
            let _e728 = du_1;
            let _e729 = scale_1;
            let _e731 = dv_1;
            let _e732 = scale_1;
            let _e734 = textureSampleGrad(lightmapTexture, lightmapSampler, (_e726 + vec2<f32>(0.5f, 0f)), (_e728 * _e729), (_e731 * _e732));
            orm_3 = _e734.xyz;
            let _e736 = worldPosition_1;
            let _e737 = dpdx(_e736);
            let _e738 = worldPosition_1;
            let _e739 = dpdy(_e738);
            let _e740 = surfaceNormal;
            param_63 = _e740;
            let _e741 = mapped_1;
            param_64 = _e741;
            param_65 = _e737;
            param_66 = _e739;
            let _e742 = du_1;
            param_67 = _e742;
            let _e743 = dv_1;
            param_68 = _e743;
            let _e744 = wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b((&param_63), (&param_64), (&param_65), (&param_66), (&param_67), (&param_68));
            surfaceNormal = _e744;
        }
        let _e746 = productDraw.viewOriginDrawSpace;
        let _e748 = worldPosition_1;
        let _e751 = base_2;
        param_69 = _e751.xyz;
        let _e753 = iqmFlags;
        param_70 = _e753;
        let _e754 = surfaceNormal;
        param_71 = _e754;
        param_72 = normalize((_e746.xyz - _e748));
        let _e755 = orm_3;
        param_73 = _e755;
        let _e758 = productDraw.localSh[0i];
        param_74 = _e758.xyz;
        let _e762 = productDraw.localSh[1i];
        param_75 = _e762.xyz;
        let _e766 = productDraw.localSh[2i];
        param_76 = _e766.xyz;
        let _e770 = productDraw.localSh[3i];
        param_77 = _e770.xyz;
        let _e772 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_69), (&param_70), (&param_71), (&param_72), (&param_73), (&param_74), (&param_75), (&param_76), (&param_77));
        lit_1 = _e772;
    }
    let _e775 = productMaterial.factors[0u];
    if (_e775 >= 0f) {
        let _e779 = productMaterial.factors[0u];
        metallic = clamp(_e779, 0f, 1f);
        let _e783 = productMaterial.factors[1u];
        roughness = clamp(_e783, 0f, 1f);
        let _e787 = productMaterial.factors[2u];
        occlusion = clamp(_e787, 0f, 1f);
        let _e791 = productMaterial.factors[3u];
        environmentBlend = clamp(_e791, 0f, 1f);
        let _e793 = worldNormal_1;
        normal_2 = normalize(_e793);
        let _e796 = productDraw.atmosphereEyeDensity;
        let _e798 = worldPosition_1;
        viewDirection = normalize((_e796.xyz - _e798));
        let _e801 = viewDirection;
        let _e803 = normal_2;
        reflected = reflect(-(_e801), _e803);
        let _e805 = roughness;
        let _e806 = textureNumLevels(currentSkyRadianceTexture);
        let _e811 = reflected;
        param_78 = _e811;
        param_79 = (_e805 * f32((i32(_e806) - 1i)));
        let _e812 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_78), (&param_79));
        currentSpecular = _e812;
        let _e813 = roughness;
        let _e814 = textureNumLevels(previousSkyRadianceTexture);
        let _e819 = reflected;
        param_80 = _e819;
        param_81 = (_e813 * f32((i32(_e814) - 1i)));
        let _e820 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_80), (&param_81));
        previousSpecular = _e820;
        let _e821 = base_2;
        let _e823 = metallic;
        f0_2 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e821.xyz, vec3(_e823));
        let _e826 = normal_2;
        let _e827 = viewDirection;
        nDotV = max(dot(_e826, _e827), 0f);
        let _e830 = f0_2;
        let _e831 = f0_2;
        let _e834 = nDotV;
        fresnel = (_e830 + ((vec3(1f) - _e831) * pow((1f - _e834), 5f)));
        let _e839 = previousSpecular;
        let _e840 = currentSpecular;
        let _e841 = environmentBlend;
        let _e844 = fresnel;
        specularIbl = (mix(_e839, _e840, vec3(_e841)) * _e844);
        let _e846 = specularIbl;
        let _e847 = occlusion;
        let _e849 = lit_1;
        lit_1 = (_e849 + (_e846 * _e847));
    }
    let _e853 = productDraw.viewOriginDrawSpace[3u];
    let _e854 = (_e853 < 0.5f);
    phi_2644_ = _e854;
    if _e854 {
        let _e857 = productDraw.staticLighting[0u];
        param_82 = bitcast<i32>(_e857);
        let _e859 = wired_csm_receiver_u0028_i1_u003b((&param_82));
        phi_2644_ = _e859;
    }
    let _e861 = phi_2644_;
    phi_2650_ = _e861;
    if _e861 {
        let _e864 = pointDepth.config[2u];
        phi_2650_ = (_e864 > 0f);
    }
    let _e867 = phi_2650_;
    if _e867 {
        c_2 = 0i;
        loop {
            let _e868 = c_2;
            if (_e868 < 3i) {
                let _e870 = c_2;
                let _e873 = pointDepth.cascade[_e870];
                let _e874 = worldPosition_1;
                p = (_e873 * vec4<f32>(_e874.x, _e874.y, _e874.z, 1f)).xyz;
                let _e882 = p[0u];
                let _e885 = p[1u];
                let _e888 = (max(abs(_e882), abs(_e885)) >= 0.99f);
                phi_2687_ = _e888;
                if !(_e888) {
                    let _e891 = p[2u];
                    phi_2687_ = (_e891 <= 0f);
                }
                let _e894 = phi_2687_;
                phi_2694_ = _e894;
                if !(_e894) {
                    let _e897 = p[2u];
                    phi_2694_ = (_e897 >= 1f);
                }
                let _e900 = phi_2694_;
                if _e900 {
                    continue;
                }
                let _e902 = p[0u];
                let _e904 = p[1u];
                texel_1 = ((vec2<f32>(_e902, -(_e904)) + vec2(1f)) * 256f);
                let _e910 = texel_1;
                xy = vec2<u32>(_e910);
                let _e912 = c_2;
                tile = (1179648u + (bitcast<u32>(_e912) * 262144u));
                let _e916 = tile;
                let _e918 = xy[1u];
                let _e922 = xy[0u];
                let _e926 = pointDepth.data[((_e916 + (_e918 * 512u)) + _e922)];
                world_2 = _e926;
                let _e927 = c_2;
                let _e928 = c_2;
                bias_3 = ((1.5f + (f32((_e927 * _e928)) * 2f)) / 8192f);
                let _e936 = pointDepth.config[1u];
                if (_e936 > 0f) {
                    let _e938 = texel_1;
                    q = vec2<u32>((_e938 - vec2(0.5f)));
                    let _e942 = texel_1;
                    f_1 = fract((_e942 - vec2(0.5f)));
                    let _e946 = tile;
                    let _e949 = q[1u];
                    let _e953 = q[0u];
                    i_1 = (((_e946 + 786432u) + (_e949 * 512u)) + _e953);
                    let _e955 = i_1;
                    let _e956 = i_1;
                    let _e958 = i_1;
                    let _e960 = i_1;
                    let _e963 = world_2;
                    param_83 = _e963;
                    let _e966 = pointDepth.data[_e955];
                    param_84 = _e966;
                    let _e969 = pointDepth.data[(_e956 + 1u)];
                    param_85 = _e969;
                    let _e972 = pointDepth.data[(_e958 + 512u)];
                    param_86 = _e972;
                    let _e975 = pointDepth.data[((_e960 + 512u) + 1u)];
                    param_87 = _e975;
                    let _e977 = f_1[0u];
                    param_88 = _e977;
                    let _e979 = f_1[1u];
                    param_89 = _e979;
                    let _e981 = p[2u];
                    param_90 = _e981;
                    let _e982 = bias_3;
                    param_91 = _e982;
                    let _e983 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_83), (&param_84), (&param_85), (&param_86), (&param_87), (&param_88), (&param_89), (&param_90), (&param_91));
                    opaque_1 = _e983;
                    let _e986 = pointDepth.config[3u];
                    if (_e986 > 0f) {
                        let _e988 = i_1;
                        i_1 = (_e988 + 786432u);
                        let _e990 = i_1;
                        let _e991 = i_1;
                        let _e993 = i_1;
                        let _e995 = i_1;
                        let _e998 = world_2;
                        param_92 = _e998;
                        let _e1001 = pointDepth.data[_e990];
                        param_93 = _e1001;
                        let _e1004 = pointDepth.data[(_e991 + 1u)];
                        param_94 = _e1004;
                        let _e1007 = pointDepth.data[(_e993 + 512u)];
                        param_95 = _e1007;
                        let _e1010 = pointDepth.data[((_e995 + 512u) + 1u)];
                        param_96 = _e1010;
                        let _e1012 = f_1[0u];
                        param_97 = _e1012;
                        let _e1014 = f_1[1u];
                        param_98 = _e1014;
                        let _e1016 = p[2u];
                        param_99 = _e1016;
                        let _e1017 = bias_3;
                        param_100 = _e1017;
                        let _e1018 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_92), (&param_93), (&param_94), (&param_95), (&param_96), (&param_97), (&param_98), (&param_99), (&param_100));
                        shell_2 = _e1018;
                        let _e1019 = opaque_1;
                        param_101 = _e1019;
                        let _e1020 = shell_2;
                        param_102 = _e1020;
                        let _e1021 = world_2;
                        param_103 = _e1021;
                        let _e1023 = p[2u];
                        param_104 = _e1023;
                        let _e1024 = bias_3;
                        param_105 = _e1024;
                        let _e1025 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_101), (&param_102), (&param_103), (&param_104), (&param_105));
                        opaque_1 = _e1025;
                    }
                    let _e1026 = opaque_1;
                    let _e1027 = lit_1;
                    lit_1 = (_e1027 * _e1026);
                } else {
                    let _e1029 = world_2;
                    param_106 = _e1029;
                    param_107 = 1f;
                    let _e1031 = p[2u];
                    param_108 = _e1031;
                    let _e1032 = bias_3;
                    param_109 = _e1032;
                    let _e1033 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_106), (&param_107), (&param_108), (&param_109));
                    let _e1034 = lit_1;
                    lit_1 = (_e1034 * _e1033);
                }
                break;
            } else {
                break;
            }
            continuing {
                let _e1036 = c_2;
                c_2 = (_e1036 + 1i);
            }
        }
    }
    let _e1041 = productMaterial.modelGi[0i][3u];
    if (_e1041 > 0f) {
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_2 = 0i;
        loop {
            let _e1043 = i_2;
            if (_e1043 < 12i) {
                let _e1045 = i_2;
                let _e1048 = productMaterial.modelGi[_e1045];
                anchor_1 = _e1048;
                let _e1050 = anchor_1[3u];
                if (_e1050 <= 0f) {
                    break;
                }
                let _e1052 = i_2;
                let _e1054 = i_2;
                let _e1056 = anchor_1;
                param_110 = _e1056;
                let _e1059 = productMaterial.modelGi[(_e1052 + 1i)];
                param_111 = _e1059.xyz;
                let _e1063 = productMaterial.modelGi[(_e1054 + 2i)];
                param_112 = _e1063.xyz;
                let _e1065 = worldPosition_1;
                param_113 = _e1065;
                let _e1066 = surfaceNormal;
                param_114 = _e1066;
                let _e1067 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_110), (&param_111), (&param_112), (&param_113), (&param_114));
                let _e1068 = gi;
                gi = (_e1068 + _e1067);
                continue;
            } else {
                break;
            }
            continuing {
                let _e1070 = i_2;
                i_2 = (_e1070 + 3i);
            }
        }
        let _e1072 = base_2;
        let _e1074 = gi;
        let _e1078 = gi[3u];
        let _e1083 = orm_3[0u];
        if (_e1083 < 0f) {
            local_7 = 1f;
        } else {
            let _e1086 = orm_3[0u];
            let _e1088 = orm_3[2u];
            local_7 = (_e1086 * (1f - _e1088));
        }
        let _e1091 = local_7;
        let _e1093 = lit_1;
        lit_1 = (_e1093 + (((_e1072.xyz * _e1074.xyz) / vec3(max(1f, _e1078))) * _e1091));
    }
    let _e1098 = productMaterial.directLights[0i][3u];
    if (_e1098 > 0f) {
        let _e1101 = productDraw.viewOriginDrawSpace;
        let _e1103 = worldPosition_1;
        viewDir_2 = normalize((_e1101.xyz - _e1103));
        let _e1106 = surfaceNormal;
        n_4 = _e1106;
        i_3 = 0i;
        loop {
            let _e1107 = i_3;
            if (_e1107 < 12i) {
                let _e1109 = i_3;
                let _e1112 = productMaterial.directLights[_e1109];
                source_1 = _e1112;
                let _e1114 = source_1[3u];
                if (_e1114 <= 0f) {
                    break;
                }
                transmission = 1f;
                let _e1116 = i_3;
                let _e1120 = productMaterial.directLights[(_e1116 + 2i)];
                endpoint_1 = _e1120;
                let _e1122 = endpoint_1[3u];
                let _e1123 = (_e1122 == 0f);
                phi_2993_ = _e1123;
                if _e1123 {
                    let _e1125 = endpoint_1[0u];
                    phi_2993_ = (_e1125 > 0f);
                }
                let _e1128 = phi_2993_;
                if _e1128 {
                    let _e1131 = pointDepth.config[0u];
                    edge_2 = _e1131;
                    let _e1132 = worldPosition_1;
                    let _e1133 = source_1;
                    let _e1137 = endpoint_1[0u];
                    param_115 = (_e1132 - _e1133.xyz);
                    param_116 = (_e1137 - 1f);
                    let _e1139 = edge_2;
                    param_117 = _e1139;
                    let _e1140 = wired_shadow_texel_u0028_vf3_u003b_f1_u003b_f1_u003b((&param_115), (&param_116), (&param_117));
                    q_1 = _e1140;
                    let _e1141 = q_1;
                    let _e1146 = edge_2;
                    base_3 = min(floor((_e1141.xy - vec2(0.5f))), vec2((_e1146 - 2f)));
                    let _e1150 = q_1;
                    let _e1154 = base_3;
                    weight_1 = ((_e1150.xy - vec2(0.5f)) - _e1154);
                    let _e1157 = q_1[2u];
                    bit = (1u << bitcast<u32>(u32(_e1157)));
                    let _e1162 = q_1[2u];
                    let _e1166 = base_3[1u];
                    let _e1167 = edge_2;
                    let _e1170 = base_3[0u];
                    i0_ = ((u32(_e1162) * 16384u) + u32(((_e1166 * _e1167) + _e1170)));
                    let _e1174 = i0_;
                    let _e1177 = q_1[2u];
                    posed = ((_e1174 + 393216u) + (u32(_e1177) * 16384u));
                    let _e1181 = edge_2;
                    stride_1 = u32(_e1181);
                    let _e1183 = i0_;
                    param_118 = _e1183;
                    let _e1184 = stride_1;
                    param_119 = _e1184;
                    let _e1185 = pointTaps_u0028_u1_u003b_u1_u003b((&param_118), (&param_119));
                    depths_1 = _e1185;
                    let _e1188 = pointDepth.config[1u];
                    let _e1192 = bit;
                    if ((u32(max((_e1188 - 1f), 0f)) & _e1192) != 0u) {
                        let _e1195 = depths_1;
                        let _e1196 = posed;
                        param_120 = _e1196;
                        let _e1197 = stride_1;
                        param_121 = _e1197;
                        let _e1198 = pointTaps_u0028_u1_u003b_u1_u003b((&param_120), (&param_121));
                        depths_1 = min(_e1195, _e1198);
                    }
                    let _e1200 = depths_1;
                    param_122 = _e1200;
                    let _e1201 = weight_1;
                    param_123 = _e1201;
                    let _e1203 = q_1[3u];
                    param_124 = _e1203;
                    let _e1204 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_122), (&param_123), (&param_124));
                    solid_1 = _e1204;
                    shell_3 = 1f;
                    let _e1207 = pointDepth.config[3u];
                    let _e1211 = bit;
                    if ((u32(max((_e1207 - 1f), 0f)) & _e1211) != 0u) {
                        let _e1214 = posed;
                        let _e1215 = stride_1;
                        let _e1216 = stride_1;
                        param_125 = (_e1214 + (_e1215 * _e1216));
                        let _e1219 = stride_1;
                        param_126 = _e1219;
                        let _e1220 = pointTaps_u0028_u1_u003b_u1_u003b((&param_125), (&param_126));
                        param_127 = _e1220;
                        let _e1221 = weight_1;
                        param_128 = _e1221;
                        let _e1223 = q_1[3u];
                        param_129 = _e1223;
                        let _e1224 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_127), (&param_128), (&param_129));
                        shell_3 = _e1224;
                    }
                    let _e1225 = solid_1;
                    param_130 = _e1225;
                    let _e1226 = shell_3;
                    param_131 = _e1226;
                    let _e1227 = wired_point_transmission_u0028_f1_u003b_f1_u003b((&param_130), (&param_131));
                    transmission = _e1227;
                }
                let _e1228 = transmission;
                let _e1229 = i_3;
                let _e1231 = i_3;
                let _e1233 = source_1;
                param_132 = _e1233;
                let _e1236 = productMaterial.directLights[(_e1229 + 1i)];
                param_133 = _e1236;
                let _e1239 = productMaterial.directLights[(_e1231 + 2i)];
                param_134 = _e1239;
                let _e1240 = worldPosition_1;
                param_135 = _e1240;
                let _e1241 = n_4;
                param_136 = _e1241;
                let _e1242 = viewDir_2;
                param_137 = _e1242;
                let _e1243 = base_2;
                param_138 = _e1243.xyz;
                let _e1245 = orm_3;
                param_139 = _e1245;
                let _e1246 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_132), (&param_133), (&param_134), (&param_135), (&param_136), (&param_137), (&param_138), (&param_139));
                let _e1248 = lit_1;
                lit_1 = (_e1248 + (_e1246 * _e1228));
                continue;
            } else {
                break;
            }
            continuing {
                let _e1250 = i_3;
                i_3 = (_e1250 + 3i);
            }
        }
    }
    let _e1252 = wired_atmosphere_sample_u0028_();
    media = _e1252;
    let _e1253 = lit_1;
    let _e1255 = media[3u];
    let _e1257 = alphaMode;
    let _e1259 = alphaMode;
    if ((_e1257 == 3i) || (_e1259 == 4i)) {
        local_8 = vec3<f32>(0f, 0f, 0f);
    } else {
        let _e1262 = media;
        local_8 = _e1262.xyz;
    }
    let _e1264 = local_8;
    lit_1 = ((_e1253 * _e1255) + _e1264);
    let _e1268 = productDraw.viewOriginDrawSpace[3u];
    if (_e1268 < 0.5f) {
        let _e1270 = lit_1;
        param_140 = _e1270;
        let _e1271 = wired_display_visibility_u0028_vf3_u003b((&param_140));
        lit_1 = _e1271;
    }
    let _e1272 = lit_1;
    let _e1273 = iqmFlags;
    if ((_e1273 & 65536u) != 0u) {
        local_9 = 1f;
    } else {
        let _e1277 = base_2[3u];
        let _e1279 = color_1[3u];
        local_9 = (_e1277 * _e1279);
    }
    let _e1281 = local_9;
    outColor = vec4<f32>(_e1272.x, _e1272.y, _e1272.z, _e1281);
    let _e1286 = outColor;
    param_141 = _e1286;
    wiredWriteTrust_u0028_vf4_u003b((&param_141));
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
