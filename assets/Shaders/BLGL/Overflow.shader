// The channel mesh samples height as 26.1 * UV.y^2. Its V coordinate
// therefore tracks flight time, with the lip fixed and the fall accelerating.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D spray_map : filter_linear_mipmap, repeat_enable;
uniform vec3 season=vec3(.0,1.,.0);
varying vec3 rest;
void vertex(){
    rest=VERTEX;
    float t=season.x;
    if(UV.y>1.5){
        float h=UV.y-2.;
        VERTEX.x+=h*(.54*sin(t*1.75+rest.z)+.27*season.z);
        VERTEX.y+=h*(.49*sin(t*3.2+rest.x)+.24*cos(t*5.45+rest.z));
    }else{
        float fall=UV.y;
        float release=t-2.31*fall;
        float drift=sin(3.3*release+rest.x*.92)+.42*sin(6.7*release+rest.z*3.1);
        float spread=(UV.x*2.-1.)*sin(release*5.1+rest.x*.74);
        VERTEX.x+=fall*(.10+.32*fall+.28*season.z)*(drift+.51*spread);
        VERTEX.z+=.28*fall*sin(4.3*release+rest.x*1.6);
    }
}
void fragment(){
    float t=season.x;
    float light=.085+.915*season.y;
    if(UV.y>1.5){
        // Impact mist travels upward and out, separately from the falling water.
        float h=UV.y-2.;
        vec2 pos=vec2(rest.x*.118+rest.z*.06,rest.y*.132);
        vec4 fog=texture(spray_map,pos-vec2(.073,.267)*t);
        float puff=texture(spray_map,pos*1.94+vec2(-.15,-.71)*t).b;
        float spray=smoothstep(.28,.84,fog.b*.8+puff*.43+fog.a*.28);
        float rim=4.*UV.x*(1.-UV.x);
        ALBEDO=vec3(.78,.929,.98)*light*(.77+.55*puff);
        ALPHA=rim*smoothstep(.04,.29,h)*(1.-smoothstep(.36,.98,h))*(.018+.61*spray);
    }else{
        float fall=UV.y;
        float travel=2.31*fall-t;
        // A common envelope survives alpha blending across the overlapping ribbons.
        vec4 mass=texture(spray_map,vec2(rest.x*.083,travel*.183));
        float lane=rest.x*.41+UV.x*.32+.13*mass.b;
        vec4 threads=texture(spray_map,vec2(lane,travel*.74));
        vec4 flecks=texture(spray_map,vec2(lane*2.3,travel*1.83));
        float volume=smoothstep(.19,.78,mass.b*.82+threads.b*.3);
        float white=smoothstep(.34,.95,threads.b*.74+flecks.a*.44+mass.b*.32);
        float rim=4.*UV.x*(1.-UV.x);
        float breakup=mix(1.,smoothstep(.14,.73,threads.b*.72+flecks.b*.43),fall*.87);
        float density=(.085+.42*volume+.26*white)*breakup;
        ALBEDO=mix(vec3(.19,.46,.56),vec3(.94,.99,1.),.21+.49*volume+.30*white)*light;
        ALPHA=density*rim*(.81+.2*season.z)*(1.-smoothstep(.95,1.,fall));
    }
}
