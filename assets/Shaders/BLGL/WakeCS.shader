// World-space twin-hull wash. Foam RGB = surface, entrained air, new breaks.
// Foam A and flow Z integrate a damped height field. Flow XY carries foam
// sideways after the boat has passed, independently of the next helm input.
shader_type compute;
workgroup_size(8,8,1);
uniform sampler2D foam_in : filter_linear, repeat_disable;
uniform sampler2D flow_in : filter_linear, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform writeonly image2D next_foam : format_rgba16f;
uniform writeonly image2D next_flow : format_rgba16f;
uniform vec4 frame;  // seconds, clock, metres per cell, history valid
uniform vec4 patch;  // centre, movement since last dispatch in metres
uniform vec4 boat;   // world position, forward axis
uniform vec2 drive;  // signed m/s, loading on the bow

float bell(float t) { return exp(-t*t); }

void compute() {
    ivec2 id=ivec2(GLOBAL_INVOCATION_ID.xy);
    vec2 pixel=1.0/vec2(DISPATCH_SIZE.xy);
    vec2 uv=(vec2(id)+.5)*pixel;
    vec2 p=patch.xy+(uv-.5)*frame.z/pixel;
    vec2 prev=uv+patch.zw*pixel/frame.z;
    float dt=frame.x;
    vec2 q=p*.058-vec2(.019,.008)*frame.y;
    vec4 eddy=textureLod(noise_map,q,3.);
    vec4 fine=textureLod(noise_map,vec2(q.y,-q.x)*2.41+frame.y*.035,4.);
    vec2 curl=(eddy.gr-.5)*vec2(2.7,-2.7)+(fine.rg-.5)*1.45;
    vec2 velocity=vec2(0.);
    vec3 memory=vec3(0.);
    float height=0.;
    float rate=0.;
    if(frame.w>.5 && min(prev.x,prev.y)>.005 && max(prev.x,prev.y)<.995) {
        vec4 oldFlow=textureLod(flow_in,prev,0.);
        vec2 back=prev-(oldFlow.xy+curl+vec2(.23,.09))*dt*pixel/frame.z;
        memory=textureLod(foam_in,back,0.).rgb;
        velocity=textureLod(flow_in,back,0.).xy*exp(-1.22*dt);
        // 1.78 m/s at 0.219 m spacing stays below the 2D CFL bound at 80 ms.
        height=textureLod(foam_in,prev,0.).a;
        float lap=textureLod(foam_in,prev+vec2(pixel.x,0.),0.).a
                 +textureLod(foam_in,prev-vec2(pixel.x,0.),0.).a
                 +textureLod(foam_in,prev+vec2(0.,pixel.y),0.).a
                 +textureLod(foam_in,prev-vec2(0.,pixel.y),0.).a-4.*height;
        rate=(oldFlow.z+dt*(3.17*lap/(frame.z*frame.z)-4.*height))*exp(-1.35*dt);
        memory=max(vec3(0.),memory*exp(-dt*vec3(.41,.225,2.68))-dt*vec3(.027,.023,.08));
    }
    vec2 axis=boat.zw;
    vec2 right=vec2(axis.y,-axis.x);
    vec2 delta=p-boat.xy;
    float side=dot(delta,right);
    float along=dot(delta,axis);
    float power=smoothstep(.18,15.,abs(drive.x));
    if(power>0. && abs(side)<7. && abs(along)<12.) {
        float beam=abs(side);
        float aft=5.18-along;
        float outward=1.16+.36*max(aft,0.);
        float front=bell((beam-outward)/(.44+.052*max(aft,0.)))
            *smoothstep(-.4,.8,aft)*(1.-smoothstep(3.1,10.,aft));
        float skirt=bell((beam-2.18)/.45)*smoothstep(-4.7,-3.4,along)*(1.-smoothstep(1.,3.6,along));
        float jet=bell((beam-1.8-.53*(eddy.b-.5))/.66)*bell((along+6.12)/1.82);
        float core=bell(beam/2.4)*bell((along+6.68)/2.12);
        if(drive.x<0.) {
            front=bell((beam-2.04)/.67)*bell((along+4.39)/1.24);
            jet=bell((beam-1.7)/.86)*bell((along+2.3)/2.);
            core=0.;
        }
        float breakage=front*drive.y+.21*skirt;
        float pump=jet+.105*core;
        float grain=smoothstep(.19,.83,.64*eddy.b+.52*fine.b);
        float dose=dt*(2.+abs(drive.x)) * power * (.16+.97*grain);
        vec3 source=vec3(.58*breakage+.72*pump,.74*breakage+1.74*pump+.43*core,
                         .73*breakage+.58*pump);
        memory+=max(vec3(0.),1.-memory)*(1.-exp(-dose*source));
        vec2 push=right*sign(side)*(front*4.75+skirt*1.58+jet*.71)-axis*sign(drive.x)*pump*1.6;
        velocity=mix(velocity,push,clamp(dose*(breakage+pump)*1.9,0.,1.));
        rate+=dt*power*(front*drive.y*7.5-jet*3.45+skirt*2.1);
    }
    height=clamp(height+rate*dt,-.23,.26);
    float border=smoothstep(.005,.064,.5-max(abs(uv.x-.5),abs(uv.y-.5)));
    imageStore(next_foam,id,vec4(memory,height)*border);
    imageStore(next_flow,id,vec4(velocity,rate,0.)*border);
}
