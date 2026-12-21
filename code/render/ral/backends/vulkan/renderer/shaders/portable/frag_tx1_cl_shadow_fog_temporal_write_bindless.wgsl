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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_11: bool = (acff == 1i);
override override_type_3_12: bool = (acff == 2i);
override override_type_3_13: bool = (acff == 3i);
override override_type_3_14: bool = (acff == 1i);
override override_type_3_15: bool = (acff == 2i);
override override_type_3_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_17: bool = (discard_mode == 1i);
override override_type_3_18: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e114 = (*value);
    let _e115 = (*value);
    let _e117 = all((_e114 == _e115));
    phi_130_ = _e117;
    if _e117 {
        let _e118 = (*value);
        phi_130_ = all((abs(_e118) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e123 = phi_130_;
    return _e123;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e114 = (*value_1);
    let _e115 = (*value_1);
    let _e117 = all((_e114 == _e115));
    phi_115_ = _e117;
    if _e117 {
        let _e118 = (*value_1);
        phi_115_ = all((abs(_e118) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e123 = phi_115_;
    return _e123;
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
    let _e125 = temporalOutcome_1;
    let _e126 = (_e125 != 1u);
    phi_154_ = _e126;
    if !(_e126) {
        let _e128 = temporalCurrentClip_1;
        param = _e128;
        let _e129 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e129);
    }
    let _e132 = phi_154_;
    phi_163_ = _e132;
    if !(_e132) {
        let _e134 = temporalPreviousClip_1;
        param_1 = _e134;
        let _e135 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e135);
    }
    let _e138 = phi_163_;
    phi_173_ = _e138;
    if !(_e138) {
        let _e141 = temporalCurrentClip_1[3u];
        phi_173_ = (_e141 <= 0.000001f);
    }
    let _e144 = phi_173_;
    phi_180_ = _e144;
    if !(_e144) {
        let _e147 = temporalPreviousClip_1[3u];
        phi_180_ = (_e147 <= 0.000001f);
    }
    let _e150 = phi_180_;
    if _e150 {
        return;
    }
    let _e151 = temporalCurrentClip_1;
    let _e154 = temporalCurrentClip_1[3u];
    currentNdc = (_e151.xy / vec2(_e154));
    let _e157 = temporalPreviousClip_1;
    let _e160 = temporalPreviousClip_1[3u];
    previousNdc = (_e157.xy / vec2(_e160));
    let _e163 = currentNdc;
    param_2 = _e163;
    let _e164 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e165 = !(_e164);
    phi_209_ = _e165;
    if !(_e165) {
        let _e167 = previousNdc;
        param_3 = _e167;
        let _e168 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e168);
    }
    let _e171 = phi_209_;
    if _e171 {
        return;
    }
    let _e172 = currentNdc;
    currentUv = ((_e172 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e175 = previousNdc;
    previousUv = ((_e175 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e178 = currentUv;
    let _e179 = previousUv;
    velocity = (_e178 - _e179);
    let _e181 = velocity;
    param_4 = _e181;
    let _e182 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e182) {
        return;
    }
    let _e184 = velocity;
    out_temporal_velocity = _e184;
    let _e185 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e185, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e116 + 0.5f));
    let _e121 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e123 = fogType;
    let _e126 = fogType;
    return (((_e121 > 0.5f) && (_e123 >= 1i)) && (_e126 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e116 = wired_advanced_fog_enabled_u0028_();
    if !(_e116) {
        return 0f;
    }
    let _e119 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e119, 0.000001f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e124 + 0.5f));
    let _e127 = fogType_1;
    if (_e127 == 1i) {
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e131 <= 0f) {
            return 0f;
        }
        let _e133 = viewDepth;
        let _e136 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e133 / _e136), 0f, 1f);
    }
    let _e141 = unnamed.advancedFogColorDensity[3u];
    let _e143 = viewDepth;
    opticalDepth = (max(_e141, 0f) * _e143);
    let _e145 = fogType_1;
    if (_e145 == 2i) {
        let _e147 = opticalDepth;
        return clamp((1f - exp(-(_e147))), 0f, 1f);
    }
    let _e152 = opticalDepth;
    let _e153 = opticalDepth;
    return clamp((1f - exp(-((_e152 * _e153)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e120 = (*worldDepth);
    let _e121 = (*receiver);
    let _e122 = (*bias);
    world = select(1f, 0.88f, (_e120 < (_e121 - _e122)));
    let _e126 = world;
    let _e127 = (*shell);
    let _e128 = world;
    filtered = (_e126 + ((_e127 - _e128) * 0.35f));
    let _e132 = (*opaque);
    let _e133 = filtered;
    let _e135 = (*opaque);
    let _e136 = filtered;
    return select(_e136, _e135, (_e132 < _e133));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e120 = (*receiver_1);
    let _e121 = (*bias_1);
    z = (_e120 - _e121);
    let _e123 = (*worldDepth_1);
    let _e124 = z;
    world_1 = select(1f, 0.88f, (_e123 < _e124));
    let _e127 = (*modelDepth);
    let _e128 = z;
    let _e129 = (_e127 >= _e128);
    phi_491_ = _e129;
    if !(_e129) {
        let _e131 = (*worldDepth_1);
        let _e132 = (*modelDepth);
        let _e134 = (*worldDepth_1);
        let _e135 = z;
        phi_491_ = ((_e131 > _e132) && (_e134 < _e135));
    }
    let _e139 = phi_491_;
    if _e139 {
        let _e140 = world_1;
        return _e140;
    }
    let _e141 = (*receiver_1);
    let _e142 = (*modelDepth);
    gap = ((_e141 - _e142) * 8192f);
    let _e145 = world_1;
    let _e146 = gap;
    return (_e145 * (0.48f + (0.52f * smoothstep(80f, 112f, _e146))));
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

    let _e149 = (*receiver_2);
    let _e150 = (*bias_2);
    z_1 = (_e149 - _e150);
    let _e152 = (*d00_);
    let _e153 = z_1;
    let _e155 = (*d10_);
    let _e156 = z_1;
    let _e159 = (*d01_);
    let _e160 = z_1;
    let _e163 = (*d11_);
    let _e164 = z_1;
    if ((((_e152 >= _e153) && (_e155 >= _e156)) && (_e159 >= _e160)) && (_e163 >= _e164)) {
        let _e167 = (*worldDepth_2);
        let _e168 = z_1;
        return select(1f, 0.88f, (_e167 < _e168));
    }
    let _e171 = (*worldDepth_2);
    param_5 = _e171;
    let _e172 = (*d00_);
    param_6 = _e172;
    let _e173 = (*receiver_2);
    param_7 = _e173;
    let _e174 = (*bias_2);
    param_8 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e175;
    let _e176 = (*worldDepth_2);
    param_9 = _e176;
    let _e177 = (*d10_);
    param_10 = _e177;
    let _e178 = (*receiver_2);
    param_11 = _e178;
    let _e179 = (*bias_2);
    param_12 = _e179;
    let _e180 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e180;
    let _e181 = (*worldDepth_2);
    param_13 = _e181;
    let _e182 = (*d01_);
    param_14 = _e182;
    let _e183 = (*receiver_2);
    param_15 = _e183;
    let _e184 = (*bias_2);
    param_16 = _e184;
    let _e185 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e185;
    let _e186 = (*worldDepth_2);
    param_17 = _e186;
    let _e187 = (*d11_);
    param_18 = _e187;
    let _e188 = (*receiver_2);
    param_19 = _e188;
    let _e189 = (*bias_2);
    param_20 = _e189;
    let _e190 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e190;
    let _e191 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e191);
    let _e193 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e193);
    let _e195 = a;
    let _e196 = b;
    let _e197 = a;
    let _e199 = (*x);
    row0_ = (_e195 + ((_e196 - _e197) * _e199));
    let _e202 = c;
    let _e203 = d;
    let _e204 = c;
    let _e206 = (*x);
    row1_ = (_e202 + ((_e203 - _e204) * _e206));
    let _e209 = row0_;
    let _e210 = row1_;
    let _e211 = row0_;
    let _e213 = (*y);
    mean = (_e209 + ((_e210 - _e211) * _e213));
    let _e216 = a;
    let _e217 = a;
    let _e219 = b;
    let _e220 = b;
    let _e222 = a;
    let _e223 = a;
    let _e226 = (*x);
    sq0_ = ((_e216 * _e217) + (((_e219 * _e220) - (_e222 * _e223)) * _e226));
    let _e229 = c;
    let _e230 = c;
    let _e232 = d;
    let _e233 = d;
    let _e235 = c;
    let _e236 = c;
    let _e239 = (*x);
    sq1_ = ((_e229 * _e230) + (((_e232 * _e233) - (_e235 * _e236)) * _e239));
    let _e242 = sq0_;
    let _e243 = sq1_;
    let _e244 = sq0_;
    let _e246 = (*y);
    let _e249 = mean;
    let _e250 = mean;
    variance = ((_e242 + ((_e243 - _e244) * _e246)) - (_e249 * _e250));
    let _e253 = mean;
    let _e254 = variance;
    return (_e253 - (1.75f * _e254));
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

    let _e127 = (*q);
    let _e133 = textureLoad(shadowMap, vec2<i32>(_e127.x, _e127.y), i32(_e127.z), 0i);
    let _e134 = (*q);
    let _e135 = (_e134 + vec3<i32>(1i, 0i, 0i));
    let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
    let _e142 = (*q);
    let _e143 = (_e142 + vec3<i32>(0i, 1i, 0i));
    let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
    let _e150 = (*q);
    let _e151 = (_e150 + vec3<i32>(1i, 1i, 0i));
    let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
    let _e158 = (*world_2);
    param_21 = _e158;
    param_22 = _e133.x;
    param_23 = _e141.x;
    param_24 = _e149.x;
    param_25 = _e157.x;
    let _e164 = (*f)[0u];
    param_26 = _e164;
    let _e166 = (*f)[1u];
    param_27 = _e166;
    let _e167 = (*z_2);
    param_28 = _e167;
    let _e168 = (*bias_3);
    param_29 = _e168;
    let _e169 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e169;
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
        let _e141 = c_1;
        if (_e141 < 3i) {
            let _e143 = c_1;
            let _e146 = unnamed.cascadeMVP[_e143];
            let _e147 = (*worldPos);
            p = (_e146 * vec4<f32>(_e147.x, _e147.y, _e147.z, 1f)).xyz;
            let _e155 = p[0u];
            let _e158 = p[1u];
            let _e161 = (max(abs(_e155), abs(_e158)) >= 0.99f);
            phi_765_ = _e161;
            if !(_e161) {
                let _e164 = p[2u];
                phi_765_ = (_e164 <= 0f);
            }
            let _e167 = phi_765_;
            phi_772_ = _e167;
            if !(_e167) {
                let _e170 = p[2u];
                phi_772_ = (_e170 >= 1f);
            }
            let _e173 = phi_772_;
            if _e173 {
                continue;
            }
            let _e174 = c_1;
            (*outCascade) = _e174;
            let _e175 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e175).y;
            let _e178 = p;
            let _e182 = edge;
            texel = ((_e178.xy + vec2(1f)) * (0.5f * f32(_e182)));
            let _e186 = texel;
            let _e187 = vec2<i32>(_e186);
            let _e188 = c_1;
            let _e191 = vec3<i32>(_e187.x, _e187.y, _e188);
            let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
            world_3 = _e197.x;
            let _e199 = texel;
            let _e202 = vec2<i32>((_e199 - vec2(0.5f)));
            let _e203 = c_1;
            let _e207 = edge;
            q_1 = (vec3<i32>(_e202.x, _e202.y, _e203) + vec3<i32>(_e207, 0i, 0i));
            let _e210 = texel;
            f_1 = fract((_e210 - vec2(0.5f)));
            let _e214 = c_1;
            let _e215 = c_1;
            bias_4 = ((1.5f + (f32((_e214 * _e215)) * 2f)) / 8192f);
            let _e221 = q_1;
            param_30 = _e221;
            let _e222 = f_1;
            param_31 = _e222;
            let _e223 = world_3;
            param_32 = _e223;
            let _e225 = p[2u];
            param_33 = _e225;
            let _e226 = bias_4;
            param_34 = _e226;
            let _e227 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e227;
            let _e230 = unnamed.cascadeSplits[3u];
            if (_e230 <= 0f) {
                let _e232 = opaque_1;
                return _e232;
            }
            let _e233 = q_1;
            let _e234 = edge;
            param_35 = (_e233 + vec3<i32>(_e234, 0i, 0i));
            let _e237 = f_1;
            param_36 = _e237;
            let _e238 = world_3;
            param_37 = _e238;
            let _e240 = p[2u];
            param_38 = _e240;
            let _e241 = bias_4;
            param_39 = _e241;
            let _e242 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e242;
            let _e243 = opaque_1;
            param_40 = _e243;
            let _e244 = shell_1;
            param_41 = _e244;
            let _e245 = world_3;
            param_42 = _e245;
            let _e247 = p[2u];
            param_43 = _e247;
            let _e248 = bias_4;
            param_44 = _e248;
            let _e249 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e249;
        } else {
            break;
        }
        continuing {
            let _e250 = c_1;
            c_1 = (_e250 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e119 = (*rgb);
    let _e120 = shadowData_1;
    param_45 = _e120.xyz;
    let _e123 = shadowData_1[3u];
    param_46 = _e123;
    let _e124 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e125 = param_47;
    ignoredCascade = _e125;
    return (_e119 * _e124);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;

    if override_type_3_ {
        let _e118 = (*rgb_1);
        param_48 = _e118;
        let _e119 = frag_tex_coord0_1;
        param_49 = _e119;
        let _e120 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e120;
    }
    if override_type_3_1 {
        let _e121 = (*rgb_1);
        param_50 = _e121;
        let _e122 = frag_tex_coord1_1;
        param_51 = _e122;
        let _e123 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e123;
    }
    let _e124 = (*rgb_1);
    return _e124;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e116 = (*rgb_2);
    let _e119 = unnamed.worldLightParams[0u];
    boosted = (_e116 * _e119);
    let _e122 = boosted[0u];
    let _e124 = boosted[1u];
    let _e126 = boosted[2u];
    peak = max(_e122, max(_e124, _e126));
    let _e129 = peak;
    if (_e129 > 1f) {
        let _e131 = peak;
        let _e132 = boosted;
        boosted = (_e132 / vec3(_e131));
    }
    let _e135 = boosted;
    return _e135;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e117 = (*c_2);
    (*c_2) = max(_e117, vec3<f32>(0f, 0f, 0f));
    let _e119 = (*c_2);
    cutoff = (_e119 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e121 = (*c_2);
    lo = (_e121 / vec3(12.92f));
    let _e124 = (*c_2);
    hi = pow(((_e124 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e129 = hi;
    let _e130 = lo;
    let _e131 = cutoff;
    return mix(_e129, _e130, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e131));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e119 = (*role);
    let _e121 = (*role);
    let _e126 = unnamed.packed_indices[(_e119 / 4u)][(_e121 % 4u)];
    let _e129 = (*role);
    let _e131 = (*role);
    let _e136 = unnamed.packed_indices[(_e129 / 4u)][(_e131 % 4u)];
    let _e141 = (*uv);
    let _e142 = textureSample(wired_bindless_images[(_e126 & 4095u)], wired_bindless_samplers[((_e136 >> bitcast<u32>(12i)) & 255u)], _e141);
    c_3 = _e142;
    let _e143 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e143))) == 0i) {
        let _e148 = c_3;
        param_52 = _e148.xyz;
        let _e150 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e150.x;
        c_3[1u] = _e150.y;
        c_3[2u] = _e150.z;
    }
    let _e157 = (*slot);
    if (lightmap_slot == (_e157 + 1i)) {
        let _e160 = c_3;
        param_53 = _e160.xyz;
        let _e162 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e162.x;
        c_3[1u] = _e162.y;
        c_3[2u] = _e162.z;
    }
    let _e169 = c_3;
    return _e169;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_54: vec3<f32>;
    var frag_color1_: vec4<f32>;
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
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_62: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_63: f32;
    var param_64: vec4<f32>;

    let _e145 = unnamed.packed_indices[0i][3u];
    let _e151 = unnamed.packed_indices[0i][3u];
    let _e156 = fog_tex_coord_1;
    let _e157 = textureSample(wired_bindless_images[(_e145 & 4095u)], wired_bindless_samplers[((_e151 >> bitcast<u32>(12i)) & 255u)], _e156);
    fog = _e157;
    let _e158 = frag_color0In_1;
    param_54 = _e158.xyz;
    let _e160 = sRGBToLinear_u0028_vf3_u003b((&param_54));
    let _e162 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e160.x, _e160.y, _e160.z, _e162);
    let _e167 = frag_color1In_1;
    param_55 = _e167.xyz;
    let _e169 = sRGBToLinear_u0028_vf3_u003b((&param_55));
    let _e171 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e169.x, _e169.y, _e169.z, _e171);
    param_56 = 0u;
    let _e176 = frag_tex_coord0_1;
    param_57 = _e176;
    param_58 = 0i;
    let _e177 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e177;
    param_59 = 1u;
    let _e178 = frag_tex_coord1_1;
    param_60 = _e178;
    param_61 = 1i;
    let _e179 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor1_ = _e179;
    let _e180 = sampledColor0_;
    let _e181 = frag_color0_;
    color0_ = (_e180 * _e181);
    if override_type_3_4 {
        let _e183 = sampledColor1_;
        let _e184 = frag_color1_;
        color1_ = (_e183 * _e184);
        let _e186 = color0_;
        let _e188 = color1_;
        let _e190 = (_e186.xyz + _e188.xyz);
        let _e192 = color0_[3u];
        let _e194 = color1_[3u];
        base = vec4<f32>(_e190.x, _e190.y, _e190.z, (_e192 * _e194));
    } else {
        if override_type_3_5 {
            let _e200 = sampledColor1_;
            let _e201 = frag_color1_;
            color1_1 = (_e200 * _e201);
            let _e204 = color0_[3u];
            let _e205 = color0_;
            color0_ = (_e205 * _e204);
            let _e208 = color1_1[3u];
            let _e209 = color1_1;
            color1_1 = (_e209 * _e208);
            let _e211 = color0_;
            let _e213 = color1_1;
            let _e215 = (_e211.xyz + _e213.xyz);
            let _e217 = color0_[3u];
            let _e219 = color1_1[3u];
            base = vec4<f32>(_e215.x, _e215.y, _e215.z, (_e217 * _e219));
        } else {
            if override_type_3_6 {
                let _e225 = sampledColor1_;
                let _e226 = frag_color1_;
                color1_2 = (_e225 * _e226);
                let _e229 = color0_[3u];
                let _e231 = color0_;
                color0_ = (_e231 * (1f - _e229));
                let _e234 = color1_2[3u];
                let _e236 = color1_2;
                color1_2 = (_e236 * (1f - _e234));
                let _e238 = color0_;
                let _e240 = color1_2;
                let _e242 = (_e238.xyz + _e240.xyz);
                let _e244 = color0_[3u];
                let _e246 = color1_2[3u];
                base = vec4<f32>(_e242.x, _e242.y, _e242.z, (_e244 * _e246));
            } else {
                if override_type_3_7 {
                    let _e252 = sampledColor1_;
                    let _e253 = frag_color1_;
                    color1_3 = (_e252 * _e253);
                    let _e255 = color0_;
                    let _e256 = color1_3;
                    let _e258 = color1_3[3u];
                    base = mix(_e255, _e256, vec4(_e258));
                } else {
                    if override_type_3_8 {
                        let _e261 = sampledColor1_;
                        let _e262 = frag_color1_;
                        color1_4 = (_e261 * _e262);
                        let _e264 = color1_4;
                        let _e265 = color0_;
                        let _e267 = color1_4[3u];
                        base = mix(_e264, _e265, vec4(_e267));
                    } else {
                        if override_type_3_9 {
                            let _e270 = sampledColor1_;
                            let _e271 = frag_color1_;
                            color1_5 = (_e270 * _e271);
                            let _e273 = color1_5;
                            let _e275 = color1_5[3u];
                            let _e278 = color0_;
                            base = ((_e273 + vec4(_e275)) * _e278);
                        } else {
                            let _e280 = sampledColor1_;
                            let _e281 = frag_color1_;
                            color1_6 = (_e280 * _e281);
                            let _e283 = color0_;
                            let _e285 = color1_6;
                            let _e287 = (_e283.xyz * _e285.xyz);
                            base[0u] = _e287.x;
                            base[1u] = _e287.y;
                            base[2u] = _e287.z;
                            let _e295 = color0_[3u];
                            let _e297 = color1_6[3u];
                            base[3u] = (_e295 * _e297);
                        }
                    }
                }
            }
        }
    }
    let _e300 = base;
    param_62 = _e300.xyz;
    let _e302 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_62));
    base[0u] = _e302.x;
    base[1u] = _e302.y;
    base[2u] = _e302.z;
    if override_type_3_10 {
        let _e311 = unnamed.worldLightParams[1u];
        wetness = clamp(_e311, 0f, 1f);
        let _e315 = unnamed.worldLightParams[2u];
        frost = clamp(_e315, 0f, 1f);
        let _e317 = base;
        luminance = dot(_e317.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e320 = wetness;
        let _e322 = base;
        let _e324 = (_e322.xyz * mix(1f, 0.82f, _e320));
        base[0u] = _e324.x;
        base[1u] = _e324.y;
        base[2u] = _e324.z;
        let _e331 = base;
        let _e333 = luminance;
        let _e335 = luminance;
        let _e337 = luminance;
        let _e339 = frost;
        let _e342 = mix(_e331.xyz, vec3<f32>((_e333 * 0.88f), (_e335 * 0.94f), _e337), vec3((_e339 * 0.55f)));
        base[0u] = _e342.x;
        base[1u] = _e342.y;
        base[2u] = _e342.z;
    }
    let _e351 = unnamed.materialFactors[0u];
    if (_e351 >= 0f) {
        let _e354 = unnamed.materialBaseColor;
        let _e355 = base;
        base = (_e355 * _e354);
    }
    let _e357 = color0_;
    let _e360 = unnamed.emissionRadiance;
    let _e363 = base;
    let _e365 = (_e363.xyz + (_e357.xyz * _e360.xyz));
    base[0u] = _e365.x;
    base[1u] = _e365.y;
    base[2u] = _e365.z;
    let _e372 = wired_advanced_fog_enabled_u0028_();
    if _e372 {
        let _e373 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e373;
        if override_type_3_11 {
            let _e374 = fogAmount;
            let _e376 = base;
            let _e378 = (_e376.xyz * (1f - _e374));
            base[0u] = _e378.x;
            base[1u] = _e378.y;
            base[2u] = _e378.z;
        } else {
            if override_type_3_12 {
                let _e385 = fogAmount;
                let _e387 = base;
                base = (_e387 * (1f - _e385));
            } else {
                if override_type_3_13 {
                    let _e389 = fogAmount;
                    let _e392 = base[3u];
                    base[3u] = (_e392 * (1f - _e389));
                } else {
                    let _e395 = base;
                    let _e398 = unnamed.advancedFogColorDensity;
                    let _e400 = fogAmount;
                    let _e402 = mix(_e395.xyz, _e398.xyz, vec3(_e400));
                    base[0u] = _e402.x;
                    base[1u] = _e402.y;
                    base[2u] = _e402.z;
                }
            }
        }
    } else {
        if override_type_3_14 {
            let _e409 = base;
            let _e412 = fog[3u];
            let _e414 = (_e409.xyz * (1f - _e412));
            base[0u] = _e414.x;
            base[1u] = _e414.y;
            base[2u] = _e414.z;
        } else {
            if override_type_3_15 {
                let _e421 = base;
                let _e423 = fog[3u];
                base = (_e421 * (1f - _e423));
            } else {
                if override_type_3_16 {
                    let _e427 = base[3u];
                    let _e429 = fog[3u];
                    base[3u] = (_e427 * (1f - _e429));
                } else {
                    let _e433 = base;
                    let _e434 = fog;
                    let _e436 = unnamed.fogColor;
                    let _e439 = fog[3u];
                    base = mix(_e433, (_e434 * _e436), vec4(_e439));
                }
            }
        }
    }
    if override_type_3_17 {
        let _e443 = base[3u];
        if (_e443 == 0f) {
            discard;
        }
    } else {
        if override_type_3_18 {
            let _e445 = base;
            let _e447 = base;
            if (dot(_e445.xyz, _e447.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e451 = base;
    out_color = _e451;
    param_63 = 1f;
    let _e452 = base;
    param_64 = _e452;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_63), (&param_64));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
