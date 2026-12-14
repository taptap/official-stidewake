// Angular cloud volume from art/atmosphere_bake.py. Multiple scattering and
// twilight use the same sky for the visible dome and scene reflections.
shader_type sky;

uniform sampler2D layer_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 zenith_color = vec3(0.08, 0.25, 0.62);
uniform vec3 horizon_color = vec3(0.45, 0.62, 0.90);
uniform vec3 sun_direction = vec3(0.0, 0.5, 0.8);
uniform vec3 sun_color = vec3(1.0, 0.9, 0.8);
uniform vec3 moon_direction = vec3(0.0, -0.5, -0.8);
uniform vec3 cloud_lit = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade = vec3(0.5, 0.55, 0.6);
uniform float night = 0.0;
uniform float cloud_cover = 0.3;
uniform float sky_time = 0.0;
uniform float flash = 0.0;
uniform float exposure = 1.0;

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.x, p.y, p.x) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p) {
    vec3 p3 = fract(p * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
               mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * value_noise(p);
        p = p * 2.03 + vec2(17.1, 9.2);
        a *= 0.5;
    }
    return v;
}

void sky() {
    vec3 d = normalize(EYEDIR);
    vec3 sd = normalize(sun_direction);
    float up = max(d.y, 0.0);
    // The long tangent path through the marine boundary layer loses blue
    // first. The top of the sky is still daylit when the horizon turns gold.
    float storm=smoothstep(.38,1.,cloud_cover);
    float high=smoothstep(.12,.69,sd.y);
    float dusk=(1.-smoothstep(.028,.37,abs(sd.y)))*(1.-night)*(1.-storm);
    float forward=pow(max(dot(d,sd),0.),10.);
    float haze=exp(-up*8.3);
    vec3 band=mix(vec3(.046,.394,.723),vec3(1.62,.516,.061),forward*forward);
    vec3 lower=mix(horizon_color,band,dusk);
    vec3 vault=mix(zenith_color,vec3(.006,.092,.311),dusk);
    vec3 col=mix(vault,lower,exp(-up*8.7));
    col+=vec3(.25,.064,.044)*exp(-abs(up-.106)*13.)*dusk*(.46+.54*forward);
    if (d.y < 0.0) {
        col *= mix(1.0, 0.4, clamp(-d.y * 4.0, 0.0, 1.0));
    }

    float mu = max(dot(d, sd), 0.0);
    float sun_visible = smoothstep(-0.10, 0.02, sd.y);
    float clear = 1.0 - cloud_cover;
    // Mie-like forward glow; stays visible through thin clouds.
    col += sun_color * (pow(mu, 14.) * .091 + pow(mu, 56.) * .62) * sun_visible * (0.25 + 0.75 * clear);
    // The sun disc is left out of environment captures (as UE does): the sun light already lights
    // the scene directly, and a 45x hot spot would only add noise to the prefiltered reflections.
    if (!AT_CUBEMAP_PASS) {
        col += sun_color * smoothstep(0.99962, 0.99978, mu) * 45.0 * sun_visible * clear;
    }

    // Stars and moon fade in at night and hide behind clouds.
    if (night > 0.001 && d.y > 0.0) {
        vec3 sp = d * 240.0;
        vec3 cell = floor(sp);
        float h = hash13(cell);
        float star = step(0.9972, h) * (1.-smoothstep(.0,.45,length(fract(sp)-.5)));
        float twinkle = 0.55 + 0.45 * sin(sky_time * 3.1 + h * 511.0);
        col += vec3(0.85, 0.92, 1.0) * star * twinkle * night * 4.0 * clear * smoothstep(0.0, 0.2, d.y);
    }
    float mm = max(dot(d, normalize(moon_direction)), 0.0);
    col += vec3(0.80, 0.86, 1.0) * (smoothstep(0.99945, 0.99965, mm) * 8.0 + pow(mm, 40.0) * 0.12)
        * night * (0.15 + 0.85 * clear);

    float az=atan(d.x,d.z)*.159154943+.5;
    vec2 uv=vec2(az+.018*sin(sky_time*.023),clamp(asin(min(up,1.))*.63661977,.003,.996));
    vec4 field=texture(layer_map,uv);
    float light=mix(field.g*field.g,field.a*field.a,high)/max(.12,field.r);
    float veil=min(1.,field.r+.68*storm)*smoothstep(.0,.063,up);
    veil*=1.-.95*pow(mu,338.)*sun_visible*(1.-storm);

    // Wind-combed high cloud, behind the cumulus. Project in XZ so the
    // fibres stay continuous across the meridian behind the boat.
    vec2 air=d.xz/(up+.21)+vec2(sky_time*.002,0.);
    float streak=fbm(vec2(air.x*3.,air.y*15.+air.x*4.+fbm(air*3.)*2.7));
    float cirrus=smoothstep(.49,.83,streak)*smoothstep(0.,.34,up);
    col+=cirrus*cloud_lit*(.19+forward*.5)*(1.-storm);

    // Trace towards the sun on the angular opacity atlas. Fine filaments
    // against clear sky scatter more than the cores of the same cloud.
    vec3 toSun=sd-dot(sd,d)*d;
    vec2 tangent=vec2(toSun.x*d.z-toSun.z*d.x,toSun.y*3.5)/max(.2,1.-up*up);
    vec2 du=tangent*.009;
    float skyGap=1.-.51*texture(layer_map,uv+du*.36).r-.32*texture(layer_map,uv+du).r-.17*texture(layer_map,uv+du*2.7).r;
    float fringe=skyGap*smoothstep(.04,.53,field.r)*(.35+.65*light);
    vec3 ambient=mix(vec3(.012,.023,.06),vec3(.086,.169,.281),field.b*1.53);
    ambient+=cloud_shade*(.19+field.b)+cloud_lit*field.a*field.a*.18;
    // Opaque cores take their colour from the cold vault; warm light only
    // reaches the view-facing edges and the translucent parts of the bank.
    float core=dusk*field.r*(1.-smoothstep(.025,.46,light));
    ambient=mix(ambient,vec3(.031,.062,.164)+field.b*vec3(.098,.196,.38),core*.81);
    vec3 rim=mix(vec3(1.73,1.1,.48),vec3(1.),high)*sun_color;
    vec3 clouds=ambient+rim*light*light*(1.31+6.67*forward+high*1.31);
    clouds+=sun_color*vec3(1.32,1.,.55)*fringe*(.73+8.2*forward);
    clouds+=vec3(.83,.096,.025)*dusk*(.23+forward)*(.061+field.b+1.23*light)*(1.-.74*core);
    clouds=mix(clouds,lower,.58*haze);
    clouds=mix(clouds,vec3(.049,.081,.132)*(.25+field.b*1.03+light*light*3.2),storm);
    clouds*=1.-night*.86;
    col=mix(col,clouds,veil);
    vec3 aureole=sun_color*sun_visible*(1.-storm);
    col+=aureole*vec3(1.,.78,.36)*(.14*pow(mu,18.)+1.91*pow(mu,143.)+3.5*pow(mu,790.))*(1.-core*.68);
    col+=vec3(.66,.86,1.)*flash*(.11+veil*(.56+field.a));
    col+=vec3(.052,.159,.26)*night*pow(mm,22.)*(.42+light);
    COLOR=max(vec3(0.),col)*exposure;
    ALPHA = 1.0;
}
