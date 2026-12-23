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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e37 = (*c);
    (*c) = max(_e37, vec3<f32>(0f, 0f, 0f));
    let _e39 = (*c);
    cutoff = (_e39 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e41 = (*c);
    lo = (_e41 / vec3(12.92f));
    let _e44 = (*c);
    hi = pow(((_e44 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e49 = hi;
    let _e50 = lo;
    let _e51 = cutoff;
    return mix(_e49, _e50, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e51));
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

    let _e61 = unnamed._animPad[3u];
    switched = (_e61 > 0f);
    let _e65 = unnamed._animPad[0u];
    let _e66 = switched;
    t = (_e65 / select(100f, 200f, _e66));
    let _e71 = unnamed._animPad[1u];
    nf = max(1f, _e71);
    let _e73 = t;
    let _e74 = nf;
    animPos = (_e73 - (floor((_e73 / _e74)) * _e74));
    let _e79 = animPos;
    frame = i32(_e79);
    let _e81 = frame;
    let _e83 = (f32(_e81) + 1f);
    let _e84 = nf;
    nextFr = i32((_e83 - (floor((_e83 / _e84)) * _e84)));
    let _e90 = switched;
    if _e90 {
        local = 0f;
    } else {
        let _e91 = animPos;
        local = fract(_e91);
    }
    let _e93 = local;
    blend = _e93;
    let _e97 = unnamed.packed_indices[0i][0u];
    let _e103 = unnamed.packed_indices[0i][0u];
    let _e108 = frag_tex_coord0_1;
    let _e109 = frame;
    let _e113 = vec3<f32>(_e108.x, _e108.y, f32(_e109));
    let _e119 = textureSample(wired_bindless_image_arrays[(_e97 & 4095u)], wired_bindless_samplers[((_e103 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e113.x, _e113.y), i32(_e113.z));
    diffuseA = _e119;
    let _e123 = unnamed.packed_indices[0i][0u];
    let _e129 = unnamed.packed_indices[0i][0u];
    let _e134 = frag_tex_coord0_1;
    let _e135 = nextFr;
    let _e139 = vec3<f32>(_e134.x, _e134.y, f32(_e135));
    let _e145 = textureSample(wired_bindless_image_arrays[(_e123 & 4095u)], wired_bindless_samplers[((_e129 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e139.x, _e139.y), i32(_e139.z));
    diffuseB = _e145;
    let _e146 = diffuseA;
    param = _e146.xyz;
    let _e148 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e148.x;
    diffuseA[1u] = _e148.y;
    diffuseA[2u] = _e148.z;
    let _e155 = diffuseB;
    param_1 = _e155.xyz;
    let _e157 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e157.x;
    diffuseB[1u] = _e157.y;
    diffuseB[2u] = _e157.z;
    let _e164 = diffuseA;
    let _e165 = diffuseB;
    let _e166 = blend;
    diffuse = mix(_e164, _e165, vec4(_e166));
    let _e172 = unnamed.packed_indices[0i][2u];
    let _e178 = unnamed.packed_indices[0i][2u];
    let _e183 = frag_tex_coord1_1;
    let _e184 = textureSample(wired_bindless_images[(_e172 & 4095u)], wired_bindless_samplers[((_e178 >> bitcast<u32>(12i)) & 255u)], _e183);
    t0_ = _e184;
    let _e185 = t0_;
    param_2 = _e185.xyz;
    let _e187 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e187.x;
    t0_[1u] = _e187.y;
    t0_[2u] = _e187.z;
    let _e197 = unnamed.packed_indices[0i][3u];
    let _e203 = unnamed.packed_indices[0i][3u];
    let _e208 = frag_tex_coord1_1;
    let _e209 = textureSample(wired_bindless_images[(_e197 & 4095u)], wired_bindless_samplers[((_e203 >> bitcast<u32>(12i)) & 255u)], _e208);
    t1_ = _e209;
    let _e210 = t1_;
    param_3 = _e210.xyz;
    let _e212 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e212.x;
    t1_[1u] = _e212.y;
    t1_[2u] = _e212.z;
    let _e222 = unnamed.packed_indices[1i][0u];
    let _e228 = unnamed.packed_indices[1i][0u];
    let _e233 = frag_tex_coord1_1;
    let _e234 = textureSample(wired_bindless_images[(_e222 & 4095u)], wired_bindless_samplers[((_e228 >> bitcast<u32>(12i)) & 255u)], _e233);
    t2_ = _e234;
    let _e235 = t2_;
    param_4 = _e235.xyz;
    let _e237 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e237.x;
    t2_[1u] = _e237.y;
    t2_[2u] = _e237.z;
    let _e247 = unnamed.packed_indices[1i][1u];
    let _e253 = unnamed.packed_indices[1i][1u];
    let _e258 = frag_tex_coord1_1;
    let _e259 = textureSample(wired_bindless_images[(_e247 & 4095u)], wired_bindless_samplers[((_e253 >> bitcast<u32>(12i)) & 255u)], _e258);
    t3_ = _e259;
    let _e260 = t3_;
    param_5 = _e260.xyz;
    let _e262 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e262.x;
    t3_[1u] = _e262.y;
    t3_[2u] = _e262.z;
    let _e269 = t0_;
    let _e272 = unnamed.q1StyleIntensities[0u];
    let _e274 = t1_;
    let _e277 = unnamed.q1StyleIntensities[1u];
    let _e280 = t2_;
    let _e283 = unnamed.q1StyleIntensities[2u];
    let _e286 = t3_;
    let _e289 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e269 * _e272) + (_e274 * _e277)) + (_e280 * _e283)) + (_e286 * _e289));
    let _e292 = diffuse;
    let _e293 = lm;
    out_color = (_e292 * _e293);
    let _e297 = unnamed._animPad[2u];
    if (_e297 > 0f) {
        let _e302 = unnamed.packed_indices[0i][0u];
        let _e308 = unnamed.packed_indices[0i][0u];
        let _e313 = frag_tex_coord0_1;
        let _e314 = nf;
        let _e315 = frame;
        let _e320 = vec3<f32>(_e313.x, _e313.y, (_e314 + f32(_e315)));
        let _e326 = textureSample(wired_bindless_image_arrays[(_e302 & 4095u)], wired_bindless_samplers[((_e308 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e320.x, _e320.y), i32(_e320.z));
        glowA = _e326;
        let _e330 = unnamed.packed_indices[0i][0u];
        let _e336 = unnamed.packed_indices[0i][0u];
        let _e341 = frag_tex_coord0_1;
        let _e342 = nf;
        let _e343 = nextFr;
        let _e348 = vec3<f32>(_e341.x, _e341.y, (_e342 + f32(_e343)));
        let _e354 = textureSample(wired_bindless_image_arrays[(_e330 & 4095u)], wired_bindless_samplers[((_e336 >> bitcast<u32>(12i)) & 255u)], vec2<f32>(_e348.x, _e348.y), i32(_e348.z));
        glowB = _e354;
        let _e355 = glowA;
        param_6 = _e355.xyz;
        let _e357 = sRGBToLinear_u0028_vf3_u003b((&param_6));
        glowA[0u] = _e357.x;
        glowA[1u] = _e357.y;
        glowA[2u] = _e357.z;
        let _e364 = glowB;
        param_7 = _e364.xyz;
        let _e366 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        glowB[0u] = _e366.x;
        glowB[1u] = _e366.y;
        glowB[2u] = _e366.z;
        let _e373 = glowA;
        let _e374 = glowB;
        let _e375 = blend;
        let _e378 = out_color;
        out_color = (_e378 + mix(_e373, _e374, vec4(_e375)));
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
