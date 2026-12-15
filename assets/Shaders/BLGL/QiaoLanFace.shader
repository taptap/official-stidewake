shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
#include "LinCheSkin.shaderinc"

void fragment() {
    vec3 base = textureGrad(base_map, UV, dFdx(UV)*0.65, dFdy(UV)*0.65).rgb;
    // Blue vertex dye modulates the ponytail; warm vertex pigment replaces the baked eye.
    vec3 dye = mix(vec3(1.0), COLOR.rgb, step(COLOR.r, COLOR.b));
    vec3 pigment = mix(COLOR.rgb, base * dye, COLOR.a);
    vec3 orm = mix(vec3(1.0, 0.58, 0.0), texture(orm_map, UV).rgb, COLOR.a);
    float skin = smoothstep(0.012, 0.09, pigment.r - pigment.b) * smoothstep(0.05, 0.26, pigment.r);
    float strand = (1.0 - skin) * COLOR.a * smoothstep(0.04, 0.24, pigment.b);
    float lash = (1.0 - COLOR.a) * (1.0 - smoothstep(0.045, 0.13, pigment.r));
    float lip = COLOR.a * skin * smoothstep(0.19, 0.34, pigment.r - 1.85 * pigment.g);
    // Identify the turquoise drops before the ponytail's blue vertex tint.
    float glass = COLOR.a * smoothstep(0.13, 0.35, base.g - base.r);
    // The lid has local UVs, with the wet lower margin in the adjacent tile.
    float wet = (1.0 - COLOR.a) * step(1.5, UV.x);
    float lid = (1.0 - COLOR.a - wet) * step(0.001, UV.y) * skin;
    vec3 pores = skinPores(UV * 8.0, (skin * COLOR.a + 0.8 * lid) * smoothstep(0.075, 0.21, pigment.g));
    vec3 scatter = skinDiffusion(NORMAL, VERTEX, MAIN_LIGHT_DIRECTION, MAIN_LIGHT_COLOR, skin);
    vec3 view = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float edge = pow(1.0 - clamp(abs(dot(NORMAL, view)), 0.0, 1.0), 3.0);
    pigment *= mix(vec3(1.0), vec3(1.06, 1.0, 0.97), skin);
    pigment *= mix(vec3(1.0), vec3(1.0, 0.92, 0.91), lip);
    pigment *= mix(vec3(1.0), vec3(0.86, 0.83, 0.77), strand);
    pigment *= mix(vec3(1.0), vec3(0.86, 0.78, 0.86), glass);
    ALBEDO = pigment * (vec3(1.0) + min(scatter, vec3(0.0)));
    float roughness = mix(0.48 + 0.21 * orm.g, 0.45, skin) - 0.11 * strand - 0.12 * lip + 0.42 * pores.z;
    ROUGHNESS = mix(clamp(roughness, 0.29, 0.82), 0.16, glass + wet);
    SPECULAR = mix(0.47, 0.34 + 0.13 * lip, skin) * (1.0 - 0.87 * lash) + 0.5 * wet;
    METALLIC = orm.b * (1.0 - skin);
    AO = orm.r * (1.0 - 0.35 * smoothstep(0.04, 0.41, pores.z));
    NORMAL_MAP = mix(texture(normal_map, UV).rgb, vec3(0.5, 0.5, 1.0), lid) + vec3(pores.xy, 0.0);
    NORMAL_MAP_DEPTH = COLOR.a * mix(0.68, 0.32, skin) + 0.32 * lid;
    vec3 fill = vec3(0.13, 0.088, 0.075) * skin + vec3(0.04, 0.05, 0.08) * strand;
    vec3 ray = reflect(-view, NORMAL);
    float sky = smoothstep(0.90, 0.99, abs(ray.x)) + 0.55 * smoothstep(0.78, 1.0, -ray.y);
    EMISSION = pigment * (fill * (1.0 + 0.75 * edge) + max(scatter, vec3(0.0)))
             + vec3(0.62, 0.88, 1.0) * glass * (sky + edge);
}
