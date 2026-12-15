shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_depth = 0.48;
uniform float skin_fill = 0.15;
uniform float cloth_fill = 0.12;
#include "LinCheSkin.shaderinc"

void fragment() {
    vec3 base = texture(base_map, UV).rgb;
    vec3 orm = texture(orm_map, UV).rgb;
    // Exposed skin shares the suit atlas with ivory knit, red canvas and hardware.
    float skin = smoothstep(0.04, 0.135, base.r - 1.22 * base.g) * smoothstep(0.05, 0.16, base.g);
    skin *= (1.0 - smoothstep(0.64, 0.82, orm.g)) * (1.0 - smoothstep(0.20, 0.46, orm.b));
    float fabric = smoothstep(0.64, 0.82, orm.g) * (1.0 - smoothstep(0.12, 0.36, orm.b));
    float knit = fabric * smoothstep(0.08, 0.23, base.g);
    float canvas = fabric * smoothstep(0.065, 0.18, base.r - 1.5 * base.g);
    vec3 scatter = skinDiffusion(NORMAL, VERTEX, MAIN_LIGHT_DIRECTION, MAIN_LIGHT_COLOR, skin);
    vec3 pores = skinPores(UV * 44.0, skin);
    vec3 pigment = base * COLOR.rgb * mix(vec3(1.0), vec3(1.0, 1.04, 1.05), skin);
    pigment *= vec3(1.0 + canvas * 0.18) + knit * vec3(0.22, 0.30, 0.35);
    ALBEDO = pigment * (vec3(1.0) + min(scatter, vec3(0.0)));
    ROUGHNESS = mix(orm.g * COLOR.a, 0.52 + 0.25 * (orm.g - 0.48), skin) + pores.z * 0.41;
    SPECULAR = mix(0.5, 0.34, skin);
    METALLIC = orm.b * (1.0 - skin);
    AO = orm.r;
    NORMAL_MAP = texture(normal_map, UV).rgb + vec3(pores.xy, 0.0);
    NORMAL_MAP_DEPTH = mix(normal_depth, 0.19, skin);
    // Keep the warm bounce at dusk, but let the blue night light model the arms.
    vec3 view = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float edge = pow(1.0 - clamp(abs(dot(NORMAL, view)), 0.0, 1.0), 3.0);
    float bounce = mix(0.48, 1.0, smoothstep(0.7, 3.0, MAIN_LIGHT_COLOR.r));
    vec3 fill = vec3(1.0, 0.75, 0.68) * skin * skin_fill * (1.0 + 0.36 * edge);
    fill += vec3(1.0, 1.03, 1.07) * cloth_fill * (knit + 0.54 * canvas);
    EMISSION = pigment * (fill * bounce + max(scatter, vec3(0.0)));
}
