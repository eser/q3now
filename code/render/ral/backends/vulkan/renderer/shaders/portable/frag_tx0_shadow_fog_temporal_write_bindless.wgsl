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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e151 = (*value);
    let _e152 = (*value);
    let _e154 = all((_e151 == _e152));
    phi_145_ = _e154;
    if _e154 {
        let _e155 = (*value);
        phi_145_ = all((abs(_e155) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e160 = phi_145_;
    return _e160;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e151 = (*value_1);
    let _e152 = (*value_1);
    let _e154 = all((_e151 == _e152));
    phi_130_ = _e154;
    if _e154 {
        let _e155 = (*value_1);
        phi_130_ = all((abs(_e155) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e160 = phi_130_;
    return _e160;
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
    let _e162 = temporalOutcome_1;
    let _e163 = (_e162 != 1u);
    phi_169_ = _e163;
    if !(_e163) {
        let _e165 = temporalCurrentClip_1;
        param = _e165;
        let _e166 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e166);
    }
    let _e169 = phi_169_;
    phi_178_ = _e169;
    if !(_e169) {
        let _e171 = temporalPreviousClip_1;
        param_1 = _e171;
        let _e172 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e172);
    }
    let _e175 = phi_178_;
    phi_188_ = _e175;
    if !(_e175) {
        let _e178 = temporalCurrentClip_1[3u];
        phi_188_ = (_e178 <= 0.000001f);
    }
    let _e181 = phi_188_;
    phi_195_ = _e181;
    if !(_e181) {
        let _e184 = temporalPreviousClip_1[3u];
        phi_195_ = (_e184 <= 0.000001f);
    }
    let _e187 = phi_195_;
    if _e187 {
        return;
    }
    let _e188 = temporalCurrentClip_1;
    let _e191 = temporalCurrentClip_1[3u];
    currentNdc = (_e188.xy / vec2(_e191));
    let _e194 = temporalPreviousClip_1;
    let _e197 = temporalPreviousClip_1[3u];
    previousNdc = (_e194.xy / vec2(_e197));
    let _e200 = currentNdc;
    param_2 = _e200;
    let _e201 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e202 = !(_e201);
    phi_224_ = _e202;
    if !(_e202) {
        let _e204 = previousNdc;
        param_3 = _e204;
        let _e205 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e205);
    }
    let _e208 = phi_224_;
    if _e208 {
        return;
    }
    let _e209 = currentNdc;
    currentUv = ((_e209 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e212 = previousNdc;
    previousUv = ((_e212 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e215 = currentUv;
    let _e216 = previousUv;
    velocity = (_e215 - _e216);
    let _e218 = velocity;
    param_4 = _e218;
    let _e219 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e219) {
        return;
    }
    let _e221 = velocity;
    out_temporal_velocity = _e221;
    let _e222 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e222, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e153 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e153 + 0.5f));
    let _e158 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e160 = fogType;
    let _e163 = fogType;
    return (((_e158 > 0.5f) && (_e160 >= 1i)) && (_e163 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e153 = wired_advanced_fog_enabled_u0028_();
    if !(_e153) {
        return 0f;
    }
    let _e156 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e156, 0.000001f));
    let _e161 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e161 + 0.5f));
    let _e164 = fogType_1;
    if (_e164 == 1i) {
        let _e168 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e168 <= 0f) {
            return 0f;
        }
        let _e170 = viewDepth;
        let _e173 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e170 / _e173), 0f, 1f);
    }
    let _e178 = unnamed.advancedFogColorDensity[3u];
    let _e180 = viewDepth;
    opticalDepth = (max(_e178, 0f) * _e180);
    let _e182 = fogType_1;
    if (_e182 == 2i) {
        let _e184 = opticalDepth;
        return clamp((1f - exp(-(_e184))), 0f, 1f);
    }
    let _e189 = opticalDepth;
    let _e190 = opticalDepth;
    return clamp((1f - exp(-((_e189 * _e190)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e157 = (*worldDepth);
    let _e158 = (*receiver);
    let _e159 = (*bias);
    world = select(1f, 0.88f, (_e157 < (_e158 - _e159)));
    let _e163 = world;
    let _e164 = (*shell);
    let _e165 = world;
    filtered = (_e163 + ((_e164 - _e165) * 0.35f));
    let _e169 = (*opaque);
    let _e170 = filtered;
    let _e172 = (*opaque);
    let _e173 = filtered;
    return select(_e173, _e172, (_e169 < _e170));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e157 = (*receiver_1);
    let _e158 = (*bias_1);
    z = (_e157 - _e158);
    let _e160 = (*worldDepth_1);
    let _e161 = z;
    world_1 = select(1f, 0.88f, (_e160 < _e161));
    let _e164 = (*modelDepth);
    let _e165 = z;
    let _e166 = (_e164 >= _e165);
    phi_510_ = _e166;
    if !(_e166) {
        let _e168 = (*worldDepth_1);
        let _e169 = (*modelDepth);
        let _e171 = (*worldDepth_1);
        let _e172 = z;
        phi_510_ = ((_e168 > _e169) && (_e171 < _e172));
    }
    let _e176 = phi_510_;
    if _e176 {
        let _e177 = world_1;
        return _e177;
    }
    let _e178 = (*receiver_1);
    let _e179 = (*modelDepth);
    gap = ((_e178 - _e179) * 8192f);
    let _e182 = world_1;
    let _e183 = gap;
    return (_e182 * (0.48f + (0.52f * smoothstep(80f, 112f, _e183))));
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

    let _e186 = (*receiver_2);
    let _e187 = (*bias_2);
    z_1 = (_e186 - _e187);
    let _e189 = (*d00_);
    let _e190 = z_1;
    let _e192 = (*d10_);
    let _e193 = z_1;
    let _e196 = (*d01_);
    let _e197 = z_1;
    let _e200 = (*d11_);
    let _e201 = z_1;
    if ((((_e189 >= _e190) && (_e192 >= _e193)) && (_e196 >= _e197)) && (_e200 >= _e201)) {
        let _e204 = (*worldDepth_2);
        let _e205 = z_1;
        return select(1f, 0.88f, (_e204 < _e205));
    }
    let _e208 = (*worldDepth_2);
    param_5 = _e208;
    let _e209 = (*d00_);
    param_6 = _e209;
    let _e210 = (*receiver_2);
    param_7 = _e210;
    let _e211 = (*bias_2);
    param_8 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e212;
    let _e213 = (*worldDepth_2);
    param_9 = _e213;
    let _e214 = (*d10_);
    param_10 = _e214;
    let _e215 = (*receiver_2);
    param_11 = _e215;
    let _e216 = (*bias_2);
    param_12 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e217;
    let _e218 = (*worldDepth_2);
    param_13 = _e218;
    let _e219 = (*d01_);
    param_14 = _e219;
    let _e220 = (*receiver_2);
    param_15 = _e220;
    let _e221 = (*bias_2);
    param_16 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e222;
    let _e223 = (*worldDepth_2);
    param_17 = _e223;
    let _e224 = (*d11_);
    param_18 = _e224;
    let _e225 = (*receiver_2);
    param_19 = _e225;
    let _e226 = (*bias_2);
    param_20 = _e226;
    let _e227 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e227;
    let _e228 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e228);
    let _e230 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e230);
    let _e232 = a;
    let _e233 = b;
    let _e234 = a;
    let _e236 = (*x);
    row0_ = (_e232 + ((_e233 - _e234) * _e236));
    let _e239 = c;
    let _e240 = d;
    let _e241 = c;
    let _e243 = (*x);
    row1_ = (_e239 + ((_e240 - _e241) * _e243));
    let _e246 = row0_;
    let _e247 = row1_;
    let _e248 = row0_;
    let _e250 = (*y);
    mean = (_e246 + ((_e247 - _e248) * _e250));
    let _e253 = a;
    let _e254 = a;
    let _e256 = b;
    let _e257 = b;
    let _e259 = a;
    let _e260 = a;
    let _e263 = (*x);
    sq0_ = ((_e253 * _e254) + (((_e256 * _e257) - (_e259 * _e260)) * _e263));
    let _e266 = c;
    let _e267 = c;
    let _e269 = d;
    let _e270 = d;
    let _e272 = c;
    let _e273 = c;
    let _e276 = (*x);
    sq1_ = ((_e266 * _e267) + (((_e269 * _e270) - (_e272 * _e273)) * _e276));
    let _e279 = sq0_;
    let _e280 = sq1_;
    let _e281 = sq0_;
    let _e283 = (*y);
    let _e286 = mean;
    let _e287 = mean;
    variance = ((_e279 + ((_e280 - _e281) * _e283)) - (_e286 * _e287));
    let _e290 = mean;
    let _e291 = variance;
    return (_e290 - (1.75f * _e291));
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

    let _e164 = (*q);
    let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
    let _e171 = (*q);
    let _e172 = (_e171 + vec3<i32>(1i, 0i, 0i));
    let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
    let _e179 = (*q);
    let _e180 = (_e179 + vec3<i32>(0i, 1i, 0i));
    let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
    let _e187 = (*q);
    let _e188 = (_e187 + vec3<i32>(1i, 1i, 0i));
    let _e194 = textureLoad(shadowMap, vec2<i32>(_e188.x, _e188.y), i32(_e188.z), 0i);
    let _e195 = (*world_2);
    param_21 = _e195;
    param_22 = _e170.x;
    param_23 = _e178.x;
    param_24 = _e186.x;
    param_25 = _e194.x;
    let _e201 = (*f)[0u];
    param_26 = _e201;
    let _e203 = (*f)[1u];
    param_27 = _e203;
    let _e204 = (*z_2);
    param_28 = _e204;
    let _e205 = (*bias_3);
    param_29 = _e205;
    let _e206 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e206;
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
        let _e178 = c_1;
        if (_e178 < 3i) {
            let _e180 = c_1;
            let _e183 = unnamed.cascadeMVP[_e180];
            let _e184 = (*worldPos);
            p = (_e183 * vec4<f32>(_e184.x, _e184.y, _e184.z, 1f)).xyz;
            let _e192 = p[0u];
            let _e195 = p[1u];
            let _e198 = (max(abs(_e192), abs(_e195)) >= 0.99f);
            phi_784_ = _e198;
            if !(_e198) {
                let _e201 = p[2u];
                phi_784_ = (_e201 <= 0f);
            }
            let _e204 = phi_784_;
            phi_791_ = _e204;
            if !(_e204) {
                let _e207 = p[2u];
                phi_791_ = (_e207 >= 1f);
            }
            let _e210 = phi_791_;
            if _e210 {
                continue;
            }
            let _e211 = c_1;
            (*outCascade) = _e211;
            let _e212 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e212).y;
            let _e215 = p;
            let _e219 = edge;
            texel = ((_e215.xy + vec2(1f)) * (0.5f * f32(_e219)));
            let _e223 = texel;
            let _e224 = vec2<i32>(_e223);
            let _e225 = c_1;
            let _e228 = vec3<i32>(_e224.x, _e224.y, _e225);
            let _e234 = textureLoad(shadowMap, vec2<i32>(_e228.x, _e228.y), i32(_e228.z), 0i);
            world_3 = _e234.x;
            let _e236 = texel;
            let _e239 = vec2<i32>((_e236 - vec2(0.5f)));
            let _e240 = c_1;
            let _e244 = edge;
            q_1 = (vec3<i32>(_e239.x, _e239.y, _e240) + vec3<i32>(_e244, 0i, 0i));
            let _e247 = texel;
            f_1 = fract((_e247 - vec2(0.5f)));
            let _e251 = c_1;
            let _e252 = c_1;
            bias_4 = ((1.5f + (f32((_e251 * _e252)) * 2f)) / 8192f);
            let _e258 = q_1;
            param_30 = _e258;
            let _e259 = f_1;
            param_31 = _e259;
            let _e260 = world_3;
            param_32 = _e260;
            let _e262 = p[2u];
            param_33 = _e262;
            let _e263 = bias_4;
            param_34 = _e263;
            let _e264 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e264;
            let _e267 = unnamed.cascadeSplits[3u];
            if (_e267 <= 0f) {
                let _e269 = opaque_1;
                return _e269;
            }
            let _e270 = q_1;
            let _e271 = edge;
            param_35 = (_e270 + vec3<i32>(_e271, 0i, 0i));
            let _e274 = f_1;
            param_36 = _e274;
            let _e275 = world_3;
            param_37 = _e275;
            let _e277 = p[2u];
            param_38 = _e277;
            let _e278 = bias_4;
            param_39 = _e278;
            let _e279 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e279;
            let _e280 = opaque_1;
            param_40 = _e280;
            let _e281 = shell_1;
            param_41 = _e281;
            let _e282 = world_3;
            param_42 = _e282;
            let _e284 = p[2u];
            param_43 = _e284;
            let _e285 = bias_4;
            param_44 = _e285;
            let _e286 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e286;
        } else {
            break;
        }
        continuing {
            let _e287 = c_1;
            c_1 = (_e287 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e156 = (*rgb);
    let _e157 = shadowData_1;
    param_45 = _e157.xyz;
    let _e160 = shadowData_1[3u];
    param_46 = _e160;
    let _e161 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e162 = param_47;
    ignoredCascade = _e162;
    return (_e156 * _e161);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e151 = (*staticLighting);
    return (_e151 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;

    param_48 = lightmap_slot;
    let _e154 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e154) {
        let _e156 = (*rgb_1);
        return _e156;
    }
    if override_type_3_ {
        let _e157 = (*rgb_1);
        param_49 = _e157;
        let _e158 = frag_tex_coord0_1;
        param_50 = _e158;
        let _e159 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e159;
    }
    let _e160 = (*rgb_1);
    return _e160;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e153 = (*rgb_2);
    let _e156 = unnamed.worldLightParams[0u];
    boosted = (_e153 * _e156);
    let _e159 = boosted[0u];
    let _e161 = boosted[1u];
    let _e163 = boosted[2u];
    peak = max(_e159, max(_e161, _e163));
    let _e166 = peak;
    if (_e166 > 1f) {
        let _e168 = peak;
        let _e169 = boosted;
        boosted = (_e169 / vec3(_e168));
    }
    let _e172 = boosted;
    return _e172;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e154 = (*c_2);
    (*c_2) = max(_e154, vec3<f32>(0f, 0f, 0f));
    let _e156 = (*c_2);
    cutoff = (_e156 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e158 = (*c_2);
    lo = (_e158 / vec3(12.92f));
    let _e161 = (*c_2);
    hi = pow(((_e161 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e166 = hi;
    let _e167 = lo;
    let _e168 = cutoff;
    return mix(_e166, _e167, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e168));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;

    let _e156 = (*role);
    let _e158 = (*role);
    let _e163 = unnamed.packed_indices[(_e156 / 4u)][(_e158 % 4u)];
    let _e166 = (*role);
    let _e168 = (*role);
    let _e173 = unnamed.packed_indices[(_e166 / 4u)][(_e168 % 4u)];
    let _e178 = (*uv);
    let _e179 = textureSample(wired_bindless_images[(_e163 & 4095u)], wired_bindless_samplers[((_e173 >> bitcast<u32>(12i)) & 255u)], _e178);
    c_3 = _e179;
    let _e180 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e180))) == 0i) {
        let _e185 = c_3;
        param_51 = _e185.xyz;
        let _e187 = sRGBToLinear_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e187.x;
        c_3[1u] = _e187.y;
        c_3[2u] = _e187.z;
    }
    let _e194 = (*slot);
    if (lightmap_slot == (_e194 + 1i)) {
        let _e197 = c_3;
        param_52 = _e197.xyz;
        let _e199 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e199.x;
        c_3[1u] = _e199.y;
        c_3[2u] = _e199.z;
    }
    let _e206 = c_3;
    return _e206;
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
    var phi_1301_: bool;

    let _e218 = (*lower);
    lo_1 = _e218.xyz;
    let _e220 = (*upper);
    hi_1 = _e220.xyz;
    let _e222 = (*ray);
    let _e225 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e222)) / max(abs(_e225), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e229 = lo_1;
    let _e230 = (*eye);
    let _e232 = inv;
    a_1 = ((_e229 - _e230) * _e232);
    let _e234 = hi_1;
    let _e235 = (*eye);
    let _e237 = inv;
    b_1 = ((_e234 - _e235) * _e237);
    let _e239 = a_1;
    let _e240 = b_1;
    nearT = min(_e239, _e240);
    let _e242 = a_1;
    let _e243 = b_1;
    farT = max(_e242, _e243);
    let _e246 = nearT[0u];
    let _e248 = nearT[1u];
    let _e250 = nearT[2u];
    enter = max(0f, max(_e246, max(_e248, _e250)));
    let _e255 = farT[0u];
    let _e257 = farT[1u];
    let _e259 = farT[2u];
    leave = min(1f, min(_e255, min(_e257, _e259)));
    let _e263 = leave;
    let _e264 = enter;
    if (_e263 <= _e264) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e267 = (*lower)[3u];
    let _e269 = scale;
    p_1 = floor((vec4(_e267) / _e269));
    let _e273 = (*upper)[3u];
    let _e275 = scale;
    q_2 = floor((vec4(_e273) / _e275));
    let _e278 = p_1;
    let _e279 = p_1;
    p_1 = ((_e278 - (floor((_e279 / vec4(64f))) * 64f)) / vec4(63f));
    let _e287 = q_2;
    let _e288 = q_2;
    q_2 = ((_e287 - (floor((_e288 / vec4(64f))) * 64f)) / vec4(63f));
    let _e296 = hi_1;
    let _e297 = lo_1;
    extent = ((_e296 - _e297) + vec3<f32>(0f, 0f, 128f));
    let _e300 = lo_1;
    let _e301 = p_1;
    let _e303 = extent;
    lightA = (_e300 + (_e301.xyz * _e303));
    let _e306 = lo_1;
    let _e307 = q_2;
    let _e309 = extent;
    lightB = (_e306 + (_e307.xyz * _e309));
    let _e313 = hi_1[2u];
    let _e315 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e313 - _e315) * 0.4f)));
    let _e320 = (*ray);
    distanceToSurface = max(length(_e320), 0.0001f);
    let _e323 = (*ray);
    let _e324 = distanceToSurface;
    direction = (_e323 / vec3(_e324));
    let _e327 = leave;
    let _e328 = enter;
    strideT = ((_e327 - _e328) * 0.25f);
    let _e331 = distanceToSurface;
    let _e332 = strideT;
    let _e334 = (*extinction);
    stepStops = ((_e331 * _e332) * _e334);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e336 = lo_1;
    let _e337 = (*lamp);
    let _e340 = (*lamp)[3u];
    gridLo = max(_e336, (_e337.xyz - vec3(_e340)));
    let _e344 = hi_1;
    let _e345 = (*lamp);
    let _e348 = (*lamp)[3u];
    gridHi = min(_e344, (_e345.xyz + vec3(_e348)));
    let _e352 = gridHi;
    let _e353 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e352 - _e353), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e357 = i;
        if (_e357 < 4i) {
            let _e359 = (*eye);
            let _e360 = (*ray);
            let _e361 = enter;
            let _e362 = i;
            let _e365 = strideT;
            pos = (_e359 + (_e360 * (_e361 + ((f32(_e362) + 0.5f) * _e365))));
            let _e371 = hi_1[2u];
            let _e373 = pos[2u];
            height = max((_e371 - _e373), 0f);
            let _e376 = pos;
            fold = sin(dot(_e376, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e379 = fold;
            let _e380 = pos;
            let _e382 = fold;
            strata = (_e379 * sin((dot(_e380, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e382)));
            let _e386 = height;
            let _e387 = strata;
            layer = max(0f, (_e386 * (1f + (0.32f * _e387))));
            let _e392 = edge_1;
            let _e393 = layer;
            let _e395 = height;
            let _e401 = strata;
            density = ((smoothstep(0f, _e392, _e393) * (0.78f + (0.42f * min((_e395 / 64f), 1f)))) * (1f + (0.22f * _e401)));
            let _e405 = transmission;
            let _e406 = stepStops;
            let _e408 = density;
            nextT = (_e405 * exp2((-(_e406) * _e408)));
            let _e412 = lightA;
            let _e413 = pos;
            da = (_e412 - _e413);
            let _e415 = lightB;
            let _e416 = pos;
            db = (_e415 - _e416);
            let _e418 = da;
            let _e419 = da;
            fallA = (16384f / (16384f + dot(_e418, _e419)));
            let _e423 = db;
            let _e424 = db;
            fallB = (16384f / (16384f + dot(_e423, _e424)));
            let _e429 = p_1[3u];
            let _e430 = fallA;
            let _e432 = direction;
            let _e433 = da;
            let _e436 = fallA;
            let _e443 = q_2[3u];
            let _e444 = fallB;
            let _e446 = direction;
            let _e447 = db;
            let _e450 = fallB;
            direct = (((_e429 * _e430) * (1f + (((0.65f * dot(_e432, _e433)) * sqrt(_e436)) / 128f))) + ((_e443 * _e444) * (1f + (((0.65f * dot(_e446, _e447)) * sqrt(_e450)) / 128f))));
            let _e458 = p_1[3u];
            let _e460 = q_2[3u];
            let _e464 = direct;
            source = ((1f - (0.12f * max(_e458, _e460))) + (1.1f * _e464));
            let _e467 = transmission;
            let _e468 = nextT;
            let _e470 = source;
            let _e472 = scatter;
            scatter = (_e472 + ((_e467 - _e468) * _e470));
            let _e474 = (*lamp);
            let _e476 = pos;
            toLamp = (_e474.xyz - _e476);
            let _e478 = toLamp;
            let _e479 = toLamp;
            d2_ = dot(_e478, _e479);
            let _e482 = (*lamp)[3u];
            let _e483 = (_e482 > 0f);
            phi_1301_ = _e483;
            if _e483 {
                let _e484 = d2_;
                let _e486 = (*lamp)[3u];
                let _e488 = (*lamp)[3u];
                phi_1301_ = (_e484 < (_e486 * _e488));
            }
            let _e492 = phi_1301_;
            if _e492 {
                let _e493 = pos;
                let _e494 = gridLo;
                let _e496 = gridScale;
                uv_1 = clamp((((_e493 - _e494) * _e496) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e500 = uv_1;
                cell = min(floor(_e500), vec3<f32>(6f, 6f, 1f));
                let _e503 = uv_1;
                let _e504 = cell;
                w = (_e503 - _e504);
                let _e507 = cell[0u];
                x_1 = i32(_e507);
                let _e509 = x_1;
                if (_e509 < 4i) {
                    let _e511 = x_1;
                    let _e514 = (*maskA)[(_e511 & 3i)];
                    local = _e514;
                } else {
                    let _e515 = x_1;
                    let _e518 = (*maskB)[(_e515 & 3i)];
                    local = _e518;
                }
                let _e519 = local;
                a0_ = _e519;
                let _e520 = x_1;
                if (_e520 < 3i) {
                    let _e522 = x_1;
                    let _e526 = (*maskA)[((_e522 + 1i) & 3i)];
                    local_1 = _e526;
                } else {
                    let _e527 = x_1;
                    let _e531 = (*maskB)[((_e527 + 1i) & 3i)];
                    local_1 = _e531;
                }
                let _e532 = local_1;
                a1_ = _e532;
                let _e533 = a0_;
                let _e534 = a1_;
                let _e535 = a0_;
                let _e536 = a1_;
                let _e539 = cell[1u];
                let _e542 = cell[2u];
                packedBits = ((vec4<f32>(_e533, _e534, _e535, _e536) * exp2((-(_e539) - (8f * _e542)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e548 = packedBits;
                bits = floor(_e548);
                let _e550 = bits;
                shifted = floor((_e550 * 0.5f));
                let _e553 = bits;
                let _e554 = shifted;
                let _e557 = shifted;
                let _e558 = shifted;
                let _e564 = w[1u];
                vis = mix((_e553 - (_e554 * 2f)), (_e557 - (floor((_e558 * 0.5f)) * 2f)), vec4(_e564));
                let _e567 = vis;
                let _e569 = vis;
                let _e572 = w[0u];
                slices = mix(_e567.xz, _e569.yw, vec2(_e572));
                let _e576 = slices[0u];
                let _e578 = slices[1u];
                let _e580 = w[2u];
                visibility = mix(_e576, _e578, _e580);
                let _e582 = d2_;
                let _e584 = (*lamp)[3u];
                let _e586 = (*lamp)[3u];
                radial = (1f - (_e582 / (_e584 * _e586)));
                let _e590 = direction;
                let _e591 = toLamp;
                let _e593 = d2_;
                mu = (dot(_e590, _e591) / sqrt((_e593 + 64f)));
                let _e597 = mu;
                denom = (1.2025f - (0.9f * _e597));
                let _e600 = denom;
                let _e601 = denom;
                phase = (0.7975f / (_e600 * sqrt(_e601)));
                let _e605 = transmission;
                let _e606 = nextT;
                let _e608 = visibility;
                let _e610 = radial;
                let _e612 = radial;
                let _e614 = phase;
                let _e616 = shaft;
                shaft = (_e616 + (((((_e605 - _e606) * _e608) * _e610) * _e612) * _e614));
            }
            let _e618 = nextT;
            transmission = _e618;
            continue;
        } else {
            break;
        }
        continuing {
            let _e619 = i;
            i = (_e619 + 1i);
        }
    }
    let _e621 = transmission;
    let _e622 = scatter;
    let _e623 = shaft;
    return vec3<f32>(_e621, _e622, _e623);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var param_57: f32;
    var param_58: vec4<f32>;
    var param_59: vec4<f32>;
    var param_60: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_61: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_62: u32;
    var param_63: vec2<f32>;
    var param_64: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_65: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_66: f32;
    var param_67: vec4<f32>;
    var phi_1610_: bool;

    let _e178 = unnamed.fogEyeT[3u];
    if (_e178 > 0f) {
        let _e180 = fog_tex_coord_1;
        let _e182 = unnamed.fogEyeT;
        let _e186 = unnamed.fogEyeT;
        param_53 = _e186.xyz;
        param_54 = (_e180 - _e182.xyz);
        let _e189 = unnamed.fogDistanceVector;
        param_55 = _e189;
        let _e191 = unnamed.fogDepthVector;
        param_56 = _e191;
        let _e194 = unnamed.fogEyeT[3u];
        param_57 = _e194;
        let _e196 = unnamed.fogLamp;
        param_58 = _e196;
        let _e198 = unnamed.fogMaskA;
        param_59 = _e198;
        let _e200 = unnamed.fogMaskB;
        param_60 = _e200;
        let _e201 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59), (&param_60));
        transfer = _e201;
        let _e203 = transfer[0u];
        opacity = (1f - _e203);
        let _e206 = unnamed.fogColor;
        let _e209 = transfer[1u];
        let _e212 = unnamed.fogRgb;
        let _e215 = transfer[2u];
        let _e218 = opacity;
        let _e221 = (((_e206.xyz * _e209) + (_e212.xyz * _e215)) / vec3(max(_e218, 0.000001f)));
        let _e222 = opacity;
        let _e225 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e221.x, _e221.y, _e221.z, (_e222 * _e225));
    } else {
        let _e234 = unnamed.packed_indices[0i][3u];
        let _e240 = unnamed.packed_indices[0i][3u];
        let _e245 = fog_tex_coord_1;
        let _e247 = textureSample(wired_bindless_images[(_e234 & 4095u)], wired_bindless_samplers[((_e240 >> bitcast<u32>(12i)) & 255u)], _e245.xy);
        let _e249 = unnamed.fogColor;
        fog = (_e247 * _e249);
    }
    let _e251 = frag_color0In_1;
    param_61 = _e251.xyz;
    let _e253 = sRGBToLinear_u0028_vf3_u003b((&param_61));
    let _e255 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e253.x, _e253.y, _e253.z, _e255);
    param_62 = 0u;
    let _e260 = frag_tex_coord0_1;
    param_63 = _e260;
    param_64 = 0i;
    let _e261 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_62), (&param_63), (&param_64));
    sampledColor0_ = _e261;
    let _e262 = sampledColor0_;
    let _e263 = frag_color0_;
    color0_ = (_e262 * _e263);
    let _e265 = color0_;
    base = _e265;
    let _e266 = color0_;
    base = _e266;
    let _e267 = base;
    param_65 = _e267.xyz;
    let _e269 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_65));
    base[0u] = _e269.x;
    base[1u] = _e269.y;
    base[2u] = _e269.z;
    phi_1610_ = override_type_3_1;
    if override_type_3_1 {
        let _e277 = unnamed.worldLightParams;
        phi_1610_ = any((_e277.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e282 = phi_1610_;
    if _e282 {
        let _e285 = unnamed.worldLightParams[1u];
        wetness = clamp(_e285, 0f, 1f);
        let _e289 = unnamed.worldLightParams[2u];
        frost = clamp(_e289, 0f, 1f);
        let _e291 = base;
        luminance = dot(_e291.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e294 = wetness;
        let _e296 = base;
        let _e298 = (_e296.xyz * mix(1f, 0.82f, _e294));
        base[0u] = _e298.x;
        base[1u] = _e298.y;
        base[2u] = _e298.z;
        let _e305 = base;
        let _e307 = luminance;
        let _e309 = luminance;
        let _e311 = luminance;
        let _e313 = frost;
        let _e316 = mix(_e305.xyz, vec3<f32>((_e307 * 0.88f), (_e309 * 0.94f), _e311), vec3((_e313 * 0.55f)));
        base[0u] = _e316.x;
        base[1u] = _e316.y;
        base[2u] = _e316.z;
    }
    let _e325 = unnamed.materialFactors[0u];
    if (_e325 >= 0f) {
        let _e328 = unnamed.materialBaseColor;
        let _e329 = base;
        base = (_e329 * _e328);
    }
    let _e331 = color0_;
    let _e334 = unnamed.emissionRadiance;
    let _e337 = base;
    let _e339 = (_e337.xyz + (_e331.xyz * _e334.xyz));
    base[0u] = _e339.x;
    base[1u] = _e339.y;
    base[2u] = _e339.z;
    let _e346 = wired_advanced_fog_enabled_u0028_();
    if _e346 {
        let _e347 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e347;
        if override_type_3_2 {
            let _e348 = fogAmount;
            let _e350 = base;
            let _e352 = (_e350.xyz * (1f - _e348));
            base[0u] = _e352.x;
            base[1u] = _e352.y;
            base[2u] = _e352.z;
        } else {
            if override_type_3_3 {
                let _e359 = fogAmount;
                let _e361 = base;
                base = (_e361 * (1f - _e359));
            } else {
                if override_type_3_4 {
                    let _e363 = fogAmount;
                    let _e366 = base[3u];
                    base[3u] = (_e366 * (1f - _e363));
                } else {
                    let _e369 = base;
                    let _e372 = unnamed.advancedFogColorDensity;
                    let _e374 = fogAmount;
                    let _e376 = mix(_e369.xyz, _e372.xyz, vec3(_e374));
                    base[0u] = _e376.x;
                    base[1u] = _e376.y;
                    base[2u] = _e376.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e383 = base;
            let _e386 = fog[3u];
            let _e388 = (_e383.xyz * (1f - _e386));
            base[0u] = _e388.x;
            base[1u] = _e388.y;
            base[2u] = _e388.z;
        } else {
            if override_type_3_6 {
                let _e395 = base;
                let _e397 = fog[3u];
                base = (_e395 * (1f - _e397));
            } else {
                if override_type_3_7 {
                    let _e401 = base[3u];
                    let _e403 = fog[3u];
                    base[3u] = (_e401 * (1f - _e403));
                } else {
                    let _e407 = base;
                    let _e408 = fog;
                    let _e410 = fog[3u];
                    base = mix(_e407, _e408, vec4(_e410));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e414 = base[3u];
        if (_e414 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e416 = base;
            let _e418 = base;
            if (dot(_e416.xyz, _e418.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e422 = base;
    out_color = _e422;
    param_66 = 1f;
    let _e423 = base;
    param_67 = _e423;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_66), (&param_67));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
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
