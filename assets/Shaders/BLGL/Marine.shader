// Coated alloy and carbon. Material-space triplanar
// projection stays fixed to the hull in motion. UV.r stores baked accessibility.
shader_type spatial;
render_mode shading_model_pbr;
uniform vec2 rotor=vec2(0.); // cos/sin on the twin titanium impellers only
uniform vec3 sun_vec=vec3(.3,.2,.9);
uniform vec3 zenith=vec3(.27,.48,.56);
uniform sampler2D alloy_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D beads : filter_linear_mipmap, repeat_enable;
uniform float rain=0.;
uniform vec4 waterline=vec4(0.); // stern, midship, bow, cross-slope
uniform float detail_amount=1.0;
uniform vec3 pigment = vec3(.3,.14,.07);
uniform vec3 finish = vec3(.28,.3,0.0);
varying vec3 rest;
varying vec3 side;
varying vec3 basisX;
varying vec3 basisY;
void vertex() {
    rest=VERTEX;
    // Keep the nozzle casing, fasteners and centre bearing stationary.
    if(VERTEX.z < -4.70 && VERTEX.z > -4.79 && dot(rotor,rotor)>.5) {
        vec2 centre=vec2(sign(VERTEX.x)*1.82,.57);
        vec2 p=VERTEX.xy-centre;
        if(dot(p,p)>.013 && dot(p,p)<.113) {
            float c=rotor.x, s=rotor.y*sign(VERTEX.x);
            VERTEX.xy=centre+vec2(c*p.x-s*p.y,s*p.x+c*p.y);
            NORMAL.xy=vec2(c*NORMAL.x-s*NORMAL.y,s*NORMAL.x+c*NORMAL.y);
        }
    }
    side=NORMAL;
    basisX=(MODEL_MATRIX*vec4(1.0,0.0,0.0,0.0)).xyz;
    basisY=(MODEL_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz;
}
void fragment() {
    vec3 p=rest*.63;
    vec3 mask=pow(abs(side),vec3(5.0));
    mask/=max(dot(mask,vec3(1.0)),.001);
    vec4 x=texture(alloy_map,p.zy+vec2(.77,.33));
    vec4 y=texture(alloy_map,p.xz);
    vec4 z=texture(alloy_map,p.xy);
    vec4 tex=x*mask.x+y*mask.y+z*mask.z;
    vec3 scratch=(vec3(0.0,x.g-.5,x.r-.5)*mask.x+vec3(y.r-.5,0.0,y.g-.5)*mask.y+vec3(z.r-.5,z.g-.5,0.0)*mask.z);
    vec3 delta=basisX*scratch.x+basisY*scratch.y+cross(basisX,basisY)*scratch.z;
    float contact=clamp(.32+.68*sqrt(max(UV.x,0.0)),0.0,1.0);
    float abrasion=tex.b+.091*UV.y+.095*(1.-contact);
    float edge=smoothstep(.693,.959,abrasion);
    float pits=smoothstep(.87,.996,abrasion);
    // Sampled sea level, in world metres. A broken salt edge sits above the film.
    float sea=mix(waterline.y,rest.z>0. ? waterline.z : waterline.x,min(1.,abs(rest.z)/3.9));
    float freeboard=VERTEX.y-sea-rest.x*waterline.w+.17*(tex.a-.5);
    float wet=1.-smoothstep(.12,.91,freeboard);
    float salt=(1.-smoothstep(.015,.19,abs(freeboard-.48)))*(.16+.84*tex.b);
    float rubber=step(1.5,finish.z);
    vec3 base=pigment*(.85+tex.a*.32);
    // Negative wear marks sheltered upholstery, including the headrests.
    float cushion=1.-step(0.,UV.y);
    float wear=(1.-rubber)*(1.-cushion);
    base=mix(base,vec3(.076,.038,.018),edge*.48*wear);
    base=mix(base,vec3(.29,.33,.34),pits*wear);
    vec4 drops=texture(beads,rest.zy*.82)*mask.x+texture(beads,rest.xz*.82)*mask.y+texture(beads,rest.xy*.82)*mask.z;
    float film=(.047+rain*.84)*(1.-rubber*.76)*(1.-cushion);
    vec3 basisZ=cross(basisX,basisY);
    vec3 bead=(basisX*(mask.z+mask.y)+basisZ*mask.x)*(drops.r-.5)+(basisY*(mask.x+mask.z)+basisZ*mask.y)*(drops.g-.5);
    float coarseness=(tex.a-.45)*.23+edge*.18;
    base=mix(base,vec3(.44,.48,.43),salt*.16*(1.-rain)*wear);
    ALBEDO=base*(.56+.44*contact)*(1.0-wet*.29);
    NORMAL=normalize(NORMAL+detail_amount*(delta*(1.28+rubber*.48)+bead*film*1.19));
    ROUGHNESS=clamp(finish.x+coarseness-.105*wet+film*(.09*drops.a-.12*drops.b-.13),.048,.88);
    METALLIC=mix(finish.y,.86,pits*wear);
    SPECULAR=.65;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec3 reflected=reflect(-eye,NORMAL);
    float grazing=pow(1.-clamp(dot(eye,NORMAL),0.,1.),4.);
    float horizon=1.-smoothstep(.04,.38,abs(reflected.y));
    float pearl=pow(max(0.,dot(reflected,sun_vec)),151.);
    float gleam=pow(max(0.,dot(reflected,sun_vec)),21.);
    float coat=(1.-rubber)*(.93-clamp(finish.x+coarseness,.06,.89));
    vec3 coatLight=zenith*(.005+.141*grazing+.037*horizon)*coat;
    float waterFacing=smoothstep(-.08,.64,-reflected.y);
    vec3 seaBounce=vec3(.013,.092,.098)*zenith*waterFacing*(.22+.78*wet);
    vec3 rim=mix(zenith,vec3(.98,.53,.24),smoothstep(.6,.96,dot(reflected,sun_vec)));
    coatLight+=seaBounce+rim*coat*grazing*(.068+.14*wet)*contact;
    EMISSION=coatLight+vec3(1.,.654,.37)*(pearl*1.41+gleam*.116)*coat*zenith.z;
    AO=mix(1.0,contact,detail_amount);
    ALBEDO=mix(pigment,ALBEDO,detail_amount);
    ROUGHNESS=mix(finish.x,ROUGHNESS,detail_amount);
    METALLIC=mix(finish.y,METALLIC,detail_amount);
    ALBEDO=mix(ALBEDO,vec3(.56,.49,.37)*(.66+.34*contact)*(.9+.18*tex.a),cushion);
    ROUGHNESS=mix(ROUGHNESS,.79,cushion);
    METALLIC*=1.-cushion;
    // Diffuse light through the side windows follows the sky even in backlight.
    EMISSION=mix(EMISSION,ALBEDO*zenith*.14,cushion)*detail_amount;
}
