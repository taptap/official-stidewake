// Salt deposits, oxide streaks, broken curtain walls. Local-space projection
// keeps the paint locked to moving hulls. Scene height drives the tide line.
shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 pigment = vec3(.2,.24,.3);
uniform vec3 finish = vec3(.58,.1,0.0);
uniform float lamp_level=1.;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fouling : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 rest;
varying vec3 localNormal;
varying vec3 right;
varying vec3 up;
float h2(vec2 v) {
    vec3 q=fract(v.xyx*vec3(.103,.121,.137));
    q+=dot(q,q.zyx+31.91);
    return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
    vec2 a=floor(p), t=fract(p);
    t=t*t*(3.0-2.0*t);
    float value=mix(mix(h2(a),h2(a+vec2(1,0)),t.x),mix(h2(a+vec2(0,1)),h2(a+1.0),t.x),t.y);
    return mix(value,.5,smoothstep(.31,1.24,length(fwidth(p))));
}
void vertex() {
    rest=VERTEX;
    localNormal=NORMAL;
    right=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz);
    up=normalize((MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz);
}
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
    float metal=finish.y;
    float access=1.;
    if(finish.z>0.5) {
        vec2 k=vec2((rest.x+rest.z)*.44,rest.y/3.9);
        vec2 cell=floor(k),q=fract(k);
        vec2 px=max(vec2(.016),.58*fwidth(k));
        float distant=smoothstep(.13,.51,max(px.x,px.y));
        vec2 edge=min(q-vec2(.032,.15),vec2(.968,.945)-q);
        vec2 coverage=smoothstep(-px,px,edge);
        float pane=coverage.x*coverage.y;
        float seed=h2(cell);
        float slat=sin(q.y*43.9823);
        float shutter=step(.59,seed)*mix(smoothstep(-.31,.31,-slat),.5,smoothstep(.025,.08,px.y));
        vec3 glass=c*(.22+seed*1.61)*step(.14,seed)*smoothstep(.16,.27,broad);
        c=mix(vec3(.104,.126,.139),glass*(1.-.72*shutter),pane);
        c=mix(c,mix(pigment,vec3(.104,.126,.139),.24),distant);
        rough=mix(mix(.57,.21+seed*.16,pane),.5,distant);
        // Lamp colour belongs to a room, never to individual grains of salt.
        vec3 lamp=mix(vec3(1.19,.48,.199),vec3(.141,.37,.431),step(.72,h2(cell+17.)));
        glow=lamp*smoothstep(.953,.983,seed)*pane*(.42+.38*q.y-.22*shutter);
        glow=mix(glow+vec3(.006,.026,.036)*pane*seed,vec3(.011,.014,.017),distant);
    } else {
        float stain=smoothstep(.42,.78,rust+.094*fleck);
        float scum=1.-smoothstep(.24,2.67,VERTEX.y+.9*(rust-.5));
        c=mix(c,vec3(.14,.054,.02)*(.38+fleck),salt*.58);
        c*=1.-.23*stain;
        c=mix(c,vec3(.018,.048,.031)*(.21+broad+fleck),scum*.69);
        if(finish.z<-1.5){
            vec2 plank=abs(localNormal.y)>.68?rest.xz:vec2(rest.x+rest.z,rest.y);
            float fibre=grain(vec2(plank.x*93.+5.*broad,plank.y*3.4));
            float split=smoothstep(.72,.91,fibre+.11*stain);
            c*=.69+.55*fibre-.44*split;
            rough+=.19*split;
        }else if(finish.z<-.5){
            // On the floating tenements V=10 tags baked accessibility in U.
            if(UV.y>9.5)access=.23+.77*sqrt(clamp(UV.x,0.,1.));
            vec3 axis=abs(localNormal);
            vec3 u=axis.x>axis.z?vec3(0.,0.,1.):vec3(1.,0.,0.);
            vec3 v=axis.y>.72?cross(u,vec3(0.,1.,0.)):vec3(0.,1.,0.);
            vec2 st=vec2(dot(u,rest),dot(v,rest));
            vec4 bolt=texture(sheet,st*vec2(.218,.327));
            vec4 shell=texture(fouling,st*.61);
            float trail=smoothstep(.13,.76,bolt.b+.21*stain+.056*fleck);
            float tide=VERTEX.y+.47*(broad-.5)+.36*(shell.b-.38);
            float spray=1.-smoothstep(1.18,4.6,tide+1.6*(rust-.5));
            float line=1.-smoothstep(.91,1.48,tide);
            float peel=spray*smoothstep(.39,.61,bolt.b+.48*rust+.23*shell.b+.14*fleck);
            float crust=line*smoothstep(.38,.78,shell.b+.21*broad+.097*salt);
            c*=.42+.96*bolt.a;
            c=mix(c,vec3(.151,.052,.018)*(.38+.74*fleck),trail*.84);
            vec3 iron=mix(vec3(.046,.016,.009),vec3(.332,.106,.037),bolt.a);
            c=mix(c,iron*(.31+.82*fleck),peel);
            c=mix(c,vec3(.034,.073,.018)*(.43+broad),line*(.24+.53*stain));
            c=mix(c,vec3(.58,.495,.326)*(.23+shell.a),crust);
            c+=vec3(.23,.193,.13)*exp(-abs(tide-1.37)*9.)*stain*spray;
            metal*=1.-max(peel,crust);
            vec2 bump=(bolt.rg-.5)*(1.+2.67*peel)+(shell.rg-.5)*(scum+crust);
            vec3 relief=u*bump.x+v*bump.y;
            NORMAL=normalize(NORMAL+right*relief.x+up*relief.y+cross(right,up)*relief.z);
            rough+=.19*max(trail,peel)+.22*crust-.08*line;
        }
    }
    ALBEDO=c*(1.0-wet*.51)*(.29+.71*access);
    ROUGHNESS=clamp(rough+.18*salt+.12*(fleck-.5)-.15*wet,.19,.98);
    METALLIC=metal;
    SPECULAR=.5;
    EMISSION=glow*(.11+.89*lamp_level);
    AO=access;
}
