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

fn wired_point_transmission_u0028_f1_u003b_f1_u003b(solid: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    let _e147 = (*solid);
    let _e148 = (*shell);
    return (_e147 * (0.65f + (0.35f * _e148)));
}

fn wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b(depths: ptr<function, vec4<f32>>, weight: ptr<function, vec2<f32>>, z: ptr<function, f32>) -> f32 {
    var a: f32;
    var b: f32;

    let _e150 = (*z);
    let _e152 = (*depths)[0u];
    let _e154 = (*z);
    let _e156 = (*depths)[1u];
    let _e159 = (*weight)[0u];
    a = mix(step(_e150, _e152), step(_e154, _e156), _e159);
    let _e161 = (*z);
    let _e163 = (*depths)[2u];
    let _e165 = (*z);
    let _e167 = (*depths)[3u];
    let _e170 = (*weight)[0u];
    b = mix(step(_e161, _e163), step(_e165, _e167), _e170);
    let _e172 = a;
    let _e173 = b;
    let _e175 = (*weight)[1u];
    return mix(_e172, _e173, _e175);
}

fn pointTaps_u0028_u1_u003b_u1_u003b(i: ptr<function, u32>, stride: ptr<function, u32>) -> vec4<f32> {
    let _e147 = (*i);
    let _e150 = pointDepth.data[_e147];
    let _e151 = (*i);
    let _e155 = pointDepth.data[(_e151 + 1u)];
    let _e156 = (*i);
    let _e157 = (*stride);
    let _e161 = pointDepth.data[(_e156 + _e157)];
    let _e162 = (*i);
    let _e163 = (*stride);
    let _e168 = pointDepth.data[((_e162 + _e163) + 1u)];
    return vec4<f32>(_e150, _e155, _e161, _e168);
}

fn wired_shadow_texel_u0028_vf3_u003b_f1_u003b_f1_u003b(delta_1: ptr<function, vec3<f32>>, slot: ptr<function, f32>, edge_1: ptr<function, f32>) -> vec4<f32> {
    var a_1: vec3<f32>;
    var depth: f32;
    var face: f32;
    var uv_1: vec2<f32>;
    var receiver: f32;
    var phi_906_: bool;

    let _e153 = (*delta_1);
    a_1 = abs(_e153);
    let _e156 = a_1[0u];
    let _e158 = a_1[1u];
    let _e161 = a_1[2u];
    depth = max(max(_e156, _e158), _e161);
    face = 0f;
    let _e164 = a_1[0u];
    let _e166 = a_1[1u];
    let _e167 = (_e164 >= _e166);
    phi_906_ = _e167;
    if _e167 {
        let _e169 = a_1[0u];
        let _e171 = a_1[2u];
        phi_906_ = (_e169 >= _e171);
    }
    let _e174 = phi_906_;
    if _e174 {
        let _e176 = (*delta_1)[0u];
        face = select(0f, 1f, (_e176 < 0f));
        let _e179 = (*delta_1);
        uv_1 = _e179.yz;
    } else {
        let _e182 = a_1[1u];
        let _e184 = a_1[2u];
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
    uv_1 = clamp(((_e198 * ((0.5f * _e199) / max(_e201, 0.001f))) + vec2((0.5f * _e205))), vec2(0.5f), vec2((_e209 - 0.5f)));
    let _e214 = depth;
    let _e215 = depth;
    receiver = (1f - (4f / max(4f, (_e214 - max(1f, (_e215 * 0.025f))))));
    let _e222 = uv_1;
    let _e223 = (*slot);
    let _e225 = face;
    let _e227 = receiver;
    return vec4<f32>(_e222.x, _e222.y, ((_e223 * 6f) + _e225), _e227);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var world: f32;
    var gap: f32;
    var phi_257_: bool;

    let _e152 = (*receiver_1);
    let _e153 = (*bias);
    z_1 = (_e152 - _e153);
    let _e155 = (*worldDepth);
    let _e156 = z_1;
    world = select(1f, 0.88f, (_e155 < _e156));
    let _e159 = (*modelDepth);
    let _e160 = z_1;
    let _e161 = (_e159 >= _e160);
    phi_257_ = _e161;
    if !(_e161) {
        let _e163 = (*worldDepth);
        let _e164 = (*modelDepth);
        let _e166 = (*worldDepth);
        let _e167 = z_1;
        phi_257_ = ((_e163 > _e164) && (_e166 < _e167));
    }
    let _e171 = phi_257_;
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

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell_1: ptr<function, f32>, worldDepth_1: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var world_1: f32;
    var filtered: f32;

    let _e152 = (*worldDepth_1);
    let _e153 = (*receiver_2);
    let _e154 = (*bias_1);
    world_1 = select(1f, 0.88f, (_e152 < (_e153 - _e154)));
    let _e158 = world_1;
    let _e159 = (*shell_1);
    let _e160 = world_1;
    filtered = (_e158 + ((_e159 - _e160) * 0.35f));
    let _e164 = (*opaque);
    let _e165 = filtered;
    let _e167 = (*opaque);
    let _e168 = filtered;
    return select(_e168, _e167, (_e164 < _e165));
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

    let _e181 = (*receiver_3);
    let _e182 = (*bias_2);
    z_2 = (_e181 - _e182);
    let _e184 = (*d00_);
    let _e185 = z_2;
    let _e187 = (*d10_);
    let _e188 = z_2;
    let _e191 = (*d01_);
    let _e192 = z_2;
    let _e195 = (*d11_);
    let _e196 = z_2;
    if ((((_e184 >= _e185) && (_e187 >= _e188)) && (_e191 >= _e192)) && (_e195 >= _e196)) {
        let _e199 = (*worldDepth_2);
        let _e200 = z_2;
        return select(1f, 0.88f, (_e199 < _e200));
    }
    let _e203 = (*worldDepth_2);
    param_9 = _e203;
    let _e204 = (*d00_);
    param_10 = _e204;
    let _e205 = (*receiver_3);
    param_11 = _e205;
    let _e206 = (*bias_2);
    param_12 = _e206;
    let _e207 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    a_2 = _e207;
    let _e208 = (*worldDepth_2);
    param_13 = _e208;
    let _e209 = (*d10_);
    param_14 = _e209;
    let _e210 = (*receiver_3);
    param_15 = _e210;
    let _e211 = (*bias_2);
    param_16 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    b_1 = _e212;
    let _e213 = (*worldDepth_2);
    param_17 = _e213;
    let _e214 = (*d01_);
    param_18 = _e214;
    let _e215 = (*receiver_3);
    param_19 = _e215;
    let _e216 = (*bias_2);
    param_20 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    c = _e217;
    let _e218 = (*worldDepth_2);
    param_21 = _e218;
    let _e219 = (*d11_);
    param_22 = _e219;
    let _e220 = (*receiver_3);
    param_23 = _e220;
    let _e221 = (*bias_2);
    param_24 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24));
    d_1 = _e222;
    let _e223 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e223);
    let _e225 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e225);
    let _e227 = a_2;
    let _e228 = b_1;
    let _e229 = a_2;
    let _e231 = (*x);
    row0_ = (_e227 + ((_e228 - _e229) * _e231));
    let _e234 = c;
    let _e235 = d_1;
    let _e236 = c;
    let _e238 = (*x);
    row1_ = (_e234 + ((_e235 - _e236) * _e238));
    let _e241 = row0_;
    let _e242 = row1_;
    let _e243 = row0_;
    let _e245 = (*y);
    mean = (_e241 + ((_e242 - _e243) * _e245));
    let _e248 = a_2;
    let _e249 = a_2;
    let _e251 = b_1;
    let _e252 = b_1;
    let _e254 = a_2;
    let _e255 = a_2;
    let _e258 = (*x);
    sq0_ = ((_e248 * _e249) + (((_e251 * _e252) - (_e254 * _e255)) * _e258));
    let _e261 = c;
    let _e262 = c;
    let _e264 = d_1;
    let _e265 = d_1;
    let _e267 = c;
    let _e268 = c;
    let _e271 = (*x);
    sq1_ = ((_e261 * _e262) + (((_e264 * _e265) - (_e267 * _e268)) * _e271));
    let _e274 = sq0_;
    let _e275 = sq1_;
    let _e276 = sq0_;
    let _e278 = (*y);
    let _e281 = mean;
    let _e282 = mean;
    variance = ((_e274 + ((_e275 - _e276) * _e278)) - (_e281 * _e282));
    let _e285 = mean;
    let _e286 = variance;
    return (_e285 - (1.75f * _e286));
}

fn wired_iqm_linear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e146 = (*c_1);
    let _e152 = (*c_1);
    let _e155 = (*c_1);
    return select(pow(((_e146 + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e152 / vec3(12.92f)), (_e155 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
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
    let _e167 = (*flags);
    if ((_e167 & 1u) != 0u) {
        let _e170 = (*grid);
        ambient = max(_e170, vec3<f32>(0f, 0f, 0f));
        let _e172 = (*x_1);
        let _e174 = (*n_1)[0u];
        let _e176 = (*y_1);
        let _e178 = (*n_1)[1u];
        let _e181 = (*z_3);
        let _e183 = (*n_1)[2u];
        direct = max((((_e172 * _e174) + (_e176 * _e178)) + (_e181 * _e183)), vec3<f32>(0f, 0f, 0f));
        let _e187 = (*flags);
        if ((_e187 & 4u) != 0u) {
            let _e190 = ambient;
            let _e191 = direct;
            param_25 = clamp((_e190 + _e191), vec3(0f), vec3(1f));
            let _e196 = wired_iqm_linear_u0028_vf3_u003b((&param_25));
            direct = _e196;
            let _e197 = ambient;
            param_26 = clamp(_e197, vec3(0f), vec3(1f));
            let _e201 = wired_iqm_linear_u0028_vf3_u003b((&param_26));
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
    let _e235 = (*x_1);
    let _e236 = luma;
    let _e238 = (*y_1);
    let _e239 = luma;
    let _e241 = (*z_3);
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
    param_27 = _e253;
    let _e254 = (*v_1);
    param_28 = _e254;
    let _e255 = l_1;
    param_29 = _e255;
    let _e256 = (*base_1);
    param_30 = _e256;
    let _e257 = (*orm_2);
    param_31 = _e257;
    let _e258 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_27), (&param_28), (&param_29), (&param_30), (&param_31));
    let _e259 = direct;
    return (_e252 + (_e258 * _e259));
}

fn wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b(n_2: ptr<function, vec3<f32>>, mapped: ptr<function, vec3<f32>>, dx: ptr<function, vec3<f32>>, dy: ptr<function, vec3<f32>>, du: ptr<function, vec2<f32>>, dv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var orient: f32;
    var t: vec3<f32>;
    var b_2: vec3<f32>;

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
    b_2 = cross(_e191, _e192);
    let _e194 = b_2;
    let _e195 = (*dy);
    let _e197 = (*du)[0u];
    let _e199 = (*dx);
    let _e201 = (*dv)[0u];
    let _e204 = orient;
    let _e209 = b_2;
    b_2 = (_e209 * -(sign(dot(_e194, (((_e195 * _e197) - (_e199 * _e201)) * _e204)))));
    let _e211 = t;
    let _e213 = (*mapped)[0u];
    let _e215 = b_2;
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
    var param_32: vec2<f32>;

    let _e150 = (*encodedDirection);
    param_32 = _e150;
    let _e151 = wired_lighting_decode_oct_u0028_vf2_u003b((&param_32));
    dominantDirection = _e151;
    let _e152 = (*radiance_1);
    let _e154 = (*materialNormal);
    let _e156 = dominantDirection;
    return (max(_e152, vec3<f32>(0f, 0f, 0f)) * max(dot(normalize(_e154), _e156), 0f));
}

fn wired_iqm_paint_u0028_vf4_u003b_vf3_u003b(texel: ptr<function, vec4<f32>>, tint: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_33: vec3<f32>;

    let _e148 = (*texel);
    let _e150 = (*tint);
    param_33 = _e150;
    let _e151 = wired_iqm_linear_u0028_vf3_u003b((&param_33));
    let _e153 = (*texel)[3u];
    return (_e148.xyz * mix(vec3<f32>(1f, 1f, 1f), _e151, vec3(_e153)));
}

fn wired_display_visibility_u0028_vf3_u003b(sceneColor: ptr<function, vec3<f32>>) -> vec3<f32> {
    var exposed: vec3<f32>;
    var luminance: f32;
    var curved: f32;
    var phi_599_: bool;
    var phi_606_: bool;

    let _e149 = (*sceneColor);
    let _e153 = productDraw.viewForward[3u];
    exposed = (max(_e149, vec3<f32>(0f, 0f, 0f)) * _e153);
    let _e155 = exposed;
    luminance = dot(_e155, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e157 = luminance;
    let _e158 = (_e157 > 0f);
    phi_599_ = _e158;
    if _e158 {
        let _e159 = luminance;
        let _e162 = productDraw.viewUp[3u];
        phi_599_ = (_e159 < _e162);
    }
    let _e165 = phi_599_;
    phi_606_ = _e165;
    if _e165 {
        let _e168 = productDraw.viewLeft[3u];
        phi_606_ = (_e168 != 1f);
    }
    let _e171 = phi_606_;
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
    var a_3: vec3<f32>;
    var face_1: u32;
    var uv_2: vec2<f32>;
    var phi_461_: bool;

    let _e149 = (*dir_1);
    a_3 = abs(_e149);
    let _e152 = a_3[0u];
    let _e154 = a_3[1u];
    let _e155 = (_e152 >= _e154);
    phi_461_ = _e155;
    if _e155 {
        let _e157 = a_3[0u];
        let _e159 = a_3[2u];
        phi_461_ = (_e157 >= _e159);
    }
    let _e162 = phi_461_;
    if _e162 {
        let _e164 = (*dir_1)[0u];
        if (_e164 >= 0f) {
            face_1 = 0u;
            let _e167 = (*dir_1)[2u];
            let _e170 = (*dir_1)[1u];
            let _e174 = a_3[0u];
            uv_2 = (vec2<f32>(-(_e167), -(_e170)) / vec2(_e174));
        } else {
            face_1 = 1u;
            let _e178 = (*dir_1)[2u];
            let _e180 = (*dir_1)[1u];
            let _e184 = a_3[0u];
            uv_2 = (vec2<f32>(_e178, -(_e180)) / vec2(_e184));
        }
    } else {
        let _e188 = a_3[1u];
        let _e190 = a_3[2u];
        if (_e188 >= _e190) {
            let _e193 = (*dir_1)[1u];
            if (_e193 >= 0f) {
                face_1 = 2u;
                let _e196 = (*dir_1)[0u];
                let _e198 = (*dir_1)[2u];
                let _e201 = a_3[1u];
                uv_2 = (vec2<f32>(_e196, _e198) / vec2(_e201));
            } else {
                face_1 = 3u;
                let _e205 = (*dir_1)[0u];
                let _e207 = (*dir_1)[2u];
                let _e211 = a_3[1u];
                uv_2 = (vec2<f32>(_e205, -(_e207)) / vec2(_e211));
            }
        } else {
            let _e215 = (*dir_1)[2u];
            if (_e215 >= 0f) {
                face_1 = 4u;
                let _e218 = (*dir_1)[0u];
                let _e220 = (*dir_1)[1u];
                let _e224 = a_3[2u];
                uv_2 = (vec2<f32>(_e218, -(_e220)) / vec2(_e224));
            } else {
                face_1 = 5u;
                let _e228 = (*dir_1)[0u];
                let _e231 = (*dir_1)[1u];
                let _e235 = a_3[2u];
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
    var param_34: vec3<f32>;

    let _e150 = (*direction);
    param_34 = _e150;
    let _e151 = wired_sky_cube_uv_layer_u0028_vf3_u003b((&param_34));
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
        param_35 = _e198;
        param_36 = 4f;
        let _e199 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_35), (&param_36));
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
            param_37 = _e209;
            param_38 = 7f;
            let _e210 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_37), (&param_38));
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
        x_2 = min((u32(_e171) / 16u), (_e175 - 1u));
        let _e179 = gl_FragCoord_1[1u];
        let _e183 = grid_1[1u];
        y_2 = min((u32(_e179) / 16u), (_e183 - 1u));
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
        z_4 = min(u32((_e208 * f32(_e210))), (_e215 - 1u));
        let _e220 = productDraw.atmosphereFroxelGrid[3u];
        let _e221 = z_4;
        let _e223 = grid_1[1u];
        let _e225 = y_2;
        let _e228 = grid_1[0u];
        let _e231 = x_2;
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
    param_39 = _e285.xyz;
    param_40 = normalize((_e278 - _e280.xyz));
    let _e287 = wired_aerial_inscatter_u0028_vf3_u003b_vf3_u003b((&param_39), (&param_40));
    inscatter = _e287;
    let _e288 = inscatter;
    let _e289 = transmittance;
    let _e291 = (_e288 * (1f - _e289));
    let _e292 = transmittance;
    return vec4<f32>(_e291.x, _e291.y, _e291.z, _e292);
}

fn wired_ui_coverage_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> f32 {
    var d_2: f32;

    let _e148 = (*rgb)[0u];
    let _e150 = (*rgb)[1u];
    let _e153 = (*rgb)[0u];
    let _e155 = (*rgb)[1u];
    let _e158 = (*rgb)[2u];
    d_2 = (max(min(_e148, _e150), min(max(_e153, _e155), _e158)) - 0.5f);
    let _e162 = d_2;
    let _e163 = d_2;
    let _e164 = fwidth(_e163);
    return clamp(((_e162 / max(_e164, 0.0009765625f)) + 0.5f), 0f, 1f);
}

fn main_1() {
    var base_2: vec4<f32>;
    var param_41: vec3<f32>;
    var linearColor: vec3<f32>;
    var param_42: vec4<f32>;
    var direction_1: vec3<f32>;
    var current: vec3<f32>;
    var param_43: vec3<f32>;
    var param_44: f32;
    var previous: vec3<f32>;
    var param_45: vec3<f32>;
    var param_46: f32;
    var direction_2: vec3<f32>;
    var physicalUv: vec2<f32>;
    var physical_1: vec3<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;
    var param_49: f32;
    var param_50: vec3<f32>;
    var param_51: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec4<f32>;
    var alphaMode: i32;
    var iqmFlags: u32;
    var tint_1: vec3<f32>;
    var param_54: vec4<f32>;
    var param_55: vec3<f32>;
    var localSh: vec3<f32>;
    var address: vec3<f32>;
    var radiance_2: vec3<f32>;
    var encodedDirection_1: vec2<f32>;
    var lighting: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: vec2<f32>;
    var param_58: vec3<f32>;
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
    var param_59: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: vec3<f32>;
    var param_62: vec3<f32>;
    var param_63: vec2<f32>;
    var param_64: vec2<f32>;
    var param_65: vec3<f32>;
    var param_66: u32;
    var param_67: vec3<f32>;
    var param_68: vec3<f32>;
    var param_69: vec3<f32>;
    var param_70: vec3<f32>;
    var param_71: vec3<f32>;
    var param_72: vec3<f32>;
    var param_73: vec3<f32>;
    var metallic: f32;
    var roughness: f32;
    var occlusion: f32;
    var environmentBlend: f32;
    var normal_1: vec3<f32>;
    var viewDirection: vec3<f32>;
    var reflected: vec3<f32>;
    var currentSpecular: vec3<f32>;
    var param_74: vec3<f32>;
    var param_75: f32;
    var previousSpecular: vec3<f32>;
    var param_76: vec3<f32>;
    var param_77: f32;
    var f0_2: vec3<f32>;
    var nDotV: f32;
    var fresnel: vec3<f32>;
    var specularIbl: vec3<f32>;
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
    var param_78: f32;
    var param_79: f32;
    var param_80: f32;
    var param_81: f32;
    var param_82: f32;
    var param_83: f32;
    var param_84: f32;
    var param_85: f32;
    var param_86: f32;
    var shell_2: f32;
    var param_87: f32;
    var param_88: f32;
    var param_89: f32;
    var param_90: f32;
    var param_91: f32;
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
    var viewDir_2: vec3<f32>;
    var n_4: vec3<f32>;
    var i_2: i32;
    var source_1: vec4<f32>;
    var transmission: f32;
    var endpoint_1: vec4<f32>;
    var edge_2: f32;
    var q_1: vec4<f32>;
    var param_105: vec3<f32>;
    var param_106: f32;
    var param_107: f32;
    var base_3: vec2<f32>;
    var weight_1: vec2<f32>;
    var bit: u32;
    var i0_: u32;
    var posed: u32;
    var stride_1: u32;
    var depths_1: vec4<f32>;
    var param_108: u32;
    var param_109: u32;
    var param_110: u32;
    var param_111: u32;
    var solid_1: f32;
    var param_112: vec4<f32>;
    var param_113: vec2<f32>;
    var param_114: f32;
    var shell_3: f32;
    var param_115: u32;
    var param_116: u32;
    var param_117: vec4<f32>;
    var param_118: vec2<f32>;
    var param_119: f32;
    var param_120: f32;
    var param_121: f32;
    var param_122: vec4<f32>;
    var param_123: vec4<f32>;
    var param_124: vec4<f32>;
    var param_125: vec3<f32>;
    var param_126: vec3<f32>;
    var param_127: vec3<f32>;
    var param_128: vec3<f32>;
    var param_129: vec3<f32>;
    var media: vec4<f32>;
    var local_6: vec3<f32>;
    var param_130: vec3<f32>;
    var local_7: f32;
    var param_131: vec4<f32>;
    var phi_2002_: bool;
    var phi_2043_: bool;
    var phi_2103_: bool;
    var phi_2165_: bool;
    var phi_2272_: bool;
    var phi_2544_: bool;
    var phi_2581_: bool;
    var phi_2588_: bool;
    var phi_2813_: bool;

    let _e308 = texCoord_1;
    let _e309 = textureSample(baseTexture, baseSampler, _e308);
    base_2 = _e309;
    let _e312 = productMaterial.beamFlags[1u];
    if (_e312 != 0u) {
        let _e314 = base_2;
        param_41 = _e314.xyz;
        let _e316 = wired_ui_coverage_u0028_vf3_u003b((&param_41));
        base_2 = vec4<f32>(1f, 1f, 1f, _e316);
    }
    let _e320 = productMaterial.beamFlags[0u];
    if (_e320 != 0u) {
        let _e322 = color_1;
        let _e329 = color_1;
        let _e333 = color_1;
        linearColor = select(pow(((_e322.xyz + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e329.xyz / vec3(12.92f)), (_e333.xyz <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
        let _e337 = base_2;
        let _e339 = linearColor;
        let _e341 = wired_atmosphere_sample_u0028_();
        let _e343 = ((_e337.xyz * _e339) * _e341.w);
        let _e345 = base_2[3u];
        let _e347 = color_1[3u];
        outColor = vec4<f32>(_e343.x, _e343.y, _e343.z, (_e345 * _e347));
        let _e353 = outColor;
        param_42 = _e353;
        wiredWriteTrust_u0028_vf4_u003b((&param_42));
        return;
    }
    let _e356 = productDraw.atmosphereHeightSky[3u];
    let _e357 = (_e356 > 0.5f);
    phi_2002_ = _e357;
    if _e357 {
        let _e360 = productDraw.emissiveRadiance[3u];
        phi_2002_ = (_e360 >= 0f);
    }
    let _e363 = phi_2002_;
    if _e363 {
        let _e364 = worldPosition_1;
        let _e366 = productDraw.atmosphereEyeDensity;
        direction_1 = normalize((_e364 - _e366.xyz));
        let _e370 = direction_1;
        param_43 = _e370;
        param_44 = 0f;
        let _e371 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_43), (&param_44));
        current = _e371;
        let _e372 = direction_1;
        param_45 = _e372;
        param_46 = 0f;
        let _e373 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_45), (&param_46));
        previous = _e373;
        let _e374 = previous;
        let _e375 = current;
        let _e378 = productDraw.emissiveRadiance[3u];
        let _e381 = mix(_e374, _e375, vec3(clamp(_e378, 0f, 1f)));
        base_2 = vec4<f32>(_e381.x, _e381.y, _e381.z, 1f);
    }
    let _e388 = productDraw.atmosphereHeightSky[3u];
    let _e389 = (_e388 > 0.5f);
    phi_2043_ = _e389;
    if _e389 {
        let _e392 = productDraw.atmosphereHeightSky[2u];
        phi_2043_ = (_e392 > 0f);
    }
    let _e395 = phi_2043_;
    if _e395 {
        let _e396 = worldPosition_1;
        let _e398 = productDraw.atmosphereEyeDensity;
        direction_2 = normalize((_e396 - _e398.xyz));
        let _e403 = direction_2[1u];
        let _e405 = direction_2[0u];
        let _e410 = direction_2[2u];
        physicalUv = vec2<f32>(((atan2(_e403, _e405) / 6.2831855f) + 0.5f), ((asin(clamp(_e410, -1f, 1f)) / 3.1415927f) + 0.5f));
        let _e416 = physicalUv;
        let _e417 = textureSample(physicalSkyTexture, physicalSkySampler, _e416);
        physical_1 = _e417.xyz;
        let _e421 = productDraw.atmosphereHeightSky[2u];
        let _e423 = base_2;
        param_47 = _e423.xyz;
        let _e425 = physical_1;
        param_48 = _e425;
        param_49 = clamp(_e421, 0f, 1f);
        let _e426 = wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_47), (&param_48), (&param_49));
        param_50 = _e426;
        let _e427 = wired_display_visibility_u0028_vf3_u003b((&param_50));
        outColor = vec4<f32>(_e427.x, _e427.y, _e427.z, 1f);
        let _e432 = outColor;
        param_51 = _e432;
        wiredWriteTrust_u0028_vf4_u003b((&param_51));
        return;
    }
    let _e435 = productDraw.atmosphereHeightSky[3u];
    let _e436 = (_e435 > 0.5f);
    phi_2103_ = _e436;
    if _e436 {
        let _e439 = productDraw.emissiveRadiance[3u];
        phi_2103_ = (_e439 >= 0f);
    }
    let _e442 = phi_2103_;
    if _e442 {
        let _e443 = base_2;
        param_52 = _e443.xyz;
        let _e445 = wired_display_visibility_u0028_vf3_u003b((&param_52));
        outColor = vec4<f32>(_e445.x, _e445.y, _e445.z, 1f);
        let _e450 = outColor;
        param_53 = _e450;
        wiredWriteTrust_u0028_vf4_u003b((&param_53));
        return;
    }
    let _e453 = productDraw.viewportAlpha[2u];
    alphaMode = i32((_e453 + 0.5f));
    let _e459 = productDraw.localSh[0i][3u];
    iqmFlags = u32(_e459);
    let _e461 = iqmFlags;
    if ((_e461 & 65536u) != 0u) {
        let _e467 = productDraw.localSh[1i][3u];
        let _e471 = productDraw.localSh[2i][3u];
        let _e475 = productDraw.localSh[3i][3u];
        tint_1 = vec3<f32>(_e467, _e471, _e475);
        let _e477 = base_2;
        param_54 = _e477;
        let _e478 = tint_1;
        param_55 = _e478;
        let _e479 = wired_iqm_paint_u0028_vf4_u003b_vf3_u003b((&param_54), (&param_55));
        base_2 = vec4<f32>(_e479.x, _e479.y, _e479.z, 1f);
    } else {
        let _e485 = productMaterial.baseColor;
        let _e486 = base_2;
        base_2 = (_e486 * _e485);
    }
    let _e488 = alphaMode;
    let _e489 = (_e488 == 1i);
    phi_2165_ = _e489;
    if _e489 {
        let _e491 = base_2[3u];
        let _e494 = productDraw.viewportAlpha[3u];
        phi_2165_ = (_e491 < _e494);
    }
    let _e497 = phi_2165_;
    if _e497 {
        discard;
    }
    let _e500 = productDraw.localSh[0i];
    let _e504 = productDraw.localSh[1i];
    let _e507 = worldNormal_1[0u];
    let _e512 = productDraw.localSh[2i];
    let _e515 = worldNormal_1[1u];
    let _e520 = productDraw.localSh[3i];
    let _e523 = worldNormal_1[2u];
    localSh = max((((_e500.xyz + (_e504.xyz * _e507)) + (_e512.xyz * _e515)) + (_e520.xyz * _e523)), vec3<f32>(0f, 0f, 0f));
    let _e529 = productDraw.staticLighting[0u];
    if (_e529 == 2u) {
        let _e531 = lightmapCoord_1;
        let _e534 = productDraw.staticLighting[1u];
        address = vec3<f32>(_e531.x, _e531.y, f32(_e534));
        let _e539 = address;
        let _e545 = textureSample(staticRadianceTexture, staticRadianceSampler, vec2<f32>(_e539.x, _e539.y), i32(_e539.z));
        radiance_2 = _e545.xyz;
        let _e547 = address;
        let _e553 = textureSample(staticDirectionTexture, staticDirectionSampler, vec2<f32>(_e547.x, _e547.y), i32(_e547.z));
        encodedDirection_1 = _e553.xy;
        let _e557 = productDraw.staticLighting[2u];
        if (_e557 == 2u) {
            let _e559 = encodedDirection_1;
            encodedDirection_1 = ((_e559 * 0.5f) + vec2(0.5f));
        }
        let _e563 = radiance_2;
        param_56 = _e563;
        let _e564 = encodedDirection_1;
        param_57 = _e564;
        let _e565 = worldNormal_1;
        param_58 = _e565;
        let _e566 = wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b((&param_56), (&param_57), (&param_58));
        lighting = _e566;
        let _e569 = productDraw.staticLighting[3u];
        if (_e569 != 0u) {
            let _e571 = address;
            let _e577 = textureSample(staticVisibilityTexture, staticVisibilitySampler, vec2<f32>(_e571.x, _e571.y), i32(_e571.z));
            let _e579 = lighting;
            lighting = (_e579 * _e577.x);
        }
    } else {
        let _e583 = productDraw.staticLighting[0u];
        let _e584 = (_e583 == 1u);
        phi_2272_ = _e584;
        if !(_e584) {
            let _e588 = productDraw.projectionLightmap[3u];
            phi_2272_ = (_e588 >= 0.5f);
        }
        let _e591 = phi_2272_;
        if _e591 {
            let _e592 = lightmapCoord_1;
            let _e593 = textureSample(lightmapTexture, lightmapSampler, _e592);
            let _e597 = productDraw.projectionLightmap[3u];
            boosted = (_e593.xyz * max(_e597, 1f));
            let _e601 = boosted[0u];
            let _e603 = boosted[1u];
            let _e605 = boosted[2u];
            peak = max(_e601, max(_e603, _e605));
            let _e608 = peak;
            if (_e608 > 1f) {
                let _e610 = boosted;
                let _e611 = peak;
                local_5 = (_e610 / vec3(_e611));
            } else {
                let _e614 = boosted;
                local_5 = _e614;
            }
            let _e615 = local_5;
            lighting = _e615;
        } else {
            let _e619 = productDraw.localSh[0i][3u];
            let _e621 = localSh;
            lighting = select(vec3<f32>(1f, 1f, 1f), _e621, vec3((_e619 >= 0.5f)));
        }
    }
    let _e624 = base_2;
    let _e626 = lighting;
    let _e628 = color_1;
    let _e631 = base_2;
    let _e634 = productDraw.emissiveRadiance;
    lit_1 = (((_e624.xyz * _e626) * _e628.xyz) + (_e631.xyz * _e634.xyz));
    let _e638 = worldNormal_1;
    surfaceNormal = normalize(_e638);
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    let _e640 = iqmFlags;
    if ((_e640 & 262144u) != 0u) {
        let _e643 = iqmFlags;
        if ((_e643 & 131072u) != 0u) {
            let _e646 = texCoord_1;
            let _e647 = dpdx(_e646);
            du_1 = _e647;
            let _e648 = texCoord_1;
            let _e649 = dpdy(_e648);
            dv_1 = _e649;
            scale_1 = vec2<f32>(0.5f, 1f);
            let _e650 = texCoord_1;
            let _e652 = scale_1;
            uv_3 = (fract(_e650) * _e652);
            let _e654 = uv_3;
            let _e655 = du_1;
            let _e656 = scale_1;
            let _e658 = dv_1;
            let _e659 = scale_1;
            let _e661 = textureSampleGrad(lightmapTexture, lightmapSampler, _e654, (_e655 * _e656), (_e658 * _e659));
            mapped_1 = ((_e661.xyz * 2f) - vec3(1f));
            let _e666 = uv_3;
            let _e668 = du_1;
            let _e669 = scale_1;
            let _e671 = dv_1;
            let _e672 = scale_1;
            let _e674 = textureSampleGrad(lightmapTexture, lightmapSampler, (_e666 + vec2<f32>(0.5f, 0f)), (_e668 * _e669), (_e671 * _e672));
            orm_3 = _e674.xyz;
            let _e676 = worldPosition_1;
            let _e677 = dpdx(_e676);
            let _e678 = worldPosition_1;
            let _e679 = dpdy(_e678);
            let _e680 = surfaceNormal;
            param_59 = _e680;
            let _e681 = mapped_1;
            param_60 = _e681;
            param_61 = _e677;
            param_62 = _e679;
            let _e682 = du_1;
            param_63 = _e682;
            let _e683 = dv_1;
            param_64 = _e683;
            let _e684 = wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b((&param_59), (&param_60), (&param_61), (&param_62), (&param_63), (&param_64));
            surfaceNormal = _e684;
        }
        let _e686 = productDraw.viewOriginDrawSpace;
        let _e688 = worldPosition_1;
        let _e691 = base_2;
        param_65 = _e691.xyz;
        let _e693 = iqmFlags;
        param_66 = _e693;
        let _e694 = surfaceNormal;
        param_67 = _e694;
        param_68 = normalize((_e686.xyz - _e688));
        let _e695 = orm_3;
        param_69 = _e695;
        let _e698 = productDraw.localSh[0i];
        param_70 = _e698.xyz;
        let _e702 = productDraw.localSh[1i];
        param_71 = _e702.xyz;
        let _e706 = productDraw.localSh[2i];
        param_72 = _e706.xyz;
        let _e710 = productDraw.localSh[3i];
        param_73 = _e710.xyz;
        let _e712 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_65), (&param_66), (&param_67), (&param_68), (&param_69), (&param_70), (&param_71), (&param_72), (&param_73));
        lit_1 = _e712;
    }
    let _e715 = productMaterial.factors[0u];
    if (_e715 >= 0f) {
        let _e719 = productMaterial.factors[0u];
        metallic = clamp(_e719, 0f, 1f);
        let _e723 = productMaterial.factors[1u];
        roughness = clamp(_e723, 0f, 1f);
        let _e727 = productMaterial.factors[2u];
        occlusion = clamp(_e727, 0f, 1f);
        let _e731 = productMaterial.factors[3u];
        environmentBlend = clamp(_e731, 0f, 1f);
        let _e733 = worldNormal_1;
        normal_1 = normalize(_e733);
        let _e736 = productDraw.atmosphereEyeDensity;
        let _e738 = worldPosition_1;
        viewDirection = normalize((_e736.xyz - _e738));
        let _e741 = viewDirection;
        let _e743 = normal_1;
        reflected = reflect(-(_e741), _e743);
        let _e745 = roughness;
        let _e746 = textureNumLevels(currentSkyRadianceTexture);
        let _e751 = reflected;
        param_74 = _e751;
        param_75 = (_e745 * f32((i32(_e746) - 1i)));
        let _e752 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_74), (&param_75));
        currentSpecular = _e752;
        let _e753 = roughness;
        let _e754 = textureNumLevels(previousSkyRadianceTexture);
        let _e759 = reflected;
        param_76 = _e759;
        param_77 = (_e753 * f32((i32(_e754) - 1i)));
        let _e760 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_76), (&param_77));
        previousSpecular = _e760;
        let _e761 = base_2;
        let _e763 = metallic;
        f0_2 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e761.xyz, vec3(_e763));
        let _e766 = normal_1;
        let _e767 = viewDirection;
        nDotV = max(dot(_e766, _e767), 0f);
        let _e770 = f0_2;
        let _e771 = f0_2;
        let _e774 = nDotV;
        fresnel = (_e770 + ((vec3(1f) - _e771) * pow((1f - _e774), 5f)));
        let _e779 = previousSpecular;
        let _e780 = currentSpecular;
        let _e781 = environmentBlend;
        let _e784 = fresnel;
        specularIbl = (mix(_e779, _e780, vec3(_e781)) * _e784);
        let _e786 = specularIbl;
        let _e787 = occlusion;
        let _e789 = lit_1;
        lit_1 = (_e789 + (_e786 * _e787));
    }
    let _e793 = productDraw.viewOriginDrawSpace[3u];
    let _e794 = (_e793 < 0.5f);
    phi_2544_ = _e794;
    if _e794 {
        let _e797 = pointDepth.config[2u];
        phi_2544_ = (_e797 > 0f);
    }
    let _e800 = phi_2544_;
    if _e800 {
        c_2 = 0i;
        loop {
            let _e801 = c_2;
            if (_e801 < 3i) {
                let _e803 = c_2;
                let _e806 = pointDepth.cascade[_e803];
                let _e807 = worldPosition_1;
                p = (_e806 * vec4<f32>(_e807.x, _e807.y, _e807.z, 1f)).xyz;
                let _e815 = p[0u];
                let _e818 = p[1u];
                let _e821 = (max(abs(_e815), abs(_e818)) >= 0.99f);
                phi_2581_ = _e821;
                if !(_e821) {
                    let _e824 = p[2u];
                    phi_2581_ = (_e824 <= 0f);
                }
                let _e827 = phi_2581_;
                phi_2588_ = _e827;
                if !(_e827) {
                    let _e830 = p[2u];
                    phi_2588_ = (_e830 >= 1f);
                }
                let _e833 = phi_2588_;
                if _e833 {
                    continue;
                }
                let _e835 = p[0u];
                let _e837 = p[1u];
                texel_1 = ((vec2<f32>(_e835, -(_e837)) + vec2(1f)) * 256f);
                let _e843 = texel_1;
                xy = vec2<u32>(_e843);
                let _e845 = c_2;
                tile = (1179648u + (bitcast<u32>(_e845) * 262144u));
                let _e849 = tile;
                let _e851 = xy[1u];
                let _e855 = xy[0u];
                let _e859 = pointDepth.data[((_e849 + (_e851 * 512u)) + _e855)];
                world_2 = _e859;
                let _e860 = c_2;
                let _e861 = c_2;
                bias_3 = ((1.5f + (f32((_e860 * _e861)) * 2f)) / 8192f);
                let _e869 = pointDepth.config[1u];
                if (_e869 > 0f) {
                    let _e871 = texel_1;
                    q = vec2<u32>((_e871 - vec2(0.5f)));
                    let _e875 = texel_1;
                    f_1 = fract((_e875 - vec2(0.5f)));
                    let _e879 = tile;
                    let _e882 = q[1u];
                    let _e886 = q[0u];
                    i_1 = (((_e879 + 786432u) + (_e882 * 512u)) + _e886);
                    let _e888 = i_1;
                    let _e889 = i_1;
                    let _e891 = i_1;
                    let _e893 = i_1;
                    let _e896 = world_2;
                    param_78 = _e896;
                    let _e899 = pointDepth.data[_e888];
                    param_79 = _e899;
                    let _e902 = pointDepth.data[(_e889 + 1u)];
                    param_80 = _e902;
                    let _e905 = pointDepth.data[(_e891 + 512u)];
                    param_81 = _e905;
                    let _e908 = pointDepth.data[((_e893 + 512u) + 1u)];
                    param_82 = _e908;
                    let _e910 = f_1[0u];
                    param_83 = _e910;
                    let _e912 = f_1[1u];
                    param_84 = _e912;
                    let _e914 = p[2u];
                    param_85 = _e914;
                    let _e915 = bias_3;
                    param_86 = _e915;
                    let _e916 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_78), (&param_79), (&param_80), (&param_81), (&param_82), (&param_83), (&param_84), (&param_85), (&param_86));
                    opaque_1 = _e916;
                    let _e919 = pointDepth.config[3u];
                    if (_e919 > 0f) {
                        let _e921 = i_1;
                        i_1 = (_e921 + 786432u);
                        let _e923 = i_1;
                        let _e924 = i_1;
                        let _e926 = i_1;
                        let _e928 = i_1;
                        let _e931 = world_2;
                        param_87 = _e931;
                        let _e934 = pointDepth.data[_e923];
                        param_88 = _e934;
                        let _e937 = pointDepth.data[(_e924 + 1u)];
                        param_89 = _e937;
                        let _e940 = pointDepth.data[(_e926 + 512u)];
                        param_90 = _e940;
                        let _e943 = pointDepth.data[((_e928 + 512u) + 1u)];
                        param_91 = _e943;
                        let _e945 = f_1[0u];
                        param_92 = _e945;
                        let _e947 = f_1[1u];
                        param_93 = _e947;
                        let _e949 = p[2u];
                        param_94 = _e949;
                        let _e950 = bias_3;
                        param_95 = _e950;
                        let _e951 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_87), (&param_88), (&param_89), (&param_90), (&param_91), (&param_92), (&param_93), (&param_94), (&param_95));
                        shell_2 = _e951;
                        let _e952 = opaque_1;
                        param_96 = _e952;
                        let _e953 = shell_2;
                        param_97 = _e953;
                        let _e954 = world_2;
                        param_98 = _e954;
                        let _e956 = p[2u];
                        param_99 = _e956;
                        let _e957 = bias_3;
                        param_100 = _e957;
                        let _e958 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_96), (&param_97), (&param_98), (&param_99), (&param_100));
                        opaque_1 = _e958;
                    }
                    let _e959 = opaque_1;
                    let _e960 = lit_1;
                    lit_1 = (_e960 * _e959);
                } else {
                    let _e962 = world_2;
                    param_101 = _e962;
                    param_102 = 1f;
                    let _e964 = p[2u];
                    param_103 = _e964;
                    let _e965 = bias_3;
                    param_104 = _e965;
                    let _e966 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_101), (&param_102), (&param_103), (&param_104));
                    let _e967 = lit_1;
                    lit_1 = (_e967 * _e966);
                }
                break;
            } else {
                break;
            }
            continuing {
                let _e969 = c_2;
                c_2 = (_e969 + 1i);
            }
        }
    }
    let _e974 = productMaterial.directLights[0i][3u];
    if (_e974 > 0f) {
        let _e977 = productDraw.viewOriginDrawSpace;
        let _e979 = worldPosition_1;
        viewDir_2 = normalize((_e977.xyz - _e979));
        let _e982 = surfaceNormal;
        n_4 = _e982;
        i_2 = 0i;
        loop {
            let _e983 = i_2;
            if (_e983 < 12i) {
                let _e985 = i_2;
                let _e988 = productMaterial.directLights[_e985];
                source_1 = _e988;
                let _e990 = source_1[3u];
                if (_e990 <= 0f) {
                    break;
                }
                transmission = 1f;
                let _e992 = i_2;
                let _e996 = productMaterial.directLights[(_e992 + 2i)];
                endpoint_1 = _e996;
                let _e998 = endpoint_1[3u];
                let _e999 = (_e998 == 0f);
                phi_2813_ = _e999;
                if _e999 {
                    let _e1001 = endpoint_1[0u];
                    phi_2813_ = (_e1001 > 0f);
                }
                let _e1004 = phi_2813_;
                if _e1004 {
                    let _e1007 = pointDepth.config[0u];
                    edge_2 = _e1007;
                    let _e1008 = worldPosition_1;
                    let _e1009 = source_1;
                    let _e1013 = endpoint_1[0u];
                    param_105 = (_e1008 - _e1009.xyz);
                    param_106 = (_e1013 - 1f);
                    let _e1015 = edge_2;
                    param_107 = _e1015;
                    let _e1016 = wired_shadow_texel_u0028_vf3_u003b_f1_u003b_f1_u003b((&param_105), (&param_106), (&param_107));
                    q_1 = _e1016;
                    let _e1017 = q_1;
                    let _e1022 = edge_2;
                    base_3 = min(floor((_e1017.xy - vec2(0.5f))), vec2((_e1022 - 2f)));
                    let _e1026 = q_1;
                    let _e1030 = base_3;
                    weight_1 = ((_e1026.xy - vec2(0.5f)) - _e1030);
                    let _e1033 = q_1[2u];
                    bit = (1u << bitcast<u32>(u32(_e1033)));
                    let _e1038 = q_1[2u];
                    let _e1042 = base_3[1u];
                    let _e1043 = edge_2;
                    let _e1046 = base_3[0u];
                    i0_ = ((u32(_e1038) * 16384u) + u32(((_e1042 * _e1043) + _e1046)));
                    let _e1050 = i0_;
                    let _e1053 = q_1[2u];
                    posed = ((_e1050 + 393216u) + (u32(_e1053) * 16384u));
                    let _e1057 = edge_2;
                    stride_1 = u32(_e1057);
                    let _e1059 = i0_;
                    param_108 = _e1059;
                    let _e1060 = stride_1;
                    param_109 = _e1060;
                    let _e1061 = pointTaps_u0028_u1_u003b_u1_u003b((&param_108), (&param_109));
                    depths_1 = _e1061;
                    let _e1064 = pointDepth.config[1u];
                    let _e1068 = bit;
                    if ((u32(max((_e1064 - 1f), 0f)) & _e1068) != 0u) {
                        let _e1071 = depths_1;
                        let _e1072 = posed;
                        param_110 = _e1072;
                        let _e1073 = stride_1;
                        param_111 = _e1073;
                        let _e1074 = pointTaps_u0028_u1_u003b_u1_u003b((&param_110), (&param_111));
                        depths_1 = min(_e1071, _e1074);
                    }
                    let _e1076 = depths_1;
                    param_112 = _e1076;
                    let _e1077 = weight_1;
                    param_113 = _e1077;
                    let _e1079 = q_1[3u];
                    param_114 = _e1079;
                    let _e1080 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_112), (&param_113), (&param_114));
                    solid_1 = _e1080;
                    shell_3 = 1f;
                    let _e1083 = pointDepth.config[3u];
                    let _e1087 = bit;
                    if ((u32(max((_e1083 - 1f), 0f)) & _e1087) != 0u) {
                        let _e1090 = posed;
                        let _e1091 = stride_1;
                        let _e1092 = stride_1;
                        param_115 = (_e1090 + (_e1091 * _e1092));
                        let _e1095 = stride_1;
                        param_116 = _e1095;
                        let _e1096 = pointTaps_u0028_u1_u003b_u1_u003b((&param_115), (&param_116));
                        param_117 = _e1096;
                        let _e1097 = weight_1;
                        param_118 = _e1097;
                        let _e1099 = q_1[3u];
                        param_119 = _e1099;
                        let _e1100 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_117), (&param_118), (&param_119));
                        shell_3 = _e1100;
                    }
                    let _e1101 = solid_1;
                    param_120 = _e1101;
                    let _e1102 = shell_3;
                    param_121 = _e1102;
                    let _e1103 = wired_point_transmission_u0028_f1_u003b_f1_u003b((&param_120), (&param_121));
                    transmission = _e1103;
                }
                let _e1104 = transmission;
                let _e1105 = i_2;
                let _e1107 = i_2;
                let _e1109 = source_1;
                param_122 = _e1109;
                let _e1112 = productMaterial.directLights[(_e1105 + 1i)];
                param_123 = _e1112;
                let _e1115 = productMaterial.directLights[(_e1107 + 2i)];
                param_124 = _e1115;
                let _e1116 = worldPosition_1;
                param_125 = _e1116;
                let _e1117 = n_4;
                param_126 = _e1117;
                let _e1118 = viewDir_2;
                param_127 = _e1118;
                let _e1119 = base_2;
                param_128 = _e1119.xyz;
                let _e1121 = orm_3;
                param_129 = _e1121;
                let _e1122 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_122), (&param_123), (&param_124), (&param_125), (&param_126), (&param_127), (&param_128), (&param_129));
                let _e1124 = lit_1;
                lit_1 = (_e1124 + (_e1122 * _e1104));
                continue;
            } else {
                break;
            }
            continuing {
                let _e1126 = i_2;
                i_2 = (_e1126 + 3i);
            }
        }
    }
    let _e1128 = wired_atmosphere_sample_u0028_();
    media = _e1128;
    let _e1129 = lit_1;
    let _e1131 = media[3u];
    let _e1133 = alphaMode;
    let _e1135 = alphaMode;
    if ((_e1133 == 3i) || (_e1135 == 4i)) {
        local_6 = vec3<f32>(0f, 0f, 0f);
    } else {
        let _e1138 = media;
        local_6 = _e1138.xyz;
    }
    let _e1140 = local_6;
    lit_1 = ((_e1129 * _e1131) + _e1140);
    let _e1144 = productDraw.viewOriginDrawSpace[3u];
    if (_e1144 < 0.5f) {
        let _e1146 = lit_1;
        param_130 = _e1146;
        let _e1147 = wired_display_visibility_u0028_vf3_u003b((&param_130));
        lit_1 = _e1147;
    }
    let _e1148 = lit_1;
    let _e1149 = iqmFlags;
    if ((_e1149 & 65536u) != 0u) {
        local_7 = 1f;
    } else {
        let _e1153 = base_2[3u];
        let _e1155 = color_1[3u];
        local_7 = (_e1153 * _e1155);
    }
    let _e1157 = local_7;
    outColor = vec4<f32>(_e1148.x, _e1148.y, _e1148.z, _e1157);
    let _e1162 = outColor;
    param_131 = _e1162;
    wiredWriteTrust_u0028_vf4_u003b((&param_131));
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
