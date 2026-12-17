struct TemporalResolvePush {
    extent: vec2<u32>,
    currentEffectiveJitterUv: vec2<f32>,
    previousEffectiveJitterUv: vec2<f32>,
    zNear: f32,
    zFar: f32,
    depthThresholdAbsolute: f32,
    depthThresholdRelative: f32,
    historyWeight: f32,
    historyReadIndex: u32,
    qualityFlags: u32,
}

@group(0) @binding(10)
var<uniform> pc: TemporalResolvePush;
@group(0) @binding(0)
var currentColor: texture_2d<f32>;
@group(0) @binding(6)
var nearestSampler: sampler;
@group(0) @binding(2)
var previousColor: texture_2d<f32>;
@group(0) @binding(3)
var previousLinearDepth: texture_2d<f32>;
@group(0) @binding(4)
var motionVelocity: texture_2d<f32>;
var<workgroup> tileDepth: array<f32, 100>;
@group(0) @binding(5)
var motionValidity: texture_2d<f32>;
var<workgroup> tileColor: array<vec4<f32>, 100>;
var<private> gl_GlobalInvocationID_1: vec3<u32>;
var<private> gl_WorkGroupID_1: vec3<u32>;
var<private> gl_LocalInvocationIndex_1: u32;
@group(0) @binding(1)
var currentDeviceDepth: texture_2d<f32>;
var<private> gl_LocalInvocationID_1: vec3<u32>;
@group(0) @binding(7)
var resolvedColor: texture_storage_2d<rgba16float,write>;
@group(0) @binding(8)
var historyOutColor: texture_storage_2d<rgba16float,write>;
@group(0) @binding(9)
var historyOutLinearDepth: texture_storage_2d<r32float,write>;

fn storeLinearDepth_u0028_f1_u003b(z: ptr<function, f32>) -> f32 {
    var denominator: f32;

    let _e99 = pc.zNear;
    let _e100 = (*z);
    let _e102 = pc.zFar;
    let _e104 = pc.zNear;
    denominator = (_e99 + (_e100 * (_e102 - _e104)));
    let _e109 = pc.zNear;
    let _e111 = pc.zFar;
    let _e113 = denominator;
    let _e114 = denominator;
    return ((_e109 * _e111) * inverseSqrt((_e113 * _e114)));
}

fn sampleCurrent_u0028_vi2_u003b(pixel: ptr<function, vec2<i32>>) -> vec4<f32> {
    var bounded: vec2<i32>;

    let _e98 = (*pixel);
    let _e100 = pc.extent;
    bounded = clamp(_e98, vec2<i32>(0i, 0i), (bitcast<vec2<i32>>(_e100) - vec2<i32>(1i, 1i)));
    let _e104 = bounded;
    let _e105 = textureLoad(currentColor, _e104, 0i);
    return _e105;
}

fn finite1_u0028_f1_u003b(v: ptr<function, f32>) -> bool {
    var phi_153_: bool;

    let _e97 = (*v);
    let _e98 = (*v);
    let _e99 = (_e97 == _e98);
    phi_153_ = _e99;
    if _e99 {
        let _e100 = (*v);
        phi_153_ = (abs(_e100) <= 0x1.fffffep+127f);
    }
    let _e104 = phi_153_;
    return _e104;
}

fn edgeLuma_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> f32 {
    var l: f32;
    var param: f32;

    let _e99 = (*c);
    l = dot(_e99, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e101 = l;
    param = _e101;
    let _e102 = finite1_u0028_f1_u003b((&param));
    if !(_e102) {
        return 0f;
    }
    let _e104 = l;
    l = clamp(_e104, 0f, 10000f);
    let _e106 = l;
    let _e107 = l;
    let _e108 = l;
    return (_e106 * inverseSqrt((1f + (_e107 * _e108))));
}

fn edgeLumaAt_u0028_vi2_u003b(p: ptr<function, vec2<i32>>) -> f32 {
    var param_1: vec2<i32>;
    var param_2: vec3<f32>;

    let _e99 = (*p);
    param_1 = _e99;
    let _e100 = sampleCurrent_u0028_vi2_u003b((&param_1));
    param_2 = _e100.xyz;
    let _e102 = edgeLuma_u0028_vf3_u003b((&param_2));
    return _e102;
}

fn edgeMidLuma_u0028_vi2_u003b_vi2_u003b(base: ptr<function, vec2<i32>>, across: ptr<function, vec2<i32>>) -> f32 {
    var param_3: vec2<i32>;
    var param_4: vec2<i32>;

    let _e100 = (*base);
    param_3 = _e100;
    let _e101 = edgeLumaAt_u0028_vi2_u003b((&param_3));
    let _e102 = (*base);
    let _e103 = (*across);
    param_4 = (_e102 + _e103);
    let _e105 = edgeLumaAt_u0028_vi2_u003b((&param_4));
    return (0.5f * (_e101 + _e105));
}

fn spatialEdgeFilter_u0028_vi2_u003b_vf4_u003b(px: ptr<function, vec2<i32>>, centerColor: ptr<function, vec4<f32>>) -> vec4<f32> {
    var edgeM: f32;
    var param_5: vec3<f32>;
    var edgeN: f32;
    var param_6: vec2<i32>;
    var edgeS: f32;
    var param_7: vec2<i32>;
    var edgeW: f32;
    var param_8: vec2<i32>;
    var edgeE: f32;
    var param_9: vec2<i32>;
    var edgeHi: f32;
    var edgeLo: f32;
    var edgeSpan: f32;
    var edgeNW: f32;
    var param_10: vec2<i32>;
    var edgeNE: f32;
    var param_11: vec2<i32>;
    var edgeSW: f32;
    var param_12: vec2<i32>;
    var edgeSE: f32;
    var param_13: vec2<i32>;
    var edgeNS: f32;
    var edgeWE: f32;
    var edgeNWSW: f32;
    var edgeNESE: f32;
    var edgeHorz: f32;
    var edgeVert: f32;
    var edgeHorzSpan: bool;
    var edgeAround: f32;
    var edgeLoSide: f32;
    var edgeHiSide: f32;
    var edgeGradLo: f32;
    var edgeGradHi: f32;
    var edgeLoSteeper: bool;
    var edgeGradient: f32;
    var edgePair: f32;
    var local: f32;
    var edgeAcross: vec2<i32>;
    var edgeAlong: vec2<i32>;
    var edgeInvSpan: f32;
    var edgeBlendC: f32;
    var edgeBlendF: f32;
    var edgeSubpixel: f32;
    var edgeHalfPair: f32;
    var edgeScaled: f32;
    var edgeMidNegative: bool;
    var edgeEndN: f32;
    var param_14: vec2<i32>;
    var param_15: vec2<i32>;
    var edgeEndP: f32;
    var param_16: vec2<i32>;
    var param_17: vec2<i32>;
    var edgeDoneN: bool;
    var edgeDoneP: bool;
    var edgeStepsN: i32;
    var edgeStepsP: i32;
    var i: i32;
    var param_18: vec2<i32>;
    var param_19: vec2<i32>;
    var param_20: vec2<i32>;
    var param_21: vec2<i32>;
    var edgeTowardN: bool;
    var edgeEndG: f32;
    var edgeGoodSpan: bool;
    var edgeSpanLen: f32;
    var edgeNear: f32;
    var edgeStepBlend: f32;
    var local_1: f32;
    var edgeBlend: f32;
    var edgeAcrossColor: vec3<f32>;
    var param_22: vec2<i32>;

    let _e169 = (*centerColor);
    param_5 = _e169.xyz;
    let _e171 = edgeLuma_u0028_vf3_u003b((&param_5));
    edgeM = _e171;
    let _e172 = (*px);
    param_6 = (_e172 + vec2<i32>(0i, -1i));
    let _e174 = edgeLumaAt_u0028_vi2_u003b((&param_6));
    edgeN = _e174;
    let _e175 = (*px);
    param_7 = (_e175 + vec2<i32>(0i, 1i));
    let _e177 = edgeLumaAt_u0028_vi2_u003b((&param_7));
    edgeS = _e177;
    let _e178 = (*px);
    param_8 = (_e178 + vec2<i32>(-1i, 0i));
    let _e180 = edgeLumaAt_u0028_vi2_u003b((&param_8));
    edgeW = _e180;
    let _e181 = (*px);
    param_9 = (_e181 + vec2<i32>(1i, 0i));
    let _e183 = edgeLumaAt_u0028_vi2_u003b((&param_9));
    edgeE = _e183;
    let _e184 = edgeN;
    let _e185 = edgeS;
    let _e187 = edgeW;
    let _e188 = edgeE;
    let _e190 = edgeM;
    edgeHi = max(max(_e184, _e185), max(max(_e187, _e188), _e190));
    let _e193 = edgeN;
    let _e194 = edgeS;
    let _e196 = edgeW;
    let _e197 = edgeE;
    let _e199 = edgeM;
    edgeLo = min(min(_e193, _e194), min(min(_e196, _e197), _e199));
    let _e202 = edgeHi;
    let _e203 = edgeLo;
    edgeSpan = (_e202 - _e203);
    let _e205 = edgeSpan;
    let _e206 = edgeHi;
    if (_e205 < max(0.0312f, (_e206 * 0.125f))) {
        let _e210 = (*centerColor);
        return _e210;
    }
    let _e211 = (*px);
    param_10 = (_e211 + vec2<i32>(-1i, -1i));
    let _e213 = edgeLumaAt_u0028_vi2_u003b((&param_10));
    edgeNW = _e213;
    let _e214 = (*px);
    param_11 = (_e214 + vec2<i32>(1i, -1i));
    let _e216 = edgeLumaAt_u0028_vi2_u003b((&param_11));
    edgeNE = _e216;
    let _e217 = (*px);
    param_12 = (_e217 + vec2<i32>(-1i, 1i));
    let _e219 = edgeLumaAt_u0028_vi2_u003b((&param_12));
    edgeSW = _e219;
    let _e220 = (*px);
    param_13 = (_e220 + vec2<i32>(1i, 1i));
    let _e222 = edgeLumaAt_u0028_vi2_u003b((&param_13));
    edgeSE = _e222;
    let _e223 = edgeN;
    let _e224 = edgeS;
    edgeNS = (_e223 + _e224);
    let _e226 = edgeW;
    let _e227 = edgeE;
    edgeWE = (_e226 + _e227);
    let _e229 = edgeNW;
    let _e230 = edgeSW;
    edgeNWSW = (_e229 + _e230);
    let _e232 = edgeNE;
    let _e233 = edgeSE;
    edgeNESE = (_e232 + _e233);
    let _e235 = edgeW;
    let _e237 = edgeNWSW;
    let _e240 = edgeM;
    let _e242 = edgeNS;
    let _e246 = edgeE;
    let _e248 = edgeNESE;
    edgeHorz = (abs(((-2f * _e235) + _e237)) + ((abs(((-2f * _e240) + _e242)) * 2f) + abs(((-2f * _e246) + _e248))));
    let _e253 = edgeS;
    let _e255 = edgeSW;
    let _e256 = edgeSE;
    let _e260 = edgeM;
    let _e262 = edgeWE;
    let _e266 = edgeN;
    let _e268 = edgeNW;
    let _e269 = edgeNE;
    edgeVert = (abs(((-2f * _e253) + (_e255 + _e256))) + ((abs(((-2f * _e260) + _e262)) * 2f) + abs(((-2f * _e266) + (_e268 + _e269)))));
    let _e275 = edgeHorz;
    let _e276 = edgeVert;
    edgeHorzSpan = (_e275 >= _e276);
    let _e278 = edgeNS;
    let _e279 = edgeWE;
    let _e282 = edgeNWSW;
    let _e283 = edgeNESE;
    edgeAround = (((_e278 + _e279) * 2f) + (_e282 + _e283));
    let _e286 = edgeHorzSpan;
    let _e287 = edgeN;
    let _e288 = edgeW;
    edgeLoSide = select(_e288, _e287, _e286);
    let _e290 = edgeHorzSpan;
    let _e291 = edgeS;
    let _e292 = edgeE;
    edgeHiSide = select(_e292, _e291, _e290);
    let _e294 = edgeLoSide;
    let _e295 = edgeM;
    edgeGradLo = (_e294 - _e295);
    let _e297 = edgeHiSide;
    let _e298 = edgeM;
    edgeGradHi = (_e297 - _e298);
    let _e300 = edgeGradLo;
    let _e302 = edgeGradHi;
    edgeLoSteeper = (abs(_e300) >= abs(_e302));
    let _e305 = edgeGradLo;
    let _e307 = edgeGradHi;
    edgeGradient = max(abs(_e305), abs(_e307));
    let _e310 = edgeLoSteeper;
    if _e310 {
        let _e311 = edgeLoSide;
        let _e312 = edgeM;
        local = (_e311 + _e312);
    } else {
        let _e314 = edgeHiSide;
        let _e315 = edgeM;
        local = (_e314 + _e315);
    }
    let _e317 = local;
    edgePair = _e317;
    let _e318 = edgeHorzSpan;
    edgeAcross = select(vec2<i32>(1i, 0i), vec2<i32>(0i, 1i), vec2(_e318));
    let _e321 = edgeHorzSpan;
    edgeAlong = select(vec2<i32>(0i, 1i), vec2<i32>(1i, 0i), vec2(_e321));
    let _e324 = edgeLoSteeper;
    if _e324 {
        let _e325 = edgeAcross;
        edgeAcross = -(_e325);
    }
    let _e327 = edgeSpan;
    let _e328 = edgeSpan;
    edgeInvSpan = inverseSqrt((_e327 * _e328));
    let _e331 = edgeAround;
    let _e333 = edgeM;
    let _e336 = edgeInvSpan;
    edgeBlendC = clamp((abs(((_e331 * 0.083333336f) - _e333)) * _e336), 0f, 1f);
    let _e339 = edgeBlendC;
    let _e342 = edgeBlendC;
    let _e343 = edgeBlendC;
    edgeBlendF = (((-2f * _e339) + 3f) * (_e342 * _e343));
    let _e346 = edgeBlendF;
    let _e347 = edgeBlendF;
    edgeSubpixel = ((_e346 * _e347) * 0.75f);
    let _e350 = edgePair;
    edgeHalfPair = (_e350 * 0.5f);
    let _e352 = edgeGradient;
    edgeScaled = (_e352 * 0.25f);
    let _e354 = edgeM;
    let _e355 = edgeHalfPair;
    edgeMidNegative = ((_e354 - _e355) < 0f);
    let _e358 = (*px);
    let _e359 = edgeAlong;
    param_14 = (_e358 - _e359);
    let _e361 = edgeAcross;
    param_15 = _e361;
    let _e362 = edgeMidLuma_u0028_vi2_u003b_vi2_u003b((&param_14), (&param_15));
    let _e363 = edgeHalfPair;
    edgeEndN = (_e362 - _e363);
    let _e365 = (*px);
    let _e366 = edgeAlong;
    param_16 = (_e365 + _e366);
    let _e368 = edgeAcross;
    param_17 = _e368;
    let _e369 = edgeMidLuma_u0028_vi2_u003b_vi2_u003b((&param_16), (&param_17));
    let _e370 = edgeHalfPair;
    edgeEndP = (_e369 - _e370);
    let _e372 = edgeEndN;
    let _e374 = edgeScaled;
    edgeDoneN = (abs(_e372) >= _e374);
    let _e376 = edgeEndP;
    let _e378 = edgeScaled;
    edgeDoneP = (abs(_e376) >= _e378);
    edgeStepsN = 1i;
    edgeStepsP = 1i;
    i = 2i;
    loop {
        let _e380 = i;
        if (_e380 <= 12i) {
            let _e382 = edgeDoneN;
            if !(_e382) {
                let _e384 = (*px);
                let _e385 = edgeAlong;
                let _e386 = i;
                param_18 = (_e384 - (_e385 * vec2(_e386)));
                let _e390 = edgeAcross;
                param_19 = _e390;
                let _e391 = edgeMidLuma_u0028_vi2_u003b_vi2_u003b((&param_18), (&param_19));
                let _e392 = edgeHalfPair;
                edgeEndN = (_e391 - _e392);
                let _e394 = edgeEndN;
                let _e396 = edgeScaled;
                edgeDoneN = (abs(_e394) >= _e396);
                let _e398 = i;
                edgeStepsN = _e398;
            }
            let _e399 = edgeDoneP;
            if !(_e399) {
                let _e401 = (*px);
                let _e402 = edgeAlong;
                let _e403 = i;
                param_20 = (_e401 + (_e402 * vec2(_e403)));
                let _e407 = edgeAcross;
                param_21 = _e407;
                let _e408 = edgeMidLuma_u0028_vi2_u003b_vi2_u003b((&param_20), (&param_21));
                let _e409 = edgeHalfPair;
                edgeEndP = (_e408 - _e409);
                let _e411 = edgeEndP;
                let _e413 = edgeScaled;
                edgeDoneP = (abs(_e411) >= _e413);
                let _e415 = i;
                edgeStepsP = _e415;
            }
            let _e416 = edgeDoneN;
            let _e417 = edgeDoneP;
            if (_e416 && _e417) {
                break;
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e419 = i;
            i = (_e419 + 1i);
        }
    }
    let _e421 = edgeStepsN;
    let _e422 = edgeStepsP;
    edgeTowardN = (_e421 < _e422);
    let _e424 = edgeTowardN;
    let _e425 = edgeEndN;
    let _e426 = edgeEndP;
    edgeEndG = select(_e426, _e425, _e424);
    let _e428 = edgeEndG;
    let _e430 = edgeMidNegative;
    edgeGoodSpan = ((_e428 < 0f) != _e430);
    let _e432 = edgeStepsN;
    let _e433 = edgeStepsP;
    edgeSpanLen = f32((_e432 + _e433));
    let _e436 = edgeTowardN;
    let _e437 = edgeStepsN;
    let _e438 = edgeStepsP;
    edgeNear = f32(select(_e438, _e437, _e436));
    let _e441 = edgeGoodSpan;
    if _e441 {
        let _e442 = edgeNear;
        let _e443 = edgeSpanLen;
        let _e444 = edgeSpanLen;
        local_1 = (0.5f - (_e442 * inverseSqrt((_e443 * _e444))));
    } else {
        local_1 = 0f;
    }
    let _e449 = local_1;
    edgeStepBlend = _e449;
    let _e450 = edgeStepBlend;
    let _e451 = edgeSubpixel;
    edgeBlend = clamp(max(_e450, _e451), 0f, 1f);
    let _e454 = (*px);
    let _e455 = edgeAcross;
    param_22 = (_e454 + _e455);
    let _e457 = sampleCurrent_u0028_vi2_u003b((&param_22));
    edgeAcrossColor = _e457.xyz;
    let _e459 = (*centerColor);
    let _e461 = edgeBlend;
    let _e464 = edgeAcrossColor;
    let _e465 = edgeBlend;
    let _e467 = ((_e459.xyz * (1f - _e461)) + (_e464 * _e465));
    let _e469 = (*centerColor)[3u];
    return vec4<f32>(_e467.x, _e467.y, _e467.z, _e469);
}

fn movingSpeedScale_u0028_f1_u003b(pixelsPerFrame: ptr<function, f32>) -> f32 {
    var s: f32;

    let _e98 = (*pixelsPerFrame);
    s = (1f + (0.25f * _e98));
    let _e101 = s;
    let _e102 = s;
    return inverseSqrt((_e101 * _e102));
}

fn samplePreviousBlur_u0028_vf2_u003b_vf3_u003b_vf3_u003b(texel: ptr<function, vec2<f32>>, tapMin: ptr<function, vec3<f32>>, tapMax: ptr<function, vec3<f32>>) -> vec3<f32> {
    var extent: vec2<f32>;
    var invExtent: vec2<f32>;
    var sum: vec3<f32>;
    var i_1: i32;
    var o: vec2<f32>;
    var tap: vec3<f32>;

    let _e106 = pc.extent;
    extent = vec2<f32>(_e106);
    let _e108 = extent;
    let _e109 = extent;
    invExtent = inverseSqrt((_e108 * _e109));
    sum = vec3<f32>(0f, 0f, 0f);
    i_1 = 0i;
    loop {
        let _e112 = i_1;
        if (_e112 < 4i) {
            let _e114 = i_1;
            let _e118 = i_1;
            o = vec2<f32>(select(-0.5f, 0.5f, ((_e114 & 1i) != 0i)), select(-0.5f, 0.5f, ((_e118 & 2i) != 0i)));
            let _e123 = (*texel);
            let _e126 = o;
            let _e128 = invExtent;
            let _e130 = textureSampleLevel(previousColor, nearestSampler, (((_e123 + vec2(0.5f)) + _e126) * _e128), 0f);
            tap = _e130.xyz;
            let _e132 = tap;
            let _e133 = sum;
            sum = (_e133 + _e132);
            let _e135 = (*tapMin);
            let _e136 = tap;
            (*tapMin) = min(_e135, _e136);
            let _e138 = (*tapMax);
            let _e139 = tap;
            (*tapMax) = max(_e138, _e139);
            continue;
        } else {
            break;
        }
        continuing {
            let _e141 = i_1;
            i_1 = (_e141 + 1i);
        }
    }
    let _e143 = sum;
    return (_e143 * 0.25f);
}

fn mixPrecise_u0028_vf3_u003b_vf3_u003b_f1_u003b(x: ptr<function, vec3<f32>>, y: ptr<function, vec3<f32>>, a: ptr<function, f32>) -> vec3<f32> {
    var oneMinus: f32;
    var left: vec3<f32>;
    var right: vec3<f32>;
    var result: vec3<f32>;

    let _e103 = (*a);
    oneMinus = (1f - _e103);
    let _e105 = (*x);
    let _e106 = oneMinus;
    left = (_e105 * _e106);
    let _e108 = (*y);
    let _e109 = (*a);
    right = (_e108 * _e109);
    let _e111 = left;
    let _e112 = right;
    result = (_e111 + _e112);
    let _e114 = result;
    return _e114;
}

fn scalePrecise_u0028_f1_u003b_f1_u003b(weight: ptr<function, f32>, confidence: ptr<function, f32>) -> f32 {
    var scaled: f32;

    let _e99 = (*weight);
    let _e100 = (*confidence);
    scaled = (_e99 * _e100);
    let _e102 = scaled;
    return _e102;
}

fn historyWeightForCount_u0028_f1_u003b(count: ptr<function, f32>) -> f32 {
    let _e97 = (*count);
    let _e98 = (*count);
    let _e100 = (*count);
    return (_e97 * inverseSqrt(((_e98 + 1f) * (_e100 + 1f))));
}

fn rectifiedHistoryCount_u0028_f1_u003b_vf3_u003b_vf3_u003b(count_1: ptr<function, f32>, clampMove: ptr<function, vec3<f32>>, boxExtent: ptr<function, vec3<f32>>) -> f32 {
    var boxSize: f32;
    var rectified: f32;

    let _e101 = (*boxExtent);
    boxSize = max(length(_e101), 0.0001f);
    let _e104 = (*clampMove);
    let _e106 = boxSize;
    let _e107 = boxSize;
    rectified = clamp(((length(_e104) * inverseSqrt((_e106 * _e107))) - 0.5f), 0f, 1f);
    let _e113 = (*count_1);
    let _e114 = (*count_1);
    let _e116 = rectified;
    return max(1f, (_e113 - ((_e114 - 1f) * _e116)));
}

fn movingHistoryScale_u0028_f1_u003b(pixelsPerFrame_1: ptr<function, f32>) -> f32 {
    var s_1: f32;

    let _e98 = (*pixelsPerFrame_1);
    s_1 = (1f + (0.5f * _e98));
    let _e101 = s_1;
    let _e102 = s_1;
    return inverseSqrt((_e101 * _e102));
}

fn movingHistoryCount_u0028_f1_u003b(movingWeight: ptr<function, f32>) -> f32 {
    var rest: f32;

    let _e98 = (*movingWeight);
    rest = max((1f - _e98), 0.020833334f);
    let _e101 = (*movingWeight);
    let _e102 = rest;
    let _e103 = rest;
    return (_e101 * inverseSqrt((_e102 * _e103)));
}

fn accumulatedHistoryCount_u0028_f1_u003b_f1_u003b_vf2_u003b(storedCount: ptr<function, f32>, movingWeight_1: ptr<function, f32>, motionPixels: ptr<function, vec2<f32>>) -> f32 {
    var count_2: f32;
    var speed: f32;
    var moving: f32;
    var movingCount: f32;
    var param_23: f32;
    var param_24: f32;

    let _e105 = (*storedCount);
    count_2 = clamp(_e105, 1f, 48f);
    let _e107 = (*motionPixels);
    speed = length(_e107);
    let _e109 = speed;
    moving = clamp((_e109 * 8f), 0f, 1f);
    let _e112 = (*movingWeight_1);
    param_23 = _e112;
    let _e113 = movingHistoryCount_u0028_f1_u003b((&param_23));
    let _e114 = speed;
    param_24 = _e114;
    let _e115 = movingHistoryScale_u0028_f1_u003b((&param_24));
    movingCount = max(1f, (_e113 * _e115));
    let _e118 = count_2;
    let _e119 = count_2;
    let _e120 = movingCount;
    let _e122 = count_2;
    let _e124 = moving;
    return (_e118 + ((min(_e119, _e120) - _e122) * _e124));
}

fn samplePreviousColor_u0028_vf2_u003b_vf3_u003b_vf3_u003b_f1_u003b(texel_1: ptr<function, vec2<f32>>, tapMin_1: ptr<function, vec3<f32>>, tapMax_1: ptr<function, vec3<f32>>, centreCount: ptr<function, f32>) -> vec4<f32> {
    var baseFloat: vec2<f32>;
    var f: vec2<f32>;
    var d0_: vec2<f32>;
    var d1_: vec2<f32>;
    var d2_: vec2<f32>;
    var d3_: vec2<f32>;
    var w0_: vec2<f32>;
    var w1_: vec2<f32>;
    var w2_: vec2<f32>;
    var w3_: vec2<f32>;
    var w12_: vec2<f32>;
    var offset12_: vec2<f32>;
    var extent_1: vec2<f32>;
    var invExtent_1: vec2<f32>;
    var uv0_: vec2<f32>;
    var uv12_: vec2<f32>;
    var uv3_: vec2<f32>;
    var ux: array<f32, 5>;
    var uy: array<f32, 5>;
    var w: array<f32, 5>;
    var sum_1: vec4<f32>;
    var total: f32;
    var i_2: i32;
    var tap_1: vec4<f32>;

    let _e124 = (*texel_1);
    baseFloat = floor(_e124);
    let _e126 = (*texel_1);
    let _e127 = baseFloat;
    f = (_e126 - _e127);
    let _e129 = f;
    d0_ = (vec2(1f) + _e129);
    let _e132 = f;
    d1_ = _e132;
    let _e133 = f;
    d2_ = (vec2(1f) - _e133);
    let _e136 = f;
    d3_ = (vec2(2f) - _e136);
    let _e139 = d0_;
    let _e143 = d0_;
    let _e147 = d0_;
    w0_ = ((((((_e139 * -0.75f) - vec2(-3.75f)) * _e143) + vec2(-6f)) * _e147) - vec2(-3f));
    let _e151 = d1_;
    let _e155 = d1_;
    let _e157 = d1_;
    w1_ = (((((_e151 * 1.25f) - vec2(2.25f)) * _e155) * _e157) + vec2(1f));
    let _e161 = d2_;
    let _e165 = d2_;
    let _e167 = d2_;
    w2_ = (((((_e161 * 1.25f) - vec2(2.25f)) * _e165) * _e167) + vec2(1f));
    let _e171 = d3_;
    let _e175 = d3_;
    let _e179 = d3_;
    w3_ = ((((((_e171 * -0.75f) - vec2(-3.75f)) * _e175) + vec2(-6f)) * _e179) - vec2(-3f));
    let _e183 = w1_;
    let _e184 = w2_;
    w12_ = (_e183 + _e184);
    let _e186 = w2_;
    let _e187 = w12_;
    let _e188 = w12_;
    offset12_ = (_e186 * inverseSqrt((_e187 * _e188)));
    let _e193 = pc.extent;
    extent_1 = vec2<f32>(_e193);
    let _e195 = extent_1;
    let _e196 = extent_1;
    invExtent_1 = inverseSqrt((_e195 * _e196));
    let _e199 = baseFloat;
    let _e204 = invExtent_1;
    uv0_ = (((_e199 - vec2(1f)) + vec2(0.5f)) * _e204);
    let _e206 = baseFloat;
    let _e207 = offset12_;
    let _e211 = invExtent_1;
    uv12_ = (((_e206 + _e207) + vec2(0.5f)) * _e211);
    let _e213 = baseFloat;
    let _e218 = invExtent_1;
    uv3_ = (((_e213 + vec2(2f)) + vec2(0.5f)) * _e218);
    let _e221 = uv12_[0u];
    let _e223 = uv0_[0u];
    let _e225 = uv3_[0u];
    let _e227 = uv12_[0u];
    let _e229 = uv12_[0u];
    ux = array<f32, 5>(_e221, _e223, _e225, _e227, _e229);
    let _e232 = uv12_[1u];
    let _e234 = uv12_[1u];
    let _e236 = uv12_[1u];
    let _e238 = uv0_[1u];
    let _e240 = uv3_[1u];
    uy = array<f32, 5>(_e232, _e234, _e236, _e238, _e240);
    let _e243 = w12_[0u];
    let _e245 = w12_[1u];
    let _e248 = w0_[0u];
    let _e250 = w12_[1u];
    let _e253 = w3_[0u];
    let _e255 = w12_[1u];
    let _e258 = w12_[0u];
    let _e260 = w0_[1u];
    let _e263 = w12_[0u];
    let _e265 = w3_[1u];
    w = array<f32, 5>((_e243 * _e245), (_e248 * _e250), (_e253 * _e255), (_e258 * _e260), (_e263 * _e265));
    sum_1 = vec4<f32>(0f, 0f, 0f, 0f);
    total = 0f;
    i_2 = 0i;
    loop {
        let _e268 = i_2;
        if (_e268 < 5i) {
            let _e270 = i_2;
            let _e272 = ux[_e270];
            let _e273 = i_2;
            let _e275 = uy[_e273];
            let _e277 = textureSampleLevel(previousColor, nearestSampler, vec2<f32>(_e272, _e275), 0f);
            tap_1 = _e277;
            let _e278 = i_2;
            let _e280 = w[_e278];
            let _e281 = tap_1;
            let _e283 = sum_1;
            sum_1 = (_e283 + (_e281 * _e280));
            let _e285 = i_2;
            let _e287 = w[_e285];
            let _e288 = total;
            total = (_e288 + _e287);
            let _e290 = (*tapMin_1);
            let _e291 = tap_1;
            (*tapMin_1) = min(_e290, _e291.xyz);
            let _e294 = (*tapMax_1);
            let _e295 = tap_1;
            (*tapMax_1) = max(_e294, _e295.xyz);
            let _e298 = i_2;
            if (_e298 == 0i) {
                let _e301 = tap_1[3u];
                (*centreCount) = _e301;
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e302 = i_2;
            i_2 = (_e302 + 1i);
        }
    }
    let _e304 = sum_1;
    let _e305 = total;
    let _e306 = total;
    return (_e304 * inverseSqrt((_e305 * _e306)));
}

fn finite3_u0028_vf3_u003b(v_1: ptr<function, vec3<f32>>) -> bool {
    var phi_183_: bool;

    let _e97 = (*v_1);
    let _e98 = (*v_1);
    let _e100 = all((_e97 == _e98));
    phi_183_ = _e100;
    if _e100 {
        let _e101 = (*v_1);
        phi_183_ = all((abs(_e101) <= vec3<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_183_;
    return _e106;
}

fn mixFast_u0028_f1_u003b_f1_u003b_f1_u003b(x_1: ptr<function, f32>, y_1: ptr<function, f32>, a_1: ptr<function, f32>) -> f32 {
    let _e99 = (*x_1);
    let _e100 = (*a_1);
    let _e103 = (*y_1);
    let _e104 = (*a_1);
    return ((_e99 * (1f - _e100)) + (_e103 * _e104));
}

fn samplePreviousDepthLinear_u0028_vf2_u003b(texel_2: ptr<function, vec2<f32>>) -> f32 {
    var baseFloat_1: vec2<f32>;
    var base_1: vec2<i32>;
    var f_1: vec2<f32>;
    var hi: vec2<i32>;
    var d00_: f32;
    var d10_: f32;
    var d01_: f32;
    var d11_: f32;
    var top: f32;
    var param_25: f32;
    var param_26: f32;
    var param_27: f32;
    var bottom: f32;
    var param_28: f32;
    var param_29: f32;
    var param_30: f32;
    var param_31: f32;
    var param_32: f32;
    var param_33: f32;

    let _e116 = (*texel_2);
    baseFloat_1 = floor(_e116);
    let _e118 = baseFloat_1;
    base_1 = vec2<i32>(_e118);
    let _e120 = (*texel_2);
    let _e121 = baseFloat_1;
    f_1 = (_e120 - _e121);
    let _e124 = pc.extent;
    hi = (bitcast<vec2<i32>>(_e124) - vec2<i32>(1i, 1i));
    let _e127 = base_1;
    let _e128 = hi;
    let _e130 = textureLoad(previousLinearDepth, clamp(_e127, vec2<i32>(0i, 0i), _e128), 0i);
    d00_ = _e130.x;
    let _e132 = base_1;
    let _e134 = hi;
    let _e136 = textureLoad(previousLinearDepth, clamp((_e132 + vec2<i32>(1i, 0i)), vec2<i32>(0i, 0i), _e134), 0i);
    d10_ = _e136.x;
    let _e138 = base_1;
    let _e140 = hi;
    let _e142 = textureLoad(previousLinearDepth, clamp((_e138 + vec2<i32>(0i, 1i)), vec2<i32>(0i, 0i), _e140), 0i);
    d01_ = _e142.x;
    let _e144 = base_1;
    let _e146 = hi;
    let _e148 = textureLoad(previousLinearDepth, clamp((_e144 + vec2<i32>(1i, 1i)), vec2<i32>(0i, 0i), _e146), 0i);
    d11_ = _e148.x;
    let _e150 = d00_;
    param_25 = _e150;
    let _e151 = d10_;
    param_26 = _e151;
    let _e153 = f_1[0u];
    param_27 = _e153;
    let _e154 = mixFast_u0028_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27));
    top = _e154;
    let _e155 = d01_;
    param_28 = _e155;
    let _e156 = d11_;
    param_29 = _e156;
    let _e158 = f_1[0u];
    param_30 = _e158;
    let _e159 = mixFast_u0028_f1_u003b_f1_u003b_f1_u003b((&param_28), (&param_29), (&param_30));
    bottom = _e159;
    let _e160 = top;
    param_31 = _e160;
    let _e161 = bottom;
    param_32 = _e161;
    let _e163 = f_1[1u];
    param_33 = _e163;
    let _e164 = mixFast_u0028_f1_u003b_f1_u003b_f1_u003b((&param_31), (&param_32), (&param_33));
    return _e164;
}

fn linearizeDepth_u0028_f1_u003b(z_1: ptr<function, f32>) -> f32 {
    var range: f32;
    var scaled_1: f32;
    var denominator_1: f32;
    var numerator: f32;
    var result_1: f32;

    let _e103 = pc.zFar;
    let _e105 = pc.zNear;
    range = (_e103 - _e105);
    let _e107 = (*z_1);
    let _e108 = range;
    scaled_1 = (_e107 * _e108);
    let _e111 = pc.zNear;
    let _e112 = scaled_1;
    denominator_1 = (_e111 + _e112);
    let _e115 = pc.zNear;
    let _e117 = pc.zFar;
    numerator = (_e115 * _e117);
    let _e119 = numerator;
    let _e120 = denominator_1;
    result_1 = (_e119 / _e120);
    let _e122 = result_1;
    return _e122;
}

fn finite2_u0028_vf2_u003b(v_2: ptr<function, vec2<f32>>) -> bool {
    var phi_168_: bool;

    let _e97 = (*v_2);
    let _e98 = (*v_2);
    let _e100 = all((_e97 == _e98));
    phi_168_ = _e100;
    if _e100 {
        let _e101 = (*v_2);
        phi_168_ = all((abs(_e101) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_168_;
    return _e106;
}

fn finite4_u0028_vf4_u003b(v_3: ptr<function, vec4<f32>>) -> bool {
    var phi_198_: bool;

    let _e97 = (*v_3);
    let _e98 = (*v_3);
    let _e100 = all((_e97 == _e98));
    phi_198_ = _e100;
    if _e100 {
        let _e101 = (*v_3);
        phi_198_ = all((abs(_e101) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_198_;
    return _e106;
}

fn dlMotionVelocity_u0028_vi2_u003b_i1_u003b_f1_u003b(px_1: ptr<function, vec2<i32>>, tileIndex: ptr<function, i32>, centerValid: ptr<function, f32>) -> vec2<f32> {
    var centerVelocity: vec2<f32>;
    var param_34: vec2<f32>;
    var hi_1: vec2<i32>;
    var best: vec2<i32>;
    var bestDepth: f32;
    var y_2: i32;
    var x_2: i32;
    var d: f32;
    var v_4: f32;
    var dv: vec2<f32>;
    var param_35: vec2<f32>;
    var phi_1294_: bool;
    var phi_1302_: bool;

    let _e110 = (*px_1);
    let _e111 = textureLoad(motionVelocity, _e110, 0i);
    centerVelocity = _e111.xy;
    let _e114 = pc.qualityFlags;
    let _e116 = ((_e114 & 2u) == 0u);
    phi_1294_ = _e116;
    if !(_e116) {
        let _e118 = (*centerValid);
        phi_1294_ = !((_e118 > 0f));
    }
    let _e122 = phi_1294_;
    phi_1302_ = _e122;
    if !(_e122) {
        let _e124 = centerVelocity;
        param_34 = _e124;
        let _e125 = finite2_u0028_vf2_u003b((&param_34));
        phi_1302_ = !(_e125);
    }
    let _e128 = phi_1302_;
    if _e128 {
        let _e129 = centerVelocity;
        return _e129;
    }
    let _e131 = pc.extent;
    hi_1 = (bitcast<vec2<i32>>(_e131) - vec2<i32>(1i, 1i));
    let _e134 = (*px_1);
    best = _e134;
    let _e135 = (*tileIndex);
    let _e137 = tileDepth[_e135];
    bestDepth = _e137;
    y_2 = -1i;
    loop {
        let _e138 = y_2;
        if (_e138 <= 1i) {
            x_2 = -1i;
            loop {
                let _e140 = x_2;
                if (_e140 <= 1i) {
                    let _e142 = (*tileIndex);
                    let _e143 = y_2;
                    let _e146 = x_2;
                    let _e149 = tileDepth[((_e142 + (_e143 * 10i)) + _e146)];
                    d = _e149;
                    let _e150 = d;
                    let _e151 = bestDepth;
                    if (_e150 > _e151) {
                        let _e153 = d;
                        bestDepth = _e153;
                        let _e154 = (*px_1);
                        let _e155 = x_2;
                        let _e156 = y_2;
                        let _e159 = hi_1;
                        best = clamp((_e154 + vec2<i32>(_e155, _e156)), vec2<i32>(0i, 0i), _e159);
                    }
                    continue;
                } else {
                    break;
                }
                continuing {
                    let _e161 = x_2;
                    x_2 = (_e161 + 1i);
                }
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e163 = y_2;
            y_2 = (_e163 + 1i);
        }
    }
    let _e165 = best;
    let _e166 = (*px_1);
    if all((_e165 == _e166)) {
        let _e169 = centerVelocity;
        return _e169;
    }
    let _e170 = best;
    let _e171 = textureLoad(motionValidity, _e170, 0i);
    v_4 = _e171.x;
    let _e173 = v_4;
    if !((_e173 > 0f)) {
        let _e176 = centerVelocity;
        return _e176;
    }
    let _e177 = best;
    let _e178 = textureLoad(motionVelocity, _e177, 0i);
    dv = _e178.xy;
    let _e180 = dv;
    param_35 = _e180;
    let _e181 = finite2_u0028_vf2_u003b((&param_35));
    let _e182 = dv;
    let _e183 = centerVelocity;
    return select(_e183, _e182, vec2(_e181));
}

fn accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(index: ptr<function, i32>, weight_1: ptr<function, f32>, sum_2: ptr<function, vec3<f32>>, lo: ptr<function, vec3<f32>>, hi_2: ptr<function, vec3<f32>>, moments: ptr<function, vec3<f32>>, squares: ptr<function, vec3<f32>>) {
    var c_1: vec3<f32>;

    let _e104 = (*index);
    let _e106 = tileColor[_e104];
    c_1 = _e106.xyz;
    let _e108 = c_1;
    let _e109 = (*weight_1);
    let _e111 = (*sum_2);
    (*sum_2) = (_e111 + (_e108 * _e109));
    let _e113 = (*lo);
    let _e114 = c_1;
    (*lo) = min(_e113, _e114);
    let _e116 = (*hi_2);
    let _e117 = c_1;
    (*hi_2) = max(_e116, _e117);
    let _e119 = c_1;
    let _e120 = (*moments);
    (*moments) = (_e120 + _e119);
    let _e122 = c_1;
    let _e123 = c_1;
    let _e125 = (*squares);
    (*squares) = (_e125 + (_e122 * _e123));
    return;
}

fn reconstructCurrent_u0028_i1_u003b_vf3_u003b_vf3_u003b(tileIndex_1: ptr<function, i32>, boxMin: ptr<function, vec3<f32>>, boxMax: ptr<function, vec3<f32>>) -> vec4<f32> {
    var t: vec2<f32>;
    var wx: vec3<f32>;
    var wy: vec3<f32>;
    var sum_3: vec3<f32>;
    var neighborhoodMin: vec3<f32>;
    var neighborhoodMax: vec3<f32>;
    var momentSum: vec3<f32>;
    var momentSquares: vec3<f32>;
    var param_36: i32;
    var param_37: f32;
    var param_38: vec3<f32>;
    var param_39: vec3<f32>;
    var param_40: vec3<f32>;
    var param_41: vec3<f32>;
    var param_42: vec3<f32>;
    var param_43: i32;
    var param_44: f32;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: i32;
    var param_51: f32;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: i32;
    var param_58: f32;
    var param_59: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: vec3<f32>;
    var param_62: vec3<f32>;
    var param_63: vec3<f32>;
    var param_64: i32;
    var param_65: f32;
    var param_66: vec3<f32>;
    var param_67: vec3<f32>;
    var param_68: vec3<f32>;
    var param_69: vec3<f32>;
    var param_70: vec3<f32>;
    var param_71: i32;
    var param_72: f32;
    var param_73: vec3<f32>;
    var param_74: vec3<f32>;
    var param_75: vec3<f32>;
    var param_76: vec3<f32>;
    var param_77: vec3<f32>;
    var param_78: i32;
    var param_79: f32;
    var param_80: vec3<f32>;
    var param_81: vec3<f32>;
    var param_82: vec3<f32>;
    var param_83: vec3<f32>;
    var param_84: vec3<f32>;
    var param_85: i32;
    var param_86: f32;
    var param_87: vec3<f32>;
    var param_88: vec3<f32>;
    var param_89: vec3<f32>;
    var param_90: vec3<f32>;
    var param_91: vec3<f32>;
    var param_92: i32;
    var param_93: f32;
    var param_94: vec3<f32>;
    var param_95: vec3<f32>;
    var param_96: vec3<f32>;
    var param_97: vec3<f32>;
    var param_98: vec3<f32>;
    var momentMean: vec3<f32>;
    var momentSigma: vec3<f32>;

    let _e173 = pc.currentEffectiveJitterUv;
    let _e175 = pc.extent;
    t = (_e173 * vec2<f32>(_e175));
    let _e179 = t[0u];
    let _e182 = t[0u];
    let _e186 = t[0u];
    let _e188 = t[0u];
    let _e192 = t[0u];
    let _e195 = t[0u];
    wx = vec3<f32>(((0.5f * _e179) * (_e182 - 1f)), (1f - (_e186 * _e188)), ((0.5f * _e192) * (_e195 + 1f)));
    let _e200 = t[1u];
    let _e203 = t[1u];
    let _e207 = t[1u];
    let _e209 = t[1u];
    let _e213 = t[1u];
    let _e216 = t[1u];
    wy = vec3<f32>(((0.5f * _e200) * (_e203 - 1f)), (1f - (_e207 * _e209)), ((0.5f * _e213) * (_e216 + 1f)));
    sum_3 = vec3<f32>(0f, 0f, 0f);
    neighborhoodMin = vec3<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f);
    neighborhoodMax = vec3<f32>(-0x1.fffffep+127f, -0x1.fffffep+127f, -0x1.fffffep+127f);
    momentSum = vec3<f32>(0f, 0f, 0f);
    momentSquares = vec3<f32>(0f, 0f, 0f);
    let _e220 = (*tileIndex_1);
    let _e224 = wx[0u];
    let _e226 = wy[0u];
    param_36 = ((_e220 - 10i) - 1i);
    param_37 = (_e224 * _e226);
    let _e228 = sum_3;
    param_38 = _e228;
    let _e229 = neighborhoodMin;
    param_39 = _e229;
    let _e230 = neighborhoodMax;
    param_40 = _e230;
    let _e231 = momentSum;
    param_41 = _e231;
    let _e232 = momentSquares;
    param_42 = _e232;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_36), (&param_37), (&param_38), (&param_39), (&param_40), (&param_41), (&param_42));
    let _e233 = param_38;
    sum_3 = _e233;
    let _e234 = param_39;
    neighborhoodMin = _e234;
    let _e235 = param_40;
    neighborhoodMax = _e235;
    let _e236 = param_41;
    momentSum = _e236;
    let _e237 = param_42;
    momentSquares = _e237;
    let _e238 = (*tileIndex_1);
    let _e241 = wx[1u];
    let _e243 = wy[0u];
    param_43 = (_e238 - 10i);
    param_44 = (_e241 * _e243);
    let _e245 = sum_3;
    param_45 = _e245;
    let _e246 = neighborhoodMin;
    param_46 = _e246;
    let _e247 = neighborhoodMax;
    param_47 = _e247;
    let _e248 = momentSum;
    param_48 = _e248;
    let _e249 = momentSquares;
    param_49 = _e249;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_43), (&param_44), (&param_45), (&param_46), (&param_47), (&param_48), (&param_49));
    let _e250 = param_45;
    sum_3 = _e250;
    let _e251 = param_46;
    neighborhoodMin = _e251;
    let _e252 = param_47;
    neighborhoodMax = _e252;
    let _e253 = param_48;
    momentSum = _e253;
    let _e254 = param_49;
    momentSquares = _e254;
    let _e255 = (*tileIndex_1);
    let _e259 = wx[2u];
    let _e261 = wy[0u];
    param_50 = ((_e255 - 10i) + 1i);
    param_51 = (_e259 * _e261);
    let _e263 = sum_3;
    param_52 = _e263;
    let _e264 = neighborhoodMin;
    param_53 = _e264;
    let _e265 = neighborhoodMax;
    param_54 = _e265;
    let _e266 = momentSum;
    param_55 = _e266;
    let _e267 = momentSquares;
    param_56 = _e267;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56));
    let _e268 = param_52;
    sum_3 = _e268;
    let _e269 = param_53;
    neighborhoodMin = _e269;
    let _e270 = param_54;
    neighborhoodMax = _e270;
    let _e271 = param_55;
    momentSum = _e271;
    let _e272 = param_56;
    momentSquares = _e272;
    let _e273 = (*tileIndex_1);
    let _e276 = wx[0u];
    let _e278 = wy[1u];
    param_57 = (_e273 - 1i);
    param_58 = (_e276 * _e278);
    let _e280 = sum_3;
    param_59 = _e280;
    let _e281 = neighborhoodMin;
    param_60 = _e281;
    let _e282 = neighborhoodMax;
    param_61 = _e282;
    let _e283 = momentSum;
    param_62 = _e283;
    let _e284 = momentSquares;
    param_63 = _e284;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_57), (&param_58), (&param_59), (&param_60), (&param_61), (&param_62), (&param_63));
    let _e285 = param_59;
    sum_3 = _e285;
    let _e286 = param_60;
    neighborhoodMin = _e286;
    let _e287 = param_61;
    neighborhoodMax = _e287;
    let _e288 = param_62;
    momentSum = _e288;
    let _e289 = param_63;
    momentSquares = _e289;
    let _e291 = wx[1u];
    let _e293 = wy[1u];
    let _e295 = (*tileIndex_1);
    param_64 = _e295;
    param_65 = (_e291 * _e293);
    let _e296 = sum_3;
    param_66 = _e296;
    let _e297 = neighborhoodMin;
    param_67 = _e297;
    let _e298 = neighborhoodMax;
    param_68 = _e298;
    let _e299 = momentSum;
    param_69 = _e299;
    let _e300 = momentSquares;
    param_70 = _e300;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_64), (&param_65), (&param_66), (&param_67), (&param_68), (&param_69), (&param_70));
    let _e301 = param_66;
    sum_3 = _e301;
    let _e302 = param_67;
    neighborhoodMin = _e302;
    let _e303 = param_68;
    neighborhoodMax = _e303;
    let _e304 = param_69;
    momentSum = _e304;
    let _e305 = param_70;
    momentSquares = _e305;
    let _e306 = (*tileIndex_1);
    let _e309 = wx[2u];
    let _e311 = wy[1u];
    param_71 = (_e306 + 1i);
    param_72 = (_e309 * _e311);
    let _e313 = sum_3;
    param_73 = _e313;
    let _e314 = neighborhoodMin;
    param_74 = _e314;
    let _e315 = neighborhoodMax;
    param_75 = _e315;
    let _e316 = momentSum;
    param_76 = _e316;
    let _e317 = momentSquares;
    param_77 = _e317;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_71), (&param_72), (&param_73), (&param_74), (&param_75), (&param_76), (&param_77));
    let _e318 = param_73;
    sum_3 = _e318;
    let _e319 = param_74;
    neighborhoodMin = _e319;
    let _e320 = param_75;
    neighborhoodMax = _e320;
    let _e321 = param_76;
    momentSum = _e321;
    let _e322 = param_77;
    momentSquares = _e322;
    let _e323 = (*tileIndex_1);
    let _e327 = wx[0u];
    let _e329 = wy[2u];
    param_78 = ((_e323 + 10i) - 1i);
    param_79 = (_e327 * _e329);
    let _e331 = sum_3;
    param_80 = _e331;
    let _e332 = neighborhoodMin;
    param_81 = _e332;
    let _e333 = neighborhoodMax;
    param_82 = _e333;
    let _e334 = momentSum;
    param_83 = _e334;
    let _e335 = momentSquares;
    param_84 = _e335;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_78), (&param_79), (&param_80), (&param_81), (&param_82), (&param_83), (&param_84));
    let _e336 = param_80;
    sum_3 = _e336;
    let _e337 = param_81;
    neighborhoodMin = _e337;
    let _e338 = param_82;
    neighborhoodMax = _e338;
    let _e339 = param_83;
    momentSum = _e339;
    let _e340 = param_84;
    momentSquares = _e340;
    let _e341 = (*tileIndex_1);
    let _e344 = wx[1u];
    let _e346 = wy[2u];
    param_85 = (_e341 + 10i);
    param_86 = (_e344 * _e346);
    let _e348 = sum_3;
    param_87 = _e348;
    let _e349 = neighborhoodMin;
    param_88 = _e349;
    let _e350 = neighborhoodMax;
    param_89 = _e350;
    let _e351 = momentSum;
    param_90 = _e351;
    let _e352 = momentSquares;
    param_91 = _e352;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_85), (&param_86), (&param_87), (&param_88), (&param_89), (&param_90), (&param_91));
    let _e353 = param_87;
    sum_3 = _e353;
    let _e354 = param_88;
    neighborhoodMin = _e354;
    let _e355 = param_89;
    neighborhoodMax = _e355;
    let _e356 = param_90;
    momentSum = _e356;
    let _e357 = param_91;
    momentSquares = _e357;
    let _e358 = (*tileIndex_1);
    let _e362 = wx[2u];
    let _e364 = wy[2u];
    param_92 = ((_e358 + 10i) + 1i);
    param_93 = (_e362 * _e364);
    let _e366 = sum_3;
    param_94 = _e366;
    let _e367 = neighborhoodMin;
    param_95 = _e367;
    let _e368 = neighborhoodMax;
    param_96 = _e368;
    let _e369 = momentSum;
    param_97 = _e369;
    let _e370 = momentSquares;
    param_98 = _e370;
    accumulateTap_u0028_i1_u003b_f1_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_92), (&param_93), (&param_94), (&param_95), (&param_96), (&param_97), (&param_98));
    let _e371 = param_94;
    sum_3 = _e371;
    let _e372 = param_95;
    neighborhoodMin = _e372;
    let _e373 = param_96;
    neighborhoodMax = _e373;
    let _e374 = param_97;
    momentSum = _e374;
    let _e375 = param_98;
    momentSquares = _e375;
    let _e376 = neighborhoodMin;
    (*boxMin) = _e376;
    let _e377 = neighborhoodMax;
    (*boxMax) = _e377;
    let _e379 = pc.qualityFlags;
    if ((_e379 & 1u) != 0u) {
        let _e382 = momentSum;
        momentMean = (_e382 * 0.11111111f);
        let _e384 = momentSquares;
        let _e386 = momentMean;
        let _e387 = momentMean;
        momentSigma = sqrt(max(((_e384 * 0.11111111f) - (_e386 * _e387)), vec3<f32>(0f, 0f, 0f)));
        let _e392 = neighborhoodMin;
        let _e393 = momentMean;
        let _e394 = momentSigma;
        (*boxMin) = max(_e392, (_e393 - (_e394 * 1.25f)));
        let _e398 = neighborhoodMax;
        let _e399 = momentMean;
        let _e400 = momentSigma;
        (*boxMax) = min(_e398, (_e399 + (_e400 * 1.25f)));
    }
    let _e404 = sum_3;
    let _e405 = neighborhoodMin;
    let _e406 = neighborhoodMax;
    let _e407 = clamp(_e404, _e405, _e406);
    let _e408 = (*tileIndex_1);
    let _e411 = tileColor[_e408][3u];
    return vec4<f32>(_e407.x, _e407.y, _e407.z, _e411);
}

fn main_1() {
    var pixel_1: vec2<i32>;
    var tileOrigin: vec2<i32>;
    var imageHi: vec2<i32>;
    var i_3: u32;
    var q: vec2<i32>;
    var tileIndex_2: i32;
    var clipMin: vec3<f32>;
    var clipMax: vec3<f32>;
    var current: vec4<f32>;
    var param_99: i32;
    var param_100: vec3<f32>;
    var param_101: vec3<f32>;
    var result_2: vec4<f32>;
    var displayed: vec4<f32>;
    var usedHistory: bool;
    var historyCount: f32;
    var valid: f32;
    var velocity: vec2<f32>;
    var param_102: vec2<i32>;
    var param_103: i32;
    var param_104: f32;
    var motionTexel: vec2<f32>;
    var previousTexel: vec2<f32>;
    var previousCenter: vec2<f32>;
    var inside: bool;
    var param_105: vec4<f32>;
    var param_106: f32;
    var param_107: vec2<f32>;
    var param_108: vec2<f32>;
    var currentDevice: f32;
    var deviceLo: f32;
    var deviceHi: f32;
    var y_3: i32;
    var x_3: i32;
    var d_1: f32;
    var currentLinear: f32;
    var param_109: f32;
    var rangeA: f32;
    var param_110: f32;
    var rangeB: f32;
    var param_111: f32;
    var priorLinear: f32;
    var param_112: vec2<f32>;
    var depthLimit: f32;
    var param_113: f32;
    var param_114: f32;
    var param_115: f32;
    var param_116: f32;
    var boxValid: bool;
    var param_117: vec3<f32>;
    var param_118: vec3<f32>;
    var tapMin_2: vec3<f32>;
    var tapMax_2: vec3<f32>;
    var centreCount_1: f32;
    var prior: vec4<f32>;
    var param_119: vec2<f32>;
    var param_120: vec3<f32>;
    var param_121: vec3<f32>;
    var param_122: f32;
    var param_123: vec4<f32>;
    var clampedPrior: vec3<f32>;
    var confidence_1: f32;
    var center: vec2<f32>;
    var delta: vec2<f32>;
    var radius: f32;
    var mask: f32;
    var change: vec3<f32>;
    var priorCount: f32;
    var param_124: f32;
    var param_125: f32;
    var param_126: vec2<f32>;
    var param_127: f32;
    var param_128: vec3<f32>;
    var param_129: vec3<f32>;
    var baseWeight: f32;
    var param_130: f32;
    var weight_2: f32;
    var param_131: f32;
    var param_132: f32;
    var resolvedRgb: vec3<f32>;
    var param_133: vec3<f32>;
    var param_134: vec3<f32>;
    var param_135: f32;
    var detail: vec3<f32>;
    var param_136: vec2<f32>;
    var param_137: vec3<f32>;
    var param_138: vec3<f32>;
    var param_139: f32;
    var param_140: vec4<f32>;
    var param_141: vec2<i32>;
    var param_142: vec4<f32>;
    var param_143: vec4<f32>;
    var param_144: vec4<f32>;
    var param_145: f32;
    var phi_1918_: bool;
    var phi_1927_: bool;
    var phi_1936_: bool;
    var phi_1942_: bool;
    var phi_2025_: bool;
    var phi_2031_: bool;
    var phi_2037_: bool;
    var phi_2053_: bool;
    var phi_2063_: bool;
    var phi_2075_: bool;
    var phi_2098_: bool;
    var phi_2296_: bool;
    var phi_2304_: bool;
    var phi_2327_: bool;

    let _e190 = gl_GlobalInvocationID_1;
    pixel_1 = bitcast<vec2<i32>>(_e190.xy);
    let _e193 = gl_WorkGroupID_1;
    tileOrigin = ((bitcast<vec2<i32>>(_e193.xy) * vec2(8i)) - vec2<i32>(1i, 1i));
    let _e200 = pc.extent;
    imageHi = (bitcast<vec2<i32>>(_e200) - vec2<i32>(1i, 1i));
    let _e203 = gl_LocalInvocationIndex_1;
    i_3 = _e203;
    loop {
        let _e204 = i_3;
        if (_e204 < 100u) {
            let _e206 = tileOrigin;
            let _e207 = i_3;
            let _e210 = i_3;
            let _e215 = imageHi;
            q = clamp((_e206 + vec2<i32>(bitcast<i32>((_e207 % 10u)), bitcast<i32>((_e210 / 10u)))), vec2<i32>(0i, 0i), _e215);
            let _e217 = i_3;
            let _e218 = q;
            let _e219 = textureLoad(currentColor, _e218, 0i);
            tileColor[_e217] = _e219;
            let _e221 = i_3;
            let _e222 = q;
            let _e223 = textureLoad(currentDeviceDepth, _e222, 0i);
            tileDepth[_e221] = _e223.x;
            continue;
        } else {
            break;
        }
        continuing {
            let _e226 = i_3;
            i_3 = (_e226 + 64u);
        }
    }
    workgroupBarrier();
    let _e228 = pixel_1;
    let _e230 = pc.extent;
    if any((_e228 >= bitcast<vec2<i32>>(_e230))) {
        return;
    }
    let _e235 = gl_LocalInvocationID_1[1u];
    let _e240 = gl_LocalInvocationID_1[0u];
    tileIndex_2 = ((((bitcast<i32>(_e235) + 1i) * 10i) + bitcast<i32>(_e240)) + 1i);
    clipMin = vec3<f32>(0f, 0f, 0f);
    clipMax = vec3<f32>(0f, 0f, 0f);
    let _e244 = tileIndex_2;
    param_99 = _e244;
    let _e245 = reconstructCurrent_u0028_i1_u003b_vf3_u003b_vf3_u003b((&param_99), (&param_100), (&param_101));
    let _e246 = param_100;
    clipMin = _e246;
    let _e247 = param_101;
    clipMax = _e247;
    current = _e245;
    let _e248 = current;
    result_2 = _e248;
    let _e249 = current;
    displayed = _e249;
    usedHistory = false;
    historyCount = 1f;
    let _e250 = pixel_1;
    let _e251 = textureLoad(motionValidity, _e250, 0i);
    valid = _e251.x;
    let _e253 = pixel_1;
    param_102 = _e253;
    let _e254 = tileIndex_2;
    param_103 = _e254;
    let _e255 = valid;
    param_104 = _e255;
    let _e256 = dlMotionVelocity_u0028_vi2_u003b_i1_u003b_f1_u003b((&param_102), (&param_103), (&param_104));
    velocity = _e256;
    let _e257 = velocity;
    let _e259 = pc.extent;
    motionTexel = (_e257 * vec2<f32>(_e259));
    let _e262 = pixel_1;
    let _e264 = motionTexel;
    previousTexel = (vec2<f32>(_e262) - _e264);
    let _e266 = previousTexel;
    previousCenter = (_e266 + vec2(0.5f));
    let _e269 = previousCenter;
    let _e271 = all((_e269 >= vec2<f32>(0f, 0f)));
    phi_1918_ = _e271;
    if _e271 {
        let _e272 = previousCenter;
        let _e274 = pc.extent;
        phi_1918_ = all((_e272 < vec2<f32>(_e274)));
    }
    let _e279 = phi_1918_;
    inside = _e279;
    let _e280 = current;
    param_105 = _e280;
    let _e281 = finite4_u0028_vf4_u003b((&param_105));
    phi_1927_ = _e281;
    if _e281 {
        let _e282 = valid;
        param_106 = _e282;
        let _e283 = finite1_u0028_f1_u003b((&param_106));
        phi_1927_ = _e283;
    }
    let _e285 = phi_1927_;
    let _e286 = valid;
    let _e288 = (_e285 && (_e286 > 0f));
    phi_1936_ = _e288;
    if _e288 {
        let _e289 = velocity;
        param_107 = _e289;
        let _e290 = finite2_u0028_vf2_u003b((&param_107));
        phi_1936_ = _e290;
    }
    let _e292 = phi_1936_;
    phi_1942_ = _e292;
    if _e292 {
        let _e293 = previousTexel;
        param_108 = _e293;
        let _e294 = finite2_u0028_vf2_u003b((&param_108));
        phi_1942_ = _e294;
    }
    let _e296 = phi_1942_;
    let _e297 = inside;
    if (_e296 && _e297) {
        let _e299 = tileIndex_2;
        let _e301 = tileDepth[_e299];
        currentDevice = _e301;
        let _e302 = currentDevice;
        deviceLo = _e302;
        let _e303 = currentDevice;
        deviceHi = _e303;
        y_3 = -1i;
        loop {
            let _e304 = y_3;
            if (_e304 <= 1i) {
                x_3 = -1i;
                loop {
                    let _e306 = x_3;
                    if (_e306 <= 1i) {
                        let _e308 = tileIndex_2;
                        let _e309 = y_3;
                        let _e312 = x_3;
                        let _e315 = tileDepth[((_e308 + (_e309 * 10i)) + _e312)];
                        d_1 = _e315;
                        let _e316 = deviceLo;
                        let _e317 = d_1;
                        deviceLo = min(_e316, _e317);
                        let _e319 = deviceHi;
                        let _e320 = d_1;
                        deviceHi = max(_e319, _e320);
                        continue;
                    } else {
                        break;
                    }
                    continuing {
                        let _e322 = x_3;
                        x_3 = (_e322 + 1i);
                    }
                }
                continue;
            } else {
                break;
            }
            continuing {
                let _e324 = y_3;
                y_3 = (_e324 + 1i);
            }
        }
        let _e326 = currentDevice;
        param_109 = _e326;
        let _e327 = linearizeDepth_u0028_f1_u003b((&param_109));
        currentLinear = _e327;
        let _e328 = deviceLo;
        param_110 = _e328;
        let _e329 = linearizeDepth_u0028_f1_u003b((&param_110));
        rangeA = _e329;
        let _e330 = deviceHi;
        param_111 = _e330;
        let _e331 = linearizeDepth_u0028_f1_u003b((&param_111));
        rangeB = _e331;
        let _e332 = previousTexel;
        param_112 = _e332;
        let _e333 = samplePreviousDepthLinear_u0028_vf2_u003b((&param_112));
        priorLinear = _e333;
        let _e335 = pc.depthThresholdAbsolute;
        let _e337 = pc.depthThresholdRelative;
        let _e338 = currentLinear;
        let _e339 = priorLinear;
        depthLimit = max(_e335, (_e337 * max(_e338, _e339)));
        let _e343 = currentLinear;
        param_113 = _e343;
        let _e344 = finite1_u0028_f1_u003b((&param_113));
        phi_2025_ = _e344;
        if _e344 {
            let _e345 = priorLinear;
            param_114 = _e345;
            let _e346 = finite1_u0028_f1_u003b((&param_114));
            phi_2025_ = _e346;
        }
        let _e348 = phi_2025_;
        phi_2031_ = _e348;
        if _e348 {
            let _e349 = rangeA;
            param_115 = _e349;
            let _e350 = finite1_u0028_f1_u003b((&param_115));
            phi_2031_ = _e350;
        }
        let _e352 = phi_2031_;
        phi_2037_ = _e352;
        if _e352 {
            let _e353 = rangeB;
            param_116 = _e353;
            let _e354 = finite1_u0028_f1_u003b((&param_116));
            phi_2037_ = _e354;
        }
        let _e356 = phi_2037_;
        let _e357 = currentLinear;
        let _e360 = priorLinear;
        let _e362 = ((_e356 && (_e357 > 0f)) && (_e360 > 0f));
        phi_2053_ = _e362;
        if _e362 {
            let _e363 = priorLinear;
            let _e364 = rangeA;
            let _e365 = rangeB;
            let _e367 = depthLimit;
            phi_2053_ = (_e363 >= (min(_e364, _e365) - _e367));
        }
        let _e371 = phi_2053_;
        phi_2063_ = _e371;
        if _e371 {
            let _e372 = priorLinear;
            let _e373 = rangeA;
            let _e374 = rangeB;
            let _e376 = depthLimit;
            phi_2063_ = (_e372 <= (max(_e373, _e374) + _e376));
        }
        let _e380 = phi_2063_;
        if _e380 {
            let _e381 = clipMin;
            param_117 = _e381;
            let _e382 = finite3_u0028_vf3_u003b((&param_117));
            phi_2075_ = _e382;
            if _e382 {
                let _e383 = clipMax;
                param_118 = _e383;
                let _e384 = finite3_u0028_vf3_u003b((&param_118));
                phi_2075_ = _e384;
            }
            let _e386 = phi_2075_;
            boxValid = _e386;
            tapMin_2 = vec3<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f);
            tapMax_2 = vec3<f32>(-0x1.fffffep+127f, -0x1.fffffep+127f, -0x1.fffffep+127f);
            centreCount_1 = 0x1.fffffep+127f;
            let _e387 = previousTexel;
            param_119 = _e387;
            let _e388 = tapMin_2;
            param_120 = _e388;
            let _e389 = tapMax_2;
            param_121 = _e389;
            let _e390 = centreCount_1;
            param_122 = _e390;
            let _e391 = samplePreviousColor_u0028_vf2_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_119), (&param_120), (&param_121), (&param_122));
            let _e392 = param_120;
            tapMin_2 = _e392;
            let _e393 = param_121;
            tapMax_2 = _e393;
            let _e394 = param_122;
            centreCount_1 = _e394;
            prior = _e391;
            let _e395 = boxValid;
            phi_2098_ = _e395;
            if _e395 {
                let _e396 = prior;
                param_123 = _e396;
                let _e397 = finite4_u0028_vf4_u003b((&param_123));
                phi_2098_ = _e397;
            }
            let _e399 = phi_2098_;
            if _e399 {
                let _e400 = prior;
                let _e402 = clipMin;
                let _e403 = clipMax;
                clampedPrior = clamp(_e400.xyz, _e402, _e403);
                let _e405 = valid;
                confidence_1 = clamp(_e405, 0f, 1f);
                let _e408 = pc.qualityFlags;
                if ((_e408 >> bitcast<u32>(24u)) != 0u) {
                    let _e413 = pc.qualityFlags;
                    let _e419 = pc.qualityFlags;
                    center = vec2<f32>(f32(((_e413 >> bitcast<u32>(8u)) & 255u)), f32(((_e419 >> bitcast<u32>(16u)) & 255u)));
                    let _e425 = pixel_1;
                    let _e429 = center;
                    let _e431 = pc.extent;
                    delta = ((vec2<f32>(_e425) + vec2(0.5f)) - (_e429 * (vec2<f32>(_e431) / vec2(255f))));
                    let _e438 = pc.qualityFlags;
                    let _e444 = pc.extent[1u];
                    radius = (f32((_e438 >> bitcast<u32>(24u))) * (f32(_e444) / 255f));
                    let _e448 = delta;
                    let _e449 = delta;
                    let _e451 = radius;
                    let _e452 = radius;
                    mask = max((1f - (dot(_e448, _e449) / (_e451 * _e452))), 0f);
                    let _e457 = current;
                    let _e459 = prior;
                    change = abs((_e457.xyz - _e459.xyz));
                    let _e463 = mask;
                    let _e465 = change[0u];
                    let _e467 = change[1u];
                    let _e469 = change[2u];
                    let _e476 = confidence_1;
                    confidence_1 = (_e476 * (1f - (_e463 * min(1f, (4f * max(_e465, max(_e467, _e469)))))));
                }
                let _e479 = pc.historyWeight;
                let _e481 = centreCount_1;
                param_124 = _e481;
                param_125 = clamp(_e479, 0f, 1f);
                let _e482 = motionTexel;
                param_126 = _e482;
                let _e483 = accumulatedHistoryCount_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_124), (&param_125), (&param_126));
                priorCount = _e483;
                let _e484 = prior;
                let _e486 = clampedPrior;
                let _e488 = clipMax;
                let _e489 = clipMin;
                let _e491 = priorCount;
                param_127 = _e491;
                param_128 = (_e484.xyz - _e486);
                param_129 = (_e488 - _e489);
                let _e492 = rectifiedHistoryCount_u0028_f1_u003b_vf3_u003b_vf3_u003b((&param_127), (&param_128), (&param_129));
                priorCount = _e492;
                let _e493 = priorCount;
                param_130 = _e493;
                let _e494 = historyWeightForCount_u0028_f1_u003b((&param_130));
                baseWeight = _e494;
                let _e495 = baseWeight;
                param_131 = _e495;
                let _e496 = confidence_1;
                param_132 = _e496;
                let _e497 = scalePrecise_u0028_f1_u003b_f1_u003b((&param_131), (&param_132));
                weight_2 = _e497;
                let _e498 = current;
                param_133 = _e498.xyz;
                let _e500 = clampedPrior;
                param_134 = _e500;
                let _e501 = weight_2;
                param_135 = _e501;
                let _e502 = mixPrecise_u0028_vf3_u003b_vf3_u003b_f1_u003b((&param_133), (&param_134), (&param_135));
                resolvedRgb = _e502;
                let _e503 = resolvedRgb;
                let _e505 = current[3u];
                result_2 = vec4<f32>(_e503.x, _e503.y, _e503.z, _e505);
                let _e510 = result_2;
                displayed = _e510;
                let _e511 = priorCount;
                let _e512 = confidence_1;
                historyCount = min(((_e511 * _e512) + 1f), 48f);
                let _e517 = pc.qualityFlags;
                if ((_e517 & 8u) == 0u) {
                    let _e520 = prior;
                    let _e522 = previousTexel;
                    param_136 = _e522;
                    let _e523 = tapMin_2;
                    param_137 = _e523;
                    let _e524 = tapMax_2;
                    param_138 = _e524;
                    let _e525 = samplePreviousBlur_u0028_vf2_u003b_vf3_u003b_vf3_u003b((&param_136), (&param_137), (&param_138));
                    let _e526 = param_137;
                    tapMin_2 = _e526;
                    let _e527 = param_138;
                    tapMax_2 = _e527;
                    detail = (_e520.xyz - _e525);
                    let _e529 = resolvedRgb;
                    let _e530 = confidence_1;
                    let _e532 = motionTexel;
                    param_139 = length(_e532);
                    let _e534 = movingSpeedScale_u0028_f1_u003b((&param_139));
                    let _e536 = detail;
                    let _e539 = resolvedRgb;
                    let _e540 = tapMin_2;
                    let _e542 = resolvedRgb;
                    let _e543 = tapMax_2;
                    let _e545 = clamp((_e529 + (_e536 * ((1.1f * _e530) * _e534))), min(_e539, _e540), max(_e542, _e543));
                    let _e547 = current[3u];
                    displayed = vec4<f32>(_e545.x, _e545.y, _e545.z, _e547);
                }
                usedHistory = true;
            }
        }
    }
    let _e552 = usedHistory;
    let _e553 = !(_e552);
    phi_2296_ = _e553;
    if _e553 {
        let _e554 = current;
        param_140 = _e554;
        let _e555 = finite4_u0028_vf4_u003b((&param_140));
        phi_2296_ = _e555;
    }
    let _e557 = phi_2296_;
    phi_2304_ = _e557;
    if _e557 {
        let _e559 = pc.qualityFlags;
        phi_2304_ = ((_e559 & 4u) != 0u);
    }
    let _e563 = phi_2304_;
    if _e563 {
        let _e564 = pixel_1;
        param_141 = _e564;
        let _e565 = current;
        param_142 = _e565;
        let _e566 = spatialEdgeFilter_u0028_vi2_u003b_vf4_u003b((&param_141), (&param_142));
        result_2 = _e566;
    }
    let _e567 = result_2;
    param_143 = _e567;
    let _e568 = finite4_u0028_vf4_u003b((&param_143));
    if !(_e568) {
        result_2 = vec4<f32>(0f, 0f, 0f, 0f);
    }
    let _e570 = usedHistory;
    let _e571 = !(_e570);
    phi_2327_ = _e571;
    if !(_e571) {
        let _e573 = displayed;
        param_144 = _e573;
        let _e574 = finite4_u0028_vf4_u003b((&param_144));
        phi_2327_ = !(_e574);
    }
    let _e577 = phi_2327_;
    if _e577 {
        let _e578 = result_2;
        displayed = _e578;
    }
    let _e579 = pixel_1;
    let _e580 = displayed;
    textureStore(resolvedColor, _e579, _e580);
    let _e581 = pixel_1;
    let _e582 = result_2;
    let _e583 = _e582.xyz;
    let _e584 = historyCount;
    textureStore(historyOutColor, _e581, vec4<f32>(_e583.x, _e583.y, _e583.z, _e584));
    let _e589 = pixel_1;
    let _e590 = tileIndex_2;
    let _e592 = tileDepth[_e590];
    param_145 = _e592;
    let _e593 = storeLinearDepth_u0028_f1_u003b((&param_145));
    textureStore(historyOutLinearDepth, _e589, vec4(_e593));
    return;
}

@compute @workgroup_size(8, 8, 1)
fn main(@builtin(global_invocation_id) gl_GlobalInvocationID: vec3<u32>, @builtin(workgroup_id) gl_WorkGroupID: vec3<u32>, @builtin(local_invocation_index) gl_LocalInvocationIndex: u32, @builtin(local_invocation_id) gl_LocalInvocationID: vec3<u32>) {
    gl_GlobalInvocationID_1 = gl_GlobalInvocationID;
    gl_WorkGroupID_1 = gl_WorkGroupID;
    gl_LocalInvocationIndex_1 = gl_LocalInvocationIndex;
    gl_LocalInvocationID_1 = gl_LocalInvocationID;
    main_1();
}
