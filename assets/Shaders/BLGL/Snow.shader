// The four vertices of each Spume quad encode the same persistent seed.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D outside : hint_screen_texture;
uniform float elapsed=0.;
uniform vec3 centre=vec3(0.);
uniform vec4 lights=vec4(1.,1.,0.,0.);
varying vec4 grit;
varying vec3 sparkle;
void vertex() {
    vec3 h=fract(VERTEX*vec3(3.3361,5.5541,2.8843));
    vec3 k=fract(VERTEX.yzx*vec3(.871,2.387,1.491));
    float t=elapsed;
    float gas=step(.813,h.y);
    float phase=t*(1.1+k.x)+h.z*57.;
    vec3 eye=CAMERA_POSITION_WORLD-centre;
    vec3 p;
    float radius;
    float visible;
    if(gas>.5){
        // Gas escapes in pulses from four fissures. Each plume meanders as a
        // whole while individual lenses expand and wobble on their way up.
        vec2 vent=k.z<.31?vec2(-8.6,-5.7):k.z<.57?vec2(8.51,-6.42):
            k.z<.82?vec2(-6.87,-13.38):vec2(10.37,-15.52);
        float size=h.x*h.x*h.x;
        float height=mod(28.*k.y+t*(.81+.46*size+.17*k.x),28.);
        float packet=.5+.5*sin(1.61*height-t*1.74+vent.x);
        float axis=height*.54-.58*t+vent.x;
        vec2 flow=vec2(.048*height+.28*sin(axis),.37*cos(.86*axis));
        vec2 slip=(k.xy-.5)*(.27+.047*height)+vec2(sin(phase*3.),cos(phase*2.))*.067;
        p=vec3(vent.x+flow.x+slip.x,height,vent.y+flow.y+slip.y)-eye;
        radius=(.022+.066*size)*(.85+.021*height);
        visible=(.31+.69*packet)*smoothstep(0.,1.1,height)*(1.-smoothstep(18.,32.,length(p)));
    }else{
        // A periodic world-space volume; crossings happen beyond the fade.
        float span=h.x<.47?14.:26.;
        vec3 flow=vec3(.126,-.031-.076*k.x,.048)*t;
        vec3 q=span*k+flow;
        q+=vec3(.68*sin(.34*q.z+t*.43),.22*cos(phase),.43*cos(.41*q.x-t*.28));
        p=mod(q-eye+.5*span,span)-.5*span;
        radius=(.012+.028*h.z*h.z)*span/26.;
        visible=(.27+.67*k.z)*(1.-smoothstep(.31,.5,length(p)/span));
    }
    float d=length(p);
    vec3 lampRay=(VIEW_MATRIX*vec4(p,0.)).xyz+vec3(0.,lights.w,0.);
    float cone=smoothstep(.777,.995,abs(lampRay.z)/max(.001,length(lampRay)));
    float pulse=.5+.5*cos(phase*.87);
    float dim=max(lights.z,.54*(1.-lights.x));
    float bio=(1.-gas)*step(.67,h.z)*dim*pulse*pulse;
    float blur=1.-smoothstep(.51,2.5,d);
    radius*=1.+1.95*bio+(1.84-2.18*gas)*blur;
    vec2 uv=UV*2.-1.;
    uv.y*=mix(.75+.23*cos(phase),.83+.11*sin(phase*3.1),gas);
    uv.y+=uv.x*sin(phase*2.21)*(.31-.15*gas);
    VERTEX=p+(INV_VIEW_MATRIX*vec4(uv*radius,0.,0.)).xyz;
    float wet=smoothstep(.28,1.8,-CAMERA_POSITION_WORLD.y-p.y);
    grit=vec4(visible*wet*smoothstep(.5,1.69,d),gas,bio,blur);
    sparkle=vec3(.5+.5*sin(phase*2.13),lights.y*cone*exp2(-.105*d),radius/max(.5,d));
}
void fragment() {
    vec2 p=2.*UV-1.;
    float r=length(p);
    float energy=.14+.87*lights.x+1.85*sparkle.y;
    vec3 colour;
    float alpha;
    if(grit.y>.5){
        // An air pocket is a diverging lens. Beyond the critical angle the
        // view gives way to a silver rim with a dark underside.
        vec2 aspect=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,-1.);
        vec2 uv=SCREEN_UV+p*aspect*sparkle.z*(.34+.67*r*r);
        vec3 lens=texture(outside,clamp(uv,.001,.999)).rgb;
        float rim=smoothstep(.63,.79,r);
        float crown=smoothstep(.2,.8,p.y-.58*p.x)*rim;
        vec2 offset=(p-vec2(-.32,.5))*vec2(.7,1.4);
        float glint=exp(-38.*dot(offset,offset));
        float foot=exp(-28.*abs(r-.78))*max(0.,-p.y+.48*p.x);
        colour=mix(lens*(1.-r*r),vec3(.026,.14,.21)*energy,rim);
        colour+=vec3(.71,.98,1.09)*(1.61*crown+foot+2.43*glint)*(energy+.33)*(.47+.84*sparkle.x);
        alpha=(.48+.37*rim+.68*glint+.51*crown+foot)*(1.-smoothstep(.81,1.,r));
    }else{
        float core=exp(-r*r*(3.8+14.*grit.z));
        colour=vec3(.49,.74,.79)*energy*(.48+1.08*sparkle.x);
        colour+=vec3(.029,2.9,4.23)*grit.z*(.19+3.47*core);
        alpha=(core+.67*grit.z*exp(-r*r*4.))*(.83-.71*grit.w);
    }
    ALBEDO=colour;
    ALPHA=clamp(grit.x*alpha,0.,1.);
}
