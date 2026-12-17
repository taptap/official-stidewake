// Faded vitreous enamel over the backlight in the salvaged clock.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D enamel : filter_linear_mipmap, repeat_disable;
uniform float lamp_level=1.;
void fragment(){
    vec3 plate=texture(enamel,UV).rgb;
    float halo=smoothstep(.19,.47,length(UV-.5));
    float stain=.52+.7*plate.b;
    ALBEDO=mix(vec3(.011,.015,.016),vec3(.63,.483,.28),plate.r)*stain;
    EMISSION=vec3(1.38,.741,.245)*stain*plate.r*(.63+.81*plate.g-.47*halo)*(.095+.91*lamp_level);
    ROUGHNESS=.28+.23*plate.b;
    METALLIC=.18;
}
