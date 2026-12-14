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
    vec3 view=CAMERA_POSITION_WORLD-VERTEX;
    float d=length(view);
    float fade=smoothstep(.64,2.97,d)*(1.-smoothstep(15.,32.,d));
    float t=UV.y;
    float impulse=pow(.5+.5*cos(7.2*body.y-elapsed*3.1+3.*body.x),5.);
    vec3 cyan=vec3(.116,.691,.787);
    vec3 violet=vec3(.331,.263,.592);
    vec3 tissue;
    if(UV.x<1.5){
        float a=6.2831853*UV.x;
        float edge=pow(1.-min(1.,abs(dot(normalize(NORMAL),normalize(view)))),3.);
        float fork=smoothstep(.2,.82,t);
        float canal=8.*a+.209*sin(19.*t+sin(8.*a));
        float veins=pow(abs(cos(canal+fork)),91.)+pow(abs(cos(canal-fork)),91.);
        float margin=exp(-abs(t-.974)*93.);
        float lace=pow(.5+.5*cos(96.*a-7.*t),5.);
        float lobe=exp(-abs(length(body.xz)-.163-.143*abs(sin(2.*a)))*52.);
        vec3 jelly=mix(violet,cyan,smoothstep(.11,.82,t));
        tissue=jelly*(.045+.194*edge+.136*veins*smoothstep(.12,.32,t)+.34*lobe);
        tissue+=cyan*(margin*(.72+.33*lace)+.56*lace*smoothstep(.896,.99,t));
    }else if(UV.x<3.5){
        float lip=pow(abs(2.*UV.x-5.),4.);
        float ribs=pow(.5+.5*cos(117.*t+4.8*UV.x),3.);
        tissue=mix(violet,cyan,.49*lip)*(.134+.31*impulse+.22*lip+.147*ribs)*(1.-t*t);
    }else{
        float filament=1.-smoothstep(.16,1.,abs(2.*UV.x-9.));
        tissue=mix(cyan,violet,t)*(.17+.38*impulse)*filament*(1.-t);
    }
    ALBEDO=fade*(.81+.62*pulse)*tissue;
    ALPHA=1.;
}
