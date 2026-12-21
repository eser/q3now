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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e97 = (*value);
    let _e98 = (*value);
    let _e100 = all((_e97 == _e98));
    phi_134_ = _e100;
    if _e100 {
        let _e101 = (*value);
        phi_134_ = all((abs(_e101) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_134_;
    return _e106;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e97 = (*value_1);
    let _e98 = (*value_1);
    let _e100 = all((_e97 == _e98));
    phi_119_ = _e100;
    if _e100 {
        let _e101 = (*value_1);
        phi_119_ = all((abs(_e101) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_119_;
    return _e106;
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
    let _e108 = temporalOutcome_1;
    let _e109 = (_e108 != 1u);
    phi_158_ = _e109;
    if !(_e109) {
        let _e111 = temporalCurrentClip_1;
        param = _e111;
        let _e112 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e112);
    }
    let _e115 = phi_158_;
    phi_167_ = _e115;
    if !(_e115) {
        let _e117 = temporalPreviousClip_1;
        param_1 = _e117;
        let _e118 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e118);
    }
    let _e121 = phi_167_;
    phi_177_ = _e121;
    if !(_e121) {
        let _e124 = temporalCurrentClip_1[3u];
        phi_177_ = (_e124 <= 0.000001f);
    }
    let _e127 = phi_177_;
    phi_184_ = _e127;
    if !(_e127) {
        let _e130 = temporalPreviousClip_1[3u];
        phi_184_ = (_e130 <= 0.000001f);
    }
    let _e133 = phi_184_;
    if _e133 {
        return;
    }
    let _e134 = temporalCurrentClip_1;
    let _e137 = temporalCurrentClip_1[3u];
    currentNdc = (_e134.xy / vec2(_e137));
    let _e140 = temporalPreviousClip_1;
    let _e143 = temporalPreviousClip_1[3u];
    previousNdc = (_e140.xy / vec2(_e143));
    let _e146 = currentNdc;
    param_2 = _e146;
    let _e147 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e148 = !(_e147);
    phi_213_ = _e148;
    if !(_e148) {
        let _e150 = previousNdc;
        param_3 = _e150;
        let _e151 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e151);
    }
    let _e154 = phi_213_;
    if _e154 {
        return;
    }
    let _e155 = currentNdc;
    currentUv = ((_e155 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e158 = previousNdc;
    previousUv = ((_e158 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e161 = currentUv;
    let _e162 = previousUv;
    velocity = (_e161 - _e162);
    let _e164 = velocity;
    param_4 = _e164;
    let _e165 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e165) {
        return;
    }
    let _e167 = velocity;
    out_temporal_velocity = _e167;
    let _e168 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e168, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e99 + 0.5f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e106 = fogType;
    let _e109 = fogType;
    return (((_e104 > 0.5f) && (_e106 >= 1i)) && (_e109 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e99 = wired_advanced_fog_enabled_u0028_();
    if !(_e99) {
        return 0f;
    }
    let _e102 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e102, 0.000001f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e107 + 0.5f));
    let _e110 = fogType_1;
    if (_e110 == 1i) {
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e114 <= 0f) {
            return 0f;
        }
        let _e116 = viewDepth;
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e116 / _e119), 0f, 1f);
    }
    let _e124 = unnamed.advancedFogColorDensity[3u];
    let _e126 = viewDepth;
    opticalDepth = (max(_e124, 0f) * _e126);
    let _e128 = fogType_1;
    if (_e128 == 2i) {
        let _e130 = opticalDepth;
        return clamp((1f - exp(-(_e130))), 0f, 1f);
    }
    let _e135 = opticalDepth;
    let _e136 = opticalDepth;
    return clamp((1f - exp(-((_e135 * _e136)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e103 = (*worldDepth);
    let _e104 = (*receiver);
    let _e105 = (*bias);
    world = select(1f, 0.88f, (_e103 < (_e104 - _e105)));
    let _e109 = world;
    let _e110 = (*shell);
    let _e111 = world;
    filtered = (_e109 + ((_e110 - _e111) * 0.35f));
    let _e115 = (*opaque);
    let _e116 = filtered;
    let _e118 = (*opaque);
    let _e119 = filtered;
    return select(_e119, _e118, (_e115 < _e116));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e103 = (*receiver_1);
    let _e104 = (*bias_1);
    z = (_e103 - _e104);
    let _e106 = (*worldDepth_1);
    let _e107 = z;
    world_1 = select(1f, 0.88f, (_e106 < _e107));
    let _e110 = (*modelDepth);
    let _e111 = z;
    let _e112 = (_e110 >= _e111);
    phi_499_ = _e112;
    if !(_e112) {
        let _e114 = (*worldDepth_1);
        let _e115 = (*modelDepth);
        let _e117 = (*worldDepth_1);
        let _e118 = z;
        phi_499_ = ((_e114 > _e115) && (_e117 < _e118));
    }
    let _e122 = phi_499_;
    if _e122 {
        let _e123 = world_1;
        return _e123;
    }
    let _e124 = (*receiver_1);
    let _e125 = (*modelDepth);
    gap = ((_e124 - _e125) * 8192f);
    let _e128 = world_1;
    let _e129 = gap;
    return (_e128 * (0.48f + (0.52f * smoothstep(80f, 112f, _e129))));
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

    let _e132 = (*receiver_2);
    let _e133 = (*bias_2);
    z_1 = (_e132 - _e133);
    let _e135 = (*d00_);
    let _e136 = z_1;
    let _e138 = (*d10_);
    let _e139 = z_1;
    let _e142 = (*d01_);
    let _e143 = z_1;
    let _e146 = (*d11_);
    let _e147 = z_1;
    if ((((_e135 >= _e136) && (_e138 >= _e139)) && (_e142 >= _e143)) && (_e146 >= _e147)) {
        let _e150 = (*worldDepth_2);
        let _e151 = z_1;
        return select(1f, 0.88f, (_e150 < _e151));
    }
    let _e154 = (*worldDepth_2);
    param_5 = _e154;
    let _e155 = (*d00_);
    param_6 = _e155;
    let _e156 = (*receiver_2);
    param_7 = _e156;
    let _e157 = (*bias_2);
    param_8 = _e157;
    let _e158 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e158;
    let _e159 = (*worldDepth_2);
    param_9 = _e159;
    let _e160 = (*d10_);
    param_10 = _e160;
    let _e161 = (*receiver_2);
    param_11 = _e161;
    let _e162 = (*bias_2);
    param_12 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e163;
    let _e164 = (*worldDepth_2);
    param_13 = _e164;
    let _e165 = (*d01_);
    param_14 = _e165;
    let _e166 = (*receiver_2);
    param_15 = _e166;
    let _e167 = (*bias_2);
    param_16 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e168;
    let _e169 = (*worldDepth_2);
    param_17 = _e169;
    let _e170 = (*d11_);
    param_18 = _e170;
    let _e171 = (*receiver_2);
    param_19 = _e171;
    let _e172 = (*bias_2);
    param_20 = _e172;
    let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e173;
    let _e174 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e174);
    let _e176 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e176);
    let _e178 = a;
    let _e179 = b;
    let _e180 = a;
    let _e182 = (*x);
    row0_ = (_e178 + ((_e179 - _e180) * _e182));
    let _e185 = c;
    let _e186 = d;
    let _e187 = c;
    let _e189 = (*x);
    row1_ = (_e185 + ((_e186 - _e187) * _e189));
    let _e192 = row0_;
    let _e193 = row1_;
    let _e194 = row0_;
    let _e196 = (*y);
    mean = (_e192 + ((_e193 - _e194) * _e196));
    let _e199 = a;
    let _e200 = a;
    let _e202 = b;
    let _e203 = b;
    let _e205 = a;
    let _e206 = a;
    let _e209 = (*x);
    sq0_ = ((_e199 * _e200) + (((_e202 * _e203) - (_e205 * _e206)) * _e209));
    let _e212 = c;
    let _e213 = c;
    let _e215 = d;
    let _e216 = d;
    let _e218 = c;
    let _e219 = c;
    let _e222 = (*x);
    sq1_ = ((_e212 * _e213) + (((_e215 * _e216) - (_e218 * _e219)) * _e222));
    let _e225 = sq0_;
    let _e226 = sq1_;
    let _e227 = sq0_;
    let _e229 = (*y);
    let _e232 = mean;
    let _e233 = mean;
    variance = ((_e225 + ((_e226 - _e227) * _e229)) - (_e232 * _e233));
    let _e236 = mean;
    let _e237 = variance;
    return (_e236 - (1.75f * _e237));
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

    let _e110 = (*q);
    let _e116 = textureLoad(shadowMap, vec2<i32>(_e110.x, _e110.y), i32(_e110.z), 0i);
    let _e117 = (*q);
    let _e118 = (_e117 + vec3<i32>(1i, 0i, 0i));
    let _e124 = textureLoad(shadowMap, vec2<i32>(_e118.x, _e118.y), i32(_e118.z), 0i);
    let _e125 = (*q);
    let _e126 = (_e125 + vec3<i32>(0i, 1i, 0i));
    let _e132 = textureLoad(shadowMap, vec2<i32>(_e126.x, _e126.y), i32(_e126.z), 0i);
    let _e133 = (*q);
    let _e134 = (_e133 + vec3<i32>(1i, 1i, 0i));
    let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
    let _e141 = (*world_2);
    param_21 = _e141;
    param_22 = _e116.x;
    param_23 = _e124.x;
    param_24 = _e132.x;
    param_25 = _e140.x;
    let _e147 = (*f)[0u];
    param_26 = _e147;
    let _e149 = (*f)[1u];
    param_27 = _e149;
    let _e150 = (*z_2);
    param_28 = _e150;
    let _e151 = (*bias_3);
    param_29 = _e151;
    let _e152 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e152;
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
        let _e124 = c_1;
        if (_e124 < 3i) {
            let _e126 = c_1;
            let _e129 = unnamed.cascadeMVP[_e126];
            let _e130 = (*worldPos);
            p = (_e129 * vec4<f32>(_e130.x, _e130.y, _e130.z, 1f)).xyz;
            let _e138 = p[0u];
            let _e141 = p[1u];
            let _e144 = (max(abs(_e138), abs(_e141)) >= 0.99f);
            phi_773_ = _e144;
            if !(_e144) {
                let _e147 = p[2u];
                phi_773_ = (_e147 <= 0f);
            }
            let _e150 = phi_773_;
            phi_780_ = _e150;
            if !(_e150) {
                let _e153 = p[2u];
                phi_780_ = (_e153 >= 1f);
            }
            let _e156 = phi_780_;
            if _e156 {
                continue;
            }
            let _e157 = c_1;
            (*outCascade) = _e157;
            let _e158 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e158).y;
            let _e161 = p;
            let _e165 = edge;
            texel = ((_e161.xy + vec2(1f)) * (0.5f * f32(_e165)));
            let _e169 = texel;
            let _e170 = vec2<i32>(_e169);
            let _e171 = c_1;
            let _e174 = vec3<i32>(_e170.x, _e170.y, _e171);
            let _e180 = textureLoad(shadowMap, vec2<i32>(_e174.x, _e174.y), i32(_e174.z), 0i);
            world_3 = _e180.x;
            let _e182 = texel;
            let _e185 = vec2<i32>((_e182 - vec2(0.5f)));
            let _e186 = c_1;
            let _e190 = edge;
            q_1 = (vec3<i32>(_e185.x, _e185.y, _e186) + vec3<i32>(_e190, 0i, 0i));
            let _e193 = texel;
            f_1 = fract((_e193 - vec2(0.5f)));
            let _e197 = c_1;
            let _e198 = c_1;
            bias_4 = ((1.5f + (f32((_e197 * _e198)) * 2f)) / 8192f);
            let _e204 = q_1;
            param_30 = _e204;
            let _e205 = f_1;
            param_31 = _e205;
            let _e206 = world_3;
            param_32 = _e206;
            let _e208 = p[2u];
            param_33 = _e208;
            let _e209 = bias_4;
            param_34 = _e209;
            let _e210 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e210;
            let _e213 = unnamed.cascadeSplits[3u];
            if (_e213 <= 0f) {
                let _e215 = opaque_1;
                return _e215;
            }
            let _e216 = q_1;
            let _e217 = edge;
            param_35 = (_e216 + vec3<i32>(_e217, 0i, 0i));
            let _e220 = f_1;
            param_36 = _e220;
            let _e221 = world_3;
            param_37 = _e221;
            let _e223 = p[2u];
            param_38 = _e223;
            let _e224 = bias_4;
            param_39 = _e224;
            let _e225 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e225;
            let _e226 = opaque_1;
            param_40 = _e226;
            let _e227 = shell_1;
            param_41 = _e227;
            let _e228 = world_3;
            param_42 = _e228;
            let _e230 = p[2u];
            param_43 = _e230;
            let _e231 = bias_4;
            param_44 = _e231;
            let _e232 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e232;
        } else {
            break;
        }
        continuing {
            let _e233 = c_1;
            c_1 = (_e233 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e102 = (*rgb);
    let _e103 = shadowData_1;
    param_45 = _e103.xyz;
    let _e106 = shadowData_1[3u];
    param_46 = _e106;
    let _e107 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e108 = param_47;
    ignoredCascade = _e108;
    return (_e102 * _e107);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e97 = (*staticLighting);
    return (_e97 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;
    var param_53: vec3<f32>;
    var param_54: vec2<f32>;

    param_48 = lightmap_slot;
    let _e104 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e104) {
        let _e106 = (*rgb_1);
        return _e106;
    }
    if override_type_3_ {
        let _e107 = (*rgb_1);
        param_49 = _e107;
        let _e108 = frag_tex_coord0_1;
        param_50 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e109;
    }
    if override_type_3_1 {
        let _e110 = (*rgb_1);
        param_51 = _e110;
        let _e111 = frag_tex_coord1_1;
        param_52 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e112;
    }
    if override_type_3_2 {
        let _e113 = (*rgb_1);
        param_53 = _e113;
        let _e114 = frag_tex_coord2_1;
        param_54 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_53), (&param_54));
        return _e115;
    }
    let _e116 = (*rgb_1);
    return _e116;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e99 = (*rgb_2);
    let _e102 = unnamed.worldLightParams[0u];
    boosted = (_e99 * _e102);
    let _e105 = boosted[0u];
    let _e107 = boosted[1u];
    let _e109 = boosted[2u];
    peak = max(_e105, max(_e107, _e109));
    let _e112 = peak;
    if (_e112 > 1f) {
        let _e114 = peak;
        let _e115 = boosted;
        boosted = (_e115 / vec3(_e114));
    }
    let _e118 = boosted;
    return _e118;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e100 = (*c_2);
    (*c_2) = max(_e100, vec3<f32>(0f, 0f, 0f));
    let _e102 = (*c_2);
    cutoff = (_e102 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e104 = (*c_2);
    lo = (_e104 / vec3(12.92f));
    let _e107 = (*c_2);
    hi = pow(((_e107 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e112 = hi;
    let _e113 = lo;
    let _e114 = cutoff;
    return mix(_e112, _e113, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e114));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;

    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e112 = (*role);
    let _e114 = (*role);
    let _e119 = unnamed.packed_indices[(_e112 / 4u)][(_e114 % 4u)];
    let _e124 = (*uv);
    let _e125 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e119 >> bitcast<u32>(12i)) & 255u)], _e124);
    c_3 = _e125;
    let _e126 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e126))) == 0i) {
        let _e131 = c_3;
        param_55 = _e131.xyz;
        let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_55));
        c_3[0u] = _e133.x;
        c_3[1u] = _e133.y;
        c_3[2u] = _e133.z;
    }
    let _e140 = (*slot);
    if (lightmap_slot == (_e140 + 1i)) {
        let _e143 = c_3;
        param_56 = _e143.xyz;
        let _e145 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_56));
        c_3[0u] = _e145.x;
        c_3[1u] = _e145.y;
        c_3[2u] = _e145.z;
    }
    let _e152 = c_3;
    return _e152;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_57: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor1_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var sampledColor2_: vec4<f32>;
    var param_64: u32;
    var param_65: vec2<f32>;
    var param_66: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_67: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_68: f32;
    var param_69: vec4<f32>;
    var phi_1090_: bool;

    let _e125 = frag_color0In_1;
    param_57 = _e125.xyz;
    let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_57));
    let _e129 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e127.x, _e127.y, _e127.z, _e129);
    param_58 = 0u;
    let _e134 = frag_tex_coord0_1;
    param_59 = _e134;
    param_60 = 0i;
    let _e135 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor0_ = _e135;
    param_61 = 1u;
    let _e136 = frag_tex_coord1_1;
    param_62 = _e136;
    param_63 = 1i;
    let _e137 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor1_ = _e137;
    param_64 = 2u;
    let _e138 = frag_tex_coord2_1;
    param_65 = _e138;
    param_66 = 2i;
    let _e139 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_64), (&param_65), (&param_66));
    sampledColor2_ = _e139;
    let _e140 = sampledColor0_;
    let _e141 = frag_color0_;
    color0_ = (_e140 * _e141);
    if override_type_3_3 {
        let _e143 = sampledColor1_;
        color1_ = _e143;
        let _e144 = sampledColor2_;
        color2_ = _e144;
        let _e145 = color0_;
        let _e147 = color1_;
        let _e150 = color2_;
        let _e152 = ((_e145.xyz + _e147.xyz) + _e150.xyz);
        let _e154 = color0_[3u];
        let _e156 = color1_[3u];
        let _e159 = color2_[3u];
        base = vec4<f32>(_e152.x, _e152.y, _e152.z, ((_e154 * _e156) * _e159));
    } else {
        if override_type_3_4 {
            let _e165 = sampledColor1_;
            let _e166 = frag_color0_;
            color1_1 = (_e165 * _e166);
            let _e168 = sampledColor2_;
            let _e169 = frag_color0_;
            color2_1 = (_e168 * _e169);
            let _e171 = color0_;
            let _e173 = color1_1;
            let _e176 = color2_1;
            let _e178 = ((_e171.xyz + _e173.xyz) + _e176.xyz);
            let _e180 = color0_[3u];
            let _e182 = color1_1[3u];
            let _e185 = color2_1[3u];
            base = vec4<f32>(_e178.x, _e178.y, _e178.z, ((_e180 * _e182) * _e185));
        } else {
            let _e191 = sampledColor1_;
            color1_2 = _e191;
            let _e192 = sampledColor2_;
            color2_2 = _e192;
            let _e193 = color0_;
            let _e195 = color1_2;
            let _e198 = color2_2;
            let _e200 = ((_e193.xyz * _e195.xyz) * _e198.xyz);
            base[0u] = _e200.x;
            base[1u] = _e200.y;
            base[2u] = _e200.z;
            let _e208 = color0_[3u];
            let _e210 = color1_2[3u];
            let _e213 = color2_2[3u];
            base[3u] = ((_e208 * _e210) * _e213);
        }
    }
    let _e216 = base;
    param_67 = _e216.xyz;
    let _e218 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_67));
    base[0u] = _e218.x;
    base[1u] = _e218.y;
    base[2u] = _e218.z;
    phi_1090_ = override_type_3_5;
    if override_type_3_5 {
        let _e226 = unnamed.worldLightParams;
        phi_1090_ = any((_e226.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e231 = phi_1090_;
    if _e231 {
        let _e234 = unnamed.worldLightParams[1u];
        wetness = clamp(_e234, 0f, 1f);
        let _e238 = unnamed.worldLightParams[2u];
        frost = clamp(_e238, 0f, 1f);
        let _e240 = base;
        luminance = dot(_e240.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e243 = wetness;
        let _e245 = base;
        let _e247 = (_e245.xyz * mix(1f, 0.82f, _e243));
        base[0u] = _e247.x;
        base[1u] = _e247.y;
        base[2u] = _e247.z;
        let _e254 = base;
        let _e256 = luminance;
        let _e258 = luminance;
        let _e260 = luminance;
        let _e262 = frost;
        let _e265 = mix(_e254.xyz, vec3<f32>((_e256 * 0.88f), (_e258 * 0.94f), _e260), vec3((_e262 * 0.55f)));
        base[0u] = _e265.x;
        base[1u] = _e265.y;
        base[2u] = _e265.z;
    }
    let _e274 = unnamed.materialFactors[0u];
    if (_e274 >= 0f) {
        let _e277 = unnamed.materialBaseColor;
        let _e278 = base;
        base = (_e278 * _e277);
    }
    let _e280 = color0_;
    let _e283 = unnamed.emissionRadiance;
    let _e286 = base;
    let _e288 = (_e286.xyz + (_e280.xyz * _e283.xyz));
    base[0u] = _e288.x;
    base[1u] = _e288.y;
    base[2u] = _e288.z;
    let _e295 = wired_advanced_fog_enabled_u0028_();
    if _e295 {
        let _e296 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e296;
        let _e297 = base;
        let _e300 = unnamed.advancedFogColorDensity;
        let _e302 = fogAmount;
        let _e304 = mix(_e297.xyz, _e300.xyz, vec3(_e302));
        base[0u] = _e304.x;
        base[1u] = _e304.y;
        base[2u] = _e304.z;
    }
    if override_type_3_6 {
        let _e312 = base[3u];
        if (_e312 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e314 = base;
            let _e316 = base;
            if (dot(_e314.xyz, _e316.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e320 = base;
    out_color = _e320;
    param_68 = 1f;
    let _e321 = base;
    param_69 = _e321;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_68), (&param_69));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
