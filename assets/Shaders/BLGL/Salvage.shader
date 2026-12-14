// UV.x holds a finish index and half the horizontal coordinate of the light box.
shader_type spatial;
render_mode shading_model_pbr,cull_disabled;
uniform sampler2D alloy : filter_linear_mipmap, repeat_enable;
uniform sampler2D scale_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D rooms : filter_linear_mipmap, repeat_disable;
uniform vec3 tide=vec3(0.,1.,1.);
varying vec3 rest;
void vertex(){
    rest=VERTEX;
    if(abs(UV.x-11.)<.1){
        VERTEX.x+=UV.y*UV.y*(.47+.28*sin(VERTEX.y*1.28+VERTEX.z+tide.x*1.2));
    }
}
void fragment(){
    vec3 n=normalize(NORMAL);
    vec3 v=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float fresnel=pow(1.-clamp(abs(dot(n,v)),0.,1.),4.);
    vec3 weights=n*n;weights*=weights;
    weights/=max(.0001,weights.x+weights.y+weights.z);
    vec3 p=rest*.32;
    vec4 xy=texture(alloy,p.xy);
    vec4 xz=texture(alloy,p.xz);
    vec4 yz=texture(alloy,p.yz);
    vec4 tex=weights.x*yz+weights.y*xz+weights.z*xy;
    vec3 dp=weights.x*vec3(.0,yz.rg-.5)+weights.y*vec3(xz.r-.5,.0,xz.g-.5)+weights.z*vec3(xy.rg-.5,.0);
    vec2 st=vec2(rest.x-.617*rest.z,rest.y+.29*rest.z);
    vec4 oxide=texture(alloy,st*vec2(.163,.064));
    vec4 shell=texture(scale_map,st*.71);
    float rust=smoothstep(.53,.81,.66*oxide.b+.48*tex.b+.13*tex.a);
    float growth=smoothstep(.61,.88,.42*oxide.a+.37*tex.b+.39*shell.b+.168*n.y);
    float c=floor(UV.x+.05);
    vec3 col=vec3(.012,.022,.031);
    vec3 lamp=vec3(0.);
    float rough=.38;
    float metal=.37;
    float ao=1.;
    if(c<8.||c==12.||c==13.||c==16.){
        if(c==1.)col=vec3(.83,.749,.537);
        if(c==2.)col=vec3(.063,.099,.128);
        if(c==3.){col=vec3(.831,.331,.068);metal=.79;rough=.269;}
        if(c==4.)col=vec3(.882,.037,.009);
        if(c==5.)col=vec3(1.,.453,.012);
        if(c==6.)col=vec3(.008,.231,.153);
        if(c==7.)col=vec3(.457,.782,.672);
        if(c==12.)col=vec3(.496,.445,.305);
        if(c==13.){col=vec3(.232,.067,.021);rust=max(.36,rust);}
        if(c==16.)col=mix(col,vec3(1.,.44,.018),step(.48,fract(rest.x*1.25-rest.y*.91+rest.z*.4)));
        float chips=smoothstep(.65,.87,tex.b+.17*oxide.a);
        col=mix(col,vec3(.071,.099,.109),chips);
        col=mix(col,vec3(.247,.049,.013)*(.52+tex.a),rust*.89);
        col=mix(col,vec3(.019,.121,.074)*shell.b+shell.a*vec3(.31,.11,.049),growth*.81);
        col*=.719+.49*tex.a+.14*oxide.a;
        rough+=.43*rust+.14*growth+.17*(tex.a-.5);
        metal*=1.-max(rust,growth);
        dp+=vec3(shell.rg-.5,.0)*growth*.48;
        ao=.82+.18*shell.b-.32*growth;
        // A small warm return inside the ROV's light cone counters red loss at depth.
        lamp=col*vec3(.16,.041,.022)*tide.y*(.36+.64*max(0.,n.y));
    }else if(c>=20.){
        vec2 uv=vec2((UV.x-c)*2.,UV.y);
        vec3 hot=vec3(5.8,1.28,.139);
        vec3 cool=vec3(.099,1.363,1.91);
        if(c<28.){
            float slot=c-20.;
            vec2 cell=vec2(mod(slot,4.),floor(slot*.25));
            vec2 nearUV=clamp(.037+.926*uv,.015,.985);
            vec2 farUV=clamp(.17+.66*uv+.191*vec2(v.x,-v.y)*sign(rest.z),.013,.987);
            vec2 light=texture(rooms,(cell+farUV)*.25).rg;
            float mask=texture(rooms,(cell+nearUV)*.25).b;
            float power=.8+.19*sin(41.*slot)+.019*sin(3.2*tide.x+slot);
            lamp=(light.r*hot+light.g*cool)*power*(1.-.97*mask);
            lamp*=.51+.51*tex.a;
        }else{
            vec2 cell=vec2(mod(c-28.,2.),2.+floor((c-28.)*.5));
            vec2 ink=texture(rooms,(cell+clamp(uv,.004,.996))*vec2(.5,.25)).rg;
            lamp=(hot*ink.r+cool*ink.g)*(.58+.19*oxide.a);
        }
        col=vec3(.007,.061,.066);
        lamp+=vec3(.081,.208,.271)*fresnel;
        // Frosted sign panels stay legible in the ROV beam; windows keep the sharp glint.
        dp*=.085;rough=c<28.?.156:.68;metal=c<28.?.21:0.;
    }else if(c==8.){
        vec3 reflection=reflect(-v,n);
        vec3 lightDir=normalize(vec3(.33,.87,-.17));
        float spec=pow(max(0.,dot(reflection,lightDir)),18.);
        float prism=smoothstep(.19,.33,reflection.y+.07*tex.g);
        col=vec3(.009,.089,.108);metal=.56;rough=.183;
        lamp=vec3(.019,.136,.174)*(.26+fresnel+tex.a*.32)*(.19+.81*tide.y);
        lamp+=vec3(.166,.586,.72)*(.39*prism+spec)*(.27+tex.a)*tide.y;
        dp*=.14;
    }else if(c==11.){
        col=vec3(.064,.231,.072)*(.22+.76*UV.y);metal=0.;
    }else{
        if(c==9.)lamp=vec3(6.1,1.24,.109);
        if(c==10.)lamp=vec3(.063,2.41,2.073);
        if(c==14.)lamp=vec3(.076,.551,.635);
        if(c==15.)lamp=vec3(5.31,.064,.006);
        lamp*=.72+.32*tex.r;rough=.239;
    }
    ALBEDO=col;
    NORMAL=normalize(n+dp*.81);
    ROUGHNESS=clamp(rough,.12,.94);
    METALLIC=metal;
    AO=ao;
    SPECULAR=.39;
    EMISSION=lamp;
}
