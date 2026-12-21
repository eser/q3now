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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e157 = (*value);
    let _e158 = (*value);
    let _e160 = all((_e157 == _e158));
    phi_145_ = _e160;
    if _e160 {
        let _e161 = (*value);
        phi_145_ = all((abs(_e161) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e166 = phi_145_;
    return _e166;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e157 = (*value_1);
    let _e158 = (*value_1);
    let _e160 = all((_e157 == _e158));
    phi_130_ = _e160;
    if _e160 {
        let _e161 = (*value_1);
        phi_130_ = all((abs(_e161) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e166 = phi_130_;
    return _e166;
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
    var phi_169_: bool;
    var phi_178_: bool;
    var phi_188_: bool;
    var phi_195_: bool;
    var phi_224_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e168 = temporalOutcome_1;
    let _e169 = (_e168 != 1u);
    phi_169_ = _e169;
    if !(_e169) {
        let _e171 = temporalCurrentClip_1;
        param = _e171;
        let _e172 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e172);
    }
    let _e175 = phi_169_;
    phi_178_ = _e175;
    if !(_e175) {
        let _e177 = temporalPreviousClip_1;
        param_1 = _e177;
        let _e178 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e178);
    }
    let _e181 = phi_178_;
    phi_188_ = _e181;
    if !(_e181) {
        let _e184 = temporalCurrentClip_1[3u];
        phi_188_ = (_e184 <= 0.000001f);
    }
    let _e187 = phi_188_;
    phi_195_ = _e187;
    if !(_e187) {
        let _e190 = temporalPreviousClip_1[3u];
        phi_195_ = (_e190 <= 0.000001f);
    }
    let _e193 = phi_195_;
    if _e193 {
        return;
    }
    let _e194 = temporalCurrentClip_1;
    let _e197 = temporalCurrentClip_1[3u];
    currentNdc = (_e194.xy / vec2(_e197));
    let _e200 = temporalPreviousClip_1;
    let _e203 = temporalPreviousClip_1[3u];
    previousNdc = (_e200.xy / vec2(_e203));
    let _e206 = currentNdc;
    param_2 = _e206;
    let _e207 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e208 = !(_e207);
    phi_224_ = _e208;
    if !(_e208) {
        let _e210 = previousNdc;
        param_3 = _e210;
        let _e211 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e211);
    }
    let _e214 = phi_224_;
    if _e214 {
        return;
    }
    let _e215 = currentNdc;
    currentUv = ((_e215 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e218 = previousNdc;
    previousUv = ((_e218 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e221 = currentUv;
    let _e222 = previousUv;
    velocity = (_e221 - _e222);
    let _e224 = velocity;
    param_4 = _e224;
    let _e225 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e225) {
        return;
    }
    let _e227 = velocity;
    out_temporal_velocity = _e227;
    let _e228 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e228, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e159 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e159 + 0.5f));
    let _e164 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e166 = fogType;
    let _e169 = fogType;
    return (((_e164 > 0.5f) && (_e166 >= 1i)) && (_e169 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e159 = wired_advanced_fog_enabled_u0028_();
    if !(_e159) {
        return 0f;
    }
    let _e162 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e162, 0.000001f));
    let _e167 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e167 + 0.5f));
    let _e170 = fogType_1;
    if (_e170 == 1i) {
        let _e174 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e174 <= 0f) {
            return 0f;
        }
        let _e176 = viewDepth;
        let _e179 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e176 / _e179), 0f, 1f);
    }
    let _e184 = unnamed.advancedFogColorDensity[3u];
    let _e186 = viewDepth;
    opticalDepth = (max(_e184, 0f) * _e186);
    let _e188 = fogType_1;
    if (_e188 == 2i) {
        let _e190 = opticalDepth;
        return clamp((1f - exp(-(_e190))), 0f, 1f);
    }
    let _e195 = opticalDepth;
    let _e196 = opticalDepth;
    return clamp((1f - exp(-((_e195 * _e196)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e163 = (*worldDepth);
    let _e164 = (*receiver);
    let _e165 = (*bias);
    world = select(1f, 0.88f, (_e163 < (_e164 - _e165)));
    let _e169 = world;
    let _e170 = (*shell);
    let _e171 = world;
    filtered = (_e169 + ((_e170 - _e171) * 0.35f));
    let _e175 = (*opaque);
    let _e176 = filtered;
    let _e178 = (*opaque);
    let _e179 = filtered;
    return select(_e179, _e178, (_e175 < _e176));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e163 = (*receiver_1);
    let _e164 = (*bias_1);
    z = (_e163 - _e164);
    let _e166 = (*worldDepth_1);
    let _e167 = z;
    world_1 = select(1f, 0.88f, (_e166 < _e167));
    let _e170 = (*modelDepth);
    let _e171 = z;
    let _e172 = (_e170 >= _e171);
    phi_510_ = _e172;
    if !(_e172) {
        let _e174 = (*worldDepth_1);
        let _e175 = (*modelDepth);
        let _e177 = (*worldDepth_1);
        let _e178 = z;
        phi_510_ = ((_e174 > _e175) && (_e177 < _e178));
    }
    let _e182 = phi_510_;
    if _e182 {
        let _e183 = world_1;
        return _e183;
    }
    let _e184 = (*receiver_1);
    let _e185 = (*modelDepth);
    gap = ((_e184 - _e185) * 8192f);
    let _e188 = world_1;
    let _e189 = gap;
    return (_e188 * (0.48f + (0.52f * smoothstep(80f, 112f, _e189))));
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

    let _e192 = (*receiver_2);
    let _e193 = (*bias_2);
    z_1 = (_e192 - _e193);
    let _e195 = (*d00_);
    let _e196 = z_1;
    let _e198 = (*d10_);
    let _e199 = z_1;
    let _e202 = (*d01_);
    let _e203 = z_1;
    let _e206 = (*d11_);
    let _e207 = z_1;
    if ((((_e195 >= _e196) && (_e198 >= _e199)) && (_e202 >= _e203)) && (_e206 >= _e207)) {
        let _e210 = (*worldDepth_2);
        let _e211 = z_1;
        return select(1f, 0.88f, (_e210 < _e211));
    }
    let _e214 = (*worldDepth_2);
    param_5 = _e214;
    let _e215 = (*d00_);
    param_6 = _e215;
    let _e216 = (*receiver_2);
    param_7 = _e216;
    let _e217 = (*bias_2);
    param_8 = _e217;
    let _e218 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e218;
    let _e219 = (*worldDepth_2);
    param_9 = _e219;
    let _e220 = (*d10_);
    param_10 = _e220;
    let _e221 = (*receiver_2);
    param_11 = _e221;
    let _e222 = (*bias_2);
    param_12 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e223;
    let _e224 = (*worldDepth_2);
    param_13 = _e224;
    let _e225 = (*d01_);
    param_14 = _e225;
    let _e226 = (*receiver_2);
    param_15 = _e226;
    let _e227 = (*bias_2);
    param_16 = _e227;
    let _e228 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e228;
    let _e229 = (*worldDepth_2);
    param_17 = _e229;
    let _e230 = (*d11_);
    param_18 = _e230;
    let _e231 = (*receiver_2);
    param_19 = _e231;
    let _e232 = (*bias_2);
    param_20 = _e232;
    let _e233 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e233;
    let _e234 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e234);
    let _e236 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e236);
    let _e238 = a;
    let _e239 = b;
    let _e240 = a;
    let _e242 = (*x);
    row0_ = (_e238 + ((_e239 - _e240) * _e242));
    let _e245 = c;
    let _e246 = d;
    let _e247 = c;
    let _e249 = (*x);
    row1_ = (_e245 + ((_e246 - _e247) * _e249));
    let _e252 = row0_;
    let _e253 = row1_;
    let _e254 = row0_;
    let _e256 = (*y);
    mean = (_e252 + ((_e253 - _e254) * _e256));
    let _e259 = a;
    let _e260 = a;
    let _e262 = b;
    let _e263 = b;
    let _e265 = a;
    let _e266 = a;
    let _e269 = (*x);
    sq0_ = ((_e259 * _e260) + (((_e262 * _e263) - (_e265 * _e266)) * _e269));
    let _e272 = c;
    let _e273 = c;
    let _e275 = d;
    let _e276 = d;
    let _e278 = c;
    let _e279 = c;
    let _e282 = (*x);
    sq1_ = ((_e272 * _e273) + (((_e275 * _e276) - (_e278 * _e279)) * _e282));
    let _e285 = sq0_;
    let _e286 = sq1_;
    let _e287 = sq0_;
    let _e289 = (*y);
    let _e292 = mean;
    let _e293 = mean;
    variance = ((_e285 + ((_e286 - _e287) * _e289)) - (_e292 * _e293));
    let _e296 = mean;
    let _e297 = variance;
    return (_e296 - (1.75f * _e297));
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

    let _e170 = (*q);
    let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
    let _e177 = (*q);
    let _e178 = (_e177 + vec3<i32>(1i, 0i, 0i));
    let _e184 = textureLoad(shadowMap, vec2<i32>(_e178.x, _e178.y), i32(_e178.z), 0i);
    let _e185 = (*q);
    let _e186 = (_e185 + vec3<i32>(0i, 1i, 0i));
    let _e192 = textureLoad(shadowMap, vec2<i32>(_e186.x, _e186.y), i32(_e186.z), 0i);
    let _e193 = (*q);
    let _e194 = (_e193 + vec3<i32>(1i, 1i, 0i));
    let _e200 = textureLoad(shadowMap, vec2<i32>(_e194.x, _e194.y), i32(_e194.z), 0i);
    let _e201 = (*world_2);
    param_21 = _e201;
    param_22 = _e176.x;
    param_23 = _e184.x;
    param_24 = _e192.x;
    param_25 = _e200.x;
    let _e207 = (*f)[0u];
    param_26 = _e207;
    let _e209 = (*f)[1u];
    param_27 = _e209;
    let _e210 = (*z_2);
    param_28 = _e210;
    let _e211 = (*bias_3);
    param_29 = _e211;
    let _e212 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e212;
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
    var phi_784_: bool;
    var phi_791_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e184 = c_1;
        if (_e184 < 3i) {
            let _e186 = c_1;
            let _e189 = unnamed.cascadeMVP[_e186];
            let _e190 = (*worldPos);
            p = (_e189 * vec4<f32>(_e190.x, _e190.y, _e190.z, 1f)).xyz;
            let _e198 = p[0u];
            let _e201 = p[1u];
            let _e204 = (max(abs(_e198), abs(_e201)) >= 0.99f);
            phi_784_ = _e204;
            if !(_e204) {
                let _e207 = p[2u];
                phi_784_ = (_e207 <= 0f);
            }
            let _e210 = phi_784_;
            phi_791_ = _e210;
            if !(_e210) {
                let _e213 = p[2u];
                phi_791_ = (_e213 >= 1f);
            }
            let _e216 = phi_791_;
            if _e216 {
                continue;
            }
            let _e217 = c_1;
            (*outCascade) = _e217;
            let _e218 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e218).y;
            let _e221 = p;
            let _e225 = edge;
            texel = ((_e221.xy + vec2(1f)) * (0.5f * f32(_e225)));
            let _e229 = texel;
            let _e230 = vec2<i32>(_e229);
            let _e231 = c_1;
            let _e234 = vec3<i32>(_e230.x, _e230.y, _e231);
            let _e240 = textureLoad(shadowMap, vec2<i32>(_e234.x, _e234.y), i32(_e234.z), 0i);
            world_3 = _e240.x;
            let _e242 = texel;
            let _e245 = vec2<i32>((_e242 - vec2(0.5f)));
            let _e246 = c_1;
            let _e250 = edge;
            q_1 = (vec3<i32>(_e245.x, _e245.y, _e246) + vec3<i32>(_e250, 0i, 0i));
            let _e253 = texel;
            f_1 = fract((_e253 - vec2(0.5f)));
            let _e257 = c_1;
            let _e258 = c_1;
            bias_4 = ((1.5f + (f32((_e257 * _e258)) * 2f)) / 8192f);
            let _e264 = q_1;
            param_30 = _e264;
            let _e265 = f_1;
            param_31 = _e265;
            let _e266 = world_3;
            param_32 = _e266;
            let _e268 = p[2u];
            param_33 = _e268;
            let _e269 = bias_4;
            param_34 = _e269;
            let _e270 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e270;
            let _e273 = unnamed.cascadeSplits[3u];
            if (_e273 <= 0f) {
                let _e275 = opaque_1;
                return _e275;
            }
            let _e276 = q_1;
            let _e277 = edge;
            param_35 = (_e276 + vec3<i32>(_e277, 0i, 0i));
            let _e280 = f_1;
            param_36 = _e280;
            let _e281 = world_3;
            param_37 = _e281;
            let _e283 = p[2u];
            param_38 = _e283;
            let _e284 = bias_4;
            param_39 = _e284;
            let _e285 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e285;
            let _e286 = opaque_1;
            param_40 = _e286;
            let _e287 = shell_1;
            param_41 = _e287;
            let _e288 = world_3;
            param_42 = _e288;
            let _e290 = p[2u];
            param_43 = _e290;
            let _e291 = bias_4;
            param_44 = _e291;
            let _e292 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e292;
        } else {
            break;
        }
        continuing {
            let _e293 = c_1;
            c_1 = (_e293 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e162 = (*rgb);
    let _e163 = shadowData_1;
    param_45 = _e163.xyz;
    let _e166 = shadowData_1[3u];
    param_46 = _e166;
    let _e167 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e168 = param_47;
    ignoredCascade = _e168;
    return (_e162 * _e167);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e157 = (*staticLighting);
    return (_e157 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;

    param_48 = lightmap_slot;
    let _e162 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e162) {
        let _e164 = (*rgb_1);
        return _e164;
    }
    if override_type_3_ {
        let _e165 = (*rgb_1);
        param_49 = _e165;
        let _e166 = frag_tex_coord0_1;
        param_50 = _e166;
        let _e167 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e167;
    }
    if override_type_3_1 {
        let _e168 = (*rgb_1);
        param_51 = _e168;
        let _e169 = frag_tex_coord1_1;
        param_52 = _e169;
        let _e170 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e170;
    }
    let _e171 = (*rgb_1);
    return _e171;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e159 = (*rgb_2);
    let _e162 = unnamed.worldLightParams[0u];
    boosted = (_e159 * _e162);
    let _e165 = boosted[0u];
    let _e167 = boosted[1u];
    let _e169 = boosted[2u];
    peak = max(_e165, max(_e167, _e169));
    let _e172 = peak;
    if (_e172 > 1f) {
        let _e174 = peak;
        let _e175 = boosted;
        boosted = (_e175 / vec3(_e174));
    }
    let _e178 = boosted;
    return _e178;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e160 = (*c_2);
    (*c_2) = max(_e160, vec3<f32>(0f, 0f, 0f));
    let _e162 = (*c_2);
    cutoff = (_e162 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e164 = (*c_2);
    lo = (_e164 / vec3(12.92f));
    let _e167 = (*c_2);
    hi = pow(((_e167 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e172 = hi;
    let _e173 = lo;
    let _e174 = cutoff;
    return mix(_e172, _e173, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e174));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;

    let _e162 = (*role);
    let _e164 = (*role);
    let _e169 = unnamed.packed_indices[(_e162 / 4u)][(_e164 % 4u)];
    let _e172 = (*role);
    let _e174 = (*role);
    let _e179 = unnamed.packed_indices[(_e172 / 4u)][(_e174 % 4u)];
    let _e184 = (*uv);
    let _e185 = textureSample(wired_bindless_images[(_e169 & 4095u)], wired_bindless_samplers[((_e179 >> bitcast<u32>(12i)) & 255u)], _e184);
    c_3 = _e185;
    let _e186 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e186))) == 0i) {
        let _e191 = c_3;
        param_53 = _e191.xyz;
        let _e193 = sRGBToLinear_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e193.x;
        c_3[1u] = _e193.y;
        c_3[2u] = _e193.z;
    }
    let _e200 = (*slot);
    if (lightmap_slot == (_e200 + 1i)) {
        let _e203 = c_3;
        param_54 = _e203.xyz;
        let _e205 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e205.x;
        c_3[1u] = _e205.y;
        c_3[2u] = _e205.z;
    }
    let _e212 = c_3;
    return _e212;
}

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo_1: vec3<f32>;
    var hi_1: vec3<f32>;
    var inv: vec3<f32>;
    var a_1: vec3<f32>;
    var b_1: vec3<f32>;
    var nearT: vec3<f32>;
    var farT: vec3<f32>;
    var enter: f32;
    var leave: f32;
    var scale: vec4<f32>;
    var p_1: vec4<f32>;
    var q_2: vec4<f32>;
    var extent: vec3<f32>;
    var lightA: vec3<f32>;
    var lightB: vec3<f32>;
    var edge_1: f32;
    var distanceToSurface: f32;
    var direction: vec3<f32>;
    var strideT: f32;
    var stepStops: f32;
    var transmission: f32;
    var scatter: f32;
    var shaft: f32;
    var gridLo: vec3<f32>;
    var gridHi: vec3<f32>;
    var gridScale: vec3<f32>;
    var i: i32;
    var pos: vec3<f32>;
    var height: f32;
    var fold: f32;
    var strata: f32;
    var layer: f32;
    var density: f32;
    var nextT: f32;
    var da: vec3<f32>;
    var db: vec3<f32>;
    var fallA: f32;
    var fallB: f32;
    var direct: f32;
    var source: f32;
    var toLamp: vec3<f32>;
    var d2_: f32;
    var uv_1: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x_1: i32;
    var a0_: f32;
    var local: f32;
    var a1_: f32;
    var local_1: f32;
    var packedBits: vec4<f32>;
    var bits: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial: f32;
    var mu: f32;
    var denom: f32;
    var phase: f32;
    var phi_1311_: bool;

    let _e224 = (*lower);
    lo_1 = _e224.xyz;
    let _e226 = (*upper);
    hi_1 = _e226.xyz;
    let _e228 = (*ray);
    let _e231 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e228)) / max(abs(_e231), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e235 = lo_1;
    let _e236 = (*eye);
    let _e238 = inv;
    a_1 = ((_e235 - _e236) * _e238);
    let _e240 = hi_1;
    let _e241 = (*eye);
    let _e243 = inv;
    b_1 = ((_e240 - _e241) * _e243);
    let _e245 = a_1;
    let _e246 = b_1;
    nearT = min(_e245, _e246);
    let _e248 = a_1;
    let _e249 = b_1;
    farT = max(_e248, _e249);
    let _e252 = nearT[0u];
    let _e254 = nearT[1u];
    let _e256 = nearT[2u];
    enter = max(0f, max(_e252, max(_e254, _e256)));
    let _e261 = farT[0u];
    let _e263 = farT[1u];
    let _e265 = farT[2u];
    leave = min(1f, min(_e261, min(_e263, _e265)));
    let _e269 = leave;
    let _e270 = enter;
    if (_e269 <= _e270) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e273 = (*lower)[3u];
    let _e275 = scale;
    p_1 = floor((vec4(_e273) / _e275));
    let _e279 = (*upper)[3u];
    let _e281 = scale;
    q_2 = floor((vec4(_e279) / _e281));
    let _e284 = p_1;
    let _e285 = p_1;
    p_1 = ((_e284 - (floor((_e285 / vec4(64f))) * 64f)) / vec4(63f));
    let _e293 = q_2;
    let _e294 = q_2;
    q_2 = ((_e293 - (floor((_e294 / vec4(64f))) * 64f)) / vec4(63f));
    let _e302 = hi_1;
    let _e303 = lo_1;
    extent = ((_e302 - _e303) + vec3<f32>(0f, 0f, 128f));
    let _e306 = lo_1;
    let _e307 = p_1;
    let _e309 = extent;
    lightA = (_e306 + (_e307.xyz * _e309));
    let _e312 = lo_1;
    let _e313 = q_2;
    let _e315 = extent;
    lightB = (_e312 + (_e313.xyz * _e315));
    let _e319 = hi_1[2u];
    let _e321 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e319 - _e321) * 0.4f)));
    let _e326 = (*ray);
    distanceToSurface = max(length(_e326), 0.0001f);
    let _e329 = (*ray);
    let _e330 = distanceToSurface;
    direction = (_e329 / vec3(_e330));
    let _e333 = leave;
    let _e334 = enter;
    strideT = ((_e333 - _e334) * 0.25f);
    let _e337 = distanceToSurface;
    let _e338 = strideT;
    let _e340 = (*extinction);
    stepStops = ((_e337 * _e338) * _e340);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e342 = lo_1;
    let _e343 = (*lamp);
    let _e346 = (*lamp)[3u];
    gridLo = max(_e342, (_e343.xyz - vec3(_e346)));
    let _e350 = hi_1;
    let _e351 = (*lamp);
    let _e354 = (*lamp)[3u];
    gridHi = min(_e350, (_e351.xyz + vec3(_e354)));
    let _e358 = gridHi;
    let _e359 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e358 - _e359), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e363 = i;
        if (_e363 < 4i) {
            let _e365 = (*eye);
            let _e366 = (*ray);
            let _e367 = enter;
            let _e368 = i;
            let _e371 = strideT;
            pos = (_e365 + (_e366 * (_e367 + ((f32(_e368) + 0.5f) * _e371))));
            let _e377 = hi_1[2u];
            let _e379 = pos[2u];
            height = max((_e377 - _e379), 0f);
            let _e382 = pos;
            fold = sin(dot(_e382, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e385 = fold;
            let _e386 = pos;
            let _e388 = fold;
            strata = (_e385 * sin((dot(_e386, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e388)));
            let _e392 = height;
            let _e393 = strata;
            layer = max(0f, (_e392 * (1f + (0.32f * _e393))));
            let _e398 = edge_1;
            let _e399 = layer;
            let _e401 = height;
            let _e407 = strata;
            density = ((smoothstep(0f, _e398, _e399) * (0.78f + (0.42f * min((_e401 / 64f), 1f)))) * (1f + (0.22f * _e407)));
            let _e411 = transmission;
            let _e412 = stepStops;
            let _e414 = density;
            nextT = (_e411 * exp2((-(_e412) * _e414)));
            let _e418 = lightA;
            let _e419 = pos;
            da = (_e418 - _e419);
            let _e421 = lightB;
            let _e422 = pos;
            db = (_e421 - _e422);
            let _e424 = da;
            let _e425 = da;
            fallA = (16384f / (16384f + dot(_e424, _e425)));
            let _e429 = db;
            let _e430 = db;
            fallB = (16384f / (16384f + dot(_e429, _e430)));
            let _e435 = p_1[3u];
            let _e436 = fallA;
            let _e438 = direction;
            let _e439 = da;
            let _e442 = fallA;
            let _e449 = q_2[3u];
            let _e450 = fallB;
            let _e452 = direction;
            let _e453 = db;
            let _e456 = fallB;
            direct = (((_e435 * _e436) * (1f + (((0.65f * dot(_e438, _e439)) * sqrt(_e442)) / 128f))) + ((_e449 * _e450) * (1f + (((0.65f * dot(_e452, _e453)) * sqrt(_e456)) / 128f))));
            let _e464 = p_1[3u];
            let _e466 = q_2[3u];
            let _e470 = direct;
            source = ((1f - (0.12f * max(_e464, _e466))) + (1.1f * _e470));
            let _e473 = transmission;
            let _e474 = nextT;
            let _e476 = source;
            let _e478 = scatter;
            scatter = (_e478 + ((_e473 - _e474) * _e476));
            let _e480 = (*lamp);
            let _e482 = pos;
            toLamp = (_e480.xyz - _e482);
            let _e484 = toLamp;
            let _e485 = toLamp;
            d2_ = dot(_e484, _e485);
            let _e488 = (*lamp)[3u];
            let _e489 = (_e488 > 0f);
            phi_1311_ = _e489;
            if _e489 {
                let _e490 = d2_;
                let _e492 = (*lamp)[3u];
                let _e494 = (*lamp)[3u];
                phi_1311_ = (_e490 < (_e492 * _e494));
            }
            let _e498 = phi_1311_;
            if _e498 {
                let _e499 = pos;
                let _e500 = gridLo;
                let _e502 = gridScale;
                uv_1 = clamp((((_e499 - _e500) * _e502) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e506 = uv_1;
                cell = min(floor(_e506), vec3<f32>(6f, 6f, 1f));
                let _e509 = uv_1;
                let _e510 = cell;
                w = (_e509 - _e510);
                let _e513 = cell[0u];
                x_1 = i32(_e513);
                let _e515 = x_1;
                if (_e515 < 4i) {
                    let _e517 = x_1;
                    let _e520 = (*maskA)[(_e517 & 3i)];
                    local = _e520;
                } else {
                    let _e521 = x_1;
                    let _e524 = (*maskB)[(_e521 & 3i)];
                    local = _e524;
                }
                let _e525 = local;
                a0_ = _e525;
                let _e526 = x_1;
                if (_e526 < 3i) {
                    let _e528 = x_1;
                    let _e532 = (*maskA)[((_e528 + 1i) & 3i)];
                    local_1 = _e532;
                } else {
                    let _e533 = x_1;
                    let _e537 = (*maskB)[((_e533 + 1i) & 3i)];
                    local_1 = _e537;
                }
                let _e538 = local_1;
                a1_ = _e538;
                let _e539 = a0_;
                let _e540 = a1_;
                let _e541 = a0_;
                let _e542 = a1_;
                let _e545 = cell[1u];
                let _e548 = cell[2u];
                packedBits = ((vec4<f32>(_e539, _e540, _e541, _e542) * exp2((-(_e545) - (8f * _e548)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e554 = packedBits;
                bits = floor(_e554);
                let _e556 = bits;
                shifted = floor((_e556 * 0.5f));
                let _e559 = bits;
                let _e560 = shifted;
                let _e563 = shifted;
                let _e564 = shifted;
                let _e570 = w[1u];
                vis = mix((_e559 - (_e560 * 2f)), (_e563 - (floor((_e564 * 0.5f)) * 2f)), vec4(_e570));
                let _e573 = vis;
                let _e575 = vis;
                let _e578 = w[0u];
                slices = mix(_e573.xz, _e575.yw, vec2(_e578));
                let _e582 = slices[0u];
                let _e584 = slices[1u];
                let _e586 = w[2u];
                visibility = mix(_e582, _e584, _e586);
                let _e588 = d2_;
                let _e590 = (*lamp)[3u];
                let _e592 = (*lamp)[3u];
                radial = (1f - (_e588 / (_e590 * _e592)));
                let _e596 = direction;
                let _e597 = toLamp;
                let _e599 = d2_;
                mu = (dot(_e596, _e597) / sqrt((_e599 + 64f)));
                let _e603 = mu;
                denom = (1.2025f - (0.9f * _e603));
                let _e606 = denom;
                let _e607 = denom;
                phase = (0.7975f / (_e606 * sqrt(_e607)));
                let _e611 = transmission;
                let _e612 = nextT;
                let _e614 = visibility;
                let _e616 = radial;
                let _e618 = radial;
                let _e620 = phase;
                let _e622 = shaft;
                shaft = (_e622 + (((((_e611 - _e612) * _e614) * _e616) * _e618) * _e620));
            }
            let _e624 = nextT;
            transmission = _e624;
            continue;
        } else {
            break;
        }
        continuing {
            let _e625 = i;
            i = (_e625 + 1i);
        }
    }
    let _e627 = transmission;
    let _e628 = scatter;
    let _e629 = shaft;
    return vec3<f32>(_e627, _e628, _e629);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: vec4<f32>;
    var param_58: vec4<f32>;
    var param_59: f32;
    var param_60: vec4<f32>;
    var param_61: vec4<f32>;
    var param_62: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var sampledColor1_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_69: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_70: f32;
    var param_71: vec4<f32>;
    var phi_1683_: bool;

    let _e190 = unnamed.fogEyeT[3u];
    if (_e190 > 0f) {
        let _e192 = fog_tex_coord_1;
        let _e194 = unnamed.fogEyeT;
        let _e198 = unnamed.fogEyeT;
        param_55 = _e198.xyz;
        param_56 = (_e192 - _e194.xyz);
        let _e201 = unnamed.fogDistanceVector;
        param_57 = _e201;
        let _e203 = unnamed.fogDepthVector;
        param_58 = _e203;
        let _e206 = unnamed.fogEyeT[3u];
        param_59 = _e206;
        let _e208 = unnamed.fogLamp;
        param_60 = _e208;
        let _e210 = unnamed.fogMaskA;
        param_61 = _e210;
        let _e212 = unnamed.fogMaskB;
        param_62 = _e212;
        let _e213 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_55), (&param_56), (&param_57), (&param_58), (&param_59), (&param_60), (&param_61), (&param_62));
        transfer = _e213;
        let _e215 = transfer[0u];
        opacity = (1f - _e215);
        let _e218 = unnamed.fogColor;
        let _e221 = transfer[1u];
        let _e224 = unnamed.fogRgb;
        let _e227 = transfer[2u];
        let _e230 = opacity;
        let _e233 = (((_e218.xyz * _e221) + (_e224.xyz * _e227)) / vec3(max(_e230, 0.000001f)));
        let _e234 = opacity;
        let _e237 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e233.x, _e233.y, _e233.z, (_e234 * _e237));
    } else {
        let _e246 = unnamed.packed_indices[0i][3u];
        let _e252 = unnamed.packed_indices[0i][3u];
        let _e257 = fog_tex_coord_1;
        let _e259 = textureSample(wired_bindless_images[(_e246 & 4095u)], wired_bindless_samplers[((_e252 >> bitcast<u32>(12i)) & 255u)], _e257.xy);
        let _e261 = unnamed.fogColor;
        fog = (_e259 * _e261);
    }
    param_63 = 0u;
    let _e263 = frag_tex_coord0_1;
    param_64 = _e263;
    param_65 = 0i;
    let _e264 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor0_ = _e264;
    param_66 = 1u;
    let _e265 = frag_tex_coord1_1;
    param_67 = _e265;
    param_68 = 1i;
    let _e266 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor1_ = _e266;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e271 = sampledColor0_;
    let _e272 = frag_color;
    color0_ = (_e271 * _e272);
    if override_type_3_2 {
        let _e274 = sampledColor1_;
        color1_ = _e274;
        let _e275 = color0_;
        let _e277 = color1_;
        let _e279 = (_e275.xyz + _e277.xyz);
        let _e281 = color0_[3u];
        let _e283 = color1_[3u];
        base = vec4<f32>(_e279.x, _e279.y, _e279.z, (_e281 * _e283));
    } else {
        if override_type_3_3 {
            let _e289 = sampledColor1_;
            let _e290 = frag_color;
            color1_1 = (_e289 * _e290);
            let _e292 = color0_;
            let _e294 = color1_1;
            let _e296 = (_e292.xyz + _e294.xyz);
            let _e298 = color0_[3u];
            let _e300 = color1_1[3u];
            base = vec4<f32>(_e296.x, _e296.y, _e296.z, (_e298 * _e300));
        } else {
            let _e306 = sampledColor1_;
            let _e307 = frag_color;
            color1_2 = (_e306 * _e307);
            let _e309 = color0_;
            let _e311 = color1_2;
            let _e313 = (_e309.xyz * _e311.xyz);
            base[0u] = _e313.x;
            base[1u] = _e313.y;
            base[2u] = _e313.z;
            let _e321 = color0_[3u];
            let _e323 = color1_2[3u];
            base[3u] = (_e321 * _e323);
        }
    }
    let _e326 = base;
    param_69 = _e326.xyz;
    let _e328 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_69));
    base[0u] = _e328.x;
    base[1u] = _e328.y;
    base[2u] = _e328.z;
    phi_1683_ = override_type_3_4;
    if override_type_3_4 {
        let _e336 = unnamed.worldLightParams;
        phi_1683_ = any((_e336.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e341 = phi_1683_;
    if _e341 {
        let _e344 = unnamed.worldLightParams[1u];
        wetness = clamp(_e344, 0f, 1f);
        let _e348 = unnamed.worldLightParams[2u];
        frost = clamp(_e348, 0f, 1f);
        let _e350 = base;
        luminance = dot(_e350.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e353 = wetness;
        let _e355 = base;
        let _e357 = (_e355.xyz * mix(1f, 0.82f, _e353));
        base[0u] = _e357.x;
        base[1u] = _e357.y;
        base[2u] = _e357.z;
        let _e364 = base;
        let _e366 = luminance;
        let _e368 = luminance;
        let _e370 = luminance;
        let _e372 = frost;
        let _e375 = mix(_e364.xyz, vec3<f32>((_e366 * 0.88f), (_e368 * 0.94f), _e370), vec3((_e372 * 0.55f)));
        base[0u] = _e375.x;
        base[1u] = _e375.y;
        base[2u] = _e375.z;
    }
    let _e384 = unnamed.materialFactors[0u];
    if (_e384 >= 0f) {
        let _e387 = unnamed.materialBaseColor;
        let _e388 = base;
        base = (_e388 * _e387);
    }
    let _e390 = color0_;
    let _e393 = unnamed.emissionRadiance;
    let _e396 = base;
    let _e398 = (_e396.xyz + (_e390.xyz * _e393.xyz));
    base[0u] = _e398.x;
    base[1u] = _e398.y;
    base[2u] = _e398.z;
    let _e405 = wired_advanced_fog_enabled_u0028_();
    if _e405 {
        let _e406 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e406;
        if override_type_3_5 {
            let _e407 = fogAmount;
            let _e409 = base;
            let _e411 = (_e409.xyz * (1f - _e407));
            base[0u] = _e411.x;
            base[1u] = _e411.y;
            base[2u] = _e411.z;
        } else {
            if override_type_3_6 {
                let _e418 = fogAmount;
                let _e420 = base;
                base = (_e420 * (1f - _e418));
            } else {
                if override_type_3_7 {
                    let _e422 = fogAmount;
                    let _e425 = base[3u];
                    base[3u] = (_e425 * (1f - _e422));
                } else {
                    let _e428 = base;
                    let _e431 = unnamed.advancedFogColorDensity;
                    let _e433 = fogAmount;
                    let _e435 = mix(_e428.xyz, _e431.xyz, vec3(_e433));
                    base[0u] = _e435.x;
                    base[1u] = _e435.y;
                    base[2u] = _e435.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e442 = base;
            let _e445 = fog[3u];
            let _e447 = (_e442.xyz * (1f - _e445));
            base[0u] = _e447.x;
            base[1u] = _e447.y;
            base[2u] = _e447.z;
        } else {
            if override_type_3_9 {
                let _e454 = base;
                let _e456 = fog[3u];
                base = (_e454 * (1f - _e456));
            } else {
                if override_type_3_10 {
                    let _e460 = base[3u];
                    let _e462 = fog[3u];
                    base[3u] = (_e460 * (1f - _e462));
                } else {
                    let _e466 = base;
                    let _e467 = fog;
                    let _e469 = fog[3u];
                    base = mix(_e466, _e467, vec4(_e469));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e473 = base[3u];
        if (_e473 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e475 = base;
            let _e477 = base;
            if (dot(_e475.xyz, _e477.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e481 = base;
    out_color = _e481;
    param_70 = 1f;
    let _e482 = base;
    param_71 = _e482;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_70), (&param_71));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
