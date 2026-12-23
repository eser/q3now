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
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e42 = (*sceneColor)[0u];
    let _e44 = (*sceneColor)[1u];
    let _e46 = (*sceneColor)[2u];
    let _e51 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e42, max(_e44, _e46)), 0f, 1f), 0f, 0f, clamp(_e51, 0f, 1f));
    return;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b(rgb: ptr<function, vec3<f32>>, boost: ptr<function, f32>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e43 = (*rgb);
    let _e44 = (*boost);
    boosted = (_e43 * _e44);
    let _e47 = boosted[0u];
    let _e49 = boosted[1u];
    let _e51 = boosted[2u];
    peak = max(_e47, max(_e49, _e51));
    let _e54 = peak;
    if (_e54 > 1f) {
        let _e56 = peak;
        let _e57 = boosted;
        boosted = (_e57 / vec3(_e56));
    }
    let _e60 = boosted;
    return _e60;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e43 = (*c);
    (*c) = max(_e43, vec3<f32>(0f, 0f, 0f));
    let _e45 = (*c);
    cutoff = (_e45 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e47 = (*c);
    lo = (_e47 / vec3(12.92f));
    let _e50 = (*c);
    hi = pow(((_e50 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e55 = hi;
    let _e56 = lo;
    let _e57 = cutoff;
    return mix(_e55, _e56, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e57));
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
    var param_9: f32;
    var param_10: vec4<f32>;

    let _e62 = unnamed._animPad[0u];
    animBlend = _e62;
    let _e66 = unnamed.packed_indices[0i][0u];
    let _e72 = unnamed.packed_indices[0i][0u];
    let _e77 = frag_tex_coord0_1;
    let _e78 = textureSample(wired_bindless_images[(_e66 & 4095u)], wired_bindless_samplers[((_e72 >> bitcast<u32>(12i)) & 255u)], _e77);
    diffuseA = _e78;
    let _e82 = unnamed.packed_indices[0i][1u];
    let _e88 = unnamed.packed_indices[0i][1u];
    let _e93 = frag_tex_coord0_1;
    let _e94 = textureSample(wired_bindless_images[(_e82 & 4095u)], wired_bindless_samplers[((_e88 >> bitcast<u32>(12i)) & 255u)], _e93);
    diffuseB = _e94;
    let _e95 = diffuseA;
    param = _e95.xyz;
    let _e97 = sRGBToLinear_u0028_vf3_u003b((&param));
    diffuseA[0u] = _e97.x;
    diffuseA[1u] = _e97.y;
    diffuseA[2u] = _e97.z;
    let _e104 = diffuseB;
    param_1 = _e104.xyz;
    let _e106 = sRGBToLinear_u0028_vf3_u003b((&param_1));
    diffuseB[0u] = _e106.x;
    diffuseB[1u] = _e106.y;
    diffuseB[2u] = _e106.z;
    let _e113 = diffuseA;
    let _e114 = diffuseB;
    let _e115 = animBlend;
    diffuse = mix(_e113, _e114, vec4(_e115));
    let _e121 = unnamed.packed_indices[0i][2u];
    let _e127 = unnamed.packed_indices[0i][2u];
    let _e132 = frag_tex_coord1_1;
    let _e133 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    t0_ = _e133;
    let _e134 = t0_;
    param_2 = _e134.xyz;
    let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    t0_[0u] = _e136.x;
    t0_[1u] = _e136.y;
    t0_[2u] = _e136.z;
    let _e146 = unnamed.packed_indices[0i][3u];
    let _e152 = unnamed.packed_indices[0i][3u];
    let _e157 = frag_tex_coord1_1;
    let _e158 = textureSample(wired_bindless_images[(_e146 & 4095u)], wired_bindless_samplers[((_e152 >> bitcast<u32>(12i)) & 255u)], _e157);
    t1_ = _e158;
    let _e159 = t1_;
    param_3 = _e159.xyz;
    let _e161 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    t1_[0u] = _e161.x;
    t1_[1u] = _e161.y;
    t1_[2u] = _e161.z;
    let _e171 = unnamed.packed_indices[1i][0u];
    let _e177 = unnamed.packed_indices[1i][0u];
    let _e182 = frag_tex_coord1_1;
    let _e183 = textureSample(wired_bindless_images[(_e171 & 4095u)], wired_bindless_samplers[((_e177 >> bitcast<u32>(12i)) & 255u)], _e182);
    t2_ = _e183;
    let _e184 = t2_;
    param_4 = _e184.xyz;
    let _e186 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    t2_[0u] = _e186.x;
    t2_[1u] = _e186.y;
    t2_[2u] = _e186.z;
    let _e196 = unnamed.packed_indices[1i][1u];
    let _e202 = unnamed.packed_indices[1i][1u];
    let _e207 = frag_tex_coord1_1;
    let _e208 = textureSample(wired_bindless_images[(_e196 & 4095u)], wired_bindless_samplers[((_e202 >> bitcast<u32>(12i)) & 255u)], _e207);
    t3_ = _e208;
    let _e209 = t3_;
    param_5 = _e209.xyz;
    let _e211 = sRGBToLinear_u0028_vf3_u003b((&param_5));
    t3_[0u] = _e211.x;
    t3_[1u] = _e211.y;
    t3_[2u] = _e211.z;
    let _e218 = t0_;
    let _e221 = unnamed.q1StyleIntensities[0u];
    let _e223 = t1_;
    let _e226 = unnamed.q1StyleIntensities[1u];
    let _e229 = t2_;
    let _e232 = unnamed.q1StyleIntensities[2u];
    let _e235 = t3_;
    let _e238 = unnamed.q1StyleIntensities[3u];
    lm = ((((_e218 * _e221) + (_e223 * _e226)) + (_e229 * _e232)) + (_e235 * _e238));
    let _e241 = lm;
    param_6 = _e241.xyz;
    let _e245 = unnamed.worldLightParams[0u];
    param_7 = _e245;
    let _e246 = wired_boost_legacy_lightmap_u0028_vf3_u003b_f1_u003b((&param_6), (&param_7));
    lm[0u] = _e246.x;
    lm[1u] = _e246.y;
    lm[2u] = _e246.z;
    let _e253 = diffuse;
    let _e254 = lm;
    out_color = (_e253 * _e254);
    let _e258 = unnamed._animPad[2u];
    if (_e258 > 0f) {
        let _e263 = unnamed.packed_indices[2i][0u];
        let _e269 = unnamed.packed_indices[2i][0u];
        let _e274 = frag_tex_coord0_1;
        let _e275 = textureSample(wired_bindless_images[(_e263 & 4095u)], wired_bindless_samplers[((_e269 >> bitcast<u32>(12i)) & 255u)], _e274);
        glow = _e275;
        let _e276 = glow;
        param_8 = _e276.xyz;
        let _e278 = sRGBToLinear_u0028_vf3_u003b((&param_8));
        let _e280 = glow[3u];
        let _e285 = out_color;
        out_color = (_e285 + vec4<f32>(_e278.x, _e278.y, _e278.z, _e280));
    }
    param_9 = 1f;
    let _e287 = out_color;
    param_10 = _e287;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_9), (&param_10));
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
