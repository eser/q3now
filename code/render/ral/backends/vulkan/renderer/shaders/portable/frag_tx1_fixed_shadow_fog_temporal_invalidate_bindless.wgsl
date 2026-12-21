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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_11: bool = (discard_mode == 1i);
override override_type_6_12: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e155 = (*sceneColor)[0u];
    let _e157 = (*sceneColor)[1u];
    let _e159 = (*sceneColor)[2u];
    let _e164 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e155, max(_e157, _e159)), 0f, 1f), 0f, 0f, clamp(_e164, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e155 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e155 + 0.5f));
    let _e160 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e162 = fogType;
    let _e165 = fogType;
    return (((_e160 > 0.5f) && (_e162 >= 1i)) && (_e165 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e155 = wired_advanced_fog_enabled_u0028_();
    if !(_e155) {
        return 0f;
    }
    let _e158 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e158, 0.000001f));
    let _e163 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e163 + 0.5f));
    let _e166 = fogType_1;
    if (_e166 == 1i) {
        let _e170 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e170 <= 0f) {
            return 0f;
        }
        let _e172 = viewDepth;
        let _e175 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e172 / _e175), 0f, 1f);
    }
    let _e180 = unnamed.advancedFogColorDensity[3u];
    let _e182 = viewDepth;
    opticalDepth = (max(_e180, 0f) * _e182);
    let _e184 = fogType_1;
    if (_e184 == 2i) {
        let _e186 = opticalDepth;
        return clamp((1f - exp(-(_e186))), 0f, 1f);
    }
    let _e191 = opticalDepth;
    let _e192 = opticalDepth;
    return clamp((1f - exp(-((_e191 * _e192)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e159 = (*worldDepth);
    let _e160 = (*receiver);
    let _e161 = (*bias);
    world = select(1f, 0.88f, (_e159 < (_e160 - _e161)));
    let _e165 = world;
    let _e166 = (*shell);
    let _e167 = world;
    filtered = (_e165 + ((_e166 - _e167) * 0.35f));
    let _e171 = (*opaque);
    let _e172 = filtered;
    let _e174 = (*opaque);
    let _e175 = filtered;
    return select(_e175, _e174, (_e171 < _e172));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_392_: bool;

    let _e159 = (*receiver_1);
    let _e160 = (*bias_1);
    z = (_e159 - _e160);
    let _e162 = (*worldDepth_1);
    let _e163 = z;
    world_1 = select(1f, 0.88f, (_e162 < _e163));
    let _e166 = (*modelDepth);
    let _e167 = z;
    let _e168 = (_e166 >= _e167);
    phi_392_ = _e168;
    if !(_e168) {
        let _e170 = (*worldDepth_1);
        let _e171 = (*modelDepth);
        let _e173 = (*worldDepth_1);
        let _e174 = z;
        phi_392_ = ((_e170 > _e171) && (_e173 < _e174));
    }
    let _e178 = phi_392_;
    if _e178 {
        let _e179 = world_1;
        return _e179;
    }
    let _e180 = (*receiver_1);
    let _e181 = (*modelDepth);
    gap = ((_e180 - _e181) * 8192f);
    let _e184 = world_1;
    let _e185 = gap;
    return (_e184 * (0.48f + (0.52f * smoothstep(80f, 112f, _e185))));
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

    let _e188 = (*receiver_2);
    let _e189 = (*bias_2);
    z_1 = (_e188 - _e189);
    let _e191 = (*d00_);
    let _e192 = z_1;
    let _e194 = (*d10_);
    let _e195 = z_1;
    let _e198 = (*d01_);
    let _e199 = z_1;
    let _e202 = (*d11_);
    let _e203 = z_1;
    if ((((_e191 >= _e192) && (_e194 >= _e195)) && (_e198 >= _e199)) && (_e202 >= _e203)) {
        let _e206 = (*worldDepth_2);
        let _e207 = z_1;
        return select(1f, 0.88f, (_e206 < _e207));
    }
    let _e210 = (*worldDepth_2);
    param = _e210;
    let _e211 = (*d00_);
    param_1 = _e211;
    let _e212 = (*receiver_2);
    param_2 = _e212;
    let _e213 = (*bias_2);
    param_3 = _e213;
    let _e214 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e214;
    let _e215 = (*worldDepth_2);
    param_4 = _e215;
    let _e216 = (*d10_);
    param_5 = _e216;
    let _e217 = (*receiver_2);
    param_6 = _e217;
    let _e218 = (*bias_2);
    param_7 = _e218;
    let _e219 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e219;
    let _e220 = (*worldDepth_2);
    param_8 = _e220;
    let _e221 = (*d01_);
    param_9 = _e221;
    let _e222 = (*receiver_2);
    param_10 = _e222;
    let _e223 = (*bias_2);
    param_11 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e224;
    let _e225 = (*worldDepth_2);
    param_12 = _e225;
    let _e226 = (*d11_);
    param_13 = _e226;
    let _e227 = (*receiver_2);
    param_14 = _e227;
    let _e228 = (*bias_2);
    param_15 = _e228;
    let _e229 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e229;
    let _e230 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e230);
    let _e232 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e232);
    let _e234 = a;
    let _e235 = b;
    let _e236 = a;
    let _e238 = (*x);
    row0_ = (_e234 + ((_e235 - _e236) * _e238));
    let _e241 = c;
    let _e242 = d;
    let _e243 = c;
    let _e245 = (*x);
    row1_ = (_e241 + ((_e242 - _e243) * _e245));
    let _e248 = row0_;
    let _e249 = row1_;
    let _e250 = row0_;
    let _e252 = (*y);
    mean = (_e248 + ((_e249 - _e250) * _e252));
    let _e255 = a;
    let _e256 = a;
    let _e258 = b;
    let _e259 = b;
    let _e261 = a;
    let _e262 = a;
    let _e265 = (*x);
    sq0_ = ((_e255 * _e256) + (((_e258 * _e259) - (_e261 * _e262)) * _e265));
    let _e268 = c;
    let _e269 = c;
    let _e271 = d;
    let _e272 = d;
    let _e274 = c;
    let _e275 = c;
    let _e278 = (*x);
    sq1_ = ((_e268 * _e269) + (((_e271 * _e272) - (_e274 * _e275)) * _e278));
    let _e281 = sq0_;
    let _e282 = sq1_;
    let _e283 = sq0_;
    let _e285 = (*y);
    let _e288 = mean;
    let _e289 = mean;
    variance = ((_e281 + ((_e282 - _e283) * _e285)) - (_e288 * _e289));
    let _e292 = mean;
    let _e293 = variance;
    return (_e292 - (1.75f * _e293));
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

    let _e166 = (*q);
    let _e172 = textureLoad(shadowMap, vec2<i32>(_e166.x, _e166.y), i32(_e166.z), 0i);
    let _e173 = (*q);
    let _e174 = (_e173 + vec3<i32>(1i, 0i, 0i));
    let _e180 = textureLoad(shadowMap, vec2<i32>(_e174.x, _e174.y), i32(_e174.z), 0i);
    let _e181 = (*q);
    let _e182 = (_e181 + vec3<i32>(0i, 1i, 0i));
    let _e188 = textureLoad(shadowMap, vec2<i32>(_e182.x, _e182.y), i32(_e182.z), 0i);
    let _e189 = (*q);
    let _e190 = (_e189 + vec3<i32>(1i, 1i, 0i));
    let _e196 = textureLoad(shadowMap, vec2<i32>(_e190.x, _e190.y), i32(_e190.z), 0i);
    let _e197 = (*world_2);
    param_16 = _e197;
    param_17 = _e172.x;
    param_18 = _e180.x;
    param_19 = _e188.x;
    param_20 = _e196.x;
    let _e203 = (*f)[0u];
    param_21 = _e203;
    let _e205 = (*f)[1u];
    param_22 = _e205;
    let _e206 = (*z_2);
    param_23 = _e206;
    let _e207 = (*bias_3);
    param_24 = _e207;
    let _e208 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e208;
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
        let _e180 = c_1;
        if (_e180 < 3i) {
            let _e182 = c_1;
            let _e185 = unnamed.cascadeMVP[_e182];
            let _e186 = (*worldPos);
            p = (_e185 * vec4<f32>(_e186.x, _e186.y, _e186.z, 1f)).xyz;
            let _e194 = p[0u];
            let _e197 = p[1u];
            let _e200 = (max(abs(_e194), abs(_e197)) >= 0.99f);
            phi_666_ = _e200;
            if !(_e200) {
                let _e203 = p[2u];
                phi_666_ = (_e203 <= 0f);
            }
            let _e206 = phi_666_;
            phi_673_ = _e206;
            if !(_e206) {
                let _e209 = p[2u];
                phi_673_ = (_e209 >= 1f);
            }
            let _e212 = phi_673_;
            if _e212 {
                continue;
            }
            let _e213 = c_1;
            (*outCascade) = _e213;
            let _e214 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e214).y;
            let _e217 = p;
            let _e221 = edge;
            texel = ((_e217.xy + vec2(1f)) * (0.5f * f32(_e221)));
            let _e225 = texel;
            let _e226 = vec2<i32>(_e225);
            let _e227 = c_1;
            let _e230 = vec3<i32>(_e226.x, _e226.y, _e227);
            let _e236 = textureLoad(shadowMap, vec2<i32>(_e230.x, _e230.y), i32(_e230.z), 0i);
            world_3 = _e236.x;
            let _e238 = texel;
            let _e241 = vec2<i32>((_e238 - vec2(0.5f)));
            let _e242 = c_1;
            let _e246 = edge;
            q_1 = (vec3<i32>(_e241.x, _e241.y, _e242) + vec3<i32>(_e246, 0i, 0i));
            let _e249 = texel;
            f_1 = fract((_e249 - vec2(0.5f)));
            let _e253 = c_1;
            let _e254 = c_1;
            bias_4 = ((1.5f + (f32((_e253 * _e254)) * 2f)) / 8192f);
            let _e260 = q_1;
            param_25 = _e260;
            let _e261 = f_1;
            param_26 = _e261;
            let _e262 = world_3;
            param_27 = _e262;
            let _e264 = p[2u];
            param_28 = _e264;
            let _e265 = bias_4;
            param_29 = _e265;
            let _e266 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e266;
            let _e269 = unnamed.cascadeSplits[3u];
            if (_e269 <= 0f) {
                let _e271 = opaque_1;
                return _e271;
            }
            let _e272 = q_1;
            let _e273 = edge;
            param_30 = (_e272 + vec3<i32>(_e273, 0i, 0i));
            let _e276 = f_1;
            param_31 = _e276;
            let _e277 = world_3;
            param_32 = _e277;
            let _e279 = p[2u];
            param_33 = _e279;
            let _e280 = bias_4;
            param_34 = _e280;
            let _e281 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e281;
            let _e282 = opaque_1;
            param_35 = _e282;
            let _e283 = shell_1;
            param_36 = _e283;
            let _e284 = world_3;
            param_37 = _e284;
            let _e286 = p[2u];
            param_38 = _e286;
            let _e287 = bias_4;
            param_39 = _e287;
            let _e288 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e288;
        } else {
            break;
        }
        continuing {
            let _e289 = c_1;
            c_1 = (_e289 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e158 = (*rgb);
    let _e159 = shadowData_1;
    param_40 = _e159.xyz;
    let _e162 = shadowData_1[3u];
    param_41 = _e162;
    let _e163 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e164 = param_42;
    ignoredCascade = _e164;
    return (_e158 * _e163);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e153 = (*staticLighting);
    return (_e153 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e158 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e158) {
        let _e160 = (*rgb_1);
        return _e160;
    }
    if override_type_6_ {
        let _e161 = (*rgb_1);
        param_44 = _e161;
        let _e162 = frag_tex_coord0_1;
        param_45 = _e162;
        let _e163 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e163;
    }
    if override_type_6_1 {
        let _e164 = (*rgb_1);
        param_46 = _e164;
        let _e165 = frag_tex_coord1_1;
        param_47 = _e165;
        let _e166 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e166;
    }
    let _e167 = (*rgb_1);
    return _e167;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e155 = (*rgb_2);
    let _e158 = unnamed.worldLightParams[0u];
    boosted = (_e155 * _e158);
    let _e161 = boosted[0u];
    let _e163 = boosted[1u];
    let _e165 = boosted[2u];
    peak = max(_e161, max(_e163, _e165));
    let _e168 = peak;
    if (_e168 > 1f) {
        let _e170 = peak;
        let _e171 = boosted;
        boosted = (_e171 / vec3(_e170));
    }
    let _e174 = boosted;
    return _e174;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e156 = (*c_2);
    (*c_2) = max(_e156, vec3<f32>(0f, 0f, 0f));
    let _e158 = (*c_2);
    cutoff = (_e158 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e160 = (*c_2);
    lo = (_e160 / vec3(12.92f));
    let _e163 = (*c_2);
    hi = pow(((_e163 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e168 = hi;
    let _e169 = lo;
    let _e170 = cutoff;
    return mix(_e168, _e169, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e170));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e158 = (*role);
    let _e160 = (*role);
    let _e165 = unnamed.packed_indices[(_e158 / 4u)][(_e160 % 4u)];
    let _e168 = (*role);
    let _e170 = (*role);
    let _e175 = unnamed.packed_indices[(_e168 / 4u)][(_e170 % 4u)];
    let _e180 = (*uv);
    let _e181 = textureSample(wired_bindless_images[(_e165 & 4095u)], wired_bindless_samplers[((_e175 >> bitcast<u32>(12i)) & 255u)], _e180);
    c_3 = _e181;
    let _e182 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e182))) == 0i) {
        let _e187 = c_3;
        param_48 = _e187.xyz;
        let _e189 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e189.x;
        c_3[1u] = _e189.y;
        c_3[2u] = _e189.z;
    }
    let _e196 = (*slot);
    if (lightmap_slot == (_e196 + 1i)) {
        let _e199 = c_3;
        param_49 = _e199.xyz;
        let _e201 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e201.x;
        c_3[1u] = _e201.y;
        c_3[2u] = _e201.z;
    }
    let _e208 = c_3;
    return _e208;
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

    let _e220 = (*lower);
    lo_1 = _e220.xyz;
    let _e222 = (*upper);
    hi_1 = _e222.xyz;
    let _e224 = (*ray);
    let _e227 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e224)) / max(abs(_e227), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e231 = lo_1;
    let _e232 = (*eye);
    let _e234 = inv;
    a_1 = ((_e231 - _e232) * _e234);
    let _e236 = hi_1;
    let _e237 = (*eye);
    let _e239 = inv;
    b_1 = ((_e236 - _e237) * _e239);
    let _e241 = a_1;
    let _e242 = b_1;
    nearT = min(_e241, _e242);
    let _e244 = a_1;
    let _e245 = b_1;
    farT = max(_e244, _e245);
    let _e248 = nearT[0u];
    let _e250 = nearT[1u];
    let _e252 = nearT[2u];
    enter = max(0f, max(_e248, max(_e250, _e252)));
    let _e257 = farT[0u];
    let _e259 = farT[1u];
    let _e261 = farT[2u];
    leave = min(1f, min(_e257, min(_e259, _e261)));
    let _e265 = leave;
    let _e266 = enter;
    if (_e265 <= _e266) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e269 = (*lower)[3u];
    let _e271 = scale;
    p_1 = floor((vec4(_e269) / _e271));
    let _e275 = (*upper)[3u];
    let _e277 = scale;
    q_2 = floor((vec4(_e275) / _e277));
    let _e280 = p_1;
    let _e281 = p_1;
    p_1 = ((_e280 - (floor((_e281 / vec4(64f))) * 64f)) / vec4(63f));
    let _e289 = q_2;
    let _e290 = q_2;
    q_2 = ((_e289 - (floor((_e290 / vec4(64f))) * 64f)) / vec4(63f));
    let _e298 = hi_1;
    let _e299 = lo_1;
    extent = ((_e298 - _e299) + vec3<f32>(0f, 0f, 128f));
    let _e302 = lo_1;
    let _e303 = p_1;
    let _e305 = extent;
    lightA = (_e302 + (_e303.xyz * _e305));
    let _e308 = lo_1;
    let _e309 = q_2;
    let _e311 = extent;
    lightB = (_e308 + (_e309.xyz * _e311));
    let _e315 = hi_1[2u];
    let _e317 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e315 - _e317) * 0.4f)));
    let _e322 = (*ray);
    distanceToSurface = max(length(_e322), 0.0001f);
    let _e325 = (*ray);
    let _e326 = distanceToSurface;
    direction = (_e325 / vec3(_e326));
    let _e329 = leave;
    let _e330 = enter;
    strideT = ((_e329 - _e330) * 0.25f);
    let _e333 = distanceToSurface;
    let _e334 = strideT;
    let _e336 = (*extinction);
    stepStops = ((_e333 * _e334) * _e336);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e338 = lo_1;
    let _e339 = (*lamp);
    let _e342 = (*lamp)[3u];
    gridLo = max(_e338, (_e339.xyz - vec3(_e342)));
    let _e346 = hi_1;
    let _e347 = (*lamp);
    let _e350 = (*lamp)[3u];
    gridHi = min(_e346, (_e347.xyz + vec3(_e350)));
    let _e354 = gridHi;
    let _e355 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e354 - _e355), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e359 = i;
        if (_e359 < 4i) {
            let _e361 = (*eye);
            let _e362 = (*ray);
            let _e363 = enter;
            let _e364 = i;
            let _e367 = strideT;
            pos = (_e361 + (_e362 * (_e363 + ((f32(_e364) + 0.5f) * _e367))));
            let _e373 = hi_1[2u];
            let _e375 = pos[2u];
            height = max((_e373 - _e375), 0f);
            let _e378 = pos;
            fold = sin(dot(_e378, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e381 = fold;
            let _e382 = pos;
            let _e384 = fold;
            strata = (_e381 * sin((dot(_e382, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e384)));
            let _e388 = height;
            let _e389 = strata;
            layer = max(0f, (_e388 * (1f + (0.32f * _e389))));
            let _e394 = edge_1;
            let _e395 = layer;
            let _e397 = height;
            let _e403 = strata;
            density = ((smoothstep(0f, _e394, _e395) * (0.78f + (0.42f * min((_e397 / 64f), 1f)))) * (1f + (0.22f * _e403)));
            let _e407 = transmission;
            let _e408 = stepStops;
            let _e410 = density;
            nextT = (_e407 * exp2((-(_e408) * _e410)));
            let _e414 = lightA;
            let _e415 = pos;
            da = (_e414 - _e415);
            let _e417 = lightB;
            let _e418 = pos;
            db = (_e417 - _e418);
            let _e420 = da;
            let _e421 = da;
            fallA = (16384f / (16384f + dot(_e420, _e421)));
            let _e425 = db;
            let _e426 = db;
            fallB = (16384f / (16384f + dot(_e425, _e426)));
            let _e431 = p_1[3u];
            let _e432 = fallA;
            let _e434 = direction;
            let _e435 = da;
            let _e438 = fallA;
            let _e445 = q_2[3u];
            let _e446 = fallB;
            let _e448 = direction;
            let _e449 = db;
            let _e452 = fallB;
            direct = (((_e431 * _e432) * (1f + (((0.65f * dot(_e434, _e435)) * sqrt(_e438)) / 128f))) + ((_e445 * _e446) * (1f + (((0.65f * dot(_e448, _e449)) * sqrt(_e452)) / 128f))));
            let _e460 = p_1[3u];
            let _e462 = q_2[3u];
            let _e466 = direct;
            source = ((1f - (0.12f * max(_e460, _e462))) + (1.1f * _e466));
            let _e469 = transmission;
            let _e470 = nextT;
            let _e472 = source;
            let _e474 = scatter;
            scatter = (_e474 + ((_e469 - _e470) * _e472));
            let _e476 = (*lamp);
            let _e478 = pos;
            toLamp = (_e476.xyz - _e478);
            let _e480 = toLamp;
            let _e481 = toLamp;
            d2_ = dot(_e480, _e481);
            let _e484 = (*lamp)[3u];
            let _e485 = (_e484 > 0f);
            phi_1193_ = _e485;
            if _e485 {
                let _e486 = d2_;
                let _e488 = (*lamp)[3u];
                let _e490 = (*lamp)[3u];
                phi_1193_ = (_e486 < (_e488 * _e490));
            }
            let _e494 = phi_1193_;
            if _e494 {
                let _e495 = pos;
                let _e496 = gridLo;
                let _e498 = gridScale;
                uv_1 = clamp((((_e495 - _e496) * _e498) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e502 = uv_1;
                cell = min(floor(_e502), vec3<f32>(6f, 6f, 1f));
                let _e505 = uv_1;
                let _e506 = cell;
                w = (_e505 - _e506);
                let _e509 = cell[0u];
                x_1 = i32(_e509);
                let _e511 = x_1;
                if (_e511 < 4i) {
                    let _e513 = x_1;
                    let _e516 = (*maskA)[(_e513 & 3i)];
                    local = _e516;
                } else {
                    let _e517 = x_1;
                    let _e520 = (*maskB)[(_e517 & 3i)];
                    local = _e520;
                }
                let _e521 = local;
                a0_ = _e521;
                let _e522 = x_1;
                if (_e522 < 3i) {
                    let _e524 = x_1;
                    let _e528 = (*maskA)[((_e524 + 1i) & 3i)];
                    local_1 = _e528;
                } else {
                    let _e529 = x_1;
                    let _e533 = (*maskB)[((_e529 + 1i) & 3i)];
                    local_1 = _e533;
                }
                let _e534 = local_1;
                a1_ = _e534;
                let _e535 = a0_;
                let _e536 = a1_;
                let _e537 = a0_;
                let _e538 = a1_;
                let _e541 = cell[1u];
                let _e544 = cell[2u];
                packedBits = ((vec4<f32>(_e535, _e536, _e537, _e538) * exp2((-(_e541) - (8f * _e544)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e550 = packedBits;
                bits = floor(_e550);
                let _e552 = bits;
                shifted = floor((_e552 * 0.5f));
                let _e555 = bits;
                let _e556 = shifted;
                let _e559 = shifted;
                let _e560 = shifted;
                let _e566 = w[1u];
                vis = mix((_e555 - (_e556 * 2f)), (_e559 - (floor((_e560 * 0.5f)) * 2f)), vec4(_e566));
                let _e569 = vis;
                let _e571 = vis;
                let _e574 = w[0u];
                slices = mix(_e569.xz, _e571.yw, vec2(_e574));
                let _e578 = slices[0u];
                let _e580 = slices[1u];
                let _e582 = w[2u];
                visibility = mix(_e578, _e580, _e582);
                let _e584 = d2_;
                let _e586 = (*lamp)[3u];
                let _e588 = (*lamp)[3u];
                radial = (1f - (_e584 / (_e586 * _e588)));
                let _e592 = direction;
                let _e593 = toLamp;
                let _e595 = d2_;
                mu = (dot(_e592, _e593) / sqrt((_e595 + 64f)));
                let _e599 = mu;
                denom = (1.2025f - (0.9f * _e599));
                let _e602 = denom;
                let _e603 = denom;
                phase = (0.7975f / (_e602 * sqrt(_e603)));
                let _e607 = transmission;
                let _e608 = nextT;
                let _e610 = visibility;
                let _e612 = radial;
                let _e614 = radial;
                let _e616 = phase;
                let _e618 = shaft;
                shaft = (_e618 + (((((_e607 - _e608) * _e610) * _e612) * _e614) * _e616));
            }
            let _e620 = nextT;
            transmission = _e620;
            continue;
        } else {
            break;
        }
        continuing {
            let _e621 = i;
            i = (_e621 + 1i);
        }
    }
    let _e623 = transmission;
    let _e624 = scatter;
    let _e625 = shaft;
    return vec3<f32>(_e623, _e624, _e625);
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
    var sampledColor0_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor1_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_64: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_65: f32;
    var param_66: vec4<f32>;
    var phi_1565_: bool;

    let _e186 = unnamed.fogEyeT[3u];
    if (_e186 > 0f) {
        let _e188 = fog_tex_coord_1;
        let _e190 = unnamed.fogEyeT;
        let _e194 = unnamed.fogEyeT;
        param_50 = _e194.xyz;
        param_51 = (_e188 - _e190.xyz);
        let _e197 = unnamed.fogDistanceVector;
        param_52 = _e197;
        let _e199 = unnamed.fogDepthVector;
        param_53 = _e199;
        let _e202 = unnamed.fogEyeT[3u];
        param_54 = _e202;
        let _e204 = unnamed.fogLamp;
        param_55 = _e204;
        let _e206 = unnamed.fogMaskA;
        param_56 = _e206;
        let _e208 = unnamed.fogMaskB;
        param_57 = _e208;
        let _e209 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        transfer = _e209;
        let _e211 = transfer[0u];
        opacity = (1f - _e211);
        let _e214 = unnamed.fogColor;
        let _e217 = transfer[1u];
        let _e220 = unnamed.fogRgb;
        let _e223 = transfer[2u];
        let _e226 = opacity;
        let _e229 = (((_e214.xyz * _e217) + (_e220.xyz * _e223)) / vec3(max(_e226, 0.000001f)));
        let _e230 = opacity;
        let _e233 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e229.x, _e229.y, _e229.z, (_e230 * _e233));
    } else {
        let _e242 = unnamed.packed_indices[0i][3u];
        let _e248 = unnamed.packed_indices[0i][3u];
        let _e253 = fog_tex_coord_1;
        let _e255 = textureSample(wired_bindless_images[(_e242 & 4095u)], wired_bindless_samplers[((_e248 >> bitcast<u32>(12i)) & 255u)], _e253.xy);
        let _e257 = unnamed.fogColor;
        fog = (_e255 * _e257);
    }
    param_58 = 0u;
    let _e259 = frag_tex_coord0_1;
    param_59 = _e259;
    param_60 = 0i;
    let _e260 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor0_ = _e260;
    param_61 = 1u;
    let _e261 = frag_tex_coord1_1;
    param_62 = _e261;
    param_63 = 1i;
    let _e262 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor1_ = _e262;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e267 = sampledColor0_;
    let _e268 = frag_color;
    color0_ = (_e267 * _e268);
    if override_type_6_2 {
        let _e270 = sampledColor1_;
        color1_ = _e270;
        let _e271 = color0_;
        let _e273 = color1_;
        let _e275 = (_e271.xyz + _e273.xyz);
        let _e277 = color0_[3u];
        let _e279 = color1_[3u];
        base = vec4<f32>(_e275.x, _e275.y, _e275.z, (_e277 * _e279));
    } else {
        if override_type_6_3 {
            let _e285 = sampledColor1_;
            let _e286 = frag_color;
            color1_1 = (_e285 * _e286);
            let _e288 = color0_;
            let _e290 = color1_1;
            let _e292 = (_e288.xyz + _e290.xyz);
            let _e294 = color0_[3u];
            let _e296 = color1_1[3u];
            base = vec4<f32>(_e292.x, _e292.y, _e292.z, (_e294 * _e296));
        } else {
            let _e302 = sampledColor1_;
            let _e303 = frag_color;
            color1_2 = (_e302 * _e303);
            let _e305 = color0_;
            let _e307 = color1_2;
            let _e309 = (_e305.xyz * _e307.xyz);
            base[0u] = _e309.x;
            base[1u] = _e309.y;
            base[2u] = _e309.z;
            let _e317 = color0_[3u];
            let _e319 = color1_2[3u];
            base[3u] = (_e317 * _e319);
        }
    }
    let _e322 = base;
    param_64 = _e322.xyz;
    let _e324 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e324.x;
    base[1u] = _e324.y;
    base[2u] = _e324.z;
    phi_1565_ = override_type_6_4;
    if override_type_6_4 {
        let _e332 = unnamed.worldLightParams;
        phi_1565_ = any((_e332.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e337 = phi_1565_;
    if _e337 {
        let _e340 = unnamed.worldLightParams[1u];
        wetness = clamp(_e340, 0f, 1f);
        let _e344 = unnamed.worldLightParams[2u];
        frost = clamp(_e344, 0f, 1f);
        let _e346 = base;
        luminance = dot(_e346.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e349 = wetness;
        let _e351 = base;
        let _e353 = (_e351.xyz * mix(1f, 0.82f, _e349));
        base[0u] = _e353.x;
        base[1u] = _e353.y;
        base[2u] = _e353.z;
        let _e360 = base;
        let _e362 = luminance;
        let _e364 = luminance;
        let _e366 = luminance;
        let _e368 = frost;
        let _e371 = mix(_e360.xyz, vec3<f32>((_e362 * 0.88f), (_e364 * 0.94f), _e366), vec3((_e368 * 0.55f)));
        base[0u] = _e371.x;
        base[1u] = _e371.y;
        base[2u] = _e371.z;
    }
    let _e380 = unnamed.materialFactors[0u];
    if (_e380 >= 0f) {
        let _e383 = unnamed.materialBaseColor;
        let _e384 = base;
        base = (_e384 * _e383);
    }
    let _e386 = color0_;
    let _e389 = unnamed.emissionRadiance;
    let _e392 = base;
    let _e394 = (_e392.xyz + (_e386.xyz * _e389.xyz));
    base[0u] = _e394.x;
    base[1u] = _e394.y;
    base[2u] = _e394.z;
    let _e401 = wired_advanced_fog_enabled_u0028_();
    if _e401 {
        let _e402 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e402;
        if override_type_6_5 {
            let _e403 = fogAmount;
            let _e405 = base;
            let _e407 = (_e405.xyz * (1f - _e403));
            base[0u] = _e407.x;
            base[1u] = _e407.y;
            base[2u] = _e407.z;
        } else {
            if override_type_6_6 {
                let _e414 = fogAmount;
                let _e416 = base;
                base = (_e416 * (1f - _e414));
            } else {
                if override_type_6_7 {
                    let _e418 = fogAmount;
                    let _e421 = base[3u];
                    base[3u] = (_e421 * (1f - _e418));
                } else {
                    let _e424 = base;
                    let _e427 = unnamed.advancedFogColorDensity;
                    let _e429 = fogAmount;
                    let _e431 = mix(_e424.xyz, _e427.xyz, vec3(_e429));
                    base[0u] = _e431.x;
                    base[1u] = _e431.y;
                    base[2u] = _e431.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e438 = base;
            let _e441 = fog[3u];
            let _e443 = (_e438.xyz * (1f - _e441));
            base[0u] = _e443.x;
            base[1u] = _e443.y;
            base[2u] = _e443.z;
        } else {
            if override_type_6_9 {
                let _e450 = base;
                let _e452 = fog[3u];
                base = (_e450 * (1f - _e452));
            } else {
                if override_type_6_10 {
                    let _e456 = base[3u];
                    let _e458 = fog[3u];
                    base[3u] = (_e456 * (1f - _e458));
                } else {
                    let _e462 = base;
                    let _e463 = fog;
                    let _e465 = fog[3u];
                    base = mix(_e462, _e463, vec4(_e465));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e469 = base[3u];
        if (_e469 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e471 = base;
            let _e473 = base;
            if (dot(_e471.xyz, _e473.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e477 = base;
    out_color = _e477;
    param_65 = 1f;
    let _e478 = base;
    param_66 = _e478;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_65), (&param_66));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
