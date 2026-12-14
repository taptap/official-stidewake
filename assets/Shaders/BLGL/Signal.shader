shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 radiance=vec3(1.,.7,.47);
void fragment(){
    vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float lens=abs(dot(view,NORMAL));
    float core=smoothstep(.0,.35,min(UV.y,1.-UV.y));
    float louvre=.80+.20*smoothstep(.07,.18,abs(fract(UV.x*11.)-.5));
    ALBEDO=radiance*.08;
    EMISSION=radiance*(.39+.83*lens)*(.54+.76*core)*louvre;
    ROUGHNESS=.168;
    METALLIC=.23;
}
