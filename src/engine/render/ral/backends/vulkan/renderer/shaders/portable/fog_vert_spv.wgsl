struct gl_PerVertex {
    @builtin(position) gl_Position: vec4<f32>,
}

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    fogDistanceVector: vec4<f32>,
    fogDepthVector: vec4<f32>,
    fogEyeT: vec4<f32>,
    fogColor: vec4<f32>,
    _pad_to_mvp: array<vec4<f32>, 22>,
    mvp: mat4x4<f32>,
}

struct VertexOutput {
    @builtin(position) gl_Position: vec4<f32>,
    @location(4) member: vec3<f32>,
}

var<private> unnamed: gl_PerVertex = gl_PerVertex(vec4<f32>(0f, 0f, 0f, 1f));
@group(0) @binding(0)
var<uniform> unnamed_1: UBO;
var<private> in_position_1: vec3<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var s: f32;
    var t: f32;
    var local: vec3<f32>;

    let _e22 = unnamed_1.mvp;
    let _e23 = in_position_1;
    unnamed.gl_Position = (_e22 * vec4<f32>(_e23.x, _e23.y, _e23.z, 1f));
    let _e30 = in_position_1;
    let _e32 = unnamed_1.fogDistanceVector;
    let _e37 = unnamed_1.fogDistanceVector[3u];
    s = (dot(_e30, _e32.xyz) + _e37);
    let _e39 = in_position_1;
    let _e41 = unnamed_1.fogDepthVector;
    let _e46 = unnamed_1.fogDepthVector[3u];
    t = (dot(_e39, _e41.xyz) + _e46);
    let _e50 = unnamed_1.fogEyeT[1u];
    if (_e50 == 1f) {
        let _e52 = t;
        if (_e52 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e54 = t;
        if (_e54 < 1f) {
            t = 0.03125f;
        } else {
            let _e56 = t;
            let _e58 = t;
            let _e61 = unnamed_1.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e56) / (_e58 - _e61)));
        }
    }
    let _e67 = unnamed_1.fogEyeT[3u];
    if (_e67 > 0f) {
        let _e69 = in_position_1;
        local = _e69;
    } else {
        let _e70 = s;
        let _e71 = t;
        local = vec3<f32>(_e70, _e71, 0f);
    }
    let _e73 = local;
    fog_tex_coord = _e73;
    return;
}

@vertex
fn main(@location(0) in_position: vec3<f32>) -> VertexOutput {
    in_position_1 = in_position;
    main_1();
    let _e6 = unnamed.gl_Position.y;
    unnamed.gl_Position.y = -(_e6);
    let _e8 = unnamed.gl_Position;
    let _e9 = fog_tex_coord;
    return VertexOutput(_e8, _e9);
}
