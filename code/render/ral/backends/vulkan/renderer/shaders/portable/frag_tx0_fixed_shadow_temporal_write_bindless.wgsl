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
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e91 = (*value);
    let _e92 = (*value);
    let _e94 = all((_e91 == _e92));
    phi_134_ = _e94;
    if _e94 {
        let _e95 = (*value);
        phi_134_ = all((abs(_e95) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e100 = phi_134_;
    return _e100;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e91 = (*value_1);
    let _e92 = (*value_1);
    let _e94 = all((_e91 == _e92));
    phi_119_ = _e94;
    if _e94 {
        let _e95 = (*value_1);
        phi_119_ = all((abs(_e95) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e100 = phi_119_;
    return _e100;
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
    var phi_158_: bool;
    var phi_167_: bool;
    var phi_177_: bool;
    var phi_184_: bool;
    var phi_213_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e102 = temporalOutcome_1;
    let _e103 = (_e102 != 1u);
    phi_158_ = _e103;
    if !(_e103) {
        let _e105 = temporalCurrentClip_1;
        param = _e105;
        let _e106 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e106);
    }
    let _e109 = phi_158_;
    phi_167_ = _e109;
    if !(_e109) {
        let _e111 = temporalPreviousClip_1;
        param_1 = _e111;
        let _e112 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e112);
    }
    let _e115 = phi_167_;
    phi_177_ = _e115;
    if !(_e115) {
        let _e118 = temporalCurrentClip_1[3u];
        phi_177_ = (_e118 <= 0.000001f);
    }
    let _e121 = phi_177_;
    phi_184_ = _e121;
    if !(_e121) {
        let _e124 = temporalPreviousClip_1[3u];
        phi_184_ = (_e124 <= 0.000001f);
    }
    let _e127 = phi_184_;
    if _e127 {
        return;
    }
    let _e128 = temporalCurrentClip_1;
    let _e131 = temporalCurrentClip_1[3u];
    currentNdc = (_e128.xy / vec2(_e131));
    let _e134 = temporalPreviousClip_1;
    let _e137 = temporalPreviousClip_1[3u];
    previousNdc = (_e134.xy / vec2(_e137));
    let _e140 = currentNdc;
    param_2 = _e140;
    let _e141 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e142 = !(_e141);
    phi_213_ = _e142;
    if !(_e142) {
        let _e144 = previousNdc;
        param_3 = _e144;
        let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e145);
    }
    let _e148 = phi_213_;
    if _e148 {
        return;
    }
    let _e149 = currentNdc;
    currentUv = ((_e149 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e152 = previousNdc;
    previousUv = ((_e152 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e155 = currentUv;
    let _e156 = previousUv;
    velocity = (_e155 - _e156);
    let _e158 = velocity;
    param_4 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e159) {
        return;
    }
    let _e161 = velocity;
    out_temporal_velocity = _e161;
    let _e162 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e162, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e93 + 0.5f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e100 = fogType;
    let _e103 = fogType;
    return (((_e98 > 0.5f) && (_e100 >= 1i)) && (_e103 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e93 = wired_advanced_fog_enabled_u0028_();
    if !(_e93) {
        return 0f;
    }
    let _e96 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e96, 0.000001f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e101 + 0.5f));
    let _e104 = fogType_1;
    if (_e104 == 1i) {
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e108 <= 0f) {
            return 0f;
        }
        let _e110 = viewDepth;
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e110 / _e113), 0f, 1f);
    }
    let _e118 = unnamed.advancedFogColorDensity[3u];
    let _e120 = viewDepth;
    opticalDepth = (max(_e118, 0f) * _e120);
    let _e122 = fogType_1;
    if (_e122 == 2i) {
        let _e124 = opticalDepth;
        return clamp((1f - exp(-(_e124))), 0f, 1f);
    }
    let _e129 = opticalDepth;
    let _e130 = opticalDepth;
    return clamp((1f - exp(-((_e129 * _e130)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e97 = (*worldDepth);
    let _e98 = (*receiver);
    let _e99 = (*bias);
    world = select(1f, 0.88f, (_e97 < (_e98 - _e99)));
    let _e103 = world;
    let _e104 = (*shell);
    let _e105 = world;
    filtered = (_e103 + ((_e104 - _e105) * 0.35f));
    let _e109 = (*opaque);
    let _e110 = filtered;
    let _e112 = (*opaque);
    let _e113 = filtered;
    return select(_e113, _e112, (_e109 < _e110));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e97 = (*receiver_1);
    let _e98 = (*bias_1);
    z = (_e97 - _e98);
    let _e100 = (*worldDepth_1);
    let _e101 = z;
    world_1 = select(1f, 0.88f, (_e100 < _e101));
    let _e104 = (*modelDepth);
    let _e105 = z;
    let _e106 = (_e104 >= _e105);
    phi_499_ = _e106;
    if !(_e106) {
        let _e108 = (*worldDepth_1);
        let _e109 = (*modelDepth);
        let _e111 = (*worldDepth_1);
        let _e112 = z;
        phi_499_ = ((_e108 > _e109) && (_e111 < _e112));
    }
    let _e116 = phi_499_;
    if _e116 {
        let _e117 = world_1;
        return _e117;
    }
    let _e118 = (*receiver_1);
    let _e119 = (*modelDepth);
    gap = ((_e118 - _e119) * 8192f);
    let _e122 = world_1;
    let _e123 = gap;
    return (_e122 * (0.48f + (0.52f * smoothstep(80f, 112f, _e123))));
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

    let _e126 = (*receiver_2);
    let _e127 = (*bias_2);
    z_1 = (_e126 - _e127);
    let _e129 = (*d00_);
    let _e130 = z_1;
    let _e132 = (*d10_);
    let _e133 = z_1;
    let _e136 = (*d01_);
    let _e137 = z_1;
    let _e140 = (*d11_);
    let _e141 = z_1;
    if ((((_e129 >= _e130) && (_e132 >= _e133)) && (_e136 >= _e137)) && (_e140 >= _e141)) {
        let _e144 = (*worldDepth_2);
        let _e145 = z_1;
        return select(1f, 0.88f, (_e144 < _e145));
    }
    let _e148 = (*worldDepth_2);
    param_5 = _e148;
    let _e149 = (*d00_);
    param_6 = _e149;
    let _e150 = (*receiver_2);
    param_7 = _e150;
    let _e151 = (*bias_2);
    param_8 = _e151;
    let _e152 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e152;
    let _e153 = (*worldDepth_2);
    param_9 = _e153;
    let _e154 = (*d10_);
    param_10 = _e154;
    let _e155 = (*receiver_2);
    param_11 = _e155;
    let _e156 = (*bias_2);
    param_12 = _e156;
    let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e157;
    let _e158 = (*worldDepth_2);
    param_13 = _e158;
    let _e159 = (*d01_);
    param_14 = _e159;
    let _e160 = (*receiver_2);
    param_15 = _e160;
    let _e161 = (*bias_2);
    param_16 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e162;
    let _e163 = (*worldDepth_2);
    param_17 = _e163;
    let _e164 = (*d11_);
    param_18 = _e164;
    let _e165 = (*receiver_2);
    param_19 = _e165;
    let _e166 = (*bias_2);
    param_20 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e167;
    let _e168 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e168);
    let _e170 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e170);
    let _e172 = a;
    let _e173 = b;
    let _e174 = a;
    let _e176 = (*x);
    row0_ = (_e172 + ((_e173 - _e174) * _e176));
    let _e179 = c;
    let _e180 = d;
    let _e181 = c;
    let _e183 = (*x);
    row1_ = (_e179 + ((_e180 - _e181) * _e183));
    let _e186 = row0_;
    let _e187 = row1_;
    let _e188 = row0_;
    let _e190 = (*y);
    mean = (_e186 + ((_e187 - _e188) * _e190));
    let _e193 = a;
    let _e194 = a;
    let _e196 = b;
    let _e197 = b;
    let _e199 = a;
    let _e200 = a;
    let _e203 = (*x);
    sq0_ = ((_e193 * _e194) + (((_e196 * _e197) - (_e199 * _e200)) * _e203));
    let _e206 = c;
    let _e207 = c;
    let _e209 = d;
    let _e210 = d;
    let _e212 = c;
    let _e213 = c;
    let _e216 = (*x);
    sq1_ = ((_e206 * _e207) + (((_e209 * _e210) - (_e212 * _e213)) * _e216));
    let _e219 = sq0_;
    let _e220 = sq1_;
    let _e221 = sq0_;
    let _e223 = (*y);
    let _e226 = mean;
    let _e227 = mean;
    variance = ((_e219 + ((_e220 - _e221) * _e223)) - (_e226 * _e227));
    let _e230 = mean;
    let _e231 = variance;
    return (_e230 - (1.75f * _e231));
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

    let _e104 = (*q);
    let _e110 = textureLoad(shadowMap, vec2<i32>(_e104.x, _e104.y), i32(_e104.z), 0i);
    let _e111 = (*q);
    let _e112 = (_e111 + vec3<i32>(1i, 0i, 0i));
    let _e118 = textureLoad(shadowMap, vec2<i32>(_e112.x, _e112.y), i32(_e112.z), 0i);
    let _e119 = (*q);
    let _e120 = (_e119 + vec3<i32>(0i, 1i, 0i));
    let _e126 = textureLoad(shadowMap, vec2<i32>(_e120.x, _e120.y), i32(_e120.z), 0i);
    let _e127 = (*q);
    let _e128 = (_e127 + vec3<i32>(1i, 1i, 0i));
    let _e134 = textureLoad(shadowMap, vec2<i32>(_e128.x, _e128.y), i32(_e128.z), 0i);
    let _e135 = (*world_2);
    param_21 = _e135;
    param_22 = _e110.x;
    param_23 = _e118.x;
    param_24 = _e126.x;
    param_25 = _e134.x;
    let _e141 = (*f)[0u];
    param_26 = _e141;
    let _e143 = (*f)[1u];
    param_27 = _e143;
    let _e144 = (*z_2);
    param_28 = _e144;
    let _e145 = (*bias_3);
    param_29 = _e145;
    let _e146 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e146;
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
    var phi_773_: bool;
    var phi_780_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e118 = c_1;
        if (_e118 < 3i) {
            let _e120 = c_1;
            let _e123 = unnamed.cascadeMVP[_e120];
            let _e124 = (*worldPos);
            p = (_e123 * vec4<f32>(_e124.x, _e124.y, _e124.z, 1f)).xyz;
            let _e132 = p[0u];
            let _e135 = p[1u];
            let _e138 = (max(abs(_e132), abs(_e135)) >= 0.99f);
            phi_773_ = _e138;
            if !(_e138) {
                let _e141 = p[2u];
                phi_773_ = (_e141 <= 0f);
            }
            let _e144 = phi_773_;
            phi_780_ = _e144;
            if !(_e144) {
                let _e147 = p[2u];
                phi_780_ = (_e147 >= 1f);
            }
            let _e150 = phi_780_;
            if _e150 {
                continue;
            }
            let _e151 = c_1;
            (*outCascade) = _e151;
            let _e152 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e152).y;
            let _e155 = p;
            let _e159 = edge;
            texel = ((_e155.xy + vec2(1f)) * (0.5f * f32(_e159)));
            let _e163 = texel;
            let _e164 = vec2<i32>(_e163);
            let _e165 = c_1;
            let _e168 = vec3<i32>(_e164.x, _e164.y, _e165);
            let _e174 = textureLoad(shadowMap, vec2<i32>(_e168.x, _e168.y), i32(_e168.z), 0i);
            world_3 = _e174.x;
            let _e176 = texel;
            let _e179 = vec2<i32>((_e176 - vec2(0.5f)));
            let _e180 = c_1;
            let _e184 = edge;
            q_1 = (vec3<i32>(_e179.x, _e179.y, _e180) + vec3<i32>(_e184, 0i, 0i));
            let _e187 = texel;
            f_1 = fract((_e187 - vec2(0.5f)));
            let _e191 = c_1;
            let _e192 = c_1;
            bias_4 = ((1.5f + (f32((_e191 * _e192)) * 2f)) / 8192f);
            let _e198 = q_1;
            param_30 = _e198;
            let _e199 = f_1;
            param_31 = _e199;
            let _e200 = world_3;
            param_32 = _e200;
            let _e202 = p[2u];
            param_33 = _e202;
            let _e203 = bias_4;
            param_34 = _e203;
            let _e204 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e204;
            let _e207 = unnamed.cascadeSplits[3u];
            if (_e207 <= 0f) {
                let _e209 = opaque_1;
                return _e209;
            }
            let _e210 = q_1;
            let _e211 = edge;
            param_35 = (_e210 + vec3<i32>(_e211, 0i, 0i));
            let _e214 = f_1;
            param_36 = _e214;
            let _e215 = world_3;
            param_37 = _e215;
            let _e217 = p[2u];
            param_38 = _e217;
            let _e218 = bias_4;
            param_39 = _e218;
            let _e219 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e219;
            let _e220 = opaque_1;
            param_40 = _e220;
            let _e221 = shell_1;
            param_41 = _e221;
            let _e222 = world_3;
            param_42 = _e222;
            let _e224 = p[2u];
            param_43 = _e224;
            let _e225 = bias_4;
            param_44 = _e225;
            let _e226 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e226;
        } else {
            break;
        }
        continuing {
            let _e227 = c_1;
            c_1 = (_e227 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e96 = (*rgb);
    let _e97 = shadowData_1;
    param_45 = _e97.xyz;
    let _e100 = shadowData_1[3u];
    param_46 = _e100;
    let _e101 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e102 = param_47;
    ignoredCascade = _e102;
    return (_e96 * _e101);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e91 = (*staticLighting);
    return (_e91 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;

    param_48 = lightmap_slot;
    let _e94 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e94) {
        let _e96 = (*rgb_1);
        return _e96;
    }
    if override_type_3_ {
        let _e97 = (*rgb_1);
        param_49 = _e97;
        let _e98 = frag_tex_coord0_1;
        param_50 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e99;
    }
    let _e100 = (*rgb_1);
    return _e100;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e93 = (*rgb_2);
    let _e96 = unnamed.worldLightParams[0u];
    boosted = (_e93 * _e96);
    let _e99 = boosted[0u];
    let _e101 = boosted[1u];
    let _e103 = boosted[2u];
    peak = max(_e99, max(_e101, _e103));
    let _e106 = peak;
    if (_e106 > 1f) {
        let _e108 = peak;
        let _e109 = boosted;
        boosted = (_e109 / vec3(_e108));
    }
    let _e112 = boosted;
    return _e112;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e94 = (*c_2);
    (*c_2) = max(_e94, vec3<f32>(0f, 0f, 0f));
    let _e96 = (*c_2);
    cutoff = (_e96 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e98 = (*c_2);
    lo = (_e98 / vec3(12.92f));
    let _e101 = (*c_2);
    hi = pow(((_e101 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e106 = hi;
    let _e107 = lo;
    let _e108 = cutoff;
    return mix(_e106, _e107, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e108));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;

    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e118 = (*uv);
    let _e119 = textureSample(wired_bindless_images[(_e103 & 4095u)], wired_bindless_samplers[((_e113 >> bitcast<u32>(12i)) & 255u)], _e118);
    c_3 = _e119;
    let _e120 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e120))) == 0i) {
        let _e125 = c_3;
        param_51 = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e127.x;
        c_3[1u] = _e127.y;
        c_3[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_3;
        param_52 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e139.x;
        c_3[1u] = _e139.y;
        c_3[2u] = _e139.z;
    }
    let _e146 = c_3;
    return _e146;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_56: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_57: f32;
    var param_58: vec4<f32>;
    var phi_967_: bool;

    param_53 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_54 = _e104;
    param_55 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e105;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e110 = sampledColor0_;
    let _e111 = frag_color;
    color0_ = (_e110 * _e111);
    let _e113 = color0_;
    base = _e113;
    let _e114 = color0_;
    base = _e114;
    let _e115 = base;
    param_56 = _e115.xyz;
    let _e117 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e117.x;
    base[1u] = _e117.y;
    base[2u] = _e117.z;
    phi_967_ = override_type_3_1;
    if override_type_3_1 {
        let _e125 = unnamed.worldLightParams;
        phi_967_ = any((_e125.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e130 = phi_967_;
    if _e130 {
        let _e133 = unnamed.worldLightParams[1u];
        wetness = clamp(_e133, 0f, 1f);
        let _e137 = unnamed.worldLightParams[2u];
        frost = clamp(_e137, 0f, 1f);
        let _e139 = base;
        luminance = dot(_e139.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e142 = wetness;
        let _e144 = base;
        let _e146 = (_e144.xyz * mix(1f, 0.82f, _e142));
        base[0u] = _e146.x;
        base[1u] = _e146.y;
        base[2u] = _e146.z;
        let _e153 = base;
        let _e155 = luminance;
        let _e157 = luminance;
        let _e159 = luminance;
        let _e161 = frost;
        let _e164 = mix(_e153.xyz, vec3<f32>((_e155 * 0.88f), (_e157 * 0.94f), _e159), vec3((_e161 * 0.55f)));
        base[0u] = _e164.x;
        base[1u] = _e164.y;
        base[2u] = _e164.z;
    }
    let _e173 = unnamed.materialFactors[0u];
    if (_e173 >= 0f) {
        let _e176 = unnamed.materialBaseColor;
        let _e177 = base;
        base = (_e177 * _e176);
    }
    let _e179 = color0_;
    let _e182 = unnamed.emissionRadiance;
    let _e185 = base;
    let _e187 = (_e185.xyz + (_e179.xyz * _e182.xyz));
    base[0u] = _e187.x;
    base[1u] = _e187.y;
    base[2u] = _e187.z;
    let _e194 = wired_advanced_fog_enabled_u0028_();
    if _e194 {
        let _e195 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e195;
        let _e196 = base;
        let _e199 = unnamed.advancedFogColorDensity;
        let _e201 = fogAmount;
        let _e203 = mix(_e196.xyz, _e199.xyz, vec3(_e201));
        base[0u] = _e203.x;
        base[1u] = _e203.y;
        base[2u] = _e203.z;
    }
    if override_type_3_2 {
        let _e211 = base[3u];
        if (_e211 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e213 = base;
            let _e215 = base;
            if (dot(_e213.xyz, _e215.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e219 = base;
    out_color = _e219;
    param_57 = 1f;
    let _e220 = base;
    param_58 = _e220;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_57), (&param_58));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
