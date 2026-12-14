shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform float enamel = 0.0;

void fragment() {
    // Negative V runs down the mouth lining, positive V out to the lip edge.
    float center = 1.0 - smoothstep(0.0, 0.88, abs(UV.x));
    float lip = smoothstep(0.46, 1.0, UV.y);
    float bounce = smoothstep(0.44, 0.79, -UV.y) + smoothstep(0.0, 0.44, UV.y) * 0.6;
    vec3 velvet = COLOR.rgb * mix(vec3(0.05, 0.09, 0.09), vec3(1.64, 2.57, 2.06), lip * lip * (0.34 + 0.66 * center));
    float groove = 1.0 - smoothstep(0.0, 0.12, abs(fract(UV.x * 3.04 + 0.5) - 0.5));
    float shade = (0.28 + 0.69 * smoothstep(0.56, 0.95, UV.y)) * (1.0 - 0.62 * UV.x * UV.x) * (1.0 - 0.19 * groove);
    vec3 ivory = COLOR.rgb * vec3(1.07, 1.22, 1.28) * shade;
    ALBEDO = mix(velvet, ivory, enamel);
    EMISSION = (1.0 - enamel) * (vec3(0.013, 0.002, 0.003) + vec3(0.043, 0.006, 0.008) * bounce * center);
    ROUGHNESS = mix(0.94, 0.48, enamel);
    SPECULAR = mix(0.01, 0.20, enamel);
    METALLIC = 0.0;
}
