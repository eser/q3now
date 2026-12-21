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

struct TemporalPayloadRecord {
    currentMvp: mat4x4<f32>,
    previousMvp: mat4x4<f32>,
    outcomeReserved: vec4<u32>,
}

struct TemporalPayloads {
    temporalPayload: array<TemporalPayloadRecord>,
}

struct VertexOutput {
    @builtin(position) gl_Position: vec4<f32>,
    @location(10) member: vec4<f32>,
    @location(11) member_1: vec4<f32>,
    @location(12) @interpolate(flat) member_2: u32,
    @location(0) member_3: vec4<f32>,
    @location(5) member_4: vec4<f32>,
    @location(6) member_5: vec4<f32>,
    @location(1) member_6: vec2<f32>,
    @location(2) member_7: vec2<f32>,
    @location(3) member_8: vec2<f32>,
    @location(4) member_9: vec3<f32>,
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
@group(3) @binding(1)
var<storage> temporalPayloads: TemporalPayloads;
var<private> temporalCurrentClip: vec4<f32>;
var<private> temporalPreviousClip: vec4<f32>;
var<private> temporalOutcome: u32;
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
    var temporal: TemporalPayloadRecord;
    var temporalLocalPosition: vec4<f32>;
    var viewer: vec3<f32>;
    var d: f32;
    var reflected: vec2<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    if override_type_5_ {
        let _e52 = gl_InstanceIndex_1;
        let _e56 = unnamed.entMat[(_e52 * 2i)];
        local = _e56;
    } else {
        let _e58 = ubo.mvp;
        local = _e58;
    }
    let _e59 = local;
    mvp = _e59;
    let _e60 = mvp;
    let _e61 = in_position_1;
    unnamed_1.gl_Position = (_e60 * vec4<f32>(_e61.x, _e61.y, _e61.z, 1f));
    let _e68 = gl_InstanceIndex_1;
    let _e71 = temporalPayloads.temporalPayload[_e68];
    temporal.currentMvp = _e71.currentMvp;
    temporal.previousMvp = _e71.previousMvp;
    temporal.outcomeReserved = _e71.outcomeReserved;
    let _e78 = in_position_1;
    temporalLocalPosition = vec4<f32>(_e78.x, _e78.y, _e78.z, 1f);
    let _e84 = temporal.currentMvp;
    let _e85 = temporalLocalPosition;
    temporalCurrentClip = (_e84 * _e85);
    let _e88 = temporal.previousMvp;
    let _e89 = temporalLocalPosition;
    temporalPreviousClip = (_e88 * _e89);
    let _e93 = temporal.outcomeReserved[0u];
    temporalOutcome = _e93;
    let _e94 = in_color0_1;
    frag_color0_ = _e94;
    let _e95 = in_color1_1;
    frag_color1_ = _e95;
    let _e96 = in_color2_1;
    frag_color2_ = _e96;
    let _e98 = ubo.eyePos;
    let _e100 = in_position_1;
    viewer = normalize((_e98.xyz - _e100));
    let _e103 = in_normal_1;
    let _e104 = viewer;
    d = dot(_e103, _e104);
    let _e106 = in_normal_1;
    let _e109 = d;
    let _e111 = viewer;
    reflected = (((_e106.yz * 2f) * _e109) - _e111.yz);
    let _e115 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e115 * 0.5f));
    let _e120 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e120 * 0.5f));
    let _e124 = in_tex_coord1_1;
    frag_tex_coord1_ = _e124;
    let _e125 = in_tex_coord2_1;
    frag_tex_coord2_ = _e125;
    let _e126 = in_position_1;
    let _e128 = ubo.fogDistanceVector;
    let _e133 = ubo.fogDistanceVector[3u];
    s = (dot(_e126, _e128.xyz) + _e133);
    let _e135 = in_position_1;
    let _e137 = ubo.fogDepthVector;
    let _e142 = ubo.fogDepthVector[3u];
    t = (dot(_e135, _e137.xyz) + _e142);
    let _e146 = ubo.fogEyeT[1u];
    if (_e146 == 1f) {
        let _e148 = t;
        if (_e148 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e150 = t;
        if (_e150 < 1f) {
            t = 0.03125f;
        } else {
            let _e152 = t;
            let _e154 = t;
            let _e157 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e152) / (_e154 - _e157)));
        }
    }
    let _e163 = ubo.fogEyeT[3u];
    if (_e163 > 0f) {
        let _e165 = in_position_1;
        local_1 = _e165;
    } else {
        let _e166 = s;
        let _e167 = t;
        local_1 = vec3<f32>(_e166, _e167, 0f);
    }
    let _e169 = local_1;
    fog_tex_coord = _e169;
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
    let _e30 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e30);
    let _e32 = unnamed_1.gl_Position;
    let _e33 = temporalCurrentClip;
    let _e34 = temporalPreviousClip;
    let _e35 = temporalOutcome;
    let _e36 = frag_color0_;
    let _e37 = frag_color1_;
    let _e38 = frag_color2_;
    let _e39 = frag_tex_coord0_;
    let _e40 = frag_tex_coord1_;
    let _e41 = frag_tex_coord2_;
    let _e42 = fog_tex_coord;
    return VertexOutput(_e32, _e33, _e34, _e35, _e36, _e37, _e38, _e39, _e40, _e41, _e42);
}
