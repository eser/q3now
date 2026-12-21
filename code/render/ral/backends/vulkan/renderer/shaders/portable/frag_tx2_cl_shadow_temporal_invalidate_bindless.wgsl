enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    fogDistanceVector: vec4<f32>,
    fogDepthVector: vec4<f32>,
    fogEyeT: vec4<f32>,
    fogColor: vec4<f32>,
    _pad_to_cascadeMVP: array<vec4<f32>, 1>,
    cascadeMVP: array<mat4x4<f32>, 4>,
    cascadeSplits: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 8>,
    packed_indices: array<vec4<u32>, 3>,
    worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
    emissionRadiance: vec4<f32>,
    materialBaseColor: vec4<f32>,
    materialFactors: vec4<f32>,
}

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (override_type_6_3 || override_type_6_4);
override override_type_6_6: bool = (tex_mode == 3i);
override override_type_6_7: bool = (tex_mode == 4i);
override override_type_6_8: bool = (tex_mode == 5i);
override override_type_6_9: bool = (tex_mode == 6i);
override override_type_6_10: bool = (tex_mode == 7i);
override override_type_6_11: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
var<private> shadowData_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e102 = (*sceneColor)[0u];
    let _e104 = (*sceneColor)[1u];
    let _e106 = (*sceneColor)[2u];
    let _e111 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e102, max(_e104, _e106)), 0f, 1f), 0f, 0f, clamp(_e111, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e102 + 0.5f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e109 = fogType;
    let _e112 = fogType;
    return (((_e107 > 0.5f) && (_e109 >= 1i)) && (_e112 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e102 = wired_advanced_fog_enabled_u0028_();
    if !(_e102) {
        return 0f;
    }
    let _e105 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e105, 0.000001f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e110 + 0.5f));
    let _e113 = fogType_1;
    if (_e113 == 1i) {
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e117 <= 0f) {
            return 0f;
        }
        let _e119 = viewDepth;
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e119 / _e122), 0f, 1f);
    }
    let _e127 = unnamed.advancedFogColorDensity[3u];
    let _e129 = viewDepth;
    opticalDepth = (max(_e127, 0f) * _e129);
    let _e131 = fogType_1;
    if (_e131 == 2i) {
        let _e133 = opticalDepth;
        return clamp((1f - exp(-(_e133))), 0f, 1f);
    }
    let _e138 = opticalDepth;
    let _e139 = opticalDepth;
    return clamp((1f - exp(-((_e138 * _e139)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e106 = (*receiver);
    let _e107 = (*bias);
    z = (_e106 - _e107);
    let _e109 = (*worldDepth);
    let _e110 = z;
    world = select(1f, 0.88f, (_e109 < _e110));
    let _e113 = (*modelDepth);
    let _e114 = z;
    let _e115 = (_e113 >= _e114);
    phi_343_ = _e115;
    if !(_e115) {
        let _e117 = (*worldDepth);
        let _e118 = (*modelDepth);
        let _e120 = (*worldDepth);
        let _e121 = z;
        phi_343_ = ((_e117 > _e118) && (_e120 < _e121));
    }
    let _e125 = phi_343_;
    if _e125 {
        let _e126 = world;
        return _e126;
    }
    let _e127 = (*receiver);
    let _e128 = (*modelDepth);
    gap = ((_e127 - _e128) * 8192f);
    let _e131 = world;
    let _e132 = gap;
    return (_e131 * (0.48f + (0.52f * smoothstep(80f, 112f, _e132))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var phi_402_: bool;
    var phi_409_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e111 = c;
        if (_e111 < 3i) {
            let _e113 = c;
            let _e116 = unnamed.cascadeMVP[_e113];
            let _e117 = (*worldPos);
            p = (_e116 * vec4<f32>(_e117.x, _e117.y, _e117.z, 1f)).xyz;
            let _e125 = p[0u];
            let _e128 = p[1u];
            let _e131 = (max(abs(_e125), abs(_e128)) >= 0.99f);
            phi_402_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_402_ = (_e134 <= 0f);
            }
            let _e137 = phi_402_;
            phi_409_ = _e137;
            if !(_e137) {
                let _e140 = p[2u];
                phi_409_ = (_e140 >= 1f);
            }
            let _e143 = phi_409_;
            if _e143 {
                continue;
            }
            let _e144 = c;
            (*outCascade) = _e144;
            let _e145 = p;
            let _e150 = vec2<i32>(((_e145.xy * 128f) + vec2(128f)));
            let _e151 = c;
            xy = vec3<i32>(_e150.x, _e150.y, _e151);
            let _e155 = xy;
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            world_1 = _e161.x;
            let _e163 = xy;
            let _e164 = (_e163 + vec3<i32>(256i, 0i, 0i));
            let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
            model = _e170.x;
            let _e172 = c;
            let _e173 = c;
            let _e179 = world_1;
            param = _e179;
            let _e180 = model;
            param_1 = _e180;
            let _e182 = p[2u];
            param_2 = _e182;
            param_3 = ((1.5f + (f32((_e172 * _e173)) * 2f)) / 8192f);
            let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e183;
        } else {
            break;
        }
        continuing {
            let _e184 = c;
            c = (_e184 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e105 = (*rgb);
    let _e106 = shadowData_1;
    param_4 = _e106.xyz;
    let _e109 = shadowData_1[3u];
    param_5 = _e109;
    let _e110 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e111 = param_6;
    ignoredCascade = _e111;
    return (_e105 * _e110);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_6_ {
        let _e106 = (*rgb_1);
        param_7 = _e106;
        let _e107 = frag_tex_coord0_1;
        param_8 = _e107;
        let _e108 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e108;
    }
    if override_type_6_1 {
        let _e109 = (*rgb_1);
        param_9 = _e109;
        let _e110 = frag_tex_coord1_1;
        param_10 = _e110;
        let _e111 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e111;
    }
    if override_type_6_2 {
        let _e112 = (*rgb_1);
        param_11 = _e112;
        let _e113 = frag_tex_coord2_1;
        param_12 = _e113;
        let _e114 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e114;
    }
    let _e115 = (*rgb_1);
    return _e115;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e102 = (*rgb_2);
    let _e105 = unnamed.worldLightParams[0u];
    boosted = (_e102 * _e105);
    let _e108 = boosted[0u];
    let _e110 = boosted[1u];
    let _e112 = boosted[2u];
    peak = max(_e108, max(_e110, _e112));
    let _e115 = peak;
    if (_e115 > 1f) {
        let _e117 = peak;
        let _e118 = boosted;
        boosted = (_e118 / vec3(_e117));
    }
    let _e121 = boosted;
    return _e121;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e103 = (*c_1);
    (*c_1) = max(_e103, vec3<f32>(0f, 0f, 0f));
    let _e105 = (*c_1);
    cutoff = (_e105 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e107 = (*c_1);
    lo = (_e107 / vec3(12.92f));
    let _e110 = (*c_1);
    hi = pow(((_e110 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e115 = hi;
    let _e116 = lo;
    let _e117 = cutoff;
    return mix(_e115, _e116, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e117));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e115 = (*role);
    let _e117 = (*role);
    let _e122 = unnamed.packed_indices[(_e115 / 4u)][(_e117 % 4u)];
    let _e127 = (*uv);
    let _e128 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e122 >> bitcast<u32>(12i)) & 255u)], _e127);
    c_2 = _e128;
    let _e129 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e129))) == 0i) {
        let _e134 = c_2;
        param_13 = _e134.xyz;
        let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e136.x;
        c_2[1u] = _e136.y;
        c_2[2u] = _e136.z;
    }
    let _e143 = (*slot);
    if (lightmap_slot == (_e143 + 1i)) {
        let _e146 = c_2;
        param_14 = _e146.xyz;
        let _e148 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e148.x;
        c_2[1u] = _e148.y;
        c_2[2u] = _e148.z;
    }
    let _e155 = c_2;
    return _e155;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_16: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_17: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var sampledColor2_: vec4<f32>;
    var param_24: u32;
    var param_25: vec2<f32>;
    var param_26: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_27: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_28: f32;
    var param_29: vec4<f32>;

    let _e140 = frag_color0In_1;
    param_15 = _e140.xyz;
    let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e144 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e142.x, _e142.y, _e142.z, _e144);
    let _e149 = frag_color1In_1;
    param_16 = _e149.xyz;
    let _e151 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e153 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e151.x, _e151.y, _e151.z, _e153);
    let _e158 = frag_color2In_1;
    param_17 = _e158.xyz;
    let _e160 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e162 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e160.x, _e160.y, _e160.z, _e162);
    param_18 = 0u;
    let _e167 = frag_tex_coord0_1;
    param_19 = _e167;
    param_20 = 0i;
    let _e168 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e168;
    param_21 = 1u;
    let _e169 = frag_tex_coord1_1;
    param_22 = _e169;
    param_23 = 1i;
    let _e170 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e170;
    param_24 = 2u;
    let _e171 = frag_tex_coord2_1;
    param_25 = _e171;
    param_26 = 2i;
    let _e172 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor2_ = _e172;
    let _e173 = sampledColor0_;
    let _e174 = frag_color0_;
    color0_ = (_e173 * _e174);
    if override_type_6_5 {
        let _e176 = sampledColor1_;
        let _e177 = frag_color1_;
        color1_ = (_e176 * _e177);
        let _e179 = sampledColor2_;
        let _e180 = frag_color2_;
        color2_ = (_e179 * _e180);
        let _e182 = color0_;
        let _e184 = color1_;
        let _e187 = color2_;
        let _e189 = ((_e182.xyz + _e184.xyz) + _e187.xyz);
        let _e191 = color0_[3u];
        let _e193 = color1_[3u];
        let _e196 = color2_[3u];
        base = vec4<f32>(_e189.x, _e189.y, _e189.z, ((_e191 * _e193) * _e196));
    } else {
        if override_type_6_6 {
            let _e202 = sampledColor1_;
            let _e203 = frag_color1_;
            color1_1 = (_e202 * _e203);
            let _e205 = sampledColor2_;
            let _e206 = frag_color2_;
            color2_1 = (_e205 * _e206);
            let _e209 = color0_[3u];
            let _e210 = color0_;
            color0_ = (_e210 * _e209);
            let _e213 = color1_1[3u];
            let _e214 = color1_1;
            color1_1 = (_e214 * _e213);
            let _e217 = color2_1[3u];
            let _e218 = color2_1;
            color2_1 = (_e218 * _e217);
            let _e220 = color0_;
            let _e222 = color1_1;
            let _e225 = color2_1;
            let _e227 = ((_e220.xyz + _e222.xyz) + _e225.xyz);
            let _e229 = color0_[3u];
            let _e231 = color1_1[3u];
            let _e234 = color2_1[3u];
            base = vec4<f32>(_e227.x, _e227.y, _e227.z, ((_e229 * _e231) * _e234));
        } else {
            if override_type_6_7 {
                let _e240 = sampledColor1_;
                let _e241 = frag_color1_;
                color1_2 = (_e240 * _e241);
                let _e243 = sampledColor2_;
                let _e244 = frag_color2_;
                color2_2 = (_e243 * _e244);
                let _e247 = color0_[3u];
                let _e249 = color0_;
                color0_ = (_e249 * (1f - _e247));
                let _e252 = color1_2[3u];
                let _e254 = color1_2;
                color1_2 = (_e254 * (1f - _e252));
                let _e257 = color2_2[3u];
                let _e259 = color2_2;
                color2_2 = (_e259 * (1f - _e257));
                let _e261 = color0_;
                let _e263 = color1_2;
                let _e266 = color2_2;
                let _e268 = ((_e261.xyz + _e263.xyz) + _e266.xyz);
                let _e270 = color0_[3u];
                let _e272 = color1_2[3u];
                let _e275 = color2_2[3u];
                base = vec4<f32>(_e268.x, _e268.y, _e268.z, ((_e270 * _e272) * _e275));
            } else {
                if override_type_6_8 {
                    let _e281 = sampledColor1_;
                    let _e282 = frag_color1_;
                    color1_3 = (_e281 * _e282);
                    let _e284 = sampledColor2_;
                    let _e285 = frag_color2_;
                    color2_3 = (_e284 * _e285);
                    let _e287 = color0_;
                    let _e288 = color1_3;
                    let _e290 = color1_3[3u];
                    let _e293 = color2_3;
                    let _e295 = color2_3[3u];
                    base = mix(mix(_e287, _e288, vec4(_e290)), _e293, vec4(_e295));
                } else {
                    if override_type_6_9 {
                        let _e298 = sampledColor1_;
                        let _e299 = frag_color1_;
                        color1_4 = (_e298 * _e299);
                        let _e301 = sampledColor2_;
                        let _e302 = frag_color2_;
                        color2_4 = (_e301 * _e302);
                        let _e304 = color2_4;
                        let _e305 = color1_4;
                        let _e306 = color0_;
                        let _e308 = color1_4[3u];
                        let _e312 = color2_4[3u];
                        base = mix(_e304, mix(_e305, _e306, vec4(_e308)), vec4(_e312));
                    } else {
                        if override_type_6_10 {
                            let _e315 = sampledColor1_;
                            let _e316 = frag_color1_;
                            color1_5 = (_e315 * _e316);
                            let _e318 = sampledColor2_;
                            let _e319 = frag_color2_;
                            color2_5 = (_e318 * _e319);
                            let _e321 = color2_5;
                            let _e323 = color2_5[3u];
                            let _e326 = color1_5;
                            let _e328 = color1_5[3u];
                            let _e332 = color0_;
                            base = (((_e321 + vec4(_e323)) * (_e326 + vec4(_e328))) * _e332);
                        } else {
                            let _e334 = sampledColor1_;
                            let _e335 = frag_color1_;
                            color1_6 = (_e334 * _e335);
                            let _e337 = sampledColor2_;
                            let _e338 = frag_color2_;
                            color2_6 = (_e337 * _e338);
                            let _e340 = color0_;
                            let _e342 = color1_6;
                            let _e345 = color2_6;
                            let _e347 = ((_e340.xyz * _e342.xyz) * _e345.xyz);
                            base[0u] = _e347.x;
                            base[1u] = _e347.y;
                            base[2u] = _e347.z;
                            let _e355 = color0_[3u];
                            let _e357 = color1_6[3u];
                            let _e360 = color2_6[3u];
                            base[3u] = ((_e355 * _e357) * _e360);
                        }
                    }
                }
            }
        }
    }
    let _e363 = base;
    param_27 = _e363.xyz;
    let _e365 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_27));
    base[0u] = _e365.x;
    base[1u] = _e365.y;
    base[2u] = _e365.z;
    if override_type_6_11 {
        let _e374 = unnamed.worldLightParams[1u];
        wetness = clamp(_e374, 0f, 1f);
        let _e378 = unnamed.worldLightParams[2u];
        frost = clamp(_e378, 0f, 1f);
        let _e380 = base;
        luminance = dot(_e380.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e383 = wetness;
        let _e385 = base;
        let _e387 = (_e385.xyz * mix(1f, 0.82f, _e383));
        base[0u] = _e387.x;
        base[1u] = _e387.y;
        base[2u] = _e387.z;
        let _e394 = base;
        let _e396 = luminance;
        let _e398 = luminance;
        let _e400 = luminance;
        let _e402 = frost;
        let _e405 = mix(_e394.xyz, vec3<f32>((_e396 * 0.88f), (_e398 * 0.94f), _e400), vec3((_e402 * 0.55f)));
        base[0u] = _e405.x;
        base[1u] = _e405.y;
        base[2u] = _e405.z;
    }
    let _e414 = unnamed.materialFactors[0u];
    if (_e414 >= 0f) {
        let _e417 = unnamed.materialBaseColor;
        let _e418 = base;
        base = (_e418 * _e417);
    }
    let _e420 = color0_;
    let _e423 = unnamed.emissionRadiance;
    let _e426 = base;
    let _e428 = (_e426.xyz + (_e420.xyz * _e423.xyz));
    base[0u] = _e428.x;
    base[1u] = _e428.y;
    base[2u] = _e428.z;
    let _e435 = wired_advanced_fog_enabled_u0028_();
    if _e435 {
        let _e436 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e436;
        let _e437 = base;
        let _e440 = unnamed.advancedFogColorDensity;
        let _e442 = fogAmount;
        let _e444 = mix(_e437.xyz, _e440.xyz, vec3(_e442));
        base[0u] = _e444.x;
        base[1u] = _e444.y;
        base[2u] = _e444.z;
    }
    if override_type_6_12 {
        let _e452 = base[3u];
        if (_e452 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e454 = base;
            let _e456 = base;
            if (dot(_e454.xyz, _e456.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e460 = base;
    out_color = _e460;
    param_28 = 1f;
    let _e461 = base;
    param_29 = _e461;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_28), (&param_29));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
