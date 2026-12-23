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
var<private> in_normal_1: vec3<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> frag_tex_coord1_: vec2<f32>;
var<private> in_tex_coord1_1: vec2<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var mvp: mat4x4<f32>;
    var local: mat4x4<f32>;
    var viewer: vec3<f32>;
    var d: f32;
    var reflected: vec2<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    if override_type_5_ {
        let _e37 = gl_InstanceIndex_1;
        let _e41 = unnamed.entMat[(_e37 * 2i)];
        local = _e41;
    } else {
        let _e43 = ubo.mvp;
        local = _e43;
    }
    let _e44 = local;
    mvp = _e44;
    let _e45 = mvp;
    let _e46 = in_position_1;
    unnamed_1.gl_Position = (_e45 * vec4<f32>(_e46.x, _e46.y, _e46.z, 1f));
    let _e54 = ubo.eyePos;
    let _e56 = in_position_1;
    viewer = normalize((_e54.xyz - _e56));
    let _e59 = in_normal_1;
    let _e60 = viewer;
    d = dot(_e59, _e60);
    let _e62 = in_normal_1;
    let _e65 = d;
    let _e67 = viewer;
    reflected = (((_e62.yz * 2f) * _e65) - _e67.yz);
    let _e71 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e71 * 0.5f));
    let _e76 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e76 * 0.5f));
    let _e80 = in_tex_coord1_1;
    frag_tex_coord1_ = _e80;
    let _e81 = in_position_1;
    let _e83 = ubo.fogDistanceVector;
    let _e88 = ubo.fogDistanceVector[3u];
    s = (dot(_e81, _e83.xyz) + _e88);
    let _e90 = in_position_1;
    let _e92 = ubo.fogDepthVector;
    let _e97 = ubo.fogDepthVector[3u];
    t = (dot(_e90, _e92.xyz) + _e97);
    let _e101 = ubo.fogEyeT[1u];
    if (_e101 == 1f) {
        let _e103 = t;
        if (_e103 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e105 = t;
        if (_e105 < 1f) {
            t = 0.03125f;
        } else {
            let _e107 = t;
            let _e109 = t;
            let _e112 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e107) / (_e109 - _e112)));
        }
    }
    let _e118 = ubo.fogEyeT[3u];
    if (_e118 > 0f) {
        let _e120 = in_position_1;
        local_1 = _e120;
    } else {
        let _e121 = s;
        let _e122 = t;
        local_1 = vec3<f32>(_e121, _e122, 0f);
    }
    let _e124 = local_1;
    fog_tex_coord = _e124;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(5) in_normal: vec3<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_normal_1 = in_normal;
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
