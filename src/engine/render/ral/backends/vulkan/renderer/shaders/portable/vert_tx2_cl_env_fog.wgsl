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
    @location(5) member_1: vec4<f32>,
    @location(6) member_2: vec4<f32>,
    @location(1) member_3: vec2<f32>,
    @location(2) member_4: vec2<f32>,
    @location(3) member_5: vec2<f32>,
    @location(4) member_6: vec3<f32>,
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
var<private> frag_color1_: vec4<f32>;
var<private> in_color1_1: vec4<f32>;
var<private> frag_color2_: vec4<f32>;
var<private> in_color2_1: vec4<f32>;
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
        let _e45 = gl_InstanceIndex_1;
        let _e49 = unnamed.entMat[(_e45 * 2i)];
        local = _e49;
    } else {
        let _e51 = ubo.mvp;
        local = _e51;
    }
    let _e52 = local;
    mvp = _e52;
    let _e53 = mvp;
    let _e54 = in_position_1;
    unnamed_1.gl_Position = (_e53 * vec4<f32>(_e54.x, _e54.y, _e54.z, 1f));
    let _e61 = in_color0_1;
    frag_color0_ = _e61;
    let _e62 = in_color1_1;
    frag_color1_ = _e62;
    let _e63 = in_color2_1;
    frag_color2_ = _e63;
    let _e65 = ubo.eyePos;
    let _e67 = in_position_1;
    viewer = normalize((_e65.xyz - _e67));
    let _e70 = in_normal_1;
    let _e71 = viewer;
    d = dot(_e70, _e71);
    let _e73 = in_normal_1;
    let _e76 = d;
    let _e78 = viewer;
    reflected = (((_e73.yz * 2f) * _e76) - _e78.yz);
    let _e82 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e82 * 0.5f));
    let _e87 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e87 * 0.5f));
    let _e91 = in_tex_coord1_1;
    frag_tex_coord1_ = _e91;
    let _e92 = in_tex_coord2_1;
    frag_tex_coord2_ = _e92;
    let _e93 = in_position_1;
    let _e95 = ubo.fogDistanceVector;
    let _e100 = ubo.fogDistanceVector[3u];
    s = (dot(_e93, _e95.xyz) + _e100);
    let _e102 = in_position_1;
    let _e104 = ubo.fogDepthVector;
    let _e109 = ubo.fogDepthVector[3u];
    t = (dot(_e102, _e104.xyz) + _e109);
    let _e113 = ubo.fogEyeT[1u];
    if (_e113 == 1f) {
        let _e115 = t;
        if (_e115 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e117 = t;
        if (_e117 < 1f) {
            t = 0.03125f;
        } else {
            let _e119 = t;
            let _e121 = t;
            let _e124 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e119) / (_e121 - _e124)));
        }
    }
    let _e130 = ubo.fogEyeT[3u];
    if (_e130 > 0f) {
        let _e132 = in_position_1;
        local_1 = _e132;
    } else {
        let _e133 = s;
        let _e134 = t;
        local_1 = vec3<f32>(_e133, _e134, 0f);
    }
    let _e136 = local_1;
    fog_tex_coord = _e136;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_color0_: vec4<f32>, @location(6) in_color1_: vec4<f32>, @location(7) in_color2_: vec4<f32>, @location(5) in_normal: vec3<f32>, @location(3) in_tex_coord1_: vec2<f32>, @location(4) in_tex_coord2_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_color0_1 = in_color0_;
    in_color1_1 = in_color1_;
    in_color2_1 = in_color2_;
    in_normal_1 = in_normal;
    in_tex_coord1_1 = in_tex_coord1_;
    in_tex_coord2_1 = in_tex_coord2_;
    main_1();
    let _e27 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e27);
    let _e29 = unnamed_1.gl_Position;
    let _e30 = frag_color0_;
    let _e31 = frag_color1_;
    let _e32 = frag_color2_;
    let _e33 = frag_tex_coord0_;
    let _e34 = frag_tex_coord1_;
    let _e35 = frag_tex_coord2_;
    let _e36 = fog_tex_coord;
    return VertexOutput(_e29, _e30, _e31, _e32, _e33, _e34, _e35, _e36);
}
