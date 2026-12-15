// Salt-tolerant pines and curtains of hanging roots. Subtle wind on the crown.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform vec3 season = vec3(0.,1.,0.);
uniform vec3 leaf = vec3(.09,.179,.045);
uniform sampler2D sprig : filter_linear_mipmap, repeat_enable;
varying vec3 rest;
void vertex(){
    rest=VERTEX;
    float t=season.x;
    float wind=sin(t*1.31+VERTEX.x*.23+VERTEX.z*.113)+sin(t*2.78+.906*VERTEX.y)*.294;
    VERTEX.x+=wind*(.053+season.z*.171);
    VERTEX.z+=.044*sin(t+VERTEX.y*1.104);
}
void fragment(){
    vec3 shoot=texture(sprig,UV).rgb;
    // A distant sprig averages to 56% coverage in the last mip. Let fine
    // trailing leaves thin out before they become opaque triangles over a lit pane.
    float fine=smoothstep(.18,.76,length(fwidth(UV)));
    ALPHA=shoot.r;
    ALPHA_SCISSOR_THRESHOLD=.47+.21*fine;
    float fold=(shoot.g-.5)*(1.-fine);
    float mottling=dot(sin(rest*vec3(3.4,5.7,4.2)),cos(rest.zxy*vec3(4.6,6.,7.1)));
    float light=clamp(.07+.68*shoot.b+.14*mottling+.23*NORMAL.y+fold,0.,1.);
    vec3 tint=mix(vec3(.006,.028,.021),leaf,light);
    tint*=mix(vec3(.68,.84,.93),vec3(1.26,1.,.76),shoot.b);
    NORMAL=normalize(NORMAL*.54+vec3(fold,.74,.17*mottling));
    ALBEDO=tint;
    EMISSION=tint*(.033+season.y*(.16+light*.45))*(1.-season.z*.73);
    ROUGHNESS=.71-.25*season.z-.32*fold+.12*fine;
    METALLIC=.0;
    AO=.38+.59*light;
}
