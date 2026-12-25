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
    @location(7) member: vec3<f32>,
    @builtin(position) gl_Position: vec4<f32>,
    @location(0) member_1: vec4<f32>,
    @location(1) member_2: vec2<f32>,
    @location(4) member_3: vec3<f32>,
}

@id(16) override ENTITY_SSBO: i32 = 0i;
override override_type_7_: bool = (ENTITY_SSBO != 0i);

var<private> modelPosition: vec3<f32>;
var<private> in_position_1: vec3<f32>;
@group(3) @binding(0)
var<storage> unnamed: EntityMatrices;
var<private> gl_InstanceIndex_1: i32;
@group(0) @binding(0)
var<uniform> ubo: UBO;
var<private> unnamed_1: gl_PerVertex = gl_PerVertex(vec4<f32>(0f, 0f, 0f, 1f));
var<private> frag_color0_: vec4<f32>;
var<private> in_color0_1: vec4<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> in_tex_coord0_1: vec2<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var mvp: mat4x4<f32>;
    var local: mat4x4<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    let _e33 = in_position_1;
    modelPosition = _e33;
    if override_type_7_ {
        let _e34 = gl_InstanceIndex_1;
        let _e38 = unnamed.entMat[(_e34 * 2i)];
        local = _e38;
    } else {
        let _e40 = ubo.mvp;
        local = _e40;
    }
    let _e41 = local;
    mvp = _e41;
    let _e42 = mvp;
    let _e43 = in_position_1;
    unnamed_1.gl_Position = (_e42 * vec4<f32>(_e43.x, _e43.y, _e43.z, 1f));
    let _e50 = in_color0_1;
    frag_color0_ = _e50;
    let _e51 = in_tex_coord0_1;
    frag_tex_coord0_ = _e51;
    let _e52 = in_position_1;
    let _e54 = ubo.fogDistanceVector;
    let _e59 = ubo.fogDistanceVector[3u];
    s = (dot(_e52, _e54.xyz) + _e59);
    let _e61 = in_position_1;
    let _e63 = ubo.fogDepthVector;
    let _e68 = ubo.fogDepthVector[3u];
    t = (dot(_e61, _e63.xyz) + _e68);
    let _e72 = ubo.fogEyeT[1u];
    if (_e72 == 1f) {
        let _e74 = t;
        if (_e74 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e76 = t;
        if (_e76 < 1f) {
            t = 0.03125f;
        } else {
            let _e78 = t;
            let _e80 = t;
            let _e83 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e78) / (_e80 - _e83)));
        }
    }
    let _e89 = ubo.fogEyeT[3u];
    if (_e89 > 0f) {
        let _e91 = in_position_1;
        local_1 = _e91;
    } else {
        let _e92 = s;
        let _e93 = t;
        local_1 = vec3<f32>(_e92, _e93, 0f);
    }
    let _e95 = local_1;
    fog_tex_coord = _e95;
    return;
}

@vertex
fn main(@location(0) in_position: vec3<f32>, @builtin(instance_index) gl_InstanceIndex: u32, @location(1) in_color0_: vec4<f32>, @location(2) in_tex_coord0_: vec2<f32>) -> VertexOutput {
    in_position_1 = in_position;
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_color0_1 = in_color0_;
    in_tex_coord0_1 = in_tex_coord0_;
    main_1();
    let _e16 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e16);
    let _e18 = modelPosition;
    let _e19 = unnamed_1.gl_Position;
    let _e20 = frag_color0_;
    let _e21 = frag_tex_coord0_;
    let _e22 = fog_tex_coord;
    return VertexOutput(_e18, _e19, _e20, _e21, _e22);
}
