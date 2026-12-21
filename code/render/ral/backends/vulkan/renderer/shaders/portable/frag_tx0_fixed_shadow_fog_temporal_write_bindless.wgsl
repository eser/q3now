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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_145_: bool;

    let _e152 = (*value);
    let _e153 = (*value);
    let _e155 = all((_e152 == _e153));
    phi_145_ = _e155;
    if _e155 {
        let _e156 = (*value);
        phi_145_ = all((abs(_e156) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e161 = phi_145_;
    return _e161;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_130_: bool;

    let _e152 = (*value_1);
    let _e153 = (*value_1);
    let _e155 = all((_e152 == _e153));
    phi_130_ = _e155;
    if _e155 {
        let _e156 = (*value_1);
        phi_130_ = all((abs(_e156) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e161 = phi_130_;
    return _e161;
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
    let _e163 = temporalOutcome_1;
    let _e164 = (_e163 != 1u);
    phi_169_ = _e164;
    if !(_e164) {
        let _e166 = temporalCurrentClip_1;
        param = _e166;
        let _e167 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_169_ = !(_e167);
    }
    let _e170 = phi_169_;
    phi_178_ = _e170;
    if !(_e170) {
        let _e172 = temporalPreviousClip_1;
        param_1 = _e172;
        let _e173 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_178_ = !(_e173);
    }
    let _e176 = phi_178_;
    phi_188_ = _e176;
    if !(_e176) {
        let _e179 = temporalCurrentClip_1[3u];
        phi_188_ = (_e179 <= 0.000001f);
    }
    let _e182 = phi_188_;
    phi_195_ = _e182;
    if !(_e182) {
        let _e185 = temporalPreviousClip_1[3u];
        phi_195_ = (_e185 <= 0.000001f);
    }
    let _e188 = phi_195_;
    if _e188 {
        return;
    }
    let _e189 = temporalCurrentClip_1;
    let _e192 = temporalCurrentClip_1[3u];
    currentNdc = (_e189.xy / vec2(_e192));
    let _e195 = temporalPreviousClip_1;
    let _e198 = temporalPreviousClip_1[3u];
    previousNdc = (_e195.xy / vec2(_e198));
    let _e201 = currentNdc;
    param_2 = _e201;
    let _e202 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e203 = !(_e202);
    phi_224_ = _e203;
    if !(_e203) {
        let _e205 = previousNdc;
        param_3 = _e205;
        let _e206 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_224_ = !(_e206);
    }
    let _e209 = phi_224_;
    if _e209 {
        return;
    }
    let _e210 = currentNdc;
    currentUv = ((_e210 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e213 = previousNdc;
    previousUv = ((_e213 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e216 = currentUv;
    let _e217 = previousUv;
    velocity = (_e216 - _e217);
    let _e219 = velocity;
    param_4 = _e219;
    let _e220 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e220) {
        return;
    }
    let _e222 = velocity;
    out_temporal_velocity = _e222;
    let _e223 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e223, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e154 + 0.5f));
    let _e159 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e161 = fogType;
    let _e164 = fogType;
    return (((_e159 > 0.5f) && (_e161 >= 1i)) && (_e164 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e154 = wired_advanced_fog_enabled_u0028_();
    if !(_e154) {
        return 0f;
    }
    let _e157 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e157, 0.000001f));
    let _e162 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e162 + 0.5f));
    let _e165 = fogType_1;
    if (_e165 == 1i) {
        let _e169 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e169 <= 0f) {
            return 0f;
        }
        let _e171 = viewDepth;
        let _e174 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e171 / _e174), 0f, 1f);
    }
    let _e179 = unnamed.advancedFogColorDensity[3u];
    let _e181 = viewDepth;
    opticalDepth = (max(_e179, 0f) * _e181);
    let _e183 = fogType_1;
    if (_e183 == 2i) {
        let _e185 = opticalDepth;
        return clamp((1f - exp(-(_e185))), 0f, 1f);
    }
    let _e190 = opticalDepth;
    let _e191 = opticalDepth;
    return clamp((1f - exp(-((_e190 * _e191)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e158 = (*worldDepth);
    let _e159 = (*receiver);
    let _e160 = (*bias);
    world = select(1f, 0.88f, (_e158 < (_e159 - _e160)));
    let _e164 = world;
    let _e165 = (*shell);
    let _e166 = world;
    filtered = (_e164 + ((_e165 - _e166) * 0.35f));
    let _e170 = (*opaque);
    let _e171 = filtered;
    let _e173 = (*opaque);
    let _e174 = filtered;
    return select(_e174, _e173, (_e170 < _e171));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_510_: bool;

    let _e158 = (*receiver_1);
    let _e159 = (*bias_1);
    z = (_e158 - _e159);
    let _e161 = (*worldDepth_1);
    let _e162 = z;
    world_1 = select(1f, 0.88f, (_e161 < _e162));
    let _e165 = (*modelDepth);
    let _e166 = z;
    let _e167 = (_e165 >= _e166);
    phi_510_ = _e167;
    if !(_e167) {
        let _e169 = (*worldDepth_1);
        let _e170 = (*modelDepth);
        let _e172 = (*worldDepth_1);
        let _e173 = z;
        phi_510_ = ((_e169 > _e170) && (_e172 < _e173));
    }
    let _e177 = phi_510_;
    if _e177 {
        let _e178 = world_1;
        return _e178;
    }
    let _e179 = (*receiver_1);
    let _e180 = (*modelDepth);
    gap = ((_e179 - _e180) * 8192f);
    let _e183 = world_1;
    let _e184 = gap;
    return (_e183 * (0.48f + (0.52f * smoothstep(80f, 112f, _e184))));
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

    let _e187 = (*receiver_2);
    let _e188 = (*bias_2);
    z_1 = (_e187 - _e188);
    let _e190 = (*d00_);
    let _e191 = z_1;
    let _e193 = (*d10_);
    let _e194 = z_1;
    let _e197 = (*d01_);
    let _e198 = z_1;
    let _e201 = (*d11_);
    let _e202 = z_1;
    if ((((_e190 >= _e191) && (_e193 >= _e194)) && (_e197 >= _e198)) && (_e201 >= _e202)) {
        let _e205 = (*worldDepth_2);
        let _e206 = z_1;
        return select(1f, 0.88f, (_e205 < _e206));
    }
    let _e209 = (*worldDepth_2);
    param_5 = _e209;
    let _e210 = (*d00_);
    param_6 = _e210;
    let _e211 = (*receiver_2);
    param_7 = _e211;
    let _e212 = (*bias_2);
    param_8 = _e212;
    let _e213 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e213;
    let _e214 = (*worldDepth_2);
    param_9 = _e214;
    let _e215 = (*d10_);
    param_10 = _e215;
    let _e216 = (*receiver_2);
    param_11 = _e216;
    let _e217 = (*bias_2);
    param_12 = _e217;
    let _e218 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e218;
    let _e219 = (*worldDepth_2);
    param_13 = _e219;
    let _e220 = (*d01_);
    param_14 = _e220;
    let _e221 = (*receiver_2);
    param_15 = _e221;
    let _e222 = (*bias_2);
    param_16 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c = _e223;
    let _e224 = (*worldDepth_2);
    param_17 = _e224;
    let _e225 = (*d11_);
    param_18 = _e225;
    let _e226 = (*receiver_2);
    param_19 = _e226;
    let _e227 = (*bias_2);
    param_20 = _e227;
    let _e228 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e228;
    let _e229 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e229);
    let _e231 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e231);
    let _e233 = a;
    let _e234 = b;
    let _e235 = a;
    let _e237 = (*x);
    row0_ = (_e233 + ((_e234 - _e235) * _e237));
    let _e240 = c;
    let _e241 = d;
    let _e242 = c;
    let _e244 = (*x);
    row1_ = (_e240 + ((_e241 - _e242) * _e244));
    let _e247 = row0_;
    let _e248 = row1_;
    let _e249 = row0_;
    let _e251 = (*y);
    mean = (_e247 + ((_e248 - _e249) * _e251));
    let _e254 = a;
    let _e255 = a;
    let _e257 = b;
    let _e258 = b;
    let _e260 = a;
    let _e261 = a;
    let _e264 = (*x);
    sq0_ = ((_e254 * _e255) + (((_e257 * _e258) - (_e260 * _e261)) * _e264));
    let _e267 = c;
    let _e268 = c;
    let _e270 = d;
    let _e271 = d;
    let _e273 = c;
    let _e274 = c;
    let _e277 = (*x);
    sq1_ = ((_e267 * _e268) + (((_e270 * _e271) - (_e273 * _e274)) * _e277));
    let _e280 = sq0_;
    let _e281 = sq1_;
    let _e282 = sq0_;
    let _e284 = (*y);
    let _e287 = mean;
    let _e288 = mean;
    variance = ((_e280 + ((_e281 - _e282) * _e284)) - (_e287 * _e288));
    let _e291 = mean;
    let _e292 = variance;
    return (_e291 - (1.75f * _e292));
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

    let _e165 = (*q);
    let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
    let _e172 = (*q);
    let _e173 = (_e172 + vec3<i32>(1i, 0i, 0i));
    let _e179 = textureLoad(shadowMap, vec2<i32>(_e173.x, _e173.y), i32(_e173.z), 0i);
    let _e180 = (*q);
    let _e181 = (_e180 + vec3<i32>(0i, 1i, 0i));
    let _e187 = textureLoad(shadowMap, vec2<i32>(_e181.x, _e181.y), i32(_e181.z), 0i);
    let _e188 = (*q);
    let _e189 = (_e188 + vec3<i32>(1i, 1i, 0i));
    let _e195 = textureLoad(shadowMap, vec2<i32>(_e189.x, _e189.y), i32(_e189.z), 0i);
    let _e196 = (*world_2);
    param_21 = _e196;
    param_22 = _e171.x;
    param_23 = _e179.x;
    param_24 = _e187.x;
    param_25 = _e195.x;
    let _e202 = (*f)[0u];
    param_26 = _e202;
    let _e204 = (*f)[1u];
    param_27 = _e204;
    let _e205 = (*z_2);
    param_28 = _e205;
    let _e206 = (*bias_3);
    param_29 = _e206;
    let _e207 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e207;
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
        let _e179 = c_1;
        if (_e179 < 3i) {
            let _e181 = c_1;
            let _e184 = unnamed.cascadeMVP[_e181];
            let _e185 = (*worldPos);
            p = (_e184 * vec4<f32>(_e185.x, _e185.y, _e185.z, 1f)).xyz;
            let _e193 = p[0u];
            let _e196 = p[1u];
            let _e199 = (max(abs(_e193), abs(_e196)) >= 0.99f);
            phi_784_ = _e199;
            if !(_e199) {
                let _e202 = p[2u];
                phi_784_ = (_e202 <= 0f);
            }
            let _e205 = phi_784_;
            phi_791_ = _e205;
            if !(_e205) {
                let _e208 = p[2u];
                phi_791_ = (_e208 >= 1f);
            }
            let _e211 = phi_791_;
            if _e211 {
                continue;
            }
            let _e212 = c_1;
            (*outCascade) = _e212;
            let _e213 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e213).y;
            let _e216 = p;
            let _e220 = edge;
            texel = ((_e216.xy + vec2(1f)) * (0.5f * f32(_e220)));
            let _e224 = texel;
            let _e225 = vec2<i32>(_e224);
            let _e226 = c_1;
            let _e229 = vec3<i32>(_e225.x, _e225.y, _e226);
            let _e235 = textureLoad(shadowMap, vec2<i32>(_e229.x, _e229.y), i32(_e229.z), 0i);
            world_3 = _e235.x;
            let _e237 = texel;
            let _e240 = vec2<i32>((_e237 - vec2(0.5f)));
            let _e241 = c_1;
            let _e245 = edge;
            q_1 = (vec3<i32>(_e240.x, _e240.y, _e241) + vec3<i32>(_e245, 0i, 0i));
            let _e248 = texel;
            f_1 = fract((_e248 - vec2(0.5f)));
            let _e252 = c_1;
            let _e253 = c_1;
            bias_4 = ((1.5f + (f32((_e252 * _e253)) * 2f)) / 8192f);
            let _e259 = q_1;
            param_30 = _e259;
            let _e260 = f_1;
            param_31 = _e260;
            let _e261 = world_3;
            param_32 = _e261;
            let _e263 = p[2u];
            param_33 = _e263;
            let _e264 = bias_4;
            param_34 = _e264;
            let _e265 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e265;
            let _e268 = unnamed.cascadeSplits[3u];
            if (_e268 <= 0f) {
                let _e270 = opaque_1;
                return _e270;
            }
            let _e271 = q_1;
            let _e272 = edge;
            param_35 = (_e271 + vec3<i32>(_e272, 0i, 0i));
            let _e275 = f_1;
            param_36 = _e275;
            let _e276 = world_3;
            param_37 = _e276;
            let _e278 = p[2u];
            param_38 = _e278;
            let _e279 = bias_4;
            param_39 = _e279;
            let _e280 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e280;
            let _e281 = opaque_1;
            param_40 = _e281;
            let _e282 = shell_1;
            param_41 = _e282;
            let _e283 = world_3;
            param_42 = _e283;
            let _e285 = p[2u];
            param_43 = _e285;
            let _e286 = bias_4;
            param_44 = _e286;
            let _e287 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_40), (&param_41), (&param_42), (&param_43), (&param_44));
            return _e287;
        } else {
            break;
        }
        continuing {
            let _e288 = c_1;
            c_1 = (_e288 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_45: vec3<f32>;
    var param_46: f32;
    var param_47: i32;

    let _e157 = (*rgb);
    let _e158 = shadowData_1;
    param_45 = _e158.xyz;
    let _e161 = shadowData_1[3u];
    param_46 = _e161;
    let _e162 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_45), (&param_46), (&param_47));
    let _e163 = param_47;
    ignoredCascade = _e163;
    return (_e157 * _e162);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e152 = (*staticLighting);
    return (_e152 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_48: i32;
    var param_49: vec3<f32>;
    var param_50: vec2<f32>;

    param_48 = lightmap_slot;
    let _e155 = wired_csm_receiver_u0028_i1_u003b((&param_48));
    if !(_e155) {
        let _e157 = (*rgb_1);
        return _e157;
    }
    if override_type_3_ {
        let _e158 = (*rgb_1);
        param_49 = _e158;
        let _e159 = frag_tex_coord0_1;
        param_50 = _e159;
        let _e160 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_49), (&param_50));
        return _e160;
    }
    let _e161 = (*rgb_1);
    return _e161;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e154 = (*rgb_2);
    let _e157 = unnamed.worldLightParams[0u];
    boosted = (_e154 * _e157);
    let _e160 = boosted[0u];
    let _e162 = boosted[1u];
    let _e164 = boosted[2u];
    peak = max(_e160, max(_e162, _e164));
    let _e167 = peak;
    if (_e167 > 1f) {
        let _e169 = peak;
        let _e170 = boosted;
        boosted = (_e170 / vec3(_e169));
    }
    let _e173 = boosted;
    return _e173;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e155 = (*c_2);
    (*c_2) = max(_e155, vec3<f32>(0f, 0f, 0f));
    let _e157 = (*c_2);
    cutoff = (_e157 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e159 = (*c_2);
    lo = (_e159 / vec3(12.92f));
    let _e162 = (*c_2);
    hi = pow(((_e162 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e167 = hi;
    let _e168 = lo;
    let _e169 = cutoff;
    return mix(_e167, _e168, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e169));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;

    let _e157 = (*role);
    let _e159 = (*role);
    let _e164 = unnamed.packed_indices[(_e157 / 4u)][(_e159 % 4u)];
    let _e167 = (*role);
    let _e169 = (*role);
    let _e174 = unnamed.packed_indices[(_e167 / 4u)][(_e169 % 4u)];
    let _e179 = (*uv);
    let _e180 = textureSample(wired_bindless_images[(_e164 & 4095u)], wired_bindless_samplers[((_e174 >> bitcast<u32>(12i)) & 255u)], _e179);
    c_3 = _e180;
    let _e181 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e181))) == 0i) {
        let _e186 = c_3;
        param_51 = _e186.xyz;
        let _e188 = sRGBToLinear_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e188.x;
        c_3[1u] = _e188.y;
        c_3[2u] = _e188.z;
    }
    let _e195 = (*slot);
    if (lightmap_slot == (_e195 + 1i)) {
        let _e198 = c_3;
        param_52 = _e198.xyz;
        let _e200 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_52));
        c_3[0u] = _e200.x;
        c_3[1u] = _e200.y;
        c_3[2u] = _e200.z;
    }
    let _e207 = c_3;
    return _e207;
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
    var phi_1301_: bool;

    let _e219 = (*lower);
    lo_1 = _e219.xyz;
    let _e221 = (*upper);
    hi_1 = _e221.xyz;
    let _e223 = (*ray);
    let _e226 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e223)) / max(abs(_e226), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e230 = lo_1;
    let _e231 = (*eye);
    let _e233 = inv;
    a_1 = ((_e230 - _e231) * _e233);
    let _e235 = hi_1;
    let _e236 = (*eye);
    let _e238 = inv;
    b_1 = ((_e235 - _e236) * _e238);
    let _e240 = a_1;
    let _e241 = b_1;
    nearT = min(_e240, _e241);
    let _e243 = a_1;
    let _e244 = b_1;
    farT = max(_e243, _e244);
    let _e247 = nearT[0u];
    let _e249 = nearT[1u];
    let _e251 = nearT[2u];
    enter = max(0f, max(_e247, max(_e249, _e251)));
    let _e256 = farT[0u];
    let _e258 = farT[1u];
    let _e260 = farT[2u];
    leave = min(1f, min(_e256, min(_e258, _e260)));
    let _e264 = leave;
    let _e265 = enter;
    if (_e264 <= _e265) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e268 = (*lower)[3u];
    let _e270 = scale;
    p_1 = floor((vec4(_e268) / _e270));
    let _e274 = (*upper)[3u];
    let _e276 = scale;
    q_2 = floor((vec4(_e274) / _e276));
    let _e279 = p_1;
    let _e280 = p_1;
    p_1 = ((_e279 - (floor((_e280 / vec4(64f))) * 64f)) / vec4(63f));
    let _e288 = q_2;
    let _e289 = q_2;
    q_2 = ((_e288 - (floor((_e289 / vec4(64f))) * 64f)) / vec4(63f));
    let _e297 = hi_1;
    let _e298 = lo_1;
    extent = ((_e297 - _e298) + vec3<f32>(0f, 0f, 128f));
    let _e301 = lo_1;
    let _e302 = p_1;
    let _e304 = extent;
    lightA = (_e301 + (_e302.xyz * _e304));
    let _e307 = lo_1;
    let _e308 = q_2;
    let _e310 = extent;
    lightB = (_e307 + (_e308.xyz * _e310));
    let _e314 = hi_1[2u];
    let _e316 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e314 - _e316) * 0.4f)));
    let _e321 = (*ray);
    distanceToSurface = max(length(_e321), 0.0001f);
    let _e324 = (*ray);
    let _e325 = distanceToSurface;
    direction = (_e324 / vec3(_e325));
    let _e328 = leave;
    let _e329 = enter;
    strideT = ((_e328 - _e329) * 0.25f);
    let _e332 = distanceToSurface;
    let _e333 = strideT;
    let _e335 = (*extinction);
    stepStops = ((_e332 * _e333) * _e335);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e337 = lo_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridLo = max(_e337, (_e338.xyz - vec3(_e341)));
    let _e345 = hi_1;
    let _e346 = (*lamp);
    let _e349 = (*lamp)[3u];
    gridHi = min(_e345, (_e346.xyz + vec3(_e349)));
    let _e353 = gridHi;
    let _e354 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e353 - _e354), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e358 = i;
        if (_e358 < 4i) {
            let _e360 = (*eye);
            let _e361 = (*ray);
            let _e362 = enter;
            let _e363 = i;
            let _e366 = strideT;
            pos = (_e360 + (_e361 * (_e362 + ((f32(_e363) + 0.5f) * _e366))));
            let _e372 = hi_1[2u];
            let _e374 = pos[2u];
            height = max((_e372 - _e374), 0f);
            let _e377 = pos;
            fold = sin(dot(_e377, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e380 = fold;
            let _e381 = pos;
            let _e383 = fold;
            strata = (_e380 * sin((dot(_e381, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e383)));
            let _e387 = height;
            let _e388 = strata;
            layer = max(0f, (_e387 * (1f + (0.32f * _e388))));
            let _e393 = edge_1;
            let _e394 = layer;
            let _e396 = height;
            let _e402 = strata;
            density = ((smoothstep(0f, _e393, _e394) * (0.78f + (0.42f * min((_e396 / 64f), 1f)))) * (1f + (0.22f * _e402)));
            let _e406 = transmission;
            let _e407 = stepStops;
            let _e409 = density;
            nextT = (_e406 * exp2((-(_e407) * _e409)));
            let _e413 = lightA;
            let _e414 = pos;
            da = (_e413 - _e414);
            let _e416 = lightB;
            let _e417 = pos;
            db = (_e416 - _e417);
            let _e419 = da;
            let _e420 = da;
            fallA = (16384f / (16384f + dot(_e419, _e420)));
            let _e424 = db;
            let _e425 = db;
            fallB = (16384f / (16384f + dot(_e424, _e425)));
            let _e430 = p_1[3u];
            let _e431 = fallA;
            let _e433 = direction;
            let _e434 = da;
            let _e437 = fallA;
            let _e444 = q_2[3u];
            let _e445 = fallB;
            let _e447 = direction;
            let _e448 = db;
            let _e451 = fallB;
            direct = (((_e430 * _e431) * (1f + (((0.65f * dot(_e433, _e434)) * sqrt(_e437)) / 128f))) + ((_e444 * _e445) * (1f + (((0.65f * dot(_e447, _e448)) * sqrt(_e451)) / 128f))));
            let _e459 = p_1[3u];
            let _e461 = q_2[3u];
            let _e465 = direct;
            source = ((1f - (0.12f * max(_e459, _e461))) + (1.1f * _e465));
            let _e468 = transmission;
            let _e469 = nextT;
            let _e471 = source;
            let _e473 = scatter;
            scatter = (_e473 + ((_e468 - _e469) * _e471));
            let _e475 = (*lamp);
            let _e477 = pos;
            toLamp = (_e475.xyz - _e477);
            let _e479 = toLamp;
            let _e480 = toLamp;
            d2_ = dot(_e479, _e480);
            let _e483 = (*lamp)[3u];
            let _e484 = (_e483 > 0f);
            phi_1301_ = _e484;
            if _e484 {
                let _e485 = d2_;
                let _e487 = (*lamp)[3u];
                let _e489 = (*lamp)[3u];
                phi_1301_ = (_e485 < (_e487 * _e489));
            }
            let _e493 = phi_1301_;
            if _e493 {
                let _e494 = pos;
                let _e495 = gridLo;
                let _e497 = gridScale;
                uv_1 = clamp((((_e494 - _e495) * _e497) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e501 = uv_1;
                cell = min(floor(_e501), vec3<f32>(6f, 6f, 1f));
                let _e504 = uv_1;
                let _e505 = cell;
                w = (_e504 - _e505);
                let _e508 = cell[0u];
                x_1 = i32(_e508);
                let _e510 = x_1;
                if (_e510 < 4i) {
                    let _e512 = x_1;
                    let _e515 = (*maskA)[(_e512 & 3i)];
                    local = _e515;
                } else {
                    let _e516 = x_1;
                    let _e519 = (*maskB)[(_e516 & 3i)];
                    local = _e519;
                }
                let _e520 = local;
                a0_ = _e520;
                let _e521 = x_1;
                if (_e521 < 3i) {
                    let _e523 = x_1;
                    let _e527 = (*maskA)[((_e523 + 1i) & 3i)];
                    local_1 = _e527;
                } else {
                    let _e528 = x_1;
                    let _e532 = (*maskB)[((_e528 + 1i) & 3i)];
                    local_1 = _e532;
                }
                let _e533 = local_1;
                a1_ = _e533;
                let _e534 = a0_;
                let _e535 = a1_;
                let _e536 = a0_;
                let _e537 = a1_;
                let _e540 = cell[1u];
                let _e543 = cell[2u];
                packedBits = ((vec4<f32>(_e534, _e535, _e536, _e537) * exp2((-(_e540) - (8f * _e543)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e549 = packedBits;
                bits = floor(_e549);
                let _e551 = bits;
                shifted = floor((_e551 * 0.5f));
                let _e554 = bits;
                let _e555 = shifted;
                let _e558 = shifted;
                let _e559 = shifted;
                let _e565 = w[1u];
                vis = mix((_e554 - (_e555 * 2f)), (_e558 - (floor((_e559 * 0.5f)) * 2f)), vec4(_e565));
                let _e568 = vis;
                let _e570 = vis;
                let _e573 = w[0u];
                slices = mix(_e568.xz, _e570.yw, vec2(_e573));
                let _e577 = slices[0u];
                let _e579 = slices[1u];
                let _e581 = w[2u];
                visibility = mix(_e577, _e579, _e581);
                let _e583 = d2_;
                let _e585 = (*lamp)[3u];
                let _e587 = (*lamp)[3u];
                radial = (1f - (_e583 / (_e585 * _e587)));
                let _e591 = direction;
                let _e592 = toLamp;
                let _e594 = d2_;
                mu = (dot(_e591, _e592) / sqrt((_e594 + 64f)));
                let _e598 = mu;
                denom = (1.2025f - (0.9f * _e598));
                let _e601 = denom;
                let _e602 = denom;
                phase = (0.7975f / (_e601 * sqrt(_e602)));
                let _e606 = transmission;
                let _e607 = nextT;
                let _e609 = visibility;
                let _e611 = radial;
                let _e613 = radial;
                let _e615 = phase;
                let _e617 = shaft;
                shaft = (_e617 + (((((_e606 - _e607) * _e609) * _e611) * _e613) * _e615));
            }
            let _e619 = nextT;
            transmission = _e619;
            continue;
        } else {
            break;
        }
        continuing {
            let _e620 = i;
            i = (_e620 + 1i);
        }
    }
    let _e622 = transmission;
    let _e623 = scatter;
    let _e624 = shaft;
    return vec3<f32>(_e622, _e623, _e624);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var param_57: f32;
    var param_58: vec4<f32>;
    var param_59: vec4<f32>;
    var param_60: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_64: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_65: f32;
    var param_66: vec4<f32>;
    var phi_1605_: bool;

    let _e178 = unnamed.fogEyeT[3u];
    if (_e178 > 0f) {
        let _e180 = fog_tex_coord_1;
        let _e182 = unnamed.fogEyeT;
        let _e186 = unnamed.fogEyeT;
        param_53 = _e186.xyz;
        param_54 = (_e180 - _e182.xyz);
        let _e189 = unnamed.fogDistanceVector;
        param_55 = _e189;
        let _e191 = unnamed.fogDepthVector;
        param_56 = _e191;
        let _e194 = unnamed.fogEyeT[3u];
        param_57 = _e194;
        let _e196 = unnamed.fogLamp;
        param_58 = _e196;
        let _e198 = unnamed.fogMaskA;
        param_59 = _e198;
        let _e200 = unnamed.fogMaskB;
        param_60 = _e200;
        let _e201 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59), (&param_60));
        transfer = _e201;
        let _e203 = transfer[0u];
        opacity = (1f - _e203);
        let _e206 = unnamed.fogColor;
        let _e209 = transfer[1u];
        let _e212 = unnamed.fogRgb;
        let _e215 = transfer[2u];
        let _e218 = opacity;
        let _e221 = (((_e206.xyz * _e209) + (_e212.xyz * _e215)) / vec3(max(_e218, 0.000001f)));
        let _e222 = opacity;
        let _e225 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e221.x, _e221.y, _e221.z, (_e222 * _e225));
    } else {
        let _e234 = unnamed.packed_indices[0i][3u];
        let _e240 = unnamed.packed_indices[0i][3u];
        let _e245 = fog_tex_coord_1;
        let _e247 = textureSample(wired_bindless_images[(_e234 & 4095u)], wired_bindless_samplers[((_e240 >> bitcast<u32>(12i)) & 255u)], _e245.xy);
        let _e249 = unnamed.fogColor;
        fog = (_e247 * _e249);
    }
    param_61 = 0u;
    let _e251 = frag_tex_coord0_1;
    param_62 = _e251;
    param_63 = 0i;
    let _e252 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor0_ = _e252;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e257 = sampledColor0_;
    let _e258 = frag_color;
    color0_ = (_e257 * _e258);
    let _e260 = color0_;
    base = _e260;
    let _e261 = color0_;
    base = _e261;
    let _e262 = base;
    param_64 = _e262.xyz;
    let _e264 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e264.x;
    base[1u] = _e264.y;
    base[2u] = _e264.z;
    phi_1605_ = override_type_3_1;
    if override_type_3_1 {
        let _e272 = unnamed.worldLightParams;
        phi_1605_ = any((_e272.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e277 = phi_1605_;
    if _e277 {
        let _e280 = unnamed.worldLightParams[1u];
        wetness = clamp(_e280, 0f, 1f);
        let _e284 = unnamed.worldLightParams[2u];
        frost = clamp(_e284, 0f, 1f);
        let _e286 = base;
        luminance = dot(_e286.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e289 = wetness;
        let _e291 = base;
        let _e293 = (_e291.xyz * mix(1f, 0.82f, _e289));
        base[0u] = _e293.x;
        base[1u] = _e293.y;
        base[2u] = _e293.z;
        let _e300 = base;
        let _e302 = luminance;
        let _e304 = luminance;
        let _e306 = luminance;
        let _e308 = frost;
        let _e311 = mix(_e300.xyz, vec3<f32>((_e302 * 0.88f), (_e304 * 0.94f), _e306), vec3((_e308 * 0.55f)));
        base[0u] = _e311.x;
        base[1u] = _e311.y;
        base[2u] = _e311.z;
    }
    let _e320 = unnamed.materialFactors[0u];
    if (_e320 >= 0f) {
        let _e323 = unnamed.materialBaseColor;
        let _e324 = base;
        base = (_e324 * _e323);
    }
    let _e326 = color0_;
    let _e329 = unnamed.emissionRadiance;
    let _e332 = base;
    let _e334 = (_e332.xyz + (_e326.xyz * _e329.xyz));
    base[0u] = _e334.x;
    base[1u] = _e334.y;
    base[2u] = _e334.z;
    let _e341 = wired_advanced_fog_enabled_u0028_();
    if _e341 {
        let _e342 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e342;
        if override_type_3_2 {
            let _e343 = fogAmount;
            let _e345 = base;
            let _e347 = (_e345.xyz * (1f - _e343));
            base[0u] = _e347.x;
            base[1u] = _e347.y;
            base[2u] = _e347.z;
        } else {
            if override_type_3_3 {
                let _e354 = fogAmount;
                let _e356 = base;
                base = (_e356 * (1f - _e354));
            } else {
                if override_type_3_4 {
                    let _e358 = fogAmount;
                    let _e361 = base[3u];
                    base[3u] = (_e361 * (1f - _e358));
                } else {
                    let _e364 = base;
                    let _e367 = unnamed.advancedFogColorDensity;
                    let _e369 = fogAmount;
                    let _e371 = mix(_e364.xyz, _e367.xyz, vec3(_e369));
                    base[0u] = _e371.x;
                    base[1u] = _e371.y;
                    base[2u] = _e371.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e378 = base;
            let _e381 = fog[3u];
            let _e383 = (_e378.xyz * (1f - _e381));
            base[0u] = _e383.x;
            base[1u] = _e383.y;
            base[2u] = _e383.z;
        } else {
            if override_type_3_6 {
                let _e390 = base;
                let _e392 = fog[3u];
                base = (_e390 * (1f - _e392));
            } else {
                if override_type_3_7 {
                    let _e396 = base[3u];
                    let _e398 = fog[3u];
                    base[3u] = (_e396 * (1f - _e398));
                } else {
                    let _e402 = base;
                    let _e403 = fog;
                    let _e405 = fog[3u];
                    base = mix(_e402, _e403, vec4(_e405));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e409 = base[3u];
        if (_e409 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e411 = base;
            let _e413 = base;
            if (dot(_e411.xyz, _e413.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e417 = base;
    out_color = _e417;
    param_65 = 1f;
    let _e418 = base;
    param_66 = _e418;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_65), (&param_66));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
