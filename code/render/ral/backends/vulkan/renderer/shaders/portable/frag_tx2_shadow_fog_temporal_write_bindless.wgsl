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
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e158 = (*value);
    let _e159 = (*value);
    let _e161 = all((_e158 == _e159));
    phi_145_ = _e161;
    if _e161 {
        let _e162 = (*value);
        phi_145_ = all((abs(_e162) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e167 = phi_145_;
    return _e167;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e158 = (*value_1);
    let _e159 = (*value_1);
    let _e161 = all((_e158 == _e159));
    phi_130_ = _e161;
    if _e161 {
        let _e162 = (*value_1);
        phi_130_ = all((abs(_e162) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e167 = phi_130_;
    return _e167;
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
    let _e169 = temporalOutcome_1;
    let _e170 = (_e169 != 1u);
    phi_169_ = _e170;
    if !(_e170) {
        let _e172 = temporalCurrentClip_1;
        param = _e172;
        let _e173 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e173);
    }
    let _e176 = phi_169_;
    phi_178_ = _e176;
    if !(_e176) {
        let _e178 = temporalPreviousClip_1;
        param_1 = _e178;
        let _e179 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e179);
    }
    let _e182 = phi_178_;
    phi_188_ = _e182;
    if !(_e182) {
        let _e185 = temporalCurrentClip_1[3u];
        phi_188_ = (_e185 <= 0.000001f);
    }
    let _e188 = phi_188_;
    phi_195_ = _e188;
    if !(_e188) {
        let _e191 = temporalPreviousClip_1[3u];
        phi_195_ = (_e191 <= 0.000001f);
    }
    let _e194 = phi_195_;
    if _e194 {
        return;
    }
    let _e195 = temporalCurrentClip_1;
    let _e198 = temporalCurrentClip_1[3u];
    currentNdc = (_e195.xy / vec2(_e198));
    let _e201 = temporalPreviousClip_1;
    let _e204 = temporalPreviousClip_1[3u];
    previousNdc = (_e201.xy / vec2(_e204));
    let _e207 = currentNdc;
    param_2 = _e207;
    let _e208 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e209 = !(_e208);
    phi_224_ = _e209;
    if !(_e209) {
        let _e211 = previousNdc;
        param_3 = _e211;
        let _e212 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e212);
    }
    let _e215 = phi_224_;
    if _e215 {
        return;
    }
    let _e216 = currentNdc;
    currentUv = ((_e216 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e219 = previousNdc;
    previousUv = ((_e219 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e222 = currentUv;
    let _e223 = previousUv;
    velocity = (_e222 - _e223);
    let _e225 = velocity;
    param_4 = _e225;
    let _e226 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e226) {
        return;
    }
    let _e228 = velocity;
    out_temporal_velocity = _e228;
    let _e229 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e229, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e160 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e160 + 0.5f));
    let _e165 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e167 = fogType;
    let _e170 = fogType;
    return (((_e165 > 0.5f) && (_e167 >= 1i)) && (_e170 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e160 = wired_advanced_fog_enabled_u0028_();
    if !(_e160) {
        return 0f;
    }
    let _e163 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e163, 0.000001f));
    let _e168 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e168 + 0.5f));
    let _e171 = fogType_1;
    if (_e171 == 1i) {
        let _e175 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e175 <= 0f) {
            return 0f;
        }
        let _e177 = viewDepth;
        let _e180 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e177 / _e180), 0f, 1f);
    }
    let _e185 = unnamed.advancedFogColorDensity[3u];
    let _e187 = viewDepth;
    opticalDepth = (max(_e185, 0f) * _e187);
    let _e189 = fogType_1;
    if (_e189 == 2i) {
        let _e191 = opticalDepth;
        return clamp((1f - exp(-(_e191))), 0f, 1f);
    }
    let _e196 = opticalDepth;
    let _e197 = opticalDepth;
    return clamp((1f - exp(-((_e196 * _e197)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e164 = (*worldDepth);
    let _e165 = (*receiver);
    let _e166 = (*bias);
    world = select(1f, 0.88f, (_e164 < (_e165 - _e166)));
    let _e170 = world;
    let _e171 = (*shell);
    let _e172 = world;
    filtered = (_e170 + ((_e171 - _e172) * 0.35f));
    let _e176 = (*opaque);
    let _e177 = filtered;
    let _e179 = (*opaque);
    let _e180 = filtered;
    return select(_e180, _e179, (_e176 < _e177));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e164 = (*receiver_1);
    let _e165 = (*bias_1);
    z = (_e164 - _e165);
    let _e167 = (*worldDepth_1);
    let _e168 = z;
    world_1 = select(1f, 0.88f, (_e167 < _e168));
    let _e171 = (*modelDepth);
    let _e172 = z;
    let _e173 = (_e171 >= _e172);
    phi_510_ = _e173;
    if !(_e173) {
        let _e175 = (*worldDepth_1);
        let _e176 = (*modelDepth);
        let _e178 = (*worldDepth_1);
        let _e179 = z;
        phi_510_ = ((_e175 > _e176) && (_e178 < _e179));
    }
    let _e183 = phi_510_;
    if _e183 {
        let _e184 = world_1;
        return _e184;
    }
    let _e185 = (*receiver_1);
    let _e186 = (*modelDepth);
    gap = ((_e185 - _e186) * 8192f);
    let _e189 = world_1;
    let _e190 = gap;
    return (_e189 * (0.48f + (0.52f * smoothstep(80f, 112f, _e190))));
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

    let _e193 = (*receiver_2);
    let _e194 = (*bias_2);
    z_1 = (_e193 - _e194);
    let _e196 = (*d00_);
    let _e197 = z_1;
    let _e199 = (*d10_);
    let _e200 = z_1;
    let _e203 = (*d01_);
    let _e204 = z_1;
    let _e207 = (*d11_);
    let _e208 = z_1;
    if ((((_e196 >= _e197) && (_e199 >= _e200)) && (_e203 >= _e204)) && (_e207 >= _e208)) {
        let _e211 = (*worldDepth_2);
        let _e212 = z_1;
        return select(1f, 0.88f, (_e211 < _e212));
    }
    let _e215 = (*worldDepth_2);
    param_5 = _e215;
    let _e216 = (*d00_);
    param_6 = _e216;
    let _e217 = (*receiver_2);
    param_7 = _e217;
    let _e218 = (*bias_2);
    param_8 = _e218;
    let _e219 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e219;
    let _e220 = (*worldDepth_2);
    param_9 = _e220;
    let _e221 = (*d10_);
    param_10 = _e221;
    let _e222 = (*receiver_2);
    param_11 = _e222;
    let _e223 = (*bias_2);
    param_12 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e224;
    let _e225 = (*worldDepth_2);
    param_13 = _e225;
    let _e226 = (*d01_);
    param_14 = _e226;
    let _e227 = (*receiver_2);
    param_15 = _e227;
    let _e228 = (*bias_2);
    param_16 = _e228;
    let _e229 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e229;
    let _e230 = (*worldDepth_2);
    param_17 = _e230;
    let _e231 = (*d11_);
    param_18 = _e231;
    let _e232 = (*receiver_2);
    param_19 = _e232;
    let _e233 = (*bias_2);
    param_20 = _e233;
    let _e234 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e234;
    let _e235 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e235);
    let _e237 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e237);
    let _e239 = a;
    let _e240 = b;
    let _e241 = a;
    let _e243 = (*x);
    row0_ = (_e239 + ((_e240 - _e241) * _e243));
    let _e246 = c;
    let _e247 = d;
    let _e248 = c;
    let _e250 = (*x);
    row1_ = (_e246 + ((_e247 - _e248) * _e250));
    let _e253 = row0_;
    let _e254 = row1_;
    let _e255 = row0_;
    let _e257 = (*y);
    mean = (_e253 + ((_e254 - _e255) * _e257));
    let _e260 = a;
    let _e261 = a;
    let _e263 = b;
    let _e264 = b;
    let _e266 = a;
    let _e267 = a;
    let _e270 = (*x);
    sq0_ = ((_e260 * _e261) + (((_e263 * _e264) - (_e266 * _e267)) * _e270));
    let _e273 = c;
    let _e274 = c;
    let _e276 = d;
    let _e277 = d;
    let _e279 = c;
    let _e280 = c;
    let _e283 = (*x);
    sq1_ = ((_e273 * _e274) + (((_e276 * _e277) - (_e279 * _e280)) * _e283));
    let _e286 = sq0_;
    let _e287 = sq1_;
    let _e288 = sq0_;
    let _e290 = (*y);
    let _e293 = mean;
    let _e294 = mean;
    variance = ((_e286 + ((_e287 - _e288) * _e290)) - (_e293 * _e294));
    let _e297 = mean;
    let _e298 = variance;
    return (_e297 - (1.75f * _e298));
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

    let _e171 = (*q);
    let _e177 = textureLoad(shadowMap, vec2<i32>(_e171.x, _e171.y), i32(_e171.z), 0i);
    let _e178 = (*q);
    let _e179 = (_e178 + vec3<i32>(1i, 0i, 0i));
    let _e185 = textureLoad(shadowMap, vec2<i32>(_e179.x, _e179.y), i32(_e179.z), 0i);
    let _e186 = (*q);
    let _e187 = (_e186 + vec3<i32>(0i, 1i, 0i));
    let _e193 = textureLoad(shadowMap, vec2<i32>(_e187.x, _e187.y), i32(_e187.z), 0i);
    let _e194 = (*q);
    let _e195 = (_e194 + vec3<i32>(1i, 1i, 0i));
    let _e201 = textureLoad(shadowMap, vec2<i32>(_e195.x, _e195.y), i32(_e195.z), 0i);
    let _e202 = (*world_2);
    param_21 = _e202;
    param_22 = _e177.x;
    param_23 = _e185.x;
    param_24 = _e193.x;
    param_25 = _e201.x;
    let _e208 = (*f)[0u];
    param_26 = _e208;
    let _e210 = (*f)[1u];
    param_27 = _e210;
    let _e211 = (*z_2);
    param_28 = _e211;
    let _e212 = (*bias_3);
    param_29 = _e212;
    let _e213 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e213;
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
        let _e185 = c_1;
        if (_e185 < 3i) {
            let _e187 = c_1;
            let _e190 = unnamed.cascadeMVP[_e187];
            let _e191 = (*worldPos);
            p = (_e190 * vec4<f32>(_e191.x, _e191.y, _e191.z, 1f)).xyz;
            let _e199 = p[0u];
            let _e202 = p[1u];
            let _e205 = (max(abs(_e199), abs(_e202)) >= 0.99f);
            phi_784_ = _e205;
            if !(_e205) {
                let _e208 = p[2u];
                phi_784_ = (_e208 <= 0f);
            }
            let _e211 = phi_784_;
            phi_791_ = _e211;
            if !(_e211) {
                let _e214 = p[2u];
                phi_791_ = (_e214 >= 1f);
            }
            let _e217 = phi_791_;
            if _e217 {
                continue;
            }
            let _e218 = c_1;
            (*outCascade) = _e218;
            let _e219 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e219).y;
            let _e222 = p;
            let _e226 = edge;
            texel = ((_e222.xy + vec2(1f)) * (0.5f * f32(_e226)));
            let _e230 = texel;
            let _e231 = vec2<i32>(_e230);
            let _e232 = c_1;
            let _e235 = vec3<i32>(_e231.x, _e231.y, _e232);
            let _e241 = textureLoad(shadowMap, vec2<i32>(_e235.x, _e235.y), i32(_e235.z), 0i);
            world_3 = _e241.x;
            let _e243 = texel;
            let _e246 = vec2<i32>((_e243 - vec2(0.5f)));
            let _e247 = c_1;
            let _e251 = edge;
            q_1 = (vec3<i32>(_e246.x, _e246.y, _e247) + vec3<i32>(_e251, 0i, 0i));
            let _e254 = texel;
            f_1 = fract((_e254 - vec2(0.5f)));
            let _e258 = c_1;
            let _e259 = c_1;
            bias_4 = ((1.5f + (f32((_e258 * _e259)) * 2f)) / 8192f);
            let _e265 = q_1;
            param_30 = _e265;
            let _e266 = f_1;
            param_31 = _e266;
            let _e267 = world_3;
            param_32 = _e267;
            let _e269 = p[2u];
            param_33 = _e269;
            let _e270 = bias_4;
            param_34 = _e270;
            let _e271 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e271;
            let _e274 = unnamed.cascadeSplits[3u];
            if (_e274 <= 0f) {
                let _e276 = opaque_1;
                return _e276;
            }
            let _e277 = q_1;
            let _e278 = edge;
            param_35 = (_e277 + vec3<i32>(_e278, 0i, 0i));
            let _e281 = f_1;
            param_36 = _e281;
            let _e282 = world_3;
            param_37 = _e282;
            let _e284 = p[2u];
            param_38 = _e284;
            let _e285 = bias_4;
            param_39 = _e285;
            let _e286 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e286;
            let _e287 = opaque_1;
            param_40 = _e287;
            let _e288 = shell_1;
            param_41 = _e288;
            let _e289 = world_3;
            param_42 = _e289;
            let _e291 = p[2u];
            param_43 = _e291;
            let _e292 = bias_4;
            param_44 = _e292;
            let _e293 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e293;
        } else {
            break;
        }
        continuing {
            let _e294 = c_1;
            c_1 = (_e294 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e163 = (*rgb);
    let _e164 = shadowData_1;
    param_45 = _e164.xyz;
    let _e167 = shadowData_1[3u];
    param_46 = _e167;
    let _e168 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e169 = param_47;
    ignoredCascade = _e169;
    return (_e163 * _e168);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e158 = (*staticLighting);
    return (_e158 > 0i);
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
    let _e165 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e165) {
        let _e167 = (*rgb_1);
        return _e167;
    }
    if override_type_3_ {
        let _e168 = (*rgb_1);
        param_49 = _e168;
        let _e169 = frag_tex_coord0_1;
        param_50 = _e169;
        let _e170 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e170;
    }
    if override_type_3_1 {
        let _e171 = (*rgb_1);
        param_51 = _e171;
        let _e172 = frag_tex_coord1_1;
        param_52 = _e172;
        let _e173 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e173;
    }
    if override_type_3_2 {
        let _e174 = (*rgb_1);
        param_53 = _e174;
        let _e175 = frag_tex_coord2_1;
        param_54 = _e175;
        let _e176 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_53), (&param_54));
        return _e176;
    }
    let _e177 = (*rgb_1);
    return _e177;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e160 = (*rgb_2);
    let _e163 = unnamed.worldLightParams[0u];
    boosted = (_e160 * _e163);
    let _e166 = boosted[0u];
    let _e168 = boosted[1u];
    let _e170 = boosted[2u];
    peak = max(_e166, max(_e168, _e170));
    let _e173 = peak;
    if (_e173 > 1f) {
        let _e175 = peak;
        let _e176 = boosted;
        boosted = (_e176 / vec3(_e175));
    }
    let _e179 = boosted;
    return _e179;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e161 = (*c_2);
    (*c_2) = max(_e161, vec3<f32>(0f, 0f, 0f));
    let _e163 = (*c_2);
    cutoff = (_e163 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e165 = (*c_2);
    lo = (_e165 / vec3(12.92f));
    let _e168 = (*c_2);
    hi = pow(((_e168 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e173 = hi;
    let _e174 = lo;
    let _e175 = cutoff;
    return mix(_e173, _e174, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e175));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;

    let _e163 = (*role);
    let _e165 = (*role);
    let _e170 = unnamed.packed_indices[(_e163 / 4u)][(_e165 % 4u)];
    let _e173 = (*role);
    let _e175 = (*role);
    let _e180 = unnamed.packed_indices[(_e173 / 4u)][(_e175 % 4u)];
    let _e185 = (*uv);
    let _e186 = textureSample(wired_bindless_images[(_e170 & 4095u)], wired_bindless_samplers[((_e180 >> bitcast<u32>(12i)) & 255u)], _e185);
    c_3 = _e186;
    let _e187 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e187))) == 0i) {
        let _e192 = c_3;
        param_55 = _e192.xyz;
        let _e194 = sRGBToLinear_u0028_vf3_u003b((&param_55));
        c_3[0u] = _e194.x;
        c_3[1u] = _e194.y;
        c_3[2u] = _e194.z;
    }
    let _e201 = (*slot);
    if (lightmap_slot == (_e201 + 1i)) {
        let _e204 = c_3;
        param_56 = _e204.xyz;
        let _e206 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_56));
        c_3[0u] = _e206.x;
        c_3[1u] = _e206.y;
        c_3[2u] = _e206.z;
    }
    let _e213 = c_3;
    return _e213;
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

    let _e225 = (*lower);
    lo_1 = _e225.xyz;
    let _e227 = (*upper);
    hi_1 = _e227.xyz;
    let _e229 = (*ray);
    let _e232 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e229)) / max(abs(_e232), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e236 = lo_1;
    let _e237 = (*eye);
    let _e239 = inv;
    a_1 = ((_e236 - _e237) * _e239);
    let _e241 = hi_1;
    let _e242 = (*eye);
    let _e244 = inv;
    b_1 = ((_e241 - _e242) * _e244);
    let _e246 = a_1;
    let _e247 = b_1;
    nearT = min(_e246, _e247);
    let _e249 = a_1;
    let _e250 = b_1;
    farT = max(_e249, _e250);
    let _e253 = nearT[0u];
    let _e255 = nearT[1u];
    let _e257 = nearT[2u];
    enter = max(0f, max(_e253, max(_e255, _e257)));
    let _e262 = farT[0u];
    let _e264 = farT[1u];
    let _e266 = farT[2u];
    leave = min(1f, min(_e262, min(_e264, _e266)));
    let _e270 = leave;
    let _e271 = enter;
    if (_e270 <= _e271) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e274 = (*lower)[3u];
    let _e276 = scale;
    p_1 = floor((vec4(_e274) / _e276));
    let _e280 = (*upper)[3u];
    let _e282 = scale;
    q_2 = floor((vec4(_e280) / _e282));
    let _e285 = p_1;
    let _e286 = p_1;
    p_1 = ((_e285 - (floor((_e286 / vec4(64f))) * 64f)) / vec4(63f));
    let _e294 = q_2;
    let _e295 = q_2;
    q_2 = ((_e294 - (floor((_e295 / vec4(64f))) * 64f)) / vec4(63f));
    let _e303 = hi_1;
    let _e304 = lo_1;
    extent = ((_e303 - _e304) + vec3<f32>(0f, 0f, 128f));
    let _e307 = lo_1;
    let _e308 = p_1;
    let _e310 = extent;
    lightA = (_e307 + (_e308.xyz * _e310));
    let _e313 = lo_1;
    let _e314 = q_2;
    let _e316 = extent;
    lightB = (_e313 + (_e314.xyz * _e316));
    let _e320 = hi_1[2u];
    let _e322 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e320 - _e322) * 0.4f)));
    let _e327 = (*ray);
    distanceToSurface = max(length(_e327), 0.0001f);
    let _e330 = (*ray);
    let _e331 = distanceToSurface;
    direction = (_e330 / vec3(_e331));
    let _e334 = leave;
    let _e335 = enter;
    strideT = ((_e334 - _e335) * 0.25f);
    let _e338 = distanceToSurface;
    let _e339 = strideT;
    let _e341 = (*extinction);
    stepStops = ((_e338 * _e339) * _e341);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e343 = lo_1;
    let _e344 = (*lamp);
    let _e347 = (*lamp)[3u];
    gridLo = max(_e343, (_e344.xyz - vec3(_e347)));
    let _e351 = hi_1;
    let _e352 = (*lamp);
    let _e355 = (*lamp)[3u];
    gridHi = min(_e351, (_e352.xyz + vec3(_e355)));
    let _e359 = gridHi;
    let _e360 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e359 - _e360), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e364 = i;
        if (_e364 < 4i) {
            let _e366 = (*eye);
            let _e367 = (*ray);
            let _e368 = enter;
            let _e369 = i;
            let _e372 = strideT;
            pos = (_e366 + (_e367 * (_e368 + ((f32(_e369) + 0.5f) * _e372))));
            let _e378 = hi_1[2u];
            let _e380 = pos[2u];
            height = max((_e378 - _e380), 0f);
            let _e383 = pos;
            fold = sin(dot(_e383, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e386 = fold;
            let _e387 = pos;
            let _e389 = fold;
            strata = (_e386 * sin((dot(_e387, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e389)));
            let _e393 = height;
            let _e394 = strata;
            layer = max(0f, (_e393 * (1f + (0.32f * _e394))));
            let _e399 = edge_1;
            let _e400 = layer;
            let _e402 = height;
            let _e408 = strata;
            density = ((smoothstep(0f, _e399, _e400) * (0.78f + (0.42f * min((_e402 / 64f), 1f)))) * (1f + (0.22f * _e408)));
            let _e412 = transmission;
            let _e413 = stepStops;
            let _e415 = density;
            nextT = (_e412 * exp2((-(_e413) * _e415)));
            let _e419 = lightA;
            let _e420 = pos;
            da = (_e419 - _e420);
            let _e422 = lightB;
            let _e423 = pos;
            db = (_e422 - _e423);
            let _e425 = da;
            let _e426 = da;
            fallA = (16384f / (16384f + dot(_e425, _e426)));
            let _e430 = db;
            let _e431 = db;
            fallB = (16384f / (16384f + dot(_e430, _e431)));
            let _e436 = p_1[3u];
            let _e437 = fallA;
            let _e439 = direction;
            let _e440 = da;
            let _e443 = fallA;
            let _e450 = q_2[3u];
            let _e451 = fallB;
            let _e453 = direction;
            let _e454 = db;
            let _e457 = fallB;
            direct = (((_e436 * _e437) * (1f + (((0.65f * dot(_e439, _e440)) * sqrt(_e443)) / 128f))) + ((_e450 * _e451) * (1f + (((0.65f * dot(_e453, _e454)) * sqrt(_e457)) / 128f))));
            let _e465 = p_1[3u];
            let _e467 = q_2[3u];
            let _e471 = direct;
            source = ((1f - (0.12f * max(_e465, _e467))) + (1.1f * _e471));
            let _e474 = transmission;
            let _e475 = nextT;
            let _e477 = source;
            let _e479 = scatter;
            scatter = (_e479 + ((_e474 - _e475) * _e477));
            let _e481 = (*lamp);
            let _e483 = pos;
            toLamp = (_e481.xyz - _e483);
            let _e485 = toLamp;
            let _e486 = toLamp;
            d2_ = dot(_e485, _e486);
            let _e489 = (*lamp)[3u];
            let _e490 = (_e489 > 0f);
            phi_1321_ = _e490;
            if _e490 {
                let _e491 = d2_;
                let _e493 = (*lamp)[3u];
                let _e495 = (*lamp)[3u];
                phi_1321_ = (_e491 < (_e493 * _e495));
            }
            let _e499 = phi_1321_;
            if _e499 {
                let _e500 = pos;
                let _e501 = gridLo;
                let _e503 = gridScale;
                uv_1 = clamp((((_e500 - _e501) * _e503) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e507 = uv_1;
                cell = min(floor(_e507), vec3<f32>(6f, 6f, 1f));
                let _e510 = uv_1;
                let _e511 = cell;
                w = (_e510 - _e511);
                let _e514 = cell[0u];
                x_1 = i32(_e514);
                let _e516 = x_1;
                if (_e516 < 4i) {
                    let _e518 = x_1;
                    let _e521 = (*maskA)[(_e518 & 3i)];
                    local = _e521;
                } else {
                    let _e522 = x_1;
                    let _e525 = (*maskB)[(_e522 & 3i)];
                    local = _e525;
                }
                let _e526 = local;
                a0_ = _e526;
                let _e527 = x_1;
                if (_e527 < 3i) {
                    let _e529 = x_1;
                    let _e533 = (*maskA)[((_e529 + 1i) & 3i)];
                    local_1 = _e533;
                } else {
                    let _e534 = x_1;
                    let _e538 = (*maskB)[((_e534 + 1i) & 3i)];
                    local_1 = _e538;
                }
                let _e539 = local_1;
                a1_ = _e539;
                let _e540 = a0_;
                let _e541 = a1_;
                let _e542 = a0_;
                let _e543 = a1_;
                let _e546 = cell[1u];
                let _e549 = cell[2u];
                packedBits = ((vec4<f32>(_e540, _e541, _e542, _e543) * exp2((-(_e546) - (8f * _e549)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e555 = packedBits;
                bits = floor(_e555);
                let _e557 = bits;
                shifted = floor((_e557 * 0.5f));
                let _e560 = bits;
                let _e561 = shifted;
                let _e564 = shifted;
                let _e565 = shifted;
                let _e571 = w[1u];
                vis = mix((_e560 - (_e561 * 2f)), (_e564 - (floor((_e565 * 0.5f)) * 2f)), vec4(_e571));
                let _e574 = vis;
                let _e576 = vis;
                let _e579 = w[0u];
                slices = mix(_e574.xz, _e576.yw, vec2(_e579));
                let _e583 = slices[0u];
                let _e585 = slices[1u];
                let _e587 = w[2u];
                visibility = mix(_e583, _e585, _e587);
                let _e589 = d2_;
                let _e591 = (*lamp)[3u];
                let _e593 = (*lamp)[3u];
                radial = (1f - (_e589 / (_e591 * _e593)));
                let _e597 = direction;
                let _e598 = toLamp;
                let _e600 = d2_;
                mu = (dot(_e597, _e598) / sqrt((_e600 + 64f)));
                let _e604 = mu;
                denom = (1.2025f - (0.9f * _e604));
                let _e607 = denom;
                let _e608 = denom;
                phase = (0.7975f / (_e607 * sqrt(_e608)));
                let _e612 = transmission;
                let _e613 = nextT;
                let _e615 = visibility;
                let _e617 = radial;
                let _e619 = radial;
                let _e621 = phase;
                let _e623 = shaft;
                shaft = (_e623 + (((((_e612 - _e613) * _e615) * _e617) * _e619) * _e621));
            }
            let _e625 = nextT;
            transmission = _e625;
            continue;
        } else {
            break;
        }
        continuing {
            let _e626 = i;
            i = (_e626 + 1i);
        }
    }
    let _e628 = transmission;
    let _e629 = scatter;
    let _e630 = shaft;
    return vec3<f32>(_e628, _e629, _e630);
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
    var sampledColor0_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
    var sampledColor1_: vec4<f32>;
    var param_69: u32;
    var param_70: vec2<f32>;
    var param_71: i32;
    var sampledColor2_: vec4<f32>;
    var param_72: u32;
    var param_73: vec2<f32>;
    var param_74: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_75: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_76: f32;
    var param_77: vec4<f32>;
    var phi_1728_: bool;

    let _e199 = unnamed.fogEyeT[3u];
    if (_e199 > 0f) {
        let _e201 = fog_tex_coord_1;
        let _e203 = unnamed.fogEyeT;
        let _e207 = unnamed.fogEyeT;
        param_57 = _e207.xyz;
        param_58 = (_e201 - _e203.xyz);
        let _e210 = unnamed.fogDistanceVector;
        param_59 = _e210;
        let _e212 = unnamed.fogDepthVector;
        param_60 = _e212;
        let _e215 = unnamed.fogEyeT[3u];
        param_61 = _e215;
        let _e217 = unnamed.fogLamp;
        param_62 = _e217;
        let _e219 = unnamed.fogMaskA;
        param_63 = _e219;
        let _e221 = unnamed.fogMaskB;
        param_64 = _e221;
        let _e222 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_57), (&param_58), (&param_59), (&param_60), (&param_61), (&param_62), (&param_63), (&param_64));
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
    param_65 = _e272.xyz;
    let _e274 = sRGBToLinear_u0028_vf3_u003b((&param_65));
    let _e276 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e274.x, _e274.y, _e274.z, _e276);
    param_66 = 0u;
    let _e281 = frag_tex_coord0_1;
    param_67 = _e281;
    param_68 = 0i;
    let _e282 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor0_ = _e282;
    param_69 = 1u;
    let _e283 = frag_tex_coord1_1;
    param_70 = _e283;
    param_71 = 1i;
    let _e284 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_69), (&param_70), (&param_71));
    sampledColor1_ = _e284;
    param_72 = 2u;
    let _e285 = frag_tex_coord2_1;
    param_73 = _e285;
    param_74 = 2i;
    let _e286 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_72), (&param_73), (&param_74));
    sampledColor2_ = _e286;
    let _e287 = sampledColor0_;
    let _e288 = frag_color0_;
    color0_ = (_e287 * _e288);
    if override_type_3_3 {
        let _e290 = sampledColor1_;
        color1_ = _e290;
        let _e291 = sampledColor2_;
        color2_ = _e291;
        let _e292 = color0_;
        let _e294 = color1_;
        let _e297 = color2_;
        let _e299 = ((_e292.xyz + _e294.xyz) + _e297.xyz);
        let _e301 = color0_[3u];
        let _e303 = color1_[3u];
        let _e306 = color2_[3u];
        base = vec4<f32>(_e299.x, _e299.y, _e299.z, ((_e301 * _e303) * _e306));
    } else {
        if override_type_3_4 {
            let _e312 = sampledColor1_;
            let _e313 = frag_color0_;
            color1_1 = (_e312 * _e313);
            let _e315 = sampledColor2_;
            let _e316 = frag_color0_;
            color2_1 = (_e315 * _e316);
            let _e318 = color0_;
            let _e320 = color1_1;
            let _e323 = color2_1;
            let _e325 = ((_e318.xyz + _e320.xyz) + _e323.xyz);
            let _e327 = color0_[3u];
            let _e329 = color1_1[3u];
            let _e332 = color2_1[3u];
            base = vec4<f32>(_e325.x, _e325.y, _e325.z, ((_e327 * _e329) * _e332));
        } else {
            let _e338 = sampledColor1_;
            color1_2 = _e338;
            let _e339 = sampledColor2_;
            color2_2 = _e339;
            let _e340 = color0_;
            let _e342 = color1_2;
            let _e345 = color2_2;
            let _e347 = ((_e340.xyz * _e342.xyz) * _e345.xyz);
            base[0u] = _e347.x;
            base[1u] = _e347.y;
            base[2u] = _e347.z;
            let _e355 = color0_[3u];
            let _e357 = color1_2[3u];
            let _e360 = color2_2[3u];
            base[3u] = ((_e355 * _e357) * _e360);
        }
    }
    let _e363 = base;
    param_75 = _e363.xyz;
    let _e365 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_75));
    base[0u] = _e365.x;
    base[1u] = _e365.y;
    base[2u] = _e365.z;
    phi_1728_ = override_type_3_5;
    if override_type_3_5 {
        let _e373 = unnamed.worldLightParams;
        phi_1728_ = any((_e373.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e378 = phi_1728_;
    if _e378 {
        let _e381 = unnamed.worldLightParams[1u];
        wetness = clamp(_e381, 0f, 1f);
        let _e385 = unnamed.worldLightParams[2u];
        frost = clamp(_e385, 0f, 1f);
        let _e387 = base;
        luminance = dot(_e387.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e390 = wetness;
        let _e392 = base;
        let _e394 = (_e392.xyz * mix(1f, 0.82f, _e390));
        base[0u] = _e394.x;
        base[1u] = _e394.y;
        base[2u] = _e394.z;
        let _e401 = base;
        let _e403 = luminance;
        let _e405 = luminance;
        let _e407 = luminance;
        let _e409 = frost;
        let _e412 = mix(_e401.xyz, vec3<f32>((_e403 * 0.88f), (_e405 * 0.94f), _e407), vec3((_e409 * 0.55f)));
        base[0u] = _e412.x;
        base[1u] = _e412.y;
        base[2u] = _e412.z;
    }
    let _e421 = unnamed.materialFactors[0u];
    if (_e421 >= 0f) {
        let _e424 = unnamed.materialBaseColor;
        let _e425 = base;
        base = (_e425 * _e424);
    }
    let _e427 = color0_;
    let _e430 = unnamed.emissionRadiance;
    let _e433 = base;
    let _e435 = (_e433.xyz + (_e427.xyz * _e430.xyz));
    base[0u] = _e435.x;
    base[1u] = _e435.y;
    base[2u] = _e435.z;
    let _e442 = wired_advanced_fog_enabled_u0028_();
    if _e442 {
        let _e443 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e443;
        if override_type_3_6 {
            let _e444 = fogAmount;
            let _e446 = base;
            let _e448 = (_e446.xyz * (1f - _e444));
            base[0u] = _e448.x;
            base[1u] = _e448.y;
            base[2u] = _e448.z;
        } else {
            if override_type_3_7 {
                let _e455 = fogAmount;
                let _e457 = base;
                base = (_e457 * (1f - _e455));
            } else {
                if override_type_3_8 {
                    let _e459 = fogAmount;
                    let _e462 = base[3u];
                    base[3u] = (_e462 * (1f - _e459));
                } else {
                    let _e465 = base;
                    let _e468 = unnamed.advancedFogColorDensity;
                    let _e470 = fogAmount;
                    let _e472 = mix(_e465.xyz, _e468.xyz, vec3(_e470));
                    base[0u] = _e472.x;
                    base[1u] = _e472.y;
                    base[2u] = _e472.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e479 = base;
            let _e482 = fog[3u];
            let _e484 = (_e479.xyz * (1f - _e482));
            base[0u] = _e484.x;
            base[1u] = _e484.y;
            base[2u] = _e484.z;
        } else {
            if override_type_3_10 {
                let _e491 = base;
                let _e493 = fog[3u];
                base = (_e491 * (1f - _e493));
            } else {
                if override_type_3_11 {
                    let _e497 = base[3u];
                    let _e499 = fog[3u];
                    base[3u] = (_e497 * (1f - _e499));
                } else {
                    let _e503 = base;
                    let _e504 = fog;
                    let _e506 = fog[3u];
                    base = mix(_e503, _e504, vec4(_e506));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e510 = base[3u];
        if (_e510 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e512 = base;
            let _e514 = base;
            if (dot(_e512.xyz, _e514.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e518 = base;
    out_color = _e518;
    param_76 = 1f;
    let _e519 = base;
    param_77 = _e519;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_76), (&param_77));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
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
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
