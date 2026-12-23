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
@group(1) @binding(2)
var wired_bindless_image_arrays: binding_array<texture_2d_array<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_65_: bool;

    let _e48 = (*value);
    let _e49 = (*value);
    let _e51 = all((_e48 == _e49));
    phi_65_ = _e51;
    if _e51 {
        let _e52 = (*value);
        phi_65_ = all((abs(_e52) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e57 = phi_65_;
    return _e57;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_50_: bool;

    let _e48 = (*value_1);
    let _e49 = (*value_1);
    let _e51 = all((_e48 == _e49));
    phi_50_ = _e51;
    if _e51 {
        let _e52 = (*value_1);
        phi_50_ = all((abs(_e52) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e57 = phi_50_;
    return _e57;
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
    let _e59 = temporalOutcome_1;
    let _e60 = (_e59 != 1u);
    phi_90_ = _e60;
    if !(_e60) {
        let _e62 = temporalCurrentClip_1;
        param = _e62;
        let _e63 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_90_ = !(_e63);
    }
    let _e66 = phi_90_;
    phi_99_ = _e66;
    if !(_e66) {
        let _e68 = temporalPreviousClip_1;
        param_1 = _e68;
        let _e69 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_99_ = !(_e69);
    }
    let _e72 = phi_99_;
    phi_109_ = _e72;
    if !(_e72) {
        let _e75 = temporalCurrentClip_1[3u];
        phi_109_ = (_e75 <= 0.000001f);
    }
    let _e78 = phi_109_;
    phi_116_ = _e78;
    if !(_e78) {
        let _e81 = temporalPreviousClip_1[3u];
        phi_116_ = (_e81 <= 0.000001f);
    }
    let _e84 = phi_116_;
    if _e84 {
        return;
    }
    let _e85 = temporalCurrentClip_1;
    let _e88 = temporalCurrentClip_1[3u];
    currentNdc = (_e85.xy / vec2(_e88));
    let _e91 = temporalPreviousClip_1;
    let _e94 = temporalPreviousClip_1[3u];
    previousNdc = (_e91.xy / vec2(_e94));
    let _e97 = currentNdc;
    param_2 = _e97;
    let _e98 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e99 = !(_e98);
    phi_145_ = _e99;
    if !(_e99) {
        let _e101 = previousNdc;
        param_3 = _e101;
        let _e102 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_145_ = !(_e102);
    }
    let _e105 = phi_145_;
    if _e105 {
        return;
    }
    let _e106 = currentNdc;
    currentUv = ((_e106 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e109 = previousNdc;
    previousUv = ((_e109 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e112 = currentUv;
    let _e113 = previousUv;
    velocity = (_e112 - _e113);
    let _e115 = velocity;
    param_4 = _e115;
    let _e116 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e116) {
        return;
    }
    let _e118 = velocity;
    out_temporal_velocity = _e118;
    let _e119 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e119, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b(rgb: ptr<function, vec3<f32>>, boost: ptr<function, f32>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e51 = (*rgb);
    let _e52 = (*boost);
    boosted = (_e51 * _e52);
    let _e55 = boosted[0u];
    let _e57 = boosted[1u];
    let _e59 = boosted[2u];
    peak = max(_e55, max(_e57, _e59));
    let _e62 = peak;
    if (_e62 > 1f) {
        let _e64 = peak;
        let _e65 = boosted;
        boosted = (_e65 / vec3(_e64));
    }
    let _e68 = boosted;
    return _e68;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e51 = (*c);
    (*c) = max(_e51, vec3<f32>(0f, 0f, 0f));
    let _e53 = (*c);
    cutoff = (_e53 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e55 = (*c);
    lo = (_e55 / vec3(12.92f));
    let _e58 = (*c);
    hi = pow(((_e58 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e63 = hi;
    let _e64 = lo;
    let _e65 = cutoff;
    return mix(_e63, _e64, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e65));
}

fn main_1() {
    var switched: bool;
    var t: f32;
    var nf: f32;
    var animPos: f32;
    var frame: i32;
    var nextFr: i32;
    var blend: f32;
    var local: f32;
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
    var glowA: vec4<f32>;
    var glowB: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: f32;
    var param_16: vec4<f32>;

    let _e79 = unnamed._animPad[3u];
    switched = (_e79 > 0f);
    let _e83 = unnamed._animPad[0u];
    let _e84 = switched;
    t = (_e83 / select(100f, 200f, _e84));
    let _e89 = unnamed._animPad[1u];
    nf = max(1f, _e89);
    let _e91 = t;
    let _e92 = nf;
    animPos = (_e91 - (floor((_e91 / _e92)) * _e92));
    let _e97 = animPos;
    frame = i32(_e97);
    let _e99 = frame;
    let _e101 = (f32(_e99) + 1f);
    let _e102 = nf;
    nextFr = i32((_e101 - (floor((_e101 / _e102)) * _e102)));
    let _e108 = switched;
    if _e108 {
        local = 0f;
    } else {
        let _e109 = animPos;
        local = fract(_e109);
    }
    let _e111 = local;
    blend = _e111;
    let _e115 = unnamed.packed_indices[0i][0u];
    let _e121 = unnamed.packed_indices[0i][0u];
    let _e126 = frag_tex_coord0_1;
    let _e127 = frame;
    let _e131 = vec3<f32>(_e126.x, _e126.y, f32(_e127));
    let _e137 = textureSample(wired_bindless_image_arrays[(_e115 & 4095u)], wired_bindless_samplers[((_e121 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e131.x, _e131.y), i32(_e131.z));
    diffuseA = _e137;
    let _e141 = unnamed.packed_indices[0i][0u];
    let _e147 = unnamed.packed_indices[0i][0u];
    let _e152 = frag_tex_coord0_1;
    let _e153 = nextFr;
    let _e157 = vec3<f32>(_e152.x, _e152.y, f32(_e153));
    let _e163 = textureSample(wired_bindless_image_arrays[(_e141 & 4095u)], wired_bindless_samplers[((_e147 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e157.x, _e157.y), i32(_e157.z));
    diffuseB = _e163;
    let _e164 = diffuseA;
    param_5 = _e164.xyz;
    let _e166 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    diffuseA[0u] = _e166.x;
    diffuseA[1u] = _e166.y;
    diffuseA[2u] = _e166.z;
    let _e173 = diffuseB;
    param_6 = _e173.xyz;
    let _e175 = sRGBToLinear_u0028_vf3_u003b((&param_6));
    diffuseB[0u] = _e175.x;
    diffuseB[1u] = _e175.y;
    diffuseB[2u] = _e175.z;
    let _e182 = diffuseA;
    let _e183 = diffuseB;
    let _e184 = blend;
    diffuse = mix(_e182, _e183, vec4(_e184));
    let _e190 = unnamed.packed_indices[0i][2u];
    let _e196 = unnamed.packed_indices[0i][2u];
    let _e201 = frag_tex_coord1_1;
    let _e202 = textureSample(wired_bindless_images[(_e190 & 4095u)], wired_bindless_samplers[((_e196 >> bitcast<u32>(12i)) & 255u)], _e201);
    t0_ = _e202;
    let _e203 = t0_;
    param_7 = _e203.xyz;
    let _e205 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    t0_[0u] = _e205.x;
    t0_[1u] = _e205.y;
    t0_[2u] = _e205.z;
    let _e215 = unnamed.packed_indices[0i][3u];
    let _e221 = unnamed.packed_indices[0i][3u];
    let _e226 = frag_tex_coord1_1;
    let _e227 = textureSample(wired_bindless_images[(_e215 & 4095u)], wired_bindless_samplers[((_e221 >> bitcast<u32>(12i)) & 255u)], _e226);
    t1_ = _e227;
    let _e228 = t1_;
    param_8 = _e228.xyz;
    let _e230 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    t1_[0u] = _e230.x;
    t1_[1u] = _e230.y;
    t1_[2u] = _e230.z;
    let _e240 = unnamed.packed_indices[1i][0u];
    let _e246 = unnamed.packed_indices[1i][0u];
    let _e251 = frag_tex_coord1_1;
    let _e252 = textureSample(wired_bindless_images[(_e240 & 4095u)], wired_bindless_samplers[((_e246 >> bitcast<u32>(12i)) & 255u)], _e251);
    t2_ = _e252;
    let _e253 = t2_;
    param_9 = _e253.xyz;
    let _e255 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    t2_[0u] = _e255.x;
    t2_[1u] = _e255.y;
    t2_[2u] = _e255.z;
    let _e265 = unnamed.packed_indices[1i][1u];
    let _e271 = unnamed.packed_indices[1i][1u];
    let _e276 = frag_tex_coord1_1;
    let _e277 = textureSample(wired_bindless_images[(_e265 & 4095u)], wired_bindless_samplers[((_e271 >> bitcast<u32>(12i)) & 255u)], _e276);
    t3_ = _e277;
    let _e278 = t3_;
    param_10 = _e278.xyz;
    let _e280 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    t3_[0u] = _e280.x;
    t3_[1u] = _e280.y;
    t3_[2u] = _e280.z;
    let _e287 = t0_;
    let _e290 = unnamed.q1StyleIntensities[0u];
    let _e292 = t1_;
    let _e295 = unnamed.q1StyleIntensities[1u];
    let _e298 = t2_;
    let _e301 = unnamed.q1StyleIntensities[2u];
    let _e304 = t3_;
    let _e307 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e287 * _e290) + (_e292 * _e295)) + (_e298 * _e301)) + (_e304 * _e307));
    let _e310 = lm;
    param_11 = _e310.xyz;
    let _e314 = unnamed.worldLightParams[0u];
    param_12 = _e314;
    let _e315 = wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b((&param_11), (&param_12));
    lm[0u] = _e315.x;
    lm[1u] = _e315.y;
    lm[2u] = _e315.z;
    let _e322 = diffuse;
    let _e323 = lm;
    out_color = (_e322 * _e323);
    let _e327 = unnamed._animPad[2u];
    if (_e327 > 0f) {
        let _e332 = unnamed.packed_indices[0i][0u];
        let _e338 = unnamed.packed_indices[0i][0u];
        let _e343 = frag_tex_coord0_1;
        let _e344 = nf;
        let _e345 = frame;
        let _e350 = vec3<f32>(_e343.x, _e343.y, (_e344 + f32(_e345)));
        let _e356 = textureSample(wired_bindless_image_arrays[(_e332 & 4095u)], wired_bindless_samplers[((_e338 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e350.x, _e350.y), i32(_e350.z));
        glowA = _e356;
        let _e360 = unnamed.packed_indices[0i][0u];
        let _e366 = unnamed.packed_indices[0i][0u];
        let _e371 = frag_tex_coord0_1;
        let _e372 = nf;
        let _e373 = nextFr;
        let _e378 = vec3<f32>(_e371.x, _e371.y, (_e372 + f32(_e373)));
        let _e384 = textureSample(wired_bindless_image_arrays[(_e360 & 4095u)], wired_bindless_samplers[((_e366 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e378.x, _e378.y), i32(_e378.z));
        glowB = _e384;
        let _e385 = glowA;
        param_13 = _e385.xyz;
        let _e387 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        glowA[0u] = _e387.x;
        glowA[1u] = _e387.y;
        glowA[2u] = _e387.z;
        let _e394 = glowB;
        param_14 = _e394.xyz;
        let _e396 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        glowB[0u] = _e396.x;
        glowB[1u] = _e396.y;
        glowB[2u] = _e396.z;
        let _e403 = glowA;
        let _e404 = glowB;
        let _e405 = blend;
        let _e408 = out_color;
        out_color = (_e408 + mix(_e403, _e404, vec4(_e405)));
    }
    param_15 = 1f;
    let _e410 = out_color;
    param_16 = _e410;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_15), (&param_16));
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
