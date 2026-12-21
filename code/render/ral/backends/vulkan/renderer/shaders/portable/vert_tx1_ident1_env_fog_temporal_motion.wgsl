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
    @location(1) member_3: vec2<f32>,
    @location(2) member_4: vec2<f32>,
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
@group(3) @binding(1)
var<storage> temporalPayloads: TemporalPayloads;
var<private> temporalCurrentClip: vec4<f32>;
var<private> temporalPreviousClip: vec4<f32>;
var<private> temporalOutcome: u32;
var<private> in_normal_1: vec3<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> frag_tex_coord1_: vec2<f32>;
var<private> in_tex_coord1_1: vec2<f32>;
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
        let _e44 = gl_InstanceIndex_1;
        let _e48 = unnamed.entMat[(_e44 * 2i)];
        local = _e48;
    } else {
        let _e50 = ubo.mvp;
        local = _e50;
    }
    let _e51 = local;
    mvp = _e51;
    let _e52 = mvp;
    let _e53 = in_position_1;
    unnamed_1.gl_Position = (_e52 * vec4<f32>(_e53.x, _e53.y, _e53.z, 1f));
    let _e60 = gl_InstanceIndex_1;
    let _e63 = temporalPayloads.temporalPayload[_e60];
    temporal.currentMvp = _e63.currentMvp;
    temporal.previousMvp = _e63.previousMvp;
    temporal.outcomeReserved = _e63.outcomeReserved;
    let _e70 = in_position_1;
    temporalLocalPosition = vec4<f32>(_e70.x, _e70.y, _e70.z, 1f);
    let _e76 = temporal.currentMvp;
    let _e77 = temporalLocalPosition;
    temporalCurrentClip = (_e76 * _e77);
    let _e80 = temporal.previousMvp;
    let _e81 = temporalLocalPosition;
    temporalPreviousClip = (_e80 * _e81);
    let _e85 = temporal.outcomeReserved[0u];
    temporalOutcome = _e85;
    let _e87 = ubo.eyePos;
    let _e89 = in_position_1;
    viewer = normalize((_e87.xyz - _e89));
    let _e92 = in_normal_1;
    let _e93 = viewer;
    d = dot(_e92, _e93);
    let _e95 = in_normal_1;
    let _e98 = d;
    let _e100 = viewer;
    reflected = (((_e95.yz * 2f) * _e98) - _e100.yz);
    let _e104 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e104 * 0.5f));
    let _e109 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e109 * 0.5f));
    let _e113 = in_tex_coord1_1;
    frag_tex_coord1_ = _e113;
    let _e114 = in_position_1;
    let _e116 = ubo.fogDistanceVector;
    let _e121 = ubo.fogDistanceVector[3u];
    s = (dot(_e114, _e116.xyz) + _e121);
    let _e123 = in_position_1;
    let _e125 = ubo.fogDepthVector;
    let _e130 = ubo.fogDepthVector[3u];
    t = (dot(_e123, _e125.xyz) + _e130);
    let _e134 = ubo.fogEyeT[1u];
    if (_e134 == 1f) {
        let _e136 = t;
        if (_e136 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e138 = t;
        if (_e138 < 1f) {
            t = 0.03125f;
        } else {
            let _e140 = t;
            let _e142 = t;
            let _e145 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e140) / (_e142 - _e145)));
        }
    }
    let _e151 = ubo.fogEyeT[3u];
    if (_e151 > 0f) {
        let _e153 = in_position_1;
        local_1 = _e153;
    } else {
        let _e154 = s;
        let _e155 = t;
        local_1 = vec3<f32>(_e154, _e155, 0f);
    }
    let _e157 = local_1;
    fog_tex_coord = _e157;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(5) in_normal: vec3<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_normal_1 = in_normal;
    in_tex_coord1_1 = in_tex_coord1_;
    main_1();
    let _e18 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e18);
    let _e20 = unnamed_1.gl_Position;
    let _e21 = temporalCurrentClip;
    let _e22 = temporalPreviousClip;
    let _e23 = temporalOutcome;
    let _e24 = frag_tex_coord0_;
    let _e25 = frag_tex_coord1_;
    let _e26 = fog_tex_coord;
    return VertexOutput(_e20, _e21, _e22, _e23, _e24, _e25, _e26);
}
