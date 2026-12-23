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
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_60_: bool;

    let _e45 = (*value);
    let _e46 = (*value);
    let _e48 = all((_e45 == _e46));
    phi_60_ = _e48;
    if _e48 {
        let _e49 = (*value);
        phi_60_ = all((abs(_e49) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e54 = phi_60_;
    return _e54;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_45_: bool;

    let _e45 = (*value_1);
    let _e46 = (*value_1);
    let _e48 = all((_e45 == _e46));
    phi_45_ = _e48;
    if _e48 {
        let _e49 = (*value_1);
        phi_45_ = all((abs(_e49) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e54 = phi_45_;
    return _e54;
}

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    var param: vec4<f32>;
    var param_1: vec4<f32>;
    var currentNdc: vec2<f32>;
    var previousNdc: vec2<f32>;
    var param_2: vec2<f32>;
    var param_3: vec2<f32>;
    var currentUv: vec2<f32>;
    var previousUv: vec2<f32>;
    var velocity: vec2<f32>;
    var param_4: vec2<f32>;
    var phi_85_: bool;
    var phi_94_: bool;
    var phi_104_: bool;
    var phi_111_: bool;
    var phi_140_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e56 = temporalOutcome_1;
    let _e57 = (_e56 != 1u);
    phi_85_ = _e57;
    if !(_e57) {
        let _e59 = temporalCurrentClip_1;
        param = _e59;
        let _e60 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_85_ = !(_e60);
    }
    let _e63 = phi_85_;
    phi_94_ = _e63;
    if !(_e63) {
        let _e65 = temporalPreviousClip_1;
        param_1 = _e65;
        let _e66 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_94_ = !(_e66);
    }
    let _e69 = phi_94_;
    phi_104_ = _e69;
    if !(_e69) {
        let _e72 = temporalCurrentClip_1[3u];
        phi_104_ = (_e72 <= 0.000001f);
    }
    let _e75 = phi_104_;
    phi_111_ = _e75;
    if !(_e75) {
        let _e78 = temporalPreviousClip_1[3u];
        phi_111_ = (_e78 <= 0.000001f);
    }
    let _e81 = phi_111_;
    if _e81 {
        return;
    }
    let _e82 = temporalCurrentClip_1;
    let _e85 = temporalCurrentClip_1[3u];
    currentNdc = (_e82.xy / vec2(_e85));
    let _e88 = temporalPreviousClip_1;
    let _e91 = temporalPreviousClip_1[3u];
    previousNdc = (_e88.xy / vec2(_e91));
    let _e94 = currentNdc;
    param_2 = _e94;
    let _e95 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e96 = !(_e95);
    phi_140_ = _e96;
    if !(_e96) {
        let _e98 = previousNdc;
        param_3 = _e98;
        let _e99 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_140_ = !(_e99);
    }
    let _e102 = phi_140_;
    if _e102 {
        return;
    }
    let _e103 = currentNdc;
    currentUv = ((_e103 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e106 = previousNdc;
    previousUv = ((_e106 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e109 = currentUv;
    let _e110 = previousUv;
    velocity = (_e109 - _e110);
    let _e112 = velocity;
    param_4 = _e112;
    let _e113 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e113) {
        return;
    }
    let _e115 = velocity;
    out_temporal_velocity = _e115;
    let _e116 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e116, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e48 = (*c);
    (*c) = max(_e48, vec3<f32>(0f, 0f, 0f));
    let _e50 = (*c);
    cutoff = (_e50 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e52 = (*c);
    lo = (_e52 / vec3(12.92f));
    let _e55 = (*c);
    hi = pow(((_e55 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e60 = hi;
    let _e61 = lo;
    let _e62 = cutoff;
    return mix(_e60, _e61, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e62));
}

fn main_1() {
    var animBlend: f32;
    var diffuseA: vec4<f32>;
    var diffuseB: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;
    var diffuse: vec4<f32>;
    var t0_: vec4<f32>;
    var param_7: vec3<f32>;
    var t1_: vec4<f32>;
    var param_8: vec3<f32>;
    var t2_: vec4<f32>;
    var param_9: vec3<f32>;
    var t3_: vec4<f32>;
    var param_10: vec3<f32>;
    var lm: vec4<f32>;
    var glow: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: f32;
    var param_13: vec4<f32>;

    let _e65 = unnamed._animPad[0u];
    animBlend = _e65;
    let _e69 = unnamed.packed_indices[0i][0u];
    let _e75 = unnamed.packed_indices[0i][0u];
    let _e80 = frag_tex_coord0_1;
    let _e81 = textureSample(wired_bindless_images[(_e69 & 4095u)], wired_bindless_samplers[((_e75 >> bitcast<u32>(12i)) & 255u)], _e80);
    diffuseA = _e81;
    let _e85 = unnamed.packed_indices[0i][1u];
    let _e91 = unnamed.packed_indices[0i][1u];
    let _e96 = frag_tex_coord0_1;
    let _e97 = textureSample(wired_bindless_images[(_e85 & 4095u)], wired_bindless_samplers[((_e91 >> bitcast<u32>(12i)) & 255u)], _e96);
    diffuseB = _e97;
    let _e98 = diffuseA;
    param_5 = _e98.xyz;
    let _e100 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    diffuseA[0u] = _e100.x;
    diffuseA[1u] = _e100.y;
    diffuseA[2u] = _e100.z;
    let _e107 = diffuseB;
    param_6 = _e107.xyz;
    let _e109 = sRGBToLinear_u0028_vf3_u003b((&param_6));
    diffuseB[0u] = _e109.x;
    diffuseB[1u] = _e109.y;
    diffuseB[2u] = _e109.z;
    let _e116 = diffuseA;
    let _e117 = diffuseB;
    let _e118 = animBlend;
    diffuse = mix(_e116, _e117, vec4(_e118));
    let _e124 = unnamed.packed_indices[0i][2u];
    let _e130 = unnamed.packed_indices[0i][2u];
    let _e135 = frag_tex_coord1_1;
    let _e136 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e130 >> bitcast<u32>(12i)) & 255u)], _e135);
    t0_ = _e136;
    let _e137 = t0_;
    param_7 = _e137.xyz;
    let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    t0_[0u] = _e139.x;
    t0_[1u] = _e139.y;
    t0_[2u] = _e139.z;
    let _e149 = unnamed.packed_indices[0i][3u];
    let _e155 = unnamed.packed_indices[0i][3u];
    let _e160 = frag_tex_coord1_1;
    let _e161 = textureSample(wired_bindless_images[(_e149 & 4095u)], wired_bindless_samplers[((_e155 >> bitcast<u32>(12i)) & 255u)], _e160);
    t1_ = _e161;
    let _e162 = t1_;
    param_8 = _e162.xyz;
    let _e164 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    t1_[0u] = _e164.x;
    t1_[1u] = _e164.y;
    t1_[2u] = _e164.z;
    let _e174 = unnamed.packed_indices[1i][0u];
    let _e180 = unnamed.packed_indices[1i][0u];
    let _e185 = frag_tex_coord1_1;
    let _e186 = textureSample(wired_bindless_images[(_e174 & 4095u)], wired_bindless_samplers[((_e180 >> bitcast<u32>(12i)) & 255u)], _e185);
    t2_ = _e186;
    let _e187 = t2_;
    param_9 = _e187.xyz;
    let _e189 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    t2_[0u] = _e189.x;
    t2_[1u] = _e189.y;
    t2_[2u] = _e189.z;
    let _e199 = unnamed.packed_indices[1i][1u];
    let _e205 = unnamed.packed_indices[1i][1u];
    let _e210 = frag_tex_coord1_1;
    let _e211 = textureSample(wired_bindless_images[(_e199 & 4095u)], wired_bindless_samplers[((_e205 >> bitcast<u32>(12i)) & 255u)], _e210);
    t3_ = _e211;
    let _e212 = t3_;
    param_10 = _e212.xyz;
    let _e214 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    t3_[0u] = _e214.x;
    t3_[1u] = _e214.y;
    t3_[2u] = _e214.z;
    let _e221 = t0_;
    let _e224 = unnamed.q1StyleIntensities[0u];
    let _e226 = t1_;
    let _e229 = unnamed.q1StyleIntensities[1u];
    let _e232 = t2_;
    let _e235 = unnamed.q1StyleIntensities[2u];
    let _e238 = t3_;
    let _e241 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e221 * _e224) + (_e226 * _e229)) + (_e232 * _e235)) + (_e238 * _e241));
    let _e244 = diffuse;
    let _e245 = lm;
    out_color = (_e244 * _e245);
    let _e249 = unnamed._animPad[2u];
    if (_e249 > 0f) {
        let _e254 = unnamed.packed_indices[2i][0u];
        let _e260 = unnamed.packed_indices[2i][0u];
        let _e265 = frag_tex_coord0_1;
        let _e266 = textureSample(wired_bindless_images[(_e254 & 4095u)], wired_bindless_samplers[((_e260 >> bitcast<u32>(12i)) & 255u)], _e265);
        glow = _e266;
        let _e267 = glow;
        param_11 = _e267.xyz;
        let _e269 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        let _e271 = glow[3u];
        let _e276 = out_color;
        out_color = (_e276 + vec4<f32>(_e269.x, _e269.y, _e269.z, _e271));
    }
    param_12 = 1f;
    let _e278 = out_color;
    param_13 = _e278;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_12), (&param_13));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e13 = out_temporal_velocity;
    let _e14 = out_temporal_validity;
    let _e15 = out_color;
    return FragmentOutput(_e13, _e14, _e15);
}
