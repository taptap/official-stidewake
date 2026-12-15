// Spray thrown off floating fenders and concrete piers. The emitter origin
// follows the long waves; only the suspended drops are drawn here.
shader_type spatial;
render_mode shading_model_particle_unlit, world_vertex_coords, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D lace_map : filter_linear_mipmap, repeat_enable;
uniform vec3 season=vec3(0.,1.,0.);
uniform vec3 solar=vec3(0.,1.,0.);
uniform vec3 radiance=vec3(1.);
varying vec4 spray;
varying vec3 grain;

void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    vec3 p=VERTEX;
    float wind=season.z;
    float mist=step(.82,seed.w);
    float phase=dot(p.xz,vec2(.91,.42));
    float front=.5+.5*cos(phase*1.17+season.x*3.68);
    float crest=smoothstep(-.22,.54,p.y+.27*wind)*(.18+.82*front*front);
    float energy=(.08+crest)*(.91+.41*wind);
    float age=fract(season.x/(.56+.65*seed.z+.53*mist)+seed.y);
    float rise=4.*age*(1.-age);
    float height=(.28+2.12*seed.z*seed.z)*energy;
    p.y+=mix(rise*height,(.17+1.13*seed.z)*age*energy,mist)-.04;
    p.xz+=age*vec2((seed.x-.5)*1.55,-.41-seed.y*.83);
    p.xz+=vec2(1.,.45)*age*age*mix(.27,2.35,mist)*(1.+wind);
    vec3 ray=p-CAMERA_POSITION_WORLD;
    float dist=length(ray);
    float fade=smoothstep(1.,5.,dist)*(1.-smoothstep(115.,182.,dist));
    float rim=pow(max(0.,dot(ray,solar)/max(dist,.001)),10.);
    vec3 ambient=vec3(.22,.41,.49)*(.14+.61*season.y);
    vec3 light=ambient+radiance*(.035+.35*rim);
    float radius=mix(.011+.039*seed.x+.00028*dist,.16+age*.97,mist)*(.75+.45*energy);
    vec2 uv=UV*2.-1.;
    uv.y*=mix(1.12+abs(2.*age-1.)*1.51,.59+.49*age,mist);
    VERTEX=p+(INV_VIEW_MATRIX*vec4(uv*radius,0.,0.)).xyz;
    float opacity=fade*smoothstep(.0,.09,age)*(1.-smoothstep(.33,1.,age));
    spray=vec4(light*(.71+seed.y*.63),opacity*min(.99,energy*1.23));
    grain=vec3(seed.xy+vec2(.04,-.13)*age,mist);
}

void fragment(){
    vec2 p=UV*2.-1.;
    float mask=max(0.,1.-dot(p,p));
    vec4 f=texture(lace_map,UV*.34+grain.xy);
    float froth=smoothstep(.21,.77,f.b+.55*f.a);
    ALBEDO=spray.rgb*COLOR.rgb;
    ALPHA=spray.a*COLOR.a*mask*mask*mix(.95,.44*froth,grain.z);
}
