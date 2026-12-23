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
    _pad_to_modelMatrix: array<vec4<f32>, 18>,
    modelMatrix: mat4x4<f32>,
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
    @location(6) member_4: vec4<f32>,
    @location(4) member_5: vec3<f32>,
}

@id(16) override ENTITY_SSBO: i32 = 0i;
override override_type_5_: bool = (ENTITY_SSBO != 0i);
override override_type_5_1: bool = (ENTITY_SSBO != 0i);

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
var<private> shadowData: vec4<f32>;
var<private> fog_tex_coord: vec3<f32>;

fn main_1() {
    var mvp: mat4x4<f32>;
    var local: mat4x4<f32>;
    var modelMatrix: mat4x4<f32>;
    var local_1: mat4x4<f32>;
    var s: f32;
    var t: f32;
    var local_2: vec3<f32>;

    if override_type_5_ {
        let _e40 = gl_InstanceIndex_1;
        let _e44 = unnamed.entMat[(_e40 * 2i)];
        local = _e44;
    } else {
        let _e46 = ubo.mvp;
        local = _e46;
    }
    let _e47 = local;
    mvp = _e47;
    let _e48 = mvp;
    let _e49 = in_position_1;
    unnamed_1.gl_Position = (_e48 * vec4<f32>(_e49.x, _e49.y, _e49.z, 1f));
    let _e56 = in_tex_coord_1;
    frag_tex_coord = _e56;
    let _e57 = in_normal_1;
    N = _e57;
    let _e59 = ubo.lightPos;
    let _e60 = in_position_1;
    L = (_e59 - vec4<f32>(_e60.x, _e60.y, _e60.z, 1f));
    let _e67 = ubo.eyePos;
    let _e68 = in_position_1;
    V = (_e67 - vec4<f32>(_e68.x, _e68.y, _e68.z, 1f));
    if override_type_5_1 {
        let _e74 = gl_InstanceIndex_1;
        let _e79 = unnamed.entMat[((_e74 * 2i) + 1i)];
        local_1 = _e79;
    } else {
        let _e81 = ubo.modelMatrix;
        local_1 = _e81;
    }
    let _e82 = local_1;
    modelMatrix = _e82;
    let _e83 = modelMatrix;
    let _e84 = in_position_1;
    let _e90 = (_e83 * vec4<f32>(_e84.x, _e84.y, _e84.z, 1f)).xyz;
    let _e93 = unnamed_1.gl_Position[3u];
    shadowData = vec4<f32>(_e90.x, _e90.y, _e90.z, _e93);
    let _e98 = in_position_1;
    let _e100 = ubo.fogDistanceVector;
    let _e105 = ubo.fogDistanceVector[3u];
    s = (dot(_e98, _e100.xyz) + _e105);
    let _e107 = in_position_1;
    let _e109 = ubo.fogDepthVector;
    let _e114 = ubo.fogDepthVector[3u];
    t = (dot(_e107, _e109.xyz) + _e114);
    let _e118 = ubo.fogEyeT[1u];
    if (_e118 == 1f) {
        let _e120 = t;
        if (_e120 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e122 = t;
        if (_e122 < 1f) {
            t = 0.03125f;
        } else {
            let _e124 = t;
            let _e126 = t;
            let _e129 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e124) / (_e126 - _e129)));
        }
    }
    let _e135 = ubo.fogEyeT[3u];
    if (_e135 > 0f) {
        let _e137 = in_position_1;
        local_2 = _e137;
    } else {
        let _e138 = s;
        let _e139 = t;
        local_2 = vec3<f32>(_e138, _e139, 0f);
    }
    let _e141 = local_2;
    fog_tex_coord = _e141;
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
    let _e25 = shadowData;
    let _e26 = fog_tex_coord;
    return VertexOutput(_e20, _e21, _e22, _e23, _e24, _e25, _e26);
}
