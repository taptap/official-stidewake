// Sector light rotating inside a fixed stack of Fresnel rings.
shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 season=vec3(0.,1.,0.);
void fragment(){
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float angle=season.x*1.37;
    float sweep=pow(abs(dot(eye.xz,vec2(cos(angle),sin(angle)))),25.);
    float ridge=fract(VERTEX.y*6.25);
    float prism=.57+.43*smoothstep(.04,.34,ridge);
    float core=pow(max(0.,dot(eye,NORMAL)),4.);
    ALBEDO=vec3(.018,.24,.36);
    EMISSION=vec3(.24,1.79,2.39)*prism*(.39+core*(1.17+6.1*sweep));
    ROUGHNESS=.119;
    METALLIC=.32;
}
