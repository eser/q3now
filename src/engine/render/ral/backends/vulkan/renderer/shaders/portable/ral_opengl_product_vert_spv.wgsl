struct ProductDraw {
    viewOriginDrawSpace: vec4<f32>,
    viewForward: vec4<f32>,
    viewLeft: vec4<f32>,
    viewUp: vec4<f32>,
    projectionLightmap: vec4<f32>,
    viewportAlpha: vec4<f32>,
    atmosphereEyeDensity: vec4<f32>,
    atmosphereColorVisibility: vec4<f32>,
    atmosphereHeightSky: vec4<f32>,
    atmosphereFroxelGrid: vec4<u32>,
    localSh: array<vec4<f32>, 4>,
    staticLighting: vec4<u32>,
    emissiveRadiance: vec4<f32>,
}

struct gl_PerVertex {
    @builtin(position) gl_Position: vec4<f32>,
    gl_PointSize: f32,
    gl_ClipDistance: array<f32, 1>,
    gl_CullDistance: array<f32, 1>,
}

struct ProductMaterialFactors {
    baseColor: vec4<f32>,
    factors: vec4<f32>,
    beamStartColor: vec4<f32>,
    beamEndColor: vec4<f32>,
    beamScaleOffset: vec4<f32>,
    beamFlags: vec4<u32>,
    directLights: array<vec4<f32>, 12>,
}

struct VertexOutput {
    @builtin(position) gl_Position: vec4<f32>,
    @location(0) member: vec2<f32>,
    @location(1) member_1: vec2<f32>,
    @location(2) member_2: vec4<f32>,
    @location(3) member_3: vec3<f32>,
    @location(4) member_4: vec3<f32>,
}

@group(0) @binding(0)
var<uniform> productDraw: ProductDraw;
var<private> unnamed: gl_PerVertex = gl_PerVertex(vec4<f32>(0f, 0f, 0f, 1f), 1f, array<f32, 1>(), array<f32, 1>());
var<private> in_position_1: vec3<f32>;
var<private> texCoord: vec2<f32>;
var<private> in_tex_coord_1: vec2<f32>;
var<private> lightmapCoord: vec2<f32>;
var<private> in_lightmap_coord_1: vec2<f32>;
var<private> color: vec4<f32>;
var<private> in_color_1: vec4<f32>;
@group(2) @binding(1)
var<uniform> productMaterial: ProductMaterialFactors;
var<private> worldPosition: vec3<f32>;
var<private> worldNormal: vec3<f32>;
var<private> in_normal_1: vec3<f32>;

fn main_1() {
    var delta: vec3<f32>;
    var forward: f32;
    var phi_130_: bool;

    let _e34 = productDraw.viewOriginDrawSpace[3u];
    if (_e34 >= 0.5f) {
        let _e37 = in_position_1[0u];
        let _e40 = productDraw.viewportAlpha[0u];
        let _e45 = in_position_1[1u];
        let _e48 = productDraw.viewportAlpha[1u];
        unnamed.gl_Position = vec4<f32>((((_e37 / _e40) * 2f) - 1f), (1f - ((_e45 / _e48) * 2f)), 0f, 1f);
    } else {
        let _e54 = in_position_1;
        let _e56 = productDraw.viewOriginDrawSpace;
        delta = (_e54 - _e56.xyz);
        let _e59 = delta;
        let _e61 = productDraw.viewForward;
        forward = dot(_e59, _e61.xyz);
        let _e64 = delta;
        let _e66 = productDraw.viewLeft;
        let _e72 = productDraw.projectionLightmap[0u];
        let _e74 = delta;
        let _e76 = productDraw.viewUp;
        let _e81 = productDraw.projectionLightmap[1u];
        let _e83 = forward;
        let _e86 = productDraw.projectionLightmap[2u];
        let _e88 = forward;
        unnamed.gl_Position = vec4<f32>((-(dot(_e64, _e66.xyz)) * _e72), (dot(_e74, _e76.xyz) * _e81), (_e83 - _e86), _e88);
    }
    let _e91 = in_tex_coord_1;
    texCoord = _e91;
    let _e92 = in_lightmap_coord_1;
    lightmapCoord = _e92;
    let _e93 = in_color_1;
    color = _e93;
    let _e96 = productDraw.atmosphereHeightSky[3u];
    let _e97 = (_e96 < 0.5f);
    phi_130_ = _e97;
    if _e97 {
        let _e100 = productMaterial.beamFlags[0u];
        phi_130_ = (_e100 != 0u);
    }
    let _e103 = phi_130_;
    if _e103 {
        let _e105 = productMaterial.beamStartColor;
        let _e107 = productMaterial.beamEndColor;
        let _e109 = in_tex_coord_1[0u];
        color = mix(_e105, _e107, vec4(_e109));
        let _e112 = in_tex_coord_1;
        let _e114 = productMaterial.beamScaleOffset;
        let _e118 = productMaterial.beamScaleOffset;
        texCoord = ((_e112 * _e114.xy) + _e118.zw);
    }
    let _e121 = in_position_1;
    worldPosition = _e121;
    let _e122 = in_normal_1;
    worldNormal = normalize(_e122);
    return;
}

@vertex
fn main(@location(0) in_position: vec3<f32>, @location(1) in_tex_coord: vec2<f32>, @location(2) in_lightmap_coord: vec2<f32>, @location(3) in_color: vec4<f32>, @location(4) in_normal: vec3<f32>) -> VertexOutput {
    in_position_1 = in_position;
    in_tex_coord_1 = in_tex_coord;
    in_lightmap_coord_1 = in_lightmap_coord;
    in_color_1 = in_color;
    in_normal_1 = in_normal;
    main_1();
    let _e18 = unnamed.gl_Position.y;
    unnamed.gl_Position.y = -(_e18);
    let _e20 = unnamed.gl_Position;
    let _e21 = texCoord;
    let _e22 = lightmapCoord;
    let _e23 = color;
    let _e24 = worldPosition;
    let _e25 = worldNormal;
    return VertexOutput(_e20, _e21, _e22, _e23, _e24, _e25);
}
