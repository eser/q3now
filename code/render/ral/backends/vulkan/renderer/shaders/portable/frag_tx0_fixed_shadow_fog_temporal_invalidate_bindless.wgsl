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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_2: bool = (acff == 1i);
override override_type_6_3: bool = (acff == 2i);
override override_type_6_4: bool = (acff == 3i);
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_8: bool = (discard_mode == 1i);
override override_type_6_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e150 = (*sceneColor)[0u];
    let _e152 = (*sceneColor)[1u];
    let _e154 = (*sceneColor)[2u];
    let _e159 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e150, max(_e152, _e154)), 0f, 1f), 0f, 0f, clamp(_e159, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e150 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e150 + 0.5f));
    let _e155 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e157 = fogType;
    let _e160 = fogType;
    return (((_e155 > 0.5f) && (_e157 >= 1i)) && (_e160 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e150 = wired_advanced_fog_enabled_u0028_();
    if !(_e150) {
        return 0f;
    }
    let _e153 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e153, 0.000001f));
    let _e158 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e158 + 0.5f));
    let _e161 = fogType_1;
    if (_e161 == 1i) {
        let _e165 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e165 <= 0f) {
            return 0f;
        }
        let _e167 = viewDepth;
        let _e170 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e167 / _e170), 0f, 1f);
    }
    let _e175 = unnamed.advancedFogColorDensity[3u];
    let _e177 = viewDepth;
    opticalDepth = (max(_e175, 0f) * _e177);
    let _e179 = fogType_1;
    if (_e179 == 2i) {
        let _e181 = opticalDepth;
        return clamp((1f - exp(-(_e181))), 0f, 1f);
    }
    let _e186 = opticalDepth;
    let _e187 = opticalDepth;
    return clamp((1f - exp(-((_e186 * _e187)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e154 = (*worldDepth);
    let _e155 = (*receiver);
    let _e156 = (*bias);
    world = select(1f, 0.88f, (_e154 < (_e155 - _e156)));
    let _e160 = world;
    let _e161 = (*shell);
    let _e162 = world;
    filtered = (_e160 + ((_e161 - _e162) * 0.35f));
    let _e166 = (*opaque);
    let _e167 = filtered;
    let _e169 = (*opaque);
    let _e170 = filtered;
    return select(_e170, _e169, (_e166 < _e167));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_392_: bool;

    let _e154 = (*receiver_1);
    let _e155 = (*bias_1);
    z = (_e154 - _e155);
    let _e157 = (*worldDepth_1);
    let _e158 = z;
    world_1 = select(1f, 0.88f, (_e157 < _e158));
    let _e161 = (*modelDepth);
    let _e162 = z;
    let _e163 = (_e161 >= _e162);
    phi_392_ = _e163;
    if !(_e163) {
        let _e165 = (*worldDepth_1);
        let _e166 = (*modelDepth);
        let _e168 = (*worldDepth_1);
        let _e169 = z;
        phi_392_ = ((_e165 > _e166) && (_e168 < _e169));
    }
    let _e173 = phi_392_;
    if _e173 {
        let _e174 = world_1;
        return _e174;
    }
    let _e175 = (*receiver_1);
    let _e176 = (*modelDepth);
    gap = ((_e175 - _e176) * 8192f);
    let _e179 = world_1;
    let _e180 = gap;
    return (_e179 * (0.48f + (0.52f * smoothstep(80f, 112f, _e180))));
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

    let _e183 = (*receiver_2);
    let _e184 = (*bias_2);
    z_1 = (_e183 - _e184);
    let _e186 = (*d00_);
    let _e187 = z_1;
    let _e189 = (*d10_);
    let _e190 = z_1;
    let _e193 = (*d01_);
    let _e194 = z_1;
    let _e197 = (*d11_);
    let _e198 = z_1;
    if ((((_e186 >= _e187) && (_e189 >= _e190)) && (_e193 >= _e194)) && (_e197 >= _e198)) {
        let _e201 = (*worldDepth_2);
        let _e202 = z_1;
        return select(1f, 0.88f, (_e201 < _e202));
    }
    let _e205 = (*worldDepth_2);
    param = _e205;
    let _e206 = (*d00_);
    param_1 = _e206;
    let _e207 = (*receiver_2);
    param_2 = _e207;
    let _e208 = (*bias_2);
    param_3 = _e208;
    let _e209 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e209;
    let _e210 = (*worldDepth_2);
    param_4 = _e210;
    let _e211 = (*d10_);
    param_5 = _e211;
    let _e212 = (*receiver_2);
    param_6 = _e212;
    let _e213 = (*bias_2);
    param_7 = _e213;
    let _e214 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e214;
    let _e215 = (*worldDepth_2);
    param_8 = _e215;
    let _e216 = (*d01_);
    param_9 = _e216;
    let _e217 = (*receiver_2);
    param_10 = _e217;
    let _e218 = (*bias_2);
    param_11 = _e218;
    let _e219 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e219;
    let _e220 = (*worldDepth_2);
    param_12 = _e220;
    let _e221 = (*d11_);
    param_13 = _e221;
    let _e222 = (*receiver_2);
    param_14 = _e222;
    let _e223 = (*bias_2);
    param_15 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e224;
    let _e225 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e225);
    let _e227 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e227);
    let _e229 = a;
    let _e230 = b;
    let _e231 = a;
    let _e233 = (*x);
    row0_ = (_e229 + ((_e230 - _e231) * _e233));
    let _e236 = c;
    let _e237 = d;
    let _e238 = c;
    let _e240 = (*x);
    row1_ = (_e236 + ((_e237 - _e238) * _e240));
    let _e243 = row0_;
    let _e244 = row1_;
    let _e245 = row0_;
    let _e247 = (*y);
    mean = (_e243 + ((_e244 - _e245) * _e247));
    let _e250 = a;
    let _e251 = a;
    let _e253 = b;
    let _e254 = b;
    let _e256 = a;
    let _e257 = a;
    let _e260 = (*x);
    sq0_ = ((_e250 * _e251) + (((_e253 * _e254) - (_e256 * _e257)) * _e260));
    let _e263 = c;
    let _e264 = c;
    let _e266 = d;
    let _e267 = d;
    let _e269 = c;
    let _e270 = c;
    let _e273 = (*x);
    sq1_ = ((_e263 * _e264) + (((_e266 * _e267) - (_e269 * _e270)) * _e273));
    let _e276 = sq0_;
    let _e277 = sq1_;
    let _e278 = sq0_;
    let _e280 = (*y);
    let _e283 = mean;
    let _e284 = mean;
    variance = ((_e276 + ((_e277 - _e278) * _e280)) - (_e283 * _e284));
    let _e287 = mean;
    let _e288 = variance;
    return (_e287 - (1.75f * _e288));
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

    let _e161 = (*q);
    let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
    let _e168 = (*q);
    let _e169 = (_e168 + vec3<i32>(1i, 0i, 0i));
    let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
    let _e176 = (*q);
    let _e177 = (_e176 + vec3<i32>(0i, 1i, 0i));
    let _e183 = textureLoad(shadowMap, vec2<i32>(_e177.x, _e177.y), i32(_e177.z), 0i);
    let _e184 = (*q);
    let _e185 = (_e184 + vec3<i32>(1i, 1i, 0i));
    let _e191 = textureLoad(shadowMap, vec2<i32>(_e185.x, _e185.y), i32(_e185.z), 0i);
    let _e192 = (*world_2);
    param_16 = _e192;
    param_17 = _e167.x;
    param_18 = _e175.x;
    param_19 = _e183.x;
    param_20 = _e191.x;
    let _e198 = (*f)[0u];
    param_21 = _e198;
    let _e200 = (*f)[1u];
    param_22 = _e200;
    let _e201 = (*z_2);
    param_23 = _e201;
    let _e202 = (*bias_3);
    param_24 = _e202;
    let _e203 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e203;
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
        let _e175 = c_1;
        if (_e175 < 3i) {
            let _e177 = c_1;
            let _e180 = unnamed.cascadeMVP[_e177];
            let _e181 = (*worldPos);
            p = (_e180 * vec4<f32>(_e181.x, _e181.y, _e181.z, 1f)).xyz;
            let _e189 = p[0u];
            let _e192 = p[1u];
            let _e195 = (max(abs(_e189), abs(_e192)) >= 0.99f);
            phi_666_ = _e195;
            if !(_e195) {
                let _e198 = p[2u];
                phi_666_ = (_e198 <= 0f);
            }
            let _e201 = phi_666_;
            phi_673_ = _e201;
            if !(_e201) {
                let _e204 = p[2u];
                phi_673_ = (_e204 >= 1f);
            }
            let _e207 = phi_673_;
            if _e207 {
                continue;
            }
            let _e208 = c_1;
            (*outCascade) = _e208;
            let _e209 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e209).y;
            let _e212 = p;
            let _e216 = edge;
            texel = ((_e212.xy + vec2(1f)) * (0.5f * f32(_e216)));
            let _e220 = texel;
            let _e221 = vec2<i32>(_e220);
            let _e222 = c_1;
            let _e225 = vec3<i32>(_e221.x, _e221.y, _e222);
            let _e231 = textureLoad(shadowMap, vec2<i32>(_e225.x, _e225.y), i32(_e225.z), 0i);
            world_3 = _e231.x;
            let _e233 = texel;
            let _e236 = vec2<i32>((_e233 - vec2(0.5f)));
            let _e237 = c_1;
            let _e241 = edge;
            q_1 = (vec3<i32>(_e236.x, _e236.y, _e237) + vec3<i32>(_e241, 0i, 0i));
            let _e244 = texel;
            f_1 = fract((_e244 - vec2(0.5f)));
            let _e248 = c_1;
            let _e249 = c_1;
            bias_4 = ((1.5f + (f32((_e248 * _e249)) * 2f)) / 8192f);
            let _e255 = q_1;
            param_25 = _e255;
            let _e256 = f_1;
            param_26 = _e256;
            let _e257 = world_3;
            param_27 = _e257;
            let _e259 = p[2u];
            param_28 = _e259;
            let _e260 = bias_4;
            param_29 = _e260;
            let _e261 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e261;
            let _e264 = unnamed.cascadeSplits[3u];
            if (_e264 <= 0f) {
                let _e266 = opaque_1;
                return _e266;
            }
            let _e267 = q_1;
            let _e268 = edge;
            param_30 = (_e267 + vec3<i32>(_e268, 0i, 0i));
            let _e271 = f_1;
            param_31 = _e271;
            let _e272 = world_3;
            param_32 = _e272;
            let _e274 = p[2u];
            param_33 = _e274;
            let _e275 = bias_4;
            param_34 = _e275;
            let _e276 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e276;
            let _e277 = opaque_1;
            param_35 = _e277;
            let _e278 = shell_1;
            param_36 = _e278;
            let _e279 = world_3;
            param_37 = _e279;
            let _e281 = p[2u];
            param_38 = _e281;
            let _e282 = bias_4;
            param_39 = _e282;
            let _e283 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e283;
        } else {
            break;
        }
        continuing {
            let _e284 = c_1;
            c_1 = (_e284 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e153 = (*rgb);
    let _e154 = shadowData_1;
    param_40 = _e154.xyz;
    let _e157 = shadowData_1[3u];
    param_41 = _e157;
    let _e158 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e159 = param_42;
    ignoredCascade = _e159;
    return (_e153 * _e158);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e148 = (*staticLighting);
    return (_e148 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e151 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e151) {
        let _e153 = (*rgb_1);
        return _e153;
    }
    if override_type_6_ {
        let _e154 = (*rgb_1);
        param_44 = _e154;
        let _e155 = frag_tex_coord0_1;
        param_45 = _e155;
        let _e156 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e156;
    }
    let _e157 = (*rgb_1);
    return _e157;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e150 = (*rgb_2);
    let _e153 = unnamed.worldLightParams[0u];
    boosted = (_e150 * _e153);
    let _e156 = boosted[0u];
    let _e158 = boosted[1u];
    let _e160 = boosted[2u];
    peak = max(_e156, max(_e158, _e160));
    let _e163 = peak;
    if (_e163 > 1f) {
        let _e165 = peak;
        let _e166 = boosted;
        boosted = (_e166 / vec3(_e165));
    }
    let _e169 = boosted;
    return _e169;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e151 = (*c_2);
    (*c_2) = max(_e151, vec3<f32>(0f, 0f, 0f));
    let _e153 = (*c_2);
    cutoff = (_e153 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e155 = (*c_2);
    lo = (_e155 / vec3(12.92f));
    let _e158 = (*c_2);
    hi = pow(((_e158 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e163 = hi;
    let _e164 = lo;
    let _e165 = cutoff;
    return mix(_e163, _e164, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e165));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e153 = (*role);
    let _e155 = (*role);
    let _e160 = unnamed.packed_indices[(_e153 / 4u)][(_e155 % 4u)];
    let _e163 = (*role);
    let _e165 = (*role);
    let _e170 = unnamed.packed_indices[(_e163 / 4u)][(_e165 % 4u)];
    let _e175 = (*uv);
    let _e176 = textureSample(wired_bindless_images[(_e160 & 4095u)], wired_bindless_samplers[((_e170 >> bitcast<u32>(12i)) & 255u)], _e175);
    c_3 = _e176;
    let _e177 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e177))) == 0i) {
        let _e182 = c_3;
        param_46 = _e182.xyz;
        let _e184 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e184.x;
        c_3[1u] = _e184.y;
        c_3[2u] = _e184.z;
    }
    let _e191 = (*slot);
    if (lightmap_slot == (_e191 + 1i)) {
        let _e194 = c_3;
        param_47 = _e194.xyz;
        let _e196 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e196.x;
        c_3[1u] = _e196.y;
        c_3[2u] = _e196.z;
    }
    let _e203 = c_3;
    return _e203;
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
    var phi_1183_: bool;

    let _e215 = (*lower);
    lo_1 = _e215.xyz;
    let _e217 = (*upper);
    hi_1 = _e217.xyz;
    let _e219 = (*ray);
    let _e222 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e219)) / max(abs(_e222), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e226 = lo_1;
    let _e227 = (*eye);
    let _e229 = inv;
    a_1 = ((_e226 - _e227) * _e229);
    let _e231 = hi_1;
    let _e232 = (*eye);
    let _e234 = inv;
    b_1 = ((_e231 - _e232) * _e234);
    let _e236 = a_1;
    let _e237 = b_1;
    nearT = min(_e236, _e237);
    let _e239 = a_1;
    let _e240 = b_1;
    farT = max(_e239, _e240);
    let _e243 = nearT[0u];
    let _e245 = nearT[1u];
    let _e247 = nearT[2u];
    enter = max(0f, max(_e243, max(_e245, _e247)));
    let _e252 = farT[0u];
    let _e254 = farT[1u];
    let _e256 = farT[2u];
    leave = min(1f, min(_e252, min(_e254, _e256)));
    let _e260 = leave;
    let _e261 = enter;
    if (_e260 <= _e261) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e264 = (*lower)[3u];
    let _e266 = scale;
    p_1 = floor((vec4(_e264) / _e266));
    let _e270 = (*upper)[3u];
    let _e272 = scale;
    q_2 = floor((vec4(_e270) / _e272));
    let _e275 = p_1;
    let _e276 = p_1;
    p_1 = ((_e275 - (floor((_e276 / vec4(64f))) * 64f)) / vec4(63f));
    let _e284 = q_2;
    let _e285 = q_2;
    q_2 = ((_e284 - (floor((_e285 / vec4(64f))) * 64f)) / vec4(63f));
    let _e293 = hi_1;
    let _e294 = lo_1;
    extent = ((_e293 - _e294) + vec3<f32>(0f, 0f, 128f));
    let _e297 = lo_1;
    let _e298 = p_1;
    let _e300 = extent;
    lightA = (_e297 + (_e298.xyz * _e300));
    let _e303 = lo_1;
    let _e304 = q_2;
    let _e306 = extent;
    lightB = (_e303 + (_e304.xyz * _e306));
    let _e310 = hi_1[2u];
    let _e312 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e310 - _e312) * 0.4f)));
    let _e317 = (*ray);
    distanceToSurface = max(length(_e317), 0.0001f);
    let _e320 = (*ray);
    let _e321 = distanceToSurface;
    direction = (_e320 / vec3(_e321));
    let _e324 = leave;
    let _e325 = enter;
    strideT = ((_e324 - _e325) * 0.25f);
    let _e328 = distanceToSurface;
    let _e329 = strideT;
    let _e331 = (*extinction);
    stepStops = ((_e328 * _e329) * _e331);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e333 = lo_1;
    let _e334 = (*lamp);
    let _e337 = (*lamp)[3u];
    gridLo = max(_e333, (_e334.xyz - vec3(_e337)));
    let _e341 = hi_1;
    let _e342 = (*lamp);
    let _e345 = (*lamp)[3u];
    gridHi = min(_e341, (_e342.xyz + vec3(_e345)));
    let _e349 = gridHi;
    let _e350 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e349 - _e350), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e354 = i;
        if (_e354 < 4i) {
            let _e356 = (*eye);
            let _e357 = (*ray);
            let _e358 = enter;
            let _e359 = i;
            let _e362 = strideT;
            pos = (_e356 + (_e357 * (_e358 + ((f32(_e359) + 0.5f) * _e362))));
            let _e368 = hi_1[2u];
            let _e370 = pos[2u];
            height = max((_e368 - _e370), 0f);
            let _e373 = pos;
            fold = sin(dot(_e373, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e376 = fold;
            let _e377 = pos;
            let _e379 = fold;
            strata = (_e376 * sin((dot(_e377, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e379)));
            let _e383 = height;
            let _e384 = strata;
            layer = max(0f, (_e383 * (1f + (0.32f * _e384))));
            let _e389 = edge_1;
            let _e390 = layer;
            let _e392 = height;
            let _e398 = strata;
            density = ((smoothstep(0f, _e389, _e390) * (0.78f + (0.42f * min((_e392 / 64f), 1f)))) * (1f + (0.22f * _e398)));
            let _e402 = transmission;
            let _e403 = stepStops;
            let _e405 = density;
            nextT = (_e402 * exp2((-(_e403) * _e405)));
            let _e409 = lightA;
            let _e410 = pos;
            da = (_e409 - _e410);
            let _e412 = lightB;
            let _e413 = pos;
            db = (_e412 - _e413);
            let _e415 = da;
            let _e416 = da;
            fallA = (16384f / (16384f + dot(_e415, _e416)));
            let _e420 = db;
            let _e421 = db;
            fallB = (16384f / (16384f + dot(_e420, _e421)));
            let _e426 = p_1[3u];
            let _e427 = fallA;
            let _e429 = direction;
            let _e430 = da;
            let _e433 = fallA;
            let _e440 = q_2[3u];
            let _e441 = fallB;
            let _e443 = direction;
            let _e444 = db;
            let _e447 = fallB;
            direct = (((_e426 * _e427) * (1f + (((0.65f * dot(_e429, _e430)) * sqrt(_e433)) / 128f))) + ((_e440 * _e441) * (1f + (((0.65f * dot(_e443, _e444)) * sqrt(_e447)) / 128f))));
            let _e455 = p_1[3u];
            let _e457 = q_2[3u];
            let _e461 = direct;
            source = ((1f - (0.12f * max(_e455, _e457))) + (1.1f * _e461));
            let _e464 = transmission;
            let _e465 = nextT;
            let _e467 = source;
            let _e469 = scatter;
            scatter = (_e469 + ((_e464 - _e465) * _e467));
            let _e471 = (*lamp);
            let _e473 = pos;
            toLamp = (_e471.xyz - _e473);
            let _e475 = toLamp;
            let _e476 = toLamp;
            d2_ = dot(_e475, _e476);
            let _e479 = (*lamp)[3u];
            let _e480 = (_e479 > 0f);
            phi_1183_ = _e480;
            if _e480 {
                let _e481 = d2_;
                let _e483 = (*lamp)[3u];
                let _e485 = (*lamp)[3u];
                phi_1183_ = (_e481 < (_e483 * _e485));
            }
            let _e489 = phi_1183_;
            if _e489 {
                let _e490 = pos;
                let _e491 = gridLo;
                let _e493 = gridScale;
                uv_1 = clamp((((_e490 - _e491) * _e493) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e497 = uv_1;
                cell = min(floor(_e497), vec3<f32>(6f, 6f, 1f));
                let _e500 = uv_1;
                let _e501 = cell;
                w = (_e500 - _e501);
                let _e504 = cell[0u];
                x_1 = i32(_e504);
                let _e506 = x_1;
                if (_e506 < 4i) {
                    let _e508 = x_1;
                    let _e511 = (*maskA)[(_e508 & 3i)];
                    local = _e511;
                } else {
                    let _e512 = x_1;
                    let _e515 = (*maskB)[(_e512 & 3i)];
                    local = _e515;
                }
                let _e516 = local;
                a0_ = _e516;
                let _e517 = x_1;
                if (_e517 < 3i) {
                    let _e519 = x_1;
                    let _e523 = (*maskA)[((_e519 + 1i) & 3i)];
                    local_1 = _e523;
                } else {
                    let _e524 = x_1;
                    let _e528 = (*maskB)[((_e524 + 1i) & 3i)];
                    local_1 = _e528;
                }
                let _e529 = local_1;
                a1_ = _e529;
                let _e530 = a0_;
                let _e531 = a1_;
                let _e532 = a0_;
                let _e533 = a1_;
                let _e536 = cell[1u];
                let _e539 = cell[2u];
                packedBits = ((vec4<f32>(_e530, _e531, _e532, _e533) * exp2((-(_e536) - (8f * _e539)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e545 = packedBits;
                bits = floor(_e545);
                let _e547 = bits;
                shifted = floor((_e547 * 0.5f));
                let _e550 = bits;
                let _e551 = shifted;
                let _e554 = shifted;
                let _e555 = shifted;
                let _e561 = w[1u];
                vis = mix((_e550 - (_e551 * 2f)), (_e554 - (floor((_e555 * 0.5f)) * 2f)), vec4(_e561));
                let _e564 = vis;
                let _e566 = vis;
                let _e569 = w[0u];
                slices = mix(_e564.xz, _e566.yw, vec2(_e569));
                let _e573 = slices[0u];
                let _e575 = slices[1u];
                let _e577 = w[2u];
                visibility = mix(_e573, _e575, _e577);
                let _e579 = d2_;
                let _e581 = (*lamp)[3u];
                let _e583 = (*lamp)[3u];
                radial = (1f - (_e579 / (_e581 * _e583)));
                let _e587 = direction;
                let _e588 = toLamp;
                let _e590 = d2_;
                mu = (dot(_e587, _e588) / sqrt((_e590 + 64f)));
                let _e594 = mu;
                denom = (1.2025f - (0.9f * _e594));
                let _e597 = denom;
                let _e598 = denom;
                phase = (0.7975f / (_e597 * sqrt(_e598)));
                let _e602 = transmission;
                let _e603 = nextT;
                let _e605 = visibility;
                let _e607 = radial;
                let _e609 = radial;
                let _e611 = phase;
                let _e613 = shaft;
                shaft = (_e613 + (((((_e602 - _e603) * _e605) * _e607) * _e609) * _e611));
            }
            let _e615 = nextT;
            transmission = _e615;
            continue;
        } else {
            break;
        }
        continuing {
            let _e616 = i;
            i = (_e616 + 1i);
        }
    }
    let _e618 = transmission;
    let _e619 = scatter;
    let _e620 = shaft;
    return vec3<f32>(_e618, _e619, _e620);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: vec4<f32>;
    var param_51: vec4<f32>;
    var param_52: f32;
    var param_53: vec4<f32>;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_59: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_60: f32;
    var param_61: vec4<f32>;
    var phi_1487_: bool;

    let _e174 = unnamed.fogEyeT[3u];
    if (_e174 > 0f) {
        let _e176 = fog_tex_coord_1;
        let _e178 = unnamed.fogEyeT;
        let _e182 = unnamed.fogEyeT;
        param_48 = _e182.xyz;
        param_49 = (_e176 - _e178.xyz);
        let _e185 = unnamed.fogDistanceVector;
        param_50 = _e185;
        let _e187 = unnamed.fogDepthVector;
        param_51 = _e187;
        let _e190 = unnamed.fogEyeT[3u];
        param_52 = _e190;
        let _e192 = unnamed.fogLamp;
        param_53 = _e192;
        let _e194 = unnamed.fogMaskA;
        param_54 = _e194;
        let _e196 = unnamed.fogMaskB;
        param_55 = _e196;
        let _e197 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55));
        transfer = _e197;
        let _e199 = transfer[0u];
        opacity = (1f - _e199);
        let _e202 = unnamed.fogColor;
        let _e205 = transfer[1u];
        let _e208 = unnamed.fogRgb;
        let _e211 = transfer[2u];
        let _e214 = opacity;
        let _e217 = (((_e202.xyz * _e205) + (_e208.xyz * _e211)) / vec3(max(_e214, 0.000001f)));
        let _e218 = opacity;
        let _e221 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e217.x, _e217.y, _e217.z, (_e218 * _e221));
    } else {
        let _e230 = unnamed.packed_indices[0i][3u];
        let _e236 = unnamed.packed_indices[0i][3u];
        let _e241 = fog_tex_coord_1;
        let _e243 = textureSample(wired_bindless_images[(_e230 & 4095u)], wired_bindless_samplers[((_e236 >> bitcast<u32>(12i)) & 255u)], _e241.xy);
        let _e245 = unnamed.fogColor;
        fog = (_e243 * _e245);
    }
    param_56 = 0u;
    let _e247 = frag_tex_coord0_1;
    param_57 = _e247;
    param_58 = 0i;
    let _e248 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e248;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e253 = sampledColor0_;
    let _e254 = frag_color;
    color0_ = (_e253 * _e254);
    let _e256 = color0_;
    base = _e256;
    let _e257 = color0_;
    base = _e257;
    let _e258 = base;
    param_59 = _e258.xyz;
    let _e260 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_59));
    base[0u] = _e260.x;
    base[1u] = _e260.y;
    base[2u] = _e260.z;
    phi_1487_ = override_type_6_1;
    if override_type_6_1 {
        let _e268 = unnamed.worldLightParams;
        phi_1487_ = any((_e268.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e273 = phi_1487_;
    if _e273 {
        let _e276 = unnamed.worldLightParams[1u];
        wetness = clamp(_e276, 0f, 1f);
        let _e280 = unnamed.worldLightParams[2u];
        frost = clamp(_e280, 0f, 1f);
        let _e282 = base;
        luminance = dot(_e282.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e285 = wetness;
        let _e287 = base;
        let _e289 = (_e287.xyz * mix(1f, 0.82f, _e285));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
        let _e296 = base;
        let _e298 = luminance;
        let _e300 = luminance;
        let _e302 = luminance;
        let _e304 = frost;
        let _e307 = mix(_e296.xyz, vec3<f32>((_e298 * 0.88f), (_e300 * 0.94f), _e302), vec3((_e304 * 0.55f)));
        base[0u] = _e307.x;
        base[1u] = _e307.y;
        base[2u] = _e307.z;
    }
    let _e316 = unnamed.materialFactors[0u];
    if (_e316 >= 0f) {
        let _e319 = unnamed.materialBaseColor;
        let _e320 = base;
        base = (_e320 * _e319);
    }
    let _e322 = color0_;
    let _e325 = unnamed.emissionRadiance;
    let _e328 = base;
    let _e330 = (_e328.xyz + (_e322.xyz * _e325.xyz));
    base[0u] = _e330.x;
    base[1u] = _e330.y;
    base[2u] = _e330.z;
    let _e337 = wired_advanced_fog_enabled_u0028_();
    if _e337 {
        let _e338 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e338;
        if override_type_6_2 {
            let _e339 = fogAmount;
            let _e341 = base;
            let _e343 = (_e341.xyz * (1f - _e339));
            base[0u] = _e343.x;
            base[1u] = _e343.y;
            base[2u] = _e343.z;
        } else {
            if override_type_6_3 {
                let _e350 = fogAmount;
                let _e352 = base;
                base = (_e352 * (1f - _e350));
            } else {
                if override_type_6_4 {
                    let _e354 = fogAmount;
                    let _e357 = base[3u];
                    base[3u] = (_e357 * (1f - _e354));
                } else {
                    let _e360 = base;
                    let _e363 = unnamed.advancedFogColorDensity;
                    let _e365 = fogAmount;
                    let _e367 = mix(_e360.xyz, _e363.xyz, vec3(_e365));
                    base[0u] = _e367.x;
                    base[1u] = _e367.y;
                    base[2u] = _e367.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e374 = base;
            let _e377 = fog[3u];
            let _e379 = (_e374.xyz * (1f - _e377));
            base[0u] = _e379.x;
            base[1u] = _e379.y;
            base[2u] = _e379.z;
        } else {
            if override_type_6_6 {
                let _e386 = base;
                let _e388 = fog[3u];
                base = (_e386 * (1f - _e388));
            } else {
                if override_type_6_7 {
                    let _e392 = base[3u];
                    let _e394 = fog[3u];
                    base[3u] = (_e392 * (1f - _e394));
                } else {
                    let _e398 = base;
                    let _e399 = fog;
                    let _e401 = fog[3u];
                    base = mix(_e398, _e399, vec4(_e401));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e405 = base[3u];
        if (_e405 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e407 = base;
            let _e409 = base;
            if (dot(_e407.xyz, _e409.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e413 = base;
    out_color = _e413;
    param_60 = 1f;
    let _e414 = base;
    param_61 = _e414;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_60), (&param_61));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
