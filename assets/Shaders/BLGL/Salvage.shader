// UV.x: finish + U/2 for glazing and paint. V otherwise holds baked accessibility or frond growth.
shader_type spatial;
render_mode shading_model_pbr,cull_disabled;
uniform sampler2D alloy : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scale_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rooms : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tide=vec3(0.,1.,1.);
varying vec3 rest;
// Use the unclamped pane gradients on both layers and keep the footprint inside its atlas cell.
vec3 roomSample(vec2 cell,vec2 coord,vec2 dx,vec2 dy){
    float inset=max(.008,max(length(dx),length(dy)));
    return textureGrad(rooms,(cell+clamp(coord,inset,1.-inset))*.25,dx*.25,dy*.25).rgb;
}
void vertex(){
    rest=VERTEX;
    if(abs(UV.x-11.)<.1){
        VERTEX.x+=UV.y*UV.y*(.19+.15*sin(VERTEX.y*1.28+VERTEX.z+tide.x*1.2));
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
    vec4 oxide=texture(alloy,st*vec2(.193,.064));
    vec4 pores=texture(scale_map,st*.77);
    vec4 a=texture(crust,rest.yz*.63);
    vec4 b=texture(crust,rest.xz*.63);
    vec4 d=texture(crust,rest.xy*.63);
    vec4 skin=weights.x*a+weights.y*b+weights.z*d;
    vec3 relief=weights.x*vec3(0.,a.rg-.5)+weights.y*vec3(b.r-.5,0.,b.g-.5)+weights.z*vec3(d.rg-.5,0.);
    float c=floor(UV.x+.05);
    vec2 uv=vec2((UV.x-c)*2.,UV.y);
    vec2 dx=clamp(dFdx(uv)*.68,-.125,.125);
    vec2 dy=clamp(dFdy(uv)*.68,-.125,.125);
    float ao=(c==11.||c>=20.)?1.:.32+.68*sqrt(clamp(UV.y,0.,1.));
    float up=smoothstep(.19,.97,n.y);
    float bed=1.-smoothstep(.16,3.23,rest.y-.64*oxide.b);
    float growth=smoothstep(.49,.84,.56*skin.b+.31*tex.b+.29*oxide.a+.17*up+.18*bed+.14*(1.-ao));
    float rust=smoothstep(.43,.67,.53*oxide.b+.42*tex.b+.19*skin.b+.22*(1.-ao));
    vec3 col=vec3(.013,.019,.021);
    vec3 lamp=vec3(0.);
    float rough=.56;
    float metal=.09;
    if(c<8.||c==13.||c==14.||c==16.||c>=28.){
        if(c==1.)col=vec3(.54,.49,.377);
        if(c==2.||c==14.){col=vec3(.078,.101,.103);metal=.55;}
        if(c==3.){col=vec3(.39,.209,.083);metal=.69;rough=.34;}
        if(c==4.)col=vec3(.32,.065,.035);
        if(c==5.)col=vec3(.574,.298,.052);
        if(c==6.)col=vec3(.059,.142,.13);
        if(c==7.)col=vec3(.251,.327,.275);
        if(c==13.){col=vec3(.129,.036,.016);rust=max(.53,rust);}
        if(c==16.)col=mix(col,vec3(.54,.293,.074),step(.48,fract(rest.x*1.25-rest.y*.91+rest.z*.4)));
        if(c>=28.){
            vec2 cell=vec2(mod(c-28.,4.),2.+floor((c-28.)*.25));
            float ink=roomSample(cell,uv,dx,dy).r;
            vec3 enamel=vec3(.627,.563,.414);
            col=c==33.?mix(enamel,vec3(.37,.043,.016),ink):mix(vec3(.025,.039,.036),enamel,ink);
            rust*=c==32.?.29:.64;
            growth*=.44;
        }
        // Exposed metal at the chipped edge gives way to rough oxide and run-off below.
        float chip=smoothstep(.64,.75,tex.b+.19*skin.b+.09*pores.a);
        col=mix(col,vec3(.051,.063,.064),chip);
        vec3 ferric=mix(vec3(.058,.021,.012),vec3(.302,.097,.031),smoothstep(.19,.76,oxide.a));
        col=mix(col,ferric*(.34+.85*tex.a),rust*.93);
        col*=.57+.47*tex.a+.27*oxide.a+.13*pores.b;
        metal=mix(metal,.73,chip)*(1.-rust);
        rough+=.27*rust-.16*chip*(1.-rust)+.26*(tex.a-.5);
        dp*=1.81+1.28*rust;
    }else if(c==8.||(c>=20.&&c<28.)){
        vec3 reflection=reflect(-v,n);
        float shine=smoothstep(.19,.93,reflection.y+.14*tex.a);
        col=vec3(.009,.032,.034);metal=.22;rough=.193;
        dp*=.13;
        growth*=.47;
        if(c>=20.){
            float slot=c-20.;
            vec2 cell=vec2(mod(slot,4.),floor(slot*.25));
            vec2 delta=vec2(sign(rest.z)*v.x,v.y);
            vec2 farUV=clamp(.154+.692*uv+.26*delta,.01,.99);
            vec2 nearUV=clamp(.038+.924*uv+.055*delta,.01,.99);
            vec2 light=roomSample(cell,farUV,dx,dy).rg;
            float mask=roomSample(cell,nearUV,dx,dy).b;
            float power=slot<2.?1.:(slot==3.?.37:(slot==7.?.135:0.));
            vec2 inset=min(uv,1.-uv);
            float clear=smoothstep(.0,.14,min(inset.x,inset.y)+.081*(tex.a-.59));
            float crack=0.;
            if(slot==2.||slot==4.||slot==5.||slot==7.){
                vec2 scale=vec2(slot>4.?-.968:.968,.968);
                vec2 pane=.5+(uv-.5)*scale;
                crack=roomSample(vec2(2.+mod(slot,2.),3.),pane,dx*scale,dy*scale).r;
            }
            lamp=(vec3(4.29,1.17,.188)*light.r+vec3(8.14,3.21,.78)*light.g)*power;
            lamp+=vec3(.059,.164,.176)*light.r*tide.y;
            lamp*=clear*(1.-.98*mask)*(.49+.53*tex.a)*(1.-.71*fresnel);
            col+=vec3(.23,.28,.26)*crack;
            rough+=.32*crack;
            growth+=.49*(1.-clear);
        }
        lamp+=vec3(.076,.205,.236)*shine*(.11+fresnel)*tide.y;
    }else if(c==11.){
        col=vec3(.115,.181,.055)*(.19+.81*UV.y)*(.33+pores.b);
        growth=0.;metal=0.;rough=.49;
        lamp=col*.13*tide.y*UV.y;
    }else if(c==12.||c>=17.){
        col=mix(vec3(.037,.052,.048),vec3(.27,.241,.152),skin.b);
        if(c==17.)col=vec3(.43,.39,.28);
        if(c==18.)col=vec3(.344,.132,.041);
        if(c==19.)col=vec3(.063,.082,.024);
        col*=.34+.78*pores.b+.33*tex.a;
        rough=.82;metal=0.;dp+=relief;
    }else{
        lamp=c==15.?vec3(1.93,.17,.031):vec3(12.71,4.28,.85);
        lamp*=.57+.64*tex.a;rough=.27;growth*=.19;
    }
    float silt=up*smoothstep(.31,.88,.61*oxide.a+.46*skin.b+.38*bed);
    vec3 film=mix(vec3(.023,.043,.025),vec3(.117,.134,.063),pores.b);
    film=mix(film,vec3(.52,.439,.321),skin.a);
    col=mix(col,film,growth*.94);
    col=mix(col,vec3(.397,.353,.237)*(.59+.55*pores.b),.74*silt);
    float cover=max(growth,silt);
    dp+=relief*(.22+1.4*growth);
    ALBEDO=col*(.56+.44*ao);
    NORMAL=normalize(n+dp-n*dot(dp,n));
    ROUGHNESS=clamp(mix(rough,.87,cover),.12,.94);
    METALLIC=metal*(1.-cover);
    AO=ao;
    SPECULAR=.39;
    EMISSION=lamp*(1.-.84*cover);
}
