// Salt aerosol, low-angle crepuscular rays and a restrained horizontal
// diffraction streak. Depth tests prevent shaft blooms on nearby objects.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never;
uniform highp sampler2D depth_field : hint_depth_texture;
uniform sampler2D drift_field : filter_linear_mipmap, repeat_enable;
uniform vec3 solar=vec3(0.,.1,1.);
uniform vec3 colour=vec3(.8,.27,.073);
uniform float clock_s=0.;
void fragment(){
    vec3 v=normalize(VERTEX-CAMERA_POSITION_WORLD);
    vec3 centre=(VIEW_MATRIX*vec4(solar,0.)).xyz;
    vec3 localRay=(VIEW_MATRIX*vec4(v,0.)).xyz;
    vec4 clip=PROJECTION_MATRIX*vec4(centre,1.);
    vec2 uv=vec2(.5)+vec2(.5,-.5)*clip.xy/max(.0001,clip.w);
    vec4 raw=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(depth_field,SCREEN_UV).r,1.);
    float distanceToSurface=abs(raw.z/raw.w)/max(.05,abs(localRay.z));
    float mu=max(0.,dot(solar,v));
    float farLayer=smoothstep(67.,485.,distanceToSurface);
    float nearLayer=smoothstep(21.,121.,distanceToSurface);
    float sunset=1.-smoothstep(.05,.48,solar.y);
    vec2 angle=localRay.xy*centre.z-centre.xy*localRay.z;
    // Anchor the shafts to the solar meridian. Only the optical flare turns with the lens.
    vec3 east=vec3(solar.z,0.,-solar.x)/max(.001,length(solar.xz));
    float theta=atan(dot(v,cross(solar,east)),dot(v,east)+.00001)*.159154943;
    vec2 wind=vec2(theta-clock_s*.00071,.18+clock_s*.0019);
    float phase=textureLod(drift_field,wind,4.1).g*.67+textureLod(drift_field,wind,2.7).g*.33;
    float sunMask=0.;
    for (int i=0;i<7;i++){
        float a=float(i)*2.39996;
        vec2 q=uv+vec2(cos(a)*.006,sin(a)*.011);
        float z=texture(depth_field,q).r;
        sunMask+=smoothstep(.9983,.99988,z)/7.;
    }
    sunMask*=smoothstep(0.,.06,min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y)))*step(.01,centre.z);
    // Integrate separate sea-spray banks instead of whitening the whole horizon.
    // Their footprints stay in world space as the camera crosses the harbour.
    float banks=0.;
    for(int i=0;i<6;i++){
        float f=float(i);
        float t=76.+f*(29.+f*14.);
        // Banks are ordered by distance. Later weights are also zero.
        if(distanceToSurface<=t*.68) break;
        vec3 p=CAMERA_POSITION_WORLD+v*t;
        vec2 coord=(p.xz-vec2(clock_s*1.47,clock_s*.32))*.0037;
        vec4 eddy=textureLod(drift_field,coord+vec2(p.y*.009,0.),3.);
        float ribbon=exp(-abs(p.y-3.-f*1.9-11.*(eddy.r-.5))/(2.+f*1.7));
        float fill=smoothstep(.27,.76,eddy.g+.32*eddy.r-.12);
        banks+=ribbon*fill*smoothstep(t*.68,t*1.16,distanceToSurface);
    }
    float corona=pow(mu,141.)*.47+pow(mu,16.)*.048;
    float shaft=smoothstep(.47,.68,phase)*pow(mu,8.)*smoothstep(-.04,.073,v.y);
    shaft*=smoothstep(.034,.19,length(cross(v,solar)))*smoothstep(78.,345.,distanceToSurface);
    float flare=exp(-abs(angle.y)*245.)*exp(-abs(angle.x)*6.3)*.49;
    float mist=pow(mu,6.)*exp(-abs(v.y-.066)*6.)*farLayer;
    vec3 warmth=colour*(nearLayer*(.31*mist+.347*shaft)+sunMask*(.54*corona+.3*flare));
    vec3 scatter=mix(vec3(.031,.148,.239),vec3(.49,.214,.049),sunset*pow(mu,7.));
    ALBEDO=warmth*sunset+scatter*banks*colour.r*(.32+.25*sunset);
    ALPHA=1.;
}
