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
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_130_: bool;

    let _e117 = (*value);
    let _e118 = (*value);
    let _e120 = all((_e117 == _e118));
    phi_130_ = _e120;
    if _e120 {
        let _e121 = (*value);
        phi_130_ = all((abs(_e121) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e126 = phi_130_;
    return _e126;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_115_: bool;

    let _e117 = (*value_1);
    let _e118 = (*value_1);
    let _e120 = all((_e117 == _e118));
    phi_115_ = _e120;
    if _e120 {
        let _e121 = (*value_1);
        phi_115_ = all((abs(_e121) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e126 = phi_115_;
    return _e126;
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
    let _e128 = temporalOutcome_1;
    let _e129 = (_e128 != 1u);
    phi_154_ = _e129;
    if !(_e129) {
        let _e131 = temporalCurrentClip_1;
        param = _e131;
        let _e132 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_154_ = !(_e132);
    }
    let _e135 = phi_154_;
    phi_163_ = _e135;
    if !(_e135) {
        let _e137 = temporalPreviousClip_1;
        param_1 = _e137;
        let _e138 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_163_ = !(_e138);
    }
    let _e141 = phi_163_;
    phi_173_ = _e141;
    if !(_e141) {
        let _e144 = temporalCurrentClip_1[3u];
        phi_173_ = (_e144 <= 0.000001f);
    }
    let _e147 = phi_173_;
    phi_180_ = _e147;
    if !(_e147) {
        let _e150 = temporalPreviousClip_1[3u];
        phi_180_ = (_e150 <= 0.000001f);
    }
    let _e153 = phi_180_;
    if _e153 {
        return;
    }
    let _e154 = temporalCurrentClip_1;
    let _e157 = temporalCurrentClip_1[3u];
    currentNdc = (_e154.xy / vec2(_e157));
    let _e160 = temporalPreviousClip_1;
    let _e163 = temporalPreviousClip_1[3u];
    previousNdc = (_e160.xy / vec2(_e163));
    let _e166 = currentNdc;
    param_2 = _e166;
    let _e167 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e168 = !(_e167);
    phi_209_ = _e168;
    if !(_e168) {
        let _e170 = previousNdc;
        param_3 = _e170;
        let _e171 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e171);
    }
    let _e174 = phi_209_;
    if _e174 {
        return;
    }
    let _e175 = currentNdc;
    currentUv = ((_e175 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e178 = previousNdc;
    previousUv = ((_e178 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e181 = currentUv;
    let _e182 = previousUv;
    velocity = (_e181 - _e182);
    let _e184 = velocity;
    param_4 = _e184;
    let _e185 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e185) {
        return;
    }
    let _e187 = velocity;
    out_temporal_velocity = _e187;
    let _e188 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e188, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e119 + 0.5f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e126 = fogType;
    let _e129 = fogType;
    return (((_e124 > 0.5f) && (_e126 >= 1i)) && (_e129 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e119 = wired_advanced_fog_enabled_u0028_();
    if !(_e119) {
        return 0f;
    }
    let _e122 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e122, 0.000001f));
    let _e127 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e127 + 0.5f));
    let _e130 = fogType_1;
    if (_e130 == 1i) {
        let _e134 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e134 <= 0f) {
            return 0f;
        }
        let _e136 = viewDepth;
        let _e139 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e136 / _e139), 0f, 1f);
    }
    let _e144 = unnamed.advancedFogColorDensity[3u];
    let _e146 = viewDepth;
    opticalDepth = (max(_e144, 0f) * _e146);
    let _e148 = fogType_1;
    if (_e148 == 2i) {
        let _e150 = opticalDepth;
        return clamp((1f - exp(-(_e150))), 0f, 1f);
    }
    let _e155 = opticalDepth;
    let _e156 = opticalDepth;
    return clamp((1f - exp(-((_e155 * _e156)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e123 = (*worldDepth);
    let _e124 = (*receiver);
    let _e125 = (*bias);
    world = select(1f, 0.88f, (_e123 < (_e124 - _e125)));
    let _e129 = world;
    let _e130 = (*shell);
    let _e131 = world;
    filtered = (_e129 + ((_e130 - _e131) * 0.35f));
    let _e135 = (*opaque);
    let _e136 = filtered;
    let _e138 = (*opaque);
    let _e139 = filtered;
    return select(_e139, _e138, (_e135 < _e136));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_491_: bool;

    let _e123 = (*receiver_1);
    let _e124 = (*bias_1);
    z = (_e123 - _e124);
    let _e126 = (*worldDepth_1);
    let _e127 = z;
    world_1 = select(1f, 0.88f, (_e126 < _e127));
    let _e130 = (*modelDepth);
    let _e131 = z;
    let _e132 = (_e130 >= _e131);
    phi_491_ = _e132;
    if !(_e132) {
        let _e134 = (*worldDepth_1);
        let _e135 = (*modelDepth);
        let _e137 = (*worldDepth_1);
        let _e138 = z;
        phi_491_ = ((_e134 > _e135) && (_e137 < _e138));
    }
    let _e142 = phi_491_;
    if _e142 {
        let _e143 = world_1;
        return _e143;
    }
    let _e144 = (*receiver_1);
    let _e145 = (*modelDepth);
    gap = ((_e144 - _e145) * 8192f);
    let _e148 = world_1;
    let _e149 = gap;
    return (_e148 * (0.48f + (0.52f * smoothstep(80f, 112f, _e149))));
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

    let _e152 = (*receiver_2);
    let _e153 = (*bias_2);
    z_1 = (_e152 - _e153);
    let _e155 = (*d00_);
    let _e156 = z_1;
    let _e158 = (*d10_);
    let _e159 = z_1;
    let _e162 = (*d01_);
    let _e163 = z_1;
    let _e166 = (*d11_);
    let _e167 = z_1;
    if ((((_e155 >= _e156) && (_e158 >= _e159)) && (_e162 >= _e163)) && (_e166 >= _e167)) {
        let _e170 = (*worldDepth_2);
        let _e171 = z_1;
        return select(1f, 0.88f, (_e170 < _e171));
    }
    let _e174 = (*worldDepth_2);
    param_5 = _e174;
    let _e175 = (*d00_);
    param_6 = _e175;
    let _e176 = (*receiver_2);
    param_7 = _e176;
    let _e177 = (*bias_2);
    param_8 = _e177;
    let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e178;
    let _e179 = (*worldDepth_2);
    param_9 = _e179;
    let _e180 = (*d10_);
    param_10 = _e180;
    let _e181 = (*receiver_2);
    param_11 = _e181;
    let _e182 = (*bias_2);
    param_12 = _e182;
    let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e183;
    let _e184 = (*worldDepth_2);
    param_13 = _e184;
    let _e185 = (*d01_);
    param_14 = _e185;
    let _e186 = (*receiver_2);
    param_15 = _e186;
    let _e187 = (*bias_2);
    param_16 = _e187;
    let _e188 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e188;
    let _e189 = (*worldDepth_2);
    param_17 = _e189;
    let _e190 = (*d11_);
    param_18 = _e190;
    let _e191 = (*receiver_2);
    param_19 = _e191;
    let _e192 = (*bias_2);
    param_20 = _e192;
    let _e193 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e193;
    let _e194 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e194);
    let _e196 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e196);
    let _e198 = a;
    let _e199 = b;
    let _e200 = a;
    let _e202 = (*x);
    row0_ = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = c;
    let _e206 = d;
    let _e207 = c;
    let _e209 = (*x);
    row1_ = (_e205 + ((_e206 - _e207) * _e209));
    let _e212 = row0_;
    let _e213 = row1_;
    let _e214 = row0_;
    let _e216 = (*y);
    mean = (_e212 + ((_e213 - _e214) * _e216));
    let _e219 = a;
    let _e220 = a;
    let _e222 = b;
    let _e223 = b;
    let _e225 = a;
    let _e226 = a;
    let _e229 = (*x);
    sq0_ = ((_e219 * _e220) + (((_e222 * _e223) - (_e225 * _e226)) * _e229));
    let _e232 = c;
    let _e233 = c;
    let _e235 = d;
    let _e236 = d;
    let _e238 = c;
    let _e239 = c;
    let _e242 = (*x);
    sq1_ = ((_e232 * _e233) + (((_e235 * _e236) - (_e238 * _e239)) * _e242));
    let _e245 = sq0_;
    let _e246 = sq1_;
    let _e247 = sq0_;
    let _e249 = (*y);
    let _e252 = mean;
    let _e253 = mean;
    variance = ((_e245 + ((_e246 - _e247) * _e249)) - (_e252 * _e253));
    let _e256 = mean;
    let _e257 = variance;
    return (_e256 - (1.75f * _e257));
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

    let _e130 = (*q);
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(1i, 0i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*q);
    let _e146 = (_e145 + vec3<i32>(0i, 1i, 0i));
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*q);
    let _e154 = (_e153 + vec3<i32>(1i, 1i, 0i));
    let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
    let _e161 = (*world_2);
    param_21 = _e161;
    param_22 = _e136.x;
    param_23 = _e144.x;
    param_24 = _e152.x;
    param_25 = _e160.x;
    let _e167 = (*f)[0u];
    param_26 = _e167;
    let _e169 = (*f)[1u];
    param_27 = _e169;
    let _e170 = (*z_2);
    param_28 = _e170;
    let _e171 = (*bias_3);
    param_29 = _e171;
    let _e172 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e172;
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
        let _e144 = c_1;
        if (_e144 < 3i) {
            let _e146 = c_1;
            let _e149 = unnamed.cascadeMVP[_e146];
            let _e150 = (*worldPos);
            p = (_e149 * vec4<f32>(_e150.x, _e150.y, _e150.z, 1f)).xyz;
            let _e158 = p[0u];
            let _e161 = p[1u];
            let _e164 = (max(abs(_e158), abs(_e161)) >= 0.99f);
            phi_765_ = _e164;
            if !(_e164) {
                let _e167 = p[2u];
                phi_765_ = (_e167 <= 0f);
            }
            let _e170 = phi_765_;
            phi_772_ = _e170;
            if !(_e170) {
                let _e173 = p[2u];
                phi_772_ = (_e173 >= 1f);
            }
            let _e176 = phi_772_;
            if _e176 {
                continue;
            }
            let _e177 = c_1;
            (*outCascade) = _e177;
            let _e178 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e178).y;
            let _e181 = p;
            let _e185 = edge;
            texel = ((_e181.xy + vec2(1f)) * (0.5f * f32(_e185)));
            let _e189 = texel;
            let _e190 = vec2<i32>(_e189);
            let _e191 = c_1;
            let _e194 = vec3<i32>(_e190.x, _e190.y, _e191);
            let _e200 = textureLoad(shadowMap, vec2<i32>(_e194.x, _e194.y), i32(_e194.z), 0i);
            world_3 = _e200.x;
            let _e202 = texel;
            let _e205 = vec2<i32>((_e202 - vec2(0.5f)));
            let _e206 = c_1;
            let _e210 = edge;
            q_1 = (vec3<i32>(_e205.x, _e205.y, _e206) + vec3<i32>(_e210, 0i, 0i));
            let _e213 = texel;
            f_1 = fract((_e213 - vec2(0.5f)));
            let _e217 = c_1;
            let _e218 = c_1;
            bias_4 = ((1.5f + (f32((_e217 * _e218)) * 2f)) / 8192f);
            let _e224 = q_1;
            param_30 = _e224;
            let _e225 = f_1;
            param_31 = _e225;
            let _e226 = world_3;
            param_32 = _e226;
            let _e228 = p[2u];
            param_33 = _e228;
            let _e229 = bias_4;
            param_34 = _e229;
            let _e230 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e230;
            let _e233 = unnamed.cascadeSplits[3u];
            if (_e233 <= 0f) {
                let _e235 = opaque_1;
                return _e235;
            }
            let _e236 = q_1;
            let _e237 = edge;
            param_35 = (_e236 + vec3<i32>(_e237, 0i, 0i));
            let _e240 = f_1;
            param_36 = _e240;
            let _e241 = world_3;
            param_37 = _e241;
            let _e243 = p[2u];
            param_38 = _e243;
            let _e244 = bias_4;
            param_39 = _e244;
            let _e245 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e245;
            let _e246 = opaque_1;
            param_40 = _e246;
            let _e247 = shell_1;
            param_41 = _e247;
            let _e248 = world_3;
            param_42 = _e248;
            let _e250 = p[2u];
            param_43 = _e250;
            let _e251 = bias_4;
            param_44 = _e251;
            let _e252 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e252;
        } else {
            break;
        }
        continuing {
            let _e253 = c_1;
            c_1 = (_e253 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e122 = (*rgb);
    let _e123 = shadowData_1;
    param_45 = _e123.xyz;
    let _e126 = shadowData_1[3u];
    param_46 = _e126;
    let _e127 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e128 = param_47;
    ignoredCascade = _e128;
    return (_e122 * _e127);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;
    var param_52: vec3<f32>;
    var param_53: vec2<f32>;

    if override_type_3_ {
        let _e123 = (*rgb_1);
        param_48 = _e123;
        let _e124 = frag_tex_coord0_1;
        param_49 = _e124;
        let _e125 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e125;
    }
    if override_type_3_1 {
        let _e126 = (*rgb_1);
        param_50 = _e126;
        let _e127 = frag_tex_coord1_1;
        param_51 = _e127;
        let _e128 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e128;
    }
    if override_type_3_2 {
        let _e129 = (*rgb_1);
        param_52 = _e129;
        let _e130 = frag_tex_coord2_1;
        param_53 = _e130;
        let _e131 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_52), (&param_53));
        return _e131;
    }
    let _e132 = (*rgb_1);
    return _e132;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e119 = (*rgb_2);
    let _e122 = unnamed.worldLightParams[0u];
    boosted = (_e119 * _e122);
    let _e125 = boosted[0u];
    let _e127 = boosted[1u];
    let _e129 = boosted[2u];
    peak = max(_e125, max(_e127, _e129));
    let _e132 = peak;
    if (_e132 > 1f) {
        let _e134 = peak;
        let _e135 = boosted;
        boosted = (_e135 / vec3(_e134));
    }
    let _e138 = boosted;
    return _e138;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e120 = (*c_2);
    (*c_2) = max(_e120, vec3<f32>(0f, 0f, 0f));
    let _e122 = (*c_2);
    cutoff = (_e122 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e124 = (*c_2);
    lo = (_e124 / vec3(12.92f));
    let _e127 = (*c_2);
    hi = pow(((_e127 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e132 = hi;
    let _e133 = lo;
    let _e134 = cutoff;
    return mix(_e132, _e133, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e134));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;

    let _e122 = (*role);
    let _e124 = (*role);
    let _e129 = unnamed.packed_indices[(_e122 / 4u)][(_e124 % 4u)];
    let _e132 = (*role);
    let _e134 = (*role);
    let _e139 = unnamed.packed_indices[(_e132 / 4u)][(_e134 % 4u)];
    let _e144 = (*uv);
    let _e145 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e139 >> bitcast<u32>(12i)) & 255u)], _e144);
    c_3 = _e145;
    let _e146 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e146))) == 0i) {
        let _e151 = c_3;
        param_54 = _e151.xyz;
        let _e153 = sRGBToLinear_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e153.x;
        c_3[1u] = _e153.y;
        c_3[2u] = _e153.z;
    }
    let _e160 = (*slot);
    if (lightmap_slot == (_e160 + 1i)) {
        let _e163 = c_3;
        param_55 = _e163.xyz;
        let _e165 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_55));
        c_3[0u] = _e165.x;
        c_3[1u] = _e165.y;
        c_3[2u] = _e165.z;
    }
    let _e172 = c_3;
    return _e172;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_56: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_57: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_58: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_59: u32;
    var param_60: vec2<f32>;
    var param_61: i32;
    var sampledColor1_: vec4<f32>;
    var param_62: u32;
    var param_63: vec2<f32>;
    var param_64: i32;
    var sampledColor2_: vec4<f32>;
    var param_65: u32;
    var param_66: vec2<f32>;
    var param_67: i32;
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
    var param_68: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_69: f32;
    var param_70: vec4<f32>;

    let _e161 = unnamed.packed_indices[0i][3u];
    let _e167 = unnamed.packed_indices[0i][3u];
    let _e172 = fog_tex_coord_1;
    let _e173 = textureSample(wired_bindless_images[(_e161 & 4095u)], wired_bindless_samplers[((_e167 >> bitcast<u32>(12i)) & 255u)], _e172);
    fog = _e173;
    let _e174 = frag_color0In_1;
    param_56 = _e174.xyz;
    let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_56));
    let _e178 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e176.x, _e176.y, _e176.z, _e178);
    let _e183 = frag_color1In_1;
    param_57 = _e183.xyz;
    let _e185 = sRGBToLinear_u0028_vf3_u003b((&param_57));
    let _e187 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e185.x, _e185.y, _e185.z, _e187);
    let _e192 = frag_color2In_1;
    param_58 = _e192.xyz;
    let _e194 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e196 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e194.x, _e194.y, _e194.z, _e196);
    param_59 = 0u;
    let _e201 = frag_tex_coord0_1;
    param_60 = _e201;
    param_61 = 0i;
    let _e202 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor0_ = _e202;
    param_62 = 1u;
    let _e203 = frag_tex_coord1_1;
    param_63 = _e203;
    param_64 = 1i;
    let _e204 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_62), (&param_63), (&param_64));
    sampledColor1_ = _e204;
    param_65 = 2u;
    let _e205 = frag_tex_coord2_1;
    param_66 = _e205;
    param_67 = 2i;
    let _e206 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_65), (&param_66), (&param_67));
    sampledColor2_ = _e206;
    let _e207 = sampledColor0_;
    let _e208 = frag_color0_;
    color0_ = (_e207 * _e208);
    if override_type_3_5 {
        let _e210 = sampledColor1_;
        let _e211 = frag_color1_;
        color1_ = (_e210 * _e211);
        let _e213 = sampledColor2_;
        let _e214 = frag_color2_;
        color2_ = (_e213 * _e214);
        let _e216 = color0_;
        let _e218 = color1_;
        let _e221 = color2_;
        let _e223 = ((_e216.xyz + _e218.xyz) + _e221.xyz);
        let _e225 = color0_[3u];
        let _e227 = color1_[3u];
        let _e230 = color2_[3u];
        base = vec4<f32>(_e223.x, _e223.y, _e223.z, ((_e225 * _e227) * _e230));
    } else {
        if override_type_3_6 {
            let _e236 = sampledColor1_;
            let _e237 = frag_color1_;
            color1_1 = (_e236 * _e237);
            let _e239 = sampledColor2_;
            let _e240 = frag_color2_;
            color2_1 = (_e239 * _e240);
            let _e243 = color0_[3u];
            let _e244 = color0_;
            color0_ = (_e244 * _e243);
            let _e247 = color1_1[3u];
            let _e248 = color1_1;
            color1_1 = (_e248 * _e247);
            let _e251 = color2_1[3u];
            let _e252 = color2_1;
            color2_1 = (_e252 * _e251);
            let _e254 = color0_;
            let _e256 = color1_1;
            let _e259 = color2_1;
            let _e261 = ((_e254.xyz + _e256.xyz) + _e259.xyz);
            let _e263 = color0_[3u];
            let _e265 = color1_1[3u];
            let _e268 = color2_1[3u];
            base = vec4<f32>(_e261.x, _e261.y, _e261.z, ((_e263 * _e265) * _e268));
        } else {
            if override_type_3_7 {
                let _e274 = sampledColor1_;
                let _e275 = frag_color1_;
                color1_2 = (_e274 * _e275);
                let _e277 = sampledColor2_;
                let _e278 = frag_color2_;
                color2_2 = (_e277 * _e278);
                let _e281 = color0_[3u];
                let _e283 = color0_;
                color0_ = (_e283 * (1f - _e281));
                let _e286 = color1_2[3u];
                let _e288 = color1_2;
                color1_2 = (_e288 * (1f - _e286));
                let _e291 = color2_2[3u];
                let _e293 = color2_2;
                color2_2 = (_e293 * (1f - _e291));
                let _e295 = color0_;
                let _e297 = color1_2;
                let _e300 = color2_2;
                let _e302 = ((_e295.xyz + _e297.xyz) + _e300.xyz);
                let _e304 = color0_[3u];
                let _e306 = color1_2[3u];
                let _e309 = color2_2[3u];
                base = vec4<f32>(_e302.x, _e302.y, _e302.z, ((_e304 * _e306) * _e309));
            } else {
                if override_type_3_8 {
                    let _e315 = sampledColor1_;
                    let _e316 = frag_color1_;
                    color1_3 = (_e315 * _e316);
                    let _e318 = sampledColor2_;
                    let _e319 = frag_color2_;
                    color2_3 = (_e318 * _e319);
                    let _e321 = color0_;
                    let _e322 = color1_3;
                    let _e324 = color1_3[3u];
                    let _e327 = color2_3;
                    let _e329 = color2_3[3u];
                    base = mix(mix(_e321, _e322, vec4(_e324)), _e327, vec4(_e329));
                } else {
                    if override_type_3_9 {
                        let _e332 = sampledColor1_;
                        let _e333 = frag_color1_;
                        color1_4 = (_e332 * _e333);
                        let _e335 = sampledColor2_;
                        let _e336 = frag_color2_;
                        color2_4 = (_e335 * _e336);
                        let _e338 = color2_4;
                        let _e339 = color1_4;
                        let _e340 = color0_;
                        let _e342 = color1_4[3u];
                        let _e346 = color2_4[3u];
                        base = mix(_e338, mix(_e339, _e340, vec4(_e342)), vec4(_e346));
                    } else {
                        if override_type_3_10 {
                            let _e349 = sampledColor1_;
                            let _e350 = frag_color1_;
                            color1_5 = (_e349 * _e350);
                            let _e352 = sampledColor2_;
                            let _e353 = frag_color2_;
                            color2_5 = (_e352 * _e353);
                            let _e355 = color2_5;
                            let _e357 = color2_5[3u];
                            let _e360 = color1_5;
                            let _e362 = color1_5[3u];
                            let _e366 = color0_;
                            base = (((_e355 + vec4(_e357)) * (_e360 + vec4(_e362))) * _e366);
                        } else {
                            let _e368 = sampledColor1_;
                            let _e369 = frag_color1_;
                            color1_6 = (_e368 * _e369);
                            let _e371 = sampledColor2_;
                            let _e372 = frag_color2_;
                            color2_6 = (_e371 * _e372);
                            let _e374 = color0_;
                            let _e376 = color1_6;
                            let _e379 = color2_6;
                            let _e381 = ((_e374.xyz * _e376.xyz) * _e379.xyz);
                            base[0u] = _e381.x;
                            base[1u] = _e381.y;
                            base[2u] = _e381.z;
                            let _e389 = color0_[3u];
                            let _e391 = color1_6[3u];
                            let _e394 = color2_6[3u];
                            base[3u] = ((_e389 * _e391) * _e394);
                        }
                    }
                }
            }
        }
    }
    let _e397 = base;
    param_68 = _e397.xyz;
    let _e399 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_68));
    base[0u] = _e399.x;
    base[1u] = _e399.y;
    base[2u] = _e399.z;
    if override_type_3_11 {
        let _e408 = unnamed.worldLightParams[1u];
        wetness = clamp(_e408, 0f, 1f);
        let _e412 = unnamed.worldLightParams[2u];
        frost = clamp(_e412, 0f, 1f);
        let _e414 = base;
        luminance = dot(_e414.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e417 = wetness;
        let _e419 = base;
        let _e421 = (_e419.xyz * mix(1f, 0.82f, _e417));
        base[0u] = _e421.x;
        base[1u] = _e421.y;
        base[2u] = _e421.z;
        let _e428 = base;
        let _e430 = luminance;
        let _e432 = luminance;
        let _e434 = luminance;
        let _e436 = frost;
        let _e439 = mix(_e428.xyz, vec3<f32>((_e430 * 0.88f), (_e432 * 0.94f), _e434), vec3((_e436 * 0.55f)));
        base[0u] = _e439.x;
        base[1u] = _e439.y;
        base[2u] = _e439.z;
    }
    let _e448 = unnamed.materialFactors[0u];
    if (_e448 >= 0f) {
        let _e451 = unnamed.materialBaseColor;
        let _e452 = base;
        base = (_e452 * _e451);
    }
    let _e454 = color0_;
    let _e457 = unnamed.emissionRadiance;
    let _e460 = base;
    let _e462 = (_e460.xyz + (_e454.xyz * _e457.xyz));
    base[0u] = _e462.x;
    base[1u] = _e462.y;
    base[2u] = _e462.z;
    let _e469 = wired_advanced_fog_enabled_u0028_();
    if _e469 {
        let _e470 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e470;
        if override_type_3_12 {
            let _e471 = fogAmount;
            let _e473 = base;
            let _e475 = (_e473.xyz * (1f - _e471));
            base[0u] = _e475.x;
            base[1u] = _e475.y;
            base[2u] = _e475.z;
        } else {
            if override_type_3_13 {
                let _e482 = fogAmount;
                let _e484 = base;
                base = (_e484 * (1f - _e482));
            } else {
                if override_type_3_14 {
                    let _e486 = fogAmount;
                    let _e489 = base[3u];
                    base[3u] = (_e489 * (1f - _e486));
                } else {
                    let _e492 = base;
                    let _e495 = unnamed.advancedFogColorDensity;
                    let _e497 = fogAmount;
                    let _e499 = mix(_e492.xyz, _e495.xyz, vec3(_e497));
                    base[0u] = _e499.x;
                    base[1u] = _e499.y;
                    base[2u] = _e499.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e506 = base;
            let _e509 = fog[3u];
            let _e511 = (_e506.xyz * (1f - _e509));
            base[0u] = _e511.x;
            base[1u] = _e511.y;
            base[2u] = _e511.z;
        } else {
            if override_type_3_16 {
                let _e518 = base;
                let _e520 = fog[3u];
                base = (_e518 * (1f - _e520));
            } else {
                if override_type_3_17 {
                    let _e524 = base[3u];
                    let _e526 = fog[3u];
                    base[3u] = (_e524 * (1f - _e526));
                } else {
                    let _e530 = base;
                    let _e531 = fog;
                    let _e533 = unnamed.fogColor;
                    let _e536 = fog[3u];
                    base = mix(_e530, (_e531 * _e533), vec4(_e536));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e540 = base[3u];
        if (_e540 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e542 = base;
            let _e544 = base;
            if (dot(_e542.xyz, _e544.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e548 = base;
    out_color = _e548;
    param_69 = 1f;
    let _e549 = base;
    param_70 = _e549;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_69), (&param_70));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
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
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
