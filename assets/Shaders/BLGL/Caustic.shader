// Ray energy at a representative receiver plane. Three samples per atlas tile.
shader_type light_function;
uniform sampler2D density : filter_linear, repeat_enable;
uniform float clock_s=0.;
uniform float modulation=1.;
float energy(vec2 p,float f){
    float j=floor(mod(f,48.)/3.);
    vec2 uv=(vec2(mod(j,4.),floor(j*.25))+fract(p)*.996+.002)*.25;
    vec3 sampleValue=texture(density,uv).rgb;
    float chan=mod(f,3.);
    float e=chan<.5?sampleValue.r:(chan<1.5?sampleValue.g:sampleValue.b);
    return 9.*e*e;
}
void light_function(){
    float f=clock_s*10.;
    vec3 axis=normalize(vec3(LIGHT_DIRECTION.z+.0001,0.,-LIGHT_DIRECTION.x));
    vec2 q=vec2(dot(WORLD_POSITION,axis),dot(WORLD_POSITION,cross(axis,LIGHT_DIRECTION)));
    q=q/15.8+vec2(.009,-.014)*clock_s;
    float w=mix(energy(q,floor(f)),energy(q,floor(f)+1.),fract(f));
    float ratio=modulation*smoothstep(.016,.287,LIGHT_DIRECTION.y);
    LIGHT_FUNCTION=vec3(mix(1.,.233+.767*w,ratio));
}