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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e163 = (*value);
    let _e164 = (*value);
    let _e166 = all((_e163 == _e164));
    phi_145_ = _e166;
    if _e166 {
        let _e167 = (*value);
        phi_145_ = all((abs(_e167) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e172 = phi_145_;
    return _e172;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e163 = (*value_1);
    let _e164 = (*value_1);
    let _e166 = all((_e163 == _e164));
    phi_130_ = _e166;
    if _e166 {
        let _e167 = (*value_1);
        phi_130_ = all((abs(_e167) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e172 = phi_130_;
    return _e172;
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
    let _e174 = temporalOutcome_1;
    let _e175 = (_e174 != 1u);
    phi_169_ = _e175;
    if !(_e175) {
        let _e177 = temporalCurrentClip_1;
        param = _e177;
        let _e178 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e178);
    }
    let _e181 = phi_169_;
    phi_178_ = _e181;
    if !(_e181) {
        let _e183 = temporalPreviousClip_1;
        param_1 = _e183;
        let _e184 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e184);
    }
    let _e187 = phi_178_;
    phi_188_ = _e187;
    if !(_e187) {
        let _e190 = temporalCurrentClip_1[3u];
        phi_188_ = (_e190 <= 0.000001f);
    }
    let _e193 = phi_188_;
    phi_195_ = _e193;
    if !(_e193) {
        let _e196 = temporalPreviousClip_1[3u];
        phi_195_ = (_e196 <= 0.000001f);
    }
    let _e199 = phi_195_;
    if _e199 {
        return;
    }
    let _e200 = temporalCurrentClip_1;
    let _e203 = temporalCurrentClip_1[3u];
    currentNdc = (_e200.xy / vec2(_e203));
    let _e206 = temporalPreviousClip_1;
    let _e209 = temporalPreviousClip_1[3u];
    previousNdc = (_e206.xy / vec2(_e209));
    let _e212 = currentNdc;
    param_2 = _e212;
    let _e213 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e214 = !(_e213);
    phi_224_ = _e214;
    if !(_e214) {
        let _e216 = previousNdc;
        param_3 = _e216;
        let _e217 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e217);
    }
    let _e220 = phi_224_;
    if _e220 {
        return;
    }
    let _e221 = currentNdc;
    currentUv = ((_e221 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e224 = previousNdc;
    previousUv = ((_e224 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e227 = currentUv;
    let _e228 = previousUv;
    velocity = (_e227 - _e228);
    let _e230 = velocity;
    param_4 = _e230;
    let _e231 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e231) {
        return;
    }
    let _e233 = velocity;
    out_temporal_velocity = _e233;
    let _e234 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e234, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e165 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e165 + 0.5f));
    let _e170 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e172 = fogType;
    let _e175 = fogType;
    return (((_e170 > 0.5f) && (_e172 >= 1i)) && (_e175 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e165 = wired_advanced_fog_enabled_u0028_();
    if !(_e165) {
        return 0f;
    }
    let _e168 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e168, 0.000001f));
    let _e173 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e173 + 0.5f));
    let _e176 = fogType_1;
    if (_e176 == 1i) {
        let _e180 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e180 <= 0f) {
            return 0f;
        }
        let _e182 = viewDepth;
        let _e185 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e182 / _e185), 0f, 1f);
    }
    let _e190 = unnamed.advancedFogColorDensity[3u];
    let _e192 = viewDepth;
    opticalDepth = (max(_e190, 0f) * _e192);
    let _e194 = fogType_1;
    if (_e194 == 2i) {
        let _e196 = opticalDepth;
        return clamp((1f - exp(-(_e196))), 0f, 1f);
    }
    let _e201 = opticalDepth;
    let _e202 = opticalDepth;
    return clamp((1f - exp(-((_e201 * _e202)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e169 = (*worldDepth);
    let _e170 = (*receiver);
    let _e171 = (*bias);
    world = select(1f, 0.88f, (_e169 < (_e170 - _e171)));
    let _e175 = world;
    let _e176 = (*shell);
    let _e177 = world;
    filtered = (_e175 + ((_e176 - _e177) * 0.35f));
    let _e181 = (*opaque);
    let _e182 = filtered;
    let _e184 = (*opaque);
    let _e185 = filtered;
    return select(_e185, _e184, (_e181 < _e182));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e169 = (*receiver_1);
    let _e170 = (*bias_1);
    z = (_e169 - _e170);
    let _e172 = (*worldDepth_1);
    let _e173 = z;
    world_1 = select(1f, 0.88f, (_e172 < _e173));
    let _e176 = (*modelDepth);
    let _e177 = z;
    let _e178 = (_e176 >= _e177);
    phi_510_ = _e178;
    if !(_e178) {
        let _e180 = (*worldDepth_1);
        let _e181 = (*modelDepth);
        let _e183 = (*worldDepth_1);
        let _e184 = z;
        phi_510_ = ((_e180 > _e181) && (_e183 < _e184));
    }
    let _e188 = phi_510_;
    if _e188 {
        let _e189 = world_1;
        return _e189;
    }
    let _e190 = (*receiver_1);
    let _e191 = (*modelDepth);
    gap = ((_e190 - _e191) * 8192f);
    let _e194 = world_1;
    let _e195 = gap;
    return (_e194 * (0.48f + (0.52f * smoothstep(80f, 112f, _e195))));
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

    let _e198 = (*receiver_2);
    let _e199 = (*bias_2);
    z_1 = (_e198 - _e199);
    let _e201 = (*d00_);
    let _e202 = z_1;
    let _e204 = (*d10_);
    let _e205 = z_1;
    let _e208 = (*d01_);
    let _e209 = z_1;
    let _e212 = (*d11_);
    let _e213 = z_1;
    if ((((_e201 >= _e202) && (_e204 >= _e205)) && (_e208 >= _e209)) && (_e212 >= _e213)) {
        let _e216 = (*worldDepth_2);
        let _e217 = z_1;
        return select(1f, 0.88f, (_e216 < _e217));
    }
    let _e220 = (*worldDepth_2);
    param_5 = _e220;
    let _e221 = (*d00_);
    param_6 = _e221;
    let _e222 = (*receiver_2);
    param_7 = _e222;
    let _e223 = (*bias_2);
    param_8 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e224;
    let _e225 = (*worldDepth_2);
    param_9 = _e225;
    let _e226 = (*d10_);
    param_10 = _e226;
    let _e227 = (*receiver_2);
    param_11 = _e227;
    let _e228 = (*bias_2);
    param_12 = _e228;
    let _e229 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e229;
    let _e230 = (*worldDepth_2);
    param_13 = _e230;
    let _e231 = (*d01_);
    param_14 = _e231;
    let _e232 = (*receiver_2);
    param_15 = _e232;
    let _e233 = (*bias_2);
    param_16 = _e233;
    let _e234 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e234;
    let _e235 = (*worldDepth_2);
    param_17 = _e235;
    let _e236 = (*d11_);
    param_18 = _e236;
    let _e237 = (*receiver_2);
    param_19 = _e237;
    let _e238 = (*bias_2);
    param_20 = _e238;
    let _e239 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e239;
    let _e240 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e240);
    let _e242 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e242);
    let _e244 = a;
    let _e245 = b;
    let _e246 = a;
    let _e248 = (*x);
    row0_ = (_e244 + ((_e245 - _e246) * _e248));
    let _e251 = c;
    let _e252 = d;
    let _e253 = c;
    let _e255 = (*x);
    row1_ = (_e251 + ((_e252 - _e253) * _e255));
    let _e258 = row0_;
    let _e259 = row1_;
    let _e260 = row0_;
    let _e262 = (*y);
    mean = (_e258 + ((_e259 - _e260) * _e262));
    let _e265 = a;
    let _e266 = a;
    let _e268 = b;
    let _e269 = b;
    let _e271 = a;
    let _e272 = a;
    let _e275 = (*x);
    sq0_ = ((_e265 * _e266) + (((_e268 * _e269) - (_e271 * _e272)) * _e275));
    let _e278 = c;
    let _e279 = c;
    let _e281 = d;
    let _e282 = d;
    let _e284 = c;
    let _e285 = c;
    let _e288 = (*x);
    sq1_ = ((_e278 * _e279) + (((_e281 * _e282) - (_e284 * _e285)) * _e288));
    let _e291 = sq0_;
    let _e292 = sq1_;
    let _e293 = sq0_;
    let _e295 = (*y);
    let _e298 = mean;
    let _e299 = mean;
    variance = ((_e291 + ((_e292 - _e293) * _e295)) - (_e298 * _e299));
    let _e302 = mean;
    let _e303 = variance;
    return (_e302 - (1.75f * _e303));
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

    let _e176 = (*q);
    let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
    let _e183 = (*q);
    let _e184 = (_e183 + vec3<i32>(1i, 0i, 0i));
    let _e190 = textureLoad(shadowMap, vec2<i32>(_e184.x, _e184.y), i32(_e184.z), 0i);
    let _e191 = (*q);
    let _e192 = (_e191 + vec3<i32>(0i, 1i, 0i));
    let _e198 = textureLoad(shadowMap, vec2<i32>(_e192.x, _e192.y), i32(_e192.z), 0i);
    let _e199 = (*q);
    let _e200 = (_e199 + vec3<i32>(1i, 1i, 0i));
    let _e206 = textureLoad(shadowMap, vec2<i32>(_e200.x, _e200.y), i32(_e200.z), 0i);
    let _e207 = (*world_2);
    param_21 = _e207;
    param_22 = _e182.x;
    param_23 = _e190.x;
    param_24 = _e198.x;
    param_25 = _e206.x;
    let _e213 = (*f)[0u];
    param_26 = _e213;
    let _e215 = (*f)[1u];
    param_27 = _e215;
    let _e216 = (*z_2);
    param_28 = _e216;
    let _e217 = (*bias_3);
    param_29 = _e217;
    let _e218 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e218;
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
        let _e190 = c_1;
        if (_e190 < 3i) {
            let _e192 = c_1;
            let _e195 = unnamed.cascadeMVP[_e192];
            let _e196 = (*worldPos);
            p = (_e195 * vec4<f32>(_e196.x, _e196.y, _e196.z, 1f)).xyz;
            let _e204 = p[0u];
            let _e207 = p[1u];
            let _e210 = (max(abs(_e204), abs(_e207)) >= 0.99f);
            phi_784_ = _e210;
            if !(_e210) {
                let _e213 = p[2u];
                phi_784_ = (_e213 <= 0f);
            }
            let _e216 = phi_784_;
            phi_791_ = _e216;
            if !(_e216) {
                let _e219 = p[2u];
                phi_791_ = (_e219 >= 1f);
            }
            let _e222 = phi_791_;
            if _e222 {
                continue;
            }
            let _e223 = c_1;
            (*outCascade) = _e223;
            let _e224 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e224).y;
            let _e227 = p;
            let _e231 = edge;
            texel = ((_e227.xy + vec2(1f)) * (0.5f * f32(_e231)));
            let _e235 = texel;
            let _e236 = vec2<i32>(_e235);
            let _e237 = c_1;
            let _e240 = vec3<i32>(_e236.x, _e236.y, _e237);
            let _e246 = textureLoad(shadowMap, vec2<i32>(_e240.x, _e240.y), i32(_e240.z), 0i);
            world_3 = _e246.x;
            let _e248 = texel;
            let _e251 = vec2<i32>((_e248 - vec2(0.5f)));
            let _e252 = c_1;
            let _e256 = edge;
            q_1 = (vec3<i32>(_e251.x, _e251.y, _e252) + vec3<i32>(_e256, 0i, 0i));
            let _e259 = texel;
            f_1 = fract((_e259 - vec2(0.5f)));
            let _e263 = c_1;
            let _e264 = c_1;
            bias_4 = ((1.5f + (f32((_e263 * _e264)) * 2f)) / 8192f);
            let _e270 = q_1;
            param_30 = _e270;
            let _e271 = f_1;
            param_31 = _e271;
            let _e272 = world_3;
            param_32 = _e272;
            let _e274 = p[2u];
            param_33 = _e274;
            let _e275 = bias_4;
            param_34 = _e275;
            let _e276 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e276;
            let _e279 = unnamed.cascadeSplits[3u];
            if (_e279 <= 0f) {
                let _e281 = opaque_1;
                return _e281;
            }
            let _e282 = q_1;
            let _e283 = edge;
            param_35 = (_e282 + vec3<i32>(_e283, 0i, 0i));
            let _e286 = f_1;
            param_36 = _e286;
            let _e287 = world_3;
            param_37 = _e287;
            let _e289 = p[2u];
            param_38 = _e289;
            let _e290 = bias_4;
            param_39 = _e290;
            let _e291 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e291;
            let _e292 = opaque_1;
            param_40 = _e292;
            let _e293 = shell_1;
            param_41 = _e293;
            let _e294 = world_3;
            param_42 = _e294;
            let _e296 = p[2u];
            param_43 = _e296;
            let _e297 = bias_4;
            param_44 = _e297;
            let _e298 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e298;
        } else {
            break;
        }
        continuing {
            let _e299 = c_1;
            c_1 = (_e299 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e168 = (*rgb);
    let _e169 = shadowData_1;
    param_45 = _e169.xyz;
    let _e172 = shadowData_1[3u];
    param_46 = _e172;
    let _e173 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e174 = param_47;
    ignoredCascade = _e174;
    return (_e168 * _e173);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e163 = (*staticLighting);
    return (_e163 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;

    param_48 = lightmap_slot;
    let _e168 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e168) {
        let _e170 = (*rgb_1);
        return _e170;
    }
    if override_type_3_ {
        let _e171 = (*rgb_1);
        param_49 = _e171;
        let _e172 = frag_tex_coord0_1;
        param_50 = _e172;
        let _e173 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e173;
    }
    if override_type_3_1 {
        let _e174 = (*rgb_1);
        param_51 = _e174;
        let _e175 = frag_tex_coord1_1;
        param_52 = _e175;
        let _e176 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e176;
    }
    let _e177 = (*rgb_1);
    return _e177;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e165 = (*rgb_2);
    let _e168 = unnamed.worldLightParams[0u];
    boosted = (_e165 * _e168);
    let _e171 = boosted[0u];
    let _e173 = boosted[1u];
    let _e175 = boosted[2u];
    peak = max(_e171, max(_e173, _e175));
    let _e178 = peak;
    if (_e178 > 1f) {
        let _e180 = peak;
        let _e181 = boosted;
        boosted = (_e181 / vec3(_e180));
    }
    let _e184 = boosted;
    return _e184;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e166 = (*c_2);
    (*c_2) = max(_e166, vec3<f32>(0f, 0f, 0f));
    let _e168 = (*c_2);
    cutoff = (_e168 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e170 = (*c_2);
    lo = (_e170 / vec3(12.92f));
    let _e173 = (*c_2);
    hi = pow(((_e173 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e178 = hi;
    let _e179 = lo;
    let _e180 = cutoff;
    return mix(_e178, _e179, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e180));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;

    let _e168 = (*role);
    let _e170 = (*role);
    let _e175 = unnamed.packed_indices[(_e168 / 4u)][(_e170 % 4u)];
    let _e178 = (*role);
    let _e180 = (*role);
    let _e185 = unnamed.packed_indices[(_e178 / 4u)][(_e180 % 4u)];
    let _e190 = (*uv);
    let _e191 = textureSample(wired_bindless_images[(_e175 & 4095u)], wired_bindless_samplers[((_e185 >> bitcast<u32>(12i)) & 255u)], _e190);
    c_3 = _e191;
    let _e192 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e192))) == 0i) {
        let _e197 = c_3;
        param_53 = _e197.xyz;
        let _e199 = sRGBToLinear_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e199.x;
        c_3[1u] = _e199.y;
        c_3[2u] = _e199.z;
    }
    let _e206 = (*slot);
    if (lightmap_slot == (_e206 + 1i)) {
        let _e209 = c_3;
        param_54 = _e209.xyz;
        let _e211 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e211.x;
        c_3[1u] = _e211.y;
        c_3[2u] = _e211.z;
    }
    let _e218 = c_3;
    return _e218;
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

    let _e230 = (*lower);
    lo_1 = _e230.xyz;
    let _e232 = (*upper);
    hi_1 = _e232.xyz;
    let _e234 = (*ray);
    let _e237 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e234)) / max(abs(_e237), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e241 = lo_1;
    let _e242 = (*eye);
    let _e244 = inv;
    a_1 = ((_e241 - _e242) * _e244);
    let _e246 = hi_1;
    let _e247 = (*eye);
    let _e249 = inv;
    b_1 = ((_e246 - _e247) * _e249);
    let _e251 = a_1;
    let _e252 = b_1;
    nearT = min(_e251, _e252);
    let _e254 = a_1;
    let _e255 = b_1;
    farT = max(_e254, _e255);
    let _e258 = nearT[0u];
    let _e260 = nearT[1u];
    let _e262 = nearT[2u];
    enter = max(0f, max(_e258, max(_e260, _e262)));
    let _e267 = farT[0u];
    let _e269 = farT[1u];
    let _e271 = farT[2u];
    leave = min(1f, min(_e267, min(_e269, _e271)));
    let _e275 = leave;
    let _e276 = enter;
    if (_e275 <= _e276) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e279 = (*lower)[3u];
    let _e281 = scale;
    p_1 = floor((vec4(_e279) / _e281));
    let _e285 = (*upper)[3u];
    let _e287 = scale;
    q_2 = floor((vec4(_e285) / _e287));
    let _e290 = p_1;
    let _e291 = p_1;
    p_1 = ((_e290 - (floor((_e291 / vec4(64f))) * 64f)) / vec4(63f));
    let _e299 = q_2;
    let _e300 = q_2;
    q_2 = ((_e299 - (floor((_e300 / vec4(64f))) * 64f)) / vec4(63f));
    let _e308 = hi_1;
    let _e309 = lo_1;
    extent = ((_e308 - _e309) + vec3<f32>(0f, 0f, 128f));
    let _e312 = lo_1;
    let _e313 = p_1;
    let _e315 = extent;
    lightA = (_e312 + (_e313.xyz * _e315));
    let _e318 = lo_1;
    let _e319 = q_2;
    let _e321 = extent;
    lightB = (_e318 + (_e319.xyz * _e321));
    let _e325 = hi_1[2u];
    let _e327 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e325 - _e327) * 0.4f)));
    let _e332 = (*ray);
    distanceToSurface = max(length(_e332), 0.0001f);
    let _e335 = (*ray);
    let _e336 = distanceToSurface;
    direction = (_e335 / vec3(_e336));
    let _e339 = leave;
    let _e340 = enter;
    strideT = ((_e339 - _e340) * 0.25f);
    let _e343 = distanceToSurface;
    let _e344 = strideT;
    let _e346 = (*extinction);
    stepStops = ((_e343 * _e344) * _e346);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e348 = lo_1;
    let _e349 = (*lamp);
    let _e352 = (*lamp)[3u];
    gridLo = max(_e348, (_e349.xyz - vec3(_e352)));
    let _e356 = hi_1;
    let _e357 = (*lamp);
    let _e360 = (*lamp)[3u];
    gridHi = min(_e356, (_e357.xyz + vec3(_e360)));
    let _e364 = gridHi;
    let _e365 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e364 - _e365), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e369 = i;
        if (_e369 < 4i) {
            let _e371 = (*eye);
            let _e372 = (*ray);
            let _e373 = enter;
            let _e374 = i;
            let _e377 = strideT;
            pos = (_e371 + (_e372 * (_e373 + ((f32(_e374) + 0.5f) * _e377))));
            let _e383 = hi_1[2u];
            let _e385 = pos[2u];
            height = max((_e383 - _e385), 0f);
            let _e388 = pos;
            fold = sin(dot(_e388, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e391 = fold;
            let _e392 = pos;
            let _e394 = fold;
            strata = (_e391 * sin((dot(_e392, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e394)));
            let _e398 = height;
            let _e399 = strata;
            layer = max(0f, (_e398 * (1f + (0.32f * _e399))));
            let _e404 = edge_1;
            let _e405 = layer;
            let _e407 = height;
            let _e413 = strata;
            density = ((smoothstep(0f, _e404, _e405) * (0.78f + (0.42f * min((_e407 / 64f), 1f)))) * (1f + (0.22f * _e413)));
            let _e417 = transmission;
            let _e418 = stepStops;
            let _e420 = density;
            nextT = (_e417 * exp2((-(_e418) * _e420)));
            let _e424 = lightA;
            let _e425 = pos;
            da = (_e424 - _e425);
            let _e427 = lightB;
            let _e428 = pos;
            db = (_e427 - _e428);
            let _e430 = da;
            let _e431 = da;
            fallA = (16384f / (16384f + dot(_e430, _e431)));
            let _e435 = db;
            let _e436 = db;
            fallB = (16384f / (16384f + dot(_e435, _e436)));
            let _e441 = p_1[3u];
            let _e442 = fallA;
            let _e444 = direction;
            let _e445 = da;
            let _e448 = fallA;
            let _e455 = q_2[3u];
            let _e456 = fallB;
            let _e458 = direction;
            let _e459 = db;
            let _e462 = fallB;
            direct = (((_e441 * _e442) * (1f + (((0.65f * dot(_e444, _e445)) * sqrt(_e448)) / 128f))) + ((_e455 * _e456) * (1f + (((0.65f * dot(_e458, _e459)) * sqrt(_e462)) / 128f))));
            let _e470 = p_1[3u];
            let _e472 = q_2[3u];
            let _e476 = direct;
            source = ((1f - (0.12f * max(_e470, _e472))) + (1.1f * _e476));
            let _e479 = transmission;
            let _e480 = nextT;
            let _e482 = source;
            let _e484 = scatter;
            scatter = (_e484 + ((_e479 - _e480) * _e482));
            let _e486 = (*lamp);
            let _e488 = pos;
            toLamp = (_e486.xyz - _e488);
            let _e490 = toLamp;
            let _e491 = toLamp;
            d2_ = dot(_e490, _e491);
            let _e494 = (*lamp)[3u];
            let _e495 = (_e494 > 0f);
            phi_1311_ = _e495;
            if _e495 {
                let _e496 = d2_;
                let _e498 = (*lamp)[3u];
                let _e500 = (*lamp)[3u];
                phi_1311_ = (_e496 < (_e498 * _e500));
            }
            let _e504 = phi_1311_;
            if _e504 {
                let _e505 = pos;
                let _e506 = gridLo;
                let _e508 = gridScale;
                uv_1 = clamp((((_e505 - _e506) * _e508) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e512 = uv_1;
                cell = min(floor(_e512), vec3<f32>(6f, 6f, 1f));
                let _e515 = uv_1;
                let _e516 = cell;
                w = (_e515 - _e516);
                let _e519 = cell[0u];
                x_1 = i32(_e519);
                let _e521 = x_1;
                if (_e521 < 4i) {
                    let _e523 = x_1;
                    let _e526 = (*maskA)[(_e523 & 3i)];
                    local = _e526;
                } else {
                    let _e527 = x_1;
                    let _e530 = (*maskB)[(_e527 & 3i)];
                    local = _e530;
                }
                let _e531 = local;
                a0_ = _e531;
                let _e532 = x_1;
                if (_e532 < 3i) {
                    let _e534 = x_1;
                    let _e538 = (*maskA)[((_e534 + 1i) & 3i)];
                    local_1 = _e538;
                } else {
                    let _e539 = x_1;
                    let _e543 = (*maskB)[((_e539 + 1i) & 3i)];
                    local_1 = _e543;
                }
                let _e544 = local_1;
                a1_ = _e544;
                let _e545 = a0_;
                let _e546 = a1_;
                let _e547 = a0_;
                let _e548 = a1_;
                let _e551 = cell[1u];
                let _e554 = cell[2u];
                packedBits = ((vec4<f32>(_e545, _e546, _e547, _e548) * exp2((-(_e551) - (8f * _e554)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e560 = packedBits;
                bits = floor(_e560);
                let _e562 = bits;
                shifted = floor((_e562 * 0.5f));
                let _e565 = bits;
                let _e566 = shifted;
                let _e569 = shifted;
                let _e570 = shifted;
                let _e576 = w[1u];
                vis = mix((_e565 - (_e566 * 2f)), (_e569 - (floor((_e570 * 0.5f)) * 2f)), vec4(_e576));
                let _e579 = vis;
                let _e581 = vis;
                let _e584 = w[0u];
                slices = mix(_e579.xz, _e581.yw, vec2(_e584));
                let _e588 = slices[0u];
                let _e590 = slices[1u];
                let _e592 = w[2u];
                visibility = mix(_e588, _e590, _e592);
                let _e594 = d2_;
                let _e596 = (*lamp)[3u];
                let _e598 = (*lamp)[3u];
                radial = (1f - (_e594 / (_e596 * _e598)));
                let _e602 = direction;
                let _e603 = toLamp;
                let _e605 = d2_;
                mu = (dot(_e602, _e603) / sqrt((_e605 + 64f)));
                let _e609 = mu;
                denom = (1.2025f - (0.9f * _e609));
                let _e612 = denom;
                let _e613 = denom;
                phase = (0.7975f / (_e612 * sqrt(_e613)));
                let _e617 = transmission;
                let _e618 = nextT;
                let _e620 = visibility;
                let _e622 = radial;
                let _e624 = radial;
                let _e626 = phase;
                let _e628 = shaft;
                shaft = (_e628 + (((((_e617 - _e618) * _e620) * _e622) * _e624) * _e626));
            }
            let _e630 = nextT;
            transmission = _e630;
            continue;
        } else {
            break;
        }
        continuing {
            let _e631 = i;
            i = (_e631 + 1i);
        }
    }
    let _e633 = transmission;
    let _e634 = scatter;
    let _e635 = shaft;
    return vec3<f32>(_e633, _e634, _e635);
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
    var frag_color0_: vec4<f32>;
    var param_63: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_64: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_65: u32;
    var param_66: vec2<f32>;
    var param_67: i32;
    var sampledColor1_: vec4<f32>;
    var param_68: u32;
    var param_69: vec2<f32>;
    var param_70: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_71: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_72: f32;
    var param_73: vec4<f32>;
    var phi_1787_: bool;

    let _e203 = unnamed.fogEyeT[3u];
    if (_e203 > 0f) {
        let _e205 = fog_tex_coord_1;
        let _e207 = unnamed.fogEyeT;
        let _e211 = unnamed.fogEyeT;
        param_55 = _e211.xyz;
        param_56 = (_e205 - _e207.xyz);
        let _e214 = unnamed.fogDistanceVector;
        param_57 = _e214;
        let _e216 = unnamed.fogDepthVector;
        param_58 = _e216;
        let _e219 = unnamed.fogEyeT[3u];
        param_59 = _e219;
        let _e221 = unnamed.fogLamp;
        param_60 = _e221;
        let _e223 = unnamed.fogMaskA;
        param_61 = _e223;
        let _e225 = unnamed.fogMaskB;
        param_62 = _e225;
        let _e226 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_55), (&param_56), (&param_57), (&param_58), (&param_59), (&param_60), (&param_61), (&param_62));
        transfer = _e226;
        let _e228 = transfer[0u];
        opacity = (1f - _e228);
        let _e231 = unnamed.fogColor;
        let _e234 = transfer[1u];
        let _e237 = unnamed.fogRgb;
        let _e240 = transfer[2u];
        let _e243 = opacity;
        let _e246 = (((_e231.xyz * _e234) + (_e237.xyz * _e240)) / vec3(max(_e243, 0.000001f)));
        let _e247 = opacity;
        let _e250 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e246.x, _e246.y, _e246.z, (_e247 * _e250));
    } else {
        let _e259 = unnamed.packed_indices[0i][3u];
        let _e265 = unnamed.packed_indices[0i][3u];
        let _e270 = fog_tex_coord_1;
        let _e272 = textureSample(wired_bindless_images[(_e259 & 4095u)], wired_bindless_samplers[((_e265 >> bitcast<u32>(12i)) & 255u)], _e270.xy);
        let _e274 = unnamed.fogColor;
        fog = (_e272 * _e274);
    }
    let _e276 = frag_color0In_1;
    param_63 = _e276.xyz;
    let _e278 = sRGBToLinear_u0028_vf3_u003b((&param_63));
    let _e280 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e278.x, _e278.y, _e278.z, _e280);
    let _e285 = frag_color1In_1;
    param_64 = _e285.xyz;
    let _e287 = sRGBToLinear_u0028_vf3_u003b((&param_64));
    let _e289 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e287.x, _e287.y, _e287.z, _e289);
    param_65 = 0u;
    let _e294 = frag_tex_coord0_1;
    param_66 = _e294;
    param_67 = 0i;
    let _e295 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_65), (&param_66), (&param_67));
    sampledColor0_ = _e295;
    param_68 = 1u;
    let _e296 = frag_tex_coord1_1;
    param_69 = _e296;
    param_70 = 1i;
    let _e297 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_68), (&param_69), (&param_70));
    sampledColor1_ = _e297;
    let _e298 = sampledColor0_;
    let _e299 = frag_color0_;
    color0_ = (_e298 * _e299);
    if override_type_3_4 {
        let _e301 = sampledColor1_;
        let _e302 = frag_color1_;
        color1_ = (_e301 * _e302);
        let _e304 = color0_;
        let _e306 = color1_;
        let _e308 = (_e304.xyz + _e306.xyz);
        let _e310 = color0_[3u];
        let _e312 = color1_[3u];
        base = vec4<f32>(_e308.x, _e308.y, _e308.z, (_e310 * _e312));
    } else {
        if override_type_3_5 {
            let _e318 = sampledColor1_;
            let _e319 = frag_color1_;
            color1_1 = (_e318 * _e319);
            let _e322 = color0_[3u];
            let _e323 = color0_;
            color0_ = (_e323 * _e322);
            let _e326 = color1_1[3u];
            let _e327 = color1_1;
            color1_1 = (_e327 * _e326);
            let _e329 = color0_;
            let _e331 = color1_1;
            let _e333 = (_e329.xyz + _e331.xyz);
            let _e335 = color0_[3u];
            let _e337 = color1_1[3u];
            base = vec4<f32>(_e333.x, _e333.y, _e333.z, (_e335 * _e337));
        } else {
            if override_type_3_6 {
                let _e343 = sampledColor1_;
                let _e344 = frag_color1_;
                color1_2 = (_e343 * _e344);
                let _e347 = color0_[3u];
                let _e349 = color0_;
                color0_ = (_e349 * (1f - _e347));
                let _e352 = color1_2[3u];
                let _e354 = color1_2;
                color1_2 = (_e354 * (1f - _e352));
                let _e356 = color0_;
                let _e358 = color1_2;
                let _e360 = (_e356.xyz + _e358.xyz);
                let _e362 = color0_[3u];
                let _e364 = color1_2[3u];
                base = vec4<f32>(_e360.x, _e360.y, _e360.z, (_e362 * _e364));
            } else {
                if override_type_3_7 {
                    let _e370 = sampledColor1_;
                    let _e371 = frag_color1_;
                    color1_3 = (_e370 * _e371);
                    let _e373 = color0_;
                    let _e374 = color1_3;
                    let _e376 = color1_3[3u];
                    base = mix(_e373, _e374, vec4(_e376));
                } else {
                    if override_type_3_8 {
                        let _e379 = sampledColor1_;
                        let _e380 = frag_color1_;
                        color1_4 = (_e379 * _e380);
                        let _e382 = color1_4;
                        let _e383 = color0_;
                        let _e385 = color1_4[3u];
                        base = mix(_e382, _e383, vec4(_e385));
                    } else {
                        if override_type_3_9 {
                            let _e388 = sampledColor1_;
                            let _e389 = frag_color1_;
                            color1_5 = (_e388 * _e389);
                            let _e391 = color1_5;
                            let _e393 = color1_5[3u];
                            let _e396 = color0_;
                            base = ((_e391 + vec4(_e393)) * _e396);
                        } else {
                            let _e398 = sampledColor1_;
                            let _e399 = frag_color1_;
                            color1_6 = (_e398 * _e399);
                            let _e401 = color0_;
                            let _e403 = color1_6;
                            let _e405 = (_e401.xyz * _e403.xyz);
                            base[0u] = _e405.x;
                            base[1u] = _e405.y;
                            base[2u] = _e405.z;
                            let _e413 = color0_[3u];
                            let _e415 = color1_6[3u];
                            base[3u] = (_e413 * _e415);
                        }
                    }
                }
            }
        }
    }
    let _e418 = base;
    param_71 = _e418.xyz;
    let _e420 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_71));
    base[0u] = _e420.x;
    base[1u] = _e420.y;
    base[2u] = _e420.z;
    phi_1787_ = override_type_3_10;
    if override_type_3_10 {
        let _e428 = unnamed.worldLightParams;
        phi_1787_ = any((_e428.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e433 = phi_1787_;
    if _e433 {
        let _e436 = unnamed.worldLightParams[1u];
        wetness = clamp(_e436, 0f, 1f);
        let _e440 = unnamed.worldLightParams[2u];
        frost = clamp(_e440, 0f, 1f);
        let _e442 = base;
        luminance = dot(_e442.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e445 = wetness;
        let _e447 = base;
        let _e449 = (_e447.xyz * mix(1f, 0.82f, _e445));
        base[0u] = _e449.x;
        base[1u] = _e449.y;
        base[2u] = _e449.z;
        let _e456 = base;
        let _e458 = luminance;
        let _e460 = luminance;
        let _e462 = luminance;
        let _e464 = frost;
        let _e467 = mix(_e456.xyz, vec3<f32>((_e458 * 0.88f), (_e460 * 0.94f), _e462), vec3((_e464 * 0.55f)));
        base[0u] = _e467.x;
        base[1u] = _e467.y;
        base[2u] = _e467.z;
    }
    let _e476 = unnamed.materialFactors[0u];
    if (_e476 >= 0f) {
        let _e479 = unnamed.materialBaseColor;
        let _e480 = base;
        base = (_e480 * _e479);
    }
    let _e482 = color0_;
    let _e485 = unnamed.emissionRadiance;
    let _e488 = base;
    let _e490 = (_e488.xyz + (_e482.xyz * _e485.xyz));
    base[0u] = _e490.x;
    base[1u] = _e490.y;
    base[2u] = _e490.z;
    let _e497 = wired_advanced_fog_enabled_u0028_();
    if _e497 {
        let _e498 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e498;
        if override_type_3_11 {
            let _e499 = fogAmount;
            let _e501 = base;
            let _e503 = (_e501.xyz * (1f - _e499));
            base[0u] = _e503.x;
            base[1u] = _e503.y;
            base[2u] = _e503.z;
        } else {
            if override_type_3_12 {
                let _e510 = fogAmount;
                let _e512 = base;
                base = (_e512 * (1f - _e510));
            } else {
                if override_type_3_13 {
                    let _e514 = fogAmount;
                    let _e517 = base[3u];
                    base[3u] = (_e517 * (1f - _e514));
                } else {
                    let _e520 = base;
                    let _e523 = unnamed.advancedFogColorDensity;
                    let _e525 = fogAmount;
                    let _e527 = mix(_e520.xyz, _e523.xyz, vec3(_e525));
                    base[0u] = _e527.x;
                    base[1u] = _e527.y;
                    base[2u] = _e527.z;
                }
            }
        }
    } else {
        if override_type_3_14 {
            let _e534 = base;
            let _e537 = fog[3u];
            let _e539 = (_e534.xyz * (1f - _e537));
            base[0u] = _e539.x;
            base[1u] = _e539.y;
            base[2u] = _e539.z;
        } else {
            if override_type_3_15 {
                let _e546 = base;
                let _e548 = fog[3u];
                base = (_e546 * (1f - _e548));
            } else {
                if override_type_3_16 {
                    let _e552 = base[3u];
                    let _e554 = fog[3u];
                    base[3u] = (_e552 * (1f - _e554));
                } else {
                    let _e558 = base;
                    let _e559 = fog;
                    let _e561 = fog[3u];
                    base = mix(_e558, _e559, vec4(_e561));
                }
            }
        }
    }
    if override_type_3_17 {
        let _e565 = base[3u];
        if (_e565 == 0f) {
            discard;
        }
    } else {
        if override_type_3_18 {
            let _e567 = base;
            let _e569 = base;
            if (dot(_e567.xyz, _e569.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e573 = base;
    out_color = _e573;
    param_72 = 1f;
    let _e574 = base;
    param_73 = _e574;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_72), (&param_73));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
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
