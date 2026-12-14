// Local light transport between the pilot and the first opaque receiver.
// The ocean surface and the HDR medium are rendered by WaterBody.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never;
uniform highp sampler2D depth_map : hint_depth_texture;
uniform sampler2D drift_field : filter_linear_mipmap, repeat_enable;
uniform sampler2D flux_map : filter_linear_mipmap, repeat_enable;
uniform vec3 centre = vec3(0.);
uniform vec3 solar=vec3(0.,1.,0.);
uniform vec4 lights=vec4(1.,1.,0.,0.); // sun, inspection lamp, night, lamp drop
uniform float focus_gain=1.;
uniform float beam_gain=1.;
uniform float elapsed = 0.;
float column(vec2 origin, vec2 ray, vec2 anchor, float radius, float far_t) {
    float ss=dot(ray,ray)+.00001;
    vec2 delta=anchor-origin;
    float t=dot(delta,ray)/ss;
    vec2 p=delta-t*ray;
    float width=radius*inversesqrt(ss);
    float span=smoothstep(-width,width,t)-smoothstep(-width,width,t-far_t);
    return span*exp2(-dot(p,p)/(radius*radius))*min(3.0,width)*exp2(-.029*max(t,0.0));
}
// Folds of different wavelengths cross and deform. The coordinates are in
// the refracted light's plane, so a caustic stays put as the camera pans.
vec3 focus(vec2 q,float t){
    vec2 st=q*.084;
    vec2 warp=texture(flux_map,st*.71+vec2(t*.027,-t*.018)).ba-.5;
    vec2 a=texture(flux_map,st+warp*.099+vec2(-t*.016,t*.008)).rg;
    vec2 b=texture(flux_map,vec2(st.y,-st.x)*1.43-warp*.081+vec2(t*.024,t*.019)).rg;
    float flash=max(a.r*a.r,b.r*b.r*.78);
    float opening=smoothstep(-.33,.29,warp.x-.71*warp.y);
    float filament=smoothstep(.16,.97,flash)*(.36+1.16*a.g*b.g);
    float halo=max(a.g,b.g*.81);
    return (.35+.89*opening)*(vec3(.36,.61,.51)*filament+vec3(.018,.057,.092)*halo*halo);
}
void fragment() {
    vec3 eye=CAMERA_POSITION_WORLD;
    vec3 ray=normalize(VERTEX-eye);
    float device=texture(depth_map,SCREEN_UV).r;
    vec4 viewPoint=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,device,1.);
    vec3 viewRay=(VIEW_MATRIX*vec4(ray,0.)).xyz;
    float farDepth=abs(viewPoint.z/viewPoint.w)/max(.05,abs(viewRay.z));
    float limit=clamp(min(farDepth,-eye.y/max(.001,ray.y)),0.,54.);
    // The incoming ray is refracted into seawater. Slope maps +1 m up to horizontal travel.
    vec2 slope=-solar.xz*inversesqrt(max(.01,1.333*1.333-dot(solar.xz,solar.xz)));
    vec2 p=eye.xz-centre.xz+(eye.y+20.)*slope;
    vec2 v=ray.xz+ray.y*slope;
    float t=elapsed;
    vec3 toward=normalize(vec3(-slope.x,1.,-slope.y));
    vec3 hit=ray*min(64.,farDepth);
    vec3 n=cross(dFdx(hit),dFdy(hit));
    n*=-sign(dot(ray,n))*inversesqrt(max(1.e-16,dot(n,n)));
    float facing=max(0.,dot(n,toward));
    float receiver=facing*smoothstep(.4,2.,-eye.y-hit.y)*(1.-smoothstep(14.,33.,farDepth));
    vec3 pool=focus(p+v*min(farDepth,35.),t)*receiver*lights.x*focus_gain*exp2(-farDepth*.078);

    // Clusters of refracted shafts separate as they descend. Their centres
    // move in metres, independently of both view direction and field of view.
    float beam=0.;
    for (int i=0;i<16;i++) {
        float n=float(i);
        float j=fract(n*.317+.62);
        vec2 offset=vec2(sin(n*13.971)*17.3,cos(n*9.754)*12.8);
        offset+=vec2(.37*sin(t*.344+n),.33*cos(t*.47+n));
        float amp=.61+.36*cos(t*.47+n*7.);
        beam+=amp*column(p,v,offset,.24+j*j*1.45,limit);
    }
    for(int i=0;i<12;i++){
        float j=float(i);
        vec2 delta=vec2(.12*sin(2.39*j+.42*t),.088*cos(3.81*j+.39*t));
        vec2 well=i<7?vec2(-4.3,-6.8):vec2(7.1,-10.8);
        float width=.049+.33*fract(j*.733);
        beam+=column(p+eye.y*delta,v+ray.y*delta,well,width,limit)*1.55;
    }
    // A loose layer of sediment drifts just above the bottom. Integrate only
    // the visible segment so the shelf and the observation windows occlude it.
    float silt=0.;
    float haze=0.;
    for(int i=0;i<12;i++){
        float d=(float(i)+.5)*limit/12.;
        vec3 here=eye-centre+ray*d;
        vec2 uv=(here.xz-vec2(t*.18,t*.046))*.048+here.y*vec2(.014,.029);
        vec4 eddy=textureLod(drift_field,uv,3.1);
        float density=smoothstep(.39,.82,eddy.g+.38*(eddy.r-.5));
        float floorLayer=exp(-abs(here.y-.59-eddy.r*1.55)*1.19);
        float scattering=smoothstep(.72,4.85,d)*exp2(-.083*d);
        silt+=density*floorLayer*scattering;
        // The lamp sits below the eyes. Only count illuminated particles
        // inside its cone, not a uniform veil in front of the viewport.
        vec3 lampRay=viewRay*d+vec3(0.,lights.w,0.);
        float cone=smoothstep(.78,.983,abs(lampRay.z)/max(.001,length(lampRay)));
        haze+=cone*cone*(.28+.72*density)*scattering*exp2(-.139*d);
    }
    silt*=limit/12.;
    haze*=limit/12.;
    float ratio=clamp(.61+ray.y,0.,1.);
    float cosTheta=dot(ray,toward);
    float g=.56;
    float phase=(1.-g*g)/pow(max(.1,1.+g*g-2.*g*cosTheta),1.5);
    float h=max(0.,-eye.y-.348*limit*ray.y);
    vec3 loss=exp(-vec3(.084,.038,.035)*h*sqrt(1.+dot(slope,slope)));
    vec3 shaftTint=vec3(.392,.517,.394)*lights.x+vec3(.024,.056,.114)*lights.z;
    vec3 shafts=shaftTint*beam*loss*(.14+.86*ratio*ratio)*(.38+.44*min(3.1,phase));
    shafts*=smoothstep(.65,8.,limit);
    vec3 lamp=vec3(.008,.015,.015)*haze*lights.y;
    vec3 sand=vec3(.033,.047,.039)*silt*(.07+.78*lights.x+.33*lights.y);
    ALBEDO=shafts*beam_gain+pool+lamp+sand;
    ALPHA=1.0;
}
