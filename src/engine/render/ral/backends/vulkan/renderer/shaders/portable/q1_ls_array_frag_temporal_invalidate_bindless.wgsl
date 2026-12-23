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
@group(1) @binding(2)
var wired_bindless_image_arrays: binding_array<texture_2d_array<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e43 = (*sceneColor)[0u];
    let _e45 = (*sceneColor)[1u];
    let _e47 = (*sceneColor)[2u];
    let _e52 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e43, max(_e45, _e47)), 0f, 1f), 0f, 0f, clamp(_e52, 0f, 1f));
    return;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e44 = (*c);
    (*c) = max(_e44, vec3<f32>(0f, 0f, 0f));
    let _e46 = (*c);
    cutoff = (_e46 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e48 = (*c);
    lo = (_e48 / vec3(12.92f));
    let _e51 = (*c);
    hi = pow(((_e51 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e56 = hi;
    let _e57 = lo;
    let _e58 = cutoff;
    return mix(_e56, _e57, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e58));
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
    var glowA: vec4<f32>;
    var glowB: vec4<f32>;
    var param_6: vec3<f32>;
    var param_7: vec3<f32>;
    var param_8: f32;
    var param_9: vec4<f32>;

    let _e70 = unnamed._animPad[3u];
    switched = (_e70 > 0f);
    let _e74 = unnamed._animPad[0u];
    let _e75 = switched;
    t = (_e74 / select(100f, 200f, _e75));
    let _e80 = unnamed._animPad[1u];
    nf = max(1f, _e80);
    let _e82 = t;
    let _e83 = nf;
    animPos = (_e82 - (floor((_e82 / _e83)) * _e83));
    let _e88 = animPos;
    frame = i32(_e88);
    let _e90 = frame;
    let _e92 = (f32(_e90) + 1f);
    let _e93 = nf;
    nextFr = i32((_e92 - (floor((_e92 / _e93)) * _e93)));
    let _e99 = switched;
    if _e99 {
        local = 0f;
    } else {
        let _e100 = animPos;
        local = fract(_e100);
    }
    let _e102 = local;
    blend = _e102;
    let _e106 = unnamed.packed_indices[0i][0u];
    let _e112 = unnamed.packed_indices[0i][0u];
    let _e117 = frag_tex_coord0_1;
    let _e118 = frame;
    let _e122 = vec3<f32>(_e117.x, _e117.y, f32(_e118));
    let _e128 = textureSample(wired_bindless_image_arrays[(_e106 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e122.x, _e122.y), i32(_e122.z));
    diffuseA = _e128;
    let _e132 = unnamed.packed_indices[0i][0u];
    let _e138 = unnamed.packed_indices[0i][0u];
    let _e143 = frag_tex_coord0_1;
    let _e144 = nextFr;
    let _e148 = vec3<f32>(_e143.x, _e143.y, f32(_e144));
    let _e154 = textureSample(wired_bindless_image_arrays[(_e132 & 4095u)], wired_bindless_samplers[((_e138 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e148.x, _e148.y), i32(_e148.z));
    diffuseB = _e154;
    let _e155 = diffuseA;
    param = _e155.xyz;
    let _e157 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e157.x;
    diffuseA[1u] = _e157.y;
    diffuseA[2u] = _e157.z;
    let _e164 = diffuseB;
    param_1 = _e164.xyz;
    let _e166 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e166.x;
    diffuseB[1u] = _e166.y;
    diffuseB[2u] = _e166.z;
    let _e173 = diffuseA;
    let _e174 = diffuseB;
    let _e175 = blend;
    diffuse = mix(_e173, _e174, vec4(_e175));
    let _e181 = unnamed.packed_indices[0i][2u];
    let _e187 = unnamed.packed_indices[0i][2u];
    let _e192 = frag_tex_coord1_1;
    let _e193 = textureSample(wired_bindless_images[(_e181 & 4095u)], wired_bindless_samplers[((_e187 >> bitcast<u32>(12i)) & 255u)], _e192);
    t0_ = _e193;
    let _e194 = t0_;
    param_2 = _e194.xyz;
    let _e196 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e196.x;
    t0_[1u] = _e196.y;
    t0_[2u] = _e196.z;
    let _e206 = unnamed.packed_indices[0i][3u];
    let _e212 = unnamed.packed_indices[0i][3u];
    let _e217 = frag_tex_coord1_1;
    let _e218 = textureSample(wired_bindless_images[(_e206 & 4095u)], wired_bindless_samplers[((_e212 >> bitcast<u32>(12i)) & 255u)], _e217);
    t1_ = _e218;
    let _e219 = t1_;
    param_3 = _e219.xyz;
    let _e221 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e221.x;
    t1_[1u] = _e221.y;
    t1_[2u] = _e221.z;
    let _e231 = unnamed.packed_indices[1i][0u];
    let _e237 = unnamed.packed_indices[1i][0u];
    let _e242 = frag_tex_coord1_1;
    let _e243 = textureSample(wired_bindless_images[(_e231 & 4095u)], wired_bindless_samplers[((_e237 >> bitcast<u32>(12i)) & 255u)], _e242);
    t2_ = _e243;
    let _e244 = t2_;
    param_4 = _e244.xyz;
    let _e246 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e246.x;
    t2_[1u] = _e246.y;
    t2_[2u] = _e246.z;
    let _e256 = unnamed.packed_indices[1i][1u];
    let _e262 = unnamed.packed_indices[1i][1u];
    let _e267 = frag_tex_coord1_1;
    let _e268 = textureSample(wired_bindless_images[(_e256 & 4095u)], wired_bindless_samplers[((_e262 >> bitcast<u32>(12i)) & 255u)], _e267);
    t3_ = _e268;
    let _e269 = t3_;
    param_5 = _e269.xyz;
    let _e271 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e271.x;
    t3_[1u] = _e271.y;
    t3_[2u] = _e271.z;
    let _e278 = t0_;
    let _e281 = unnamed.q1StyleIntensities[0u];
    let _e283 = t1_;
    let _e286 = unnamed.q1StyleIntensities[1u];
    let _e289 = t2_;
    let _e292 = unnamed.q1StyleIntensities[2u];
    let _e295 = t3_;
    let _e298 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e278 * _e281) + (_e283 * _e286)) + (_e289 * _e292)) + (_e295 * _e298));
    let _e301 = diffuse;
    let _e302 = lm;
    out_color = (_e301 * _e302);
    let _e306 = unnamed._animPad[2u];
    if (_e306 > 0f) {
        let _e311 = unnamed.packed_indices[0i][0u];
        let _e317 = unnamed.packed_indices[0i][0u];
        let _e322 = frag_tex_coord0_1;
        let _e323 = nf;
        let _e324 = frame;
        let _e329 = vec3<f32>(_e322.x, _e322.y, (_e323 + f32(_e324)));
        let _e335 = textureSample(wired_bindless_image_arrays[(_e311 & 4095u)], wired_bindless_samplers[((_e317 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e329.x, _e329.y), i32(_e329.z));
        glowA = _e335;
        let _e339 = unnamed.packed_indices[0i][0u];
        let _e345 = unnamed.packed_indices[0i][0u];
        let _e350 = frag_tex_coord0_1;
        let _e351 = nf;
        let _e352 = nextFr;
        let _e357 = vec3<f32>(_e350.x, _e350.y, (_e351 + f32(_e352)));
        let _e363 = textureSample(wired_bindless_image_arrays[(_e339 & 4095u)], wired_bindless_samplers[((_e345 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e357.x, _e357.y), i32(_e357.z));
        glowB = _e363;
        let _e364 = glowA;
        param_6 = _e364.xyz;
        let _e366 = sRGBToLinear_u0028_vf3_u003b((&param_6));
        glowA[0u] = _e366.x;
        glowA[1u] = _e366.y;
        glowA[2u] = _e366.z;
        let _e373 = glowB;
        param_7 = _e373.xyz;
        let _e375 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        glowB[0u] = _e375.x;
        glowB[1u] = _e375.y;
        glowB[2u] = _e375.z;
        let _e382 = glowA;
        let _e383 = glowB;
        let _e384 = blend;
        let _e387 = out_color;
        out_color = (_e387 + mix(_e382, _e383, vec4(_e384)));
    }
    param_8 = 1f;
    let _e389 = out_color;
    param_9 = _e389;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_8), (&param_9));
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
