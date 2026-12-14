// Neutral geometry in decimetres, oriented toward -Z. Lid strips wrap over
// the same cornea as the upper lash line. UV stores the motion constraints.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform vec3 tone=vec3(.32,.126,.066);
uniform vec3 surface=vec3(.49,.0,.0);
uniform vec3 expression=vec3(0.);
uniform vec3 look=vec3(0.);
uniform vec3 speech=vec3(0.);
uniform vec3 breath=vec3(0.);
varying vec3 local_pos;
void vertex(){
    local_pos=VERTEX;
    float id=surface.z;
    vec3 p=VERTEX;
    float k=UV.x*2.-1.;
    float side=sign(p.x);
    float w=pow(max(.0,1.-k*k),.747);
    if((id>.5 && id<2.5)||(id>7.5 && id<9.5)){
        float along=id<2.5?UV.y:1.-step(8.5,id);
        float band=id<2.5?1.:1.-UV.y;
        p.y+=band*w*((.103-.006*breath.z)*(.308-along)*expression.x+look.y*.012);
        p.z-=band*w*expression.x*.019;
    }else if(id>2.5 && id<3.5){
        p.y+=expression.y*(1.-UV.x*1.59)*.066+expression.z*.046*(1.-.59*UV.x)+side*.007;
        p.z-=.009*(1.-UV.x);
    }else if(id>3.5 && id<5.5){
        p.y+=w*speech.x*.119*(UV.y-.836)+speech.y*(.028*k*k-.005);
        p.x*=1.+.061*speech.y-.214*speech.z;
        p.z-=.007+speech.z*w*.04+abs(speech.y)*.019;
    }else if(id>5.5 && id<6.5){
        p.y-=speech.x*.076*(1.-smoothstep(-1.05,-.624,p.y))*smoothstep(-.26,.61,-p.z);
        p.z+=speech.x*.014*(1.-smoothstep(-1.,-.655,p.y));
    }else if(id>6.5 && id<7.5){
        float weight=1.-smoothstep(-.68,.36,p.y);
        p.x+=weight*breath.x*(.052+.031*sin(p.z*19.));
        p.z+=weight*breath.y*.043;
    }
    VERTEX=p;
}
float oval(vec2 p,vec2 c,vec2 r){
    vec2 u=(p-c)/r;return exp(-dot(u,u));
}
float hash21(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.1049,.1099));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float pore(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
void fragment(){
    vec3 p=local_pos;
    float id=surface.z;
    vec3 base=tone;
    vec3 lightOut=vec3(.0);
    float rough=surface.x;
    vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float edge=pow(1.-clamp(abs(dot(view,normalize(NORMAL))),0.,1.),3.);
    float occ=1.;
    if(id>.5 && id<1.5){
        vec2 pos=vec2((abs(p.x)-.321)*sign(p.x),p.y-.003);
        pos-=vec2(look.x*.068,look.y*.045);
        pos.x+=sign(p.x)*.006;
        vec2 q=pos/.077;
        float d=length(q);
        float phi=atan(q.y,q.x);
        float glint=oval(q,vec2(-.276,.296),vec2(.126,.099))+.34*oval(q,vec2(.461,-.36),vec2(.052,.084));
        float fibre=.095*sin(phi*63.+1.7*sin(phi*4.+d*6.))+.156*pore(vec2(phi*29.,d*3.4));
        float iris=smoothstep(.416,.523,d)*(1.-smoothstep(.789,1.,d));
        vec3 ink=vec3(.005,.006,.008)+tone*iris*(.821-.54*q.y+fibre);
        ink+=vec3(.072,.041,.013)*iris*exp(-pow((d-.5)*6.,2.));
        float w=4.*UV.x*(1.-UV.x);
        vec3 white=mix(vec3(.351,.213,.168),vec3(.544,.467,.381),w);
        base=mix(ink,white,smoothstep(.971,1.079,d));
        base*=.47+.41*smoothstep(.0,.61,1.-UV.y);
        lightOut=base*.153+tone*iris*.186+vec3(3.9,3.71,3.15)*glint;
        rough=.381;
    }else if(id>2.5 && id<3.5){
        float stria=pore(vec2((UV.x-.039*UV.y)*92.,UV.y*1.91));
        base*=.834+stria*.796+pow(1.-UV.x,6.)*.657+.518*UV.y;
    }else if(id>3.5 && id<4.5){
        float edgeTooth=abs(fract(p.x*15.2+.5)-.5)*2.;
        float recess=pow(1.-edgeTooth,6.);
        float cutoff=.584+.043*recess+.061*smoothstep(.053,.188,abs(p.x));
        float teeth=smoothstep(cutoff,cutoff+.078,UV.y)*smoothstep(.18,.51,speech.x);
        teeth*=(1.-.52*smoothstep(.104,.199,abs(p.x)))*(1.-.235*recess);
        base=mix(vec3(.065,.011,.014),vec3(.625,.544,.453),teeth);
        base+=vec3(.128,.019,.016)*(1.-smoothstep(.04,.34,UV.y));
        lightOut=vec3(.108,.09,.054)*teeth+vec3(.026,.002,.001);
    }else if(id>4.5 && id<5.5){
        base*=mix(1.119,.757,UV.y)*(.876+.211*pore(vec2(p.x*129.,p.y*20.)));
        base*=.722+.278*sin(UV.x*3.14159);
        lightOut=base*.162;rough=.438+UV.y*.147;
    }else if(id>5.5 && id<6.5){
        vec2 q=vec2(abs(p.x),p.y);
        vec2 st=p.xy+p.z*vec2(.267,.148);
        float micro=pore(st*207.);
        float marbling=.62*pore(st*13.)+.38*pore(st*53.);
        float blush=oval(q,vec2(.418,-.211),vec2(.203,.153))+.78*oval(q,vec2(.015,-.34),vec2(.14,.101));
        float socket=oval(q,vec2(.316,.047),vec2(.215,.129));
        float lip=oval(q,vec2(.0,-.619),vec2(.255,.121));
        float underside=oval(q,vec2(.066,-.43),vec2(.123,.051))+.52*oval(q,vec2(.0,-.735),vec2(.182,.053));
        float temple=oval(q,vec2(.686,.23),vec2(.191,.483));
        float face=smoothstep(.09,.45,-p.z);
        float front=smoothstep(.31,.755,-p.z);
        float ao=(1.-.481*socket-.09*lip-.43*underside-.216*temple)*mix(.31,1.,face);
        base*=mix(vec3(1.),vec3(1.037,.722,.747),blush)*ao*(.881+.155*marbling+.097*micro);
        base*=mix(vec3(1.),vec3(.913,.759,.728),socket);
        float sunspot=smoothstep(.738,.863,pore(st*107.)+.03*micro)*blush;
        base*=1.-.241*sunspot;
        base*=1.-.423*smoothstep(.32,.78,p.y);
        lightOut=base*vec3(.157,.119,.092)+edge*vec3(.104,.049,.028)*front;
        rough=.556-.087*blush-.052*oval(q,vec2(.0,-.234),vec2(.093,.443))+.102*(micro-.51);
        NORMAL=normalize(NORMAL+vec3(micro-.5,marbling-.5,.0)*.039);
        occ=.547+.453*ao;
    }else if(id>6.5 && id<7.5){
        vec2 st=vec2(UV.x*226.+sin(UV.y*6.7)*1.68,UV.y*5.7);
        float fine=pore(st);
        float strand=.433+fine*.794+.315*pore(st*vec2(.35,.5));
        float silk=pow(.5+.5*cos(UV.y*10.+p.x*2.+.191*fine),6.);
        base*=strand*(.813+.331*UV.y);
        lightOut=base*(.069+.181*silk)+vec3(.037,.025,.019)*edge*strand;
        rough=.515-.138*silk-.086*fine;
    }else if(id>7.5 && id<9.5){
        float top=1.-step(8.5,id);
        float crease=exp(-pow((UV.y-.673)*11.,2.));
        base*=1.-top*(.279*crease+.22*(1.-UV.y))-.131*UV.y;
        lightOut=base*.072;
    }else if(id>9.5){
        vec2 st=vec2(p.x+.77*p.z,p.y+.16*p.z);
        float weave=sin(st.x*446.)*sin(st.y*397.);
        float fold=pore(st*vec2(18.,9.));
        base*=.844+.212*fold+.085*weave;
        NORMAL=normalize(NORMAL+vec3(.065*weave,.163*(fold-.53),.01));
        lightOut=base*(.05+.125*edge);
    }
    ALBEDO=base;ROUGHNESS=rough;METALLIC=surface.y;
    SPECULAR=id<1.5?.037:(id<3.5?.115:.31);
    AO=occ;EMISSION=lightOut;
}