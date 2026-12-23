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
    var phi_60_: bool;

    let _e47 = (*value);
    let _e48 = (*value);
    let _e50 = all((_e47 == _e48));
    phi_60_ = _e50;
    if _e50 {
        let _e51 = (*value);
        phi_60_ = all((abs(_e51) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e56 = phi_60_;
    return _e56;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_45_: bool;

    let _e47 = (*value_1);
    let _e48 = (*value_1);
    let _e50 = all((_e47 == _e48));
    phi_45_ = _e50;
    if _e50 {
        let _e51 = (*value_1);
        phi_45_ = all((abs(_e51) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e56 = phi_45_;
    return _e56;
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
    let _e58 = temporalOutcome_1;
    let _e59 = (_e58 != 1u);
    phi_85_ = _e59;
    if !(_e59) {
        let _e61 = temporalCurrentClip_1;
        param = _e61;
        let _e62 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_85_ = !(_e62);
    }
    let _e65 = phi_85_;
    phi_94_ = _e65;
    if !(_e65) {
        let _e67 = temporalPreviousClip_1;
        param_1 = _e67;
        let _e68 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_94_ = !(_e68);
    }
    let _e71 = phi_94_;
    phi_104_ = _e71;
    if !(_e71) {
        let _e74 = temporalCurrentClip_1[3u];
        phi_104_ = (_e74 <= 0.000001f);
    }
    let _e77 = phi_104_;
    phi_111_ = _e77;
    if !(_e77) {
        let _e80 = temporalPreviousClip_1[3u];
        phi_111_ = (_e80 <= 0.000001f);
    }
    let _e83 = phi_111_;
    if _e83 {
        return;
    }
    let _e84 = temporalCurrentClip_1;
    let _e87 = temporalCurrentClip_1[3u];
    currentNdc = (_e84.xy / vec2(_e87));
    let _e90 = temporalPreviousClip_1;
    let _e93 = temporalPreviousClip_1[3u];
    previousNdc = (_e90.xy / vec2(_e93));
    let _e96 = currentNdc;
    param_2 = _e96;
    let _e97 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e98 = !(_e97);
    phi_140_ = _e98;
    if !(_e98) {
        let _e100 = previousNdc;
        param_3 = _e100;
        let _e101 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_140_ = !(_e101);
    }
    let _e104 = phi_140_;
    if _e104 {
        return;
    }
    let _e105 = currentNdc;
    currentUv = ((_e105 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e108 = previousNdc;
    previousUv = ((_e108 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e111 = currentUv;
    let _e112 = previousUv;
    velocity = (_e111 - _e112);
    let _e114 = velocity;
    param_4 = _e114;
    let _e115 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e115) {
        return;
    }
    let _e117 = velocity;
    out_temporal_velocity = _e117;
    let _e118 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e118, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e50 = (*c);
    (*c) = max(_e50, vec3<f32>(0f, 0f, 0f));
    let _e52 = (*c);
    cutoff = (_e52 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e54 = (*c);
    lo = (_e54 / vec3(12.92f));
    let _e57 = (*c);
    hi = pow(((_e57 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e62 = hi;
    let _e63 = lo;
    let _e64 = cutoff;
    return mix(_e62, _e63, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e64));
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
    var glowA: vec4<f32>;
    var glowB: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: f32;
    var param_14: vec4<f32>;

    let _e76 = unnamed._animPad[3u];
    switched = (_e76 > 0f);
    let _e80 = unnamed._animPad[0u];
    let _e81 = switched;
    t = (_e80 / select(100f, 200f, _e81));
    let _e86 = unnamed._animPad[1u];
    nf = max(1f, _e86);
    let _e88 = t;
    let _e89 = nf;
    animPos = (_e88 - (floor((_e88 / _e89)) * _e89));
    let _e94 = animPos;
    frame = i32(_e94);
    let _e96 = frame;
    let _e98 = (f32(_e96) + 1f);
    let _e99 = nf;
    nextFr = i32((_e98 - (floor((_e98 / _e99)) * _e99)));
    let _e105 = switched;
    if _e105 {
        local = 0f;
    } else {
        let _e106 = animPos;
        local = fract(_e106);
    }
    let _e108 = local;
    blend = _e108;
    let _e112 = unnamed.packed_indices[0i][0u];
    let _e118 = unnamed.packed_indices[0i][0u];
    let _e123 = frag_tex_coord0_1;
    let _e124 = frame;
    let _e128 = vec3<f32>(_e123.x, _e123.y, f32(_e124));
    let _e134 = textureSample(wired_bindless_image_arrays[(_e112 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e128.x, _e128.y), i32(_e128.z));
    diffuseA = _e134;
    let _e138 = unnamed.packed_indices[0i][0u];
    let _e144 = unnamed.packed_indices[0i][0u];
    let _e149 = frag_tex_coord0_1;
    let _e150 = nextFr;
    let _e154 = vec3<f32>(_e149.x, _e149.y, f32(_e150));
    let _e160 = textureSample(wired_bindless_image_arrays[(_e138 & 4095u)], wired_bindless_samplers[((_e144 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e154.x, _e154.y), i32(_e154.z));
    diffuseB = _e160;
    let _e161 = diffuseA;
    param_5 = _e161.xyz;
    let _e163 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    diffuseA[0u] = _e163.x;
    diffuseA[1u] = _e163.y;
    diffuseA[2u] = _e163.z;
    let _e170 = diffuseB;
    param_6 = _e170.xyz;
    let _e172 = sRGBToLinear_u0028_vf3_u003b((&param_6));
    diffuseB[0u] = _e172.x;
    diffuseB[1u] = _e172.y;
    diffuseB[2u] = _e172.z;
    let _e179 = diffuseA;
    let _e180 = diffuseB;
    let _e181 = blend;
    diffuse = mix(_e179, _e180, vec4(_e181));
    let _e187 = unnamed.packed_indices[0i][2u];
    let _e193 = unnamed.packed_indices[0i][2u];
    let _e198 = frag_tex_coord1_1;
    let _e199 = textureSample(wired_bindless_images[(_e187 & 4095u)], wired_bindless_samplers[((_e193 >> bitcast<u32>(12i)) & 255u)], _e198);
    t0_ = _e199;
    let _e200 = t0_;
    param_7 = _e200.xyz;
    let _e202 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    t0_[0u] = _e202.x;
    t0_[1u] = _e202.y;
    t0_[2u] = _e202.z;
    let _e212 = unnamed.packed_indices[0i][3u];
    let _e218 = unnamed.packed_indices[0i][3u];
    let _e223 = frag_tex_coord1_1;
    let _e224 = textureSample(wired_bindless_images[(_e212 & 4095u)], wired_bindless_samplers[((_e218 >> bitcast<u32>(12i)) & 255u)], _e223);
    t1_ = _e224;
    let _e225 = t1_;
    param_8 = _e225.xyz;
    let _e227 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    t1_[0u] = _e227.x;
    t1_[1u] = _e227.y;
    t1_[2u] = _e227.z;
    let _e237 = unnamed.packed_indices[1i][0u];
    let _e243 = unnamed.packed_indices[1i][0u];
    let _e248 = frag_tex_coord1_1;
    let _e249 = textureSample(wired_bindless_images[(_e237 & 4095u)], wired_bindless_samplers[((_e243 >> bitcast<u32>(12i)) & 255u)], _e248);
    t2_ = _e249;
    let _e250 = t2_;
    param_9 = _e250.xyz;
    let _e252 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    t2_[0u] = _e252.x;
    t2_[1u] = _e252.y;
    t2_[2u] = _e252.z;
    let _e262 = unnamed.packed_indices[1i][1u];
    let _e268 = unnamed.packed_indices[1i][1u];
    let _e273 = frag_tex_coord1_1;
    let _e274 = textureSample(wired_bindless_images[(_e262 & 4095u)], wired_bindless_samplers[((_e268 >> bitcast<u32>(12i)) & 255u)], _e273);
    t3_ = _e274;
    let _e275 = t3_;
    param_10 = _e275.xyz;
    let _e277 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    t3_[0u] = _e277.x;
    t3_[1u] = _e277.y;
    t3_[2u] = _e277.z;
    let _e284 = t0_;
    let _e287 = unnamed.q1StyleIntensities[0u];
    let _e289 = t1_;
    let _e292 = unnamed.q1StyleIntensities[1u];
    let _e295 = t2_;
    let _e298 = unnamed.q1StyleIntensities[2u];
    let _e301 = t3_;
    let _e304 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e284 * _e287) + (_e289 * _e292)) + (_e295 * _e298)) + (_e301 * _e304));
    let _e307 = diffuse;
    let _e308 = lm;
    out_color = (_e307 * _e308);
    let _e312 = unnamed._animPad[2u];
    if (_e312 > 0f) {
        let _e317 = unnamed.packed_indices[0i][0u];
        let _e323 = unnamed.packed_indices[0i][0u];
        let _e328 = frag_tex_coord0_1;
        let _e329 = nf;
        let _e330 = frame;
        let _e335 = vec3<f32>(_e328.x, _e328.y, (_e329 + f32(_e330)));
        let _e341 = textureSample(wired_bindless_image_arrays[(_e317 & 4095u)], wired_bindless_samplers[((_e323 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e335.x, _e335.y), i32(_e335.z));
        glowA = _e341;
        let _e345 = unnamed.packed_indices[0i][0u];
        let _e351 = unnamed.packed_indices[0i][0u];
        let _e356 = frag_tex_coord0_1;
        let _e357 = nf;
        let _e358 = nextFr;
        let _e363 = vec3<f32>(_e356.x, _e356.y, (_e357 + f32(_e358)));
        let _e369 = textureSample(wired_bindless_image_arrays[(_e345 & 4095u)], wired_bindless_samplers[((_e351 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e363.x, _e363.y), i32(_e363.z));
        glowB = _e369;
        let _e370 = glowA;
        param_11 = _e370.xyz;
        let _e372 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        glowA[0u] = _e372.x;
        glowA[1u] = _e372.y;
        glowA[2u] = _e372.z;
        let _e379 = glowB;
        param_12 = _e379.xyz;
        let _e381 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        glowB[0u] = _e381.x;
        glowB[1u] = _e381.y;
        glowB[2u] = _e381.z;
        let _e388 = glowA;
        let _e389 = glowB;
        let _e390 = blend;
        let _e393 = out_color;
        out_color = (_e393 + mix(_e388, _e389, vec4(_e390)));
    }
    param_13 = 1f;
    let _e395 = out_color;
    param_14 = _e395;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_13), (&param_14));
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
