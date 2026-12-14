// Shape baked offline by TextureGen; weather and particle tint remain dynamic.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;

uniform float rain_level = 0.0;
uniform sampler2D rain_tex : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
    vec4 rain = texture(rain_tex, UV);
    float streak = rain.a;
    ALBEDO = rain.rgb * vec3(0.55, 0.6, 0.7) * rain_level * streak * COLOR.rgb;
    ALPHA = streak * COLOR.a;
}
