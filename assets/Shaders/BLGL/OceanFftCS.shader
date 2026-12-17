shader_type compute;
// One group transforms one complete 256-point row or column.
workgroup_size(128, 1, 1);

uniform bool vertical = false;
readonly buffer vec4 source_hx[];
readonly buffer vec4 source_z[];
writeonly buffer vec4 target_hx[];
writeonly buffer vec4 target_z[];

// Ping-pong within the group. Only xy carries the complex Z displacement.
shared vec4 hx[512];
shared vec2 dz[512];

vec2 complex_multiply(vec2 a, vec2 b) {
    return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

// Each lane owns both outputs of a normalized Stockham butterfly.
void butterfly(int lane, int span, int src, int dst) {
    int j = lane % span;
    int a = src + lane;
    int b = a + 128;
    int lo = dst + 2 * (lane - j) + j;
    float angle = 3.14159265359 * float(j) / float(span);
    vec2 twiddle = vec2(cos(angle), sin(angle));
    vec4 h = vec4(complex_multiply(twiddle, hx[b].xy), complex_multiply(twiddle, hx[b].zw));
    vec2 z = complex_multiply(twiddle, dz[b]);
    hx[lo] = 0.5 * (hx[a] + h);
    hx[lo + span] = 0.5 * (hx[a] - h);
    dz[lo] = 0.5 * (dz[a] + z);
    dz[lo + span] = 0.5 * (dz[a] - z);
}

void compute() {
    int lane = int(LOCAL_INVOCATION_INDEX);
    int line = int(WORKGROUP_ID.x);
    int ia = vertical ? line + 256 * lane : lane + 256 * line;
    int ib = ia + (vertical ? 256 * 128 : 128);
    hx[lane] = source_hx[ia];
    hx[lane + 128] = source_hx[ib];
    dz[lane] = source_z[ia].xy;
    dz[lane + 128] = source_z[ib].xy;

    // Barriers must be in uniform control flow directly inside compute().
    barrier();
    butterfly(lane, 1, 0, 256);
    barrier();
    butterfly(lane, 2, 256, 0);
    barrier();
    butterfly(lane, 4, 0, 256);
    barrier();
    butterfly(lane, 8, 256, 0);
    barrier();
    butterfly(lane, 16, 0, 256);
    barrier();
    butterfly(lane, 32, 256, 0);
    barrier();
    butterfly(lane, 64, 0, 256);
    barrier();
    butterfly(lane, 128, 256, 0);

    // The last stage writes this lane's own two slots.
    target_hx[ia] = hx[lane];
    target_hx[ib] = hx[lane + 128];
    target_z[ia] = vec4(dz[lane], 0.0, 0.0);
    target_z[ib] = vec4(dz[lane + 128], 0.0, 0.0);
}
