struct GtaoPush {
    viewportSize: vec2<f32>,
    ndcToViewMul: vec2<f32>,
    zNear: f32,
    zFar: f32,
    effectRadius: f32,
    sliceCount: i32,
    stepsPerSlice: i32,
    intensity: f32,
    phase: f32,
    prepare: i32,
    sscsSunDirVS: vec4<f32>,
    sscsRadius: f32,
    sscsSteps: i32,
    sscsStrength: f32,
    sscsEnabled: i32,
    prevU: vec4<f32>,
    prevV: vec4<f32>,
    prevZ: vec4<f32>,
}

@group(0) @binding(4)
var<uniform> pc: GtaoPush;
@group(0) @binding(0)
var depthTex: texture_2d<f32>;
@group(0) @binding(1)
var depthSampler: sampler;
@group(0) @binding(3)
var aoInput: texture_storage_2d<rg16float,read>;
var<private> gl_GlobalInvocationID_1: vec3<u32>;
@group(0) @binding(2)
var aoImage: texture_storage_2d<rg16float,write>;
var<private> gl_LocalInvocationIndex_1: u32;
var<workgroup> edges: array<vec2<f32>, 64>;
var<private> gl_WorkGroupID_1: vec3<u32>;
var<workgroup> border: array<vec2<f32>, 8>;
var<private> gl_LocalInvocationID_1: vec3<u32>;

fn skyDepthThreshold_u0028_() -> f32 {
    let _e83 = pc.zFar;
    return (min(_e83, 65000f) * 0.999f);
}

fn depthAtPixel_u0028_vi2_u003b(pixel: ptr<function, vec2<i32>>) -> f32 {
    var dim: vec2<i32>;
    var q: vec2<i32>;
    var z: f32;

    let _e87 = pc.viewportSize;
    dim = vec2<i32>(_e87);
    let _e89 = (*pixel);
    let _e90 = dim;
    q = clamp(_e89, vec2<i32>(0i, 0i), (_e90 - vec2(1i)));
    let _e94 = q;
    let _e95 = textureLoad(depthTex, _e94, 0i);
    z = _e95.x;
    let _e98 = pc.zNear;
    let _e100 = pc.zFar;
    let _e103 = pc.zNear;
    let _e104 = z;
    let _e106 = pc.zFar;
    let _e108 = pc.zNear;
    return min(65000f, ((_e98 * _e100) / (_e103 + (_e104 * (_e106 - _e108)))));
}

fn sampleViewDepth0_u0028_vf2_u003b(uv: ptr<function, vec2<f32>>) -> f32 {
    var param: vec2<i32>;

    let _e84 = (*uv);
    let _e86 = pc.viewportSize;
    param = vec2<i32>((_e84 * _e86));
    let _e89 = depthAtPixel_u0028_vi2_u003b((&param));
    return _e89;
}

fn sscsContact_u0028_vf3_u003b_vf2_u003b_f1_u003b(P: ptr<function, vec3<f32>>, texel: ptr<function, vec2<f32>>, noise: ptr<function, f32>) -> f32 {
    var L: vec3<f32>;
    var stepLen: f32;
    var occluded: f32;
    var i: i32;
    var t: f32;
    var sp: vec3<f32>;
    var ndc: vec2<f32>;
    var uvS: vec2<f32>;
    var sceneVz: f32;
    var param_1: vec2<f32>;
    var diff: f32;
    var phi_614_: bool;
    var phi_691_: bool;
    var phi_698_: bool;
    var phi_705_: bool;
    var phi_734_: bool;

    let _e97 = pc.sscsEnabled;
    let _e98 = (_e97 == 0i);
    phi_614_ = _e98;
    if !(_e98) {
        let _e101 = pc.sscsStrength;
        phi_614_ = (_e101 <= 0f);
    }
    let _e104 = phi_614_;
    if _e104 {
        return 1f;
    }
    let _e106 = pc.sscsSunDirVS;
    L = _e106.xyz;
    let _e109 = pc.sscsRadius;
    let _e111 = pc.sscsSteps;
    stepLen = (_e109 / f32(max(_e111, 1i)));
    occluded = 0f;
    i = 1i;
    loop {
        let _e115 = i;
        let _e117 = pc.sscsSteps;
        if (_e115 <= _e117) {
            let _e119 = i;
            let _e122 = (*noise);
            let _e124 = stepLen;
            t = (((f32(_e119) - 0.5f) + _e122) * _e124);
            let _e126 = (*P);
            let _e127 = L;
            let _e128 = t;
            sp = (_e126 + (_e127 * _e128));
            let _e132 = sp[2u];
            if (_e132 <= 0.001f) {
                break;
            }
            let _e134 = sp;
            let _e137 = sp[2u];
            let _e141 = pc.ndcToViewMul;
            let _e145 = pc.ndcToViewMul;
            ndc = (((_e134.xy / vec2(_e137)) - (_e141 * -0.5f)) / _e145);
            let _e147 = ndc;
            uvS = _e147;
            let _e149 = uvS[0u];
            let _e150 = (_e149 < 0f);
            phi_691_ = _e150;
            if !(_e150) {
                let _e153 = uvS[0u];
                phi_691_ = (_e153 > 1f);
            }
            let _e156 = phi_691_;
            phi_698_ = _e156;
            if !(_e156) {
                let _e159 = uvS[1u];
                phi_698_ = (_e159 < 0f);
            }
            let _e162 = phi_698_;
            phi_705_ = _e162;
            if !(_e162) {
                let _e165 = uvS[1u];
                phi_705_ = (_e165 > 1f);
            }
            let _e168 = phi_705_;
            if _e168 {
                break;
            }
            let _e169 = uvS;
            param_1 = _e169;
            let _e170 = sampleViewDepth0_u0028_vf2_u003b((&param_1));
            sceneVz = _e170;
            let _e171 = sceneVz;
            let _e172 = skyDepthThreshold_u0028_();
            if (_e171 >= _e172) {
                continue;
            }
            let _e175 = sp[2u];
            let _e176 = sceneVz;
            diff = (_e175 - _e176);
            let _e178 = diff;
            let _e179 = stepLen;
            let _e181 = (_e178 > (_e179 * 0.5f));
            phi_734_ = _e181;
            if _e181 {
                let _e182 = diff;
                let _e184 = pc.sscsRadius;
                phi_734_ = (_e182 < _e184);
            }
            let _e187 = phi_734_;
            if _e187 {
                occluded = 1f;
                break;
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e188 = i;
            i = (_e188 + 1i);
        }
    }
    let _e191 = pc.sscsStrength;
    let _e193 = occluded;
    return mix(1f, (1f - _e191), _e193);
}

fn levelAt_u0028_vi2_u003b(pixel_1: ptr<function, vec2<i32>>) -> vec2<f32> {
    let _e83 = (*pixel_1);
    let _e84 = textureLoad(aoInput, _e83);
    return _e84.xy;
}

fn horizonDepth_u0028_vi2_u003b_b1_u003b(pixel_2: ptr<function, vec2<i32>>, coarse: ptr<function, bool>) -> f32 {
    var param_2: vec2<i32>;
    var param_3: vec2<i32>;

    let _e86 = (*coarse);
    if !(_e86) {
        let _e88 = (*pixel_2);
        param_2 = _e88;
        let _e89 = depthAtPixel_u0028_vi2_u003b((&param_2));
        return _e89;
    }
    let _e90 = (*pixel_2);
    let _e92 = pc.viewportSize;
    param_3 = (clamp(_e90, vec2<i32>(0i, 0i), (vec2<i32>(_e92) - vec2<i32>(1i, 1i))) / vec2(2i));
    let _e98 = levelAt_u0028_vi2_u003b((&param_3));
    return _e98.x;
}

fn fastAcos_u0028_f1_u003b(x: ptr<function, f32>) -> f32 {
    var xa: f32;
    var r: f32;
    var local: f32;

    let _e86 = (*x);
    xa = abs(_e86);
    let _e88 = xa;
    let _e91 = xa;
    r = (((-0.156583f * _e88) + 1.5707964f) * sqrt((1f - _e91)));
    let _e95 = (*x);
    if (_e95 >= 0f) {
        let _e97 = r;
        local = _e97;
    } else {
        let _e98 = r;
        local = (3.1415927f - _e98);
    }
    let _e100 = local;
    return _e100;
}

fn ign_u0028_vf2_u003b(pix: ptr<function, vec2<f32>>) -> f32 {
    let _e83 = (*pix);
    return fract((52.982918f * fract(dot(_e83, vec2<f32>(0.06711056f, 0.00583715f)))));
}

fn viewPosFromUV_u0028_vf2_u003b_f1_u003b(uv_1: ptr<function, vec2<f32>>, vz: ptr<function, f32>) -> vec3<f32> {
    var vxy: vec2<f32>;

    let _e85 = (*uv_1);
    let _e87 = pc.ndcToViewMul;
    let _e90 = pc.ndcToViewMul;
    let _e93 = (*vz);
    vxy = (((_e85 * _e87) + (_e90 * -0.5f)) * _e93);
    let _e95 = vxy;
    let _e96 = (*vz);
    return vec3<f32>(_e95.x, _e95.y, _e96);
}

fn normalFromDepth_u0028_vf2_u003b_vf3_u003b_vf2_u003b_vf4_u003b(uv_2: ptr<function, vec2<f32>>, P_1: ptr<function, vec3<f32>>, texel_1: ptr<function, vec2<f32>>, adjacent: ptr<function, vec4<f32>>) -> vec4<f32> {
    var zL: f32;
    var zR: f32;
    var zU: f32;
    var zD: f32;
    var Pl: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: f32;
    var Pr: vec3<f32>;
    var param_6: vec2<f32>;
    var param_7: f32;
    var Pu: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: f32;
    var Pd: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: f32;
    var dPdx: vec3<f32>;
    var local_1: vec3<f32>;
    var dPdy: vec3<f32>;
    var local_2: vec3<f32>;
    var n: vec3<f32>;
    var len: f32;
    var curvature: f32;
    var local_3: vec3<f32>;

    let _e111 = (*adjacent)[0u];
    zL = _e111;
    let _e113 = (*adjacent)[1u];
    zR = _e113;
    let _e115 = (*adjacent)[2u];
    zU = _e115;
    let _e117 = (*adjacent)[3u];
    zD = _e117;
    let _e118 = (*uv_2);
    let _e120 = (*texel_1)[0u];
    param_4 = (_e118 - vec2<f32>(_e120, 0f));
    let _e123 = zL;
    param_5 = _e123;
    let _e124 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_4), (&param_5));
    Pl = _e124;
    let _e125 = (*uv_2);
    let _e127 = (*texel_1)[0u];
    param_6 = (_e125 + vec2<f32>(_e127, 0f));
    let _e130 = zR;
    param_7 = _e130;
    let _e131 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_6), (&param_7));
    Pr = _e131;
    let _e132 = (*uv_2);
    let _e134 = (*texel_1)[1u];
    param_8 = (_e132 - vec2<f32>(0f, _e134));
    let _e137 = zU;
    param_9 = _e137;
    let _e138 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_8), (&param_9));
    Pu = _e138;
    let _e139 = (*uv_2);
    let _e141 = (*texel_1)[1u];
    param_10 = (_e139 + vec2<f32>(0f, _e141));
    let _e144 = zD;
    param_11 = _e144;
    let _e145 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_10), (&param_11));
    Pd = _e145;
    let _e147 = Pr[2u];
    let _e149 = (*P_1)[2u];
    let _e153 = (*P_1)[2u];
    let _e155 = Pl[2u];
    if (abs((_e147 - _e149)) < abs((_e153 - _e155))) {
        let _e159 = Pr;
        let _e160 = (*P_1);
        local_1 = (_e159 - _e160);
    } else {
        let _e162 = (*P_1);
        let _e163 = Pl;
        local_1 = (_e162 - _e163);
    }
    let _e165 = local_1;
    dPdx = _e165;
    let _e167 = Pd[2u];
    let _e169 = (*P_1)[2u];
    let _e173 = (*P_1)[2u];
    let _e175 = Pu[2u];
    if (abs((_e167 - _e169)) < abs((_e173 - _e175))) {
        let _e179 = Pd;
        let _e180 = (*P_1);
        local_2 = (_e179 - _e180);
    } else {
        let _e182 = (*P_1);
        let _e183 = Pu;
        local_2 = (_e182 - _e183);
    }
    let _e185 = local_2;
    dPdy = _e185;
    let _e186 = dPdx;
    let _e187 = dPdy;
    n = cross(_e186, _e187);
    let _e189 = n;
    len = length(_e189);
    let _e191 = zL;
    let _e192 = zR;
    let _e195 = (*P_1)[2u];
    let _e199 = zU;
    let _e200 = zD;
    let _e203 = (*P_1)[2u];
    curvature = max(abs(((_e191 + _e192) - (2f * _e195))), abs(((_e199 + _e200) - (2f * _e203))));
    let _e208 = len;
    if (_e208 > 0.00000001f) {
        let _e210 = n;
        let _e211 = len;
        local_3 = (_e210 / vec3(_e211));
    } else {
        local_3 = vec3<f32>(0f, 0f, 1f);
    }
    let _e214 = local_3;
    let _e215 = curvature;
    return vec4<f32>(_e214.x, _e214.y, _e214.z, _e215);
}

fn priorAt_u0028_vi2_u003b(pixel_3: ptr<function, vec2<i32>>) -> vec2<f32> {
    let _e83 = (*pixel_3);
    let _e84 = textureLoad(aoInput, _e83);
    return _e84.xy;
}

fn prepareAO_u0028_vi2_u003b(pix_1: ptr<function, vec2<i32>>) -> vec2<f32> {
    var z_1: f32;
    var param_12: vec2<i32>;
    var d: vec4<f32>;
    var param_13: vec2<i32>;
    var param_14: vec2<i32>;
    var param_15: vec2<i32>;
    var farZ: f32;
    var w: vec4<f32>;
    var history: f32;
    var old: vec2<f32>;
    var param_16: vec2<i32>;
    var uv_3: vec2<f32>;
    var point: vec4<f32>;
    var oldZ: f32;
    var prevUV: vec2<f32>;
    var motion: vec2<f32>;
    var old_1: vec2<f32>;
    var param_17: vec2<i32>;
    var phi_248_: bool;
    var phi_341_: bool;
    var phi_347_: bool;
    var phi_353_: bool;
    var phi_360_: bool;

    let _e101 = (*pix_1);
    param_12 = _e101;
    let _e102 = depthAtPixel_u0028_vi2_u003b((&param_12));
    z_1 = _e102;
    let _e103 = z_1;
    let _e104 = (*pix_1);
    param_13 = (_e104 + vec2<i32>(1i, 0i));
    let _e106 = depthAtPixel_u0028_vi2_u003b((&param_13));
    let _e107 = (*pix_1);
    param_14 = (_e107 + vec2<i32>(0i, 1i));
    let _e109 = depthAtPixel_u0028_vi2_u003b((&param_14));
    let _e110 = (*pix_1);
    param_15 = (_e110 + vec2<i32>(1i, 1i));
    let _e112 = depthAtPixel_u0028_vi2_u003b((&param_15));
    d = vec4<f32>(_e103, _e106, _e109, _e112);
    let _e115 = d[0u];
    let _e117 = d[1u];
    let _e120 = d[2u];
    let _e122 = d[3u];
    farZ = max(max(_e115, _e117), max(_e120, _e122));
    let _e125 = farZ;
    let _e127 = d;
    let _e130 = pc.effectRadius;
    w = clamp((vec4<f32>(1f, 1f, 1f, 1f) - ((vec4(_e125) - _e127) / vec4(max((0.75f * _e130), 0.01f)))), vec4(0f), vec4(1f));
    history = -1f;
    let _e140 = pc.phase;
    let _e141 = (_e140 > 0f);
    phi_248_ = _e141;
    if _e141 {
        let _e143 = pc.prepare;
        phi_248_ = (_e143 == 2i);
    }
    let _e146 = phi_248_;
    if _e146 {
        let _e147 = (*pix_1);
        param_16 = _e147;
        let _e148 = priorAt_u0028_vi2_u003b((&param_16));
        old = _e148;
        let _e150 = old[1u];
        let _e151 = z_1;
        let _e154 = z_1;
        let _e157 = pc.effectRadius;
        if (abs((_e150 - _e151)) < min((0.02f * _e154), (0.15f * _e157))) {
            let _e162 = old[0u];
            history = _e162;
        }
    } else {
        let _e164 = pc.phase;
        if (_e164 > 0f) {
            let _e166 = (*pix_1);
            let _e171 = pc.viewportSize;
            uv_3 = ((vec2<f32>(_e166) + vec2(0.5f)) / _e171);
            let _e173 = uv_3;
            let _e177 = pc.ndcToViewMul;
            let _e179 = z_1;
            let _e180 = (((_e173 - vec2(0.5f)) * _e177) * _e179);
            let _e181 = z_1;
            point = vec4<f32>(_e180.x, _e180.y, _e181, 1f);
            let _e186 = pc.prevZ;
            let _e187 = point;
            oldZ = dot(_e186, _e187);
            let _e189 = oldZ;
            if (_e189 > 0f) {
                let _e192 = pc.prevU;
                let _e193 = point;
                let _e196 = pc.prevV;
                let _e197 = point;
                let _e200 = oldZ;
                prevUV = ((vec2<f32>(dot(_e192, _e193), dot(_e196, _e197)) / vec2(_e200)) + vec2(0.5f));
                let _e205 = prevUV;
                let _e206 = uv_3;
                motion = (_e205 - _e206);
                let _e209 = prevUV[0u];
                let _e210 = (_e209 >= 0f);
                phi_341_ = _e210;
                if _e210 {
                    let _e212 = prevUV[1u];
                    phi_341_ = (_e212 >= 0f);
                }
                let _e215 = phi_341_;
                phi_347_ = _e215;
                if _e215 {
                    let _e217 = prevUV[0u];
                    phi_347_ = (_e217 < 1f);
                }
                let _e220 = phi_347_;
                phi_353_ = _e220;
                if _e220 {
                    let _e222 = prevUV[1u];
                    phi_353_ = (_e222 < 1f);
                }
                let _e225 = phi_353_;
                phi_360_ = _e225;
                if _e225 {
                    let _e226 = motion;
                    let _e227 = motion;
                    phi_360_ = (dot(_e226, _e227) < 0.01f);
                }
                let _e231 = phi_360_;
                if _e231 {
                    let _e232 = prevUV;
                    let _e234 = pc.viewportSize;
                    param_17 = vec2<i32>((_e232 * _e234));
                    let _e237 = priorAt_u0028_vi2_u003b((&param_17));
                    old_1 = _e237;
                    let _e239 = old_1[1u];
                    let _e240 = oldZ;
                    let _e243 = oldZ;
                    let _e246 = pc.effectRadius;
                    if (abs((_e239 - _e240)) < min((0.02f * _e243), (0.15f * _e246))) {
                        let _e251 = old_1[0u];
                        history = _e251;
                    }
                }
            }
        }
    }
    let _e252 = d;
    let _e253 = w;
    let _e255 = w;
    let _e258 = history;
    return vec2<f32>((dot(_e252, _e253) / dot(_e255, vec4<f32>(1f, 1f, 1f, 1f))), _e258);
}

fn main_1() {
    var dst: vec2<i32>;
    var pix_2: vec2<i32>;
    var outside: bool;
    var param_18: vec2<i32>;
    var lane: u32;
    var param_19: vec2<i32>;
    var param_20: vec2<i32>;
    var origin: vec2<i32>;
    var offset: i32;
    var param_21: vec2<i32>;
    var param_22: vec2<i32>;
    var x_1: u32;
    var y: u32;
    var adjacent_1: vec4<f32>;
    var local_4: f32;
    var local_5: f32;
    var texel_2: vec2<f32>;
    var uv_4: vec2<f32>;
    var centerZ: f32;
    var param_23: vec2<i32>;
    var P_2: vec3<f32>;
    var param_24: vec2<f32>;
    var param_25: f32;
    var surface: vec4<f32>;
    var param_26: vec2<f32>;
    var param_27: vec3<f32>;
    var param_28: vec2<f32>;
    var param_29: vec4<f32>;
    var N: vec3<f32>;
    var V: vec3<f32>;
    var radiusUV: vec2<f32>;
    var screenRadiusUV: f32;
    var radiusPx: f32;
    var steps: i32;
    var local_6: i32;
    var local_7: i32;
    var unoccluded: f32;
    var history_1: f32;
    var param_30: vec2<i32>;
    var openPlane: i32;
    var invSteps: f32;
    var noise_1: f32;
    var param_31: vec2<f32>;
    var slices: i32;
    var local_8: i32;
    var local_9: f32;
    var visibility: f32;
    var falloffMul: f32;
    var falloffAdd: f32;
    var slice: i32;
    var sliceK: f32;
    var phi: f32;
    var dir: vec2<f32>;
    var dirVec: vec3<f32>;
    var orthoDir: vec3<f32>;
    var axis: vec3<f32>;
    var projN: vec3<f32>;
    var projLen: f32;
    var signN: f32;
    var cosN: f32;
    var n_1: f32;
    var param_32: f32;
    var sinN: f32;
    var horizonCos0_: f32;
    var horizonCos1_: f32;
    var minS: f32;
    var step_: i32;
    var stepNoise: f32;
    var t_1: f32;
    var offsetPx: vec2<f32>;
    var delta: vec2<i32>;
    var off: vec2<f32>;
    var uv0_: vec2<f32>;
    var uv1_: vec2<f32>;
    var coarse_1: bool;
    var z0_: f32;
    var param_33: vec2<i32>;
    var param_34: bool;
    var z1_: f32;
    var param_35: vec2<i32>;
    var param_36: bool;
    var s0_: vec3<f32>;
    var param_37: vec2<f32>;
    var param_38: f32;
    var s1_: vec3<f32>;
    var param_39: vec2<f32>;
    var param_40: f32;
    var d0_: vec3<f32>;
    var d1_: vec3<f32>;
    var lenSq0_: f32;
    var lenSq1_: f32;
    var inv0_: f32;
    var inv1_: f32;
    var dist0_: f32;
    var dist1_: f32;
    var w0_: f32;
    var w1_: f32;
    var shc0_: f32;
    var shc1_: f32;
    var skyZ: f32;
    var h0_: f32;
    var param_41: f32;
    var h1_: f32;
    var param_42: f32;
    var iarc0_: f32;
    var iarc1_: f32;
    var local_10: f32;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: f32;

    let _e192 = gl_GlobalInvocationID_1;
    dst = bitcast<vec2<i32>>(_e192.xy);
    let _e195 = dst;
    pix_2 = (_e195 * vec2(2i));
    let _e198 = pix_2;
    let _e200 = pc.viewportSize;
    outside = any((_e198 >= vec2<i32>(_e200)));
    let _e205 = pc.prepare;
    if (_e205 != 0i) {
        let _e207 = outside;
        if !(_e207) {
            let _e209 = dst;
            let _e210 = pix_2;
            param_18 = _e210;
            let _e211 = prepareAO_u0028_vi2_u003b((&param_18));
            textureStore(aoImage, _e209, vec4<f32>(_e211.x, _e211.y, 0f, 1f));
        }
        return;
    }
    let _e215 = gl_LocalInvocationIndex_1;
    lane = _e215;
    let _e216 = lane;
    let _e217 = pix_2;
    param_19 = (_e217 + vec2<i32>(1i, 0i));
    let _e219 = depthAtPixel_u0028_vi2_u003b((&param_19));
    let _e220 = pix_2;
    param_20 = (_e220 + vec2<i32>(0i, 1i));
    let _e222 = depthAtPixel_u0028_vi2_u003b((&param_20));
    edges[_e216] = vec2<f32>(_e219, _e222);
    let _e225 = lane;
    if (_e225 < 8u) {
        let _e227 = gl_WorkGroupID_1;
        origin = (bitcast<vec2<i32>>(_e227.xy) * vec2(16i));
        let _e232 = lane;
        offset = (bitcast<i32>(_e232) * 2i);
        let _e235 = lane;
        let _e236 = origin;
        let _e237 = offset;
        param_21 = (_e236 + vec2<i32>(-1i, _e237));
        let _e240 = depthAtPixel_u0028_vi2_u003b((&param_21));
        let _e241 = origin;
        let _e242 = offset;
        param_22 = (_e241 + vec2<i32>(_e242, -1i));
        let _e245 = depthAtPixel_u0028_vi2_u003b((&param_22));
        border[_e235] = vec2<f32>(_e240, _e245);
    }
    workgroupBarrier();
    let _e248 = outside;
    if _e248 {
        return;
    }
    let _e250 = gl_LocalInvocationID_1[0u];
    x_1 = _e250;
    let _e252 = gl_LocalInvocationID_1[1u];
    y = _e252;
    let _e253 = x_1;
    if (_e253 == 0u) {
        let _e255 = y;
        let _e258 = border[_e255][0u];
        local_4 = _e258;
    } else {
        let _e259 = lane;
        let _e263 = edges[(_e259 - 1u)][0u];
        local_4 = _e263;
    }
    let _e264 = local_4;
    let _e265 = lane;
    let _e268 = edges[_e265][0u];
    let _e269 = y;
    if (_e269 == 0u) {
        let _e271 = x_1;
        let _e274 = border[_e271][1u];
        local_5 = _e274;
    } else {
        let _e275 = lane;
        let _e279 = edges[(_e275 - 8u)][1u];
        local_5 = _e279;
    }
    let _e280 = local_5;
    let _e281 = lane;
    let _e284 = edges[_e281][1u];
    adjacent_1 = vec4<f32>(_e264, _e268, _e280, _e284);
    let _e287 = pc.viewportSize;
    texel_2 = (vec2(1f) / _e287);
    let _e290 = pix_2;
    let _e294 = texel_2;
    uv_4 = ((vec2<f32>(_e290) + vec2(0.5f)) * _e294);
    let _e296 = pix_2;
    param_23 = _e296;
    let _e297 = depthAtPixel_u0028_vi2_u003b((&param_23));
    centerZ = _e297;
    let _e298 = centerZ;
    let _e299 = skyDepthThreshold_u0028_();
    if (_e298 >= _e299) {
        let _e301 = dst;
        textureStore(aoImage, _e301, vec4<f32>(1f, 65000f, 0f, 1f));
        return;
    }
    let _e302 = uv_4;
    param_24 = _e302;
    let _e303 = centerZ;
    param_25 = _e303;
    let _e304 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_24), (&param_25));
    P_2 = _e304;
    let _e305 = uv_4;
    param_26 = _e305;
    let _e306 = P_2;
    param_27 = _e306;
    let _e307 = texel_2;
    param_28 = _e307;
    let _e308 = adjacent_1;
    param_29 = _e308;
    let _e309 = normalFromDepth_u0028_vf2_u003b_vf3_u003b_vf2_u003b_vf4_u003b((&param_26), (&param_27), (&param_28), (&param_29));
    surface = _e309;
    let _e310 = surface;
    N = _e310.xyz;
    let _e312 = P_2;
    V = normalize(-(_e312));
    let _e316 = pc.effectRadius;
    let _e318 = P_2[2u];
    let _e320 = pc.ndcToViewMul;
    radiusUV = min(vec2<f32>(0.5f, 0.5f), (vec2(_e316) / (abs(_e320) * _e318)));
    let _e327 = radiusUV[0u];
    let _e329 = texel_2[0u];
    screenRadiusUV = max(_e327, _e329);
    let _e331 = screenRadiusUV;
    let _e334 = pc.viewportSize[0u];
    radiusPx = (_e331 * _e334);
    let _e337 = pc.stepsPerSlice;
    let _e338 = radiusPx;
    if (_e338 < 10f) {
        local_6 = 2i;
    } else {
        let _e340 = radiusPx;
        if (_e340 < 24f) {
            local_7 = 3i;
        } else {
            let _e343 = pc.stepsPerSlice;
            local_7 = _e343;
        }
        let _e344 = local_7;
        local_6 = _e344;
    }
    let _e345 = local_6;
    steps = min(_e337, _e345);
    unoccluded = 0f;
    let _e347 = pix_2;
    param_30 = (_e347 / vec2(2i));
    let _e350 = levelAt_u0028_vi2_u003b((&param_30));
    history_1 = _e350.y;
    let _e352 = history_1;
    let _e356 = surface[3u];
    let _e357 = centerZ;
    openPlane = (select(0i, 1i, (_e352 > 0.998f)) * select(0i, 1i, (_e356 < (0.0002f * _e357))));
    let _e362 = openPlane;
    let _e363 = steps;
    let _e367 = steps;
    steps = (_e367 - (_e362 * max((_e363 - 2i), 0i)));
    let _e369 = steps;
    invSteps = (1f / f32(_e369));
    let _e372 = pix_2;
    param_31 = vec2<f32>(_e372);
    let _e374 = ign_u0028_vf2_u003b((&param_31));
    noise_1 = _e374;
    let _e375 = history_1;
    if (_e375 >= 0f) {
        let _e378 = pc.sliceCount;
        local_8 = max(2i, ((_e378 + 1i) / 2i));
    } else {
        let _e383 = pc.sliceCount;
        local_8 = _e383;
    }
    let _e384 = local_8;
    slices = _e384;
    let _e385 = noise_1;
    let _e386 = history_1;
    if (_e386 >= 0f) {
        let _e389 = pc.phase;
        local_9 = (_e389 * 0.5f);
    } else {
        local_9 = 0f;
    }
    let _e391 = local_9;
    noise_1 = fract((_e385 + _e391));
    visibility = 0f;
    let _e395 = pc.effectRadius;
    falloffMul = (1f / max((_e395 * 0.75f), 0.0001f));
    let _e400 = pc.effectRadius;
    let _e403 = falloffMul;
    falloffAdd = ((-(_e400) * 0.25f) * _e403);
    slice = 0i;
    loop {
        let _e405 = slice;
        let _e406 = slices;
        if (_e405 < _e406) {
            let _e408 = slice;
            let _e410 = noise_1;
            let _e412 = slices;
            sliceK = ((f32(_e408) + _e410) / f32(_e412));
            let _e415 = sliceK;
            phi = (_e415 * 3.1415927f);
            let _e417 = phi;
            let _e419 = phi;
            dir = vec2<f32>(cos(_e417), sin(_e419));
            let _e423 = dir[0u];
            let _e425 = dir[1u];
            dirVec = vec3<f32>(_e423, -(_e425), 0f);
            let _e428 = dirVec;
            let _e429 = dirVec;
            let _e430 = V;
            let _e432 = V;
            orthoDir = (_e428 - (_e432 * dot(_e429, _e430)));
            let _e435 = orthoDir;
            let _e436 = V;
            axis = normalize(cross(_e435, _e436));
            let _e439 = N;
            let _e440 = axis;
            let _e441 = N;
            let _e442 = axis;
            projN = (_e439 - (_e440 * dot(_e441, _e442)));
            let _e446 = projN;
            projLen = length(_e446);
            let _e448 = projLen;
            if (_e448 < 0.00001f) {
                continue;
            }
            let _e450 = orthoDir;
            let _e451 = projN;
            signN = sign(dot(_e450, _e451));
            let _e454 = projN;
            let _e455 = V;
            let _e457 = projLen;
            cosN = clamp((dot(_e454, _e455) / _e457), -1f, 1f);
            let _e460 = signN;
            let _e461 = cosN;
            param_32 = _e461;
            let _e462 = fastAcos_u0028_f1_u003b((&param_32));
            n_1 = (_e460 * _e462);
            let _e464 = n_1;
            sinN = sin(_e464);
            let _e466 = sinN;
            horizonCos0_ = -(_e466);
            let _e468 = sinN;
            horizonCos1_ = _e468;
            let _e470 = texel_2[0u];
            let _e472 = screenRadiusUV;
            minS = ((1.5f * _e470) / max(_e472, 0.00001f));
            step_ = 0i;
            loop {
                let _e475 = step_;
                let _e476 = steps;
                if (_e475 < _e476) {
                    let _e478 = noise_1;
                    let _e479 = slice;
                    let _e480 = steps;
                    let _e482 = step_;
                    stepNoise = fract((_e478 + (f32(((_e479 * _e480) + _e482)) * 0.618034f)));
                    let _e488 = step_;
                    let _e490 = stepNoise;
                    let _e492 = invSteps;
                    t_1 = ((f32(_e488) + _e490) * _e492);
                    let _e494 = dir;
                    let _e495 = t_1;
                    let _e496 = t_1;
                    let _e498 = minS;
                    let _e501 = radiusUV;
                    let _e504 = pc.viewportSize;
                    offsetPx = round((((_e494 * ((_e495 * _e496) + _e498)) * _e501) * _e504));
                    let _e507 = offsetPx;
                    delta = vec2<i32>(_e507);
                    let _e509 = offsetPx;
                    let _e510 = texel_2;
                    off = (_e509 * _e510);
                    let _e512 = uv_4;
                    let _e513 = off;
                    uv0_ = (_e512 + _e513);
                    let _e515 = uv_4;
                    let _e516 = off;
                    uv1_ = (_e515 - _e516);
                    let _e518 = offsetPx;
                    let _e519 = offsetPx;
                    coarse_1 = (dot(_e518, _e519) >= 64f);
                    let _e522 = pix_2;
                    let _e523 = delta;
                    param_33 = (_e522 + _e523);
                    let _e525 = coarse_1;
                    param_34 = _e525;
                    let _e526 = horizonDepth_u0028_vi2_u003b_b1_u003b((&param_33), (&param_34));
                    z0_ = _e526;
                    let _e527 = pix_2;
                    let _e528 = delta;
                    param_35 = (_e527 - _e528);
                    let _e530 = coarse_1;
                    param_36 = _e530;
                    let _e531 = horizonDepth_u0028_vi2_u003b_b1_u003b((&param_35), (&param_36));
                    z1_ = _e531;
                    let _e532 = uv0_;
                    param_37 = _e532;
                    let _e533 = z0_;
                    param_38 = _e533;
                    let _e534 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_37), (&param_38));
                    s0_ = _e534;
                    let _e535 = uv1_;
                    param_39 = _e535;
                    let _e536 = z1_;
                    param_40 = _e536;
                    let _e537 = viewPosFromUV_u0028_vf2_u003b_f1_u003b((&param_39), (&param_40));
                    s1_ = _e537;
                    let _e538 = s0_;
                    let _e539 = P_2;
                    d0_ = (_e538 - _e539);
                    let _e541 = s1_;
                    let _e542 = P_2;
                    d1_ = (_e541 - _e542);
                    let _e544 = d0_;
                    let _e545 = d0_;
                    lenSq0_ = dot(_e544, _e545);
                    let _e547 = d1_;
                    let _e548 = d1_;
                    lenSq1_ = dot(_e547, _e548);
                    let _e550 = lenSq0_;
                    inv0_ = (1f / sqrt(max(_e550, 0.0000000000000001f)));
                    let _e554 = lenSq1_;
                    inv1_ = (1f / sqrt(max(_e554, 0.0000000000000001f)));
                    let _e558 = lenSq0_;
                    let _e559 = inv0_;
                    dist0_ = (_e558 * _e559);
                    let _e561 = lenSq1_;
                    let _e562 = inv1_;
                    dist1_ = (_e561 * _e562);
                    let _e564 = dist0_;
                    let _e565 = falloffMul;
                    let _e567 = falloffAdd;
                    w0_ = clamp(((_e564 * _e565) + _e567), 0f, 1f);
                    let _e570 = dist1_;
                    let _e571 = falloffMul;
                    let _e573 = falloffAdd;
                    w1_ = clamp(((_e570 * _e571) + _e573), 0f, 1f);
                    let _e576 = w0_;
                    w0_ = (1f - _e576);
                    let _e578 = w1_;
                    w1_ = (1f - _e578);
                    let _e580 = d0_;
                    let _e581 = V;
                    let _e583 = inv0_;
                    shc0_ = (dot(_e580, _e581) * min(_e583, 100000f));
                    let _e586 = d1_;
                    let _e587 = V;
                    let _e589 = inv1_;
                    shc1_ = (dot(_e586, _e587) * min(_e589, 100000f));
                    let _e592 = skyDepthThreshold_u0028_();
                    skyZ = _e592;
                    let _e593 = z0_;
                    let _e594 = skyZ;
                    if (_e593 >= _e594) {
                        let _e596 = horizonCos0_;
                        shc0_ = _e596;
                    }
                    let _e597 = z1_;
                    let _e598 = skyZ;
                    if (_e597 >= _e598) {
                        let _e600 = horizonCos1_;
                        shc1_ = _e600;
                    }
                    let _e601 = horizonCos0_;
                    let _e602 = horizonCos0_;
                    let _e603 = shc0_;
                    let _e604 = w0_;
                    horizonCos0_ = max(_e601, mix(_e602, _e603, _e604));
                    let _e607 = horizonCos1_;
                    let _e608 = horizonCos1_;
                    let _e609 = shc1_;
                    let _e610 = w1_;
                    horizonCos1_ = max(_e607, mix(_e608, _e609, _e610));
                    continue;
                } else {
                    break;
                }
                continuing {
                    let _e613 = step_;
                    step_ = (_e613 + 1i);
                }
            }
            let _e615 = horizonCos1_;
            param_41 = clamp(_e615, -1f, 1f);
            let _e617 = fastAcos_u0028_f1_u003b((&param_41));
            h0_ = -(_e617);
            let _e619 = horizonCos0_;
            param_42 = clamp(_e619, -1f, 1f);
            let _e621 = fastAcos_u0028_f1_u003b((&param_42));
            h1_ = _e621;
            let _e622 = cosN;
            let _e623 = h0_;
            let _e625 = sinN;
            let _e628 = h0_;
            let _e630 = n_1;
            iarc0_ = (((_e622 + ((2f * _e623) * _e625)) - cos(((2f * _e628) - _e630))) * 0.25f);
            let _e635 = cosN;
            let _e636 = h1_;
            let _e638 = sinN;
            let _e641 = h1_;
            let _e643 = n_1;
            iarc1_ = (((_e635 + ((2f * _e636) * _e638)) - cos(((2f * _e641) - _e643))) * 0.25f);
            let _e648 = projLen;
            let _e649 = iarc0_;
            let _e650 = iarc1_;
            let _e653 = visibility;
            visibility = (_e653 + (_e648 * (_e649 + _e650)));
            let _e655 = projLen;
            let _e656 = cosN;
            let _e657 = n_1;
            let _e658 = sinN;
            let _e662 = unoccluded;
            unoccluded = (_e662 + (_e655 * (_e656 + (_e657 * _e658))));
            continue;
        } else {
            break;
        }
        continuing {
            let _e664 = slice;
            slice = (_e664 + 1i);
        }
    }
    let _e666 = unoccluded;
    if (_e666 > 0.00001f) {
        let _e668 = visibility;
        let _e669 = unoccluded;
        local_10 = (_e668 / _e669);
    } else {
        local_10 = 1f;
    }
    let _e671 = local_10;
    visibility = _e671;
    let _e672 = visibility;
    visibility = clamp(_e672, 0f, 1f);
    let _e674 = visibility;
    let _e676 = pc.intensity;
    visibility = mix(1f, _e674, clamp(_e676, 0f, 1f));
    let _e679 = visibility;
    visibility = max(_e679, 0f);
    let _e681 = history_1;
    if (_e681 >= 0f) {
        let _e683 = history_1;
        let _e684 = visibility;
        let _e688 = visibility;
        visibility = (_e688 + (0.6f * clamp((_e683 - _e684), -0.12f, 0.12f)));
    }
    let _e690 = N;
    let _e692 = pc.sscsSunDirVS;
    if (dot(_e690, _e692.xyz) > 0f) {
        let _e696 = P_2;
        param_43 = _e696;
        let _e697 = texel_2;
        param_44 = _e697;
        let _e698 = noise_1;
        param_45 = _e698;
        let _e699 = sscsContact_u0028_vf3_u003b_vf2_u003b_f1_u003b((&param_43), (&param_44), (&param_45));
        let _e700 = visibility;
        visibility = (_e700 * _e699);
    }
    let _e702 = dst;
    let _e703 = visibility;
    let _e704 = centerZ;
    textureStore(aoImage, _e702, vec4<f32>(_e703, min(_e704, 65000f), 0f, 1f));
    return;
}

@compute @workgroup_size(8, 8, 1)
fn main(@builtin(global_invocation_id) gl_GlobalInvocationID: vec3<u32>, @builtin(local_invocation_index) gl_LocalInvocationIndex: u32, @builtin(workgroup_id) gl_WorkGroupID: vec3<u32>, @builtin(local_invocation_id) gl_LocalInvocationID: vec3<u32>) {
    gl_GlobalInvocationID_1 = gl_GlobalInvocationID;
    gl_LocalInvocationIndex_1 = gl_LocalInvocationIndex;
    gl_WorkGroupID_1 = gl_WorkGroupID;
    gl_LocalInvocationID_1 = gl_LocalInvocationID;
    main_1();
}
