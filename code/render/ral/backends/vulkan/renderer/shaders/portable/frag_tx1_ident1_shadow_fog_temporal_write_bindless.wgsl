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
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e103 = (*value);
    let _e104 = (*value);
    let _e106 = all((_e103 == _e104));
    phi_130_ = _e106;
    if _e106 {
        let _e107 = (*value);
        phi_130_ = all((abs(_e107) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e112 = phi_130_;
    return _e112;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e103 = (*value_1);
    let _e104 = (*value_1);
    let _e106 = all((_e103 == _e104));
    phi_115_ = _e106;
    if _e106 {
        let _e107 = (*value_1);
        phi_115_ = all((abs(_e107) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e112 = phi_115_;
    return _e112;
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
    var phi_154_: bool;
    var phi_163_: bool;
    var phi_173_: bool;
    var phi_180_: bool;
    var phi_209_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e114 = temporalOutcome_1;
    let _e115 = (_e114 != 1u);
    phi_154_ = _e115;
    if !(_e115) {
        let _e117 = temporalCurrentClip_1;
        param = _e117;
        let _e118 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e118);
    }
    let _e121 = phi_154_;
    phi_163_ = _e121;
    if !(_e121) {
        let _e123 = temporalPreviousClip_1;
        param_1 = _e123;
        let _e124 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e124);
    }
    let _e127 = phi_163_;
    phi_173_ = _e127;
    if !(_e127) {
        let _e130 = temporalCurrentClip_1[3u];
        phi_173_ = (_e130 <= 0.000001f);
    }
    let _e133 = phi_173_;
    phi_180_ = _e133;
    if !(_e133) {
        let _e136 = temporalPreviousClip_1[3u];
        phi_180_ = (_e136 <= 0.000001f);
    }
    let _e139 = phi_180_;
    if _e139 {
        return;
    }
    let _e140 = temporalCurrentClip_1;
    let _e143 = temporalCurrentClip_1[3u];
    currentNdc = (_e140.xy / vec2(_e143));
    let _e146 = temporalPreviousClip_1;
    let _e149 = temporalPreviousClip_1[3u];
    previousNdc = (_e146.xy / vec2(_e149));
    let _e152 = currentNdc;
    param_2 = _e152;
    let _e153 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e154 = !(_e153);
    phi_209_ = _e154;
    if !(_e154) {
        let _e156 = previousNdc;
        param_3 = _e156;
        let _e157 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e157);
    }
    let _e160 = phi_209_;
    if _e160 {
        return;
    }
    let _e161 = currentNdc;
    currentUv = ((_e161 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e164 = previousNdc;
    previousUv = ((_e164 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e167 = currentUv;
    let _e168 = previousUv;
    velocity = (_e167 - _e168);
    let _e170 = velocity;
    param_4 = _e170;
    let _e171 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e171) {
        return;
    }
    let _e173 = velocity;
    out_temporal_velocity = _e173;
    let _e174 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e174, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e105 + 0.5f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e112 = fogType;
    let _e115 = fogType;
    return (((_e110 > 0.5f) && (_e112 >= 1i)) && (_e115 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e105 = wired_advanced_fog_enabled_u0028_();
    if !(_e105) {
        return 0f;
    }
    let _e108 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e108, 0.000001f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e113 + 0.5f));
    let _e116 = fogType_1;
    if (_e116 == 1i) {
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e120 <= 0f) {
            return 0f;
        }
        let _e122 = viewDepth;
        let _e125 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e122 / _e125), 0f, 1f);
    }
    let _e130 = unnamed.advancedFogColorDensity[3u];
    let _e132 = viewDepth;
    opticalDepth = (max(_e130, 0f) * _e132);
    let _e134 = fogType_1;
    if (_e134 == 2i) {
        let _e136 = opticalDepth;
        return clamp((1f - exp(-(_e136))), 0f, 1f);
    }
    let _e141 = opticalDepth;
    let _e142 = opticalDepth;
    return clamp((1f - exp(-((_e141 * _e142)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e109 = (*worldDepth);
    let _e110 = (*receiver);
    let _e111 = (*bias);
    world = select(1f, 0.88f, (_e109 < (_e110 - _e111)));
    let _e115 = world;
    let _e116 = (*shell);
    let _e117 = world;
    filtered = (_e115 + ((_e116 - _e117) * 0.35f));
    let _e121 = (*opaque);
    let _e122 = filtered;
    let _e124 = (*opaque);
    let _e125 = filtered;
    return select(_e125, _e124, (_e121 < _e122));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e109 = (*receiver_1);
    let _e110 = (*bias_1);
    z = (_e109 - _e110);
    let _e112 = (*worldDepth_1);
    let _e113 = z;
    world_1 = select(1f, 0.88f, (_e112 < _e113));
    let _e116 = (*modelDepth);
    let _e117 = z;
    let _e118 = (_e116 >= _e117);
    phi_491_ = _e118;
    if !(_e118) {
        let _e120 = (*worldDepth_1);
        let _e121 = (*modelDepth);
        let _e123 = (*worldDepth_1);
        let _e124 = z;
        phi_491_ = ((_e120 > _e121) && (_e123 < _e124));
    }
    let _e128 = phi_491_;
    if _e128 {
        let _e129 = world_1;
        return _e129;
    }
    let _e130 = (*receiver_1);
    let _e131 = (*modelDepth);
    gap = ((_e130 - _e131) * 8192f);
    let _e134 = world_1;
    let _e135 = gap;
    return (_e134 * (0.48f + (0.52f * smoothstep(80f, 112f, _e135))));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_2: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var a: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var param_8: f32;
    var b: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: f32;
    var param_12: f32;
    var c: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: f32;
    var param_16: f32;
    var d: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var row0_: f32;
    var row1_: f32;
    var mean: f32;
    var sq0_: f32;
    var sq1_: f32;
    var variance: f32;

    let _e138 = (*receiver_2);
    let _e139 = (*bias_2);
    z_1 = (_e138 - _e139);
    let _e141 = (*d00_);
    let _e142 = z_1;
    let _e144 = (*d10_);
    let _e145 = z_1;
    let _e148 = (*d01_);
    let _e149 = z_1;
    let _e152 = (*d11_);
    let _e153 = z_1;
    if ((((_e141 >= _e142) && (_e144 >= _e145)) && (_e148 >= _e149)) && (_e152 >= _e153)) {
        let _e156 = (*worldDepth_2);
        let _e157 = z_1;
        return select(1f, 0.88f, (_e156 < _e157));
    }
    let _e160 = (*worldDepth_2);
    param_5 = _e160;
    let _e161 = (*d00_);
    param_6 = _e161;
    let _e162 = (*receiver_2);
    param_7 = _e162;
    let _e163 = (*bias_2);
    param_8 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e164;
    let _e165 = (*worldDepth_2);
    param_9 = _e165;
    let _e166 = (*d10_);
    param_10 = _e166;
    let _e167 = (*receiver_2);
    param_11 = _e167;
    let _e168 = (*bias_2);
    param_12 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e169;
    let _e170 = (*worldDepth_2);
    param_13 = _e170;
    let _e171 = (*d01_);
    param_14 = _e171;
    let _e172 = (*receiver_2);
    param_15 = _e172;
    let _e173 = (*bias_2);
    param_16 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e174;
    let _e175 = (*worldDepth_2);
    param_17 = _e175;
    let _e176 = (*d11_);
    param_18 = _e176;
    let _e177 = (*receiver_2);
    param_19 = _e177;
    let _e178 = (*bias_2);
    param_20 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e179;
    let _e180 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e180);
    let _e182 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e182);
    let _e184 = a;
    let _e185 = b;
    let _e186 = a;
    let _e188 = (*x);
    row0_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = c;
    let _e192 = d;
    let _e193 = c;
    let _e195 = (*x);
    row1_ = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = row0_;
    let _e199 = row1_;
    let _e200 = row0_;
    let _e202 = (*y);
    mean = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = a;
    let _e206 = a;
    let _e208 = b;
    let _e209 = b;
    let _e211 = a;
    let _e212 = a;
    let _e215 = (*x);
    sq0_ = ((_e205 * _e206) + (((_e208 * _e209) - (_e211 * _e212)) * _e215));
    let _e218 = c;
    let _e219 = c;
    let _e221 = d;
    let _e222 = d;
    let _e224 = c;
    let _e225 = c;
    let _e228 = (*x);
    sq1_ = ((_e218 * _e219) + (((_e221 * _e222) - (_e224 * _e225)) * _e228));
    let _e231 = sq0_;
    let _e232 = sq1_;
    let _e233 = sq0_;
    let _e235 = (*y);
    let _e238 = mean;
    let _e239 = mean;
    variance = ((_e231 + ((_e232 - _e233) * _e235)) - (_e238 * _e239));
    let _e242 = mean;
    let _e243 = variance;
    return (_e242 - (1.75f * _e243));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world_2: ptr<function, f32>, z_2: ptr<function, f32>, bias_3: ptr<function, f32>) -> f32 {
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;
    var param_25: f32;
    var param_26: f32;
    var param_27: f32;
    var param_28: f32;
    var param_29: f32;

    let _e116 = (*q);
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*q);
    let _e124 = (_e123 + vec3<i32>(1i, 0i, 0i));
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*q);
    let _e132 = (_e131 + vec3<i32>(0i, 1i, 0i));
    let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
    let _e139 = (*q);
    let _e140 = (_e139 + vec3<i32>(1i, 1i, 0i));
    let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
    let _e147 = (*world_2);
    param_21 = _e147;
    param_22 = _e122.x;
    param_23 = _e130.x;
    param_24 = _e138.x;
    param_25 = _e146.x;
    let _e153 = (*f)[0u];
    param_26 = _e153;
    let _e155 = (*f)[1u];
    param_27 = _e155;
    let _e156 = (*z_2);
    param_28 = _e156;
    let _e157 = (*bias_3);
    param_29 = _e157;
    let _e158 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e158;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_1: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_3: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_4: f32;
    var opaque_1: f32;
    var param_30: vec3<i32>;
    var param_31: vec2<f32>;
    var param_32: f32;
    var param_33: f32;
    var param_34: f32;
    var shell_1: f32;
    var param_35: vec3<i32>;
    var param_36: vec2<f32>;
    var param_37: f32;
    var param_38: f32;
    var param_39: f32;
    var param_40: f32;
    var param_41: f32;
    var param_42: f32;
    var param_43: f32;
    var param_44: f32;
    var phi_765_: bool;
    var phi_772_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e130 = c_1;
        if (_e130 < 3i) {
            let _e132 = c_1;
            let _e135 = unnamed.cascadeMVP[_e132];
            let _e136 = (*worldPos);
            p = (_e135 * vec4<f32>(_e136.x, _e136.y, _e136.z, 1f)).xyz;
            let _e144 = p[0u];
            let _e147 = p[1u];
            let _e150 = (max(abs(_e144), abs(_e147)) >= 0.99f);
            phi_765_ = _e150;
            if !(_e150) {
                let _e153 = p[2u];
                phi_765_ = (_e153 <= 0f);
            }
            let _e156 = phi_765_;
            phi_772_ = _e156;
            if !(_e156) {
                let _e159 = p[2u];
                phi_772_ = (_e159 >= 1f);
            }
            let _e162 = phi_772_;
            if _e162 {
                continue;
            }
            let _e163 = c_1;
            (*outCascade) = _e163;
            let _e164 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e164).y;
            let _e167 = p;
            let _e171 = edge;
            texel = ((_e167.xy + vec2(1f)) * (0.5f * f32(_e171)));
            let _e175 = texel;
            let _e176 = vec2<i32>(_e175);
            let _e177 = c_1;
            let _e180 = vec3<i32>(_e176.x, _e176.y, _e177);
            let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
            world_3 = _e186.x;
            let _e188 = texel;
            let _e191 = vec2<i32>((_e188 - vec2(0.5f)));
            let _e192 = c_1;
            let _e196 = edge;
            q_1 = (vec3<i32>(_e191.x, _e191.y, _e192) + vec3<i32>(_e196, 0i, 0i));
            let _e199 = texel;
            f_1 = fract((_e199 - vec2(0.5f)));
            let _e203 = c_1;
            let _e204 = c_1;
            bias_4 = ((1.5f + (f32((_e203 * _e204)) * 2f)) / 8192f);
            let _e210 = q_1;
            param_30 = _e210;
            let _e211 = f_1;
            param_31 = _e211;
            let _e212 = world_3;
            param_32 = _e212;
            let _e214 = p[2u];
            param_33 = _e214;
            let _e215 = bias_4;
            param_34 = _e215;
            let _e216 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e216;
            let _e219 = unnamed.cascadeSplits[3u];
            if (_e219 <= 0f) {
                let _e221 = opaque_1;
                return _e221;
            }
            let _e222 = q_1;
            let _e223 = edge;
            param_35 = (_e222 + vec3<i32>(_e223, 0i, 0i));
            let _e226 = f_1;
            param_36 = _e226;
            let _e227 = world_3;
            param_37 = _e227;
            let _e229 = p[2u];
            param_38 = _e229;
            let _e230 = bias_4;
            param_39 = _e230;
            let _e231 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e231;
            let _e232 = opaque_1;
            param_40 = _e232;
            let _e233 = shell_1;
            param_41 = _e233;
            let _e234 = world_3;
            param_42 = _e234;
            let _e236 = p[2u];
            param_43 = _e236;
            let _e237 = bias_4;
            param_44 = _e237;
            let _e238 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e238;
        } else {
            break;
        }
        continuing {
            let _e239 = c_1;
            c_1 = (_e239 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e108 = (*rgb);
    let _e109 = shadowData_1;
    param_45 = _e109.xyz;
    let _e112 = shadowData_1[3u];
    param_46 = _e112;
    let _e113 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e114 = param_47;
    ignoredCascade = _e114;
    return (_e108 * _e113);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;

    if override_type_3_ {
        let _e107 = (*rgb_1);
        param_48 = _e107;
        let _e108 = frag_tex_coord0_1;
        param_49 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e109;
    }
    if override_type_3_1 {
        let _e110 = (*rgb_1);
        param_50 = _e110;
        let _e111 = frag_tex_coord1_1;
        param_51 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e112;
    }
    let _e113 = (*rgb_1);
    return _e113;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e105 = (*rgb_2);
    let _e108 = unnamed.worldLightParams[0u];
    boosted = (_e105 * _e108);
    let _e111 = boosted[0u];
    let _e113 = boosted[1u];
    let _e115 = boosted[2u];
    peak = max(_e111, max(_e113, _e115));
    let _e118 = peak;
    if (_e118 > 1f) {
        let _e120 = peak;
        let _e121 = boosted;
        boosted = (_e121 / vec3(_e120));
    }
    let _e124 = boosted;
    return _e124;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e106 = (*c_2);
    (*c_2) = max(_e106, vec3<f32>(0f, 0f, 0f));
    let _e108 = (*c_2);
    cutoff = (_e108 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e110 = (*c_2);
    lo = (_e110 / vec3(12.92f));
    let _e113 = (*c_2);
    hi = pow(((_e113 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e118 = hi;
    let _e119 = lo;
    let _e120 = cutoff;
    return mix(_e118, _e119, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e120));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e118 = (*role);
    let _e120 = (*role);
    let _e125 = unnamed.packed_indices[(_e118 / 4u)][(_e120 % 4u)];
    let _e130 = (*uv);
    let _e131 = textureSample(wired_bindless_images[(_e115 & 4095u)], wired_bindless_samplers[((_e125 >> bitcast<u32>(12i)) & 255u)], _e130);
    c_3 = _e131;
    let _e132 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e132))) == 0i) {
        let _e137 = c_3;
        param_52 = _e137.xyz;
        let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e139.x;
        c_3[1u] = _e139.y;
        c_3[2u] = _e139.z;
    }
    let _e146 = (*slot);
    if (lightmap_slot == (_e146 + 1i)) {
        let _e149 = c_3;
        param_53 = _e149.xyz;
        let _e151 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e151.x;
        c_3[1u] = _e151.y;
        c_3[2u] = _e151.z;
    }
    let _e158 = c_3;
    return _e158;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var sampledColor1_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_60: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_61: f32;
    var param_62: vec4<f32>;

    let _e126 = unnamed.packed_indices[0i][3u];
    let _e132 = unnamed.packed_indices[0i][3u];
    let _e137 = fog_tex_coord_1;
    let _e138 = textureSample(wired_bindless_images[(_e126 & 4095u)], wired_bindless_samplers[((_e132 >> bitcast<u32>(12i)) & 255u)], _e137);
    fog = _e138;
    param_54 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_55 = _e139;
    param_56 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor0_ = _e140;
    param_57 = 1u;
    let _e141 = frag_tex_coord1_1;
    param_58 = _e141;
    param_59 = 1i;
    let _e142 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor1_ = _e142;
    let _e143 = sampledColor0_;
    color0_ = _e143;
    if override_type_3_2 {
        let _e144 = sampledColor1_;
        color1_ = _e144;
        let _e145 = color0_;
        let _e147 = color1_;
        let _e149 = (_e145.xyz + _e147.xyz);
        let _e151 = color0_[3u];
        let _e153 = color1_[3u];
        base = vec4<f32>(_e149.x, _e149.y, _e149.z, (_e151 * _e153));
    } else {
        if override_type_3_3 {
            let _e159 = sampledColor1_;
            color1_1 = _e159;
            let _e160 = color0_;
            let _e162 = color1_1;
            let _e164 = (_e160.xyz + _e162.xyz);
            let _e166 = color0_[3u];
            let _e168 = color1_1[3u];
            base = vec4<f32>(_e164.x, _e164.y, _e164.z, (_e166 * _e168));
        } else {
            let _e174 = sampledColor1_;
            color1_2 = _e174;
            let _e175 = color0_;
            let _e177 = color1_2;
            let _e179 = (_e175.xyz * _e177.xyz);
            base[0u] = _e179.x;
            base[1u] = _e179.y;
            base[2u] = _e179.z;
            let _e187 = color0_[3u];
            let _e189 = color1_2[3u];
            base[3u] = (_e187 * _e189);
        }
    }
    let _e192 = base;
    param_60 = _e192.xyz;
    let _e194 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_60));
    base[0u] = _e194.x;
    base[1u] = _e194.y;
    base[2u] = _e194.z;
    if override_type_3_4 {
        let _e203 = unnamed.worldLightParams[1u];
        wetness = clamp(_e203, 0f, 1f);
        let _e207 = unnamed.worldLightParams[2u];
        frost = clamp(_e207, 0f, 1f);
        let _e209 = base;
        luminance = dot(_e209.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e212 = wetness;
        let _e214 = base;
        let _e216 = (_e214.xyz * mix(1f, 0.82f, _e212));
        base[0u] = _e216.x;
        base[1u] = _e216.y;
        base[2u] = _e216.z;
        let _e223 = base;
        let _e225 = luminance;
        let _e227 = luminance;
        let _e229 = luminance;
        let _e231 = frost;
        let _e234 = mix(_e223.xyz, vec3<f32>((_e225 * 0.88f), (_e227 * 0.94f), _e229), vec3((_e231 * 0.55f)));
        base[0u] = _e234.x;
        base[1u] = _e234.y;
        base[2u] = _e234.z;
    }
    let _e243 = unnamed.materialFactors[0u];
    if (_e243 >= 0f) {
        let _e246 = unnamed.materialBaseColor;
        let _e247 = base;
        base = (_e247 * _e246);
    }
    let _e249 = color0_;
    let _e252 = unnamed.emissionRadiance;
    let _e255 = base;
    let _e257 = (_e255.xyz + (_e249.xyz * _e252.xyz));
    base[0u] = _e257.x;
    base[1u] = _e257.y;
    base[2u] = _e257.z;
    let _e264 = wired_advanced_fog_enabled_u0028_();
    if _e264 {
        let _e265 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e265;
        if override_type_3_5 {
            let _e266 = fogAmount;
            let _e268 = base;
            let _e270 = (_e268.xyz * (1f - _e266));
            base[0u] = _e270.x;
            base[1u] = _e270.y;
            base[2u] = _e270.z;
        } else {
            if override_type_3_6 {
                let _e277 = fogAmount;
                let _e279 = base;
                base = (_e279 * (1f - _e277));
            } else {
                if override_type_3_7 {
                    let _e281 = fogAmount;
                    let _e284 = base[3u];
                    base[3u] = (_e284 * (1f - _e281));
                } else {
                    let _e287 = base;
                    let _e290 = unnamed.advancedFogColorDensity;
                    let _e292 = fogAmount;
                    let _e294 = mix(_e287.xyz, _e290.xyz, vec3(_e292));
                    base[0u] = _e294.x;
                    base[1u] = _e294.y;
                    base[2u] = _e294.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e301 = base;
            let _e304 = fog[3u];
            let _e306 = (_e301.xyz * (1f - _e304));
            base[0u] = _e306.x;
            base[1u] = _e306.y;
            base[2u] = _e306.z;
        } else {
            if override_type_3_9 {
                let _e313 = base;
                let _e315 = fog[3u];
                base = (_e313 * (1f - _e315));
            } else {
                if override_type_3_10 {
                    let _e319 = base[3u];
                    let _e321 = fog[3u];
                    base[3u] = (_e319 * (1f - _e321));
                } else {
                    let _e325 = base;
                    let _e326 = fog;
                    let _e328 = unnamed.fogColor;
                    let _e331 = fog[3u];
                    base = mix(_e325, (_e326 * _e328), vec4(_e331));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e335 = base[3u];
        if (_e335 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e337 = base;
            let _e339 = base;
            if (dot(_e337.xyz, _e339.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e343 = base;
    out_color = _e343;
    param_61 = 1f;
    let _e344 = base;
    param_62 = _e344;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_61), (&param_62));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
