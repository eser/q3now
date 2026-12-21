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
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
override override_type_6_9: bool = (acff == 1i);
override override_type_6_10: bool = (acff == 2i);
override override_type_6_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e156 = (*sceneColor)[0u];
    let _e158 = (*sceneColor)[1u];
    let _e160 = (*sceneColor)[2u];
    let _e165 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e156, max(_e158, _e160)), 0f, 1f), 0f, 0f, clamp(_e165, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e156 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e156 + 0.5f));
    let _e161 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e163 = fogType;
    let _e166 = fogType;
    return (((_e161 > 0.5f) && (_e163 >= 1i)) && (_e166 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e156 = wired_advanced_fog_enabled_u0028_();
    if !(_e156) {
        return 0f;
    }
    let _e159 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e159, 0.000001f));
    let _e164 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e164 + 0.5f));
    let _e167 = fogType_1;
    if (_e167 == 1i) {
        let _e171 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e171 <= 0f) {
            return 0f;
        }
        let _e173 = viewDepth;
        let _e176 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e173 / _e176), 0f, 1f);
    }
    let _e181 = unnamed.advancedFogColorDensity[3u];
    let _e183 = viewDepth;
    opticalDepth = (max(_e181, 0f) * _e183);
    let _e185 = fogType_1;
    if (_e185 == 2i) {
        let _e187 = opticalDepth;
        return clamp((1f - exp(-(_e187))), 0f, 1f);
    }
    let _e192 = opticalDepth;
    let _e193 = opticalDepth;
    return clamp((1f - exp(-((_e192 * _e193)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e160 = (*worldDepth);
    let _e161 = (*receiver);
    let _e162 = (*bias);
    world = select(1f, 0.88f, (_e160 < (_e161 - _e162)));
    let _e166 = world;
    let _e167 = (*shell);
    let _e168 = world;
    filtered = (_e166 + ((_e167 - _e168) * 0.35f));
    let _e172 = (*opaque);
    let _e173 = filtered;
    let _e175 = (*opaque);
    let _e176 = filtered;
    return select(_e176, _e175, (_e172 < _e173));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_392_: bool;

    let _e160 = (*receiver_1);
    let _e161 = (*bias_1);
    z = (_e160 - _e161);
    let _e163 = (*worldDepth_1);
    let _e164 = z;
    world_1 = select(1f, 0.88f, (_e163 < _e164));
    let _e167 = (*modelDepth);
    let _e168 = z;
    let _e169 = (_e167 >= _e168);
    phi_392_ = _e169;
    if !(_e169) {
        let _e171 = (*worldDepth_1);
        let _e172 = (*modelDepth);
        let _e174 = (*worldDepth_1);
        let _e175 = z;
        phi_392_ = ((_e171 > _e172) && (_e174 < _e175));
    }
    let _e179 = phi_392_;
    if _e179 {
        let _e180 = world_1;
        return _e180;
    }
    let _e181 = (*receiver_1);
    let _e182 = (*modelDepth);
    gap = ((_e181 - _e182) * 8192f);
    let _e185 = world_1;
    let _e186 = gap;
    return (_e185 * (0.48f + (0.52f * smoothstep(80f, 112f, _e186))));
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

    let _e189 = (*receiver_2);
    let _e190 = (*bias_2);
    z_1 = (_e189 - _e190);
    let _e192 = (*d00_);
    let _e193 = z_1;
    let _e195 = (*d10_);
    let _e196 = z_1;
    let _e199 = (*d01_);
    let _e200 = z_1;
    let _e203 = (*d11_);
    let _e204 = z_1;
    if ((((_e192 >= _e193) && (_e195 >= _e196)) && (_e199 >= _e200)) && (_e203 >= _e204)) {
        let _e207 = (*worldDepth_2);
        let _e208 = z_1;
        return select(1f, 0.88f, (_e207 < _e208));
    }
    let _e211 = (*worldDepth_2);
    param = _e211;
    let _e212 = (*d00_);
    param_1 = _e212;
    let _e213 = (*receiver_2);
    param_2 = _e213;
    let _e214 = (*bias_2);
    param_3 = _e214;
    let _e215 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e215;
    let _e216 = (*worldDepth_2);
    param_4 = _e216;
    let _e217 = (*d10_);
    param_5 = _e217;
    let _e218 = (*receiver_2);
    param_6 = _e218;
    let _e219 = (*bias_2);
    param_7 = _e219;
    let _e220 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e220;
    let _e221 = (*worldDepth_2);
    param_8 = _e221;
    let _e222 = (*d01_);
    param_9 = _e222;
    let _e223 = (*receiver_2);
    param_10 = _e223;
    let _e224 = (*bias_2);
    param_11 = _e224;
    let _e225 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e225;
    let _e226 = (*worldDepth_2);
    param_12 = _e226;
    let _e227 = (*d11_);
    param_13 = _e227;
    let _e228 = (*receiver_2);
    param_14 = _e228;
    let _e229 = (*bias_2);
    param_15 = _e229;
    let _e230 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e230;
    let _e231 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e231);
    let _e233 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e233);
    let _e235 = a;
    let _e236 = b;
    let _e237 = a;
    let _e239 = (*x);
    row0_ = (_e235 + ((_e236 - _e237) * _e239));
    let _e242 = c;
    let _e243 = d;
    let _e244 = c;
    let _e246 = (*x);
    row1_ = (_e242 + ((_e243 - _e244) * _e246));
    let _e249 = row0_;
    let _e250 = row1_;
    let _e251 = row0_;
    let _e253 = (*y);
    mean = (_e249 + ((_e250 - _e251) * _e253));
    let _e256 = a;
    let _e257 = a;
    let _e259 = b;
    let _e260 = b;
    let _e262 = a;
    let _e263 = a;
    let _e266 = (*x);
    sq0_ = ((_e256 * _e257) + (((_e259 * _e260) - (_e262 * _e263)) * _e266));
    let _e269 = c;
    let _e270 = c;
    let _e272 = d;
    let _e273 = d;
    let _e275 = c;
    let _e276 = c;
    let _e279 = (*x);
    sq1_ = ((_e269 * _e270) + (((_e272 * _e273) - (_e275 * _e276)) * _e279));
    let _e282 = sq0_;
    let _e283 = sq1_;
    let _e284 = sq0_;
    let _e286 = (*y);
    let _e289 = mean;
    let _e290 = mean;
    variance = ((_e282 + ((_e283 - _e284) * _e286)) - (_e289 * _e290));
    let _e293 = mean;
    let _e294 = variance;
    return (_e293 - (1.75f * _e294));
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

    let _e167 = (*q);
    let _e173 = textureLoad(shadowMap, vec2<i32>(_e167.x, _e167.y), i32(_e167.z), 0i);
    let _e174 = (*q);
    let _e175 = (_e174 + vec3<i32>(1i, 0i, 0i));
    let _e181 = textureLoad(shadowMap, vec2<i32>(_e175.x, _e175.y), i32(_e175.z), 0i);
    let _e182 = (*q);
    let _e183 = (_e182 + vec3<i32>(0i, 1i, 0i));
    let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
    let _e190 = (*q);
    let _e191 = (_e190 + vec3<i32>(1i, 1i, 0i));
    let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
    let _e198 = (*world_2);
    param_16 = _e198;
    param_17 = _e173.x;
    param_18 = _e181.x;
    param_19 = _e189.x;
    param_20 = _e197.x;
    let _e204 = (*f)[0u];
    param_21 = _e204;
    let _e206 = (*f)[1u];
    param_22 = _e206;
    let _e207 = (*z_2);
    param_23 = _e207;
    let _e208 = (*bias_3);
    param_24 = _e208;
    let _e209 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e209;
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
        let _e181 = c_1;
        if (_e181 < 3i) {
            let _e183 = c_1;
            let _e186 = unnamed.cascadeMVP[_e183];
            let _e187 = (*worldPos);
            p = (_e186 * vec4<f32>(_e187.x, _e187.y, _e187.z, 1f)).xyz;
            let _e195 = p[0u];
            let _e198 = p[1u];
            let _e201 = (max(abs(_e195), abs(_e198)) >= 0.99f);
            phi_666_ = _e201;
            if !(_e201) {
                let _e204 = p[2u];
                phi_666_ = (_e204 <= 0f);
            }
            let _e207 = phi_666_;
            phi_673_ = _e207;
            if !(_e207) {
                let _e210 = p[2u];
                phi_673_ = (_e210 >= 1f);
            }
            let _e213 = phi_673_;
            if _e213 {
                continue;
            }
            let _e214 = c_1;
            (*outCascade) = _e214;
            let _e215 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e215).y;
            let _e218 = p;
            let _e222 = edge;
            texel = ((_e218.xy + vec2(1f)) * (0.5f * f32(_e222)));
            let _e226 = texel;
            let _e227 = vec2<i32>(_e226);
            let _e228 = c_1;
            let _e231 = vec3<i32>(_e227.x, _e227.y, _e228);
            let _e237 = textureLoad(shadowMap, vec2<i32>(_e231.x, _e231.y), i32(_e231.z), 0i);
            world_3 = _e237.x;
            let _e239 = texel;
            let _e242 = vec2<i32>((_e239 - vec2(0.5f)));
            let _e243 = c_1;
            let _e247 = edge;
            q_1 = (vec3<i32>(_e242.x, _e242.y, _e243) + vec3<i32>(_e247, 0i, 0i));
            let _e250 = texel;
            f_1 = fract((_e250 - vec2(0.5f)));
            let _e254 = c_1;
            let _e255 = c_1;
            bias_4 = ((1.5f + (f32((_e254 * _e255)) * 2f)) / 8192f);
            let _e261 = q_1;
            param_25 = _e261;
            let _e262 = f_1;
            param_26 = _e262;
            let _e263 = world_3;
            param_27 = _e263;
            let _e265 = p[2u];
            param_28 = _e265;
            let _e266 = bias_4;
            param_29 = _e266;
            let _e267 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e267;
            let _e270 = unnamed.cascadeSplits[3u];
            if (_e270 <= 0f) {
                let _e272 = opaque_1;
                return _e272;
            }
            let _e273 = q_1;
            let _e274 = edge;
            param_30 = (_e273 + vec3<i32>(_e274, 0i, 0i));
            let _e277 = f_1;
            param_31 = _e277;
            let _e278 = world_3;
            param_32 = _e278;
            let _e280 = p[2u];
            param_33 = _e280;
            let _e281 = bias_4;
            param_34 = _e281;
            let _e282 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e282;
            let _e283 = opaque_1;
            param_35 = _e283;
            let _e284 = shell_1;
            param_36 = _e284;
            let _e285 = world_3;
            param_37 = _e285;
            let _e287 = p[2u];
            param_38 = _e287;
            let _e288 = bias_4;
            param_39 = _e288;
            let _e289 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e289;
        } else {
            break;
        }
        continuing {
            let _e290 = c_1;
            c_1 = (_e290 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e159 = (*rgb);
    let _e160 = shadowData_1;
    param_40 = _e160.xyz;
    let _e163 = shadowData_1[3u];
    param_41 = _e163;
    let _e164 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e165 = param_42;
    ignoredCascade = _e165;
    return (_e159 * _e164);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e154 = (*staticLighting);
    return (_e154 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_43 = lightmap_slot;
    let _e161 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e161) {
        let _e163 = (*rgb_1);
        return _e163;
    }
    if override_type_6_ {
        let _e164 = (*rgb_1);
        param_44 = _e164;
        let _e165 = frag_tex_coord0_1;
        param_45 = _e165;
        let _e166 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e166;
    }
    if override_type_6_1 {
        let _e167 = (*rgb_1);
        param_46 = _e167;
        let _e168 = frag_tex_coord1_1;
        param_47 = _e168;
        let _e169 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e169;
    }
    if override_type_6_2 {
        let _e170 = (*rgb_1);
        param_48 = _e170;
        let _e171 = frag_tex_coord2_1;
        param_49 = _e171;
        let _e172 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e172;
    }
    let _e173 = (*rgb_1);
    return _e173;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e156 = (*rgb_2);
    let _e159 = unnamed.worldLightParams[0u];
    boosted = (_e156 * _e159);
    let _e162 = boosted[0u];
    let _e164 = boosted[1u];
    let _e166 = boosted[2u];
    peak = max(_e162, max(_e164, _e166));
    let _e169 = peak;
    if (_e169 > 1f) {
        let _e171 = peak;
        let _e172 = boosted;
        boosted = (_e172 / vec3(_e171));
    }
    let _e175 = boosted;
    return _e175;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e157 = (*c_2);
    (*c_2) = max(_e157, vec3<f32>(0f, 0f, 0f));
    let _e159 = (*c_2);
    cutoff = (_e159 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e161 = (*c_2);
    lo = (_e161 / vec3(12.92f));
    let _e164 = (*c_2);
    hi = pow(((_e164 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e169 = hi;
    let _e170 = lo;
    let _e171 = cutoff;
    return mix(_e169, _e170, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e171));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e169 = (*role);
    let _e171 = (*role);
    let _e176 = unnamed.packed_indices[(_e169 / 4u)][(_e171 % 4u)];
    let _e181 = (*uv);
    let _e182 = textureSample(wired_bindless_images[(_e166 & 4095u)], wired_bindless_samplers[((_e176 >> bitcast<u32>(12i)) & 255u)], _e181);
    c_3 = _e182;
    let _e183 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e183))) == 0i) {
        let _e188 = c_3;
        param_50 = _e188.xyz;
        let _e190 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e190.x;
        c_3[1u] = _e190.y;
        c_3[2u] = _e190.z;
    }
    let _e197 = (*slot);
    if (lightmap_slot == (_e197 + 1i)) {
        let _e200 = c_3;
        param_51 = _e200.xyz;
        let _e202 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e202.x;
        c_3[1u] = _e202.y;
        c_3[2u] = _e202.z;
    }
    let _e209 = c_3;
    return _e209;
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
    var phi_1203_: bool;

    let _e221 = (*lower);
    lo_1 = _e221.xyz;
    let _e223 = (*upper);
    hi_1 = _e223.xyz;
    let _e225 = (*ray);
    let _e228 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e225)) / max(abs(_e228), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e232 = lo_1;
    let _e233 = (*eye);
    let _e235 = inv;
    a_1 = ((_e232 - _e233) * _e235);
    let _e237 = hi_1;
    let _e238 = (*eye);
    let _e240 = inv;
    b_1 = ((_e237 - _e238) * _e240);
    let _e242 = a_1;
    let _e243 = b_1;
    nearT = min(_e242, _e243);
    let _e245 = a_1;
    let _e246 = b_1;
    farT = max(_e245, _e246);
    let _e249 = nearT[0u];
    let _e251 = nearT[1u];
    let _e253 = nearT[2u];
    enter = max(0f, max(_e249, max(_e251, _e253)));
    let _e258 = farT[0u];
    let _e260 = farT[1u];
    let _e262 = farT[2u];
    leave = min(1f, min(_e258, min(_e260, _e262)));
    let _e266 = leave;
    let _e267 = enter;
    if (_e266 <= _e267) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e270 = (*lower)[3u];
    let _e272 = scale;
    p_1 = floor((vec4(_e270) / _e272));
    let _e276 = (*upper)[3u];
    let _e278 = scale;
    q_2 = floor((vec4(_e276) / _e278));
    let _e281 = p_1;
    let _e282 = p_1;
    p_1 = ((_e281 - (floor((_e282 / vec4(64f))) * 64f)) / vec4(63f));
    let _e290 = q_2;
    let _e291 = q_2;
    q_2 = ((_e290 - (floor((_e291 / vec4(64f))) * 64f)) / vec4(63f));
    let _e299 = hi_1;
    let _e300 = lo_1;
    extent = ((_e299 - _e300) + vec3<f32>(0f, 0f, 128f));
    let _e303 = lo_1;
    let _e304 = p_1;
    let _e306 = extent;
    lightA = (_e303 + (_e304.xyz * _e306));
    let _e309 = lo_1;
    let _e310 = q_2;
    let _e312 = extent;
    lightB = (_e309 + (_e310.xyz * _e312));
    let _e316 = hi_1[2u];
    let _e318 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e316 - _e318) * 0.4f)));
    let _e323 = (*ray);
    distanceToSurface = max(length(_e323), 0.0001f);
    let _e326 = (*ray);
    let _e327 = distanceToSurface;
    direction = (_e326 / vec3(_e327));
    let _e330 = leave;
    let _e331 = enter;
    strideT = ((_e330 - _e331) * 0.25f);
    let _e334 = distanceToSurface;
    let _e335 = strideT;
    let _e337 = (*extinction);
    stepStops = ((_e334 * _e335) * _e337);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e339 = lo_1;
    let _e340 = (*lamp);
    let _e343 = (*lamp)[3u];
    gridLo = max(_e339, (_e340.xyz - vec3(_e343)));
    let _e347 = hi_1;
    let _e348 = (*lamp);
    let _e351 = (*lamp)[3u];
    gridHi = min(_e347, (_e348.xyz + vec3(_e351)));
    let _e355 = gridHi;
    let _e356 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e355 - _e356), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e360 = i;
        if (_e360 < 4i) {
            let _e362 = (*eye);
            let _e363 = (*ray);
            let _e364 = enter;
            let _e365 = i;
            let _e368 = strideT;
            pos = (_e362 + (_e363 * (_e364 + ((f32(_e365) + 0.5f) * _e368))));
            let _e374 = hi_1[2u];
            let _e376 = pos[2u];
            height = max((_e374 - _e376), 0f);
            let _e379 = pos;
            fold = sin(dot(_e379, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e382 = fold;
            let _e383 = pos;
            let _e385 = fold;
            strata = (_e382 * sin((dot(_e383, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e385)));
            let _e389 = height;
            let _e390 = strata;
            layer = max(0f, (_e389 * (1f + (0.32f * _e390))));
            let _e395 = edge_1;
            let _e396 = layer;
            let _e398 = height;
            let _e404 = strata;
            density = ((smoothstep(0f, _e395, _e396) * (0.78f + (0.42f * min((_e398 / 64f), 1f)))) * (1f + (0.22f * _e404)));
            let _e408 = transmission;
            let _e409 = stepStops;
            let _e411 = density;
            nextT = (_e408 * exp2((-(_e409) * _e411)));
            let _e415 = lightA;
            let _e416 = pos;
            da = (_e415 - _e416);
            let _e418 = lightB;
            let _e419 = pos;
            db = (_e418 - _e419);
            let _e421 = da;
            let _e422 = da;
            fallA = (16384f / (16384f + dot(_e421, _e422)));
            let _e426 = db;
            let _e427 = db;
            fallB = (16384f / (16384f + dot(_e426, _e427)));
            let _e432 = p_1[3u];
            let _e433 = fallA;
            let _e435 = direction;
            let _e436 = da;
            let _e439 = fallA;
            let _e446 = q_2[3u];
            let _e447 = fallB;
            let _e449 = direction;
            let _e450 = db;
            let _e453 = fallB;
            direct = (((_e432 * _e433) * (1f + (((0.65f * dot(_e435, _e436)) * sqrt(_e439)) / 128f))) + ((_e446 * _e447) * (1f + (((0.65f * dot(_e449, _e450)) * sqrt(_e453)) / 128f))));
            let _e461 = p_1[3u];
            let _e463 = q_2[3u];
            let _e467 = direct;
            source = ((1f - (0.12f * max(_e461, _e463))) + (1.1f * _e467));
            let _e470 = transmission;
            let _e471 = nextT;
            let _e473 = source;
            let _e475 = scatter;
            scatter = (_e475 + ((_e470 - _e471) * _e473));
            let _e477 = (*lamp);
            let _e479 = pos;
            toLamp = (_e477.xyz - _e479);
            let _e481 = toLamp;
            let _e482 = toLamp;
            d2_ = dot(_e481, _e482);
            let _e485 = (*lamp)[3u];
            let _e486 = (_e485 > 0f);
            phi_1203_ = _e486;
            if _e486 {
                let _e487 = d2_;
                let _e489 = (*lamp)[3u];
                let _e491 = (*lamp)[3u];
                phi_1203_ = (_e487 < (_e489 * _e491));
            }
            let _e495 = phi_1203_;
            if _e495 {
                let _e496 = pos;
                let _e497 = gridLo;
                let _e499 = gridScale;
                uv_1 = clamp((((_e496 - _e497) * _e499) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e503 = uv_1;
                cell = min(floor(_e503), vec3<f32>(6f, 6f, 1f));
                let _e506 = uv_1;
                let _e507 = cell;
                w = (_e506 - _e507);
                let _e510 = cell[0u];
                x_1 = i32(_e510);
                let _e512 = x_1;
                if (_e512 < 4i) {
                    let _e514 = x_1;
                    let _e517 = (*maskA)[(_e514 & 3i)];
                    local = _e517;
                } else {
                    let _e518 = x_1;
                    let _e521 = (*maskB)[(_e518 & 3i)];
                    local = _e521;
                }
                let _e522 = local;
                a0_ = _e522;
                let _e523 = x_1;
                if (_e523 < 3i) {
                    let _e525 = x_1;
                    let _e529 = (*maskA)[((_e525 + 1i) & 3i)];
                    local_1 = _e529;
                } else {
                    let _e530 = x_1;
                    let _e534 = (*maskB)[((_e530 + 1i) & 3i)];
                    local_1 = _e534;
                }
                let _e535 = local_1;
                a1_ = _e535;
                let _e536 = a0_;
                let _e537 = a1_;
                let _e538 = a0_;
                let _e539 = a1_;
                let _e542 = cell[1u];
                let _e545 = cell[2u];
                packedBits = ((vec4<f32>(_e536, _e537, _e538, _e539) * exp2((-(_e542) - (8f * _e545)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e551 = packedBits;
                bits = floor(_e551);
                let _e553 = bits;
                shifted = floor((_e553 * 0.5f));
                let _e556 = bits;
                let _e557 = shifted;
                let _e560 = shifted;
                let _e561 = shifted;
                let _e567 = w[1u];
                vis = mix((_e556 - (_e557 * 2f)), (_e560 - (floor((_e561 * 0.5f)) * 2f)), vec4(_e567));
                let _e570 = vis;
                let _e572 = vis;
                let _e575 = w[0u];
                slices = mix(_e570.xz, _e572.yw, vec2(_e575));
                let _e579 = slices[0u];
                let _e581 = slices[1u];
                let _e583 = w[2u];
                visibility = mix(_e579, _e581, _e583);
                let _e585 = d2_;
                let _e587 = (*lamp)[3u];
                let _e589 = (*lamp)[3u];
                radial = (1f - (_e585 / (_e587 * _e589)));
                let _e593 = direction;
                let _e594 = toLamp;
                let _e596 = d2_;
                mu = (dot(_e593, _e594) / sqrt((_e596 + 64f)));
                let _e600 = mu;
                denom = (1.2025f - (0.9f * _e600));
                let _e603 = denom;
                let _e604 = denom;
                phase = (0.7975f / (_e603 * sqrt(_e604)));
                let _e608 = transmission;
                let _e609 = nextT;
                let _e611 = visibility;
                let _e613 = radial;
                let _e615 = radial;
                let _e617 = phase;
                let _e619 = shaft;
                shaft = (_e619 + (((((_e608 - _e609) * _e611) * _e613) * _e615) * _e617));
            }
            let _e621 = nextT;
            transmission = _e621;
            continue;
        } else {
            break;
        }
        continuing {
            let _e622 = i;
            i = (_e622 + 1i);
        }
    }
    let _e624 = transmission;
    let _e625 = scatter;
    let _e626 = shaft;
    return vec3<f32>(_e624, _e625, _e626);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var param_56: f32;
    var param_57: vec4<f32>;
    var param_58: vec4<f32>;
    var param_59: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_60: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var sampledColor1_: vec4<f32>;
    var param_64: u32;
    var param_65: vec2<f32>;
    var param_66: i32;
    var sampledColor2_: vec4<f32>;
    var param_67: u32;
    var param_68: vec2<f32>;
    var param_69: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_70: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_71: f32;
    var param_72: vec4<f32>;
    var phi_1610_: bool;

    let _e195 = unnamed.fogEyeT[3u];
    if (_e195 > 0f) {
        let _e197 = fog_tex_coord_1;
        let _e199 = unnamed.fogEyeT;
        let _e203 = unnamed.fogEyeT;
        param_52 = _e203.xyz;
        param_53 = (_e197 - _e199.xyz);
        let _e206 = unnamed.fogDistanceVector;
        param_54 = _e206;
        let _e208 = unnamed.fogDepthVector;
        param_55 = _e208;
        let _e211 = unnamed.fogEyeT[3u];
        param_56 = _e211;
        let _e213 = unnamed.fogLamp;
        param_57 = _e213;
        let _e215 = unnamed.fogMaskA;
        param_58 = _e215;
        let _e217 = unnamed.fogMaskB;
        param_59 = _e217;
        let _e218 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e218;
        let _e220 = transfer[0u];
        opacity = (1f - _e220);
        let _e223 = unnamed.fogColor;
        let _e226 = transfer[1u];
        let _e229 = unnamed.fogRgb;
        let _e232 = transfer[2u];
        let _e235 = opacity;
        let _e238 = (((_e223.xyz * _e226) + (_e229.xyz * _e232)) / vec3(max(_e235, 0.000001f)));
        let _e239 = opacity;
        let _e242 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e238.x, _e238.y, _e238.z, (_e239 * _e242));
    } else {
        let _e251 = unnamed.packed_indices[0i][3u];
        let _e257 = unnamed.packed_indices[0i][3u];
        let _e262 = fog_tex_coord_1;
        let _e264 = textureSample(wired_bindless_images[(_e251 & 4095u)], wired_bindless_samplers[((_e257 >> bitcast<u32>(12i)) & 255u)], _e262.xy);
        let _e266 = unnamed.fogColor;
        fog = (_e264 * _e266);
    }
    let _e268 = frag_color0In_1;
    param_60 = _e268.xyz;
    let _e270 = sRGBToLinear_u0028_vf3_u003b((&param_60));
    let _e272 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e270.x, _e270.y, _e270.z, _e272);
    param_61 = 0u;
    let _e277 = frag_tex_coord0_1;
    param_62 = _e277;
    param_63 = 0i;
    let _e278 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor0_ = _e278;
    param_64 = 1u;
    let _e279 = frag_tex_coord1_1;
    param_65 = _e279;
    param_66 = 1i;
    let _e280 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_64), (&param_65), (&param_66));
    sampledColor1_ = _e280;
    param_67 = 2u;
    let _e281 = frag_tex_coord2_1;
    param_68 = _e281;
    param_69 = 2i;
    let _e282 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_67), (&param_68), (&param_69));
    sampledColor2_ = _e282;
    let _e283 = sampledColor0_;
    let _e284 = frag_color0_;
    color0_ = (_e283 * _e284);
    if override_type_6_3 {
        let _e286 = sampledColor1_;
        color1_ = _e286;
        let _e287 = sampledColor2_;
        color2_ = _e287;
        let _e288 = color0_;
        let _e290 = color1_;
        let _e293 = color2_;
        let _e295 = ((_e288.xyz + _e290.xyz) + _e293.xyz);
        let _e297 = color0_[3u];
        let _e299 = color1_[3u];
        let _e302 = color2_[3u];
        base = vec4<f32>(_e295.x, _e295.y, _e295.z, ((_e297 * _e299) * _e302));
    } else {
        if override_type_6_4 {
            let _e308 = sampledColor1_;
            let _e309 = frag_color0_;
            color1_1 = (_e308 * _e309);
            let _e311 = sampledColor2_;
            let _e312 = frag_color0_;
            color2_1 = (_e311 * _e312);
            let _e314 = color0_;
            let _e316 = color1_1;
            let _e319 = color2_1;
            let _e321 = ((_e314.xyz + _e316.xyz) + _e319.xyz);
            let _e323 = color0_[3u];
            let _e325 = color1_1[3u];
            let _e328 = color2_1[3u];
            base = vec4<f32>(_e321.x, _e321.y, _e321.z, ((_e323 * _e325) * _e328));
        } else {
            let _e334 = sampledColor1_;
            color1_2 = _e334;
            let _e335 = sampledColor2_;
            color2_2 = _e335;
            let _e336 = color0_;
            let _e338 = color1_2;
            let _e341 = color2_2;
            let _e343 = ((_e336.xyz * _e338.xyz) * _e341.xyz);
            base[0u] = _e343.x;
            base[1u] = _e343.y;
            base[2u] = _e343.z;
            let _e351 = color0_[3u];
            let _e353 = color1_2[3u];
            let _e356 = color2_2[3u];
            base[3u] = ((_e351 * _e353) * _e356);
        }
    }
    let _e359 = base;
    param_70 = _e359.xyz;
    let _e361 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_70));
    base[0u] = _e361.x;
    base[1u] = _e361.y;
    base[2u] = _e361.z;
    phi_1610_ = override_type_6_5;
    if override_type_6_5 {
        let _e369 = unnamed.worldLightParams;
        phi_1610_ = any((_e369.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e374 = phi_1610_;
    if _e374 {
        let _e377 = unnamed.worldLightParams[1u];
        wetness = clamp(_e377, 0f, 1f);
        let _e381 = unnamed.worldLightParams[2u];
        frost = clamp(_e381, 0f, 1f);
        let _e383 = base;
        luminance = dot(_e383.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e386 = wetness;
        let _e388 = base;
        let _e390 = (_e388.xyz * mix(1f, 0.82f, _e386));
        base[0u] = _e390.x;
        base[1u] = _e390.y;
        base[2u] = _e390.z;
        let _e397 = base;
        let _e399 = luminance;
        let _e401 = luminance;
        let _e403 = luminance;
        let _e405 = frost;
        let _e408 = mix(_e397.xyz, vec3<f32>((_e399 * 0.88f), (_e401 * 0.94f), _e403), vec3((_e405 * 0.55f)));
        base[0u] = _e408.x;
        base[1u] = _e408.y;
        base[2u] = _e408.z;
    }
    let _e417 = unnamed.materialFactors[0u];
    if (_e417 >= 0f) {
        let _e420 = unnamed.materialBaseColor;
        let _e421 = base;
        base = (_e421 * _e420);
    }
    let _e423 = color0_;
    let _e426 = unnamed.emissionRadiance;
    let _e429 = base;
    let _e431 = (_e429.xyz + (_e423.xyz * _e426.xyz));
    base[0u] = _e431.x;
    base[1u] = _e431.y;
    base[2u] = _e431.z;
    let _e438 = wired_advanced_fog_enabled_u0028_();
    if _e438 {
        let _e439 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e439;
        if override_type_6_6 {
            let _e440 = fogAmount;
            let _e442 = base;
            let _e444 = (_e442.xyz * (1f - _e440));
            base[0u] = _e444.x;
            base[1u] = _e444.y;
            base[2u] = _e444.z;
        } else {
            if override_type_6_7 {
                let _e451 = fogAmount;
                let _e453 = base;
                base = (_e453 * (1f - _e451));
            } else {
                if override_type_6_8 {
                    let _e455 = fogAmount;
                    let _e458 = base[3u];
                    base[3u] = (_e458 * (1f - _e455));
                } else {
                    let _e461 = base;
                    let _e464 = unnamed.advancedFogColorDensity;
                    let _e466 = fogAmount;
                    let _e468 = mix(_e461.xyz, _e464.xyz, vec3(_e466));
                    base[0u] = _e468.x;
                    base[1u] = _e468.y;
                    base[2u] = _e468.z;
                }
            }
        }
    } else {
        if override_type_6_9 {
            let _e475 = base;
            let _e478 = fog[3u];
            let _e480 = (_e475.xyz * (1f - _e478));
            base[0u] = _e480.x;
            base[1u] = _e480.y;
            base[2u] = _e480.z;
        } else {
            if override_type_6_10 {
                let _e487 = base;
                let _e489 = fog[3u];
                base = (_e487 * (1f - _e489));
            } else {
                if override_type_6_11 {
                    let _e493 = base[3u];
                    let _e495 = fog[3u];
                    base[3u] = (_e493 * (1f - _e495));
                } else {
                    let _e499 = base;
                    let _e500 = fog;
                    let _e502 = fog[3u];
                    base = mix(_e499, _e500, vec4(_e502));
                }
            }
        }
    }
    if override_type_6_12 {
        let _e506 = base[3u];
        if (_e506 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e508 = base;
            let _e510 = base;
            if (dot(_e508.xyz, _e510.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e514 = base;
    out_color = _e514;
    param_71 = 1f;
    let _e515 = base;
    param_72 = _e515;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_71), (&param_72));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
