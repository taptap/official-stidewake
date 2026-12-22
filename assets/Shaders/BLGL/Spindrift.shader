// Bow sheet, shear spray and a pair of aerated jet plumes. The incoming vertex
// is a shared, stable seed, not a world location. Ballistics are in metres.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 cycle = vec3(0.0);
uniform vec4 contact = vec4(0.,0.,0.,1.);
uniform vec3 lighting = vec3(1.0);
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
    float duration=(.24+.49*h.y+mist*.17)*(.32+.68*power);
    float t=fract(cycle.x/duration+q.z);
    float a=t*duration;
    float start=4.94-q.x*2.97;
    float beam=1.28+(4.94-start)*.35+h.z*.29;
    vec3 pos=vec3(side*mix(beam,1.8,plume),.11+h.z*.12,mix(start,-4.89,plume));
    if(reverse>.5) {
        pos.z=mix(-4.62+q.x*1.18,-3.5,plume);
        pos.x=side*(1.85+h.z*.36);
    }
    pos.y+=mix(contact.x,contact.y,max(plume,reverse))+pos.x*contact.z;
    pos.y+=mix(.39+.16*h.z,.056,plume)*power*contact.w;
    float load=mix(contact.w,.91,plume);
    pos.x+=side*a*mix(3.38+h.z*3.1,(h.z-.45)*3.35,plume)*power;
    pos.y+=a*((.95+.61*q.y)*duration*4.91*load-a*4.905)+plume*.19;
    pos.z-=a*(cycle.z*mix(.66+.19*q.y,1.08,plume)+sign(cycle.z)*2.75*h.z);
    vec3 viewdir=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(pos,1.0)).xyz);
    vec3 right=normalize(cross(vec3(0.,1.,0.),viewdir));
    vec3 up=cross(viewdir,right);
    vec2 uv=UV*2.-1.;
    float radius=mix(.009+.042*q.x*q.x,.137+.58*t,mist)*(.32+.68*power);
    // Tilt the glints with their trajectory and dissolve the large mist cards.
    float streak=mix(1.48+.62*abs(1.-2.*t),.82,mist);
    vec3 offset=right*(uv.x+uv.y*side*(.5-t)*.68)*radius+up*uv.y*radius*streak;
    vec3 bx=(MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    vec3 by=(MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz;
    vec3 bz=(MODEL_MATRIX*vec4(0.,0.,1.,0.)).xyz;
    VERTEX=pos+vec3(dot(offset,bx),dot(offset,by),dot(offset,bz));
    shape=vec4((1.0-t*t)*power*smoothstep(.0,.08,t),mist,plume,h.z);
    seed=q.xy;
}
void fragment() {
    vec2 p=UV*2.-1.;
    float falloff=max(0.,1.-dot(p,p));
    vec4 f=texture(lace_map,UV*.31+seed);
    float smoke=smoothstep(.16,.84,f.b*.85+f.a*.48);
    ALBEDO=lighting*(.89+shape.w*.49+shape.y*.22)+shape.z*vec3(.04,.175,.22)*lighting;
    ALPHA=mix(.86,.29*smoke,shape.y)*shape.x*falloff*falloff;
}