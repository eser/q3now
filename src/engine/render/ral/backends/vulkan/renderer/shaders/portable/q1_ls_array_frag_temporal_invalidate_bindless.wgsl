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
    let _e44 = (*sceneColor)[0u];
    let _e46 = (*sceneColor)[1u];
    let _e48 = (*sceneColor)[2u];
    let _e53 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e44, max(_e46, _e48)), 0f, 1f), 0f, 0f, clamp(_e53, 0f, 1f));
    return;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b(rgb: ptr<function, vec3<f32>>, boost: ptr<function, f32>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e45 = (*rgb);
    let _e46 = (*boost);
    boosted = (_e45 * _e46);
    let _e49 = boosted[0u];
    let _e51 = boosted[1u];
    let _e53 = boosted[2u];
    peak = max(_e49, max(_e51, _e53));
    let _e56 = peak;
    if (_e56 > 1f) {
        let _e58 = peak;
        let _e59 = boosted;
        boosted = (_e59 / vec3(_e58));
    }
    let _e62 = boosted;
    return _e62;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e45 = (*c);
    (*c) = max(_e45, vec3<f32>(0f, 0f, 0f));
    let _e47 = (*c);
    cutoff = (_e47 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e49 = (*c);
    lo = (_e49 / vec3(12.92f));
    let _e52 = (*c);
    hi = pow(((_e52 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e57 = hi;
    let _e58 = lo;
    let _e59 = cutoff;
    return mix(_e57, _e58, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e59));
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
    var param_6: vec3<f32>;
    var param_7: f32;
    var glowA: vec4<f32>;
    var glowB: vec4<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: vec4<f32>;

    let _e73 = unnamed._animPad[3u];
    switched = (_e73 > 0f);
    let _e77 = unnamed._animPad[0u];
    let _e78 = switched;
    t = (_e77 / select(100f, 200f, _e78));
    let _e83 = unnamed._animPad[1u];
    nf = max(1f, _e83);
    let _e85 = t;
    let _e86 = nf;
    animPos = (_e85 - (floor((_e85 / _e86)) * _e86));
    let _e91 = animPos;
    frame = i32(_e91);
    let _e93 = frame;
    let _e95 = (f32(_e93) + 1f);
    let _e96 = nf;
    nextFr = i32((_e95 - (floor((_e95 / _e96)) * _e96)));
    let _e102 = switched;
    if _e102 {
        local = 0f;
    } else {
        let _e103 = animPos;
        local = fract(_e103);
    }
    let _e105 = local;
    blend = _e105;
    let _e109 = unnamed.packed_indices[0i][0u];
    let _e115 = unnamed.packed_indices[0i][0u];
    let _e120 = frag_tex_coord0_1;
    let _e121 = frame;
    let _e125 = vec3<f32>(_e120.x, _e120.y, f32(_e121));
    let _e131 = textureSample(wired_bindless_image_arrays[(_e109 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e125.x, _e125.y), i32(_e125.z));
    diffuseA = _e131;
    let _e135 = unnamed.packed_indices[0i][0u];
    let _e141 = unnamed.packed_indices[0i][0u];
    let _e146 = frag_tex_coord0_1;
    let _e147 = nextFr;
    let _e151 = vec3<f32>(_e146.x, _e146.y, f32(_e147));
    let _e157 = textureSample(wired_bindless_image_arrays[(_e135 & 4095u)], wired_bindless_samplers[((_e141 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e151.x, _e151.y), i32(_e151.z));
    diffuseB = _e157;
    let _e158 = diffuseA;
    param = _e158.xyz;
    let _e160 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e160.x;
    diffuseA[1u] = _e160.y;
    diffuseA[2u] = _e160.z;
    let _e167 = diffuseB;
    param_1 = _e167.xyz;
    let _e169 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e169.x;
    diffuseB[1u] = _e169.y;
    diffuseB[2u] = _e169.z;
    let _e176 = diffuseA;
    let _e177 = diffuseB;
    let _e178 = blend;
    diffuse = mix(_e176, _e177, vec4(_e178));
    let _e184 = unnamed.packed_indices[0i][2u];
    let _e190 = unnamed.packed_indices[0i][2u];
    let _e195 = frag_tex_coord1_1;
    let _e196 = textureSample(wired_bindless_images[(_e184 & 4095u)], wired_bindless_samplers[((_e190 >> bitcast<u32>(12i)) & 255u)], _e195);
    t0_ = _e196;
    let _e197 = t0_;
    param_2 = _e197.xyz;
    let _e199 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e199.x;
    t0_[1u] = _e199.y;
    t0_[2u] = _e199.z;
    let _e209 = unnamed.packed_indices[0i][3u];
    let _e215 = unnamed.packed_indices[0i][3u];
    let _e220 = frag_tex_coord1_1;
    let _e221 = textureSample(wired_bindless_images[(_e209 & 4095u)], wired_bindless_samplers[((_e215 >> bitcast<u32>(12i)) & 255u)], _e220);
    t1_ = _e221;
    let _e222 = t1_;
    param_3 = _e222.xyz;
    let _e224 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e224.x;
    t1_[1u] = _e224.y;
    t1_[2u] = _e224.z;
    let _e234 = unnamed.packed_indices[1i][0u];
    let _e240 = unnamed.packed_indices[1i][0u];
    let _e245 = frag_tex_coord1_1;
    let _e246 = textureSample(wired_bindless_images[(_e234 & 4095u)], wired_bindless_samplers[((_e240 >> bitcast<u32>(12i)) & 255u)], _e245);
    t2_ = _e246;
    let _e247 = t2_;
    param_4 = _e247.xyz;
    let _e249 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e249.x;
    t2_[1u] = _e249.y;
    t2_[2u] = _e249.z;
    let _e259 = unnamed.packed_indices[1i][1u];
    let _e265 = unnamed.packed_indices[1i][1u];
    let _e270 = frag_tex_coord1_1;
    let _e271 = textureSample(wired_bindless_images[(_e259 & 4095u)], wired_bindless_samplers[((_e265 >> bitcast<u32>(12i)) & 255u)], _e270);
    t3_ = _e271;
    let _e272 = t3_;
    param_5 = _e272.xyz;
    let _e274 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e274.x;
    t3_[1u] = _e274.y;
    t3_[2u] = _e274.z;
    let _e281 = t0_;
    let _e284 = unnamed.q1StyleIntensities[0u];
    let _e286 = t1_;
    let _e289 = unnamed.q1StyleIntensities[1u];
    let _e292 = t2_;
    let _e295 = unnamed.q1StyleIntensities[2u];
    let _e298 = t3_;
    let _e301 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e281 * _e284) + (_e286 * _e289)) + (_e292 * _e295)) + (_e298 * _e301));
    let _e304 = lm;
    param_6 = _e304.xyz;
    let _e308 = unnamed.worldLightParams[0u];
    param_7 = _e308;
    let _e309 = wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b((&param_6), (&param_7));
    lm[0u] = _e309.x;
    lm[1u] = _e309.y;
    lm[2u] = _e309.z;
    let _e316 = diffuse;
    let _e317 = lm;
    out_color = (_e316 * _e317);
    let _e321 = unnamed._animPad[2u];
    if (_e321 > 0f) {
        let _e326 = unnamed.packed_indices[0i][0u];
        let _e332 = unnamed.packed_indices[0i][0u];
        let _e337 = frag_tex_coord0_1;
        let _e338 = nf;
        let _e339 = frame;
        let _e344 = vec3<f32>(_e337.x, _e337.y, (_e338 + f32(_e339)));
        let _e350 = textureSample(wired_bindless_image_arrays[(_e326 & 4095u)], wired_bindless_samplers[((_e332 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e344.x, _e344.y), i32(_e344.z));
        glowA = _e350;
        let _e354 = unnamed.packed_indices[0i][0u];
        let _e360 = unnamed.packed_indices[0i][0u];
        let _e365 = frag_tex_coord0_1;
        let _e366 = nf;
        let _e367 = nextFr;
        let _e372 = vec3<f32>(_e365.x, _e365.y, (_e366 + f32(_e367)));
        let _e378 = textureSample(wired_bindless_image_arrays[(_e354 & 4095u)], wired_bindless_samplers[((_e360 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e372.x, _e372.y), i32(_e372.z));
        glowB = _e378;
        let _e379 = glowA;
        param_8 = _e379.xyz;
        let _e381 = sRGBToLinear_u0028_vf3_u003b((&param_8));
        glowA[0u] = _e381.x;
        glowA[1u] = _e381.y;
        glowA[2u] = _e381.z;
        let _e388 = glowB;
        param_9 = _e388.xyz;
        let _e390 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        glowB[0u] = _e390.x;
        glowB[1u] = _e390.y;
        glowB[2u] = _e390.z;
        let _e397 = glowA;
        let _e398 = glowB;
        let _e399 = blend;
        let _e402 = out_color;
        out_color = (_e402 + mix(_e397, _e398, vec4(_e399)));
    }
    param_10 = 1f;
    let _e404 = out_color;
    param_11 = _e404;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_10), (&param_11));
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
