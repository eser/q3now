struct EntityMatrices {
    entMat: array<mat4x4<f32>>,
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

struct gl_PerVertex {
    @builtin(position) gl_Position: vec4<f32>,
}

struct VertexOutput {
    @builtin(position) gl_Position: vec4<f32>,
    @location(1) member: vec2<f32>,
    @location(4) member_1: vec3<f32>,
}

@id(16) override ENTITY_SSBO: i32 = 0i;
override override_type_5_: bool = (ENTITY_SSBO != 0i);

@group(3) @binding(0)
var<storage> unnamed: EntityMatrices;
var<private> gl_InstanceIndex_1: i32;
@group(0) @binding(0)
var<uniform> ubo: UBO;
var<private> unnamed_1: gl_PerVertex = gl_PerVertex(vec4<f32>(0f, 0f, 0f, 1f));
var<private> in_position_1: vec3<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> in_tex_coord0_1: vec2<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var mvp: mat4x4<f32>;
    var local: mat4x4<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    if override_type_5_ {
        let _e30 = gl_InstanceIndex_1;
        let _e34 = unnamed.entMat[(_e30 * 2i)];
        local = _e34;
    } else {
        let _e36 = ubo.mvp;
        local = _e36;
    }
    let _e37 = local;
    mvp = _e37;
    let _e38 = mvp;
    let _e39 = in_position_1;
    unnamed_1.gl_Position = (_e38 * vec4<f32>(_e39.x, _e39.y, _e39.z, 1f));
    let _e46 = in_tex_coord0_1;
    frag_tex_coord0_ = _e46;
    let _e47 = in_position_1;
    let _e49 = ubo.fogDistanceVector;
    let _e54 = ubo.fogDistanceVector[3u];
    s = (dot(_e47, _e49.xyz) + _e54);
    let _e56 = in_position_1;
    let _e58 = ubo.fogDepthVector;
    let _e63 = ubo.fogDepthVector[3u];
    t = (dot(_e56, _e58.xyz) + _e63);
    let _e67 = ubo.fogEyeT[1u];
    if (_e67 == 1f) {
        let _e69 = t;
        if (_e69 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e71 = t;
        if (_e71 < 1f) {
            t = 0.03125f;
        } else {
            let _e73 = t;
            let _e75 = t;
            let _e78 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e73) / (_e75 - _e78)));
        }
    }
    let _e84 = ubo.fogEyeT[3u];
    if (_e84 > 0f) {
        let _e86 = in_position_1;
        local_1 = _e86;
    } else {
        let _e87 = s;
        let _e88 = t;
        local_1 = vec3<f32>(_e87, _e88, 0f);
    }
    let _e90 = local_1;
    fog_tex_coord = _e90;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(2) in_tex_coord0_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_tex_coord0_1 = in_tex_coord0_;
    main_1();
    let _e12 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e12);
    let _e14 = unnamed_1.gl_Position;
    let _e15 = frag_tex_coord0_;
    let _e16 = fog_tex_coord;
    return VertexOutput(_e14, _e15, _e16);
}
