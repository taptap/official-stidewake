// Laminated panes over the wheelhouse. Local glass coordinates keep the rain
// still on the moving boat; the horizon and reflected cloud bank stay outside.
shader_type spatial;
render_mode shading_model_pbr, blend_mix, depth_draw_never;
uniform sampler2D cloud_reflection : filter_linear_mipmap, repeat_enable;
uniform sampler2D beads : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_vec=vec3(.3,.2,.9);
uniform vec3 zenith=vec3(.27,.48,.56);
uniform float rain=0.;
uniform float detail_amount=1.;
varying vec3 pane;
varying vec3 across;
varying float front;
void vertex(){
    vec3 tangent=vec3(-NORMAL.z,0.,NORMAL.x);
    tangent/=max(length(tangent),.001);
    across=(MODEL_MATRIX*vec4(tangent,0.)).xyz;
    pane=vec3(dot(VERTEX,tangent),VERTEX.y,VERTEX.x);
    front=step(.65,NORMAL.z);
}
void fragment(){
    // The two wipers leave fans of cleaner glass above the parked blades.
    vec2 w=vec2(abs(pane.z)-.27,(pane.y-1.822)*1.34);
    float swept=front*smoothstep(.18,.24,w.y-.32*w.x)*smoothstep(-.23,-.18,w.x)
               *(1.-smoothstep(.78,.818,length(w)));
    vec4 drops=texture(beads,pane.xy*.67);
    float film=(.038+.94*rain)*(1.-.84*swept)*detail_amount;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec3 ray=reflect(-eye,NORMAL);
    float fresnel=pow(1.-clamp(dot(eye,NORMAL),0.,1.),3.);
    vec2 env=vec2(.5+atan(ray.x,ray.z)*.15915494,.006+.631*asin(clamp(ray.y,0.,.999)));
    vec4 field=texture(cloud_reflection,env);
    float silver=mix(field.g*field.g,field.a*field.a,smoothstep(.14,.72,sun_vec.y));
    float sky=smoothstep(-.08,.29,ray.y);
    float glint=pow(max(0.,dot(ray,sun_vec)),35.);
    vec3 cloud=vec3(.014,.057,.081)*(1.-field.r)+vec3(.074,.111,.128)*field.b;
    cloud+=vec3(1.,.63,.39)*silver*(.42+.77*glint)*(1.-rain);
    vec3 sea=vec3(.038,.113,.16)*(.72+.74*field.b);
    vec3 reflected=zenith*(mix(sea,cloud,sky)+vec3(.042,.091,.11)*exp(-abs(ray.y)*8.));
    float seal=smoothstep(.004,.034,min(UV.x,1.-UV.x))*smoothstep(.007,.058,min(UV.y,1.-UV.y));
    float brow=smoothstep(.06,.32,UV.y);
    vec3 ripple=across*(drops.r-.5)+cross(across,NORMAL)*(drops.g-.5);
    NORMAL=normalize(NORMAL+ripple*film*.59);
    ALBEDO=vec3(.004,.016,.022)*(.3+.7*seal);
    EMISSION=(reflected*(.72+fresnel*2.7)*(.32+.68*brow)+vec3(.04,.106,.14)*film*drops.b)*seal*detail_amount;
    METALLIC=.42;
    ROUGHNESS=.091+.23*(1.-seal)+film*(.09*drops.a-.051*drops.b);
    ALPHA=1.-(.36+.23*brow)*(1.-fresnel)*seal*detail_amount;
}
