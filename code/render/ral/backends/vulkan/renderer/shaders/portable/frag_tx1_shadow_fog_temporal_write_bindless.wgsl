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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e104 = (*value);
    let _e105 = (*value);
    let _e107 = all((_e104 == _e105));
    phi_130_ = _e107;
    if _e107 {
        let _e108 = (*value);
        phi_130_ = all((abs(_e108) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e113 = phi_130_;
    return _e113;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e104 = (*value_1);
    let _e105 = (*value_1);
    let _e107 = all((_e104 == _e105));
    phi_115_ = _e107;
    if _e107 {
        let _e108 = (*value_1);
        phi_115_ = all((abs(_e108) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e113 = phi_115_;
    return _e113;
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
    let _e115 = temporalOutcome_1;
    let _e116 = (_e115 != 1u);
    phi_154_ = _e116;
    if !(_e116) {
        let _e118 = temporalCurrentClip_1;
        param = _e118;
        let _e119 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e119);
    }
    let _e122 = phi_154_;
    phi_163_ = _e122;
    if !(_e122) {
        let _e124 = temporalPreviousClip_1;
        param_1 = _e124;
        let _e125 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e125);
    }
    let _e128 = phi_163_;
    phi_173_ = _e128;
    if !(_e128) {
        let _e131 = temporalCurrentClip_1[3u];
        phi_173_ = (_e131 <= 0.000001f);
    }
    let _e134 = phi_173_;
    phi_180_ = _e134;
    if !(_e134) {
        let _e137 = temporalPreviousClip_1[3u];
        phi_180_ = (_e137 <= 0.000001f);
    }
    let _e140 = phi_180_;
    if _e140 {
        return;
    }
    let _e141 = temporalCurrentClip_1;
    let _e144 = temporalCurrentClip_1[3u];
    currentNdc = (_e141.xy / vec2(_e144));
    let _e147 = temporalPreviousClip_1;
    let _e150 = temporalPreviousClip_1[3u];
    previousNdc = (_e147.xy / vec2(_e150));
    let _e153 = currentNdc;
    param_2 = _e153;
    let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e155 = !(_e154);
    phi_209_ = _e155;
    if !(_e155) {
        let _e157 = previousNdc;
        param_3 = _e157;
        let _e158 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e158);
    }
    let _e161 = phi_209_;
    if _e161 {
        return;
    }
    let _e162 = currentNdc;
    currentUv = ((_e162 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e165 = previousNdc;
    previousUv = ((_e165 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e168 = currentUv;
    let _e169 = previousUv;
    velocity = (_e168 - _e169);
    let _e171 = velocity;
    param_4 = _e171;
    let _e172 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e172) {
        return;
    }
    let _e174 = velocity;
    out_temporal_velocity = _e174;
    let _e175 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e175, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e106 + 0.5f));
    let _e111 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e113 = fogType;
    let _e116 = fogType;
    return (((_e111 > 0.5f) && (_e113 >= 1i)) && (_e116 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e106 = wired_advanced_fog_enabled_u0028_();
    if !(_e106) {
        return 0f;
    }
    let _e109 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e109, 0.000001f));
    let _e114 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e114 + 0.5f));
    let _e117 = fogType_1;
    if (_e117 == 1i) {
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e121 <= 0f) {
            return 0f;
        }
        let _e123 = viewDepth;
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e123 / _e126), 0f, 1f);
    }
    let _e131 = unnamed.advancedFogColorDensity[3u];
    let _e133 = viewDepth;
    opticalDepth = (max(_e131, 0f) * _e133);
    let _e135 = fogType_1;
    if (_e135 == 2i) {
        let _e137 = opticalDepth;
        return clamp((1f - exp(-(_e137))), 0f, 1f);
    }
    let _e142 = opticalDepth;
    let _e143 = opticalDepth;
    return clamp((1f - exp(-((_e142 * _e143)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e110 = (*worldDepth);
    let _e111 = (*receiver);
    let _e112 = (*bias);
    world = select(1f, 0.88f, (_e110 < (_e111 - _e112)));
    let _e116 = world;
    let _e117 = (*shell);
    let _e118 = world;
    filtered = (_e116 + ((_e117 - _e118) * 0.35f));
    let _e122 = (*opaque);
    let _e123 = filtered;
    let _e125 = (*opaque);
    let _e126 = filtered;
    return select(_e126, _e125, (_e122 < _e123));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e110 = (*receiver_1);
    let _e111 = (*bias_1);
    z = (_e110 - _e111);
    let _e113 = (*worldDepth_1);
    let _e114 = z;
    world_1 = select(1f, 0.88f, (_e113 < _e114));
    let _e117 = (*modelDepth);
    let _e118 = z;
    let _e119 = (_e117 >= _e118);
    phi_491_ = _e119;
    if !(_e119) {
        let _e121 = (*worldDepth_1);
        let _e122 = (*modelDepth);
        let _e124 = (*worldDepth_1);
        let _e125 = z;
        phi_491_ = ((_e121 > _e122) && (_e124 < _e125));
    }
    let _e129 = phi_491_;
    if _e129 {
        let _e130 = world_1;
        return _e130;
    }
    let _e131 = (*receiver_1);
    let _e132 = (*modelDepth);
    gap = ((_e131 - _e132) * 8192f);
    let _e135 = world_1;
    let _e136 = gap;
    return (_e135 * (0.48f + (0.52f * smoothstep(80f, 112f, _e136))));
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

    let _e139 = (*receiver_2);
    let _e140 = (*bias_2);
    z_1 = (_e139 - _e140);
    let _e142 = (*d00_);
    let _e143 = z_1;
    let _e145 = (*d10_);
    let _e146 = z_1;
    let _e149 = (*d01_);
    let _e150 = z_1;
    let _e153 = (*d11_);
    let _e154 = z_1;
    if ((((_e142 >= _e143) && (_e145 >= _e146)) && (_e149 >= _e150)) && (_e153 >= _e154)) {
        let _e157 = (*worldDepth_2);
        let _e158 = z_1;
        return select(1f, 0.88f, (_e157 < _e158));
    }
    let _e161 = (*worldDepth_2);
    param_5 = _e161;
    let _e162 = (*d00_);
    param_6 = _e162;
    let _e163 = (*receiver_2);
    param_7 = _e163;
    let _e164 = (*bias_2);
    param_8 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e165;
    let _e166 = (*worldDepth_2);
    param_9 = _e166;
    let _e167 = (*d10_);
    param_10 = _e167;
    let _e168 = (*receiver_2);
    param_11 = _e168;
    let _e169 = (*bias_2);
    param_12 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e170;
    let _e171 = (*worldDepth_2);
    param_13 = _e171;
    let _e172 = (*d01_);
    param_14 = _e172;
    let _e173 = (*receiver_2);
    param_15 = _e173;
    let _e174 = (*bias_2);
    param_16 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e175;
    let _e176 = (*worldDepth_2);
    param_17 = _e176;
    let _e177 = (*d11_);
    param_18 = _e177;
    let _e178 = (*receiver_2);
    param_19 = _e178;
    let _e179 = (*bias_2);
    param_20 = _e179;
    let _e180 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e180;
    let _e181 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e181);
    let _e183 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e183);
    let _e185 = a;
    let _e186 = b;
    let _e187 = a;
    let _e189 = (*x);
    row0_ = (_e185 + ((_e186 - _e187) * _e189));
    let _e192 = c;
    let _e193 = d;
    let _e194 = c;
    let _e196 = (*x);
    row1_ = (_e192 + ((_e193 - _e194) * _e196));
    let _e199 = row0_;
    let _e200 = row1_;
    let _e201 = row0_;
    let _e203 = (*y);
    mean = (_e199 + ((_e200 - _e201) * _e203));
    let _e206 = a;
    let _e207 = a;
    let _e209 = b;
    let _e210 = b;
    let _e212 = a;
    let _e213 = a;
    let _e216 = (*x);
    sq0_ = ((_e206 * _e207) + (((_e209 * _e210) - (_e212 * _e213)) * _e216));
    let _e219 = c;
    let _e220 = c;
    let _e222 = d;
    let _e223 = d;
    let _e225 = c;
    let _e226 = c;
    let _e229 = (*x);
    sq1_ = ((_e219 * _e220) + (((_e222 * _e223) - (_e225 * _e226)) * _e229));
    let _e232 = sq0_;
    let _e233 = sq1_;
    let _e234 = sq0_;
    let _e236 = (*y);
    let _e239 = mean;
    let _e240 = mean;
    variance = ((_e232 + ((_e233 - _e234) * _e236)) - (_e239 * _e240));
    let _e243 = mean;
    let _e244 = variance;
    return (_e243 - (1.75f * _e244));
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

    let _e117 = (*q);
    let _e123 = textureLoad(shadowMap, vec2<i32>(_e117.x, _e117.y), i32(_e117.z), 0i);
    let _e124 = (*q);
    let _e125 = (_e124 + vec3<i32>(1i, 0i, 0i));
    let _e131 = textureLoad(shadowMap, vec2<i32>(_e125.x, _e125.y), i32(_e125.z), 0i);
    let _e132 = (*q);
    let _e133 = (_e132 + vec3<i32>(0i, 1i, 0i));
    let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
    let _e140 = (*q);
    let _e141 = (_e140 + vec3<i32>(1i, 1i, 0i));
    let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
    let _e148 = (*world_2);
    param_21 = _e148;
    param_22 = _e123.x;
    param_23 = _e131.x;
    param_24 = _e139.x;
    param_25 = _e147.x;
    let _e154 = (*f)[0u];
    param_26 = _e154;
    let _e156 = (*f)[1u];
    param_27 = _e156;
    let _e157 = (*z_2);
    param_28 = _e157;
    let _e158 = (*bias_3);
    param_29 = _e158;
    let _e159 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e159;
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
        let _e131 = c_1;
        if (_e131 < 3i) {
            let _e133 = c_1;
            let _e136 = unnamed.cascadeMVP[_e133];
            let _e137 = (*worldPos);
            p = (_e136 * vec4<f32>(_e137.x, _e137.y, _e137.z, 1f)).xyz;
            let _e145 = p[0u];
            let _e148 = p[1u];
            let _e151 = (max(abs(_e145), abs(_e148)) >= 0.99f);
            phi_765_ = _e151;
            if !(_e151) {
                let _e154 = p[2u];
                phi_765_ = (_e154 <= 0f);
            }
            let _e157 = phi_765_;
            phi_772_ = _e157;
            if !(_e157) {
                let _e160 = p[2u];
                phi_772_ = (_e160 >= 1f);
            }
            let _e163 = phi_772_;
            if _e163 {
                continue;
            }
            let _e164 = c_1;
            (*outCascade) = _e164;
            let _e165 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e165).y;
            let _e168 = p;
            let _e172 = edge;
            texel = ((_e168.xy + vec2(1f)) * (0.5f * f32(_e172)));
            let _e176 = texel;
            let _e177 = vec2<i32>(_e176);
            let _e178 = c_1;
            let _e181 = vec3<i32>(_e177.x, _e177.y, _e178);
            let _e187 = textureLoad(shadowMap, vec2<i32>(_e181.x, _e181.y), i32(_e181.z), 0i);
            world_3 = _e187.x;
            let _e189 = texel;
            let _e192 = vec2<i32>((_e189 - vec2(0.5f)));
            let _e193 = c_1;
            let _e197 = edge;
            q_1 = (vec3<i32>(_e192.x, _e192.y, _e193) + vec3<i32>(_e197, 0i, 0i));
            let _e200 = texel;
            f_1 = fract((_e200 - vec2(0.5f)));
            let _e204 = c_1;
            let _e205 = c_1;
            bias_4 = ((1.5f + (f32((_e204 * _e205)) * 2f)) / 8192f);
            let _e211 = q_1;
            param_30 = _e211;
            let _e212 = f_1;
            param_31 = _e212;
            let _e213 = world_3;
            param_32 = _e213;
            let _e215 = p[2u];
            param_33 = _e215;
            let _e216 = bias_4;
            param_34 = _e216;
            let _e217 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e217;
            let _e220 = unnamed.cascadeSplits[3u];
            if (_e220 <= 0f) {
                let _e222 = opaque_1;
                return _e222;
            }
            let _e223 = q_1;
            let _e224 = edge;
            param_35 = (_e223 + vec3<i32>(_e224, 0i, 0i));
            let _e227 = f_1;
            param_36 = _e227;
            let _e228 = world_3;
            param_37 = _e228;
            let _e230 = p[2u];
            param_38 = _e230;
            let _e231 = bias_4;
            param_39 = _e231;
            let _e232 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e232;
            let _e233 = opaque_1;
            param_40 = _e233;
            let _e234 = shell_1;
            param_41 = _e234;
            let _e235 = world_3;
            param_42 = _e235;
            let _e237 = p[2u];
            param_43 = _e237;
            let _e238 = bias_4;
            param_44 = _e238;
            let _e239 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e239;
        } else {
            break;
        }
        continuing {
            let _e240 = c_1;
            c_1 = (_e240 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e109 = (*rgb);
    let _e110 = shadowData_1;
    param_45 = _e110.xyz;
    let _e113 = shadowData_1[3u];
    param_46 = _e113;
    let _e114 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e115 = param_47;
    ignoredCascade = _e115;
    return (_e109 * _e114);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;

    if override_type_3_ {
        let _e108 = (*rgb_1);
        param_48 = _e108;
        let _e109 = frag_tex_coord0_1;
        param_49 = _e109;
        let _e110 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e110;
    }
    if override_type_3_1 {
        let _e111 = (*rgb_1);
        param_50 = _e111;
        let _e112 = frag_tex_coord1_1;
        param_51 = _e112;
        let _e113 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e113;
    }
    let _e114 = (*rgb_1);
    return _e114;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e106 = (*rgb_2);
    let _e109 = unnamed.worldLightParams[0u];
    boosted = (_e106 * _e109);
    let _e112 = boosted[0u];
    let _e114 = boosted[1u];
    let _e116 = boosted[2u];
    peak = max(_e112, max(_e114, _e116));
    let _e119 = peak;
    if (_e119 > 1f) {
        let _e121 = peak;
        let _e122 = boosted;
        boosted = (_e122 / vec3(_e121));
    }
    let _e125 = boosted;
    return _e125;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e107 = (*c_2);
    (*c_2) = max(_e107, vec3<f32>(0f, 0f, 0f));
    let _e109 = (*c_2);
    cutoff = (_e109 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e111 = (*c_2);
    lo = (_e111 / vec3(12.92f));
    let _e114 = (*c_2);
    hi = pow(((_e114 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e119 = hi;
    let _e120 = lo;
    let _e121 = cutoff;
    return mix(_e119, _e120, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e121));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e119 = (*role);
    let _e121 = (*role);
    let _e126 = unnamed.packed_indices[(_e119 / 4u)][(_e121 % 4u)];
    let _e131 = (*uv);
    let _e132 = textureSample(wired_bindless_images[(_e116 & 4095u)], wired_bindless_samplers[((_e126 >> bitcast<u32>(12i)) & 255u)], _e131);
    c_3 = _e132;
    let _e133 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e133))) == 0i) {
        let _e138 = c_3;
        param_52 = _e138.xyz;
        let _e140 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e140.x;
        c_3[1u] = _e140.y;
        c_3[2u] = _e140.z;
    }
    let _e147 = (*slot);
    if (lightmap_slot == (_e147 + 1i)) {
        let _e150 = c_3;
        param_53 = _e150.xyz;
        let _e152 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e152.x;
        c_3[1u] = _e152.y;
        c_3[2u] = _e152.z;
    }
    let _e159 = c_3;
    return _e159;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_54: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor1_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_61: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_62: f32;
    var param_63: vec4<f32>;

    let _e129 = unnamed.packed_indices[0i][3u];
    let _e135 = unnamed.packed_indices[0i][3u];
    let _e140 = fog_tex_coord_1;
    let _e141 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e135 >> bitcast<u32>(12i)) & 255u)], _e140);
    fog = _e141;
    let _e142 = frag_color0In_1;
    param_54 = _e142.xyz;
    let _e144 = sRGBToLinear_u0028_vf3_u003b((&param_54));
    let _e146 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e144.x, _e144.y, _e144.z, _e146);
    param_55 = 0u;
    let _e151 = frag_tex_coord0_1;
    param_56 = _e151;
    param_57 = 0i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e152;
    param_58 = 1u;
    let _e153 = frag_tex_coord1_1;
    param_59 = _e153;
    param_60 = 1i;
    let _e154 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e154;
    let _e155 = sampledColor0_;
    let _e156 = frag_color0_;
    color0_ = (_e155 * _e156);
    if override_type_3_2 {
        let _e158 = sampledColor1_;
        color1_ = _e158;
        let _e159 = color0_;
        let _e161 = color1_;
        let _e163 = (_e159.xyz + _e161.xyz);
        let _e165 = color0_[3u];
        let _e167 = color1_[3u];
        base = vec4<f32>(_e163.x, _e163.y, _e163.z, (_e165 * _e167));
    } else {
        if override_type_3_3 {
            let _e173 = sampledColor1_;
            let _e174 = frag_color0_;
            color1_1 = (_e173 * _e174);
            let _e176 = color0_;
            let _e178 = color1_1;
            let _e180 = (_e176.xyz + _e178.xyz);
            let _e182 = color0_[3u];
            let _e184 = color1_1[3u];
            base = vec4<f32>(_e180.x, _e180.y, _e180.z, (_e182 * _e184));
        } else {
            let _e190 = sampledColor1_;
            color1_2 = _e190;
            let _e191 = color0_;
            let _e193 = color1_2;
            let _e195 = (_e191.xyz * _e193.xyz);
            base[0u] = _e195.x;
            base[1u] = _e195.y;
            base[2u] = _e195.z;
            let _e203 = color0_[3u];
            let _e205 = color1_2[3u];
            base[3u] = (_e203 * _e205);
        }
    }
    let _e208 = base;
    param_61 = _e208.xyz;
    let _e210 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e210.x;
    base[1u] = _e210.y;
    base[2u] = _e210.z;
    if override_type_3_4 {
        let _e219 = unnamed.worldLightParams[1u];
        wetness = clamp(_e219, 0f, 1f);
        let _e223 = unnamed.worldLightParams[2u];
        frost = clamp(_e223, 0f, 1f);
        let _e225 = base;
        luminance = dot(_e225.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e228 = wetness;
        let _e230 = base;
        let _e232 = (_e230.xyz * mix(1f, 0.82f, _e228));
        base[0u] = _e232.x;
        base[1u] = _e232.y;
        base[2u] = _e232.z;
        let _e239 = base;
        let _e241 = luminance;
        let _e243 = luminance;
        let _e245 = luminance;
        let _e247 = frost;
        let _e250 = mix(_e239.xyz, vec3<f32>((_e241 * 0.88f), (_e243 * 0.94f), _e245), vec3((_e247 * 0.55f)));
        base[0u] = _e250.x;
        base[1u] = _e250.y;
        base[2u] = _e250.z;
    }
    let _e259 = unnamed.materialFactors[0u];
    if (_e259 >= 0f) {
        let _e262 = unnamed.materialBaseColor;
        let _e263 = base;
        base = (_e263 * _e262);
    }
    let _e265 = color0_;
    let _e268 = unnamed.emissionRadiance;
    let _e271 = base;
    let _e273 = (_e271.xyz + (_e265.xyz * _e268.xyz));
    base[0u] = _e273.x;
    base[1u] = _e273.y;
    base[2u] = _e273.z;
    let _e280 = wired_advanced_fog_enabled_u0028_();
    if _e280 {
        let _e281 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e281;
        if override_type_3_5 {
            let _e282 = fogAmount;
            let _e284 = base;
            let _e286 = (_e284.xyz * (1f - _e282));
            base[0u] = _e286.x;
            base[1u] = _e286.y;
            base[2u] = _e286.z;
        } else {
            if override_type_3_6 {
                let _e293 = fogAmount;
                let _e295 = base;
                base = (_e295 * (1f - _e293));
            } else {
                if override_type_3_7 {
                    let _e297 = fogAmount;
                    let _e300 = base[3u];
                    base[3u] = (_e300 * (1f - _e297));
                } else {
                    let _e303 = base;
                    let _e306 = unnamed.advancedFogColorDensity;
                    let _e308 = fogAmount;
                    let _e310 = mix(_e303.xyz, _e306.xyz, vec3(_e308));
                    base[0u] = _e310.x;
                    base[1u] = _e310.y;
                    base[2u] = _e310.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e317 = base;
            let _e320 = fog[3u];
            let _e322 = (_e317.xyz * (1f - _e320));
            base[0u] = _e322.x;
            base[1u] = _e322.y;
            base[2u] = _e322.z;
        } else {
            if override_type_3_9 {
                let _e329 = base;
                let _e331 = fog[3u];
                base = (_e329 * (1f - _e331));
            } else {
                if override_type_3_10 {
                    let _e335 = base[3u];
                    let _e337 = fog[3u];
                    base[3u] = (_e335 * (1f - _e337));
                } else {
                    let _e341 = base;
                    let _e342 = fog;
                    let _e344 = unnamed.fogColor;
                    let _e347 = fog[3u];
                    base = mix(_e341, (_e342 * _e344), vec4(_e347));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e351 = base[3u];
        if (_e351 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e353 = base;
            let _e355 = base;
            if (dot(_e353.xyz, _e355.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e359 = base;
    out_color = _e359;
    param_62 = 1f;
    let _e360 = base;
    param_63 = _e360;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_62), (&param_63));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
