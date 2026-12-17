enable wgpu_binding_array;

struct MsdfUBO {
    mvp: mat4x4<f32>,
    outlineWidth: f32,
    glowWidth: f32,
    shadowOffset: vec2<f32>,
    outlineColor: vec4<f32>,
    glowColor: vec4<f32>,
    shadowColor: vec4<f32>,
    bindless_packed_slot: u32,
}

@id(0) override msdf_distance_range: f32 = 8f;

var<private> frag_color0_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(3) @binding(0)
var<uniform> pc: MsdfUBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn median_u0028_f1_u003b_f1_u003b_f1_u003b(r: ptr<function, f32>, g: ptr<function, f32>, b: ptr<function, f32>) -> f32 {
    let _e40 = (*r);
    let _e41 = (*g);
    let _e43 = (*r);
    let _e44 = (*g);
    let _e46 = (*b);
    return max(min(_e40, _e41), min(max(_e43, _e44), _e46));
}

fn wired_ui_coverage_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> f32 {
    var d: f32;

    let _e40 = (*rgb)[0u];
    let _e42 = (*rgb)[1u];
    let _e45 = (*rgb)[0u];
    let _e47 = (*rgb)[1u];
    let _e50 = (*rgb)[2u];
    d = (max(min(_e40, _e42), min(max(_e45, _e47), _e50)) - 0.5f);
    let _e54 = d;
    let _e55 = d;
    let _e56 = fwidth(_e55);
    return clamp(((_e54 / max(_e56, 0.0009765625f)) + 0.5f), 0f, 1f);
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e41 = (*c);
    (*c) = max(_e41, vec3<f32>(0f, 0f, 0f));
    let _e43 = (*c);
    cutoff = (_e43 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e45 = (*c);
    lo = (_e45 / vec3(12.92f));
    let _e48 = (*c);
    hi = pow(((_e48 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e53 = hi;
    let _e54 = lo;
    let _e55 = cutoff;
    return mix(_e53, _e54, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e55));
}

fn main_1() {
    var fillColor: vec3<f32>;
    var param: vec3<f32>;
    var msd: vec3<f32>;
    var coverage: f32;
    var param_1: vec3<f32>;
    var sd: f32;
    var param_2: f32;
    var param_3: f32;
    var param_4: f32;
    var atlasSize: vec2<f32>;
    var unitRange: vec2<f32>;
    var screenTexSize: vec2<f32>;
    var screenPxRange: f32;
    var outlineDist: f32;
    var glowDist: f32;
    var fillAlpha: f32;
    var outlineAlpha: f32;
    var glowAlpha: f32;
    var shadowUV: vec2<f32>;
    var shadowMsd: vec3<f32>;
    var shadowSd: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var shadowAlpha: f32;
    var fill: vec4<f32>;
    var outline: vec4<f32>;
    var glow: vec4<f32>;
    var shadow: vec4<f32>;
    var col: vec3<f32>;
    var a: f32;
    var local: vec3<f32>;
    var phi_169_: bool;
    var phi_176_: bool;

    let _e69 = frag_color0_1;
    param = _e69.xyz;
    let _e71 = sRGBToLinear_u0028_vf3_u003b((&param));
    fillColor = _e71;
    let _e73 = pc.bindless_packed_slot;
    let _e77 = pc.bindless_packed_slot;
    let _e82 = frag_tex_coord0_1;
    let _e83 = textureSample(wired_bindless_images[(_e73 & 4095u)], wired_bindless_samplers[((_e77 >> bitcast<u32>(12i)) & 255u)], _e82);
    msd = _e83.xyz;
    let _e85 = msd;
    param_1 = _e85;
    let _e86 = wired_ui_coverage_u0028_vf3_u003b((&param_1));
    coverage = _e86;
    let _e89 = pc.shadowColor[3u];
    let _e90 = (_e89 == 0f);
    phi_169_ = _e90;
    if _e90 {
        let _e93 = pc.outlineColor[3u];
        phi_169_ = (_e93 == 0f);
    }
    let _e96 = phi_169_;
    phi_176_ = _e96;
    if _e96 {
        let _e99 = pc.glowColor[3u];
        phi_176_ = (_e99 == 0f);
    }
    let _e102 = phi_176_;
    if _e102 {
        let _e103 = fillColor;
        let _e105 = frag_color0_1[3u];
        let _e106 = coverage;
        out_color = vec4<f32>(_e103.x, _e103.y, _e103.z, (_e105 * _e106));
        return;
    }
    let _e113 = msd[0u];
    param_2 = _e113;
    let _e115 = msd[1u];
    param_3 = _e115;
    let _e117 = msd[2u];
    param_4 = _e117;
    let _e118 = median_u0028_f1_u003b_f1_u003b_f1_u003b((&param_2), (&param_3), (&param_4));
    sd = _e118;
    let _e120 = pc.bindless_packed_slot;
    let _e124 = pc.bindless_packed_slot;
    let _e129 = textureDimensions(wired_bindless_images[(_e120 & 4095u)], 0i);
    atlasSize = vec2<f32>(vec2<i32>(_e129));
    let _e133 = atlasSize[0u];
    unitRange[0u] = (msdf_distance_range / _e133);
    let _e137 = atlasSize[1u];
    unitRange[1u] = (msdf_distance_range / _e137);
    let _e140 = frag_tex_coord0_1;
    let _e141 = fwidth(_e140);
    screenTexSize = (vec2<f32>(1f, 1f) / _e141);
    let _e143 = unitRange;
    let _e144 = screenTexSize;
    screenPxRange = max((0.5f * dot(_e143, _e144)), 1f);
    let _e148 = screenPxRange;
    let _e149 = sd;
    let _e152 = pc.outlineWidth;
    outlineDist = (_e148 * ((_e149 - 0.5f) + _e152));
    let _e155 = screenPxRange;
    let _e156 = sd;
    let _e159 = pc.outlineWidth;
    let _e162 = pc.glowWidth;
    glowDist = (_e155 * (((_e156 - 0.5f) + _e159) + _e162));
    let _e165 = coverage;
    fillAlpha = _e165;
    let _e166 = outlineDist;
    outlineAlpha = clamp((_e166 + 0.5f), 0f, 1f);
    let _e169 = glowDist;
    glowAlpha = clamp((_e169 + 0.5f), 0f, 1f);
    let _e172 = frag_tex_coord0_1;
    let _e174 = pc.shadowOffset;
    let _e176 = pc.bindless_packed_slot;
    let _e180 = pc.bindless_packed_slot;
    let _e185 = textureDimensions(wired_bindless_images[(_e176 & 4095u)], 0i);
    shadowUV = (_e172 - (_e174 / vec2<f32>(vec2<i32>(_e185))));
    let _e191 = pc.bindless_packed_slot;
    let _e195 = pc.bindless_packed_slot;
    let _e200 = shadowUV;
    let _e201 = textureSample(wired_bindless_images[(_e191 & 4095u)], wired_bindless_samplers[((_e195 >> bitcast<u32>(12i)) & 255u)], _e200);
    shadowMsd = _e201.xyz;
    let _e204 = shadowMsd[0u];
    param_5 = _e204;
    let _e206 = shadowMsd[1u];
    param_6 = _e206;
    let _e208 = shadowMsd[2u];
    param_7 = _e208;
    let _e209 = median_u0028_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7));
    shadowSd = _e209;
    let _e210 = screenPxRange;
    let _e211 = shadowSd;
    let _e218 = pc.shadowColor[3u];
    shadowAlpha = (clamp(((_e210 * (_e211 - 0.5f)) + 0.5f), 0f, 1f) * _e218);
    let _e220 = fillColor;
    let _e222 = frag_color0_1[3u];
    let _e223 = fillAlpha;
    fill = vec4<f32>(_e220.x, _e220.y, _e220.z, (_e222 * _e223));
    let _e230 = pc.outlineColor;
    let _e231 = _e230.xyz;
    let _e234 = pc.outlineColor[3u];
    let _e235 = outlineAlpha;
    outline = vec4<f32>(_e231.x, _e231.y, _e231.z, (_e234 * _e235));
    let _e242 = pc.glowColor;
    let _e243 = _e242.xyz;
    let _e246 = pc.glowColor[3u];
    let _e247 = glowAlpha;
    let _e249 = outlineAlpha;
    glow = vec4<f32>(_e243.x, _e243.y, _e243.z, ((_e246 * _e247) * (1f - _e249)));
    let _e257 = pc.shadowColor;
    let _e258 = _e257.xyz;
    let _e259 = shadowAlpha;
    shadow = vec4<f32>(_e258.x, _e258.y, _e258.z, _e259);
    let _e264 = shadow;
    let _e267 = shadow[3u];
    col = (_e264.xyz * _e267);
    let _e270 = shadow[3u];
    a = _e270;
    let _e271 = col;
    let _e273 = glow[3u];
    let _e276 = glow;
    let _e279 = glow[3u];
    col = ((_e271 * (1f - _e273)) + (_e276.xyz * _e279));
    let _e282 = a;
    let _e284 = glow[3u];
    let _e288 = glow[3u];
    a = ((_e282 * (1f - _e284)) + _e288);
    let _e290 = col;
    let _e292 = outline[3u];
    let _e295 = outline;
    let _e298 = outline[3u];
    col = ((_e290 * (1f - _e292)) + (_e295.xyz * _e298));
    let _e301 = a;
    let _e303 = outline[3u];
    let _e307 = outline[3u];
    a = ((_e301 * (1f - _e303)) + _e307);
    let _e309 = col;
    let _e311 = fill[3u];
    let _e314 = fill;
    let _e317 = fill[3u];
    col = ((_e309 * (1f - _e311)) + (_e314.xyz * _e317));
    let _e320 = a;
    let _e322 = fill[3u];
    let _e326 = fill[3u];
    a = ((_e320 * (1f - _e322)) + _e326);
    let _e328 = a;
    if (_e328 > 0f) {
        let _e330 = col;
        let _e331 = a;
        local = (_e330 / vec3(_e331));
    } else {
        local = vec3<f32>(0f, 0f, 0f);
    }
    let _e334 = local;
    let _e335 = a;
    out_color = vec4<f32>(_e334.x, _e334.y, _e334.z, _e335);
    return;
}

@fragment
fn main(@location(0) frag_color0_: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    frag_color0_1 = frag_color0_;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e5 = out_color;
    return _e5;
}
