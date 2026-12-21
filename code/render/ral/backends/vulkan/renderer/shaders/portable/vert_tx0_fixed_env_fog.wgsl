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
var<private> in_normal_1: vec3<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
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
        let _e35 = gl_InstanceIndex_1;
        let _e39 = unnamed.entMat[(_e35 * 2i)];
        local = _e39;
    } else {
        let _e41 = ubo.mvp;
        local = _e41;
    }
    let _e42 = local;
    mvp = _e42;
    let _e43 = mvp;
    let _e44 = in_position_1;
    unnamed_1.gl_Position = (_e43 * vec4<f32>(_e44.x, _e44.y, _e44.z, 1f));
    let _e52 = ubo.eyePos;
    let _e54 = in_position_1;
    viewer = normalize((_e52.xyz - _e54));
    let _e57 = in_normal_1;
    let _e58 = viewer;
    d = dot(_e57, _e58);
    let _e60 = in_normal_1;
    let _e63 = d;
    let _e65 = viewer;
    reflected = (((_e60.yz * 2f) * _e63) - _e65.yz);
    let _e69 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e69 * 0.5f));
    let _e74 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e74 * 0.5f));
    let _e78 = in_position_1;
    let _e80 = ubo.fogDistanceVector;
    let _e85 = ubo.fogDistanceVector[3u];
    s = (dot(_e78, _e80.xyz) + _e85);
    let _e87 = in_position_1;
    let _e89 = ubo.fogDepthVector;
    let _e94 = ubo.fogDepthVector[3u];
    t = (dot(_e87, _e89.xyz) + _e94);
    let _e98 = ubo.fogEyeT[1u];
    if (_e98 == 1f) {
        let _e100 = t;
        if (_e100 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e102 = t;
        if (_e102 < 1f) {
            t = 0.03125f;
        } else {
            let _e104 = t;
            let _e106 = t;
            let _e109 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e104) / (_e106 - _e109)));
        }
    }
    let _e115 = ubo.fogEyeT[3u];
    if (_e115 > 0f) {
        let _e117 = in_position_1;
        local_1 = _e117;
    } else {
        let _e118 = s;
        let _e119 = t;
        local_1 = vec3<f32>(_e118, _e119, 0f);
    }
    let _e121 = local_1;
    fog_tex_coord = _e121;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(5) in_normal: vec3<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_normal_1 = in_normal;
    main_1();
    let _e12 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e12);
    let _e14 = unnamed_1.gl_Position;
    let _e15 = frag_tex_coord0_;
    let _e16 = fog_tex_coord;
    return VertexOutput(_e14, _e15, _e16);
}
