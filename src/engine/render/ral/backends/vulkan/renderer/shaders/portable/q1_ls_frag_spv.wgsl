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
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b(rgb: ptr<function, vec3<f32>>, boost: ptr<function, f32>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e36 = (*rgb);
    let _e37 = (*boost);
    boosted = (_e36 * _e37);
    let _e40 = boosted[0u];
    let _e42 = boosted[1u];
    let _e44 = boosted[2u];
    peak = max(_e40, max(_e42, _e44));
    let _e47 = peak;
    if (_e47 > 1f) {
        let _e49 = peak;
        let _e50 = boosted;
        boosted = (_e50 / vec3(_e49));
    }
    let _e53 = boosted;
    return _e53;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e36 = (*c);
    (*c) = max(_e36, vec3<f32>(0f, 0f, 0f));
    let _e38 = (*c);
    cutoff = (_e38 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e40 = (*c);
    lo = (_e40 / vec3(12.92f));
    let _e43 = (*c);
    hi = pow(((_e43 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e48 = hi;
    let _e49 = lo;
    let _e50 = cutoff;
    return mix(_e48, _e49, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e50));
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
    var param_6: vec3<f32>;
    var param_7: f32;
    var glow: vec4<f32>;
    var param_8: vec3<f32>;

    let _e53 = unnamed._animPad[0u];
    animBlend = _e53;
    let _e57 = unnamed.packed_indices[0i][0u];
    let _e63 = unnamed.packed_indices[0i][0u];
    let _e68 = frag_tex_coord0_1;
    let _e69 = textureSample(wired_bindless_images[(_e57 & 4095u)], wired_bindless_samplers[((_e63 >> bitcast<u32>(12i)) & 255u)], _e68);
    diffuseA = _e69;
    let _e73 = unnamed.packed_indices[0i][1u];
    let _e79 = unnamed.packed_indices[0i][1u];
    let _e84 = frag_tex_coord0_1;
    let _e85 = textureSample(wired_bindless_images[(_e73 & 4095u)], wired_bindless_samplers[((_e79 >> bitcast<u32>(12i)) & 255u)], _e84);
    diffuseB = _e85;
    let _e86 = diffuseA;
    param = _e86.xyz;
    let _e88 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e88.x;
    diffuseA[1u] = _e88.y;
    diffuseA[2u] = _e88.z;
    let _e95 = diffuseB;
    param_1 = _e95.xyz;
    let _e97 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e97.x;
    diffuseB[1u] = _e97.y;
    diffuseB[2u] = _e97.z;
    let _e104 = diffuseA;
    let _e105 = diffuseB;
    let _e106 = animBlend;
    diffuse = mix(_e104, _e105, vec4(_e106));
    let _e112 = unnamed.packed_indices[0i][2u];
    let _e118 = unnamed.packed_indices[0i][2u];
    let _e123 = frag_tex_coord1_1;
    let _e124 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    t0_ = _e124;
    let _e125 = t0_;
    param_2 = _e125.xyz;
    let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e127.x;
    t0_[1u] = _e127.y;
    t0_[2u] = _e127.z;
    let _e137 = unnamed.packed_indices[0i][3u];
    let _e143 = unnamed.packed_indices[0i][3u];
    let _e148 = frag_tex_coord1_1;
    let _e149 = textureSample(wired_bindless_images[(_e137 & 4095u)], wired_bindless_samplers[((_e143 >> bitcast<u32>(12i)) & 255u)], _e148);
    t1_ = _e149;
    let _e150 = t1_;
    param_3 = _e150.xyz;
    let _e152 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e152.x;
    t1_[1u] = _e152.y;
    t1_[2u] = _e152.z;
    let _e162 = unnamed.packed_indices[1i][0u];
    let _e168 = unnamed.packed_indices[1i][0u];
    let _e173 = frag_tex_coord1_1;
    let _e174 = textureSample(wired_bindless_images[(_e162 & 4095u)], wired_bindless_samplers[((_e168 >> bitcast<u32>(12i)) & 255u)], _e173);
    t2_ = _e174;
    let _e175 = t2_;
    param_4 = _e175.xyz;
    let _e177 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e177.x;
    t2_[1u] = _e177.y;
    t2_[2u] = _e177.z;
    let _e187 = unnamed.packed_indices[1i][1u];
    let _e193 = unnamed.packed_indices[1i][1u];
    let _e198 = frag_tex_coord1_1;
    let _e199 = textureSample(wired_bindless_images[(_e187 & 4095u)], wired_bindless_samplers[((_e193 >> bitcast<u32>(12i)) & 255u)], _e198);
    t3_ = _e199;
    let _e200 = t3_;
    param_5 = _e200.xyz;
    let _e202 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e202.x;
    t3_[1u] = _e202.y;
    t3_[2u] = _e202.z;
    let _e209 = t0_;
    let _e212 = unnamed.q1StyleIntensities[0u];
    let _e214 = t1_;
    let _e217 = unnamed.q1StyleIntensities[1u];
    let _e220 = t2_;
    let _e223 = unnamed.q1StyleIntensities[2u];
    let _e226 = t3_;
    let _e229 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e209 * _e212) + (_e214 * _e217)) + (_e220 * _e223)) + (_e226 * _e229));
    let _e232 = lm;
    param_6 = _e232.xyz;
    let _e236 = unnamed.worldLightParams[0u];
    param_7 = _e236;
    let _e237 = wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b((&param_6), (&param_7));
    lm[0u] = _e237.x;
    lm[1u] = _e237.y;
    lm[2u] = _e237.z;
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
        param_8 = _e267.xyz;
        let _e269 = sRGBToLinear_u0028_vf3_u003b((&param_8));
        let _e271 = glow[3u];
        let _e276 = out_color;
        out_color = (_e276 + vec4<f32>(_e269.x, _e269.y, _e269.z, _e271));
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
