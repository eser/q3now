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

fn wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b(rgb: ptr<function, vec3<f32>>, boost: ptr<function, f32>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e38 = (*rgb);
    let _e39 = (*boost);
    boosted = (_e38 * _e39);
    let _e42 = boosted[0u];
    let _e44 = boosted[1u];
    let _e46 = boosted[2u];
    peak = max(_e42, max(_e44, _e46));
    let _e49 = peak;
    if (_e49 > 1f) {
        let _e51 = peak;
        let _e52 = boosted;
        boosted = (_e52 / vec3(_e51));
    }
    let _e55 = boosted;
    return _e55;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e38 = (*c);
    (*c) = max(_e38, vec3<f32>(0f, 0f, 0f));
    let _e40 = (*c);
    cutoff = (_e40 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e42 = (*c);
    lo = (_e42 / vec3(12.92f));
    let _e45 = (*c);
    hi = pow(((_e45 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e50 = hi;
    let _e51 = lo;
    let _e52 = cutoff;
    return mix(_e50, _e51, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e52));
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

    let _e64 = unnamed._animPad[3u];
    switched = (_e64 > 0f);
    let _e68 = unnamed._animPad[0u];
    let _e69 = switched;
    t = (_e68 / select(100f, 200f, _e69));
    let _e74 = unnamed._animPad[1u];
    nf = max(1f, _e74);
    let _e76 = t;
    let _e77 = nf;
    animPos = (_e76 - (floor((_e76 / _e77)) * _e77));
    let _e82 = animPos;
    frame = i32(_e82);
    let _e84 = frame;
    let _e86 = (f32(_e84) + 1f);
    let _e87 = nf;
    nextFr = i32((_e86 - (floor((_e86 / _e87)) * _e87)));
    let _e93 = switched;
    if _e93 {
        local = 0f;
    } else {
        let _e94 = animPos;
        local = fract(_e94);
    }
    let _e96 = local;
    blend = _e96;
    let _e100 = unnamed.packed_indices[0i][0u];
    let _e106 = unnamed.packed_indices[0i][0u];
    let _e111 = frag_tex_coord0_1;
    let _e112 = frame;
    let _e116 = vec3<f32>(_e111.x, _e111.y, f32(_e112));
    let _e122 = textureSample(wired_bindless_image_arrays[(_e100 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e116.x, _e116.y), i32(_e116.z));
    diffuseA = _e122;
    let _e126 = unnamed.packed_indices[0i][0u];
    let _e132 = unnamed.packed_indices[0i][0u];
    let _e137 = frag_tex_coord0_1;
    let _e138 = nextFr;
    let _e142 = vec3<f32>(_e137.x, _e137.y, f32(_e138));
    let _e148 = textureSample(wired_bindless_image_arrays[(_e126 & 4095u)], wired_bindless_samplers[((_e132 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e142.x, _e142.y), i32(_e142.z));
    diffuseB = _e148;
    let _e149 = diffuseA;
    param = _e149.xyz;
    let _e151 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e151.x;
    diffuseA[1u] = _e151.y;
    diffuseA[2u] = _e151.z;
    let _e158 = diffuseB;
    param_1 = _e158.xyz;
    let _e160 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e160.x;
    diffuseB[1u] = _e160.y;
    diffuseB[2u] = _e160.z;
    let _e167 = diffuseA;
    let _e168 = diffuseB;
    let _e169 = blend;
    diffuse = mix(_e167, _e168, vec4(_e169));
    let _e175 = unnamed.packed_indices[0i][2u];
    let _e181 = unnamed.packed_indices[0i][2u];
    let _e186 = frag_tex_coord1_1;
    let _e187 = textureSample(wired_bindless_images[(_e175 & 4095u)], wired_bindless_samplers[((_e181 >> bitcast<u32>(12i)) & 255u)], _e186);
    t0_ = _e187;
    let _e188 = t0_;
    param_2 = _e188.xyz;
    let _e190 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e190.x;
    t0_[1u] = _e190.y;
    t0_[2u] = _e190.z;
    let _e200 = unnamed.packed_indices[0i][3u];
    let _e206 = unnamed.packed_indices[0i][3u];
    let _e211 = frag_tex_coord1_1;
    let _e212 = textureSample(wired_bindless_images[(_e200 & 4095u)], wired_bindless_samplers[((_e206 >> bitcast<u32>(12i)) & 255u)], _e211);
    t1_ = _e212;
    let _e213 = t1_;
    param_3 = _e213.xyz;
    let _e215 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e215.x;
    t1_[1u] = _e215.y;
    t1_[2u] = _e215.z;
    let _e225 = unnamed.packed_indices[1i][0u];
    let _e231 = unnamed.packed_indices[1i][0u];
    let _e236 = frag_tex_coord1_1;
    let _e237 = textureSample(wired_bindless_images[(_e225 & 4095u)], wired_bindless_samplers[((_e231 >> bitcast<u32>(12i)) & 255u)], _e236);
    t2_ = _e237;
    let _e238 = t2_;
    param_4 = _e238.xyz;
    let _e240 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e240.x;
    t2_[1u] = _e240.y;
    t2_[2u] = _e240.z;
    let _e250 = unnamed.packed_indices[1i][1u];
    let _e256 = unnamed.packed_indices[1i][1u];
    let _e261 = frag_tex_coord1_1;
    let _e262 = textureSample(wired_bindless_images[(_e250 & 4095u)], wired_bindless_samplers[((_e256 >> bitcast<u32>(12i)) & 255u)], _e261);
    t3_ = _e262;
    let _e263 = t3_;
    param_5 = _e263.xyz;
    let _e265 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e265.x;
    t3_[1u] = _e265.y;
    t3_[2u] = _e265.z;
    let _e272 = t0_;
    let _e275 = unnamed.q1StyleIntensities[0u];
    let _e277 = t1_;
    let _e280 = unnamed.q1StyleIntensities[1u];
    let _e283 = t2_;
    let _e286 = unnamed.q1StyleIntensities[2u];
    let _e289 = t3_;
    let _e292 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e272 * _e275) + (_e277 * _e280)) + (_e283 * _e286)) + (_e289 * _e292));
    let _e295 = lm;
    param_6 = _e295.xyz;
    let _e299 = unnamed.worldLightParams[0u];
    param_7 = _e299;
    let _e300 = wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b((&param_6), (&param_7));
    lm[0u] = _e300.x;
    lm[1u] = _e300.y;
    lm[2u] = _e300.z;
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
        param_8 = _e370.xyz;
        let _e372 = sRGBToLinear_u0028_vf3_u003b((&param_8));
        glowA[0u] = _e372.x;
        glowA[1u] = _e372.y;
        glowA[2u] = _e372.z;
        let _e379 = glowB;
        param_9 = _e379.xyz;
        let _e381 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        glowB[0u] = _e381.x;
        glowB[1u] = _e381.y;
        glowB[2u] = _e381.z;
        let _e388 = glowA;
        let _e389 = glowB;
        let _e390 = blend;
        let _e393 = out_color;
        out_color = (_e393 + mix(_e388, _e389, vec4(_e390)));
    }
    return;
}

@fragment
fn main(@location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e5 = out_color;
    return _e5;
}
