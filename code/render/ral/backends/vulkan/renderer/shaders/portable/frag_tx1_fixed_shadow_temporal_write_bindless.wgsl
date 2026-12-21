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
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e96 = (*value);
    let _e97 = (*value);
    let _e99 = all((_e96 == _e97));
    phi_134_ = _e99;
    if _e99 {
        let _e100 = (*value);
        phi_134_ = all((abs(_e100) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_134_;
    return _e105;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e96 = (*value_1);
    let _e97 = (*value_1);
    let _e99 = all((_e96 == _e97));
    phi_119_ = _e99;
    if _e99 {
        let _e100 = (*value_1);
        phi_119_ = all((abs(_e100) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_119_;
    return _e105;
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
    let _e107 = temporalOutcome_1;
    let _e108 = (_e107 != 1u);
    phi_158_ = _e108;
    if !(_e108) {
        let _e110 = temporalCurrentClip_1;
        param = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e111);
    }
    let _e114 = phi_158_;
    phi_167_ = _e114;
    if !(_e114) {
        let _e116 = temporalPreviousClip_1;
        param_1 = _e116;
        let _e117 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e117);
    }
    let _e120 = phi_167_;
    phi_177_ = _e120;
    if !(_e120) {
        let _e123 = temporalCurrentClip_1[3u];
        phi_177_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_177_;
    phi_184_ = _e126;
    if !(_e126) {
        let _e129 = temporalPreviousClip_1[3u];
        phi_184_ = (_e129 <= 0.000001f);
    }
    let _e132 = phi_184_;
    if _e132 {
        return;
    }
    let _e133 = temporalCurrentClip_1;
    let _e136 = temporalCurrentClip_1[3u];
    currentNdc = (_e133.xy / vec2(_e136));
    let _e139 = temporalPreviousClip_1;
    let _e142 = temporalPreviousClip_1[3u];
    previousNdc = (_e139.xy / vec2(_e142));
    let _e145 = currentNdc;
    param_2 = _e145;
    let _e146 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e147 = !(_e146);
    phi_213_ = _e147;
    if !(_e147) {
        let _e149 = previousNdc;
        param_3 = _e149;
        let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e150);
    }
    let _e153 = phi_213_;
    if _e153 {
        return;
    }
    let _e154 = currentNdc;
    currentUv = ((_e154 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e157 = previousNdc;
    previousUv = ((_e157 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e160 = currentUv;
    let _e161 = previousUv;
    velocity = (_e160 - _e161);
    let _e163 = velocity;
    param_4 = _e163;
    let _e164 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e164) {
        return;
    }
    let _e166 = velocity;
    out_temporal_velocity = _e166;
    let _e167 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e167, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e98 + 0.5f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e105 = fogType;
    let _e108 = fogType;
    return (((_e103 > 0.5f) && (_e105 >= 1i)) && (_e108 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e98 = wired_advanced_fog_enabled_u0028_();
    if !(_e98) {
        return 0f;
    }
    let _e101 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e101, 0.000001f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e106 + 0.5f));
    let _e109 = fogType_1;
    if (_e109 == 1i) {
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e113 <= 0f) {
            return 0f;
        }
        let _e115 = viewDepth;
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e115 / _e118), 0f, 1f);
    }
    let _e123 = unnamed.advancedFogColorDensity[3u];
    let _e125 = viewDepth;
    opticalDepth = (max(_e123, 0f) * _e125);
    let _e127 = fogType_1;
    if (_e127 == 2i) {
        let _e129 = opticalDepth;
        return clamp((1f - exp(-(_e129))), 0f, 1f);
    }
    let _e134 = opticalDepth;
    let _e135 = opticalDepth;
    return clamp((1f - exp(-((_e134 * _e135)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e102 = (*worldDepth);
    let _e103 = (*receiver);
    let _e104 = (*bias);
    world = select(1f, 0.88f, (_e102 < (_e103 - _e104)));
    let _e108 = world;
    let _e109 = (*shell);
    let _e110 = world;
    filtered = (_e108 + ((_e109 - _e110) * 0.35f));
    let _e114 = (*opaque);
    let _e115 = filtered;
    let _e117 = (*opaque);
    let _e118 = filtered;
    return select(_e118, _e117, (_e114 < _e115));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e102 = (*receiver_1);
    let _e103 = (*bias_1);
    z = (_e102 - _e103);
    let _e105 = (*worldDepth_1);
    let _e106 = z;
    world_1 = select(1f, 0.88f, (_e105 < _e106));
    let _e109 = (*modelDepth);
    let _e110 = z;
    let _e111 = (_e109 >= _e110);
    phi_499_ = _e111;
    if !(_e111) {
        let _e113 = (*worldDepth_1);
        let _e114 = (*modelDepth);
        let _e116 = (*worldDepth_1);
        let _e117 = z;
        phi_499_ = ((_e113 > _e114) && (_e116 < _e117));
    }
    let _e121 = phi_499_;
    if _e121 {
        let _e122 = world_1;
        return _e122;
    }
    let _e123 = (*receiver_1);
    let _e124 = (*modelDepth);
    gap = ((_e123 - _e124) * 8192f);
    let _e127 = world_1;
    let _e128 = gap;
    return (_e127 * (0.48f + (0.52f * smoothstep(80f, 112f, _e128))));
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

    let _e131 = (*receiver_2);
    let _e132 = (*bias_2);
    z_1 = (_e131 - _e132);
    let _e134 = (*d00_);
    let _e135 = z_1;
    let _e137 = (*d10_);
    let _e138 = z_1;
    let _e141 = (*d01_);
    let _e142 = z_1;
    let _e145 = (*d11_);
    let _e146 = z_1;
    if ((((_e134 >= _e135) && (_e137 >= _e138)) && (_e141 >= _e142)) && (_e145 >= _e146)) {
        let _e149 = (*worldDepth_2);
        let _e150 = z_1;
        return select(1f, 0.88f, (_e149 < _e150));
    }
    let _e153 = (*worldDepth_2);
    param_5 = _e153;
    let _e154 = (*d00_);
    param_6 = _e154;
    let _e155 = (*receiver_2);
    param_7 = _e155;
    let _e156 = (*bias_2);
    param_8 = _e156;
    let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e157;
    let _e158 = (*worldDepth_2);
    param_9 = _e158;
    let _e159 = (*d10_);
    param_10 = _e159;
    let _e160 = (*receiver_2);
    param_11 = _e160;
    let _e161 = (*bias_2);
    param_12 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e162;
    let _e163 = (*worldDepth_2);
    param_13 = _e163;
    let _e164 = (*d01_);
    param_14 = _e164;
    let _e165 = (*receiver_2);
    param_15 = _e165;
    let _e166 = (*bias_2);
    param_16 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e167;
    let _e168 = (*worldDepth_2);
    param_17 = _e168;
    let _e169 = (*d11_);
    param_18 = _e169;
    let _e170 = (*receiver_2);
    param_19 = _e170;
    let _e171 = (*bias_2);
    param_20 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e172;
    let _e173 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e173);
    let _e175 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e175);
    let _e177 = a;
    let _e178 = b;
    let _e179 = a;
    let _e181 = (*x);
    row0_ = (_e177 + ((_e178 - _e179) * _e181));
    let _e184 = c;
    let _e185 = d;
    let _e186 = c;
    let _e188 = (*x);
    row1_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = row0_;
    let _e192 = row1_;
    let _e193 = row0_;
    let _e195 = (*y);
    mean = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = a;
    let _e199 = a;
    let _e201 = b;
    let _e202 = b;
    let _e204 = a;
    let _e205 = a;
    let _e208 = (*x);
    sq0_ = ((_e198 * _e199) + (((_e201 * _e202) - (_e204 * _e205)) * _e208));
    let _e211 = c;
    let _e212 = c;
    let _e214 = d;
    let _e215 = d;
    let _e217 = c;
    let _e218 = c;
    let _e221 = (*x);
    sq1_ = ((_e211 * _e212) + (((_e214 * _e215) - (_e217 * _e218)) * _e221));
    let _e224 = sq0_;
    let _e225 = sq1_;
    let _e226 = sq0_;
    let _e228 = (*y);
    let _e231 = mean;
    let _e232 = mean;
    variance = ((_e224 + ((_e225 - _e226) * _e228)) - (_e231 * _e232));
    let _e235 = mean;
    let _e236 = variance;
    return (_e235 - (1.75f * _e236));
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

    let _e109 = (*q);
    let _e115 = textureLoad(shadowMap, vec2<i32>(_e109.x, _e109.y), i32(_e109.z), 0i);
    let _e116 = (*q);
    let _e117 = (_e116 + vec3<i32>(1i, 0i, 0i));
    let _e123 = textureLoad(shadowMap, vec2<i32>(_e117.x, _e117.y), i32(_e117.z), 0i);
    let _e124 = (*q);
    let _e125 = (_e124 + vec3<i32>(0i, 1i, 0i));
    let _e131 = textureLoad(shadowMap, vec2<i32>(_e125.x, _e125.y), i32(_e125.z), 0i);
    let _e132 = (*q);
    let _e133 = (_e132 + vec3<i32>(1i, 1i, 0i));
    let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
    let _e140 = (*world_2);
    param_21 = _e140;
    param_22 = _e115.x;
    param_23 = _e123.x;
    param_24 = _e131.x;
    param_25 = _e139.x;
    let _e146 = (*f)[0u];
    param_26 = _e146;
    let _e148 = (*f)[1u];
    param_27 = _e148;
    let _e149 = (*z_2);
    param_28 = _e149;
    let _e150 = (*bias_3);
    param_29 = _e150;
    let _e151 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e151;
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
        let _e123 = c_1;
        if (_e123 < 3i) {
            let _e125 = c_1;
            let _e128 = unnamed.cascadeMVP[_e125];
            let _e129 = (*worldPos);
            p = (_e128 * vec4<f32>(_e129.x, _e129.y, _e129.z, 1f)).xyz;
            let _e137 = p[0u];
            let _e140 = p[1u];
            let _e143 = (max(abs(_e137), abs(_e140)) >= 0.99f);
            phi_773_ = _e143;
            if !(_e143) {
                let _e146 = p[2u];
                phi_773_ = (_e146 <= 0f);
            }
            let _e149 = phi_773_;
            phi_780_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_780_ = (_e152 >= 1f);
            }
            let _e155 = phi_780_;
            if _e155 {
                continue;
            }
            let _e156 = c_1;
            (*outCascade) = _e156;
            let _e157 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e157).y;
            let _e160 = p;
            let _e164 = edge;
            texel = ((_e160.xy + vec2(1f)) * (0.5f * f32(_e164)));
            let _e168 = texel;
            let _e169 = vec2<i32>(_e168);
            let _e170 = c_1;
            let _e173 = vec3<i32>(_e169.x, _e169.y, _e170);
            let _e179 = textureLoad(shadowMap, vec2<i32>(_e173.x, _e173.y), i32(_e173.z), 0i);
            world_3 = _e179.x;
            let _e181 = texel;
            let _e184 = vec2<i32>((_e181 - vec2(0.5f)));
            let _e185 = c_1;
            let _e189 = edge;
            q_1 = (vec3<i32>(_e184.x, _e184.y, _e185) + vec3<i32>(_e189, 0i, 0i));
            let _e192 = texel;
            f_1 = fract((_e192 - vec2(0.5f)));
            let _e196 = c_1;
            let _e197 = c_1;
            bias_4 = ((1.5f + (f32((_e196 * _e197)) * 2f)) / 8192f);
            let _e203 = q_1;
            param_30 = _e203;
            let _e204 = f_1;
            param_31 = _e204;
            let _e205 = world_3;
            param_32 = _e205;
            let _e207 = p[2u];
            param_33 = _e207;
            let _e208 = bias_4;
            param_34 = _e208;
            let _e209 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e209;
            let _e212 = unnamed.cascadeSplits[3u];
            if (_e212 <= 0f) {
                let _e214 = opaque_1;
                return _e214;
            }
            let _e215 = q_1;
            let _e216 = edge;
            param_35 = (_e215 + vec3<i32>(_e216, 0i, 0i));
            let _e219 = f_1;
            param_36 = _e219;
            let _e220 = world_3;
            param_37 = _e220;
            let _e222 = p[2u];
            param_38 = _e222;
            let _e223 = bias_4;
            param_39 = _e223;
            let _e224 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e224;
            let _e225 = opaque_1;
            param_40 = _e225;
            let _e226 = shell_1;
            param_41 = _e226;
            let _e227 = world_3;
            param_42 = _e227;
            let _e229 = p[2u];
            param_43 = _e229;
            let _e230 = bias_4;
            param_44 = _e230;
            let _e231 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e231;
        } else {
            break;
        }
        continuing {
            let _e232 = c_1;
            c_1 = (_e232 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e101 = (*rgb);
    let _e102 = shadowData_1;
    param_45 = _e102.xyz;
    let _e105 = shadowData_1[3u];
    param_46 = _e105;
    let _e106 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e107 = param_47;
    ignoredCascade = _e107;
    return (_e101 * _e106);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e96 = (*staticLighting);
    return (_e96 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;

    param_48 = lightmap_slot;
    let _e101 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e101) {
        let _e103 = (*rgb_1);
        return _e103;
    }
    if override_type_3_ {
        let _e104 = (*rgb_1);
        param_49 = _e104;
        let _e105 = frag_tex_coord0_1;
        param_50 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e106;
    }
    if override_type_3_1 {
        let _e107 = (*rgb_1);
        param_51 = _e107;
        let _e108 = frag_tex_coord1_1;
        param_52 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e109;
    }
    let _e110 = (*rgb_1);
    return _e110;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb_2);
    let _e101 = unnamed.worldLightParams[0u];
    boosted = (_e98 * _e101);
    let _e104 = boosted[0u];
    let _e106 = boosted[1u];
    let _e108 = boosted[2u];
    peak = max(_e104, max(_e106, _e108));
    let _e111 = peak;
    if (_e111 > 1f) {
        let _e113 = peak;
        let _e114 = boosted;
        boosted = (_e114 / vec3(_e113));
    }
    let _e117 = boosted;
    return _e117;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e99 = (*c_2);
    (*c_2) = max(_e99, vec3<f32>(0f, 0f, 0f));
    let _e101 = (*c_2);
    cutoff = (_e101 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e103 = (*c_2);
    lo = (_e103 / vec3(12.92f));
    let _e106 = (*c_2);
    hi = pow(((_e106 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e111 = hi;
    let _e112 = lo;
    let _e113 = cutoff;
    return mix(_e111, _e112, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e113));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;

    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e123 = (*uv);
    let _e124 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    c_3 = _e124;
    let _e125 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e125))) == 0i) {
        let _e130 = c_3;
        param_53 = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e132.x;
        c_3[1u] = _e132.y;
        c_3[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_3;
        param_54 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e144.x;
        c_3[1u] = _e144.y;
        c_3[2u] = _e144.z;
    }
    let _e151 = c_3;
    return _e151;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor1_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var frag_color: vec4<f32>;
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
    var phi_1045_: bool;

    param_55 = 0u;
    let _e116 = frag_tex_coord0_1;
    param_56 = _e116;
    param_57 = 0i;
    let _e117 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e117;
    param_58 = 1u;
    let _e118 = frag_tex_coord1_1;
    param_59 = _e118;
    param_60 = 1i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e119;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e124 = sampledColor0_;
    let _e125 = frag_color;
    color0_ = (_e124 * _e125);
    if override_type_3_2 {
        let _e127 = sampledColor1_;
        color1_ = _e127;
        let _e128 = color0_;
        let _e130 = color1_;
        let _e132 = (_e128.xyz + _e130.xyz);
        let _e134 = color0_[3u];
        let _e136 = color1_[3u];
        base = vec4<f32>(_e132.x, _e132.y, _e132.z, (_e134 * _e136));
    } else {
        if override_type_3_3 {
            let _e142 = sampledColor1_;
            let _e143 = frag_color;
            color1_1 = (_e142 * _e143);
            let _e145 = color0_;
            let _e147 = color1_1;
            let _e149 = (_e145.xyz + _e147.xyz);
            let _e151 = color0_[3u];
            let _e153 = color1_1[3u];
            base = vec4<f32>(_e149.x, _e149.y, _e149.z, (_e151 * _e153));
        } else {
            let _e159 = sampledColor1_;
            let _e160 = frag_color;
            color1_2 = (_e159 * _e160);
            let _e162 = color0_;
            let _e164 = color1_2;
            let _e166 = (_e162.xyz * _e164.xyz);
            base[0u] = _e166.x;
            base[1u] = _e166.y;
            base[2u] = _e166.z;
            let _e174 = color0_[3u];
            let _e176 = color1_2[3u];
            base[3u] = (_e174 * _e176);
        }
    }
    let _e179 = base;
    param_61 = _e179.xyz;
    let _e181 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e181.x;
    base[1u] = _e181.y;
    base[2u] = _e181.z;
    phi_1045_ = override_type_3_4;
    if override_type_3_4 {
        let _e189 = unnamed.worldLightParams;
        phi_1045_ = any((_e189.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e194 = phi_1045_;
    if _e194 {
        let _e197 = unnamed.worldLightParams[1u];
        wetness = clamp(_e197, 0f, 1f);
        let _e201 = unnamed.worldLightParams[2u];
        frost = clamp(_e201, 0f, 1f);
        let _e203 = base;
        luminance = dot(_e203.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e206 = wetness;
        let _e208 = base;
        let _e210 = (_e208.xyz * mix(1f, 0.82f, _e206));
        base[0u] = _e210.x;
        base[1u] = _e210.y;
        base[2u] = _e210.z;
        let _e217 = base;
        let _e219 = luminance;
        let _e221 = luminance;
        let _e223 = luminance;
        let _e225 = frost;
        let _e228 = mix(_e217.xyz, vec3<f32>((_e219 * 0.88f), (_e221 * 0.94f), _e223), vec3((_e225 * 0.55f)));
        base[0u] = _e228.x;
        base[1u] = _e228.y;
        base[2u] = _e228.z;
    }
    let _e237 = unnamed.materialFactors[0u];
    if (_e237 >= 0f) {
        let _e240 = unnamed.materialBaseColor;
        let _e241 = base;
        base = (_e241 * _e240);
    }
    let _e243 = color0_;
    let _e246 = unnamed.emissionRadiance;
    let _e249 = base;
    let _e251 = (_e249.xyz + (_e243.xyz * _e246.xyz));
    base[0u] = _e251.x;
    base[1u] = _e251.y;
    base[2u] = _e251.z;
    let _e258 = wired_advanced_fog_enabled_u0028_();
    if _e258 {
        let _e259 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e259;
        let _e260 = base;
        let _e263 = unnamed.advancedFogColorDensity;
        let _e265 = fogAmount;
        let _e267 = mix(_e260.xyz, _e263.xyz, vec3(_e265));
        base[0u] = _e267.x;
        base[1u] = _e267.y;
        base[2u] = _e267.z;
    }
    if override_type_3_5 {
        let _e275 = base[3u];
        if (_e275 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e277 = base;
            let _e279 = base;
            if (dot(_e277.xyz, _e279.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e283 = base;
    out_color = _e283;
    param_62 = 1f;
    let _e284 = base;
    param_63 = _e284;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_62), (&param_63));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
