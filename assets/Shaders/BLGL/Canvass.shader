// Silk-screen pigments and sewn panel relief in sail coordinates.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D woodcut : filter_linear_mipmap, repeat_disable;
uniform vec3 canvas=vec3(.61,.391,.249);
uniform vec3 dye=vec3(.9,.74,.48);
uniform vec3 sun_vec=vec3(.25,.1,.96);
uniform vec3 sun_color=vec3(1.);
uniform vec3 season=vec3(.0,1.,.0);
varying vec3 across;
void vertex(){
    across=(MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    float gust=sin(season.x*1.9+UV.x*11.+UV.y*7.);
    float breath=sin(season.x*1.27+UV.y*5.8+MODEL_MATRIX[3].x*.17);
    // Pin the cloth to all nine battens and both selvages.
    float pinned=sin(3.14159*UV.x)*sin(25.13274*UV.y);
    VERTEX.z+=((.088+.086*season.z)*gust+.104*breath)*pinned;
}
void fragment(){
    vec2 st=UV;
    vec4 plate=texture(woodcut,st);
    // Let the flax show through the worn print. Keep the bird legible
    // against a warm sail without a solid black band below the water mark.
    vec3 ink=plate.r*dye+plate.g*vec3(.044,.036,.031)+plate.b*vec3(.48,.209,.088);
    vec3 cloth=canvas*(1.-dot(plate.rgb,vec3(1.)))+ink;
    cloth=mix(cloth,canvas,plate.g*(.034+.17*(1.-smoothstep(.14,.38,st.y))));
    float tension=sin(st.x*16.+st.y*7.+.44*sin(season.x*1.72));
    float fold=.47*sin(st.x*41.+st.y*2.4+tension)+.24*sin(st.x*85.+st.y*5.1);
    float girth=sin(st.y*50.26548+st.x*.37);
    vec2 pixels=max(abs(dFdx(st)),abs(dFdy(st)));
    // Stitching, reinforced edges and the eight batten pockets attenuate
    // transmitted light even when the rear face is the one being rendered.
    float band=abs(fract(st.y*8.+.5)-.5);
    float pocket=1.-smoothstep(.022,.082+pixels.y*8.,band);
    // The relief in the print plate carries the real gores and repairs.
    float doubled=1.-smoothstep(.31,.55,plate.a);
    float edge=1.-smoothstep(.006,.032,min(st.x,1.-st.x));
    float grain=sin(st.x*1413.)*sin(st.y*1823.)*(1.-smoothstep(.0008,.0026,max(pixels.x,pixels.y)));
    float fibre=clamp(.57+.59*(plate.a-.43)+.093*fold+.064*grain,.27,.97);
    float thin=fibre*(1.-.48*pocket)*(1.-.32*doubled)*(1.-.65*edge);
    cloth=max(cloth,vec3(0.))*(.39+.84*plate.a+.117*fold+.073*girth+.038*grain);
    cloth*=1.-.14*pocket-.08*doubled-.11*edge;
    vec3 v=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec3 geom=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    if(dot(geom,NORMAL)<0.) geom=-geom;
    vec3 n=normalize(mix(NORMAL,geom,.36)+across*(.22*fold+.095*(plate.a-.62))+vec3(0.,.12*girth,0.));
    if(dot(v,n)<0.) n=-n;
    NORMAL=n;
    float back=max(0.,-dot(n,sun_vec));
    float forward=pow(max(0.,-dot(v,sun_vec)),5.);
    float scatter=(.11+.79*back)*(.54+.59*forward)*thin;
    float shade=smoothstep(.0,.27,st.y+.09*st.x);
    float hem=1.-smoothstep(.0,.53,st.y);
    // Cloth between spars catches the sun. The folded head and foot stay
    // cooler, including when the low sun is almost behind the camera.
    float belly=sin(3.14159*st.x)*sin(3.14159*st.y);
    float exposure=(.66+.44*belly)*(1.-.34*smoothstep(.84,1.,st.y));
    vec3 transmitted=pow(cloth,vec3(.87))*vec3(1.,.84,.72)*exposure;
    vec3 bounce=cloth*vec3(.71,.58,.47)*(.044+.042*hem+.072*season.y);
    ALBEDO=cloth*mix(.71,1.,shade);
    float sunset=(1.-smoothstep(.12,.52,sun_vec.y))*smoothstep(1.8,4.7,sun_color.r);
    float halo=thin*sunset*(.08+.135*back)*(.59+.41*belly);
    vec3 scatter_color=mix(vec3(1.),vec3(1.,.83,.78),sunset)*(.43*scatter);
    scatter_color+=vec3(1.,.49,.17)*halo;
    EMISSION=bounce+transmitted*sun_color*scatter_color*(.52+.48*shade)*(1.-.48*season.z);
    ROUGHNESS=clamp(.86-.21*season.z-.084*plate.a+.095*pocket,.48,.98);
    METALLIC=0.;
}
