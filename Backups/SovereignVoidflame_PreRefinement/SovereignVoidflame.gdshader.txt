shader_type canvas_item;
// One bounded shader pass, no screen texture, global bloom or RTX requirement.
render_mode unshaded, blend_premul_alpha;
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float charge = 0.0;
uniform float reach = 0.0;
uniform float stream = 0.0;
uniform float contact = 0.0;
uniform float embers = 0.0;
uniform float detail_level = 1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 41.73);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 id = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(id), hash21(id + vec2(1.0, 0.0)), f.x),
               mix(hash21(id + vec2(0.0, 1.0)), hash21(id + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
    vec2 p = UV;
    float segment = max(target_u - source_u, 0.001);
    float x = (p.x - source_u) / segment;
    float y = (p.y - 0.5) * 2.0;
    float t = elapsed;
    // Flow is computed throughout the flame, not a faded/moving still image.
    // The mobile branch skips the finer noise sample for lower shader cost.
    float n = noise2(vec2(x * 6.0 - t * 3.3, y * 3.1 + t * 0.65));
    float n2 = n;
    if (detail_level > 0.5) {
        n2 = noise2(vec2(x * 12.0 - t * 5.1, y * 6.0 - t * 0.9));
    }
    float wobble = sin(x * 10.0 - t * 4.2) * 0.065 + (n - 0.5) * 0.13;
    float spread = 0.12 + clamp(x, 0.0, 1.0) * 0.39;
    float tongue = (n - 0.5) * 0.12 + (n2 - 0.5) * 0.05;
    float width = max(0.05, spread + tongue);
    float distance_from_axis = abs(y - wobble);
    float body = 1.0 - smoothstep(width * 0.55, width, distance_from_axis);
    float edge = 1.0 - smoothstep(width, width + 0.22, distance_from_axis);
    float start = smoothstep(-0.05, 0.04, x);
    float front = 1.0 - smoothstep(max(0.0, reach - 0.10), reach + 0.025, x);
    float travel = start * front * stream;
    float filaments = pow(max(0.0, sin(x * 25.0 - y * 12.0 - t * 10.0 + n * 5.0)), 5.0);
    float internal = (0.25 + n * 0.45 + n2 * 0.30) * body * travel;
    vec3 violet = vec3(0.24, 0.025, 0.50);
    vec3 magenta = vec3(0.64, 0.10, 0.77);
    vec3 core_color = vec3(0.92, 0.68, 1.0);
    vec3 light = violet * edge * travel * 0.36;
    light += magenta * internal * 0.55;
    light += core_color * body * travel * (filaments * 0.19 + 0.07);

    // The charge sits on the real animated mouth; contact appears only when
    // the native timeline reaches the existing single gameplay impact.
    vec2 mouth = vec2((p.x - source_u) * aspect_ratio, p.y - 0.5);
    vec2 target = vec2((p.x - target_u) * aspect_ratio, p.y - 0.5);
    float mouth_r = length(mouth);
    float target_r = length(target);
    float mouth_core = exp(-mouth_r * 14.0) * charge;
    float mouth_halo = exp(-mouth_r * 6.0) * charge;
    float hit_core = exp(-target_r * 19.0) * contact;
    float hit_halo = exp(-target_r * 5.0) * contact;
    light += magenta * (mouth_halo * 0.35 + hit_halo * 0.38);
    light += core_color * (mouth_core * 0.38 + hit_core * 0.50);

    // Sparse motes follow the existing stream envelope. No per-pixel loop.
    vec2 field = vec2(x * 17.0 - t * 2.7, y * 10.0 + t * 0.7);
    vec2 cell = floor(field);
    vec2 local = fract(field) - 0.5;
    vec2 jitter = vec2(hash21(cell + 1.1), hash21(cell + 8.7)) - 0.5;
    float spark = exp(-length(local - jitter * 0.55) * 24.0);
    spark *= step(0.84, hash21(cell + 21.2)) * start * front * embers * 0.28;
    light += vec3(0.78, 0.38, 1.0) * spark;

    // Local translucent dark vapor gives contrast without darkening the HUD.
    float shadow = edge * travel * (0.08 + n * 0.11) + hit_halo * 0.10;
    float bounded = smoothstep(0.0, 0.06, p.x) * (1.0 - smoothstep(0.94, 1.0, p.x));
    bounded *= smoothstep(0.0, 0.10, p.y) * (1.0 - smoothstep(0.90, 1.0, p.y));
    COLOR = vec4(clamp(light * bounded, 0.0, 1.0), clamp(shadow * bounded, 0.0, 0.22));
}
