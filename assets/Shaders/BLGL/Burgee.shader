shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 season=vec3(.0,1.,.0);
varying float billow;
void vertex(){
    float fly=max(0.,(UV.x-.001465)*2.);
    float phase=fly*8.3-season.x*(5.76+season.z*3.21)+UV.y*3.;
    billow=sin(phase)+.31*sin(phase*1.78);
    VERTEX.z+=fly*billow*(.14+.055*season.z);
    VERTEX.y+=fly*(.077*cos(phase)+.038*billow);
}
void fragment(){
    vec3 dye=texture(paint,UV).rgb;
    ALBEDO=dye*(.83+.18*billow);
    EMISSION=ALBEDO*vec3(1.,.77,.48)*(.14+.36*season.y*(1.-season.z));
    ROUGHNESS=.76-.32*season.z;
    METALLIC=0.;
}
