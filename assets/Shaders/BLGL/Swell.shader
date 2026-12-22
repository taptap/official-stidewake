// The ordinary opaque pass also works on devices without the HDR water pass.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;

uniform sampler2D lace_map : filter_linear_mipmap, repeat_enable;
uniform vec3 ocean_center = vec3(0.0);
uniform vec3 water_color = vec3(.002,.034,.047);
uniform vec3 scatter_color = vec3(.005,.064,.076);
uniform vec3 sun_direction = vec3(.15,.23,.96);
uniform vec3 sun_radiance = vec3(1.0);
uniform float foam_threshold = .39;
uniform float rain = 0.0;
uniform vec2 vessel = vec2(0.0);
uniform vec2 course = vec2(0.0,1.0);
uniform float throttle = 0.0;
uniform float bow_load = 1.0;
uniform float astern = 0.0;
varying float entry;
uniform float scan_radius = -5.0;
uniform float time_s = 0.0;
uniform float shutter_travel = 0.0;
uniform vec4 wave0 = vec4(0.0);
uniform vec4 wave1 = vec4(0.0);
uniform vec4 wave2 = vec4(0.0);
uniform vec4 wave3 = vec4(0.0);
uniform vec4 wave4 = vec4(0.0);
uniform vec4 wave5 = vec4(0.0);
uniform vec4 wave6 = vec4(0.0);
uniform vec4 wave7 = vec4(0.0);
varying vec3 swell;

// (dh/dx, height, dh/dz), using the same phases as the hull and tow.
vec3 wave(vec2 p, vec4 w) {
    float a=dot(p,w.xy)+w.z;
    vec2 gradient=-sin(a)*w.xy;
    return vec3(gradient.x,cos(a),gradient.y)*w.w;
}

// Sub-grid wind waves affect reflection, not the eight-wave hull sample.
vec2 ripple(vec2 p, vec2 k, float amplitude) {
    return k * amplitude * sin(dot(p,k) - sqrt(9.81 * length(k)) * time_s);
}

void vertex() {
    vec2 s=VERTEX.xy*2.0;
    vec2 edge=max(abs(s)-vec2(.32),vec2(0.0))/.68;
    vec2 p=ocean_center.xz+56.0*s+sign(s)*2444.0*edge*edge*edge*edge;
    swell=wave(p,wave0)+wave(p,wave1)+wave(p,wave2)+wave(p,wave3)
         +wave(p,wave4)+wave(p,wave5)+wave(p,wave6)+wave(p,wave7);
    swell*=1.0-smoothstep(110.0,470.0,length(p-ocean_center.xz));
    // Compact path has no storage images. Raise the two entry waves directly.
    vec2 side=vec2(course.y,-course.x);
    float x=dot(p-vessel,side);
    float run=(mix(5.24,-4.91,astern)-dot(p-vessel,course))*(1.-2.*astern);
    float u=(abs(x)-mix(1.12,1.86,astern)-.364*run)/(.55+.06*max(0.,run));
    entry=throttle*bow_load*exp(-u*u)*smoothstep(-.55,.83,run)*(1.-smoothstep(2.1,12.,run));
    p+=side*sign(x)*entry*.15;
    VERTEX=vec3(p.x,swell.y+.48*entry,p.y);
    NORMAL=vec3(0.0,1.0,0.0);
}
void fragment() {
    vec2 p=VERTEX.xz;
    vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float footprint=max(shutter_travel,max(length(dFdx(p)),length(dFdy(p))));
    float fine=1.0/sqrt(1.0+36.0*footprint*footprint);
    vec2 advect=p+swell.xz*1.4-vec2(.26,.115)*time_s;
    vec4 a=texture(lace_map,advect*.029);
    vec4 b=texture(lace_map,vec2(advect.y-.27*advect.x,advect.x+.27*advect.y)*.116);
    vec4 c=texture(lace_map,advect*vec2(.31,.64));
    vec2 chop=ripple(p,vec2(1.53,.78),.032)+ripple(p,vec2(2.72,-.64),.017)
             +ripple(p,vec2(2.31,3.75),.008)+ripple(p,vec2(7.45,2.67),.004);
    chop+=(b.yx-.5)*.19+(c.xy-.5)*.23*fine;
    vec2 slope=-swell.xz+chop*fine*(1.0+.58*rain);
    float aBow=(mix(5.24,-4.91,astern)-dot(p-vessel,course))*(1.-2.*astern);
    vec2 beam=vec2(course.y,-course.x);
    float side=dot(p-vessel,beam);
    float width=.55+.06*max(0.,aBow);
    float flank=(abs(side)-mix(1.12,1.86,astern)-.364*aBow)/width;
    slope+=(beam*sign(side)+course*.364*(1.-2.*astern))*entry*flank*(.96/width);
    vec2 offset=p-vessel;
    float aft=-dot(offset,course)*(1.-2.*astern);
    float across=abs(dot(offset,vec2(course.y,-course.x)));
    float age=clamp((aft+3.0)/48.0,0.0,1.0);
    float drift=(a.b-.45)*3.0+swell.y*.74+.18*sin(aft*3.0-time_s*11.0);
    float wash=exp(-abs(across-1.88-.264*aft+drift)/(.5+age*1.9))*smoothstep(-3.0,1.0,aft);
    float churn=exp(-abs(across-1.75-drift*.4)/(.79+age*3.0))*smoothstep(3.8,5.1,aft);
    float wake=clamp((wash*1.8+churn*1.62)*throttle*(1.0-age),0.0,1.0);
    wake=max(wake,entry);
    float trail=smoothstep(.4,1.35,wake+.61*b.a+.42*c.b+.59*a.b-.34)*min(1.0,wake*3.8);
    trail*=.42+.58*smoothstep(.23,.68,.54*a.a+.46*c.b);
    float foam=smoothstep(foam_threshold,.78,swell.y*.34+length(slope)*.62)*smoothstep(.42,.89,c.a+.31*b.b);
    vec2 jet=p-vec2(-23.7,215.45);
    jet.x=abs(jet.x)-11.0;
    float impact=length(jet)+1.7*(a.b-.43);
    float boil=(1.0-smoothstep(1.0,8.0,impact))*(.5+.38*b.a+.3*sin(impact*4.13-time_s*4.3));
    foam=clamp(max(foam,max(trail,boil)),0.0,1.0);
    vec3 n=normalize(vec3(slope.x,1.0,slope.y)+vec3(b.x-.5,0.0,c.y-.5)*(wake+boil));
    vec3 ray=reflect(-view,n);
    float spec=clamp(dot(ray,normalize(sun_direction)),0.0,1.0);
    float fresnel=pow(1.0-clamp(dot(view,n),0.0,1.0),4.0);
    float day=clamp(sun_radiance.r*.33,0.0,1.0);
    float focus=1.0/(1.0+9.0*(1.0-fine*fine));
    vec3 glitter=(pow(spec,1150.0*focus)*2.9*focus+pow(spec,98.0)*.145)*sun_radiance*(1.0-.89*rain);
    float dusk=(1.-smoothstep(.14,.46,sun_direction.y))*smoothstep(1.7,4.8,sun_radiance.r)*(1.-rain);
    float edge=1.-smoothstep(.02,.32,abs(ray.y-.07));
    vec3 horizon=mix(vec3(.123,.055,.095),vec3(.74,.25,.084),pow(spec,5.));
    vec3 sky=mix(vec3(.021,.057,.108),vec3(.18,.31,.53),day);
    sky=mix(sky*.55,horizon,dusk*edge);
    float crest=smoothstep(-.12,.64,swell.y)*smoothstep(.02,.23,length(slope));
    vec3 glow=sky*fresnel+scatter_color*crest*(.13+.51*spec)+glitter;
    if (CAMERA_POSITION_WORLD.y<0.0) {
        n=-n;
        glow=vec3(.014,.16,.21)*(.31+day)*(.57+.62*b.b+max(0.0,-view.y));
    }
    float ping=1.0-smoothstep(0.0,1.65,abs(length(offset)-scan_radius));
    NORMAL=n;
    ALBEDO=mix(water_color,vec3(.72,.82,.85),foam);
    ROUGHNESS=mix(.103+rain*.09+.09*(1.0-fine*fine),.6,foam);
    METALLIC=0.0;
    SPECULAR=.32;
    vec3 air=vec3(.008,.128,.14)*(.54*wake+.64*entry)*(.18+.82*day);
    EMISSION=(glow+air)*(1.0-foam)+vec3(.23,.4,.42)*trail*(1.0-age)+vec3(.02,3.0,3.4)*ping;
}
