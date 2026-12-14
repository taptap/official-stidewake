// Fine mineral dust, below the size of the larger organic flakes in Snow.
shader_type spatial;
render_mode shading_model_particle_unlit, world_vertex_coords, blend_add, depth_draw_never, cull_disabled;
uniform vec3 centre=vec3(0.);
uniform vec3 solar=vec3(0.,1.,0.);
uniform vec4 lights=vec4(1.,1.,0.,.63);
uniform float elapsed=0.;
varying vec4 scatter;

void vertex() {
    vec4 seed=INSTANCE_CUSTOM;
    // Fourth channel: emitter band, then the size within that band.
    float outer=step(1.,seed.w);
    seed.w=fract(seed.w);
    float span=mix(8.,17.,outer);
    float t=elapsed;
    float phase=seed.w*61.+t*(.64+seed.x);
    vec3 eye=CAMERA_POSITION_WORLD-centre;
    // The box follows the eye, but the water inside does not. Fade before each wrap.
    vec3 q=seed.xyz*span+vec3(.126,-.016-.036*seed.w,.048)*t;
    q+=vec3(.43*sin(.79*q.z+.22*t),.19*sin(.79*q.x-.41*t),.24*cos(.79*q.y+.26*t));
    vec3 p=mod(q-eye+.5*span,span)-.5*span;
    float d=length(p);
    vec3 a=abs(p);
    float fade=1.-smoothstep(.38,.5,max(max(a.x,a.z),a.y)/span);
    fade*=smoothstep(.31+outer,1.13+outer,d)*smoothstep(.38,1.6,-CAMERA_POSITION_WORLD.y-p.y);

    // Project onto the two refracted light wells used by Shafts, in station space.
    vec3 here=eye+p;
    vec2 slope=-solar.xz*inversesqrt(1.333*1.333-dot(solar.xz,solar.xz));
    vec2 well=here.xz+(here.y-8.)*slope;
    float shafts=exp2(-.46*min(distance(well,vec2(-4.3,-6.8)),distance(well,vec2(7.1,-10.8))));
    vec3 lamp=(VIEW_MATRIX*vec4(p,0.)).xyz+vec3(0.,lights.w,0.);
    float beam=lights.y*smoothstep(.78,.98,abs(lamp.z)/max(.001,length(lamp)))*exp2(-.105*d);
    float glint=.5+.5*sin(phase);
    float blur=1.-smoothstep(.41,1.85,d);
    float size=seed.w*seed.w;
    float radius=(.005+.011*size+.0021*d)*(1.+blur*1.74);
    vec2 dx=vec2(cos(phase*.53),sin(phase*.53));
    vec2 uv=UV*2.-1.;
    vec2 corner=dx*uv.x+vec2(-dx.y,dx.x)*uv.y*mix(.56+.34*glint-.16*outer,1.,blur);
    VERTEX=CAMERA_POSITION_WORLD+p+(INV_VIEW_MATRIX*vec4(corner*radius,0.,0.)).xyz;
    vec3 tint=vec3(.58,.89,1.)*(.068+lights.x*(.78+2.1*shafts))+vec3(1.7,1.53,1.17)*beam;
    float density=.32+.68*smoothstep(-.82,.66,sin(2.1*here.y+here.x-.12*t)+.48*sin(1.8*here.z));
    scatter=vec4(tint*fade*density*(.37+.61*size)*(.44+.71*glint)*(1.-.94*blur),blur);
}

void fragment() {
    vec2 p=UV*2.-1.;
    ALBEDO=scatter.rgb*COLOR.rgb;
    ALPHA=COLOR.a*exp2(-dot(p,p)*(6.7-2.8*scatter.w));
}
