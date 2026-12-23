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
uniform vec3 drive;  // signed m/s, port and starboard loading

float bell(float t) { return exp(-t*t); }

float potential(vec2 p,float t) {
    vec2 u=.21*p+vec2(.09,-.063)*t;
    return textureLod(noise_map,u,3.).r+.38*textureLod(noise_map,u.yx*2.38+.053*t,4.).g;
}

// Waterline through the two tapered hulls in art/petrel.py.
float outer_chine(float z) {
    float stern=mix(2.27,2.08,smoothstep(-2.,2.36,z));
    float fore=mix(2.08,1.71,clamp((z-2.36)/1.54,0.,1.));
    return z<2.36 ? stern : mix(fore,1.08,clamp((z-3.9)/1.12,0.,1.));
}

void compute() {
    ivec2 id=ivec2(GLOBAL_INVOCATION_ID.xy);
    vec2 pixel=1.0/vec2(DISPATCH_SIZE.xy);
    vec2 uv=(vec2(id)+.5)*pixel;
    vec2 cell=vec2(frame.z,92./600.);
    vec2 p=patch.xy+(uv-.5)*cell/pixel;
    vec2 prev=uv+patch.zw*pixel/cell;
    float dt=frame.x;
    vec2 q=p*.058-vec2(.019,.008)*frame.y;
    vec4 eddy=textureLod(noise_map,q,3.);
    vec4 fine=textureLod(noise_map,vec2(q.y,-q.x)*2.41+frame.y*.035,4.);
    vec2 pos=p*.32;
    float clock=frame.y*.35;
    float value=potential(pos,clock);
    vec2 curl=vec2(potential(pos+vec2(0.,.12),clock)-value,
                   value-potential(pos+vec2(.12,0.),clock))*(1.25/.12);
    vec2 velocity=vec2(0.);
    vec3 memory=vec3(0.);
    float height=0.;
    float rate=0.;
    if(frame.w>.5 && min(prev.x,prev.y)>.005 && max(prev.x,prev.y)<.995) {
        vec4 oldFlow=textureLod(flow_in,prev,0.);
        vec2 back=prev-(oldFlow.xy+curl+vec2(.23,.09))*dt*pixel/cell;
        memory=textureLod(foam_in,back,0.).rgb;
        velocity=textureLod(flow_in,back,0.).xy*exp(-1.22*dt);
        // Diffuse along the backtraced flow, leaving the wave solver in world space.
        vec3 adjacent=textureLod(foam_in,back+vec2(pixel.x,0.),0.).rgb
                     +textureLod(foam_in,back-vec2(pixel.x,0.),0.).rgb
                     +textureLod(foam_in,back+vec2(0.,pixel.y),0.).rgb
                     +textureLod(foam_in,back-vec2(0.,pixel.y),0.).rgb;
        memory=mix(memory,adjacent*.25,min(.5,1.1*dt));
        // Two substeps keep the wave speed below the 2D CFL limit.
        height=textureLod(foam_in,prev,0.).a;
        float lap=textureLod(foam_in,prev+vec2(pixel.x,0.),0.).a
                 +textureLod(foam_in,prev-vec2(pixel.x,0.),0.).a
                 +textureLod(foam_in,prev+vec2(0.,pixel.y),0.).a
                 +textureLod(foam_in,prev-vec2(0.,pixel.y),0.).a-4.*height;
        rate=(oldFlow.z+dt*(3.17*lap/(frame.z*frame.z)-4.*height))*exp(-1.35*dt);
        memory=max(vec3(0.),memory*exp(-dt*vec3(.21,.065,1.5))-dt*vec3(.014,0.,0.));
    }
    vec2 axis=boat.zw;
    vec2 right=vec2(axis.y,-axis.x);
    vec2 delta=p-boat.xy;
    float side=dot(delta,right);
    float along=dot(delta,axis);
    float power=smoothstep(.18,15.,abs(drive.x));
    if(power>0. && abs(side)<7. && abs(along)<12.) {
        float beam=abs(side);
        float aft=5.02-along;
        float flank=beam-outer_chine(along);
        float age=max(aft,0.);
        float front=bell((flank-.16-.165*age)/(.30+.045*age))
            *smoothstep(-.45,.5,aft)*exp(-age/6.7)*(1.-smoothstep(7.4,11.,age));
        float skirt=bell(flank/.49)*smoothstep(-4.7,-3.4,along)*(1.-smoothstep(2.6,5.1,along));
        float jet=bell((beam-1.8-.53*(eddy.b-.5))/.66)*bell((along+6.12)/1.82);
        float core=bell(beam/2.4)*bell((along+6.68)/2.12);
        if(drive.x<0.) {
            front=bell((beam-2.04)/.67)*bell((along+4.39)/1.24);
            jet=bell((beam-1.7)/.86)*bell((along+2.3)/2.);
            core=0.;
        }
        float entry_load=side<0. ? drive.y : drive.z;
        float breakage=front*entry_load+.21*skirt;
        float pump=jet+.105*core;
        float turbulent=smoothstep(.26,.56,.6*eddy.b+.5*fine.b+.12*(entry_load-1.));
        float grain=smoothstep(.40,.64,textureLod(noise_map,p*.028+frame.y*.009,2.).b);
        float stern=pump*(.25+smoothstep(.40,.62,fine.b))*4.2;
        float margin=bell((beam-2.34-.10*(-4.3-along))/.67)
            *smoothstep(-11.,-7.,along)*(1.-smoothstep(-5.6,-4.3,along));
        float source=6.5*front*entry_load*turbulent+1.5*skirt*turbulent+stern+2.2*margin*grain;
        float dose=dt*power*(1.+.095*abs(drive.x));
        memory=min(vec3(.98,1.2,1.5),memory+dose*source*vec3(.16+1.05*grain,.55,1.2));
        vec2 push=right*sign(side)*(front*4.75+skirt*1.58+jet*.71)-axis*sign(drive.x)*pump*1.6;
        velocity=mix(velocity,push,clamp(dose*(breakage+pump)*8.5,0.,1.));
        rate+=dt*power*(front*entry_load*7.5-jet*3.45+skirt*2.1);
    }
    height=clamp(height+rate*dt,-.23,.26);
    float border=smoothstep(.005,.064,.5-max(abs(uv.x-.5),abs(uv.y-.5)));
    imageStore(next_foam,id,vec4(memory,height)*border);
    imageStore(next_flow,id,vec4(velocity,rate,0.)*border);
}
