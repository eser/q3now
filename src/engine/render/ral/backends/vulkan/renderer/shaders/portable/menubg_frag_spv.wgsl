struct MenuBgBlock {
    time: f32,
    mouseX: f32,
    mouseY: f32,
    transition: f32,
    resX: f32,
    resY: f32,
    pad0_: f32,
    pad1_: f32,
}

@group(2) @binding(0)
var<uniform> u: MenuBgBlock;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn hash11_u0028_f1_u003b(n: ptr<function, f32>) -> f32 {
    let _e92 = (*n);
    return fract((sin(_e92) * 43758.547f));
}

fn segDist_u0028_vf2_u003b_vf2_u003b_vf2_u003b(p: ptr<function, vec2<f32>>, a: ptr<function, vec2<f32>>, b: ptr<function, vec2<f32>>) -> f32 {
    var pa: vec2<f32>;
    var ba: vec2<f32>;
    var t: f32;

    let _e97 = (*p);
    let _e98 = (*a);
    pa = (_e97 - _e98);
    let _e100 = (*b);
    let _e101 = (*a);
    ba = (_e100 - _e101);
    let _e103 = pa;
    let _e104 = ba;
    let _e106 = ba;
    let _e107 = ba;
    t = clamp((dot(_e103, _e104) / max(dot(_e106, _e107), 0.000001f)), 0f, 1f);
    let _e112 = pa;
    let _e113 = ba;
    let _e114 = t;
    return length((_e112 - (_e113 * _e114)));
}

fn sdTriangle_u0028_vf2_u003b_f1_u003b(p_1: ptr<function, vec2<f32>>, r: ptr<function, f32>) -> f32 {
    let _e94 = (*p_1)[0u];
    let _e96 = (*r);
    (*p_1)[0u] = (abs(_e94) - _e96);
    let _e100 = (*p_1)[1u];
    let _e101 = (*r);
    (*p_1)[1u] = (_e100 + (_e101 / 1.7320508f));
    let _e106 = (*p_1)[0u];
    let _e108 = (*p_1)[1u];
    if ((_e106 + (1.7320508f * _e108)) > 0f) {
        let _e113 = (*p_1)[0u];
        let _e115 = (*p_1)[1u];
        let _e119 = (*p_1)[0u];
        let _e122 = (*p_1)[1u];
        (*p_1) = (vec2<f32>((_e113 - (1.7320508f * _e115)), ((-1.7320508f * _e119) - _e122)) / vec2(2f));
    }
    let _e128 = (*p_1)[0u];
    let _e129 = (*r);
    let _e133 = (*p_1)[0u];
    (*p_1)[0u] = (_e133 - clamp(_e128, (-2f * _e129), 0f));
    let _e136 = (*p_1);
    let _e140 = (*p_1)[1u];
    return (-(length(_e136)) * sign(_e140));
}

fn hash22_u0028_vf2_u003b(p_2: ptr<function, vec2<f32>>) -> vec2<f32> {
    let _e92 = (*p_2);
    let _e94 = (*p_2);
    (*p_2) = vec2<f32>(dot(_e92, vec2<f32>(127.1f, 311.7f)), dot(_e94, vec2<f32>(269.5f, 183.3f)));
    let _e97 = (*p_2);
    return fract((sin(_e97) * 43758.547f));
}

fn cellPoint_u0028_vf2_u003b(cell: ptr<function, vec2<f32>>) -> vec2<f32> {
    var h: vec2<f32>;
    var param: vec2<f32>;
    var sp: f32;
    var ph: vec2<f32>;

    let _e96 = (*cell);
    param = _e96;
    let _e97 = hash22_u0028_vf2_u003b((&param));
    h = _e97;
    let _e99 = h[0u];
    sp = (0.2f + (0.35f * _e99));
    let _e102 = h;
    ph = (_e102 * 6.2831855f);
    let _e105 = u.time;
    let _e106 = sp;
    let _e109 = ph[0u];
    let _e115 = u.time;
    let _e116 = sp;
    let _e120 = ph[1u];
    return vec2<f32>((0.5f + (0.34f * sin(((_e105 * _e106) + _e109)))), (0.5f + (0.34f * cos((((_e115 * _e116) * 0.87f) + _e120)))));
}

fn srgbToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e92 = (*c);
    let _e94 = (*c);
    let _e99 = (*c);
    return mix((_e92 * 0.07739938f), pow(((_e94 + vec3(0.055f)) * 0.9478673f), vec3<f32>(2.4f, 2.4f, 2.4f)), step(vec3<f32>(0.04045f, 0.04045f, 0.04045f), _e99));
}

fn main_1() {
    var SKY_TOP: vec3<f32>;
    var param_1: vec3<f32>;
    var SKY_LOW: vec3<f32>;
    var param_2: vec3<f32>;
    var FLOOR_COL: vec3<f32>;
    var param_3: vec3<f32>;
    var EMBER: vec3<f32>;
    var param_4: vec3<f32>;
    var STAR_COL: vec3<f32>;
    var param_5: vec3<f32>;
    var res: vec2<f32>;
    var aspect: f32;
    var uv: vec2<f32>;
    var asp: vec2<f32>;
    var par: vec2<f32>;
    var skyY: f32;
    var g: f32;
    var col: vec3<f32>;
    var floorMix: f32;
    var guv: vec2<f32>;
    var gp: vec2<f32>;
    var glow: f32;
    var suv: vec2<f32>;
    var aa: f32;
    var cell_1: vec2<f32>;
    var center: vec2<f32>;
    var param_6: vec2<f32>;
    var f: vec2<f32>;
    var lineAcc: f32;
    var dotAcc: f32;
    var oy: i32;
    var ox: i32;
    var nCell: vec2<f32>;
    var pN: vec2<f32>;
    var param_7: vec2<f32>;
    var d: vec2<f32>;
    var dist: f32;
    var hh: vec2<f32>;
    var param_8: vec2<f32>;
    var ptype: f32;
    var palpha: f32;
    var r_1: f32;
    var td: f32;
    var param_9: vec2<f32>;
    var param_10: f32;
    var bar: f32;
    var sep: f32;
    var fade: f32;
    var ld: f32;
    var param_11: vec2<f32>;
    var param_12: vec2<f32>;
    var param_13: vec2<f32>;
    var line: f32;
    var vp: vec2<f32>;
    var vig: f32;
    var dnoise: f32;
    var param_14: f32;
    var phi_265_: bool;

    param_1 = vec3<f32>(0.102f, 0.102f, 0.141f);
    let _e148 = srgbToLinear_u0028_vf3_u003b((&param_1));
    SKY_TOP = _e148;
    param_2 = vec3<f32>(0.071f, 0.071f, 0.094f);
    let _e149 = srgbToLinear_u0028_vf3_u003b((&param_2));
    SKY_LOW = _e149;
    param_3 = vec3<f32>(0.047f, 0.047f, 0.063f);
    let _e150 = srgbToLinear_u0028_vf3_u003b((&param_3));
    FLOOR_COL = _e150;
    param_4 = vec3<f32>(0.784f, 0.251f, 0.188f);
    let _e151 = srgbToLinear_u0028_vf3_u003b((&param_4));
    EMBER = _e151;
    param_5 = vec3<f32>(0.784f, 0.251f, 0.188f);
    let _e152 = srgbToLinear_u0028_vf3_u003b((&param_5));
    STAR_COL = _e152;
    let _e154 = u.resX;
    let _e156 = u.resY;
    res = vec2<f32>(_e154, _e156);
    let _e159 = res[0u];
    let _e160 = (_e159 < 1f);
    phi_265_ = _e160;
    if !(_e160) {
        let _e163 = res[1u];
        phi_265_ = (_e163 < 1f);
    }
    let _e166 = phi_265_;
    if _e166 {
        res = vec2<f32>(1280f, 720f);
    }
    let _e168 = res[0u];
    let _e170 = res[1u];
    aspect = (_e168 / _e170);
    let _e172 = frag_tex_coord_1;
    uv = _e172;
    let _e173 = aspect;
    asp = vec2<f32>(_e173, 1f);
    let _e176 = u.mouseX;
    let _e179 = u.transition;
    let _e183 = u.mouseY;
    par = vec2<f32>(((_e176 * 0.02f) + (_e179 * 0.03f)), (_e183 * 0.014f));
    let _e187 = uv[1u];
    let _e189 = par[1u];
    skyY = (_e187 + (_e189 * 0.1f));
    let _e192 = skyY;
    g = smoothstep(0f, 0.62f, _e192);
    let _e194 = SKY_TOP;
    let _e195 = SKY_LOW;
    let _e196 = g;
    col = mix(_e194, _e195, vec3(_e196));
    let _e199 = skyY;
    floorMix = smoothstep(0.6f, 1f, _e199);
    let _e201 = col;
    let _e202 = FLOOR_COL;
    let _e203 = floorMix;
    col = mix(_e201, _e202, vec3(_e203));
    let _e206 = uv;
    let _e207 = par;
    guv = (_e206 + (_e207 * 0.42f));
    let _e210 = guv;
    let _e212 = asp;
    gp = ((_e210 - vec2<f32>(0.5f, 0.66f)) * _e212);
    let _e214 = gp;
    let _e215 = gp;
    glow = exp((-(dot(_e214, _e215)) * 6.5f));
    let _e220 = guv;
    let _e222 = asp;
    let _e224 = guv;
    let _e226 = asp;
    let _e233 = glow;
    glow = (_e233 + (0.35f * exp((-(dot(((_e220 - vec2<f32>(0.5f, 0.3f)) * _e222), ((_e224 - vec2<f32>(0.5f, 0.3f)) * _e226))) * 9f))));
    let _e236 = u.time;
    let _e241 = glow;
    glow = (_e241 * (0.85f + (0.15f * sin((_e236 * 0.6f)))));
    let _e243 = EMBER;
    let _e244 = glow;
    let _e247 = col;
    col = (_e247 + ((_e243 * _e244) * 0.014f));
    let _e249 = uv;
    let _e250 = par;
    let _e253 = asp;
    suv = (((_e249 + (_e250 * 1f)) * _e253) * 7f);
    let _e257 = res[1u];
    aa = (7f / _e257);
    let _e259 = suv;
    cell_1 = floor(_e259);
    let _e261 = cell_1;
    param_6 = _e261;
    let _e262 = cellPoint_u0028_vf2_u003b((&param_6));
    center = _e262;
    let _e263 = suv;
    f = fract(_e263);
    lineAcc = 0f;
    dotAcc = 0f;
    oy = -1i;
    loop {
        let _e265 = oy;
        if (_e265 <= 1i) {
            ox = -1i;
            loop {
                let _e267 = ox;
                if (_e267 <= 1i) {
                    let _e269 = cell_1;
                    let _e270 = ox;
                    let _e272 = oy;
                    nCell = (_e269 + vec2<f32>(f32(_e270), f32(_e272)));
                    let _e276 = ox;
                    let _e278 = oy;
                    let _e281 = nCell;
                    param_7 = _e281;
                    let _e282 = cellPoint_u0028_vf2_u003b((&param_7));
                    pN = (vec2<f32>(f32(_e276), f32(_e278)) + _e282);
                    let _e284 = pN;
                    let _e285 = f;
                    d = (_e284 - _e285);
                    let _e287 = d;
                    dist = length(_e287);
                    let _e289 = nCell;
                    param_8 = (_e289 + vec2(3.17f));
                    let _e292 = hash22_u0028_vf2_u003b((&param_8));
                    hh = _e292;
                    let _e294 = hh[0u];
                    ptype = floor((_e294 * 3f));
                    let _e298 = hh[1u];
                    palpha = (0.35f + (0.45f * _e298));
                    let _e301 = ptype;
                    if (_e301 < 0.5f) {
                        r_1 = 0.045f;
                        let _e303 = palpha;
                        let _e304 = r_1;
                        let _e305 = aa;
                        let _e307 = r_1;
                        let _e308 = aa;
                        let _e310 = dist;
                        let _e314 = dotAcc;
                        dotAcc = (_e314 + (_e303 * (1f - smoothstep((_e304 - _e305), (_e307 + _e308), _e310))));
                    } else {
                        let _e316 = ptype;
                        if (_e316 < 1.5f) {
                            let _e318 = d;
                            param_9 = _e318;
                            param_10 = 0.075f;
                            let _e319 = sdTriangle_u0028_vf2_u003b_f1_u003b((&param_9), (&param_10));
                            td = (abs(_e319) - 0.006f);
                            let _e322 = palpha;
                            let _e323 = aa;
                            let _e325 = aa;
                            let _e326 = td;
                            let _e330 = dotAcc;
                            dotAcc = (_e330 + (_e322 * (1f - smoothstep(-(_e323), _e325, _e326))));
                        } else {
                            let _e333 = d[0u];
                            let _e337 = d[1u];
                            let _e342 = d[1u];
                            let _e346 = d[0u];
                            bar = min(max((abs(_e333) - 0.01f), (abs(_e337) - 0.06f)), max((abs(_e342) - 0.01f), (abs(_e346) - 0.06f)));
                            let _e351 = palpha;
                            let _e352 = aa;
                            let _e354 = aa;
                            let _e355 = bar;
                            let _e359 = dotAcc;
                            dotAcc = (_e359 + (_e351 * (1f - smoothstep(-(_e352), _e354, _e355))));
                        }
                    }
                    let _e361 = ox;
                    let _e363 = oy;
                    if !(((_e361 == 0i) && (_e363 == 0i))) {
                        let _e367 = pN;
                        let _e368 = center;
                        sep = length((_e367 - _e368));
                        let _e371 = sep;
                        fade = (1f - smoothstep(0.55f, 1.15f, _e371));
                        let _e374 = fade;
                        if (_e374 > 0.001f) {
                            let _e376 = f;
                            param_11 = _e376;
                            let _e377 = center;
                            param_12 = _e377;
                            let _e378 = pN;
                            param_13 = _e378;
                            let _e379 = segDist_u0028_vf2_u003b_vf2_u003b_vf2_u003b((&param_11), (&param_12), (&param_13));
                            ld = _e379;
                            let _e380 = aa;
                            let _e382 = ld;
                            line = (1f - smoothstep(0f, (0.006f + _e380), _e382));
                            let _e385 = line;
                            let _e386 = fade;
                            let _e389 = lineAcc;
                            lineAcc = (_e389 + ((_e385 * _e386) * 0.5f));
                        }
                    }
                    continue;
                } else {
                    break;
                }
                continuing {
                    let _e391 = ox;
                    ox = (_e391 + 1i);
                }
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e393 = oy;
            oy = (_e393 + 1i);
        }
    }
    let _e395 = STAR_COL;
    let _e396 = lineAcc;
    let _e400 = col;
    col = (_e400 + ((_e395 * clamp(_e396, 0f, 1f)) * 0.22f));
    let _e402 = STAR_COL;
    let _e403 = dotAcc;
    let _e407 = col;
    col = (_e407 + ((_e402 * clamp(_e403, 0f, 1f)) * 0.55f));
    let _e409 = uv;
    let _e412 = asp;
    vp = ((_e409 - vec2(0.5f)) * _e412);
    let _e414 = vp;
    vig = smoothstep(1.05f, 0.35f, length(_e414));
    let _e417 = vig;
    let _e419 = col;
    col = (_e419 * mix(0.55f, 1f, _e417));
    let _e421 = gl_FragCoord_1;
    param_14 = dot(_e421.xy, vec2<f32>(12.9898f, 78.233f));
    let _e424 = hash11_u0028_f1_u003b((&param_14));
    dnoise = _e424;
    let _e425 = dnoise;
    let _e428 = col;
    col = (_e428 + vec3(((_e425 - 0.5f) * 0.003921569f)));
    let _e431 = col;
    let _e432 = max(_e431, vec3<f32>(0f, 0f, 0f));
    out_color = vec4<f32>(_e432.x, _e432.y, _e432.z, 1f);
    return;
}

@fragment
fn main(@location(0) frag_tex_coord: vec2<f32>, @builtin(position) gl_FragCoord: vec4<f32>) -> @location(0) vec4<f32> {
    frag_tex_coord_1 = frag_tex_coord;
    gl_FragCoord_1 = gl_FragCoord;
    main_1();
    let _e5 = out_color;
    return _e5;
}
