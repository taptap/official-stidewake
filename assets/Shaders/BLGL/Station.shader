// Lettering behind the port's enamelled rescue lightbox.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D enamel : filter_linear_mipmap, repeat_disable;
void fragment(){
    vec3 plate=texture(enamel,UV).rgb;
    vec3 shell=vec3(.41,.025,.006)*(.46+.93*plate.b);
    ALBEDO=mix(shell,vec3(1.,.84,.41),plate.r);
    EMISSION=shell*.17+vec3(2.06,1.17,.38)*plate.r*plate.r+vec3(.69,.12,.012)*plate.g;
    ROUGHNESS=.25+.33*plate.b;
    METALLIC=.32*(1.-plate.r);
}
