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
    @location(3) member_3: vec2<f32>,
    @location(4) member_4: vec3<f32>,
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
var<private> in_normal_1: vec3<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> frag_tex_coord1_: vec2<f32>;
var<private> in_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_: vec2<f32>;
var<private> in_tex_coord2_1: vec2<f32>;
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
        let _e41 = gl_InstanceIndex_1;
        let _e45 = unnamed.entMat[(_e41 * 2i)];
        local = _e45;
    } else {
        let _e47 = ubo.mvp;
        local = _e47;
    }
    let _e48 = local;
    mvp = _e48;
    let _e49 = mvp;
    let _e50 = in_position_1;
    unnamed_1.gl_Position = (_e49 * vec4<f32>(_e50.x, _e50.y, _e50.z, 1f));
    let _e57 = in_color0_1;
    frag_color0_ = _e57;
    let _e59 = ubo.eyePos;
    let _e61 = in_position_1;
    viewer = normalize((_e59.xyz - _e61));
    let _e64 = in_normal_1;
    let _e65 = viewer;
    d = dot(_e64, _e65);
    let _e67 = in_normal_1;
    let _e70 = d;
    let _e72 = viewer;
    reflected = (((_e67.yz * 2f) * _e70) - _e72.yz);
    let _e76 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e76 * 0.5f));
    let _e81 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e81 * 0.5f));
    let _e85 = in_tex_coord1_1;
    frag_tex_coord1_ = _e85;
    let _e86 = in_tex_coord2_1;
    frag_tex_coord2_ = _e86;
    let _e87 = in_position_1;
    let _e89 = ubo.fogDistanceVector;
    let _e94 = ubo.fogDistanceVector[3u];
    s = (dot(_e87, _e89.xyz) + _e94);
    let _e96 = in_position_1;
    let _e98 = ubo.fogDepthVector;
    let _e103 = ubo.fogDepthVector[3u];
    t = (dot(_e96, _e98.xyz) + _e103);
    let _e107 = ubo.fogEyeT[1u];
    if (_e107 == 1f) {
        let _e109 = t;
        if (_e109 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e111 = t;
        if (_e111 < 1f) {
            t = 0.03125f;
        } else {
            let _e113 = t;
            let _e115 = t;
            let _e118 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e113) / (_e115 - _e118)));
        }
    }
    let _e124 = ubo.fogEyeT[3u];
    if (_e124 > 0f) {
        let _e126 = in_position_1;
        local_1 = _e126;
    } else {
        let _e127 = s;
        let _e128 = t;
        local_1 = vec3<f32>(_e127, _e128, 0f);
    }
    let _e130 = local_1;
    fog_tex_coord = _e130;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_color0_: vec4<f32>, @location(5) in_normal: vec3<f32>, @location(3) in_tex_coord1_: vec2<f32>, @location(4) in_tex_coord2_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_color0_1 = in_color0_;
    in_normal_1 = in_normal;
    in_tex_coord1_1 = in_tex_coord1_;
    in_tex_coord2_1 = in_tex_coord2_;
    main_1();
    let _e21 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e21);
    let _e23 = unnamed_1.gl_Position;
    let _e24 = frag_color0_;
    let _e25 = frag_tex_coord0_;
    let _e26 = frag_tex_coord1_;
    let _e27 = frag_tex_coord2_;
    let _e28 = fog_tex_coord;
    return VertexOutput(_e23, _e24, _e25, _e26, _e27, _e28);
}
