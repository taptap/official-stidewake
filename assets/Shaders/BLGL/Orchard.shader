shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform float season = 0.;
uniform float gust = 0.;
uniform vec3 pigment = vec3(.1,.26,.08);
varying vec3 localPlant;
void vertex() {
    localPlant=VERTEX;
    float top=clamp((VERTEX.y-2.38)*.175,0.,1.);
    float wind=sin(season*2.1+VERTEX.x*.42+VERTEX.z*.53)+.25*cos(VERTEX.z*4.+season*5.);
    VERTEX.x+=wind*top*(.13+.266*gust);
    VERTEX.z+=cos(VERTEX.x*1.2+season)*.11*top;
}
void fragment() {
    float variation=.55+.43*sin(localPlant.y*3.1+localPlant.x*4.8+localPlant.z*.87);
    vec3 leaf=pigment*(.61+variation*.73);
    ALBEDO=leaf;
    NORMAL=normalize(NORMAL+vec3(0.,.56,0.));
    ROUGHNESS=.64-gust*.28;
    EMISSION=leaf*(.21+.15*variation);
    METALLIC=0.;
    AO=1.;
}