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
    @location(0) member: vec2<f32>,
    @location(1) member_1: vec3<f32>,
    @location(2) member_2: vec4<f32>,
    @location(3) member_3: vec4<f32>,
    @location(5) member_4: vec3<f32>,
    @location(4) member_5: vec3<f32>,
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
var<private> frag_tex_coord: vec2<f32>;
var<private> in_tex_coord_1: vec2<f32>;
var<private> N: vec3<f32>;
var<private> in_normal_1: vec3<f32>;
var<private> L: vec4<f32>;
var<private> V: vec4<f32>;
var<private> frag_position: vec3<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var mvp: mat4x4<f32>;
    var local: mat4x4<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    if override_type_5_ {
        let _e36 = gl_InstanceIndex_1;
        let _e40 = unnamed.entMat[(_e36 * 2i)];
        local = _e40;
    } else {
        let _e42 = ubo.mvp;
        local = _e42;
    }
    let _e43 = local;
    mvp = _e43;
    let _e44 = mvp;
    let _e45 = in_position_1;
    unnamed_1.gl_Position = (_e44 * vec4<f32>(_e45.x, _e45.y, _e45.z, 1f));
    let _e52 = in_tex_coord_1;
    frag_tex_coord = _e52;
    let _e53 = in_normal_1;
    N = _e53;
    let _e55 = ubo.lightPos;
    let _e56 = in_position_1;
    L = (_e55 - vec4<f32>(_e56.x, _e56.y, _e56.z, 1f));
    let _e63 = ubo.eyePos;
    let _e64 = in_position_1;
    V = (_e63 - vec4<f32>(_e64.x, _e64.y, _e64.z, 1f));
    let _e70 = in_position_1;
    frag_position = _e70;
    let _e71 = in_position_1;
    let _e73 = ubo.fogDistanceVector;
    let _e78 = ubo.fogDistanceVector[3u];
    s = (dot(_e71, _e73.xyz) + _e78);
    let _e80 = in_position_1;
    let _e82 = ubo.fogDepthVector;
    let _e87 = ubo.fogDepthVector[3u];
    t = (dot(_e80, _e82.xyz) + _e87);
    let _e91 = ubo.fogEyeT[1u];
    if (_e91 == 1f) {
        let _e93 = t;
        if (_e93 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e95 = t;
        if (_e95 < 1f) {
            t = 0.03125f;
        } else {
            let _e97 = t;
            let _e99 = t;
            let _e102 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e97) / (_e99 - _e102)));
        }
    }
    let _e108 = ubo.fogEyeT[3u];
    if (_e108 > 0f) {
        let _e110 = in_position_1;
        local_1 = _e110;
    } else {
        let _e111 = s;
        let _e112 = t;
        local_1 = vec3<f32>(_e111, _e112, 0f);
    }
    let _e114 = local_1;
    fog_tex_coord = _e114;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_tex_coord: vec2<f32>, @location(2) in_normal: vec3<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_tex_coord_1 = in_tex_coord;
    in_normal_1 = in_normal;
    main_1();
    let _e18 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e18);
    let _e20 = unnamed_1.gl_Position;
    let _e21 = frag_tex_coord;
    let _e22 = N;
    let _e23 = L;
    let _e24 = V;
    let _e25 = frag_position;
    let _e26 = fog_tex_coord;
    return VertexOutput(_e20, _e21, _e22, _e23, _e24, _e25, _e26);
}
