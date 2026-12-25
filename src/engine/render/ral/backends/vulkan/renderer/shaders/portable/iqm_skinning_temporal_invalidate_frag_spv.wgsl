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

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis_1: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position_1: ptr<function, vec3<f32>>, normal_1: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta_1: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e94 = (*position_1);
    let _e95 = (*anchor);
    delta_1 = (_e94 - _e95.xyz);
    let _e98 = (*axis_1);
    let _e99 = (*normal_1);
    facing = max(dot(_e98, _e99), 0f);
    let _e102 = facing;
    let _e103 = delta_1;
    let _e104 = delta_1;
    let _e107 = (*anchor)[3u];
    w = (_e102 / (1f + (dot(_e103, _e104) * _e107)));
    let _e111 = (*irradiance);
    let _e116 = w;
    let _e117 = w;
    return (vec4<f32>(_e111.x, _e111.y, _e111.z, 1f) * (_e116 * _e117));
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
    let _e108 = (*flags);
    if ((_e108 & 1u) != 0u) {
        let _e111 = (*grid);
        ambient = max(_e111, vec3<f32>(0f, 0f, 0f));
        let _e113 = (*x);
        let _e115 = (*n_1)[0u];
        let _e117 = (*y);
        let _e119 = (*n_1)[1u];
        let _e122 = (*z);
        let _e124 = (*n_1)[2u];
        direct = max((((_e113 * _e115) + (_e117 * _e119)) + (_e122 * _e124)), vec3<f32>(0f, 0f, 0f));
        let _e128 = (*flags);
        if ((_e128 & 4u) != 0u) {
            let _e131 = ambient;
            let _e132 = direct;
            param_9 = clamp((_e131 + _e132), vec3(0f), vec3(1f));
            let _e137 = sRGBToLinear_u0028_vf3_u003b((&param_9));
            direct = _e137;
            let _e138 = ambient;
            param_10 = clamp(_e138, vec3(0f), vec3(1f));
            let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_10));
            ambient = _e142;
            let _e143 = ambient;
            let _e144 = direct;
            direct = (_e144 - _e143);
        }
    }
    let _e146 = (*flags);
    if ((_e146 & 131072u) == 0u) {
        let _e149 = (*base_1);
        let _e150 = ambient;
        let _e151 = direct;
        return (_e149 * (_e150 + _e151));
    }
    let _e154 = (*base_1);
    let _e156 = (*orm_2)[2u];
    f0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e154, vec3(_e156));
    let _e159 = (*base_1);
    let _e161 = (*orm_2)[2u];
    let _e164 = f0_1;
    let _e166 = (*orm_2)[1u];
    let _e171 = ambient;
    let _e174 = (*orm_2)[0u];
    lit = ((((_e159 * (1f - _e161)) + (_e164 * (1f - (_e166 * 0.5f)))) * _e171) * _e174);
    luma = vec3<f32>(0.2126f, 0.7152f, 0.0722f);
    let _e176 = (*x);
    let _e177 = luma;
    let _e179 = (*y);
    let _e180 = luma;
    let _e182 = (*z);
    let _e183 = luma;
    l_1 = vec3<f32>(dot(_e176, _e177), dot(_e179, _e180), dot(_e182, _e183));
    let _e186 = l_1;
    let _e187 = l_1;
    if (dot(_e186, _e187) <= 0.0000000001f) {
        let _e190 = lit;
        return _e190;
    }
    let _e191 = l_1;
    l_1 = normalize(_e191);
    let _e193 = lit;
    let _e194 = (*n_1);
    param_11 = _e194;
    let _e195 = (*v_1);
    param_12 = _e195;
    let _e196 = l_1;
    param_13 = _e196;
    let _e197 = (*base_1);
    param_14 = _e197;
    let _e198 = (*orm_2);
    param_15 = _e198;
    let _e199 = wired_iqm_brdf_u0028_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
    let _e200 = direct;
    return (_e193 + (_e199 * _e200));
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

    let _e128 = frag_tex_coord_1;
    let _e129 = textureSample(texture0_, texture0_sampler, _e128);
    tex = _e129;
    let _e130 = tex;
    param_16 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    base_2 = _e132;
    let _e134 = paintTint_1[0u];
    if (_e134 >= 0f) {
        let _e136 = paintTint_1;
        param_17 = _e136;
        let _e137 = sRGBToLinear_u0028_vf3_u003b((&param_17));
        let _e139 = tex[3u];
        let _e142 = base_2;
        base_2 = (_e142 * mix(vec3<f32>(1f, 1f, 1f), _e137, vec3(_e139)));
        tex[3u] = 1f;
    }
    let _e145 = frag_normal_1;
    n_2 = normalize(_e145);
    let _e147 = lightPbr_1;
    light = _e147.xyz;
    orm_3 = vec3<f32>(-1f, -1f, -1f);
    flags_1 = 5u;
    let _e150 = lightPbr_1[3u];
    if (_e150 > 0.5f) {
        let _e152 = frag_tangent_1;
        let _e154 = n_2;
        let _e155 = n_2;
        let _e156 = frag_tangent_1;
        t = normalize((_e152.xyz - (_e154 * dot(_e155, _e156.xyz))));
        let _e163 = frag_tangent_1[3u];
        let _e165 = n_2;
        let _e166 = t;
        b = (cross(_e165, _e166) * -(_e163));
        let _e169 = frag_tex_coord_1;
        let _e170 = textureSample(normalMap, normalMap_sampler, _e169);
        mapped = ((_e170.xyz * 2f) - vec3(1f));
        let _e175 = t;
        let _e176 = b;
        let _e177 = n_2;
        let _e191 = mapped;
        n_2 = normalize((mat3x3<f32>(vec3<f32>(_e175.x, _e175.y, _e175.z), vec3<f32>(_e176.x, _e176.y, _e176.z), vec3<f32>(_e177.x, _e177.y, _e177.z)) * _e191));
        let _e194 = frag_tex_coord_1;
        let _e195 = textureSample(ormMap, ormMap_sampler, _e194);
        orm_3 = _e195.xyz;
        let _e197 = flags_1;
        flags_1 = (_e197 | 131072u);
    }
    let _e199 = viewVector_1;
    v_2 = normalize(_e199);
    let _e201 = directedGrid_1;
    let _e203 = light[0u];
    let _e205 = directedGrid_1;
    let _e207 = light[1u];
    let _e209 = directedGrid_1;
    let _e211 = light[2u];
    let _e213 = base_2;
    param_18 = _e213;
    let _e214 = flags_1;
    param_19 = _e214;
    let _e215 = n_2;
    param_20 = _e215;
    let _e216 = v_2;
    param_21 = _e216;
    let _e217 = orm_3;
    param_22 = _e217;
    let _e218 = ambientGrid_1;
    param_23 = _e218;
    param_24 = (_e201 * _e203);
    param_25 = (_e205 * _e207);
    param_26 = (_e209 * _e211);
    let _e219 = wired_iqm_light_u0028_vf3_u003b_u1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26));
    lit_1 = _e219;
    let _e223 = unnamed.modelGi[0i][3u];
    if (_e223 > 0f) {
        let _e227 = unnamed.axis[0i];
        let _e228 = _e227.xyz;
        let _e231 = unnamed.axis[1i];
        let _e232 = _e231.xyz;
        let _e235 = unnamed.axis[2i];
        let _e236 = _e235.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e228.x, _e228.y, _e228.z), vec3<f32>(_e232.x, _e232.y, _e232.z), vec3<f32>(_e236.x, _e236.y, _e236.z));
        let _e250 = basis;
        let _e252 = unnamed.eye;
        let _e254 = viewVector_1;
        position_2 = (_e250 * (_e252.xyz - _e254));
        let _e257 = basis;
        let _e258 = n_2;
        normal_2 = normalize((_e257 * _e258));
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 0i;
        loop {
            let _e261 = i;
            if (_e261 < 12i) {
                let _e263 = i;
                let _e267 = unnamed.modelGi[_e263][3u];
                if (_e267 <= 0f) {
                    break;
                }
                let _e269 = i;
                let _e270 = i;
                let _e272 = i;
                let _e276 = unnamed.modelGi[_e269];
                param_27 = _e276;
                let _e279 = unnamed.modelGi[(_e270 + 1i)];
                param_28 = _e279.xyz;
                let _e283 = unnamed.modelGi[(_e272 + 2i)];
                param_29 = _e283.xyz;
                let _e285 = position_2;
                param_30 = _e285;
                let _e286 = normal_2;
                param_31 = _e286;
                let _e287 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_27), (&param_28), (&param_29), (&param_30), (&param_31));
                let _e288 = gi;
                gi = (_e288 + _e287);
                continue;
            } else {
                break;
            }
            continuing {
                let _e290 = i;
                i = (_e290 + 3i);
            }
        }
        let _e292 = base_2;
        let _e293 = gi;
        let _e297 = gi[3u];
        let _e302 = orm_3[0u];
        if (_e302 < 0f) {
            local_4 = 1f;
        } else {
            let _e305 = orm_3[0u];
            let _e307 = orm_3[2u];
            local_4 = (_e305 * (1f - _e307));
        }
        let _e310 = local_4;
        let _e312 = lit_1;
        lit_1 = (_e312 + (((_e292 * _e293.xyz) / vec3(max(1f, _e297))) * _e310));
    }
    i_1 = 0i;
    loop {
        let _e314 = i_1;
        if (_e314 < 12i) {
            let _e316 = i_1;
            let _e320 = unnamed.sources[_e316][3u];
            if (_e320 <= 0f) {
                break;
            }
            let _e322 = i_1;
            let _e323 = i_1;
            let _e325 = i_1;
            let _e328 = unnamed.eye;
            let _e330 = viewVector_1;
            let _e334 = unnamed.sources[_e322];
            param_32 = _e334;
            let _e337 = unnamed.sources[(_e323 + 1i)];
            param_33 = _e337;
            let _e340 = unnamed.sources[(_e325 + 2i)];
            param_34 = _e340;
            param_35 = (_e328.xyz - _e330);
            let _e341 = n_2;
            param_36 = _e341;
            let _e342 = v_2;
            param_37 = _e342;
            let _e343 = base_2;
            param_38 = _e343;
            let _e344 = orm_3;
            param_39 = _e344;
            let _e345 = wired_surface_light_u0028_vf4_u003b_vf4_u003b_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_32), (&param_33), (&param_34), (&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            let _e346 = lit_1;
            lit_1 = (_e346 + _e345);
            continue;
        } else {
            break;
        }
        continuing {
            let _e348 = i_1;
            i_1 = (_e348 + 3i);
        }
    }
    let _e350 = lit_1;
    let _e352 = tex[3u];
    out_color = vec4<f32>(_e350.x, _e350.y, _e350.z, _e352);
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
