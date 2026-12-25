struct CharacterLights {
    boneRows: array<vec4<f32>, 384>,
    transform: mat4x4<f32>,
    eye: vec4<f32>,
    direction: vec4<f32>,
    ambient: vec4<f32>,
    directed: vec4<f32>,
    sources: array<vec4<f32>, 12>,
    axis: array<vec4<f32>, 3>,
    modelGi: array<vec4<f32>, 12>,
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

    let _e98 = (*l);
    let _e99 = (*v);
    let _e101 = (*l);
    let _e102 = (*v);
    let _e104 = (*l);
    let _e105 = (*v);
    h = ((_e98 + _e99) / vec3(sqrt(max(dot((_e101 + _e102), (_e104 + _e105)), 0.0000000001f))));
    let _e112 = (*n);
    let _e113 = (*l);
    nl = clamp(dot(_e112, _e113), 0f, 1f);
    let _e116 = (*n);
    let _e117 = (*v);
    nv = max(dot(_e116, _e117), 0.001f);
    let _e120 = (*n);
    let _e121 = h;
    nh = clamp(dot(_e120, _e121), 0f, 1f);
    let _e125 = (*orm)[1u];
    r = clamp(_e125, 0.08f, 1f);
    let _e127 = r;
    let _e128 = r;
    let _e130 = r;
    let _e132 = r;
    a2_ = (((_e127 * _e128) * _e130) * _e132);
    let _e134 = nh;
    let _e135 = nh;
    let _e137 = a2_;
    d = (((_e134 * _e135) * (_e137 - 1f)) + 1f);
    let _e141 = r;
    let _e143 = r;
    k = (((_e141 + 1f) * (_e143 + 1f)) * 0.125f);
    let _e147 = (*base);
    let _e149 = (*orm)[2u];
    f0_ = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e147, vec3(_e149));
    let _e152 = f0_;
    let _e153 = f0_;
    let _e156 = (*v);
    let _e157 = h;
    F = (_e152 + ((vec3(1f) - _e153) * pow((1f - clamp(dot(_e156, _e157), 0f, 1f)), 5f)));
    let _e164 = F;
    let _e168 = (*orm)[2u];
    let _e171 = (*base);
    let _e173 = F;
    let _e174 = a2_;
    let _e176 = d;
    let _e178 = d;
    let _e180 = nv;
    let _e181 = k;
    let _e184 = nl;
    let _e185 = k;
    return ((((vec3(1f) - _e164) * (1f - _e168)) * _e171) + ((_e173 * _e174) / vec3(((((4f * _e176) * _e178) * mix(_e180, 1f, _e181)) * mix(_e184, 1f, _e185)))));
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

    let _e106 = (*tag);
    bits = (u32(-(_e106)) - 1u);
    let _e110 = bits;
    inner = (f32((_e110 & 63u)) / 63f);
    let _e114 = bits;
    outer = (f32(((_e114 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e120 = bits;
    fill = (f32(((_e120 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e126 = bits;
    curve = ((_e126 >> bitcast<u32>(16u)) & 3u);
    let _e130 = bits;
    cookie = ((_e130 >> bitcast<u32>(18u)) & 3u);
    let _e134 = bits;
    bounce = (f32(((_e134 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e140 = (*toLight);
    let _e142 = (*axis);
    cosine = dot(-(_e140), _e142);
    let _e144 = outer;
    let _e145 = inner;
    let _e146 = cosine;
    cone = smoothstep(_e144, _e145, _e146);
    let _e148 = cookie;
    let _e150 = cone;
    if ((_e148 != 0u) && (_e150 > 0f)) {
        let _e154 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e154) < 0.99f)));
        let _e159 = up;
        let _e160 = (*axis);
        right = normalize(cross(_e159, _e160));
        let _e163 = (*toLight);
        let _e164 = right;
        let _e166 = (*toLight);
        let _e167 = (*axis);
        let _e168 = right;
        let _e172 = cosine;
        uv = (vec2<f32>(dot(_e163, _e164), dot(_e166, cross(_e167, _e168))) / vec2(max(_e172, 0.05f)));
        let _e176 = cookie;
        if (_e176 == 1u) {
            let _e179 = uv[0u];
            let _e182 = uv[1u];
            local = min(abs(_e179), abs(_e182));
        } else {
            let _e185 = cookie;
            if (_e185 == 2u) {
                let _e187 = uv;
                let _e188 = uv;
                local_1 = abs((dot(_e187, _e188) - 0.24f));
            } else {
                let _e193 = uv[0u];
                local_1 = abs((abs(_e193) - 0.32f));
            }
            let _e197 = local_1;
            local = _e197;
        }
        let _e198 = local;
        pattern = _e198;
        let _e199 = pattern;
        let _e203 = cone;
        cone = (_e203 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e199))));
    }
    let _e205 = (*distance2_);
    edge = max((1f - _e205), 0f);
    let _e208 = curve;
    if (_e208 == 0u) {
        let _e210 = edge;
        local_2 = _e210;
    } else {
        let _e211 = curve;
        if (_e211 == 1u) {
            let _e213 = edge;
            let _e214 = edge;
            local_3 = (_e213 * _e214);
        } else {
            let _e216 = edge;
            let _e217 = edge;
            let _e219 = curve;
            let _e222 = (*distance2_);
            local_3 = ((_e216 * _e217) / (1f + (select(12f, 4f, (_e219 == 2u)) * _e222)));
        }
        let _e226 = local_3;
        local_2 = _e226;
    }
    let _e227 = local_2;
    radial = _e227;
    let _e228 = radial;
    let _e229 = fill;
    let _e230 = cone;
    let _e233 = bounce;
    let _e234 = edge;
    let _e236 = edge;
    return vec2<f32>((_e228 * mix(_e229, 1f, _e230)), ((_e233 * _e234) * _e236));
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

    let _e110 = (*source);
    let _e112 = (*position);
    delta = (_e110.xyz - _e112);
    let _e115 = (*endpoint)[3u];
    if (_e115 > 0.5f) {
        let _e117 = (*endpoint);
        let _e119 = (*source);
        segment = (_e117.xyz - _e119.xyz);
        let _e122 = segment;
        let _e123 = segment;
        len2_ = dot(_e122, _e123);
        let _e125 = len2_;
        if (_e125 > 0.000001f) {
            let _e127 = segment;
            let _e128 = delta;
            let _e129 = segment;
            let _e132 = len2_;
            let _e136 = delta;
            delta = (_e136 + (_e127 * clamp((-(dot(_e128, _e129)) / _e132), 0f, 1f)));
        }
    }
    let _e138 = delta;
    let _e139 = delta;
    d2_ = dot(_e138, _e139);
    let _e141 = d2_;
    let _e143 = (*radiance)[3u];
    fraction = (_e141 * _e143);
    let _e145 = fraction;
    let _e147 = d2_;
    if ((_e145 >= 1f) || (_e147 <= 0.0000000001f)) {
        return vec3<f32>(0f, 0f, 0f);
    }
    let _e150 = delta;
    dir = normalize(_e150);
    let _e152 = fraction;
    weights = vec2<f32>((1f - _e152), 0f);
    let _e156 = (*endpoint)[3u];
    if (_e156 < 0f) {
        let _e159 = (*endpoint)[3u];
        param = _e159;
        let _e160 = (*endpoint);
        param_1 = _e160.xyz;
        let _e162 = dir;
        param_2 = _e162;
        let _e163 = fraction;
        param_3 = _e163;
        let _e164 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
        weights = _e164;
    }
    let _e166 = (*orm_1)[0u];
    if (_e166 >= 0f) {
        let _e168 = (*radiance);
        let _e170 = (*normal);
        param_4 = _e170;
        let _e171 = (*viewDir);
        param_5 = _e171;
        let _e172 = dir;
        param_6 = _e172;
        let _e173 = (*albedo);
        param_7 = _e173;
        let _e174 = (*orm_1);
        param_8 = _e174;
        let _e175 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        let _e176 = (*normal);
        let _e177 = dir;
        let _e182 = weights[0u];
        let _e184 = (*albedo);
        let _e186 = weights[1u];
        return (_e168.xyz * (((_e175 * max(dot(_e176, _e177), 0f)) * _e182) + (_e184 * _e186)));
    }
    let _e190 = dir;
    let _e191 = (*viewDir);
    halfDir = (_e190 + _e191);
    let _e193 = (*normal);
    let _e194 = halfDir;
    let _e196 = halfDir;
    let _e197 = halfDir;
    spec = max((dot(_e193, _e194) / sqrt(max(dot(_e196, _e197), 0.0000000001f))), 0f);
    let _e203 = (*normal);
    let _e204 = dir;
    diffuse = max(dot(_e203, _e204), 0f);
    let _e207 = (*albedo);
    let _e208 = (*radiance);
    let _e211 = diffuse;
    let _e212 = spec;
    let _e217 = weights[0u];
    let _e220 = weights[1u];
    return ((_e207 * _e208.xyz) * (((_e211 + (0.2f * pow(_e212, 10f))) * _e217) + _e220));
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis_1: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position_1: ptr<function, vec3<f32>>, normal_1: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta_1: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e91 = (*position_1);
    let _e92 = (*anchor);
    delta_1 = (_e91 - _e92.xyz);
    let _e95 = (*axis_1);
    let _e96 = (*normal_1);
    facing = max(dot(_e95, _e96), 0f);
    let _e99 = facing;
    let _e100 = delta_1;
    let _e101 = delta_1;
    let _e104 = (*anchor)[3u];
    w = (_e99 / (1f + (dot(_e100, _e101) * _e104)));
    let _e108 = (*irradiance);
    let _e113 = w;
    let _e114 = w;
    return (vec4<f32>(_e108.x, _e108.y, _e108.z, 1f) * (_e113 * _e114));
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c);
    (*c) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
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
    let _e105 = (*flags);
    if ((_e105 & 1u) != 0u) {
        let _e108 = (*grid);
        ambient = max(_e108, vec3<f32>(0f, 0f, 0f));
        let _e110 = (*x);
        let _e112 = (*n_1)[0u];
        let _e114 = (*y);
        let _e116 = (*n_1)[1u];
        let _e119 = (*z);
        let _e121 = (*n_1)[2u];
        direct = max((((_e110 * _e112) + (_e114 * _e116)) + (_e119 * _e121)), vec3<f32>(0f, 0f, 0f));
        let _e125 = (*flags);
        if ((_e125 & 4u) != 0u) {
            let _e128 = ambient;
            let _e129 = direct;
            param_9 = clamp((_e128 + _e129), vec3(0f), vec3(1f));
            let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_9));
            direct = _e134;
            let _e135 = ambient;
            param_10 = clamp(_e135, vec3(0f), vec3(1f));
            let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_10));
            ambient = _e139;
            let _e140 = ambient;
            let _e141 = direct;
            direct = (_e141 - _e140);
        }
    }
    let _e143 = (*flags);
    if ((_e143 & 131072u) == 0u) {
        let _e146 = (*base_1);
        let _e147 = ambient;
        let _e148 = direct;
        return (_e146 * (_e147 + _e148));
    }
    let _e151 = (*base_1);
    let _e153 = (*orm_2)[2u];
    f0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e151, vec3(_e153));
    let _e156 = (*base_1);
    let _e158 = (*orm_2)[2u];
    let _e161 = f0_1;
    let _e163 = (*orm_2)[1u];
    let _e168 = ambient;
    let _e171 = (*orm_2)[0u];
    lit = ((((_e156 * (1f - _e158)) + (_e161 * (1f - (_e163 * 0.5f)))) * _e168) * _e171);
    luma = vec3<f32>(0.2126f, 0.7152f, 0.0722f);
    let _e173 = (*x);
    let _e174 = luma;
    let _e176 = (*y);
    let _e177 = luma;
    let _e179 = (*z);
    let _e180 = luma;
    l_1 = vec3<f32>(dot(_e173, _e174), dot(_e176, _e177), dot(_e179, _e180));
    let _e183 = l_1;
    let _e184 = l_1;
    if (dot(_e183, _e184) <= 0.0000000001f) {
        let _e187 = lit;
        return _e187;
    }
    let _e188 = l_1;
    l_1 = normalize(_e188);
    let _e190 = lit;
    let _e191 = (*n_1);
    param_11 = _e191;
    let _e192 = (*v_1);
    param_12 = _e192;
    let _e193 = l_1;
    param_13 = _e193;
    let _e194 = (*base_1);
    param_14 = _e194;
    let _e195 = (*orm_2);
    param_15 = _e195;
    let _e196 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
    let _e197 = direct;
    return (_e190 + (_e196 * _e197));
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
    var basis: mat3x3<f32>;
    var position_2: vec3<f32>;
    var normal_2: vec3<f32>;
    var gi: vec4<f32>;
    var i: i32;
    var param_27: vec4<f32>;
    var param_28: vec3<f32>;
    var param_29: vec3<f32>;
    var param_30: vec3<f32>;
    var param_31: vec3<f32>;
    var local_4: f32;
    var i_1: i32;
    var param_32: vec4<f32>;
    var param_33: vec4<f32>;
    var param_34: vec4<f32>;
    var param_35: vec3<f32>;
    var param_36: vec3<f32>;
    var param_37: vec3<f32>;
    var param_38: vec3<f32>;
    var param_39: vec3<f32>;

    let _e125 = frag_tex_coord_1;
    let _e126 = textureSample(texture0_, texture0_sampler, _e125);
    tex = _e126;
    let _e127 = tex;
    param_16 = _e127.xyz;
    let _e129 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    base_2 = _e129;
    let _e131 = paintTint_1[0u];
    if (_e131 >= 0f) {
        let _e133 = paintTint_1;
        param_17 = _e133;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_17));
        let _e136 = tex[3u];
        let _e139 = base_2;
        base_2 = (_e139 * mix(vec3<f32>(1f, 1f, 1f), _e134, vec3(_e136)));
        tex[3u] = 1f;
    }
    let _e142 = frag_normal_1;
    n_2 = normalize(_e142);
    let _e144 = lightPbr_1;
    light = _e144.xyz;
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    flags_1 = 5u;
    let _e147 = lightPbr_1[3u];
    if (_e147 > 0.5f) {
        let _e149 = frag_tangent_1;
        let _e151 = n_2;
        let _e152 = n_2;
        let _e153 = frag_tangent_1;
        t = normalize((_e149.xyz - (_e151 * dot(_e152, _e153.xyz))));
        let _e160 = frag_tangent_1[3u];
        let _e162 = n_2;
        let _e163 = t;
        b = (cross(_e162, _e163) * -(_e160));
        let _e166 = frag_tex_coord_1;
        let _e167 = textureSample(normalMap, normalMap_sampler, _e166);
        mapped = ((_e167.xyz * 2f) - vec3(1f));
        let _e172 = t;
        let _e173 = b;
        let _e174 = n_2;
        let _e188 = mapped;
        n_2 = normalize((mat3x3<f32>(vec3<f32>(_e172.x, _e172.y, _e172.z), vec3<f32>(_e173.x, _e173.y, _e173.z), vec3<f32>(_e174.x, _e174.y, _e174.z)) * _e188));
        let _e191 = frag_tex_coord_1;
        let _e192 = textureSample(ormMap, ormMap_sampler, _e191);
        orm_3 = _e192.xyz;
        let _e194 = flags_1;
        flags_1 = (_e194 | 131072u);
    }
    let _e196 = viewVector_1;
    v_2 = normalize(_e196);
    let _e198 = directedGrid_1;
    let _e200 = light[0u];
    let _e202 = directedGrid_1;
    let _e204 = light[1u];
    let _e206 = directedGrid_1;
    let _e208 = light[2u];
    let _e210 = base_2;
    param_18 = _e210;
    let _e211 = flags_1;
    param_19 = _e211;
    let _e212 = n_2;
    param_20 = _e212;
    let _e213 = v_2;
    param_21 = _e213;
    let _e214 = orm_3;
    param_22 = _e214;
    let _e215 = ambientGrid_1;
    param_23 = _e215;
    param_24 = (_e198 * _e200);
    param_25 = (_e202 * _e204);
    param_26 = (_e206 * _e208);
    let _e216 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26));
    lit_1 = _e216;
    let _e220 = unnamed.modelGi[0i][3u];
    if (_e220 > 0f) {
        let _e224 = unnamed.axis[0i];
        let _e225 = _e224.xyz;
        let _e228 = unnamed.axis[1i];
        let _e229 = _e228.xyz;
        let _e232 = unnamed.axis[2i];
        let _e233 = _e232.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e225.x, _e225.y, _e225.z), vec3<f32>(_e229.x, _e229.y, _e229.z), vec3<f32>(_e233.x, _e233.y, _e233.z));
        let _e247 = basis;
        let _e249 = unnamed.eye;
        let _e251 = viewVector_1;
        position_2 = (_e247 * (_e249.xyz - _e251));
        let _e254 = basis;
        let _e255 = n_2;
        normal_2 = normalize((_e254 * _e255));
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 0i;
        loop {
            let _e258 = i;
            if (_e258 < 12i) {
                let _e260 = i;
                let _e264 = unnamed.modelGi[_e260][3u];
                if (_e264 <= 0f) {
                    break;
                }
                let _e266 = i;
                let _e267 = i;
                let _e269 = i;
                let _e273 = unnamed.modelGi[_e266];
                param_27 = _e273;
                let _e276 = unnamed.modelGi[(_e267 + 1i)];
                param_28 = _e276.xyz;
                let _e280 = unnamed.modelGi[(_e269 + 2i)];
                param_29 = _e280.xyz;
                let _e282 = position_2;
                param_30 = _e282;
                let _e283 = normal_2;
                param_31 = _e283;
                let _e284 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_27), (&param_28), (&param_29), (&param_30), (&param_31));
                let _e285 = gi;
                gi = (_e285 + _e284);
                continue;
            } else {
                break;
            }
            continuing {
                let _e287 = i;
                i = (_e287 + 3i);
            }
        }
        let _e289 = base_2;
        let _e290 = gi;
        let _e294 = gi[3u];
        let _e299 = orm_3[0u];
        if (_e299 < 0f) {
            local_4 = 1f;
        } else {
            let _e302 = orm_3[0u];
            let _e304 = orm_3[2u];
            local_4 = (_e302 * (1f - _e304));
        }
        let _e307 = local_4;
        let _e309 = lit_1;
        lit_1 = (_e309 + (((_e289 * _e290.xyz) / vec3(max(1f, _e294))) * _e307));
    }
    i_1 = 0i;
    loop {
        let _e311 = i_1;
        if (_e311 < 12i) {
            let _e313 = i_1;
            let _e317 = unnamed.sources[_e313][3u];
            if (_e317 <= 0f) {
                break;
            }
            let _e319 = i_1;
            let _e320 = i_1;
            let _e322 = i_1;
            let _e325 = unnamed.eye;
            let _e327 = viewVector_1;
            let _e331 = unnamed.sources[_e319];
            param_32 = _e331;
            let _e334 = unnamed.sources[(_e320 + 1i)];
            param_33 = _e334;
            let _e337 = unnamed.sources[(_e322 + 2i)];
            param_34 = _e337;
            param_35 = (_e325.xyz - _e327);
            let _e338 = n_2;
            param_36 = _e338;
            let _e339 = v_2;
            param_37 = _e339;
            let _e340 = base_2;
            param_38 = _e340;
            let _e341 = orm_3;
            param_39 = _e341;
            let _e342 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_32), (&param_33), (&param_34), (&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            let _e343 = lit_1;
            lit_1 = (_e343 + _e342);
            continue;
        } else {
            break;
        }
        continuing {
            let _e345 = i_1;
            i_1 = (_e345 + 3i);
        }
    }
    let _e347 = lit_1;
    let _e349 = tex[3u];
    out_color = vec4<f32>(_e347.x, _e347.y, _e347.z, _e349);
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
