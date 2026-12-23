// Bow sheet, shear spray and a pair of aerated jet plumes. The incoming vertex
// is a shared, stable seed, not a world location. Ballistics are in metres.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform vec4 cycle = vec4(0.0); // clock, power, speed, seconds since start
uniform vec4 contact = vec4(1.,0.,0.,1.); // port load, stern, cross-slope, starboard load
uniform vec4 fore_water = vec4(0.); // port/starboard heights at stems and shoulders
uniform vec4 aft_water = vec4(0.); // port/starboard heights abreast and aft of the cabin
uniform vec3 lighting = vec3(1.0);
uniform vec4 pump = vec4(0.); // impeller speed, ignition pulse, phase, standby
uniform float jet_off = 1.; // seconds since cut-off
uniform vec3 port_jet = vec3(-1.82,.57,-4.94);
uniform vec3 starboard_jet = vec3(1.82,.57,-4.94);
varying float jet_light;
uniform sampler2D lace_map : filter_linear_mipmap, repeat_enable;
varying vec4 shape;
varying vec2 seed;
void vertex() {
    vec3 h=fract(VERTEX*vec3(.313,.611,.378));
    vec3 q=fract(VERTEX.zxy*vec3(.571,.717,.391));
    float side=sign(VERTEX.x);
    float plume=step(.69,h.x);
    float mist=step(.84,q.x);
    float power=cycle.y;
    float reverse=step(cycle.z,-.001);
    float forward_sheet=(1.-plume)*(1.-reverse);
    float stream=plume*(1.-reverse);
    float lifetime=mix(.24+.49*h.y+mist*.17,.20+.32*h.y+.08*mist,forward_sheet);
    lifetime=mix(lifetime,.22+.19*q.x,stream);
    float duration=lifetime*(.32+.68*power);
    float t=fract(cycle.x/lifetime+q.z);
    float a=t*duration;
    // Decouple the size class from the launch station so the fine mist
    // and heavier droplets both start along the wet edge of the bow.
    float station=fract(q.x*3.37+h.z*.73);
    station*=station;
    float start=4.62-station*2.67;
    float beam=1.42+.82*station*(2.-station)+h.z*.18;
    vec3 pos=vec3(side*mix(beam,1.8,plume),.11+h.z*.12,mix(start,-4.89,plume));
    if(reverse>.5) {
        pos.z=mix(-4.62+q.x*1.18,-3.5,plume);
        pos.x=side*(1.85+h.z*.36);
    }
    float slip=mix(mix(.66+.19*q.y,1.08,plume),.48+.29*h.y,forward_sheet);
    pos.z-=a*(cycle.z*slip+sign(cycle.z)*2.75*h.z);
    float load=side<0. ? contact.x : contact.w;
    float launch;
    if(forward_sheet>.5) {
        // As the sheet runs aft, follow the local water under it. Carrying
        // today's stem height down the whole boat leaves a stripe in midair.
        vec2 front=side<0. ? fore_water.xz : fore_water.yw;
        vec2 back=side<0. ? aft_water.xz : aft_water.yw;
        float water=mix(front.x,front.y,clamp((4.62-pos.z)/2.67,0.,1.));
        water=mix(water,back.x,clamp(1.-pos.z/1.95,0.,1.));
        water=mix(water,back.y,clamp(-pos.z/1.95,0.,1.));
        water=mix(water,contact.y+side*1.55*contact.z,clamp(-pos.z/1.95-1.,0.,1.));
        pos.y=water+(.16+.16*h.z)*power*load*(1.-t);
        launch=(.64+2.10*q.y)*power*sqrt(load);
    } else {
        pos.y+=contact.y+pos.x*contact.z+mix(.39+.16*h.z,.056,plume)*power*load+plume*.19;
        launch=(.95+.61*q.y)*duration*4.91*mix(load,.91,plume);
    }
    pos.x+=side*a*mix(3.38+h.z*3.1,(h.z-.45)*3.35,plume)*power;
    pos.y+=a*(launch-4.905*a);
    // The first part of each jet is a tight, aerated stream. After it
    // strikes the sea, the foam trail takes over in world space.
    float drive=min(1.,pump.x+.54*pump.y);
    jet_light=0.;
    if(stream>.5) {
        vec3 nozzle=side<0. ? port_jet : starboard_jet;
        float swirl=6.283185*(h.y+q.x*.37)+side*(1.4*t-pump.z);
        float radius=(.065+.18*q.y)*(.42+.58*drive)+t*t*(.10+.38*h.z);
        float age=t*lifetime;
        float distance=age*(3.15+3.6*drive+.34*cycle.z)*(1.-.21*q.y);
        float fall=age*(.54+.68*h.z+4.905*age)+.096*distance;
        vec2 crossflow=vec2(cos(swirl),sin(swirl))*radius;
        pos=nozzle+vec3(crossflow.x,crossflow.y-fall,-distance);
        jet_light=(1.-smoothstep(.0,1.96,distance))*(.41+.59*drive+.60*pump.y);
        power=drive;
        a=age;
    }
    vec3 viewdir=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(pos,1.0)).xyz);
    vec3 right=normalize(cross(vec3(0.,1.,0.),viewdir));
    vec3 up=cross(viewdir,right);
    vec2 uv=UV*2.-1.;
    float radius=mix(.009+.042*q.x*q.x,.137+.58*t,mist)*(.32+.68*power);
    radius*=1.-forward_sheet*(.24+.12*mist);
    // Tilt the glints with their trajectory and dissolve the large mist cards.
    float streak=mix(1.48+.62*abs(1.-2.*t),.82,mist);
    vec3 offset=right*(uv.x+uv.y*side*(.5-t)*.68)*radius+up*uv.y*radius*streak;
    vec3 bx=(MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    vec3 by=(MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz;
    vec3 bz=(MODEL_MATRIX*vec4(0.,0.,1.,0.)).xyz;
    if(stream>.5) {
        // Project the jet tangent into the camera plane. The fine glints
        // stretch along the flow and foreshorten in the chase camera.
        vec3 tangent=-bz-by*(.16+.33*t);
        vec2 axis=vec2(dot(tangent,right),dot(tangent,up));
        float span=length(axis);
        axis=span>.001 ? axis/span : vec2(0.,1.);
        float width=mix(.013+.022*h.z,.063+.165*t,mist)*(.68+.32*drive);
        float reach=width+span*(.055+.148*q.y)*(1.-.74*t);
        axis+=vec2((h.z-.5)*.62*t,.0);
        vec2 texel=axis*uv.y*reach+vec2(-axis.y,axis.x)*uv.x*width;
        offset=right*texel.x+up*texel.y;
    }
    VERTEX=pos+vec3(dot(offset,bx),dot(offset,by),dot(offset,bz));
    float issued=smoothstep(0.,.13,cycle.w-a);
    if(stream>.5 && jet_off>0.) issued=smoothstep(jet_off,jet_off+.045,a);
    issued*=mix(1.,smoothstep(.02,.76,load),forward_sheet);
    shape=vec4((1.0-t*t)*power*issued*smoothstep(.0,.08,t),mist,plume,h.z);
    seed=q.xy;
}
void fragment() {
    vec2 p=UV*2.-1.;
    float falloff=max(0.,1.-dot(p,p));
    vec4 f=texture(lace_map,UV*.31+seed);
    float smoke=smoothstep(.16,.84,f.b*.85+f.a*.48);
    ALBEDO=lighting*(.89+shape.w*.49+shape.y*.22)+shape.z*vec3(.04,.175,.22)*lighting;
    ALBEDO+=jet_light*vec3(.11,.54,.72);
    ALPHA=mix(.86,.29*smoke,shape.y)*shape.x*falloff*falloff;
}