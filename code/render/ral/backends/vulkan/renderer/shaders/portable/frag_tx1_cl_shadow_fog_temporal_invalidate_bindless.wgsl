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
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (override_type_6_2 || override_type_6_3);
override override_type_6_5: bool = (tex_mode == 3i);
override override_type_6_6: bool = (tex_mode == 4i);
override override_type_6_7: bool = (tex_mode == 5i);
override override_type_6_8: bool = (tex_mode == 6i);
override override_type_6_9: bool = (tex_mode == 7i);
override override_type_6_10: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_11: bool = (acff == 1i);
override override_type_6_12: bool = (acff == 2i);
override override_type_6_13: bool = (acff == 3i);
override override_type_6_14: bool = (acff == 1i);
override override_type_6_15: bool = (acff == 2i);
override override_type_6_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_17: bool = (discard_mode == 1i);
override override_type_6_18: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e161 = (*sceneColor)[0u];
    let _e163 = (*sceneColor)[1u];
    let _e165 = (*sceneColor)[2u];
    let _e170 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e161, max(_e163, _e165)), 0f, 1f), 0f, 0f, clamp(_e170, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e161 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e161 + 0.5f));
    let _e166 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e168 = fogType;
    let _e171 = fogType;
    return (((_e166 > 0.5f) && (_e168 >= 1i)) && (_e171 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e161 = wired_advanced_fog_enabled_u0028_();
    if !(_e161) {
        return 0f;
    }
    let _e164 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e164, 0.000001f));
    let _e169 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e169 + 0.5f));
    let _e172 = fogType_1;
    if (_e172 == 1i) {
        let _e176 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e176 <= 0f) {
            return 0f;
        }
        let _e178 = viewDepth;
        let _e181 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e178 / _e181), 0f, 1f);
    }
    let _e186 = unnamed.advancedFogColorDensity[3u];
    let _e188 = viewDepth;
    opticalDepth = (max(_e186, 0f) * _e188);
    let _e190 = fogType_1;
    if (_e190 == 2i) {
        let _e192 = opticalDepth;
        return clamp((1f - exp(-(_e192))), 0f, 1f);
    }
    let _e197 = opticalDepth;
    let _e198 = opticalDepth;
    return clamp((1f - exp(-((_e197 * _e198)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e165 = (*worldDepth);
    let _e166 = (*receiver);
    let _e167 = (*bias);
    world = select(1f, 0.88f, (_e165 < (_e166 - _e167)));
    let _e171 = world;
    let _e172 = (*shell);
    let _e173 = world;
    filtered = (_e171 + ((_e172 - _e173) * 0.35f));
    let _e177 = (*opaque);
    let _e178 = filtered;
    let _e180 = (*opaque);
    let _e181 = filtered;
    return select(_e181, _e180, (_e177 < _e178));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_392_: bool;

    let _e165 = (*receiver_1);
    let _e166 = (*bias_1);
    z = (_e165 - _e166);
    let _e168 = (*worldDepth_1);
    let _e169 = z;
    world_1 = select(1f, 0.88f, (_e168 < _e169));
    let _e172 = (*modelDepth);
    let _e173 = z;
    let _e174 = (_e172 >= _e173);
    phi_392_ = _e174;
    if !(_e174) {
        let _e176 = (*worldDepth_1);
        let _e177 = (*modelDepth);
        let _e179 = (*worldDepth_1);
        let _e180 = z;
        phi_392_ = ((_e176 > _e177) && (_e179 < _e180));
    }
    let _e184 = phi_392_;
    if _e184 {
        let _e185 = world_1;
        return _e185;
    }
    let _e186 = (*receiver_1);
    let _e187 = (*modelDepth);
    gap = ((_e186 - _e187) * 8192f);
    let _e190 = world_1;
    let _e191 = gap;
    return (_e190 * (0.48f + (0.52f * smoothstep(80f, 112f, _e191))));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_2: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var a: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var b: f32;
    var param_4: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var c: f32;
    var param_8: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: f32;
    var d: f32;
    var param_12: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: f32;
    var row0_: f32;
    var row1_: f32;
    var mean: f32;
    var sq0_: f32;
    var sq1_: f32;
    var variance: f32;

    let _e194 = (*receiver_2);
    let _e195 = (*bias_2);
    z_1 = (_e194 - _e195);
    let _e197 = (*d00_);
    let _e198 = z_1;
    let _e200 = (*d10_);
    let _e201 = z_1;
    let _e204 = (*d01_);
    let _e205 = z_1;
    let _e208 = (*d11_);
    let _e209 = z_1;
    if ((((_e197 >= _e198) && (_e200 >= _e201)) && (_e204 >= _e205)) && (_e208 >= _e209)) {
        let _e212 = (*worldDepth_2);
        let _e213 = z_1;
        return select(1f, 0.88f, (_e212 < _e213));
    }
    let _e216 = (*worldDepth_2);
    param = _e216;
    let _e217 = (*d00_);
    param_1 = _e217;
    let _e218 = (*receiver_2);
    param_2 = _e218;
    let _e219 = (*bias_2);
    param_3 = _e219;
    let _e220 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e220;
    let _e221 = (*worldDepth_2);
    param_4 = _e221;
    let _e222 = (*d10_);
    param_5 = _e222;
    let _e223 = (*receiver_2);
    param_6 = _e223;
    let _e224 = (*bias_2);
    param_7 = _e224;
    let _e225 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e225;
    let _e226 = (*worldDepth_2);
    param_8 = _e226;
    let _e227 = (*d01_);
    param_9 = _e227;
    let _e228 = (*receiver_2);
    param_10 = _e228;
    let _e229 = (*bias_2);
    param_11 = _e229;
    let _e230 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e230;
    let _e231 = (*worldDepth_2);
    param_12 = _e231;
    let _e232 = (*d11_);
    param_13 = _e232;
    let _e233 = (*receiver_2);
    param_14 = _e233;
    let _e234 = (*bias_2);
    param_15 = _e234;
    let _e235 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e235;
    let _e236 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e236);
    let _e238 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e238);
    let _e240 = a;
    let _e241 = b;
    let _e242 = a;
    let _e244 = (*x);
    row0_ = (_e240 + ((_e241 - _e242) * _e244));
    let _e247 = c;
    let _e248 = d;
    let _e249 = c;
    let _e251 = (*x);
    row1_ = (_e247 + ((_e248 - _e249) * _e251));
    let _e254 = row0_;
    let _e255 = row1_;
    let _e256 = row0_;
    let _e258 = (*y);
    mean = (_e254 + ((_e255 - _e256) * _e258));
    let _e261 = a;
    let _e262 = a;
    let _e264 = b;
    let _e265 = b;
    let _e267 = a;
    let _e268 = a;
    let _e271 = (*x);
    sq0_ = ((_e261 * _e262) + (((_e264 * _e265) - (_e267 * _e268)) * _e271));
    let _e274 = c;
    let _e275 = c;
    let _e277 = d;
    let _e278 = d;
    let _e280 = c;
    let _e281 = c;
    let _e284 = (*x);
    sq1_ = ((_e274 * _e275) + (((_e277 * _e278) - (_e280 * _e281)) * _e284));
    let _e287 = sq0_;
    let _e288 = sq1_;
    let _e289 = sq0_;
    let _e291 = (*y);
    let _e294 = mean;
    let _e295 = mean;
    variance = ((_e287 + ((_e288 - _e289) * _e291)) - (_e294 * _e295));
    let _e298 = mean;
    let _e299 = variance;
    return (_e298 - (1.75f * _e299));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world_2: ptr<function, f32>, z_2: ptr<function, f32>, bias_3: ptr<function, f32>) -> f32 {
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

    let _e172 = (*q);
    let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
    let _e179 = (*q);
    let _e180 = (_e179 + vec3<i32>(1i, 0i, 0i));
    let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
    let _e187 = (*q);
    let _e188 = (_e187 + vec3<i32>(0i, 1i, 0i));
    let _e194 = textureLoad(shadowMap, vec2<i32>(_e188.x, _e188.y), i32(_e188.z), 0i);
    let _e195 = (*q);
    let _e196 = (_e195 + vec3<i32>(1i, 1i, 0i));
    let _e202 = textureLoad(shadowMap, vec2<i32>(_e196.x, _e196.y), i32(_e196.z), 0i);
    let _e203 = (*world_2);
    param_16 = _e203;
    param_17 = _e178.x;
    param_18 = _e186.x;
    param_19 = _e194.x;
    param_20 = _e202.x;
    let _e209 = (*f)[0u];
    param_21 = _e209;
    let _e211 = (*f)[1u];
    param_22 = _e211;
    let _e212 = (*z_2);
    param_23 = _e212;
    let _e213 = (*bias_3);
    param_24 = _e213;
    let _e214 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e214;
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
    var param_25: vec3<i32>;
    var param_26: vec2<f32>;
    var param_27: f32;
    var param_28: f32;
    var param_29: f32;
    var shell_1: f32;
    var param_30: vec3<i32>;
    var param_31: vec2<f32>;
    var param_32: f32;
    var param_33: f32;
    var param_34: f32;
    var param_35: f32;
    var param_36: f32;
    var param_37: f32;
    var param_38: f32;
    var param_39: f32;
    var phi_666_: bool;
    var phi_673_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e186 = c_1;
        if (_e186 < 3i) {
            let _e188 = c_1;
            let _e191 = unnamed.cascadeMVP[_e188];
            let _e192 = (*worldPos);
            p = (_e191 * vec4<f32>(_e192.x, _e192.y, _e192.z, 1f)).xyz;
            let _e200 = p[0u];
            let _e203 = p[1u];
            let _e206 = (max(abs(_e200), abs(_e203)) >= 0.99f);
            phi_666_ = _e206;
            if !(_e206) {
                let _e209 = p[2u];
                phi_666_ = (_e209 <= 0f);
            }
            let _e212 = phi_666_;
            phi_673_ = _e212;
            if !(_e212) {
                let _e215 = p[2u];
                phi_673_ = (_e215 >= 1f);
            }
            let _e218 = phi_673_;
            if _e218 {
                continue;
            }
            let _e219 = c_1;
            (*outCascade) = _e219;
            let _e220 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e220).y;
            let _e223 = p;
            let _e227 = edge;
            texel = ((_e223.xy + vec2(1f)) * (0.5f * f32(_e227)));
            let _e231 = texel;
            let _e232 = vec2<i32>(_e231);
            let _e233 = c_1;
            let _e236 = vec3<i32>(_e232.x, _e232.y, _e233);
            let _e242 = textureLoad(shadowMap, vec2<i32>(_e236.x, _e236.y), i32(_e236.z), 0i);
            world_3 = _e242.x;
            let _e244 = texel;
            let _e247 = vec2<i32>((_e244 - vec2(0.5f)));
            let _e248 = c_1;
            let _e252 = edge;
            q_1 = (vec3<i32>(_e247.x, _e247.y, _e248) + vec3<i32>(_e252, 0i, 0i));
            let _e255 = texel;
            f_1 = fract((_e255 - vec2(0.5f)));
            let _e259 = c_1;
            let _e260 = c_1;
            bias_4 = ((1.5f + (f32((_e259 * _e260)) * 2f)) / 8192f);
            let _e266 = q_1;
            param_25 = _e266;
            let _e267 = f_1;
            param_26 = _e267;
            let _e268 = world_3;
            param_27 = _e268;
            let _e270 = p[2u];
            param_28 = _e270;
            let _e271 = bias_4;
            param_29 = _e271;
            let _e272 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e272;
            let _e275 = unnamed.cascadeSplits[3u];
            if (_e275 <= 0f) {
                let _e277 = opaque_1;
                return _e277;
            }
            let _e278 = q_1;
            let _e279 = edge;
            param_30 = (_e278 + vec3<i32>(_e279, 0i, 0i));
            let _e282 = f_1;
            param_31 = _e282;
            let _e283 = world_3;
            param_32 = _e283;
            let _e285 = p[2u];
            param_33 = _e285;
            let _e286 = bias_4;
            param_34 = _e286;
            let _e287 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e287;
            let _e288 = opaque_1;
            param_35 = _e288;
            let _e289 = shell_1;
            param_36 = _e289;
            let _e290 = world_3;
            param_37 = _e290;
            let _e292 = p[2u];
            param_38 = _e292;
            let _e293 = bias_4;
            param_39 = _e293;
            let _e294 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e294;
        } else {
            break;
        }
        continuing {
            let _e295 = c_1;
            c_1 = (_e295 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e164 = (*rgb);
    let _e165 = shadowData_1;
    param_40 = _e165.xyz;
    let _e168 = shadowData_1[3u];
    param_41 = _e168;
    let _e169 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e170 = param_42;
    ignoredCascade = _e170;
    return (_e164 * _e169);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e159 = (*staticLighting);
    return (_e159 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e164 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e164) {
        let _e166 = (*rgb_1);
        return _e166;
    }
    if override_type_6_ {
        let _e167 = (*rgb_1);
        param_44 = _e167;
        let _e168 = frag_tex_coord0_1;
        param_45 = _e168;
        let _e169 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e169;
    }
    if override_type_6_1 {
        let _e170 = (*rgb_1);
        param_46 = _e170;
        let _e171 = frag_tex_coord1_1;
        param_47 = _e171;
        let _e172 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e172;
    }
    let _e173 = (*rgb_1);
    return _e173;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e161 = (*rgb_2);
    let _e164 = unnamed.worldLightParams[0u];
    boosted = (_e161 * _e164);
    let _e167 = boosted[0u];
    let _e169 = boosted[1u];
    let _e171 = boosted[2u];
    peak = max(_e167, max(_e169, _e171));
    let _e174 = peak;
    if (_e174 > 1f) {
        let _e176 = peak;
        let _e177 = boosted;
        boosted = (_e177 / vec3(_e176));
    }
    let _e180 = boosted;
    return _e180;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e162 = (*c_2);
    (*c_2) = max(_e162, vec3<f32>(0f, 0f, 0f));
    let _e164 = (*c_2);
    cutoff = (_e164 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e166 = (*c_2);
    lo = (_e166 / vec3(12.92f));
    let _e169 = (*c_2);
    hi = pow(((_e169 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e174 = hi;
    let _e175 = lo;
    let _e176 = cutoff;
    return mix(_e174, _e175, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e176));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e164 = (*role);
    let _e166 = (*role);
    let _e171 = unnamed.packed_indices[(_e164 / 4u)][(_e166 % 4u)];
    let _e174 = (*role);
    let _e176 = (*role);
    let _e181 = unnamed.packed_indices[(_e174 / 4u)][(_e176 % 4u)];
    let _e186 = (*uv);
    let _e187 = textureSample(wired_bindless_images[(_e171 & 4095u)], wired_bindless_samplers[((_e181 >> bitcast<u32>(12i)) & 255u)], _e186);
    c_3 = _e187;
    let _e188 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e188))) == 0i) {
        let _e193 = c_3;
        param_48 = _e193.xyz;
        let _e195 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e195.x;
        c_3[1u] = _e195.y;
        c_3[2u] = _e195.z;
    }
    let _e202 = (*slot);
    if (lightmap_slot == (_e202 + 1i)) {
        let _e205 = c_3;
        param_49 = _e205.xyz;
        let _e207 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e207.x;
        c_3[1u] = _e207.y;
        c_3[2u] = _e207.z;
    }
    let _e214 = c_3;
    return _e214;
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
    var phi_1193_: bool;

    let _e226 = (*lower);
    lo_1 = _e226.xyz;
    let _e228 = (*upper);
    hi_1 = _e228.xyz;
    let _e230 = (*ray);
    let _e233 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e230)) / max(abs(_e233), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e237 = lo_1;
    let _e238 = (*eye);
    let _e240 = inv;
    a_1 = ((_e237 - _e238) * _e240);
    let _e242 = hi_1;
    let _e243 = (*eye);
    let _e245 = inv;
    b_1 = ((_e242 - _e243) * _e245);
    let _e247 = a_1;
    let _e248 = b_1;
    nearT = min(_e247, _e248);
    let _e250 = a_1;
    let _e251 = b_1;
    farT = max(_e250, _e251);
    let _e254 = nearT[0u];
    let _e256 = nearT[1u];
    let _e258 = nearT[2u];
    enter = max(0f, max(_e254, max(_e256, _e258)));
    let _e263 = farT[0u];
    let _e265 = farT[1u];
    let _e267 = farT[2u];
    leave = min(1f, min(_e263, min(_e265, _e267)));
    let _e271 = leave;
    let _e272 = enter;
    if (_e271 <= _e272) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e275 = (*lower)[3u];
    let _e277 = scale;
    p_1 = floor((vec4(_e275) / _e277));
    let _e281 = (*upper)[3u];
    let _e283 = scale;
    q_2 = floor((vec4(_e281) / _e283));
    let _e286 = p_1;
    let _e287 = p_1;
    p_1 = ((_e286 - (floor((_e287 / vec4(64f))) * 64f)) / vec4(63f));
    let _e295 = q_2;
    let _e296 = q_2;
    q_2 = ((_e295 - (floor((_e296 / vec4(64f))) * 64f)) / vec4(63f));
    let _e304 = hi_1;
    let _e305 = lo_1;
    extent = ((_e304 - _e305) + vec3<f32>(0f, 0f, 128f));
    let _e308 = lo_1;
    let _e309 = p_1;
    let _e311 = extent;
    lightA = (_e308 + (_e309.xyz * _e311));
    let _e314 = lo_1;
    let _e315 = q_2;
    let _e317 = extent;
    lightB = (_e314 + (_e315.xyz * _e317));
    let _e321 = hi_1[2u];
    let _e323 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e321 - _e323) * 0.4f)));
    let _e328 = (*ray);
    distanceToSurface = max(length(_e328), 0.0001f);
    let _e331 = (*ray);
    let _e332 = distanceToSurface;
    direction = (_e331 / vec3(_e332));
    let _e335 = leave;
    let _e336 = enter;
    strideT = ((_e335 - _e336) * 0.25f);
    let _e339 = distanceToSurface;
    let _e340 = strideT;
    let _e342 = (*extinction);
    stepStops = ((_e339 * _e340) * _e342);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e344 = lo_1;
    let _e345 = (*lamp);
    let _e348 = (*lamp)[3u];
    gridLo = max(_e344, (_e345.xyz - vec3(_e348)));
    let _e352 = hi_1;
    let _e353 = (*lamp);
    let _e356 = (*lamp)[3u];
    gridHi = min(_e352, (_e353.xyz + vec3(_e356)));
    let _e360 = gridHi;
    let _e361 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e360 - _e361), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e365 = i;
        if (_e365 < 4i) {
            let _e367 = (*eye);
            let _e368 = (*ray);
            let _e369 = enter;
            let _e370 = i;
            let _e373 = strideT;
            pos = (_e367 + (_e368 * (_e369 + ((f32(_e370) + 0.5f) * _e373))));
            let _e379 = hi_1[2u];
            let _e381 = pos[2u];
            height = max((_e379 - _e381), 0f);
            let _e384 = pos;
            fold = sin(dot(_e384, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e387 = fold;
            let _e388 = pos;
            let _e390 = fold;
            strata = (_e387 * sin((dot(_e388, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e390)));
            let _e394 = height;
            let _e395 = strata;
            layer = max(0f, (_e394 * (1f + (0.32f * _e395))));
            let _e400 = edge_1;
            let _e401 = layer;
            let _e403 = height;
            let _e409 = strata;
            density = ((smoothstep(0f, _e400, _e401) * (0.78f + (0.42f * min((_e403 / 64f), 1f)))) * (1f + (0.22f * _e409)));
            let _e413 = transmission;
            let _e414 = stepStops;
            let _e416 = density;
            nextT = (_e413 * exp2((-(_e414) * _e416)));
            let _e420 = lightA;
            let _e421 = pos;
            da = (_e420 - _e421);
            let _e423 = lightB;
            let _e424 = pos;
            db = (_e423 - _e424);
            let _e426 = da;
            let _e427 = da;
            fallA = (16384f / (16384f + dot(_e426, _e427)));
            let _e431 = db;
            let _e432 = db;
            fallB = (16384f / (16384f + dot(_e431, _e432)));
            let _e437 = p_1[3u];
            let _e438 = fallA;
            let _e440 = direction;
            let _e441 = da;
            let _e444 = fallA;
            let _e451 = q_2[3u];
            let _e452 = fallB;
            let _e454 = direction;
            let _e455 = db;
            let _e458 = fallB;
            direct = (((_e437 * _e438) * (1f + (((0.65f * dot(_e440, _e441)) * sqrt(_e444)) / 128f))) + ((_e451 * _e452) * (1f + (((0.65f * dot(_e454, _e455)) * sqrt(_e458)) / 128f))));
            let _e466 = p_1[3u];
            let _e468 = q_2[3u];
            let _e472 = direct;
            source = ((1f - (0.12f * max(_e466, _e468))) + (1.1f * _e472));
            let _e475 = transmission;
            let _e476 = nextT;
            let _e478 = source;
            let _e480 = scatter;
            scatter = (_e480 + ((_e475 - _e476) * _e478));
            let _e482 = (*lamp);
            let _e484 = pos;
            toLamp = (_e482.xyz - _e484);
            let _e486 = toLamp;
            let _e487 = toLamp;
            d2_ = dot(_e486, _e487);
            let _e490 = (*lamp)[3u];
            let _e491 = (_e490 > 0f);
            phi_1193_ = _e491;
            if _e491 {
                let _e492 = d2_;
                let _e494 = (*lamp)[3u];
                let _e496 = (*lamp)[3u];
                phi_1193_ = (_e492 < (_e494 * _e496));
            }
            let _e500 = phi_1193_;
            if _e500 {
                let _e501 = pos;
                let _e502 = gridLo;
                let _e504 = gridScale;
                uv_1 = clamp((((_e501 - _e502) * _e504) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e508 = uv_1;
                cell = min(floor(_e508), vec3<f32>(6f, 6f, 1f));
                let _e511 = uv_1;
                let _e512 = cell;
                w = (_e511 - _e512);
                let _e515 = cell[0u];
                x_1 = i32(_e515);
                let _e517 = x_1;
                if (_e517 < 4i) {
                    let _e519 = x_1;
                    let _e522 = (*maskA)[(_e519 & 3i)];
                    local = _e522;
                } else {
                    let _e523 = x_1;
                    let _e526 = (*maskB)[(_e523 & 3i)];
                    local = _e526;
                }
                let _e527 = local;
                a0_ = _e527;
                let _e528 = x_1;
                if (_e528 < 3i) {
                    let _e530 = x_1;
                    let _e534 = (*maskA)[((_e530 + 1i) & 3i)];
                    local_1 = _e534;
                } else {
                    let _e535 = x_1;
                    let _e539 = (*maskB)[((_e535 + 1i) & 3i)];
                    local_1 = _e539;
                }
                let _e540 = local_1;
                a1_ = _e540;
                let _e541 = a0_;
                let _e542 = a1_;
                let _e543 = a0_;
                let _e544 = a1_;
                let _e547 = cell[1u];
                let _e550 = cell[2u];
                packedBits = ((vec4<f32>(_e541, _e542, _e543, _e544) * exp2((-(_e547) - (8f * _e550)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e556 = packedBits;
                bits = floor(_e556);
                let _e558 = bits;
                shifted = floor((_e558 * 0.5f));
                let _e561 = bits;
                let _e562 = shifted;
                let _e565 = shifted;
                let _e566 = shifted;
                let _e572 = w[1u];
                vis = mix((_e561 - (_e562 * 2f)), (_e565 - (floor((_e566 * 0.5f)) * 2f)), vec4(_e572));
                let _e575 = vis;
                let _e577 = vis;
                let _e580 = w[0u];
                slices = mix(_e575.xz, _e577.yw, vec2(_e580));
                let _e584 = slices[0u];
                let _e586 = slices[1u];
                let _e588 = w[2u];
                visibility = mix(_e584, _e586, _e588);
                let _e590 = d2_;
                let _e592 = (*lamp)[3u];
                let _e594 = (*lamp)[3u];
                radial = (1f - (_e590 / (_e592 * _e594)));
                let _e598 = direction;
                let _e599 = toLamp;
                let _e601 = d2_;
                mu = (dot(_e598, _e599) / sqrt((_e601 + 64f)));
                let _e605 = mu;
                denom = (1.2025f - (0.9f * _e605));
                let _e608 = denom;
                let _e609 = denom;
                phase = (0.7975f / (_e608 * sqrt(_e609)));
                let _e613 = transmission;
                let _e614 = nextT;
                let _e616 = visibility;
                let _e618 = radial;
                let _e620 = radial;
                let _e622 = phase;
                let _e624 = shaft;
                shaft = (_e624 + (((((_e613 - _e614) * _e616) * _e618) * _e620) * _e622));
            }
            let _e626 = nextT;
            transmission = _e626;
            continue;
        } else {
            break;
        }
        continuing {
            let _e627 = i;
            i = (_e627 + 1i);
        }
    }
    let _e629 = transmission;
    let _e630 = scatter;
    let _e631 = shaft;
    return vec3<f32>(_e629, _e630, _e631);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;
    var param_52: vec4<f32>;
    var param_53: vec4<f32>;
    var param_54: f32;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var param_57: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_58: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_59: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor1_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_66: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_67: f32;
    var param_68: vec4<f32>;
    var phi_1669_: bool;

    let _e199 = unnamed.fogEyeT[3u];
    if (_e199 > 0f) {
        let _e201 = fog_tex_coord_1;
        let _e203 = unnamed.fogEyeT;
        let _e207 = unnamed.fogEyeT;
        param_50 = _e207.xyz;
        param_51 = (_e201 - _e203.xyz);
        let _e210 = unnamed.fogDistanceVector;
        param_52 = _e210;
        let _e212 = unnamed.fogDepthVector;
        param_53 = _e212;
        let _e215 = unnamed.fogEyeT[3u];
        param_54 = _e215;
        let _e217 = unnamed.fogLamp;
        param_55 = _e217;
        let _e219 = unnamed.fogMaskA;
        param_56 = _e219;
        let _e221 = unnamed.fogMaskB;
        param_57 = _e221;
        let _e222 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        transfer = _e222;
        let _e224 = transfer[0u];
        opacity = (1f - _e224);
        let _e227 = unnamed.fogColor;
        let _e230 = transfer[1u];
        let _e233 = unnamed.fogRgb;
        let _e236 = transfer[2u];
        let _e239 = opacity;
        let _e242 = (((_e227.xyz * _e230) + (_e233.xyz * _e236)) / vec3(max(_e239, 0.000001f)));
        let _e243 = opacity;
        let _e246 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e242.x, _e242.y, _e242.z, (_e243 * _e246));
    } else {
        let _e255 = unnamed.packed_indices[0i][3u];
        let _e261 = unnamed.packed_indices[0i][3u];
        let _e266 = fog_tex_coord_1;
        let _e268 = textureSample(wired_bindless_images[(_e255 & 4095u)], wired_bindless_samplers[((_e261 >> bitcast<u32>(12i)) & 255u)], _e266.xy);
        let _e270 = unnamed.fogColor;
        fog = (_e268 * _e270);
    }
    let _e272 = frag_color0In_1;
    param_58 = _e272.xyz;
    let _e274 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e276 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e274.x, _e274.y, _e274.z, _e276);
    let _e281 = frag_color1In_1;
    param_59 = _e281.xyz;
    let _e283 = sRGBToLinear_u0028_vf3_u003b((&param_59));
    let _e285 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e283.x, _e283.y, _e283.z, _e285);
    param_60 = 0u;
    let _e290 = frag_tex_coord0_1;
    param_61 = _e290;
    param_62 = 0i;
    let _e291 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor0_ = _e291;
    param_63 = 1u;
    let _e292 = frag_tex_coord1_1;
    param_64 = _e292;
    param_65 = 1i;
    let _e293 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor1_ = _e293;
    let _e294 = sampledColor0_;
    let _e295 = frag_color0_;
    color0_ = (_e294 * _e295);
    if override_type_6_4 {
        let _e297 = sampledColor1_;
        let _e298 = frag_color1_;
        color1_ = (_e297 * _e298);
        let _e300 = color0_;
        let _e302 = color1_;
        let _e304 = (_e300.xyz + _e302.xyz);
        let _e306 = color0_[3u];
        let _e308 = color1_[3u];
        base = vec4<f32>(_e304.x, _e304.y, _e304.z, (_e306 * _e308));
    } else {
        if override_type_6_5 {
            let _e314 = sampledColor1_;
            let _e315 = frag_color1_;
            color1_1 = (_e314 * _e315);
            let _e318 = color0_[3u];
            let _e319 = color0_;
            color0_ = (_e319 * _e318);
            let _e322 = color1_1[3u];
            let _e323 = color1_1;
            color1_1 = (_e323 * _e322);
            let _e325 = color0_;
            let _e327 = color1_1;
            let _e329 = (_e325.xyz + _e327.xyz);
            let _e331 = color0_[3u];
            let _e333 = color1_1[3u];
            base = vec4<f32>(_e329.x, _e329.y, _e329.z, (_e331 * _e333));
        } else {
            if override_type_6_6 {
                let _e339 = sampledColor1_;
                let _e340 = frag_color1_;
                color1_2 = (_e339 * _e340);
                let _e343 = color0_[3u];
                let _e345 = color0_;
                color0_ = (_e345 * (1f - _e343));
                let _e348 = color1_2[3u];
                let _e350 = color1_2;
                color1_2 = (_e350 * (1f - _e348));
                let _e352 = color0_;
                let _e354 = color1_2;
                let _e356 = (_e352.xyz + _e354.xyz);
                let _e358 = color0_[3u];
                let _e360 = color1_2[3u];
                base = vec4<f32>(_e356.x, _e356.y, _e356.z, (_e358 * _e360));
            } else {
                if override_type_6_7 {
                    let _e366 = sampledColor1_;
                    let _e367 = frag_color1_;
                    color1_3 = (_e366 * _e367);
                    let _e369 = color0_;
                    let _e370 = color1_3;
                    let _e372 = color1_3[3u];
                    base = mix(_e369, _e370, vec4(_e372));
                } else {
                    if override_type_6_8 {
                        let _e375 = sampledColor1_;
                        let _e376 = frag_color1_;
                        color1_4 = (_e375 * _e376);
                        let _e378 = color1_4;
                        let _e379 = color0_;
                        let _e381 = color1_4[3u];
                        base = mix(_e378, _e379, vec4(_e381));
                    } else {
                        if override_type_6_9 {
                            let _e384 = sampledColor1_;
                            let _e385 = frag_color1_;
                            color1_5 = (_e384 * _e385);
                            let _e387 = color1_5;
                            let _e389 = color1_5[3u];
                            let _e392 = color0_;
                            base = ((_e387 + vec4(_e389)) * _e392);
                        } else {
                            let _e394 = sampledColor1_;
                            let _e395 = frag_color1_;
                            color1_6 = (_e394 * _e395);
                            let _e397 = color0_;
                            let _e399 = color1_6;
                            let _e401 = (_e397.xyz * _e399.xyz);
                            base[0u] = _e401.x;
                            base[1u] = _e401.y;
                            base[2u] = _e401.z;
                            let _e409 = color0_[3u];
                            let _e411 = color1_6[3u];
                            base[3u] = (_e409 * _e411);
                        }
                    }
                }
            }
        }
    }
    let _e414 = base;
    param_66 = _e414.xyz;
    let _e416 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_66));
    base[0u] = _e416.x;
    base[1u] = _e416.y;
    base[2u] = _e416.z;
    phi_1669_ = override_type_6_10;
    if override_type_6_10 {
        let _e424 = unnamed.worldLightParams;
        phi_1669_ = any((_e424.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e429 = phi_1669_;
    if _e429 {
        let _e432 = unnamed.worldLightParams[1u];
        wetness = clamp(_e432, 0f, 1f);
        let _e436 = unnamed.worldLightParams[2u];
        frost = clamp(_e436, 0f, 1f);
        let _e438 = base;
        luminance = dot(_e438.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e441 = wetness;
        let _e443 = base;
        let _e445 = (_e443.xyz * mix(1f, 0.82f, _e441));
        base[0u] = _e445.x;
        base[1u] = _e445.y;
        base[2u] = _e445.z;
        let _e452 = base;
        let _e454 = luminance;
        let _e456 = luminance;
        let _e458 = luminance;
        let _e460 = frost;
        let _e463 = mix(_e452.xyz, vec3<f32>((_e454 * 0.88f), (_e456 * 0.94f), _e458), vec3((_e460 * 0.55f)));
        base[0u] = _e463.x;
        base[1u] = _e463.y;
        base[2u] = _e463.z;
    }
    let _e472 = unnamed.materialFactors[0u];
    if (_e472 >= 0f) {
        let _e475 = unnamed.materialBaseColor;
        let _e476 = base;
        base = (_e476 * _e475);
    }
    let _e478 = color0_;
    let _e481 = unnamed.emissionRadiance;
    let _e484 = base;
    let _e486 = (_e484.xyz + (_e478.xyz * _e481.xyz));
    base[0u] = _e486.x;
    base[1u] = _e486.y;
    base[2u] = _e486.z;
    let _e493 = wired_advanced_fog_enabled_u0028_();
    if _e493 {
        let _e494 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e494;
        if override_type_6_11 {
            let _e495 = fogAmount;
            let _e497 = base;
            let _e499 = (_e497.xyz * (1f - _e495));
            base[0u] = _e499.x;
            base[1u] = _e499.y;
            base[2u] = _e499.z;
        } else {
            if override_type_6_12 {
                let _e506 = fogAmount;
                let _e508 = base;
                base = (_e508 * (1f - _e506));
            } else {
                if override_type_6_13 {
                    let _e510 = fogAmount;
                    let _e513 = base[3u];
                    base[3u] = (_e513 * (1f - _e510));
                } else {
                    let _e516 = base;
                    let _e519 = unnamed.advancedFogColorDensity;
                    let _e521 = fogAmount;
                    let _e523 = mix(_e516.xyz, _e519.xyz, vec3(_e521));
                    base[0u] = _e523.x;
                    base[1u] = _e523.y;
                    base[2u] = _e523.z;
                }
            }
        }
    } else {
        if override_type_6_14 {
            let _e530 = base;
            let _e533 = fog[3u];
            let _e535 = (_e530.xyz * (1f - _e533));
            base[0u] = _e535.x;
            base[1u] = _e535.y;
            base[2u] = _e535.z;
        } else {
            if override_type_6_15 {
                let _e542 = base;
                let _e544 = fog[3u];
                base = (_e542 * (1f - _e544));
            } else {
                if override_type_6_16 {
                    let _e548 = base[3u];
                    let _e550 = fog[3u];
                    base[3u] = (_e548 * (1f - _e550));
                } else {
                    let _e554 = base;
                    let _e555 = fog;
                    let _e557 = fog[3u];
                    base = mix(_e554, _e555, vec4(_e557));
                }
            }
        }
    }
    if override_type_6_17 {
        let _e561 = base[3u];
        if (_e561 == 0f) {
            discard;
        }
    } else {
        if override_type_6_18 {
            let _e563 = base;
            let _e565 = base;
            if (dot(_e563.xyz, _e565.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e569 = base;
    out_color = _e569;
    param_67 = 1f;
    let _e570 = base;
    param_68 = _e570;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_67), (&param_68));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
