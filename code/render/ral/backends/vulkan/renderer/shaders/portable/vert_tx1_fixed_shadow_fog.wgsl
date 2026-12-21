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
    @location(2) member_2: vec2<f32>,
    @location(4) member_3: vec3<f32>,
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
        let _e33 = gl_InstanceIndex_1;
        let _e37 = unnamed.entMat[(_e33 * 2i)];
        local = _e37;
    } else {
        let _e39 = ubo.mvp;
        local = _e39;
    }
    let _e40 = local;
    mvp = _e40;
    let _e41 = mvp;
    let _e42 = in_position_1;
    unnamed_1.gl_Position = (_e41 * vec4<f32>(_e42.x, _e42.y, _e42.z, 1f));
    let _e49 = in_position_1;
    let _e52 = unnamed_1.gl_Position[3u];
    shadowData = vec4<f32>(_e49.x, _e49.y, _e49.z, _e52);
    let _e57 = in_tex_coord0_1;
    frag_tex_coord0_ = _e57;
    let _e58 = in_tex_coord1_1;
    frag_tex_coord1_ = _e58;
    let _e59 = in_position_1;
    let _e61 = ubo.fogDistanceVector;
    let _e66 = ubo.fogDistanceVector[3u];
    s = (dot(_e59, _e61.xyz) + _e66);
    let _e68 = in_position_1;
    let _e70 = ubo.fogDepthVector;
    let _e75 = ubo.fogDepthVector[3u];
    t = (dot(_e68, _e70.xyz) + _e75);
    let _e79 = ubo.fogEyeT[1u];
    if (_e79 == 1f) {
        let _e81 = t;
        if (_e81 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e83 = t;
        if (_e83 < 1f) {
            t = 0.03125f;
        } else {
            let _e85 = t;
            let _e87 = t;
            let _e90 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e85) / (_e87 - _e90)));
        }
    }
    let _e96 = ubo.fogEyeT[3u];
    if (_e96 > 0f) {
        let _e98 = in_position_1;
        local_1 = _e98;
    } else {
        let _e99 = s;
        let _e100 = t;
        local_1 = vec3<f32>(_e99, _e100, 0f);
    }
    let _e102 = local_1;
    fog_tex_coord = _e102;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(2) in_tex_coord0_: vec2<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_tex_coord0_1 = in_tex_coord0_;
    in_tex_coord1_1 = in_tex_coord1_;
    main_1();
    let _e16 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e16);
    let _e18 = unnamed_1.gl_Position;
    let _e19 = shadowData;
    let _e20 = frag_tex_coord0_;
    let _e21 = frag_tex_coord1_;
    let _e22 = fog_tex_coord;
    return VertexOutput(_e18, _e19, _e20, _e21, _e22);
}
