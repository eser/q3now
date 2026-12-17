struct BoneMatrices {
    boneMats: array<vec4<f32>, 384>,
    mvp: mat4x4<f32>,
    eyePbr: vec4<f32>,
    lightDir: vec4<f32>,
    ambient: vec4<f32>,
    directed: vec4<f32>,
}

struct gl_PerVertex {
    @builtin(position) gl_Position: vec4<f32>,
}

struct VertexOutput {
    @builtin(position) gl_Position: vec4<f32>,
    @location(3) member: vec3<f32>,
    @location(4) @interpolate(flat) member_1: vec4<f32>,
    @location(7) @interpolate(flat) member_2: vec3<f32>,
    @location(5) @interpolate(flat) member_3: vec3<f32>,
    @location(6) @interpolate(flat) member_4: vec3<f32>,
    @location(0) member_5: vec2<f32>,
    @location(1) member_6: vec3<f32>,
    @location(2) member_7: vec4<f32>,
}

@group(0) @binding(0)
var<uniform> unnamed: BoneMatrices;
var<private> in_bone_weights_1: vec4<f32>;
var<private> in_bone_indices_1: vec4<u32>;
var<private> in_position_1: vec3<f32>;
var<private> in_normal_1: vec3<f32>;
var<private> in_tangent_1: vec4<f32>;
var<private> unnamed_1: gl_PerVertex = gl_PerVertex(vec4<f32>(0f, 0f, 0f, 1f));
var<private> viewVector: vec3<f32>;
var<private> lightPbr: vec4<f32>;
var<private> paintTint: vec3<f32>;
var<private> ambientGrid: vec3<f32>;
var<private> directedGrid: vec3<f32>;
var<private> frag_tex_coord: vec2<f32>;
var<private> in_tex_coord_1: vec2<f32>;
var<private> frag_normal: vec3<f32>;
var<private> frag_tangent: vec4<f32>;

fn transformNormalByBone_u0028_u1_u003b_vf3_u003b(idx: ptr<function, u32>, n: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e32 = (*idx);
    let _e37 = unnamed.boneMats[((_e32 * 3u) + 0u)];
    let _e39 = (*n);
    let _e41 = (*idx);
    let _e46 = unnamed.boneMats[((_e41 * 3u) + 1u)];
    let _e48 = (*n);
    let _e50 = (*idx);
    let _e55 = unnamed.boneMats[((_e50 * 3u) + 2u)];
    let _e57 = (*n);
    return vec3<f32>(dot(_e37.xyz, _e39), dot(_e46.xyz, _e48), dot(_e55.xyz, _e57));
}

fn transformByBone_u0028_u1_u003b_vf3_u003b(idx_1: ptr<function, u32>, v: ptr<function, vec3<f32>>) -> vec3<f32> {
    let _e32 = (*idx_1);
    let _e37 = unnamed.boneMats[((_e32 * 3u) + 0u)];
    let _e38 = (*v);
    let _e44 = (*idx_1);
    let _e49 = unnamed.boneMats[((_e44 * 3u) + 1u)];
    let _e50 = (*v);
    let _e56 = (*idx_1);
    let _e61 = unnamed.boneMats[((_e56 * 3u) + 2u)];
    let _e62 = (*v);
    return vec3<f32>(dot(_e37, vec4<f32>(_e38.x, _e38.y, _e38.z, 1f)), dot(_e49, vec4<f32>(_e50.x, _e50.y, _e50.z, 1f)), dot(_e61, vec4<f32>(_e62.x, _e62.y, _e62.z, 1f)));
}

fn main_1() {
    var pos: vec3<f32>;
    var nrm: vec3<f32>;
    var tan_: vec3<f32>;
    var param: u32;
    var param_1: vec3<f32>;
    var param_2: u32;
    var param_3: vec3<f32>;
    var param_4: u32;
    var param_5: vec3<f32>;
    var param_6: u32;
    var param_7: vec3<f32>;
    var param_8: u32;
    var param_9: vec3<f32>;
    var param_10: u32;
    var param_11: vec3<f32>;
    var param_12: u32;
    var param_13: vec3<f32>;
    var param_14: u32;
    var param_15: vec3<f32>;
    var param_16: u32;
    var param_17: vec3<f32>;
    var param_18: u32;
    var param_19: vec3<f32>;
    var param_20: u32;
    var param_21: vec3<f32>;
    var param_22: u32;
    var param_23: vec3<f32>;

    pos = vec3<f32>(0f, 0f, 0f);
    nrm = vec3<f32>(0f, 0f, 0f);
    tan_ = vec3<f32>(0f, 0f, 0f);
    let _e58 = in_bone_weights_1[0u];
    let _e60 = in_bone_indices_1[0u];
    param = _e60;
    let _e61 = in_position_1;
    param_1 = _e61;
    let _e62 = transformByBone_u0028_u1_u003b_vf3_u003b((&param), (&param_1));
    let _e64 = pos;
    pos = (_e64 + (_e62 * _e58));
    let _e67 = in_bone_weights_1[0u];
    let _e69 = in_bone_indices_1[0u];
    param_2 = _e69;
    let _e70 = in_normal_1;
    param_3 = _e70;
    let _e71 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_2), (&param_3));
    let _e73 = nrm;
    nrm = (_e73 + (_e71 * _e67));
    let _e76 = in_bone_weights_1[0u];
    let _e78 = in_bone_indices_1[0u];
    param_4 = _e78;
    let _e79 = in_tangent_1;
    param_5 = _e79.xyz;
    let _e81 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_4), (&param_5));
    let _e83 = tan_;
    tan_ = (_e83 + (_e81 * _e76));
    let _e86 = in_bone_weights_1[1u];
    if (_e86 > 0f) {
        let _e89 = in_bone_weights_1[1u];
        let _e91 = in_bone_indices_1[1u];
        param_6 = _e91;
        let _e92 = in_position_1;
        param_7 = _e92;
        let _e93 = transformByBone_u0028_u1_u003b_vf3_u003b((&param_6), (&param_7));
        let _e95 = pos;
        pos = (_e95 + (_e93 * _e89));
        let _e98 = in_bone_weights_1[1u];
        let _e100 = in_bone_indices_1[1u];
        param_8 = _e100;
        let _e101 = in_normal_1;
        param_9 = _e101;
        let _e102 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_8), (&param_9));
        let _e104 = nrm;
        nrm = (_e104 + (_e102 * _e98));
        let _e107 = in_bone_weights_1[1u];
        let _e109 = in_bone_indices_1[1u];
        param_10 = _e109;
        let _e110 = in_tangent_1;
        param_11 = _e110.xyz;
        let _e112 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_10), (&param_11));
        let _e114 = tan_;
        tan_ = (_e114 + (_e112 * _e107));
    }
    let _e117 = in_bone_weights_1[2u];
    if (_e117 > 0f) {
        let _e120 = in_bone_weights_1[2u];
        let _e122 = in_bone_indices_1[2u];
        param_12 = _e122;
        let _e123 = in_position_1;
        param_13 = _e123;
        let _e124 = transformByBone_u0028_u1_u003b_vf3_u003b((&param_12), (&param_13));
        let _e126 = pos;
        pos = (_e126 + (_e124 * _e120));
        let _e129 = in_bone_weights_1[2u];
        let _e131 = in_bone_indices_1[2u];
        param_14 = _e131;
        let _e132 = in_normal_1;
        param_15 = _e132;
        let _e133 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_14), (&param_15));
        let _e135 = nrm;
        nrm = (_e135 + (_e133 * _e129));
        let _e138 = in_bone_weights_1[2u];
        let _e140 = in_bone_indices_1[2u];
        param_16 = _e140;
        let _e141 = in_tangent_1;
        param_17 = _e141.xyz;
        let _e143 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_16), (&param_17));
        let _e145 = tan_;
        tan_ = (_e145 + (_e143 * _e138));
    }
    let _e148 = in_bone_weights_1[3u];
    if (_e148 > 0f) {
        let _e151 = in_bone_weights_1[3u];
        let _e153 = in_bone_indices_1[3u];
        param_18 = _e153;
        let _e154 = in_position_1;
        param_19 = _e154;
        let _e155 = transformByBone_u0028_u1_u003b_vf3_u003b((&param_18), (&param_19));
        let _e157 = pos;
        pos = (_e157 + (_e155 * _e151));
        let _e160 = in_bone_weights_1[3u];
        let _e162 = in_bone_indices_1[3u];
        param_20 = _e162;
        let _e163 = in_normal_1;
        param_21 = _e163;
        let _e164 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_20), (&param_21));
        let _e166 = nrm;
        nrm = (_e166 + (_e164 * _e160));
        let _e169 = in_bone_weights_1[3u];
        let _e171 = in_bone_indices_1[3u];
        param_22 = _e171;
        let _e172 = in_tangent_1;
        param_23 = _e172.xyz;
        let _e174 = transformNormalByBone_u0028_u1_u003b_vf3_u003b((&param_22), (&param_23));
        let _e176 = tan_;
        tan_ = (_e176 + (_e174 * _e169));
    }
    let _e179 = unnamed.mvp;
    let _e180 = pos;
    unnamed_1.gl_Position = (_e179 * vec4<f32>(_e180.x, _e180.y, _e180.z, 1f));
    let _e188 = unnamed.eyePbr;
    let _e190 = pos;
    viewVector = (_e188.xyz - _e190);
    let _e193 = unnamed.lightDir;
    let _e194 = _e193.xyz;
    let _e197 = unnamed.eyePbr[3u];
    lightPbr = vec4<f32>(_e194.x, _e194.y, _e194.z, _e197);
    let _e204 = unnamed.lightDir[3u];
    let _e207 = unnamed.ambient[3u];
    let _e210 = unnamed.directed[3u];
    paintTint = vec3<f32>(_e204, _e207, _e210);
    let _e213 = unnamed.ambient;
    ambientGrid = _e213.xyz;
    let _e216 = unnamed.directed;
    directedGrid = _e216.xyz;
    let _e218 = in_tex_coord_1;
    frag_tex_coord = _e218;
    let _e219 = nrm;
    frag_normal = normalize(_e219);
    let _e221 = tan_;
    let _e222 = normalize(_e221);
    let _e224 = in_tangent_1[3u];
    frag_tangent = vec4<f32>(_e222.x, _e222.y, _e222.z, _e224);
    return;
}

@vertex
fn main(@location(4) in_bone_weights: vec4<f32>, @location(5) in_bone_indices: vec4<u32>, @location(0) in_position: vec3<f32>, @location(1) in_normal: vec3<f32>, @location(3) in_tangent: vec4<f32>, @location(2) in_tex_coord: vec2<f32>) -> VertexOutput {
    in_bone_weights_1 = in_bone_weights;
    in_bone_indices_1 = in_bone_indices;
    in_position_1 = in_position;
    in_normal_1 = in_normal;
    in_tangent_1 = in_tangent;
    in_tex_coord_1 = in_tex_coord;
    main_1();
    let _e23 = unnamed_1.gl_Position.y;
    unnamed_1.gl_Position.y = -(_e23);
    let _e25 = unnamed_1.gl_Position;
    let _e26 = viewVector;
    let _e27 = lightPbr;
    let _e28 = paintTint;
    let _e29 = ambientGrid;
    let _e30 = directedGrid;
    let _e31 = frag_tex_coord;
    let _e32 = frag_normal;
    let _e33 = frag_tangent;
    return VertexOutput(_e25, _e26, _e27, _e28, _e29, _e30, _e31, _e32, _e33);
}
