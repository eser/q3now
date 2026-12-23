struct CharacterLights {
    boneRows: array<vec4<f32>, 384>,
    transform: mat4x4<f32>,
    eye: vec4<f32>,
    direction: vec4<f32>,
    ambient: vec4<f32>,
    directed: vec4<f32>,
    sources: array<vec4<f32>, 12>,
}

@group(1) @binding(0)
var texture0_: texture_2d<f32>;
@group(1) @binding(32)
var texture0_sampler: sampler;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> paintTint_1: vec3<f32>;
var<private> frag_normal_1: vec3<f32>;
var<private> lightPbr_1: vec4<f32>;
var<private> frag_tangent_1: vec4<f32>;
@group(2) @binding(0)
var normalMap: texture_2d<f32>;
@group(2) @binding(32)
var normalMap_sampler: sampler;
@group(3) @binding(0)
var ormMap: texture_2d<f32>;
@group(3) @binding(32)
var ormMap_sampler: sampler;
var<private> viewVector_1: vec3<f32>;
var<private> ambientGrid_1: vec3<f32>;
var<private> directedGrid_1: vec3<f32>;
@group(0) @binding(0)
var<uniform> unnamed: CharacterLights;
var<private> out_color: vec4<f32>;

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

    let _e95 = (*l);
    let _e96 = (*v);
    let _e98 = (*l);
    let _e99 = (*v);
    let _e101 = (*l);
    let _e102 = (*v);
    h = ((_e95 + _e96) / vec3(sqrt(max(dot((_e98 + _e99), (_e101 + _e102)), 0.0000000001f))));
    let _e109 = (*n);
    let _e110 = (*l);
    nl = clamp(dot(_e109, _e110), 0f, 1f);
    let _e113 = (*n);
    let _e114 = (*v);
    nv = max(dot(_e113, _e114), 0.001f);
    let _e117 = (*n);
    let _e118 = h;
    nh = clamp(dot(_e117, _e118), 0f, 1f);
    let _e122 = (*orm)[1u];
    r = clamp(_e122, 0.08f, 1f);
    let _e124 = r;
    let _e125 = r;
    let _e127 = r;
    let _e129 = r;
    a2_ = (((_e124 * _e125) * _e127) * _e129);
    let _e131 = nh;
    let _e132 = nh;
    let _e134 = a2_;
    d = (((_e131 * _e132) * (_e134 - 1f)) + 1f);
    let _e138 = r;
    let _e140 = r;
    k = (((_e138 + 1f) * (_e140 + 1f)) * 0.125f);
    let _e144 = (*base);
    let _e146 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e144, vec3(_e146));
    let _e149 = f0_;
    let _e150 = f0_;
    let _e153 = (*v);
    let _e154 = h;
    F = (_e149 + ((vec3(1f) - _e150) * pow((1f - clamp(dot(_e153, _e154), 0f, 1f)), 5f)));
    let _e161 = F;
    let _e165 = (*orm)[2u];
    let _e168 = (*base);
    let _e170 = F;
    let _e171 = a2_;
    let _e173 = d;
    let _e175 = d;
    let _e177 = nv;
    let _e178 = k;
    let _e181 = nl;
    let _e182 = k;
    return ((((vec3(1f) - _e161) * (1f - _e165)) * _e168) + ((_e170 * _e171) / vec3(((((4f * _e173) * _e175) * mix(_e177, 1f, _e178)) * mix(_e181, 1f, _e182)))));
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

    let _e103 = (*tag);
    bits = (u32(-(_e103)) - 1u);
    let _e107 = bits;
    inner = (f32((_e107 & 63u)) / 63f);
    let _e111 = bits;
    outer = (f32(((_e111 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e117 = bits;
    fill = (f32(((_e117 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e123 = bits;
    curve = ((_e123 >> bitcast<u32>(16u)) & 3u);
    let _e127 = bits;
    cookie = ((_e127 >> bitcast<u32>(18u)) & 3u);
    let _e131 = bits;
    bounce = (f32(((_e131 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e137 = (*toLight);
    let _e139 = (*axis);
    cosine = dot(-(_e137), _e139);
    let _e141 = outer;
    let _e142 = inner;
    let _e143 = cosine;
    cone = smoothstep(_e141, _e142, _e143);
    let _e145 = cookie;
    let _e147 = cone;
    if ((_e145 != 0u) && (_e147 > 0f)) {
        let _e151 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e151) < 0.99f)));
        let _e156 = up;
        let _e157 = (*axis);
        right = normalize(cross(_e156, _e157));
        let _e160 = (*toLight);
        let _e161 = right;
        let _e163 = (*toLight);
        let _e164 = (*axis);
        let _e165 = right;
        let _e169 = cosine;
        uv = (vec2<f32>(dot(_e160, _e161), dot(_e163, cross(_e164, _e165))) / vec2(max(_e169, 0.05f)));
        let _e173 = cookie;
        if (_e173 == 1u) {
            let _e176 = uv[0u];
            let _e179 = uv[1u];
            local = min(abs(_e176), abs(_e179));
        } else {
            let _e182 = cookie;
            if (_e182 == 2u) {
                let _e184 = uv;
                let _e185 = uv;
                local_1 = abs((dot(_e184, _e185) - 0.24f));
            } else {
                let _e190 = uv[0u];
                local_1 = abs((abs(_e190) - 0.32f));
            }
            let _e194 = local_1;
            local = _e194;
        }
        let _e195 = local;
        pattern = _e195;
        let _e196 = pattern;
        let _e200 = cone;
        cone = (_e200 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e196))));
    }
    let _e202 = (*distance2_);
    edge = max((1f - _e202), 0f);
    let _e205 = curve;
    if (_e205 == 0u) {
        let _e207 = edge;
        local_2 = _e207;
    } else {
        let _e208 = curve;
        if (_e208 == 1u) {
            let _e210 = edge;
            let _e211 = edge;
            local_3 = (_e210 * _e211);
        } else {
            let _e213 = edge;
            let _e214 = edge;
            let _e216 = curve;
            let _e219 = (*distance2_);
            local_3 = ((_e213 * _e214) / (1f + (select(12f, 4f, (_e216 == 2u)) * _e219)));
        }
        let _e223 = local_3;
        local_2 = _e223;
    }
    let _e224 = local_2;
    radial = _e224;
    let _e225 = radial;
    let _e226 = fill;
    let _e227 = cone;
    let _e230 = bounce;
    let _e231 = edge;
    let _e233 = edge;
    return vec2<f32>((_e225 * mix(_e226, 1f, _e227)), ((_e230 * _e231) * _e233));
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

    let _e107 = (*source);
    let _e109 = (*position);
    delta = (_e107.xyz - _e109);
    let _e112 = (*endpoint)[3u];
    if (_e112 > 0.5f) {
        let _e114 = (*endpoint);
        let _e116 = (*source);
        segment = (_e114.xyz - _e116.xyz);
        let _e119 = segment;
        let _e120 = segment;
        len2_ = dot(_e119, _e120);
        let _e122 = len2_;
        if (_e122 > 0.000001f) {
            let _e124 = segment;
            let _e125 = delta;
            let _e126 = segment;
            let _e129 = len2_;
            let _e133 = delta;
            delta = (_e133 + (_e124 * clamp((-(dot(_e125, _e126)) / _e129), 0f, 1f)));
        }
    }
    let _e135 = delta;
    let _e136 = delta;
    d2_ = dot(_e135, _e136);
    let _e138 = d2_;
    let _e140 = (*radiance)[3u];
    fraction = (_e138 * _e140);
    let _e142 = fraction;
    let _e144 = d2_;
    if ((_e142 >= 1f) || (_e144 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e147 = delta;
    dir = normalize(_e147);
    let _e149 = fraction;
    weights = vec2<f32>((1f - _e149), 0f);
    let _e153 = (*endpoint)[3u];
    if (_e153 < 0f) {
        let _e156 = (*endpoint)[3u];
        param = _e156;
        let _e157 = (*endpoint);
        param_1 = _e157.xyz;
        let _e159 = dir;
        param_2 = _e159;
        let _e160 = fraction;
        param_3 = _e160;
        let _e161 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
        weights = _e161;
    }
    let _e163 = (*orm_1)[0u];
    if (_e163 >= 0f) {
        let _e165 = (*radiance);
        let _e167 = (*normal);
        param_4 = _e167;
        let _e168 = (*viewDir);
        param_5 = _e168;
        let _e169 = dir;
        param_6 = _e169;
        let _e170 = (*albedo);
        param_7 = _e170;
        let _e171 = (*orm_1);
        param_8 = _e171;
        let _e172 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        let _e173 = (*normal);
        let _e174 = dir;
        let _e179 = weights[0u];
        let _e181 = (*albedo);
        let _e183 = weights[1u];
        return (_e165.xyz * (((_e172 * max(dot(_e173, _e174), 0f)) * _e179) + (_e181 * _e183)));
    }
    let _e187 = dir;
    let _e188 = (*viewDir);
    halfDir = (_e187 + _e188);
    let _e190 = (*normal);
    let _e191 = halfDir;
    let _e193 = halfDir;
    let _e194 = halfDir;
    spec = max((dot(_e190, _e191) / sqrt(max(dot(_e193, _e194), 0.0000000001f))), 0f);
    let _e200 = (*normal);
    let _e201 = dir;
    diffuse = max(dot(_e200, _e201), 0f);
    let _e204 = (*albedo);
    let _e205 = (*radiance);
    let _e208 = diffuse;
    let _e209 = spec;
    let _e214 = weights[0u];
    let _e217 = weights[1u];
    return ((_e204 * _e205.xyz) * (((_e208 + (0.2f * pow(_e209, 10f))) * _e214) + _e217));
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e84 = (*c);
    (*c) = max(_e84, vec3<f32>(0f, 0f, 0f));
    let _e86 = (*c);
    cutoff = (_e86 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e88 = (*c);
    lo = (_e88 / vec3(12.92f));
    let _e91 = (*c);
    hi = pow(((_e91 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e96 = hi;
    let _e97 = lo;
    let _e98 = cutoff;
    return mix(_e96, _e97, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e98));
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
    let _e102 = (*flags);
    if ((_e102 & 1u) != 0u) {
        let _e105 = (*grid);
        ambient = max(_e105, vec3<f32>(0f, 0f, 0f));
        let _e107 = (*x);
        let _e109 = (*n_1)[0u];
        let _e111 = (*y);
        let _e113 = (*n_1)[1u];
        let _e116 = (*z);
        let _e118 = (*n_1)[2u];
        direct = max((((_e107 * _e109) + (_e111 * _e113)) + (_e116 * _e118)), vec3<f32>(0f, 0f, 0f));
        let _e122 = (*flags);
        if ((_e122 & 4u) != 0u) {
            let _e125 = ambient;
            let _e126 = direct;
            param_9 = clamp((_e125 + _e126), vec3(0f), vec3(1f));
            let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_9));
            direct = _e131;
            let _e132 = ambient;
            param_10 = clamp(_e132, vec3(0f), vec3(1f));
            let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_10));
            ambient = _e136;
            let _e137 = ambient;
            let _e138 = direct;
            direct = (_e138 - _e137);
        }
    }
    let _e140 = (*flags);
    if ((_e140 & 131072u) == 0u) {
        let _e143 = (*base_1);
        let _e144 = ambient;
        let _e145 = direct;
        return (_e143 * (_e144 + _e145));
    }
    let _e148 = (*base_1);
    let _e150 = (*orm_2)[2u];
    f0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e148, vec3(_e150));
    let _e153 = (*base_1);
    let _e155 = (*orm_2)[2u];
    let _e158 = f0_1;
    let _e160 = (*orm_2)[1u];
    let _e165 = ambient;
    let _e168 = (*orm_2)[0u];
    lit = ((((_e153 * (1f - _e155)) + (_e158 * (1f - (_e160 * 0.5f)))) * _e165) * _e168);
    luma = vec3<f32>(0.2126f, 0.7152f, 0.0722f);
    let _e170 = (*x);
    let _e171 = luma;
    let _e173 = (*y);
    let _e174 = luma;
    let _e176 = (*z);
    let _e177 = luma;
    l_1 = vec3<f32>(dot(_e170, _e171), dot(_e173, _e174), dot(_e176, _e177));
    let _e180 = l_1;
    let _e181 = l_1;
    if (dot(_e180, _e181) <= 0.0000000001f) {
        let _e184 = lit;
        return _e184;
    }
    let _e185 = l_1;
    l_1 = normalize(_e185);
    let _e187 = lit;
    let _e188 = (*n_1);
    param_11 = _e188;
    let _e189 = (*v_1);
    param_12 = _e189;
    let _e190 = l_1;
    param_13 = _e190;
    let _e191 = (*base_1);
    param_14 = _e191;
    let _e192 = (*orm_2);
    param_15 = _e192;
    let _e193 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
    let _e194 = direct;
    return (_e187 + (_e193 * _e194));
}

fn main_1() {
    var tex: vec4<f32>;
    var base_2: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var n_2: vec3<f32>;
    var light: vec3<f32>;
    var orm_3: vec3<f32>;
    var flags_1: u32;
    var t: vec3<f32>;
    var b: vec3<f32>;
    var mapped: vec3<f32>;
    var v_2: vec3<f32>;
    var lit_1: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: u32;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec3<f32>;
    var param_25: vec3<f32>;
    var param_26: vec3<f32>;
    var i: i32;
    var param_27: vec4<f32>;
    var param_28: vec4<f32>;
    var param_29: vec4<f32>;
    var param_30: vec3<f32>;
    var param_31: vec3<f32>;
    var param_32: vec3<f32>;
    var param_33: vec3<f32>;
    var param_34: vec3<f32>;

    let _e111 = frag_tex_coord_1;
    let _e112 = textureSample(texture0_, texture0_sampler, _e111);
    tex = _e112;
    let _e113 = tex;
    param_16 = _e113.xyz;
    let _e115 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    base_2 = _e115;
    let _e117 = paintTint_1[0u];
    if (_e117 >= 0f) {
        let _e119 = paintTint_1;
        param_17 = _e119;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_17));
        let _e122 = tex[3u];
        let _e125 = base_2;
        base_2 = (_e125 * mix(vec3<f32>(1f, 1f, 1f), _e120, vec3(_e122)));
        tex[3u] = 1f;
    }
    let _e128 = frag_normal_1;
    n_2 = normalize(_e128);
    let _e130 = lightPbr_1;
    light = _e130.xyz;
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    flags_1 = 5u;
    let _e133 = lightPbr_1[3u];
    if (_e133 > 0.5f) {
        let _e135 = frag_tangent_1;
        let _e137 = n_2;
        let _e138 = n_2;
        let _e139 = frag_tangent_1;
        t = normalize((_e135.xyz - (_e137 * dot(_e138, _e139.xyz))));
        let _e146 = frag_tangent_1[3u];
        let _e148 = n_2;
        let _e149 = t;
        b = (cross(_e148, _e149) * -(_e146));
        let _e152 = frag_tex_coord_1;
        let _e153 = textureSample(normalMap, normalMap_sampler, _e152);
        mapped = ((_e153.xyz * 2f) - vec3(1f));
        let _e158 = t;
        let _e159 = b;
        let _e160 = n_2;
        let _e174 = mapped;
        n_2 = normalize((mat3x3<f32>(vec3<f32>(_e158.x, _e158.y, _e158.z), vec3<f32>(_e159.x, _e159.y, _e159.z), vec3<f32>(_e160.x, _e160.y, _e160.z)) * _e174));
        let _e177 = frag_tex_coord_1;
        let _e178 = textureSample(ormMap, ormMap_sampler, _e177);
        orm_3 = _e178.xyz;
        let _e180 = flags_1;
        flags_1 = (_e180 | 131072u);
    }
    let _e182 = viewVector_1;
    v_2 = normalize(_e182);
    let _e184 = directedGrid_1;
    let _e186 = light[0u];
    let _e188 = directedGrid_1;
    let _e190 = light[1u];
    let _e192 = directedGrid_1;
    let _e194 = light[2u];
    let _e196 = base_2;
    param_18 = _e196;
    let _e197 = flags_1;
    param_19 = _e197;
    let _e198 = n_2;
    param_20 = _e198;
    let _e199 = v_2;
    param_21 = _e199;
    let _e200 = orm_3;
    param_22 = _e200;
    let _e201 = ambientGrid_1;
    param_23 = _e201;
    param_24 = (_e184 * _e186);
    param_25 = (_e188 * _e190);
    param_26 = (_e192 * _e194);
    let _e202 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26));
    lit_1 = _e202;
    i = 0i;
    loop {
        let _e203 = i;
        if (_e203 < 12i) {
            let _e205 = i;
            let _e209 = unnamed.sources[_e205][3u];
            if (_e209 <= 0f) {
                break;
            }
            let _e211 = i;
            let _e212 = i;
            let _e214 = i;
            let _e217 = unnamed.eye;
            let _e219 = viewVector_1;
            let _e223 = unnamed.sources[_e211];
            param_27 = _e223;
            let _e226 = unnamed.sources[(_e212 + 1i)];
            param_28 = _e226;
            let _e229 = unnamed.sources[(_e214 + 2i)];
            param_29 = _e229;
            param_30 = (_e217.xyz - _e219);
            let _e230 = n_2;
            param_31 = _e230;
            let _e231 = v_2;
            param_32 = _e231;
            let _e232 = base_2;
            param_33 = _e232;
            let _e233 = orm_3;
            param_34 = _e233;
            let _e234 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_27), (&param_28), (&param_29), (&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            let _e235 = lit_1;
            lit_1 = (_e235 + _e234);
            continue;
        } else {
            break;
        }
        continuing {
            let _e237 = i;
            i = (_e237 + 3i);
        }
    }
    let _e239 = lit_1;
    let _e241 = tex[3u];
    out_color = vec4<f32>(_e239.x, _e239.y, _e239.z, _e241);
    return;
}

@fragment
fn main(@location(0) frag_tex_coord: vec2<f32>, @location(7) @interpolate(flat) paintTint: vec3<f32>, @location(1) frag_normal: vec3<f32>, @location(4) @interpolate(flat) lightPbr: vec4<f32>, @location(2) frag_tangent: vec4<f32>, @location(3) viewVector: vec3<f32>, @location(5) @interpolate(flat) ambientGrid: vec3<f32>, @location(6) @interpolate(flat) directedGrid: vec3<f32>) -> @location(0) vec4<f32> {
    frag_tex_coord_1 = frag_tex_coord;
    paintTint_1 = paintTint;
    frag_normal_1 = frag_normal;
    lightPbr_1 = lightPbr;
    frag_tangent_1 = frag_tangent;
    viewVector_1 = viewVector;
    ambientGrid_1 = ambientGrid;
    directedGrid_1 = directedGrid;
    main_1();
    let _e17 = out_color;
    return _e17;
}
