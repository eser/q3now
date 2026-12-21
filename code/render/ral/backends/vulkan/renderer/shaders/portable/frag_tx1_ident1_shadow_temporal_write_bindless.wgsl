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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e94 = (*value);
    let _e95 = (*value);
    let _e97 = all((_e94 == _e95));
    phi_134_ = _e97;
    if _e97 {
        let _e98 = (*value);
        phi_134_ = all((abs(_e98) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e103 = phi_134_;
    return _e103;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e94 = (*value_1);
    let _e95 = (*value_1);
    let _e97 = all((_e94 == _e95));
    phi_119_ = _e97;
    if _e97 {
        let _e98 = (*value_1);
        phi_119_ = all((abs(_e98) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e103 = phi_119_;
    return _e103;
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
    let _e105 = temporalOutcome_1;
    let _e106 = (_e105 != 1u);
    phi_158_ = _e106;
    if !(_e106) {
        let _e108 = temporalCurrentClip_1;
        param = _e108;
        let _e109 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e109);
    }
    let _e112 = phi_158_;
    phi_167_ = _e112;
    if !(_e112) {
        let _e114 = temporalPreviousClip_1;
        param_1 = _e114;
        let _e115 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e115);
    }
    let _e118 = phi_167_;
    phi_177_ = _e118;
    if !(_e118) {
        let _e121 = temporalCurrentClip_1[3u];
        phi_177_ = (_e121 <= 0.000001f);
    }
    let _e124 = phi_177_;
    phi_184_ = _e124;
    if !(_e124) {
        let _e127 = temporalPreviousClip_1[3u];
        phi_184_ = (_e127 <= 0.000001f);
    }
    let _e130 = phi_184_;
    if _e130 {
        return;
    }
    let _e131 = temporalCurrentClip_1;
    let _e134 = temporalCurrentClip_1[3u];
    currentNdc = (_e131.xy / vec2(_e134));
    let _e137 = temporalPreviousClip_1;
    let _e140 = temporalPreviousClip_1[3u];
    previousNdc = (_e137.xy / vec2(_e140));
    let _e143 = currentNdc;
    param_2 = _e143;
    let _e144 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e145 = !(_e144);
    phi_213_ = _e145;
    if !(_e145) {
        let _e147 = previousNdc;
        param_3 = _e147;
        let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e148);
    }
    let _e151 = phi_213_;
    if _e151 {
        return;
    }
    let _e152 = currentNdc;
    currentUv = ((_e152 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e155 = previousNdc;
    previousUv = ((_e155 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e158 = currentUv;
    let _e159 = previousUv;
    velocity = (_e158 - _e159);
    let _e161 = velocity;
    param_4 = _e161;
    let _e162 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e162) {
        return;
    }
    let _e164 = velocity;
    out_temporal_velocity = _e164;
    let _e165 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e165, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e96 + 0.5f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e103 = fogType;
    let _e106 = fogType;
    return (((_e101 > 0.5f) && (_e103 >= 1i)) && (_e106 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e96 = wired_advanced_fog_enabled_u0028_();
    if !(_e96) {
        return 0f;
    }
    let _e99 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e99, 0.000001f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e104 + 0.5f));
    let _e107 = fogType_1;
    if (_e107 == 1i) {
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e111 <= 0f) {
            return 0f;
        }
        let _e113 = viewDepth;
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e113 / _e116), 0f, 1f);
    }
    let _e121 = unnamed.advancedFogColorDensity[3u];
    let _e123 = viewDepth;
    opticalDepth = (max(_e121, 0f) * _e123);
    let _e125 = fogType_1;
    if (_e125 == 2i) {
        let _e127 = opticalDepth;
        return clamp((1f - exp(-(_e127))), 0f, 1f);
    }
    let _e132 = opticalDepth;
    let _e133 = opticalDepth;
    return clamp((1f - exp(-((_e132 * _e133)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e100 = (*worldDepth);
    let _e101 = (*receiver);
    let _e102 = (*bias);
    world = select(1f, 0.88f, (_e100 < (_e101 - _e102)));
    let _e106 = world;
    let _e107 = (*shell);
    let _e108 = world;
    filtered = (_e106 + ((_e107 - _e108) * 0.35f));
    let _e112 = (*opaque);
    let _e113 = filtered;
    let _e115 = (*opaque);
    let _e116 = filtered;
    return select(_e116, _e115, (_e112 < _e113));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e100 = (*receiver_1);
    let _e101 = (*bias_1);
    z = (_e100 - _e101);
    let _e103 = (*worldDepth_1);
    let _e104 = z;
    world_1 = select(1f, 0.88f, (_e103 < _e104));
    let _e107 = (*modelDepth);
    let _e108 = z;
    let _e109 = (_e107 >= _e108);
    phi_499_ = _e109;
    if !(_e109) {
        let _e111 = (*worldDepth_1);
        let _e112 = (*modelDepth);
        let _e114 = (*worldDepth_1);
        let _e115 = z;
        phi_499_ = ((_e111 > _e112) && (_e114 < _e115));
    }
    let _e119 = phi_499_;
    if _e119 {
        let _e120 = world_1;
        return _e120;
    }
    let _e121 = (*receiver_1);
    let _e122 = (*modelDepth);
    gap = ((_e121 - _e122) * 8192f);
    let _e125 = world_1;
    let _e126 = gap;
    return (_e125 * (0.48f + (0.52f * smoothstep(80f, 112f, _e126))));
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

    let _e129 = (*receiver_2);
    let _e130 = (*bias_2);
    z_1 = (_e129 - _e130);
    let _e132 = (*d00_);
    let _e133 = z_1;
    let _e135 = (*d10_);
    let _e136 = z_1;
    let _e139 = (*d01_);
    let _e140 = z_1;
    let _e143 = (*d11_);
    let _e144 = z_1;
    if ((((_e132 >= _e133) && (_e135 >= _e136)) && (_e139 >= _e140)) && (_e143 >= _e144)) {
        let _e147 = (*worldDepth_2);
        let _e148 = z_1;
        return select(1f, 0.88f, (_e147 < _e148));
    }
    let _e151 = (*worldDepth_2);
    param_5 = _e151;
    let _e152 = (*d00_);
    param_6 = _e152;
    let _e153 = (*receiver_2);
    param_7 = _e153;
    let _e154 = (*bias_2);
    param_8 = _e154;
    let _e155 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e155;
    let _e156 = (*worldDepth_2);
    param_9 = _e156;
    let _e157 = (*d10_);
    param_10 = _e157;
    let _e158 = (*receiver_2);
    param_11 = _e158;
    let _e159 = (*bias_2);
    param_12 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e160;
    let _e161 = (*worldDepth_2);
    param_13 = _e161;
    let _e162 = (*d01_);
    param_14 = _e162;
    let _e163 = (*receiver_2);
    param_15 = _e163;
    let _e164 = (*bias_2);
    param_16 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e165;
    let _e166 = (*worldDepth_2);
    param_17 = _e166;
    let _e167 = (*d11_);
    param_18 = _e167;
    let _e168 = (*receiver_2);
    param_19 = _e168;
    let _e169 = (*bias_2);
    param_20 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e170;
    let _e171 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e171);
    let _e173 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e173);
    let _e175 = a;
    let _e176 = b;
    let _e177 = a;
    let _e179 = (*x);
    row0_ = (_e175 + ((_e176 - _e177) * _e179));
    let _e182 = c;
    let _e183 = d;
    let _e184 = c;
    let _e186 = (*x);
    row1_ = (_e182 + ((_e183 - _e184) * _e186));
    let _e189 = row0_;
    let _e190 = row1_;
    let _e191 = row0_;
    let _e193 = (*y);
    mean = (_e189 + ((_e190 - _e191) * _e193));
    let _e196 = a;
    let _e197 = a;
    let _e199 = b;
    let _e200 = b;
    let _e202 = a;
    let _e203 = a;
    let _e206 = (*x);
    sq0_ = ((_e196 * _e197) + (((_e199 * _e200) - (_e202 * _e203)) * _e206));
    let _e209 = c;
    let _e210 = c;
    let _e212 = d;
    let _e213 = d;
    let _e215 = c;
    let _e216 = c;
    let _e219 = (*x);
    sq1_ = ((_e209 * _e210) + (((_e212 * _e213) - (_e215 * _e216)) * _e219));
    let _e222 = sq0_;
    let _e223 = sq1_;
    let _e224 = sq0_;
    let _e226 = (*y);
    let _e229 = mean;
    let _e230 = mean;
    variance = ((_e222 + ((_e223 - _e224) * _e226)) - (_e229 * _e230));
    let _e233 = mean;
    let _e234 = variance;
    return (_e233 - (1.75f * _e234));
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

    let _e107 = (*q);
    let _e113 = textureLoad(shadowMap, vec2<i32>(_e107.x, _e107.y), i32(_e107.z), 0i);
    let _e114 = (*q);
    let _e115 = (_e114 + vec3<i32>(1i, 0i, 0i));
    let _e121 = textureLoad(shadowMap, vec2<i32>(_e115.x, _e115.y), i32(_e115.z), 0i);
    let _e122 = (*q);
    let _e123 = (_e122 + vec3<i32>(0i, 1i, 0i));
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*q);
    let _e131 = (_e130 + vec3<i32>(1i, 1i, 0i));
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*world_2);
    param_21 = _e138;
    param_22 = _e113.x;
    param_23 = _e121.x;
    param_24 = _e129.x;
    param_25 = _e137.x;
    let _e144 = (*f)[0u];
    param_26 = _e144;
    let _e146 = (*f)[1u];
    param_27 = _e146;
    let _e147 = (*z_2);
    param_28 = _e147;
    let _e148 = (*bias_3);
    param_29 = _e148;
    let _e149 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e149;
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
        let _e121 = c_1;
        if (_e121 < 3i) {
            let _e123 = c_1;
            let _e126 = unnamed.cascadeMVP[_e123];
            let _e127 = (*worldPos);
            p = (_e126 * vec4<f32>(_e127.x, _e127.y, _e127.z, 1f)).xyz;
            let _e135 = p[0u];
            let _e138 = p[1u];
            let _e141 = (max(abs(_e135), abs(_e138)) >= 0.99f);
            phi_773_ = _e141;
            if !(_e141) {
                let _e144 = p[2u];
                phi_773_ = (_e144 <= 0f);
            }
            let _e147 = phi_773_;
            phi_780_ = _e147;
            if !(_e147) {
                let _e150 = p[2u];
                phi_780_ = (_e150 >= 1f);
            }
            let _e153 = phi_780_;
            if _e153 {
                continue;
            }
            let _e154 = c_1;
            (*outCascade) = _e154;
            let _e155 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e155).y;
            let _e158 = p;
            let _e162 = edge;
            texel = ((_e158.xy + vec2(1f)) * (0.5f * f32(_e162)));
            let _e166 = texel;
            let _e167 = vec2<i32>(_e166);
            let _e168 = c_1;
            let _e171 = vec3<i32>(_e167.x, _e167.y, _e168);
            let _e177 = textureLoad(shadowMap, vec2<i32>(_e171.x, _e171.y), i32(_e171.z), 0i);
            world_3 = _e177.x;
            let _e179 = texel;
            let _e182 = vec2<i32>((_e179 - vec2(0.5f)));
            let _e183 = c_1;
            let _e187 = edge;
            q_1 = (vec3<i32>(_e182.x, _e182.y, _e183) + vec3<i32>(_e187, 0i, 0i));
            let _e190 = texel;
            f_1 = fract((_e190 - vec2(0.5f)));
            let _e194 = c_1;
            let _e195 = c_1;
            bias_4 = ((1.5f + (f32((_e194 * _e195)) * 2f)) / 8192f);
            let _e201 = q_1;
            param_30 = _e201;
            let _e202 = f_1;
            param_31 = _e202;
            let _e203 = world_3;
            param_32 = _e203;
            let _e205 = p[2u];
            param_33 = _e205;
            let _e206 = bias_4;
            param_34 = _e206;
            let _e207 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e207;
            let _e210 = unnamed.cascadeSplits[3u];
            if (_e210 <= 0f) {
                let _e212 = opaque_1;
                return _e212;
            }
            let _e213 = q_1;
            let _e214 = edge;
            param_35 = (_e213 + vec3<i32>(_e214, 0i, 0i));
            let _e217 = f_1;
            param_36 = _e217;
            let _e218 = world_3;
            param_37 = _e218;
            let _e220 = p[2u];
            param_38 = _e220;
            let _e221 = bias_4;
            param_39 = _e221;
            let _e222 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e222;
            let _e223 = opaque_1;
            param_40 = _e223;
            let _e224 = shell_1;
            param_41 = _e224;
            let _e225 = world_3;
            param_42 = _e225;
            let _e227 = p[2u];
            param_43 = _e227;
            let _e228 = bias_4;
            param_44 = _e228;
            let _e229 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e229;
        } else {
            break;
        }
        continuing {
            let _e230 = c_1;
            c_1 = (_e230 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e99 = (*rgb);
    let _e100 = shadowData_1;
    param_45 = _e100.xyz;
    let _e103 = shadowData_1[3u];
    param_46 = _e103;
    let _e104 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e105 = param_47;
    ignoredCascade = _e105;
    return (_e99 * _e104);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e94 = (*staticLighting);
    return (_e94 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;

    param_48 = lightmap_slot;
    let _e99 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e99) {
        let _e101 = (*rgb_1);
        return _e101;
    }
    if override_type_3_ {
        let _e102 = (*rgb_1);
        param_49 = _e102;
        let _e103 = frag_tex_coord0_1;
        param_50 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e104;
    }
    if override_type_3_1 {
        let _e105 = (*rgb_1);
        param_51 = _e105;
        let _e106 = frag_tex_coord1_1;
        param_52 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e107;
    }
    let _e108 = (*rgb_1);
    return _e108;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e96 = (*rgb_2);
    let _e99 = unnamed.worldLightParams[0u];
    boosted = (_e96 * _e99);
    let _e102 = boosted[0u];
    let _e104 = boosted[1u];
    let _e106 = boosted[2u];
    peak = max(_e102, max(_e104, _e106));
    let _e109 = peak;
    if (_e109 > 1f) {
        let _e111 = peak;
        let _e112 = boosted;
        boosted = (_e112 / vec3(_e111));
    }
    let _e115 = boosted;
    return _e115;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e97 = (*c_2);
    (*c_2) = max(_e97, vec3<f32>(0f, 0f, 0f));
    let _e99 = (*c_2);
    cutoff = (_e99 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e101 = (*c_2);
    lo = (_e101 / vec3(12.92f));
    let _e104 = (*c_2);
    hi = pow(((_e104 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e109 = hi;
    let _e110 = lo;
    let _e111 = cutoff;
    return mix(_e109, _e110, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e111));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;

    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e121 = (*uv);
    let _e122 = textureSample(wired_bindless_images[(_e106 & 4095u)], wired_bindless_samplers[((_e116 >> bitcast<u32>(12i)) & 255u)], _e121);
    c_3 = _e122;
    let _e123 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e123))) == 0i) {
        let _e128 = c_3;
        param_53 = _e128.xyz;
        let _e130 = sRGBToLinear_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e130.x;
        c_3[1u] = _e130.y;
        c_3[2u] = _e130.z;
    }
    let _e137 = (*slot);
    if (lightmap_slot == (_e137 + 1i)) {
        let _e140 = c_3;
        param_54 = _e140.xyz;
        let _e142 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e142.x;
        c_3[1u] = _e142.y;
        c_3[2u] = _e142.z;
    }
    let _e149 = c_3;
    return _e149;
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
    var phi_1032_: bool;

    param_55 = 0u;
    let _e113 = frag_tex_coord0_1;
    param_56 = _e113;
    param_57 = 0i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e114;
    param_58 = 1u;
    let _e115 = frag_tex_coord1_1;
    param_59 = _e115;
    param_60 = 1i;
    let _e116 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e116;
    let _e117 = sampledColor0_;
    color0_ = _e117;
    if override_type_3_2 {
        let _e118 = sampledColor1_;
        color1_ = _e118;
        let _e119 = color0_;
        let _e121 = color1_;
        let _e123 = (_e119.xyz + _e121.xyz);
        let _e125 = color0_[3u];
        let _e127 = color1_[3u];
        base = vec4<f32>(_e123.x, _e123.y, _e123.z, (_e125 * _e127));
    } else {
        if override_type_3_3 {
            let _e133 = sampledColor1_;
            color1_1 = _e133;
            let _e134 = color0_;
            let _e136 = color1_1;
            let _e138 = (_e134.xyz + _e136.xyz);
            let _e140 = color0_[3u];
            let _e142 = color1_1[3u];
            base = vec4<f32>(_e138.x, _e138.y, _e138.z, (_e140 * _e142));
        } else {
            let _e148 = sampledColor1_;
            color1_2 = _e148;
            let _e149 = color0_;
            let _e151 = color1_2;
            let _e153 = (_e149.xyz * _e151.xyz);
            base[0u] = _e153.x;
            base[1u] = _e153.y;
            base[2u] = _e153.z;
            let _e161 = color0_[3u];
            let _e163 = color1_2[3u];
            base[3u] = (_e161 * _e163);
        }
    }
    let _e166 = base;
    param_61 = _e166.xyz;
    let _e168 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e168.x;
    base[1u] = _e168.y;
    base[2u] = _e168.z;
    phi_1032_ = override_type_3_4;
    if override_type_3_4 {
        let _e176 = unnamed.worldLightParams;
        phi_1032_ = any((_e176.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e181 = phi_1032_;
    if _e181 {
        let _e184 = unnamed.worldLightParams[1u];
        wetness = clamp(_e184, 0f, 1f);
        let _e188 = unnamed.worldLightParams[2u];
        frost = clamp(_e188, 0f, 1f);
        let _e190 = base;
        luminance = dot(_e190.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e193 = wetness;
        let _e195 = base;
        let _e197 = (_e195.xyz * mix(1f, 0.82f, _e193));
        base[0u] = _e197.x;
        base[1u] = _e197.y;
        base[2u] = _e197.z;
        let _e204 = base;
        let _e206 = luminance;
        let _e208 = luminance;
        let _e210 = luminance;
        let _e212 = frost;
        let _e215 = mix(_e204.xyz, vec3<f32>((_e206 * 0.88f), (_e208 * 0.94f), _e210), vec3((_e212 * 0.55f)));
        base[0u] = _e215.x;
        base[1u] = _e215.y;
        base[2u] = _e215.z;
    }
    let _e224 = unnamed.materialFactors[0u];
    if (_e224 >= 0f) {
        let _e227 = unnamed.materialBaseColor;
        let _e228 = base;
        base = (_e228 * _e227);
    }
    let _e230 = color0_;
    let _e233 = unnamed.emissionRadiance;
    let _e236 = base;
    let _e238 = (_e236.xyz + (_e230.xyz * _e233.xyz));
    base[0u] = _e238.x;
    base[1u] = _e238.y;
    base[2u] = _e238.z;
    let _e245 = wired_advanced_fog_enabled_u0028_();
    if _e245 {
        let _e246 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e246;
        let _e247 = base;
        let _e250 = unnamed.advancedFogColorDensity;
        let _e252 = fogAmount;
        let _e254 = mix(_e247.xyz, _e250.xyz, vec3(_e252));
        base[0u] = _e254.x;
        base[1u] = _e254.y;
        base[2u] = _e254.z;
    }
    if override_type_3_5 {
        let _e262 = base[3u];
        if (_e262 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e264 = base;
            let _e266 = base;
            if (dot(_e264.xyz, _e266.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e270 = base;
    out_color = _e270;
    param_62 = 1f;
    let _e271 = base;
    param_63 = _e271;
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
