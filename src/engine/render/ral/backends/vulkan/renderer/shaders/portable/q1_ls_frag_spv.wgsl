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
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e35 = (*c);
    (*c) = max(_e35, vec3<f32>(0f, 0f, 0f));
    let _e37 = (*c);
    cutoff = (_e37 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e39 = (*c);
    lo = (_e39 / vec3(12.92f));
    let _e42 = (*c);
    hi = pow(((_e42 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e47 = hi;
    let _e48 = lo;
    let _e49 = cutoff;
    return mix(_e47, _e48, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e49));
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

    let _e50 = unnamed._animPad[0u];
    animBlend = _e50;
    let _e54 = unnamed.packed_indices[0i][0u];
    let _e60 = unnamed.packed_indices[0i][0u];
    let _e65 = frag_tex_coord0_1;
    let _e66 = textureSample(wired_bindless_images[(_e54 & 4095u)], wired_bindless_samplers[((_e60 >> bitcast<u32>(12i)) & 255u)], _e65);
    diffuseA = _e66;
    let _e70 = unnamed.packed_indices[0i][1u];
    let _e76 = unnamed.packed_indices[0i][1u];
    let _e81 = frag_tex_coord0_1;
    let _e82 = textureSample(wired_bindless_images[(_e70 & 4095u)], wired_bindless_samplers[((_e76 >> bitcast<u32>(12i)) & 255u)], _e81);
    diffuseB = _e82;
    let _e83 = diffuseA;
    param = _e83.xyz;
    let _e85 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e85.x;
    diffuseA[1u] = _e85.y;
    diffuseA[2u] = _e85.z;
    let _e92 = diffuseB;
    param_1 = _e92.xyz;
    let _e94 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e94.x;
    diffuseB[1u] = _e94.y;
    diffuseB[2u] = _e94.z;
    let _e101 = diffuseA;
    let _e102 = diffuseB;
    let _e103 = animBlend;
    diffuse = mix(_e101, _e102, vec4(_e103));
    let _e109 = unnamed.packed_indices[0i][2u];
    let _e115 = unnamed.packed_indices[0i][2u];
    let _e120 = frag_tex_coord1_1;
    let _e121 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    t0_ = _e121;
    let _e122 = t0_;
    param_2 = _e122.xyz;
    let _e124 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e124.x;
    t0_[1u] = _e124.y;
    t0_[2u] = _e124.z;
    let _e134 = unnamed.packed_indices[0i][3u];
    let _e140 = unnamed.packed_indices[0i][3u];
    let _e145 = frag_tex_coord1_1;
    let _e146 = textureSample(wired_bindless_images[(_e134 & 4095u)], wired_bindless_samplers[((_e140 >> bitcast<u32>(12i)) & 255u)], _e145);
    t1_ = _e146;
    let _e147 = t1_;
    param_3 = _e147.xyz;
    let _e149 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e149.x;
    t1_[1u] = _e149.y;
    t1_[2u] = _e149.z;
    let _e159 = unnamed.packed_indices[1i][0u];
    let _e165 = unnamed.packed_indices[1i][0u];
    let _e170 = frag_tex_coord1_1;
    let _e171 = textureSample(wired_bindless_images[(_e159 & 4095u)], wired_bindless_samplers[((_e165 >> bitcast<u32>(12i)) & 255u)], _e170);
    t2_ = _e171;
    let _e172 = t2_;
    param_4 = _e172.xyz;
    let _e174 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e174.x;
    t2_[1u] = _e174.y;
    t2_[2u] = _e174.z;
    let _e184 = unnamed.packed_indices[1i][1u];
    let _e190 = unnamed.packed_indices[1i][1u];
    let _e195 = frag_tex_coord1_1;
    let _e196 = textureSample(wired_bindless_images[(_e184 & 4095u)], wired_bindless_samplers[((_e190 >> bitcast<u32>(12i)) & 255u)], _e195);
    t3_ = _e196;
    let _e197 = t3_;
    param_5 = _e197.xyz;
    let _e199 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e199.x;
    t3_[1u] = _e199.y;
    t3_[2u] = _e199.z;
    let _e206 = t0_;
    let _e209 = unnamed.q1StyleIntensities[0u];
    let _e211 = t1_;
    let _e214 = unnamed.q1StyleIntensities[1u];
    let _e217 = t2_;
    let _e220 = unnamed.q1StyleIntensities[2u];
    let _e223 = t3_;
    let _e226 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e206 * _e209) + (_e211 * _e214)) + (_e217 * _e220)) + (_e223 * _e226));
    let _e229 = diffuse;
    let _e230 = lm;
    out_color = (_e229 * _e230);
    let _e234 = unnamed._animPad[2u];
    if (_e234 > 0f) {
        let _e239 = unnamed.packed_indices[2i][0u];
        let _e245 = unnamed.packed_indices[2i][0u];
        let _e250 = frag_tex_coord0_1;
        let _e251 = textureSample(wired_bindless_images[(_e239 & 4095u)], wired_bindless_samplers[((_e245 >> bitcast<u32>(12i)) & 255u)], _e250);
        glow = _e251;
        let _e252 = glow;
        param_6 = _e252.xyz;
        let _e254 = sRGBToLinear_u0028_vf3_u003b((&param_6));
        let _e256 = glow[3u];
        let _e261 = out_color;
        out_color = (_e261 + vec4<f32>(_e254.x, _e254.y, _e254.z, _e256));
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
