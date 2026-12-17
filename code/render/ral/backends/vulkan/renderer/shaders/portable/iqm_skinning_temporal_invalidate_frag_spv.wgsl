struct CharacterLights {
    boneRows: array<vec4<f32>, 384>,
    transform: mat4x4<f32>,
    eye: vec4<f32>,
    direction: vec4<f32>,
    ambient: vec4<f32>,
    directed: vec4<f32>,
    sources: array<vec4<f32>, 12>,
}

struct FragmentOutput {
    @location(0) member: vec4<f32>,
    @location(1) member_1: vec2<f32>,
    @location(2) member_2: f32,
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
var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: f32;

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
    var i: i32;
    var param_27: vec4<f32>;
    var param_28: vec4<f32>;
    var param_29: vec4<f32>;
    var param_30: vec3<f32>;
    var param_31: vec3<f32>;
    var param_32: vec3<f32>;
    var param_33: vec3<f32>;
    var param_34: vec3<f32>;

    let _e114 = frag_tex_coord_1;
    let _e115 = textureSample(texture0_, texture0_sampler, _e114);
    tex = _e115;
    let _e116 = tex;
    param_16 = _e116.xyz;
    let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    base_2 = _e118;
    let _e120 = paintTint_1[0u];
    if (_e120 >= 0f) {
        let _e122 = paintTint_1;
        param_17 = _e122;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_17));
        let _e125 = tex[3u];
        let _e128 = base_2;
        base_2 = (_e128 * mix(vec3<f32>(1f, 1f, 1f), _e123, vec3(_e125)));
        tex[3u] = 1f;
    }
    let _e131 = frag_normal_1;
    n_2 = normalize(_e131);
    let _e133 = lightPbr_1;
    light = _e133.xyz;
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    flags_1 = 5u;
    let _e136 = lightPbr_1[3u];
    if (_e136 > 0.5f) {
        let _e138 = frag_tangent_1;
        let _e140 = n_2;
        let _e141 = n_2;
        let _e142 = frag_tangent_1;
        t = normalize((_e138.xyz - (_e140 * dot(_e141, _e142.xyz))));
        let _e149 = frag_tangent_1[3u];
        let _e151 = n_2;
        let _e152 = t;
        b = (cross(_e151, _e152) * -(_e149));
        let _e155 = frag_tex_coord_1;
        let _e156 = textureSample(normalMap, normalMap_sampler, _e155);
        mapped = ((_e156.xyz * 2f) - vec3(1f));
        let _e161 = t;
        let _e162 = b;
        let _e163 = n_2;
        let _e177 = mapped;
        n_2 = normalize((mat3x3<f32>(vec3<f32>(_e161.x, _e161.y, _e161.z), vec3<f32>(_e162.x, _e162.y, _e162.z), vec3<f32>(_e163.x, _e163.y, _e163.z)) * _e177));
        let _e180 = frag_tex_coord_1;
        let _e181 = textureSample(ormMap, ormMap_sampler, _e180);
        orm_3 = _e181.xyz;
        let _e183 = flags_1;
        flags_1 = (_e183 | 131072u);
    }
    let _e185 = viewVector_1;
    v_2 = normalize(_e185);
    let _e187 = directedGrid_1;
    let _e189 = light[0u];
    let _e191 = directedGrid_1;
    let _e193 = light[1u];
    let _e195 = directedGrid_1;
    let _e197 = light[2u];
    let _e199 = base_2;
    param_18 = _e199;
    let _e200 = flags_1;
    param_19 = _e200;
    let _e201 = n_2;
    param_20 = _e201;
    let _e202 = v_2;
    param_21 = _e202;
    let _e203 = orm_3;
    param_22 = _e203;
    let _e204 = ambientGrid_1;
    param_23 = _e204;
    param_24 = (_e187 * _e189);
    param_25 = (_e191 * _e193);
    param_26 = (_e195 * _e197);
    let _e205 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26));
    lit_1 = _e205;
    i = 0i;
    loop {
        let _e206 = i;
        if (_e206 < 12i) {
            let _e208 = i;
            let _e212 = unnamed.sources[_e208][3u];
            if (_e212 <= 0f) {
                break;
            }
            let _e214 = i;
            let _e215 = i;
            let _e217 = i;
            let _e220 = unnamed.eye;
            let _e222 = viewVector_1;
            let _e226 = unnamed.sources[_e214];
            param_27 = _e226;
            let _e229 = unnamed.sources[(_e215 + 1i)];
            param_28 = _e229;
            let _e232 = unnamed.sources[(_e217 + 2i)];
            param_29 = _e232;
            param_30 = (_e220.xyz - _e222);
            let _e233 = n_2;
            param_31 = _e233;
            let _e234 = v_2;
            param_32 = _e234;
            let _e235 = base_2;
            param_33 = _e235;
            let _e236 = orm_3;
            param_34 = _e236;
            let _e237 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_27), (&param_28), (&param_29), (&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            let _e238 = lit_1;
            lit_1 = (_e238 + _e237);
            continue;
        } else {
            break;
        }
        continuing {
            let _e240 = i;
            i = (_e240 + 3i);
        }
    }
    let _e242 = lit_1;
    let _e244 = tex[3u];
    out_color = vec4<f32>(_e242.x, _e242.y, _e242.z, _e244);
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = 0f;
    return;
}

@fragment
fn main(@location(0) frag_tex_coord: vec2<f32>, @location(7) @interpolate(flat) paintTint: vec3<f32>, @location(1) frag_normal: vec3<f32>, @location(4) @interpolate(flat) lightPbr: vec4<f32>, @location(2) frag_tangent: vec4<f32>, @location(3) viewVector: vec3<f32>, @location(5) @interpolate(flat) ambientGrid: vec3<f32>, @location(6) @interpolate(flat) directedGrid: vec3<f32>) -> FragmentOutput {
    frag_tex_coord_1 = frag_tex_coord;
    paintTint_1 = paintTint;
    frag_normal_1 = frag_normal;
    lightPbr_1 = lightPbr;
    frag_tangent_1 = frag_tangent;
    viewVector_1 = viewVector;
    ambientGrid_1 = ambientGrid;
    directedGrid_1 = directedGrid;
    main_1();
    let _e19 = out_color;
    let _e20 = out_temporal_velocity;
    let _e21 = out_temporal_validity;
    return FragmentOutput(_e19, _e20, _e21);
}
