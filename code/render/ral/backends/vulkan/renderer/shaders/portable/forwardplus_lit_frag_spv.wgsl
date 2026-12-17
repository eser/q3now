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

    let _e89 = unnamed_1.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e89 + 0.5f));
    let _e94 = unnamed_1.advancedFogTypeFarEnabled[2u];
    let _e96 = fogType;
    let _e99 = fogType;
    return (((_e94 > 0.5f) && (_e96 >= 1i)) && (_e99 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e89 = wired_advanced_fog_enabled_u0028_();
    if !(_e89) {
        return 0f;
    }
    let _e92 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e92, 0.000001f));
    let _e97 = unnamed_1.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e97 + 0.5f));
    let _e100 = fogType_1;
    if (_e100 == 1i) {
        let _e104 = unnamed_1.advancedFogTypeFarEnabled[1u];
        if (_e104 <= 0f) {
            return 0f;
        }
        let _e106 = viewDepth;
        let _e109 = unnamed_1.advancedFogTypeFarEnabled[1u];
        return clamp((_e106 / _e109), 0f, 1f);
    }
    let _e114 = unnamed_1.advancedFogColorDensity[3u];
    let _e116 = viewDepth;
    opticalDepth = (max(_e114, 0f) * _e116);
    let _e118 = fogType_1;
    if (_e118 == 2i) {
        let _e120 = opticalDepth;
        return clamp((1f - exp(-(_e120))), 0f, 1f);
    }
    let _e125 = opticalDepth;
    let _e126 = opticalDepth;
    return clamp((1f - exp(-((_e125 * _e126)))), 0f, 1f);
}

fn dlightShadowOcclusion_u0028_vf3_u003b_vf3_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, lightToFrag: ptr<function, vec3<f32>>, lightSlot: ptr<function, i32>) -> f32 {
    var a: vec3<f32>;
    var face: i32;
    var col: i32;
    var clip: vec4<f32>;
    var ndc: vec3<f32>;
    var faceUV: vec2<f32>;
    var cols: f32;
    var atlasUV: vec2<f32>;
    var storedDepth: f32;
    var receiverDepth: f32;
    var phi_86_: bool;
    var phi_168_: bool;
    var phi_175_: bool;
    var phi_182_: bool;
    var phi_189_: bool;

    let _e99 = (*lightToFrag);
    a = abs(_e99);
    let _e102 = a[0u];
    let _e104 = a[1u];
    let _e105 = (_e102 >= _e104);
    phi_86_ = _e105;
    if _e105 {
        let _e107 = a[0u];
        let _e109 = a[2u];
        phi_86_ = (_e107 >= _e109);
    }
    let _e112 = phi_86_;
    if _e112 {
        let _e114 = (*lightToFrag)[0u];
        face = select(1i, 0i, (_e114 >= 0f));
    } else {
        let _e118 = a[1u];
        let _e120 = a[2u];
        if (_e118 >= _e120) {
            let _e123 = (*lightToFrag)[1u];
            face = select(3i, 2i, (_e123 >= 0f));
        } else {
            let _e127 = (*lightToFrag)[2u];
            face = select(5i, 4i, (_e127 >= 0f));
        }
    }
    let _e130 = (*lightSlot);
    let _e132 = face;
    col = ((_e130 * 6i) + _e132);
    let _e134 = col;
    let _e137 = unnamed.shadowFaceMVP[_e134];
    let _e138 = (*worldPos);
    clip = (_e137 * vec4<f32>(_e138.x, _e138.y, _e138.z, 1f));
    let _e145 = clip[3u];
    if (_e145 <= 0f) {
        return 1f;
    }
    let _e147 = clip;
    let _e150 = clip[3u];
    ndc = (_e147.xyz / vec3(_e150));
    let _e154 = ndc[0u];
    let _e155 = (_e154 < -1f);
    phi_168_ = _e155;
    if !(_e155) {
        let _e158 = ndc[0u];
        phi_168_ = (_e158 > 1f);
    }
    let _e161 = phi_168_;
    phi_175_ = _e161;
    if !(_e161) {
        let _e164 = ndc[1u];
        phi_175_ = (_e164 < -1f);
    }
    let _e167 = phi_175_;
    phi_182_ = _e167;
    if !(_e167) {
        let _e170 = ndc[1u];
        phi_182_ = (_e170 > 1f);
    }
    let _e173 = phi_182_;
    phi_189_ = _e173;
    if !(_e173) {
        let _e176 = ndc[2u];
        phi_189_ = (_e176 > 1f);
    }
    let _e179 = phi_189_;
    if _e179 {
        return 1f;
    }
    let _e180 = ndc;
    faceUV = ((_e180.xy * 0.5f) + vec2(0.5f));
    let _e187 = unnamed.shadowMeta[1u];
    cols = max(_e187, 6f);
    let _e189 = col;
    let _e192 = faceUV[0u];
    let _e194 = cols;
    let _e197 = faceUV[1u];
    atlasUV = vec2<f32>(((f32(_e189) + _e192) / _e194), _e197);
    let _e199 = atlasUV;
    let _e200 = textureSample(dlightShadowAtlas, dlightShadowSampler, _e199);
    storedDepth = _e200.x;
    let _e203 = ndc[2u];
    receiverDepth = _e203;
    let _e204 = receiverDepth;
    let _e205 = (*lightSlot);
    let _e209 = unnamed.shadowLights[_e205][2u];
    let _e211 = storedDepth;
    return select(1f, 0f, ((_e204 - _e209) > _e211));
}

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

    let _e101 = (*l);
    let _e102 = (*v);
    let _e104 = (*l);
    let _e105 = (*v);
    let _e107 = (*l);
    let _e108 = (*v);
    h = ((_e101 + _e102) / vec3(sqrt(max(dot((_e104 + _e105), (_e107 + _e108)), 0.0000000001f))));
    let _e115 = (*n);
    let _e116 = (*l);
    nl = clamp(dot(_e115, _e116), 0f, 1f);
    let _e119 = (*n);
    let _e120 = (*v);
    nv = max(dot(_e119, _e120), 0.001f);
    let _e123 = (*n);
    let _e124 = h;
    nh = clamp(dot(_e123, _e124), 0f, 1f);
    let _e128 = (*orm)[1u];
    r = clamp(_e128, 0.08f, 1f);
    let _e130 = r;
    let _e131 = r;
    let _e133 = r;
    let _e135 = r;
    a2_ = (((_e130 * _e131) * _e133) * _e135);
    let _e137 = nh;
    let _e138 = nh;
    let _e140 = a2_;
    d = (((_e137 * _e138) * (_e140 - 1f)) + 1f);
    let _e144 = r;
    let _e146 = r;
    k = (((_e144 + 1f) * (_e146 + 1f)) * 0.125f);
    let _e150 = (*base);
    let _e152 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e150, vec3(_e152));
    let _e155 = f0_;
    let _e156 = f0_;
    let _e159 = (*v);
    let _e160 = h;
    F = (_e155 + ((vec3(1f) - _e156) * pow((1f - clamp(dot(_e159, _e160), 0f, 1f)), 5f)));
    let _e167 = F;
    let _e171 = (*orm)[2u];
    let _e174 = (*base);
    let _e176 = F;
    let _e177 = a2_;
    let _e179 = d;
    let _e181 = d;
    let _e183 = nv;
    let _e184 = k;
    let _e187 = nl;
    let _e188 = k;
    return ((((vec3(1f) - _e167) * (1f - _e171)) * _e174) + ((_e176 * _e177) / vec3(((((4f * _e179) * _e181) * mix(_e183, 1f, _e184)) * mix(_e187, 1f, _e188)))));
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

    let _e109 = (*tag);
    bits = (u32(-(_e109)) - 1u);
    let _e113 = bits;
    inner = (f32((_e113 & 63u)) / 63f);
    let _e117 = bits;
    outer = (f32(((_e117 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e123 = bits;
    fill = (f32(((_e123 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e129 = bits;
    curve = ((_e129 >> bitcast<u32>(16u)) & 3u);
    let _e133 = bits;
    cookie = ((_e133 >> bitcast<u32>(18u)) & 3u);
    let _e137 = bits;
    bounce = (f32(((_e137 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e143 = (*toLight);
    let _e145 = (*axis);
    cosine = dot(-(_e143), _e145);
    let _e147 = outer;
    let _e148 = inner;
    let _e149 = cosine;
    cone = smoothstep(_e147, _e148, _e149);
    let _e151 = cookie;
    let _e153 = cone;
    if ((_e151 != 0u) && (_e153 > 0f)) {
        let _e157 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e157) < 0.99f)));
        let _e162 = up;
        let _e163 = (*axis);
        right = normalize(cross(_e162, _e163));
        let _e166 = (*toLight);
        let _e167 = right;
        let _e169 = (*toLight);
        let _e170 = (*axis);
        let _e171 = right;
        let _e175 = cosine;
        uv = (vec2<f32>(dot(_e166, _e167), dot(_e169, cross(_e170, _e171))) / vec2(max(_e175, 0.05f)));
        let _e179 = cookie;
        if (_e179 == 1u) {
            let _e182 = uv[0u];
            let _e185 = uv[1u];
            local = min(abs(_e182), abs(_e185));
        } else {
            let _e188 = cookie;
            if (_e188 == 2u) {
                let _e190 = uv;
                let _e191 = uv;
                local_1 = abs((dot(_e190, _e191) - 0.24f));
            } else {
                let _e196 = uv[0u];
                local_1 = abs((abs(_e196) - 0.32f));
            }
            let _e200 = local_1;
            local = _e200;
        }
        let _e201 = local;
        pattern = _e201;
        let _e202 = pattern;
        let _e206 = cone;
        cone = (_e206 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e202))));
    }
    let _e208 = (*distance2_);
    edge = max((1f - _e208), 0f);
    let _e211 = curve;
    if (_e211 == 0u) {
        let _e213 = edge;
        local_2 = _e213;
    } else {
        let _e214 = curve;
        if (_e214 == 1u) {
            let _e216 = edge;
            let _e217 = edge;
            local_3 = (_e216 * _e217);
        } else {
            let _e219 = edge;
            let _e220 = edge;
            let _e222 = curve;
            let _e225 = (*distance2_);
            local_3 = ((_e219 * _e220) / (1f + (select(12f, 4f, (_e222 == 2u)) * _e225)));
        }
        let _e229 = local_3;
        local_2 = _e229;
    }
    let _e230 = local_2;
    radial = _e230;
    let _e231 = radial;
    let _e232 = fill;
    let _e233 = cone;
    let _e236 = bounce;
    let _e237 = edge;
    let _e239 = edge;
    return vec2<f32>((_e231 * mix(_e232, 1f, _e233)), ((_e236 * _e237) * _e239));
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

    let _e113 = (*source);
    let _e115 = (*position);
    delta = (_e113.xyz - _e115);
    let _e118 = (*endpoint)[3u];
    if (_e118 > 0.5f) {
        let _e120 = (*endpoint);
        let _e122 = (*source);
        segment = (_e120.xyz - _e122.xyz);
        let _e125 = segment;
        let _e126 = segment;
        len2_ = dot(_e125, _e126);
        let _e128 = len2_;
        if (_e128 > 0.000001f) {
            let _e130 = segment;
            let _e131 = delta;
            let _e132 = segment;
            let _e135 = len2_;
            let _e139 = delta;
            delta = (_e139 + (_e130 * clamp((-(dot(_e131, _e132)) / _e135), 0f, 1f)));
        }
    }
    let _e141 = delta;
    let _e142 = delta;
    d2_ = dot(_e141, _e142);
    let _e144 = d2_;
    let _e146 = (*radiance)[3u];
    fraction = (_e144 * _e146);
    let _e148 = fraction;
    let _e150 = d2_;
    if ((_e148 >= 1f) || (_e150 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e153 = delta;
    dir = normalize(_e153);
    let _e155 = fraction;
    weights = vec2<f32>((1f - _e155), 0f);
    let _e159 = (*endpoint)[3u];
    if (_e159 < 0f) {
        let _e162 = (*endpoint)[3u];
        param = _e162;
        let _e163 = (*endpoint);
        param_1 = _e163.xyz;
        let _e165 = dir;
        param_2 = _e165;
        let _e166 = fraction;
        param_3 = _e166;
        let _e167 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
        weights = _e167;
    }
    let _e169 = (*orm_1)[0u];
    if (_e169 >= 0f) {
        let _e171 = (*radiance);
        let _e173 = (*normal);
        param_4 = _e173;
        let _e174 = (*viewDir);
        param_5 = _e174;
        let _e175 = dir;
        param_6 = _e175;
        let _e176 = (*albedo);
        param_7 = _e176;
        let _e177 = (*orm_1);
        param_8 = _e177;
        let _e178 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        let _e179 = (*normal);
        let _e180 = dir;
        let _e185 = weights[0u];
        let _e187 = (*albedo);
        let _e189 = weights[1u];
        return (_e171.xyz * (((_e178 * max(dot(_e179, _e180), 0f)) * _e185) + (_e187 * _e189)));
    }
    let _e193 = dir;
    let _e194 = (*viewDir);
    halfDir = (_e193 + _e194);
    let _e196 = (*normal);
    let _e197 = halfDir;
    let _e199 = halfDir;
    let _e200 = halfDir;
    spec = max((dot(_e196, _e197) / sqrt(max(dot(_e199, _e200), 0.0000000001f))), 0f);
    let _e206 = (*normal);
    let _e207 = dir;
    diffuse = max(dot(_e206, _e207), 0f);
    let _e210 = (*albedo);
    let _e211 = (*radiance);
    let _e214 = diffuse;
    let _e215 = spec;
    let _e220 = weights[0u];
    let _e223 = weights[1u];
    return ((_e210 * _e211.xyz) * (((_e214 + (0.2f * pow(_e215, 10f))) * _e220) + _e223));
}

fn fp_light_contrib_u0028_u1_u003b_vf3_u003b_vf3_u003b_vf4_u003b_vf3_u003b(li: ptr<function, u32>, Np: ptr<function, vec3<f32>>, nV: ptr<function, vec3<f32>>, base_1: ptr<function, vec4<f32>>, world_pos_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var L: Light;
    var contribution: vec3<f32>;
    var param_9: vec4<f32>;
    var param_10: vec4<f32>;
    var param_11: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var param_16: vec3<f32>;
    var occ: f32;
    var slot: i32;
    var param_17: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: i32;
    var numShadowLights: i32;
    var s: i32;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: i32;
    var phi_868_: bool;
    var phi_913_: bool;

    let _e111 = (*li);
    let _e114 = unnamed_2.dlights[_e111];
    L.posRadius = _e114.posRadius;
    L.color = _e114.color;
    L.posRadius2_ = _e114.posRadius2_;
    let _e122 = L.posRadius;
    param_9 = _e122;
    let _e124 = L.color;
    param_10 = _e124;
    let _e126 = L.posRadius2_;
    param_11 = _e126;
    let _e127 = (*world_pos_1);
    param_12 = _e127;
    let _e128 = (*Np);
    param_13 = _e128;
    let _e129 = (*nV);
    param_14 = _e129;
    let _e130 = (*base_1);
    param_15 = _e130.xyz;
    param_16 = vec3<f32>(-1f, -1f, -1f);
    let _e132 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14), (&param_15), (&param_16));
    contribution = _e132;
    occ = 1f;
    let _e135 = L.posRadius2_[3u];
    if (_e135 == 0f) {
        let _e139 = L.posRadius2_[0u];
        slot = (i32(_e139) - 1i);
        let _e142 = slot;
        let _e143 = (_e142 >= 0i);
        phi_868_ = _e143;
        if _e143 {
            let _e144 = slot;
            let _e147 = unnamed.shadowMeta[0u];
            phi_868_ = (_e144 < i32(_e147));
        }
        let _e151 = phi_868_;
        if _e151 {
            let _e152 = (*world_pos_1);
            let _e154 = L.posRadius;
            let _e157 = (*world_pos_1);
            param_17 = _e157;
            param_18 = (_e152 - _e154.xyz);
            let _e158 = slot;
            param_19 = _e158;
            let _e159 = dlightShadowOcclusion_u0028_vf3_u003b_vf3_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
            occ = _e159;
        }
        let _e160 = contribution;
        let _e161 = occ;
        return (_e160 * _e161);
    }
    let _e165 = unnamed.shadowMeta[0u];
    numShadowLights = i32((_e165 + 0.5f));
    s = 0i;
    loop {
        let _e168 = s;
        let _e169 = numShadowLights;
        if (_e168 < _e169) {
            let _e171 = s;
            let _e175 = unnamed.shadowLights[_e171][1u];
            let _e176 = (_e175 > 0.5f);
            phi_913_ = _e176;
            if _e176 {
                let _e177 = s;
                let _e181 = unnamed.shadowLights[_e177][0u];
                let _e184 = (*li);
                phi_913_ = (u32((_e181 + 0.5f)) == _e184);
            }
            let _e187 = phi_913_;
            if _e187 {
                let _e188 = (*world_pos_1);
                let _e190 = L.posRadius;
                let _e193 = (*world_pos_1);
                param_20 = _e193;
                param_21 = (_e188 - _e190.xyz);
                let _e194 = s;
                param_22 = _e194;
                let _e195 = dlightShadowOcclusion_u0028_vf3_u003b_vf3_u003b_i1_u003b((&param_20), (&param_21), (&param_22));
                occ = _e195;
                break;
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e196 = s;
            s = (_e196 + 1i);
        }
    }
    let _e198 = contribution;
    let _e199 = occ;
    return (_e198 * _e199);
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e90 = (*c);
    (*c) = max(_e90, vec3<f32>(0f, 0f, 0f));
    let _e92 = (*c);
    cutoff = (_e92 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e94 = (*c);
    lo = (_e94 / vec3(12.92f));
    let _e97 = (*c);
    hi = pow(((_e97 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e102 = hi;
    let _e103 = lo;
    let _e104 = cutoff;
    return mix(_e102, _e103, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e104));
}

fn main_1() {
    var base_2: vec4<f32>;
    var param_23: vec3<f32>;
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
    var param_24: u32;
    var param_25: vec3<f32>;
    var param_26: vec3<f32>;
    var param_27: vec4<f32>;
    var param_28: vec3<f32>;
    var cs: f32;
    var cell: vec3<i32>;
    var ci: i32;
    var cBase: u32;
    var cN: u32;
    var k_2: u32;
    var param_29: u32;
    var param_30: vec3<f32>;
    var param_31: vec3<f32>;
    var param_32: vec4<f32>;
    var param_33: vec3<f32>;
    var phi_1113_: bool;

    let _e117 = unnamed_1.packed_indices[0i][0u];
    let _e123 = unnamed_1.packed_indices[0i][0u];
    let _e128 = frag_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    base_2 = _e129;
    let _e130 = base_2;
    param_23 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_23));
    base_2[0u] = _e132.x;
    base_2[1u] = _e132.y;
    base_2[2u] = _e132.z;
    let _e140 = gl_FragCoord_1[0u];
    tx = (u32(_e140) / 16u);
    let _e144 = gl_FragCoord_1[1u];
    ty = (u32(_e144) / 16u);
    let _e149 = unnamed_3.tileParams[2u];
    tilesX = u32(_e149);
    let _e153 = unnamed_3.tileParams[3u];
    tilesY = u32(_e153);
    let _e155 = tilesX;
    if (_e155 == 0u) {
        tilesX = 1u;
    }
    let _e157 = tx;
    let _e158 = tilesX;
    if (_e157 >= _e158) {
        let _e160 = tilesX;
        tx = (_e160 - 1u);
    }
    let _e162 = ty;
    let _e163 = tilesY;
    if (_e162 >= _e163) {
        let _e165 = tilesY;
        ty = (_e165 - 1u);
    }
    let _e167 = ty;
    let _e168 = tilesX;
    let _e170 = tx;
    tileBase = (((_e167 * _e168) + _e170) * 33u);
    let _e173 = tileBase;
    let _e176 = unnamed_4.tileLights[_e173];
    count = _e176;
    let _e177 = count;
    if (_e177 > 32u) {
        count = 32u;
    }
    let _e179 = world_normal_1;
    Np_1 = normalize(_e179);
    let _e181 = world_view_1;
    nV_1 = normalize(_e181);
    lit = vec3<f32>(0f, 0f, 0f);
    k_1 = 0u;
    loop {
        let _e183 = k_1;
        let _e184 = count;
        if (_e183 < _e184) {
            let _e186 = tileBase;
            let _e188 = k_1;
            let _e192 = unnamed_4.tileLights[((_e186 + 1u) + _e188)];
            param_24 = _e192;
            let _e193 = Np_1;
            param_25 = _e193;
            let _e194 = nV_1;
            param_26 = _e194;
            let _e195 = base_2;
            param_27 = _e195;
            let _e196 = world_pos_2;
            param_28 = _e196;
            let _e197 = fp_light_contrib_u0028_u1_u003b_vf3_u003b_vf3_u003b_vf4_u003b_vf3_u003b((&param_24), (&param_25), (&param_26), (&param_27), (&param_28));
            let _e198 = lit;
            lit = (_e198 + _e197);
            continue;
        } else {
            break;
        }
        continuing {
            let _e200 = k_1;
            k_1 = (_e200 + bitcast<u32>(1i));
        }
    }
    let _e205 = unnamed_5.gridOrigin[3u];
    cs = _e205;
    let _e206 = cs;
    if (_e206 > 0f) {
        let _e208 = world_pos_2;
        let _e210 = unnamed_5.gridOrigin;
        let _e213 = cs;
        cell = vec3<i32>(floor(((_e208 - _e210.xyz) / vec3(_e213))));
        let _e218 = cell;
        let _e220 = all((_e218 >= vec3<i32>(0i, 0i, 0i)));
        phi_1113_ = _e220;
        if _e220 {
            let _e221 = cell;
            let _e223 = unnamed_5.gridDims;
            phi_1113_ = all((_e221 < _e223.xyz));
        }
        let _e228 = phi_1113_;
        if _e228 {
            let _e230 = cell[2u];
            let _e233 = unnamed_5.gridDims[1u];
            let _e236 = cell[1u];
            let _e240 = unnamed_5.gridDims[0u];
            let _e243 = cell[0u];
            ci = ((((_e230 * _e233) + _e236) * _e240) + _e243);
            let _e245 = ci;
            cBase = (bitcast<u32>(_e245) * 33u);
            let _e248 = cBase;
            let _e251 = unnamed_6.clusterLights[_e248];
            cN = _e251;
            let _e252 = cN;
            if (_e252 > 32u) {
                cN = 32u;
            }
            k_2 = 0u;
            loop {
                let _e254 = k_2;
                let _e255 = cN;
                if (_e254 < _e255) {
                    let _e257 = cBase;
                    let _e259 = k_2;
                    let _e263 = unnamed_6.clusterLights[((_e257 + 1u) + _e259)];
                    param_29 = _e263;
                    let _e264 = Np_1;
                    param_30 = _e264;
                    let _e265 = nV_1;
                    param_31 = _e265;
                    let _e266 = base_2;
                    param_32 = _e266;
                    let _e267 = world_pos_2;
                    param_33 = _e267;
                    let _e268 = fp_light_contrib_u0028_u1_u003b_vf3_u003b_vf3_u003b_vf4_u003b_vf3_u003b((&param_29), (&param_30), (&param_31), (&param_32), (&param_33));
                    let _e269 = lit;
                    lit = (_e269 + _e268);
                    continue;
                } else {
                    break;
                }
                continuing {
                    let _e271 = k_2;
                    k_2 = (_e271 + bitcast<u32>(1i));
                }
            }
        }
    }
    let _e274 = wired_advanced_fog_amount_u0028_();
    let _e276 = lit;
    lit = (_e276 * (1f - _e274));
    let _e278 = lit;
    let _e280 = base_2[3u];
    out_color = vec4<f32>(_e278.x, _e278.y, _e278.z, _e280);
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
