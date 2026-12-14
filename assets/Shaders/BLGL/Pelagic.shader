shader_type spatial;
render_mode shading_model_pbr,cull_disabled;
uniform vec3 tide=vec3(0.,1.,0.);
uniform sampler2D skin : filter_linear_mipmap, repeat_enable;
uniform vec3 sub=vec3(.0);
varying vec3 rest;
varying float tailBeat;
void vertex(){
    vec3 p=VERTEX;
    rest=p;
    tailBeat=0.;
    vec3 base=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    float t=tide.x;
    if(tide.z>1.5){
        float a=smoothstep(1.,7.36,-p.z);
        float phase=t*1.676+p.z*.503;
        float roll=sin(t*1.676-1.7);
        float flex=a*(1.422*sin(phase)+.183*roll);
        float fin=max(.0,abs(p.x)-1.48)*smoothstep(-4.,-2.05,p.z);
        VERTEX.y+=flex+.147*fin*sin(t*1.18+.42*p.x)+.056*fin*roll;
        VERTEX.z+=a*.138*sin(phase*2.);
        NORMAL.z-=NORMAL.y*(.71*a*cos(phase)-.253*sin(phase)*a);
    }else if(tide.z>.5){
        float a=abs(p.x)*.19;
        float beat=t*2.02+base.x*.037-1.83*a+.718*p.z;
        float stroke=a*a*(1.82*sin(beat)+.3*cos(beat*2.));
        VERTEX.y+=stroke;
        VERTEX.x*=1.-stroke*stroke*.033;
        NORMAL.x-=sign(p.x)*a*.63*sin(beat);
        VERTEX.x+=max(0.,-p.z-1.76)*.149*sin(t*2.12+p.z*.91);
    }else{
        vec3 wp=(MODEL_MATRIX*vec4(p,1.)).xyz;
        vec3 dir=wp-sub;
        float flee=1.-smoothstep(1.44,6.71,length(dir));
        float id=floor(UV.y);
        float hinge=max(0.,(fract(UV.y)-.23)*1.35);
        float phi=t*2.17+base.y+id*9.763;
        float dart=t*(12.3+.18*mod(id,6.))+id*4.078;
        tailBeat=sin(dart-hinge*1.5);
        VERTEX.x+=.246*sin(phi)+.106*tailBeat*hinge*hinge;
        VERTEX.y+=.21*sin(t*2.011+id*2.337)+flee*(mod(id,2.)*2.-1.)*1.11;
        VERTEX.z+=.174*cos(phi*1.44);
    }
}
void fragment(){
    vec3 p=rest;
    vec3 v=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float edge=pow(1.-clamp(abs(dot(normalize(NORMAL),v)),0.,1.),3.);
    vec3 col=vec3(.017,.045,.064);
    vec3 glint=vec3(0.);
    if(tide.z>1.5){
        vec2 st=vec2(p.z,p.x*.61+p.y*.72)*.437;
        vec4 mottling=texture(skin,st);
        float grey=.42*mottling.r+.58*mottling.g;
        vec4 grain=texture(skin,st*vec2(.79,3.26));
        float diff=.28*grey+.17*grain.g+.021*sin(p.z*14.);
        float bib=(1.-smoothstep(-.57,-.37,p.y+diff)) * smoothstep(-4.,-.7,p.z);
        float barnacles=smoothstep(.63,.838,grain.b)*smoothstep(2.,5.8,p.z);
        col=mix(vec3(.012,.018,.026),vec3(.092,.128,.153),grey);
        col=mix(col,vec3(.49,.535,.509),bib)+.421*barnacles;
        col+=vec3(.169,.193,.18)*smoothstep(.717,.894,grain.r+.17*grey);
        col*=.62+.48*grain.a+.22*mottling.g;
        if(abs(UV.x-26.)<.4) col=vec3(.012,.014,.019);
        if(abs(UV.x-27.)<.4){
            vec3 cream=vec3(.512,.549,.506)*(.37+.69*grey);
            float pleat=smoothstep(1.59,2.66,p.z)*(1.-smoothstep(1.5,1.78,abs(p.x)));
            col=mix(cream,col*.93,pleat);
        }
        if(UV.x>27.5) col=mix(col,vec3(.65,.65,.569),smoothstep(3.,4.5,abs(p.x)+.67*grey));
        NORMAL=normalize(NORMAL+vec3(mottling.a-.5,mottling.b-.36,.0)*.092);
    }else if(tide.z>.5){
        float front=abs(p.x)*.627+p.z;
        vec4 freckles=texture(skin,p.xz*.78);
        float speck=smoothstep(.56,.78,freckles.b);
        float line=smoothstep(.91,1.01,front)*(1.-smoothstep(1.07,1.135,front));
        col=mix(col,vec3(.214,.414,.426),smoothstep(.73,1.4,front)*(.42+.36*freckles.r));
        col+=vec3(.441,.627,.636)*speck*smoothstep(.6,1.3,abs(p.x));
        col+=vec3(.31,.45,.452)*line;
        if(UV.x>20.5)col=vec3(.576,.656,.635)*(.81+.29*freckles.r-.73*speck);
        if(UV.x>22.5)col=vec3(.94,.57,.059);
    }else{
        float h=fract(UV.x)*2.-.5;
        float f=fract(UV.y);
        float part=floor(UV.x);
        if(part==23.)col=vec3(.418,.326,.114);
        if(part==25.){
            float rays=.5+.5*cos(218.*f+352.*abs(h));
            col=mix(vec3(.049,.082,.071),vec3(.279,.237,.12),rays);
        }
        if(part==22.||part==24.){
            float scale=texture(skin,vec2(f,3.8*h)).g;
            float lateral=h+.009-.014*sin(f*5.);
            float back=smoothstep(-.012,.038,lateral+.013*(scale-.5));
            vec3 dorsal=part==22.?vec3(.019,.083,.107):vec3(.161,.126,.056);
            col=mix(vec3(.514,.593,.53),dorsal,back)*(.62+.71*scale);
            // The operculum curves back towards the belly, ahead of the lateral line.
            float gill=1.-smoothstep(.002,.016,abs(f-.23+17.*h*h));
            col*=1.-.61*gill*(1.-smoothstep(.031,.051,abs(h)));
            float band=(1.-smoothstep(.002,.009,abs(lateral)))*smoothstep(.19,.27,f);
            float bars=.5+.5*sin(f*76.+h*14.+3.*scale);
            col*=1.-.32*bars*bars*back*smoothstep(.18,.31,f);
            vec3 pearl=mix(vec3(.28,.62,.69),vec3(.613,.493,.224),step(24.,part));
            col+=pearl*(.52*band+.18*edge);
            vec3 scaleNormal=normalize(NORMAL+vec3(.082*tailBeat,.16,.12*tailBeat));
            float flash=pow(max(0.,dot(reflect(-v,scaleNormal),MAIN_LIGHT_DIRECTION)),19.);
            glint=pearl*(2.02*flash+.24*band*(.54+.46*tailBeat));
        }
    }
    ALBEDO=col;
    EMISSION=(.056*col+vec3(.046,.149,.181)*edge+glint)*tide.y;
    METALLIC=tide.z>.5?.034:.42;
    ROUGHNESS=tide.z>.5?.296:.235;
    SPECULAR=.392;
}
