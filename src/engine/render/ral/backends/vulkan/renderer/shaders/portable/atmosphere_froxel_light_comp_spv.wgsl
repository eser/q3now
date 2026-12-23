struct Params {
    invViewProjection: mat4x4<f32>,
    eyeNear: vec4<f32>,
    farPad: vec4<f32>,
    gridLightCount: vec4<u32>,
    sunDirectionIntensity: vec4<f32>,
    sunColorCloudShadow: vec4<f32>,
    moonDirectionIntensity: vec4<f32>,
    moonColorLightning: vec4<f32>,
    ambientCloud: vec4<f32>,
}

struct Media {
    scatteringExtinction: array<vec4<f32>>,
}

struct TileLights {
    tileLight: array<u32>,
}

struct ForwardLight {
    positionRadius: vec4<f32>,
    colorInvRadius2_: vec4<f32>,
    endpointLinear: vec4<f32>,
}

struct Lights {
    light: array<ForwardLight>,
}

struct LitMedia {
    radianceExtinction: array<vec4<f32>>,
}

var<private> gl_GlobalInvocationID_1: vec3<u32>;
@group(0) @binding(0)
var<uniform> p: Params;
@group(0) @binding(1)
var<storage> unnamed: Media;
@group(0) @binding(2)
var<storage> unnamed_1: TileLights;
@group(0) @binding(3)
var<storage> unnamed_2: Lights;
@group(0) @binding(4)
var<storage, read_write> unnamed_3: LitMedia;

fn wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b(tag: ptr<function, f32>, axis: ptr<function, vec3<f32>>, toLight: ptr<function, vec3<f32>>, distance2_: ptr<function, f32>) -> vec2<f32> {
    var bits: u32;
    var inner: f32;
    var outer: f32;
    var fill: f32;
    var curve: u32;
    var cookie: u32;
    var bounce: f32;
    var cosine: f32;
    var cone: f32;
    var up: vec3<f32>;
    var right: vec3<f32>;
    var uv: vec2<f32>;
    var pattern: f32;
    var local: f32;
    var local_1: f32;
    var edge: f32;
    var radial: f32;
    var local_2: f32;
    var local_3: f32;

    let _e75 = (*tag);
    bits = (u32(-(_e75)) - 1u);
    let _e79 = bits;
    inner = (f32((_e79 & 63u)) / 63f);
    let _e83 = bits;
    outer = (f32(((_e83 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e89 = bits;
    fill = (f32(((_e89 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e95 = bits;
    curve = ((_e95 >> bitcast<u32>(16u)) & 3u);
    let _e99 = bits;
    cookie = ((_e99 >> bitcast<u32>(18u)) & 3u);
    let _e103 = bits;
    bounce = (f32(((_e103 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e109 = (*toLight);
    let _e111 = (*axis);
    cosine = dot(-(_e109), _e111);
    let _e113 = outer;
    let _e114 = inner;
    let _e115 = cosine;
    cone = smoothstep(_e113, _e114, _e115);
    let _e117 = cookie;
    let _e119 = cone;
    if ((_e117 != 0u) && (_e119 > 0f)) {
        let _e123 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e123) < 0.99f)));
        let _e128 = up;
        let _e129 = (*axis);
        right = normalize(cross(_e128, _e129));
        let _e132 = (*toLight);
        let _e133 = right;
        let _e135 = (*toLight);
        let _e136 = (*axis);
        let _e137 = right;
        let _e141 = cosine;
        uv = (vec2<f32>(dot(_e132, _e133), dot(_e135, cross(_e136, _e137))) / vec2(max(_e141, 0.05f)));
        let _e145 = cookie;
        if (_e145 == 1u) {
            let _e148 = uv[0u];
            let _e151 = uv[1u];
            local = min(abs(_e148), abs(_e151));
        } else {
            let _e154 = cookie;
            if (_e154 == 2u) {
                let _e156 = uv;
                let _e157 = uv;
                local_1 = abs((dot(_e156, _e157) - 0.24f));
            } else {
                let _e162 = uv[0u];
                local_1 = abs((abs(_e162) - 0.32f));
            }
            let _e166 = local_1;
            local = _e166;
        }
        let _e167 = local;
        pattern = _e167;
        let _e168 = pattern;
        let _e172 = cone;
        cone = (_e172 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e168))));
    }
    let _e174 = (*distance2_);
    edge = max((1f - _e174), 0f);
    let _e177 = curve;
    if (_e177 == 0u) {
        let _e179 = edge;
        local_2 = _e179;
    } else {
        let _e180 = curve;
        if (_e180 == 1u) {
            let _e182 = edge;
            let _e183 = edge;
            local_3 = (_e182 * _e183);
        } else {
            let _e185 = edge;
            let _e186 = edge;
            let _e188 = curve;
            let _e191 = (*distance2_);
            local_3 = ((_e185 * _e186) / (1f + (select(12f, 4f, (_e188 == 2u)) * _e191)));
        }
        let _e195 = local_3;
        local_2 = _e195;
    }
    let _e196 = local_2;
    radial = _e196;
    let _e197 = radial;
    let _e198 = fill;
    let _e199 = cone;
    let _e202 = bounce;
    let _e203 = edge;
    let _e205 = edge;
    return vec2<f32>((_e197 * mix(_e198, 1f, _e199)), ((_e202 * _e203) * _e205));
}

fn main_1() {
    var c: vec3<u32>;
    var dims: vec3<u32>;
    var index: u32;
    var medium: vec4<f32>;
    var uv_1: vec2<f32>;
    var slice: f32;
    var nearZ: f32;
    var farZ: f32;
    var distanceZ: f32;
    var worldH: vec4<f32>;
    var world: vec3<f32>;
    var illumination: vec3<f32>;
    var tile: u32;
    var base: u32;
    var count: u32;
    var i: u32;
    var lightIndex: u32;
    var l: ForwardLight;
    var delta: vec3<f32>;
    var segment: vec3<f32>;
    var lengthSquared: f32;
    var radius: f32;
    var attenuation: f32;
    var d2_: f32;
    var param: f32;
    var param_1: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: f32;

    let _e80 = gl_GlobalInvocationID_1;
    c = _e80;
    let _e82 = p.gridLightCount;
    dims = _e82.xyz;
    let _e84 = c;
    let _e85 = dims;
    if any((_e84 >= _e85)) {
        return;
    }
    let _e89 = c[2u];
    let _e91 = dims[1u];
    let _e94 = c[1u];
    let _e97 = dims[0u];
    let _e100 = c[0u];
    index = ((((_e89 * _e91) + _e94) * _e97) + _e100);
    let _e102 = index;
    let _e105 = unnamed.scatteringExtinction[_e102];
    medium = _e105;
    let _e106 = c;
    let _e111 = dims;
    uv_1 = ((vec2<f32>(_e106.xy) + vec2(0.5f)) / vec2<f32>(_e111.xy));
    let _e116 = c[2u];
    let _e120 = dims[2u];
    slice = ((f32(_e116) + 0.5f) / f32(_e120));
    let _e125 = p.eyeNear[3u];
    nearZ = max(_e125, 0.01f);
    let _e129 = p.farPad[0u];
    let _e130 = nearZ;
    farZ = max(_e129, (_e130 + 0.01f));
    let _e133 = nearZ;
    let _e134 = farZ;
    let _e135 = nearZ;
    let _e137 = slice;
    distanceZ = (_e133 * pow((_e134 / _e135), _e137));
    let _e141 = p.invViewProjection;
    let _e142 = uv_1;
    let _e145 = ((_e142 * 2f) - vec2(1f));
    let _e146 = nearZ;
    let _e147 = distanceZ;
    worldH = (_e141 * vec4<f32>(_e145.x, _e145.y, (1f - (_e146 / _e147)), 1f));
    let _e154 = worldH;
    let _e157 = worldH[3u];
    world = (_e154.xyz / vec3(max(abs(_e157), 0.000001f)));
    let _e163 = p.ambientCloud;
    illumination = _e163.xyz;
    let _e166 = p.sunColorCloudShadow;
    let _e170 = p.sunDirectionIntensity[3u];
    let _e174 = p.sunColorCloudShadow[3u];
    let _e177 = illumination;
    illumination = (_e177 + ((_e166.xyz * _e170) * (1f - _e174)));
    let _e180 = p.moonColorLightning;
    let _e184 = p.moonDirectionIntensity[3u];
    let _e186 = illumination;
    illumination = (_e186 + (_e180.xyz * _e184));
    let _e189 = p.moonColorLightning;
    let _e191 = illumination;
    illumination = (_e191 + _e189.www);
    let _e194 = c[1u];
    let _e196 = dims[0u];
    let _e199 = c[0u];
    tile = ((_e194 * _e196) + _e199);
    let _e201 = tile;
    base = (_e201 * 33u);
    let _e203 = base;
    let _e206 = unnamed_1.tileLight[_e203];
    let _e210 = p.gridLightCount[3u];
    count = min(min(_e206, 32u), _e210);
    i = 0u;
    loop {
        let _e212 = i;
        let _e213 = count;
        if (_e212 < _e213) {
            let _e215 = base;
            let _e217 = i;
            let _e221 = unnamed_1.tileLight[((_e215 + 1u) + _e217)];
            lightIndex = _e221;
            let _e222 = lightIndex;
            let _e225 = p.gridLightCount[3u];
            if (_e222 >= _e225) {
                continue;
            }
            let _e227 = lightIndex;
            let _e230 = unnamed_2.light[_e227];
            l.positionRadius = _e230.positionRadius;
            l.colorInvRadius2_ = _e230.colorInvRadius2_;
            l.endpointLinear = _e230.endpointLinear;
            let _e238 = l.positionRadius;
            let _e240 = world;
            delta = (_e238.xyz - _e240);
            let _e244 = l.endpointLinear[3u];
            if (_e244 > 0.5f) {
                let _e247 = l.endpointLinear;
                let _e250 = l.positionRadius;
                segment = (_e247.xyz - _e250.xyz);
                let _e253 = segment;
                let _e254 = segment;
                lengthSquared = dot(_e253, _e254);
                let _e256 = lengthSquared;
                if (_e256 > 0f) {
                    let _e258 = segment;
                    let _e259 = delta;
                    let _e260 = segment;
                    let _e263 = lengthSquared;
                    let _e267 = delta;
                    delta = (_e267 + (_e258 * clamp((-(dot(_e259, _e260)) / _e263), 0f, 1f)));
                }
            }
            let _e271 = l.positionRadius[3u];
            radius = max(_e271, 0.001f);
            let _e273 = delta;
            let _e275 = radius;
            attenuation = max((1f - (length(_e273) / _e275)), 0f);
            let _e279 = attenuation;
            let _e280 = attenuation;
            attenuation = (_e280 * _e279);
            let _e284 = l.endpointLinear[3u];
            if (_e284 < 0f) {
                let _e286 = delta;
                let _e287 = delta;
                d2_ = max(dot(_e286, _e287), 0.00000001f);
                let _e290 = delta;
                let _e291 = d2_;
                let _e294 = d2_;
                let _e297 = l.colorInvRadius2_[3u];
                let _e301 = l.endpointLinear[3u];
                param = _e301;
                let _e303 = l.endpointLinear;
                param_1 = _e303.xyz;
                param_2 = (_e290 * inverseSqrt(_e291));
                param_3 = (_e294 * _e297);
                let _e305 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
                attenuation = _e305.x;
                let _e309 = l.endpointLinear[3u];
                let _e317 = attenuation;
                attenuation = (_e317 * (f32(((u32(-(_e309)) - 1u) >> bitcast<u32>(22u))) * 0.5f));
            }
            let _e320 = l.colorInvRadius2_;
            let _e322 = attenuation;
            let _e324 = illumination;
            illumination = (_e324 + (_e320.xyz * _e322));
            continue;
        } else {
            break;
        }
        continuing {
            let _e326 = i;
            i = (_e326 + bitcast<u32>(1i));
        }
    }
    let _e329 = index;
    let _e330 = medium;
    let _e332 = illumination;
    let _e333 = (_e330.xyz * _e332);
    let _e335 = medium[3u];
    unnamed_3.radianceExtinction[_e329] = vec4<f32>(_e333.x, _e333.y, _e333.z, _e335);
    return;
}

@compute @workgroup_size(4, 4, 4)
fn main(@builtin(global_invocation_id) gl_GlobalInvocationID: vec3<u32>) {
    gl_GlobalInvocationID_1 = gl_GlobalInvocationID;
    main_1();
}
