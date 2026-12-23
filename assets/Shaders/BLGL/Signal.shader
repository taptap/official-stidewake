shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 radiance=vec3(1.,.7,.47);
// Only the two pump lenses use this animation. Panel LEDs share the
// aqua material, and the other signal materials leave the cycle disabled.
uniform vec4 pump_cycle=vec4(0.,0.,0.,-1.);
uniform float pump_start=1.;
varying vec3 local_pos;
void vertex() {
    local_pos=VERTEX;
}
void fragment(){
    vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float lens=abs(dot(view,NORMAL));
    float core=smoothstep(.0,.35,min(UV.y,1.-UV.y));
    float louvre=.80+.20*smoothstep(.07,.18,abs(fract(UV.x*11.)-.5));
    ALBEDO=radiance*.08;
    EMISSION=radiance*(.39+.83*lens)*(.54+.76*core)*louvre;
    if(pump_cycle.w>=0. && local_pos.z < -4.58) {
        vec2 p=vec2(abs(local_pos.x)-1.82,local_pos.y-.57);
        float r=length(p);
        float power=pump_cycle.x;
        float kick=pump_cycle.y;
        float angle=atan(p.x,p.y+.00001);
        float arc=fract(angle*2.546479+.5);
        float segment=.22+.78*smoothstep(.04,.14,min(arc,1.-arc));
        float hub=1.-smoothstep(.10,.25,r);
        float sweep=.5+.5*cos(3.*(angle-pump_cycle.z));
        float on=smoothstep(.03,.41,power+.24*kick);
        float sector=.82*abs(angle)/3.14159;
        float fill=smoothstep(sector,sector+.18,pump_start);
        vec3 standby=vec3(1.75,.48,.044)*(.42+.5*pump_cycle.w)*segment;
        vec3 running=mix(vec3(.016,1.52,2.72),vec3(.26,4.6,5.4),power);
        running*=mix(.68,1.18,sweep*sweep)*mix(segment,1.,.57);
        running+=vec3(2.65,5.3,5.6)*kick*(.42+.58*sweep);
        vec3 lamp=mix(standby,running,on*fill);
        lamp=mix(lamp,mix(vec3(.13,.42,.54),vec3(.58,3.5,4.5)*(1.+1.8*kick),on),hub);
        ALBEDO=lamp*.045;
        EMISSION=lamp*(.57+.61*lens)*(.74+.39*core);
    }
    ROUGHNESS=.168;
    METALLIC=.23;
}
