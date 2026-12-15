// Fixed points on shore, in the same 128 m periodic domain as Ocean.shader.
shader_type compute;
workgroup_size(8, 8, 1);

uniform highp sampler2D waves : filter_nearest, repeat_enable;
uniform sampler2D history : filter_nearest, repeat_enable;
uniform writeonly image2D result : format_rgba16f;
uniform float elapsed = 0.0;

// Only the lower 256 rows contain displacement. Wrap before sampling the seam.
vec4 surface_at(vec2 p) {
    ivec2 a=(ivec2(floor(p))+ivec2(256))%ivec2(256);
    ivec2 b=(a+ivec2(1))%ivec2(256);
    vec2 f=fract(p);
    return mix(mix(texelFetch(waves,a,0),texelFetch(waves,ivec2(b.x,a.y),0),f.x),
               mix(texelFetch(waves,ivec2(a.x,b.y),0),texelFetch(waves,b,0),f.x),f.y);
}

void compute() {
    ivec2 cell=ivec2(GLOBAL_INVOCATION_ID.xy);
    // Invert the sideways displacement in half-metre texels, not metres.
    vec2 p=vec2(cell);
    vec4 d=texelFetch(waves,cell,0);
    d=surface_at(p-2.0*d.xz);
    d=surface_at(p-2.0*d.xz);
    float h=d.y;
    vec4 last=vec4(h,h,h,0.);
    if(elapsed>0.)last=texelFetch(history,cell,0);
    float rise=clamp((h-last.x)/max(elapsed,.001),-2.,2.);
    float thrust=mix(last.w,rise,1.-exp(-elapsed*8.));
    // The sheet falls quickly, but the stone stays saturated between crests.
    float reach=h+.09+.35*max(thrust,0.)+.54*d.w;
    float sheet=max(reach,last.y-.53*elapsed);
    float stain=max(sheet,last.z-.126*elapsed);
    imageStore(result,cell,vec4(h,sheet,stain,thrust));
}
