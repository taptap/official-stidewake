// Shuttered concrete. Casting joints lean with the wreck; runoff and the
// barnacle belt stay level with the sea, even on the overturned sectors.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sediment : filter_linear_mipmap, repeat_enable;
uniform sampler2D fouling : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 rest;
varying vec3 side;
void vertex(){
    rest=VERTEX;
    side=NORMAL;
}
void fragment(){
    vec3 u=abs(NORMAL.y)<.9 ? normalize(vec3(NORMAL.z,0.,-NORMAL.x)) : vec3(1.,0.,0.);
    vec3 v=abs(NORMAL.y)<.9 ? vec3(0.,1.,0.) : vec3(0.,0.,1.);
    vec2 p=vec2(dot(u,VERTEX),dot(v,VERTEX));
    vec4 rock=texture(aggregate,p*.43);
    vec4 salt=texture(fouling,p*.55+vec2(.31,.43));
    vec4 wash=texture(sediment,p*vec2(.069,.043));
    vec4 tracks=texture(sediment,p*vec2(.231,.017)+.018*wash.ra);
    float oxide=smoothstep(.58,.79,.56*tracks.a+.3*wash.b+.14*rock.b);
    float streaks=smoothstep(.39,.87,tracks.b*.58+wash.a*.44);
    float access=.24+.76*sqrt(clamp(UV.x,0.,1.));

    vec2 form=abs(side.y)>.74 ? rest.xz : vec2(abs(side.x)>.7 ? rest.z : rest.x,rest.y);
    vec2 pitch=vec2(3.12,1.56);
    vec2 dist=abs(fract(form/pitch+.5)-.5)*pitch;
    vec2 footprint=max(fwidth(form),vec2(.002));
    vec2 recess=(1.-smoothstep(vec2(0.),.024+footprint,dist))*.024/(.024+footprint);
    float seam=max(recess.x,recess.y);
    vec3 body=mix(vec3(.168,.183,.172),vec3(.426,.393,.322),wash.b);
    body*=.46+.44*rock.b+.36*tracks.a+.29*wash.a-.39*streaks-.57*seam;
    body=mix(body,vec3(.237,.076,.024)*(.32+wash.r),oxide*.86);

    float height=VERTEX.y+.71*(wash.r-.5)+.23*(salt.b-.4);
    float wet=1.-smoothstep(-.4,1.83,height);
    float algae=1.-smoothstep(1.09,3.53,height+1.07*(tracks.b-.5));
    float growth=algae*smoothstep(.23,.71,salt.b+.21*wash.a);
    body=mix(body,vec3(.025,.060,.037)*(.46+wash.b),algae*.85);
    body+=vec3(.19,.17,.123)*(growth*salt.a+exp(-abs(height-2.24)*4.)*wash.a);
    vec2 slope=(rock.rg-.5)*.73+(salt.rg-.5)*growth*1.14;
    NORMAL=normalize(NORMAL+slope.x*u+slope.y*v);
    ALBEDO=max(body,vec3(.007))*(1.-.43*wet)*(.41+.59*access);
    ROUGHNESS=clamp(.83+.22*(rock.b-.64)+.11*growth-.57*wet,.23,.97);
    SPECULAR=.43;
    METALLIC=0.;
    AO=access;
}
