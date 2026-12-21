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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e166 = (*value);
    let _e167 = (*value);
    let _e169 = all((_e166 == _e167));
    phi_145_ = _e169;
    if _e169 {
        let _e170 = (*value);
        phi_145_ = all((abs(_e170) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e175 = phi_145_;
    return _e175;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e166 = (*value_1);
    let _e167 = (*value_1);
    let _e169 = all((_e166 == _e167));
    phi_130_ = _e169;
    if _e169 {
        let _e170 = (*value_1);
        phi_130_ = all((abs(_e170) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e175 = phi_130_;
    return _e175;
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
    let _e177 = temporalOutcome_1;
    let _e178 = (_e177 != 1u);
    phi_169_ = _e178;
    if !(_e178) {
        let _e180 = temporalCurrentClip_1;
        param = _e180;
        let _e181 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e181);
    }
    let _e184 = phi_169_;
    phi_178_ = _e184;
    if !(_e184) {
        let _e186 = temporalPreviousClip_1;
        param_1 = _e186;
        let _e187 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e187);
    }
    let _e190 = phi_178_;
    phi_188_ = _e190;
    if !(_e190) {
        let _e193 = temporalCurrentClip_1[3u];
        phi_188_ = (_e193 <= 0.000001f);
    }
    let _e196 = phi_188_;
    phi_195_ = _e196;
    if !(_e196) {
        let _e199 = temporalPreviousClip_1[3u];
        phi_195_ = (_e199 <= 0.000001f);
    }
    let _e202 = phi_195_;
    if _e202 {
        return;
    }
    let _e203 = temporalCurrentClip_1;
    let _e206 = temporalCurrentClip_1[3u];
    currentNdc = (_e203.xy / vec2(_e206));
    let _e209 = temporalPreviousClip_1;
    let _e212 = temporalPreviousClip_1[3u];
    previousNdc = (_e209.xy / vec2(_e212));
    let _e215 = currentNdc;
    param_2 = _e215;
    let _e216 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e217 = !(_e216);
    phi_224_ = _e217;
    if !(_e217) {
        let _e219 = previousNdc;
        param_3 = _e219;
        let _e220 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e220);
    }
    let _e223 = phi_224_;
    if _e223 {
        return;
    }
    let _e224 = currentNdc;
    currentUv = ((_e224 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e227 = previousNdc;
    previousUv = ((_e227 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e230 = currentUv;
    let _e231 = previousUv;
    velocity = (_e230 - _e231);
    let _e233 = velocity;
    param_4 = _e233;
    let _e234 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e234) {
        return;
    }
    let _e236 = velocity;
    out_temporal_velocity = _e236;
    let _e237 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e237, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e168 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e168 + 0.5f));
    let _e173 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e175 = fogType;
    let _e178 = fogType;
    return (((_e173 > 0.5f) && (_e175 >= 1i)) && (_e178 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e168 = wired_advanced_fog_enabled_u0028_();
    if !(_e168) {
        return 0f;
    }
    let _e171 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e171, 0.000001f));
    let _e176 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e176 + 0.5f));
    let _e179 = fogType_1;
    if (_e179 == 1i) {
        let _e183 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e183 <= 0f) {
            return 0f;
        }
        let _e185 = viewDepth;
        let _e188 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e185 / _e188), 0f, 1f);
    }
    let _e193 = unnamed.advancedFogColorDensity[3u];
    let _e195 = viewDepth;
    opticalDepth = (max(_e193, 0f) * _e195);
    let _e197 = fogType_1;
    if (_e197 == 2i) {
        let _e199 = opticalDepth;
        return clamp((1f - exp(-(_e199))), 0f, 1f);
    }
    let _e204 = opticalDepth;
    let _e205 = opticalDepth;
    return clamp((1f - exp(-((_e204 * _e205)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e172 = (*worldDepth);
    let _e173 = (*receiver);
    let _e174 = (*bias);
    world = select(1f, 0.88f, (_e172 < (_e173 - _e174)));
    let _e178 = world;
    let _e179 = (*shell);
    let _e180 = world;
    filtered = (_e178 + ((_e179 - _e180) * 0.35f));
    let _e184 = (*opaque);
    let _e185 = filtered;
    let _e187 = (*opaque);
    let _e188 = filtered;
    return select(_e188, _e187, (_e184 < _e185));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e172 = (*receiver_1);
    let _e173 = (*bias_1);
    z = (_e172 - _e173);
    let _e175 = (*worldDepth_1);
    let _e176 = z;
    world_1 = select(1f, 0.88f, (_e175 < _e176));
    let _e179 = (*modelDepth);
    let _e180 = z;
    let _e181 = (_e179 >= _e180);
    phi_510_ = _e181;
    if !(_e181) {
        let _e183 = (*worldDepth_1);
        let _e184 = (*modelDepth);
        let _e186 = (*worldDepth_1);
        let _e187 = z;
        phi_510_ = ((_e183 > _e184) && (_e186 < _e187));
    }
    let _e191 = phi_510_;
    if _e191 {
        let _e192 = world_1;
        return _e192;
    }
    let _e193 = (*receiver_1);
    let _e194 = (*modelDepth);
    gap = ((_e193 - _e194) * 8192f);
    let _e197 = world_1;
    let _e198 = gap;
    return (_e197 * (0.48f + (0.52f * smoothstep(80f, 112f, _e198))));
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

    let _e201 = (*receiver_2);
    let _e202 = (*bias_2);
    z_1 = (_e201 - _e202);
    let _e204 = (*d00_);
    let _e205 = z_1;
    let _e207 = (*d10_);
    let _e208 = z_1;
    let _e211 = (*d01_);
    let _e212 = z_1;
    let _e215 = (*d11_);
    let _e216 = z_1;
    if ((((_e204 >= _e205) && (_e207 >= _e208)) && (_e211 >= _e212)) && (_e215 >= _e216)) {
        let _e219 = (*worldDepth_2);
        let _e220 = z_1;
        return select(1f, 0.88f, (_e219 < _e220));
    }
    let _e223 = (*worldDepth_2);
    param_5 = _e223;
    let _e224 = (*d00_);
    param_6 = _e224;
    let _e225 = (*receiver_2);
    param_7 = _e225;
    let _e226 = (*bias_2);
    param_8 = _e226;
    let _e227 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e227;
    let _e228 = (*worldDepth_2);
    param_9 = _e228;
    let _e229 = (*d10_);
    param_10 = _e229;
    let _e230 = (*receiver_2);
    param_11 = _e230;
    let _e231 = (*bias_2);
    param_12 = _e231;
    let _e232 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e232;
    let _e233 = (*worldDepth_2);
    param_13 = _e233;
    let _e234 = (*d01_);
    param_14 = _e234;
    let _e235 = (*receiver_2);
    param_15 = _e235;
    let _e236 = (*bias_2);
    param_16 = _e236;
    let _e237 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e237;
    let _e238 = (*worldDepth_2);
    param_17 = _e238;
    let _e239 = (*d11_);
    param_18 = _e239;
    let _e240 = (*receiver_2);
    param_19 = _e240;
    let _e241 = (*bias_2);
    param_20 = _e241;
    let _e242 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e242;
    let _e243 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e243);
    let _e245 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e245);
    let _e247 = a;
    let _e248 = b;
    let _e249 = a;
    let _e251 = (*x);
    row0_ = (_e247 + ((_e248 - _e249) * _e251));
    let _e254 = c;
    let _e255 = d;
    let _e256 = c;
    let _e258 = (*x);
    row1_ = (_e254 + ((_e255 - _e256) * _e258));
    let _e261 = row0_;
    let _e262 = row1_;
    let _e263 = row0_;
    let _e265 = (*y);
    mean = (_e261 + ((_e262 - _e263) * _e265));
    let _e268 = a;
    let _e269 = a;
    let _e271 = b;
    let _e272 = b;
    let _e274 = a;
    let _e275 = a;
    let _e278 = (*x);
    sq0_ = ((_e268 * _e269) + (((_e271 * _e272) - (_e274 * _e275)) * _e278));
    let _e281 = c;
    let _e282 = c;
    let _e284 = d;
    let _e285 = d;
    let _e287 = c;
    let _e288 = c;
    let _e291 = (*x);
    sq1_ = ((_e281 * _e282) + (((_e284 * _e285) - (_e287 * _e288)) * _e291));
    let _e294 = sq0_;
    let _e295 = sq1_;
    let _e296 = sq0_;
    let _e298 = (*y);
    let _e301 = mean;
    let _e302 = mean;
    variance = ((_e294 + ((_e295 - _e296) * _e298)) - (_e301 * _e302));
    let _e305 = mean;
    let _e306 = variance;
    return (_e305 - (1.75f * _e306));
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

    let _e179 = (*q);
    let _e185 = textureLoad(shadowMap, vec2<i32>(_e179.x, _e179.y), i32(_e179.z), 0i);
    let _e186 = (*q);
    let _e187 = (_e186 + vec3<i32>(1i, 0i, 0i));
    let _e193 = textureLoad(shadowMap, vec2<i32>(_e187.x, _e187.y), i32(_e187.z), 0i);
    let _e194 = (*q);
    let _e195 = (_e194 + vec3<i32>(0i, 1i, 0i));
    let _e201 = textureLoad(shadowMap, vec2<i32>(_e195.x, _e195.y), i32(_e195.z), 0i);
    let _e202 = (*q);
    let _e203 = (_e202 + vec3<i32>(1i, 1i, 0i));
    let _e209 = textureLoad(shadowMap, vec2<i32>(_e203.x, _e203.y), i32(_e203.z), 0i);
    let _e210 = (*world_2);
    param_21 = _e210;
    param_22 = _e185.x;
    param_23 = _e193.x;
    param_24 = _e201.x;
    param_25 = _e209.x;
    let _e216 = (*f)[0u];
    param_26 = _e216;
    let _e218 = (*f)[1u];
    param_27 = _e218;
    let _e219 = (*z_2);
    param_28 = _e219;
    let _e220 = (*bias_3);
    param_29 = _e220;
    let _e221 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e221;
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
        let _e193 = c_1;
        if (_e193 < 3i) {
            let _e195 = c_1;
            let _e198 = unnamed.cascadeMVP[_e195];
            let _e199 = (*worldPos);
            p = (_e198 * vec4<f32>(_e199.x, _e199.y, _e199.z, 1f)).xyz;
            let _e207 = p[0u];
            let _e210 = p[1u];
            let _e213 = (max(abs(_e207), abs(_e210)) >= 0.99f);
            phi_784_ = _e213;
            if !(_e213) {
                let _e216 = p[2u];
                phi_784_ = (_e216 <= 0f);
            }
            let _e219 = phi_784_;
            phi_791_ = _e219;
            if !(_e219) {
                let _e222 = p[2u];
                phi_791_ = (_e222 >= 1f);
            }
            let _e225 = phi_791_;
            if _e225 {
                continue;
            }
            let _e226 = c_1;
            (*outCascade) = _e226;
            let _e227 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e227).y;
            let _e230 = p;
            let _e234 = edge;
            texel = ((_e230.xy + vec2(1f)) * (0.5f * f32(_e234)));
            let _e238 = texel;
            let _e239 = vec2<i32>(_e238);
            let _e240 = c_1;
            let _e243 = vec3<i32>(_e239.x, _e239.y, _e240);
            let _e249 = textureLoad(shadowMap, vec2<i32>(_e243.x, _e243.y), i32(_e243.z), 0i);
            world_3 = _e249.x;
            let _e251 = texel;
            let _e254 = vec2<i32>((_e251 - vec2(0.5f)));
            let _e255 = c_1;
            let _e259 = edge;
            q_1 = (vec3<i32>(_e254.x, _e254.y, _e255) + vec3<i32>(_e259, 0i, 0i));
            let _e262 = texel;
            f_1 = fract((_e262 - vec2(0.5f)));
            let _e266 = c_1;
            let _e267 = c_1;
            bias_4 = ((1.5f + (f32((_e266 * _e267)) * 2f)) / 8192f);
            let _e273 = q_1;
            param_30 = _e273;
            let _e274 = f_1;
            param_31 = _e274;
            let _e275 = world_3;
            param_32 = _e275;
            let _e277 = p[2u];
            param_33 = _e277;
            let _e278 = bias_4;
            param_34 = _e278;
            let _e279 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e279;
            let _e282 = unnamed.cascadeSplits[3u];
            if (_e282 <= 0f) {
                let _e284 = opaque_1;
                return _e284;
            }
            let _e285 = q_1;
            let _e286 = edge;
            param_35 = (_e285 + vec3<i32>(_e286, 0i, 0i));
            let _e289 = f_1;
            param_36 = _e289;
            let _e290 = world_3;
            param_37 = _e290;
            let _e292 = p[2u];
            param_38 = _e292;
            let _e293 = bias_4;
            param_39 = _e293;
            let _e294 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e294;
            let _e295 = opaque_1;
            param_40 = _e295;
            let _e296 = shell_1;
            param_41 = _e296;
            let _e297 = world_3;
            param_42 = _e297;
            let _e299 = p[2u];
            param_43 = _e299;
            let _e300 = bias_4;
            param_44 = _e300;
            let _e301 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e301;
        } else {
            break;
        }
        continuing {
            let _e302 = c_1;
            c_1 = (_e302 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e171 = (*rgb);
    let _e172 = shadowData_1;
    param_45 = _e172.xyz;
    let _e175 = shadowData_1[3u];
    param_46 = _e175;
    let _e176 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e177 = param_47;
    ignoredCascade = _e177;
    return (_e171 * _e176);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e166 = (*staticLighting);
    return (_e166 > 0i);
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
    let _e173 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e173) {
        let _e175 = (*rgb_1);
        return _e175;
    }
    if override_type_3_ {
        let _e176 = (*rgb_1);
        param_49 = _e176;
        let _e177 = frag_tex_coord0_1;
        param_50 = _e177;
        let _e178 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e178;
    }
    if override_type_3_1 {
        let _e179 = (*rgb_1);
        param_51 = _e179;
        let _e180 = frag_tex_coord1_1;
        param_52 = _e180;
        let _e181 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e181;
    }
    if override_type_3_2 {
        let _e182 = (*rgb_1);
        param_53 = _e182;
        let _e183 = frag_tex_coord2_1;
        param_54 = _e183;
        let _e184 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_53), (&param_54));
        return _e184;
    }
    let _e185 = (*rgb_1);
    return _e185;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e168 = (*rgb_2);
    let _e171 = unnamed.worldLightParams[0u];
    boosted = (_e168 * _e171);
    let _e174 = boosted[0u];
    let _e176 = boosted[1u];
    let _e178 = boosted[2u];
    peak = max(_e174, max(_e176, _e178));
    let _e181 = peak;
    if (_e181 > 1f) {
        let _e183 = peak;
        let _e184 = boosted;
        boosted = (_e184 / vec3(_e183));
    }
    let _e187 = boosted;
    return _e187;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e169 = (*c_2);
    (*c_2) = max(_e169, vec3<f32>(0f, 0f, 0f));
    let _e171 = (*c_2);
    cutoff = (_e171 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e173 = (*c_2);
    lo = (_e173 / vec3(12.92f));
    let _e176 = (*c_2);
    hi = pow(((_e176 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e181 = hi;
    let _e182 = lo;
    let _e183 = cutoff;
    return mix(_e181, _e182, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e183));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;

    let _e171 = (*role);
    let _e173 = (*role);
    let _e178 = unnamed.packed_indices[(_e171 / 4u)][(_e173 % 4u)];
    let _e181 = (*role);
    let _e183 = (*role);
    let _e188 = unnamed.packed_indices[(_e181 / 4u)][(_e183 % 4u)];
    let _e193 = (*uv);
    let _e194 = textureSample(wired_bindless_images[(_e178 & 4095u)], wired_bindless_samplers[((_e188 >> bitcast<u32>(12i)) & 255u)], _e193);
    c_3 = _e194;
    let _e195 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e195))) == 0i) {
        let _e200 = c_3;
        param_55 = _e200.xyz;
        let _e202 = sRGBToLinear_u0028_vf3_u003b((&param_55));
        c_3[0u] = _e202.x;
        c_3[1u] = _e202.y;
        c_3[2u] = _e202.z;
    }
    let _e209 = (*slot);
    if (lightmap_slot == (_e209 + 1i)) {
        let _e212 = c_3;
        param_56 = _e212.xyz;
        let _e214 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_56));
        c_3[0u] = _e214.x;
        c_3[1u] = _e214.y;
        c_3[2u] = _e214.z;
    }
    let _e221 = c_3;
    return _e221;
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
    var phi_1321_: bool;

    let _e233 = (*lower);
    lo_1 = _e233.xyz;
    let _e235 = (*upper);
    hi_1 = _e235.xyz;
    let _e237 = (*ray);
    let _e240 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e237)) / max(abs(_e240), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e244 = lo_1;
    let _e245 = (*eye);
    let _e247 = inv;
    a_1 = ((_e244 - _e245) * _e247);
    let _e249 = hi_1;
    let _e250 = (*eye);
    let _e252 = inv;
    b_1 = ((_e249 - _e250) * _e252);
    let _e254 = a_1;
    let _e255 = b_1;
    nearT = min(_e254, _e255);
    let _e257 = a_1;
    let _e258 = b_1;
    farT = max(_e257, _e258);
    let _e261 = nearT[0u];
    let _e263 = nearT[1u];
    let _e265 = nearT[2u];
    enter = max(0f, max(_e261, max(_e263, _e265)));
    let _e270 = farT[0u];
    let _e272 = farT[1u];
    let _e274 = farT[2u];
    leave = min(1f, min(_e270, min(_e272, _e274)));
    let _e278 = leave;
    let _e279 = enter;
    if (_e278 <= _e279) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e282 = (*lower)[3u];
    let _e284 = scale;
    p_1 = floor((vec4(_e282) / _e284));
    let _e288 = (*upper)[3u];
    let _e290 = scale;
    q_2 = floor((vec4(_e288) / _e290));
    let _e293 = p_1;
    let _e294 = p_1;
    p_1 = ((_e293 - (floor((_e294 / vec4(64f))) * 64f)) / vec4(63f));
    let _e302 = q_2;
    let _e303 = q_2;
    q_2 = ((_e302 - (floor((_e303 / vec4(64f))) * 64f)) / vec4(63f));
    let _e311 = hi_1;
    let _e312 = lo_1;
    extent = ((_e311 - _e312) + vec3<f32>(0f, 0f, 128f));
    let _e315 = lo_1;
    let _e316 = p_1;
    let _e318 = extent;
    lightA = (_e315 + (_e316.xyz * _e318));
    let _e321 = lo_1;
    let _e322 = q_2;
    let _e324 = extent;
    lightB = (_e321 + (_e322.xyz * _e324));
    let _e328 = hi_1[2u];
    let _e330 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e328 - _e330) * 0.4f)));
    let _e335 = (*ray);
    distanceToSurface = max(length(_e335), 0.0001f);
    let _e338 = (*ray);
    let _e339 = distanceToSurface;
    direction = (_e338 / vec3(_e339));
    let _e342 = leave;
    let _e343 = enter;
    strideT = ((_e342 - _e343) * 0.25f);
    let _e346 = distanceToSurface;
    let _e347 = strideT;
    let _e349 = (*extinction);
    stepStops = ((_e346 * _e347) * _e349);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e351 = lo_1;
    let _e352 = (*lamp);
    let _e355 = (*lamp)[3u];
    gridLo = max(_e351, (_e352.xyz - vec3(_e355)));
    let _e359 = hi_1;
    let _e360 = (*lamp);
    let _e363 = (*lamp)[3u];
    gridHi = min(_e359, (_e360.xyz + vec3(_e363)));
    let _e367 = gridHi;
    let _e368 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e367 - _e368), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e372 = i;
        if (_e372 < 4i) {
            let _e374 = (*eye);
            let _e375 = (*ray);
            let _e376 = enter;
            let _e377 = i;
            let _e380 = strideT;
            pos = (_e374 + (_e375 * (_e376 + ((f32(_e377) + 0.5f) * _e380))));
            let _e386 = hi_1[2u];
            let _e388 = pos[2u];
            height = max((_e386 - _e388), 0f);
            let _e391 = pos;
            fold = sin(dot(_e391, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e394 = fold;
            let _e395 = pos;
            let _e397 = fold;
            strata = (_e394 * sin((dot(_e395, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e397)));
            let _e401 = height;
            let _e402 = strata;
            layer = max(0f, (_e401 * (1f + (0.32f * _e402))));
            let _e407 = edge_1;
            let _e408 = layer;
            let _e410 = height;
            let _e416 = strata;
            density = ((smoothstep(0f, _e407, _e408) * (0.78f + (0.42f * min((_e410 / 64f), 1f)))) * (1f + (0.22f * _e416)));
            let _e420 = transmission;
            let _e421 = stepStops;
            let _e423 = density;
            nextT = (_e420 * exp2((-(_e421) * _e423)));
            let _e427 = lightA;
            let _e428 = pos;
            da = (_e427 - _e428);
            let _e430 = lightB;
            let _e431 = pos;
            db = (_e430 - _e431);
            let _e433 = da;
            let _e434 = da;
            fallA = (16384f / (16384f + dot(_e433, _e434)));
            let _e438 = db;
            let _e439 = db;
            fallB = (16384f / (16384f + dot(_e438, _e439)));
            let _e444 = p_1[3u];
            let _e445 = fallA;
            let _e447 = direction;
            let _e448 = da;
            let _e451 = fallA;
            let _e458 = q_2[3u];
            let _e459 = fallB;
            let _e461 = direction;
            let _e462 = db;
            let _e465 = fallB;
            direct = (((_e444 * _e445) * (1f + (((0.65f * dot(_e447, _e448)) * sqrt(_e451)) / 128f))) + ((_e458 * _e459) * (1f + (((0.65f * dot(_e461, _e462)) * sqrt(_e465)) / 128f))));
            let _e473 = p_1[3u];
            let _e475 = q_2[3u];
            let _e479 = direct;
            source = ((1f - (0.12f * max(_e473, _e475))) + (1.1f * _e479));
            let _e482 = transmission;
            let _e483 = nextT;
            let _e485 = source;
            let _e487 = scatter;
            scatter = (_e487 + ((_e482 - _e483) * _e485));
            let _e489 = (*lamp);
            let _e491 = pos;
            toLamp = (_e489.xyz - _e491);
            let _e493 = toLamp;
            let _e494 = toLamp;
            d2_ = dot(_e493, _e494);
            let _e497 = (*lamp)[3u];
            let _e498 = (_e497 > 0f);
            phi_1321_ = _e498;
            if _e498 {
                let _e499 = d2_;
                let _e501 = (*lamp)[3u];
                let _e503 = (*lamp)[3u];
                phi_1321_ = (_e499 < (_e501 * _e503));
            }
            let _e507 = phi_1321_;
            if _e507 {
                let _e508 = pos;
                let _e509 = gridLo;
                let _e511 = gridScale;
                uv_1 = clamp((((_e508 - _e509) * _e511) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e515 = uv_1;
                cell = min(floor(_e515), vec3<f32>(6f, 6f, 1f));
                let _e518 = uv_1;
                let _e519 = cell;
                w = (_e518 - _e519);
                let _e522 = cell[0u];
                x_1 = i32(_e522);
                let _e524 = x_1;
                if (_e524 < 4i) {
                    let _e526 = x_1;
                    let _e529 = (*maskA)[(_e526 & 3i)];
                    local = _e529;
                } else {
                    let _e530 = x_1;
                    let _e533 = (*maskB)[(_e530 & 3i)];
                    local = _e533;
                }
                let _e534 = local;
                a0_ = _e534;
                let _e535 = x_1;
                if (_e535 < 3i) {
                    let _e537 = x_1;
                    let _e541 = (*maskA)[((_e537 + 1i) & 3i)];
                    local_1 = _e541;
                } else {
                    let _e542 = x_1;
                    let _e546 = (*maskB)[((_e542 + 1i) & 3i)];
                    local_1 = _e546;
                }
                let _e547 = local_1;
                a1_ = _e547;
                let _e548 = a0_;
                let _e549 = a1_;
                let _e550 = a0_;
                let _e551 = a1_;
                let _e554 = cell[1u];
                let _e557 = cell[2u];
                packedBits = ((vec4<f32>(_e548, _e549, _e550, _e551) * exp2((-(_e554) - (8f * _e557)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e563 = packedBits;
                bits = floor(_e563);
                let _e565 = bits;
                shifted = floor((_e565 * 0.5f));
                let _e568 = bits;
                let _e569 = shifted;
                let _e572 = shifted;
                let _e573 = shifted;
                let _e579 = w[1u];
                vis = mix((_e568 - (_e569 * 2f)), (_e572 - (floor((_e573 * 0.5f)) * 2f)), vec4(_e579));
                let _e582 = vis;
                let _e584 = vis;
                let _e587 = w[0u];
                slices = mix(_e582.xz, _e584.yw, vec2(_e587));
                let _e591 = slices[0u];
                let _e593 = slices[1u];
                let _e595 = w[2u];
                visibility = mix(_e591, _e593, _e595);
                let _e597 = d2_;
                let _e599 = (*lamp)[3u];
                let _e601 = (*lamp)[3u];
                radial = (1f - (_e597 / (_e599 * _e601)));
                let _e605 = direction;
                let _e606 = toLamp;
                let _e608 = d2_;
                mu = (dot(_e605, _e606) / sqrt((_e608 + 64f)));
                let _e612 = mu;
                denom = (1.2025f - (0.9f * _e612));
                let _e615 = denom;
                let _e616 = denom;
                phase = (0.7975f / (_e615 * sqrt(_e616)));
                let _e620 = transmission;
                let _e621 = nextT;
                let _e623 = visibility;
                let _e625 = radial;
                let _e627 = radial;
                let _e629 = phase;
                let _e631 = shaft;
                shaft = (_e631 + (((((_e620 - _e621) * _e623) * _e625) * _e627) * _e629));
            }
            let _e633 = nextT;
            transmission = _e633;
            continue;
        } else {
            break;
        }
        continuing {
            let _e634 = i;
            i = (_e634 + 1i);
        }
    }
    let _e636 = transmission;
    let _e637 = scatter;
    let _e638 = shaft;
    return vec3<f32>(_e636, _e637, _e638);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_57: vec3<f32>;
    var param_58: vec3<f32>;
    var param_59: vec4<f32>;
    var param_60: vec4<f32>;
    var param_61: f32;
    var param_62: vec4<f32>;
    var param_63: vec4<f32>;
    var param_64: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_65: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_66: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_67: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_68: u32;
    var param_69: vec2<f32>;
    var param_70: i32;
    var sampledColor1_: vec4<f32>;
    var param_71: u32;
    var param_72: vec2<f32>;
    var param_73: i32;
    var sampledColor2_: vec4<f32>;
    var param_74: u32;
    var param_75: vec2<f32>;
    var param_76: i32;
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
    var param_77: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_78: f32;
    var param_79: vec4<f32>;
    var phi_1892_: bool;

    let _e219 = unnamed.fogEyeT[3u];
    if (_e219 > 0f) {
        let _e221 = fog_tex_coord_1;
        let _e223 = unnamed.fogEyeT;
        let _e227 = unnamed.fogEyeT;
        param_57 = _e227.xyz;
        param_58 = (_e221 - _e223.xyz);
        let _e230 = unnamed.fogDistanceVector;
        param_59 = _e230;
        let _e232 = unnamed.fogDepthVector;
        param_60 = _e232;
        let _e235 = unnamed.fogEyeT[3u];
        param_61 = _e235;
        let _e237 = unnamed.fogLamp;
        param_62 = _e237;
        let _e239 = unnamed.fogMaskA;
        param_63 = _e239;
        let _e241 = unnamed.fogMaskB;
        param_64 = _e241;
        let _e242 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_57), (&param_58), (&param_59), (&param_60), (&param_61), (&param_62), (&param_63), (&param_64));
        transfer = _e242;
        let _e244 = transfer[0u];
        opacity = (1f - _e244);
        let _e247 = unnamed.fogColor;
        let _e250 = transfer[1u];
        let _e253 = unnamed.fogRgb;
        let _e256 = transfer[2u];
        let _e259 = opacity;
        let _e262 = (((_e247.xyz * _e250) + (_e253.xyz * _e256)) / vec3(max(_e259, 0.000001f)));
        let _e263 = opacity;
        let _e266 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e262.x, _e262.y, _e262.z, (_e263 * _e266));
    } else {
        let _e275 = unnamed.packed_indices[0i][3u];
        let _e281 = unnamed.packed_indices[0i][3u];
        let _e286 = fog_tex_coord_1;
        let _e288 = textureSample(wired_bindless_images[(_e275 & 4095u)], wired_bindless_samplers[((_e281 >> bitcast<u32>(12i)) & 255u)], _e286.xy);
        let _e290 = unnamed.fogColor;
        fog = (_e288 * _e290);
    }
    let _e292 = frag_color0In_1;
    param_65 = _e292.xyz;
    let _e294 = sRGBToLinear_u0028_vf3_u003b((&param_65));
    let _e296 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e294.x, _e294.y, _e294.z, _e296);
    let _e301 = frag_color1In_1;
    param_66 = _e301.xyz;
    let _e303 = sRGBToLinear_u0028_vf3_u003b((&param_66));
    let _e305 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e303.x, _e303.y, _e303.z, _e305);
    let _e310 = frag_color2In_1;
    param_67 = _e310.xyz;
    let _e312 = sRGBToLinear_u0028_vf3_u003b((&param_67));
    let _e314 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e312.x, _e312.y, _e312.z, _e314);
    param_68 = 0u;
    let _e319 = frag_tex_coord0_1;
    param_69 = _e319;
    param_70 = 0i;
    let _e320 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_68), (&param_69), (&param_70));
    sampledColor0_ = _e320;
    param_71 = 1u;
    let _e321 = frag_tex_coord1_1;
    param_72 = _e321;
    param_73 = 1i;
    let _e322 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_71), (&param_72), (&param_73));
    sampledColor1_ = _e322;
    param_74 = 2u;
    let _e323 = frag_tex_coord2_1;
    param_75 = _e323;
    param_76 = 2i;
    let _e324 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_74), (&param_75), (&param_76));
    sampledColor2_ = _e324;
    let _e325 = sampledColor0_;
    let _e326 = frag_color0_;
    color0_ = (_e325 * _e326);
    if override_type_3_5 {
        let _e328 = sampledColor1_;
        let _e329 = frag_color1_;
        color1_ = (_e328 * _e329);
        let _e331 = sampledColor2_;
        let _e332 = frag_color2_;
        color2_ = (_e331 * _e332);
        let _e334 = color0_;
        let _e336 = color1_;
        let _e339 = color2_;
        let _e341 = ((_e334.xyz + _e336.xyz) + _e339.xyz);
        let _e343 = color0_[3u];
        let _e345 = color1_[3u];
        let _e348 = color2_[3u];
        base = vec4<f32>(_e341.x, _e341.y, _e341.z, ((_e343 * _e345) * _e348));
    } else {
        if override_type_3_6 {
            let _e354 = sampledColor1_;
            let _e355 = frag_color1_;
            color1_1 = (_e354 * _e355);
            let _e357 = sampledColor2_;
            let _e358 = frag_color2_;
            color2_1 = (_e357 * _e358);
            let _e361 = color0_[3u];
            let _e362 = color0_;
            color0_ = (_e362 * _e361);
            let _e365 = color1_1[3u];
            let _e366 = color1_1;
            color1_1 = (_e366 * _e365);
            let _e369 = color2_1[3u];
            let _e370 = color2_1;
            color2_1 = (_e370 * _e369);
            let _e372 = color0_;
            let _e374 = color1_1;
            let _e377 = color2_1;
            let _e379 = ((_e372.xyz + _e374.xyz) + _e377.xyz);
            let _e381 = color0_[3u];
            let _e383 = color1_1[3u];
            let _e386 = color2_1[3u];
            base = vec4<f32>(_e379.x, _e379.y, _e379.z, ((_e381 * _e383) * _e386));
        } else {
            if override_type_3_7 {
                let _e392 = sampledColor1_;
                let _e393 = frag_color1_;
                color1_2 = (_e392 * _e393);
                let _e395 = sampledColor2_;
                let _e396 = frag_color2_;
                color2_2 = (_e395 * _e396);
                let _e399 = color0_[3u];
                let _e401 = color0_;
                color0_ = (_e401 * (1f - _e399));
                let _e404 = color1_2[3u];
                let _e406 = color1_2;
                color1_2 = (_e406 * (1f - _e404));
                let _e409 = color2_2[3u];
                let _e411 = color2_2;
                color2_2 = (_e411 * (1f - _e409));
                let _e413 = color0_;
                let _e415 = color1_2;
                let _e418 = color2_2;
                let _e420 = ((_e413.xyz + _e415.xyz) + _e418.xyz);
                let _e422 = color0_[3u];
                let _e424 = color1_2[3u];
                let _e427 = color2_2[3u];
                base = vec4<f32>(_e420.x, _e420.y, _e420.z, ((_e422 * _e424) * _e427));
            } else {
                if override_type_3_8 {
                    let _e433 = sampledColor1_;
                    let _e434 = frag_color1_;
                    color1_3 = (_e433 * _e434);
                    let _e436 = sampledColor2_;
                    let _e437 = frag_color2_;
                    color2_3 = (_e436 * _e437);
                    let _e439 = color0_;
                    let _e440 = color1_3;
                    let _e442 = color1_3[3u];
                    let _e445 = color2_3;
                    let _e447 = color2_3[3u];
                    base = mix(mix(_e439, _e440, vec4(_e442)), _e445, vec4(_e447));
                } else {
                    if override_type_3_9 {
                        let _e450 = sampledColor1_;
                        let _e451 = frag_color1_;
                        color1_4 = (_e450 * _e451);
                        let _e453 = sampledColor2_;
                        let _e454 = frag_color2_;
                        color2_4 = (_e453 * _e454);
                        let _e456 = color2_4;
                        let _e457 = color1_4;
                        let _e458 = color0_;
                        let _e460 = color1_4[3u];
                        let _e464 = color2_4[3u];
                        base = mix(_e456, mix(_e457, _e458, vec4(_e460)), vec4(_e464));
                    } else {
                        if override_type_3_10 {
                            let _e467 = sampledColor1_;
                            let _e468 = frag_color1_;
                            color1_5 = (_e467 * _e468);
                            let _e470 = sampledColor2_;
                            let _e471 = frag_color2_;
                            color2_5 = (_e470 * _e471);
                            let _e473 = color2_5;
                            let _e475 = color2_5[3u];
                            let _e478 = color1_5;
                            let _e480 = color1_5[3u];
                            let _e484 = color0_;
                            base = (((_e473 + vec4(_e475)) * (_e478 + vec4(_e480))) * _e484);
                        } else {
                            let _e486 = sampledColor1_;
                            let _e487 = frag_color1_;
                            color1_6 = (_e486 * _e487);
                            let _e489 = sampledColor2_;
                            let _e490 = frag_color2_;
                            color2_6 = (_e489 * _e490);
                            let _e492 = color0_;
                            let _e494 = color1_6;
                            let _e497 = color2_6;
                            let _e499 = ((_e492.xyz * _e494.xyz) * _e497.xyz);
                            base[0u] = _e499.x;
                            base[1u] = _e499.y;
                            base[2u] = _e499.z;
                            let _e507 = color0_[3u];
                            let _e509 = color1_6[3u];
                            let _e512 = color2_6[3u];
                            base[3u] = ((_e507 * _e509) * _e512);
                        }
                    }
                }
            }
        }
    }
    let _e515 = base;
    param_77 = _e515.xyz;
    let _e517 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_77));
    base[0u] = _e517.x;
    base[1u] = _e517.y;
    base[2u] = _e517.z;
    phi_1892_ = override_type_3_11;
    if override_type_3_11 {
        let _e525 = unnamed.worldLightParams;
        phi_1892_ = any((_e525.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e530 = phi_1892_;
    if _e530 {
        let _e533 = unnamed.worldLightParams[1u];
        wetness = clamp(_e533, 0f, 1f);
        let _e537 = unnamed.worldLightParams[2u];
        frost = clamp(_e537, 0f, 1f);
        let _e539 = base;
        luminance = dot(_e539.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e542 = wetness;
        let _e544 = base;
        let _e546 = (_e544.xyz * mix(1f, 0.82f, _e542));
        base[0u] = _e546.x;
        base[1u] = _e546.y;
        base[2u] = _e546.z;
        let _e553 = base;
        let _e555 = luminance;
        let _e557 = luminance;
        let _e559 = luminance;
        let _e561 = frost;
        let _e564 = mix(_e553.xyz, vec3<f32>((_e555 * 0.88f), (_e557 * 0.94f), _e559), vec3((_e561 * 0.55f)));
        base[0u] = _e564.x;
        base[1u] = _e564.y;
        base[2u] = _e564.z;
    }
    let _e573 = unnamed.materialFactors[0u];
    if (_e573 >= 0f) {
        let _e576 = unnamed.materialBaseColor;
        let _e577 = base;
        base = (_e577 * _e576);
    }
    let _e579 = color0_;
    let _e582 = unnamed.emissionRadiance;
    let _e585 = base;
    let _e587 = (_e585.xyz + (_e579.xyz * _e582.xyz));
    base[0u] = _e587.x;
    base[1u] = _e587.y;
    base[2u] = _e587.z;
    let _e594 = wired_advanced_fog_enabled_u0028_();
    if _e594 {
        let _e595 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e595;
        if override_type_3_12 {
            let _e596 = fogAmount;
            let _e598 = base;
            let _e600 = (_e598.xyz * (1f - _e596));
            base[0u] = _e600.x;
            base[1u] = _e600.y;
            base[2u] = _e600.z;
        } else {
            if override_type_3_13 {
                let _e607 = fogAmount;
                let _e609 = base;
                base = (_e609 * (1f - _e607));
            } else {
                if override_type_3_14 {
                    let _e611 = fogAmount;
                    let _e614 = base[3u];
                    base[3u] = (_e614 * (1f - _e611));
                } else {
                    let _e617 = base;
                    let _e620 = unnamed.advancedFogColorDensity;
                    let _e622 = fogAmount;
                    let _e624 = mix(_e617.xyz, _e620.xyz, vec3(_e622));
                    base[0u] = _e624.x;
                    base[1u] = _e624.y;
                    base[2u] = _e624.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e631 = base;
            let _e634 = fog[3u];
            let _e636 = (_e631.xyz * (1f - _e634));
            base[0u] = _e636.x;
            base[1u] = _e636.y;
            base[2u] = _e636.z;
        } else {
            if override_type_3_16 {
                let _e643 = base;
                let _e645 = fog[3u];
                base = (_e643 * (1f - _e645));
            } else {
                if override_type_3_17 {
                    let _e649 = base[3u];
                    let _e651 = fog[3u];
                    base[3u] = (_e649 * (1f - _e651));
                } else {
                    let _e655 = base;
                    let _e656 = fog;
                    let _e658 = fog[3u];
                    base = mix(_e655, _e656, vec4(_e658));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e662 = base[3u];
        if (_e662 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e664 = base;
            let _e666 = base;
            if (dot(_e664.xyz, _e666.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e670 = base;
    out_color = _e670;
    param_78 = 1f;
    let _e671 = base;
    param_79 = _e671;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_78), (&param_79));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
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
