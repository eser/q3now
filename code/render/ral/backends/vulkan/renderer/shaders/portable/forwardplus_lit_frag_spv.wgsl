enable wgpu_binding_array;

struct DlightShadowParams {
    shadowFaceMVP: array<mat4x4<f32>, 24>,
    shadowLights: array<vec4<f32>, 4>,
    shadowMeta: vec4<f32>,
}

struct UBO {
    eyePos: vec4<f32>,
    _pad_light: array<vec4<f32>, 3>,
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

struct Light {
    posRadius: vec4<f32>,
    color: vec4<f32>,
    posRadius2_: vec4<f32>,
}

struct DLightParams {
    dlights: array<Light>,
}

struct TileParams {
    tileParams: vec4<f32>,
}

struct TileLights {
    tileLights: array<u32>,
}

struct ClusterGridParams {
    gridOrigin: vec4<f32>,
    gridDims: vec4<i32>,
}

struct ClusterLights {
    clusterLights: array<u32>,
}

@group(2) @binding(9)
var<uniform> unnamed: DlightShadowParams;
@group(2) @binding(7)
var dlightShadowAtlas: texture_2d<f32>;
@group(2) @binding(8)
var dlightShadowSampler: sampler;
@group(0) @binding(0)
var<uniform> unnamed_1: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(2) @binding(5)
var<storage> unnamed_2: DLightParams;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord_1: vec2<f32>;
@group(2) @binding(6)
var<uniform> unnamed_3: TileParams;
@group(2) @binding(4)
var<storage> unnamed_4: TileLights;
var<private> world_normal_1: vec3<f32>;
var<private> world_view_1: vec3<f32>;
var<private> world_pos_2: vec3<f32>;
@group(2) @binding(11)
var<uniform> unnamed_5: ClusterGridParams;
@group(2) @binding(10)
var<storage> unnamed_6: ClusterLights;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e90 = unnamed_1.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e90 + 0.5f));
    let _e95 = unnamed_1.advancedFogTypeFarEnabled[2u];
    let _e97 = fogType;
    let _e100 = fogType;
    return (((_e95 > 0.5f) && (_e97 >= 1i)) && (_e100 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e90 = wired_advanced_fog_enabled_u0028_();
    if !(_e90) {
        return 0f;
    }
    let _e93 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e93, 0.000001f));
    let _e98 = unnamed_1.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e98 + 0.5f));
    let _e101 = fogType_1;
    if (_e101 == 1i) {
        let _e105 = unnamed_1.advancedFogTypeFarEnabled[1u];
        if (_e105 <= 0f) {
            return 0f;
        }
        let _e107 = viewDepth;
        let _e110 = unnamed_1.advancedFogTypeFarEnabled[1u];
        return clamp((_e107 / _e110), 0f, 1f);
    }
    let _e115 = unnamed_1.advancedFogColorDensity[3u];
    let _e117 = viewDepth;
    opticalDepth = (max(_e115, 0f) * _e117);
    let _e119 = fogType_1;
    if (_e119 == 2i) {
        let _e121 = opticalDepth;
        return clamp((1f - exp(-(_e121))), 0f, 1f);
    }
    let _e126 = opticalDepth;
    let _e127 = opticalDepth;
    return clamp((1f - exp(-((_e126 * _e127)))), 0f, 1f);
}

fn wired_point_transmission_u0028_f1_u003b_f1_u003b(solid: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    let _e89 = (*solid);
    let _e90 = (*shell);
    return (_e89 * (0.65f + (0.35f * _e90)));
}

fn wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b(depths: ptr<function, vec4<f32>>, weight: ptr<function, vec2<f32>>, z: ptr<function, f32>) -> f32 {
    var a: f32;
    var b: f32;

    let _e92 = (*z);
    let _e94 = (*depths)[0u];
    let _e96 = (*z);
    let _e98 = (*depths)[1u];
    let _e101 = (*weight)[0u];
    a = mix(step(_e92, _e94), step(_e96, _e98), _e101);
    let _e103 = (*z);
    let _e105 = (*depths)[2u];
    let _e107 = (*z);
    let _e109 = (*depths)[3u];
    let _e112 = (*weight)[0u];
    b = mix(step(_e103, _e105), step(_e107, _e109), _e112);
    let _e114 = a;
    let _e115 = b;
    let _e117 = (*weight)[1u];
    return mix(_e114, _e115, _e117);
}

fn dlightShadowOcclusion_u0028_vf3_u003b_vf3_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, lightToFrag: ptr<function, vec3<f32>>, lightSlot: ptr<function, i32>) -> f32 {
    var a_1: vec3<f32>;
    var face: i32;
    var col: i32;
    var clip: vec4<f32>;
    var ndc: vec3<f32>;
    var faceUV: vec2<f32>;
    var size: vec2<i32>;
    var edge: i32;
    var local: vec2<f32>;
    var base: vec2<i32>;
    var weight_1: vec2<f32>;
    var uv: vec2<f32>;
    var z_1: f32;
    var depths_1: vec4<f32>;
    var solid_1: f32;
    var param: vec4<f32>;
    var param_1: vec2<f32>;
    var param_2: f32;
    var param_3: vec4<f32>;
    var param_4: vec2<f32>;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var phi_587_: bool;
    var phi_666_: bool;
    var phi_673_: bool;
    var phi_680_: bool;
    var phi_687_: bool;

    let _e113 = (*lightToFrag);
    a_1 = abs(_e113);
    let _e116 = a_1[0u];
    let _e118 = a_1[1u];
    let _e119 = (_e116 >= _e118);
    phi_587_ = _e119;
    if _e119 {
        let _e121 = a_1[0u];
        let _e123 = a_1[2u];
        phi_587_ = (_e121 >= _e123);
    }
    let _e126 = phi_587_;
    if _e126 {
        let _e128 = (*lightToFrag)[0u];
        face = select(1i, 0i, (_e128 >= 0f));
    } else {
        let _e132 = a_1[1u];
        let _e134 = a_1[2u];
        if (_e132 >= _e134) {
            let _e137 = (*lightToFrag)[1u];
            face = select(3i, 2i, (_e137 >= 0f));
        } else {
            let _e141 = (*lightToFrag)[2u];
            face = select(5i, 4i, (_e141 >= 0f));
        }
    }
    let _e144 = (*lightSlot);
    let _e146 = face;
    col = ((_e144 * 6i) + _e146);
    let _e148 = col;
    let _e151 = unnamed.shadowFaceMVP[_e148];
    let _e152 = (*worldPos);
    clip = (_e151 * vec4<f32>(_e152.x, _e152.y, _e152.z, 1f));
    let _e159 = clip[3u];
    if (_e159 <= 0f) {
        return 1f;
    }
    let _e161 = clip;
    let _e164 = clip[3u];
    ndc = (_e161.xyz / vec3(_e164));
    let _e168 = ndc[0u];
    let _e169 = (_e168 < -1f);
    phi_666_ = _e169;
    if !(_e169) {
        let _e172 = ndc[0u];
        phi_666_ = (_e172 > 1f);
    }
    let _e175 = phi_666_;
    phi_673_ = _e175;
    if !(_e175) {
        let _e178 = ndc[1u];
        phi_673_ = (_e178 < -1f);
    }
    let _e181 = phi_673_;
    phi_680_ = _e181;
    if !(_e181) {
        let _e184 = ndc[1u];
        phi_680_ = (_e184 > 1f);
    }
    let _e187 = phi_680_;
    phi_687_ = _e187;
    if !(_e187) {
        let _e190 = ndc[2u];
        phi_687_ = (_e190 > 1f);
    }
    let _e193 = phi_687_;
    if _e193 {
        return 1f;
    }
    let _e194 = ndc;
    faceUV = ((_e194.xy * 0.5f) + vec2(0.5f));
    let _e199 = textureDimensions(dlightShadowAtlas, 0i);
    size = vec2<i32>(_e199);
    let _e202 = size[1u];
    edge = (_e202 / 2i);
    let _e204 = faceUV;
    let _e205 = edge;
    let _e210 = edge;
    local = clamp(((_e204 * f32(_e205)) - vec2(0.5f)), vec2(0f), vec2(f32((_e210 - 1i))));
    let _e216 = local;
    let _e218 = edge;
    base = min(vec2<i32>(_e216), vec2((_e218 - 2i)));
    let _e222 = local;
    let _e223 = base;
    weight_1 = (_e222 - vec2<f32>(_e223));
    let _e226 = base;
    let _e227 = col;
    let _e228 = edge;
    let _e234 = size;
    uv = (vec2<f32>((_e226 + vec2<i32>(((_e227 * _e228) + 1i), 1i))) / vec2<f32>(_e234));
    let _e238 = ndc[2u];
    let _e239 = (*lightSlot);
    let _e243 = unnamed.shadowLights[_e239][2u];
    z_1 = (_e238 - _e243);
    let _e245 = uv;
    let _e246 = textureGather(0, dlightShadowAtlas, dlightShadowSampler, _e245);
    depths_1 = _e246.wzxy;
    let _e248 = depths_1;
    param = _e248;
    let _e249 = weight_1;
    param_1 = _e249;
    let _e250 = z_1;
    param_2 = _e250;
    let _e251 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param), (&param_1), (&param_2));
    solid_1 = _e251;
    let _e252 = (*lightSlot);
    let _e256 = unnamed.shadowLights[_e252][3u];
    let _e258 = face;
    if ((u32(_e256) & (1u << bitcast<u32>(_e258))) == 0u) {
        let _e263 = solid_1;
        return _e263;
    }
    let _e264 = uv;
    let _e266 = textureGather(0, dlightShadowAtlas, dlightShadowSampler, (_e264 + vec2<f32>(0f, 0.5f)));
    depths_1 = _e266.wzxy;
    let _e268 = depths_1;
    param_3 = _e268;
    let _e269 = weight_1;
    param_4 = _e269;
    let _e270 = z_1;
    param_5 = _e270;
    let _e271 = wired_point_pcf_u0028_vf4_u003b_vf2_u003b_f1_u003b((&param_3), (&param_4), (&param_5));
    let _e272 = solid_1;
    param_6 = _e272;
    param_7 = _e271;
    let _e273 = wired_point_transmission_u0028_f1_u003b_f1_u003b((&param_6), (&param_7));
    return _e273;
}

fn wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(n: ptr<function, vec3<f32>>, v: ptr<function, vec3<f32>>, l: ptr<function, vec3<f32>>, base_1: ptr<function, vec3<f32>>, orm: ptr<function, vec3<f32>>) -> vec3<f32> {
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

    let _e102 = (*l);
    let _e103 = (*v);
    let _e105 = (*l);
    let _e106 = (*v);
    let _e108 = (*l);
    let _e109 = (*v);
    h = ((_e102 + _e103) / vec3(sqrt(max(dot((_e105 + _e106), (_e108 + _e109)), 0.0000000001f))));
    let _e116 = (*n);
    let _e117 = (*l);
    nl = clamp(dot(_e116, _e117), 0f, 1f);
    let _e120 = (*n);
    let _e121 = (*v);
    nv = max(dot(_e120, _e121), 0.001f);
    let _e124 = (*n);
    let _e125 = h;
    nh = clamp(dot(_e124, _e125), 0f, 1f);
    let _e129 = (*orm)[1u];
    r = clamp(_e129, 0.08f, 1f);
    let _e131 = r;
    let _e132 = r;
    let _e134 = r;
    let _e136 = r;
    a2_ = (((_e131 * _e132) * _e134) * _e136);
    let _e138 = nh;
    let _e139 = nh;
    let _e141 = a2_;
    d = (((_e138 * _e139) * (_e141 - 1f)) + 1f);
    let _e145 = r;
    let _e147 = r;
    k = (((_e145 + 1f) * (_e147 + 1f)) * 0.125f);
    let _e151 = (*base_1);
    let _e153 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e151, vec3(_e153));
    let _e156 = f0_;
    let _e157 = f0_;
    let _e160 = (*v);
    let _e161 = h;
    F = (_e156 + ((vec3(1f) - _e157) * pow((1f - clamp(dot(_e160, _e161), 0f, 1f)), 5f)));
    let _e168 = F;
    let _e172 = (*orm)[2u];
    let _e175 = (*base_1);
    let _e177 = F;
    let _e178 = a2_;
    let _e180 = d;
    let _e182 = d;
    let _e184 = nv;
    let _e185 = k;
    let _e188 = nl;
    let _e189 = k;
    return ((((vec3(1f) - _e168) * (1f - _e172)) * _e175) + ((_e177 * _e178) / vec3(((((4f * _e180) * _e182) * mix(_e184, 1f, _e185)) * mix(_e188, 1f, _e189)))));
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
    var uv_1: vec2<f32>;
    var pattern: f32;
    var local_1: f32;
    var local_2: f32;
    var edge_1: f32;
    var radial: f32;
    var local_3: f32;
    var local_4: f32;

    let _e110 = (*tag);
    bits = (u32(-(_e110)) - 1u);
    let _e114 = bits;
    inner = (f32((_e114 & 63u)) / 63f);
    let _e118 = bits;
    outer = (f32(((_e118 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e124 = bits;
    fill = (f32(((_e124 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e130 = bits;
    curve = ((_e130 >> bitcast<u32>(16u)) & 3u);
    let _e134 = bits;
    cookie = ((_e134 >> bitcast<u32>(18u)) & 3u);
    let _e138 = bits;
    bounce = (f32(((_e138 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e144 = (*toLight);
    let _e146 = (*axis);
    cosine = dot(-(_e144), _e146);
    let _e148 = outer;
    let _e149 = inner;
    let _e150 = cosine;
    cone = smoothstep(_e148, _e149, _e150);
    let _e152 = cookie;
    let _e154 = cone;
    if ((_e152 != 0u) && (_e154 > 0f)) {
        let _e158 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e158) < 0.99f)));
        let _e163 = up;
        let _e164 = (*axis);
        right = normalize(cross(_e163, _e164));
        let _e167 = (*toLight);
        let _e168 = right;
        let _e170 = (*toLight);
        let _e171 = (*axis);
        let _e172 = right;
        let _e176 = cosine;
        uv_1 = (vec2<f32>(dot(_e167, _e168), dot(_e170, cross(_e171, _e172))) / vec2(max(_e176, 0.05f)));
        let _e180 = cookie;
        if (_e180 == 1u) {
            let _e183 = uv_1[0u];
            let _e186 = uv_1[1u];
            local_1 = min(abs(_e183), abs(_e186));
        } else {
            let _e189 = cookie;
            if (_e189 == 2u) {
                let _e191 = uv_1;
                let _e192 = uv_1;
                local_2 = abs((dot(_e191, _e192) - 0.24f));
            } else {
                let _e197 = uv_1[0u];
                local_2 = abs((abs(_e197) - 0.32f));
            }
            let _e201 = local_2;
            local_1 = _e201;
        }
        let _e202 = local_1;
        pattern = _e202;
        let _e203 = pattern;
        let _e207 = cone;
        cone = (_e207 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e203))));
    }
    let _e209 = (*distance2_);
    edge_1 = max((1f - _e209), 0f);
    let _e212 = curve;
    if (_e212 == 0u) {
        let _e214 = edge_1;
        local_3 = _e214;
    } else {
        let _e215 = curve;
        if (_e215 == 1u) {
            let _e217 = edge_1;
            let _e218 = edge_1;
            local_4 = (_e217 * _e218);
        } else {
            let _e220 = edge_1;
            let _e221 = edge_1;
            let _e223 = curve;
            let _e226 = (*distance2_);
            local_4 = ((_e220 * _e221) / (1f + (select(12f, 4f, (_e223 == 2u)) * _e226)));
        }
        let _e230 = local_4;
        local_3 = _e230;
    }
    let _e231 = local_3;
    radial = _e231;
    let _e232 = radial;
    let _e233 = fill;
    let _e234 = cone;
    let _e237 = bounce;
    let _e238 = edge_1;
    let _e240 = edge_1;
    return vec2<f32>((_e232 * mix(_e233, 1f, _e234)), ((_e237 * _e238) * _e240));
}

fn wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(source: ptr<function, vec4<f32>>, radiance: ptr<function, vec4<f32>>, endpoint: ptr<function, vec4<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>, viewDir: ptr<function, vec3<f32>>, albedo: ptr<function, vec3<f32>>, orm_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var delta: vec3<f32>;
    var segment: vec3<f32>;
    var len2_: f32;
    var d2_: f32;
    var fraction: f32;
    var dir: vec3<f32>;
    var weights: vec2<f32>;
    var param_8: f32;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: f32;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var param_16: vec3<f32>;
    var halfDir: vec3<f32>;
    var spec: f32;
    var diffuse: f32;

    let _e114 = (*source);
    let _e116 = (*position);
    delta = (_e114.xyz - _e116);
    let _e119 = (*endpoint)[3u];
    if (_e119 > 0.5f) {
        let _e121 = (*endpoint);
        let _e123 = (*source);
        segment = (_e121.xyz - _e123.xyz);
        let _e126 = segment;
        let _e127 = segment;
        len2_ = dot(_e126, _e127);
        let _e129 = len2_;
        if (_e129 > 0.000001f) {
            let _e131 = segment;
            let _e132 = delta;
            let _e133 = segment;
            let _e136 = len2_;
            let _e140 = delta;
            delta = (_e140 + (_e131 * clamp((-(dot(_e132, _e133)) / _e136), 0f, 1f)));
        }
    }
    let _e142 = delta;
    let _e143 = delta;
    d2_ = dot(_e142, _e143);
    let _e145 = d2_;
    let _e147 = (*radiance)[3u];
    fraction = (_e145 * _e147);
    let _e149 = fraction;
    let _e151 = d2_;
    if ((_e149 >= 1f) || (_e151 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e154 = delta;
    dir = normalize(_e154);
    let _e156 = fraction;
    weights = vec2<f32>((1f - _e156), 0f);
    let _e160 = (*endpoint)[3u];
    if (_e160 < 0f) {
        let _e163 = (*endpoint)[3u];
        param_8 = _e163;
        let _e164 = (*endpoint);
        param_9 = _e164.xyz;
        let _e166 = dir;
        param_10 = _e166;
        let _e167 = fraction;
        param_11 = _e167;
        let _e168 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        weights = _e168;
    }
    let _e170 = (*orm_1)[0u];
    if (_e170 >= 0f) {
        let _e172 = (*radiance);
        let _e174 = (*normal);
        param_12 = _e174;
        let _e175 = (*viewDir);
        param_13 = _e175;
        let _e176 = dir;
        param_14 = _e176;
        let _e177 = (*albedo);
        param_15 = _e177;
        let _e178 = (*orm_1);
        param_16 = _e178;
        let _e179 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_12), (&param_13), (&param_14), (&param_15), (&param_16));
        let _e180 = (*normal);
        let _e181 = dir;
        let _e186 = weights[0u];
        let _e188 = (*albedo);
        let _e190 = weights[1u];
        return (_e172.xyz * (((_e179 * max(dot(_e180, _e181), 0f)) * _e186) + (_e188 * _e190)));
    }
    let _e194 = dir;
    let _e195 = (*viewDir);
    halfDir = (_e194 + _e195);
    let _e197 = (*normal);
    let _e198 = halfDir;
    let _e200 = halfDir;
    let _e201 = halfDir;
    spec = max((dot(_e197, _e198) / sqrt(max(dot(_e200, _e201), 0.0000000001f))), 0f);
    let _e207 = (*normal);
    let _e208 = dir;
    diffuse = max(dot(_e207, _e208), 0f);
    let _e211 = (*albedo);
    let _e212 = (*radiance);
    let _e215 = diffuse;
    let _e216 = spec;
    let _e221 = weights[0u];
    let _e224 = weights[1u];
    return ((_e211 * _e212.xyz) * (((_e215 + (0.2f * pow(_e216, 10f))) * _e221) + _e224));
}

fn fp_light_contrib_u0028_u1_u003b_vf3_u003b_vf3_u003b_vf4_u003b_vf3_u003b(li: ptr<function, u32>, Np: ptr<function, vec3<f32>>, nV: ptr<function, vec3<f32>>, base_2: ptr<function, vec4<f32>>, world_pos_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var L: Light;
    var contribution: vec3<f32>;
    var param_17: vec4<f32>;
    var param_18: vec4<f32>;
    var param_19: vec4<f32>;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec3<f32>;
    var occ: f32;
    var slot: i32;
    var param_25: vec3<f32>;
    var param_26: vec3<f32>;
    var param_27: i32;
    var numShadowLights: i32;
    var s: i32;
    var param_28: vec3<f32>;
    var param_29: vec3<f32>;
    var param_30: i32;
    var phi_986_: bool;
    var phi_1031_: bool;

    let _e112 = (*li);
    let _e115 = unnamed_2.dlights[_e112];
    L.posRadius = _e115.posRadius;
    L.color = _e115.color;
    L.posRadius2_ = _e115.posRadius2_;
    let _e123 = L.posRadius;
    param_17 = _e123;
    let _e125 = L.color;
    param_18 = _e125;
    let _e127 = L.posRadius2_;
    param_19 = _e127;
    let _e128 = (*world_pos_1);
    param_20 = _e128;
    let _e129 = (*Np);
    param_21 = _e129;
    let _e130 = (*nV);
    param_22 = _e130;
    let _e131 = (*base_2);
    param_23 = _e131.xyz;
    param_24 = vec3<f32>(-1f, -1f, -1f);
    let _e133 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    contribution = _e133;
    occ = 1f;
    let _e136 = L.posRadius2_[3u];
    if (_e136 == 0f) {
        let _e140 = L.posRadius2_[0u];
        slot = (i32(_e140) - 1i);
        let _e143 = slot;
        let _e144 = (_e143 >= 0i);
        phi_986_ = _e144;
        if _e144 {
            let _e145 = slot;
            let _e148 = unnamed.shadowMeta[0u];
            phi_986_ = (_e145 < i32(_e148));
        }
        let _e152 = phi_986_;
        if _e152 {
            let _e153 = (*world_pos_1);
            let _e155 = L.posRadius;
            let _e158 = (*world_pos_1);
            param_25 = _e158;
            param_26 = (_e153 - _e155.xyz);
            let _e159 = slot;
            param_27 = _e159;
            let _e160 = dlightShadowOcclusion_u0028_vf3_u003b_vf3_u003b_i1_u003b((&param_25), (&param_26), (&param_27));
            occ = _e160;
        }
        let _e161 = contribution;
        let _e162 = occ;
        return (_e161 * _e162);
    }
    let _e166 = unnamed.shadowMeta[0u];
    numShadowLights = i32((_e166 + 0.5f));
    s = 0i;
    loop {
        let _e169 = s;
        let _e170 = numShadowLights;
        if (_e169 < _e170) {
            let _e172 = s;
            let _e176 = unnamed.shadowLights[_e172][1u];
            let _e177 = (_e176 > 0.5f);
            phi_1031_ = _e177;
            if _e177 {
                let _e178 = s;
                let _e182 = unnamed.shadowLights[_e178][0u];
                let _e185 = (*li);
                phi_1031_ = (u32((_e182 + 0.5f)) == _e185);
            }
            let _e188 = phi_1031_;
            if _e188 {
                let _e189 = (*world_pos_1);
                let _e191 = L.posRadius;
                let _e194 = (*world_pos_1);
                param_28 = _e194;
                param_29 = (_e189 - _e191.xyz);
                let _e195 = s;
                param_30 = _e195;
                let _e196 = dlightShadowOcclusion_u0028_vf3_u003b_vf3_u003b_i1_u003b((&param_28), (&param_29), (&param_30));
                occ = _e196;
                break;
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e197 = s;
            s = (_e197 + 1i);
        }
    }
    let _e199 = contribution;
    let _e200 = occ;
    return (_e199 * _e200);
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e91 = (*c);
    (*c) = max(_e91, vec3<f32>(0f, 0f, 0f));
    let _e93 = (*c);
    cutoff = (_e93 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e95 = (*c);
    lo = (_e95 / vec3(12.92f));
    let _e98 = (*c);
    hi = pow(((_e98 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e103 = hi;
    let _e104 = lo;
    let _e105 = cutoff;
    return mix(_e103, _e104, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e105));
}

fn main_1() {
    var base_3: vec4<f32>;
    var param_31: vec3<f32>;
    var tx: u32;
    var ty: u32;
    var tilesX: u32;
    var tilesY: u32;
    var tileBase: u32;
    var count: u32;
    var Np_1: vec3<f32>;
    var nV_1: vec3<f32>;
    var lit: vec3<f32>;
    var k_1: u32;
    var param_32: u32;
    var param_33: vec3<f32>;
    var param_34: vec3<f32>;
    var param_35: vec4<f32>;
    var param_36: vec3<f32>;
    var cs: f32;
    var cell: vec3<i32>;
    var ci: i32;
    var cBase: u32;
    var cN: u32;
    var k_2: u32;
    var param_37: u32;
    var param_38: vec3<f32>;
    var param_39: vec3<f32>;
    var param_40: vec4<f32>;
    var param_41: vec3<f32>;
    var phi_1231_: bool;

    let _e118 = unnamed_1.packed_indices[0i][0u];
    let _e124 = unnamed_1.packed_indices[0i][0u];
    let _e129 = frag_tex_coord_1;
    let _e130 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    base_3 = _e130;
    let _e131 = base_3;
    param_31 = _e131.xyz;
    let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_31));
    base_3[0u] = _e133.x;
    base_3[1u] = _e133.y;
    base_3[2u] = _e133.z;
    let _e141 = gl_FragCoord_1[0u];
    tx = (u32(_e141) / 16u);
    let _e145 = gl_FragCoord_1[1u];
    ty = (u32(_e145) / 16u);
    let _e150 = unnamed_3.tileParams[2u];
    tilesX = u32(_e150);
    let _e154 = unnamed_3.tileParams[3u];
    tilesY = u32(_e154);
    let _e156 = tilesX;
    if (_e156 == 0u) {
        tilesX = 1u;
    }
    let _e158 = tx;
    let _e159 = tilesX;
    if (_e158 >= _e159) {
        let _e161 = tilesX;
        tx = (_e161 - 1u);
    }
    let _e163 = ty;
    let _e164 = tilesY;
    if (_e163 >= _e164) {
        let _e166 = tilesY;
        ty = (_e166 - 1u);
    }
    let _e168 = ty;
    let _e169 = tilesX;
    let _e171 = tx;
    tileBase = (((_e168 * _e169) + _e171) * 33u);
    let _e174 = tileBase;
    let _e177 = unnamed_4.tileLights[_e174];
    count = _e177;
    let _e178 = count;
    if (_e178 > 32u) {
        count = 32u;
    }
    let _e180 = world_normal_1;
    Np_1 = normalize(_e180);
    let _e182 = world_view_1;
    nV_1 = normalize(_e182);
    lit = vec3<f32>(0f, 0f, 0f);
    k_1 = 0u;
    loop {
        let _e184 = k_1;
        let _e185 = count;
        if (_e184 < _e185) {
            let _e187 = tileBase;
            let _e189 = k_1;
            let _e193 = unnamed_4.tileLights[((_e187 + 1u) + _e189)];
            param_32 = _e193;
            let _e194 = Np_1;
            param_33 = _e194;
            let _e195 = nV_1;
            param_34 = _e195;
            let _e196 = base_3;
            param_35 = _e196;
            let _e197 = world_pos_2;
            param_36 = _e197;
            let _e198 = fp_light_contrib_u0028_u1_u003b_vf3_u003b_vf3_u003b_vf4_u003b_vf3_u003b((&param_32), (&param_33), (&param_34), (&param_35), (&param_36));
            let _e199 = lit;
            lit = (_e199 + _e198);
            continue;
        } else {
            break;
        }
        continuing {
            let _e201 = k_1;
            k_1 = (_e201 + bitcast<u32>(1i));
        }
    }
    let _e206 = unnamed_5.gridOrigin[3u];
    cs = _e206;
    let _e207 = cs;
    if (_e207 > 0f) {
        let _e209 = world_pos_2;
        let _e211 = unnamed_5.gridOrigin;
        let _e214 = cs;
        cell = vec3<i32>(floor(((_e209 - _e211.xyz) / vec3(_e214))));
        let _e219 = cell;
        let _e221 = all((_e219 >= vec3<i32>(0i, 0i, 0i)));
        phi_1231_ = _e221;
        if _e221 {
            let _e222 = cell;
            let _e224 = unnamed_5.gridDims;
            phi_1231_ = all((_e222 < _e224.xyz));
        }
        let _e229 = phi_1231_;
        if _e229 {
            let _e231 = cell[2u];
            let _e234 = unnamed_5.gridDims[1u];
            let _e237 = cell[1u];
            let _e241 = unnamed_5.gridDims[0u];
            let _e244 = cell[0u];
            ci = ((((_e231 * _e234) + _e237) * _e241) + _e244);
            let _e246 = ci;
            cBase = (bitcast<u32>(_e246) * 33u);
            let _e249 = cBase;
            let _e252 = unnamed_6.clusterLights[_e249];
            cN = _e252;
            let _e253 = cN;
            if (_e253 > 32u) {
                cN = 32u;
            }
            k_2 = 0u;
            loop {
                let _e255 = k_2;
                let _e256 = cN;
                if (_e255 < _e256) {
                    let _e258 = cBase;
                    let _e260 = k_2;
                    let _e264 = unnamed_6.clusterLights[((_e258 + 1u) + _e260)];
                    param_37 = _e264;
                    let _e265 = Np_1;
                    param_38 = _e265;
                    let _e266 = nV_1;
                    param_39 = _e266;
                    let _e267 = base_3;
                    param_40 = _e267;
                    let _e268 = world_pos_2;
                    param_41 = _e268;
                    let _e269 = fp_light_contrib_u0028_u1_u003b_vf3_u003b_vf3_u003b_vf4_u003b_vf3_u003b((&param_37), (&param_38), (&param_39), (&param_40), (&param_41));
                    let _e270 = lit;
                    lit = (_e270 + _e269);
                    continue;
                } else {
                    break;
                }
                continuing {
                    let _e272 = k_2;
                    k_2 = (_e272 + bitcast<u32>(1i));
                }
            }
        }
    }
    let _e275 = wired_advanced_fog_amount_u0028_();
    let _e277 = lit;
    lit = (_e277 * (1f - _e275));
    let _e279 = lit;
    let _e281 = base_3[3u];
    out_color = vec4<f32>(_e279.x, _e279.y, _e279.z, _e281);
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(2) world_normal: vec3<f32>, @location(3) world_view: vec3<f32>, @location(1) world_pos: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord_1 = frag_tex_coord;
    world_normal_1 = world_normal;
    world_view_1 = world_view;
    world_pos_2 = world_pos;
    main_1();
    let _e11 = out_color;
    return _e11;
}
