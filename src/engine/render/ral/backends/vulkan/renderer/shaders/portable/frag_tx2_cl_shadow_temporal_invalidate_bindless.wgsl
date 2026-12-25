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
override override_type_6_12: bool = (lightmap_slot != 0i);
override override_type_6_13: bool = (lightmap_slot == 1i);
override override_type_6_14: bool = (lightmap_slot == 2i);
override override_type_6_15: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_16: bool = (discard_mode == 1i);
override override_type_6_17: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e130 = (*sceneColor)[0u];
    let _e132 = (*sceneColor)[1u];
    let _e134 = (*sceneColor)[2u];
    let _e139 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e130, max(_e132, _e134)), 0f, 1f), 0f, 0f, clamp(_e139, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e130 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e130 + 0.5f));
    let _e135 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e137 = fogType;
    let _e140 = fogType;
    return (((_e135 > 0.5f) && (_e137 >= 1i)) && (_e140 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e130 = wired_advanced_fog_enabled_u0028_();
    if !(_e130) {
        return 0f;
    }
    let _e133 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e133, 0.000001f));
    let _e138 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e138 + 0.5f));
    let _e141 = fogType_1;
    if (_e141 == 1i) {
        let _e145 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e145 <= 0f) {
            return 0f;
        }
        let _e147 = viewDepth;
        let _e150 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e147 / _e150), 0f, 1f);
    }
    let _e155 = unnamed.advancedFogColorDensity[3u];
    let _e157 = viewDepth;
    opticalDepth = (max(_e155, 0f) * _e157);
    let _e159 = fogType_1;
    if (_e159 == 2i) {
        let _e161 = opticalDepth;
        return clamp((1f - exp(-(_e161))), 0f, 1f);
    }
    let _e166 = opticalDepth;
    let _e167 = opticalDepth;
    return clamp((1f - exp(-((_e166 * _e167)))), 0f, 1f);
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

    let _e140 = (*hist)[1u];
    let _e141 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e140 * _e141) - 1f))));
    let _e148 = (*hist)[0u];
    raw = clamp(_e148, 0f, 1f);
    let _e150 = raw;
    let _e151 = raw;
    let _e155 = confidence;
    v = mix(1f, (_e150 * (0.35f + (0.65f * _e151))), _e155);
    let _e157 = (*tint);
    c = clamp(_e157, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e159 = c;
    let _e162 = v;
    let _e164 = c;
    let _e168 = v;
    let _e170 = c;
    let _e174 = v;
    bounce = (((((((((_e159 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e162) - (_e164 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e168) + (_e170 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e174);
    let _e176 = (*baked);
    light = dot(_e176, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e178 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e178)));
    let _e182 = weight;
    let _e184 = v;
    let _e186 = v;
    gain = (1f - (((0.72f * _e182) * _e184) * (1f - _e186)));
    let _e190 = gain;
    let _e191 = bounce;
    let _e192 = v;
    let _e195 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e191, vec3(_e192), vec3<f32>(1f, 1f, 1f)), vec3(_e195)) * _e190);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e130 = (*shell);
    filtered = (1f + ((_e130 - 1f) * 0.35f));
    let _e134 = (*opaque);
    let _e135 = filtered;
    let _e137 = (*opaque);
    let _e138 = filtered;
    return select(_e138, _e137, (_e134 < _e135));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_379_: bool;

    let _e133 = (*receiver);
    let _e134 = (*bias);
    z = (_e133 - _e134);
    let _e136 = (*modelDepth);
    let _e137 = z;
    let _e138 = (_e136 >= _e137);
    phi_379_ = _e138;
    if !(_e138) {
        let _e140 = (*worldDepth);
        let _e141 = (*modelDepth);
        let _e143 = (*worldDepth);
        let _e144 = z;
        phi_379_ = ((_e140 > _e141) && (_e143 < _e144));
    }
    let _e148 = phi_379_;
    if _e148 {
        return 1f;
    }
    let _e149 = (*receiver);
    let _e150 = (*modelDepth);
    gap = ((_e149 - _e150) * 8192f);
    let _e153 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e153)));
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

    let _e163 = (*receiver_1);
    let _e164 = (*bias_1);
    z_1 = (_e163 - _e164);
    let _e166 = (*d00_);
    let _e167 = (*d10_);
    let _e169 = (*d01_);
    let _e170 = (*d11_);
    let _e173 = z_1;
    if (min(min(_e166, _e167), min(_e169, _e170)) >= _e173) {
        return 1f;
    }
    let _e175 = (*worldDepth_1);
    param = _e175;
    let _e176 = (*d00_);
    param_1 = _e176;
    let _e177 = (*receiver_1);
    param_2 = _e177;
    let _e178 = (*bias_1);
    param_3 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e179;
    let _e180 = (*worldDepth_1);
    param_4 = _e180;
    let _e181 = (*d10_);
    param_5 = _e181;
    let _e182 = (*receiver_1);
    param_6 = _e182;
    let _e183 = (*bias_1);
    param_7 = _e183;
    let _e184 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e184;
    let _e185 = (*worldDepth_1);
    param_8 = _e185;
    let _e186 = (*d01_);
    param_9 = _e186;
    let _e187 = (*receiver_1);
    param_10 = _e187;
    let _e188 = (*bias_1);
    param_11 = _e188;
    let _e189 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e189;
    let _e190 = (*worldDepth_1);
    param_12 = _e190;
    let _e191 = (*d11_);
    param_13 = _e191;
    let _e192 = (*receiver_1);
    param_14 = _e192;
    let _e193 = (*bias_1);
    param_15 = _e193;
    let _e194 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e194;
    let _e195 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e195);
    let _e197 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e197);
    let _e199 = a;
    let _e200 = b;
    let _e201 = a;
    let _e203 = (*x);
    row0_ = (_e199 + ((_e200 - _e201) * _e203));
    let _e206 = c_1;
    let _e207 = d;
    let _e208 = c_1;
    let _e210 = (*x);
    row1_ = (_e206 + ((_e207 - _e208) * _e210));
    let _e213 = row0_;
    let _e214 = row1_;
    let _e215 = row0_;
    let _e217 = (*y);
    mean = (_e213 + ((_e214 - _e215) * _e217));
    let _e220 = a;
    let _e221 = a;
    let _e223 = b;
    let _e224 = b;
    let _e226 = a;
    let _e227 = a;
    let _e230 = (*x);
    sq0_ = ((_e220 * _e221) + (((_e223 * _e224) - (_e226 * _e227)) * _e230));
    let _e233 = c_1;
    let _e234 = c_1;
    let _e236 = d;
    let _e237 = d;
    let _e239 = c_1;
    let _e240 = c_1;
    let _e243 = (*x);
    sq1_ = ((_e233 * _e234) + (((_e236 * _e237) - (_e239 * _e240)) * _e243));
    let _e246 = sq0_;
    let _e247 = sq1_;
    let _e248 = sq0_;
    let _e250 = (*y);
    let _e253 = mean;
    let _e254 = mean;
    variance = ((_e246 + ((_e247 - _e248) * _e250)) - (_e253 * _e254));
    let _e257 = mean;
    let _e258 = variance;
    return (_e257 - (1.75f * _e258));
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

    let _e141 = (*q);
    let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
    let _e148 = (*q);
    let _e149 = (_e148 + vec3<i32>(1i, 0i, 0i));
    let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
    let _e156 = (*q);
    let _e157 = (_e156 + vec3<i32>(0i, 1i, 0i));
    let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
    let _e164 = (*q);
    let _e165 = (_e164 + vec3<i32>(1i, 1i, 0i));
    let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
    let _e172 = (*world);
    param_16 = _e172;
    param_17 = _e147.x;
    param_18 = _e155.x;
    param_19 = _e163.x;
    param_20 = _e171.x;
    let _e178 = (*f)[0u];
    param_21 = _e178;
    let _e180 = (*f)[1u];
    param_22 = _e180;
    let _e181 = (*z_2);
    param_23 = _e181;
    let _e182 = (*bias_2);
    param_24 = _e182;
    let _e183 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e183;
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
    var phi_631_: bool;
    var phi_638_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e152 = c_2;
        if (_e152 < 3i) {
            let _e154 = c_2;
            let _e157 = unnamed.cascadeMVP[_e154];
            let _e158 = (*worldPos);
            p = (_e157 * vec4<f32>(_e158.x, _e158.y, _e158.z, 1f)).xyz;
            let _e166 = p[0u];
            let _e169 = p[1u];
            let _e172 = (max(abs(_e166), abs(_e169)) >= 0.99f);
            phi_631_ = _e172;
            if !(_e172) {
                let _e175 = p[2u];
                phi_631_ = (_e175 <= 0f);
            }
            let _e178 = phi_631_;
            phi_638_ = _e178;
            if !(_e178) {
                let _e181 = p[2u];
                phi_638_ = (_e181 >= 1f);
            }
            let _e184 = phi_638_;
            if _e184 {
                continue;
            }
            let _e185 = c_2;
            (*outCascade) = _e185;
            let _e186 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e186).y;
            let _e189 = p;
            let _e193 = edge;
            texel = ((_e189.xy + vec2(1f)) * (0.5f * f32(_e193)));
            let _e197 = texel;
            let _e198 = vec2<i32>(_e197);
            let _e199 = c_2;
            let _e202 = vec3<i32>(_e198.x, _e198.y, _e199);
            let _e208 = textureLoad(shadowMap, vec2<i32>(_e202.x, _e202.y), i32(_e202.z), 0i);
            world_1 = _e208.x;
            let _e210 = texel;
            let _e213 = vec2<i32>((_e210 - vec2(0.5f)));
            let _e214 = c_2;
            let _e218 = edge;
            q_1 = (vec3<i32>(_e213.x, _e213.y, _e214) + vec3<i32>(_e218, 0i, 0i));
            let _e221 = texel;
            f_1 = fract((_e221 - vec2(0.5f)));
            let _e225 = c_2;
            let _e226 = c_2;
            bias_3 = ((1.5f + (f32((_e225 * _e226)) * 2f)) / 8192f);
            let _e232 = q_1;
            param_25 = _e232;
            let _e233 = f_1;
            param_26 = _e233;
            let _e234 = world_1;
            param_27 = _e234;
            let _e236 = p[2u];
            param_28 = _e236;
            let _e237 = bias_3;
            param_29 = _e237;
            let _e238 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e238;
            let _e241 = unnamed.cascadeSplits[3u];
            if (_e241 <= 0f) {
                let _e243 = opaque_1;
                return _e243;
            }
            let _e244 = q_1;
            let _e245 = edge;
            param_30 = (_e244 + vec3<i32>(_e245, 0i, 0i));
            let _e248 = f_1;
            param_31 = _e248;
            let _e249 = world_1;
            param_32 = _e249;
            let _e251 = p[2u];
            param_33 = _e251;
            let _e252 = bias_3;
            param_34 = _e252;
            let _e253 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e253;
            let _e254 = opaque_1;
            param_35 = _e254;
            let _e255 = shell_1;
            param_36 = _e255;
            let _e256 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e256;
        } else {
            break;
        }
        continuing {
            let _e257 = c_2;
            c_2 = (_e257 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e133 = (*rgb);
    let _e134 = shadowData_1;
    param_37 = _e134.xyz;
    let _e137 = shadowData_1[3u];
    param_38 = _e137;
    let _e138 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e139 = param_39;
    ignoredCascade = _e139;
    return (_e133 * _e138);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e128 = (*staticLighting);
    return (_e128 > 0i);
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
    let _e135 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e135) {
        let _e137 = (*rgb_1);
        return _e137;
    }
    if override_type_6_ {
        let _e138 = (*rgb_1);
        param_41 = _e138;
        let _e139 = frag_tex_coord0_1;
        param_42 = _e139;
        let _e140 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e140;
    }
    if override_type_6_1 {
        let _e141 = (*rgb_1);
        param_43 = _e141;
        let _e142 = frag_tex_coord1_1;
        param_44 = _e142;
        let _e143 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e143;
    }
    if override_type_6_2 {
        let _e144 = (*rgb_1);
        param_45 = _e144;
        let _e145 = frag_tex_coord2_1;
        param_46 = _e145;
        let _e146 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e146;
    }
    let _e147 = (*rgb_1);
    return _e147;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e130 = (*rgb_2);
    let _e133 = unnamed.worldLightParams[0u];
    boosted = (_e130 * _e133);
    let _e136 = boosted[0u];
    let _e138 = boosted[1u];
    let _e140 = boosted[2u];
    peak = max(_e136, max(_e138, _e140));
    let _e143 = peak;
    if (_e143 > 1f) {
        let _e145 = peak;
        let _e146 = boosted;
        boosted = (_e146 / vec3(_e145));
    }
    let _e149 = boosted;
    return _e149;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e131 = (*c_3);
    (*c_3) = max(_e131, vec3<f32>(0f, 0f, 0f));
    let _e133 = (*c_3);
    cutoff = (_e133 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e135 = (*c_3);
    lo = (_e135 / vec3(12.92f));
    let _e138 = (*c_3);
    hi = pow(((_e138 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e143 = hi;
    let _e144 = lo;
    let _e145 = cutoff;
    return mix(_e143, _e144, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e145));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e133 = (*role);
    let _e135 = (*role);
    let _e140 = unnamed.packed_indices[(_e133 / 4u)][(_e135 % 4u)];
    let _e143 = (*role);
    let _e145 = (*role);
    let _e150 = unnamed.packed_indices[(_e143 / 4u)][(_e145 % 4u)];
    let _e155 = (*uv);
    let _e156 = textureSample(wired_bindless_images[(_e140 & 4095u)], wired_bindless_samplers[((_e150 >> bitcast<u32>(12i)) & 255u)], _e155);
    c_4 = _e156;
    let _e157 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e157))) == 0i) {
        let _e162 = c_4;
        param_47 = _e162.xyz;
        let _e164 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e164.x;
        c_4[1u] = _e164.y;
        c_4[2u] = _e164.z;
    }
    let _e171 = (*slot);
    if (lightmap_slot == (_e171 + 1i)) {
        let _e174 = c_4;
        param_48 = _e174.xyz;
        let _e176 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e176.x;
        c_4[1u] = _e176.y;
        c_4[2u] = _e176.z;
    }
    let _e183 = c_4;
    return _e183;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_49: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_50: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_51: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var sampledColor1_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor2_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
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
    var param_61: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_62: vec3<f32>;
    var param_63: vec3<f32>;
    var param_64: vec2<f32>;
    var param_65: f32;
    var fogAmount: f32;
    var param_66: f32;
    var param_67: vec4<f32>;
    var phi_1199_: bool;
    var phi_1273_: bool;

    let _e174 = frag_color0In_1;
    param_49 = _e174.xyz;
    let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_49));
    let _e178 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e176.x, _e176.y, _e176.z, _e178);
    let _e183 = frag_color1In_1;
    param_50 = _e183.xyz;
    let _e185 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e187 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e185.x, _e185.y, _e185.z, _e187);
    let _e192 = frag_color2In_1;
    param_51 = _e192.xyz;
    let _e194 = sRGBToLinear_u0028_vf3_u003b((&param_51));
    let _e196 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e194.x, _e194.y, _e194.z, _e196);
    param_52 = 0u;
    let _e201 = frag_tex_coord0_1;
    param_53 = _e201;
    param_54 = 0i;
    let _e202 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e202;
    param_55 = 1u;
    let _e203 = frag_tex_coord1_1;
    param_56 = _e203;
    param_57 = 1i;
    let _e204 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor1_ = _e204;
    param_58 = 2u;
    let _e205 = frag_tex_coord2_1;
    param_59 = _e205;
    param_60 = 2i;
    let _e206 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor2_ = _e206;
    let _e207 = sampledColor0_;
    let _e208 = frag_color0_;
    color0_ = (_e207 * _e208);
    if override_type_6_5 {
        let _e210 = sampledColor1_;
        let _e211 = frag_color1_;
        color1_ = (_e210 * _e211);
        let _e213 = sampledColor2_;
        let _e214 = frag_color2_;
        color2_ = (_e213 * _e214);
        let _e216 = color0_;
        let _e218 = color1_;
        let _e221 = color2_;
        let _e223 = ((_e216.xyz + _e218.xyz) + _e221.xyz);
        let _e225 = color0_[3u];
        let _e227 = color1_[3u];
        let _e230 = color2_[3u];
        base = vec4<f32>(_e223.x, _e223.y, _e223.z, ((_e225 * _e227) * _e230));
    } else {
        if override_type_6_6 {
            let _e236 = sampledColor1_;
            let _e237 = frag_color1_;
            color1_1 = (_e236 * _e237);
            let _e239 = sampledColor2_;
            let _e240 = frag_color2_;
            color2_1 = (_e239 * _e240);
            let _e243 = color0_[3u];
            let _e244 = color0_;
            color0_ = (_e244 * _e243);
            let _e247 = color1_1[3u];
            let _e248 = color1_1;
            color1_1 = (_e248 * _e247);
            let _e251 = color2_1[3u];
            let _e252 = color2_1;
            color2_1 = (_e252 * _e251);
            let _e254 = color0_;
            let _e256 = color1_1;
            let _e259 = color2_1;
            let _e261 = ((_e254.xyz + _e256.xyz) + _e259.xyz);
            let _e263 = color0_[3u];
            let _e265 = color1_1[3u];
            let _e268 = color2_1[3u];
            base = vec4<f32>(_e261.x, _e261.y, _e261.z, ((_e263 * _e265) * _e268));
        } else {
            if override_type_6_7 {
                let _e274 = sampledColor1_;
                let _e275 = frag_color1_;
                color1_2 = (_e274 * _e275);
                let _e277 = sampledColor2_;
                let _e278 = frag_color2_;
                color2_2 = (_e277 * _e278);
                let _e281 = color0_[3u];
                let _e283 = color0_;
                color0_ = (_e283 * (1f - _e281));
                let _e286 = color1_2[3u];
                let _e288 = color1_2;
                color1_2 = (_e288 * (1f - _e286));
                let _e291 = color2_2[3u];
                let _e293 = color2_2;
                color2_2 = (_e293 * (1f - _e291));
                let _e295 = color0_;
                let _e297 = color1_2;
                let _e300 = color2_2;
                let _e302 = ((_e295.xyz + _e297.xyz) + _e300.xyz);
                let _e304 = color0_[3u];
                let _e306 = color1_2[3u];
                let _e309 = color2_2[3u];
                base = vec4<f32>(_e302.x, _e302.y, _e302.z, ((_e304 * _e306) * _e309));
            } else {
                if override_type_6_8 {
                    let _e315 = sampledColor1_;
                    let _e316 = frag_color1_;
                    color1_3 = (_e315 * _e316);
                    let _e318 = sampledColor2_;
                    let _e319 = frag_color2_;
                    color2_3 = (_e318 * _e319);
                    let _e321 = color0_;
                    let _e322 = color1_3;
                    let _e324 = color1_3[3u];
                    let _e327 = color2_3;
                    let _e329 = color2_3[3u];
                    base = mix(mix(_e321, _e322, vec4(_e324)), _e327, vec4(_e329));
                } else {
                    if override_type_6_9 {
                        let _e332 = sampledColor1_;
                        let _e333 = frag_color1_;
                        color1_4 = (_e332 * _e333);
                        let _e335 = sampledColor2_;
                        let _e336 = frag_color2_;
                        color2_4 = (_e335 * _e336);
                        let _e338 = color2_4;
                        let _e339 = color1_4;
                        let _e340 = color0_;
                        let _e342 = color1_4[3u];
                        let _e346 = color2_4[3u];
                        base = mix(_e338, mix(_e339, _e340, vec4(_e342)), vec4(_e346));
                    } else {
                        if override_type_6_10 {
                            let _e349 = sampledColor1_;
                            let _e350 = frag_color1_;
                            color1_5 = (_e349 * _e350);
                            let _e352 = sampledColor2_;
                            let _e353 = frag_color2_;
                            color2_5 = (_e352 * _e353);
                            let _e355 = color2_5;
                            let _e357 = color2_5[3u];
                            let _e360 = color1_5;
                            let _e362 = color1_5[3u];
                            let _e366 = color0_;
                            base = (((_e355 + vec4(_e357)) * (_e360 + vec4(_e362))) * _e366);
                        } else {
                            let _e368 = sampledColor1_;
                            let _e369 = frag_color1_;
                            color1_6 = (_e368 * _e369);
                            let _e371 = sampledColor2_;
                            let _e372 = frag_color2_;
                            color2_6 = (_e371 * _e372);
                            let _e374 = color0_;
                            let _e376 = color1_6;
                            let _e379 = color2_6;
                            let _e381 = ((_e374.xyz * _e376.xyz) * _e379.xyz);
                            base[0u] = _e381.x;
                            base[1u] = _e381.y;
                            base[2u] = _e381.z;
                            let _e389 = color0_[3u];
                            let _e391 = color1_6[3u];
                            let _e394 = color2_6[3u];
                            base[3u] = ((_e389 * _e391) * _e394);
                        }
                    }
                }
            }
        }
    }
    let _e397 = base;
    param_61 = _e397.xyz;
    let _e399 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e399.x;
    base[1u] = _e399.y;
    base[2u] = _e399.z;
    phi_1199_ = override_type_6_11;
    if override_type_6_11 {
        let _e407 = unnamed.worldLightParams;
        phi_1199_ = any((_e407.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e412 = phi_1199_;
    if _e412 {
        let _e415 = unnamed.worldLightParams[1u];
        wetness = clamp(_e415, 0f, 1f);
        let _e419 = unnamed.worldLightParams[2u];
        frost = clamp(_e419, 0f, 1f);
        let _e421 = base;
        luminance = dot(_e421.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e424 = wetness;
        let _e426 = base;
        let _e428 = (_e426.xyz * mix(1f, 0.82f, _e424));
        base[0u] = _e428.x;
        base[1u] = _e428.y;
        base[2u] = _e428.z;
        let _e435 = base;
        let _e437 = luminance;
        let _e439 = luminance;
        let _e441 = luminance;
        let _e443 = frost;
        let _e446 = mix(_e435.xyz, vec3<f32>((_e437 * 0.88f), (_e439 * 0.94f), _e441), vec3((_e443 * 0.55f)));
        base[0u] = _e446.x;
        base[1u] = _e446.y;
        base[2u] = _e446.z;
    }
    let _e455 = unnamed.materialFactors[0u];
    if (_e455 >= 0f) {
        let _e458 = unnamed.materialBaseColor;
        let _e459 = base;
        base = (_e459 * _e458);
    }
    let _e464 = unnamed.packed_indices[2i][3u];
    let _e466 = ((_e464 != 0u) && override_type_6_12);
    phi_1273_ = _e466;
    if _e466 {
        let _e467 = textureDimensions(gtaoMap, 0i);
        phi_1273_ = (vec2<i32>(_e467).x > 8i);
    }
    let _e472 = phi_1273_;
    if _e472 {
        let _e473 = sampledColor0_;
        tint_1 = _e473.xyz;
        if override_type_6_13 {
            let _e475 = sampledColor1_;
            tint_1 = _e475.xyz;
        }
        let _e477 = sampledColor0_;
        baked_1 = _e477.xyz;
        if override_type_6_14 {
            let _e479 = sampledColor1_;
            baked_1 = _e479.xyz;
        }
        if override_type_6_15 {
            let _e481 = sampledColor2_;
            baked_1 = _e481.xyz;
        }
        let _e483 = gl_FragCoord_1;
        let _e486 = textureLoad(gtaoMap, vec2<i32>(_e483.xy), 0i);
        let _e487 = tint_1;
        param_62 = _e487;
        let _e488 = baked_1;
        param_63 = _e488;
        param_64 = _e486.xy;
        let _e491 = gl_FragCoord_1[3u];
        param_65 = _e491;
        let _e492 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
        let _e493 = base;
        let _e495 = (_e493.xyz * _e492);
        base[0u] = _e495.x;
        base[1u] = _e495.y;
        base[2u] = _e495.z;
    }
    let _e502 = color0_;
    let _e505 = unnamed.emissionRadiance;
    let _e508 = base;
    let _e510 = (_e508.xyz + (_e502.xyz * _e505.xyz));
    base[0u] = _e510.x;
    base[1u] = _e510.y;
    base[2u] = _e510.z;
    let _e517 = wired_advanced_fog_enabled_u0028_();
    if _e517 {
        let _e518 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e518;
        let _e519 = base;
        let _e522 = unnamed.advancedFogColorDensity;
        let _e524 = fogAmount;
        let _e526 = mix(_e519.xyz, _e522.xyz, vec3(_e524));
        base[0u] = _e526.x;
        base[1u] = _e526.y;
        base[2u] = _e526.z;
    }
    if override_type_6_16 {
        let _e534 = base[3u];
        if (_e534 == 0f) {
            discard;
        }
    } else {
        if override_type_6_17 {
            let _e536 = base;
            let _e538 = base;
            if (dot(_e536.xyz, _e538.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e542 = base;
    out_color = _e542;
    param_66 = 1f;
    let _e543 = base;
    param_67 = _e543;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_66), (&param_67));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
