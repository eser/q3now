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
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e156 = (*value);
    let _e157 = (*value);
    let _e159 = all((_e156 == _e157));
    phi_145_ = _e159;
    if _e159 {
        let _e160 = (*value);
        phi_145_ = all((abs(_e160) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e165 = phi_145_;
    return _e165;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e156 = (*value_1);
    let _e157 = (*value_1);
    let _e159 = all((_e156 == _e157));
    phi_130_ = _e159;
    if _e159 {
        let _e160 = (*value_1);
        phi_130_ = all((abs(_e160) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e165 = phi_130_;
    return _e165;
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
    let _e167 = temporalOutcome_1;
    let _e168 = (_e167 != 1u);
    phi_169_ = _e168;
    if !(_e168) {
        let _e170 = temporalCurrentClip_1;
        param = _e170;
        let _e171 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e171);
    }
    let _e174 = phi_169_;
    phi_178_ = _e174;
    if !(_e174) {
        let _e176 = temporalPreviousClip_1;
        param_1 = _e176;
        let _e177 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e177);
    }
    let _e180 = phi_178_;
    phi_188_ = _e180;
    if !(_e180) {
        let _e183 = temporalCurrentClip_1[3u];
        phi_188_ = (_e183 <= 0.000001f);
    }
    let _e186 = phi_188_;
    phi_195_ = _e186;
    if !(_e186) {
        let _e189 = temporalPreviousClip_1[3u];
        phi_195_ = (_e189 <= 0.000001f);
    }
    let _e192 = phi_195_;
    if _e192 {
        return;
    }
    let _e193 = temporalCurrentClip_1;
    let _e196 = temporalCurrentClip_1[3u];
    currentNdc = (_e193.xy / vec2(_e196));
    let _e199 = temporalPreviousClip_1;
    let _e202 = temporalPreviousClip_1[3u];
    previousNdc = (_e199.xy / vec2(_e202));
    let _e205 = currentNdc;
    param_2 = _e205;
    let _e206 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e207 = !(_e206);
    phi_224_ = _e207;
    if !(_e207) {
        let _e209 = previousNdc;
        param_3 = _e209;
        let _e210 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e210);
    }
    let _e213 = phi_224_;
    if _e213 {
        return;
    }
    let _e214 = currentNdc;
    currentUv = ((_e214 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e217 = previousNdc;
    previousUv = ((_e217 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e220 = currentUv;
    let _e221 = previousUv;
    velocity = (_e220 - _e221);
    let _e223 = velocity;
    param_4 = _e223;
    let _e224 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e224) {
        return;
    }
    let _e226 = velocity;
    out_temporal_velocity = _e226;
    let _e227 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e227, 0f, 1f), 0f, 0f, 1f);
    return;
}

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

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e162 = (*worldDepth);
    let _e163 = (*receiver);
    let _e164 = (*bias);
    world = select(1f, 0.88f, (_e162 < (_e163 - _e164)));
    let _e168 = world;
    let _e169 = (*shell);
    let _e170 = world;
    filtered = (_e168 + ((_e169 - _e170) * 0.35f));
    let _e174 = (*opaque);
    let _e175 = filtered;
    let _e177 = (*opaque);
    let _e178 = filtered;
    return select(_e178, _e177, (_e174 < _e175));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e162 = (*receiver_1);
    let _e163 = (*bias_1);
    z = (_e162 - _e163);
    let _e165 = (*worldDepth_1);
    let _e166 = z;
    world_1 = select(1f, 0.88f, (_e165 < _e166));
    let _e169 = (*modelDepth);
    let _e170 = z;
    let _e171 = (_e169 >= _e170);
    phi_510_ = _e171;
    if !(_e171) {
        let _e173 = (*worldDepth_1);
        let _e174 = (*modelDepth);
        let _e176 = (*worldDepth_1);
        let _e177 = z;
        phi_510_ = ((_e173 > _e174) && (_e176 < _e177));
    }
    let _e181 = phi_510_;
    if _e181 {
        let _e182 = world_1;
        return _e182;
    }
    let _e183 = (*receiver_1);
    let _e184 = (*modelDepth);
    gap = ((_e183 - _e184) * 8192f);
    let _e187 = world_1;
    let _e188 = gap;
    return (_e187 * (0.48f + (0.52f * smoothstep(80f, 112f, _e188))));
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

    let _e191 = (*receiver_2);
    let _e192 = (*bias_2);
    z_1 = (_e191 - _e192);
    let _e194 = (*d00_);
    let _e195 = z_1;
    let _e197 = (*d10_);
    let _e198 = z_1;
    let _e201 = (*d01_);
    let _e202 = z_1;
    let _e205 = (*d11_);
    let _e206 = z_1;
    if ((((_e194 >= _e195) && (_e197 >= _e198)) && (_e201 >= _e202)) && (_e205 >= _e206)) {
        let _e209 = (*worldDepth_2);
        let _e210 = z_1;
        return select(1f, 0.88f, (_e209 < _e210));
    }
    let _e213 = (*worldDepth_2);
    param_5 = _e213;
    let _e214 = (*d00_);
    param_6 = _e214;
    let _e215 = (*receiver_2);
    param_7 = _e215;
    let _e216 = (*bias_2);
    param_8 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e217;
    let _e218 = (*worldDepth_2);
    param_9 = _e218;
    let _e219 = (*d10_);
    param_10 = _e219;
    let _e220 = (*receiver_2);
    param_11 = _e220;
    let _e221 = (*bias_2);
    param_12 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e222;
    let _e223 = (*worldDepth_2);
    param_13 = _e223;
    let _e224 = (*d01_);
    param_14 = _e224;
    let _e225 = (*receiver_2);
    param_15 = _e225;
    let _e226 = (*bias_2);
    param_16 = _e226;
    let _e227 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e227;
    let _e228 = (*worldDepth_2);
    param_17 = _e228;
    let _e229 = (*d11_);
    param_18 = _e229;
    let _e230 = (*receiver_2);
    param_19 = _e230;
    let _e231 = (*bias_2);
    param_20 = _e231;
    let _e232 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e232;
    let _e233 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e233);
    let _e235 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e235);
    let _e237 = a;
    let _e238 = b;
    let _e239 = a;
    let _e241 = (*x);
    row0_ = (_e237 + ((_e238 - _e239) * _e241));
    let _e244 = c;
    let _e245 = d;
    let _e246 = c;
    let _e248 = (*x);
    row1_ = (_e244 + ((_e245 - _e246) * _e248));
    let _e251 = row0_;
    let _e252 = row1_;
    let _e253 = row0_;
    let _e255 = (*y);
    mean = (_e251 + ((_e252 - _e253) * _e255));
    let _e258 = a;
    let _e259 = a;
    let _e261 = b;
    let _e262 = b;
    let _e264 = a;
    let _e265 = a;
    let _e268 = (*x);
    sq0_ = ((_e258 * _e259) + (((_e261 * _e262) - (_e264 * _e265)) * _e268));
    let _e271 = c;
    let _e272 = c;
    let _e274 = d;
    let _e275 = d;
    let _e277 = c;
    let _e278 = c;
    let _e281 = (*x);
    sq1_ = ((_e271 * _e272) + (((_e274 * _e275) - (_e277 * _e278)) * _e281));
    let _e284 = sq0_;
    let _e285 = sq1_;
    let _e286 = sq0_;
    let _e288 = (*y);
    let _e291 = mean;
    let _e292 = mean;
    variance = ((_e284 + ((_e285 - _e286) * _e288)) - (_e291 * _e292));
    let _e295 = mean;
    let _e296 = variance;
    return (_e295 - (1.75f * _e296));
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
    let _e200 = (*world_2);
    param_21 = _e200;
    param_22 = _e175.x;
    param_23 = _e183.x;
    param_24 = _e191.x;
    param_25 = _e199.x;
    let _e206 = (*f)[0u];
    param_26 = _e206;
    let _e208 = (*f)[1u];
    param_27 = _e208;
    let _e209 = (*z_2);
    param_28 = _e209;
    let _e210 = (*bias_3);
    param_29 = _e210;
    let _e211 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e211;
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
        let _e183 = c_1;
        if (_e183 < 3i) {
            let _e185 = c_1;
            let _e188 = unnamed.cascadeMVP[_e185];
            let _e189 = (*worldPos);
            p = (_e188 * vec4<f32>(_e189.x, _e189.y, _e189.z, 1f)).xyz;
            let _e197 = p[0u];
            let _e200 = p[1u];
            let _e203 = (max(abs(_e197), abs(_e200)) >= 0.99f);
            phi_784_ = _e203;
            if !(_e203) {
                let _e206 = p[2u];
                phi_784_ = (_e206 <= 0f);
            }
            let _e209 = phi_784_;
            phi_791_ = _e209;
            if !(_e209) {
                let _e212 = p[2u];
                phi_791_ = (_e212 >= 1f);
            }
            let _e215 = phi_791_;
            if _e215 {
                continue;
            }
            let _e216 = c_1;
            (*outCascade) = _e216;
            let _e217 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e217).y;
            let _e220 = p;
            let _e224 = edge;
            texel = ((_e220.xy + vec2(1f)) * (0.5f * f32(_e224)));
            let _e228 = texel;
            let _e229 = vec2<i32>(_e228);
            let _e230 = c_1;
            let _e233 = vec3<i32>(_e229.x, _e229.y, _e230);
            let _e239 = textureLoad(shadowMap, vec2<i32>(_e233.x, _e233.y), i32(_e233.z), 0i);
            world_3 = _e239.x;
            let _e241 = texel;
            let _e244 = vec2<i32>((_e241 - vec2(0.5f)));
            let _e245 = c_1;
            let _e249 = edge;
            q_1 = (vec3<i32>(_e244.x, _e244.y, _e245) + vec3<i32>(_e249, 0i, 0i));
            let _e252 = texel;
            f_1 = fract((_e252 - vec2(0.5f)));
            let _e256 = c_1;
            let _e257 = c_1;
            bias_4 = ((1.5f + (f32((_e256 * _e257)) * 2f)) / 8192f);
            let _e263 = q_1;
            param_30 = _e263;
            let _e264 = f_1;
            param_31 = _e264;
            let _e265 = world_3;
            param_32 = _e265;
            let _e267 = p[2u];
            param_33 = _e267;
            let _e268 = bias_4;
            param_34 = _e268;
            let _e269 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e269;
            let _e272 = unnamed.cascadeSplits[3u];
            if (_e272 <= 0f) {
                let _e274 = opaque_1;
                return _e274;
            }
            let _e275 = q_1;
            let _e276 = edge;
            param_35 = (_e275 + vec3<i32>(_e276, 0i, 0i));
            let _e279 = f_1;
            param_36 = _e279;
            let _e280 = world_3;
            param_37 = _e280;
            let _e282 = p[2u];
            param_38 = _e282;
            let _e283 = bias_4;
            param_39 = _e283;
            let _e284 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e284;
            let _e285 = opaque_1;
            param_40 = _e285;
            let _e286 = shell_1;
            param_41 = _e286;
            let _e287 = world_3;
            param_42 = _e287;
            let _e289 = p[2u];
            param_43 = _e289;
            let _e290 = bias_4;
            param_44 = _e290;
            let _e291 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e291;
        } else {
            break;
        }
        continuing {
            let _e292 = c_1;
            c_1 = (_e292 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e161 = (*rgb);
    let _e162 = shadowData_1;
    param_45 = _e162.xyz;
    let _e165 = shadowData_1[3u];
    param_46 = _e165;
    let _e166 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e167 = param_47;
    ignoredCascade = _e167;
    return (_e161 * _e166);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e156 = (*staticLighting);
    return (_e156 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;
    var param_51: vec3<f32>;
    var param_52: vec2<f32>;

    param_48 = lightmap_slot;
    let _e161 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e161) {
        let _e163 = (*rgb_1);
        return _e163;
    }
    if override_type_3_ {
        let _e164 = (*rgb_1);
        param_49 = _e164;
        let _e165 = frag_tex_coord0_1;
        param_50 = _e165;
        let _e166 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e166;
    }
    if override_type_3_1 {
        let _e167 = (*rgb_1);
        param_51 = _e167;
        let _e168 = frag_tex_coord1_1;
        param_52 = _e168;
        let _e169 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_51), (&param_52));
        return _e169;
    }
    let _e170 = (*rgb_1);
    return _e170;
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

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e159 = (*c_2);
    (*c_2) = max(_e159, vec3<f32>(0f, 0f, 0f));
    let _e161 = (*c_2);
    cutoff = (_e161 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e163 = (*c_2);
    lo = (_e163 / vec3(12.92f));
    let _e166 = (*c_2);
    hi = pow(((_e166 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e171 = hi;
    let _e172 = lo;
    let _e173 = cutoff;
    return mix(_e171, _e172, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e173));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;

    let _e161 = (*role);
    let _e163 = (*role);
    let _e168 = unnamed.packed_indices[(_e161 / 4u)][(_e163 % 4u)];
    let _e171 = (*role);
    let _e173 = (*role);
    let _e178 = unnamed.packed_indices[(_e171 / 4u)][(_e173 % 4u)];
    let _e183 = (*uv);
    let _e184 = textureSample(wired_bindless_images[(_e168 & 4095u)], wired_bindless_samplers[((_e178 >> bitcast<u32>(12i)) & 255u)], _e183);
    c_3 = _e184;
    let _e185 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e185))) == 0i) {
        let _e190 = c_3;
        param_53 = _e190.xyz;
        let _e192 = sRGBToLinear_u0028_vf3_u003b((&param_53));
        c_3[0u] = _e192.x;
        c_3[1u] = _e192.y;
        c_3[2u] = _e192.z;
    }
    let _e199 = (*slot);
    if (lightmap_slot == (_e199 + 1i)) {
        let _e202 = c_3;
        param_54 = _e202.xyz;
        let _e204 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_54));
        c_3[0u] = _e204.x;
        c_3[1u] = _e204.y;
        c_3[2u] = _e204.z;
    }
    let _e211 = c_3;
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
    var phi_1311_: bool;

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
            phi_1311_ = _e488;
            if _e488 {
                let _e489 = d2_;
                let _e491 = (*lamp)[3u];
                let _e493 = (*lamp)[3u];
                phi_1311_ = (_e489 < (_e491 * _e493));
            }
            let _e497 = phi_1311_;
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
    var sampledColor0_: vec4<f32>;
    var param_64: u32;
    var param_65: vec2<f32>;
    var param_66: i32;
    var sampledColor1_: vec4<f32>;
    var param_67: u32;
    var param_68: vec2<f32>;
    var param_69: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_70: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_71: f32;
    var param_72: vec4<f32>;
    var phi_1686_: bool;

    let _e190 = unnamed.fogEyeT[3u];
    if (_e190 > 0f) {
        let _e192 = fog_tex_coord_1;
        let _e194 = unnamed.fogEyeT;
        let _e198 = unnamed.fogEyeT;
        param_55 = _e198.xyz;
        param_56 = (_e192 - _e194.xyz);
        let _e201 = unnamed.fogDistanceVector;
        param_57 = _e201;
        let _e203 = unnamed.fogDepthVector;
        param_58 = _e203;
        let _e206 = unnamed.fogEyeT[3u];
        param_59 = _e206;
        let _e208 = unnamed.fogLamp;
        param_60 = _e208;
        let _e210 = unnamed.fogMaskA;
        param_61 = _e210;
        let _e212 = unnamed.fogMaskB;
        param_62 = _e212;
        let _e213 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_55), (&param_56), (&param_57), (&param_58), (&param_59), (&param_60), (&param_61), (&param_62));
        transfer = _e213;
        let _e215 = transfer[0u];
        opacity = (1f - _e215);
        let _e218 = unnamed.fogColor;
        let _e221 = transfer[1u];
        let _e224 = unnamed.fogRgb;
        let _e227 = transfer[2u];
        let _e230 = opacity;
        let _e233 = (((_e218.xyz * _e221) + (_e224.xyz * _e227)) / vec3(max(_e230, 0.000001f)));
        let _e234 = opacity;
        let _e237 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e233.x, _e233.y, _e233.z, (_e234 * _e237));
    } else {
        let _e246 = unnamed.packed_indices[0i][3u];
        let _e252 = unnamed.packed_indices[0i][3u];
        let _e257 = fog_tex_coord_1;
        let _e259 = textureSample(wired_bindless_images[(_e246 & 4095u)], wired_bindless_samplers[((_e252 >> bitcast<u32>(12i)) & 255u)], _e257.xy);
        let _e261 = unnamed.fogColor;
        fog = (_e259 * _e261);
    }
    let _e263 = frag_color0In_1;
    param_63 = _e263.xyz;
    let _e265 = sRGBToLinear_u0028_vf3_u003b((&param_63));
    let _e267 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e265.x, _e265.y, _e265.z, _e267);
    param_64 = 0u;
    let _e272 = frag_tex_coord0_1;
    param_65 = _e272;
    param_66 = 0i;
    let _e273 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_64), (&param_65), (&param_66));
    sampledColor0_ = _e273;
    param_67 = 1u;
    let _e274 = frag_tex_coord1_1;
    param_68 = _e274;
    param_69 = 1i;
    let _e275 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_67), (&param_68), (&param_69));
    sampledColor1_ = _e275;
    let _e276 = sampledColor0_;
    let _e277 = frag_color0_;
    color0_ = (_e276 * _e277);
    if override_type_3_2 {
        let _e279 = sampledColor1_;
        color1_ = _e279;
        let _e280 = color0_;
        let _e282 = color1_;
        let _e284 = (_e280.xyz + _e282.xyz);
        let _e286 = color0_[3u];
        let _e288 = color1_[3u];
        base = vec4<f32>(_e284.x, _e284.y, _e284.z, (_e286 * _e288));
    } else {
        if override_type_3_3 {
            let _e294 = sampledColor1_;
            let _e295 = frag_color0_;
            color1_1 = (_e294 * _e295);
            let _e297 = color0_;
            let _e299 = color1_1;
            let _e301 = (_e297.xyz + _e299.xyz);
            let _e303 = color0_[3u];
            let _e305 = color1_1[3u];
            base = vec4<f32>(_e301.x, _e301.y, _e301.z, (_e303 * _e305));
        } else {
            let _e311 = sampledColor1_;
            color1_2 = _e311;
            let _e312 = color0_;
            let _e314 = color1_2;
            let _e316 = (_e312.xyz * _e314.xyz);
            base[0u] = _e316.x;
            base[1u] = _e316.y;
            base[2u] = _e316.z;
            let _e324 = color0_[3u];
            let _e326 = color1_2[3u];
            base[3u] = (_e324 * _e326);
        }
    }
    let _e329 = base;
    param_70 = _e329.xyz;
    let _e331 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_70));
    base[0u] = _e331.x;
    base[1u] = _e331.y;
    base[2u] = _e331.z;
    phi_1686_ = override_type_3_4;
    if override_type_3_4 {
        let _e339 = unnamed.worldLightParams;
        phi_1686_ = any((_e339.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e344 = phi_1686_;
    if _e344 {
        let _e347 = unnamed.worldLightParams[1u];
        wetness = clamp(_e347, 0f, 1f);
        let _e351 = unnamed.worldLightParams[2u];
        frost = clamp(_e351, 0f, 1f);
        let _e353 = base;
        luminance = dot(_e353.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e356 = wetness;
        let _e358 = base;
        let _e360 = (_e358.xyz * mix(1f, 0.82f, _e356));
        base[0u] = _e360.x;
        base[1u] = _e360.y;
        base[2u] = _e360.z;
        let _e367 = base;
        let _e369 = luminance;
        let _e371 = luminance;
        let _e373 = luminance;
        let _e375 = frost;
        let _e378 = mix(_e367.xyz, vec3<f32>((_e369 * 0.88f), (_e371 * 0.94f), _e373), vec3((_e375 * 0.55f)));
        base[0u] = _e378.x;
        base[1u] = _e378.y;
        base[2u] = _e378.z;
    }
    let _e387 = unnamed.materialFactors[0u];
    if (_e387 >= 0f) {
        let _e390 = unnamed.materialBaseColor;
        let _e391 = base;
        base = (_e391 * _e390);
    }
    let _e393 = color0_;
    let _e396 = unnamed.emissionRadiance;
    let _e399 = base;
    let _e401 = (_e399.xyz + (_e393.xyz * _e396.xyz));
    base[0u] = _e401.x;
    base[1u] = _e401.y;
    base[2u] = _e401.z;
    let _e408 = wired_advanced_fog_enabled_u0028_();
    if _e408 {
        let _e409 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e409;
        if override_type_3_5 {
            let _e410 = fogAmount;
            let _e412 = base;
            let _e414 = (_e412.xyz * (1f - _e410));
            base[0u] = _e414.x;
            base[1u] = _e414.y;
            base[2u] = _e414.z;
        } else {
            if override_type_3_6 {
                let _e421 = fogAmount;
                let _e423 = base;
                base = (_e423 * (1f - _e421));
            } else {
                if override_type_3_7 {
                    let _e425 = fogAmount;
                    let _e428 = base[3u];
                    base[3u] = (_e428 * (1f - _e425));
                } else {
                    let _e431 = base;
                    let _e434 = unnamed.advancedFogColorDensity;
                    let _e436 = fogAmount;
                    let _e438 = mix(_e431.xyz, _e434.xyz, vec3(_e436));
                    base[0u] = _e438.x;
                    base[1u] = _e438.y;
                    base[2u] = _e438.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e445 = base;
            let _e448 = fog[3u];
            let _e450 = (_e445.xyz * (1f - _e448));
            base[0u] = _e450.x;
            base[1u] = _e450.y;
            base[2u] = _e450.z;
        } else {
            if override_type_3_9 {
                let _e457 = base;
                let _e459 = fog[3u];
                base = (_e457 * (1f - _e459));
            } else {
                if override_type_3_10 {
                    let _e463 = base[3u];
                    let _e465 = fog[3u];
                    base[3u] = (_e463 * (1f - _e465));
                } else {
                    let _e469 = base;
                    let _e470 = fog;
                    let _e472 = fog[3u];
                    base = mix(_e469, _e470, vec4(_e472));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e476 = base[3u];
        if (_e476 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e478 = base;
            let _e480 = base;
            if (dot(_e478.xyz, _e480.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e484 = base;
    out_color = _e484;
    param_71 = 1f;
    let _e485 = base;
    param_72 = _e485;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_71), (&param_72));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
