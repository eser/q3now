struct FlashBloomBlock {
    exposure: array<vec4<f32>, 4>,
    centerScale: vec4<f32>,
    tintPower: vec4<f32>,
}

@id(5) override extract_mode: i32 = 0i;
override override_type_9_: bool = (extract_mode == 1i);
@id(3) override threshold: f32 = 0.32f;
override override_type_9_1: bool = (extract_mode == 2i);

@group(0) @binding(0)
var texture0_: texture_2d<f32>;
@group(0) @binding(32)
var texture0_sampler: sampler;
var<private> frag_tex_coord_1: vec2<f32>;
@group(2) @binding(0)
var<uniform> fx: FlashBloomBlock;
var<private> out_color: vec4<f32>;

fn main_1() {
    var base: vec3<f32>;
    var m: f32;
    var over: f32;
    var excess: vec3<f32>;
    var m_1: f32;
    var over_1: f32;
    var d: vec2<f32>;
    var mask: f32;

    let _e33 = frag_tex_coord_1;
    let _e34 = textureSample(texture0_, texture0_sampler, _e33);
    base = _e34.xyz;
    if override_type_9_ {
        let _e36 = base;
        m = dot(_e36, vec3<f32>(0.33333334f, 0.33333334f, 0.33333334f));
        let _e38 = m;
        over = max((_e38 - threshold), 0f);
        let _e41 = base;
        let _e42 = over;
        let _e43 = m;
        excess = (_e41 * (_e42 / max(_e43, 0.00001f)));
    } else {
        if override_type_9_1 {
            let _e47 = base;
            m_1 = dot(vec3<f32>(0.2126f, 0.7152f, 0.0722f), _e47);
            let _e49 = m_1;
            over_1 = max((_e49 - threshold), 0f);
            let _e52 = base;
            let _e53 = over_1;
            let _e54 = m_1;
            excess = (_e52 * (_e53 / max(_e54, 0.00001f)));
        } else {
            let _e58 = base;
            excess = max((_e58 - vec3(threshold)), vec3<f32>(0f, 0f, 0f));
        }
    }
    let _e64 = fx.centerScale[2u];
    if (_e64 > 0f) {
        let _e66 = frag_tex_coord_1;
        let _e68 = fx.centerScale;
        let _e72 = fx.centerScale;
        d = ((_e66 - _e68.xy) * _e72.zw);
        let _e75 = d;
        let _e76 = d;
        let _e82 = fx.tintPower[3u];
        mask = pow(max((1f - dot(_e75, _e76)), 0f), _e82);
        let _e85 = fx.tintPower;
        let _e87 = mask;
        let _e90 = excess;
        excess = (_e90 * mix(vec3<f32>(1f, 1f, 1f), _e85.xyz, vec3(_e87)));
    }
    let _e92 = excess;
    out_color = vec4<f32>(_e92.x, _e92.y, _e92.z, 1f);
    return;
}

@fragment
fn main(@location(0) frag_tex_coord: vec2<f32>) -> @location(0) vec4<f32> {
    frag_tex_coord_1 = frag_tex_coord;
    main_1();
    let _e3 = out_color;
    return _e3;
}
