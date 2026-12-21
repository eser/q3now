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

    let _e89 = (*value);
    let _e90 = (*value);
    let _e92 = all((_e89 == _e90));
    phi_134_ = _e92;
    if _e92 {
        let _e93 = (*value);
        phi_134_ = all((abs(_e93) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e98 = phi_134_;
    return _e98;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e89 = (*value_1);
    let _e90 = (*value_1);
    let _e92 = all((_e89 == _e90));
    phi_119_ = _e92;
    if _e92 {
        let _e93 = (*value_1);
        phi_119_ = all((abs(_e93) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e98 = phi_119_;
    return _e98;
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
    let _e100 = temporalOutcome_1;
    let _e101 = (_e100 != 1u);
    phi_158_ = _e101;
    if !(_e101) {
        let _e103 = temporalCurrentClip_1;
        param = _e103;
        let _e104 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e104);
    }
    let _e107 = phi_158_;
    phi_167_ = _e107;
    if !(_e107) {
        let _e109 = temporalPreviousClip_1;
        param_1 = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e110);
    }
    let _e113 = phi_167_;
    phi_177_ = _e113;
    if !(_e113) {
        let _e116 = temporalCurrentClip_1[3u];
        phi_177_ = (_e116 <= 0.000001f);
    }
    let _e119 = phi_177_;
    phi_184_ = _e119;
    if !(_e119) {
        let _e122 = temporalPreviousClip_1[3u];
        phi_184_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_184_;
    if _e125 {
        return;
    }
    let _e126 = temporalCurrentClip_1;
    let _e129 = temporalCurrentClip_1[3u];
    currentNdc = (_e126.xy / vec2(_e129));
    let _e132 = temporalPreviousClip_1;
    let _e135 = temporalPreviousClip_1[3u];
    previousNdc = (_e132.xy / vec2(_e135));
    let _e138 = currentNdc;
    param_2 = _e138;
    let _e139 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e140 = !(_e139);
    phi_213_ = _e140;
    if !(_e140) {
        let _e142 = previousNdc;
        param_3 = _e142;
        let _e143 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e143);
    }
    let _e146 = phi_213_;
    if _e146 {
        return;
    }
    let _e147 = currentNdc;
    currentUv = ((_e147 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e150 = previousNdc;
    previousUv = ((_e150 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e153 = currentUv;
    let _e154 = previousUv;
    velocity = (_e153 - _e154);
    let _e156 = velocity;
    param_4 = _e156;
    let _e157 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e157) {
        return;
    }
    let _e159 = velocity;
    out_temporal_velocity = _e159;
    let _e160 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e160, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e91 + 0.5f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e98 = fogType;
    let _e101 = fogType;
    return (((_e96 > 0.5f) && (_e98 >= 1i)) && (_e101 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e91 = wired_advanced_fog_enabled_u0028_();
    if !(_e91) {
        return 0f;
    }
    let _e94 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e94, 0.000001f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e99 + 0.5f));
    let _e102 = fogType_1;
    if (_e102 == 1i) {
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e106 <= 0f) {
            return 0f;
        }
        let _e108 = viewDepth;
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e108 / _e111), 0f, 1f);
    }
    let _e116 = unnamed.advancedFogColorDensity[3u];
    let _e118 = viewDepth;
    opticalDepth = (max(_e116, 0f) * _e118);
    let _e120 = fogType_1;
    if (_e120 == 2i) {
        let _e122 = opticalDepth;
        return clamp((1f - exp(-(_e122))), 0f, 1f);
    }
    let _e127 = opticalDepth;
    let _e128 = opticalDepth;
    return clamp((1f - exp(-((_e127 * _e128)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e95 = (*worldDepth);
    let _e96 = (*receiver);
    let _e97 = (*bias);
    world = select(1f, 0.88f, (_e95 < (_e96 - _e97)));
    let _e101 = world;
    let _e102 = (*shell);
    let _e103 = world;
    filtered = (_e101 + ((_e102 - _e103) * 0.35f));
    let _e107 = (*opaque);
    let _e108 = filtered;
    let _e110 = (*opaque);
    let _e111 = filtered;
    return select(_e111, _e110, (_e107 < _e108));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e95 = (*receiver_1);
    let _e96 = (*bias_1);
    z = (_e95 - _e96);
    let _e98 = (*worldDepth_1);
    let _e99 = z;
    world_1 = select(1f, 0.88f, (_e98 < _e99));
    let _e102 = (*modelDepth);
    let _e103 = z;
    let _e104 = (_e102 >= _e103);
    phi_499_ = _e104;
    if !(_e104) {
        let _e106 = (*worldDepth_1);
        let _e107 = (*modelDepth);
        let _e109 = (*worldDepth_1);
        let _e110 = z;
        phi_499_ = ((_e106 > _e107) && (_e109 < _e110));
    }
    let _e114 = phi_499_;
    if _e114 {
        let _e115 = world_1;
        return _e115;
    }
    let _e116 = (*receiver_1);
    let _e117 = (*modelDepth);
    gap = ((_e116 - _e117) * 8192f);
    let _e120 = world_1;
    let _e121 = gap;
    return (_e120 * (0.48f + (0.52f * smoothstep(80f, 112f, _e121))));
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

    let _e124 = (*receiver_2);
    let _e125 = (*bias_2);
    z_1 = (_e124 - _e125);
    let _e127 = (*d00_);
    let _e128 = z_1;
    let _e130 = (*d10_);
    let _e131 = z_1;
    let _e134 = (*d01_);
    let _e135 = z_1;
    let _e138 = (*d11_);
    let _e139 = z_1;
    if ((((_e127 >= _e128) && (_e130 >= _e131)) && (_e134 >= _e135)) && (_e138 >= _e139)) {
        let _e142 = (*worldDepth_2);
        let _e143 = z_1;
        return select(1f, 0.88f, (_e142 < _e143));
    }
    let _e146 = (*worldDepth_2);
    param_5 = _e146;
    let _e147 = (*d00_);
    param_6 = _e147;
    let _e148 = (*receiver_2);
    param_7 = _e148;
    let _e149 = (*bias_2);
    param_8 = _e149;
    let _e150 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e150;
    let _e151 = (*worldDepth_2);
    param_9 = _e151;
    let _e152 = (*d10_);
    param_10 = _e152;
    let _e153 = (*receiver_2);
    param_11 = _e153;
    let _e154 = (*bias_2);
    param_12 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e155;
    let _e156 = (*worldDepth_2);
    param_13 = _e156;
    let _e157 = (*d01_);
    param_14 = _e157;
    let _e158 = (*receiver_2);
    param_15 = _e158;
    let _e159 = (*bias_2);
    param_16 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e160;
    let _e161 = (*worldDepth_2);
    param_17 = _e161;
    let _e162 = (*d11_);
    param_18 = _e162;
    let _e163 = (*receiver_2);
    param_19 = _e163;
    let _e164 = (*bias_2);
    param_20 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e165;
    let _e166 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e166);
    let _e168 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e168);
    let _e170 = a;
    let _e171 = b;
    let _e172 = a;
    let _e174 = (*x);
    row0_ = (_e170 + ((_e171 - _e172) * _e174));
    let _e177 = c;
    let _e178 = d;
    let _e179 = c;
    let _e181 = (*x);
    row1_ = (_e177 + ((_e178 - _e179) * _e181));
    let _e184 = row0_;
    let _e185 = row1_;
    let _e186 = row0_;
    let _e188 = (*y);
    mean = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = a;
    let _e192 = a;
    let _e194 = b;
    let _e195 = b;
    let _e197 = a;
    let _e198 = a;
    let _e201 = (*x);
    sq0_ = ((_e191 * _e192) + (((_e194 * _e195) - (_e197 * _e198)) * _e201));
    let _e204 = c;
    let _e205 = c;
    let _e207 = d;
    let _e208 = d;
    let _e210 = c;
    let _e211 = c;
    let _e214 = (*x);
    sq1_ = ((_e204 * _e205) + (((_e207 * _e208) - (_e210 * _e211)) * _e214));
    let _e217 = sq0_;
    let _e218 = sq1_;
    let _e219 = sq0_;
    let _e221 = (*y);
    let _e224 = mean;
    let _e225 = mean;
    variance = ((_e217 + ((_e218 - _e219) * _e221)) - (_e224 * _e225));
    let _e228 = mean;
    let _e229 = variance;
    return (_e228 - (1.75f * _e229));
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

    let _e102 = (*q);
    let _e108 = textureLoad(shadowMap, vec2<i32>(_e102.x, _e102.y), i32(_e102.z), 0i);
    let _e109 = (*q);
    let _e110 = (_e109 + vec3<i32>(1i, 0i, 0i));
    let _e116 = textureLoad(shadowMap, vec2<i32>(_e110.x, _e110.y), i32(_e110.z), 0i);
    let _e117 = (*q);
    let _e118 = (_e117 + vec3<i32>(0i, 1i, 0i));
    let _e124 = textureLoad(shadowMap, vec2<i32>(_e118.x, _e118.y), i32(_e118.z), 0i);
    let _e125 = (*q);
    let _e126 = (_e125 + vec3<i32>(1i, 1i, 0i));
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*world_2);
    param_21 = _e133;
    param_22 = _e108.x;
    param_23 = _e116.x;
    param_24 = _e124.x;
    param_25 = _e132.x;
    let _e139 = (*f)[0u];
    param_26 = _e139;
    let _e141 = (*f)[1u];
    param_27 = _e141;
    let _e142 = (*z_2);
    param_28 = _e142;
    let _e143 = (*bias_3);
    param_29 = _e143;
    let _e144 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e144;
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
        let _e116 = c_1;
        if (_e116 < 3i) {
            let _e118 = c_1;
            let _e121 = unnamed.cascadeMVP[_e118];
            let _e122 = (*worldPos);
            p = (_e121 * vec4<f32>(_e122.x, _e122.y, _e122.z, 1f)).xyz;
            let _e130 = p[0u];
            let _e133 = p[1u];
            let _e136 = (max(abs(_e130), abs(_e133)) >= 0.99f);
            phi_773_ = _e136;
            if !(_e136) {
                let _e139 = p[2u];
                phi_773_ = (_e139 <= 0f);
            }
            let _e142 = phi_773_;
            phi_780_ = _e142;
            if !(_e142) {
                let _e145 = p[2u];
                phi_780_ = (_e145 >= 1f);
            }
            let _e148 = phi_780_;
            if _e148 {
                continue;
            }
            let _e149 = c_1;
            (*outCascade) = _e149;
            let _e150 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e150).y;
            let _e153 = p;
            let _e157 = edge;
            texel = ((_e153.xy + vec2(1f)) * (0.5f * f32(_e157)));
            let _e161 = texel;
            let _e162 = vec2<i32>(_e161);
            let _e163 = c_1;
            let _e166 = vec3<i32>(_e162.x, _e162.y, _e163);
            let _e172 = textureLoad(shadowMap, vec2<i32>(_e166.x, _e166.y), i32(_e166.z), 0i);
            world_3 = _e172.x;
            let _e174 = texel;
            let _e177 = vec2<i32>((_e174 - vec2(0.5f)));
            let _e178 = c_1;
            let _e182 = edge;
            q_1 = (vec3<i32>(_e177.x, _e177.y, _e178) + vec3<i32>(_e182, 0i, 0i));
            let _e185 = texel;
            f_1 = fract((_e185 - vec2(0.5f)));
            let _e189 = c_1;
            let _e190 = c_1;
            bias_4 = ((1.5f + (f32((_e189 * _e190)) * 2f)) / 8192f);
            let _e196 = q_1;
            param_30 = _e196;
            let _e197 = f_1;
            param_31 = _e197;
            let _e198 = world_3;
            param_32 = _e198;
            let _e200 = p[2u];
            param_33 = _e200;
            let _e201 = bias_4;
            param_34 = _e201;
            let _e202 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e202;
            let _e205 = unnamed.cascadeSplits[3u];
            if (_e205 <= 0f) {
                let _e207 = opaque_1;
                return _e207;
            }
            let _e208 = q_1;
            let _e209 = edge;
            param_35 = (_e208 + vec3<i32>(_e209, 0i, 0i));
            let _e212 = f_1;
            param_36 = _e212;
            let _e213 = world_3;
            param_37 = _e213;
            let _e215 = p[2u];
            param_38 = _e215;
            let _e216 = bias_4;
            param_39 = _e216;
            let _e217 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e217;
            let _e218 = opaque_1;
            param_40 = _e218;
            let _e219 = shell_1;
            param_41 = _e219;
            let _e220 = world_3;
            param_42 = _e220;
            let _e222 = p[2u];
            param_43 = _e222;
            let _e223 = bias_4;
            param_44 = _e223;
            let _e224 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e224;
        } else {
            break;
        }
        continuing {
            let _e225 = c_1;
            c_1 = (_e225 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e94 = (*rgb);
    let _e95 = shadowData_1;
    param_45 = _e95.xyz;
    let _e98 = shadowData_1[3u];
    param_46 = _e98;
    let _e99 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e100 = param_47;
    ignoredCascade = _e100;
    return (_e94 * _e99);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e89 = (*staticLighting);
    return (_e89 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;

    param_48 = lightmap_slot;
    let _e92 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e92) {
        let _e94 = (*rgb_1);
        return _e94;
    }
    if override_type_3_ {
        let _e95 = (*rgb_1);
        param_49 = _e95;
        let _e96 = frag_tex_coord0_1;
        param_50 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e97;
    }
    let _e98 = (*rgb_1);
    return _e98;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e91 = (*rgb_2);
    let _e94 = unnamed.worldLightParams[0u];
    boosted = (_e91 * _e94);
    let _e97 = boosted[0u];
    let _e99 = boosted[1u];
    let _e101 = boosted[2u];
    peak = max(_e97, max(_e99, _e101));
    let _e104 = peak;
    if (_e104 > 1f) {
        let _e106 = peak;
        let _e107 = boosted;
        boosted = (_e107 / vec3(_e106));
    }
    let _e110 = boosted;
    return _e110;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e92 = (*c_2);
    (*c_2) = max(_e92, vec3<f32>(0f, 0f, 0f));
    let _e94 = (*c_2);
    cutoff = (_e94 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e96 = (*c_2);
    lo = (_e96 / vec3(12.92f));
    let _e99 = (*c_2);
    hi = pow(((_e99 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e104 = hi;
    let _e105 = lo;
    let _e106 = cutoff;
    return mix(_e104, _e105, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e106));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;

    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e116 = (*uv);
    let _e117 = textureSample(wired_bindless_images[(_e101 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    c_3 = _e117;
    let _e118 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e118))) == 0i) {
        let _e123 = c_3;
        param_51 = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e125.x;
        c_3[1u] = _e125.y;
        c_3[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_3;
        param_52 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e137.x;
        c_3[1u] = _e137.y;
        c_3[2u] = _e137.z;
    }
    let _e144 = c_3;
    return _e144;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_56: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_57: f32;
    var param_58: vec4<f32>;
    var phi_958_: bool;

    param_53 = 0u;
    let _e101 = frag_tex_coord0_1;
    param_54 = _e101;
    param_55 = 0i;
    let _e102 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e102;
    let _e103 = sampledColor0_;
    color0_ = _e103;
    let _e104 = color0_;
    base = _e104;
    let _e105 = color0_;
    base = _e105;
    let _e106 = base;
    param_56 = _e106.xyz;
    let _e108 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e108.x;
    base[1u] = _e108.y;
    base[2u] = _e108.z;
    phi_958_ = override_type_3_1;
    if override_type_3_1 {
        let _e116 = unnamed.worldLightParams;
        phi_958_ = any((_e116.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e121 = phi_958_;
    if _e121 {
        let _e124 = unnamed.worldLightParams[1u];
        wetness = clamp(_e124, 0f, 1f);
        let _e128 = unnamed.worldLightParams[2u];
        frost = clamp(_e128, 0f, 1f);
        let _e130 = base;
        luminance = dot(_e130.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e133 = wetness;
        let _e135 = base;
        let _e137 = (_e135.xyz * mix(1f, 0.82f, _e133));
        base[0u] = _e137.x;
        base[1u] = _e137.y;
        base[2u] = _e137.z;
        let _e144 = base;
        let _e146 = luminance;
        let _e148 = luminance;
        let _e150 = luminance;
        let _e152 = frost;
        let _e155 = mix(_e144.xyz, vec3<f32>((_e146 * 0.88f), (_e148 * 0.94f), _e150), vec3((_e152 * 0.55f)));
        base[0u] = _e155.x;
        base[1u] = _e155.y;
        base[2u] = _e155.z;
    }
    let _e164 = unnamed.materialFactors[0u];
    if (_e164 >= 0f) {
        let _e167 = unnamed.materialBaseColor;
        let _e168 = base;
        base = (_e168 * _e167);
    }
    let _e170 = color0_;
    let _e173 = unnamed.emissionRadiance;
    let _e176 = base;
    let _e178 = (_e176.xyz + (_e170.xyz * _e173.xyz));
    base[0u] = _e178.x;
    base[1u] = _e178.y;
    base[2u] = _e178.z;
    let _e185 = wired_advanced_fog_enabled_u0028_();
    if _e185 {
        let _e186 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e186;
        let _e187 = base;
        let _e190 = unnamed.advancedFogColorDensity;
        let _e192 = fogAmount;
        let _e194 = mix(_e187.xyz, _e190.xyz, vec3(_e192));
        base[0u] = _e194.x;
        base[1u] = _e194.y;
        base[2u] = _e194.z;
    }
    if override_type_3_2 {
        let _e202 = base[3u];
        if (_e202 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e204 = base;
            let _e206 = base;
            if (dot(_e204.xyz, _e206.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e210 = base;
    out_color = _e210;
    param_57 = 1f;
    let _e211 = base;
    param_58 = _e211;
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
