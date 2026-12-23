shader_type compute;
workgroup_size(8,8,1);
uniform vec4 modes[104]; // integer cycles per tile, amplitude, initial phase
uniform vec3 timing; // seconds, dt, previous image valid
uniform sampler2D tile_in : filter_linear, repeat_enable;
uniform sampler2D crest_in : filter_nearest, repeat_enable;
uniform writeonly image2D crest_out : format_rgba16f;
uniform writeonly image2D field_out : format_rgba16f;

float aeration(vec2 uv,float det) {
    float f=0.;
    if(timing.z>.5) {
        vec2 pix=vec2(1./512.,0.);
        float adjacent=textureLod(crest_in,uv+pix,0.).r+textureLod(crest_in,uv-pix,0.).r
                      +textureLod(crest_in,uv+pix.yx,0.).r+textureLod(crest_in,uv-pix.yx,0.).r;
        f=mix(textureLod(crest_in,uv,0.).r,adjacent*.25,min(.5,3.*timing.y));
    }
    float production=5.5*(1.-smoothstep(.30,.70,det));
    return min(1.4,f*exp(-.55*timing.y)+timing.y*production);
}

void write_band(ivec2 xy,int band) {
    // A 32-pixel periodic border prevents unrelated quadrants leaking into mip 6.
    vec2 uv=fract((vec2(xy)-31.5)/512.);
    float unit=6.28318530718/(band==0 ? 59. : 8.7);
    vec3 displacement=vec3(0.);
    vec2 grad=vec2(0.);
    vec3 jac=vec3(1.,1.,0.);
    int endMode=band==0 ? 56 : 104;
    for(int i=band*56;i<endMode;i++) {
        vec4 mode=modes[i];
        vec2 k=mode.xy*unit;
        float r=length(k);
        float omega=sqrt(r*(9.81+.000074*r*r));
        float a=dot(uv,mode.xy)*6.28318530718+mode.w-omega*timing.x;
        float h=mode.z*cos(a);
        vec2 slope=-mode.z*sin(a)*k;
        displacement.y+=h;
        displacement.xz+=slope*(1.15/r);
        grad+=slope;
        jac-=vec3(k.x*k.x,k.y*k.y,k.x*k.y)*(1.15*h/r);
    }
    float det=jac.x*jac.y-jac.z*jac.z;
    grad/=max(jac.xy,vec2(.45));
    float foam=det;
    if(band==0) {
        foam=aeration(uv,det);
        if(min(xy.x,xy.y)>=32 && max(xy.x,xy.y)<544)
            imageStore(crest_out,xy-ivec2(32),vec4(foam,0.,0.,1.));
    }
    ivec2 cell=xy+ivec2(0,576*band);
    imageStore(field_out,cell,vec4(displacement,det));
    imageStore(field_out,cell+ivec2(576,0),vec4(grad,dot(grad,grad),foam));
}

void compute() {
    ivec2 xy=ivec2(GLOBAL_INVOCATION_ID.xy);
    if(timing.z<0.) {
        vec2 tile=(vec2(xy)-31.5)/1024.;
        imageStore(field_out,xy+ivec2(0,1152),textureLod(tile_in,tile,0.));
    } else {
        write_band(xy,int(GLOBAL_INVOCATION_ID.z));
    }
}
