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
override override_type_3_12: bool = (lightmap_slot != 0i);
override override_type_3_13: bool = (lightmap_slot == 1i);
override override_type_3_14: bool = (lightmap_slot == 2i);
override override_type_3_15: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_3_16: bool = (acff == 1i);
override override_type_3_17: bool = (acff == 2i);
override override_type_3_18: bool = (acff == 3i);
override override_type_3_19: bool = (acff == 1i);
override override_type_3_20: bool = (acff == 2i);
override override_type_3_21: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_22: bool = (discard_mode == 1i);
override override_type_3_23: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e176 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e176 + 0.5f));
    let _e181 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e183 = fogType;
    let _e186 = fogType;
    return (((_e181 > 0.5f) && (_e183 >= 1i)) && (_e186 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e176 = wired_advanced_fog_enabled_u0028_();
    if !(_e176) {
        return 0f;
    }
    let _e179 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e179, 0.000001f));
    let _e184 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e184 + 0.5f));
    let _e187 = fogType_1;
    if (_e187 == 1i) {
        let _e191 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e191 <= 0f) {
            return 0f;
        }
        let _e193 = viewDepth;
        let _e196 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e193 / _e196), 0f, 1f);
    }
    let _e201 = unnamed.advancedFogColorDensity[3u];
    let _e203 = viewDepth;
    opticalDepth = (max(_e201, 0f) * _e203);
    let _e205 = fogType_1;
    if (_e205 == 2i) {
        let _e207 = opticalDepth;
        return clamp((1f - exp(-(_e207))), 0f, 1f);
    }
    let _e212 = opticalDepth;
    let _e213 = opticalDepth;
    return clamp((1f - exp(-((_e212 * _e213)))), 0f, 1f);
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

    let _e186 = (*hist)[1u];
    let _e187 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e186 * _e187) - 1f))));
    let _e194 = (*hist)[0u];
    raw = clamp(_e194, 0f, 1f);
    let _e196 = raw;
    let _e197 = raw;
    let _e201 = confidence;
    v = mix(1f, (_e196 * (0.35f + (0.65f * _e197))), _e201);
    let _e203 = (*tint);
    c = clamp(_e203, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e205 = c;
    let _e208 = v;
    let _e210 = c;
    let _e214 = v;
    let _e216 = c;
    let _e220 = v;
    bounce = (((((((((_e205 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e208) - (_e210 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e214) + (_e216 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e220);
    let _e222 = (*baked);
    light = dot(_e222, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e224 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e224)));
    let _e228 = weight;
    let _e230 = v;
    let _e232 = v;
    gain = (1f - (((0.72f * _e228) * _e230) * (1f - _e232)));
    let _e236 = gain;
    let _e237 = bounce;
    let _e238 = v;
    let _e241 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e237, vec3(_e238), vec3<f32>(1f, 1f, 1f)), vec3(_e241)) * _e236);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e176 = (*shell);
    filtered = (1f + ((_e176 - 1f) * 0.35f));
    let _e180 = (*opaque);
    let _e181 = filtered;
    let _e183 = (*opaque);
    let _e184 = filtered;
    return select(_e184, _e183, (_e180 < _e181));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_366_: bool;

    let _e179 = (*receiver);
    let _e180 = (*bias);
    z = (_e179 - _e180);
    let _e182 = (*modelDepth);
    let _e183 = z;
    let _e184 = (_e182 >= _e183);
    phi_366_ = _e184;
    if !(_e184) {
        let _e186 = (*worldDepth);
        let _e187 = (*modelDepth);
        let _e189 = (*worldDepth);
        let _e190 = z;
        phi_366_ = ((_e186 > _e187) && (_e189 < _e190));
    }
    let _e194 = phi_366_;
    if _e194 {
        return 1f;
    }
    let _e195 = (*receiver);
    let _e196 = (*modelDepth);
    gap = ((_e195 - _e196) * 8192f);
    let _e199 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e199)));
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

    let _e209 = (*receiver_1);
    let _e210 = (*bias_1);
    z_1 = (_e209 - _e210);
    let _e212 = (*d00_);
    let _e213 = (*d10_);
    let _e215 = (*d01_);
    let _e216 = (*d11_);
    let _e219 = z_1;
    if (min(min(_e212, _e213), min(_e215, _e216)) >= _e219) {
        return 1f;
    }
    let _e221 = (*worldDepth_1);
    param = _e221;
    let _e222 = (*d00_);
    param_1 = _e222;
    let _e223 = (*receiver_1);
    param_2 = _e223;
    let _e224 = (*bias_1);
    param_3 = _e224;
    let _e225 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e225;
    let _e226 = (*worldDepth_1);
    param_4 = _e226;
    let _e227 = (*d10_);
    param_5 = _e227;
    let _e228 = (*receiver_1);
    param_6 = _e228;
    let _e229 = (*bias_1);
    param_7 = _e229;
    let _e230 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e230;
    let _e231 = (*worldDepth_1);
    param_8 = _e231;
    let _e232 = (*d01_);
    param_9 = _e232;
    let _e233 = (*receiver_1);
    param_10 = _e233;
    let _e234 = (*bias_1);
    param_11 = _e234;
    let _e235 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e235;
    let _e236 = (*worldDepth_1);
    param_12 = _e236;
    let _e237 = (*d11_);
    param_13 = _e237;
    let _e238 = (*receiver_1);
    param_14 = _e238;
    let _e239 = (*bias_1);
    param_15 = _e239;
    let _e240 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e240;
    let _e241 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e241);
    let _e243 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e243);
    let _e245 = a;
    let _e246 = b;
    let _e247 = a;
    let _e249 = (*x);
    row0_ = (_e245 + ((_e246 - _e247) * _e249));
    let _e252 = c_1;
    let _e253 = d;
    let _e254 = c_1;
    let _e256 = (*x);
    row1_ = (_e252 + ((_e253 - _e254) * _e256));
    let _e259 = row0_;
    let _e260 = row1_;
    let _e261 = row0_;
    let _e263 = (*y);
    mean = (_e259 + ((_e260 - _e261) * _e263));
    let _e266 = a;
    let _e267 = a;
    let _e269 = b;
    let _e270 = b;
    let _e272 = a;
    let _e273 = a;
    let _e276 = (*x);
    sq0_ = ((_e266 * _e267) + (((_e269 * _e270) - (_e272 * _e273)) * _e276));
    let _e279 = c_1;
    let _e280 = c_1;
    let _e282 = d;
    let _e283 = d;
    let _e285 = c_1;
    let _e286 = c_1;
    let _e289 = (*x);
    sq1_ = ((_e279 * _e280) + (((_e282 * _e283) - (_e285 * _e286)) * _e289));
    let _e292 = sq0_;
    let _e293 = sq1_;
    let _e294 = sq0_;
    let _e296 = (*y);
    let _e299 = mean;
    let _e300 = mean;
    variance = ((_e292 + ((_e293 - _e294) * _e296)) - (_e299 * _e300));
    let _e303 = mean;
    let _e304 = variance;
    return (_e303 - (1.75f * _e304));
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

    let _e187 = (*q);
    let _e193 = textureLoad(shadowMap, vec2<i32>(_e187.x, _e187.y), i32(_e187.z), 0i);
    let _e194 = (*q);
    let _e195 = (_e194 + vec3<i32>(1i, 0i, 0i));
    let _e201 = textureLoad(shadowMap, vec2<i32>(_e195.x, _e195.y), i32(_e195.z), 0i);
    let _e202 = (*q);
    let _e203 = (_e202 + vec3<i32>(0i, 1i, 0i));
    let _e209 = textureLoad(shadowMap, vec2<i32>(_e203.x, _e203.y), i32(_e203.z), 0i);
    let _e210 = (*q);
    let _e211 = (_e210 + vec3<i32>(1i, 1i, 0i));
    let _e217 = textureLoad(shadowMap, vec2<i32>(_e211.x, _e211.y), i32(_e211.z), 0i);
    let _e218 = (*world);
    param_16 = _e218;
    param_17 = _e193.x;
    param_18 = _e201.x;
    param_19 = _e209.x;
    param_20 = _e217.x;
    let _e224 = (*f)[0u];
    param_21 = _e224;
    let _e226 = (*f)[1u];
    param_22 = _e226;
    let _e227 = (*z_2);
    param_23 = _e227;
    let _e228 = (*bias_2);
    param_24 = _e228;
    let _e229 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e229;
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
        let _e198 = c_2;
        if (_e198 < 3i) {
            let _e200 = c_2;
            let _e203 = unnamed.cascadeMVP[_e200];
            let _e204 = (*worldPos);
            p = (_e203 * vec4<f32>(_e204.x, _e204.y, _e204.z, 1f)).xyz;
            let _e212 = p[0u];
            let _e215 = p[1u];
            let _e218 = (max(abs(_e212), abs(_e215)) >= 0.99f);
            phi_618_ = _e218;
            if !(_e218) {
                let _e221 = p[2u];
                phi_618_ = (_e221 <= 0f);
            }
            let _e224 = phi_618_;
            phi_625_ = _e224;
            if !(_e224) {
                let _e227 = p[2u];
                phi_625_ = (_e227 >= 1f);
            }
            let _e230 = phi_625_;
            if _e230 {
                continue;
            }
            let _e231 = c_2;
            (*outCascade) = _e231;
            let _e232 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e232).y;
            let _e235 = p;
            let _e239 = edge;
            texel = ((_e235.xy + vec2(1f)) * (0.5f * f32(_e239)));
            let _e243 = texel;
            let _e244 = vec2<i32>(_e243);
            let _e245 = c_2;
            let _e248 = vec3<i32>(_e244.x, _e244.y, _e245);
            let _e254 = textureLoad(shadowMap, vec2<i32>(_e248.x, _e248.y), i32(_e248.z), 0i);
            world_1 = _e254.x;
            let _e256 = texel;
            let _e259 = vec2<i32>((_e256 - vec2(0.5f)));
            let _e260 = c_2;
            let _e264 = edge;
            q_1 = (vec3<i32>(_e259.x, _e259.y, _e260) + vec3<i32>(_e264, 0i, 0i));
            let _e267 = texel;
            f_1 = fract((_e267 - vec2(0.5f)));
            let _e271 = c_2;
            let _e272 = c_2;
            bias_3 = ((1.5f + (f32((_e271 * _e272)) * 2f)) / 8192f);
            let _e278 = q_1;
            param_25 = _e278;
            let _e279 = f_1;
            param_26 = _e279;
            let _e280 = world_1;
            param_27 = _e280;
            let _e282 = p[2u];
            param_28 = _e282;
            let _e283 = bias_3;
            param_29 = _e283;
            let _e284 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e284;
            let _e287 = unnamed.cascadeSplits[3u];
            if (_e287 <= 0f) {
                let _e289 = opaque_1;
                return _e289;
            }
            let _e290 = q_1;
            let _e291 = edge;
            param_30 = (_e290 + vec3<i32>(_e291, 0i, 0i));
            let _e294 = f_1;
            param_31 = _e294;
            let _e295 = world_1;
            param_32 = _e295;
            let _e297 = p[2u];
            param_33 = _e297;
            let _e298 = bias_3;
            param_34 = _e298;
            let _e299 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e299;
            let _e300 = opaque_1;
            param_35 = _e300;
            let _e301 = shell_1;
            param_36 = _e301;
            let _e302 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e302;
        } else {
            break;
        }
        continuing {
            let _e303 = c_2;
            c_2 = (_e303 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e179 = (*rgb);
    let _e180 = shadowData_1;
    param_37 = _e180.xyz;
    let _e183 = shadowData_1[3u];
    param_38 = _e183;
    let _e184 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e185 = param_39;
    ignoredCascade = _e185;
    return (_e179 * _e184);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e174 = (*staticLighting);
    return (_e174 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;

    param_40 = lightmap_slot;
    let _e181 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e181) {
        let _e183 = (*rgb_1);
        return _e183;
    }
    if override_type_3_ {
        let _e184 = (*rgb_1);
        param_41 = _e184;
        let _e185 = frag_tex_coord0_1;
        param_42 = _e185;
        let _e186 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e186;
    }
    if override_type_3_1 {
        let _e187 = (*rgb_1);
        param_43 = _e187;
        let _e188 = frag_tex_coord1_1;
        param_44 = _e188;
        let _e189 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e189;
    }
    if override_type_3_2 {
        let _e190 = (*rgb_1);
        param_45 = _e190;
        let _e191 = frag_tex_coord2_1;
        param_46 = _e191;
        let _e192 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e192;
    }
    let _e193 = (*rgb_1);
    return _e193;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e176 = (*rgb_2);
    let _e179 = unnamed.worldLightParams[0u];
    boosted = (_e176 * _e179);
    let _e182 = boosted[0u];
    let _e184 = boosted[1u];
    let _e186 = boosted[2u];
    peak = max(_e182, max(_e184, _e186));
    let _e189 = peak;
    if (_e189 > 1f) {
        let _e191 = peak;
        let _e192 = boosted;
        boosted = (_e192 / vec3(_e191));
    }
    let _e195 = boosted;
    return _e195;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e177 = (*c_3);
    (*c_3) = max(_e177, vec3<f32>(0f, 0f, 0f));
    let _e179 = (*c_3);
    cutoff = (_e179 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e181 = (*c_3);
    lo = (_e181 / vec3(12.92f));
    let _e184 = (*c_3);
    hi = pow(((_e184 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e189 = hi;
    let _e190 = lo;
    let _e191 = cutoff;
    return mix(_e189, _e190, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e191));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e179 = (*role);
    let _e181 = (*role);
    let _e186 = unnamed.packed_indices[(_e179 / 4u)][(_e181 % 4u)];
    let _e189 = (*role);
    let _e191 = (*role);
    let _e196 = unnamed.packed_indices[(_e189 / 4u)][(_e191 % 4u)];
    let _e201 = (*uv);
    let _e202 = textureSample(wired_bindless_images[(_e186 & 4095u)], wired_bindless_samplers[((_e196 >> bitcast<u32>(12i)) & 255u)], _e201);
    c_4 = _e202;
    let _e203 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e203))) == 0i) {
        let _e208 = c_4;
        param_47 = _e208.xyz;
        let _e210 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e210.x;
        c_4[1u] = _e210.y;
        c_4[2u] = _e210.z;
    }
    let _e217 = (*slot);
    if (lightmap_slot == (_e217 + 1i)) {
        let _e220 = c_4;
        param_48 = _e220.xyz;
        let _e222 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e222.x;
        c_4[1u] = _e222.y;
        c_4[2u] = _e222.z;
    }
    let _e229 = c_4;
    return _e229;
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
    var phi_1148_: bool;

    let _e241 = (*lower);
    lo_1 = _e241.xyz;
    let _e243 = (*upper);
    hi_1 = _e243.xyz;
    let _e245 = (*ray);
    let _e248 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e245)) / max(abs(_e248), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e252 = lo_1;
    let _e253 = (*eye);
    let _e255 = inv;
    a_1 = ((_e252 - _e253) * _e255);
    let _e257 = hi_1;
    let _e258 = (*eye);
    let _e260 = inv;
    b_1 = ((_e257 - _e258) * _e260);
    let _e262 = a_1;
    let _e263 = b_1;
    nearT = min(_e262, _e263);
    let _e265 = a_1;
    let _e266 = b_1;
    farT = max(_e265, _e266);
    let _e269 = nearT[0u];
    let _e271 = nearT[1u];
    let _e273 = nearT[2u];
    enter = max(0f, max(_e269, max(_e271, _e273)));
    let _e278 = farT[0u];
    let _e280 = farT[1u];
    let _e282 = farT[2u];
    leave = min(1f, min(_e278, min(_e280, _e282)));
    let _e286 = leave;
    let _e287 = enter;
    if (_e286 <= _e287) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e290 = (*lower)[3u];
    let _e292 = scale;
    p_1 = floor((vec4(_e290) / _e292));
    let _e296 = (*upper)[3u];
    let _e298 = scale;
    q_2 = floor((vec4(_e296) / _e298));
    let _e301 = p_1;
    let _e302 = p_1;
    p_1 = ((_e301 - (floor((_e302 / vec4(64f))) * 64f)) / vec4(63f));
    let _e310 = q_2;
    let _e311 = q_2;
    q_2 = ((_e310 - (floor((_e311 / vec4(64f))) * 64f)) / vec4(63f));
    let _e319 = hi_1;
    let _e320 = lo_1;
    extent = ((_e319 - _e320) + vec3<f32>(0f, 0f, 128f));
    let _e323 = lo_1;
    let _e324 = p_1;
    let _e326 = extent;
    lightA = (_e323 + (_e324.xyz * _e326));
    let _e329 = lo_1;
    let _e330 = q_2;
    let _e332 = extent;
    lightB = (_e329 + (_e330.xyz * _e332));
    let _e336 = hi_1[2u];
    let _e338 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e336 - _e338) * 0.4f)));
    let _e343 = (*ray);
    distanceToSurface = max(length(_e343), 0.0001f);
    let _e346 = (*ray);
    let _e347 = distanceToSurface;
    direction = (_e346 / vec3(_e347));
    let _e350 = leave;
    let _e351 = enter;
    strideT = ((_e350 - _e351) * 0.25f);
    let _e354 = distanceToSurface;
    let _e355 = strideT;
    let _e357 = (*extinction);
    stepStops = ((_e354 * _e355) * _e357);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e359 = lo_1;
    let _e360 = (*lamp);
    let _e363 = (*lamp)[3u];
    gridLo = max(_e359, (_e360.xyz - vec3(_e363)));
    let _e367 = hi_1;
    let _e368 = (*lamp);
    let _e371 = (*lamp)[3u];
    gridHi = min(_e367, (_e368.xyz + vec3(_e371)));
    let _e375 = gridHi;
    let _e376 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e375 - _e376), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e380 = i;
        if (_e380 < 4i) {
            let _e382 = (*eye);
            let _e383 = (*ray);
            let _e384 = enter;
            let _e385 = i;
            let _e388 = strideT;
            pos = (_e382 + (_e383 * (_e384 + ((f32(_e385) + 0.5f) * _e388))));
            let _e394 = hi_1[2u];
            let _e396 = pos[2u];
            height = max((_e394 - _e396), 0f);
            let _e399 = pos;
            fold = sin(dot(_e399, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e402 = fold;
            let _e403 = pos;
            let _e405 = fold;
            strata = (_e402 * sin((dot(_e403, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e405)));
            let _e409 = height;
            let _e410 = strata;
            layer = max(0f, (_e409 * (1f + (0.32f * _e410))));
            let _e415 = edge_1;
            let _e416 = layer;
            let _e418 = height;
            let _e424 = strata;
            density = ((smoothstep(0f, _e415, _e416) * (0.78f + (0.42f * min((_e418 / 64f), 1f)))) * (1f + (0.22f * _e424)));
            let _e428 = transmission;
            let _e429 = stepStops;
            let _e431 = density;
            nextT = (_e428 * exp2((-(_e429) * _e431)));
            let _e435 = lightA;
            let _e436 = pos;
            da = (_e435 - _e436);
            let _e438 = lightB;
            let _e439 = pos;
            db = (_e438 - _e439);
            let _e441 = da;
            let _e442 = da;
            fallA = (16384f / (16384f + dot(_e441, _e442)));
            let _e446 = db;
            let _e447 = db;
            fallB = (16384f / (16384f + dot(_e446, _e447)));
            let _e452 = p_1[3u];
            let _e453 = fallA;
            let _e455 = direction;
            let _e456 = da;
            let _e459 = fallA;
            let _e466 = q_2[3u];
            let _e467 = fallB;
            let _e469 = direction;
            let _e470 = db;
            let _e473 = fallB;
            direct = (((_e452 * _e453) * (1f + (((0.65f * dot(_e455, _e456)) * sqrt(_e459)) / 128f))) + ((_e466 * _e467) * (1f + (((0.65f * dot(_e469, _e470)) * sqrt(_e473)) / 128f))));
            let _e481 = p_1[3u];
            let _e483 = q_2[3u];
            let _e487 = direct;
            source = ((1f - (0.12f * max(_e481, _e483))) + (1.1f * _e487));
            let _e490 = transmission;
            let _e491 = nextT;
            let _e493 = source;
            let _e495 = scatter;
            scatter = (_e495 + ((_e490 - _e491) * _e493));
            let _e497 = (*lamp);
            let _e499 = pos;
            toLamp = (_e497.xyz - _e499);
            let _e501 = toLamp;
            let _e502 = toLamp;
            d2_ = dot(_e501, _e502);
            let _e505 = (*lamp)[3u];
            let _e506 = (_e505 > 0f);
            phi_1148_ = _e506;
            if _e506 {
                let _e507 = d2_;
                let _e509 = (*lamp)[3u];
                let _e511 = (*lamp)[3u];
                phi_1148_ = (_e507 < (_e509 * _e511));
            }
            let _e515 = phi_1148_;
            if _e515 {
                let _e516 = pos;
                let _e517 = gridLo;
                let _e519 = gridScale;
                uv_1 = clamp((((_e516 - _e517) * _e519) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e523 = uv_1;
                cell = min(floor(_e523), vec3<f32>(6f, 6f, 1f));
                let _e526 = uv_1;
                let _e527 = cell;
                w = (_e526 - _e527);
                let _e530 = cell[0u];
                x_1 = i32(_e530);
                let _e532 = x_1;
                if (_e532 < 4i) {
                    let _e534 = x_1;
                    let _e537 = (*maskA)[(_e534 & 3i)];
                    local = _e537;
                } else {
                    let _e538 = x_1;
                    let _e541 = (*maskB)[(_e538 & 3i)];
                    local = _e541;
                }
                let _e542 = local;
                a0_ = _e542;
                let _e543 = x_1;
                if (_e543 < 3i) {
                    let _e545 = x_1;
                    let _e549 = (*maskA)[((_e545 + 1i) & 3i)];
                    local_1 = _e549;
                } else {
                    let _e550 = x_1;
                    let _e554 = (*maskB)[((_e550 + 1i) & 3i)];
                    local_1 = _e554;
                }
                let _e555 = local_1;
                a1_ = _e555;
                let _e556 = a0_;
                let _e557 = a1_;
                let _e558 = a0_;
                let _e559 = a1_;
                let _e562 = cell[1u];
                let _e565 = cell[2u];
                packedBits = ((vec4<f32>(_e556, _e557, _e558, _e559) * exp2((-(_e562) - (8f * _e565)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e571 = packedBits;
                bits = floor(_e571);
                let _e573 = bits;
                shifted = floor((_e573 * 0.5f));
                let _e576 = bits;
                let _e577 = shifted;
                let _e580 = shifted;
                let _e581 = shifted;
                let _e587 = w[1u];
                vis = mix((_e576 - (_e577 * 2f)), (_e580 - (floor((_e581 * 0.5f)) * 2f)), vec4(_e587));
                let _e590 = vis;
                let _e592 = vis;
                let _e595 = w[0u];
                slices = mix(_e590.xz, _e592.yw, vec2(_e595));
                let _e599 = slices[0u];
                let _e601 = slices[1u];
                let _e603 = w[2u];
                visibility = mix(_e599, _e601, _e603);
                let _e605 = d2_;
                let _e607 = (*lamp)[3u];
                let _e609 = (*lamp)[3u];
                radial = (1f - (_e605 / (_e607 * _e609)));
                let _e613 = direction;
                let _e614 = toLamp;
                let _e616 = d2_;
                mu = (dot(_e613, _e614) / sqrt((_e616 + 64f)));
                let _e620 = mu;
                denom = (1.2025f - (0.9f * _e620));
                let _e623 = denom;
                let _e624 = denom;
                phase = (0.7975f / (_e623 * sqrt(_e624)));
                let _e628 = transmission;
                let _e629 = nextT;
                let _e631 = visibility;
                let _e633 = radial;
                let _e635 = radial;
                let _e637 = phase;
                let _e639 = shaft;
                shaft = (_e639 + (((((_e628 - _e629) * _e631) * _e633) * _e635) * _e637));
            }
            let _e641 = nextT;
            transmission = _e641;
            continue;
        } else {
            break;
        }
        continuing {
            let _e642 = i;
            i = (_e642 + 1i);
        }
    }
    let _e644 = transmission;
    let _e645 = scatter;
    let _e646 = shaft;
    return vec3<f32>(_e644, _e645, _e646);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec4<f32>;
    var param_52: vec4<f32>;
    var param_53: f32;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_57: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_58: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_59: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor1_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var sampledColor2_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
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
    var param_69: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_70: vec3<f32>;
    var param_71: vec3<f32>;
    var param_72: vec2<f32>;
    var param_73: f32;
    var fogAmount: f32;
    var phi_1805_: bool;
    var phi_1879_: bool;

    let _e231 = unnamed.fogEyeT[3u];
    if (_e231 > 0f) {
        let _e233 = fog_tex_coord_1;
        let _e235 = unnamed.fogEyeT;
        let _e239 = unnamed.fogEyeT;
        param_49 = _e239.xyz;
        param_50 = (_e233 - _e235.xyz);
        let _e242 = unnamed.fogDistanceVector;
        param_51 = _e242;
        let _e244 = unnamed.fogDepthVector;
        param_52 = _e244;
        let _e247 = unnamed.fogEyeT[3u];
        param_53 = _e247;
        let _e249 = unnamed.fogLamp;
        param_54 = _e249;
        let _e251 = unnamed.fogMaskA;
        param_55 = _e251;
        let _e253 = unnamed.fogMaskB;
        param_56 = _e253;
        let _e254 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56));
        transfer = _e254;
        let _e256 = transfer[0u];
        opacity = (1f - _e256);
        let _e259 = unnamed.fogColor;
        let _e262 = transfer[1u];
        let _e265 = unnamed.fogRgb;
        let _e268 = transfer[2u];
        let _e271 = opacity;
        let _e274 = (((_e259.xyz * _e262) + (_e265.xyz * _e268)) / vec3(max(_e271, 0.000001f)));
        let _e275 = opacity;
        let _e278 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e274.x, _e274.y, _e274.z, (_e275 * _e278));
    } else {
        let _e287 = unnamed.packed_indices[0i][3u];
        let _e293 = unnamed.packed_indices[0i][3u];
        let _e298 = fog_tex_coord_1;
        let _e300 = textureSample(wired_bindless_images[(_e287 & 4095u)], wired_bindless_samplers[((_e293 >> bitcast<u32>(12i)) & 255u)], _e298.xy);
        let _e302 = unnamed.fogColor;
        fog = (_e300 * _e302);
    }
    let _e304 = frag_color0In_1;
    param_57 = _e304.xyz;
    let _e306 = sRGBToLinear_u0028_vf3_u003b((&param_57));
    let _e308 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e306.x, _e306.y, _e306.z, _e308);
    let _e313 = frag_color1In_1;
    param_58 = _e313.xyz;
    let _e315 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e317 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e315.x, _e315.y, _e315.z, _e317);
    let _e322 = frag_color2In_1;
    param_59 = _e322.xyz;
    let _e324 = sRGBToLinear_u0028_vf3_u003b((&param_59));
    let _e326 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e324.x, _e324.y, _e324.z, _e326);
    param_60 = 0u;
    let _e331 = frag_tex_coord0_1;
    param_61 = _e331;
    param_62 = 0i;
    let _e332 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor0_ = _e332;
    param_63 = 1u;
    let _e333 = frag_tex_coord1_1;
    param_64 = _e333;
    param_65 = 1i;
    let _e334 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor1_ = _e334;
    param_66 = 2u;
    let _e335 = frag_tex_coord2_1;
    param_67 = _e335;
    param_68 = 2i;
    let _e336 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor2_ = _e336;
    let _e337 = sampledColor0_;
    let _e338 = frag_color0_;
    color0_ = (_e337 * _e338);
    if override_type_3_5 {
        let _e340 = sampledColor1_;
        let _e341 = frag_color1_;
        color1_ = (_e340 * _e341);
        let _e343 = sampledColor2_;
        let _e344 = frag_color2_;
        color2_ = (_e343 * _e344);
        let _e346 = color0_;
        let _e348 = color1_;
        let _e351 = color2_;
        let _e353 = ((_e346.xyz + _e348.xyz) + _e351.xyz);
        let _e355 = color0_[3u];
        let _e357 = color1_[3u];
        let _e360 = color2_[3u];
        base = vec4<f32>(_e353.x, _e353.y, _e353.z, ((_e355 * _e357) * _e360));
    } else {
        if override_type_3_6 {
            let _e366 = sampledColor1_;
            let _e367 = frag_color1_;
            color1_1 = (_e366 * _e367);
            let _e369 = sampledColor2_;
            let _e370 = frag_color2_;
            color2_1 = (_e369 * _e370);
            let _e373 = color0_[3u];
            let _e374 = color0_;
            color0_ = (_e374 * _e373);
            let _e377 = color1_1[3u];
            let _e378 = color1_1;
            color1_1 = (_e378 * _e377);
            let _e381 = color2_1[3u];
            let _e382 = color2_1;
            color2_1 = (_e382 * _e381);
            let _e384 = color0_;
            let _e386 = color1_1;
            let _e389 = color2_1;
            let _e391 = ((_e384.xyz + _e386.xyz) + _e389.xyz);
            let _e393 = color0_[3u];
            let _e395 = color1_1[3u];
            let _e398 = color2_1[3u];
            base = vec4<f32>(_e391.x, _e391.y, _e391.z, ((_e393 * _e395) * _e398));
        } else {
            if override_type_3_7 {
                let _e404 = sampledColor1_;
                let _e405 = frag_color1_;
                color1_2 = (_e404 * _e405);
                let _e407 = sampledColor2_;
                let _e408 = frag_color2_;
                color2_2 = (_e407 * _e408);
                let _e411 = color0_[3u];
                let _e413 = color0_;
                color0_ = (_e413 * (1f - _e411));
                let _e416 = color1_2[3u];
                let _e418 = color1_2;
                color1_2 = (_e418 * (1f - _e416));
                let _e421 = color2_2[3u];
                let _e423 = color2_2;
                color2_2 = (_e423 * (1f - _e421));
                let _e425 = color0_;
                let _e427 = color1_2;
                let _e430 = color2_2;
                let _e432 = ((_e425.xyz + _e427.xyz) + _e430.xyz);
                let _e434 = color0_[3u];
                let _e436 = color1_2[3u];
                let _e439 = color2_2[3u];
                base = vec4<f32>(_e432.x, _e432.y, _e432.z, ((_e434 * _e436) * _e439));
            } else {
                if override_type_3_8 {
                    let _e445 = sampledColor1_;
                    let _e446 = frag_color1_;
                    color1_3 = (_e445 * _e446);
                    let _e448 = sampledColor2_;
                    let _e449 = frag_color2_;
                    color2_3 = (_e448 * _e449);
                    let _e451 = color0_;
                    let _e452 = color1_3;
                    let _e454 = color1_3[3u];
                    let _e457 = color2_3;
                    let _e459 = color2_3[3u];
                    base = mix(mix(_e451, _e452, vec4(_e454)), _e457, vec4(_e459));
                } else {
                    if override_type_3_9 {
                        let _e462 = sampledColor1_;
                        let _e463 = frag_color1_;
                        color1_4 = (_e462 * _e463);
                        let _e465 = sampledColor2_;
                        let _e466 = frag_color2_;
                        color2_4 = (_e465 * _e466);
                        let _e468 = color2_4;
                        let _e469 = color1_4;
                        let _e470 = color0_;
                        let _e472 = color1_4[3u];
                        let _e476 = color2_4[3u];
                        base = mix(_e468, mix(_e469, _e470, vec4(_e472)), vec4(_e476));
                    } else {
                        if override_type_3_10 {
                            let _e479 = sampledColor1_;
                            let _e480 = frag_color1_;
                            color1_5 = (_e479 * _e480);
                            let _e482 = sampledColor2_;
                            let _e483 = frag_color2_;
                            color2_5 = (_e482 * _e483);
                            let _e485 = color2_5;
                            let _e487 = color2_5[3u];
                            let _e490 = color1_5;
                            let _e492 = color1_5[3u];
                            let _e496 = color0_;
                            base = (((_e485 + vec4(_e487)) * (_e490 + vec4(_e492))) * _e496);
                        } else {
                            let _e498 = sampledColor1_;
                            let _e499 = frag_color1_;
                            color1_6 = (_e498 * _e499);
                            let _e501 = sampledColor2_;
                            let _e502 = frag_color2_;
                            color2_6 = (_e501 * _e502);
                            let _e504 = color0_;
                            let _e506 = color1_6;
                            let _e509 = color2_6;
                            let _e511 = ((_e504.xyz * _e506.xyz) * _e509.xyz);
                            base[0u] = _e511.x;
                            base[1u] = _e511.y;
                            base[2u] = _e511.z;
                            let _e519 = color0_[3u];
                            let _e521 = color1_6[3u];
                            let _e524 = color2_6[3u];
                            base[3u] = ((_e519 * _e521) * _e524);
                        }
                    }
                }
            }
        }
    }
    let _e527 = base;
    param_69 = _e527.xyz;
    let _e529 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_69));
    base[0u] = _e529.x;
    base[1u] = _e529.y;
    base[2u] = _e529.z;
    phi_1805_ = override_type_3_11;
    if override_type_3_11 {
        let _e537 = unnamed.worldLightParams;
        phi_1805_ = any((_e537.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e542 = phi_1805_;
    if _e542 {
        let _e545 = unnamed.worldLightParams[1u];
        wetness = clamp(_e545, 0f, 1f);
        let _e549 = unnamed.worldLightParams[2u];
        frost = clamp(_e549, 0f, 1f);
        let _e551 = base;
        luminance = dot(_e551.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e554 = wetness;
        let _e556 = base;
        let _e558 = (_e556.xyz * mix(1f, 0.82f, _e554));
        base[0u] = _e558.x;
        base[1u] = _e558.y;
        base[2u] = _e558.z;
        let _e565 = base;
        let _e567 = luminance;
        let _e569 = luminance;
        let _e571 = luminance;
        let _e573 = frost;
        let _e576 = mix(_e565.xyz, vec3<f32>((_e567 * 0.88f), (_e569 * 0.94f), _e571), vec3((_e573 * 0.55f)));
        base[0u] = _e576.x;
        base[1u] = _e576.y;
        base[2u] = _e576.z;
    }
    let _e585 = unnamed.materialFactors[0u];
    if (_e585 >= 0f) {
        let _e588 = unnamed.materialBaseColor;
        let _e589 = base;
        base = (_e589 * _e588);
    }
    let _e594 = unnamed.packed_indices[2i][3u];
    let _e596 = ((_e594 != 0u) && override_type_3_12);
    phi_1879_ = _e596;
    if _e596 {
        let _e597 = textureDimensions(gtaoMap, 0i);
        phi_1879_ = (vec2<i32>(_e597).x > 8i);
    }
    let _e602 = phi_1879_;
    if _e602 {
        let _e603 = sampledColor0_;
        tint_1 = _e603.xyz;
        if override_type_3_13 {
            let _e605 = sampledColor1_;
            tint_1 = _e605.xyz;
        }
        let _e607 = sampledColor0_;
        baked_1 = _e607.xyz;
        if override_type_3_14 {
            let _e609 = sampledColor1_;
            baked_1 = _e609.xyz;
        }
        if override_type_3_15 {
            let _e611 = sampledColor2_;
            baked_1 = _e611.xyz;
        }
        let _e613 = gl_FragCoord_1;
        let _e616 = textureLoad(gtaoMap, vec2<i32>(_e613.xy), 0i);
        let _e617 = tint_1;
        param_70 = _e617;
        let _e618 = baked_1;
        param_71 = _e618;
        param_72 = _e616.xy;
        let _e621 = gl_FragCoord_1[3u];
        param_73 = _e621;
        let _e622 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_70), (&param_71), (&param_72), (&param_73));
        let _e623 = base;
        let _e625 = (_e623.xyz * _e622);
        base[0u] = _e625.x;
        base[1u] = _e625.y;
        base[2u] = _e625.z;
    }
    let _e632 = color0_;
    let _e635 = unnamed.emissionRadiance;
    let _e638 = base;
    let _e640 = (_e638.xyz + (_e632.xyz * _e635.xyz));
    base[0u] = _e640.x;
    base[1u] = _e640.y;
    base[2u] = _e640.z;
    let _e647 = wired_advanced_fog_enabled_u0028_();
    if _e647 {
        let _e648 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e648;
        if override_type_3_16 {
            let _e649 = fogAmount;
            let _e651 = base;
            let _e653 = (_e651.xyz * (1f - _e649));
            base[0u] = _e653.x;
            base[1u] = _e653.y;
            base[2u] = _e653.z;
        } else {
            if override_type_3_17 {
                let _e660 = fogAmount;
                let _e662 = base;
                base = (_e662 * (1f - _e660));
            } else {
                if override_type_3_18 {
                    let _e664 = fogAmount;
                    let _e667 = base[3u];
                    base[3u] = (_e667 * (1f - _e664));
                } else {
                    let _e670 = base;
                    let _e673 = unnamed.advancedFogColorDensity;
                    let _e675 = fogAmount;
                    let _e677 = mix(_e670.xyz, _e673.xyz, vec3(_e675));
                    base[0u] = _e677.x;
                    base[1u] = _e677.y;
                    base[2u] = _e677.z;
                }
            }
        }
    } else {
        if override_type_3_19 {
            let _e684 = base;
            let _e687 = fog[3u];
            let _e689 = (_e684.xyz * (1f - _e687));
            base[0u] = _e689.x;
            base[1u] = _e689.y;
            base[2u] = _e689.z;
        } else {
            if override_type_3_20 {
                let _e696 = base;
                let _e698 = fog[3u];
                base = (_e696 * (1f - _e698));
            } else {
                if override_type_3_21 {
                    let _e702 = base[3u];
                    let _e704 = fog[3u];
                    base[3u] = (_e702 * (1f - _e704));
                } else {
                    let _e708 = base;
                    let _e709 = fog;
                    let _e711 = fog[3u];
                    base = mix(_e708, _e709, vec4(_e711));
                }
            }
        }
    }
    if override_type_3_22 {
        let _e715 = base[3u];
        if (_e715 == 0f) {
            discard;
        }
    } else {
        if override_type_3_23 {
            let _e717 = base;
            let _e719 = base;
            if (dot(_e717.xyz, _e719.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e723 = base;
    out_color = _e723;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> @location(0) vec4<f32> {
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
    let _e19 = out_color;
    return _e19;
}
