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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e100 = (*value);
    let _e101 = (*value);
    let _e103 = all((_e100 == _e101));
    phi_130_ = _e103;
    if _e103 {
        let _e104 = (*value);
        phi_130_ = all((abs(_e104) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e109 = phi_130_;
    return _e109;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e100 = (*value_1);
    let _e101 = (*value_1);
    let _e103 = all((_e100 == _e101));
    phi_115_ = _e103;
    if _e103 {
        let _e104 = (*value_1);
        phi_115_ = all((abs(_e104) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e109 = phi_115_;
    return _e109;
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
    let _e111 = temporalOutcome_1;
    let _e112 = (_e111 != 1u);
    phi_154_ = _e112;
    if !(_e112) {
        let _e114 = temporalCurrentClip_1;
        param = _e114;
        let _e115 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e115);
    }
    let _e118 = phi_154_;
    phi_163_ = _e118;
    if !(_e118) {
        let _e120 = temporalPreviousClip_1;
        param_1 = _e120;
        let _e121 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e121);
    }
    let _e124 = phi_163_;
    phi_173_ = _e124;
    if !(_e124) {
        let _e127 = temporalCurrentClip_1[3u];
        phi_173_ = (_e127 <= 0.000001f);
    }
    let _e130 = phi_173_;
    phi_180_ = _e130;
    if !(_e130) {
        let _e133 = temporalPreviousClip_1[3u];
        phi_180_ = (_e133 <= 0.000001f);
    }
    let _e136 = phi_180_;
    if _e136 {
        return;
    }
    let _e137 = temporalCurrentClip_1;
    let _e140 = temporalCurrentClip_1[3u];
    currentNdc = (_e137.xy / vec2(_e140));
    let _e143 = temporalPreviousClip_1;
    let _e146 = temporalPreviousClip_1[3u];
    previousNdc = (_e143.xy / vec2(_e146));
    let _e149 = currentNdc;
    param_2 = _e149;
    let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e151 = !(_e150);
    phi_209_ = _e151;
    if !(_e151) {
        let _e153 = previousNdc;
        param_3 = _e153;
        let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e154);
    }
    let _e157 = phi_209_;
    if _e157 {
        return;
    }
    let _e158 = currentNdc;
    currentUv = ((_e158 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e161 = previousNdc;
    previousUv = ((_e161 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e164 = currentUv;
    let _e165 = previousUv;
    velocity = (_e164 - _e165);
    let _e167 = velocity;
    param_4 = _e167;
    let _e168 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e168) {
        return;
    }
    let _e170 = velocity;
    out_temporal_velocity = _e170;
    let _e171 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e171, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e102 + 0.5f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e109 = fogType;
    let _e112 = fogType;
    return (((_e107 > 0.5f) && (_e109 >= 1i)) && (_e112 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e102 = wired_advanced_fog_enabled_u0028_();
    if !(_e102) {
        return 0f;
    }
    let _e105 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e105, 0.000001f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e110 + 0.5f));
    let _e113 = fogType_1;
    if (_e113 == 1i) {
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e117 <= 0f) {
            return 0f;
        }
        let _e119 = viewDepth;
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e119 / _e122), 0f, 1f);
    }
    let _e127 = unnamed.advancedFogColorDensity[3u];
    let _e129 = viewDepth;
    opticalDepth = (max(_e127, 0f) * _e129);
    let _e131 = fogType_1;
    if (_e131 == 2i) {
        let _e133 = opticalDepth;
        return clamp((1f - exp(-(_e133))), 0f, 1f);
    }
    let _e138 = opticalDepth;
    let _e139 = opticalDepth;
    return clamp((1f - exp(-((_e138 * _e139)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e106 = (*worldDepth);
    let _e107 = (*receiver);
    let _e108 = (*bias);
    world = select(1f, 0.88f, (_e106 < (_e107 - _e108)));
    let _e112 = world;
    let _e113 = (*shell);
    let _e114 = world;
    filtered = (_e112 + ((_e113 - _e114) * 0.35f));
    let _e118 = (*opaque);
    let _e119 = filtered;
    let _e121 = (*opaque);
    let _e122 = filtered;
    return select(_e122, _e121, (_e118 < _e119));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e106 = (*receiver_1);
    let _e107 = (*bias_1);
    z = (_e106 - _e107);
    let _e109 = (*worldDepth_1);
    let _e110 = z;
    world_1 = select(1f, 0.88f, (_e109 < _e110));
    let _e113 = (*modelDepth);
    let _e114 = z;
    let _e115 = (_e113 >= _e114);
    phi_491_ = _e115;
    if !(_e115) {
        let _e117 = (*worldDepth_1);
        let _e118 = (*modelDepth);
        let _e120 = (*worldDepth_1);
        let _e121 = z;
        phi_491_ = ((_e117 > _e118) && (_e120 < _e121));
    }
    let _e125 = phi_491_;
    if _e125 {
        let _e126 = world_1;
        return _e126;
    }
    let _e127 = (*receiver_1);
    let _e128 = (*modelDepth);
    gap = ((_e127 - _e128) * 8192f);
    let _e131 = world_1;
    let _e132 = gap;
    return (_e131 * (0.48f + (0.52f * smoothstep(80f, 112f, _e132))));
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

    let _e135 = (*receiver_2);
    let _e136 = (*bias_2);
    z_1 = (_e135 - _e136);
    let _e138 = (*d00_);
    let _e139 = z_1;
    let _e141 = (*d10_);
    let _e142 = z_1;
    let _e145 = (*d01_);
    let _e146 = z_1;
    let _e149 = (*d11_);
    let _e150 = z_1;
    if ((((_e138 >= _e139) && (_e141 >= _e142)) && (_e145 >= _e146)) && (_e149 >= _e150)) {
        let _e153 = (*worldDepth_2);
        let _e154 = z_1;
        return select(1f, 0.88f, (_e153 < _e154));
    }
    let _e157 = (*worldDepth_2);
    param_5 = _e157;
    let _e158 = (*d00_);
    param_6 = _e158;
    let _e159 = (*receiver_2);
    param_7 = _e159;
    let _e160 = (*bias_2);
    param_8 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e161;
    let _e162 = (*worldDepth_2);
    param_9 = _e162;
    let _e163 = (*d10_);
    param_10 = _e163;
    let _e164 = (*receiver_2);
    param_11 = _e164;
    let _e165 = (*bias_2);
    param_12 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e166;
    let _e167 = (*worldDepth_2);
    param_13 = _e167;
    let _e168 = (*d01_);
    param_14 = _e168;
    let _e169 = (*receiver_2);
    param_15 = _e169;
    let _e170 = (*bias_2);
    param_16 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e171;
    let _e172 = (*worldDepth_2);
    param_17 = _e172;
    let _e173 = (*d11_);
    param_18 = _e173;
    let _e174 = (*receiver_2);
    param_19 = _e174;
    let _e175 = (*bias_2);
    param_20 = _e175;
    let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e176;
    let _e177 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e177);
    let _e179 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e179);
    let _e181 = a;
    let _e182 = b;
    let _e183 = a;
    let _e185 = (*x);
    row0_ = (_e181 + ((_e182 - _e183) * _e185));
    let _e188 = c;
    let _e189 = d;
    let _e190 = c;
    let _e192 = (*x);
    row1_ = (_e188 + ((_e189 - _e190) * _e192));
    let _e195 = row0_;
    let _e196 = row1_;
    let _e197 = row0_;
    let _e199 = (*y);
    mean = (_e195 + ((_e196 - _e197) * _e199));
    let _e202 = a;
    let _e203 = a;
    let _e205 = b;
    let _e206 = b;
    let _e208 = a;
    let _e209 = a;
    let _e212 = (*x);
    sq0_ = ((_e202 * _e203) + (((_e205 * _e206) - (_e208 * _e209)) * _e212));
    let _e215 = c;
    let _e216 = c;
    let _e218 = d;
    let _e219 = d;
    let _e221 = c;
    let _e222 = c;
    let _e225 = (*x);
    sq1_ = ((_e215 * _e216) + (((_e218 * _e219) - (_e221 * _e222)) * _e225));
    let _e228 = sq0_;
    let _e229 = sq1_;
    let _e230 = sq0_;
    let _e232 = (*y);
    let _e235 = mean;
    let _e236 = mean;
    variance = ((_e228 + ((_e229 - _e230) * _e232)) - (_e235 * _e236));
    let _e239 = mean;
    let _e240 = variance;
    return (_e239 - (1.75f * _e240));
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

    let _e113 = (*q);
    let _e119 = textureLoad(shadowMap, vec2<i32>(_e113.x, _e113.y), i32(_e113.z), 0i);
    let _e120 = (*q);
    let _e121 = (_e120 + vec3<i32>(1i, 0i, 0i));
    let _e127 = textureLoad(shadowMap, vec2<i32>(_e121.x, _e121.y), i32(_e121.z), 0i);
    let _e128 = (*q);
    let _e129 = (_e128 + vec3<i32>(0i, 1i, 0i));
    let _e135 = textureLoad(shadowMap, vec2<i32>(_e129.x, _e129.y), i32(_e129.z), 0i);
    let _e136 = (*q);
    let _e137 = (_e136 + vec3<i32>(1i, 1i, 0i));
    let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
    let _e144 = (*world_2);
    param_21 = _e144;
    param_22 = _e119.x;
    param_23 = _e127.x;
    param_24 = _e135.x;
    param_25 = _e143.x;
    let _e150 = (*f)[0u];
    param_26 = _e150;
    let _e152 = (*f)[1u];
    param_27 = _e152;
    let _e153 = (*z_2);
    param_28 = _e153;
    let _e154 = (*bias_3);
    param_29 = _e154;
    let _e155 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e155;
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
        let _e127 = c_1;
        if (_e127 < 3i) {
            let _e129 = c_1;
            let _e132 = unnamed.cascadeMVP[_e129];
            let _e133 = (*worldPos);
            p = (_e132 * vec4<f32>(_e133.x, _e133.y, _e133.z, 1f)).xyz;
            let _e141 = p[0u];
            let _e144 = p[1u];
            let _e147 = (max(abs(_e141), abs(_e144)) >= 0.99f);
            phi_765_ = _e147;
            if !(_e147) {
                let _e150 = p[2u];
                phi_765_ = (_e150 <= 0f);
            }
            let _e153 = phi_765_;
            phi_772_ = _e153;
            if !(_e153) {
                let _e156 = p[2u];
                phi_772_ = (_e156 >= 1f);
            }
            let _e159 = phi_772_;
            if _e159 {
                continue;
            }
            let _e160 = c_1;
            (*outCascade) = _e160;
            let _e161 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e161).y;
            let _e164 = p;
            let _e168 = edge;
            texel = ((_e164.xy + vec2(1f)) * (0.5f * f32(_e168)));
            let _e172 = texel;
            let _e173 = vec2<i32>(_e172);
            let _e174 = c_1;
            let _e177 = vec3<i32>(_e173.x, _e173.y, _e174);
            let _e183 = textureLoad(shadowMap, vec2<i32>(_e177.x, _e177.y), i32(_e177.z), 0i);
            world_3 = _e183.x;
            let _e185 = texel;
            let _e188 = vec2<i32>((_e185 - vec2(0.5f)));
            let _e189 = c_1;
            let _e193 = edge;
            q_1 = (vec3<i32>(_e188.x, _e188.y, _e189) + vec3<i32>(_e193, 0i, 0i));
            let _e196 = texel;
            f_1 = fract((_e196 - vec2(0.5f)));
            let _e200 = c_1;
            let _e201 = c_1;
            bias_4 = ((1.5f + (f32((_e200 * _e201)) * 2f)) / 8192f);
            let _e207 = q_1;
            param_30 = _e207;
            let _e208 = f_1;
            param_31 = _e208;
            let _e209 = world_3;
            param_32 = _e209;
            let _e211 = p[2u];
            param_33 = _e211;
            let _e212 = bias_4;
            param_34 = _e212;
            let _e213 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e213;
            let _e216 = unnamed.cascadeSplits[3u];
            if (_e216 <= 0f) {
                let _e218 = opaque_1;
                return _e218;
            }
            let _e219 = q_1;
            let _e220 = edge;
            param_35 = (_e219 + vec3<i32>(_e220, 0i, 0i));
            let _e223 = f_1;
            param_36 = _e223;
            let _e224 = world_3;
            param_37 = _e224;
            let _e226 = p[2u];
            param_38 = _e226;
            let _e227 = bias_4;
            param_39 = _e227;
            let _e228 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e228;
            let _e229 = opaque_1;
            param_40 = _e229;
            let _e230 = shell_1;
            param_41 = _e230;
            let _e231 = world_3;
            param_42 = _e231;
            let _e233 = p[2u];
            param_43 = _e233;
            let _e234 = bias_4;
            param_44 = _e234;
            let _e235 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e235;
        } else {
            break;
        }
        continuing {
            let _e236 = c_1;
            c_1 = (_e236 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e105 = (*rgb);
    let _e106 = shadowData_1;
    param_45 = _e106.xyz;
    let _e109 = shadowData_1[3u];
    param_46 = _e109;
    let _e110 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e111 = param_47;
    ignoredCascade = _e111;
    return (_e105 * _e110);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    if override_type_3_ {
        let _e102 = (*rgb_1);
        param_48 = _e102;
        let _e103 = frag_tex_coord0_1;
        param_49 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e104;
    }
    let _e105 = (*rgb_1);
    return _e105;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e102 = (*rgb_2);
    let _e105 = unnamed.worldLightParams[0u];
    boosted = (_e102 * _e105);
    let _e108 = boosted[0u];
    let _e110 = boosted[1u];
    let _e112 = boosted[2u];
    peak = max(_e108, max(_e110, _e112));
    let _e115 = peak;
    if (_e115 > 1f) {
        let _e117 = peak;
        let _e118 = boosted;
        boosted = (_e118 / vec3(_e117));
    }
    let _e121 = boosted;
    return _e121;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e103 = (*c_2);
    (*c_2) = max(_e103, vec3<f32>(0f, 0f, 0f));
    let _e105 = (*c_2);
    cutoff = (_e105 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e107 = (*c_2);
    lo = (_e107 / vec3(12.92f));
    let _e110 = (*c_2);
    hi = pow(((_e110 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e115 = hi;
    let _e116 = lo;
    let _e117 = cutoff;
    return mix(_e115, _e116, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e117));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e115 = (*role);
    let _e117 = (*role);
    let _e122 = unnamed.packed_indices[(_e115 / 4u)][(_e117 % 4u)];
    let _e127 = (*uv);
    let _e128 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e122 >> bitcast<u32>(12i)) & 255u)], _e127);
    c_3 = _e128;
    let _e129 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e129))) == 0i) {
        let _e134 = c_3;
        param_50 = _e134.xyz;
        let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e136.x;
        c_3[1u] = _e136.y;
        c_3[2u] = _e136.z;
    }
    let _e143 = (*slot);
    if (lightmap_slot == (_e143 + 1i)) {
        let _e146 = c_3;
        param_51 = _e146.xyz;
        let _e148 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e148.x;
        c_3[1u] = _e148.y;
        c_3[2u] = _e148.z;
    }
    let _e155 = c_3;
    return _e155;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_55: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_56: f32;
    var param_57: vec4<f32>;

    let _e117 = unnamed.packed_indices[0i][3u];
    let _e123 = unnamed.packed_indices[0i][3u];
    let _e128 = fog_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    fog = _e129;
    param_52 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_53 = _e130;
    param_54 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e131;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e136 = sampledColor0_;
    let _e137 = frag_color;
    color0_ = (_e136 * _e137);
    let _e139 = color0_;
    base = _e139;
    let _e140 = color0_;
    base = _e140;
    let _e141 = base;
    param_55 = _e141.xyz;
    let _e143 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_55));
    base[0u] = _e143.x;
    base[1u] = _e143.y;
    base[2u] = _e143.z;
    if override_type_3_1 {
        let _e152 = unnamed.worldLightParams[1u];
        wetness = clamp(_e152, 0f, 1f);
        let _e156 = unnamed.worldLightParams[2u];
        frost = clamp(_e156, 0f, 1f);
        let _e158 = base;
        luminance = dot(_e158.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e161 = wetness;
        let _e163 = base;
        let _e165 = (_e163.xyz * mix(1f, 0.82f, _e161));
        base[0u] = _e165.x;
        base[1u] = _e165.y;
        base[2u] = _e165.z;
        let _e172 = base;
        let _e174 = luminance;
        let _e176 = luminance;
        let _e178 = luminance;
        let _e180 = frost;
        let _e183 = mix(_e172.xyz, vec3<f32>((_e174 * 0.88f), (_e176 * 0.94f), _e178), vec3((_e180 * 0.55f)));
        base[0u] = _e183.x;
        base[1u] = _e183.y;
        base[2u] = _e183.z;
    }
    let _e192 = unnamed.materialFactors[0u];
    if (_e192 >= 0f) {
        let _e195 = unnamed.materialBaseColor;
        let _e196 = base;
        base = (_e196 * _e195);
    }
    let _e198 = color0_;
    let _e201 = unnamed.emissionRadiance;
    let _e204 = base;
    let _e206 = (_e204.xyz + (_e198.xyz * _e201.xyz));
    base[0u] = _e206.x;
    base[1u] = _e206.y;
    base[2u] = _e206.z;
    let _e213 = wired_advanced_fog_enabled_u0028_();
    if _e213 {
        let _e214 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e214;
        if override_type_3_2 {
            let _e215 = fogAmount;
            let _e217 = base;
            let _e219 = (_e217.xyz * (1f - _e215));
            base[0u] = _e219.x;
            base[1u] = _e219.y;
            base[2u] = _e219.z;
        } else {
            if override_type_3_3 {
                let _e226 = fogAmount;
                let _e228 = base;
                base = (_e228 * (1f - _e226));
            } else {
                if override_type_3_4 {
                    let _e230 = fogAmount;
                    let _e233 = base[3u];
                    base[3u] = (_e233 * (1f - _e230));
                } else {
                    let _e236 = base;
                    let _e239 = unnamed.advancedFogColorDensity;
                    let _e241 = fogAmount;
                    let _e243 = mix(_e236.xyz, _e239.xyz, vec3(_e241));
                    base[0u] = _e243.x;
                    base[1u] = _e243.y;
                    base[2u] = _e243.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e250 = base;
            let _e253 = fog[3u];
            let _e255 = (_e250.xyz * (1f - _e253));
            base[0u] = _e255.x;
            base[1u] = _e255.y;
            base[2u] = _e255.z;
        } else {
            if override_type_3_6 {
                let _e262 = base;
                let _e264 = fog[3u];
                base = (_e262 * (1f - _e264));
            } else {
                if override_type_3_7 {
                    let _e268 = base[3u];
                    let _e270 = fog[3u];
                    base[3u] = (_e268 * (1f - _e270));
                } else {
                    let _e274 = base;
                    let _e275 = fog;
                    let _e277 = unnamed.fogColor;
                    let _e280 = fog[3u];
                    base = mix(_e274, (_e275 * _e277), vec4(_e280));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e284 = base[3u];
        if (_e284 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e286 = base;
            let _e288 = base;
            if (dot(_e286.xyz, _e288.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e292 = base;
    out_color = _e292;
    param_56 = 1f;
    let _e293 = base;
    param_57 = _e293;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_56), (&param_57));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
