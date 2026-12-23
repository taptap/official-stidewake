// FFTWaterSurface supplies the displacement, normal, whitecap history and waterline.
shader_type spatial;
render_mode shading_model_water, diffuse_lambert_wrap, cull_disabled, world_vertex_coords;

uniform sampler2D lace_map : filter_linear_mipmap, repeat_enable;

uniform vec3 ocean_center = vec3(0.0);       // snapped camera x/z, y = sea level
uniform float inner_extent = 64.0;          // linear part of the grid mapping
uniform float ocean_extent = 2400.0;         // half size of the whole grid
uniform vec3 water_color = vec3(0.004, 0.022, 0.034);
uniform vec3 scatter_color = vec3(0.02, 0.16, 0.13);
uniform vec3 sun_direction = vec3(0.0, 0.5, 0.8);   // toward the main light
uniform vec3 sun_radiance = vec3(1.0);              // main light colour * intensity
uniform float foam_threshold = 0.42;
uniform float rain = 0.0;
uniform sampler2D wake_map : filter_linear, repeat_disable;
uniform vec4 wake_region = vec4(0.0); // centre XZ, inverse extents XZ
uniform float wake_fade = 0.0;
uniform float band_gain = -1.0;
uniform vec4 wave0 = vec4(0.0);
uniform vec4 wave1 = vec4(0.0);
uniform vec4 wave2 = vec4(0.0);
uniform vec4 wave3 = vec4(0.0);
uniform vec4 wave4 = vec4(0.0);
uniform vec4 wave5 = vec4(0.0);
uniform vec2 bow_load = vec2(1.0);
uniform vec2 jet_wash = vec2(0.); // launch pressure, reach
uniform float astern = 0.0;
uniform vec2 vessel = vec2(0.0);
uniform vec2 course = vec2(0.0,1.0);
uniform float throttle = 0.0;
uniform vec2 wake_run = vec2(0.0); // travel since start, lingering analytic foam
uniform float scan_radius = -5.0;
uniform float time_s = 0.0;
uniform float shutter_travel = 0.0;

varying vec3 rest_position;
varying vec3 swell_normal;
varying vec3 bow_wave; // height, outward slope, longitudinal slope

varying vec2 long_slope;
vec3 chop_offset(vec2 p,vec4 w,float sharpness) {
    float phase=dot(p,w.xy)+w.z;
    vec2 d=w.xy*(-sharpness*w.w*sin(phase)/max(.0001,length(w.xy)));
    return vec3(d.x,w.w*cos(phase),d.y);
}

vec2 low_gradient(vec2 p,vec4 w) {
    return w.xy*w.w*sin(dot(p,w.xy)+w.z);
}
vec4 band_at(vec2 p,vec2 cell,float coverage) {
    float domain=cell.y<.5 ? 59. : 8.7;
    vec2 coord=(fract(p/domain)*512.+32.+cell*576.)/vec2(1152.,2240.);
    float lod=clamp(log2(max(1.,coverage*512./domain)),0.,6.);
    return textureLod(lace_map,coord,lod);
}

// Derivatives must precede wrapping or tile seams choose the coarsest mip.
vec4 lace_at(vec2 uv) {
    if(band_gain<0.) return texture(lace_map,uv);
    float width=max(length(dFdx(uv)),length(dFdy(uv)));
    vec2 coord=(fract(uv)*1024.+vec2(32.,1184.))/vec2(1152.,2240.);
    return textureLod(lace_map,coord,clamp(log2(max(1.,1024.*width)),0.,6.));
}

// The two entries start at x = +/-1 m and flare out along the chines.
// The pressure ridge travels with the hull. Detached waves come from WakeCS.
vec3 entry_wave(vec2 p) {
    vec2 d=p-vessel;
    float x=dot(d,vec2(course.y,-course.x));
    float a=mix(5.02,-4.92,astern)-dot(d,course);
    a*=1.-2.*astern;
    float run=max(a,0.);
    float spread=mix(1.12,1.86,astern)+.364*run;
    float width=.58+.059*run+.10*(1.-astern);
    float u=(abs(x)-spread)/width;
    float body=smoothstep(-.55,.83,a)*(1.-smoothstep(2.1,12.5,a));
    float load=x<0. ? bow_load.x : bow_load.y;
    float crest=throttle*load*body*exp(-u*u)*mix(.32,.41,astern);
    float slope=-2.*crest*u/width;
    return vec3(crest,slope*sign(x),slope*.364*(1.-2.*astern));
}

// Deep water dispersion. Limit each octave by its projected wavelength.
vec2 capillary(vec2 p,vec2 k,float sharpness,float span) {
    float freq=length(k);
    float phase=dot(p,k)-sqrt(9.81*freq)*time_s;
    return k*(sharpness/freq)*sin(phase)*(1.-smoothstep(1.1,3.1,span*freq));
}

// Fold subpixel slopes into the GGX lobe, as in the engine water material.
float composite_roughness(float roughness, float slope_variance) {
    float variance = max(0.0, 0.5 * slope_variance - 0.00004);
    float a2 = pow(roughness, 4.0);
    float b = 2.0 * variance * (a2 - 1.0);
    return pow((b - a2) / (b - 1.0), 0.25);
}

vec2 grid_to_world(vec2 s) {
    // Inside 16 m a half-metre camera snap reindexes two 25 cm cells.
    // Give the bow crest more samples without growing the 512x512 mesh.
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
    long_slope=vec2(0.);
    if (fade > 0.0) {
        vec2 p=xz;
        vec3 displaced=chop_offset(p,wave0,.85)+chop_offset(p,wave1,.85)+chop_offset(p,wave2,.85)+chop_offset(p,wave3,.85)+chop_offset(p,wave4,.85)+chop_offset(p,wave5,.85);
        long_slope=fade*(low_gradient(p,wave0)+low_gradient(p,wave1)+low_gradient(p,wave2)+low_gradient(p,wave3)+low_gradient(p,wave4)+low_gradient(p,wave5));
        if(band_gain>0.) {
            float grid=max(.16,dist*.006);
            displaced+=band_gain*band_at(p,vec2(0.,0.),grid).xyz;
            if(dist<90.) displaced+=band_gain*(1.-smoothstep(22.,90.,dist))*band_at(p,vec2(0.,1.),grid).xyz;
        }
        VERTEX += (water_wave_offset(rest_position)+displaced)*fade;
    }
    vec2 local_water=VERTEX.xz-vessel;
    bow_wave=vec3(0.);
    if (throttle>0. && dot(local_water,local_water)<196.) {
        bow_wave=entry_wave(VERTEX.xz);
        VERTEX.y+=bow_wave.x;
        VERTEX.xz+=vec2(course.y,-course.x)*sign(dot(local_water,vec2(course.y,-course.x)))*bow_wave.x*.29;
    }
    vec2 uv_wake=(VERTEX.xz-wake_region.xy)*wake_region.zw+.5;
    if(wake_region.z>0. && max(abs(uv_wake.x-.5),abs(uv_wake.y-.5))<.5) {
        VERTEX.y+=wake_fade*textureLod(wake_map,uv_wake,0.).a;
    }
    NORMAL = vec3(0.0, 1.0, 0.0);
    // The displaced chord follows the long swells, including horizontal chop.
    // Only the dense inner grid needs this second, metre-scale normal.
    swell_normal = NORMAL;
    if (dist < 48.0) {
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
    float blur = near_grid * (.045 + .27 * motion);
    vec3 detail_normal = wave - swell_normal;
    // A fraction (1-blur) of the amplitude retains (1-blur)^2 of its energy.
    variance += blur * (2. - blur) * min(.011, dot(detail_normal,detail_normal));
    wave = normalize(mix(wave, swell_normal, blur));
    float jacobian = water_wave_jacobian(rest_position);
    float memory = water_wave_foam(rest_position, foam_threshold, 2.5);
    float breaking = clamp((1.0 - foam_threshold - jacobian) * 3.0, 0.0, 1.0);
    float cover = clamp(breaking + 0.6 * memory, 0.0, 1.0);
    float footprint = max(length(dFdx(ocean_xz)), length(dFdy(ocean_xz)));
    float span = max(footprint, shutter_travel);
    vec2 bandSlope=vec2(0.);
    if(band_gain>0.) {
        vec4 mid=band_at(ocean_xz,vec2(1.,0.),span);
        vec4 small=band_at(ocean_xz,vec2(1.,1.),span);
        float unresolvedMid=max(0.,mid.z-dot(mid.xy,mid.xy));
        float unresolvedSmall=max(0.,small.z-dot(small.xy,small.xy));
        variance+=band_gain*band_gain*(unresolvedMid+unresolvedSmall);
        bandSlope=-band_gain*(mid.xy+small.xy);
        float cap=min(1.,mid.w*band_gain);
        cover=max(cover,cap);
        memory=max(memory,cap);
        jacobian=min(jacobian,small.w);
    }
    float resolved = 1.0 / sqrt(1.0 + 36.0 * span * span);
    float micro = 1.0 - smoothstep(0.012, 0.12, footprint);

    // Stretch older foam along the wind. Keep the project's wake and spray lace.
    vec2 advect = ocean_xz - vec2(.26,.115) * time_s;
    vec4 lace=lace_at(advect*.094);
    vec4 detail=lace_at(vec2(advect.y-advect.x*.27,advect.x+.27*advect.y)*.243);
    vec4 spume=lace_at((advect+wave.xz*.4)*.032);
    vec2 wind_uv=vec2(dot(advect,vec2(.914,.407)),dot(advect,vec2(-.407,.914)));
    float streak=1.0+2.2*clamp(.8*memory,0.0,1.0);
    float old_lace=lace_at(wind_uv/vec2(25.9*streak,25.9)).b;
    float density=mix(lace.b,old_lace,.45);
    float foam=clamp((density+cover-1.0)*2.5+cover*cover*.6,0.0,1.0)*smoothstep(0.0,.05,cover);
    vec4 fine=lace_at(ocean_xz*vec2(.469,.791)-vec2(.158,.103)*time_s);
    vec2 slope = (fine.rg - .5) * (.19 + .08 * rain) * micro * resolved;
    // Keep this band in world space. Short waves catch the sky between the
    // FFT crests, and disappear before they can sparkle at the horizon.
    slope+=long_slope+bandSlope;
    if (band_gain<=0. && span<.54) {
        vec2 p=ocean_xz+wave.xz*.29+(spume.xy-.5)*.65;
        slope+=(capillary(p,vec2(2.14,.98),.059,span)
               +capillary(p,vec2(3.42,-.83),.045,span)
               +capillary(p,vec2(5.67,2.26),.052,span)
               +capillary(p,vec2(8.14,-3.67),.039,span)
               +capillary(p,vec2(6.13,13.79),.032,span)
               +capillary(p,vec2(22.24,4.36),.026,span))*(.82+.54*rain);
    }
    if (rain > 0.001 && micro > 0.0) {
        vec2 g = ripple_gradient(ocean_xz * 1.7, time_s)
            + ripple_gradient(ocean_xz * 2.9 + vec2(3.1, 7.7), time_s * 1.13);
        slope += g * (0.15 * rain * micro * resolved);
    }
    vec3 history=vec3(0.);
    vec2 side_dir=vec2(course.y,-course.x);
    slope-=side_dir*bow_wave.y+course*bow_wave.z;
    vec2 uv_wake=(VERTEX.xz-wake_region.xy)*wake_region.zw+.5;
    if(wake_region.z>0. && max(abs(uv_wake.x-.5),abs(uv_wake.y-.5))<.5) {
        vec2 shift=(lace.rg-.5)*.79+(detail.rg-.5)*.39;
        history=wake_fade*textureLod(wake_map,uv_wake+shift*wake_region.zw,0.).rgb;
        vec2 dx=vec2(1./1280.,0.);
        vec2 dz=vec2(0.,1./600.);
        vec2 grad=vec2(textureLod(wake_map,uv_wake+dx,0.).a-textureLod(wake_map,uv_wake-dx,0.).a,
                       textureLod(wake_map,uv_wake+dz,0.).a-textureLod(wake_map,uv_wake-dz,0.).a);
        slope-=grad*wake_fade*.5*vec2(1280./196.,600./92.);
    }
    vec3 n = normalize(wave + vec3(slope.x,0.0,slope.y)*wave.y*(1.0-foam));
    vec3 nx = dFdx(n), ny = dFdy(n);
    variance += min(.012, .25 * (dot(nx,nx) + dot(ny,ny)));

    // Restrict transmission to the thin, compressed tops of the swells.
    // In the trough the optical path is longer and the light stays blue.
    vec3 v = normalize(CAMERA_POSITION_WORLD - VERTEX);
    vec3 l = normalize(sun_direction);
    float wrap = clamp(dot(n,l)*.5+.5,0.,1.);
    float back = pow(max(0.,dot(v,-l)),4.);
    float high = smoothstep(-.14,.73,VERTEX.y-ocean_center.y);
    float curl = smoothstep(.025,.34,1.-jacobian+.24*length(wave.xz));
    float facing = clamp(dot(wave.xz,v.xz)*2.4+.37,0.,1.);
    float rim = high*(.24+.76*curl)*(.19+.81*facing);
    float sunlit = smoothstep(.03,.24,l.y)*smoothstep(.9,4.6,sun_radiance.r);
    vec3 sss = scatter_color*rim*(.11+.48*back+.12*wrap)*(.28+.72*sunlit);
    sss+=vec3(.001,.005,.014)*high*(.23+.77*sunlit);

    vec2 offset = VERTEX.xz - vessel;
    float aft=-dot(offset,course)*(1.-2.*astern);
    float across=abs(dot(offset,side_dir));
    float age=clamp((aft+3.)/48.,0.,1.);
    float lip=smoothstep(.035,.39,bow_wave.x);
    float collar=throttle*(1.-smoothstep(.14,.73,abs(across-2.12)))
        *smoothstep(-3.7,-1.,aft)*(1.-smoothstep(3.1,5.6,aft));
    // Only the new jets follow the boat. Stored foam stays where it was shed.
    float range=wake_region.z>0. ? 10. : 42.;
    float pump=wake_region.z>0. ? throttle : wake_run.y;
    // A thin, broken strip of aerated water follows each moving entry;
    // keep the broader pressure wave translucent farther from the hull.
    float sheet=lip*.56+collar*.38;
    if(astern<.5 && aft<-.8 && aft>-5.4 && across<4.) {
        float run=5.02+aft;
        float chine=1.12+.54*min(run,1.12)+.27*max(0.,run-1.12);
        float edge=abs(across-chine-.10+.19*(detail.x-.5));
        float load=dot(offset,side_dir)<0. ? bow_load.x : bow_load.y;
        float cut=throttle*load*smoothstep(-.28,.42,run)*(1.-smoothstep(1.65,4.12,run));
        sheet+=cut*(1.-smoothstep(.05,.38,edge))*(.55+.48*lace.a);
    }
    if(pump>0. && aft>3.6 && aft<range && across<25.) {
        float nozzle=exp(-abs(across-1.79+(spume.b-.5)*.8)/(.54+age*1.87));
        float fan=exp(-abs(across-2.48-.268*aft+(lace.b-.5)*1.65)/(.52+age*1.65));
        float flown=max(0.,aft-4.9);
        float scatter=(1.-spume.b)*3.8+(1.-lace.b)*1.4+.26*across;
        float reach=smoothstep(0.,min(13.,1.8+.83*wake_run.x),
                               wake_run.x+.51-flown-smoothstep(0.,6.,flown)*scatter);
        float jets=pump*reach*smoothstep(3.6,5.3,aft)*(1.-smoothstep(6.,range,aft));
        sheet+=jets*(nozzle*.81+.38*fan);
    }
    if(jet_wash.x>0. && aft>4.5 && aft<9. && across<3.8) {
        vec2 delta=vec2(across-1.82,aft-4.91-1.32*jet_wash.y);
        delta+=(vec2(lace.r,detail.g)-.5)*vec2(.54,.86);
        delta/=vec2(.32+.36*jet_wash.y,.38+.93*jet_wash.y);
        sheet+=jet_wash.x*exp(-dot(delta,delta))*(.83+.74*spume.b);
    }
    float wake=clamp(max(sheet,history.r)+.13*history.b,0.,1.);
    float bubbles=clamp(history.g+.5*sheet,0.,1.);
    float grain=.36*lace.a+.49*detail.b+.48*spume.b+.21*lace.b;
    float lacebreak=.57*detail.b+.43*lace.a;
    float trail=smoothstep(1.04,1.67,.86*wake+grain)*smoothstep(.06,.38,wake);
    trail*=.48+.52*smoothstep(.21,.62,lacebreak);
    float clots=smoothstep(.52,1.14,history.b+.44*wake)*smoothstep(.25,.86,lace.b);
    trail=max(trail,.77*clots);
    n=normalize(n+vec3(lace.x-.5,.0,detail.y-.5)*(.73*wake+.54*history.b));
    foam=max(foam,trail);
    float daylight=clamp(.13+sun_radiance.r*.19,.13,1.);
    vec3 through=vec3(.008,.162,.16)*lip*(.49+.69*back)*daylight;
    // Aerated water is also lit by the sky. Keep it visible in bridge
    // shadows without flattening the shadow on the water around it.
    vec3 churn=vec3(.005,.089,.105)*bubbles*(.42+.84*lace.b)*daylight;
    vec3 froth=(vec3(.107,.132,.167)*daylight+sun_radiance*(.012+.025*wrap))
        *trail*(.65+.45*detail.b+.32*history.b);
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
    // The last strip of sky below the cloud deck is warm, even beside the sun.
    // Curved facets reflect that narrow strip in broken runs. Leave the
    // town, boat and real sky reflections to the water render pass.
    float evening=(1.-smoothstep(.14,.46,l.y))*smoothstep(1.7,4.8,sun_radiance.r);
    float band=1.-smoothstep(.025,.31,abs(glintRay.y-.07));
    float fresnel=pow(1.-clamp(dot(n,v),0.,1.),3.);
    vec3 skyEdge=mix(vec3(.105,.048,.089),vec3(.66,.239,.088),pow(sunMirror,5.));
    sss+=skyEdge*band*fresnel*evening*(1.-rain);
    float ping = 1.0-smoothstep(0.0,1.65,abs(length(offset)-scan_radius));
    float thickness = SCENE_DEPTH_WITHOUT_WATER - (VIEW_MATRIX * vec4(VERTEX, 1.0)).z;
    foam=max(foam,(1.0-smoothstep(0.0,0.67,thickness))*(.43+.81*lace.a+.26*detail.b)*step(0.0,thickness));
    NORMAL = n;
    ALPHA = .035+.84*foam+.056*bubbles*(1.-foam);
    WATER_ABSORPTION = vec3(.345,.159,.095);
    WATER_SCATTERING = vec3(.0008,.0042,.0094)+vec3(.001,.006,.008)*max(bubbles,lip);
    WATER_PHASE_G = .065;
    vec3 foam_color=mix(vec3(.59,.75,.77),vec3(.89,.91,.89),clamp(.38+detail.b*.4+history.b*.42,0.,1.));
    ALBEDO = mix(water_color,foam_color,foam);
    float rough = .063 + rain*.068 + .018*lace.b + .072*unresolved;
    ROUGHNESS = composite_roughness(mix(rough,0.6,foam),variance);
    METALLIC = 0.0;
    SPECULAR = mix(0.25, 0.5, foam);
    AO = 1.0;
    EMISSION = (sss+glitter+churn+through) * (1.0 - foam)+vec3(.26,.389,.42)*boil*(.056+.558*smoothstep(-.1,.19,l.y)) + froth + vec3(.02,3.0,3.4)*ping;
}
