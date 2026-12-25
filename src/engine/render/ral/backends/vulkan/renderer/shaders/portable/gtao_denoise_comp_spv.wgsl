struct DenoisePush {
    viewportSize: vec2<f32>,
    zNear: f32,
    zFar: f32,
}

@group(0) @binding(4)
var<uniform> pc: DenoisePush;
@group(0) @binding(1)
var depthTex: texture_2d<f32>;
@group(0) @binding(2)
var depthSampler: sampler;
var<private> gl_WorkGroupID_1: vec3<u32>;
var<workgroup> tile: array<vec2<f32>, 60>;
var<private> gl_LocalInvocationIndex_1: u32;
@group(0) @binding(0)
var aoIn: texture_storage_2d<rg16float,read>;
var<private> gl_GlobalInvocationID_1: vec3<u32>;
@group(0) @binding(3)
var aoOut: texture_storage_2d<rg16float,write>;

fn readAt_u0028_vi2_u003b(q: ptr<function, vec2<i32>>) -> vec4<f32> {
    var local: vec2<i32>;

    let _e42 = (*q);
    let _e43 = gl_WorkGroupID_1;
    local = ((_e42 - (bitcast<vec2<i32>>(_e43.xy) * vec2<i32>(8i, 4i))) + vec2(1i));
    let _e51 = local[1u];
    let _e54 = local[0u];
    let _e57 = tile[((_e51 * 10i) + _e54)];
    return vec4<f32>(_e57.x, _e57.y, 0f, 1f);
}

fn resolveAO_u0028_vi2_u003b_f1_u003b(pix: ptr<function, vec2<i32>>, centerLin: ptr<function, f32>) -> f32 {
    var sum: f32;
    var wsum: f32;
    var first: vec2<i32>;
    var invRange: f32;
    var beginTap: vec2<i32>;
    var y: i32;
    var x: i32;
    var q_1: vec2<i32>;
    var value: vec2<f32>;
    var param: vec2<i32>;
    var wx: f32;
    var wy: f32;
    var dz: f32;
    var w: f32;
    var cutoff: f32;
    var local_1: f32;
    var phi_190_: bool;
    var phi_202_: bool;
    var phi_233_: bool;

    let _e58 = (*centerLin);
    if (_e58 >= 65000f) {
        return 1f;
    }
    sum = 0f;
    wsum = 0f;
    let _e60 = (*pix);
    first = ((_e60 & vec2<i32>(1i, 1i)) - vec2<i32>(1i, 1i));
    let _e63 = (*centerLin);
    invRange = (1f / max((_e63 * 0.05f), 0.001f));
    beginTap = vec2<i32>(-1i, -1i);
    let _e68 = beginTap[1u];
    y = _e68;
    loop {
        let _e69 = y;
        if (_e69 <= 1i) {
            let _e72 = beginTap[0u];
            x = _e72;
            loop {
                let _e73 = x;
                if (_e73 <= 1i) {
                    let _e75 = (*pix);
                    let _e78 = x;
                    let _e79 = y;
                    q_1 = ((_e75 / vec2(2i)) + vec2<i32>(_e78, _e79));
                    let _e82 = q_1;
                    param = _e82;
                    let _e83 = readAt_u0028_vi2_u003b((&param));
                    value = _e83.xy;
                    let _e85 = x;
                    let _e86 = (_e85 == 0i);
                    phi_190_ = _e86;
                    if !(_e86) {
                        let _e89 = first[0u];
                        phi_190_ = (_e89 == 0i);
                    }
                    let _e92 = phi_190_;
                    wx = select(0.48675224f, 1f, _e92);
                    let _e94 = y;
                    let _e95 = (_e94 == 0i);
                    phi_202_ = _e95;
                    if !(_e95) {
                        let _e98 = first[1u];
                        phi_202_ = (_e98 == 0i);
                    }
                    let _e101 = phi_202_;
                    wy = select(0.48675224f, 1f, _e101);
                    let _e104 = value[1u];
                    let _e105 = (*centerLin);
                    let _e107 = invRange;
                    dz = ((_e104 - _e105) * _e107);
                    let _e109 = wx;
                    let _e110 = wy;
                    let _e112 = dz;
                    let _e114 = dz;
                    w = ((_e109 * _e110) * exp2(((-1.442695f * _e112) * _e114)));
                    let _e118 = x;
                    let _e120 = first[0u];
                    let _e121 = (_e118 < _e120);
                    phi_233_ = _e121;
                    if !(_e121) {
                        let _e123 = y;
                        let _e125 = first[1u];
                        phi_233_ = (_e123 < _e125);
                    }
                    let _e128 = phi_233_;
                    let _e129 = w;
                    w = select(_e129, 0f, _e128);
                    let _e132 = value[0u];
                    let _e133 = w;
                    let _e135 = sum;
                    sum = (_e135 + (_e132 * _e133));
                    let _e137 = w;
                    let _e138 = wsum;
                    wsum = (_e138 + _e137);
                    continue;
                } else {
                    break;
                }
                continuing {
                    let _e140 = x;
                    x = (_e140 + 1i);
                }
            }
            continue;
        } else {
            break;
        }
        continuing {
            let _e142 = y;
            y = (_e142 + 1i);
        }
    }
    let _e145 = first[0u];
    let _e150 = first[1u];
    cutoff = ((0.00001f * select(1f, 1.1972173f, (_e145 == 0i))) * select(1f, 1.1972173f, (_e150 == 0i)));
    let _e154 = wsum;
    let _e155 = cutoff;
    if (_e154 > _e155) {
        let _e157 = sum;
        let _e158 = wsum;
        local_1 = (_e157 / _e158);
    } else {
        local_1 = 1f;
    }
    let _e160 = local_1;
    return _e160;
}

fn linearizeDepth_u0028_f1_u003b(z: ptr<function, f32>) -> f32 {
    let _e42 = pc.zNear;
    let _e44 = pc.zFar;
    let _e47 = pc.zNear;
    let _e48 = (*z);
    let _e50 = pc.zFar;
    let _e52 = pc.zNear;
    return ((_e42 * _e44) / (_e47 + (_e48 * (_e50 - _e52))));
}

fn linearAt_u0028_vi2_u003b(p: ptr<function, vec2<i32>>) -> f32 {
    var uv: vec2<f32>;
    var param_1: f32;

    let _e43 = (*p);
    let _e48 = pc.viewportSize;
    uv = ((vec2<f32>(_e43) + vec2(0.5f)) / _e48);
    let _e50 = uv;
    let _e51 = textureSampleLevel(depthTex, depthSampler, _e50, 0f);
    param_1 = _e51.x;
    let _e53 = linearizeDepth_u0028_f1_u003b((&param_1));
    return _e53;
}

fn main_1() {
    var i: u32;
    var q_2: vec2<i32>;
    var pix_1: vec2<i32>;
    var z_1: f32;
    var param_2: vec2<i32>;
    var param_3: vec2<i32>;
    var param_4: f32;

    let _e47 = gl_LocalInvocationIndex_1;
    i = _e47;
    let _e48 = i;
    if (_e48 < 60u) {
        let _e50 = gl_WorkGroupID_1;
        let _e54 = i;
        let _e57 = i;
        q_2 = (((bitcast<vec2<i32>>(_e50.xy) * vec2<i32>(8i, 4i)) + vec2<i32>(bitcast<i32>((_e54 % 10u)), bitcast<i32>((_e57 / 10u)))) - vec2(1i));
        let _e64 = i;
        let _e65 = q_2;
        let _e66 = textureDimensions(aoIn);
        let _e71 = textureLoad(aoIn, clamp(_e65, vec2<i32>(0i, 0i), (vec2<i32>(_e66) - vec2(1i))));
        tile[_e64] = _e71.xy;
    }
    workgroupBarrier();
    let _e74 = gl_GlobalInvocationID_1;
    pix_1 = bitcast<vec2<i32>>(_e74.xy);
    let _e77 = pix_1;
    let _e78 = textureDimensions(aoOut);
    if any((_e77 >= vec2<i32>(_e78))) {
        return;
    }
    let _e82 = pix_1;
    param_2 = _e82;
    let _e83 = linearAt_u0028_vi2_u003b((&param_2));
    z_1 = min(_e83, 65000f);
    let _e85 = pix_1;
    let _e86 = pix_1;
    param_3 = _e86;
    let _e87 = z_1;
    param_4 = _e87;
    let _e88 = resolveAO_u0028_vi2_u003b_f1_u003b((&param_3), (&param_4));
    let _e89 = z_1;
    textureStore(aoOut, _e85, vec4<f32>(_e88, _e89, 0f, 1f));
    return;
}

@compute @workgroup_size(16, 8, 1)
fn main(@builtin(workgroup_id) gl_WorkGroupID: vec3<u32>, @builtin(local_invocation_index) gl_LocalInvocationIndex: u32, @builtin(global_invocation_id) gl_GlobalInvocationID: vec3<u32>) {
    gl_WorkGroupID_1 = gl_WorkGroupID;
    gl_LocalInvocationIndex_1 = gl_LocalInvocationIndex;
    gl_GlobalInvocationID_1 = gl_GlobalInvocationID;
    main_1();
}
