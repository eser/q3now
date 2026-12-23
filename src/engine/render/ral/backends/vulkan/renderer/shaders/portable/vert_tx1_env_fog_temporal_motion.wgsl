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
    var temporal: TemporalPayloadRecord;
    var temporalLocalPosition: vec4<f32>;
    var viewer: vec3<f32>;
    var d: f32;
    var reflected: vec2<f32>;
    var s: f32;
    var t: f32;
    var local_1: vec3<f32>;

    if override_type_5_ {
        let _e46 = gl_InstanceIndex_1;
        let _e50 = unnamed.entMat[(_e46 * 2i)];
        local = _e50;
    } else {
        let _e52 = ubo.mvp;
        local = _e52;
    }
    let _e53 = local;
    mvp = _e53;
    let _e54 = mvp;
    let _e55 = in_position_1;
    unnamed_1.gl_Position = (_e54 * vec4<f32>(_e55.x, _e55.y, _e55.z, 1f));
    let _e62 = gl_InstanceIndex_1;
    let _e65 = temporalPayloads.temporalPayload[_e62];
    temporal.currentMvp = _e65.currentMvp;
    temporal.previousMvp = _e65.previousMvp;
    temporal.outcomeReserved = _e65.outcomeReserved;
    let _e72 = in_position_1;
    temporalLocalPosition = vec4<f32>(_e72.x, _e72.y, _e72.z, 1f);
    let _e78 = temporal.currentMvp;
    let _e79 = temporalLocalPosition;
    temporalCurrentClip = (_e78 * _e79);
    let _e82 = temporal.previousMvp;
    let _e83 = temporalLocalPosition;
    temporalPreviousClip = (_e82 * _e83);
    let _e87 = temporal.outcomeReserved[0u];
    temporalOutcome = _e87;
    let _e88 = in_color0_1;
    frag_color0_ = _e88;
    let _e90 = ubo.eyePos;
    let _e92 = in_position_1;
    viewer = normalize((_e90.xyz - _e92));
    let _e95 = in_normal_1;
    let _e96 = viewer;
    d = dot(_e95, _e96);
    let _e98 = in_normal_1;
    let _e101 = d;
    let _e103 = viewer;
    reflected = (((_e98.yz * 2f) * _e101) - _e103.yz);
    let _e107 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e107 * 0.5f));
    let _e112 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e112 * 0.5f));
    let _e116 = in_tex_coord1_1;
    frag_tex_coord1_ = _e116;
    let _e117 = in_position_1;
    let _e119 = ubo.fogDistanceVector;
    let _e124 = ubo.fogDistanceVector[3u];
    s = (dot(_e117, _e119.xyz) + _e124);
    let _e126 = in_position_1;
    let _e128 = ubo.fogDepthVector;
    let _e133 = ubo.fogDepthVector[3u];
    t = (dot(_e126, _e128.xyz) + _e133);
    let _e137 = ubo.fogEyeT[1u];
    if (_e137 == 1f) {
        let _e139 = t;
        if (_e139 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e141 = t;
        if (_e141 < 1f) {
            t = 0.03125f;
        } else {
            let _e143 = t;
            let _e145 = t;
            let _e148 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e143) / (_e145 - _e148)));
        }
    }
    let _e154 = ubo.fogEyeT[3u];
    if (_e154 > 0f) {
        let _e156 = in_position_1;
        local_1 = _e156;
    } else {
        let _e157 = s;
        let _e158 = t;
        local_1 = vec3<f32>(_e157, _e158, 0f);
    }
    let _e160 = local_1;
    fog_tex_coord = _e160;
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
    let _e21 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e21);
    let _e23 = unnamed_1.gl_Position;
    let _e24 = temporalCurrentClip;
    let _e25 = temporalPreviousClip;
    let _e26 = temporalOutcome;
    let _e27 = frag_color0_;
    let _e28 = frag_tex_coord0_;
    let _e29 = frag_tex_coord1_;
    let _e30 = fog_tex_coord;
    return VertexOutput(_e23, _e24, _e25, _e26, _e27, _e28, _e29, _e30);
}
