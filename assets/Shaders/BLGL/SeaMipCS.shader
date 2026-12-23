shader_type compute;
workgroup_size(8,8,1);
uniform readonly image2D src_mip : format_rgba16f;
uniform writeonly image2D dst_mip : format_rgba16f;
void compute() {
    ivec2 p=ivec2(GLOBAL_INVOCATION_ID.xy);
    if(p.x<int(DISPATCH_SIZE.x) && p.y<int(DISPATCH_SIZE.y)) {
        ivec2 q=2*p;
        vec4 sum=imageLoad(src_mip,q)+imageLoad(src_mip,q+ivec2(1,0))
                +imageLoad(src_mip,q+ivec2(0,1))+imageLoad(src_mip,q+ivec2(1,1));
        imageStore(dst_mip,p,.25*sum);
    }
}
