shader_type spatial;
render_mode shading_model_unlit, blend_add, cull_disabled, depth_draw_never;
uniform float elapsed=0.;
varying vec3 body;
varying float pulse;
void vertex(){
    body=VERTEX;
    float phase=elapsed*2.814+(MODEL_MATRIX*vec4(0.,0.,0.,1.)).x*.67;
    pulse=.5+.5*sin(phase);
    float skirt=max(.0,-VERTEX.y);
    VERTEX.xz*=.86+.175*sin(phase+VERTEX.y*2.);
    VERTEX.x+=.178*sin(phase+VERTEX.y*2.7)*skirt;
    VERTEX.z+=.161*cos(phase+VERTEX.y*3.7)*skirt;
    VERTEX.y+=.136*cos(phase)+.243*pulse*max(0.,VERTEX.y);
}
void fragment(){
    float a=atan(body.z,body.x);
    float r=length(body.xz);
    float rib=pow(abs(cos(8.*a+.32*sin(17.*r))),24.);
    float edge=exp(-abs(body.y+.106-.042*cos(16.*a))*63.);
    float lace=pow(.5+.5*cos(96.*a-7.*r),5.);
    float fold=.5+.5*cos(r*93.+.56*sin(a*16.));
    float petal=exp(-abs(r-.17-.158*abs(sin(2.*a)))*44.);
    float bell=.055+.39*rib+.91*edge+.056*fold+.32*lace*edge+.55*petal;
    vec3 hue=mix(vec3(.046,.614,.874),vec3(.712,.151,.482),smoothstep(.11,.58,body.y));
    float d=length(VERTEX-CAMERA_POSITION_WORLD);
    float fade=smoothstep(.64,2.97,d)*(1.-smoothstep(15.,32.,d));
    float impulse=pow(.5+.5*cos(7.2*body.y-elapsed*3.1+3.*a),5.);
    vec3 silk=mix(vec3(.37,.094,.518),vec3(.091,.571,.716),smoothstep(.32,.55,r));
    vec3 skirt=silk*(.28+.51*impulse)*smoothstep(-2.67,-.16,body.y);
    ALBEDO=fade*(.71+.69*pulse)*mix(skirt,hue*bell,smoothstep(-.17,-.085,body.y));
    ALPHA=1.;
}
