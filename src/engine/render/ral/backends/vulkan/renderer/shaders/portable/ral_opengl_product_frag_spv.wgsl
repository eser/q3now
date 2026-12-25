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
    var phi_892_: bool;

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
    phi_892_ = _e167;
    if _e167 {
        let _e169 = a_1[0u];
        let _e171 = a_1[2u];
        phi_892_ = (_e169 >= _e171);
    }
    let _e174 = phi_892_;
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

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis_1: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position_1: ptr<function, vec3<f32>>, normal_1: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta_2: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e153 = (*position_1);
    let _e154 = (*anchor);
    delta_2 = (_e153 - _e154.xyz);
    let _e157 = (*axis_1);
    let _e158 = (*normal_1);
    facing = max(dot(_e157, _e158), 0f);
    let _e161 = facing;
    let _e162 = delta_2;
    let _e163 = delta_2;
    let _e166 = (*anchor)[3u];
    w = (_e161 / (1f + (dot(_e162, _e163) * _e166)));
    let _e170 = (*irradiance);
    let _e175 = w;
    let _e176 = w;
    return (vec4<f32>(_e170.x, _e170.y, _e170.z, 1f) * (_e175 * _e176));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var gap: f32;
    var phi_266_: bool;

    let _e151 = (*receiver_1);
    let _e152 = (*bias);
    z_1 = (_e151 - _e152);
    let _e154 = (*modelDepth);
    let _e155 = z_1;
    let _e156 = (_e154 >= _e155);
    phi_266_ = _e156;
    if !(_e156) {
        let _e158 = (*worldDepth);
        let _e159 = (*modelDepth);
        let _e161 = (*worldDepth);
        let _e162 = z_1;
        phi_266_ = ((_e158 > _e159) && (_e161 < _e162));
    }
    let _e166 = phi_266_;
    if _e166 {
        return 1f;
    }
    let _e167 = (*receiver_1);
    let _e168 = (*modelDepth);
    gap = ((_e167 - _e168) * 8192f);
    let _e171 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e171)));
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell_1: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e148 = (*shell_1);
    filtered = (1f + ((_e148 - 1f) * 0.35f));
    let _e152 = (*opaque);
    let _e153 = filtered;
    let _e155 = (*opaque);
    let _e156 = filtered;
    return select(_e156, _e155, (_e152 < _e153));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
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

    let _e181 = (*receiver_2);
    let _e182 = (*bias_1);
    z_2 = (_e181 - _e182);
    let _e184 = (*d00_);
    let _e185 = (*d10_);
    let _e187 = (*d01_);
    let _e188 = (*d11_);
    let _e191 = z_2;
    if (min(min(_e184, _e185), min(_e187, _e188)) >= _e191) {
        return 1f;
    }
    let _e193 = (*worldDepth_1);
    param_9 = _e193;
    let _e194 = (*d00_);
    param_10 = _e194;
    let _e195 = (*receiver_2);
    param_11 = _e195;
    let _e196 = (*bias_1);
    param_12 = _e196;
    let _e197 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    a_2 = _e197;
    let _e198 = (*worldDepth_1);
    param_13 = _e198;
    let _e199 = (*d10_);
    param_14 = _e199;
    let _e200 = (*receiver_2);
    param_15 = _e200;
    let _e201 = (*bias_1);
    param_16 = _e201;
    let _e202 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    b_1 = _e202;
    let _e203 = (*worldDepth_1);
    param_17 = _e203;
    let _e204 = (*d01_);
    param_18 = _e204;
    let _e205 = (*receiver_2);
    param_19 = _e205;
    let _e206 = (*bias_1);
    param_20 = _e206;
    let _e207 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    c = _e207;
    let _e208 = (*worldDepth_1);
    param_21 = _e208;
    let _e209 = (*d11_);
    param_22 = _e209;
    let _e210 = (*receiver_2);
    param_23 = _e210;
    let _e211 = (*bias_1);
    param_24 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24));
    d_1 = _e212;
    let _e213 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e213);
    let _e215 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e215);
    let _e217 = a_2;
    let _e218 = b_1;
    let _e219 = a_2;
    let _e221 = (*x);
    row0_ = (_e217 + ((_e218 - _e219) * _e221));
    let _e224 = c;
    let _e225 = d_1;
    let _e226 = c;
    let _e228 = (*x);
    row1_ = (_e224 + ((_e225 - _e226) * _e228));
    let _e231 = row0_;
    let _e232 = row1_;
    let _e233 = row0_;
    let _e235 = (*y);
    mean = (_e231 + ((_e232 - _e233) * _e235));
    let _e238 = a_2;
    let _e239 = a_2;
    let _e241 = b_1;
    let _e242 = b_1;
    let _e244 = a_2;
    let _e245 = a_2;
    let _e248 = (*x);
    sq0_ = ((_e238 * _e239) + (((_e241 * _e242) - (_e244 * _e245)) * _e248));
    let _e251 = c;
    let _e252 = c;
    let _e254 = d_1;
    let _e255 = d_1;
    let _e257 = c;
    let _e258 = c;
    let _e261 = (*x);
    sq1_ = ((_e251 * _e252) + (((_e254 * _e255) - (_e257 * _e258)) * _e261));
    let _e264 = sq0_;
    let _e265 = sq1_;
    let _e266 = sq0_;
    let _e268 = (*y);
    let _e271 = mean;
    let _e272 = mean;
    variance = ((_e264 + ((_e265 - _e266) * _e268)) - (_e271 * _e272));
    let _e275 = mean;
    let _e276 = variance;
    return (_e275 - (1.75f * _e276));
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e146 = (*staticLighting);
    return (_e146 > 0i);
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
    var phi_448_: bool;

    let _e149 = (*dir_1);
    a_3 = abs(_e149);
    let _e152 = a_3[0u];
    let _e154 = a_3[1u];
    let _e155 = (_e152 >= _e154);
    phi_448_ = _e155;
    if _e155 {
        let _e157 = a_3[0u];
        let _e159 = a_3[2u];
        phi_448_ = (_e157 >= _e159);
    }
    let _e162 = phi_448_;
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

fn wiredWriteTrust_u0028_vf4_u003b(sceneColor: ptr<function, vec4<f32>>) {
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
            let _e163 = (*sceneColor)[0u];
            let _e165 = (*sceneColor)[1u];
            let _e167 = (*sceneColor)[2u];
            let _e172 = (*sceneColor)[3u];
            outCoverage = vec4<f32>(clamp(max(_e163, max(_e165, _e167)), 0f, 1f), 0f, 0f, clamp(_e172, 0f, 1f));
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
    var phi_585_: bool;
    var phi_592_: bool;

    let _e149 = (*sceneColor_1);
    let _e153 = productDraw.viewForward[3u];
    exposed = (max(_e149, vec3<f32>(0f, 0f, 0f)) * _e153);
    let _e155 = exposed;
    luminance = dot(_e155, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e157 = luminance;
    let _e158 = (_e157 > 0f);
    phi_585_ = _e158;
    if _e158 {
        let _e159 = luminance;
        let _e162 = productDraw.viewUp[3u];
        phi_585_ = (_e159 < _e162);
    }
    let _e165 = phi_585_;
    phi_592_ = _e165;
    if _e165 {
        let _e168 = productDraw.viewLeft[3u];
        phi_592_ = (_e168 != 1f);
    }
    let _e171 = phi_592_;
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
            axis_2 = vec3<f32>(0f, 0f, 0f);
            let _e202 = face_2;
            let _e204 = face_2;
            axis_2[(_e202 / 2i)] = select(1f, -1f, ((_e204 & 1i) != 0i));
            let _e209 = axis_2;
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
    var world: f32;
    var bias_2: f32;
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
    var gi: vec4<f32>;
    var i_2: i32;
    var anchor_1: vec4<f32>;
    var param_107: vec4<f32>;
    var param_108: vec3<f32>;
    var param_109: vec3<f32>;
    var param_110: vec3<f32>;
    var param_111: vec3<f32>;
    var local_7: f32;
    var viewDir_2: vec3<f32>;
    var n_4: vec3<f32>;
    var i_3: i32;
    var source_1: vec4<f32>;
    var transmission: f32;
    var endpoint_1: vec4<f32>;
    var edge_2: f32;
    var q_1: vec4<f32>;
    var param_112: vec3<f32>;
    var param_113: f32;
    var param_114: f32;
    var base_3: vec2<f32>;
    var weight_1: vec2<f32>;
    var bit: u32;
    var i0_: u32;
    var posed: u32;
    var stride_1: u32;
    var depths_1: vec4<f32>;
    var param_115: u32;
    var param_116: u32;
    var param_117: u32;
    var param_118: u32;
    var solid_1: f32;
    var param_119: vec4<f32>;
    var param_120: vec2<f32>;
    var param_121: f32;
    var shell_3: f32;
    var param_122: u32;
    var param_123: u32;
    var param_124: vec4<f32>;
    var param_125: vec2<f32>;
    var param_126: f32;
    var param_127: f32;
    var param_128: f32;
    var param_129: vec4<f32>;
    var param_130: vec4<f32>;
    var param_131: vec4<f32>;
    var param_132: vec3<f32>;
    var param_133: vec3<f32>;
    var param_134: vec3<f32>;
    var param_135: vec3<f32>;
    var param_136: vec3<f32>;
    var media: vec4<f32>;
    var local_8: vec3<f32>;
    var param_137: vec3<f32>;
    var local_9: f32;
    var param_138: vec4<f32>;
    var phi_2047_: bool;
    var phi_2088_: bool;
    var phi_2148_: bool;
    var phi_2210_: bool;
    var phi_2317_: bool;
    var phi_2379_: bool;
    var phi_2618_: bool;
    var phi_2624_: bool;
    var phi_2661_: bool;
    var phi_2668_: bool;
    var phi_2960_: bool;

    let _e322 = texCoord_1;
    let _e323 = textureSample(baseTexture, baseSampler, _e322);
    base_2 = _e323;
    let _e326 = productDraw.emissiveRadiance[3u];
    if (_e326 == -2f) {
        let _e328 = base_2;
        let _e331 = productMaterial.baseColor;
        let _e334 = wired_atmosphere_sample_u0028_();
        layer = ((_e328.xyz * _e331.xyz) * _e334.w);
        let _e337 = layer;
        param_41 = _e337;
        let _e338 = wired_display_visibility_u0028_vf3_u003b((&param_41));
        let _e340 = base_2[3u];
        outColor = vec4<f32>(_e338.x, _e338.y, _e338.z, _e340);
        let _e345 = outColor;
        param_42 = _e345;
        wiredWriteTrust_u0028_vf4_u003b((&param_42));
        return;
    }
    let _e348 = productMaterial.beamFlags[1u];
    if (_e348 != 0u) {
        let _e350 = base_2;
        param_43 = _e350.xyz;
        let _e352 = wired_ui_coverage_u0028_vf3_u003b((&param_43));
        base_2 = vec4<f32>(1f, 1f, 1f, _e352);
    }
    let _e356 = productMaterial.beamFlags[0u];
    if (_e356 != 0u) {
        let _e358 = color_1;
        let _e365 = color_1;
        let _e369 = color_1;
        linearColor = select(pow(((_e358.xyz + vec3(0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f)), (_e365.xyz / vec3(12.92f)), (_e369.xyz <= vec3<f32>(0.04045f, 0.04045f, 0.04045f)));
        let _e373 = base_2;
        let _e375 = linearColor;
        let _e377 = wired_atmosphere_sample_u0028_();
        let _e379 = ((_e373.xyz * _e375) * _e377.w);
        let _e381 = base_2[3u];
        let _e383 = color_1[3u];
        outColor = vec4<f32>(_e379.x, _e379.y, _e379.z, (_e381 * _e383));
        let _e389 = outColor;
        param_44 = _e389;
        wiredWriteTrust_u0028_vf4_u003b((&param_44));
        return;
    }
    let _e392 = productDraw.atmosphereHeightSky[3u];
    let _e393 = (_e392 > 0.5f);
    phi_2047_ = _e393;
    if _e393 {
        let _e396 = productDraw.emissiveRadiance[3u];
        phi_2047_ = (_e396 >= 0f);
    }
    let _e399 = phi_2047_;
    if _e399 {
        let _e400 = worldPosition_1;
        let _e402 = productDraw.atmosphereEyeDensity;
        direction_1 = normalize((_e400 - _e402.xyz));
        let _e406 = direction_1;
        param_45 = _e406;
        param_46 = 0f;
        let _e407 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_45), (&param_46));
        current = _e407;
        let _e408 = direction_1;
        param_47 = _e408;
        param_48 = 0f;
        let _e409 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_47), (&param_48));
        previous = _e409;
        let _e410 = previous;
        let _e411 = current;
        let _e414 = productDraw.emissiveRadiance[3u];
        let _e417 = mix(_e410, _e411, vec3(clamp(_e414, 0f, 1f)));
        base_2 = vec4<f32>(_e417.x, _e417.y, _e417.z, 1f);
    }
    let _e424 = productDraw.atmosphereHeightSky[3u];
    let _e425 = (_e424 > 0.5f);
    phi_2088_ = _e425;
    if _e425 {
        let _e428 = productDraw.atmosphereHeightSky[2u];
        phi_2088_ = (_e428 > 0f);
    }
    let _e431 = phi_2088_;
    if _e431 {
        let _e432 = worldPosition_1;
        let _e434 = productDraw.atmosphereEyeDensity;
        direction_2 = normalize((_e432 - _e434.xyz));
        let _e439 = direction_2[1u];
        let _e441 = direction_2[0u];
        let _e446 = direction_2[2u];
        physicalUv = vec2<f32>(((atan2(_e439, _e441) / 6.2831855f) + 0.5f), ((asin(clamp(_e446, -1f, 1f)) / 3.1415927f) + 0.5f));
        let _e452 = physicalUv;
        let _e453 = textureSample(physicalSkyTexture, physicalSkySampler, _e452);
        physical_1 = _e453.xyz;
        let _e457 = productDraw.atmosphereHeightSky[2u];
        let _e459 = base_2;
        param_49 = _e459.xyz;
        let _e461 = physical_1;
        param_50 = _e461;
        param_51 = clamp(_e457, 0f, 1f);
        let _e462 = wired_compose_authored_physical_sky_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_49), (&param_50), (&param_51));
        param_52 = _e462;
        let _e463 = wired_display_visibility_u0028_vf3_u003b((&param_52));
        outColor = vec4<f32>(_e463.x, _e463.y, _e463.z, 1f);
        let _e468 = outColor;
        param_53 = _e468;
        wiredWriteTrust_u0028_vf4_u003b((&param_53));
        return;
    }
    let _e471 = productDraw.atmosphereHeightSky[3u];
    let _e472 = (_e471 > 0.5f);
    phi_2148_ = _e472;
    if _e472 {
        let _e475 = productDraw.emissiveRadiance[3u];
        phi_2148_ = (_e475 >= 0f);
    }
    let _e478 = phi_2148_;
    if _e478 {
        let _e479 = base_2;
        param_54 = _e479.xyz;
        let _e481 = wired_display_visibility_u0028_vf3_u003b((&param_54));
        outColor = vec4<f32>(_e481.x, _e481.y, _e481.z, 1f);
        let _e486 = outColor;
        param_55 = _e486;
        wiredWriteTrust_u0028_vf4_u003b((&param_55));
        return;
    }
    let _e489 = productDraw.viewportAlpha[2u];
    alphaMode = i32((_e489 + 0.5f));
    let _e495 = productDraw.localSh[0i][3u];
    iqmFlags = u32(_e495);
    let _e497 = iqmFlags;
    if ((_e497 & 65536u) != 0u) {
        let _e503 = productDraw.localSh[1i][3u];
        let _e507 = productDraw.localSh[2i][3u];
        let _e511 = productDraw.localSh[3i][3u];
        tint_1 = vec3<f32>(_e503, _e507, _e511);
        let _e513 = base_2;
        param_56 = _e513;
        let _e514 = tint_1;
        param_57 = _e514;
        let _e515 = wired_iqm_paint_u0028_vf4_u003b_vf3_u003b((&param_56), (&param_57));
        base_2 = vec4<f32>(_e515.x, _e515.y, _e515.z, 1f);
    } else {
        let _e521 = productMaterial.baseColor;
        let _e522 = base_2;
        base_2 = (_e522 * _e521);
    }
    let _e524 = alphaMode;
    let _e525 = (_e524 == 1i);
    phi_2210_ = _e525;
    if _e525 {
        let _e527 = base_2[3u];
        let _e530 = productDraw.viewportAlpha[3u];
        phi_2210_ = (_e527 < _e530);
    }
    let _e533 = phi_2210_;
    if _e533 {
        discard;
    }
    let _e536 = productDraw.localSh[0i];
    let _e540 = productDraw.localSh[1i];
    let _e543 = worldNormal_1[0u];
    let _e548 = productDraw.localSh[2i];
    let _e551 = worldNormal_1[1u];
    let _e556 = productDraw.localSh[3i];
    let _e559 = worldNormal_1[2u];
    localSh = max((((_e536.xyz + (_e540.xyz * _e543)) + (_e548.xyz * _e551)) + (_e556.xyz * _e559)), vec3<f32>(0f, 0f, 0f));
    let _e565 = productDraw.staticLighting[0u];
    if (_e565 == 2u) {
        let _e567 = lightmapCoord_1;
        let _e570 = productDraw.staticLighting[1u];
        address = vec3<f32>(_e567.x, _e567.y, f32(_e570));
        let _e575 = address;
        let _e581 = textureSample(staticRadianceTexture, staticRadianceSampler, vec2<f32>(_e575.x, _e575.y), i32(_e575.z));
        radiance_2 = _e581.xyz;
        let _e583 = address;
        let _e589 = textureSample(staticDirectionTexture, staticDirectionSampler, vec2<f32>(_e583.x, _e583.y), i32(_e583.z));
        encodedDirection_1 = _e589.xy;
        let _e593 = productDraw.staticLighting[2u];
        if (_e593 == 2u) {
            let _e595 = encodedDirection_1;
            encodedDirection_1 = ((_e595 * 0.5f) + vec2(0.5f));
        }
        let _e599 = radiance_2;
        param_58 = _e599;
        let _e600 = encodedDirection_1;
        param_59 = _e600;
        let _e601 = worldNormal_1;
        param_60 = _e601;
        let _e602 = wired_lighting_directional_static_indirect_u0028_vf3_u003b_vf2_u003b_vf3_u003b((&param_58), (&param_59), (&param_60));
        lighting = _e602;
        let _e605 = productDraw.staticLighting[3u];
        if (_e605 != 0u) {
            let _e607 = address;
            let _e613 = textureSample(staticVisibilityTexture, staticVisibilitySampler, vec2<f32>(_e607.x, _e607.y), i32(_e607.z));
            let _e615 = lighting;
            lighting = (_e615 * _e613.x);
        }
    } else {
        let _e619 = productDraw.staticLighting[0u];
        let _e620 = (_e619 == 1u);
        phi_2317_ = _e620;
        if !(_e620) {
            let _e624 = productDraw.projectionLightmap[3u];
            phi_2317_ = (_e624 >= 0.5f);
        }
        let _e627 = phi_2317_;
        if _e627 {
            let _e628 = lightmapCoord_1;
            let _e629 = textureSample(lightmapTexture, lightmapSampler, _e628);
            param_61 = _e629.xyz;
            let _e631 = wired_iqm_linear_u0028_vf3_u003b((&param_61));
            let _e634 = productDraw.projectionLightmap[3u];
            boosted = (_e631 * max(_e634, 1f));
            let _e638 = boosted[0u];
            let _e640 = boosted[1u];
            let _e642 = boosted[2u];
            peak = max(_e638, max(_e640, _e642));
            let _e645 = peak;
            if (_e645 > 1f) {
                let _e647 = boosted;
                let _e648 = peak;
                local_5 = (_e647 / vec3(_e648));
            } else {
                let _e651 = boosted;
                local_5 = _e651;
            }
            let _e652 = local_5;
            lighting = _e652;
        } else {
            let _e656 = productDraw.localSh[0i][3u];
            let _e658 = localSh;
            lighting = select(vec3<f32>(1f, 1f, 1f), _e658, vec3((_e656 >= 0.5f)));
        }
    }
    let _e661 = color_1;
    modulation = _e661.xyz;
    let _e665 = productDraw.emissiveRadiance[3u];
    if (_e665 < 0f) {
        let _e669 = productDraw.staticLighting[0u];
        let _e670 = (_e669 == 0u);
        phi_2379_ = _e670;
        if _e670 {
            let _e673 = productDraw.projectionLightmap[3u];
            phi_2379_ = (_e673 < 0.5f);
        }
        let _e676 = phi_2379_;
        if _e676 {
            let _e677 = color_1;
            param_62 = _e677.xyz;
            let _e679 = wired_iqm_linear_u0028_vf3_u003b((&param_62));
            local_6 = _e679;
        } else {
            local_6 = vec3<f32>(1f, 1f, 1f);
        }
        let _e680 = local_6;
        modulation = _e680;
    }
    let _e681 = base_2;
    let _e683 = lighting;
    let _e685 = modulation;
    let _e687 = base_2;
    let _e690 = productDraw.emissiveRadiance;
    lit_1 = (((_e681.xyz * _e683) * _e685) + (_e687.xyz * _e690.xyz));
    let _e694 = worldNormal_1;
    surfaceNormal = normalize(_e694);
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    let _e696 = iqmFlags;
    if ((_e696 & 262144u) != 0u) {
        let _e699 = iqmFlags;
        if ((_e699 & 131072u) != 0u) {
            let _e702 = texCoord_1;
            let _e703 = dpdx(_e702);
            du_1 = _e703;
            let _e704 = texCoord_1;
            let _e705 = dpdy(_e704);
            dv_1 = _e705;
            scale_1 = vec2<f32>(0.5f, 1f);
            let _e706 = texCoord_1;
            let _e708 = scale_1;
            uv_3 = (fract(_e706) * _e708);
            let _e710 = uv_3;
            let _e711 = du_1;
            let _e712 = scale_1;
            let _e714 = dv_1;
            let _e715 = scale_1;
            let _e717 = textureSampleGrad(lightmapTexture, lightmapSampler, _e710, (_e711 * _e712), (_e714 * _e715));
            mapped_1 = ((_e717.xyz * 2f) - vec3(1f));
            let _e722 = uv_3;
            let _e724 = du_1;
            let _e725 = scale_1;
            let _e727 = dv_1;
            let _e728 = scale_1;
            let _e730 = textureSampleGrad(lightmapTexture, lightmapSampler, (_e722 + vec2<f32>(0.5f, 0f)), (_e724 * _e725), (_e727 * _e728));
            orm_3 = _e730.xyz;
            let _e732 = worldPosition_1;
            let _e733 = dpdx(_e732);
            let _e734 = worldPosition_1;
            let _e735 = dpdy(_e734);
            let _e736 = surfaceNormal;
            param_63 = _e736;
            let _e737 = mapped_1;
            param_64 = _e737;
            param_65 = _e733;
            param_66 = _e735;
            let _e738 = du_1;
            param_67 = _e738;
            let _e739 = dv_1;
            param_68 = _e739;
            let _e740 = wired_iqm_normal_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf2_u003b_vf2_u003b((&param_63), (&param_64), (&param_65), (&param_66), (&param_67), (&param_68));
            surfaceNormal = _e740;
        }
        let _e742 = productDraw.viewOriginDrawSpace;
        let _e744 = worldPosition_1;
        let _e747 = base_2;
        param_69 = _e747.xyz;
        let _e749 = iqmFlags;
        param_70 = _e749;
        let _e750 = surfaceNormal;
        param_71 = _e750;
        param_72 = normalize((_e742.xyz - _e744));
        let _e751 = orm_3;
        param_73 = _e751;
        let _e754 = productDraw.localSh[0i];
        param_74 = _e754.xyz;
        let _e758 = productDraw.localSh[1i];
        param_75 = _e758.xyz;
        let _e762 = productDraw.localSh[2i];
        param_76 = _e762.xyz;
        let _e766 = productDraw.localSh[3i];
        param_77 = _e766.xyz;
        let _e768 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_69), (&param_70), (&param_71), (&param_72), (&param_73), (&param_74), (&param_75), (&param_76), (&param_77));
        lit_1 = _e768;
    }
    let _e771 = productMaterial.factors[0u];
    if (_e771 >= 0f) {
        let _e775 = productMaterial.factors[0u];
        metallic = clamp(_e775, 0f, 1f);
        let _e779 = productMaterial.factors[1u];
        roughness = clamp(_e779, 0f, 1f);
        let _e783 = productMaterial.factors[2u];
        occlusion = clamp(_e783, 0f, 1f);
        let _e787 = productMaterial.factors[3u];
        environmentBlend = clamp(_e787, 0f, 1f);
        let _e789 = worldNormal_1;
        normal_2 = normalize(_e789);
        let _e792 = productDraw.atmosphereEyeDensity;
        let _e794 = worldPosition_1;
        viewDirection = normalize((_e792.xyz - _e794));
        let _e797 = viewDirection;
        let _e799 = normal_2;
        reflected = reflect(-(_e797), _e799);
        let _e801 = roughness;
        let _e802 = textureNumLevels(currentSkyRadianceTexture);
        let _e807 = reflected;
        param_78 = _e807;
        param_79 = (_e801 * f32((i32(_e802) - 1i)));
        let _e808 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(currentSkyRadianceTexture, currentSkyRadianceSampler, (&param_78), (&param_79));
        currentSpecular = _e808;
        let _e809 = roughness;
        let _e810 = textureNumLevels(previousSkyRadianceTexture);
        let _e815 = reflected;
        param_80 = _e815;
        param_81 = (_e809 * f32((i32(_e810) - 1i)));
        let _e816 = wired_sample_sky_radiance_u0028_tA21_u003b_p1_u003b_vf3_u003b_f1_u003b(previousSkyRadianceTexture, previousSkyRadianceSampler, (&param_80), (&param_81));
        previousSpecular = _e816;
        let _e817 = base_2;
        let _e819 = metallic;
        f0_2 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e817.xyz, vec3(_e819));
        let _e822 = normal_2;
        let _e823 = viewDirection;
        nDotV = max(dot(_e822, _e823), 0f);
        let _e826 = f0_2;
        let _e827 = f0_2;
        let _e830 = nDotV;
        fresnel = (_e826 + ((vec3(1f) - _e827) * pow((1f - _e830), 5f)));
        let _e835 = previousSpecular;
        let _e836 = currentSpecular;
        let _e837 = environmentBlend;
        let _e840 = fresnel;
        specularIbl = (mix(_e835, _e836, vec3(_e837)) * _e840);
        let _e842 = specularIbl;
        let _e843 = occlusion;
        let _e845 = lit_1;
        lit_1 = (_e845 + (_e842 * _e843));
    }
    let _e849 = productDraw.viewOriginDrawSpace[3u];
    let _e850 = (_e849 < 0.5f);
    phi_2618_ = _e850;
    if _e850 {
        let _e853 = productDraw.staticLighting[0u];
        param_82 = bitcast<i32>(_e853);
        let _e855 = wired_csm_receiver_u0028_i1_u003b((&param_82));
        phi_2618_ = _e855;
    }
    let _e857 = phi_2618_;
    phi_2624_ = _e857;
    if _e857 {
        let _e860 = pointDepth.config[2u];
        phi_2624_ = (_e860 > 0f);
    }
    let _e863 = phi_2624_;
    if _e863 {
        c_2 = 0i;
        loop {
            let _e864 = c_2;
            if (_e864 < 3i) {
                let _e866 = c_2;
                let _e869 = pointDepth.cascade[_e866];
                let _e870 = worldPosition_1;
                p = (_e869 * vec4<f32>(_e870.x, _e870.y, _e870.z, 1f)).xyz;
                let _e878 = p[0u];
                let _e881 = p[1u];
                let _e884 = (max(abs(_e878), abs(_e881)) >= 0.99f);
                phi_2661_ = _e884;
                if !(_e884) {
                    let _e887 = p[2u];
                    phi_2661_ = (_e887 <= 0f);
                }
                let _e890 = phi_2661_;
                phi_2668_ = _e890;
                if !(_e890) {
                    let _e893 = p[2u];
                    phi_2668_ = (_e893 >= 1f);
                }
                let _e896 = phi_2668_;
                if _e896 {
                    continue;
                }
                let _e898 = p[0u];
                let _e900 = p[1u];
                texel_1 = ((vec2<f32>(_e898, -(_e900)) + vec2(1f)) * 256f);
                let _e906 = texel_1;
                xy = vec2<u32>(_e906);
                let _e908 = c_2;
                tile = (1179648u + (bitcast<u32>(_e908) * 262144u));
                let _e912 = tile;
                let _e914 = xy[1u];
                let _e918 = xy[0u];
                let _e922 = pointDepth.data[((_e912 + (_e914 * 512u)) + _e918)];
                world = _e922;
                let _e923 = c_2;
                let _e924 = c_2;
                bias_2 = ((1.5f + (f32((_e923 * _e924)) * 2f)) / 8192f);
                let _e932 = pointDepth.config[1u];
                if (_e932 > 0f) {
                    let _e934 = texel_1;
                    q = vec2<u32>((_e934 - vec2(0.5f)));
                    let _e938 = texel_1;
                    f_1 = fract((_e938 - vec2(0.5f)));
                    let _e942 = tile;
                    let _e945 = q[1u];
                    let _e949 = q[0u];
                    i_1 = (((_e942 + 786432u) + (_e945 * 512u)) + _e949);
                    let _e951 = i_1;
                    let _e952 = i_1;
                    let _e954 = i_1;
                    let _e956 = i_1;
                    let _e959 = world;
                    param_83 = _e959;
                    let _e962 = pointDepth.data[_e951];
                    param_84 = _e962;
                    let _e965 = pointDepth.data[(_e952 + 1u)];
                    param_85 = _e965;
                    let _e968 = pointDepth.data[(_e954 + 512u)];
                    param_86 = _e968;
                    let _e971 = pointDepth.data[((_e956 + 512u) + 1u)];
                    param_87 = _e971;
                    let _e973 = f_1[0u];
                    param_88 = _e973;
                    let _e975 = f_1[1u];
                    param_89 = _e975;
                    let _e977 = p[2u];
                    param_90 = _e977;
                    let _e978 = bias_2;
                    param_91 = _e978;
                    let _e979 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_83), (&param_84), (&param_85), (&param_86), (&param_87), (&param_88), (&param_89), (&param_90), (&param_91));
                    opaque_1 = _e979;
                    let _e982 = pointDepth.config[3u];
                    if (_e982 > 0f) {
                        let _e984 = i_1;
                        i_1 = (_e984 + 786432u);
                        let _e986 = i_1;
                        let _e987 = i_1;
                        let _e989 = i_1;
                        let _e991 = i_1;
                        let _e994 = world;
                        param_92 = _e994;
                        let _e997 = pointDepth.data[_e986];
                        param_93 = _e997;
                        let _e1000 = pointDepth.data[(_e987 + 1u)];
                        param_94 = _e1000;
                        let _e1003 = pointDepth.data[(_e989 + 512u)];
                        param_95 = _e1003;
                        let _e1006 = pointDepth.data[((_e991 + 512u) + 1u)];
                        param_96 = _e1006;
                        let _e1008 = f_1[0u];
                        param_97 = _e1008;
                        let _e1010 = f_1[1u];
                        param_98 = _e1010;
                        let _e1012 = p[2u];
                        param_99 = _e1012;
                        let _e1013 = bias_2;
                        param_100 = _e1013;
                        let _e1014 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_92), (&param_93), (&param_94), (&param_95), (&param_96), (&param_97), (&param_98), (&param_99), (&param_100));
                        shell_2 = _e1014;
                        let _e1015 = opaque_1;
                        param_101 = _e1015;
                        let _e1016 = shell_2;
                        param_102 = _e1016;
                        let _e1017 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_101), (&param_102));
                        opaque_1 = _e1017;
                    }
                    let _e1018 = opaque_1;
                    let _e1019 = lit_1;
                    lit_1 = (_e1019 * _e1018);
                } else {
                    let _e1021 = world;
                    param_103 = _e1021;
                    param_104 = 1f;
                    let _e1023 = p[2u];
                    param_105 = _e1023;
                    let _e1024 = bias_2;
                    param_106 = _e1024;
                    let _e1025 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_103), (&param_104), (&param_105), (&param_106));
                    let _e1026 = lit_1;
                    lit_1 = (_e1026 * _e1025);
                }
                break;
            } else {
                break;
            }
            continuing {
                let _e1028 = c_2;
                c_2 = (_e1028 + 1i);
            }
        }
    }
    let _e1033 = productMaterial.modelGi[0i][3u];
    if (_e1033 > 0f) {
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_2 = 0i;
        loop {
            let _e1035 = i_2;
            if (_e1035 < 12i) {
                let _e1037 = i_2;
                let _e1040 = productMaterial.modelGi[_e1037];
                anchor_1 = _e1040;
                let _e1042 = anchor_1[3u];
                if (_e1042 <= 0f) {
                    break;
                }
                let _e1044 = i_2;
                let _e1046 = i_2;
                let _e1048 = anchor_1;
                param_107 = _e1048;
                let _e1051 = productMaterial.modelGi[(_e1044 + 1i)];
                param_108 = _e1051.xyz;
                let _e1055 = productMaterial.modelGi[(_e1046 + 2i)];
                param_109 = _e1055.xyz;
                let _e1057 = worldPosition_1;
                param_110 = _e1057;
                let _e1058 = surfaceNormal;
                param_111 = _e1058;
                let _e1059 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_107), (&param_108), (&param_109), (&param_110), (&param_111));
                let _e1060 = gi;
                gi = (_e1060 + _e1059);
                continue;
            } else {
                break;
            }
            continuing {
                let _e1062 = i_2;
                i_2 = (_e1062 + 3i);
            }
        }
        let _e1064 = base_2;
        let _e1066 = gi;
        let _e1070 = gi[3u];
        let _e1075 = orm_3[0u];
        if (_e1075 < 0f) {
            local_7 = 1f;
        } else {
            let _e1078 = orm_3[0u];
            let _e1080 = orm_3[2u];
            local_7 = (_e1078 * (1f - _e1080));
        }
        let _e1083 = local_7;
        let _e1085 = lit_1;
        lit_1 = (_e1085 + (((_e1064.xyz * _e1066.xyz) / vec3(max(1f, _e1070))) * _e1083));
    }
    let _e1090 = productMaterial.directLights[0i][3u];
    if (_e1090 > 0f) {
        let _e1093 = productDraw.viewOriginDrawSpace;
        let _e1095 = worldPosition_1;
        viewDir_2 = normalize((_e1093.xyz - _e1095));
        let _e1098 = surfaceNormal;
        n_4 = _e1098;
        i_3 = 0i;
        loop {
            let _e1099 = i_3;
            if (_e1099 < 12i) {
                let _e1101 = i_3;
                let _e1104 = productMaterial.directLights[_e1101];
                source_1 = _e1104;
                let _e1106 = source_1[3u];
                if (_e1106 <= 0f) {
                    break;
                }
                transmission = 1f;
                let _e1108 = i_3;
                let _e1112 = productMaterial.directLights[(_e1108 + 2i)];
                endpoint_1 = _e1112;
                let _e1114 = endpoint_1[3u];
                let _e1115 = (_e1114 == 0f);
                phi_2960_ = _e1115;
                if _e1115 {
                    let _e1117 = endpoint_1[0u];
                    phi_2960_ = (_e1117 > 0f);
                }
                let _e1120 = phi_2960_;
                if _e1120 {
                    let _e1123 = pointDepth.config[0u];
                    edge_2 = _e1123;
                    let _e1124 = worldPosition_1;
                    let _e1125 = source_1;
                    let _e1129 = endpoint_1[0u];
                    param_112 = (_e1124 - _e1125.xyz);
                    param_113 = (_e1129 - 1f);
                    let _e1131 = edge_2;
                    param_114 = _e1131;
                    let _e1132 = wired_shadow_texel_u0028_vf3_u003b_f1_u003b_f1_u003b((&param_112), (&param_113), (&param_114));
                    q_1 = _e1132;
                    let _e1133 = q_1;
                    let _e1138 = edge_2;
                    base_3 = min(floor((_e1133.xy - vec2(0.5f))), vec2((_e1138 - 2f)));
                    let _e1142 = q_1;
                    let _e1146 = base_3;
                    weight_1 = ((_e1142.xy - vec2(0.5f)) - _e1146);
                    let _e1149 = q_1[2u];
                    bit = (1u << bitcast<u32>(u32(_e1149)));
                    let _e1154 = q_1[2u];
                    let _e1158 = base_3[1u];
                    let _e1159 = edge_2;
                    let _e1162 = base_3[0u];
                    i0_ = ((u32(_e1154) * 16384u) + u32(((_e1158 * _e1159) + _e1162)));
                    let _e1166 = i0_;
                    let _e1169 = q_1[2u];
                    posed = ((_e1166 + 393216u) + (u32(_e1169) * 16384u));
                    let _e1173 = edge_2;
                    stride_1 = u32(_e1173);
                    let _e1175 = i0_;
                    param_115 = _e1175;
                    let _e1176 = stride_1;
                    param_116 = _e1176;
                    let _e1177 = pointTaps_u0028_u1_u003b_u1_u003b((&param_115), (&param_116));
                    depths_1 = _e1177;
                    let _e1180 = pointDepth.config[1u];
                    let _e1184 = bit;
                    if ((u32(max((_e1180 - 1f), 0f)) & _e1184) != 0u) {
                        let _e1187 = depths_1;
                        let _e1188 = posed;
                        param_117 = _e1188;
                        let _e1189 = stride_1;
                        param_118 = _e1189;
                        let _e1190 = pointTaps_u0028_u1_u003b_u1_u003b((&param_117), (&param_118));
                        depths_1 = min(_e1187, _e1190);
                    }
                    let _e1192 = depths_1;
                    param_119 = _e1192;
                    let _e1193 = weight_1;
                    param_120 = _e1193;
                    let _e1195 = q_1[3u];
                    param_121 = _e1195;
                    let _e1196 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_119), (&param_120), (&param_121));
                    solid_1 = _e1196;
                    shell_3 = 1f;
                    let _e1199 = pointDepth.config[3u];
                    let _e1203 = bit;
                    if ((u32(max((_e1199 - 1f), 0f)) & _e1203) != 0u) {
                        let _e1206 = posed;
                        let _e1207 = stride_1;
                        let _e1208 = stride_1;
                        param_122 = (_e1206 + (_e1207 * _e1208));
                        let _e1211 = stride_1;
                        param_123 = _e1211;
                        let _e1212 = pointTaps_u0028_u1_u003b_u1_u003b((&param_122), (&param_123));
                        param_124 = _e1212;
                        let _e1213 = weight_1;
                        param_125 = _e1213;
                        let _e1215 = q_1[3u];
                        param_126 = _e1215;
                        let _e1216 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_124), (&param_125), (&param_126));
                        shell_3 = _e1216;
                    }
                    let _e1217 = solid_1;
                    param_127 = _e1217;
                    let _e1218 = shell_3;
                    param_128 = _e1218;
                    let _e1219 = wired_point_transmission_u0028_f1_u003b_f1_u003b((&param_127), (&param_128));
                    transmission = _e1219;
                }
                let _e1220 = transmission;
                let _e1221 = i_3;
                let _e1223 = i_3;
                let _e1225 = source_1;
                param_129 = _e1225;
                let _e1228 = productMaterial.directLights[(_e1221 + 1i)];
                param_130 = _e1228;
                let _e1231 = productMaterial.directLights[(_e1223 + 2i)];
                param_131 = _e1231;
                let _e1232 = worldPosition_1;
                param_132 = _e1232;
                let _e1233 = n_4;
                param_133 = _e1233;
                let _e1234 = viewDir_2;
                param_134 = _e1234;
                let _e1235 = base_2;
                param_135 = _e1235.xyz;
                let _e1237 = orm_3;
                param_136 = _e1237;
                let _e1238 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_129), (&param_130), (&param_131), (&param_132), (&param_133), (&param_134), (&param_135), (&param_136));
                let _e1240 = lit_1;
                lit_1 = (_e1240 + (_e1238 * _e1220));
                continue;
            } else {
                break;
            }
            continuing {
                let _e1242 = i_3;
                i_3 = (_e1242 + 3i);
            }
        }
    }
    let _e1244 = wired_atmosphere_sample_u0028_();
    media = _e1244;
    let _e1245 = lit_1;
    let _e1247 = media[3u];
    let _e1249 = alphaMode;
    let _e1251 = alphaMode;
    if ((_e1249 == 3i) || (_e1251 == 4i)) {
        local_8 = vec3<f32>(0f, 0f, 0f);
    } else {
        let _e1254 = media;
        local_8 = _e1254.xyz;
    }
    let _e1256 = local_8;
    lit_1 = ((_e1245 * _e1247) + _e1256);
    let _e1260 = productDraw.viewOriginDrawSpace[3u];
    if (_e1260 < 0.5f) {
        let _e1262 = lit_1;
        param_137 = _e1262;
        let _e1263 = wired_display_visibility_u0028_vf3_u003b((&param_137));
        lit_1 = _e1263;
    }
    let _e1264 = lit_1;
    let _e1265 = iqmFlags;
    if ((_e1265 & 65536u) != 0u) {
        local_9 = 1f;
    } else {
        let _e1269 = base_2[3u];
        let _e1271 = color_1[3u];
        local_9 = (_e1269 * _e1271);
    }
    let _e1273 = local_9;
    outColor = vec4<f32>(_e1264.x, _e1264.y, _e1264.z, _e1273);
    let _e1278 = outColor;
    param_138 = _e1278;
    wiredWriteTrust_u0028_vf4_u003b((&param_138));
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
