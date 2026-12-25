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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot != 0i);
override override_type_3_2: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_3: bool = (acff == 1i);
override override_type_3_4: bool = (acff == 2i);
override override_type_3_5: bool = (acff == 3i);
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_9: bool = (discard_mode == 1i);
override override_type_3_10: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e158 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e158 + 0.5f));
    let _e163 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e165 = fogType;
    let _e168 = fogType;
    return (((_e163 > 0.5f) && (_e165 >= 1i)) && (_e168 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e158 = wired_advanced_fog_enabled_u0028_();
    if !(_e158) {
        return 0f;
    }
    let _e161 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e161, 0.000001f));
    let _e166 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e166 + 0.5f));
    let _e169 = fogType_1;
    if (_e169 == 1i) {
        let _e173 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e173 <= 0f) {
            return 0f;
        }
        let _e175 = viewDepth;
        let _e178 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e175 / _e178), 0f, 1f);
    }
    let _e183 = unnamed.advancedFogColorDensity[3u];
    let _e185 = viewDepth;
    opticalDepth = (max(_e183, 0f) * _e185);
    let _e187 = fogType_1;
    if (_e187 == 2i) {
        let _e189 = opticalDepth;
        return clamp((1f - exp(-(_e189))), 0f, 1f);
    }
    let _e194 = opticalDepth;
    let _e195 = opticalDepth;
    return clamp((1f - exp(-((_e194 * _e195)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e168 = (*hist)[1u];
    let _e169 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e168 * _e169) - 1f))));
    let _e176 = (*hist)[0u];
    raw = clamp(_e176, 0f, 1f);
    let _e178 = raw;
    let _e179 = raw;
    let _e183 = confidence;
    v = mix(1f, (_e178 * (0.35f + (0.65f * _e179))), _e183);
    let _e185 = (*tint);
    c = clamp(_e185, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e187 = c;
    let _e190 = v;
    let _e192 = c;
    let _e196 = v;
    let _e198 = c;
    let _e202 = v;
    bounce = (((((((((_e187 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e190) - (_e192 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e196) + (_e198 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e202);
    let _e204 = (*baked);
    light = dot(_e204, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e206 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e206)));
    let _e210 = weight;
    let _e212 = v;
    let _e214 = v;
    gain = (1f - (((0.72f * _e210) * _e212) * (1f - _e214)));
    let _e218 = gain;
    let _e219 = bounce;
    let _e220 = v;
    let _e223 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e219, vec3(_e220), vec3<f32>(1f, 1f, 1f)), vec3(_e223)) * _e218);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e158 = (*shell);
    filtered = (1f + ((_e158 - 1f) * 0.35f));
    let _e162 = (*opaque);
    let _e163 = filtered;
    let _e165 = (*opaque);
    let _e166 = filtered;
    return select(_e166, _e165, (_e162 < _e163));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_366_: bool;

    let _e161 = (*receiver);
    let _e162 = (*bias);
    z = (_e161 - _e162);
    let _e164 = (*modelDepth);
    let _e165 = z;
    let _e166 = (_e164 >= _e165);
    phi_366_ = _e166;
    if !(_e166) {
        let _e168 = (*worldDepth);
        let _e169 = (*modelDepth);
        let _e171 = (*worldDepth);
        let _e172 = z;
        phi_366_ = ((_e168 > _e169) && (_e171 < _e172));
    }
    let _e176 = phi_366_;
    if _e176 {
        return 1f;
    }
    let _e177 = (*receiver);
    let _e178 = (*modelDepth);
    gap = ((_e177 - _e178) * 8192f);
    let _e181 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e181)));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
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
    var c_1: f32;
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

    let _e191 = (*receiver_1);
    let _e192 = (*bias_1);
    z_1 = (_e191 - _e192);
    let _e194 = (*d00_);
    let _e195 = (*d10_);
    let _e197 = (*d01_);
    let _e198 = (*d11_);
    let _e201 = z_1;
    if (min(min(_e194, _e195), min(_e197, _e198)) >= _e201) {
        return 1f;
    }
    let _e203 = (*worldDepth_1);
    param = _e203;
    let _e204 = (*d00_);
    param_1 = _e204;
    let _e205 = (*receiver_1);
    param_2 = _e205;
    let _e206 = (*bias_1);
    param_3 = _e206;
    let _e207 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e207;
    let _e208 = (*worldDepth_1);
    param_4 = _e208;
    let _e209 = (*d10_);
    param_5 = _e209;
    let _e210 = (*receiver_1);
    param_6 = _e210;
    let _e211 = (*bias_1);
    param_7 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e212;
    let _e213 = (*worldDepth_1);
    param_8 = _e213;
    let _e214 = (*d01_);
    param_9 = _e214;
    let _e215 = (*receiver_1);
    param_10 = _e215;
    let _e216 = (*bias_1);
    param_11 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e217;
    let _e218 = (*worldDepth_1);
    param_12 = _e218;
    let _e219 = (*d11_);
    param_13 = _e219;
    let _e220 = (*receiver_1);
    param_14 = _e220;
    let _e221 = (*bias_1);
    param_15 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e222;
    let _e223 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e223);
    let _e225 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e225);
    let _e227 = a;
    let _e228 = b;
    let _e229 = a;
    let _e231 = (*x);
    row0_ = (_e227 + ((_e228 - _e229) * _e231));
    let _e234 = c_1;
    let _e235 = d;
    let _e236 = c_1;
    let _e238 = (*x);
    row1_ = (_e234 + ((_e235 - _e236) * _e238));
    let _e241 = row0_;
    let _e242 = row1_;
    let _e243 = row0_;
    let _e245 = (*y);
    mean = (_e241 + ((_e242 - _e243) * _e245));
    let _e248 = a;
    let _e249 = a;
    let _e251 = b;
    let _e252 = b;
    let _e254 = a;
    let _e255 = a;
    let _e258 = (*x);
    sq0_ = ((_e248 * _e249) + (((_e251 * _e252) - (_e254 * _e255)) * _e258));
    let _e261 = c_1;
    let _e262 = c_1;
    let _e264 = d;
    let _e265 = d;
    let _e267 = c_1;
    let _e268 = c_1;
    let _e271 = (*x);
    sq1_ = ((_e261 * _e262) + (((_e264 * _e265) - (_e267 * _e268)) * _e271));
    let _e274 = sq0_;
    let _e275 = sq1_;
    let _e276 = sq0_;
    let _e278 = (*y);
    let _e281 = mean;
    let _e282 = mean;
    variance = ((_e274 + ((_e275 - _e276) * _e278)) - (_e281 * _e282));
    let _e285 = mean;
    let _e286 = variance;
    return (_e285 - (1.75f * _e286));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world: ptr<function, f32>, z_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

    let _e169 = (*q);
    let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
    let _e176 = (*q);
    let _e177 = (_e176 + vec3<i32>(1i, 0i, 0i));
    let _e183 = textureLoad(shadowMap, vec2<i32>(_e177.x, _e177.y), i32(_e177.z), 0i);
    let _e184 = (*q);
    let _e185 = (_e184 + vec3<i32>(0i, 1i, 0i));
    let _e191 = textureLoad(shadowMap, vec2<i32>(_e185.x, _e185.y), i32(_e185.z), 0i);
    let _e192 = (*q);
    let _e193 = (_e192 + vec3<i32>(1i, 1i, 0i));
    let _e199 = textureLoad(shadowMap, vec2<i32>(_e193.x, _e193.y), i32(_e193.z), 0i);
    let _e200 = (*world);
    param_16 = _e200;
    param_17 = _e175.x;
    param_18 = _e183.x;
    param_19 = _e191.x;
    param_20 = _e199.x;
    let _e206 = (*f)[0u];
    param_21 = _e206;
    let _e208 = (*f)[1u];
    param_22 = _e208;
    let _e209 = (*z_2);
    param_23 = _e209;
    let _e210 = (*bias_2);
    param_24 = _e210;
    let _e211 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e211;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_2: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_1: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_3: f32;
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
    var phi_618_: bool;
    var phi_625_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e180 = c_2;
        if (_e180 < 3i) {
            let _e182 = c_2;
            let _e185 = unnamed.cascadeMVP[_e182];
            let _e186 = (*worldPos);
            p = (_e185 * vec4<f32>(_e186.x, _e186.y, _e186.z, 1f)).xyz;
            let _e194 = p[0u];
            let _e197 = p[1u];
            let _e200 = (max(abs(_e194), abs(_e197)) >= 0.99f);
            phi_618_ = _e200;
            if !(_e200) {
                let _e203 = p[2u];
                phi_618_ = (_e203 <= 0f);
            }
            let _e206 = phi_618_;
            phi_625_ = _e206;
            if !(_e206) {
                let _e209 = p[2u];
                phi_625_ = (_e209 >= 1f);
            }
            let _e212 = phi_625_;
            if _e212 {
                continue;
            }
            let _e213 = c_2;
            (*outCascade) = _e213;
            let _e214 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e214).y;
            let _e217 = p;
            let _e221 = edge;
            texel = ((_e217.xy + vec2(1f)) * (0.5f * f32(_e221)));
            let _e225 = texel;
            let _e226 = vec2<i32>(_e225);
            let _e227 = c_2;
            let _e230 = vec3<i32>(_e226.x, _e226.y, _e227);
            let _e236 = textureLoad(shadowMap, vec2<i32>(_e230.x, _e230.y), i32(_e230.z), 0i);
            world_1 = _e236.x;
            let _e238 = texel;
            let _e241 = vec2<i32>((_e238 - vec2(0.5f)));
            let _e242 = c_2;
            let _e246 = edge;
            q_1 = (vec3<i32>(_e241.x, _e241.y, _e242) + vec3<i32>(_e246, 0i, 0i));
            let _e249 = texel;
            f_1 = fract((_e249 - vec2(0.5f)));
            let _e253 = c_2;
            let _e254 = c_2;
            bias_3 = ((1.5f + (f32((_e253 * _e254)) * 2f)) / 8192f);
            let _e260 = q_1;
            param_25 = _e260;
            let _e261 = f_1;
            param_26 = _e261;
            let _e262 = world_1;
            param_27 = _e262;
            let _e264 = p[2u];
            param_28 = _e264;
            let _e265 = bias_3;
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
            let _e277 = world_1;
            param_32 = _e277;
            let _e279 = p[2u];
            param_33 = _e279;
            let _e280 = bias_3;
            param_34 = _e280;
            let _e281 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e281;
            let _e282 = opaque_1;
            param_35 = _e282;
            let _e283 = shell_1;
            param_36 = _e283;
            let _e284 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e284;
        } else {
            break;
        }
        continuing {
            let _e285 = c_2;
            c_2 = (_e285 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e161 = (*rgb);
    let _e162 = shadowData_1;
    param_37 = _e162.xyz;
    let _e165 = shadowData_1[3u];
    param_38 = _e165;
    let _e166 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e167 = param_39;
    ignoredCascade = _e167;
    return (_e161 * _e166);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e156 = (*staticLighting);
    return (_e156 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;

    param_40 = lightmap_slot;
    let _e159 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e159) {
        let _e161 = (*rgb_1);
        return _e161;
    }
    if override_type_3_ {
        let _e162 = (*rgb_1);
        param_41 = _e162;
        let _e163 = frag_tex_coord0_1;
        param_42 = _e163;
        let _e164 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e164;
    }
    let _e165 = (*rgb_1);
    return _e165;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e158 = (*rgb_2);
    let _e161 = unnamed.worldLightParams[0u];
    boosted = (_e158 * _e161);
    let _e164 = boosted[0u];
    let _e166 = boosted[1u];
    let _e168 = boosted[2u];
    peak = max(_e164, max(_e166, _e168));
    let _e171 = peak;
    if (_e171 > 1f) {
        let _e173 = peak;
        let _e174 = boosted;
        boosted = (_e174 / vec3(_e173));
    }
    let _e177 = boosted;
    return _e177;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e159 = (*c_3);
    (*c_3) = max(_e159, vec3<f32>(0f, 0f, 0f));
    let _e161 = (*c_3);
    cutoff = (_e161 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e163 = (*c_3);
    lo = (_e163 / vec3(12.92f));
    let _e166 = (*c_3);
    hi = pow(((_e166 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e171 = hi;
    let _e172 = lo;
    let _e173 = cutoff;
    return mix(_e171, _e172, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e173));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;

    let _e161 = (*role);
    let _e163 = (*role);
    let _e168 = unnamed.packed_indices[(_e161 / 4u)][(_e163 % 4u)];
    let _e171 = (*role);
    let _e173 = (*role);
    let _e178 = unnamed.packed_indices[(_e171 / 4u)][(_e173 % 4u)];
    let _e183 = (*uv);
    let _e184 = textureSample(wired_bindless_images[(_e168 & 4095u)], wired_bindless_samplers[((_e178 >> bitcast<u32>(12i)) & 255u)], _e183);
    c_4 = _e184;
    let _e185 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e185))) == 0i) {
        let _e190 = c_4;
        param_43 = _e190.xyz;
        let _e192 = sRGBToLinear_u0028_vf3_u003b((&param_43));
        c_4[0u] = _e192.x;
        c_4[1u] = _e192.y;
        c_4[2u] = _e192.z;
    }
    let _e199 = (*slot);
    if (lightmap_slot == (_e199 + 1i)) {
        let _e202 = c_4;
        param_44 = _e202.xyz;
        let _e204 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_44));
        c_4[0u] = _e204.x;
        c_4[1u] = _e204.y;
        c_4[2u] = _e204.z;
    }
    let _e211 = c_4;
    return _e211;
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
    var phi_1128_: bool;

    let _e223 = (*lower);
    lo_1 = _e223.xyz;
    let _e225 = (*upper);
    hi_1 = _e225.xyz;
    let _e227 = (*ray);
    let _e230 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e227)) / max(abs(_e230), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e234 = lo_1;
    let _e235 = (*eye);
    let _e237 = inv;
    a_1 = ((_e234 - _e235) * _e237);
    let _e239 = hi_1;
    let _e240 = (*eye);
    let _e242 = inv;
    b_1 = ((_e239 - _e240) * _e242);
    let _e244 = a_1;
    let _e245 = b_1;
    nearT = min(_e244, _e245);
    let _e247 = a_1;
    let _e248 = b_1;
    farT = max(_e247, _e248);
    let _e251 = nearT[0u];
    let _e253 = nearT[1u];
    let _e255 = nearT[2u];
    enter = max(0f, max(_e251, max(_e253, _e255)));
    let _e260 = farT[0u];
    let _e262 = farT[1u];
    let _e264 = farT[2u];
    leave = min(1f, min(_e260, min(_e262, _e264)));
    let _e268 = leave;
    let _e269 = enter;
    if (_e268 <= _e269) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e272 = (*lower)[3u];
    let _e274 = scale;
    p_1 = floor((vec4(_e272) / _e274));
    let _e278 = (*upper)[3u];
    let _e280 = scale;
    q_2 = floor((vec4(_e278) / _e280));
    let _e283 = p_1;
    let _e284 = p_1;
    p_1 = ((_e283 - (floor((_e284 / vec4(64f))) * 64f)) / vec4(63f));
    let _e292 = q_2;
    let _e293 = q_2;
    q_2 = ((_e292 - (floor((_e293 / vec4(64f))) * 64f)) / vec4(63f));
    let _e301 = hi_1;
    let _e302 = lo_1;
    extent = ((_e301 - _e302) + vec3<f32>(0f, 0f, 128f));
    let _e305 = lo_1;
    let _e306 = p_1;
    let _e308 = extent;
    lightA = (_e305 + (_e306.xyz * _e308));
    let _e311 = lo_1;
    let _e312 = q_2;
    let _e314 = extent;
    lightB = (_e311 + (_e312.xyz * _e314));
    let _e318 = hi_1[2u];
    let _e320 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e318 - _e320) * 0.4f)));
    let _e325 = (*ray);
    distanceToSurface = max(length(_e325), 0.0001f);
    let _e328 = (*ray);
    let _e329 = distanceToSurface;
    direction = (_e328 / vec3(_e329));
    let _e332 = leave;
    let _e333 = enter;
    strideT = ((_e332 - _e333) * 0.25f);
    let _e336 = distanceToSurface;
    let _e337 = strideT;
    let _e339 = (*extinction);
    stepStops = ((_e336 * _e337) * _e339);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e341 = lo_1;
    let _e342 = (*lamp);
    let _e345 = (*lamp)[3u];
    gridLo = max(_e341, (_e342.xyz - vec3(_e345)));
    let _e349 = hi_1;
    let _e350 = (*lamp);
    let _e353 = (*lamp)[3u];
    gridHi = min(_e349, (_e350.xyz + vec3(_e353)));
    let _e357 = gridHi;
    let _e358 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e357 - _e358), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e362 = i;
        if (_e362 < 4i) {
            let _e364 = (*eye);
            let _e365 = (*ray);
            let _e366 = enter;
            let _e367 = i;
            let _e370 = strideT;
            pos = (_e364 + (_e365 * (_e366 + ((f32(_e367) + 0.5f) * _e370))));
            let _e376 = hi_1[2u];
            let _e378 = pos[2u];
            height = max((_e376 - _e378), 0f);
            let _e381 = pos;
            fold = sin(dot(_e381, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e384 = fold;
            let _e385 = pos;
            let _e387 = fold;
            strata = (_e384 * sin((dot(_e385, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e387)));
            let _e391 = height;
            let _e392 = strata;
            layer = max(0f, (_e391 * (1f + (0.32f * _e392))));
            let _e397 = edge_1;
            let _e398 = layer;
            let _e400 = height;
            let _e406 = strata;
            density = ((smoothstep(0f, _e397, _e398) * (0.78f + (0.42f * min((_e400 / 64f), 1f)))) * (1f + (0.22f * _e406)));
            let _e410 = transmission;
            let _e411 = stepStops;
            let _e413 = density;
            nextT = (_e410 * exp2((-(_e411) * _e413)));
            let _e417 = lightA;
            let _e418 = pos;
            da = (_e417 - _e418);
            let _e420 = lightB;
            let _e421 = pos;
            db = (_e420 - _e421);
            let _e423 = da;
            let _e424 = da;
            fallA = (16384f / (16384f + dot(_e423, _e424)));
            let _e428 = db;
            let _e429 = db;
            fallB = (16384f / (16384f + dot(_e428, _e429)));
            let _e434 = p_1[3u];
            let _e435 = fallA;
            let _e437 = direction;
            let _e438 = da;
            let _e441 = fallA;
            let _e448 = q_2[3u];
            let _e449 = fallB;
            let _e451 = direction;
            let _e452 = db;
            let _e455 = fallB;
            direct = (((_e434 * _e435) * (1f + (((0.65f * dot(_e437, _e438)) * sqrt(_e441)) / 128f))) + ((_e448 * _e449) * (1f + (((0.65f * dot(_e451, _e452)) * sqrt(_e455)) / 128f))));
            let _e463 = p_1[3u];
            let _e465 = q_2[3u];
            let _e469 = direct;
            source = ((1f - (0.12f * max(_e463, _e465))) + (1.1f * _e469));
            let _e472 = transmission;
            let _e473 = nextT;
            let _e475 = source;
            let _e477 = scatter;
            scatter = (_e477 + ((_e472 - _e473) * _e475));
            let _e479 = (*lamp);
            let _e481 = pos;
            toLamp = (_e479.xyz - _e481);
            let _e483 = toLamp;
            let _e484 = toLamp;
            d2_ = dot(_e483, _e484);
            let _e487 = (*lamp)[3u];
            let _e488 = (_e487 > 0f);
            phi_1128_ = _e488;
            if _e488 {
                let _e489 = d2_;
                let _e491 = (*lamp)[3u];
                let _e493 = (*lamp)[3u];
                phi_1128_ = (_e489 < (_e491 * _e493));
            }
            let _e497 = phi_1128_;
            if _e497 {
                let _e498 = pos;
                let _e499 = gridLo;
                let _e501 = gridScale;
                uv_1 = clamp((((_e498 - _e499) * _e501) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e505 = uv_1;
                cell = min(floor(_e505), vec3<f32>(6f, 6f, 1f));
                let _e508 = uv_1;
                let _e509 = cell;
                w = (_e508 - _e509);
                let _e512 = cell[0u];
                x_1 = i32(_e512);
                let _e514 = x_1;
                if (_e514 < 4i) {
                    let _e516 = x_1;
                    let _e519 = (*maskA)[(_e516 & 3i)];
                    local = _e519;
                } else {
                    let _e520 = x_1;
                    let _e523 = (*maskB)[(_e520 & 3i)];
                    local = _e523;
                }
                let _e524 = local;
                a0_ = _e524;
                let _e525 = x_1;
                if (_e525 < 3i) {
                    let _e527 = x_1;
                    let _e531 = (*maskA)[((_e527 + 1i) & 3i)];
                    local_1 = _e531;
                } else {
                    let _e532 = x_1;
                    let _e536 = (*maskB)[((_e532 + 1i) & 3i)];
                    local_1 = _e536;
                }
                let _e537 = local_1;
                a1_ = _e537;
                let _e538 = a0_;
                let _e539 = a1_;
                let _e540 = a0_;
                let _e541 = a1_;
                let _e544 = cell[1u];
                let _e547 = cell[2u];
                packedBits = ((vec4<f32>(_e538, _e539, _e540, _e541) * exp2((-(_e544) - (8f * _e547)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e553 = packedBits;
                bits = floor(_e553);
                let _e555 = bits;
                shifted = floor((_e555 * 0.5f));
                let _e558 = bits;
                let _e559 = shifted;
                let _e562 = shifted;
                let _e563 = shifted;
                let _e569 = w[1u];
                vis = mix((_e558 - (_e559 * 2f)), (_e562 - (floor((_e563 * 0.5f)) * 2f)), vec4(_e569));
                let _e572 = vis;
                let _e574 = vis;
                let _e577 = w[0u];
                slices = mix(_e572.xz, _e574.yw, vec2(_e577));
                let _e581 = slices[0u];
                let _e583 = slices[1u];
                let _e585 = w[2u];
                visibility = mix(_e581, _e583, _e585);
                let _e587 = d2_;
                let _e589 = (*lamp)[3u];
                let _e591 = (*lamp)[3u];
                radial = (1f - (_e587 / (_e589 * _e591)));
                let _e595 = direction;
                let _e596 = toLamp;
                let _e598 = d2_;
                mu = (dot(_e595, _e596) / sqrt((_e598 + 64f)));
                let _e602 = mu;
                denom = (1.2025f - (0.9f * _e602));
                let _e605 = denom;
                let _e606 = denom;
                phase = (0.7975f / (_e605 * sqrt(_e606)));
                let _e610 = transmission;
                let _e611 = nextT;
                let _e613 = visibility;
                let _e615 = radial;
                let _e617 = radial;
                let _e619 = phase;
                let _e621 = shaft;
                shaft = (_e621 + (((((_e610 - _e611) * _e613) * _e615) * _e617) * _e619));
            }
            let _e623 = nextT;
            transmission = _e623;
            continue;
        } else {
            break;
        }
        continuing {
            let _e624 = i;
            i = (_e624 + 1i);
        }
    }
    let _e626 = transmission;
    let _e627 = scatter;
    let _e628 = shaft;
    return vec3<f32>(_e626, _e627, _e628);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;
    var param_47: vec4<f32>;
    var param_48: vec4<f32>;
    var param_49: f32;
    var param_50: vec4<f32>;
    var param_51: vec4<f32>;
    var param_52: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_53: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_57: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_58: vec3<f32>;
    var param_59: vec3<f32>;
    var param_60: vec2<f32>;
    var param_61: f32;
    var fogAmount: f32;
    var phi_1523_: bool;
    var phi_1597_: bool;

    let _e187 = unnamed.fogEyeT[3u];
    if (_e187 > 0f) {
        let _e189 = fog_tex_coord_1;
        let _e191 = unnamed.fogEyeT;
        let _e195 = unnamed.fogEyeT;
        param_45 = _e195.xyz;
        param_46 = (_e189 - _e191.xyz);
        let _e198 = unnamed.fogDistanceVector;
        param_47 = _e198;
        let _e200 = unnamed.fogDepthVector;
        param_48 = _e200;
        let _e203 = unnamed.fogEyeT[3u];
        param_49 = _e203;
        let _e205 = unnamed.fogLamp;
        param_50 = _e205;
        let _e207 = unnamed.fogMaskA;
        param_51 = _e207;
        let _e209 = unnamed.fogMaskB;
        param_52 = _e209;
        let _e210 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_45), (&param_46), (&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52));
        transfer = _e210;
        let _e212 = transfer[0u];
        opacity = (1f - _e212);
        let _e215 = unnamed.fogColor;
        let _e218 = transfer[1u];
        let _e221 = unnamed.fogRgb;
        let _e224 = transfer[2u];
        let _e227 = opacity;
        let _e230 = (((_e215.xyz * _e218) + (_e221.xyz * _e224)) / vec3(max(_e227, 0.000001f)));
        let _e231 = opacity;
        let _e234 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e230.x, _e230.y, _e230.z, (_e231 * _e234));
    } else {
        let _e243 = unnamed.packed_indices[0i][3u];
        let _e249 = unnamed.packed_indices[0i][3u];
        let _e254 = fog_tex_coord_1;
        let _e256 = textureSample(wired_bindless_images[(_e243 & 4095u)], wired_bindless_samplers[((_e249 >> bitcast<u32>(12i)) & 255u)], _e254.xy);
        let _e258 = unnamed.fogColor;
        fog = (_e256 * _e258);
    }
    let _e260 = frag_color0In_1;
    param_53 = _e260.xyz;
    let _e262 = sRGBToLinear_u0028_vf3_u003b((&param_53));
    let _e264 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e262.x, _e262.y, _e262.z, _e264);
    param_54 = 0u;
    let _e269 = frag_tex_coord0_1;
    param_55 = _e269;
    param_56 = 0i;
    let _e270 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor0_ = _e270;
    let _e271 = sampledColor0_;
    let _e272 = frag_color0_;
    color0_ = (_e271 * _e272);
    let _e274 = color0_;
    base = _e274;
    let _e275 = color0_;
    base = _e275;
    let _e276 = base;
    param_57 = _e276.xyz;
    let _e278 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_57));
    base[0u] = _e278.x;
    base[1u] = _e278.y;
    base[2u] = _e278.z;
    phi_1523_ = override_type_3_1;
    if override_type_3_1 {
        let _e286 = unnamed.worldLightParams;
        phi_1523_ = any((_e286.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e291 = phi_1523_;
    if _e291 {
        let _e294 = unnamed.worldLightParams[1u];
        wetness = clamp(_e294, 0f, 1f);
        let _e298 = unnamed.worldLightParams[2u];
        frost = clamp(_e298, 0f, 1f);
        let _e300 = base;
        luminance = dot(_e300.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e303 = wetness;
        let _e305 = base;
        let _e307 = (_e305.xyz * mix(1f, 0.82f, _e303));
        base[0u] = _e307.x;
        base[1u] = _e307.y;
        base[2u] = _e307.z;
        let _e314 = base;
        let _e316 = luminance;
        let _e318 = luminance;
        let _e320 = luminance;
        let _e322 = frost;
        let _e325 = mix(_e314.xyz, vec3<f32>((_e316 * 0.88f), (_e318 * 0.94f), _e320), vec3((_e322 * 0.55f)));
        base[0u] = _e325.x;
        base[1u] = _e325.y;
        base[2u] = _e325.z;
    }
    let _e334 = unnamed.materialFactors[0u];
    if (_e334 >= 0f) {
        let _e337 = unnamed.materialBaseColor;
        let _e338 = base;
        base = (_e338 * _e337);
    }
    let _e343 = unnamed.packed_indices[2i][3u];
    let _e345 = ((_e343 != 0u) && override_type_3_2);
    phi_1597_ = _e345;
    if _e345 {
        let _e346 = textureDimensions(gtaoMap, 0i);
        phi_1597_ = (vec2<i32>(_e346).x > 8i);
    }
    let _e351 = phi_1597_;
    if _e351 {
        let _e352 = sampledColor0_;
        tint_1 = _e352.xyz;
        let _e354 = sampledColor0_;
        baked_1 = _e354.xyz;
        let _e356 = gl_FragCoord_1;
        let _e359 = textureLoad(gtaoMap, vec2<i32>(_e356.xy), 0i);
        let _e360 = tint_1;
        param_58 = _e360;
        let _e361 = baked_1;
        param_59 = _e361;
        param_60 = _e359.xy;
        let _e364 = gl_FragCoord_1[3u];
        param_61 = _e364;
        let _e365 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_58), (&param_59), (&param_60), (&param_61));
        let _e366 = base;
        let _e368 = (_e366.xyz * _e365);
        base[0u] = _e368.x;
        base[1u] = _e368.y;
        base[2u] = _e368.z;
    }
    let _e375 = color0_;
    let _e378 = unnamed.emissionRadiance;
    let _e381 = base;
    let _e383 = (_e381.xyz + (_e375.xyz * _e378.xyz));
    base[0u] = _e383.x;
    base[1u] = _e383.y;
    base[2u] = _e383.z;
    let _e390 = wired_advanced_fog_enabled_u0028_();
    if _e390 {
        let _e391 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e391;
        if override_type_3_3 {
            let _e392 = fogAmount;
            let _e394 = base;
            let _e396 = (_e394.xyz * (1f - _e392));
            base[0u] = _e396.x;
            base[1u] = _e396.y;
            base[2u] = _e396.z;
        } else {
            if override_type_3_4 {
                let _e403 = fogAmount;
                let _e405 = base;
                base = (_e405 * (1f - _e403));
            } else {
                if override_type_3_5 {
                    let _e407 = fogAmount;
                    let _e410 = base[3u];
                    base[3u] = (_e410 * (1f - _e407));
                } else {
                    let _e413 = base;
                    let _e416 = unnamed.advancedFogColorDensity;
                    let _e418 = fogAmount;
                    let _e420 = mix(_e413.xyz, _e416.xyz, vec3(_e418));
                    base[0u] = _e420.x;
                    base[1u] = _e420.y;
                    base[2u] = _e420.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e427 = base;
            let _e430 = fog[3u];
            let _e432 = (_e427.xyz * (1f - _e430));
            base[0u] = _e432.x;
            base[1u] = _e432.y;
            base[2u] = _e432.z;
        } else {
            if override_type_3_7 {
                let _e439 = base;
                let _e441 = fog[3u];
                base = (_e439 * (1f - _e441));
            } else {
                if override_type_3_8 {
                    let _e445 = base[3u];
                    let _e447 = fog[3u];
                    base[3u] = (_e445 * (1f - _e447));
                } else {
                    let _e451 = base;
                    let _e452 = fog;
                    let _e454 = fog[3u];
                    base = mix(_e451, _e452, vec4(_e454));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e458 = base[3u];
        if (_e458 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e460 = base;
            let _e462 = base;
            if (dot(_e460.xyz, _e462.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e466 = base;
    out_color = _e466;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
