// Two depth planes behind each cabin window: lamp and furniture, then sill and blind.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D quarters : filter_linear_mipmap, repeat_disable;
uniform vec3 lamp=vec3(2.83,.99,.23);
uniform vec3 season=vec3(0.,1.,0.);
void fragment(){
    // The loft assigns the entire pane to one tile. U in [0,1] is a light strip or trim.
    float slot=floor((UV.x+.5)*.5);
    float id=max(slot-1.,0.);
    vec2 pane=UV-vec2(2.*slot,0.);
    vec2 cell=vec2(mod(id,4.),floor(id*.25));
    vec2 span=vec2(.25,.5);
    vec3 sill=texture(quarters,(cell+pane)*span).rgb;
    vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec2 shift=vec2(dot(view,cross(NORMAL,vec3(0.,1.,0.))),-view.y);
    vec2 back=clamp(pane-shift*.17,vec2(.021),vec2(.979));
    float roomLight=texture(quarters,(cell+back)*span).r;
    float lit=sill.b*(.09+.91*sill.g)*(.086+1.39*roomLight*roomLight);
    vec3 bulb=lamp*mix(vec3(1.,.74,.49),vec3(1.,1.21,1.32),roomLight);
    float dusk=1.-smoothstep(.28,1.1,season.y*(1.-season.z*.61));
    ALBEDO=mix(vec3(.025,.022,.019),vec3(.011,.055,.078),sill.b);
    EMISSION=bulb*lit*(.61+.61*dusk);
    ROUGHNESS=mix(.42,.122,sill.b);
    if(slot<.5){
        ALBEDO=vec3(.008,.025,.045);
        EMISSION=lamp*step(.5,lamp.r)*(.4+.34*dusk);
        ROUGHNESS=.18;
    }
    METALLIC=.33;
}
