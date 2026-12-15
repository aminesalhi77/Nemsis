shader_type canvas_item;
// One local premultiplied pass. No screen copy, global bloom or RTX required.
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
// Smooth, repeatable small irregular oscillation; not a camera or body shake.
float tremor(float t) {
    float k = floor(t);
    float f = fract(t);
    f = f * f * (3.0 - 2.0 * f);
    return mix(hash21(vec2(k, 4.3)), hash21(vec2(k + 1.0, 4.3)), f) * 2.0 - 1.0;
}
void fragment() {
    vec2 p = UV;
    float segment = max(target_u - source_u, 0.001);
    float x = (p.x - source_u) / segment;
    float y = (p.y - 0.5) * 2.0;
    float t = elapsed;
    // Motion is derived from the authored clock. The mouth remains anchored:
    // the visual tremor fades in away from the source, never moving the actor.
    float along = clamp(x, 0.0, 1.0);
    float source_fade = smoothstep(0.0, 0.16, x);
    float visual_shake = tremor(t * 16.0) * 0.032 * stream * source_fade;

    // Two advected scales of noise deform both the edge and interior, creating
    // moving curls, detached tongues and backflow rather than a fixed beam.
    // Mobile omits a third fine scale; all loops and rectangles remain bounded.
    vec2 flow = vec2(x * 5.4 - t * 2.8, y * 2.9 + t * 0.38);
    float n = noise2(flow);
    float rolling = noise2(vec2(x * 10.5 - t * 4.4 + n * 1.2, y * 5.2 - t * 0.9));
    float detail = rolling;
    float micro = rolling;
    if (detail_level > 0.5) {
        detail = noise2(vec2(x * 19.0 - t * 7.5, y * 9.0 + t * 1.4));
        // A finer independently advected scale adds interior detail at 2K;
        // it is blended, not painted on as a static texture.
        micro = noise2(vec2(x * 32.0 - t * 9.3 + rolling * 1.4,
                            y * 15.0 + t * 1.8 + n));
    }
    float curl = sin(x * 8.0 - t * 3.4 + n * 2.6) * 0.08;
    curl += (n - 0.5) * 0.22 + (rolling - 0.5) * 0.08 + visual_shake;
    float shifted_y = y - curl;
    float width = 0.10 + along * 0.44;
    float folded = (n - 0.5) * 0.25 + (rolling - 0.5) * 0.14;
    float serration = (0.5 - abs(fract(x * 8.0 - t * 2.5 + rolling * 0.6) - 0.5)) * 0.16;
    width = max(0.045, width + folded + serration * source_fade);
    float outer_distance = abs(shifted_y);
    float outer = 1.0 - smoothstep(width * 0.78, width + 0.18, outer_distance);
    float body = 1.0 - smoothstep(width * 0.32, width * 0.87, outer_distance);
    float hot_core = 1.0 - smoothstep(width * 0.10, width * 0.48, outer_distance);
    float start = smoothstep(-0.035, 0.07, x);
    float front = 1.0 - smoothstep(max(0.0, reach - 0.11), reach + 0.04, x);
    float active = start * front * stream;

    // The luminous core splits and recombines inside the flame; a broad darker
    // turbulent envelope and softer edge make the silhouette read as fire.
    float pockets = smoothstep(0.20, 0.76, n * 0.55 + rolling * 0.45);
    float wisps = smoothstep(0.42, 0.78, rolling * 0.68 + detail * 0.32);
    float flicker = 0.88 + 0.12 * sin(t * 9.0 + n * 4.0 + along * 8.0);
    float core_motion = 0.35 + 0.65 * smoothstep(0.32, 0.75, detail * 0.6 + pockets * 0.4);
    vec3 deep = vec3(0.18, 0.018, 0.34);
    vec3 violet = vec3(0.36, 0.04, 0.62);
    vec3 magenta = vec3(0.70, 0.12, 0.80);
    vec3 hot = vec3(1.0, 0.74, 1.0);
    vec3 light = deep * outer * active * (0.45 + n * 0.25);
    light += violet * body * active * (0.36 + pockets * 0.28);
    light += magenta * body * active * wisps * 0.36;
    light += hot * hot_core * active * core_motion * flicker * 0.22;
    // Fine, curved moving threads inside the flame give depth without changing
    // the approved broad silhouette, flow, shake or overall attack footprint.
    float thread_phase = x * 29.0 - shifted_y * 19.0 - t * 8.2 + n * 4.0 + rolling * 2.0;
    float threads = pow(max(0.0, sin(thread_phase)), 12.0);
    float thread_mask = smoothstep(0.38, 0.68, micro * 0.6 + detail * 0.4);
    light += vec3(0.78, 0.42, 1.0) * threads * thread_mask * body * active * 0.14;
    float inner_variation = smoothstep(0.34, 0.72, micro * 0.55 + rolling * 0.45);
    light += vec3(0.32, 0.10, 0.46) * inner_variation * body * active * 0.12;

    // Source charge and contact bloom stay in the existing timing/anchor.
    vec2 mouth = vec2((p.x - source_u) * aspect_ratio, p.y - 0.5);
    vec2 target = vec2((p.x - target_u) * aspect_ratio, p.y - 0.5);
    float mouth_r = length(mouth);
    float target_r = length(target);
    float mouth_core = exp(-mouth_r * 14.0) * charge;
    float mouth_halo = exp(-mouth_r * 6.0) * charge;
    float impact_flicker = 0.85 + 0.15 * (0.5 + 0.5 * sin(t * 11.0 + n * 3.0));
    float hit_core = exp(-target_r * 19.0) * contact * impact_flicker;
    float hit_halo = exp(-target_r * 5.0) * contact;
    light += magenta * (mouth_halo * 0.35 + hit_halo * 0.38);
    light += hot * (mouth_core * 0.38 + hit_core * 0.50);

    // Advected sparse embers: one cell field and no per-fragment particle loop.
    vec2 field = vec2(x * 17.0 - t * 2.7, (shifted_y + n * 0.09) * 10.0 + t * 0.7);
    vec2 cell = floor(field);
    vec2 local = fract(field) - 0.5;
    vec2 jitter = vec2(hash21(cell + 1.1), hash21(cell + 8.7)) - 0.5;
    float spark = exp(-length(local - jitter * 0.55) * 24.0);
    spark *= step(0.84, hash21(cell + 21.2)) * start * front * embers * 0.28;
    light += vec3(0.78, 0.38, 1.0) * spark;
    // A faint elongated tail shares each moving ember's cell and lifetime.
    vec2 spark_offset = local - jitter * 0.55;
    float tail = exp(-length(vec2(spark_offset.x * 0.38 + 0.06, spark_offset.y * 1.8)) * 22.0);
    tail *= step(0.84, hash21(cell + 21.2)) * start * front * embers;
    light += vec3(0.46, 0.17, 0.78) * tail * 0.10;

    // A localized translucent smoke pocket, not a full-screen flash.
    float shadow = outer * active * (0.10 + n * 0.12) + hit_halo * 0.10;
    float bounded = smoothstep(0.0, 0.06, p.x) * (1.0 - smoothstep(0.94, 1.0, p.x));
    bounded *= smoothstep(0.0, 0.10, p.y) * (1.0 - smoothstep(0.90, 1.0, p.y));
    COLOR = vec4(clamp(light * bounded, 0.0, 1.0), clamp(shadow * bounded, 0.0, 0.22));
}
