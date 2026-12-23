@id(1) override spread: f32 = 1f;
@id(0) override gain: f32 = 1f;

@group(0) @binding(0)
var glow: texture_2d<f32>;
@group(0) @binding(32)
var glow_sampler: sampler;
var<private> p_1: vec2<f32>;
@group(1) @binding(0)
var wide: texture_2d<f32>;
@group(1) @binding(32)
var wide_sampler: sampler;
var<private> out_color: vec4<f32>;

fn main_1() {
    var light: vec3<f32>;
    var d: vec2<f32>;
    var halo: vec3<f32>;
    var peak: f32;

    let _e27 = p_1;
    let _e28 = textureSample(glow, glow_sampler, _e27);
    light = _e28.xyz;
    if (spread > 0f) {
        let _e31 = textureDimensions(wide, 0i);
        d = (vec2(0.5f) / vec2<f32>(vec2<i32>(_e31)));
        let _e36 = p_1;
        let _e37 = d;
        let _e39 = textureSample(wide, wide_sampler, (_e36 + _e37));
        let _e41 = p_1;
        let _e42 = d;
        let _e44 = textureSample(wide, wide_sampler, (_e41 - _e42));
        let _e47 = p_1;
        let _e49 = d[0u];
        let _e51 = d[1u];
        let _e55 = textureSample(wide, wide_sampler, (_e47 + vec2<f32>(_e49, -(_e51))));
        let _e58 = p_1;
        let _e60 = d[0u];
        let _e63 = d[1u];
        let _e66 = textureSample(wide, wide_sampler, (_e58 + vec2<f32>(-(_e60), _e63)));
        halo = ((((_e39.xyz + _e44.xyz) + _e55.xyz) + _e66.xyz) * 0.25f);
        let _e71 = halo[0u];
        let _e73 = halo[1u];
        let _e75 = halo[2u];
        peak = max(_e71, max(_e73, _e75));
        let _e78 = halo;
        let _e80 = peak;
        let _e84 = light;
        light = (_e84 + (((_e78 * vec3<f32>(0.52f, 0.69f, 0.97f)) + (vec3<f32>(0.05f, 0.13f, 0.29f) * _e80)) * spread));
    }
    let _e86 = light;
    let _e87 = (_e86 * gain);
    out_color = vec4<f32>(_e87.x, _e87.y, _e87.z, 0f);
    return;
}

@fragment
fn main(@location(0) p: vec2<f32>) -> @location(0) vec4<f32> {
    p_1 = p;
    main_1();
    let _e3 = out_color;
    return _e3;
}
