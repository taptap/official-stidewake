// Bow sheet, shear spray and a pair of aerated jet plumes. The incoming vertex
// is a shared, stable seed, not a world location. Ballistics are in metres.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 cycle = vec3(0.0);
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
    float duration=(.28+.59*h.y+mist*.22)*(.34+.66*power);
    float t=fract(cycle.x/duration+q.z);
    float a=t*duration;
    vec3 pos=vec3(side*mix(1.77+h.z*.51,1.84,plume),.09+h.z*.15,mix(3.37-q.x*2.13,-4.73,plume));
    pos.x+=side*a*mix(3.71+h.z*3.5,(h.z-.45)*3.35,plume)*power;
    pos.y+=a*(mix(.64,1.16,q.y)*duration*4.515-a*4.905)+plume*.29;
    pos.z-=a*(cycle.z*mix(.68+.13*q.y,1.13,plume)+3.7*h.z);
    vec3 viewdir=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(pos,1.0)).xyz);
    vec3 right=normalize(cross(vec3(0.,1.,0.),viewdir));
    vec3 up=cross(viewdir,right);
    vec2 uv=UV*2.-1.;
    float radius=mix(.008+.036*q.x*q.x,.162+.653*t,mist)*(.32+.68*power);
    vec3 offset=right*uv.x*radius+up*uv.y*radius*mix(1.81,.84,mist);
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
    ALBEDO=lighting*(.79+shape.w*.58)+shape.z*vec3(.04,.335,.41);
    ALPHA=mix(.83,.33*smoke,shape.y)*shape.x*falloff*falloff;
}