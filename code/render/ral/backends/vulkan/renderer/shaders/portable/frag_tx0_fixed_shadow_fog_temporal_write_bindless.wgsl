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
override override_type_3_: bool = (lightmap_slot == 1i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e95 = (*value);
    let _e96 = (*value);
    let _e98 = all((_e95 == _e96));
    phi_100_ = _e98;
    if _e98 {
        let _e99 = (*value);
        phi_100_ = all((abs(_e99) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_100_;
    return _e104;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e95 = (*value_1);
    let _e96 = (*value_1);
    let _e98 = all((_e95 == _e96));
    phi_85_ = _e98;
    if _e98 {
        let _e99 = (*value_1);
        phi_85_ = all((abs(_e99) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_85_;
    return _e104;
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
    var phi_124_: bool;
    var phi_133_: bool;
    var phi_143_: bool;
    var phi_150_: bool;
    var phi_179_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e106 = temporalOutcome_1;
    let _e107 = (_e106 != 1u);
    phi_124_ = _e107;
    if !(_e107) {
        let _e109 = temporalCurrentClip_1;
        param = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e110);
    }
    let _e113 = phi_124_;
    phi_133_ = _e113;
    if !(_e113) {
        let _e115 = temporalPreviousClip_1;
        param_1 = _e115;
        let _e116 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e116);
    }
    let _e119 = phi_133_;
    phi_143_ = _e119;
    if !(_e119) {
        let _e122 = temporalCurrentClip_1[3u];
        phi_143_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_143_;
    phi_150_ = _e125;
    if !(_e125) {
        let _e128 = temporalPreviousClip_1[3u];
        phi_150_ = (_e128 <= 0.000001f);
    }
    let _e131 = phi_150_;
    if _e131 {
        return;
    }
    let _e132 = temporalCurrentClip_1;
    let _e135 = temporalCurrentClip_1[3u];
    currentNdc = (_e132.xy / vec2(_e135));
    let _e138 = temporalPreviousClip_1;
    let _e141 = temporalPreviousClip_1[3u];
    previousNdc = (_e138.xy / vec2(_e141));
    let _e144 = currentNdc;
    param_2 = _e144;
    let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e146 = !(_e145);
    phi_179_ = _e146;
    if !(_e146) {
        let _e148 = previousNdc;
        param_3 = _e148;
        let _e149 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e149);
    }
    let _e152 = phi_179_;
    if _e152 {
        return;
    }
    let _e153 = currentNdc;
    currentUv = ((_e153 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e156 = previousNdc;
    previousUv = ((_e156 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e159 = currentUv;
    let _e160 = previousUv;
    velocity = (_e159 - _e160);
    let _e162 = velocity;
    param_4 = _e162;
    let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e163) {
        return;
    }
    let _e165 = velocity;
    out_temporal_velocity = _e165;
    let _e166 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e166, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e97 + 0.5f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e104 = fogType;
    let _e107 = fogType;
    return (((_e102 > 0.5f) && (_e104 >= 1i)) && (_e107 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e97 = wired_advanced_fog_enabled_u0028_();
    if !(_e97) {
        return 0f;
    }
    let _e100 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e100, 0.000001f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e105 + 0.5f));
    let _e108 = fogType_1;
    if (_e108 == 1i) {
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e112 <= 0f) {
            return 0f;
        }
        let _e114 = viewDepth;
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e114 / _e117), 0f, 1f);
    }
    let _e122 = unnamed.advancedFogColorDensity[3u];
    let _e124 = viewDepth;
    opticalDepth = (max(_e122, 0f) * _e124);
    let _e126 = fogType_1;
    if (_e126 == 2i) {
        let _e128 = opticalDepth;
        return clamp((1f - exp(-(_e128))), 0f, 1f);
    }
    let _e133 = opticalDepth;
    let _e134 = opticalDepth;
    return clamp((1f - exp(-((_e133 * _e134)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e101 = (*receiver);
    let _e102 = (*bias);
    z = (_e101 - _e102);
    let _e104 = (*worldDepth);
    let _e105 = z;
    world = select(1f, 0.88f, (_e104 < _e105));
    let _e108 = (*modelDepth);
    let _e109 = z;
    let _e110 = (_e108 >= _e109);
    phi_461_ = _e110;
    if !(_e110) {
        let _e112 = (*worldDepth);
        let _e113 = (*modelDepth);
        let _e115 = (*worldDepth);
        let _e116 = z;
        phi_461_ = ((_e112 > _e113) && (_e115 < _e116));
    }
    let _e120 = phi_461_;
    if _e120 {
        let _e121 = world;
        return _e121;
    }
    let _e122 = (*receiver);
    let _e123 = (*modelDepth);
    gap = ((_e122 - _e123) * 8192f);
    let _e126 = world;
    let _e127 = gap;
    return (_e126 * (0.48f + (0.52f * smoothstep(80f, 112f, _e127))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var param_8: f32;
    var phi_520_: bool;
    var phi_527_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e106 = c;
        if (_e106 < 3i) {
            let _e108 = c;
            let _e111 = unnamed.cascadeMVP[_e108];
            let _e112 = (*worldPos);
            p = (_e111 * vec4<f32>(_e112.x, _e112.y, _e112.z, 1f)).xyz;
            let _e120 = p[0u];
            let _e123 = p[1u];
            let _e126 = (max(abs(_e120), abs(_e123)) >= 0.99f);
            phi_520_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_520_ = (_e129 <= 0f);
            }
            let _e132 = phi_520_;
            phi_527_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_527_ = (_e135 >= 1f);
            }
            let _e138 = phi_527_;
            if _e138 {
                continue;
            }
            let _e139 = c;
            (*outCascade) = _e139;
            let _e140 = p;
            let _e145 = vec2<i32>(((_e140.xy * 128f) + vec2(128f)));
            let _e146 = c;
            xy = vec3<i32>(_e145.x, _e145.y, _e146);
            let _e150 = xy;
            let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
            world_1 = _e156.x;
            let _e158 = xy;
            let _e159 = (_e158 + vec3<i32>(256i, 0i, 0i));
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            model = _e165.x;
            let _e167 = c;
            let _e168 = c;
            let _e174 = world_1;
            param_5 = _e174;
            let _e175 = model;
            param_6 = _e175;
            let _e177 = p[2u];
            param_7 = _e177;
            param_8 = ((1.5f + (f32((_e167 * _e168)) * 2f)) / 8192f);
            let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e178;
        } else {
            break;
        }
        continuing {
            let _e179 = c;
            c = (_e179 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e100 = (*rgb);
    let _e101 = shadowData_1;
    param_9 = _e101.xyz;
    let _e104 = shadowData_1[3u];
    param_10 = _e104;
    let _e105 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e106 = param_11;
    ignoredCascade = _e106;
    return (_e100 * _e105);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e97 = (*rgb_1);
        param_12 = _e97;
        let _e98 = frag_tex_coord0_1;
        param_13 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e99;
    }
    let _e100 = (*rgb_1);
    return _e100;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e97 = (*rgb_2);
    let _e100 = unnamed.worldLightParams[0u];
    boosted = (_e97 * _e100);
    let _e103 = boosted[0u];
    let _e105 = boosted[1u];
    let _e107 = boosted[2u];
    peak = max(_e103, max(_e105, _e107));
    let _e110 = peak;
    if (_e110 > 1f) {
        let _e112 = peak;
        let _e113 = boosted;
        boosted = (_e113 / vec3(_e112));
    }
    let _e116 = boosted;
    return _e116;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c_1);
    (*c_1) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c_1);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c_1);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c_1);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_2 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_2;
        param_14 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_2;
        param_15 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e143.x;
        c_2[1u] = _e143.y;
        c_2[2u] = _e143.z;
    }
    let _e150 = c_2;
    return _e150;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;

    let _e112 = unnamed.packed_indices[0i][3u];
    let _e118 = unnamed.packed_indices[0i][3u];
    let _e123 = fog_tex_coord_1;
    let _e124 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    fog = _e124;
    param_16 = 0u;
    let _e125 = frag_tex_coord0_1;
    param_17 = _e125;
    param_18 = 0i;
    let _e126 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e126;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e131 = sampledColor0_;
    let _e132 = frag_color;
    color0_ = (_e131 * _e132);
    let _e134 = color0_;
    base = _e134;
    let _e135 = color0_;
    base = _e135;
    let _e136 = base;
    param_19 = _e136.xyz;
    let _e138 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e138.x;
    base[1u] = _e138.y;
    base[2u] = _e138.z;
    if override_type_3_1 {
        let _e147 = unnamed.worldLightParams[1u];
        wetness = clamp(_e147, 0f, 1f);
        let _e151 = unnamed.worldLightParams[2u];
        frost = clamp(_e151, 0f, 1f);
        let _e153 = base;
        luminance = dot(_e153.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e156 = wetness;
        let _e158 = base;
        let _e160 = (_e158.xyz * mix(1f, 0.82f, _e156));
        base[0u] = _e160.x;
        base[1u] = _e160.y;
        base[2u] = _e160.z;
        let _e167 = base;
        let _e169 = luminance;
        let _e171 = luminance;
        let _e173 = luminance;
        let _e175 = frost;
        let _e178 = mix(_e167.xyz, vec3<f32>((_e169 * 0.88f), (_e171 * 0.94f), _e173), vec3((_e175 * 0.55f)));
        base[0u] = _e178.x;
        base[1u] = _e178.y;
        base[2u] = _e178.z;
    }
    let _e187 = unnamed.materialFactors[0u];
    if (_e187 >= 0f) {
        let _e190 = unnamed.materialBaseColor;
        let _e191 = base;
        base = (_e191 * _e190);
    }
    let _e193 = color0_;
    let _e196 = unnamed.emissionRadiance;
    let _e199 = base;
    let _e201 = (_e199.xyz + (_e193.xyz * _e196.xyz));
    base[0u] = _e201.x;
    base[1u] = _e201.y;
    base[2u] = _e201.z;
    let _e208 = wired_advanced_fog_enabled_u0028_();
    if _e208 {
        let _e209 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e209;
        if override_type_3_2 {
            let _e210 = fogAmount;
            let _e212 = base;
            let _e214 = (_e212.xyz * (1f - _e210));
            base[0u] = _e214.x;
            base[1u] = _e214.y;
            base[2u] = _e214.z;
        } else {
            if override_type_3_3 {
                let _e221 = fogAmount;
                let _e223 = base;
                base = (_e223 * (1f - _e221));
            } else {
                if override_type_3_4 {
                    let _e225 = fogAmount;
                    let _e228 = base[3u];
                    base[3u] = (_e228 * (1f - _e225));
                } else {
                    let _e231 = base;
                    let _e234 = unnamed.advancedFogColorDensity;
                    let _e236 = fogAmount;
                    let _e238 = mix(_e231.xyz, _e234.xyz, vec3(_e236));
                    base[0u] = _e238.x;
                    base[1u] = _e238.y;
                    base[2u] = _e238.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e245 = base;
            let _e248 = fog[3u];
            let _e250 = (_e245.xyz * (1f - _e248));
            base[0u] = _e250.x;
            base[1u] = _e250.y;
            base[2u] = _e250.z;
        } else {
            if override_type_3_6 {
                let _e257 = base;
                let _e259 = fog[3u];
                base = (_e257 * (1f - _e259));
            } else {
                if override_type_3_7 {
                    let _e263 = base[3u];
                    let _e265 = fog[3u];
                    base[3u] = (_e263 * (1f - _e265));
                } else {
                    let _e269 = base;
                    let _e270 = fog;
                    let _e272 = unnamed.fogColor;
                    let _e275 = fog[3u];
                    base = mix(_e269, (_e270 * _e272), vec4(_e275));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e279 = base[3u];
        if (_e279 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e281 = base;
            let _e283 = base;
            if (dot(_e281.xyz, _e283.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e287 = base;
    out_color = _e287;
    param_20 = 1f;
    let _e288 = base;
    param_21 = _e288;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
