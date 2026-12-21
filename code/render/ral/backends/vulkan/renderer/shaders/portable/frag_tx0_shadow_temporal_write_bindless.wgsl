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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e90 = (*value);
    let _e91 = (*value);
    let _e93 = all((_e90 == _e91));
    phi_134_ = _e93;
    if _e93 {
        let _e94 = (*value);
        phi_134_ = all((abs(_e94) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e99 = phi_134_;
    return _e99;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e90 = (*value_1);
    let _e91 = (*value_1);
    let _e93 = all((_e90 == _e91));
    phi_119_ = _e93;
    if _e93 {
        let _e94 = (*value_1);
        phi_119_ = all((abs(_e94) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e99 = phi_119_;
    return _e99;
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
    let _e101 = temporalOutcome_1;
    let _e102 = (_e101 != 1u);
    phi_158_ = _e102;
    if !(_e102) {
        let _e104 = temporalCurrentClip_1;
        param = _e104;
        let _e105 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e105);
    }
    let _e108 = phi_158_;
    phi_167_ = _e108;
    if !(_e108) {
        let _e110 = temporalPreviousClip_1;
        param_1 = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e111);
    }
    let _e114 = phi_167_;
    phi_177_ = _e114;
    if !(_e114) {
        let _e117 = temporalCurrentClip_1[3u];
        phi_177_ = (_e117 <= 0.000001f);
    }
    let _e120 = phi_177_;
    phi_184_ = _e120;
    if !(_e120) {
        let _e123 = temporalPreviousClip_1[3u];
        phi_184_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_184_;
    if _e126 {
        return;
    }
    let _e127 = temporalCurrentClip_1;
    let _e130 = temporalCurrentClip_1[3u];
    currentNdc = (_e127.xy / vec2(_e130));
    let _e133 = temporalPreviousClip_1;
    let _e136 = temporalPreviousClip_1[3u];
    previousNdc = (_e133.xy / vec2(_e136));
    let _e139 = currentNdc;
    param_2 = _e139;
    let _e140 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e141 = !(_e140);
    phi_213_ = _e141;
    if !(_e141) {
        let _e143 = previousNdc;
        param_3 = _e143;
        let _e144 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e144);
    }
    let _e147 = phi_213_;
    if _e147 {
        return;
    }
    let _e148 = currentNdc;
    currentUv = ((_e148 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e151 = previousNdc;
    previousUv = ((_e151 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e154 = currentUv;
    let _e155 = previousUv;
    velocity = (_e154 - _e155);
    let _e157 = velocity;
    param_4 = _e157;
    let _e158 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e158) {
        return;
    }
    let _e160 = velocity;
    out_temporal_velocity = _e160;
    let _e161 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e161, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e92 + 0.5f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e99 = fogType;
    let _e102 = fogType;
    return (((_e97 > 0.5f) && (_e99 >= 1i)) && (_e102 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e92 = wired_advanced_fog_enabled_u0028_();
    if !(_e92) {
        return 0f;
    }
    let _e95 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e95, 0.000001f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e100 + 0.5f));
    let _e103 = fogType_1;
    if (_e103 == 1i) {
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e107 <= 0f) {
            return 0f;
        }
        let _e109 = viewDepth;
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e109 / _e112), 0f, 1f);
    }
    let _e117 = unnamed.advancedFogColorDensity[3u];
    let _e119 = viewDepth;
    opticalDepth = (max(_e117, 0f) * _e119);
    let _e121 = fogType_1;
    if (_e121 == 2i) {
        let _e123 = opticalDepth;
        return clamp((1f - exp(-(_e123))), 0f, 1f);
    }
    let _e128 = opticalDepth;
    let _e129 = opticalDepth;
    return clamp((1f - exp(-((_e128 * _e129)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e96 = (*worldDepth);
    let _e97 = (*receiver);
    let _e98 = (*bias);
    world = select(1f, 0.88f, (_e96 < (_e97 - _e98)));
    let _e102 = world;
    let _e103 = (*shell);
    let _e104 = world;
    filtered = (_e102 + ((_e103 - _e104) * 0.35f));
    let _e108 = (*opaque);
    let _e109 = filtered;
    let _e111 = (*opaque);
    let _e112 = filtered;
    return select(_e112, _e111, (_e108 < _e109));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e96 = (*receiver_1);
    let _e97 = (*bias_1);
    z = (_e96 - _e97);
    let _e99 = (*worldDepth_1);
    let _e100 = z;
    world_1 = select(1f, 0.88f, (_e99 < _e100));
    let _e103 = (*modelDepth);
    let _e104 = z;
    let _e105 = (_e103 >= _e104);
    phi_499_ = _e105;
    if !(_e105) {
        let _e107 = (*worldDepth_1);
        let _e108 = (*modelDepth);
        let _e110 = (*worldDepth_1);
        let _e111 = z;
        phi_499_ = ((_e107 > _e108) && (_e110 < _e111));
    }
    let _e115 = phi_499_;
    if _e115 {
        let _e116 = world_1;
        return _e116;
    }
    let _e117 = (*receiver_1);
    let _e118 = (*modelDepth);
    gap = ((_e117 - _e118) * 8192f);
    let _e121 = world_1;
    let _e122 = gap;
    return (_e121 * (0.48f + (0.52f * smoothstep(80f, 112f, _e122))));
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

    let _e125 = (*receiver_2);
    let _e126 = (*bias_2);
    z_1 = (_e125 - _e126);
    let _e128 = (*d00_);
    let _e129 = z_1;
    let _e131 = (*d10_);
    let _e132 = z_1;
    let _e135 = (*d01_);
    let _e136 = z_1;
    let _e139 = (*d11_);
    let _e140 = z_1;
    if ((((_e128 >= _e129) && (_e131 >= _e132)) && (_e135 >= _e136)) && (_e139 >= _e140)) {
        let _e143 = (*worldDepth_2);
        let _e144 = z_1;
        return select(1f, 0.88f, (_e143 < _e144));
    }
    let _e147 = (*worldDepth_2);
    param_5 = _e147;
    let _e148 = (*d00_);
    param_6 = _e148;
    let _e149 = (*receiver_2);
    param_7 = _e149;
    let _e150 = (*bias_2);
    param_8 = _e150;
    let _e151 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e151;
    let _e152 = (*worldDepth_2);
    param_9 = _e152;
    let _e153 = (*d10_);
    param_10 = _e153;
    let _e154 = (*receiver_2);
    param_11 = _e154;
    let _e155 = (*bias_2);
    param_12 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e156;
    let _e157 = (*worldDepth_2);
    param_13 = _e157;
    let _e158 = (*d01_);
    param_14 = _e158;
    let _e159 = (*receiver_2);
    param_15 = _e159;
    let _e160 = (*bias_2);
    param_16 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e161;
    let _e162 = (*worldDepth_2);
    param_17 = _e162;
    let _e163 = (*d11_);
    param_18 = _e163;
    let _e164 = (*receiver_2);
    param_19 = _e164;
    let _e165 = (*bias_2);
    param_20 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e166;
    let _e167 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e167);
    let _e169 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e169);
    let _e171 = a;
    let _e172 = b;
    let _e173 = a;
    let _e175 = (*x);
    row0_ = (_e171 + ((_e172 - _e173) * _e175));
    let _e178 = c;
    let _e179 = d;
    let _e180 = c;
    let _e182 = (*x);
    row1_ = (_e178 + ((_e179 - _e180) * _e182));
    let _e185 = row0_;
    let _e186 = row1_;
    let _e187 = row0_;
    let _e189 = (*y);
    mean = (_e185 + ((_e186 - _e187) * _e189));
    let _e192 = a;
    let _e193 = a;
    let _e195 = b;
    let _e196 = b;
    let _e198 = a;
    let _e199 = a;
    let _e202 = (*x);
    sq0_ = ((_e192 * _e193) + (((_e195 * _e196) - (_e198 * _e199)) * _e202));
    let _e205 = c;
    let _e206 = c;
    let _e208 = d;
    let _e209 = d;
    let _e211 = c;
    let _e212 = c;
    let _e215 = (*x);
    sq1_ = ((_e205 * _e206) + (((_e208 * _e209) - (_e211 * _e212)) * _e215));
    let _e218 = sq0_;
    let _e219 = sq1_;
    let _e220 = sq0_;
    let _e222 = (*y);
    let _e225 = mean;
    let _e226 = mean;
    variance = ((_e218 + ((_e219 - _e220) * _e222)) - (_e225 * _e226));
    let _e229 = mean;
    let _e230 = variance;
    return (_e229 - (1.75f * _e230));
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

    let _e103 = (*q);
    let _e109 = textureLoad(shadowMap, vec2<i32>(_e103.x, _e103.y), i32(_e103.z), 0i);
    let _e110 = (*q);
    let _e111 = (_e110 + vec3<i32>(1i, 0i, 0i));
    let _e117 = textureLoad(shadowMap, vec2<i32>(_e111.x, _e111.y), i32(_e111.z), 0i);
    let _e118 = (*q);
    let _e119 = (_e118 + vec3<i32>(0i, 1i, 0i));
    let _e125 = textureLoad(shadowMap, vec2<i32>(_e119.x, _e119.y), i32(_e119.z), 0i);
    let _e126 = (*q);
    let _e127 = (_e126 + vec3<i32>(1i, 1i, 0i));
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*world_2);
    param_21 = _e134;
    param_22 = _e109.x;
    param_23 = _e117.x;
    param_24 = _e125.x;
    param_25 = _e133.x;
    let _e140 = (*f)[0u];
    param_26 = _e140;
    let _e142 = (*f)[1u];
    param_27 = _e142;
    let _e143 = (*z_2);
    param_28 = _e143;
    let _e144 = (*bias_3);
    param_29 = _e144;
    let _e145 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e145;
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
        let _e117 = c_1;
        if (_e117 < 3i) {
            let _e119 = c_1;
            let _e122 = unnamed.cascadeMVP[_e119];
            let _e123 = (*worldPos);
            p = (_e122 * vec4<f32>(_e123.x, _e123.y, _e123.z, 1f)).xyz;
            let _e131 = p[0u];
            let _e134 = p[1u];
            let _e137 = (max(abs(_e131), abs(_e134)) >= 0.99f);
            phi_773_ = _e137;
            if !(_e137) {
                let _e140 = p[2u];
                phi_773_ = (_e140 <= 0f);
            }
            let _e143 = phi_773_;
            phi_780_ = _e143;
            if !(_e143) {
                let _e146 = p[2u];
                phi_780_ = (_e146 >= 1f);
            }
            let _e149 = phi_780_;
            if _e149 {
                continue;
            }
            let _e150 = c_1;
            (*outCascade) = _e150;
            let _e151 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e151).y;
            let _e154 = p;
            let _e158 = edge;
            texel = ((_e154.xy + vec2(1f)) * (0.5f * f32(_e158)));
            let _e162 = texel;
            let _e163 = vec2<i32>(_e162);
            let _e164 = c_1;
            let _e167 = vec3<i32>(_e163.x, _e163.y, _e164);
            let _e173 = textureLoad(shadowMap, vec2<i32>(_e167.x, _e167.y), i32(_e167.z), 0i);
            world_3 = _e173.x;
            let _e175 = texel;
            let _e178 = vec2<i32>((_e175 - vec2(0.5f)));
            let _e179 = c_1;
            let _e183 = edge;
            q_1 = (vec3<i32>(_e178.x, _e178.y, _e179) + vec3<i32>(_e183, 0i, 0i));
            let _e186 = texel;
            f_1 = fract((_e186 - vec2(0.5f)));
            let _e190 = c_1;
            let _e191 = c_1;
            bias_4 = ((1.5f + (f32((_e190 * _e191)) * 2f)) / 8192f);
            let _e197 = q_1;
            param_30 = _e197;
            let _e198 = f_1;
            param_31 = _e198;
            let _e199 = world_3;
            param_32 = _e199;
            let _e201 = p[2u];
            param_33 = _e201;
            let _e202 = bias_4;
            param_34 = _e202;
            let _e203 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e203;
            let _e206 = unnamed.cascadeSplits[3u];
            if (_e206 <= 0f) {
                let _e208 = opaque_1;
                return _e208;
            }
            let _e209 = q_1;
            let _e210 = edge;
            param_35 = (_e209 + vec3<i32>(_e210, 0i, 0i));
            let _e213 = f_1;
            param_36 = _e213;
            let _e214 = world_3;
            param_37 = _e214;
            let _e216 = p[2u];
            param_38 = _e216;
            let _e217 = bias_4;
            param_39 = _e217;
            let _e218 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e218;
            let _e219 = opaque_1;
            param_40 = _e219;
            let _e220 = shell_1;
            param_41 = _e220;
            let _e221 = world_3;
            param_42 = _e221;
            let _e223 = p[2u];
            param_43 = _e223;
            let _e224 = bias_4;
            param_44 = _e224;
            let _e225 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e225;
        } else {
            break;
        }
        continuing {
            let _e226 = c_1;
            c_1 = (_e226 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e95 = (*rgb);
    let _e96 = shadowData_1;
    param_45 = _e96.xyz;
    let _e99 = shadowData_1[3u];
    param_46 = _e99;
    let _e100 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e101 = param_47;
    ignoredCascade = _e101;
    return (_e95 * _e100);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e90 = (*staticLighting);
    return (_e90 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;

    param_48 = lightmap_slot;
    let _e93 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e93) {
        let _e95 = (*rgb_1);
        return _e95;
    }
    if override_type_3_ {
        let _e96 = (*rgb_1);
        param_49 = _e96;
        let _e97 = frag_tex_coord0_1;
        param_50 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e98;
    }
    let _e99 = (*rgb_1);
    return _e99;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb_2);
    let _e95 = unnamed.worldLightParams[0u];
    boosted = (_e92 * _e95);
    let _e98 = boosted[0u];
    let _e100 = boosted[1u];
    let _e102 = boosted[2u];
    peak = max(_e98, max(_e100, _e102));
    let _e105 = peak;
    if (_e105 > 1f) {
        let _e107 = peak;
        let _e108 = boosted;
        boosted = (_e108 / vec3(_e107));
    }
    let _e111 = boosted;
    return _e111;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e93 = (*c_2);
    (*c_2) = max(_e93, vec3<f32>(0f, 0f, 0f));
    let _e95 = (*c_2);
    cutoff = (_e95 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e97 = (*c_2);
    lo = (_e97 / vec3(12.92f));
    let _e100 = (*c_2);
    hi = pow(((_e100 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e105 = hi;
    let _e106 = lo;
    let _e107 = cutoff;
    return mix(_e105, _e106, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e107));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;

    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e117 = (*uv);
    let _e118 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    c_3 = _e118;
    let _e119 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e119))) == 0i) {
        let _e124 = c_3;
        param_51 = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e126.x;
        c_3[1u] = _e126.y;
        c_3[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_3;
        param_52 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e138.x;
        c_3[1u] = _e138.y;
        c_3[2u] = _e138.z;
    }
    let _e145 = c_3;
    return _e145;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_53: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_57: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_58: f32;
    var param_59: vec4<f32>;
    var phi_972_: bool;

    let _e104 = frag_color0In_1;
    param_53 = _e104.xyz;
    let _e106 = sRGBToLinear_u0028_vf3_u003b((&param_53));
    let _e108 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e106.x, _e106.y, _e106.z, _e108);
    param_54 = 0u;
    let _e113 = frag_tex_coord0_1;
    param_55 = _e113;
    param_56 = 0i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor0_ = _e114;
    let _e115 = sampledColor0_;
    let _e116 = frag_color0_;
    color0_ = (_e115 * _e116);
    let _e118 = color0_;
    base = _e118;
    let _e119 = color0_;
    base = _e119;
    let _e120 = base;
    param_57 = _e120.xyz;
    let _e122 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_57));
    base[0u] = _e122.x;
    base[1u] = _e122.y;
    base[2u] = _e122.z;
    phi_972_ = override_type_3_1;
    if override_type_3_1 {
        let _e130 = unnamed.worldLightParams;
        phi_972_ = any((_e130.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e135 = phi_972_;
    if _e135 {
        let _e138 = unnamed.worldLightParams[1u];
        wetness = clamp(_e138, 0f, 1f);
        let _e142 = unnamed.worldLightParams[2u];
        frost = clamp(_e142, 0f, 1f);
        let _e144 = base;
        luminance = dot(_e144.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e147 = wetness;
        let _e149 = base;
        let _e151 = (_e149.xyz * mix(1f, 0.82f, _e147));
        base[0u] = _e151.x;
        base[1u] = _e151.y;
        base[2u] = _e151.z;
        let _e158 = base;
        let _e160 = luminance;
        let _e162 = luminance;
        let _e164 = luminance;
        let _e166 = frost;
        let _e169 = mix(_e158.xyz, vec3<f32>((_e160 * 0.88f), (_e162 * 0.94f), _e164), vec3((_e166 * 0.55f)));
        base[0u] = _e169.x;
        base[1u] = _e169.y;
        base[2u] = _e169.z;
    }
    let _e178 = unnamed.materialFactors[0u];
    if (_e178 >= 0f) {
        let _e181 = unnamed.materialBaseColor;
        let _e182 = base;
        base = (_e182 * _e181);
    }
    let _e184 = color0_;
    let _e187 = unnamed.emissionRadiance;
    let _e190 = base;
    let _e192 = (_e190.xyz + (_e184.xyz * _e187.xyz));
    base[0u] = _e192.x;
    base[1u] = _e192.y;
    base[2u] = _e192.z;
    let _e199 = wired_advanced_fog_enabled_u0028_();
    if _e199 {
        let _e200 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e200;
        let _e201 = base;
        let _e204 = unnamed.advancedFogColorDensity;
        let _e206 = fogAmount;
        let _e208 = mix(_e201.xyz, _e204.xyz, vec3(_e206));
        base[0u] = _e208.x;
        base[1u] = _e208.y;
        base[2u] = _e208.z;
    }
    if override_type_3_2 {
        let _e216 = base[3u];
        if (_e216 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e218 = base;
            let _e220 = base;
            if (dot(_e218.xyz, _e220.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e224 = base;
    out_color = _e224;
    param_58 = 1f;
    let _e225 = base;
    param_59 = _e225;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_58), (&param_59));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
