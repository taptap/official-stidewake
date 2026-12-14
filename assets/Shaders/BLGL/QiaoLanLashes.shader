shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_disabled, depth_draw_never;

void fragment() {
    float edge = abs(2.0 * UV.x - 1.0);
    ALBEDO = COLOR.rgb;
    ALPHA = COLOR.a * (1.0 - smoothstep(0.08, 1.0, edge)) * (1.0 - smoothstep(0.5, 1.0, UV.y));
}
