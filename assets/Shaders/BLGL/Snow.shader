// The four vertices of each Spume quad encode the same persistent seed.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D outside : hint_screen_texture;
uniform float elapsed=0.;
uniform vec3 centre=vec3(0.);
uniform vec3 solar=vec3(0.,1.,0.);
uniform vec4 lights=vec4(1.,1.,0.,0.);
varying vec4 grit;    // opacity, gas, plankton, defocus
varying vec4 sparkle; // roll, lamp, angular radius, bioluminescence
varying vec2 drift;
void vertex() {
    vec3 h=fract(VERTEX*vec3(3.3361,5.5541,2.8843));
    vec3 k=fract(VERTEX.yzx*vec3(.871,2.387,1.491));
    float t=elapsed;
    float gas=step(.68,h.y);
    float live=1.-step(.159,h.y);
    float phase=t*(1.1+k.x)+h.z*57.;
    vec3 eye=CAMERA_POSITION_WORLD-centre;
    vec3 p;
    float radius;
    float visible;
    if(h.y>.79){
        // The six vents breathe out intermittent chains. Large lenses overtake
        // the smaller ones, pulling away from the narrow core of the plume.
        vec2 vent=k.z<.2?vec2(-8.6,-5.7):k.z<.4?vec2(8.51,-6.42):
            k.z<.56?vec2(-6.87,-13.38):k.z<.7?vec2(10.37,-15.52):
            k.z<.86?vec2(5.95,-12.05):vec2(-2.98,-11.61);
        float size=h.x*h.x*h.x;
        float height=mod(28.*k.y+t*(.56+.31*size+.14*k.x),28.);
        float packet=.5+.5*sin(2.13*height-t*1.56+vent.x);
        float axis=height*.64-.41*t+vent.x;
        vec2 flow=vec2(.05*height+.24*sin(axis),.33*cos(.86*axis));
        vec2 slip=(vec2(k.x,h.z)-.5)*(.36+.061*height)+vec2(sin(phase*2.),cos(phase*1.7))*(.045+.08*size);
        p=vec3(vent.x+flow.x+slip.x,height,vent.y+flow.y+slip.y)-eye;
        radius=(.019+.073*size)*(.82+.024*height);
        visible=(.19+.81*packet)*smoothstep(0.,1.1,height)*(1.-smoothstep(14.,29.,length(p)));
    }else if(gas>.5){
        // A small pocket leaves the plume together and fans out in the cross-current.
        float group=floor((h.y-.68)*930.);
        vec3 start=fract(vec3(.7548777,.5698403,.438579)*group);
        vec3 q=start*11.+vec3(.14,.23+.26*start.x,.052)*t;
        q+=vec3(.29*sin(q.y+group),.03*sin(phase),.19*cos(.67*q.y+group));
        q+=(k-.5)*vec3(.43,1.12,.43)+vec3(.05*cos(phase),.16*h.x,.04*sin(phase));
        p=mod(q-eye+5.5,11.)-5.5;
        radius=.008+.037*h.x*h.x*h.x;
        visible=(.42+.47*k.y)*(1.-smoothstep(3.6,5.5,length(p)));
    }else{
        float span=h.x<.55?11.:21.;
        vec3 q=span*k+vec3(.126,-.026-.035*h.z+.061*live,.048)*t;
        q+=vec3(.56*sin(.62*q.z+t*.29),.27*cos(q.x*.7-t*.38),.34*cos(.49*q.x-t*.23));
        float kick=smoothstep(.36,1.,sin(phase));
        q+=live*vec3(.12*cos(phase*.41),.11*kick,.09*sin(phase*.53));
        p=mod(q-eye+.5*span,span)-.5*span;
        radius=mix(.013+.027*h.z*h.z,.039+.074*h.z*h.z,live)*(.52+.029*span);
        visible=(.37+.62*k.z)*(1.-smoothstep(.32,.5,length(p)/span));
    }
    float d=length(p);
    vec3 lampRay=(VIEW_MATRIX*vec4(p,0.)).xyz+vec3(0.,lights.w,0.);
    float cone=smoothstep(.777,.995,abs(lampRay.z)/max(.001,length(lampRay)));
    float lamp=lights.y*cone*exp2(-.105*d);
    float pulse=.5+.5*cos(phase*.83+.9*sin(.47*t+13.*k.z));
    float bio=max(lights.z,.54*(1.-lights.x))*(.15+.85*pulse*pulse)*(1.-.51*lamp);
    float blur=1.-smoothstep(.5,1.97,d);
    radius*=1.+(1.56-1.72*gas-1.39*live)*blur;
    vec2 uv=UV*2.-1.;
    if(gas>.5){
        uv.y*=.88+.085*cos(phase*2.4);
        uv.y+=uv.x*sin(phase*1.8)*.088;
    }else{
        float angle=6.28*k.x+mix(.47*phase,.69*sin(phase*.76),live);
        vec2 axis=vec2(cos(angle),sin(angle));
        uv.y*=mix(.49+.27*sin(phase),1.,live);
        uv=uv.x*axis+uv.y*vec2(-axis.y,axis.x);
    }
    VERTEX=p+(INV_VIEW_MATRIX*vec4(uv*radius,0.,0.)).xyz;
    float wet=smoothstep(.28,1.8,-CAMERA_POSITION_WORLD.y-p.y);
    grit=vec4(visible*wet*smoothstep(.44,1.32,d),gas,live,blur);
    sparkle=vec4(.5+.5*sin(phase*1.33),lamp,radius/max(.5,d),bio);
    drift=vec2(sin(phase*2.1),h.z);
}
void fragment() {
    vec2 p=2.*UV-1.;
    float r=length(p);
    float energy=.085+.92*lights.x+1.37*sparkle.y;
    vec3 colour;
    float alpha;
    if(grit.y>.5){
        // An air pocket is a diverging lens. Beyond the critical angle the
        // view gives way to a silver rim with a dark underside.
        vec2 aspect=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,-1.);
        vec2 uv=SCREEN_UV+p*aspect*sparkle.z*(.32+.92*r*r);
        vec3 lens=texture(outside,clamp(uv,.001,.999)).rgb;
        float side=(VIEW_MATRIX*vec4(solar,0.)).x*.69+.16*drift.x;
        float rim=smoothstep(.714,.79,r);
        float crown=smoothstep(.36,.9,p.y+side*p.x)*rim;
        vec2 offset=(p-vec2(side*.48,.51))*vec2(.64,1.63);
        float glint=exp(-51.*dot(offset,offset));
        float foot=exp(-26.*abs(r-.81))*max(0.,-p.y-side*p.x);
        float pearl=exp(-34.*abs(r-.92));
        colour=mix(lens*(1.-.82*r*r),vec3(.011,.048,.077)*energy,rim);
        colour+=vec3(.82,.98,1.04)*(.89*crown+.85*foot+4.1*glint)*(energy+.32)*(.46+.72*sparkle.x);
        colour+=vec3(.23,.64,.86)*pearl*(.23+energy);
        alpha=(.62+.25*rim+.7*glint+.47*crown+foot)*(1.-smoothstep(.88,.99,r))*(1.-.52*grit.w);
    }else if(grit.z>.5){
        // A translucent copepod: a tapered shell, two feelers and a kicking forked tail.
        float tail=max(0.,-p.y);
        float x=abs(p.x+drift.x*tail*tail*.29);
        vec2 shell=vec2(x*(4.1-1.43*p.y),2.85*(p.y-.064));
        float body=dot(shell,shell);
        float membrane=exp(-5.4*abs(body-.79));
        float nucleus=exp(-2.2*body);
        float fork=abs(x-.02-.29*tail*tail);
        float reach=max(0.,p.y-.29);
        float feeler=abs(x-.093-reach*(1.2+.32*drift.x-1.13*reach));
        float cilia=exp(-32.*fork)*smoothstep(.14,.34,tail)*(1.-smoothstep(.4,.88,tail));
        cilia+=exp(-43.*feeler)*smoothstep(.2,.39,p.y)*(1.-smoothstep(.49,.82,p.y));
        float halo=exp(-5.6*r*r);
        vec3 glow=mix(vec3(.049,1.53,.87),vec3(.054,.53,1.86),drift.y);
        colour=vec3(.85,1.,.92)*energy*(.29+.45*membrane+.39*sparkle.x);
        colour+=glow*(.12+sparkle.w*(.63+3.2*nucleus+membrane));
        colour+=vec3(.86,.61,.24)*energy*nucleus;
        alpha=.61*membrane+.92*nucleus+.61*cilia+halo*(.12+.52*sparkle.w);
        alpha=mix(alpha,.18*halo,grit.w);
    }else{
        // Tumbling fragments catch warm flashes from the inspection light.
        p.y+=.24*(1.-grit.w)*sin(4.*p.x+drift.x);
        float core=exp(-dot(p,p)*4.1);
        float fire=step(.73,drift.y)*sparkle.w;
        colour=(vec3(.48,.77,.85)*(.071+lights.x)+vec3(1.23,1.12,.83)*sparkle.y)*(.37+1.21*sparkle.x);
        colour+=vec3(.026,1.55,2.17)*fire*(.29+1.54*core);
        alpha=(core+.32*fire*exp(-r*r*3.))*(.87-.74*grit.w);
    }
    ALBEDO=colour;
    ALPHA=clamp(grit.x*alpha,0.,1.);
}
