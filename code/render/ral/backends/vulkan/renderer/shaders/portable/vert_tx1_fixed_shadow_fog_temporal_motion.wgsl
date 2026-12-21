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
    @location(1) member_4: vec2<f32>,
    @location(2) member_5: vec2<f32>,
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
@group(3) @binding(1)
var<storage> temporalPayloads: TemporalPayloads;
var<private> temporalCurrentClip: vec4<f32>;
var<private> temporalPreviousClip: vec4<f32>;
var<private> temporalOutcome: u32;
var<private> shadowData: vec4<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
var<private> in_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_: vec2<f32>;
var<private> in_tex_coord1_1: vec2<f32>;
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
    let _e56 = gl_InstanceIndex_1;
    let _e59 = temporalPayloads.temporalPayload[_e56];
    temporal.currentMvp = _e59.currentMvp;
    temporal.previousMvp = _e59.previousMvp;
    temporal.outcomeReserved = _e59.outcomeReserved;
    let _e66 = in_position_1;
    temporalLocalPosition = vec4<f32>(_e66.x, _e66.y, _e66.z, 1f);
    let _e72 = temporal.currentMvp;
    let _e73 = temporalLocalPosition;
    temporalCurrentClip = (_e72 * _e73);
    let _e76 = temporal.previousMvp;
    let _e77 = temporalLocalPosition;
    temporalPreviousClip = (_e76 * _e77);
    let _e81 = temporal.outcomeReserved[0u];
    temporalOutcome = _e81;
    let _e82 = in_position_1;
    let _e85 = unnamed_1.gl_Position[3u];
    shadowData = vec4<f32>(_e82.x, _e82.y, _e82.z, _e85);
    let _e90 = in_tex_coord0_1;
    frag_tex_coord0_ = _e90;
    let _e91 = in_tex_coord1_1;
    frag_tex_coord1_ = _e91;
    let _e92 = in_position_1;
    let _e94 = ubo.fogDistanceVector;
    let _e99 = ubo.fogDistanceVector[3u];
    s = (dot(_e92, _e94.xyz) + _e99);
    let _e101 = in_position_1;
    let _e103 = ubo.fogDepthVector;
    let _e108 = ubo.fogDepthVector[3u];
    t = (dot(_e101, _e103.xyz) + _e108);
    let _e112 = ubo.fogEyeT[1u];
    if (_e112 == 1f) {
        let _e114 = t;
        if (_e114 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e116 = t;
        if (_e116 < 1f) {
            t = 0.03125f;
        } else {
            let _e118 = t;
            let _e120 = t;
            let _e123 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e118) / (_e120 - _e123)));
        }
    }
    let _e129 = ubo.fogEyeT[3u];
    if (_e129 > 0f) {
        let _e131 = in_position_1;
        local_1 = _e131;
    } else {
        let _e132 = s;
        let _e133 = t;
        local_1 = vec3<f32>(_e132, _e133, 0f);
    }
    let _e135 = local_1;
    fog_tex_coord = _e135;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(2) in_tex_coord0_: vec2<f32>, @location(3) in_tex_coord1_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_tex_coord0_1 = in_tex_coord0_;
    in_tex_coord1_1 = in_tex_coord1_;
    main_1();
    let _e19 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e19);
    let _e21 = unnamed_1.gl_Position;
    let _e22 = temporalCurrentClip;
    let _e23 = temporalPreviousClip;
    let _e24 = temporalOutcome;
    let _e25 = shadowData;
    let _e26 = frag_tex_coord0_;
    let _e27 = frag_tex_coord1_;
    let _e28 = fog_tex_coord;
    return VertexOutput(_e21, _e22, _e23, _e24, _e25, _e26, _e27, _e28);
}
