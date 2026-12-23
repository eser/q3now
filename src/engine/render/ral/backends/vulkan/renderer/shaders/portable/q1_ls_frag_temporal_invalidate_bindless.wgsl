enable wgpu_binding_array;

struct UBO {
    _eyePos: vec4<f32>,
    _animPad: vec4<f32>,
    _pad1_: vec4<f32>,
    _pad2_: vec4<f32>,
    _fogDist: vec4<f32>,
    _fogDepth: vec4<f32>,
    _fogEyeT: vec4<f32>,
    _fogColor: vec4<f32>,
    q1StyleIntensities: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 25>,
    packed_indices: array<vec4<u32>, 3>,
}

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e41 = (*sceneColor)[0u];
    let _e43 = (*sceneColor)[1u];
    let _e45 = (*sceneColor)[2u];
    let _e50 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e41, max(_e43, _e45)), 0f, 1f), 0f, 0f, clamp(_e50, 0f, 1f));
    return;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e42 = (*c);
    (*c) = max(_e42, vec3<f32>(0f, 0f, 0f));
    let _e44 = (*c);
    cutoff = (_e44 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e46 = (*c);
    lo = (_e46 / vec3(12.92f));
    let _e49 = (*c);
    hi = pow(((_e49 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e54 = hi;
    let _e55 = lo;
    let _e56 = cutoff;
    return mix(_e54, _e55, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e56));
}

fn main_1() {
    var animBlend: f32;
    var diffuseA: vec4<f32>;
    var diffuseB: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;
    var diffuse: vec4<f32>;
    var t0_: vec4<f32>;
    var param_2: vec3<f32>;
    var t1_: vec4<f32>;
    var param_3: vec3<f32>;
    var t2_: vec4<f32>;
    var param_4: vec3<f32>;
    var t3_: vec4<f32>;
    var param_5: vec3<f32>;
    var lm: vec4<f32>;
    var glow: vec4<f32>;
    var param_6: vec3<f32>;
    var param_7: f32;
    var param_8: vec4<f32>;

    let _e59 = unnamed._animPad[0u];
    animBlend = _e59;
    let _e63 = unnamed.packed_indices[0i][0u];
    let _e69 = unnamed.packed_indices[0i][0u];
    let _e74 = frag_tex_coord0_1;
    let _e75 = textureSample(wired_bindless_images[(_e63 & 4095u)], wired_bindless_samplers[((_e69 >> bitcast<u32>(12i)) & 255u)], _e74);
    diffuseA = _e75;
    let _e79 = unnamed.packed_indices[0i][1u];
    let _e85 = unnamed.packed_indices[0i][1u];
    let _e90 = frag_tex_coord0_1;
    let _e91 = textureSample(wired_bindless_images[(_e79 & 4095u)], wired_bindless_samplers[((_e85 >> bitcast<u32>(12i)) & 255u)], _e90);
    diffuseB = _e91;
    let _e92 = diffuseA;
    param = _e92.xyz;
    let _e94 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e94.x;
    diffuseA[1u] = _e94.y;
    diffuseA[2u] = _e94.z;
    let _e101 = diffuseB;
    param_1 = _e101.xyz;
    let _e103 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e103.x;
    diffuseB[1u] = _e103.y;
    diffuseB[2u] = _e103.z;
    let _e110 = diffuseA;
    let _e111 = diffuseB;
    let _e112 = animBlend;
    diffuse = mix(_e110, _e111, vec4(_e112));
    let _e118 = unnamed.packed_indices[0i][2u];
    let _e124 = unnamed.packed_indices[0i][2u];
    let _e129 = frag_tex_coord1_1;
    let _e130 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    t0_ = _e130;
    let _e131 = t0_;
    param_2 = _e131.xyz;
    let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e133.x;
    t0_[1u] = _e133.y;
    t0_[2u] = _e133.z;
    let _e143 = unnamed.packed_indices[0i][3u];
    let _e149 = unnamed.packed_indices[0i][3u];
    let _e154 = frag_tex_coord1_1;
    let _e155 = textureSample(wired_bindless_images[(_e143 & 4095u)], wired_bindless_samplers[((_e149 >> bitcast<u32>(12i)) & 255u)], _e154);
    t1_ = _e155;
    let _e156 = t1_;
    param_3 = _e156.xyz;
    let _e158 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e158.x;
    t1_[1u] = _e158.y;
    t1_[2u] = _e158.z;
    let _e168 = unnamed.packed_indices[1i][0u];
    let _e174 = unnamed.packed_indices[1i][0u];
    let _e179 = frag_tex_coord1_1;
    let _e180 = textureSample(wired_bindless_images[(_e168 & 4095u)], wired_bindless_samplers[((_e174 >> bitcast<u32>(12i)) & 255u)], _e179);
    t2_ = _e180;
    let _e181 = t2_;
    param_4 = _e181.xyz;
    let _e183 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e183.x;
    t2_[1u] = _e183.y;
    t2_[2u] = _e183.z;
    let _e193 = unnamed.packed_indices[1i][1u];
    let _e199 = unnamed.packed_indices[1i][1u];
    let _e204 = frag_tex_coord1_1;
    let _e205 = textureSample(wired_bindless_images[(_e193 & 4095u)], wired_bindless_samplers[((_e199 >> bitcast<u32>(12i)) & 255u)], _e204);
    t3_ = _e205;
    let _e206 = t3_;
    param_5 = _e206.xyz;
    let _e208 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e208.x;
    t3_[1u] = _e208.y;
    t3_[2u] = _e208.z;
    let _e215 = t0_;
    let _e218 = unnamed.q1StyleIntensities[0u];
    let _e220 = t1_;
    let _e223 = unnamed.q1StyleIntensities[1u];
    let _e226 = t2_;
    let _e229 = unnamed.q1StyleIntensities[2u];
    let _e232 = t3_;
    let _e235 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e215 * _e218) + (_e220 * _e223)) + (_e226 * _e229)) + (_e232 * _e235));
    let _e238 = diffuse;
    let _e239 = lm;
    out_color = (_e238 * _e239);
    let _e243 = unnamed._animPad[2u];
    if (_e243 > 0f) {
        let _e248 = unnamed.packed_indices[2i][0u];
        let _e254 = unnamed.packed_indices[2i][0u];
        let _e259 = frag_tex_coord0_1;
        let _e260 = textureSample(wired_bindless_images[(_e248 & 4095u)], wired_bindless_samplers[((_e254 >> bitcast<u32>(12i)) & 255u)], _e259);
        glow = _e260;
        let _e261 = glow;
        param_6 = _e261.xyz;
        let _e263 = sRGBToLinear_u0028_vf3_u003b((&param_6));
        let _e265 = glow[3u];
        let _e270 = out_color;
        out_color = (_e270 + vec4<f32>(_e263.x, _e263.y, _e263.z, _e265));
    }
    param_7 = 1f;
    let _e272 = out_color;
    param_8 = _e272;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_7), (&param_8));
    return;
}

@fragment
fn main(@location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e13 = out_temporal_velocity;
    let _e14 = out_temporal_validity;
    let _e15 = out_color;
    return FragmentOutput(_e13, _e14, _e15);
}
