// Stencils conform to the curved panels, not a world-space projection.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){
    vec4 mark=texture(paint,UV);
    ALPHA=mark.a;
    ALPHA_SCISSOR_THRESHOLD=.36;
    ALBEDO=mark.rgb;
    EMISSION=ALBEDO*.069;
    ROUGHNESS=.395;
    METALLIC=.096;
}
