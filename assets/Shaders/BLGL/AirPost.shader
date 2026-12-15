// Weathered silk. Soft transmission from the gondola lamps under the envelope.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 season=vec3(0.,1.,0.);
varying vec3 along;
void vertex(){
    along=normalize((MODEL_MATRIX*vec4(0.,0.,1.,0.)).xyz);
}
void fragment(){
    vec4 cloth=texture(silk,UV);
    vec3 printColor=cloth.rgb;
    vec2 roll=UV*vec2(16.,32.)*6.283185;
    float seam=cloth.a-.62;
    vec3 across=cross(along,NORMAL);
    NORMAL=normalize(NORMAL+across*(.041*sin(roll.y)+seam*.28)+along*.021*sin(roll.x));
    float foot=1.-smoothstep(.12,.27,abs(UV.y-.5));
    float pool=1.-smoothstep(.019,.133,abs(abs(UV.x-.5)-.133));
    float sun=season.y*(1.-.77*season.z);
    ALBEDO=printColor*(.94+seam*.87+.031*cos(roll.y));
    EMISSION=printColor*vec3(1.,.73,.42)*(.043+.15*sun+.48*foot*pool);
    ROUGHNESS=.73-.213*season.z-.27*seam;
    METALLIC=.033;
}
