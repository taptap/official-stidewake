// Hoses from the old cistern. The breakup field is advected down each strip.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D spray_map : filter_linear_mipmap, repeat_enable;
uniform vec3 season=vec3(.0,1.,.0);
varying vec3 rest;
void vertex(){
    rest=VERTEX;
    if(UV.y>1.5){
        VERTEX.x+=.416*sin(season.x*1.44+VERTEX.z)*(UV.y-2.);
        VERTEX.y+=.28*sin(season.x*2.1+VERTEX.x);
    }else{
        VERTEX.x+=UV.y*UV.y*(.24+.388*season.z)*sin(season.x*2.+VERTEX.x*.73+5.*UV.y);
    }
}
void fragment(){
    float t=season.x;
    if(UV.y>1.5){
        vec2 pos=vec2(UV.x,UV.y-2.);
        vec4 fog=texture(spray_map,vec2(rest.x*.131+rest.z*.061-t*.046,rest.y*.098-t*.187));
        float spray=smoothstep(.18,.743,fog.a*.83+fog.b*.49);
        float shape=max(0.,1.-abs(2.*pos.x-1.));
        ALBEDO=vec3(.717,.88,.948)*(.085+.921*season.y);
        ALPHA=shape*(1.-smoothstep(.28,.989,pos.y))*(.045+.42*spray)*smoothstep(.0,.23,pos.y);
    }else{
        vec2 uv=vec2(UV.x*.342+rest.x*.28,UV.y*1.78-t*.61);
        vec4 f=texture(spray_map,uv);
        float rim=max(.0,4.*UV.x*(1.-UV.x));
        float drop=texture(spray_map,vec2(UV.x+rest.x,UV.y*6.4-2.8*t)).b;
        float a=smoothstep(.18,.78,f.a*.55+f.b*.52+drop*.34)*rim;
        ALBEDO=vec3(.56,.815,.889)*(.053+.94*season.y)*(.845+f.b*.4);
        ALPHA=(.091+.321*a)*rim*(1.-smoothstep(.964,1.,UV.y))*(.59+season.z*.25);
    }
}