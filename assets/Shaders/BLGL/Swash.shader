// Intertidal surfaces. V holds substrate and loss of cover from art/erosion.py.
// Project in world metres: the water mark stays level even on a rolled caisson.
shader_type spatial;
render_mode shading_model_pbr, world_vertex_coords;
uniform sampler2D bed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sediment : filter_linear_mipmap, repeat_enable;
uniform sampler2D fouling : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D film_map : filter_linear, repeat_disable;
uniform vec4 patch_uv=vec4(0.);
// Sea time, rain, daylight, source (FFT, still, or compact swell).
uniform vec4 surf=vec4(0.);
uniform vec4 wave0=vec4(0.);
uniform vec4 wave1=vec4(0.);
uniform vec4 wave2=vec4(0.);
uniform vec4 wave3=vec4(0.);
uniform vec4 wave4=vec4(0.);
uniform vec4 wave5=vec4(0.);
uniform vec4 chop1=vec4(0.);
uniform vec4 chop2=vec4(0.);
uniform vec4 chop3=vec4(0.);
uniform vec4 chop4=vec4(0.);
uniform vec4 chop5=vec4(0.);
uniform vec4 chop6=vec4(0.);
uniform vec4 chop7=vec4(0.);
uniform vec4 chop8=vec4(0.);
varying vec4 shore;

vec4 film_at(vec2 p){
    vec2 uv=p*patch_uv.z+patch_uv.xy;
    vec2 edge=abs(uv-.5);
    vec4 water=textureLod(film_map,uv,0.);
    water.x+=water.w*patch_uv.w;
    return water*(1.-smoothstep(.35,.47,max(edge.x,edge.y)));
}

// xy samples the current surface, zw the same fixed shoreline 0.73 s ago.
// Wave phases travel with -omega*t. Undo Swell's horizontal displacement
// twice, exactly as spectrum.height does for the hull.
vec2 shore_phase(vec4 q,vec4 w,float omega){
    return vec2(dot(q.xy,w.xy),dot(q.zw,w.xy))+w.z+vec2(0.,.73*omega);
}
vec4 unchop(vec4 q,vec4 w,float sharpness){
    float k=length(w.xy);
    float omega=sqrt(k*(9.81+.000074*k*k));
    vec2 shift=sin(shore_phase(q,w,omega))*(sharpness*w.w/max(k,.0001));
    return w.xyxy*shift.xxyy;
}
vec4 correction(vec4 q){
    return unchop(q,wave0,.85)+unchop(q,wave1,.85)+unchop(q,wave2,.85)
        +unchop(q,wave3,.85)+unchop(q,wave4,.85)+unchop(q,wave5,.85)
        +unchop(q,chop1,1.15)+unchop(q,chop2,1.15)+unchop(q,chop3,1.15)+unchop(q,chop4,1.15)
        +unchop(q,chop5,1.15)+unchop(q,chop6,1.15)+unchop(q,chop7,1.15)+unchop(q,chop8,1.15);
}
vec3 swell(vec4 q,vec4 w){
    float k=length(w.xy);
    float omega=sqrt(k*(9.81+.000074*k*k));
    vec2 phase=shore_phase(q,w,omega);
    return w.w*vec3(cos(phase),omega*sin(phase.x));
}
vec3 contact(vec2 p){
    vec4 q=p.xyxy+correction(p.xyxy);
    q=p.xyxy+correction(q);
    return swell(q,wave0)+swell(q,wave1)+swell(q,wave2)
        +swell(q,wave3)+swell(q,wave4)+swell(q,wave5)
        +swell(q,chop1)+swell(q,chop2)+swell(q,chop3)+swell(q,chop4)
        +swell(q,chop5)+swell(q,chop6)+swell(q,chop7)+swell(q,chop8);
}

void vertex(){
    vec2 p=VERTEX.xz;
    shore=vec4(0.);
    float band=floor(UV.y+.012);
    bool blade=band==4. || band==6.;
    if(surf.w>.5 && blade){
        shore=film_at(p);
    }else if(surf.w<-.5 && length(CAMERA_POSITION_WORLD-VERTEX)<110.){
        vec3 s=contact(p);
        s.z=clamp(s.z,-2.,2.);
        float reach=s.x+.09+.35*max(0.,s.z);
        shore=vec4(s.x,max(reach,s.y-.24),max(reach,s.y),s.z);
    }
    if(blade && surf.w!=0.){
        // Pinned holdfast, soft tip. Lift wet blades and let them trail the crest.
        float tip=UV.y-band;
        float immersed=1.-smoothstep(-.15,.36,VERTEX.y-shore.x);
        float phase=dot(p,vec2(1.62,.83))-tip*2.7;
        float push=sin(surf.x*2.39+phase)+.34*sin(surf.x*4.12+phase*1.27);
        float bend=tip*tip*(.024+.118*immersed+.035*surf.y);
        VERTEX.xz+=bend*vec2(push+.49*shore.w,.57*push+.48*cos(phase+surf.x*2.1));
        VERTEX.y+=bend*(.31*push*push+immersed*(.79+.28*shore.w));
    }
}

// A bead pulls a tapering tail down a fixed groove. The gravity axis is
// shared on adjacent triangles, including the bevels on folded steel.
vec3 trickle(vec2 uv,float channel){
    float x=uv.x*9.7;
    float seed=fract(sin(floor(x)*17.171)*311.43);
    float phase=uv.y*1.87+surf.x*(.56+1.39*seed)+seed*12.7;
    float head=fract(phase+.12)-.12;
    float dx=fract(x)-.23-.54*seed+.047*sin(uv.y*21.+seed*34.)+.027*channel;
    float drop=1.-smoothstep(.005,.053,abs(head));
    float width=.036+.045*drop+.014*seed;
    float mask=(1.-smoothstep(.4,1.,abs(dx)/width))*smoothstep(-.06,.008,head)*(1.-smoothstep(.08,.57,head));
    return vec3(mask,mask*dx/width,mask*drop);
}

void fragment(){
    vec3 n=normalize(NORMAL);
    float substrate=floor(UV.y+.012);
    float wear=clamp(UV.y-substrate,0.,1.);
    float access=substrate<2.5?.31+.69*sqrt(clamp(UV.x,0.,1.)):.52+.48*smoothstep(0.,.51,wear);
    // Broken aggregate has sharper facets than intact, cast concrete.
    vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
    face*=sign(dot(face,n))/max(length(face),.0000001);
    if(substrate<.5)n=normalize(mix(n,face,.42*smoothstep(.08,.47,wear)));
    vec3 w=n*n;w*=w;
    w/=w.x+w.y+w.z;
    vec3 p=VERTEX*.321;
    vec4 a=texture(bed,p.zy);
    vec4 b=texture(bed,p.xz);
    vec4 c=texture(bed,p.xy);
    vec4 rock=a*w.x+b*w.y+c*w.z;
    vec3 bump=w.x*vec3(0.,a.g-.5,a.r-.5)+w.y*vec3(b.r-.5,0.,b.g-.5)+w.z*vec3(c.rg-.5,0.);
    // Two vertical projections keep the runs plumb even on the 45° bevels.
    // The marine crust wraps around the undersides as well.
    vec3 flow=VERTEX*vec3(.123,.155,.123);
    vec4 pools=mix(texture(sediment,flow.xy),texture(sediment,flow.zy),w.x);
    vec3 runoff=VERTEX*vec3(.47,.13,.47)+.006*pools.rar;
    float streaks=texture(bed,runoff.xy).a*w.z+texture(bed,runoff.zy).a*w.x;
    vec3 steel=VERTEX*vec3(.337,.455,.337);
    vec4 plate=mix(texture(sheet,steel.xy),texture(sheet,steel.zy),w.x);
    vec3 reef=VERTEX*.68+vec3(.009,.014,.009)*pools.rar;
    vec4 shells=texture(fouling,reef.xy)*w.z+texture(fouling,reef.zy)*w.x+texture(fouling,reef.xz)*w.y;
    float tide=VERTEX.y+.63*(pools.r-.5)+.19*(shells.b-.4)+.21*(rock.b-.5);
    float damp=1.-smoothstep(.66,1.61,tide+.44*(streaks-.36));
    float wash=1.-smoothstep(.12,.82,tide);
    float streak=smoothstep(.285,.794,streaks*.89+plate.b*.38+pools.b*.34);
    float exposure=smoothstep(.12,.73,rock.b);
    float pits=.46+.69*exposure+.32*rock.b;
    vec3 grain=VERTEX*1.075;
    float sand=texture(bed,grain.xy).b*w.z+texture(bed,grain.zy).b*w.x+texture(bed,grain.xz).b*w.y;
    float ribWidth=fwidth(UV.y)*66.;
    float metal=0.;
    float rough=.8;
    vec3 oxide=mix(vec3(.037,.018,.01),vec3(.342,.105,.036),smoothstep(.23,.84,pools.a*.67+rock.a*.33));
    vec3 tint=vec3(.15);
    if(substrate<.5){
        float breach=smoothstep(.14,.48,wear+.32*(rock.a-.26));
        float rim=4.*breach*(1.-breach);
        vec3 cement=mix(vec3(.163,.171,.158),vec3(.422,.381,.313),pools.b);
        vec3 gravel=mix(vec3(.025,.038,.036),vec3(.235,.202,.154),exposure);
        tint=mix(cement,gravel,breach);
        tint=mix(tint,oxide,streak*(.9-.51*breach));
        tint+=vec3(.22,.18,.133)*rim*exposure;
        tint*=pits*(.76+.39*pools.a-.31*wear)*(.42+smoothstep(.03,.52,rock.b)*.62);
        tint*=.56+.88*sand;
        bump*=2.9+3.9*breach;
        rough=.86-.14*exposure+.095*breach;
    }else if(substrate<2.5){
        // Oxide creeps out from fasteners, eats through the free edge, and
        // leaves islands of faded red lead over blackened steel.
        float loss=.54*wear+.43*plate.b+.34*rock.a+.23*pools.g+.23*(1.-sand);
        float peeled=smoothstep(.425,.49,loss);
        vec3 primer=mix(vec3(.104,.036,.023),vec3(.477,.123,.043),plate.a);
        tint=mix(primer,vec3(.045,.058,.062),peeled);
        float scale=smoothstep(.53,.78,loss+.16*streak);
        if(substrate>1.5){
            scale=.51+.49*smoothstep(.19,.72,rock.a+.36*pools.b);
            tint=vec3(.068,.046,.032);
            peeled=1.;
        }
        tint=mix(tint,oxide,scale)*(.18+plate.a)*(.47+1.09*sand);
        if(substrate<1.5){
            tint*=1.-.45*smoothstep(.71,.97,wear);
        }else{
            // Corroded transverse ribs, filtered out before they alias at sea.
            float rib=smoothstep(.28,.99,cos(wear*414.69));
            float relief=(1.-smoothstep(.12,.49,ribWidth))*smoothstep(0.,.01,wear);
            tint*=1.+(.72*rib-.15)*relief;
        }
        metal=(.13+.62*peeled)*(1.-scale);
        rough=.46+.39*scale+.08*(1.-exposure);
        bump*=.72+2.29*scale;
    }
    if(substrate<2.5){
        float belt=1.-smoothstep(.94,1.53,tide+.22*streak);
        float weed=belt*smoothstep(.18,.65,.46*pools.g+.5*shells.b+.26*rock.a+.21*n.y);
        float salt=exp(-abs(tide-1.45+.17*streak)*11.)*smoothstep(.07,.51,rock.a+.38*pools.a);
        float chalk=smoothstep(.47,.87,shells.b+.16*pools.b+.23*rock.a)*belt;
        vec3 algae=mix(vec3(.012,.029,.012),vec3(.137,.161,.041),pools.b*exposure);
        tint=mix(tint,algae*pits,weed*.94);
        tint=mix(tint,vec3(.011,.023,.019)*pits,wash*.79);
        float lime=clamp(chalk*(.23+shells.a*1.17)+salt*.99,0.,1.);
        tint=mix(tint,vec3(.56,.502,.39)*pits,lime);
        rough=mix(rough,.49,damp*.94);
        rough=mix(rough,.84,lime);
        metal*=1.-max(weed,lime);
        bump+=vec3(shells.rg-.5,shells.r-.5)*belt*(.21+1.96*chalk);
        tint*=1.-.29*damp;
    }else if(substrate<3.5){
        float flutes=cos(UV.x*113.097)*(1.-smoothstep(.012,.032,fwidth(UV.x)));
        float lip=smoothstep(.12,.69,wear)*(1.-smoothstep(.751,.837,wear));
        vec3 calcite=mix(vec3(.31,.224,.16),vec3(.75,.696,.566),sand);
        tint=mix(vec3(.017,.013,.009),calcite,lip)*(.48+.71*sand+.22*flutes);
        bump=vec3(n.z,.18,-n.x)*flutes*.24+.98*bump;
        rough=.51+.25*lip;
    }else if(substrate==5.){
        float seam=abs(UV.x-.5);
        float arc=wear-.51*seam*seam+.038*(sand-.5);
        float bands=sin(arc*115.+1.2*sin(arc*36.))*(1.-smoothstep(.013,.038,fwidth(arc)));
        vec3 nacre=mix(vec3(.011,.019,.029),vec3(.12,.165,.175),wear*wear*(.36+rock.a));
        tint=nacre*(.29+1.12*sand+.25*bands);
        tint+=vec3(.24,.133,.042)*smoothstep(.73,.96,arc)*(.17+exposure)*smoothstep(.21,.61,sand);
        tint*=.35+.65*smoothstep(.005,.067,seam);
        bump=bump*.52+n.zxy*.053*bands;
        rough=.215+.21*rock.b;
    }else{
        float rib=exp(-abs(UV.x-.5)*26.);
        float fibre=sin(121.*UV.x+3.*wear+1.2*sand)*(1.-smoothstep(.01,.033,fwidth(UV.x)));
        float edge=smoothstep(.32,.5,abs(UV.x-.5));
        vec3 blade=mix(vec3(.039,.099,.012),vec3(.192,.102,.018),substrate<5.?pools.g*.66:.93);
        tint=mix(vec3(.004,.014,.007),blade,.3+.49*wear+.21*pools.g)*(.3+1.36*sand+.13*fibre);
        tint+=vec3(.099,.092,.022)*(rib+edge*(.21+.57*sand));
        bump=bump*.76+n.zxy*fibre*.056;
        rough=.34+.09*rock.a;
    }
    // Stains outlast the moving sheet. Narrow streams stay in existing channels
    // while their beads and normals run down, rather than sliding the rock UVs.
    vec3 falling=VERTEX*vec3(1.26,.63,1.26)+.019*pools.rar;
    falling.y+=surf.x*.55;
    vec4 stream=texture(bed,falling.xy)*w.z+texture(bed,falling.zy)*w.x;
    float rivulet=smoothstep(.28,.78,.79*streaks+.58*stream.a+.21*rock.b);
    float mark=VERTEX.y+.18*(rock.b-.5)+.24*(pools.r-.5)-.21*rivulet;
    vec3 eye=CAMERA_POSITION_WORLD-VERTEX;
    float distanceEye=length(eye);
    float nearShore=abs(surf.w)*(1.-smoothstep(38.,97.,distanceEye));
    // Sample at the pixel, not the corners of long corrosion panels.
    vec4 water=shore;
    if(surf.w>.5)water=film_at(VERTEX.xz);
    float wet=nearShore*(1.-smoothstep(.02,.41,mark-water.z));
    float film=nearShore*(1.-smoothstep(-.055,.117,mark-water.y));
    float edge=4.*film*(1.-film);
    vec3 runs=vec3(0.);
    if(wet>0. && distanceEye<17.){
        runs=w.z*trickle(VERTEX.xy,streaks)+w.x*trickle(VERTEX.zy,streaks);
        runs*=wet*(1.-smoothstep(6.,17.,distanceEye))*smoothstep(-.08,.13,VERTEX.y-water.x);
    }
    float bead=wet*rivulet*smoothstep(.18,.67,stream.a+.24*stream.b);
    float coat=max(max(film,bead),runs.x);
    tint*=1.-.26*wet-.14*coat;
    rough=mix(rough,min(rough,.34),wet);
    rough=mix(rough,.145+.09*stream.b,coat);
    metal*=1.-.81*coat;
    vec3 ripple=vec3(stream.r-.5,stream.g-.5,stream.r-.5);
    bump=mix(bump,bump*.38+ripple*(1.22+2.37*bead),coat);
    bump+=vec3(w.z*runs.y,.18*edge+.44*runs.z,w.x*runs.y);
    ALBEDO=max(tint,vec3(.002))*(.46+.54*access);
    NORMAL=normalize(n+bump-n*dot(n,bump));
    ROUGHNESS=clamp(rough,.1,.95);
    METALLIC=metal;
    SPECULAR=.41+.18*coat;
    CLEARCOAT=coat;
    CLEARCOAT_ROUGHNESS=.14-.072*runs.x;
    // Thin convex menisci catch the bright sky above the reflected horizon.
    float sky=smoothstep(.04,.67,reflect(-normalize(eye),NORMAL).y);
    EMISSION=vec3(.44,.633,.76)*surf.z*(1.-.61*surf.y)*access*sky*(.43*runs.z+.154*runs.x+.051*edge);
    AO=access;
}
