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
    @location(0) member: vec4<f32>,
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
var<private> frag_color0_: vec4<f32>;
var<private> in_color0_1: vec4<f32>;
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
    let _e52 = in_tex_coord1_1;
    frag_tex_coord1_ = _e52;
    let _e53 = in_position_1;
    let _e55 = ubo.fogDistanceVector;
    let _e60 = ubo.fogDistanceVector[3u];
    s = (dot(_e53, _e55.xyz) + _e60);
    let _e62 = in_position_1;
    let _e64 = ubo.fogDepthVector;
    let _e69 = ubo.fogDepthVector[3u];
    t = (dot(_e62, _e64.xyz) + _e69);
    let _e73 = ubo.fogEyeT[1u];
    if (_e73 == 1f) {
        let _e75 = t;
        if (_e75 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e77 = t;
        if (_e77 < 1f) {
            t = 0.03125f;
        } else {
            let _e79 = t;
            let _e81 = t;
            let _e84 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e79) / (_e81 - _e84)));
        }
    }
    let _e90 = ubo.fogEyeT[3u];
    if (_e90 > 0f) {
        let _e92 = in_position_1;
        local_1 = _e92;
    } else {
        let _e93 = s;
        let _e94 = t;
        local_1 = vec3<f32>(_e93, _e94, 0f);
    }
    let _e96 = local_1;
    fog_tex_coord = _e96;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_color0_: vec4<f32>, @location(2) in_tex_coord0_: vec2<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_color0_1 = in_color0_;
    in_tex_coord0_1 = in_tex_coord0_;
    in_tex_coord1_1 = in_tex_coord1_;
    main_1();
    let _e18 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e18);
    let _e20 = unnamed_1.gl_Position;
    let _e21 = frag_color0_;
    let _e22 = frag_tex_coord0_;
    let _e23 = frag_tex_coord1_;
    let _e24 = fog_tex_coord;
    return VertexOutput(_e20, _e21, _e22, _e23, _e24);
}
