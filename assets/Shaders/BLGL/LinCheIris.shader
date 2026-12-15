shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D iris_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
    vec2 q = (UV - vec2(0.5)) * 10.0;
    float r = length(q);
    float ring = smoothstep(0.28, 0.45, r) * (1.0 - smoothstep(0.84, 0.99, r));
    // Keep the tiny catchlights in close-ups; let the mip chain take over in wider shots.
    vec2 dx = dFdx(UV), dy = dFdy(UV);
    float footprint = mix(0.30, 1.0, smoothstep(0.009, 0.023, max(length(dx), length(dy))));
    vec3 eye = textureGrad(iris_map, UV, dx * footprint, dy * footprint).rgb;
    float crown = smoothstep(-0.85, 0.48, q.y);
    vec3 stroma = eye * mix(vec3(0.71, 0.84, 0.51), vec3(1.03, 1.35, 1.40), smoothstep(0.93, 1.12, r));
    ALBEDO = stroma * (0.52 + 0.48 * crown);
    EMISSION = stroma * (0.08 + 0.24 * ring * crown) + eye * smoothstep(0.45, 0.86, eye.b);
    SPECULAR = 0.12;
    ROUGHNESS = 0.30;
    CLEARCOAT = 0.22;
    CLEARCOAT_ROUGHNESS = 0.14;
    METALLIC = 0.0;
}
