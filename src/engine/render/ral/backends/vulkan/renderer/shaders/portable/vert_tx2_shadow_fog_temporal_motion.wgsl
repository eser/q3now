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
    @location(7) member_3: vec4<f32>,
    @location(0) member_4: vec4<f32>,
    @location(1) member_5: vec2<f32>,
    @location(2) member_6: vec2<f32>,
    @location(3) member_7: vec2<f32>,
    @location(4) member_8: vec3<f32>,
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
var<private> shadowData: vec4<f32>;
var<private> frag_color0_: vec4<f32>;
var<private> in_color0_1: vec4<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> in_tex_coord0_1: vec2<f32>;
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
    let _e86 = in_position_1;
    let _e89 = unnamed_1.gl_Position[3u];
    shadowData = vec4<f32>(_e86.x, _e86.y, _e86.z, _e89);
    let _e94 = in_color0_1;
    frag_color0_ = _e94;
    let _e95 = in_tex_coord0_1;
    frag_tex_coord0_ = _e95;
    let _e96 = in_tex_coord1_1;
    frag_tex_coord1_ = _e96;
    let _e97 = in_tex_coord2_1;
    frag_tex_coord2_ = _e97;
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
        local_1 = _e137;
    } else {
        let _e138 = s;
        let _e139 = t;
        local_1 = vec3<f32>(_e138, _e139, 0f);
    }
    let _e141 = local_1;
    fog_tex_coord = _e141;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_color0_: vec4<f32>, @location(2) in_tex_coord0_: vec2<f32>, @location(3) in_tex_coord1_: vec2<f32>, @location(4) in_tex_coord2_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_color0_1 = in_color0_;
    in_tex_coord0_1 = in_tex_coord0_;
    in_tex_coord1_1 = in_tex_coord1_;
    in_tex_coord2_1 = in_tex_coord2_;
    main_1();
    let _e25 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e25);
    let _e27 = unnamed_1.gl_Position;
    let _e28 = temporalCurrentClip;
    let _e29 = temporalPreviousClip;
    let _e30 = temporalOutcome;
    let _e31 = shadowData;
    let _e32 = frag_color0_;
    let _e33 = frag_tex_coord0_;
    let _e34 = frag_tex_coord1_;
    let _e35 = frag_tex_coord2_;
    let _e36 = fog_tex_coord;
    return VertexOutput(_e27, _e28, _e29, _e30, _e31, _e32, _e33, _e34, _e35, _e36);
}
