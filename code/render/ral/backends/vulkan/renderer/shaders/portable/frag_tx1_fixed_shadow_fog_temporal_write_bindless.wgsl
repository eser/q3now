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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e105 = (*value);
    let _e106 = (*value);
    let _e108 = all((_e105 == _e106));
    phi_130_ = _e108;
    if _e108 {
        let _e109 = (*value);
        phi_130_ = all((abs(_e109) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e114 = phi_130_;
    return _e114;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e105 = (*value_1);
    let _e106 = (*value_1);
    let _e108 = all((_e105 == _e106));
    phi_115_ = _e108;
    if _e108 {
        let _e109 = (*value_1);
        phi_115_ = all((abs(_e109) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e114 = phi_115_;
    return _e114;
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
    let _e116 = temporalOutcome_1;
    let _e117 = (_e116 != 1u);
    phi_154_ = _e117;
    if !(_e117) {
        let _e119 = temporalCurrentClip_1;
        param = _e119;
        let _e120 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e120);
    }
    let _e123 = phi_154_;
    phi_163_ = _e123;
    if !(_e123) {
        let _e125 = temporalPreviousClip_1;
        param_1 = _e125;
        let _e126 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e126);
    }
    let _e129 = phi_163_;
    phi_173_ = _e129;
    if !(_e129) {
        let _e132 = temporalCurrentClip_1[3u];
        phi_173_ = (_e132 <= 0.000001f);
    }
    let _e135 = phi_173_;
    phi_180_ = _e135;
    if !(_e135) {
        let _e138 = temporalPreviousClip_1[3u];
        phi_180_ = (_e138 <= 0.000001f);
    }
    let _e141 = phi_180_;
    if _e141 {
        return;
    }
    let _e142 = temporalCurrentClip_1;
    let _e145 = temporalCurrentClip_1[3u];
    currentNdc = (_e142.xy / vec2(_e145));
    let _e148 = temporalPreviousClip_1;
    let _e151 = temporalPreviousClip_1[3u];
    previousNdc = (_e148.xy / vec2(_e151));
    let _e154 = currentNdc;
    param_2 = _e154;
    let _e155 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e156 = !(_e155);
    phi_209_ = _e156;
    if !(_e156) {
        let _e158 = previousNdc;
        param_3 = _e158;
        let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e159);
    }
    let _e162 = phi_209_;
    if _e162 {
        return;
    }
    let _e163 = currentNdc;
    currentUv = ((_e163 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e166 = previousNdc;
    previousUv = ((_e166 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e169 = currentUv;
    let _e170 = previousUv;
    velocity = (_e169 - _e170);
    let _e172 = velocity;
    param_4 = _e172;
    let _e173 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e173) {
        return;
    }
    let _e175 = velocity;
    out_temporal_velocity = _e175;
    let _e176 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e176, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e107 + 0.5f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e114 = fogType;
    let _e117 = fogType;
    return (((_e112 > 0.5f) && (_e114 >= 1i)) && (_e117 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e107 = wired_advanced_fog_enabled_u0028_();
    if !(_e107) {
        return 0f;
    }
    let _e110 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e110, 0.000001f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e115 + 0.5f));
    let _e118 = fogType_1;
    if (_e118 == 1i) {
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e122 <= 0f) {
            return 0f;
        }
        let _e124 = viewDepth;
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e124 / _e127), 0f, 1f);
    }
    let _e132 = unnamed.advancedFogColorDensity[3u];
    let _e134 = viewDepth;
    opticalDepth = (max(_e132, 0f) * _e134);
    let _e136 = fogType_1;
    if (_e136 == 2i) {
        let _e138 = opticalDepth;
        return clamp((1f - exp(-(_e138))), 0f, 1f);
    }
    let _e143 = opticalDepth;
    let _e144 = opticalDepth;
    return clamp((1f - exp(-((_e143 * _e144)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e111 = (*worldDepth);
    let _e112 = (*receiver);
    let _e113 = (*bias);
    world = select(1f, 0.88f, (_e111 < (_e112 - _e113)));
    let _e117 = world;
    let _e118 = (*shell);
    let _e119 = world;
    filtered = (_e117 + ((_e118 - _e119) * 0.35f));
    let _e123 = (*opaque);
    let _e124 = filtered;
    let _e126 = (*opaque);
    let _e127 = filtered;
    return select(_e127, _e126, (_e123 < _e124));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e111 = (*receiver_1);
    let _e112 = (*bias_1);
    z = (_e111 - _e112);
    let _e114 = (*worldDepth_1);
    let _e115 = z;
    world_1 = select(1f, 0.88f, (_e114 < _e115));
    let _e118 = (*modelDepth);
    let _e119 = z;
    let _e120 = (_e118 >= _e119);
    phi_491_ = _e120;
    if !(_e120) {
        let _e122 = (*worldDepth_1);
        let _e123 = (*modelDepth);
        let _e125 = (*worldDepth_1);
        let _e126 = z;
        phi_491_ = ((_e122 > _e123) && (_e125 < _e126));
    }
    let _e130 = phi_491_;
    if _e130 {
        let _e131 = world_1;
        return _e131;
    }
    let _e132 = (*receiver_1);
    let _e133 = (*modelDepth);
    gap = ((_e132 - _e133) * 8192f);
    let _e136 = world_1;
    let _e137 = gap;
    return (_e136 * (0.48f + (0.52f * smoothstep(80f, 112f, _e137))));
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

    let _e140 = (*receiver_2);
    let _e141 = (*bias_2);
    z_1 = (_e140 - _e141);
    let _e143 = (*d00_);
    let _e144 = z_1;
    let _e146 = (*d10_);
    let _e147 = z_1;
    let _e150 = (*d01_);
    let _e151 = z_1;
    let _e154 = (*d11_);
    let _e155 = z_1;
    if ((((_e143 >= _e144) && (_e146 >= _e147)) && (_e150 >= _e151)) && (_e154 >= _e155)) {
        let _e158 = (*worldDepth_2);
        let _e159 = z_1;
        return select(1f, 0.88f, (_e158 < _e159));
    }
    let _e162 = (*worldDepth_2);
    param_5 = _e162;
    let _e163 = (*d00_);
    param_6 = _e163;
    let _e164 = (*receiver_2);
    param_7 = _e164;
    let _e165 = (*bias_2);
    param_8 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e166;
    let _e167 = (*worldDepth_2);
    param_9 = _e167;
    let _e168 = (*d10_);
    param_10 = _e168;
    let _e169 = (*receiver_2);
    param_11 = _e169;
    let _e170 = (*bias_2);
    param_12 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e171;
    let _e172 = (*worldDepth_2);
    param_13 = _e172;
    let _e173 = (*d01_);
    param_14 = _e173;
    let _e174 = (*receiver_2);
    param_15 = _e174;
    let _e175 = (*bias_2);
    param_16 = _e175;
    let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e176;
    let _e177 = (*worldDepth_2);
    param_17 = _e177;
    let _e178 = (*d11_);
    param_18 = _e178;
    let _e179 = (*receiver_2);
    param_19 = _e179;
    let _e180 = (*bias_2);
    param_20 = _e180;
    let _e181 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e181;
    let _e182 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e182);
    let _e184 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e184);
    let _e186 = a;
    let _e187 = b;
    let _e188 = a;
    let _e190 = (*x);
    row0_ = (_e186 + ((_e187 - _e188) * _e190));
    let _e193 = c;
    let _e194 = d;
    let _e195 = c;
    let _e197 = (*x);
    row1_ = (_e193 + ((_e194 - _e195) * _e197));
    let _e200 = row0_;
    let _e201 = row1_;
    let _e202 = row0_;
    let _e204 = (*y);
    mean = (_e200 + ((_e201 - _e202) * _e204));
    let _e207 = a;
    let _e208 = a;
    let _e210 = b;
    let _e211 = b;
    let _e213 = a;
    let _e214 = a;
    let _e217 = (*x);
    sq0_ = ((_e207 * _e208) + (((_e210 * _e211) - (_e213 * _e214)) * _e217));
    let _e220 = c;
    let _e221 = c;
    let _e223 = d;
    let _e224 = d;
    let _e226 = c;
    let _e227 = c;
    let _e230 = (*x);
    sq1_ = ((_e220 * _e221) + (((_e223 * _e224) - (_e226 * _e227)) * _e230));
    let _e233 = sq0_;
    let _e234 = sq1_;
    let _e235 = sq0_;
    let _e237 = (*y);
    let _e240 = mean;
    let _e241 = mean;
    variance = ((_e233 + ((_e234 - _e235) * _e237)) - (_e240 * _e241));
    let _e244 = mean;
    let _e245 = variance;
    return (_e244 - (1.75f * _e245));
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

    let _e118 = (*q);
    let _e124 = textureLoad(shadowMap, vec2<i32>(_e118.x, _e118.y), i32(_e118.z), 0i);
    let _e125 = (*q);
    let _e126 = (_e125 + vec3<i32>(1i, 0i, 0i));
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*q);
    let _e134 = (_e133 + vec3<i32>(0i, 1i, 0i));
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*q);
    let _e142 = (_e141 + vec3<i32>(1i, 1i, 0i));
    let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
    let _e149 = (*world_2);
    param_21 = _e149;
    param_22 = _e124.x;
    param_23 = _e132.x;
    param_24 = _e140.x;
    param_25 = _e148.x;
    let _e155 = (*f)[0u];
    param_26 = _e155;
    let _e157 = (*f)[1u];
    param_27 = _e157;
    let _e158 = (*z_2);
    param_28 = _e158;
    let _e159 = (*bias_3);
    param_29 = _e159;
    let _e160 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e160;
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
        let _e132 = c_1;
        if (_e132 < 3i) {
            let _e134 = c_1;
            let _e137 = unnamed.cascadeMVP[_e134];
            let _e138 = (*worldPos);
            p = (_e137 * vec4<f32>(_e138.x, _e138.y, _e138.z, 1f)).xyz;
            let _e146 = p[0u];
            let _e149 = p[1u];
            let _e152 = (max(abs(_e146), abs(_e149)) >= 0.99f);
            phi_765_ = _e152;
            if !(_e152) {
                let _e155 = p[2u];
                phi_765_ = (_e155 <= 0f);
            }
            let _e158 = phi_765_;
            phi_772_ = _e158;
            if !(_e158) {
                let _e161 = p[2u];
                phi_772_ = (_e161 >= 1f);
            }
            let _e164 = phi_772_;
            if _e164 {
                continue;
            }
            let _e165 = c_1;
            (*outCascade) = _e165;
            let _e166 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e166).y;
            let _e169 = p;
            let _e173 = edge;
            texel = ((_e169.xy + vec2(1f)) * (0.5f * f32(_e173)));
            let _e177 = texel;
            let _e178 = vec2<i32>(_e177);
            let _e179 = c_1;
            let _e182 = vec3<i32>(_e178.x, _e178.y, _e179);
            let _e188 = textureLoad(shadowMap, vec2<i32>(_e182.x, _e182.y), i32(_e182.z), 0i);
            world_3 = _e188.x;
            let _e190 = texel;
            let _e193 = vec2<i32>((_e190 - vec2(0.5f)));
            let _e194 = c_1;
            let _e198 = edge;
            q_1 = (vec3<i32>(_e193.x, _e193.y, _e194) + vec3<i32>(_e198, 0i, 0i));
            let _e201 = texel;
            f_1 = fract((_e201 - vec2(0.5f)));
            let _e205 = c_1;
            let _e206 = c_1;
            bias_4 = ((1.5f + (f32((_e205 * _e206)) * 2f)) / 8192f);
            let _e212 = q_1;
            param_30 = _e212;
            let _e213 = f_1;
            param_31 = _e213;
            let _e214 = world_3;
            param_32 = _e214;
            let _e216 = p[2u];
            param_33 = _e216;
            let _e217 = bias_4;
            param_34 = _e217;
            let _e218 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e218;
            let _e221 = unnamed.cascadeSplits[3u];
            if (_e221 <= 0f) {
                let _e223 = opaque_1;
                return _e223;
            }
            let _e224 = q_1;
            let _e225 = edge;
            param_35 = (_e224 + vec3<i32>(_e225, 0i, 0i));
            let _e228 = f_1;
            param_36 = _e228;
            let _e229 = world_3;
            param_37 = _e229;
            let _e231 = p[2u];
            param_38 = _e231;
            let _e232 = bias_4;
            param_39 = _e232;
            let _e233 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e233;
            let _e234 = opaque_1;
            param_40 = _e234;
            let _e235 = shell_1;
            param_41 = _e235;
            let _e236 = world_3;
            param_42 = _e236;
            let _e238 = p[2u];
            param_43 = _e238;
            let _e239 = bias_4;
            param_44 = _e239;
            let _e240 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e240;
        } else {
            break;
        }
        continuing {
            let _e241 = c_1;
            c_1 = (_e241 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e110 = (*rgb);
    let _e111 = shadowData_1;
    param_45 = _e111.xyz;
    let _e114 = shadowData_1[3u];
    param_46 = _e114;
    let _e115 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e116 = param_47;
    ignoredCascade = _e116;
    return (_e110 * _e115);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;

    if override_type_3_ {
        let _e109 = (*rgb_1);
        param_48 = _e109;
        let _e110 = frag_tex_coord0_1;
        param_49 = _e110;
        let _e111 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e111;
    }
    if override_type_3_1 {
        let _e112 = (*rgb_1);
        param_50 = _e112;
        let _e113 = frag_tex_coord1_1;
        param_51 = _e113;
        let _e114 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e114;
    }
    let _e115 = (*rgb_1);
    return _e115;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e107 = (*rgb_2);
    let _e110 = unnamed.worldLightParams[0u];
    boosted = (_e107 * _e110);
    let _e113 = boosted[0u];
    let _e115 = boosted[1u];
    let _e117 = boosted[2u];
    peak = max(_e113, max(_e115, _e117));
    let _e120 = peak;
    if (_e120 > 1f) {
        let _e122 = peak;
        let _e123 = boosted;
        boosted = (_e123 / vec3(_e122));
    }
    let _e126 = boosted;
    return _e126;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e108 = (*c_2);
    (*c_2) = max(_e108, vec3<f32>(0f, 0f, 0f));
    let _e110 = (*c_2);
    cutoff = (_e110 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e112 = (*c_2);
    lo = (_e112 / vec3(12.92f));
    let _e115 = (*c_2);
    hi = pow(((_e115 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e120 = hi;
    let _e121 = lo;
    let _e122 = cutoff;
    return mix(_e120, _e121, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e122));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e120 = (*role);
    let _e122 = (*role);
    let _e127 = unnamed.packed_indices[(_e120 / 4u)][(_e122 % 4u)];
    let _e132 = (*uv);
    let _e133 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    c_3 = _e133;
    let _e134 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e134))) == 0i) {
        let _e139 = c_3;
        param_52 = _e139.xyz;
        let _e141 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e141.x;
        c_3[1u] = _e141.y;
        c_3[2u] = _e141.z;
    }
    let _e148 = (*slot);
    if (lightmap_slot == (_e148 + 1i)) {
        let _e151 = c_3;
        param_53 = _e151.xyz;
        let _e153 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e153.x;
        c_3[1u] = _e153.y;
        c_3[2u] = _e153.z;
    }
    let _e160 = c_3;
    return _e160;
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
    var frag_color: vec4<f32>;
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

    let _e129 = unnamed.packed_indices[0i][3u];
    let _e135 = unnamed.packed_indices[0i][3u];
    let _e140 = fog_tex_coord_1;
    let _e141 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e135 >> bitcast<u32>(12i)) & 255u)], _e140);
    fog = _e141;
    param_54 = 0u;
    let _e142 = frag_tex_coord0_1;
    param_55 = _e142;
    param_56 = 0i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor0_ = _e143;
    param_57 = 1u;
    let _e144 = frag_tex_coord1_1;
    param_58 = _e144;
    param_59 = 1i;
    let _e145 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor1_ = _e145;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e150 = sampledColor0_;
    let _e151 = frag_color;
    color0_ = (_e150 * _e151);
    if override_type_3_2 {
        let _e153 = sampledColor1_;
        color1_ = _e153;
        let _e154 = color0_;
        let _e156 = color1_;
        let _e158 = (_e154.xyz + _e156.xyz);
        let _e160 = color0_[3u];
        let _e162 = color1_[3u];
        base = vec4<f32>(_e158.x, _e158.y, _e158.z, (_e160 * _e162));
    } else {
        if override_type_3_3 {
            let _e168 = sampledColor1_;
            let _e169 = frag_color;
            color1_1 = (_e168 * _e169);
            let _e171 = color0_;
            let _e173 = color1_1;
            let _e175 = (_e171.xyz + _e173.xyz);
            let _e177 = color0_[3u];
            let _e179 = color1_1[3u];
            base = vec4<f32>(_e175.x, _e175.y, _e175.z, (_e177 * _e179));
        } else {
            let _e185 = sampledColor1_;
            let _e186 = frag_color;
            color1_2 = (_e185 * _e186);
            let _e188 = color0_;
            let _e190 = color1_2;
            let _e192 = (_e188.xyz * _e190.xyz);
            base[0u] = _e192.x;
            base[1u] = _e192.y;
            base[2u] = _e192.z;
            let _e200 = color0_[3u];
            let _e202 = color1_2[3u];
            base[3u] = (_e200 * _e202);
        }
    }
    let _e205 = base;
    param_60 = _e205.xyz;
    let _e207 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_60));
    base[0u] = _e207.x;
    base[1u] = _e207.y;
    base[2u] = _e207.z;
    if override_type_3_4 {
        let _e216 = unnamed.worldLightParams[1u];
        wetness = clamp(_e216, 0f, 1f);
        let _e220 = unnamed.worldLightParams[2u];
        frost = clamp(_e220, 0f, 1f);
        let _e222 = base;
        luminance = dot(_e222.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e225 = wetness;
        let _e227 = base;
        let _e229 = (_e227.xyz * mix(1f, 0.82f, _e225));
        base[0u] = _e229.x;
        base[1u] = _e229.y;
        base[2u] = _e229.z;
        let _e236 = base;
        let _e238 = luminance;
        let _e240 = luminance;
        let _e242 = luminance;
        let _e244 = frost;
        let _e247 = mix(_e236.xyz, vec3<f32>((_e238 * 0.88f), (_e240 * 0.94f), _e242), vec3((_e244 * 0.55f)));
        base[0u] = _e247.x;
        base[1u] = _e247.y;
        base[2u] = _e247.z;
    }
    let _e256 = unnamed.materialFactors[0u];
    if (_e256 >= 0f) {
        let _e259 = unnamed.materialBaseColor;
        let _e260 = base;
        base = (_e260 * _e259);
    }
    let _e262 = color0_;
    let _e265 = unnamed.emissionRadiance;
    let _e268 = base;
    let _e270 = (_e268.xyz + (_e262.xyz * _e265.xyz));
    base[0u] = _e270.x;
    base[1u] = _e270.y;
    base[2u] = _e270.z;
    let _e277 = wired_advanced_fog_enabled_u0028_();
    if _e277 {
        let _e278 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e278;
        if override_type_3_5 {
            let _e279 = fogAmount;
            let _e281 = base;
            let _e283 = (_e281.xyz * (1f - _e279));
            base[0u] = _e283.x;
            base[1u] = _e283.y;
            base[2u] = _e283.z;
        } else {
            if override_type_3_6 {
                let _e290 = fogAmount;
                let _e292 = base;
                base = (_e292 * (1f - _e290));
            } else {
                if override_type_3_7 {
                    let _e294 = fogAmount;
                    let _e297 = base[3u];
                    base[3u] = (_e297 * (1f - _e294));
                } else {
                    let _e300 = base;
                    let _e303 = unnamed.advancedFogColorDensity;
                    let _e305 = fogAmount;
                    let _e307 = mix(_e300.xyz, _e303.xyz, vec3(_e305));
                    base[0u] = _e307.x;
                    base[1u] = _e307.y;
                    base[2u] = _e307.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e314 = base;
            let _e317 = fog[3u];
            let _e319 = (_e314.xyz * (1f - _e317));
            base[0u] = _e319.x;
            base[1u] = _e319.y;
            base[2u] = _e319.z;
        } else {
            if override_type_3_9 {
                let _e326 = base;
                let _e328 = fog[3u];
                base = (_e326 * (1f - _e328));
            } else {
                if override_type_3_10 {
                    let _e332 = base[3u];
                    let _e334 = fog[3u];
                    base[3u] = (_e332 * (1f - _e334));
                } else {
                    let _e338 = base;
                    let _e339 = fog;
                    let _e341 = unnamed.fogColor;
                    let _e344 = fog[3u];
                    base = mix(_e338, (_e339 * _e341), vec4(_e344));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e348 = base[3u];
        if (_e348 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e350 = base;
            let _e352 = base;
            if (dot(_e350.xyz, _e352.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e356 = base;
    out_color = _e356;
    param_61 = 1f;
    let _e357 = base;
    param_62 = _e357;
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
