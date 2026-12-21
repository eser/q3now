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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e95 = (*value);
    let _e96 = (*value);
    let _e98 = all((_e95 == _e96));
    phi_134_ = _e98;
    if _e98 {
        let _e99 = (*value);
        phi_134_ = all((abs(_e99) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_134_;
    return _e104;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e95 = (*value_1);
    let _e96 = (*value_1);
    let _e98 = all((_e95 == _e96));
    phi_119_ = _e98;
    if _e98 {
        let _e99 = (*value_1);
        phi_119_ = all((abs(_e99) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_119_;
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
    var phi_158_: bool;
    var phi_167_: bool;
    var phi_177_: bool;
    var phi_184_: bool;
    var phi_213_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e106 = temporalOutcome_1;
    let _e107 = (_e106 != 1u);
    phi_158_ = _e107;
    if !(_e107) {
        let _e109 = temporalCurrentClip_1;
        param = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e110);
    }
    let _e113 = phi_158_;
    phi_167_ = _e113;
    if !(_e113) {
        let _e115 = temporalPreviousClip_1;
        param_1 = _e115;
        let _e116 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e116);
    }
    let _e119 = phi_167_;
    phi_177_ = _e119;
    if !(_e119) {
        let _e122 = temporalCurrentClip_1[3u];
        phi_177_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_177_;
    phi_184_ = _e125;
    if !(_e125) {
        let _e128 = temporalPreviousClip_1[3u];
        phi_184_ = (_e128 <= 0.000001f);
    }
    let _e131 = phi_184_;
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
    phi_213_ = _e146;
    if !(_e146) {
        let _e148 = previousNdc;
        param_3 = _e148;
        let _e149 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e149);
    }
    let _e152 = phi_213_;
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

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e101 = (*worldDepth);
    let _e102 = (*receiver);
    let _e103 = (*bias);
    world = select(1f, 0.88f, (_e101 < (_e102 - _e103)));
    let _e107 = world;
    let _e108 = (*shell);
    let _e109 = world;
    filtered = (_e107 + ((_e108 - _e109) * 0.35f));
    let _e113 = (*opaque);
    let _e114 = filtered;
    let _e116 = (*opaque);
    let _e117 = filtered;
    return select(_e117, _e116, (_e113 < _e114));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e101 = (*receiver_1);
    let _e102 = (*bias_1);
    z = (_e101 - _e102);
    let _e104 = (*worldDepth_1);
    let _e105 = z;
    world_1 = select(1f, 0.88f, (_e104 < _e105));
    let _e108 = (*modelDepth);
    let _e109 = z;
    let _e110 = (_e108 >= _e109);
    phi_499_ = _e110;
    if !(_e110) {
        let _e112 = (*worldDepth_1);
        let _e113 = (*modelDepth);
        let _e115 = (*worldDepth_1);
        let _e116 = z;
        phi_499_ = ((_e112 > _e113) && (_e115 < _e116));
    }
    let _e120 = phi_499_;
    if _e120 {
        let _e121 = world_1;
        return _e121;
    }
    let _e122 = (*receiver_1);
    let _e123 = (*modelDepth);
    gap = ((_e122 - _e123) * 8192f);
    let _e126 = world_1;
    let _e127 = gap;
    return (_e126 * (0.48f + (0.52f * smoothstep(80f, 112f, _e127))));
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

    let _e130 = (*receiver_2);
    let _e131 = (*bias_2);
    z_1 = (_e130 - _e131);
    let _e133 = (*d00_);
    let _e134 = z_1;
    let _e136 = (*d10_);
    let _e137 = z_1;
    let _e140 = (*d01_);
    let _e141 = z_1;
    let _e144 = (*d11_);
    let _e145 = z_1;
    if ((((_e133 >= _e134) && (_e136 >= _e137)) && (_e140 >= _e141)) && (_e144 >= _e145)) {
        let _e148 = (*worldDepth_2);
        let _e149 = z_1;
        return select(1f, 0.88f, (_e148 < _e149));
    }
    let _e152 = (*worldDepth_2);
    param_5 = _e152;
    let _e153 = (*d00_);
    param_6 = _e153;
    let _e154 = (*receiver_2);
    param_7 = _e154;
    let _e155 = (*bias_2);
    param_8 = _e155;
    let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e156;
    let _e157 = (*worldDepth_2);
    param_9 = _e157;
    let _e158 = (*d10_);
    param_10 = _e158;
    let _e159 = (*receiver_2);
    param_11 = _e159;
    let _e160 = (*bias_2);
    param_12 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e161;
    let _e162 = (*worldDepth_2);
    param_13 = _e162;
    let _e163 = (*d01_);
    param_14 = _e163;
    let _e164 = (*receiver_2);
    param_15 = _e164;
    let _e165 = (*bias_2);
    param_16 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e166;
    let _e167 = (*worldDepth_2);
    param_17 = _e167;
    let _e168 = (*d11_);
    param_18 = _e168;
    let _e169 = (*receiver_2);
    param_19 = _e169;
    let _e170 = (*bias_2);
    param_20 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e171;
    let _e172 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e172);
    let _e174 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e174);
    let _e176 = a;
    let _e177 = b;
    let _e178 = a;
    let _e180 = (*x);
    row0_ = (_e176 + ((_e177 - _e178) * _e180));
    let _e183 = c;
    let _e184 = d;
    let _e185 = c;
    let _e187 = (*x);
    row1_ = (_e183 + ((_e184 - _e185) * _e187));
    let _e190 = row0_;
    let _e191 = row1_;
    let _e192 = row0_;
    let _e194 = (*y);
    mean = (_e190 + ((_e191 - _e192) * _e194));
    let _e197 = a;
    let _e198 = a;
    let _e200 = b;
    let _e201 = b;
    let _e203 = a;
    let _e204 = a;
    let _e207 = (*x);
    sq0_ = ((_e197 * _e198) + (((_e200 * _e201) - (_e203 * _e204)) * _e207));
    let _e210 = c;
    let _e211 = c;
    let _e213 = d;
    let _e214 = d;
    let _e216 = c;
    let _e217 = c;
    let _e220 = (*x);
    sq1_ = ((_e210 * _e211) + (((_e213 * _e214) - (_e216 * _e217)) * _e220));
    let _e223 = sq0_;
    let _e224 = sq1_;
    let _e225 = sq0_;
    let _e227 = (*y);
    let _e230 = mean;
    let _e231 = mean;
    variance = ((_e223 + ((_e224 - _e225) * _e227)) - (_e230 * _e231));
    let _e234 = mean;
    let _e235 = variance;
    return (_e234 - (1.75f * _e235));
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

    let _e108 = (*q);
    let _e114 = textureLoad(shadowMap, vec2<i32>(_e108.x, _e108.y), i32(_e108.z), 0i);
    let _e115 = (*q);
    let _e116 = (_e115 + vec3<i32>(1i, 0i, 0i));
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*q);
    let _e124 = (_e123 + vec3<i32>(0i, 1i, 0i));
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*q);
    let _e132 = (_e131 + vec3<i32>(1i, 1i, 0i));
    let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
    let _e139 = (*world_2);
    param_21 = _e139;
    param_22 = _e114.x;
    param_23 = _e122.x;
    param_24 = _e130.x;
    param_25 = _e138.x;
    let _e145 = (*f)[0u];
    param_26 = _e145;
    let _e147 = (*f)[1u];
    param_27 = _e147;
    let _e148 = (*z_2);
    param_28 = _e148;
    let _e149 = (*bias_3);
    param_29 = _e149;
    let _e150 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e150;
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
        let _e122 = c_1;
        if (_e122 < 3i) {
            let _e124 = c_1;
            let _e127 = unnamed.cascadeMVP[_e124];
            let _e128 = (*worldPos);
            p = (_e127 * vec4<f32>(_e128.x, _e128.y, _e128.z, 1f)).xyz;
            let _e136 = p[0u];
            let _e139 = p[1u];
            let _e142 = (max(abs(_e136), abs(_e139)) >= 0.99f);
            phi_773_ = _e142;
            if !(_e142) {
                let _e145 = p[2u];
                phi_773_ = (_e145 <= 0f);
            }
            let _e148 = phi_773_;
            phi_780_ = _e148;
            if !(_e148) {
                let _e151 = p[2u];
                phi_780_ = (_e151 >= 1f);
            }
            let _e154 = phi_780_;
            if _e154 {
                continue;
            }
            let _e155 = c_1;
            (*outCascade) = _e155;
            let _e156 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e156).y;
            let _e159 = p;
            let _e163 = edge;
            texel = ((_e159.xy + vec2(1f)) * (0.5f * f32(_e163)));
            let _e167 = texel;
            let _e168 = vec2<i32>(_e167);
            let _e169 = c_1;
            let _e172 = vec3<i32>(_e168.x, _e168.y, _e169);
            let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
            world_3 = _e178.x;
            let _e180 = texel;
            let _e183 = vec2<i32>((_e180 - vec2(0.5f)));
            let _e184 = c_1;
            let _e188 = edge;
            q_1 = (vec3<i32>(_e183.x, _e183.y, _e184) + vec3<i32>(_e188, 0i, 0i));
            let _e191 = texel;
            f_1 = fract((_e191 - vec2(0.5f)));
            let _e195 = c_1;
            let _e196 = c_1;
            bias_4 = ((1.5f + (f32((_e195 * _e196)) * 2f)) / 8192f);
            let _e202 = q_1;
            param_30 = _e202;
            let _e203 = f_1;
            param_31 = _e203;
            let _e204 = world_3;
            param_32 = _e204;
            let _e206 = p[2u];
            param_33 = _e206;
            let _e207 = bias_4;
            param_34 = _e207;
            let _e208 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e208;
            let _e211 = unnamed.cascadeSplits[3u];
            if (_e211 <= 0f) {
                let _e213 = opaque_1;
                return _e213;
            }
            let _e214 = q_1;
            let _e215 = edge;
            param_35 = (_e214 + vec3<i32>(_e215, 0i, 0i));
            let _e218 = f_1;
            param_36 = _e218;
            let _e219 = world_3;
            param_37 = _e219;
            let _e221 = p[2u];
            param_38 = _e221;
            let _e222 = bias_4;
            param_39 = _e222;
            let _e223 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e223;
            let _e224 = opaque_1;
            param_40 = _e224;
            let _e225 = shell_1;
            param_41 = _e225;
            let _e226 = world_3;
            param_42 = _e226;
            let _e228 = p[2u];
            param_43 = _e228;
            let _e229 = bias_4;
            param_44 = _e229;
            let _e230 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e230;
        } else {
            break;
        }
        continuing {
            let _e231 = c_1;
            c_1 = (_e231 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e100 = (*rgb);
    let _e101 = shadowData_1;
    param_45 = _e101.xyz;
    let _e104 = shadowData_1[3u];
    param_46 = _e104;
    let _e105 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e106 = param_47;
    ignoredCascade = _e106;
    return (_e100 * _e105);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e95 = (*staticLighting);
    return (_e95 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;

    param_48 = lightmap_slot;
    let _e100 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e100) {
        let _e102 = (*rgb_1);
        return _e102;
    }
    if override_type_3_ {
        let _e103 = (*rgb_1);
        param_49 = _e103;
        let _e104 = frag_tex_coord0_1;
        param_50 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e105;
    }
    if override_type_3_1 {
        let _e106 = (*rgb_1);
        param_51 = _e106;
        let _e107 = frag_tex_coord1_1;
        param_52 = _e107;
        let _e108 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e108;
    }
    let _e109 = (*rgb_1);
    return _e109;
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

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c_2);
    (*c_2) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c_2);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c_2);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c_2);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_3 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_3;
        param_53 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e131.x;
        c_3[1u] = _e131.y;
        c_3[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_3;
        param_54 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e143.x;
        c_3[1u] = _e143.y;
        c_3[2u] = _e143.z;
    }
    let _e150 = c_3;
    return _e150;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_55: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var sampledColor1_: vec4<f32>;
    var param_59: u32;
    var param_60: vec2<f32>;
    var param_61: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_62: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_63: f32;
    var param_64: vec4<f32>;
    var phi_1048_: bool;

    let _e116 = frag_color0In_1;
    param_55 = _e116.xyz;
    let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_55));
    let _e120 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e118.x, _e118.y, _e118.z, _e120);
    param_56 = 0u;
    let _e125 = frag_tex_coord0_1;
    param_57 = _e125;
    param_58 = 0i;
    let _e126 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e126;
    param_59 = 1u;
    let _e127 = frag_tex_coord1_1;
    param_60 = _e127;
    param_61 = 1i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor1_ = _e128;
    let _e129 = sampledColor0_;
    let _e130 = frag_color0_;
    color0_ = (_e129 * _e130);
    if override_type_3_2 {
        let _e132 = sampledColor1_;
        color1_ = _e132;
        let _e133 = color0_;
        let _e135 = color1_;
        let _e137 = (_e133.xyz + _e135.xyz);
        let _e139 = color0_[3u];
        let _e141 = color1_[3u];
        base = vec4<f32>(_e137.x, _e137.y, _e137.z, (_e139 * _e141));
    } else {
        if override_type_3_3 {
            let _e147 = sampledColor1_;
            let _e148 = frag_color0_;
            color1_1 = (_e147 * _e148);
            let _e150 = color0_;
            let _e152 = color1_1;
            let _e154 = (_e150.xyz + _e152.xyz);
            let _e156 = color0_[3u];
            let _e158 = color1_1[3u];
            base = vec4<f32>(_e154.x, _e154.y, _e154.z, (_e156 * _e158));
        } else {
            let _e164 = sampledColor1_;
            color1_2 = _e164;
            let _e165 = color0_;
            let _e167 = color1_2;
            let _e169 = (_e165.xyz * _e167.xyz);
            base[0u] = _e169.x;
            base[1u] = _e169.y;
            base[2u] = _e169.z;
            let _e177 = color0_[3u];
            let _e179 = color1_2[3u];
            base[3u] = (_e177 * _e179);
        }
    }
    let _e182 = base;
    param_62 = _e182.xyz;
    let _e184 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_62));
    base[0u] = _e184.x;
    base[1u] = _e184.y;
    base[2u] = _e184.z;
    phi_1048_ = override_type_3_4;
    if override_type_3_4 {
        let _e192 = unnamed.worldLightParams;
        phi_1048_ = any((_e192.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e197 = phi_1048_;
    if _e197 {
        let _e200 = unnamed.worldLightParams[1u];
        wetness = clamp(_e200, 0f, 1f);
        let _e204 = unnamed.worldLightParams[2u];
        frost = clamp(_e204, 0f, 1f);
        let _e206 = base;
        luminance = dot(_e206.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e209 = wetness;
        let _e211 = base;
        let _e213 = (_e211.xyz * mix(1f, 0.82f, _e209));
        base[0u] = _e213.x;
        base[1u] = _e213.y;
        base[2u] = _e213.z;
        let _e220 = base;
        let _e222 = luminance;
        let _e224 = luminance;
        let _e226 = luminance;
        let _e228 = frost;
        let _e231 = mix(_e220.xyz, vec3<f32>((_e222 * 0.88f), (_e224 * 0.94f), _e226), vec3((_e228 * 0.55f)));
        base[0u] = _e231.x;
        base[1u] = _e231.y;
        base[2u] = _e231.z;
    }
    let _e240 = unnamed.materialFactors[0u];
    if (_e240 >= 0f) {
        let _e243 = unnamed.materialBaseColor;
        let _e244 = base;
        base = (_e244 * _e243);
    }
    let _e246 = color0_;
    let _e249 = unnamed.emissionRadiance;
    let _e252 = base;
    let _e254 = (_e252.xyz + (_e246.xyz * _e249.xyz));
    base[0u] = _e254.x;
    base[1u] = _e254.y;
    base[2u] = _e254.z;
    let _e261 = wired_advanced_fog_enabled_u0028_();
    if _e261 {
        let _e262 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e262;
        let _e263 = base;
        let _e266 = unnamed.advancedFogColorDensity;
        let _e268 = fogAmount;
        let _e270 = mix(_e263.xyz, _e266.xyz, vec3(_e268));
        base[0u] = _e270.x;
        base[1u] = _e270.y;
        base[2u] = _e270.z;
    }
    if override_type_3_5 {
        let _e278 = base[3u];
        if (_e278 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e280 = base;
            let _e282 = base;
            if (dot(_e280.xyz, _e282.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e286 = base;
    out_color = _e286;
    param_63 = 1f;
    let _e287 = base;
    param_64 = _e287;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_63), (&param_64));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
