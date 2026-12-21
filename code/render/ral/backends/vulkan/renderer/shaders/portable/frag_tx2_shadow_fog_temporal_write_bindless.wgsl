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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e106 = (*value);
    let _e107 = (*value);
    let _e109 = all((_e106 == _e107));
    phi_130_ = _e109;
    if _e109 {
        let _e110 = (*value);
        phi_130_ = all((abs(_e110) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e115 = phi_130_;
    return _e115;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e106 = (*value_1);
    let _e107 = (*value_1);
    let _e109 = all((_e106 == _e107));
    phi_115_ = _e109;
    if _e109 {
        let _e110 = (*value_1);
        phi_115_ = all((abs(_e110) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e115 = phi_115_;
    return _e115;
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
    let _e117 = temporalOutcome_1;
    let _e118 = (_e117 != 1u);
    phi_154_ = _e118;
    if !(_e118) {
        let _e120 = temporalCurrentClip_1;
        param = _e120;
        let _e121 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e121);
    }
    let _e124 = phi_154_;
    phi_163_ = _e124;
    if !(_e124) {
        let _e126 = temporalPreviousClip_1;
        param_1 = _e126;
        let _e127 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e127);
    }
    let _e130 = phi_163_;
    phi_173_ = _e130;
    if !(_e130) {
        let _e133 = temporalCurrentClip_1[3u];
        phi_173_ = (_e133 <= 0.000001f);
    }
    let _e136 = phi_173_;
    phi_180_ = _e136;
    if !(_e136) {
        let _e139 = temporalPreviousClip_1[3u];
        phi_180_ = (_e139 <= 0.000001f);
    }
    let _e142 = phi_180_;
    if _e142 {
        return;
    }
    let _e143 = temporalCurrentClip_1;
    let _e146 = temporalCurrentClip_1[3u];
    currentNdc = (_e143.xy / vec2(_e146));
    let _e149 = temporalPreviousClip_1;
    let _e152 = temporalPreviousClip_1[3u];
    previousNdc = (_e149.xy / vec2(_e152));
    let _e155 = currentNdc;
    param_2 = _e155;
    let _e156 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e157 = !(_e156);
    phi_209_ = _e157;
    if !(_e157) {
        let _e159 = previousNdc;
        param_3 = _e159;
        let _e160 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e160);
    }
    let _e163 = phi_209_;
    if _e163 {
        return;
    }
    let _e164 = currentNdc;
    currentUv = ((_e164 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e167 = previousNdc;
    previousUv = ((_e167 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e170 = currentUv;
    let _e171 = previousUv;
    velocity = (_e170 - _e171);
    let _e173 = velocity;
    param_4 = _e173;
    let _e174 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e174) {
        return;
    }
    let _e176 = velocity;
    out_temporal_velocity = _e176;
    let _e177 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e177, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e108 + 0.5f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e115 = fogType;
    let _e118 = fogType;
    return (((_e113 > 0.5f) && (_e115 >= 1i)) && (_e118 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e108 = wired_advanced_fog_enabled_u0028_();
    if !(_e108) {
        return 0f;
    }
    let _e111 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e111, 0.000001f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e116 + 0.5f));
    let _e119 = fogType_1;
    if (_e119 == 1i) {
        let _e123 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e123 <= 0f) {
            return 0f;
        }
        let _e125 = viewDepth;
        let _e128 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e125 / _e128), 0f, 1f);
    }
    let _e133 = unnamed.advancedFogColorDensity[3u];
    let _e135 = viewDepth;
    opticalDepth = (max(_e133, 0f) * _e135);
    let _e137 = fogType_1;
    if (_e137 == 2i) {
        let _e139 = opticalDepth;
        return clamp((1f - exp(-(_e139))), 0f, 1f);
    }
    let _e144 = opticalDepth;
    let _e145 = opticalDepth;
    return clamp((1f - exp(-((_e144 * _e145)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e112 = (*worldDepth);
    let _e113 = (*receiver);
    let _e114 = (*bias);
    world = select(1f, 0.88f, (_e112 < (_e113 - _e114)));
    let _e118 = world;
    let _e119 = (*shell);
    let _e120 = world;
    filtered = (_e118 + ((_e119 - _e120) * 0.35f));
    let _e124 = (*opaque);
    let _e125 = filtered;
    let _e127 = (*opaque);
    let _e128 = filtered;
    return select(_e128, _e127, (_e124 < _e125));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e112 = (*receiver_1);
    let _e113 = (*bias_1);
    z = (_e112 - _e113);
    let _e115 = (*worldDepth_1);
    let _e116 = z;
    world_1 = select(1f, 0.88f, (_e115 < _e116));
    let _e119 = (*modelDepth);
    let _e120 = z;
    let _e121 = (_e119 >= _e120);
    phi_491_ = _e121;
    if !(_e121) {
        let _e123 = (*worldDepth_1);
        let _e124 = (*modelDepth);
        let _e126 = (*worldDepth_1);
        let _e127 = z;
        phi_491_ = ((_e123 > _e124) && (_e126 < _e127));
    }
    let _e131 = phi_491_;
    if _e131 {
        let _e132 = world_1;
        return _e132;
    }
    let _e133 = (*receiver_1);
    let _e134 = (*modelDepth);
    gap = ((_e133 - _e134) * 8192f);
    let _e137 = world_1;
    let _e138 = gap;
    return (_e137 * (0.48f + (0.52f * smoothstep(80f, 112f, _e138))));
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

    let _e141 = (*receiver_2);
    let _e142 = (*bias_2);
    z_1 = (_e141 - _e142);
    let _e144 = (*d00_);
    let _e145 = z_1;
    let _e147 = (*d10_);
    let _e148 = z_1;
    let _e151 = (*d01_);
    let _e152 = z_1;
    let _e155 = (*d11_);
    let _e156 = z_1;
    if ((((_e144 >= _e145) && (_e147 >= _e148)) && (_e151 >= _e152)) && (_e155 >= _e156)) {
        let _e159 = (*worldDepth_2);
        let _e160 = z_1;
        return select(1f, 0.88f, (_e159 < _e160));
    }
    let _e163 = (*worldDepth_2);
    param_5 = _e163;
    let _e164 = (*d00_);
    param_6 = _e164;
    let _e165 = (*receiver_2);
    param_7 = _e165;
    let _e166 = (*bias_2);
    param_8 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e167;
    let _e168 = (*worldDepth_2);
    param_9 = _e168;
    let _e169 = (*d10_);
    param_10 = _e169;
    let _e170 = (*receiver_2);
    param_11 = _e170;
    let _e171 = (*bias_2);
    param_12 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e172;
    let _e173 = (*worldDepth_2);
    param_13 = _e173;
    let _e174 = (*d01_);
    param_14 = _e174;
    let _e175 = (*receiver_2);
    param_15 = _e175;
    let _e176 = (*bias_2);
    param_16 = _e176;
    let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e177;
    let _e178 = (*worldDepth_2);
    param_17 = _e178;
    let _e179 = (*d11_);
    param_18 = _e179;
    let _e180 = (*receiver_2);
    param_19 = _e180;
    let _e181 = (*bias_2);
    param_20 = _e181;
    let _e182 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e182;
    let _e183 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e183);
    let _e185 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e185);
    let _e187 = a;
    let _e188 = b;
    let _e189 = a;
    let _e191 = (*x);
    row0_ = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = c;
    let _e195 = d;
    let _e196 = c;
    let _e198 = (*x);
    row1_ = (_e194 + ((_e195 - _e196) * _e198));
    let _e201 = row0_;
    let _e202 = row1_;
    let _e203 = row0_;
    let _e205 = (*y);
    mean = (_e201 + ((_e202 - _e203) * _e205));
    let _e208 = a;
    let _e209 = a;
    let _e211 = b;
    let _e212 = b;
    let _e214 = a;
    let _e215 = a;
    let _e218 = (*x);
    sq0_ = ((_e208 * _e209) + (((_e211 * _e212) - (_e214 * _e215)) * _e218));
    let _e221 = c;
    let _e222 = c;
    let _e224 = d;
    let _e225 = d;
    let _e227 = c;
    let _e228 = c;
    let _e231 = (*x);
    sq1_ = ((_e221 * _e222) + (((_e224 * _e225) - (_e227 * _e228)) * _e231));
    let _e234 = sq0_;
    let _e235 = sq1_;
    let _e236 = sq0_;
    let _e238 = (*y);
    let _e241 = mean;
    let _e242 = mean;
    variance = ((_e234 + ((_e235 - _e236) * _e238)) - (_e241 * _e242));
    let _e245 = mean;
    let _e246 = variance;
    return (_e245 - (1.75f * _e246));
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

    let _e119 = (*q);
    let _e125 = textureLoad(shadowMap, vec2<i32>(_e119.x, _e119.y), i32(_e119.z), 0i);
    let _e126 = (*q);
    let _e127 = (_e126 + vec3<i32>(1i, 0i, 0i));
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(0i, 1i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*q);
    let _e143 = (_e142 + vec3<i32>(1i, 1i, 0i));
    let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
    let _e150 = (*world_2);
    param_21 = _e150;
    param_22 = _e125.x;
    param_23 = _e133.x;
    param_24 = _e141.x;
    param_25 = _e149.x;
    let _e156 = (*f)[0u];
    param_26 = _e156;
    let _e158 = (*f)[1u];
    param_27 = _e158;
    let _e159 = (*z_2);
    param_28 = _e159;
    let _e160 = (*bias_3);
    param_29 = _e160;
    let _e161 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e161;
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
        let _e133 = c_1;
        if (_e133 < 3i) {
            let _e135 = c_1;
            let _e138 = unnamed.cascadeMVP[_e135];
            let _e139 = (*worldPos);
            p = (_e138 * vec4<f32>(_e139.x, _e139.y, _e139.z, 1f)).xyz;
            let _e147 = p[0u];
            let _e150 = p[1u];
            let _e153 = (max(abs(_e147), abs(_e150)) >= 0.99f);
            phi_765_ = _e153;
            if !(_e153) {
                let _e156 = p[2u];
                phi_765_ = (_e156 <= 0f);
            }
            let _e159 = phi_765_;
            phi_772_ = _e159;
            if !(_e159) {
                let _e162 = p[2u];
                phi_772_ = (_e162 >= 1f);
            }
            let _e165 = phi_772_;
            if _e165 {
                continue;
            }
            let _e166 = c_1;
            (*outCascade) = _e166;
            let _e167 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e167).y;
            let _e170 = p;
            let _e174 = edge;
            texel = ((_e170.xy + vec2(1f)) * (0.5f * f32(_e174)));
            let _e178 = texel;
            let _e179 = vec2<i32>(_e178);
            let _e180 = c_1;
            let _e183 = vec3<i32>(_e179.x, _e179.y, _e180);
            let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
            world_3 = _e189.x;
            let _e191 = texel;
            let _e194 = vec2<i32>((_e191 - vec2(0.5f)));
            let _e195 = c_1;
            let _e199 = edge;
            q_1 = (vec3<i32>(_e194.x, _e194.y, _e195) + vec3<i32>(_e199, 0i, 0i));
            let _e202 = texel;
            f_1 = fract((_e202 - vec2(0.5f)));
            let _e206 = c_1;
            let _e207 = c_1;
            bias_4 = ((1.5f + (f32((_e206 * _e207)) * 2f)) / 8192f);
            let _e213 = q_1;
            param_30 = _e213;
            let _e214 = f_1;
            param_31 = _e214;
            let _e215 = world_3;
            param_32 = _e215;
            let _e217 = p[2u];
            param_33 = _e217;
            let _e218 = bias_4;
            param_34 = _e218;
            let _e219 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e219;
            let _e222 = unnamed.cascadeSplits[3u];
            if (_e222 <= 0f) {
                let _e224 = opaque_1;
                return _e224;
            }
            let _e225 = q_1;
            let _e226 = edge;
            param_35 = (_e225 + vec3<i32>(_e226, 0i, 0i));
            let _e229 = f_1;
            param_36 = _e229;
            let _e230 = world_3;
            param_37 = _e230;
            let _e232 = p[2u];
            param_38 = _e232;
            let _e233 = bias_4;
            param_39 = _e233;
            let _e234 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e234;
            let _e235 = opaque_1;
            param_40 = _e235;
            let _e236 = shell_1;
            param_41 = _e236;
            let _e237 = world_3;
            param_42 = _e237;
            let _e239 = p[2u];
            param_43 = _e239;
            let _e240 = bias_4;
            param_44 = _e240;
            let _e241 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e241;
        } else {
            break;
        }
        continuing {
            let _e242 = c_1;
            c_1 = (_e242 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e111 = (*rgb);
    let _e112 = shadowData_1;
    param_45 = _e112.xyz;
    let _e115 = shadowData_1[3u];
    param_46 = _e115;
    let _e116 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e117 = param_47;
    ignoredCascade = _e117;
    return (_e111 * _e116);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;
    var param_52: vec3<f32>;
    var param_53: vec2<f32>;

    if override_type_3_ {
        let _e112 = (*rgb_1);
        param_48 = _e112;
        let _e113 = frag_tex_coord0_1;
        param_49 = _e113;
        let _e114 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e114;
    }
    if override_type_3_1 {
        let _e115 = (*rgb_1);
        param_50 = _e115;
        let _e116 = frag_tex_coord1_1;
        param_51 = _e116;
        let _e117 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e117;
    }
    if override_type_3_2 {
        let _e118 = (*rgb_1);
        param_52 = _e118;
        let _e119 = frag_tex_coord2_1;
        param_53 = _e119;
        let _e120 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_52), (&param_53));
        return _e120;
    }
    let _e121 = (*rgb_1);
    return _e121;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e108 = (*rgb_2);
    let _e111 = unnamed.worldLightParams[0u];
    boosted = (_e108 * _e111);
    let _e114 = boosted[0u];
    let _e116 = boosted[1u];
    let _e118 = boosted[2u];
    peak = max(_e114, max(_e116, _e118));
    let _e121 = peak;
    if (_e121 > 1f) {
        let _e123 = peak;
        let _e124 = boosted;
        boosted = (_e124 / vec3(_e123));
    }
    let _e127 = boosted;
    return _e127;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e109 = (*c_2);
    (*c_2) = max(_e109, vec3<f32>(0f, 0f, 0f));
    let _e111 = (*c_2);
    cutoff = (_e111 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e113 = (*c_2);
    lo = (_e113 / vec3(12.92f));
    let _e116 = (*c_2);
    hi = pow(((_e116 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e121 = hi;
    let _e122 = lo;
    let _e123 = cutoff;
    return mix(_e121, _e122, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e123));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;

    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e121 = (*role);
    let _e123 = (*role);
    let _e128 = unnamed.packed_indices[(_e121 / 4u)][(_e123 % 4u)];
    let _e133 = (*uv);
    let _e134 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e128 >> bitcast<u32>(12i)) & 255u)], _e133);
    c_3 = _e134;
    let _e135 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e135))) == 0i) {
        let _e140 = c_3;
        param_54 = _e140.xyz;
        let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e142.x;
        c_3[1u] = _e142.y;
        c_3[2u] = _e142.z;
    }
    let _e149 = (*slot);
    if (lightmap_slot == (_e149 + 1i)) {
        let _e152 = c_3;
        param_55 = _e152.xyz;
        let _e154 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_55));
        c_3[0u] = _e154.x;
        c_3[1u] = _e154.y;
        c_3[2u] = _e154.z;
    }
    let _e161 = c_3;
    return _e161;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_56: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var sampledColor1_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor2_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_66: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_67: f32;
    var param_68: vec4<f32>;

    let _e138 = unnamed.packed_indices[0i][3u];
    let _e144 = unnamed.packed_indices[0i][3u];
    let _e149 = fog_tex_coord_1;
    let _e150 = textureSample(wired_bindless_images[(_e138 & 4095u)], wired_bindless_samplers[((_e144 >> bitcast<u32>(12i)) & 255u)], _e149);
    fog = _e150;
    let _e151 = frag_color0In_1;
    param_56 = _e151.xyz;
    let _e153 = sRGBToLinear_u0028_vf3_u003b((&param_56));
    let _e155 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e153.x, _e153.y, _e153.z, _e155);
    param_57 = 0u;
    let _e160 = frag_tex_coord0_1;
    param_58 = _e160;
    param_59 = 0i;
    let _e161 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor0_ = _e161;
    param_60 = 1u;
    let _e162 = frag_tex_coord1_1;
    param_61 = _e162;
    param_62 = 1i;
    let _e163 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor1_ = _e163;
    param_63 = 2u;
    let _e164 = frag_tex_coord2_1;
    param_64 = _e164;
    param_65 = 2i;
    let _e165 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor2_ = _e165;
    let _e166 = sampledColor0_;
    let _e167 = frag_color0_;
    color0_ = (_e166 * _e167);
    if override_type_3_3 {
        let _e169 = sampledColor1_;
        color1_ = _e169;
        let _e170 = sampledColor2_;
        color2_ = _e170;
        let _e171 = color0_;
        let _e173 = color1_;
        let _e176 = color2_;
        let _e178 = ((_e171.xyz + _e173.xyz) + _e176.xyz);
        let _e180 = color0_[3u];
        let _e182 = color1_[3u];
        let _e185 = color2_[3u];
        base = vec4<f32>(_e178.x, _e178.y, _e178.z, ((_e180 * _e182) * _e185));
    } else {
        if override_type_3_4 {
            let _e191 = sampledColor1_;
            let _e192 = frag_color0_;
            color1_1 = (_e191 * _e192);
            let _e194 = sampledColor2_;
            let _e195 = frag_color0_;
            color2_1 = (_e194 * _e195);
            let _e197 = color0_;
            let _e199 = color1_1;
            let _e202 = color2_1;
            let _e204 = ((_e197.xyz + _e199.xyz) + _e202.xyz);
            let _e206 = color0_[3u];
            let _e208 = color1_1[3u];
            let _e211 = color2_1[3u];
            base = vec4<f32>(_e204.x, _e204.y, _e204.z, ((_e206 * _e208) * _e211));
        } else {
            let _e217 = sampledColor1_;
            color1_2 = _e217;
            let _e218 = sampledColor2_;
            color2_2 = _e218;
            let _e219 = color0_;
            let _e221 = color1_2;
            let _e224 = color2_2;
            let _e226 = ((_e219.xyz * _e221.xyz) * _e224.xyz);
            base[0u] = _e226.x;
            base[1u] = _e226.y;
            base[2u] = _e226.z;
            let _e234 = color0_[3u];
            let _e236 = color1_2[3u];
            let _e239 = color2_2[3u];
            base[3u] = ((_e234 * _e236) * _e239);
        }
    }
    let _e242 = base;
    param_66 = _e242.xyz;
    let _e244 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_66));
    base[0u] = _e244.x;
    base[1u] = _e244.y;
    base[2u] = _e244.z;
    if override_type_3_5 {
        let _e253 = unnamed.worldLightParams[1u];
        wetness = clamp(_e253, 0f, 1f);
        let _e257 = unnamed.worldLightParams[2u];
        frost = clamp(_e257, 0f, 1f);
        let _e259 = base;
        luminance = dot(_e259.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e262 = wetness;
        let _e264 = base;
        let _e266 = (_e264.xyz * mix(1f, 0.82f, _e262));
        base[0u] = _e266.x;
        base[1u] = _e266.y;
        base[2u] = _e266.z;
        let _e273 = base;
        let _e275 = luminance;
        let _e277 = luminance;
        let _e279 = luminance;
        let _e281 = frost;
        let _e284 = mix(_e273.xyz, vec3<f32>((_e275 * 0.88f), (_e277 * 0.94f), _e279), vec3((_e281 * 0.55f)));
        base[0u] = _e284.x;
        base[1u] = _e284.y;
        base[2u] = _e284.z;
    }
    let _e293 = unnamed.materialFactors[0u];
    if (_e293 >= 0f) {
        let _e296 = unnamed.materialBaseColor;
        let _e297 = base;
        base = (_e297 * _e296);
    }
    let _e299 = color0_;
    let _e302 = unnamed.emissionRadiance;
    let _e305 = base;
    let _e307 = (_e305.xyz + (_e299.xyz * _e302.xyz));
    base[0u] = _e307.x;
    base[1u] = _e307.y;
    base[2u] = _e307.z;
    let _e314 = wired_advanced_fog_enabled_u0028_();
    if _e314 {
        let _e315 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e315;
        if override_type_3_6 {
            let _e316 = fogAmount;
            let _e318 = base;
            let _e320 = (_e318.xyz * (1f - _e316));
            base[0u] = _e320.x;
            base[1u] = _e320.y;
            base[2u] = _e320.z;
        } else {
            if override_type_3_7 {
                let _e327 = fogAmount;
                let _e329 = base;
                base = (_e329 * (1f - _e327));
            } else {
                if override_type_3_8 {
                    let _e331 = fogAmount;
                    let _e334 = base[3u];
                    base[3u] = (_e334 * (1f - _e331));
                } else {
                    let _e337 = base;
                    let _e340 = unnamed.advancedFogColorDensity;
                    let _e342 = fogAmount;
                    let _e344 = mix(_e337.xyz, _e340.xyz, vec3(_e342));
                    base[0u] = _e344.x;
                    base[1u] = _e344.y;
                    base[2u] = _e344.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e351 = base;
            let _e354 = fog[3u];
            let _e356 = (_e351.xyz * (1f - _e354));
            base[0u] = _e356.x;
            base[1u] = _e356.y;
            base[2u] = _e356.z;
        } else {
            if override_type_3_10 {
                let _e363 = base;
                let _e365 = fog[3u];
                base = (_e363 * (1f - _e365));
            } else {
                if override_type_3_11 {
                    let _e369 = base[3u];
                    let _e371 = fog[3u];
                    base[3u] = (_e369 * (1f - _e371));
                } else {
                    let _e375 = base;
                    let _e376 = fog;
                    let _e378 = unnamed.fogColor;
                    let _e381 = fog[3u];
                    base = mix(_e375, (_e376 * _e378), vec4(_e381));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e385 = base[3u];
        if (_e385 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e387 = base;
            let _e389 = base;
            if (dot(_e387.xyz, _e389.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e393 = base;
    out_color = _e393;
    param_67 = 1f;
    let _e394 = base;
    param_68 = _e394;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_67), (&param_68));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
