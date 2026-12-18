// Heights from WaterWorld, sampled on a world-locked grid around the camera.
shader_type compute;
workgroup_size(8, 8, 1);

readonly buffer float levels[];
uniform sampler2D history : filter_nearest, repeat_enable;
uniform writeonly image2D result : format_rgba16f;
uniform float elapsed = 0.0;
uniform vec2 shift = vec2(0.0);

void compute() {
    ivec2 cell=ivec2(GLOBAL_INVOCATION_ID.xy);
    ivec2 size=textureSize(history,0);
    float h=levels[cell.y*size.x+cell.x];
    vec4 last=vec4(h,h,h,0.);
    ivec2 old=cell+ivec2(shift);
    if(elapsed>0. && old.x>=0 && old.y>=0 && old.x<size.x && old.y<size.y)last=texelFetch(history,old,0);
    float rise=clamp((h-last.x)/max(elapsed,.001),-2.,2.);
    float thrust=mix(last.w,rise,1.-exp(-elapsed*8.));
    // The sheet falls quickly, but the stone stays saturated between crests.
    float reach=h+.09+.35*max(thrust,0.);
    float sheet=max(reach,last.y-.53*elapsed);
    float stain=max(sheet,last.z-.126*elapsed);
    imageStore(result,cell,vec4(h,sheet,stain,thrust));
}
