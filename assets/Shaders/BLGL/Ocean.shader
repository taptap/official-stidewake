// Deferred PBR ocean surface driven by the GPU FFT displacement / normal maps.
// The mesh is a unit plane on an identity node; the vertex stage remaps it to a
// camera-centred grid whose spacing grows with distance (dense near, sparse far).
shader_type spatial;
render_mode shading_model_water, diffuse_lambert_wrap, cull_disabled;

uniform highp sampler2D displacement_map : filter_nearest, repeat_enable;
uniform highp sampler2D last_map : filter_nearest, repeat_enable;
uniform sampler2D lace_map : filter_linear_mipmap, repeat_enable;

uniform vec3 ocean_center = vec3(0.0);       // snapped camera x/z, y = sea level
uniform float patch_length = 128.0;          // FFT patch size in meters
uniform float inner_extent = 128.0;          // linear part of the grid mapping
uniform float ocean_extent = 2400.0;         // half size of the whole grid
uniform vec3 water_color = vec3(0.004, 0.022, 0.034);
uniform vec3 scatter_color = vec3(0.02, 0.16, 0.13);
uniform vec3 sun_direction = vec3(0.0, 0.5, 0.8);   // toward the main light
uniform vec3 sun_radiance = vec3(1.0);              // main light colour * intensity
uniform float foam_threshold = 0.42;
uniform float rain = 0.0;
uniform vec2 vessel = vec2(0.0);
uniform vec2 course = vec2(0.0,1.0);
uniform float throttle = 0.0;
uniform float scan_radius = -5.0;
uniform float time_s = 0.0;

varying vec2 ocean_xz;
varying float ocean_fade;

// RGBA32F cannot be linearly filtered on every compute-capable GPU.
// Interpolate explicit texel reads and wrap both neighbours across the FFT patch edges.
vec4 read_band(sampler2D data_map, vec2 uv, int band) {
    ivec2 size = ivec2(256);
    vec2 position = fract(uv) * vec2(size) - vec2(0.5);
    vec2 weight = fract(position);
    ivec2 p0 = (ivec2(floor(position)) + size) % size;
    ivec2 p1 = (p0 + ivec2(1)) % size;
    p0.y+=band*256; p1.y+=band*256;
    return mix(mix(texelFetch(data_map, p0, 0), texelFetch(data_map, ivec2(p1.x, p0.y), 0), weight.x),
        mix(texelFetch(data_map, ivec2(p0.x, p1.y), 0), texelFetch(data_map, p1, 0), weight.x), weight.y);
}

vec4 sample_ocean(sampler2D field, vec2 uv) { return read_band(field,uv,0); }
vec3 slopes(vec2 uv) { return read_band(displacement_map,uv,1).xyz; }
vec2 grid_to_world(vec2 s) {
    vec2 a = abs(s);
    vec2 a2 = a * a;
    return sign(s) * (inner_extent * a + (ocean_extent - inner_extent) * a2 * a2);
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.x, p.y, p.x) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Gradient of expanding rain-drop rings inside one cell layer.
vec2 ripple_gradient(vec2 p, float t) {
    vec2 cell = floor(p);
    vec2 f = fract(p) - 0.5;
    float h = hash12(cell);
    float phase = fract(t * 1.4 + h);
    vec2 center = (vec2(hash12(cell + 17.13), hash12(cell + 41.71)) - 0.5) * 0.35;
    vec2 d = f - center;
    float r = length(d);
    float ring = r - phase * 0.42;
    float envelope = exp(-ring * ring * 300.0) * (1.0 - phase);
    float slope = cos(ring * 48.0) * envelope;
    return d / max(r, 0.0001) * slope;
}

void vertex() {
    vec2 xz = ocean_center.xz + grid_to_world(VERTEX.xy * 2.0);
    float dist = length(xz - CAMERA_POSITION_WORLD.xz);
    float fade = 1.0 - smoothstep(220.0, 900.0, dist);
    vec3 d = sample_ocean(displacement_map, xz / patch_length + vec2(0.5 / 256.0)).xyz;
    VERTEX = vec3(xz.x, ocean_center.y, xz.y) + d * fade;
    VELOCITY = (d-sample_ocean(last_map,xz / patch_length + vec2(0.5 / 256.0)).xyz)*fade;
    NORMAL = vec3(0.0, 1.0, 0.0);
    ocean_xz = xz;
    ocean_fade = fade;
}

void fragment() {
    vec2 uv = ocean_xz / patch_length + vec2(0.5 / 256.0);
    vec4 disp = sample_ocean(displacement_map, uv);
    vec3 n0 = slopes(uv);
    vec3 n1 = slopes(uv * 3.37 + vec2(0.371, 0.713));
    vec3 n2 = slopes(uv * 0.271 + vec2(0.13, 0.57));

    float dist = length(VERTEX - CAMERA_POSITION_WORLD);
    // Slopes add linearly; the large octave keeps the far field from tiling.
    vec2 slope = n0.xz / max(n0.y, 0.05) * ocean_fade
        + n1.xz / max(n1.y, 0.05) * 0.30
        + n2.xz / max(n2.y, 0.05) * 0.55;
    slope *= mix(1.0, 0.45, smoothstep(60.0, 700.0, dist));

    vec2 advect=ocean_xz-disp.xz*.47;
    vec4 lace=texture(lace_map,advect*.094+vec2(-.023,.031)*time_s);
    vec4 detail=texture(lace_map,vec2(advect.y-advect.x*.27,advect.x+.27*advect.y)*.243+vec2(.029,.052)*time_s);
    vec4 spume=texture(lace_map,(advect+n1.xz*.4)*.032-vec2(time_s*.013,0.0));
    slope+=((lace.xy-.5)*.242+(detail.yx-.5)*.129)*(1.0+.52*rain)*(1.0-smoothstep(42.0,260.0,dist));
    // Directional capillary ripples. Avoid stretching the reflection into bands.
    vec2 capUV=vec2(advect.x*.59-advect.y*.8,advect.y*.59+advect.x*.8);
    vec4 cap=texture(lace_map,capUV*vec2(.188,.36)+vec2(-.032,.141)*time_s);
    vec4 fine=texture(lace_map,advect*vec2(.469,.791)-vec2(.076,.131)*time_s);
    float attenuation=1.-smoothstep(48.,270.,dist);
    vec2 capillary=vec2(.59*cap.r+.8*cap.g,-.8*cap.r+.59*cap.g)-vec2(.695,-.105);
    slope+=(capillary*.406+(fine.rg-.5)*.186)*attenuation;
    if (rain > 0.001) {
        vec2 g = ripple_gradient(ocean_xz * 1.7, time_s)
            + ripple_gradient(ocean_xz * 2.9 + vec2(3.1, 7.7), time_s * 1.13);
        slope += g * (0.35 * rain * (1.0 - smoothstep(10.0, 60.0, dist)));
    }
    vec3 n = normalize(vec3(slope.x, 1.0, slope.y));

    float foam = smoothstep(foam_threshold, foam_threshold + 0.35, disp.w) * ocean_fade;
    foam = max(foam,smoothstep(.147,.396,disp.w+.11*n1.y-.072+lace.b*.07))*ocean_fade;
    foam*=smoothstep(.31,.79,lace.b*.57+spume.b*.53+lace.a*.6);

    // Cheap subsurface transmission: crests lit from behind glow green-blue.
    vec3 v = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float crest = clamp((VERTEX.y - ocean_center.y) * 0.35 + 0.35, 0.0, 1.0);
    vec3 l = normalize(sun_direction);
    float back = pow(clamp(dot(v, -vec3(l.x, 0.35 * l.y, l.z)), 0.0, 1.0), 4.0);
    float wrap = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0);
    vec3 sss = scatter_color * sun_radiance * crest * (back * 1.6 + wrap * 0.15);

    vec2 offset = ocean_xz - vessel;
    float aft = -dot(offset,course);
    float across = abs(dot(offset,vec2(course.y,-course.x)));
    float age = clamp((aft+3.0)/48.0, 0.0, 1.0);
    float wisp = n1.x + n2.z + disp.y + 0.13*sin(aft*3.0-time_s*11.0);
    float hollow = across - 1.8 - 0.245 * aft + wisp * (0.4+age*3.0);
    float wash = exp(-abs(hollow)/(0.39+age*1.5)) * smoothstep(-3.0,1.0,aft);
    float churn = exp(-abs(across-1.75-wisp*0.55)/(0.7+age*3.0)) * smoothstep(3.8,5.1,aft);
    float fans=exp(-abs(across-2.13-.34*aft+(.5-spume.b)*1.8)/(.86+age*3.35))*smoothstep(-4.,1.5,aft);
    float wake=clamp((wash*1.2+churn*1.64+fans*.8)*throttle*(1.0-age),0.0,1.0);
    float trail=smoothstep(.45,1.39,wake*.93+lace.a*.59+detail.b*.31+spume.b*.53-.33)*min(1.,wake*3.8);
    n=normalize(n+vec3(lace.x-.5,.0,detail.y-.5)*wake*1.7);
    foam = max(foam,trail);
    float laceEdge=smoothstep(.23,.52,disp.w+.156*n1.z+.102*lace.b)*smoothstep(.48,.91,cap.a+.28*detail.b);
    foam=max(foam,laceEdge*.943*attenuation);
    // The pair of relief pipes on the broken aqueduct empty at fixed world positions.
    vec2 jetCoord=ocean_xz-vec2(-23.7,215.45);
    jetCoord.x=abs(jetCoord.x)-11.;
    float impact=length(jetCoord*vec2(.714,1.032));
    float boil=0.;
    if(impact<15.){
        float front=impact+1.26*(spume.b-.43)+.51*n1.x;
        float rings=.5+.5*sin(4.13*front-time_s*4.3);
        boil=(1.-smoothstep(1.2,6.8,front))*(.49+.65*detail.b+.394*lace.a);
        boil+=rings*rings*(1.-smoothstep(3.,12.1,front))*(.17+.681*lace.b);
        n=normalize(n+vec3(lace.x-.5,.0,detail.y-.5)*boil*1.3);
        foam=max(foam,boil);
    }
    foam=clamp(foam,0.,1.);
    vec3 glintRay=reflect(-v,n);
    float sunMirror=max(0.,dot(glintRay,l));
    vec3 glitter=(pow(sunMirror,2130.)*3.122+pow(sunMirror,226.)*.143)*sun_radiance;
    glitter*=smoothstep(.018,.16,l.y)*(.27+.73*attenuation)*(1.-rain*.91);
    float pinch=smoothstep(.095,.436,disp.w+length(slope)*.189);
    sss+=vec3(.007,.117,.111)*pinch*(.091+max(0.,sun_radiance.x)*.219)*(.28+back*.72);
    float ping = 1.0-smoothstep(0.0,1.65,abs(length(offset)-scan_radius));
    float thickness = SCENE_DEPTH_WITHOUT_WATER - (VIEW_MATRIX * vec4(VERTEX, 1.0)).z;
    foam=max(foam,(1.0-smoothstep(0.0,0.67,thickness))*(.43+.81*lace.a+.26*detail.b)*step(0.0,thickness));
    NORMAL = n;
    ALPHA = .035+.84*foam;
    WATER_ABSORPTION = vec3(.245,.092,.075);
    WATER_SCATTERING = vec3(.002,.027,.036);
    WATER_PHASE_G = .27;
    ALBEDO = mix(water_color, vec3(0.82, 0.86, 0.86), foam);
    ROUGHNESS = mix(0.071 + rain * 0.064 + .03*lace.b, 0.6, foam);
    METALLIC = 0.0;
    SPECULAR = mix(0.25, 0.5, foam);
    AO = 1.0;
    EMISSION = (sss+glitter) * (1.0 - foam)+vec3(.26,.389,.42)*boil*(.056+.558*smoothstep(-.1,.19,l.y)) + (vec3( .23,.4,.42)*trail+vec3(.003,.056,.078)*wake)*(1.0-age) + vec3(.02,3.0,3.4)*ping;
}
vec2 immersed(sampler2D field, vec3 p) {
    vec2 q = p.xz;
    vec3 d = vec3(0);
    for(int i=0;i<5;i++) {
        d=sample_ocean(field,q/patch_length+vec2(.5/256.0)).xyz;
        q=p.xz-d.xz;
    }
    vec3 f=sample_ocean(field,q/patch_length+vec2(.5/256.0)).xyz;
    return vec2(f.y-p.y, length(q+f.xz-p.xz)<.02 ? 1.0 : 0.0);
}
void occlude_camera() {
    vec2 r=immersed(displacement_map,CAMERA_POSITION_WORLD);
    CAMERA_OCCLUSION_VALID=r.y>.5;
    CAMERA_IMMERSION_DEPTH=r.x;
}
void waterline() {
    vec2 r=immersed(displacement_map,WATERLINE_POSITION_WORLD);
    WATERLINE_VALID=r.y>.5;
    WATERLINE_IMMERSION_DEPTH=r.x;
}
