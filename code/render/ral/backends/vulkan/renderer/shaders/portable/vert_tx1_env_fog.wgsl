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
        let _e39 = gl_InstanceIndex_1;
        let _e43 = unnamed.entMat[(_e39 * 2i)];
        local = _e43;
    } else {
        let _e45 = ubo.mvp;
        local = _e45;
    }
    let _e46 = local;
    mvp = _e46;
    let _e47 = mvp;
    let _e48 = in_position_1;
    unnamed_1.gl_Position = (_e47 * vec4<f32>(_e48.x, _e48.y, _e48.z, 1f));
    let _e55 = in_color0_1;
    frag_color0_ = _e55;
    let _e57 = ubo.eyePos;
    let _e59 = in_position_1;
    viewer = normalize((_e57.xyz - _e59));
    let _e62 = in_normal_1;
    let _e63 = viewer;
    d = dot(_e62, _e63);
    let _e65 = in_normal_1;
    let _e68 = d;
    let _e70 = viewer;
    reflected = (((_e65.yz * 2f) * _e68) - _e70.yz);
    let _e74 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e74 * 0.5f));
    let _e79 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e79 * 0.5f));
    let _e83 = in_tex_coord1_1;
    frag_tex_coord1_ = _e83;
    let _e84 = in_position_1;
    let _e86 = ubo.fogDistanceVector;
    let _e91 = ubo.fogDistanceVector[3u];
    s = (dot(_e84, _e86.xyz) + _e91);
    let _e93 = in_position_1;
    let _e95 = ubo.fogDepthVector;
    let _e100 = ubo.fogDepthVector[3u];
    t = (dot(_e93, _e95.xyz) + _e100);
    let _e104 = ubo.fogEyeT[1u];
    if (_e104 == 1f) {
        let _e106 = t;
        if (_e106 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e108 = t;
        if (_e108 < 1f) {
            t = 0.03125f;
        } else {
            let _e110 = t;
            let _e112 = t;
            let _e115 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e110) / (_e112 - _e115)));
        }
    }
    let _e121 = ubo.fogEyeT[3u];
    if (_e121 > 0f) {
        let _e123 = in_position_1;
        local_1 = _e123;
    } else {
        let _e124 = s;
        let _e125 = t;
        local_1 = vec3<f32>(_e124, _e125, 0f);
    }
    let _e127 = local_1;
    fog_tex_coord = _e127;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_color0_: vec4<f32>, @location(5) in_normal: vec3<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_color0_1 = in_color0_;
    in_normal_1 = in_normal;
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
