shader_type spatial;
render_mode shading_model_pbr, cull_disabled;

// Thin windblown strands catch the two rear strip lights.
void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = COLOR.a;
    SPECULAR = 0.53;
    METALLIC = 0.0;
}
