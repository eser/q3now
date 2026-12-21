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
    var phi_916_: bool;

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
    phi_916_ = _e168;
    if _e168 {
        let _e170 = a_1[0u];
        let _e172 = a_1[2u];
        phi_916_ = (_e170 >= _e172);
    }
    let _e175 = phi_916_;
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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var world: f32;
    var gap: f32;
    var phi_268_: bool;

    let _e153 = (*receiver_1);
    let _e154 = (*bias);
    z_1 = (_e153 - _e154);
    let _e156 = (*worldDepth);
    let _e157 = z_1;
    world = select(1f, 0.88f, (_e156 < _e157));
    let _e160 = (*modelDepth);
    let _e161 = z_1;
    let _e162 = (_e160 >= _e161);
    phi_268_ = _e162;
    if !(_e162) {
        let _e164 = (*worldDepth);
        let _e165 = (*modelDepth);
        let _e167 = (*worldDepth);
        let _e168 = z_1;
        phi_268_ = ((_e164 > _e165) && (_e167 < _e168));
    }
    let _e172 = phi_268_;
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
    let _e186 = z_2;
    let _e188 = (*d10_);
    let _e189 = z_2;
    let _e192 = (*d01_);
    let _e193 = z_2;
    let _e196 = (*d11_);
    let _e197 = z_2;
    if ((((_e185 >= _e186) && (_e188 >= _e189)) && (_e192 >= _e193)) && (_e196 >= _e197)) {
        let _e200 = (*worldDepth_2);
        let _e201 = z_2;
        return select(1f, 0.88f, (_e200 < _e201));
    }
    let _e204 = (*worldDepth_2);
    param_9 = _e204;
    let _e205 = (*d00_);
    param_10 = _e205;
    let _e206 = (*receiver_3);
    param_11 = _e206;
    let _e207 = (*bias_2);
    param_12 = _e207;
    let _e208 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    a_2 = _e208;
    let _e209 = (*worldDepth_2);
    param_13 = _e209;
    let _e210 = (*d10_);
    param_14 = _e210;
    let _e211 = (*receiver_3);
    param_15 = _e211;
    let _e212 = (*bias_2);
    param_16 = _e212;
    let _e213 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    b_1 = _e213;
    let _e214 = (*worldDepth_2);
    param_17 = _e214;
    let _e215 = (*d01_);
    param_18 = _e215;
    let _e216 = (*receiver_3);
    param_19 = _e216;
    let _e217 = (*bias_2);
    param_20 = _e217;
    let _e218 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    c = _e218;
    let _e219 = (*worldDepth_2);
    param_21 = _e219;
    let _e220 = (*d11_);
    param_22 = _e220;
    let _e221 = (*receiver_3);
    param_23 = _e221;
    let _e222 = (*bias_2);
    param_24 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24));
    d_1 = _e223;
    let _e224 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e224);
    let _e226 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e226);
    let _e228 = a_2;
    let _e229 = b_1;
    let _e230 = a_2;
    let _e232 = (*x);
    row0_ = (_e228 + ((_e229 - _e230) * _e232));
    let _e235 = c;
    let _e236 = d_1;
    let _e237 = c;
    let _e239 = (*x);
    row1_ = (_e235 + ((_e236 - _e237) * _e239));
    let _e242 = row0_;
    let _e243 = row1_;
    let _e244 = row0_;
    let _e246 = (*y);
    mean = (_e242 + ((_e243 - _e244) * _e246));
    let _e249 = a_2;
    let _e250 = a_2;
    let _e252 = b_1;
    let _e253 = b_1;
    let _e255 = a_2;
    let _e256 = a_2;
    let _e259 = (*x);
    sq0_ = ((_e249 * _e250) + (((_e252 * _e253) - (_e255 * _e256)) * _e259));
    let _e262 = c;
    let _e263 = c;
    let _e265 = d_1;
    let _e266 = d_1;
    let _e268 = c;
    let _e269 = c;
    let _e272 = (*x);
    sq1_ = ((_e262 * _e263) + (((_e265 * _e266) - (_e268 * _e269)) * _e272));
    let _e275 = sq0_;
    let _e276 = sq1_;
    let _e277 = sq0_;
    let _e279 = (*y);
    let _e282 = mean;
    let _e283 = mean;
    variance = ((_e275 + ((_e276 - _e277) * _e279)) - (_e282 * _e283));
    let _e286 = mean;
    let _e287 = variance;
    return (_e286 - (1.75f * _e287));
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
    var phi_472_: bool;

    let _e150 = (*dir_1);
    a_3 = abs(_e150);
    let _e153 = a_3[0u];
    let _e155 = a_3[1u];
    let _e156 = (_e153 >= _e155);
    phi_472_ = _e156;
    if _e156 {
        let _e158 = a_3[0u];
        let _e160 = a_3[2u];
        phi_472_ = (_e158 >= _e160);
    }
    let _e163 = phi_472_;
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
    var phi_609_: bool;
    var phi_616_: bool;

    let _e150 = (*sceneColor_1);
    let _e154 = productDraw.viewForward[3u];
    exposed = (max(_e150, vec3<f32>(0f, 0f, 0f)) * _e154);
    let _e156 = exposed;
    luminance = dot(_e156, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e158 = luminance;
    let _e159 = (_e158 > 0f);
    phi_609_ = _e159;
    if _e159 {
        let _e160 = luminance;
        let _e163 = productDraw.viewUp[3u];
        phi_609_ = (_e160 < _e163);
    }
    let _e166 = phi_609_;
    phi_616_ = _e166;
    if _e166 {
        let _e169 = productDraw.viewLeft[3u];
        phi_616_ = (_e169 != 1f);
    }
    let _e172 = phi_616_;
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
    var axis_1: vec3<f32>;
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
            axis_1 = vec3<f32>(0f, 0f, 0f);
            let _e203 = face_2;
            let _e205 = face_2;
            axis_1[(_e203 / 2i)] = select(1f, -1f, ((_e205 & 1i) != 0i));
            let _e210 = axis_1;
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
    var normal_1: vec3<f32>;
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
    var viewDir_2: vec3<f32>;
    var n_4: vec3<f32>;
    var i_2: i32;
    var source_1: vec4<f32>;
    var transmission: f32;
    var endpoint_1: vec4<f32>;
    var edge_2: f32;
    var q_1: vec4<f32>;
    var param_110: vec3<f32>;
    var param_111: f32;
    var param_112: f32;
    var base_3: vec2<f32>;
    var weight_1: vec2<f32>;
    var bit: u32;
    var i0_: u32;
    var posed: u32;
    var stride_1: u32;
    var depths_1: vec4<f32>;
    var param_113: u32;
    var param_114: u32;
    var param_115: u32;
    var param_116: u32;
    var solid_1: f32;
    var param_117: vec4<f32>;
    var param_118: vec2<f32>;
    var param_119: f32;
    var shell_3: f32;
    var param_120: u32;
    var param_121: u32;
    var param_122: vec4<f32>;
    var param_123: vec2<f32>;
    var param_124: f32;
    var param_125: f32;
    var param_126: f32;
    var param_127: vec4<f32>;
    var param_128: vec4<f32>;
    var param_129: vec4<f32>;
    var param_130: vec3<f32>;
    var param_131: vec3<f32>;
    var param_132: vec3<f32>;
    var param_133: vec3<f32>;
    var param_134: vec3<f32>;
    var media: vec4<f32>;
    var local_7: vec3<f32>;
    var param_135: vec3<f32>;
    var local_8: f32;
    var param_136: vec4<f32>;
    var phi_2039_: bool;
    var phi_2080_: bool;
    var phi_2140_: bool;
    var phi_2202_: bool;
    var phi_2309_: bool;
    var phi_2371_: bool;
    var phi_2610_: bool;
    var phi_2616_: bool;
    var phi_2653_: bool;
    var phi_2660_: bool;
    var phi_2885_: bool;

    let _e317 = texCoord_1;
    let _e318 = textureSample(baseTexture, baseSampler, _e317);
    base_2 = _e318;
    let _e321 = productDraw.emissiveRadiance[3u];
    if (_e321 == -2f) {
        let _e323 = base_2;
        let _e326 = productMaterial.baseColor;
        let _e329 = wired_atmosphere_sample_u0028_();
        layer = ((_e323.xyz * _e326.xyz) * _e329.w);
        let _e332 = layer;
        param_41 = _e332;
        let _e333 = wired_display_visibility_u0028_vf3_u003b((&param_41));
        let _e335 = base_2[3u];
        outColor = vec4<f32>(_e333.x, _e333.y, _e333.z, _e335);
        let _e340 = outColor;
        param_42 = _e340;
        wiredWriteTrust_u0028_vf4_u003b((&param_42));
        return;
    }
    let _e343 = productMaterial.beamFlags[1u];
    if (_e343 != 0u) {
        let _e345 = base_2;
        param_43 = _e345.xyz;
        let _e347 = wired_ui_coverage_u0028_vf3_u003b((&param_43));
        base_2 = vec4<f32>(1f, 1f, 1f, _e347);
    }
    let _e351 = productMaterial.beamFlags[0u];
    if (_e351 != 0u) {
        let _e353 = color_1;
        let _e360 = color_1;
        let _e364 = color_1;
        linearColor = select(pow(((_e353.xyz + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e360.xyz / vec3(12.92f)), (_e364.xyz <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
        let _e368 = base_2;
        let _e370 = linearColor;
        let _e372 = wired_atmosphere_sample_u0028_();
        let _e374 = ((_e368.xyz * _e370) * _e372.w);
        let _e376 = base_2[3u];
        let _e378 = color_1[3u];
        outColor = vec4<f32>(_e374.x, _e374.y, _e374.z, (_e376 * _e378));
        let _e384 = outColor;
        param_44 = _e384;
        wiredWriteTrust_u0028_vf4_u003b((&param_44));
        return;
    }
    let _e387 = productDraw.atmosphereHeightSky[3u];
    let _e388 = (_e387 > 0.5f);
    phi_2039_ = _e388;
    if _e388 {
        let _e391 = productDraw.emissiveRadiance[3u];
        phi_2039_ = (_e391 >= 0f);
    }
    let _e394 = phi_2039_;
    if _e394 {
        let _e395 = worldPosition_1;
        let _e397 = productDraw.atmosphereEyeDensity;
        direction_1 = normalize((_e395 - _e397.xyz));
        let _e401 = direction_1;
        param_45 = _e401;
        param_46 = 0f;
        let _e402 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_45), (&param_46));
        current = _e402;
        let _e403 = direction_1;
        param_47 = _e403;
        param_48 = 0f;
        let _e404 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_47), (&param_48));
        previous = _e404;
        let _e405 = previous;
        let _e406 = current;
        let _e409 = productDraw.emissiveRadiance[3u];
        let _e412 = mix(_e405, _e406, vec3(clamp(_e409, 0f, 1f)));
        base_2 = vec4<f32>(_e412.x, _e412.y, _e412.z, 1f);
    }
    let _e419 = productDraw.atmosphereHeightSky[3u];
    let _e420 = (_e419 > 0.5f);
    phi_2080_ = _e420;
    if _e420 {
        let _e423 = productDraw.atmosphereHeightSky[2u];
        phi_2080_ = (_e423 > 0f);
    }
    let _e426 = phi_2080_;
    if _e426 {
        let _e427 = worldPosition_1;
        let _e429 = productDraw.atmosphereEyeDensity;
        direction_2 = normalize((_e427 - _e429.xyz));
        let _e434 = direction_2[1u];
        let _e436 = direction_2[0u];
        let _e441 = direction_2[2u];
        physicalUv = vec2<f32>(((atan2(_e434, _e436) / 6.2831855f) + 0.5f), ((asin(clamp(_e441, -1f, 1f)) / 3.1415927f) + 0.5f));
        let _e447 = physicalUv;
        let _e448 = textureSample(physicalSkyTexture, physicalSkySampler, _e447);
        physical_1 = _e448.xyz;
        let _e452 = productDraw.atmosphereHeightSky[2u];
        let _e454 = base_2;
        param_49 = _e454.xyz;
        let _e456 = physical_1;
        param_50 = _e456;
        param_51 = clamp(_e452, 0f, 1f);
        let _e457 = wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_49), (&param_50), (&param_51));
        param_52 = _e457;
        let _e458 = wired_display_visibility_u0028_vf3_u003b((&param_52));
        outColor = vec4<f32>(_e458.x, _e458.y, _e458.z, 1f);
        let _e463 = outColor;
        param_53 = _e463;
        wiredWriteTrust_u0028_vf4_u003b((&param_53));
        return;
    }
    let _e466 = productDraw.atmosphereHeightSky[3u];
    let _e467 = (_e466 > 0.5f);
    phi_2140_ = _e467;
    if _e467 {
        let _e470 = productDraw.emissiveRadiance[3u];
        phi_2140_ = (_e470 >= 0f);
    }
    let _e473 = phi_2140_;
    if _e473 {
        let _e474 = base_2;
        param_54 = _e474.xyz;
        let _e476 = wired_display_visibility_u0028_vf3_u003b((&param_54));
        outColor = vec4<f32>(_e476.x, _e476.y, _e476.z, 1f);
        let _e481 = outColor;
        param_55 = _e481;
        wiredWriteTrust_u0028_vf4_u003b((&param_55));
        return;
    }
    let _e484 = productDraw.viewportAlpha[2u];
    alphaMode = i32((_e484 + 0.5f));
    let _e490 = productDraw.localSh[0i][3u];
    iqmFlags = u32(_e490);
    let _e492 = iqmFlags;
    if ((_e492 & 65536u) != 0u) {
        let _e498 = productDraw.localSh[1i][3u];
        let _e502 = productDraw.localSh[2i][3u];
        let _e506 = productDraw.localSh[3i][3u];
        tint_1 = vec3<f32>(_e498, _e502, _e506);
        let _e508 = base_2;
        param_56 = _e508;
        let _e509 = tint_1;
        param_57 = _e509;
        let _e510 = wired_iqm_paint_u0028_vf4_u003b_vf3_u003b((&param_56), (&param_57));
        base_2 = vec4<f32>(_e510.x, _e510.y, _e510.z, 1f);
    } else {
        let _e516 = productMaterial.baseColor;
        let _e517 = base_2;
        base_2 = (_e517 * _e516);
    }
    let _e519 = alphaMode;
    let _e520 = (_e519 == 1i);
    phi_2202_ = _e520;
    if _e520 {
        let _e522 = base_2[3u];
        let _e525 = productDraw.viewportAlpha[3u];
        phi_2202_ = (_e522 < _e525);
    }
    let _e528 = phi_2202_;
    if _e528 {
        discard;
    }
    let _e531 = productDraw.localSh[0i];
    let _e535 = productDraw.localSh[1i];
    let _e538 = worldNormal_1[0u];
    let _e543 = productDraw.localSh[2i];
    let _e546 = worldNormal_1[1u];
    let _e551 = productDraw.localSh[3i];
    let _e554 = worldNormal_1[2u];
    localSh = max((((_e531.xyz + (_e535.xyz * _e538)) + (_e543.xyz * _e546)) + (_e551.xyz * _e554)), vec3<f32>(0f, 0f, 0f));
    let _e560 = productDraw.staticLighting[0u];
    if (_e560 == 2u) {
        let _e562 = lightmapCoord_1;
        let _e565 = productDraw.staticLighting[1u];
        address = vec3<f32>(_e562.x, _e562.y, f32(_e565));
        let _e570 = address;
        let _e576 = textureSample(staticRadianceTexture, staticRadianceSampler, vec2<f32>(_e570.x, _e570.y), i32(_e570.z));
        radiance_2 = _e576.xyz;
        let _e578 = address;
        let _e584 = textureSample(staticDirectionTexture, staticDirectionSampler, vec2<f32>(_e578.x, _e578.y), i32(_e578.z));
        encodedDirection_1 = _e584.xy;
        let _e588 = productDraw.staticLighting[2u];
        if (_e588 == 2u) {
            let _e590 = encodedDirection_1;
            encodedDirection_1 = ((_e590 * 0.5f) + vec2(0.5f));
        }
        let _e594 = radiance_2;
        param_58 = _e594;
        let _e595 = encodedDirection_1;
        param_59 = _e595;
        let _e596 = worldNormal_1;
        param_60 = _e596;
        let _e597 = wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b((&param_58), (&param_59), (&param_60));
        lighting = _e597;
        let _e600 = productDraw.staticLighting[3u];
        if (_e600 != 0u) {
            let _e602 = address;
            let _e608 = textureSample(staticVisibilityTexture, staticVisibilitySampler, vec2<f32>(_e602.x, _e602.y), i32(_e602.z));
            let _e610 = lighting;
            lighting = (_e610 * _e608.x);
        }
    } else {
        let _e614 = productDraw.staticLighting[0u];
        let _e615 = (_e614 == 1u);
        phi_2309_ = _e615;
        if !(_e615) {
            let _e619 = productDraw.projectionLightmap[3u];
            phi_2309_ = (_e619 >= 0.5f);
        }
        let _e622 = phi_2309_;
        if _e622 {
            let _e623 = lightmapCoord_1;
            let _e624 = textureSample(lightmapTexture, lightmapSampler, _e623);
            param_61 = _e624.xyz;
            let _e626 = wired_iqm_linear_u0028_vf3_u003b((&param_61));
            let _e629 = productDraw.projectionLightmap[3u];
            boosted = (_e626 * max(_e629, 1f));
            let _e633 = boosted[0u];
            let _e635 = boosted[1u];
            let _e637 = boosted[2u];
            peak = max(_e633, max(_e635, _e637));
            let _e640 = peak;
            if (_e640 > 1f) {
                let _e642 = boosted;
                let _e643 = peak;
                local_5 = (_e642 / vec3(_e643));
            } else {
                let _e646 = boosted;
                local_5 = _e646;
            }
            let _e647 = local_5;
            lighting = _e647;
        } else {
            let _e651 = productDraw.localSh[0i][3u];
            let _e653 = localSh;
            lighting = select(vec3<f32>(1f, 1f, 1f), _e653, vec3((_e651 >= 0.5f)));
        }
    }
    let _e656 = color_1;
    modulation = _e656.xyz;
    let _e660 = productDraw.emissiveRadiance[3u];
    if (_e660 < 0f) {
        let _e664 = productDraw.staticLighting[0u];
        let _e665 = (_e664 == 0u);
        phi_2371_ = _e665;
        if _e665 {
            let _e668 = productDraw.projectionLightmap[3u];
            phi_2371_ = (_e668 < 0.5f);
        }
        let _e671 = phi_2371_;
        if _e671 {
            let _e672 = color_1;
            param_62 = _e672.xyz;
            let _e674 = wired_iqm_linear_u0028_vf3_u003b((&param_62));
            local_6 = _e674;
        } else {
            local_6 = vec3<f32>(1f, 1f, 1f);
        }
        let _e675 = local_6;
        modulation = _e675;
    }
    let _e676 = base_2;
    let _e678 = lighting;
    let _e680 = modulation;
    let _e682 = base_2;
    let _e685 = productDraw.emissiveRadiance;
    lit_1 = (((_e676.xyz * _e678) * _e680) + (_e682.xyz * _e685.xyz));
    let _e689 = worldNormal_1;
    surfaceNormal = normalize(_e689);
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    let _e691 = iqmFlags;
    if ((_e691 & 262144u) != 0u) {
        let _e694 = iqmFlags;
        if ((_e694 & 131072u) != 0u) {
            let _e697 = texCoord_1;
            let _e698 = dpdx(_e697);
            du_1 = _e698;
            let _e699 = texCoord_1;
            let _e700 = dpdy(_e699);
            dv_1 = _e700;
            scale_1 = vec2<f32>(0.5f, 1f);
            let _e701 = texCoord_1;
            let _e703 = scale_1;
            uv_3 = (fract(_e701) * _e703);
            let _e705 = uv_3;
            let _e706 = du_1;
            let _e707 = scale_1;
            let _e709 = dv_1;
            let _e710 = scale_1;
            let _e712 = textureSampleGrad(lightmapTexture, lightmapSampler, _e705, (_e706 * _e707), (_e709 * _e710));
            mapped_1 = ((_e712.xyz * 2f) - vec3(1f));
            let _e717 = uv_3;
            let _e719 = du_1;
            let _e720 = scale_1;
            let _e722 = dv_1;
            let _e723 = scale_1;
            let _e725 = textureSampleGrad(lightmapTexture, lightmapSampler, (_e717 + vec2<f32>(0.5f, 0f)), (_e719 * _e720), (_e722 * _e723));
            orm_3 = _e725.xyz;
            let _e727 = worldPosition_1;
            let _e728 = dpdx(_e727);
            let _e729 = worldPosition_1;
            let _e730 = dpdy(_e729);
            let _e731 = surfaceNormal;
            param_63 = _e731;
            let _e732 = mapped_1;
            param_64 = _e732;
            param_65 = _e728;
            param_66 = _e730;
            let _e733 = du_1;
            param_67 = _e733;
            let _e734 = dv_1;
            param_68 = _e734;
            let _e735 = wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b((&param_63), (&param_64), (&param_65), (&param_66), (&param_67), (&param_68));
            surfaceNormal = _e735;
        }
        let _e737 = productDraw.viewOriginDrawSpace;
        let _e739 = worldPosition_1;
        let _e742 = base_2;
        param_69 = _e742.xyz;
        let _e744 = iqmFlags;
        param_70 = _e744;
        let _e745 = surfaceNormal;
        param_71 = _e745;
        param_72 = normalize((_e737.xyz - _e739));
        let _e746 = orm_3;
        param_73 = _e746;
        let _e749 = productDraw.localSh[0i];
        param_74 = _e749.xyz;
        let _e753 = productDraw.localSh[1i];
        param_75 = _e753.xyz;
        let _e757 = productDraw.localSh[2i];
        param_76 = _e757.xyz;
        let _e761 = productDraw.localSh[3i];
        param_77 = _e761.xyz;
        let _e763 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_69), (&param_70), (&param_71), (&param_72), (&param_73), (&param_74), (&param_75), (&param_76), (&param_77));
        lit_1 = _e763;
    }
    let _e766 = productMaterial.factors[0u];
    if (_e766 >= 0f) {
        let _e770 = productMaterial.factors[0u];
        metallic = clamp(_e770, 0f, 1f);
        let _e774 = productMaterial.factors[1u];
        roughness = clamp(_e774, 0f, 1f);
        let _e778 = productMaterial.factors[2u];
        occlusion = clamp(_e778, 0f, 1f);
        let _e782 = productMaterial.factors[3u];
        environmentBlend = clamp(_e782, 0f, 1f);
        let _e784 = worldNormal_1;
        normal_1 = normalize(_e784);
        let _e787 = productDraw.atmosphereEyeDensity;
        let _e789 = worldPosition_1;
        viewDirection = normalize((_e787.xyz - _e789));
        let _e792 = viewDirection;
        let _e794 = normal_1;
        reflected = reflect(-(_e792), _e794);
        let _e796 = roughness;
        let _e797 = textureNumLevels(currentSkyRadianceTexture);
        let _e802 = reflected;
        param_78 = _e802;
        param_79 = (_e796 * f32((i32(_e797) - 1i)));
        let _e803 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_78), (&param_79));
        currentSpecular = _e803;
        let _e804 = roughness;
        let _e805 = textureNumLevels(previousSkyRadianceTexture);
        let _e810 = reflected;
        param_80 = _e810;
        param_81 = (_e804 * f32((i32(_e805) - 1i)));
        let _e811 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_80), (&param_81));
        previousSpecular = _e811;
        let _e812 = base_2;
        let _e814 = metallic;
        f0_2 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e812.xyz, vec3(_e814));
        let _e817 = normal_1;
        let _e818 = viewDirection;
        nDotV = max(dot(_e817, _e818), 0f);
        let _e821 = f0_2;
        let _e822 = f0_2;
        let _e825 = nDotV;
        fresnel = (_e821 + ((vec3(1f) - _e822) * pow((1f - _e825), 5f)));
        let _e830 = previousSpecular;
        let _e831 = currentSpecular;
        let _e832 = environmentBlend;
        let _e835 = fresnel;
        specularIbl = (mix(_e830, _e831, vec3(_e832)) * _e835);
        let _e837 = specularIbl;
        let _e838 = occlusion;
        let _e840 = lit_1;
        lit_1 = (_e840 + (_e837 * _e838));
    }
    let _e844 = productDraw.viewOriginDrawSpace[3u];
    let _e845 = (_e844 < 0.5f);
    phi_2610_ = _e845;
    if _e845 {
        let _e848 = productDraw.staticLighting[0u];
        param_82 = bitcast<i32>(_e848);
        let _e850 = wired_csm_receiver_u0028_i1_u003b((&param_82));
        phi_2610_ = _e850;
    }
    let _e852 = phi_2610_;
    phi_2616_ = _e852;
    if _e852 {
        let _e855 = pointDepth.config[2u];
        phi_2616_ = (_e855 > 0f);
    }
    let _e858 = phi_2616_;
    if _e858 {
        c_2 = 0i;
        loop {
            let _e859 = c_2;
            if (_e859 < 3i) {
                let _e861 = c_2;
                let _e864 = pointDepth.cascade[_e861];
                let _e865 = worldPosition_1;
                p = (_e864 * vec4<f32>(_e865.x, _e865.y, _e865.z, 1f)).xyz;
                let _e873 = p[0u];
                let _e876 = p[1u];
                let _e879 = (max(abs(_e873), abs(_e876)) >= 0.99f);
                phi_2653_ = _e879;
                if !(_e879) {
                    let _e882 = p[2u];
                    phi_2653_ = (_e882 <= 0f);
                }
                let _e885 = phi_2653_;
                phi_2660_ = _e885;
                if !(_e885) {
                    let _e888 = p[2u];
                    phi_2660_ = (_e888 >= 1f);
                }
                let _e891 = phi_2660_;
                if _e891 {
                    continue;
                }
                let _e893 = p[0u];
                let _e895 = p[1u];
                texel_1 = ((vec2<f32>(_e893, -(_e895)) + vec2(1f)) * 256f);
                let _e901 = texel_1;
                xy = vec2<u32>(_e901);
                let _e903 = c_2;
                tile = (1179648u + (bitcast<u32>(_e903) * 262144u));
                let _e907 = tile;
                let _e909 = xy[1u];
                let _e913 = xy[0u];
                let _e917 = pointDepth.data[((_e907 + (_e909 * 512u)) + _e913)];
                world_2 = _e917;
                let _e918 = c_2;
                let _e919 = c_2;
                bias_3 = ((1.5f + (f32((_e918 * _e919)) * 2f)) / 8192f);
                let _e927 = pointDepth.config[1u];
                if (_e927 > 0f) {
                    let _e929 = texel_1;
                    q = vec2<u32>((_e929 - vec2(0.5f)));
                    let _e933 = texel_1;
                    f_1 = fract((_e933 - vec2(0.5f)));
                    let _e937 = tile;
                    let _e940 = q[1u];
                    let _e944 = q[0u];
                    i_1 = (((_e937 + 786432u) + (_e940 * 512u)) + _e944);
                    let _e946 = i_1;
                    let _e947 = i_1;
                    let _e949 = i_1;
                    let _e951 = i_1;
                    let _e954 = world_2;
                    param_83 = _e954;
                    let _e957 = pointDepth.data[_e946];
                    param_84 = _e957;
                    let _e960 = pointDepth.data[(_e947 + 1u)];
                    param_85 = _e960;
                    let _e963 = pointDepth.data[(_e949 + 512u)];
                    param_86 = _e963;
                    let _e966 = pointDepth.data[((_e951 + 512u) + 1u)];
                    param_87 = _e966;
                    let _e968 = f_1[0u];
                    param_88 = _e968;
                    let _e970 = f_1[1u];
                    param_89 = _e970;
                    let _e972 = p[2u];
                    param_90 = _e972;
                    let _e973 = bias_3;
                    param_91 = _e973;
                    let _e974 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_83), (&param_84), (&param_85), (&param_86), (&param_87), (&param_88), (&param_89), (&param_90), (&param_91));
                    opaque_1 = _e974;
                    let _e977 = pointDepth.config[3u];
                    if (_e977 > 0f) {
                        let _e979 = i_1;
                        i_1 = (_e979 + 786432u);
                        let _e981 = i_1;
                        let _e982 = i_1;
                        let _e984 = i_1;
                        let _e986 = i_1;
                        let _e989 = world_2;
                        param_92 = _e989;
                        let _e992 = pointDepth.data[_e981];
                        param_93 = _e992;
                        let _e995 = pointDepth.data[(_e982 + 1u)];
                        param_94 = _e995;
                        let _e998 = pointDepth.data[(_e984 + 512u)];
                        param_95 = _e998;
                        let _e1001 = pointDepth.data[((_e986 + 512u) + 1u)];
                        param_96 = _e1001;
                        let _e1003 = f_1[0u];
                        param_97 = _e1003;
                        let _e1005 = f_1[1u];
                        param_98 = _e1005;
                        let _e1007 = p[2u];
                        param_99 = _e1007;
                        let _e1008 = bias_3;
                        param_100 = _e1008;
                        let _e1009 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_92), (&param_93), (&param_94), (&param_95), (&param_96), (&param_97), (&param_98), (&param_99), (&param_100));
                        shell_2 = _e1009;
                        let _e1010 = opaque_1;
                        param_101 = _e1010;
                        let _e1011 = shell_2;
                        param_102 = _e1011;
                        let _e1012 = world_2;
                        param_103 = _e1012;
                        let _e1014 = p[2u];
                        param_104 = _e1014;
                        let _e1015 = bias_3;
                        param_105 = _e1015;
                        let _e1016 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_101), (&param_102), (&param_103), (&param_104), (&param_105));
                        opaque_1 = _e1016;
                    }
                    let _e1017 = opaque_1;
                    let _e1018 = lit_1;
                    lit_1 = (_e1018 * _e1017);
                } else {
                    let _e1020 = world_2;
                    param_106 = _e1020;
                    param_107 = 1f;
                    let _e1022 = p[2u];
                    param_108 = _e1022;
                    let _e1023 = bias_3;
                    param_109 = _e1023;
                    let _e1024 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_106), (&param_107), (&param_108), (&param_109));
                    let _e1025 = lit_1;
                    lit_1 = (_e1025 * _e1024);
                }
                break;
            } else {
                break;
            }
            continuing {
                let _e1027 = c_2;
                c_2 = (_e1027 + 1i);
            }
        }
    }
    let _e1032 = productMaterial.directLights[0i][3u];
    if (_e1032 > 0f) {
        let _e1035 = productDraw.viewOriginDrawSpace;
        let _e1037 = worldPosition_1;
        viewDir_2 = normalize((_e1035.xyz - _e1037));
        let _e1040 = surfaceNormal;
        n_4 = _e1040;
        i_2 = 0i;
        loop {
            let _e1041 = i_2;
            if (_e1041 < 12i) {
                let _e1043 = i_2;
                let _e1046 = productMaterial.directLights[_e1043];
                source_1 = _e1046;
                let _e1048 = source_1[3u];
                if (_e1048 <= 0f) {
                    break;
                }
                transmission = 1f;
                let _e1050 = i_2;
                let _e1054 = productMaterial.directLights[(_e1050 + 2i)];
                endpoint_1 = _e1054;
                let _e1056 = endpoint_1[3u];
                let _e1057 = (_e1056 == 0f);
                phi_2885_ = _e1057;
                if _e1057 {
                    let _e1059 = endpoint_1[0u];
                    phi_2885_ = (_e1059 > 0f);
                }
                let _e1062 = phi_2885_;
                if _e1062 {
                    let _e1065 = pointDepth.config[0u];
                    edge_2 = _e1065;
                    let _e1066 = worldPosition_1;
                    let _e1067 = source_1;
                    let _e1071 = endpoint_1[0u];
                    param_110 = (_e1066 - _e1067.xyz);
                    param_111 = (_e1071 - 1f);
                    let _e1073 = edge_2;
                    param_112 = _e1073;
                    let _e1074 = wired_shadow_texel_u0028_vf3_u003b_f1_u003b_f1_u003b((&param_110), (&param_111), (&param_112));
                    q_1 = _e1074;
                    let _e1075 = q_1;
                    let _e1080 = edge_2;
                    base_3 = min(floor((_e1075.xy - vec2(0.5f))), vec2((_e1080 - 2f)));
                    let _e1084 = q_1;
                    let _e1088 = base_3;
                    weight_1 = ((_e1084.xy - vec2(0.5f)) - _e1088);
                    let _e1091 = q_1[2u];
                    bit = (1u << bitcast<u32>(u32(_e1091)));
                    let _e1096 = q_1[2u];
                    let _e1100 = base_3[1u];
                    let _e1101 = edge_2;
                    let _e1104 = base_3[0u];
                    i0_ = ((u32(_e1096) * 16384u) + u32(((_e1100 * _e1101) + _e1104)));
                    let _e1108 = i0_;
                    let _e1111 = q_1[2u];
                    posed = ((_e1108 + 393216u) + (u32(_e1111) * 16384u));
                    let _e1115 = edge_2;
                    stride_1 = u32(_e1115);
                    let _e1117 = i0_;
                    param_113 = _e1117;
                    let _e1118 = stride_1;
                    param_114 = _e1118;
                    let _e1119 = pointTaps_u0028_u1_u003b_u1_u003b((&param_113), (&param_114));
                    depths_1 = _e1119;
                    let _e1122 = pointDepth.config[1u];
                    let _e1126 = bit;
                    if ((u32(max((_e1122 - 1f), 0f)) & _e1126) != 0u) {
                        let _e1129 = depths_1;
                        let _e1130 = posed;
                        param_115 = _e1130;
                        let _e1131 = stride_1;
                        param_116 = _e1131;
                        let _e1132 = pointTaps_u0028_u1_u003b_u1_u003b((&param_115), (&param_116));
                        depths_1 = min(_e1129, _e1132);
                    }
                    let _e1134 = depths_1;
                    param_117 = _e1134;
                    let _e1135 = weight_1;
                    param_118 = _e1135;
                    let _e1137 = q_1[3u];
                    param_119 = _e1137;
                    let _e1138 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_117), (&param_118), (&param_119));
                    solid_1 = _e1138;
                    shell_3 = 1f;
                    let _e1141 = pointDepth.config[3u];
                    let _e1145 = bit;
                    if ((u32(max((_e1141 - 1f), 0f)) & _e1145) != 0u) {
                        let _e1148 = posed;
                        let _e1149 = stride_1;
                        let _e1150 = stride_1;
                        param_120 = (_e1148 + (_e1149 * _e1150));
                        let _e1153 = stride_1;
                        param_121 = _e1153;
                        let _e1154 = pointTaps_u0028_u1_u003b_u1_u003b((&param_120), (&param_121));
                        param_122 = _e1154;
                        let _e1155 = weight_1;
                        param_123 = _e1155;
                        let _e1157 = q_1[3u];
                        param_124 = _e1157;
                        let _e1158 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_122), (&param_123), (&param_124));
                        shell_3 = _e1158;
                    }
                    let _e1159 = solid_1;
                    param_125 = _e1159;
                    let _e1160 = shell_3;
                    param_126 = _e1160;
                    let _e1161 = wired_point_transmission_u0028_f1_u003b_f1_u003b((&param_125), (&param_126));
                    transmission = _e1161;
                }
                let _e1162 = transmission;
                let _e1163 = i_2;
                let _e1165 = i_2;
                let _e1167 = source_1;
                param_127 = _e1167;
                let _e1170 = productMaterial.directLights[(_e1163 + 1i)];
                param_128 = _e1170;
                let _e1173 = productMaterial.directLights[(_e1165 + 2i)];
                param_129 = _e1173;
                let _e1174 = worldPosition_1;
                param_130 = _e1174;
                let _e1175 = n_4;
                param_131 = _e1175;
                let _e1176 = viewDir_2;
                param_132 = _e1176;
                let _e1177 = base_2;
                param_133 = _e1177.xyz;
                let _e1179 = orm_3;
                param_134 = _e1179;
                let _e1180 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_127), (&param_128), (&param_129), (&param_130), (&param_131), (&param_132), (&param_133), (&param_134));
                let _e1182 = lit_1;
                lit_1 = (_e1182 + (_e1180 * _e1162));
                continue;
            } else {
                break;
            }
            continuing {
                let _e1184 = i_2;
                i_2 = (_e1184 + 3i);
            }
        }
    }
    let _e1186 = wired_atmosphere_sample_u0028_();
    media = _e1186;
    let _e1187 = lit_1;
    let _e1189 = media[3u];
    let _e1191 = alphaMode;
    let _e1193 = alphaMode;
    if ((_e1191 == 3i) || (_e1193 == 4i)) {
        local_7 = vec3<f32>(0f, 0f, 0f);
    } else {
        let _e1196 = media;
        local_7 = _e1196.xyz;
    }
    let _e1198 = local_7;
    lit_1 = ((_e1187 * _e1189) + _e1198);
    let _e1202 = productDraw.viewOriginDrawSpace[3u];
    if (_e1202 < 0.5f) {
        let _e1204 = lit_1;
        param_135 = _e1204;
        let _e1205 = wired_display_visibility_u0028_vf3_u003b((&param_135));
        lit_1 = _e1205;
    }
    let _e1206 = lit_1;
    let _e1207 = iqmFlags;
    if ((_e1207 & 65536u) != 0u) {
        local_8 = 1f;
    } else {
        let _e1211 = base_2[3u];
        let _e1213 = color_1[3u];
        local_8 = (_e1211 * _e1213);
    }
    let _e1215 = local_8;
    outColor = vec4<f32>(_e1206.x, _e1206.y, _e1206.z, _e1215);
    let _e1220 = outColor;
    param_136 = _e1220;
    wiredWriteTrust_u0028_vf4_u003b((&param_136));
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
