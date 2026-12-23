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
    @location(2) member_1: vec2<f32>,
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
var<private> frag_tex_coord0_: vec2<f32>;
var<private> in_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_: vec2<f32>;
var<private> in_tex_coord1_1: vec2<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var mvp: mat4x4<f32>;
    var local: mat4x4<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    if override_type_5_ {
        let _e32 = gl_InstanceIndex_1;
        let _e36 = unnamed.entMat[(_e32 * 2i)];
        local = _e36;
    } else {
        let _e38 = ubo.mvp;
        local = _e38;
    }
    let _e39 = local;
    mvp = _e39;
    let _e40 = mvp;
    let _e41 = in_position_1;
    unnamed_1.gl_Position = (_e40 * vec4<f32>(_e41.x, _e41.y, _e41.z, 1f));
    let _e48 = in_tex_coord0_1;
    frag_tex_coord0_ = _e48;
    let _e49 = in_tex_coord1_1;
    frag_tex_coord1_ = _e49;
    let _e50 = in_position_1;
    let _e52 = ubo.fogDistanceVector;
    let _e57 = ubo.fogDistanceVector[3u];
    s = (dot(_e50, _e52.xyz) + _e57);
    let _e59 = in_position_1;
    let _e61 = ubo.fogDepthVector;
    let _e66 = ubo.fogDepthVector[3u];
    t = (dot(_e59, _e61.xyz) + _e66);
    let _e70 = ubo.fogEyeT[1u];
    if (_e70 == 1f) {
        let _e72 = t;
        if (_e72 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e74 = t;
        if (_e74 < 1f) {
            t = 0.03125f;
        } else {
            let _e76 = t;
            let _e78 = t;
            let _e81 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e76) / (_e78 - _e81)));
        }
    }
    let _e87 = ubo.fogEyeT[3u];
    if (_e87 > 0f) {
        let _e89 = in_position_1;
        local_1 = _e89;
    } else {
        let _e90 = s;
        let _e91 = t;
        local_1 = vec3<f32>(_e90, _e91, 0f);
    }
    let _e93 = local_1;
    fog_tex_coord = _e93;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(2) in_tex_coord0_: vec2<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_tex_coord0_1 = in_tex_coord0_;
    in_tex_coord1_1 = in_tex_coord1_;
    main_1();
    let _e15 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e15);
    let _e17 = unnamed_1.gl_Position;
    let _e18 = frag_tex_coord0_;
    let _e19 = frag_tex_coord1_;
    let _e20 = fog_tex_coord;
    return VertexOutput(_e17, _e18, _e19, _e20);
}
