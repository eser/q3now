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
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_134_: bool;

    let _e109 = (*value);
    let _e110 = (*value);
    let _e112 = all((_e109 == _e110));
    phi_134_ = _e112;
    if _e112 {
        let _e113 = (*value);
        phi_134_ = all((abs(_e113) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_134_;
    return _e118;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_119_: bool;

    let _e109 = (*value_1);
    let _e110 = (*value_1);
    let _e112 = all((_e109 == _e110));
    phi_119_ = _e112;
    if _e112 {
        let _e113 = (*value_1);
        phi_119_ = all((abs(_e113) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_119_;
    return _e118;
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
    let _e120 = temporalOutcome_1;
    let _e121 = (_e120 != 1u);
    phi_158_ = _e121;
    if !(_e121) {
        let _e123 = temporalCurrentClip_1;
        param = _e123;
        let _e124 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_158_ = !(_e124);
    }
    let _e127 = phi_158_;
    phi_167_ = _e127;
    if !(_e127) {
        let _e129 = temporalPreviousClip_1;
        param_1 = _e129;
        let _e130 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_167_ = !(_e130);
    }
    let _e133 = phi_167_;
    phi_177_ = _e133;
    if !(_e133) {
        let _e136 = temporalCurrentClip_1[3u];
        phi_177_ = (_e136 <= 0.000001f);
    }
    let _e139 = phi_177_;
    phi_184_ = _e139;
    if !(_e139) {
        let _e142 = temporalPreviousClip_1[3u];
        phi_184_ = (_e142 <= 0.000001f);
    }
    let _e145 = phi_184_;
    if _e145 {
        return;
    }
    let _e146 = temporalCurrentClip_1;
    let _e149 = temporalCurrentClip_1[3u];
    currentNdc = (_e146.xy / vec2(_e149));
    let _e152 = temporalPreviousClip_1;
    let _e155 = temporalPreviousClip_1[3u];
    previousNdc = (_e152.xy / vec2(_e155));
    let _e158 = currentNdc;
    param_2 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e160 = !(_e159);
    phi_213_ = _e160;
    if !(_e160) {
        let _e162 = previousNdc;
        param_3 = _e162;
        let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e163);
    }
    let _e166 = phi_213_;
    if _e166 {
        return;
    }
    let _e167 = currentNdc;
    currentUv = ((_e167 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e170 = previousNdc;
    previousUv = ((_e170 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e173 = currentUv;
    let _e174 = previousUv;
    velocity = (_e173 - _e174);
    let _e176 = velocity;
    param_4 = _e176;
    let _e177 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e177) {
        return;
    }
    let _e179 = velocity;
    out_temporal_velocity = _e179;
    let _e180 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e180, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e111 + 0.5f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e118 = fogType;
    let _e121 = fogType;
    return (((_e116 > 0.5f) && (_e118 >= 1i)) && (_e121 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e111 = wired_advanced_fog_enabled_u0028_();
    if !(_e111) {
        return 0f;
    }
    let _e114 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e114, 0.000001f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e119 + 0.5f));
    let _e122 = fogType_1;
    if (_e122 == 1i) {
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e126 <= 0f) {
            return 0f;
        }
        let _e128 = viewDepth;
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e128 / _e131), 0f, 1f);
    }
    let _e136 = unnamed.advancedFogColorDensity[3u];
    let _e138 = viewDepth;
    opticalDepth = (max(_e136, 0f) * _e138);
    let _e140 = fogType_1;
    if (_e140 == 2i) {
        let _e142 = opticalDepth;
        return clamp((1f - exp(-(_e142))), 0f, 1f);
    }
    let _e147 = opticalDepth;
    let _e148 = opticalDepth;
    return clamp((1f - exp(-((_e147 * _e148)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e115 = (*worldDepth);
    let _e116 = (*receiver);
    let _e117 = (*bias);
    world = select(1f, 0.88f, (_e115 < (_e116 - _e117)));
    let _e121 = world;
    let _e122 = (*shell);
    let _e123 = world;
    filtered = (_e121 + ((_e122 - _e123) * 0.35f));
    let _e127 = (*opaque);
    let _e128 = filtered;
    let _e130 = (*opaque);
    let _e131 = filtered;
    return select(_e131, _e130, (_e127 < _e128));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_499_: bool;

    let _e115 = (*receiver_1);
    let _e116 = (*bias_1);
    z = (_e115 - _e116);
    let _e118 = (*worldDepth_1);
    let _e119 = z;
    world_1 = select(1f, 0.88f, (_e118 < _e119));
    let _e122 = (*modelDepth);
    let _e123 = z;
    let _e124 = (_e122 >= _e123);
    phi_499_ = _e124;
    if !(_e124) {
        let _e126 = (*worldDepth_1);
        let _e127 = (*modelDepth);
        let _e129 = (*worldDepth_1);
        let _e130 = z;
        phi_499_ = ((_e126 > _e127) && (_e129 < _e130));
    }
    let _e134 = phi_499_;
    if _e134 {
        let _e135 = world_1;
        return _e135;
    }
    let _e136 = (*receiver_1);
    let _e137 = (*modelDepth);
    gap = ((_e136 - _e137) * 8192f);
    let _e140 = world_1;
    let _e141 = gap;
    return (_e140 * (0.48f + (0.52f * smoothstep(80f, 112f, _e141))));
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

    let _e144 = (*receiver_2);
    let _e145 = (*bias_2);
    z_1 = (_e144 - _e145);
    let _e147 = (*d00_);
    let _e148 = z_1;
    let _e150 = (*d10_);
    let _e151 = z_1;
    let _e154 = (*d01_);
    let _e155 = z_1;
    let _e158 = (*d11_);
    let _e159 = z_1;
    if ((((_e147 >= _e148) && (_e150 >= _e151)) && (_e154 >= _e155)) && (_e158 >= _e159)) {
        let _e162 = (*worldDepth_2);
        let _e163 = z_1;
        return select(1f, 0.88f, (_e162 < _e163));
    }
    let _e166 = (*worldDepth_2);
    param_5 = _e166;
    let _e167 = (*d00_);
    param_6 = _e167;
    let _e168 = (*receiver_2);
    param_7 = _e168;
    let _e169 = (*bias_2);
    param_8 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e170;
    let _e171 = (*worldDepth_2);
    param_9 = _e171;
    let _e172 = (*d10_);
    param_10 = _e172;
    let _e173 = (*receiver_2);
    param_11 = _e173;
    let _e174 = (*bias_2);
    param_12 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e175;
    let _e176 = (*worldDepth_2);
    param_13 = _e176;
    let _e177 = (*d01_);
    param_14 = _e177;
    let _e178 = (*receiver_2);
    param_15 = _e178;
    let _e179 = (*bias_2);
    param_16 = _e179;
    let _e180 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e180;
    let _e181 = (*worldDepth_2);
    param_17 = _e181;
    let _e182 = (*d11_);
    param_18 = _e182;
    let _e183 = (*receiver_2);
    param_19 = _e183;
    let _e184 = (*bias_2);
    param_20 = _e184;
    let _e185 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e185;
    let _e186 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e186);
    let _e188 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e188);
    let _e190 = a;
    let _e191 = b;
    let _e192 = a;
    let _e194 = (*x);
    row0_ = (_e190 + ((_e191 - _e192) * _e194));
    let _e197 = c;
    let _e198 = d;
    let _e199 = c;
    let _e201 = (*x);
    row1_ = (_e197 + ((_e198 - _e199) * _e201));
    let _e204 = row0_;
    let _e205 = row1_;
    let _e206 = row0_;
    let _e208 = (*y);
    mean = (_e204 + ((_e205 - _e206) * _e208));
    let _e211 = a;
    let _e212 = a;
    let _e214 = b;
    let _e215 = b;
    let _e217 = a;
    let _e218 = a;
    let _e221 = (*x);
    sq0_ = ((_e211 * _e212) + (((_e214 * _e215) - (_e217 * _e218)) * _e221));
    let _e224 = c;
    let _e225 = c;
    let _e227 = d;
    let _e228 = d;
    let _e230 = c;
    let _e231 = c;
    let _e234 = (*x);
    sq1_ = ((_e224 * _e225) + (((_e227 * _e228) - (_e230 * _e231)) * _e234));
    let _e237 = sq0_;
    let _e238 = sq1_;
    let _e239 = sq0_;
    let _e241 = (*y);
    let _e244 = mean;
    let _e245 = mean;
    variance = ((_e237 + ((_e238 - _e239) * _e241)) - (_e244 * _e245));
    let _e248 = mean;
    let _e249 = variance;
    return (_e248 - (1.75f * _e249));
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

    let _e122 = (*q);
    let _e128 = textureLoad(shadowMap, vec2<i32>(_e122.x, _e122.y), i32(_e122.z), 0i);
    let _e129 = (*q);
    let _e130 = (_e129 + vec3<i32>(1i, 0i, 0i));
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(0i, 1i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*q);
    let _e146 = (_e145 + vec3<i32>(1i, 1i, 0i));
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*world_2);
    param_21 = _e153;
    param_22 = _e128.x;
    param_23 = _e136.x;
    param_24 = _e144.x;
    param_25 = _e152.x;
    let _e159 = (*f)[0u];
    param_26 = _e159;
    let _e161 = (*f)[1u];
    param_27 = _e161;
    let _e162 = (*z_2);
    param_28 = _e162;
    let _e163 = (*bias_3);
    param_29 = _e163;
    let _e164 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e164;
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
        let _e136 = c_1;
        if (_e136 < 3i) {
            let _e138 = c_1;
            let _e141 = unnamed.cascadeMVP[_e138];
            let _e142 = (*worldPos);
            p = (_e141 * vec4<f32>(_e142.x, _e142.y, _e142.z, 1f)).xyz;
            let _e150 = p[0u];
            let _e153 = p[1u];
            let _e156 = (max(abs(_e150), abs(_e153)) >= 0.99f);
            phi_773_ = _e156;
            if !(_e156) {
                let _e159 = p[2u];
                phi_773_ = (_e159 <= 0f);
            }
            let _e162 = phi_773_;
            phi_780_ = _e162;
            if !(_e162) {
                let _e165 = p[2u];
                phi_780_ = (_e165 >= 1f);
            }
            let _e168 = phi_780_;
            if _e168 {
                continue;
            }
            let _e169 = c_1;
            (*outCascade) = _e169;
            let _e170 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e170).y;
            let _e173 = p;
            let _e177 = edge;
            texel = ((_e173.xy + vec2(1f)) * (0.5f * f32(_e177)));
            let _e181 = texel;
            let _e182 = vec2<i32>(_e181);
            let _e183 = c_1;
            let _e186 = vec3<i32>(_e182.x, _e182.y, _e183);
            let _e192 = textureLoad(shadowMap, vec2<i32>(_e186.x, _e186.y), i32(_e186.z), 0i);
            world_3 = _e192.x;
            let _e194 = texel;
            let _e197 = vec2<i32>((_e194 - vec2(0.5f)));
            let _e198 = c_1;
            let _e202 = edge;
            q_1 = (vec3<i32>(_e197.x, _e197.y, _e198) + vec3<i32>(_e202, 0i, 0i));
            let _e205 = texel;
            f_1 = fract((_e205 - vec2(0.5f)));
            let _e209 = c_1;
            let _e210 = c_1;
            bias_4 = ((1.5f + (f32((_e209 * _e210)) * 2f)) / 8192f);
            let _e216 = q_1;
            param_30 = _e216;
            let _e217 = f_1;
            param_31 = _e217;
            let _e218 = world_3;
            param_32 = _e218;
            let _e220 = p[2u];
            param_33 = _e220;
            let _e221 = bias_4;
            param_34 = _e221;
            let _e222 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e222;
            let _e225 = unnamed.cascadeSplits[3u];
            if (_e225 <= 0f) {
                let _e227 = opaque_1;
                return _e227;
            }
            let _e228 = q_1;
            let _e229 = edge;
            param_35 = (_e228 + vec3<i32>(_e229, 0i, 0i));
            let _e232 = f_1;
            param_36 = _e232;
            let _e233 = world_3;
            param_37 = _e233;
            let _e235 = p[2u];
            param_38 = _e235;
            let _e236 = bias_4;
            param_39 = _e236;
            let _e237 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e237;
            let _e238 = opaque_1;
            param_40 = _e238;
            let _e239 = shell_1;
            param_41 = _e239;
            let _e240 = world_3;
            param_42 = _e240;
            let _e242 = p[2u];
            param_43 = _e242;
            let _e243 = bias_4;
            param_44 = _e243;
            let _e244 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e244;
        } else {
            break;
        }
        continuing {
            let _e245 = c_1;
            c_1 = (_e245 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e114 = (*rgb);
    let _e115 = shadowData_1;
    param_45 = _e115.xyz;
    let _e118 = shadowData_1[3u];
    param_46 = _e118;
    let _e119 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e120 = param_47;
    ignoredCascade = _e120;
    return (_e114 * _e119);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e109 = (*staticLighting);
    return (_e109 > 0i);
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
    let _e116 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e116) {
        let _e118 = (*rgb_1);
        return _e118;
    }
    if override_type_3_ {
        let _e119 = (*rgb_1);
        param_49 = _e119;
        let _e120 = frag_tex_coord0_1;
        param_50 = _e120;
        let _e121 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e121;
    }
    if override_type_3_1 {
        let _e122 = (*rgb_1);
        param_51 = _e122;
        let _e123 = frag_tex_coord1_1;
        param_52 = _e123;
        let _e124 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e124;
    }
    if override_type_3_2 {
        let _e125 = (*rgb_1);
        param_53 = _e125;
        let _e126 = frag_tex_coord2_1;
        param_54 = _e126;
        let _e127 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_53), (&param_54));
        return _e127;
    }
    let _e128 = (*rgb_1);
    return _e128;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e111 = (*rgb_2);
    let _e114 = unnamed.worldLightParams[0u];
    boosted = (_e111 * _e114);
    let _e117 = boosted[0u];
    let _e119 = boosted[1u];
    let _e121 = boosted[2u];
    peak = max(_e117, max(_e119, _e121));
    let _e124 = peak;
    if (_e124 > 1f) {
        let _e126 = peak;
        let _e127 = boosted;
        boosted = (_e127 / vec3(_e126));
    }
    let _e130 = boosted;
    return _e130;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e112 = (*c_2);
    (*c_2) = max(_e112, vec3<f32>(0f, 0f, 0f));
    let _e114 = (*c_2);
    cutoff = (_e114 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e116 = (*c_2);
    lo = (_e116 / vec3(12.92f));
    let _e119 = (*c_2);
    hi = pow(((_e119 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e124 = hi;
    let _e125 = lo;
    let _e126 = cutoff;
    return mix(_e124, _e125, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e126));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;

    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e124 = (*role);
    let _e126 = (*role);
    let _e131 = unnamed.packed_indices[(_e124 / 4u)][(_e126 % 4u)];
    let _e136 = (*uv);
    let _e137 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    c_3 = _e137;
    let _e138 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e138))) == 0i) {
        let _e143 = c_3;
        param_55 = _e143.xyz;
        let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_55));
        c_3[0u] = _e145.x;
        c_3[1u] = _e145.y;
        c_3[2u] = _e145.z;
    }
    let _e152 = (*slot);
    if (lightmap_slot == (_e152 + 1i)) {
        let _e155 = c_3;
        param_56 = _e155.xyz;
        let _e157 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_56));
        c_3[0u] = _e157.x;
        c_3[1u] = _e157.y;
        c_3[2u] = _e157.z;
    }
    let _e164 = c_3;
    return _e164;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_57: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_58: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_59: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor1_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var sampledColor2_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_69: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_70: f32;
    var param_71: vec4<f32>;
    var phi_1258_: bool;

    let _e149 = frag_color0In_1;
    param_57 = _e149.xyz;
    let _e151 = sRGBToLinear_u0028_vf3_u003b((&param_57));
    let _e153 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e151.x, _e151.y, _e151.z, _e153);
    let _e158 = frag_color1In_1;
    param_58 = _e158.xyz;
    let _e160 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e162 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e160.x, _e160.y, _e160.z, _e162);
    let _e167 = frag_color2In_1;
    param_59 = _e167.xyz;
    let _e169 = sRGBToLinear_u0028_vf3_u003b((&param_59));
    let _e171 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e169.x, _e169.y, _e169.z, _e171);
    param_60 = 0u;
    let _e176 = frag_tex_coord0_1;
    param_61 = _e176;
    param_62 = 0i;
    let _e177 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor0_ = _e177;
    param_63 = 1u;
    let _e178 = frag_tex_coord1_1;
    param_64 = _e178;
    param_65 = 1i;
    let _e179 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor1_ = _e179;
    param_66 = 2u;
    let _e180 = frag_tex_coord2_1;
    param_67 = _e180;
    param_68 = 2i;
    let _e181 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor2_ = _e181;
    let _e182 = sampledColor0_;
    let _e183 = frag_color0_;
    color0_ = (_e182 * _e183);
    if override_type_3_5 {
        let _e185 = sampledColor1_;
        let _e186 = frag_color1_;
        color1_ = (_e185 * _e186);
        let _e188 = sampledColor2_;
        let _e189 = frag_color2_;
        color2_ = (_e188 * _e189);
        let _e191 = color0_;
        let _e193 = color1_;
        let _e196 = color2_;
        let _e198 = ((_e191.xyz + _e193.xyz) + _e196.xyz);
        let _e200 = color0_[3u];
        let _e202 = color1_[3u];
        let _e205 = color2_[3u];
        base = vec4<f32>(_e198.x, _e198.y, _e198.z, ((_e200 * _e202) * _e205));
    } else {
        if override_type_3_6 {
            let _e211 = sampledColor1_;
            let _e212 = frag_color1_;
            color1_1 = (_e211 * _e212);
            let _e214 = sampledColor2_;
            let _e215 = frag_color2_;
            color2_1 = (_e214 * _e215);
            let _e218 = color0_[3u];
            let _e219 = color0_;
            color0_ = (_e219 * _e218);
            let _e222 = color1_1[3u];
            let _e223 = color1_1;
            color1_1 = (_e223 * _e222);
            let _e226 = color2_1[3u];
            let _e227 = color2_1;
            color2_1 = (_e227 * _e226);
            let _e229 = color0_;
            let _e231 = color1_1;
            let _e234 = color2_1;
            let _e236 = ((_e229.xyz + _e231.xyz) + _e234.xyz);
            let _e238 = color0_[3u];
            let _e240 = color1_1[3u];
            let _e243 = color2_1[3u];
            base = vec4<f32>(_e236.x, _e236.y, _e236.z, ((_e238 * _e240) * _e243));
        } else {
            if override_type_3_7 {
                let _e249 = sampledColor1_;
                let _e250 = frag_color1_;
                color1_2 = (_e249 * _e250);
                let _e252 = sampledColor2_;
                let _e253 = frag_color2_;
                color2_2 = (_e252 * _e253);
                let _e256 = color0_[3u];
                let _e258 = color0_;
                color0_ = (_e258 * (1f - _e256));
                let _e261 = color1_2[3u];
                let _e263 = color1_2;
                color1_2 = (_e263 * (1f - _e261));
                let _e266 = color2_2[3u];
                let _e268 = color2_2;
                color2_2 = (_e268 * (1f - _e266));
                let _e270 = color0_;
                let _e272 = color1_2;
                let _e275 = color2_2;
                let _e277 = ((_e270.xyz + _e272.xyz) + _e275.xyz);
                let _e279 = color0_[3u];
                let _e281 = color1_2[3u];
                let _e284 = color2_2[3u];
                base = vec4<f32>(_e277.x, _e277.y, _e277.z, ((_e279 * _e281) * _e284));
            } else {
                if override_type_3_8 {
                    let _e290 = sampledColor1_;
                    let _e291 = frag_color1_;
                    color1_3 = (_e290 * _e291);
                    let _e293 = sampledColor2_;
                    let _e294 = frag_color2_;
                    color2_3 = (_e293 * _e294);
                    let _e296 = color0_;
                    let _e297 = color1_3;
                    let _e299 = color1_3[3u];
                    let _e302 = color2_3;
                    let _e304 = color2_3[3u];
                    base = mix(mix(_e296, _e297, vec4(_e299)), _e302, vec4(_e304));
                } else {
                    if override_type_3_9 {
                        let _e307 = sampledColor1_;
                        let _e308 = frag_color1_;
                        color1_4 = (_e307 * _e308);
                        let _e310 = sampledColor2_;
                        let _e311 = frag_color2_;
                        color2_4 = (_e310 * _e311);
                        let _e313 = color2_4;
                        let _e314 = color1_4;
                        let _e315 = color0_;
                        let _e317 = color1_4[3u];
                        let _e321 = color2_4[3u];
                        base = mix(_e313, mix(_e314, _e315, vec4(_e317)), vec4(_e321));
                    } else {
                        if override_type_3_10 {
                            let _e324 = sampledColor1_;
                            let _e325 = frag_color1_;
                            color1_5 = (_e324 * _e325);
                            let _e327 = sampledColor2_;
                            let _e328 = frag_color2_;
                            color2_5 = (_e327 * _e328);
                            let _e330 = color2_5;
                            let _e332 = color2_5[3u];
                            let _e335 = color1_5;
                            let _e337 = color1_5[3u];
                            let _e341 = color0_;
                            base = (((_e330 + vec4(_e332)) * (_e335 + vec4(_e337))) * _e341);
                        } else {
                            let _e343 = sampledColor1_;
                            let _e344 = frag_color1_;
                            color1_6 = (_e343 * _e344);
                            let _e346 = sampledColor2_;
                            let _e347 = frag_color2_;
                            color2_6 = (_e346 * _e347);
                            let _e349 = color0_;
                            let _e351 = color1_6;
                            let _e354 = color2_6;
                            let _e356 = ((_e349.xyz * _e351.xyz) * _e354.xyz);
                            base[0u] = _e356.x;
                            base[1u] = _e356.y;
                            base[2u] = _e356.z;
                            let _e364 = color0_[3u];
                            let _e366 = color1_6[3u];
                            let _e369 = color2_6[3u];
                            base[3u] = ((_e364 * _e366) * _e369);
                        }
                    }
                }
            }
        }
    }
    let _e372 = base;
    param_69 = _e372.xyz;
    let _e374 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_69));
    base[0u] = _e374.x;
    base[1u] = _e374.y;
    base[2u] = _e374.z;
    phi_1258_ = override_type_3_11;
    if override_type_3_11 {
        let _e382 = unnamed.worldLightParams;
        phi_1258_ = any((_e382.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e387 = phi_1258_;
    if _e387 {
        let _e390 = unnamed.worldLightParams[1u];
        wetness = clamp(_e390, 0f, 1f);
        let _e394 = unnamed.worldLightParams[2u];
        frost = clamp(_e394, 0f, 1f);
        let _e396 = base;
        luminance = dot(_e396.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e399 = wetness;
        let _e401 = base;
        let _e403 = (_e401.xyz * mix(1f, 0.82f, _e399));
        base[0u] = _e403.x;
        base[1u] = _e403.y;
        base[2u] = _e403.z;
        let _e410 = base;
        let _e412 = luminance;
        let _e414 = luminance;
        let _e416 = luminance;
        let _e418 = frost;
        let _e421 = mix(_e410.xyz, vec3<f32>((_e412 * 0.88f), (_e414 * 0.94f), _e416), vec3((_e418 * 0.55f)));
        base[0u] = _e421.x;
        base[1u] = _e421.y;
        base[2u] = _e421.z;
    }
    let _e430 = unnamed.materialFactors[0u];
    if (_e430 >= 0f) {
        let _e433 = unnamed.materialBaseColor;
        let _e434 = base;
        base = (_e434 * _e433);
    }
    let _e436 = color0_;
    let _e439 = unnamed.emissionRadiance;
    let _e442 = base;
    let _e444 = (_e442.xyz + (_e436.xyz * _e439.xyz));
    base[0u] = _e444.x;
    base[1u] = _e444.y;
    base[2u] = _e444.z;
    let _e451 = wired_advanced_fog_enabled_u0028_();
    if _e451 {
        let _e452 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e452;
        let _e453 = base;
        let _e456 = unnamed.advancedFogColorDensity;
        let _e458 = fogAmount;
        let _e460 = mix(_e453.xyz, _e456.xyz, vec3(_e458));
        base[0u] = _e460.x;
        base[1u] = _e460.y;
        base[2u] = _e460.z;
    }
    if override_type_3_12 {
        let _e468 = base[3u];
        if (_e468 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e470 = base;
            let _e472 = base;
            if (dot(_e470.xyz, _e472.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e476 = base;
    out_color = _e476;
    param_70 = 1f;
    let _e477 = base;
    param_71 = _e477;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_70), (&param_71));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
