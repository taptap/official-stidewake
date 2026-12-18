// FFTWaterSurface supplies the displacement, normal, whitecap history and waterline.
shader_type spatial;
render_mode shading_model_water, diffuse_lambert_wrap, cull_disabled, world_vertex_coords;

uniform sampler2D lace_map : filter_linear_mipmap, repeat_enable;

uniform vec3 ocean_center = vec3(0.0);       // snapped camera x/z, y = sea level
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
uniform float shutter_travel = 0.0;

varying vec3 rest_position;
varying vec3 swell_normal;

// Fold subpixel slopes into the GGX lobe, as in the engine water material.
float composite_roughness(float roughness, float slope_variance) {
    float variance = max(0.0, 0.5 * slope_variance - 0.00004);
    float a2 = pow(roughness, 4.0);
    float b = 2.0 * variance * (a2 - 1.0);
    return pow((b - a2) / (b - 1.0), 0.25);
}

vec2 grid_to_world(vec2 s) {
    // Inside 32 m a camera snap only reindexes the same half-metre vertices.
    vec2 edge = max(abs(s) - vec2(0.25), vec2(0.0)) / 0.75;
    vec2 edge2 = edge * edge;
    return inner_extent * s + sign(s) * (ocean_extent - inner_extent) * edge2 * edge2;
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
    rest_position = vec3(xz.x, ocean_center.y, xz.y);
    VERTEX = rest_position;
    if (fade > 0.0) {
        VERTEX += water_wave_offset(rest_position) * fade;
    }
    NORMAL = vec3(0.0, 1.0, 0.0);
    // The displaced chord follows the long swells, including horizontal chop.
    // Only the dense inner grid needs this second, metre-scale normal.
    swell_normal = NORMAL;
    if (dist < 55.0) {
        vec3 x = vec3(.65,0.,0.);
        vec3 z = vec3(0.,0.,.65);
        vec3 dx = 2.*x + water_wave_offset(rest_position+x) - water_wave_offset(rest_position-x);
        vec3 dz = 2.*z + water_wave_offset(rest_position+z) - water_wave_offset(rest_position-z);
        swell_normal = normalize(cross(dz,dx));
    }
}

void fragment() {
    vec2 ocean_xz = rest_position.xz;
    vec3 wave = water_wave_normal(rest_position);
    float variance = water_wave_slope_variance(rest_position);
    // Keep the long waves sharp. Transfer only the unresolved normal detail to
    // roughness as the camera starts crossing multiple ripples per exposure.
    float near_grid = 1.0 - smoothstep(26., 48., length(ocean_xz - CAMERA_POSITION_WORLD.xz));
    float motion = smoothstep(.018, .24, shutter_travel);
    float blur = near_grid * (.08 + .68 * motion);
    vec3 detail_normal = wave - swell_normal;
    // A fraction (1-blur) of the amplitude retains (1-blur)^2 of its energy.
    variance += blur * (2. - blur) * dot(detail_normal,detail_normal);
    wave = normalize(mix(wave, swell_normal, blur));
    float jacobian = water_wave_jacobian(rest_position);
    float memory = water_wave_foam(rest_position, foam_threshold, 2.5);
    float breaking = clamp((1.0 - foam_threshold - jacobian) * 3.0, 0.0, 1.0);
    float cover = clamp(breaking + 0.6 * memory, 0.0, 1.0);
    float footprint = max(length(dFdx(ocean_xz)), length(dFdy(ocean_xz)));
    float span = max(footprint, shutter_travel);
    float resolved = 1.0 / sqrt(1.0 + 36.0 * span * span);
    float micro = 1.0 - smoothstep(0.012, 0.12, footprint);

    // Stretch older foam along the wind. Keep the project's wake and spray lace.
    vec2 advect = ocean_xz - vec2(.26,.115) * time_s;
    vec4 lace=texture(lace_map,advect*.094);
    vec4 detail=texture(lace_map,vec2(advect.y-advect.x*.27,advect.x+.27*advect.y)*.243);
    vec4 spume=texture(lace_map,(advect+wave.xz*.4)*.032);
    vec2 wind_uv=vec2(dot(advect,vec2(.914,.407)),dot(advect,vec2(-.407,.914)));
    float streak=1.0+2.2*clamp(.8*memory,0.0,1.0);
    float old_lace=texture(lace_map,wind_uv/vec2(25.9*streak,25.9)).b;
    float density=mix(lace.b,old_lace,.45);
    float foam=clamp((density+cover-1.0)*2.5+cover*cover*.6,0.0,1.0)*smoothstep(0.0,.05,cover);
    vec4 fine=texture(lace_map,ocean_xz*vec2(.469,.791)-vec2(.158,.103)*time_s);
    vec2 slope = (fine.rg - .5) * (.19 + .08 * rain) * micro * resolved;
    if (rain > 0.001 && micro > 0.0) {
        vec2 g = ripple_gradient(ocean_xz * 1.7, time_s)
            + ripple_gradient(ocean_xz * 2.9 + vec2(3.1, 7.7), time_s * 1.13);
        slope += g * (0.15 * rain * micro * resolved);
    }
    vec3 n = normalize(wave + vec3(slope.x,0.0,slope.y)*wave.y*(1.0-foam));
    vec3 nx = dFdx(n), ny = dFdy(n);
    variance += min(.012, .25 * (dot(nx,nx) + dot(ny,ny)));

    // Cheap subsurface transmission: crests lit from behind glow green-blue.
    vec3 v = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float crest = clamp((VERTEX.y - ocean_center.y) * 0.35 + 0.35, 0.0, 1.0);
    vec3 l = normalize(sun_direction);
    float back = pow(clamp(dot(v, -vec3(l.x, 0.35 * l.y, l.z)), 0.0, 1.0), 4.0);
    float wrap = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0);
    vec3 sss = scatter_color * sun_radiance * crest * (back * 1.6 + wrap * 0.15);

    vec2 offset = VERTEX.xz - vessel;
    float aft = -dot(offset,course);
    float age = clamp((aft+3.0)/48.0, 0.0, 1.0);
    // Outside the wake all three lobes or their shared envelope are zero.
    float wake=0.;
    float trail=0.;
    if(throttle>0. && aft>-4. && age<1.){
        float across = abs(dot(offset,vec2(course.y,-course.x)));
        float wisp = wave.x + VERTEX.y - ocean_center.y + 0.13*sin(aft*3.0-time_s*11.0);
        float hollow = across - 1.8 - 0.245 * aft + wisp * (0.4+age*3.0);
        float wash = exp(-abs(hollow)/(0.39+age*1.5)) * smoothstep(-3.0,1.0,aft);
        float churn = exp(-abs(across-1.75-wisp*0.55)/(0.7+age*3.0)) * smoothstep(3.8,5.1,aft);
        float fans=exp(-abs(across-2.13-.34*aft+(.5-spume.b)*1.8)/(.86+age*3.35))*smoothstep(-4.,1.5,aft);
        wake=clamp((wash*1.2+churn*1.64+fans*.8)*throttle*(1.0-age),0.0,1.0);
        trail=smoothstep(.45,1.39,wake*.93+lace.a*.59+detail.b*.31+spume.b*.53-.33)*min(1.,wake*3.8);
    }
    n=normalize(n+vec3(lace.x-.5,.0,detail.y-.5)*wake*1.7);
    foam = max(foam,trail);
    // The pair of relief pipes on the broken aqueduct empty at fixed world positions.
    vec2 jetCoord=VERTEX.xz-vec2(-23.7,215.45);
    jetCoord.x=abs(jetCoord.x)-11.;
    float impact=length(jetCoord*vec2(.714,1.032));
    float boil=0.;
    if(impact<15.){
        float front=impact+1.26*(spume.b-.43)+.51*wave.x;
        float rings=.5+.5*sin(4.13*front-time_s*4.3);
        boil=(1.-smoothstep(1.2,6.8,front))*(.49+.65*detail.b+.394*lace.a);
        boil+=rings*rings*(1.-smoothstep(3.,12.1,front))*(.17+.681*lace.b);
        n=normalize(n+vec3(lace.x-.5,.0,detail.y-.5)*boil*1.3);
        foam=max(foam,boil);
    }
    foam=clamp(foam,0.,1.);
    vec3 glintRay=reflect(-v,n);
    float sunMirror=clamp(dot(glintRay,l),0.,1.);
    float unresolved = 1.0 - resolved * resolved;
    float focus = 1.0 / (1.0 + 12.0 * unresolved + 2.0 * (1.0 - micro) + 240.0 * variance);
    float halo = 1.0 / (1.0 + 1.8 * motion + 48.0 * variance);
    vec3 glitter=(pow(sunMirror,2130.*focus)*3.122*focus+pow(sunMirror,226.*halo)*.143*halo)*sun_radiance;
    glitter*=smoothstep(.018,.16,l.y)*(1.-rain*.91);
    float pinch=smoothstep(.095,.436,1.0-jacobian+length(n.xz)*.189);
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
    float rough = 0.076 + rain * 0.064 + .02*lace.b + .105*unresolved;
    ROUGHNESS = composite_roughness(mix(rough,0.6,foam),variance);
    METALLIC = 0.0;
    SPECULAR = mix(0.25, 0.5, foam);
    AO = 1.0;
    EMISSION = (sss+glitter) * (1.0 - foam)+vec3(.26,.389,.42)*boil*(.056+.558*smoothstep(-.1,.19,l.y)) + (vec3( .23,.4,.42)*trail+vec3(.003,.056,.078)*wake)*(1.0-age) + vec3(.02,3.0,3.4)*ping;
}
