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
    @location(5) member_5: vec4<f32>,
    @location(6) member_6: vec4<f32>,
    @location(1) member_7: vec2<f32>,
    @location(2) member_8: vec2<f32>,
    @location(3) member_9: vec2<f32>,
    @location(4) member_10: vec3<f32>,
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
var<private> frag_color1_: vec4<f32>;
var<private> in_color1_1: vec4<f32>;
var<private> frag_color2_: vec4<f32>;
var<private> in_color2_1: vec4<f32>;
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
        let _e48 = gl_InstanceIndex_1;
        let _e52 = unnamed.entMat[(_e48 * 2i)];
        local = _e52;
    } else {
        let _e54 = ubo.mvp;
        local = _e54;
    }
    let _e55 = local;
    mvp = _e55;
    let _e56 = mvp;
    let _e57 = in_position_1;
    unnamed_1.gl_Position = (_e56 * vec4<f32>(_e57.x, _e57.y, _e57.z, 1f));
    let _e64 = gl_InstanceIndex_1;
    let _e67 = temporalPayloads.temporalPayload[_e64];
    temporal.currentMvp = _e67.currentMvp;
    temporal.previousMvp = _e67.previousMvp;
    temporal.outcomeReserved = _e67.outcomeReserved;
    let _e74 = in_position_1;
    temporalLocalPosition = vec4<f32>(_e74.x, _e74.y, _e74.z, 1f);
    let _e80 = temporal.currentMvp;
    let _e81 = temporalLocalPosition;
    temporalCurrentClip = (_e80 * _e81);
    let _e84 = temporal.previousMvp;
    let _e85 = temporalLocalPosition;
    temporalPreviousClip = (_e84 * _e85);
    let _e89 = temporal.outcomeReserved[0u];
    temporalOutcome = _e89;
    let _e90 = in_position_1;
    let _e93 = unnamed_1.gl_Position[3u];
    shadowData = vec4<f32>(_e90.x, _e90.y, _e90.z, _e93);
    let _e98 = in_color0_1;
    frag_color0_ = _e98;
    let _e99 = in_color1_1;
    frag_color1_ = _e99;
    let _e100 = in_color2_1;
    frag_color2_ = _e100;
    let _e101 = in_tex_coord0_1;
    frag_tex_coord0_ = _e101;
    let _e102 = in_tex_coord1_1;
    frag_tex_coord1_ = _e102;
    let _e103 = in_tex_coord2_1;
    frag_tex_coord2_ = _e103;
    let _e104 = in_position_1;
    let _e106 = ubo.fogDistanceVector;
    let _e111 = ubo.fogDistanceVector[3u];
    s = (dot(_e104, _e106.xyz) + _e111);
    let _e113 = in_position_1;
    let _e115 = ubo.fogDepthVector;
    let _e120 = ubo.fogDepthVector[3u];
    t = (dot(_e113, _e115.xyz) + _e120);
    let _e124 = ubo.fogEyeT[1u];
    if (_e124 == 1f) {
        let _e126 = t;
        if (_e126 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e128 = t;
        if (_e128 < 1f) {
            t = 0.03125f;
        } else {
            let _e130 = t;
            let _e132 = t;
            let _e135 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e130) / (_e132 - _e135)));
        }
    }
    let _e141 = ubo.fogEyeT[3u];
    if (_e141 > 0f) {
        let _e143 = in_position_1;
        local_1 = _e143;
    } else {
        let _e144 = s;
        let _e145 = t;
        local_1 = vec3<f32>(_e144, _e145, 0f);
    }
    let _e147 = local_1;
    fog_tex_coord = _e147;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(1) in_color0_: vec4<f32>, @location(6) in_color1_: vec4<f32>, @location(7) in_color2_: vec4<f32>, @location(2) in_tex_coord0_: vec2<f32>, @location(3) in_tex_coord1_: vec2<f32>, @location(4) in_tex_coord2_: vec2<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_color0_1 = in_color0_;
    in_color1_1 = in_color1_;
    in_color2_1 = in_color2_;
    in_tex_coord0_1 = in_tex_coord0_;
    in_tex_coord1_1 = in_tex_coord1_;
    in_tex_coord2_1 = in_tex_coord2_;
    main_1();
    let _e31 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e31);
    let _e33 = unnamed_1.gl_Position;
    let _e34 = temporalCurrentClip;
    let _e35 = temporalPreviousClip;
    let _e36 = temporalOutcome;
    let _e37 = shadowData;
    let _e38 = frag_color0_;
    let _e39 = frag_color1_;
    let _e40 = frag_color2_;
    let _e41 = frag_tex_coord0_;
    let _e42 = frag_tex_coord1_;
    let _e43 = frag_tex_coord2_;
    let _e44 = fog_tex_coord;
    return VertexOutput(_e33, _e34, _e35, _e36, _e37, _e38, _e39, _e40, _e41, _e42, _e43, _e44);
}
