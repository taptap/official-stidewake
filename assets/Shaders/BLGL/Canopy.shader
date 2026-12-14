// Salt-tolerant pines and curtains of hanging roots. Subtle wind on the crown.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform vec3 season = vec3(0.,1.,0.);
uniform vec3 leaf = vec3(.09,.179,.045);
varying vec3 rest;
void vertex(){
    rest=VERTEX;
    float t=season.x;
    float wind=sin(t*1.31+VERTEX.x*.23+VERTEX.z*.113)+sin(t*2.78+.906*VERTEX.y)*.294;
    VERTEX.x+=wind*(.067+season.z*.154);
    VERTEX.z+=.061*sin(t+VERTEX.y*1.104);
}
void fragment(){
    vec3 q=rest;
    float k=dot(sin(q*vec3(5.,6.,8.)),cos(q.zxy*vec3(6.,8.,11.)));
    float light=clamp(.44+.21*k+.22*sin(q.x*2.31+q.y*1.57)+NORMAL.y*.26,0.,1.);
    vec3 tint=mix(vec3(.008,.037,.032),leaf,light);
    NORMAL=normalize(NORMAL+vec3(.113*k,.772,.039));
    ALBEDO=tint;
    float sun=season.y;
    EMISSION=tint*(.059+sun*(.244+light*.442))*(1.-season.z*.71);
    ROUGHNESS=.756-.276*season.z;
    METALLIC=.0;
    AO=.571+.411*light;
}