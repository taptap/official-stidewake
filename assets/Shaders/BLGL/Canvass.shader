// Silk-screen pigments and sewn panel relief in sail coordinates.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D woodcut : filter_linear_mipmap, repeat_disable;
uniform vec3 canvas=vec3(.83,.134,.04);
uniform vec3 dye=vec3(.9,.74,.48);
uniform vec3 season=vec3(.0,1.,.0);
varying vec3 across;
void vertex(){
    across=(MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    float gust=sin(season.x*1.9+UV.x*11.+UV.y*7.);
    // Pin the cloth to all nine battens and both selvages.
    VERTEX.z+=(.093+.114*season.z)*gust*sin(3.14159*UV.x)*sin(25.13274*UV.y);
}
void fragment(){
    vec2 st=UV;
    vec4 plate=texture(woodcut,st);
    vec3 ink=plate.r*dye+plate.g*vec3(.009,.055,.079)+plate.b*vec3(.99,.406,.057);
    vec3 cloth=canvas*(1.-dot(plate.rgb,vec3(1.)))+ink;
    float tension=sin(st.x*16.+st.y*7.+.44*sin(season.x*1.72));
    float fold=.47*sin(st.x*41.+st.y*2.4+tension)+.24*sin(st.x*85.+st.y*5.1);
    float girth=sin(st.y*50.26548+st.x*.37);
    float light=.43+.81*plate.a+.118*fold+.068*girth;
    cloth*=light*mix(.74,1.,smoothstep(.02,.3,st.y));
    NORMAL=normalize(NORMAL+across*(fold*.24+.14*(plate.a-.62))+vec3(0.,.12*girth,0.));
    ALBEDO=cloth;
    float sun=season.y*(1.-.82*season.z);
    float hem=1.-smoothstep(.0,.53,st.y);
    EMISSION=cloth*vec3(.94,.746,.497)*(.061+.117*hem+sun*(.276+.251*st.y));
    ROUGHNESS=.83-.26*season.z-.082*plate.a;
    METALLIC=0.;
}
