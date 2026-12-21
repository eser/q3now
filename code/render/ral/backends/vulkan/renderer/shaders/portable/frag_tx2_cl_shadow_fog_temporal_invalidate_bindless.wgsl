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
override override_type_6_5: bool = (override_type_6_3 || override_type_6_4);
override override_type_6_6: bool = (tex_mode == 3i);
override override_type_6_7: bool = (tex_mode == 4i);
override override_type_6_8: bool = (tex_mode == 5i);
override override_type_6_9: bool = (tex_mode == 6i);
override override_type_6_10: bool = (tex_mode == 7i);
override override_type_6_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_12: bool = (acff == 1i);
override override_type_6_13: bool = (acff == 2i);
override override_type_6_14: bool = (acff == 3i);
override override_type_6_15: bool = (acff == 1i);
override override_type_6_16: bool = (acff == 2i);
override override_type_6_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_18: bool = (discard_mode == 1i);
override override_type_6_19: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e164 = (*sceneColor)[0u];
    let _e166 = (*sceneColor)[1u];
    let _e168 = (*sceneColor)[2u];
    let _e173 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e164, max(_e166, _e168)), 0f, 1f), 0f, 0f, clamp(_e173, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e164 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e164 + 0.5f));
    let _e169 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e171 = fogType;
    let _e174 = fogType;
    return (((_e169 > 0.5f) && (_e171 >= 1i)) && (_e174 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e164 = wired_advanced_fog_enabled_u0028_();
    if !(_e164) {
        return 0f;
    }
    let _e167 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e167, 0.000001f));
    let _e172 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e172 + 0.5f));
    let _e175 = fogType_1;
    if (_e175 == 1i) {
        let _e179 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e179 <= 0f) {
            return 0f;
        }
        let _e181 = viewDepth;
        let _e184 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e181 / _e184), 0f, 1f);
    }
    let _e189 = unnamed.advancedFogColorDensity[3u];
    let _e191 = viewDepth;
    opticalDepth = (max(_e189, 0f) * _e191);
    let _e193 = fogType_1;
    if (_e193 == 2i) {
        let _e195 = opticalDepth;
        return clamp((1f - exp(-(_e195))), 0f, 1f);
    }
    let _e200 = opticalDepth;
    let _e201 = opticalDepth;
    return clamp((1f - exp(-((_e200 * _e201)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e168 = (*worldDepth);
    let _e169 = (*receiver);
    let _e170 = (*bias);
    world = select(1f, 0.88f, (_e168 < (_e169 - _e170)));
    let _e174 = world;
    let _e175 = (*shell);
    let _e176 = world;
    filtered = (_e174 + ((_e175 - _e176) * 0.35f));
    let _e180 = (*opaque);
    let _e181 = filtered;
    let _e183 = (*opaque);
    let _e184 = filtered;
    return select(_e184, _e183, (_e180 < _e181));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_392_: bool;

    let _e168 = (*receiver_1);
    let _e169 = (*bias_1);
    z = (_e168 - _e169);
    let _e171 = (*worldDepth_1);
    let _e172 = z;
    world_1 = select(1f, 0.88f, (_e171 < _e172));
    let _e175 = (*modelDepth);
    let _e176 = z;
    let _e177 = (_e175 >= _e176);
    phi_392_ = _e177;
    if !(_e177) {
        let _e179 = (*worldDepth_1);
        let _e180 = (*modelDepth);
        let _e182 = (*worldDepth_1);
        let _e183 = z;
        phi_392_ = ((_e179 > _e180) && (_e182 < _e183));
    }
    let _e187 = phi_392_;
    if _e187 {
        let _e188 = world_1;
        return _e188;
    }
    let _e189 = (*receiver_1);
    let _e190 = (*modelDepth);
    gap = ((_e189 - _e190) * 8192f);
    let _e193 = world_1;
    let _e194 = gap;
    return (_e193 * (0.48f + (0.52f * smoothstep(80f, 112f, _e194))));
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

    let _e197 = (*receiver_2);
    let _e198 = (*bias_2);
    z_1 = (_e197 - _e198);
    let _e200 = (*d00_);
    let _e201 = z_1;
    let _e203 = (*d10_);
    let _e204 = z_1;
    let _e207 = (*d01_);
    let _e208 = z_1;
    let _e211 = (*d11_);
    let _e212 = z_1;
    if ((((_e200 >= _e201) && (_e203 >= _e204)) && (_e207 >= _e208)) && (_e211 >= _e212)) {
        let _e215 = (*worldDepth_2);
        let _e216 = z_1;
        return select(1f, 0.88f, (_e215 < _e216));
    }
    let _e219 = (*worldDepth_2);
    param = _e219;
    let _e220 = (*d00_);
    param_1 = _e220;
    let _e221 = (*receiver_2);
    param_2 = _e221;
    let _e222 = (*bias_2);
    param_3 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e223;
    let _e224 = (*worldDepth_2);
    param_4 = _e224;
    let _e225 = (*d10_);
    param_5 = _e225;
    let _e226 = (*receiver_2);
    param_6 = _e226;
    let _e227 = (*bias_2);
    param_7 = _e227;
    let _e228 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e228;
    let _e229 = (*worldDepth_2);
    param_8 = _e229;
    let _e230 = (*d01_);
    param_9 = _e230;
    let _e231 = (*receiver_2);
    param_10 = _e231;
    let _e232 = (*bias_2);
    param_11 = _e232;
    let _e233 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e233;
    let _e234 = (*worldDepth_2);
    param_12 = _e234;
    let _e235 = (*d11_);
    param_13 = _e235;
    let _e236 = (*receiver_2);
    param_14 = _e236;
    let _e237 = (*bias_2);
    param_15 = _e237;
    let _e238 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e238;
    let _e239 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e239);
    let _e241 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e241);
    let _e243 = a;
    let _e244 = b;
    let _e245 = a;
    let _e247 = (*x);
    row0_ = (_e243 + ((_e244 - _e245) * _e247));
    let _e250 = c;
    let _e251 = d;
    let _e252 = c;
    let _e254 = (*x);
    row1_ = (_e250 + ((_e251 - _e252) * _e254));
    let _e257 = row0_;
    let _e258 = row1_;
    let _e259 = row0_;
    let _e261 = (*y);
    mean = (_e257 + ((_e258 - _e259) * _e261));
    let _e264 = a;
    let _e265 = a;
    let _e267 = b;
    let _e268 = b;
    let _e270 = a;
    let _e271 = a;
    let _e274 = (*x);
    sq0_ = ((_e264 * _e265) + (((_e267 * _e268) - (_e270 * _e271)) * _e274));
    let _e277 = c;
    let _e278 = c;
    let _e280 = d;
    let _e281 = d;
    let _e283 = c;
    let _e284 = c;
    let _e287 = (*x);
    sq1_ = ((_e277 * _e278) + (((_e280 * _e281) - (_e283 * _e284)) * _e287));
    let _e290 = sq0_;
    let _e291 = sq1_;
    let _e292 = sq0_;
    let _e294 = (*y);
    let _e297 = mean;
    let _e298 = mean;
    variance = ((_e290 + ((_e291 - _e292) * _e294)) - (_e297 * _e298));
    let _e301 = mean;
    let _e302 = variance;
    return (_e301 - (1.75f * _e302));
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

    let _e175 = (*q);
    let _e181 = textureLoad(shadowMap, vec2<i32>(_e175.x, _e175.y), i32(_e175.z), 0i);
    let _e182 = (*q);
    let _e183 = (_e182 + vec3<i32>(1i, 0i, 0i));
    let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
    let _e190 = (*q);
    let _e191 = (_e190 + vec3<i32>(0i, 1i, 0i));
    let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
    let _e198 = (*q);
    let _e199 = (_e198 + vec3<i32>(1i, 1i, 0i));
    let _e205 = textureLoad(shadowMap, vec2<i32>(_e199.x, _e199.y), i32(_e199.z), 0i);
    let _e206 = (*world_2);
    param_16 = _e206;
    param_17 = _e181.x;
    param_18 = _e189.x;
    param_19 = _e197.x;
    param_20 = _e205.x;
    let _e212 = (*f)[0u];
    param_21 = _e212;
    let _e214 = (*f)[1u];
    param_22 = _e214;
    let _e215 = (*z_2);
    param_23 = _e215;
    let _e216 = (*bias_3);
    param_24 = _e216;
    let _e217 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e217;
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
        let _e189 = c_1;
        if (_e189 < 3i) {
            let _e191 = c_1;
            let _e194 = unnamed.cascadeMVP[_e191];
            let _e195 = (*worldPos);
            p = (_e194 * vec4<f32>(_e195.x, _e195.y, _e195.z, 1f)).xyz;
            let _e203 = p[0u];
            let _e206 = p[1u];
            let _e209 = (max(abs(_e203), abs(_e206)) >= 0.99f);
            phi_666_ = _e209;
            if !(_e209) {
                let _e212 = p[2u];
                phi_666_ = (_e212 <= 0f);
            }
            let _e215 = phi_666_;
            phi_673_ = _e215;
            if !(_e215) {
                let _e218 = p[2u];
                phi_673_ = (_e218 >= 1f);
            }
            let _e221 = phi_673_;
            if _e221 {
                continue;
            }
            let _e222 = c_1;
            (*outCascade) = _e222;
            let _e223 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e223).y;
            let _e226 = p;
            let _e230 = edge;
            texel = ((_e226.xy + vec2(1f)) * (0.5f * f32(_e230)));
            let _e234 = texel;
            let _e235 = vec2<i32>(_e234);
            let _e236 = c_1;
            let _e239 = vec3<i32>(_e235.x, _e235.y, _e236);
            let _e245 = textureLoad(shadowMap, vec2<i32>(_e239.x, _e239.y), i32(_e239.z), 0i);
            world_3 = _e245.x;
            let _e247 = texel;
            let _e250 = vec2<i32>((_e247 - vec2(0.5f)));
            let _e251 = c_1;
            let _e255 = edge;
            q_1 = (vec3<i32>(_e250.x, _e250.y, _e251) + vec3<i32>(_e255, 0i, 0i));
            let _e258 = texel;
            f_1 = fract((_e258 - vec2(0.5f)));
            let _e262 = c_1;
            let _e263 = c_1;
            bias_4 = ((1.5f + (f32((_e262 * _e263)) * 2f)) / 8192f);
            let _e269 = q_1;
            param_25 = _e269;
            let _e270 = f_1;
            param_26 = _e270;
            let _e271 = world_3;
            param_27 = _e271;
            let _e273 = p[2u];
            param_28 = _e273;
            let _e274 = bias_4;
            param_29 = _e274;
            let _e275 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e275;
            let _e278 = unnamed.cascadeSplits[3u];
            if (_e278 <= 0f) {
                let _e280 = opaque_1;
                return _e280;
            }
            let _e281 = q_1;
            let _e282 = edge;
            param_30 = (_e281 + vec3<i32>(_e282, 0i, 0i));
            let _e285 = f_1;
            param_31 = _e285;
            let _e286 = world_3;
            param_32 = _e286;
            let _e288 = p[2u];
            param_33 = _e288;
            let _e289 = bias_4;
            param_34 = _e289;
            let _e290 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e290;
            let _e291 = opaque_1;
            param_35 = _e291;
            let _e292 = shell_1;
            param_36 = _e292;
            let _e293 = world_3;
            param_37 = _e293;
            let _e295 = p[2u];
            param_38 = _e295;
            let _e296 = bias_4;
            param_39 = _e296;
            let _e297 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e297;
        } else {
            break;
        }
        continuing {
            let _e298 = c_1;
            c_1 = (_e298 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e167 = (*rgb);
    let _e168 = shadowData_1;
    param_40 = _e168.xyz;
    let _e171 = shadowData_1[3u];
    param_41 = _e171;
    let _e172 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e173 = param_42;
    ignoredCascade = _e173;
    return (_e167 * _e172);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e162 = (*staticLighting);
    return (_e162 > 0i);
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
    let _e169 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e169) {
        let _e171 = (*rgb_1);
        return _e171;
    }
    if override_type_6_ {
        let _e172 = (*rgb_1);
        param_44 = _e172;
        let _e173 = frag_tex_coord0_1;
        param_45 = _e173;
        let _e174 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e174;
    }
    if override_type_6_1 {
        let _e175 = (*rgb_1);
        param_46 = _e175;
        let _e176 = frag_tex_coord1_1;
        param_47 = _e176;
        let _e177 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e177;
    }
    if override_type_6_2 {
        let _e178 = (*rgb_1);
        param_48 = _e178;
        let _e179 = frag_tex_coord2_1;
        param_49 = _e179;
        let _e180 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e180;
    }
    let _e181 = (*rgb_1);
    return _e181;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e164 = (*rgb_2);
    let _e167 = unnamed.worldLightParams[0u];
    boosted = (_e164 * _e167);
    let _e170 = boosted[0u];
    let _e172 = boosted[1u];
    let _e174 = boosted[2u];
    peak = max(_e170, max(_e172, _e174));
    let _e177 = peak;
    if (_e177 > 1f) {
        let _e179 = peak;
        let _e180 = boosted;
        boosted = (_e180 / vec3(_e179));
    }
    let _e183 = boosted;
    return _e183;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e165 = (*c_2);
    (*c_2) = max(_e165, vec3<f32>(0f, 0f, 0f));
    let _e167 = (*c_2);
    cutoff = (_e167 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e169 = (*c_2);
    lo = (_e169 / vec3(12.92f));
    let _e172 = (*c_2);
    hi = pow(((_e172 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e177 = hi;
    let _e178 = lo;
    let _e179 = cutoff;
    return mix(_e177, _e178, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e179));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e167 = (*role);
    let _e169 = (*role);
    let _e174 = unnamed.packed_indices[(_e167 / 4u)][(_e169 % 4u)];
    let _e177 = (*role);
    let _e179 = (*role);
    let _e184 = unnamed.packed_indices[(_e177 / 4u)][(_e179 % 4u)];
    let _e189 = (*uv);
    let _e190 = textureSample(wired_bindless_images[(_e174 & 4095u)], wired_bindless_samplers[((_e184 >> bitcast<u32>(12i)) & 255u)], _e189);
    c_3 = _e190;
    let _e191 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e191))) == 0i) {
        let _e196 = c_3;
        param_50 = _e196.xyz;
        let _e198 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e198.x;
        c_3[1u] = _e198.y;
        c_3[2u] = _e198.z;
    }
    let _e205 = (*slot);
    if (lightmap_slot == (_e205 + 1i)) {
        let _e208 = c_3;
        param_51 = _e208.xyz;
        let _e210 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e210.x;
        c_3[1u] = _e210.y;
        c_3[2u] = _e210.z;
    }
    let _e217 = c_3;
    return _e217;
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

    let _e229 = (*lower);
    lo_1 = _e229.xyz;
    let _e231 = (*upper);
    hi_1 = _e231.xyz;
    let _e233 = (*ray);
    let _e236 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e233)) / max(abs(_e236), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e240 = lo_1;
    let _e241 = (*eye);
    let _e243 = inv;
    a_1 = ((_e240 - _e241) * _e243);
    let _e245 = hi_1;
    let _e246 = (*eye);
    let _e248 = inv;
    b_1 = ((_e245 - _e246) * _e248);
    let _e250 = a_1;
    let _e251 = b_1;
    nearT = min(_e250, _e251);
    let _e253 = a_1;
    let _e254 = b_1;
    farT = max(_e253, _e254);
    let _e257 = nearT[0u];
    let _e259 = nearT[1u];
    let _e261 = nearT[2u];
    enter = max(0f, max(_e257, max(_e259, _e261)));
    let _e266 = farT[0u];
    let _e268 = farT[1u];
    let _e270 = farT[2u];
    leave = min(1f, min(_e266, min(_e268, _e270)));
    let _e274 = leave;
    let _e275 = enter;
    if (_e274 <= _e275) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e278 = (*lower)[3u];
    let _e280 = scale;
    p_1 = floor((vec4(_e278) / _e280));
    let _e284 = (*upper)[3u];
    let _e286 = scale;
    q_2 = floor((vec4(_e284) / _e286));
    let _e289 = p_1;
    let _e290 = p_1;
    p_1 = ((_e289 - (floor((_e290 / vec4(64f))) * 64f)) / vec4(63f));
    let _e298 = q_2;
    let _e299 = q_2;
    q_2 = ((_e298 - (floor((_e299 / vec4(64f))) * 64f)) / vec4(63f));
    let _e307 = hi_1;
    let _e308 = lo_1;
    extent = ((_e307 - _e308) + vec3<f32>(0f, 0f, 128f));
    let _e311 = lo_1;
    let _e312 = p_1;
    let _e314 = extent;
    lightA = (_e311 + (_e312.xyz * _e314));
    let _e317 = lo_1;
    let _e318 = q_2;
    let _e320 = extent;
    lightB = (_e317 + (_e318.xyz * _e320));
    let _e324 = hi_1[2u];
    let _e326 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e324 - _e326) * 0.4f)));
    let _e331 = (*ray);
    distanceToSurface = max(length(_e331), 0.0001f);
    let _e334 = (*ray);
    let _e335 = distanceToSurface;
    direction = (_e334 / vec3(_e335));
    let _e338 = leave;
    let _e339 = enter;
    strideT = ((_e338 - _e339) * 0.25f);
    let _e342 = distanceToSurface;
    let _e343 = strideT;
    let _e345 = (*extinction);
    stepStops = ((_e342 * _e343) * _e345);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e347 = lo_1;
    let _e348 = (*lamp);
    let _e351 = (*lamp)[3u];
    gridLo = max(_e347, (_e348.xyz - vec3(_e351)));
    let _e355 = hi_1;
    let _e356 = (*lamp);
    let _e359 = (*lamp)[3u];
    gridHi = min(_e355, (_e356.xyz + vec3(_e359)));
    let _e363 = gridHi;
    let _e364 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e363 - _e364), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e368 = i;
        if (_e368 < 4i) {
            let _e370 = (*eye);
            let _e371 = (*ray);
            let _e372 = enter;
            let _e373 = i;
            let _e376 = strideT;
            pos = (_e370 + (_e371 * (_e372 + ((f32(_e373) + 0.5f) * _e376))));
            let _e382 = hi_1[2u];
            let _e384 = pos[2u];
            height = max((_e382 - _e384), 0f);
            let _e387 = pos;
            fold = sin(dot(_e387, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e390 = fold;
            let _e391 = pos;
            let _e393 = fold;
            strata = (_e390 * sin((dot(_e391, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e393)));
            let _e397 = height;
            let _e398 = strata;
            layer = max(0f, (_e397 * (1f + (0.32f * _e398))));
            let _e403 = edge_1;
            let _e404 = layer;
            let _e406 = height;
            let _e412 = strata;
            density = ((smoothstep(0f, _e403, _e404) * (0.78f + (0.42f * min((_e406 / 64f), 1f)))) * (1f + (0.22f * _e412)));
            let _e416 = transmission;
            let _e417 = stepStops;
            let _e419 = density;
            nextT = (_e416 * exp2((-(_e417) * _e419)));
            let _e423 = lightA;
            let _e424 = pos;
            da = (_e423 - _e424);
            let _e426 = lightB;
            let _e427 = pos;
            db = (_e426 - _e427);
            let _e429 = da;
            let _e430 = da;
            fallA = (16384f / (16384f + dot(_e429, _e430)));
            let _e434 = db;
            let _e435 = db;
            fallB = (16384f / (16384f + dot(_e434, _e435)));
            let _e440 = p_1[3u];
            let _e441 = fallA;
            let _e443 = direction;
            let _e444 = da;
            let _e447 = fallA;
            let _e454 = q_2[3u];
            let _e455 = fallB;
            let _e457 = direction;
            let _e458 = db;
            let _e461 = fallB;
            direct = (((_e440 * _e441) * (1f + (((0.65f * dot(_e443, _e444)) * sqrt(_e447)) / 128f))) + ((_e454 * _e455) * (1f + (((0.65f * dot(_e457, _e458)) * sqrt(_e461)) / 128f))));
            let _e469 = p_1[3u];
            let _e471 = q_2[3u];
            let _e475 = direct;
            source = ((1f - (0.12f * max(_e469, _e471))) + (1.1f * _e475));
            let _e478 = transmission;
            let _e479 = nextT;
            let _e481 = source;
            let _e483 = scatter;
            scatter = (_e483 + ((_e478 - _e479) * _e481));
            let _e485 = (*lamp);
            let _e487 = pos;
            toLamp = (_e485.xyz - _e487);
            let _e489 = toLamp;
            let _e490 = toLamp;
            d2_ = dot(_e489, _e490);
            let _e493 = (*lamp)[3u];
            let _e494 = (_e493 > 0f);
            phi_1203_ = _e494;
            if _e494 {
                let _e495 = d2_;
                let _e497 = (*lamp)[3u];
                let _e499 = (*lamp)[3u];
                phi_1203_ = (_e495 < (_e497 * _e499));
            }
            let _e503 = phi_1203_;
            if _e503 {
                let _e504 = pos;
                let _e505 = gridLo;
                let _e507 = gridScale;
                uv_1 = clamp((((_e504 - _e505) * _e507) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e511 = uv_1;
                cell = min(floor(_e511), vec3<f32>(6f, 6f, 1f));
                let _e514 = uv_1;
                let _e515 = cell;
                w = (_e514 - _e515);
                let _e518 = cell[0u];
                x_1 = i32(_e518);
                let _e520 = x_1;
                if (_e520 < 4i) {
                    let _e522 = x_1;
                    let _e525 = (*maskA)[(_e522 & 3i)];
                    local = _e525;
                } else {
                    let _e526 = x_1;
                    let _e529 = (*maskB)[(_e526 & 3i)];
                    local = _e529;
                }
                let _e530 = local;
                a0_ = _e530;
                let _e531 = x_1;
                if (_e531 < 3i) {
                    let _e533 = x_1;
                    let _e537 = (*maskA)[((_e533 + 1i) & 3i)];
                    local_1 = _e537;
                } else {
                    let _e538 = x_1;
                    let _e542 = (*maskB)[((_e538 + 1i) & 3i)];
                    local_1 = _e542;
                }
                let _e543 = local_1;
                a1_ = _e543;
                let _e544 = a0_;
                let _e545 = a1_;
                let _e546 = a0_;
                let _e547 = a1_;
                let _e550 = cell[1u];
                let _e553 = cell[2u];
                packedBits = ((vec4<f32>(_e544, _e545, _e546, _e547) * exp2((-(_e550) - (8f * _e553)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e559 = packedBits;
                bits = floor(_e559);
                let _e561 = bits;
                shifted = floor((_e561 * 0.5f));
                let _e564 = bits;
                let _e565 = shifted;
                let _e568 = shifted;
                let _e569 = shifted;
                let _e575 = w[1u];
                vis = mix((_e564 - (_e565 * 2f)), (_e568 - (floor((_e569 * 0.5f)) * 2f)), vec4(_e575));
                let _e578 = vis;
                let _e580 = vis;
                let _e583 = w[0u];
                slices = mix(_e578.xz, _e580.yw, vec2(_e583));
                let _e587 = slices[0u];
                let _e589 = slices[1u];
                let _e591 = w[2u];
                visibility = mix(_e587, _e589, _e591);
                let _e593 = d2_;
                let _e595 = (*lamp)[3u];
                let _e597 = (*lamp)[3u];
                radial = (1f - (_e593 / (_e595 * _e597)));
                let _e601 = direction;
                let _e602 = toLamp;
                let _e604 = d2_;
                mu = (dot(_e601, _e602) / sqrt((_e604 + 64f)));
                let _e608 = mu;
                denom = (1.2025f - (0.9f * _e608));
                let _e611 = denom;
                let _e612 = denom;
                phase = (0.7975f / (_e611 * sqrt(_e612)));
                let _e616 = transmission;
                let _e617 = nextT;
                let _e619 = visibility;
                let _e621 = radial;
                let _e623 = radial;
                let _e625 = phase;
                let _e627 = shaft;
                shaft = (_e627 + (((((_e616 - _e617) * _e619) * _e621) * _e623) * _e625));
            }
            let _e629 = nextT;
            transmission = _e629;
            continue;
        } else {
            break;
        }
        continuing {
            let _e630 = i;
            i = (_e630 + 1i);
        }
    }
    let _e632 = transmission;
    let _e633 = scatter;
    let _e634 = shaft;
    return vec3<f32>(_e632, _e633, _e634);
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
    var frag_color1_: vec4<f32>;
    var param_61: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_62: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var sampledColor1_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
    var sampledColor2_: vec4<f32>;
    var param_69: u32;
    var param_70: vec2<f32>;
    var param_71: i32;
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
    var param_72: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_73: f32;
    var param_74: vec4<f32>;
    var phi_1774_: bool;

    let _e215 = unnamed.fogEyeT[3u];
    if (_e215 > 0f) {
        let _e217 = fog_tex_coord_1;
        let _e219 = unnamed.fogEyeT;
        let _e223 = unnamed.fogEyeT;
        param_52 = _e223.xyz;
        param_53 = (_e217 - _e219.xyz);
        let _e226 = unnamed.fogDistanceVector;
        param_54 = _e226;
        let _e228 = unnamed.fogDepthVector;
        param_55 = _e228;
        let _e231 = unnamed.fogEyeT[3u];
        param_56 = _e231;
        let _e233 = unnamed.fogLamp;
        param_57 = _e233;
        let _e235 = unnamed.fogMaskA;
        param_58 = _e235;
        let _e237 = unnamed.fogMaskB;
        param_59 = _e237;
        let _e238 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e238;
        let _e240 = transfer[0u];
        opacity = (1f - _e240);
        let _e243 = unnamed.fogColor;
        let _e246 = transfer[1u];
        let _e249 = unnamed.fogRgb;
        let _e252 = transfer[2u];
        let _e255 = opacity;
        let _e258 = (((_e243.xyz * _e246) + (_e249.xyz * _e252)) / vec3(max(_e255, 0.000001f)));
        let _e259 = opacity;
        let _e262 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e258.x, _e258.y, _e258.z, (_e259 * _e262));
    } else {
        let _e271 = unnamed.packed_indices[0i][3u];
        let _e277 = unnamed.packed_indices[0i][3u];
        let _e282 = fog_tex_coord_1;
        let _e284 = textureSample(wired_bindless_images[(_e271 & 4095u)], wired_bindless_samplers[((_e277 >> bitcast<u32>(12i)) & 255u)], _e282.xy);
        let _e286 = unnamed.fogColor;
        fog = (_e284 * _e286);
    }
    let _e288 = frag_color0In_1;
    param_60 = _e288.xyz;
    let _e290 = sRGBToLinear_u0028_vf3_u003b((&param_60));
    let _e292 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e290.x, _e290.y, _e290.z, _e292);
    let _e297 = frag_color1In_1;
    param_61 = _e297.xyz;
    let _e299 = sRGBToLinear_u0028_vf3_u003b((&param_61));
    let _e301 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e299.x, _e299.y, _e299.z, _e301);
    let _e306 = frag_color2In_1;
    param_62 = _e306.xyz;
    let _e308 = sRGBToLinear_u0028_vf3_u003b((&param_62));
    let _e310 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e308.x, _e308.y, _e308.z, _e310);
    param_63 = 0u;
    let _e315 = frag_tex_coord0_1;
    param_64 = _e315;
    param_65 = 0i;
    let _e316 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor0_ = _e316;
    param_66 = 1u;
    let _e317 = frag_tex_coord1_1;
    param_67 = _e317;
    param_68 = 1i;
    let _e318 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor1_ = _e318;
    param_69 = 2u;
    let _e319 = frag_tex_coord2_1;
    param_70 = _e319;
    param_71 = 2i;
    let _e320 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_69), (&param_70), (&param_71));
    sampledColor2_ = _e320;
    let _e321 = sampledColor0_;
    let _e322 = frag_color0_;
    color0_ = (_e321 * _e322);
    if override_type_6_5 {
        let _e324 = sampledColor1_;
        let _e325 = frag_color1_;
        color1_ = (_e324 * _e325);
        let _e327 = sampledColor2_;
        let _e328 = frag_color2_;
        color2_ = (_e327 * _e328);
        let _e330 = color0_;
        let _e332 = color1_;
        let _e335 = color2_;
        let _e337 = ((_e330.xyz + _e332.xyz) + _e335.xyz);
        let _e339 = color0_[3u];
        let _e341 = color1_[3u];
        let _e344 = color2_[3u];
        base = vec4<f32>(_e337.x, _e337.y, _e337.z, ((_e339 * _e341) * _e344));
    } else {
        if override_type_6_6 {
            let _e350 = sampledColor1_;
            let _e351 = frag_color1_;
            color1_1 = (_e350 * _e351);
            let _e353 = sampledColor2_;
            let _e354 = frag_color2_;
            color2_1 = (_e353 * _e354);
            let _e357 = color0_[3u];
            let _e358 = color0_;
            color0_ = (_e358 * _e357);
            let _e361 = color1_1[3u];
            let _e362 = color1_1;
            color1_1 = (_e362 * _e361);
            let _e365 = color2_1[3u];
            let _e366 = color2_1;
            color2_1 = (_e366 * _e365);
            let _e368 = color0_;
            let _e370 = color1_1;
            let _e373 = color2_1;
            let _e375 = ((_e368.xyz + _e370.xyz) + _e373.xyz);
            let _e377 = color0_[3u];
            let _e379 = color1_1[3u];
            let _e382 = color2_1[3u];
            base = vec4<f32>(_e375.x, _e375.y, _e375.z, ((_e377 * _e379) * _e382));
        } else {
            if override_type_6_7 {
                let _e388 = sampledColor1_;
                let _e389 = frag_color1_;
                color1_2 = (_e388 * _e389);
                let _e391 = sampledColor2_;
                let _e392 = frag_color2_;
                color2_2 = (_e391 * _e392);
                let _e395 = color0_[3u];
                let _e397 = color0_;
                color0_ = (_e397 * (1f - _e395));
                let _e400 = color1_2[3u];
                let _e402 = color1_2;
                color1_2 = (_e402 * (1f - _e400));
                let _e405 = color2_2[3u];
                let _e407 = color2_2;
                color2_2 = (_e407 * (1f - _e405));
                let _e409 = color0_;
                let _e411 = color1_2;
                let _e414 = color2_2;
                let _e416 = ((_e409.xyz + _e411.xyz) + _e414.xyz);
                let _e418 = color0_[3u];
                let _e420 = color1_2[3u];
                let _e423 = color2_2[3u];
                base = vec4<f32>(_e416.x, _e416.y, _e416.z, ((_e418 * _e420) * _e423));
            } else {
                if override_type_6_8 {
                    let _e429 = sampledColor1_;
                    let _e430 = frag_color1_;
                    color1_3 = (_e429 * _e430);
                    let _e432 = sampledColor2_;
                    let _e433 = frag_color2_;
                    color2_3 = (_e432 * _e433);
                    let _e435 = color0_;
                    let _e436 = color1_3;
                    let _e438 = color1_3[3u];
                    let _e441 = color2_3;
                    let _e443 = color2_3[3u];
                    base = mix(mix(_e435, _e436, vec4(_e438)), _e441, vec4(_e443));
                } else {
                    if override_type_6_9 {
                        let _e446 = sampledColor1_;
                        let _e447 = frag_color1_;
                        color1_4 = (_e446 * _e447);
                        let _e449 = sampledColor2_;
                        let _e450 = frag_color2_;
                        color2_4 = (_e449 * _e450);
                        let _e452 = color2_4;
                        let _e453 = color1_4;
                        let _e454 = color0_;
                        let _e456 = color1_4[3u];
                        let _e460 = color2_4[3u];
                        base = mix(_e452, mix(_e453, _e454, vec4(_e456)), vec4(_e460));
                    } else {
                        if override_type_6_10 {
                            let _e463 = sampledColor1_;
                            let _e464 = frag_color1_;
                            color1_5 = (_e463 * _e464);
                            let _e466 = sampledColor2_;
                            let _e467 = frag_color2_;
                            color2_5 = (_e466 * _e467);
                            let _e469 = color2_5;
                            let _e471 = color2_5[3u];
                            let _e474 = color1_5;
                            let _e476 = color1_5[3u];
                            let _e480 = color0_;
                            base = (((_e469 + vec4(_e471)) * (_e474 + vec4(_e476))) * _e480);
                        } else {
                            let _e482 = sampledColor1_;
                            let _e483 = frag_color1_;
                            color1_6 = (_e482 * _e483);
                            let _e485 = sampledColor2_;
                            let _e486 = frag_color2_;
                            color2_6 = (_e485 * _e486);
                            let _e488 = color0_;
                            let _e490 = color1_6;
                            let _e493 = color2_6;
                            let _e495 = ((_e488.xyz * _e490.xyz) * _e493.xyz);
                            base[0u] = _e495.x;
                            base[1u] = _e495.y;
                            base[2u] = _e495.z;
                            let _e503 = color0_[3u];
                            let _e505 = color1_6[3u];
                            let _e508 = color2_6[3u];
                            base[3u] = ((_e503 * _e505) * _e508);
                        }
                    }
                }
            }
        }
    }
    let _e511 = base;
    param_72 = _e511.xyz;
    let _e513 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_72));
    base[0u] = _e513.x;
    base[1u] = _e513.y;
    base[2u] = _e513.z;
    phi_1774_ = override_type_6_11;
    if override_type_6_11 {
        let _e521 = unnamed.worldLightParams;
        phi_1774_ = any((_e521.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e526 = phi_1774_;
    if _e526 {
        let _e529 = unnamed.worldLightParams[1u];
        wetness = clamp(_e529, 0f, 1f);
        let _e533 = unnamed.worldLightParams[2u];
        frost = clamp(_e533, 0f, 1f);
        let _e535 = base;
        luminance = dot(_e535.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e538 = wetness;
        let _e540 = base;
        let _e542 = (_e540.xyz * mix(1f, 0.82f, _e538));
        base[0u] = _e542.x;
        base[1u] = _e542.y;
        base[2u] = _e542.z;
        let _e549 = base;
        let _e551 = luminance;
        let _e553 = luminance;
        let _e555 = luminance;
        let _e557 = frost;
        let _e560 = mix(_e549.xyz, vec3<f32>((_e551 * 0.88f), (_e553 * 0.94f), _e555), vec3((_e557 * 0.55f)));
        base[0u] = _e560.x;
        base[1u] = _e560.y;
        base[2u] = _e560.z;
    }
    let _e569 = unnamed.materialFactors[0u];
    if (_e569 >= 0f) {
        let _e572 = unnamed.materialBaseColor;
        let _e573 = base;
        base = (_e573 * _e572);
    }
    let _e575 = color0_;
    let _e578 = unnamed.emissionRadiance;
    let _e581 = base;
    let _e583 = (_e581.xyz + (_e575.xyz * _e578.xyz));
    base[0u] = _e583.x;
    base[1u] = _e583.y;
    base[2u] = _e583.z;
    let _e590 = wired_advanced_fog_enabled_u0028_();
    if _e590 {
        let _e591 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e591;
        if override_type_6_12 {
            let _e592 = fogAmount;
            let _e594 = base;
            let _e596 = (_e594.xyz * (1f - _e592));
            base[0u] = _e596.x;
            base[1u] = _e596.y;
            base[2u] = _e596.z;
        } else {
            if override_type_6_13 {
                let _e603 = fogAmount;
                let _e605 = base;
                base = (_e605 * (1f - _e603));
            } else {
                if override_type_6_14 {
                    let _e607 = fogAmount;
                    let _e610 = base[3u];
                    base[3u] = (_e610 * (1f - _e607));
                } else {
                    let _e613 = base;
                    let _e616 = unnamed.advancedFogColorDensity;
                    let _e618 = fogAmount;
                    let _e620 = mix(_e613.xyz, _e616.xyz, vec3(_e618));
                    base[0u] = _e620.x;
                    base[1u] = _e620.y;
                    base[2u] = _e620.z;
                }
            }
        }
    } else {
        if override_type_6_15 {
            let _e627 = base;
            let _e630 = fog[3u];
            let _e632 = (_e627.xyz * (1f - _e630));
            base[0u] = _e632.x;
            base[1u] = _e632.y;
            base[2u] = _e632.z;
        } else {
            if override_type_6_16 {
                let _e639 = base;
                let _e641 = fog[3u];
                base = (_e639 * (1f - _e641));
            } else {
                if override_type_6_17 {
                    let _e645 = base[3u];
                    let _e647 = fog[3u];
                    base[3u] = (_e645 * (1f - _e647));
                } else {
                    let _e651 = base;
                    let _e652 = fog;
                    let _e654 = fog[3u];
                    base = mix(_e651, _e652, vec4(_e654));
                }
            }
        }
    }
    if override_type_6_18 {
        let _e658 = base[3u];
        if (_e658 == 0f) {
            discard;
        }
    } else {
        if override_type_6_19 {
            let _e660 = base;
            let _e662 = base;
            if (dot(_e660.xyz, _e662.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e666 = base;
    out_color = _e666;
    param_73 = 1f;
    let _e667 = base;
    param_74 = _e667;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_73), (&param_74));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
