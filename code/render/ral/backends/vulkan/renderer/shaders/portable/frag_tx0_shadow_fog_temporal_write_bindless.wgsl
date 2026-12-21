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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e99 = (*value);
    let _e100 = (*value);
    let _e102 = all((_e99 == _e100));
    phi_130_ = _e102;
    if _e102 {
        let _e103 = (*value);
        phi_130_ = all((abs(_e103) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e108 = phi_130_;
    return _e108;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e99 = (*value_1);
    let _e100 = (*value_1);
    let _e102 = all((_e99 == _e100));
    phi_115_ = _e102;
    if _e102 {
        let _e103 = (*value_1);
        phi_115_ = all((abs(_e103) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e108 = phi_115_;
    return _e108;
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
    let _e110 = temporalOutcome_1;
    let _e111 = (_e110 != 1u);
    phi_154_ = _e111;
    if !(_e111) {
        let _e113 = temporalCurrentClip_1;
        param = _e113;
        let _e114 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e114);
    }
    let _e117 = phi_154_;
    phi_163_ = _e117;
    if !(_e117) {
        let _e119 = temporalPreviousClip_1;
        param_1 = _e119;
        let _e120 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e120);
    }
    let _e123 = phi_163_;
    phi_173_ = _e123;
    if !(_e123) {
        let _e126 = temporalCurrentClip_1[3u];
        phi_173_ = (_e126 <= 0.000001f);
    }
    let _e129 = phi_173_;
    phi_180_ = _e129;
    if !(_e129) {
        let _e132 = temporalPreviousClip_1[3u];
        phi_180_ = (_e132 <= 0.000001f);
    }
    let _e135 = phi_180_;
    if _e135 {
        return;
    }
    let _e136 = temporalCurrentClip_1;
    let _e139 = temporalCurrentClip_1[3u];
    currentNdc = (_e136.xy / vec2(_e139));
    let _e142 = temporalPreviousClip_1;
    let _e145 = temporalPreviousClip_1[3u];
    previousNdc = (_e142.xy / vec2(_e145));
    let _e148 = currentNdc;
    param_2 = _e148;
    let _e149 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e150 = !(_e149);
    phi_209_ = _e150;
    if !(_e150) {
        let _e152 = previousNdc;
        param_3 = _e152;
        let _e153 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e153);
    }
    let _e156 = phi_209_;
    if _e156 {
        return;
    }
    let _e157 = currentNdc;
    currentUv = ((_e157 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e160 = previousNdc;
    previousUv = ((_e160 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e163 = currentUv;
    let _e164 = previousUv;
    velocity = (_e163 - _e164);
    let _e166 = velocity;
    param_4 = _e166;
    let _e167 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e167) {
        return;
    }
    let _e169 = velocity;
    out_temporal_velocity = _e169;
    let _e170 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e170, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e101 + 0.5f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e108 = fogType;
    let _e111 = fogType;
    return (((_e106 > 0.5f) && (_e108 >= 1i)) && (_e111 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e101 = wired_advanced_fog_enabled_u0028_();
    if !(_e101) {
        return 0f;
    }
    let _e104 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e104, 0.000001f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e109 + 0.5f));
    let _e112 = fogType_1;
    if (_e112 == 1i) {
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e116 <= 0f) {
            return 0f;
        }
        let _e118 = viewDepth;
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e118 / _e121), 0f, 1f);
    }
    let _e126 = unnamed.advancedFogColorDensity[3u];
    let _e128 = viewDepth;
    opticalDepth = (max(_e126, 0f) * _e128);
    let _e130 = fogType_1;
    if (_e130 == 2i) {
        let _e132 = opticalDepth;
        return clamp((1f - exp(-(_e132))), 0f, 1f);
    }
    let _e137 = opticalDepth;
    let _e138 = opticalDepth;
    return clamp((1f - exp(-((_e137 * _e138)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e105 = (*worldDepth);
    let _e106 = (*receiver);
    let _e107 = (*bias);
    world = select(1f, 0.88f, (_e105 < (_e106 - _e107)));
    let _e111 = world;
    let _e112 = (*shell);
    let _e113 = world;
    filtered = (_e111 + ((_e112 - _e113) * 0.35f));
    let _e117 = (*opaque);
    let _e118 = filtered;
    let _e120 = (*opaque);
    let _e121 = filtered;
    return select(_e121, _e120, (_e117 < _e118));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e105 = (*receiver_1);
    let _e106 = (*bias_1);
    z = (_e105 - _e106);
    let _e108 = (*worldDepth_1);
    let _e109 = z;
    world_1 = select(1f, 0.88f, (_e108 < _e109));
    let _e112 = (*modelDepth);
    let _e113 = z;
    let _e114 = (_e112 >= _e113);
    phi_491_ = _e114;
    if !(_e114) {
        let _e116 = (*worldDepth_1);
        let _e117 = (*modelDepth);
        let _e119 = (*worldDepth_1);
        let _e120 = z;
        phi_491_ = ((_e116 > _e117) && (_e119 < _e120));
    }
    let _e124 = phi_491_;
    if _e124 {
        let _e125 = world_1;
        return _e125;
    }
    let _e126 = (*receiver_1);
    let _e127 = (*modelDepth);
    gap = ((_e126 - _e127) * 8192f);
    let _e130 = world_1;
    let _e131 = gap;
    return (_e130 * (0.48f + (0.52f * smoothstep(80f, 112f, _e131))));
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

    let _e134 = (*receiver_2);
    let _e135 = (*bias_2);
    z_1 = (_e134 - _e135);
    let _e137 = (*d00_);
    let _e138 = z_1;
    let _e140 = (*d10_);
    let _e141 = z_1;
    let _e144 = (*d01_);
    let _e145 = z_1;
    let _e148 = (*d11_);
    let _e149 = z_1;
    if ((((_e137 >= _e138) && (_e140 >= _e141)) && (_e144 >= _e145)) && (_e148 >= _e149)) {
        let _e152 = (*worldDepth_2);
        let _e153 = z_1;
        return select(1f, 0.88f, (_e152 < _e153));
    }
    let _e156 = (*worldDepth_2);
    param_5 = _e156;
    let _e157 = (*d00_);
    param_6 = _e157;
    let _e158 = (*receiver_2);
    param_7 = _e158;
    let _e159 = (*bias_2);
    param_8 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e160;
    let _e161 = (*worldDepth_2);
    param_9 = _e161;
    let _e162 = (*d10_);
    param_10 = _e162;
    let _e163 = (*receiver_2);
    param_11 = _e163;
    let _e164 = (*bias_2);
    param_12 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e165;
    let _e166 = (*worldDepth_2);
    param_13 = _e166;
    let _e167 = (*d01_);
    param_14 = _e167;
    let _e168 = (*receiver_2);
    param_15 = _e168;
    let _e169 = (*bias_2);
    param_16 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e170;
    let _e171 = (*worldDepth_2);
    param_17 = _e171;
    let _e172 = (*d11_);
    param_18 = _e172;
    let _e173 = (*receiver_2);
    param_19 = _e173;
    let _e174 = (*bias_2);
    param_20 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e175;
    let _e176 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e176);
    let _e178 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e178);
    let _e180 = a;
    let _e181 = b;
    let _e182 = a;
    let _e184 = (*x);
    row0_ = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = c;
    let _e188 = d;
    let _e189 = c;
    let _e191 = (*x);
    row1_ = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = row0_;
    let _e195 = row1_;
    let _e196 = row0_;
    let _e198 = (*y);
    mean = (_e194 + ((_e195 - _e196) * _e198));
    let _e201 = a;
    let _e202 = a;
    let _e204 = b;
    let _e205 = b;
    let _e207 = a;
    let _e208 = a;
    let _e211 = (*x);
    sq0_ = ((_e201 * _e202) + (((_e204 * _e205) - (_e207 * _e208)) * _e211));
    let _e214 = c;
    let _e215 = c;
    let _e217 = d;
    let _e218 = d;
    let _e220 = c;
    let _e221 = c;
    let _e224 = (*x);
    sq1_ = ((_e214 * _e215) + (((_e217 * _e218) - (_e220 * _e221)) * _e224));
    let _e227 = sq0_;
    let _e228 = sq1_;
    let _e229 = sq0_;
    let _e231 = (*y);
    let _e234 = mean;
    let _e235 = mean;
    variance = ((_e227 + ((_e228 - _e229) * _e231)) - (_e234 * _e235));
    let _e238 = mean;
    let _e239 = variance;
    return (_e238 - (1.75f * _e239));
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

    let _e112 = (*q);
    let _e118 = textureLoad(shadowMap, vec2<i32>(_e112.x, _e112.y), i32(_e112.z), 0i);
    let _e119 = (*q);
    let _e120 = (_e119 + vec3<i32>(1i, 0i, 0i));
    let _e126 = textureLoad(shadowMap, vec2<i32>(_e120.x, _e120.y), i32(_e120.z), 0i);
    let _e127 = (*q);
    let _e128 = (_e127 + vec3<i32>(0i, 1i, 0i));
    let _e134 = textureLoad(shadowMap, vec2<i32>(_e128.x, _e128.y), i32(_e128.z), 0i);
    let _e135 = (*q);
    let _e136 = (_e135 + vec3<i32>(1i, 1i, 0i));
    let _e142 = textureLoad(shadowMap, vec2<i32>(_e136.x, _e136.y), i32(_e136.z), 0i);
    let _e143 = (*world_2);
    param_21 = _e143;
    param_22 = _e118.x;
    param_23 = _e126.x;
    param_24 = _e134.x;
    param_25 = _e142.x;
    let _e149 = (*f)[0u];
    param_26 = _e149;
    let _e151 = (*f)[1u];
    param_27 = _e151;
    let _e152 = (*z_2);
    param_28 = _e152;
    let _e153 = (*bias_3);
    param_29 = _e153;
    let _e154 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e154;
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
        let _e126 = c_1;
        if (_e126 < 3i) {
            let _e128 = c_1;
            let _e131 = unnamed.cascadeMVP[_e128];
            let _e132 = (*worldPos);
            p = (_e131 * vec4<f32>(_e132.x, _e132.y, _e132.z, 1f)).xyz;
            let _e140 = p[0u];
            let _e143 = p[1u];
            let _e146 = (max(abs(_e140), abs(_e143)) >= 0.99f);
            phi_765_ = _e146;
            if !(_e146) {
                let _e149 = p[2u];
                phi_765_ = (_e149 <= 0f);
            }
            let _e152 = phi_765_;
            phi_772_ = _e152;
            if !(_e152) {
                let _e155 = p[2u];
                phi_772_ = (_e155 >= 1f);
            }
            let _e158 = phi_772_;
            if _e158 {
                continue;
            }
            let _e159 = c_1;
            (*outCascade) = _e159;
            let _e160 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e160).y;
            let _e163 = p;
            let _e167 = edge;
            texel = ((_e163.xy + vec2(1f)) * (0.5f * f32(_e167)));
            let _e171 = texel;
            let _e172 = vec2<i32>(_e171);
            let _e173 = c_1;
            let _e176 = vec3<i32>(_e172.x, _e172.y, _e173);
            let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
            world_3 = _e182.x;
            let _e184 = texel;
            let _e187 = vec2<i32>((_e184 - vec2(0.5f)));
            let _e188 = c_1;
            let _e192 = edge;
            q_1 = (vec3<i32>(_e187.x, _e187.y, _e188) + vec3<i32>(_e192, 0i, 0i));
            let _e195 = texel;
            f_1 = fract((_e195 - vec2(0.5f)));
            let _e199 = c_1;
            let _e200 = c_1;
            bias_4 = ((1.5f + (f32((_e199 * _e200)) * 2f)) / 8192f);
            let _e206 = q_1;
            param_30 = _e206;
            let _e207 = f_1;
            param_31 = _e207;
            let _e208 = world_3;
            param_32 = _e208;
            let _e210 = p[2u];
            param_33 = _e210;
            let _e211 = bias_4;
            param_34 = _e211;
            let _e212 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e212;
            let _e215 = unnamed.cascadeSplits[3u];
            if (_e215 <= 0f) {
                let _e217 = opaque_1;
                return _e217;
            }
            let _e218 = q_1;
            let _e219 = edge;
            param_35 = (_e218 + vec3<i32>(_e219, 0i, 0i));
            let _e222 = f_1;
            param_36 = _e222;
            let _e223 = world_3;
            param_37 = _e223;
            let _e225 = p[2u];
            param_38 = _e225;
            let _e226 = bias_4;
            param_39 = _e226;
            let _e227 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e227;
            let _e228 = opaque_1;
            param_40 = _e228;
            let _e229 = shell_1;
            param_41 = _e229;
            let _e230 = world_3;
            param_42 = _e230;
            let _e232 = p[2u];
            param_43 = _e232;
            let _e233 = bias_4;
            param_44 = _e233;
            let _e234 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e234;
        } else {
            break;
        }
        continuing {
            let _e235 = c_1;
            c_1 = (_e235 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e104 = (*rgb);
    let _e105 = shadowData_1;
    param_45 = _e105.xyz;
    let _e108 = shadowData_1[3u];
    param_46 = _e108;
    let _e109 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e110 = param_47;
    ignoredCascade = _e110;
    return (_e104 * _e109);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    if override_type_3_ {
        let _e101 = (*rgb_1);
        param_48 = _e101;
        let _e102 = frag_tex_coord0_1;
        param_49 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e103;
    }
    let _e104 = (*rgb_1);
    return _e104;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e101 = (*rgb_2);
    let _e104 = unnamed.worldLightParams[0u];
    boosted = (_e101 * _e104);
    let _e107 = boosted[0u];
    let _e109 = boosted[1u];
    let _e111 = boosted[2u];
    peak = max(_e107, max(_e109, _e111));
    let _e114 = peak;
    if (_e114 > 1f) {
        let _e116 = peak;
        let _e117 = boosted;
        boosted = (_e117 / vec3(_e116));
    }
    let _e120 = boosted;
    return _e120;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e102 = (*c_2);
    (*c_2) = max(_e102, vec3<f32>(0f, 0f, 0f));
    let _e104 = (*c_2);
    cutoff = (_e104 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e106 = (*c_2);
    lo = (_e106 / vec3(12.92f));
    let _e109 = (*c_2);
    hi = pow(((_e109 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e114 = hi;
    let _e115 = lo;
    let _e116 = cutoff;
    return mix(_e114, _e115, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e116));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e126 = (*uv);
    let _e127 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e121 >> bitcast<u32>(12i)) & 255u)], _e126);
    c_3 = _e127;
    let _e128 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e128))) == 0i) {
        let _e133 = c_3;
        param_50 = _e133.xyz;
        let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e135.x;
        c_3[1u] = _e135.y;
        c_3[2u] = _e135.z;
    }
    let _e142 = (*slot);
    if (lightmap_slot == (_e142 + 1i)) {
        let _e145 = c_3;
        param_51 = _e145.xyz;
        let _e147 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e147.x;
        c_3[1u] = _e147.y;
        c_3[2u] = _e147.z;
    }
    let _e154 = c_3;
    return _e154;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_52: vec3<f32>;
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

    let _e117 = unnamed.packed_indices[0i][3u];
    let _e123 = unnamed.packed_indices[0i][3u];
    let _e128 = fog_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    fog = _e129;
    let _e130 = frag_color0In_1;
    param_52 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e134 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e132.x, _e132.y, _e132.z, _e134);
    param_53 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_54 = _e139;
    param_55 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e140;
    let _e141 = sampledColor0_;
    let _e142 = frag_color0_;
    color0_ = (_e141 * _e142);
    let _e144 = color0_;
    base = _e144;
    let _e145 = color0_;
    base = _e145;
    let _e146 = base;
    param_56 = _e146.xyz;
    let _e148 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e148.x;
    base[1u] = _e148.y;
    base[2u] = _e148.z;
    if override_type_3_1 {
        let _e157 = unnamed.worldLightParams[1u];
        wetness = clamp(_e157, 0f, 1f);
        let _e161 = unnamed.worldLightParams[2u];
        frost = clamp(_e161, 0f, 1f);
        let _e163 = base;
        luminance = dot(_e163.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e166 = wetness;
        let _e168 = base;
        let _e170 = (_e168.xyz * mix(1f, 0.82f, _e166));
        base[0u] = _e170.x;
        base[1u] = _e170.y;
        base[2u] = _e170.z;
        let _e177 = base;
        let _e179 = luminance;
        let _e181 = luminance;
        let _e183 = luminance;
        let _e185 = frost;
        let _e188 = mix(_e177.xyz, vec3<f32>((_e179 * 0.88f), (_e181 * 0.94f), _e183), vec3((_e185 * 0.55f)));
        base[0u] = _e188.x;
        base[1u] = _e188.y;
        base[2u] = _e188.z;
    }
    let _e197 = unnamed.materialFactors[0u];
    if (_e197 >= 0f) {
        let _e200 = unnamed.materialBaseColor;
        let _e201 = base;
        base = (_e201 * _e200);
    }
    let _e203 = color0_;
    let _e206 = unnamed.emissionRadiance;
    let _e209 = base;
    let _e211 = (_e209.xyz + (_e203.xyz * _e206.xyz));
    base[0u] = _e211.x;
    base[1u] = _e211.y;
    base[2u] = _e211.z;
    let _e218 = wired_advanced_fog_enabled_u0028_();
    if _e218 {
        let _e219 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e219;
        if override_type_3_2 {
            let _e220 = fogAmount;
            let _e222 = base;
            let _e224 = (_e222.xyz * (1f - _e220));
            base[0u] = _e224.x;
            base[1u] = _e224.y;
            base[2u] = _e224.z;
        } else {
            if override_type_3_3 {
                let _e231 = fogAmount;
                let _e233 = base;
                base = (_e233 * (1f - _e231));
            } else {
                if override_type_3_4 {
                    let _e235 = fogAmount;
                    let _e238 = base[3u];
                    base[3u] = (_e238 * (1f - _e235));
                } else {
                    let _e241 = base;
                    let _e244 = unnamed.advancedFogColorDensity;
                    let _e246 = fogAmount;
                    let _e248 = mix(_e241.xyz, _e244.xyz, vec3(_e246));
                    base[0u] = _e248.x;
                    base[1u] = _e248.y;
                    base[2u] = _e248.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e255 = base;
            let _e258 = fog[3u];
            let _e260 = (_e255.xyz * (1f - _e258));
            base[0u] = _e260.x;
            base[1u] = _e260.y;
            base[2u] = _e260.z;
        } else {
            if override_type_3_6 {
                let _e267 = base;
                let _e269 = fog[3u];
                base = (_e267 * (1f - _e269));
            } else {
                if override_type_3_7 {
                    let _e273 = base[3u];
                    let _e275 = fog[3u];
                    base[3u] = (_e273 * (1f - _e275));
                } else {
                    let _e279 = base;
                    let _e280 = fog;
                    let _e282 = unnamed.fogColor;
                    let _e285 = fog[3u];
                    base = mix(_e279, (_e280 * _e282), vec4(_e285));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e289 = base[3u];
        if (_e289 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e291 = base;
            let _e293 = base;
            if (dot(_e291.xyz, _e293.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e297 = base;
    out_color = _e297;
    param_57 = 1f;
    let _e298 = base;
    param_58 = _e298;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_57), (&param_58));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
