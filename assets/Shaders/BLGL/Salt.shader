// Salt deposits, oxide streaks, broken curtain walls. Local-space projection
// keeps the paint locked to moving hulls. Scene height drives the tide line.
shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 pigment = vec3(.2,.24,.3);
uniform vec3 finish = vec3(.58,.1,0.0);
varying vec3 rest;
float h2(vec2 v) {
    vec3 q=fract(v.xyx*vec3(.103,.121,.137));
    q+=dot(q,q.zyx+31.91);
    return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
    vec2 a=floor(p), t=fract(p);
    t=t*t*(3.0-2.0*t);
    return mix(mix(h2(a),h2(a+vec2(1,0)),t.x),mix(h2(a+vec2(0,1)),h2(a+1.0),t.x),t.y);
}
void vertex() { rest=VERTEX; }
void fragment() {
    vec2 p=vec2(rest.x+rest.z*.873,rest.y+rest.z*.135);
    float broad=grain(p*.62);
    float rust=grain(p*vec2(5.6,.55))*.38+grain(p*vec2(16.3,1.71))*.16+broad*.46;
    float fleck=grain(p*47.4);
    float salt=smoothstep(.63,.8,rust+.1*fleck);
    float wet=1.0-smoothstep(.1,1.42,VERTEX.y+.19*broad);
    vec3 c=pigment*(.74+.32*broad+.16*fleck);
    vec3 glow=vec3(0);
    float rough=finish.x;
    if(finish.z>0.5) {
        vec2 k=vec2((rest.x+rest.z)*.44,rest.y/3.9);
        vec2 q=fract(k);float seed=h2(floor(k));
        float pane=smoothstep(.018,.047,min(q.x,1.0-q.x))*smoothstep(.13,.17,q.y)*smoothstep(.04,.07,1.0-q.y);
        float shutter=step(.59,seed)*step(.5,fract(q.y*7.));
        float dark=step(.14,seed)*step(.21,broad);
        c=mix(vec3(.104,.126,.139),c*(.22+seed*1.61)*dark,pane);
        c*=1.0-.72*shutter*pane;
        c*=mix(.18,1.0,smoothstep(.09,.12,seed));
        rough=mix(.57,.135+seed*.19,pane);
        float active=smoothstep(.916,.945,seed)*step(.42,broad);
        glow=mix(vec3(1.94,.659,.187),vec3(.141,.47,.591),step(.68,fleck))*active*pane*(.42+.38*q.y-.22*shutter);
        glow+=vec3(.006,.026,.036)*pane*seed;
    } else {
        float stain=smoothstep(.42,.78,rust+.094*fleck);
        float scum=1.-smoothstep(.24,2.67,VERTEX.y+.9*(rust-.5));
        c=mix(c,vec3(.14,.054,.02)*(.38+fleck),salt*.58);
        c*=1.-.23*stain;
        c=mix(c,vec3(.018,.048,.031)*(.21+broad+fleck),scum*.69);
    }
    ALBEDO=c*(1.0-wet*.51);
    ROUGHNESS=clamp(rough+.18*salt+.12*(fleck-.5)-.15*wet,.06,.98);
    METALLIC=finish.y;
    SPECULAR=.5;
    EMISSION=glow;
    AO=1.0;
}