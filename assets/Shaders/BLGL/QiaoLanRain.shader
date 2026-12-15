shader_type spatial;
render_mode shading_model_pbr, blend_mix, cull_back, depth_draw_never;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
    vec3 base = texture(base_map, UV).rgb;
    vec3 view = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float edge = 1.0 - clamp(abs(dot(NORMAL, view)), 0.0, 1.0);
    float piping = smoothstep(0.09, 0.24, base.b - base.r);
    ALBEDO = base * vec3(0.83, 0.97, 1.0);
    NORMAL_MAP = texture(normal_map, UV).rgb;
    NORMAL_MAP_DEPTH = 0.69;
    ROUGHNESS = 0.31 + 0.18 * piping;
    SPECULAR = 0.39;
    METALLIC = 0.0;
    EMISSION = base * vec3(0.12, 0.16, 0.21);
    ALPHA = mix(0.74 + 0.25 * edge, 1.0, piping);
}
