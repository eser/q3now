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
    @location(7) member: vec4<f32>,
    @location(1) member_1: vec2<f32>,
    @location(4) member_2: vec3<f32>,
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
var<private> shadowData: vec4<f32>;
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
        let _e31 = gl_InstanceIndex_1;
        let _e35 = unnamed.entMat[(_e31 * 2i)];
        local = _e35;
    } else {
        let _e37 = ubo.mvp;
        local = _e37;
    }
    let _e38 = local;
    mvp = _e38;
    let _e39 = mvp;
    let _e40 = in_position_1;
    unnamed_1.gl_Position = (_e39 * vec4<f32>(_e40.x, _e40.y, _e40.z, 1f));
    let _e47 = in_position_1;
    let _e50 = unnamed_1.gl_Position[3u];
    shadowData = vec4<f32>(_e47.x, _e47.y, _e47.z, _e50);
    let _e55 = in_tex_coord0_1;
    frag_tex_coord0_ = _e55;
    let _e56 = in_position_1;
    let _e58 = ubo.fogDistanceVector;
    let _e63 = ubo.fogDistanceVector[3u];
    s = (dot(_e56, _e58.xyz) + _e63);
    let _e65 = in_position_1;
    let _e67 = ubo.fogDepthVector;
    let _e72 = ubo.fogDepthVector[3u];
    t = (dot(_e65, _e67.xyz) + _e72);
    let _e76 = ubo.fogEyeT[1u];
    if (_e76 == 1f) {
        let _e78 = t;
        if (_e78 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e80 = t;
        if (_e80 < 1f) {
            t = 0.03125f;
        } else {
            let _e82 = t;
            let _e84 = t;
            let _e87 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e82) / (_e84 - _e87)));
        }
    }
    let _e93 = ubo.fogEyeT[3u];
    if (_e93 > 0f) {
        let _e95 = in_position_1;
        local_1 = _e95;
    } else {
        let _e96 = s;
        let _e97 = t;
        local_1 = vec3<f32>(_e96, _e97, 0f);
    }
    let _e99 = local_1;
    fog_tex_coord = _e99;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(2) in_tex_coord0_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_tex_coord0_1 = in_tex_coord0_;
    main_1();
    let _e13 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e13);
    let _e15 = unnamed_1.gl_Position;
    let _e16 = shadowData;
    let _e17 = frag_tex_coord0_;
    let _e18 = fog_tex_coord;
    return VertexOutput(_e15, _e16, _e17, _e18);
}
