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
    @location(7) member: vec3<f32>,
    @builtin(position) gl_Position: vec4<f32>,
    @location(10) member_1: vec4<f32>,
    @location(11) member_2: vec4<f32>,
    @location(12) @interpolate(flat) member_3: u32,
    @location(0) member_4: vec4<f32>,
    @location(1) member_5: vec2<f32>,
    @location(4) member_6: vec3<f32>,
}

@id(16) override ENTITY_SSBO: i32 = 0i;
override override_type_7_: bool = (ENTITY_SSBO != 0i);

var<private> modelPosition: vec3<f32>;
var<private> in_position_1: vec3<f32>;
@group(3) @binding(0)
var<storage> unnamed: EntityMatrices;
var<private> gl_InstanceIndex_1: i32;
@group(0) @binding(0)
var<uniform> ubo: UBO;
var<private> unnamed_1: gl_PerVertex = gl_PerVertex(vec4<f32>(0f, 0f, 0f, 1f));
@group(3) @binding(1)
var<storage> temporalPayloads: TemporalPayloads;
var<private> temporalCurrentClip: vec4<f32>;
var<private> temporalPreviousClip: vec4<f32>;
var<private> temporalOutcome: u32;
var<private> frag_color0_: vec4<f32>;
var<private> in_color0_1: vec4<f32>;
var<private> in_normal_1: vec3<f32>;
var<private> frag_tex_coord0_: vec2<f32>;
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

    let _e45 = in_position_1;
    modelPosition = _e45;
    if override_type_7_ {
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
    let _e116 = in_position_1;
    let _e118 = ubo.fogDistanceVector;
    let _e123 = ubo.fogDistanceVector[3u];
    s = (dot(_e116, _e118.xyz) + _e123);
    let _e125 = in_position_1;
    let _e127 = ubo.fogDepthVector;
    let _e132 = ubo.fogDepthVector[3u];
    t = (dot(_e125, _e127.xyz) + _e132);
    let _e136 = ubo.fogEyeT[1u];
    if (_e136 == 1f) {
        let _e138 = t;
        if (_e138 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e140 = t;
        if (_e140 < 1f) {
            t = 0.03125f;
        } else {
            let _e142 = t;
            let _e144 = t;
            let _e147 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e142) / (_e144 - _e147)));
        }
    }
    let _e153 = ubo.fogEyeT[3u];
    if (_e153 > 0f) {
        let _e155 = in_position_1;
        local_1 = _e155;
    } else {
        let _e156 = s;
        let _e157 = t;
        local_1 = vec3<f32>(_e156, _e157, 0f);
    }
    let _e159 = local_1;
    fog_tex_coord = _e159;
    return;
}

@vertex
fn main(@location(0) in_position: vec3<f32>, @builtin(instance_index) gl_InstanceIndex: u32, @location(1) in_color0_: vec4<f32>, @location(5) in_normal: vec3<f32>) -> VertexOutput {
    in_position_1 = in_position;
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_color0_1 = in_color0_;
    in_normal_1 = in_normal;
    main_1();
    let _e19 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e19);
    let _e21 = modelPosition;
    let _e22 = unnamed_1.gl_Position;
    let _e23 = temporalCurrentClip;
    let _e24 = temporalPreviousClip;
    let _e25 = temporalOutcome;
    let _e26 = frag_color0_;
    let _e27 = frag_tex_coord0_;
    let _e28 = fog_tex_coord;
    return VertexOutput(_e21, _e22, _e23, _e24, _e25, _e26, _e27, _e28);
}
