// The flag is part of Kestrel. Its two hoist eyelets lie on the sloping
// aerial and the notched tips have different free lengths (art/petrel.py).
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 season=vec3(.0,1.,.0);
uniform vec3 airflow=vec3(1.15,.52,0.); // local azimuth, tension, travelling phase
varying float billow;
void vertex(){
    // Use the baked length in each row so both tips retain the swallowtail cut.
    float row=clamp((UV.y*1024.-259.)/506.,0.,1.);
    vec3 pin=vec3(-.398,3.264,-1.25)+vec3(-.135,1.606,-.293)*(.973-.379*row);
    float span=clamp((pin.x-VERTEX.x)/1.04,0.,1.);
    float tension=airflow.y;
    float phase=airflow.z;
    float twist=row-.5;
    float gust=sin(1.76*season.x+.73*sin(season.x*.91));
    float flutter=.24+.76*smoothstep(.0,.31,tension);
    float lift=flutter*(.18*sin(phase-1.3)+.09*gust);
    float sweep=flutter*(.29*sin(phase*.5+.35)+.14*gust);
    // A broadside gust lifts the lower hem over the radar crossbar.
    float upwash=smoothstep(.56,.98,sin(airflow.x+sweep));
    float fold=flutter*(.69-.18*tension+.12*gust);
    // Integrate a travelling bend along each strip. The fabric can twist,
    // but never stretches at the tips or slides along the mast.
    vec3 reach=vec3(0.);
    for(int i=0;i<8;i++){
        float s=span*(float(i)+.5)/8.;
        float wave=7.4*s-phase+twist*(.68+1.1*s);
        float bend=airflow.x+sweep+fold*(.36+1.18*s)*sin(wave)
                   +.24*flutter*s*sin(wave*2.+1.53*s+gust);
        float pitch=lift-(.51-.46*tension)*s-.79*(1.-flutter)
                    +flutter*(.26*sin(wave*.5+.63)+.16*s*cos(wave+twist*1.4));
        pitch+=upwash*(.19-.33*pitch);
        reach+=vec3(sin(bend)*cos(pitch),sin(pitch),cos(bend)*cos(pitch));
    }
    VERTEX=pin+reach*(span*1.221/8.);
    // Soft contact around the light and the tip of the starboard whip.
    float lamp=1.-smoothstep(.17,.44,length(VERTEX.xz-vec2(0.,-1.45)));
    float mast=1.-smoothstep(.085,.39,length(VERTEX.xz-vec2(.533,-1.543)));
    VERTEX.y+=max(lamp*max(0.,4.22-VERTEX.y),mast*max(0.,4.43-VERTEX.y));
    billow=flutter*sin(7.4*span-phase+twist*(.68+1.1*span));
}
void fragment(){
    vec3 dye=texture(paint,UV).rgb;
    vec3 cloth=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    if(dot(cloth,CAMERA_POSITION_WORLD-VERTEX)<0.) cloth=-cloth;
    NORMAL=cloth;
    ALBEDO=dye*(.82+.18*billow);
    EMISSION=ALBEDO*vec3(1.,.77,.48)*(.14+.36*season.y*(1.-season.z));
    ROUGHNESS=.76-.32*season.z;
    METALLIC=0.;
}
