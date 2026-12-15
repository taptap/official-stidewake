shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
#include "LinCheSkin.shaderinc"

void fragment() {
    // The moving lids have vertex pigment, but share the skin BRDF at the socket.
    vec3 base = mix(COLOR.rgb, textureGrad(base_map, UV, dFdx(UV)*0.65, dFdy(UV)*0.65).rgb, COLOR.a);
    vec3 orm = mix(vec3(1.0, 0.58, 0.0), texture(orm_map, UV).rgb, COLOR.a);
    float skin = smoothstep(0.015, 0.10, base.g) * smoothstep(0.09, 0.35, base.r);
    float hair = smoothstep(0.62, 0.72, orm.g) * (1.0 - skin);
    float lash = (1.0 - COLOR.a) * (1.0 - smoothstep(0.035, 0.15, base.r));
    vec3 view = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float edge = pow(1.0 - clamp(abs(dot(NORMAL, view)), 0.0, 1.0), 3.0);
    vec3 pigment = base * mix(vec3(1.0), vec3(1.0, 1.14, 1.19), skin);
    float flush = COLOR.a * (1.0 - smoothstep(0.02, 0.23, base.g)) * smoothstep(0.32, 0.50, base.r) * (1.0 - orm.b) * (1.0 - hair);
    pigment += vec3(0.0, 0.034, 0.018) * flush;
    float dermis = skin * (1.0 - lash) * (1.0 - smoothstep(0.12, 0.35, orm.b));
    vec3 scatter = skinDiffusion(NORMAL, VERTEX, MAIN_LIGHT_DIRECTION, MAIN_LIGHT_COLOR, dermis);
    vec3 pores = skinPores(UV * 16.0, dermis * COLOR.a * smoothstep(0.08, 0.19, base.g));
    ALBEDO = pigment * (vec3(1.0 + 0.43 * hair) + min(scatter, vec3(0.0)));
    ROUGHNESS = mix(orm.g * 0.93, 0.60 + 0.22 * (orm.g - 0.58), skin) - hair * 0.055 + 0.18 * lash + 0.41 * pores.z;
    SPECULAR = mix(0.46, 0.235, skin) * (1.0 - 0.83 * lash);
    METALLIC = orm.b;
    AO = orm.r * (1.0 - 0.18 * smoothstep(0.10, 0.47, pores.z));
    NORMAL_MAP = texture(normal_map, UV).rgb + vec3(pores.xy, 0.0);
    NORMAL_MAP_DEPTH = COLOR.a * mix(0.38, 0.19, skin);
    // Broad window reflections slide across the red visor as the pilot turns.
    vec3 ray = reflect(-view, NORMAL);
    float glass = smoothstep(0.25, 0.58, orm.b) * (1.0 - smoothstep(0.24, 0.42, orm.g));
    float band = dot(vec2(abs(ray.x), ray.z), vec2(0.984, -0.178)) / max(0.01, length(ray.xz));
    float strip = smoothstep(0.955, 0.998, band) * (1.0 - smoothstep(0.50, 0.90, abs(ray.y)));
    vec3 window = mix(vec3(1.0, 0.74, 0.55), vec3(0.58, 0.77, 1.0), step(0.0, ray.x));
    vec3 fill = skin * vec3(0.15, 0.13, 0.12) * (1.0 + 0.8 * edge);
    EMISSION = pigment * (fill + max(scatter, vec3(0.0))) + glass * window * strip * 2.9;
}
