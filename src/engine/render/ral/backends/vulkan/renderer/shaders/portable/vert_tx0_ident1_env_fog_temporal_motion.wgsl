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
@group(3) @binding(1)
var<storage> temporalPayloads: TemporalPayloads;
var<private> temporalCurrentClip: vec4<f32>;
var<private> temporalPreviousClip: vec4<f32>;
var<private> temporalOutcome: u32;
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

    if override_type_5_ {
        let _e42 = gl_InstanceIndex_1;
        let _e46 = unnamed.entMat[(_e42 * 2i)];
        local = _e46;
    } else {
        let _e48 = ubo.mvp;
        local = _e48;
    }
    let _e49 = local;
    mvp = _e49;
    let _e50 = mvp;
    let _e51 = in_position_1;
    unnamed_1.gl_Position = (_e50 * vec4<f32>(_e51.x, _e51.y, _e51.z, 1f));
    let _e58 = gl_InstanceIndex_1;
    let _e61 = temporalPayloads.temporalPayload[_e58];
    temporal.currentMvp = _e61.currentMvp;
    temporal.previousMvp = _e61.previousMvp;
    temporal.outcomeReserved = _e61.outcomeReserved;
    let _e68 = in_position_1;
    temporalLocalPosition = vec4<f32>(_e68.x, _e68.y, _e68.z, 1f);
    let _e74 = temporal.currentMvp;
    let _e75 = temporalLocalPosition;
    temporalCurrentClip = (_e74 * _e75);
    let _e78 = temporal.previousMvp;
    let _e79 = temporalLocalPosition;
    temporalPreviousClip = (_e78 * _e79);
    let _e83 = temporal.outcomeReserved[0u];
    temporalOutcome = _e83;
    let _e85 = ubo.eyePos;
    let _e87 = in_position_1;
    viewer = normalize((_e85.xyz - _e87));
    let _e90 = in_normal_1;
    let _e91 = viewer;
    d = dot(_e90, _e91);
    let _e93 = in_normal_1;
    let _e96 = d;
    let _e98 = viewer;
    reflected = (((_e93.yz * 2f) * _e96) - _e98.yz);
    let _e102 = reflected[0u];
    frag_tex_coord0_[0u] = (0.5f + (_e102 * 0.5f));
    let _e107 = reflected[1u];
    frag_tex_coord0_[1u] = (0.5f - (_e107 * 0.5f));
    let _e111 = in_position_1;
    let _e113 = ubo.fogDistanceVector;
    let _e118 = ubo.fogDistanceVector[3u];
    s = (dot(_e111, _e113.xyz) + _e118);
    let _e120 = in_position_1;
    let _e122 = ubo.fogDepthVector;
    let _e127 = ubo.fogDepthVector[3u];
    t = (dot(_e120, _e122.xyz) + _e127);
    let _e131 = ubo.fogEyeT[1u];
    if (_e131 == 1f) {
        let _e133 = t;
        if (_e133 < 0f) {
            t = 0.03125f;
        } else {
            t = 0.96875f;
        }
    } else {
        let _e135 = t;
        if (_e135 < 1f) {
            t = 0.03125f;
        } else {
            let _e137 = t;
            let _e139 = t;
            let _e142 = ubo.fogEyeT[0u];
            t = (0.03125f + ((0.9375f * _e137) / (_e139 - _e142)));
        }
    }
    let _e148 = ubo.fogEyeT[3u];
    if (_e148 > 0f) {
        let _e150 = in_position_1;
        local_1 = _e150;
    } else {
        let _e151 = s;
        let _e152 = t;
        local_1 = vec3<f32>(_e151, _e152, 0f);
    }
    let _e154 = local_1;
    fog_tex_coord = _e154;
    return;
}

@vertex
fn main(@builtin(instance_index) gl_InstanceIndex: u32, @location(0) in_position: vec3<f32>, @location(5) in_normal: vec3<f32>) -> VertexOutput {
    gl_InstanceIndex_1 = i32(gl_InstanceIndex);
    in_position_1 = in_position;
    in_normal_1 = in_normal;
    main_1();
    let _e15 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e15);
    let _e17 = unnamed_1.gl_Position;
    let _e18 = temporalCurrentClip;
    let _e19 = temporalPreviousClip;
    let _e20 = temporalOutcome;
    let _e21 = frag_tex_coord0_;
    let _e22 = fog_tex_coord;
    return VertexOutput(_e17, _e18, _e19, _e20, _e21, _e22);
}
