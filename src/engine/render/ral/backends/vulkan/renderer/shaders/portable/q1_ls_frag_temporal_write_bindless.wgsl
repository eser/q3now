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
    worldLightParams: vec4<f32>,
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
    var phi_65_: bool;

    let _e46 = (*value);
    let _e47 = (*value);
    let _e49 = all((_e46 == _e47));
    phi_65_ = _e49;
    if _e49 {
        let _e50 = (*value);
        phi_65_ = all((abs(_e50) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e55 = phi_65_;
    return _e55;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_50_: bool;

    let _e46 = (*value_1);
    let _e47 = (*value_1);
    let _e49 = all((_e46 == _e47));
    phi_50_ = _e49;
    if _e49 {
        let _e50 = (*value_1);
        phi_50_ = all((abs(_e50) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e55 = phi_50_;
    return _e55;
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
    var phi_90_: bool;
    var phi_99_: bool;
    var phi_109_: bool;
    var phi_116_: bool;
    var phi_145_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e57 = temporalOutcome_1;
    let _e58 = (_e57 != 1u);
    phi_90_ = _e58;
    if !(_e58) {
        let _e60 = temporalCurrentClip_1;
        param = _e60;
        let _e61 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_90_ = !(_e61);
    }
    let _e64 = phi_90_;
    phi_99_ = _e64;
    if !(_e64) {
        let _e66 = temporalPreviousClip_1;
        param_1 = _e66;
        let _e67 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_99_ = !(_e67);
    }
    let _e70 = phi_99_;
    phi_109_ = _e70;
    if !(_e70) {
        let _e73 = temporalCurrentClip_1[3u];
        phi_109_ = (_e73 <= 0.000001f);
    }
    let _e76 = phi_109_;
    phi_116_ = _e76;
    if !(_e76) {
        let _e79 = temporalPreviousClip_1[3u];
        phi_116_ = (_e79 <= 0.000001f);
    }
    let _e82 = phi_116_;
    if _e82 {
        return;
    }
    let _e83 = temporalCurrentClip_1;
    let _e86 = temporalCurrentClip_1[3u];
    currentNdc = (_e83.xy / vec2(_e86));
    let _e89 = temporalPreviousClip_1;
    let _e92 = temporalPreviousClip_1[3u];
    previousNdc = (_e89.xy / vec2(_e92));
    let _e95 = currentNdc;
    param_2 = _e95;
    let _e96 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e97 = !(_e96);
    phi_145_ = _e97;
    if !(_e97) {
        let _e99 = previousNdc;
        param_3 = _e99;
        let _e100 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_145_ = !(_e100);
    }
    let _e103 = phi_145_;
    if _e103 {
        return;
    }
    let _e104 = currentNdc;
    currentUv = ((_e104 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e107 = previousNdc;
    previousUv = ((_e107 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e110 = currentUv;
    let _e111 = previousUv;
    velocity = (_e110 - _e111);
    let _e113 = velocity;
    param_4 = _e113;
    let _e114 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e114) {
        return;
    }
    let _e116 = velocity;
    out_temporal_velocity = _e116;
    let _e117 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e117, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b(rgb: ptr<function, vec3<f32>>, boost: ptr<function, f32>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e49 = (*rgb);
    let _e50 = (*boost);
    boosted = (_e49 * _e50);
    let _e53 = boosted[0u];
    let _e55 = boosted[1u];
    let _e57 = boosted[2u];
    peak = max(_e53, max(_e55, _e57));
    let _e60 = peak;
    if (_e60 > 1f) {
        let _e62 = peak;
        let _e63 = boosted;
        boosted = (_e63 / vec3(_e62));
    }
    let _e66 = boosted;
    return _e66;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e49 = (*c);
    (*c) = max(_e49, vec3<f32>(0f, 0f, 0f));
    let _e51 = (*c);
    cutoff = (_e51 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e53 = (*c);
    lo = (_e53 / vec3(12.92f));
    let _e56 = (*c);
    hi = pow(((_e56 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e61 = hi;
    let _e62 = lo;
    let _e63 = cutoff;
    return mix(_e61, _e62, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e63));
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
    var param_11: vec3<f32>;
    var param_12: f32;
    var glow: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: f32;
    var param_15: vec4<f32>;

    let _e68 = unnamed._animPad[0u];
    animBlend = _e68;
    let _e72 = unnamed.packed_indices[0i][0u];
    let _e78 = unnamed.packed_indices[0i][0u];
    let _e83 = frag_tex_coord0_1;
    let _e84 = textureSample(wired_bindless_images[(_e72 & 4095u)], wired_bindless_samplers[((_e78 >> bitcast<u32>(12i)) & 255u)], _e83);
    diffuseA = _e84;
    let _e88 = unnamed.packed_indices[0i][1u];
    let _e94 = unnamed.packed_indices[0i][1u];
    let _e99 = frag_tex_coord0_1;
    let _e100 = textureSample(wired_bindless_images[(_e88 & 4095u)], wired_bindless_samplers[((_e94 >> bitcast<u32>(12i)) & 255u)], _e99);
    diffuseB = _e100;
    let _e101 = diffuseA;
    param_5 = _e101.xyz;
    let _e103 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    diffuseA[0u] = _e103.x;
    diffuseA[1u] = _e103.y;
    diffuseA[2u] = _e103.z;
    let _e110 = diffuseB;
    param_6 = _e110.xyz;
    let _e112 = sRGBToLinear_u0028_vf3_u003b((&param_6));
    diffuseB[0u] = _e112.x;
    diffuseB[1u] = _e112.y;
    diffuseB[2u] = _e112.z;
    let _e119 = diffuseA;
    let _e120 = diffuseB;
    let _e121 = animBlend;
    diffuse = mix(_e119, _e120, vec4(_e121));
    let _e127 = unnamed.packed_indices[0i][2u];
    let _e133 = unnamed.packed_indices[0i][2u];
    let _e138 = frag_tex_coord1_1;
    let _e139 = textureSample(wired_bindless_images[(_e127 & 4095u)], wired_bindless_samplers[((_e133 >> bitcast<u32>(12i)) & 255u)], _e138);
    t0_ = _e139;
    let _e140 = t0_;
    param_7 = _e140.xyz;
    let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    t0_[0u] = _e142.x;
    t0_[1u] = _e142.y;
    t0_[2u] = _e142.z;
    let _e152 = unnamed.packed_indices[0i][3u];
    let _e158 = unnamed.packed_indices[0i][3u];
    let _e163 = frag_tex_coord1_1;
    let _e164 = textureSample(wired_bindless_images[(_e152 & 4095u)], wired_bindless_samplers[((_e158 >> bitcast<u32>(12i)) & 255u)], _e163);
    t1_ = _e164;
    let _e165 = t1_;
    param_8 = _e165.xyz;
    let _e167 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    t1_[0u] = _e167.x;
    t1_[1u] = _e167.y;
    t1_[2u] = _e167.z;
    let _e177 = unnamed.packed_indices[1i][0u];
    let _e183 = unnamed.packed_indices[1i][0u];
    let _e188 = frag_tex_coord1_1;
    let _e189 = textureSample(wired_bindless_images[(_e177 & 4095u)], wired_bindless_samplers[((_e183 >> bitcast<u32>(12i)) & 255u)], _e188);
    t2_ = _e189;
    let _e190 = t2_;
    param_9 = _e190.xyz;
    let _e192 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    t2_[0u] = _e192.x;
    t2_[1u] = _e192.y;
    t2_[2u] = _e192.z;
    let _e202 = unnamed.packed_indices[1i][1u];
    let _e208 = unnamed.packed_indices[1i][1u];
    let _e213 = frag_tex_coord1_1;
    let _e214 = textureSample(wired_bindless_images[(_e202 & 4095u)], wired_bindless_samplers[((_e208 >> bitcast<u32>(12i)) & 255u)], _e213);
    t3_ = _e214;
    let _e215 = t3_;
    param_10 = _e215.xyz;
    let _e217 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    t3_[0u] = _e217.x;
    t3_[1u] = _e217.y;
    t3_[2u] = _e217.z;
    let _e224 = t0_;
    let _e227 = unnamed.q1StyleIntensities[0u];
    let _e229 = t1_;
    let _e232 = unnamed.q1StyleIntensities[1u];
    let _e235 = t2_;
    let _e238 = unnamed.q1StyleIntensities[2u];
    let _e241 = t3_;
    let _e244 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e224 * _e227) + (_e229 * _e232)) + (_e235 * _e238)) + (_e241 * _e244));
    let _e247 = lm;
    param_11 = _e247.xyz;
    let _e251 = unnamed.worldLightParams[0u];
    param_12 = _e251;
    let _e252 = wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b((&param_11), (&param_12));
    lm[0u] = _e252.x;
    lm[1u] = _e252.y;
    lm[2u] = _e252.z;
    let _e259 = diffuse;
    let _e260 = lm;
    out_color = (_e259 * _e260);
    let _e264 = unnamed._animPad[2u];
    if (_e264 > 0f) {
        let _e269 = unnamed.packed_indices[2i][0u];
        let _e275 = unnamed.packed_indices[2i][0u];
        let _e280 = frag_tex_coord0_1;
        let _e281 = textureSample(wired_bindless_images[(_e269 & 4095u)], wired_bindless_samplers[((_e275 >> bitcast<u32>(12i)) & 255u)], _e280);
        glow = _e281;
        let _e282 = glow;
        param_13 = _e282.xyz;
        let _e284 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        let _e286 = glow[3u];
        let _e291 = out_color;
        out_color = (_e291 + vec4<f32>(_e284.x, _e284.y, _e284.z, _e286));
    }
    param_14 = 1f;
    let _e293 = out_color;
    param_15 = _e293;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_14), (&param_15));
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
