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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e98 = (*value);
    let _e99 = (*value);
    let _e101 = all((_e98 == _e99));
    phi_130_ = _e101;
    if _e101 {
        let _e102 = (*value);
        phi_130_ = all((abs(_e102) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e107 = phi_130_;
    return _e107;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e98 = (*value_1);
    let _e99 = (*value_1);
    let _e101 = all((_e98 == _e99));
    phi_115_ = _e101;
    if _e101 {
        let _e102 = (*value_1);
        phi_115_ = all((abs(_e102) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e107 = phi_115_;
    return _e107;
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
    let _e109 = temporalOutcome_1;
    let _e110 = (_e109 != 1u);
    phi_154_ = _e110;
    if !(_e110) {
        let _e112 = temporalCurrentClip_1;
        param = _e112;
        let _e113 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e113);
    }
    let _e116 = phi_154_;
    phi_163_ = _e116;
    if !(_e116) {
        let _e118 = temporalPreviousClip_1;
        param_1 = _e118;
        let _e119 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e119);
    }
    let _e122 = phi_163_;
    phi_173_ = _e122;
    if !(_e122) {
        let _e125 = temporalCurrentClip_1[3u];
        phi_173_ = (_e125 <= 0.000001f);
    }
    let _e128 = phi_173_;
    phi_180_ = _e128;
    if !(_e128) {
        let _e131 = temporalPreviousClip_1[3u];
        phi_180_ = (_e131 <= 0.000001f);
    }
    let _e134 = phi_180_;
    if _e134 {
        return;
    }
    let _e135 = temporalCurrentClip_1;
    let _e138 = temporalCurrentClip_1[3u];
    currentNdc = (_e135.xy / vec2(_e138));
    let _e141 = temporalPreviousClip_1;
    let _e144 = temporalPreviousClip_1[3u];
    previousNdc = (_e141.xy / vec2(_e144));
    let _e147 = currentNdc;
    param_2 = _e147;
    let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e149 = !(_e148);
    phi_209_ = _e149;
    if !(_e149) {
        let _e151 = previousNdc;
        param_3 = _e151;
        let _e152 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e152);
    }
    let _e155 = phi_209_;
    if _e155 {
        return;
    }
    let _e156 = currentNdc;
    currentUv = ((_e156 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e159 = previousNdc;
    previousUv = ((_e159 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e162 = currentUv;
    let _e163 = previousUv;
    velocity = (_e162 - _e163);
    let _e165 = velocity;
    param_4 = _e165;
    let _e166 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e166) {
        return;
    }
    let _e168 = velocity;
    out_temporal_velocity = _e168;
    let _e169 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e169, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e104 = (*worldDepth);
    let _e105 = (*receiver);
    let _e106 = (*bias);
    world = select(1f, 0.88f, (_e104 < (_e105 - _e106)));
    let _e110 = world;
    let _e111 = (*shell);
    let _e112 = world;
    filtered = (_e110 + ((_e111 - _e112) * 0.35f));
    let _e116 = (*opaque);
    let _e117 = filtered;
    let _e119 = (*opaque);
    let _e120 = filtered;
    return select(_e120, _e119, (_e116 < _e117));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e104 = (*receiver_1);
    let _e105 = (*bias_1);
    z = (_e104 - _e105);
    let _e107 = (*worldDepth_1);
    let _e108 = z;
    world_1 = select(1f, 0.88f, (_e107 < _e108));
    let _e111 = (*modelDepth);
    let _e112 = z;
    let _e113 = (_e111 >= _e112);
    phi_491_ = _e113;
    if !(_e113) {
        let _e115 = (*worldDepth_1);
        let _e116 = (*modelDepth);
        let _e118 = (*worldDepth_1);
        let _e119 = z;
        phi_491_ = ((_e115 > _e116) && (_e118 < _e119));
    }
    let _e123 = phi_491_;
    if _e123 {
        let _e124 = world_1;
        return _e124;
    }
    let _e125 = (*receiver_1);
    let _e126 = (*modelDepth);
    gap = ((_e125 - _e126) * 8192f);
    let _e129 = world_1;
    let _e130 = gap;
    return (_e129 * (0.48f + (0.52f * smoothstep(80f, 112f, _e130))));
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

    let _e133 = (*receiver_2);
    let _e134 = (*bias_2);
    z_1 = (_e133 - _e134);
    let _e136 = (*d00_);
    let _e137 = z_1;
    let _e139 = (*d10_);
    let _e140 = z_1;
    let _e143 = (*d01_);
    let _e144 = z_1;
    let _e147 = (*d11_);
    let _e148 = z_1;
    if ((((_e136 >= _e137) && (_e139 >= _e140)) && (_e143 >= _e144)) && (_e147 >= _e148)) {
        let _e151 = (*worldDepth_2);
        let _e152 = z_1;
        return select(1f, 0.88f, (_e151 < _e152));
    }
    let _e155 = (*worldDepth_2);
    param_5 = _e155;
    let _e156 = (*d00_);
    param_6 = _e156;
    let _e157 = (*receiver_2);
    param_7 = _e157;
    let _e158 = (*bias_2);
    param_8 = _e158;
    let _e159 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e159;
    let _e160 = (*worldDepth_2);
    param_9 = _e160;
    let _e161 = (*d10_);
    param_10 = _e161;
    let _e162 = (*receiver_2);
    param_11 = _e162;
    let _e163 = (*bias_2);
    param_12 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e164;
    let _e165 = (*worldDepth_2);
    param_13 = _e165;
    let _e166 = (*d01_);
    param_14 = _e166;
    let _e167 = (*receiver_2);
    param_15 = _e167;
    let _e168 = (*bias_2);
    param_16 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e169;
    let _e170 = (*worldDepth_2);
    param_17 = _e170;
    let _e171 = (*d11_);
    param_18 = _e171;
    let _e172 = (*receiver_2);
    param_19 = _e172;
    let _e173 = (*bias_2);
    param_20 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e174;
    let _e175 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e175);
    let _e177 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e177);
    let _e179 = a;
    let _e180 = b;
    let _e181 = a;
    let _e183 = (*x);
    row0_ = (_e179 + ((_e180 - _e181) * _e183));
    let _e186 = c;
    let _e187 = d;
    let _e188 = c;
    let _e190 = (*x);
    row1_ = (_e186 + ((_e187 - _e188) * _e190));
    let _e193 = row0_;
    let _e194 = row1_;
    let _e195 = row0_;
    let _e197 = (*y);
    mean = (_e193 + ((_e194 - _e195) * _e197));
    let _e200 = a;
    let _e201 = a;
    let _e203 = b;
    let _e204 = b;
    let _e206 = a;
    let _e207 = a;
    let _e210 = (*x);
    sq0_ = ((_e200 * _e201) + (((_e203 * _e204) - (_e206 * _e207)) * _e210));
    let _e213 = c;
    let _e214 = c;
    let _e216 = d;
    let _e217 = d;
    let _e219 = c;
    let _e220 = c;
    let _e223 = (*x);
    sq1_ = ((_e213 * _e214) + (((_e216 * _e217) - (_e219 * _e220)) * _e223));
    let _e226 = sq0_;
    let _e227 = sq1_;
    let _e228 = sq0_;
    let _e230 = (*y);
    let _e233 = mean;
    let _e234 = mean;
    variance = ((_e226 + ((_e227 - _e228) * _e230)) - (_e233 * _e234));
    let _e237 = mean;
    let _e238 = variance;
    return (_e237 - (1.75f * _e238));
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

    let _e111 = (*q);
    let _e117 = textureLoad(shadowMap, vec2<i32>(_e111.x, _e111.y), i32(_e111.z), 0i);
    let _e118 = (*q);
    let _e119 = (_e118 + vec3<i32>(1i, 0i, 0i));
    let _e125 = textureLoad(shadowMap, vec2<i32>(_e119.x, _e119.y), i32(_e119.z), 0i);
    let _e126 = (*q);
    let _e127 = (_e126 + vec3<i32>(0i, 1i, 0i));
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(1i, 1i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*world_2);
    param_21 = _e142;
    param_22 = _e117.x;
    param_23 = _e125.x;
    param_24 = _e133.x;
    param_25 = _e141.x;
    let _e148 = (*f)[0u];
    param_26 = _e148;
    let _e150 = (*f)[1u];
    param_27 = _e150;
    let _e151 = (*z_2);
    param_28 = _e151;
    let _e152 = (*bias_3);
    param_29 = _e152;
    let _e153 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e153;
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
        let _e125 = c_1;
        if (_e125 < 3i) {
            let _e127 = c_1;
            let _e130 = unnamed.cascadeMVP[_e127];
            let _e131 = (*worldPos);
            p = (_e130 * vec4<f32>(_e131.x, _e131.y, _e131.z, 1f)).xyz;
            let _e139 = p[0u];
            let _e142 = p[1u];
            let _e145 = (max(abs(_e139), abs(_e142)) >= 0.99f);
            phi_765_ = _e145;
            if !(_e145) {
                let _e148 = p[2u];
                phi_765_ = (_e148 <= 0f);
            }
            let _e151 = phi_765_;
            phi_772_ = _e151;
            if !(_e151) {
                let _e154 = p[2u];
                phi_772_ = (_e154 >= 1f);
            }
            let _e157 = phi_772_;
            if _e157 {
                continue;
            }
            let _e158 = c_1;
            (*outCascade) = _e158;
            let _e159 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e159).y;
            let _e162 = p;
            let _e166 = edge;
            texel = ((_e162.xy + vec2(1f)) * (0.5f * f32(_e166)));
            let _e170 = texel;
            let _e171 = vec2<i32>(_e170);
            let _e172 = c_1;
            let _e175 = vec3<i32>(_e171.x, _e171.y, _e172);
            let _e181 = textureLoad(shadowMap, vec2<i32>(_e175.x, _e175.y), i32(_e175.z), 0i);
            world_3 = _e181.x;
            let _e183 = texel;
            let _e186 = vec2<i32>((_e183 - vec2(0.5f)));
            let _e187 = c_1;
            let _e191 = edge;
            q_1 = (vec3<i32>(_e186.x, _e186.y, _e187) + vec3<i32>(_e191, 0i, 0i));
            let _e194 = texel;
            f_1 = fract((_e194 - vec2(0.5f)));
            let _e198 = c_1;
            let _e199 = c_1;
            bias_4 = ((1.5f + (f32((_e198 * _e199)) * 2f)) / 8192f);
            let _e205 = q_1;
            param_30 = _e205;
            let _e206 = f_1;
            param_31 = _e206;
            let _e207 = world_3;
            param_32 = _e207;
            let _e209 = p[2u];
            param_33 = _e209;
            let _e210 = bias_4;
            param_34 = _e210;
            let _e211 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e211;
            let _e214 = unnamed.cascadeSplits[3u];
            if (_e214 <= 0f) {
                let _e216 = opaque_1;
                return _e216;
            }
            let _e217 = q_1;
            let _e218 = edge;
            param_35 = (_e217 + vec3<i32>(_e218, 0i, 0i));
            let _e221 = f_1;
            param_36 = _e221;
            let _e222 = world_3;
            param_37 = _e222;
            let _e224 = p[2u];
            param_38 = _e224;
            let _e225 = bias_4;
            param_39 = _e225;
            let _e226 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e226;
            let _e227 = opaque_1;
            param_40 = _e227;
            let _e228 = shell_1;
            param_41 = _e228;
            let _e229 = world_3;
            param_42 = _e229;
            let _e231 = p[2u];
            param_43 = _e231;
            let _e232 = bias_4;
            param_44 = _e232;
            let _e233 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e233;
        } else {
            break;
        }
        continuing {
            let _e234 = c_1;
            c_1 = (_e234 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e103 = (*rgb);
    let _e104 = shadowData_1;
    param_45 = _e104.xyz;
    let _e107 = shadowData_1[3u];
    param_46 = _e107;
    let _e108 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e109 = param_47;
    ignoredCascade = _e109;
    return (_e103 * _e108);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    if override_type_3_ {
        let _e100 = (*rgb_1);
        param_48 = _e100;
        let _e101 = frag_tex_coord0_1;
        param_49 = _e101;
        let _e102 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e102;
    }
    let _e103 = (*rgb_1);
    return _e103;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb_2);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_2);
    (*c_2) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_2);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_2);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_2);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_3 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_3;
        param_50 = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e134.x;
        c_3[1u] = _e134.y;
        c_3[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_3;
        param_51 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e146.x;
        c_3[1u] = _e146.y;
        c_3[2u] = _e146.z;
    }
    let _e153 = c_3;
    return _e153;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_55: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_56: f32;
    var param_57: vec4<f32>;

    let _e114 = unnamed.packed_indices[0i][3u];
    let _e120 = unnamed.packed_indices[0i][3u];
    let _e125 = fog_tex_coord_1;
    let _e126 = textureSample(wired_bindless_images[(_e114 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    fog = _e126;
    param_52 = 0u;
    let _e127 = frag_tex_coord0_1;
    param_53 = _e127;
    param_54 = 0i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e128;
    let _e129 = sampledColor0_;
    color0_ = _e129;
    let _e130 = color0_;
    base = _e130;
    let _e131 = color0_;
    base = _e131;
    let _e132 = base;
    param_55 = _e132.xyz;
    let _e134 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_55));
    base[0u] = _e134.x;
    base[1u] = _e134.y;
    base[2u] = _e134.z;
    if override_type_3_1 {
        let _e143 = unnamed.worldLightParams[1u];
        wetness = clamp(_e143, 0f, 1f);
        let _e147 = unnamed.worldLightParams[2u];
        frost = clamp(_e147, 0f, 1f);
        let _e149 = base;
        luminance = dot(_e149.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e152 = wetness;
        let _e154 = base;
        let _e156 = (_e154.xyz * mix(1f, 0.82f, _e152));
        base[0u] = _e156.x;
        base[1u] = _e156.y;
        base[2u] = _e156.z;
        let _e163 = base;
        let _e165 = luminance;
        let _e167 = luminance;
        let _e169 = luminance;
        let _e171 = frost;
        let _e174 = mix(_e163.xyz, vec3<f32>((_e165 * 0.88f), (_e167 * 0.94f), _e169), vec3((_e171 * 0.55f)));
        base[0u] = _e174.x;
        base[1u] = _e174.y;
        base[2u] = _e174.z;
    }
    let _e183 = unnamed.materialFactors[0u];
    if (_e183 >= 0f) {
        let _e186 = unnamed.materialBaseColor;
        let _e187 = base;
        base = (_e187 * _e186);
    }
    let _e189 = color0_;
    let _e192 = unnamed.emissionRadiance;
    let _e195 = base;
    let _e197 = (_e195.xyz + (_e189.xyz * _e192.xyz));
    base[0u] = _e197.x;
    base[1u] = _e197.y;
    base[2u] = _e197.z;
    let _e204 = wired_advanced_fog_enabled_u0028_();
    if _e204 {
        let _e205 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e205;
        if override_type_3_2 {
            let _e206 = fogAmount;
            let _e208 = base;
            let _e210 = (_e208.xyz * (1f - _e206));
            base[0u] = _e210.x;
            base[1u] = _e210.y;
            base[2u] = _e210.z;
        } else {
            if override_type_3_3 {
                let _e217 = fogAmount;
                let _e219 = base;
                base = (_e219 * (1f - _e217));
            } else {
                if override_type_3_4 {
                    let _e221 = fogAmount;
                    let _e224 = base[3u];
                    base[3u] = (_e224 * (1f - _e221));
                } else {
                    let _e227 = base;
                    let _e230 = unnamed.advancedFogColorDensity;
                    let _e232 = fogAmount;
                    let _e234 = mix(_e227.xyz, _e230.xyz, vec3(_e232));
                    base[0u] = _e234.x;
                    base[1u] = _e234.y;
                    base[2u] = _e234.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e241 = base;
            let _e244 = fog[3u];
            let _e246 = (_e241.xyz * (1f - _e244));
            base[0u] = _e246.x;
            base[1u] = _e246.y;
            base[2u] = _e246.z;
        } else {
            if override_type_3_6 {
                let _e253 = base;
                let _e255 = fog[3u];
                base = (_e253 * (1f - _e255));
            } else {
                if override_type_3_7 {
                    let _e259 = base[3u];
                    let _e261 = fog[3u];
                    base[3u] = (_e259 * (1f - _e261));
                } else {
                    let _e265 = base;
                    let _e266 = fog;
                    let _e268 = unnamed.fogColor;
                    let _e271 = fog[3u];
                    base = mix(_e265, (_e266 * _e268), vec4(_e271));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e275 = base[3u];
        if (_e275 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e277 = base;
            let _e279 = base;
            if (dot(_e277.xyz, _e279.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e283 = base;
    out_color = _e283;
    param_56 = 1f;
    let _e284 = base;
    param_57 = _e284;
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
