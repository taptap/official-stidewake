// Reef substrate. U = species + half the local width; V follows growth.
shader_type spatial;
render_mode shading_model_pbr,cull_disabled;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D nacre : filter_linear_mipmap, repeat_enable;
uniform sampler2D crust : filter_linear_mipmap, repeat_enable;
uniform sampler2D lobes : filter_linear_mipmap, repeat_enable;
uniform vec3 tide=vec3(0.,.8,.3);
uniform vec3 sub=vec3(0.);
uniform vec3 drift=vec3(.46,.15,1.);
varying vec3 world;
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float c=floor(UV.x+.01);
    if(c==10.||c==11.||c==15.||c==5.||c==7.){
        float t=tide.x;
        float w=UV.y*UV.y;
        float sway=sin(world.z*.47+t*1.63+world.y*.84)+.51*sin(world.x*1.32-t*2.17);
        vec2 d=world.xz-sub.xz;
        float a=max(0.,1.-length(world-sub)/5.);
        vec2 flow=drift.xy*(.77+.433*sway)+vec2(.13,.061)*sway;
        flow+=d*inversesqrt(.07+dot(d,d))*a*a*1.76;
        // All links at a sea fan junction share the same displacement.
        if(c==5.||c==7.)w=.118*smoothstep(1.68,4.3,VERTEX.y);
        else if(c==15.){
            w*=.14;
            flow.y+=.37*sin(world.x*7.+t*1.62+UV.y*3.);
        }else VERTEX.y-=w*(1.-smoothstep(.41,2.94,length(world-sub)))*1.56;
        VERTEX.xz+=flow*w;
        VERTEX.y-=w*.084*dot(flow,flow);
    }
}
void fragment(){
    float c=floor(UV.x+.01);
    float u=(UV.x-c)*2.;
    float k=UV.y;
    vec3 wn=normalize(NORMAL);
    float rim=pow(1.-clamp(abs(dot(wn,normalize(CAMERA_POSITION_WORLD-VERTEX))),0.,1.),3.);
    vec3 m=abs(wn);
    vec3 w=m*m*m*m;
    w/=max(.001,w.x+w.y+w.z);
    vec3 p=world;
    vec3 q=p*.131;
    vec4 tex=texture(mineral,q.yz)*w.x+texture(mineral,q.xz)*w.y+texture(mineral,q.xy)*w.z;
    vec3 fine=p*(c<2.5?.317:.86);
    vec4 yz=texture(nacre,fine.yz);
    vec4 xz=texture(nacre,fine.xz);
    vec4 xy=texture(nacre,fine.xy);
    vec4 cells=yz*w.x+xz*w.y+xy*w.z;
    vec3 dp=w.x*vec3(.0,yz.rg-.5)+w.y*vec3(xz.r-.5,.0,xz.g-.5)+w.z*vec3(xy.rg-.5,.0);
    float grit=tex.r*.76+tex.a*.24;
    float pattern=tex.g;
    float wave=sin(2.4*p.x+1.39*p.z+2.81*tex.g+sin(.868*p.y));
    float up=smoothstep(.12,.89,wn.y);
    // A current excites successive patches rather than flashing the entire reef.
    float crest=sin(1.36*tide.x-.95*p.x-.68*p.z+1.83*pattern+.74*p.y);
    float night=1.-smoothstep(.06,.72,tide.y);
    float wake=1.-smoothstep(1.2,6.,length(p-sub));
    float pulse=night*(.17+.83*smoothstep(-.21,.94,crest)+.38*wake);
    vec3 col=vec3(.111,.143,.146);
    float gloss=.736;
    float metal=0.;
    vec3 glow=vec3(.0);
    float occlusion=.68+.32*cells.b;
    if(c<.5){
        float silt=smoothstep(.16,.69,pattern+.12*wave+.21*grit);
        float rip=17.6*p.z+3.4*p.x+2.15*sin(p.x*1.347+p.z*.892)+4.2*sin(p.x*.651)+1.35*pattern;
        float ridge=.77*sin(rip)+.23*sin(rip*2.);
        col=mix(vec3(.088,.121,.099),vec3(.484,.449,.347),silt);
        col*=(.77+.39*grit+.17*silt*ridge)*(.76+.34*cells.b);
        vec4 sand=texture(crust,p.xz*1.07);
        col*=.77+.52*sand.b+.23*sand.a;
        dp=dp*.23+vec3(sand.r-.5,0.,sand.g-.5)*.72-vec3(.036,0.,.172)*silt*(cos(rip)+.39*cos(2.*rip));
    }else if(c<2.5){
        float dip=12.4*p.y+.97*p.x-.69*p.z+3.42*pattern+.52*wave;
        float seam=smoothstep(.43,1.,cos(dip)+.31*sin(dip*2.9));
        float lichen=smoothstep(.49,.73,grit+.167*up-.138*wave);
        col=mix(vec3(.031,.044,.063),vec3(.282,.146,.081),smoothstep(.31,.71,pattern));
        col=mix(col,vec3(.062,.19,.114),lichen);
        col=mix(col,vec3(.502,.439,.302),smoothstep(.86,1.19,up+.31*grit-.186*pattern));
        col*=.45+.59*cells.b+.11*wave-.21*seam;
        col+=vec3(.169,.064,.033)*smoothstep(.61,.87,tex.b+.23*cells.a);
        // Iron deposits, a chalk shelf and dark basalt mark the three outer buoys.
        if(tide.z==2.)col=mix(col,vec3(.382,.132,.039)*cells.b,.66*seam);
        if(tide.z==3.)col=mix(col,vec3(.59,.614,.47)*cells.b,.64*up);
        if(tide.z==4.)col*=vec3(.56,.62,.95);
        dp+=vec3(tex.r-.49,seam*.49-.25,tex.g-.5)*.51;
        occlusion*=.67+.33*up;
        vec4 shells=texture(crust,p.yz*.53)*w.x+texture(crust,p.xz*.53)*w.y+texture(crust,p.xy*.53)*w.z;
        float colony=lichen*(1.-seam);
        col=mix(col,vec3(.473,.416,.292),shells.a*colony);
        col*=.79+.49*shells.b;
        glow=vec3(.004,.063,.093)*colony*smoothstep(.53,.86,cells.a)*pulse;
    }else if(c==10.||c==11.){
        float vein=1.-smoothstep(.009,.068,abs(u-.5));
        float stria=.5+.5*cos(117.*u+4.*k+sin(k*13.));
        col=mix(vec3(.009,.039,.032),c==10.?vec3(.243,.286,.073):vec3(.062,.213,.121),.64*k+.27*pattern+.15*wave);
        col*=.41+.57*k+.19*stria+.44*vein;
        glow=col*k*((.13+.31*rim)*tide.y+vec3(.015,.053,.094)*night);
        gloss=.361;
        dp*=.23;
    }else if(c>=12.&&c<=14.){
        metal=.462;
        col=c<12.5?vec3(.458,.494,.414):vec3(.245,.099,.047);
        col=mix(col,vec3(.133,.052,.013),smoothstep(.39,.741,pattern+.11*wave));
        col=mix(col,vec3(.063,.176,.096),smoothstep(.619,.91,grit+.18*up));
        if(c==14.)glow=vec3(.061,.614,.68);
    }else if(c==17.){
        // Project the labyrinth from the pole so grooves can cross the crown.
        float a=6.2831853*u;
        vec2 disc=vec2(sin(a),cos(a))*k;
        vec4 tissue=texture(lobes,disc*1.31+vec2(.21,.63)+.059*(tex.rg-.5));
        vec3 peak=mix(vec3(.111,.212,.159),vec3(.287,.19,.089),smoothstep(.32,.72,pattern));
        float ridge=smoothstep(.08,.94,tissue.b);
        col=mix(vec3(.079,.108,.074),peak,ridge)*(.29+.58*cells.b+.19*up);
        float fold=(.64+.26*ridge+.15*grit)*(1.-.68*smoothstep(.59,.93,k));
        col*=fold;occlusion*=fold;
        glow=vec3(.064,.81,.74)*fold*(.083*ridge+tissue.a)*pulse*(.31+.69*up);
        dp=dp*.49+vec3(tissue.r-.5,0.,tissue.g-.5)*1.94;
        gloss=.58;
    }else{
        float patchiness=.5+.5*sin(p.z*.49+p.x*.39+.84*pattern);
        float lip=0.;
        if(c==3.||c==4.||c==8.){
            col=c==3.?vec3(.49,.143,.057):(c==4.?vec3(.509,.276,.098):vec3(.243,.087,.094));
            float folds=sin(37.6991*u+grit*5.6)+.32*cos(75.3982*u);
            float ribs=.5+.5*sin(389.5575*u+folds*3.1+10.*k);
            float ring=.5+.5*cos(k*157.+5.14*folds+tex.b*4.2);
            float edge=abs(k-.5)+.026*(grit-.5);
            lip=1.-smoothstep(.015,.081,edge);
            col=mix(col*vec3(.26,.094,.19),col,smoothstep(.03,.39,k));
            col*=.36+.21*ribs+.27*ring+.28*up;
            col+=vec3(.241,.124,.068)*(1.-smoothstep(.071,.17,edge))*ribs;
            occlusion*=.49+.51*smoothstep(.02,.47,k);
        }else if(c==5.||c==7.){
            col=mix(vec3(.136,.029,.013),vec3(.461,.125,.066),patchiness);
            lip=step(6.5,c);
        }else if(c==9.){
            float flute=.5+.5*sin(50.26548*u+4.*k+tex.r*3.);
            lip=1.-smoothstep(.019,.109,abs(k-.56)+.017*flute);
            col=mix(vec3(.124,.037,.043),vec3(.531,.157,.066),smoothstep(.08,.57,k+.21*patchiness));
            col*=(.43+.27*flute+.42*cells.b)*(.076+.924*(1.-smoothstep(.61,.83,k)));
            occlusion*=.34+.66*smoothstep(.0,.28,k)*(1.-smoothstep(.65,.86,k));
        }else if(c==15.){
            col=mix(vec3(.211,.086,.104),vec3(.152,.321,.288),patchiness)*(.3+.77*k);
            lip=smoothstep(.51,.76,k);
        }else{
            col=c==6.?vec3(.517,.21,.129):vec3(.302,.121,.116);
            lip=smoothstep(.57,.93,k);
            col*=.34+.51*k+.29*up;
        }
        float dots=smoothstep(.31,.72,cells.a);
        col+=vec3(.153,.106,.074)*dots;
        col=mix(col,c==15.?vec3(.412,.67,.532):vec3(.769,.598,.372),lip*(.16+.47*dots));
        if(tide.z==2.)col=mix(col,vec3(.024,.353,.306),.79*patchiness*(1.-lip));
        if(tide.z==3.)col=mix(col,vec3(.734,.749,.622),.32+.36*up);
        if(tide.z==4.)col=mix(col,vec3(.19,.061,.093),.48*(1.-lip));
        col*=.41+.72*cells.b+.24*dots+.21*wave;
        vec3 bio=mix(vec3(.031,.79,.96),vec3(.097,.41,.58),patchiness);
        float polyps=smoothstep(.42,.82,cells.a)*smoothstep(.27,.74,pattern+.15*wave);
        float tissueLight=.039*up+.051*cells.b+lip*(.049+.17*pattern);
        if(c==5.||c==7.)tissueLight+=.068*patchiness;
        glow=bio*(tissueLight+.62*polyps)*pulse;
        // Thin growth edges transmit light from behind the plates and fans.
        float through=max(0.,dot(-wn,MAIN_LIGHT_DIRECTION));
        glow+=col*vec3(.264,.137,.081)*(.13+.26*up+.29*rim+.14*dots+through*(.38+.79*lip))*tide.y;
        if(c==15.)glow+=lip*vec3(.052,.271,.246)*pulse;
        dp*=.83;
        gloss=.473;
    }
    NORMAL=normalize(wn+(dp-wn*dot(wn,dp))*.79);
    ALBEDO=max(vec3(0.),col);
    ROUGHNESS=clamp(gloss+.21*(tex.a-.5),.24,.97);
    SPECULAR=.29;
    METALLIC=metal;
    AO=occlusion;
    EMISSION=glow;
}
