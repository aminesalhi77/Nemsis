shader_type canvas_item;
render_mode unshaded, blend_add;

// One bounded quad. No screen texture, hardware ray tracing, or global bloom.
// The director supplies absolute contact-relative time; TIME is never used.
uniform float attack_age = -1.0;
uniform float facing = 1.0;
uniform float detail_level = 1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 cell = floor(p);
    vec2 v = fract(p);
    v = v * v * (3.0 - 2.0 * v);
    return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), v.x),
               mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), v.x), v.y);
}
float streak(vec2 p, vec2 direction, float length_scale, float width) {
    vec2 d = normalize(direction);
    float along = dot(p, d);
    float across = abs(dot(p, vec2(-d.y, d.x)));
    return exp(-abs(along) * length_scale) * exp(-across * width);
}
void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    p.x *= facing;
    float radius = length(p);
    float angle = atan(p.y, p.x + 0.000001);
    float sweep = smoothstep(-0.25, 0.12, attack_age);
    float sweep_life = smoothstep(-0.27, -0.19, attack_age) * (1.0 - smoothstep(0.15, 0.52, attack_age));
    float hit = step(0.0, attack_age) * (1.0 - smoothstep(0.0, 0.22, attack_age));
    float linger = smoothstep(-0.08, 0.04, attack_age) * (1.0 - smoothstep(0.35, 0.86, attack_age));

    // A time-varying distorted crescent, with a luminous leading tip and
    // feathered edges. Two bounded noise samples avoid an expensive screen pass.
    float flow_a = noise2(vec2(angle * 2.4 + attack_age * 3.2, radius * 8.0 - attack_age * 1.8));
    // On mobile the second noise sample is skipped; the main silhouette stays.
    float flow_b = flow_a;
    if (detail_level > 0.5) {
        flow_b = noise2(vec2(angle * 5.0 - attack_age * 2.4, radius * 14.0 + attack_age * 3.0));
    }
    float flow = (flow_a - 0.5) * 0.055 + (flow_b - 0.5) * 0.022;
    float head = -2.48 + 2.90 * sweep;
    float trail = max(-2.48, head - 1.95);
    float angular = smoothstep(trail, trail + 0.18, angle) * (1.0 - smoothstep(head - 0.10, head + 0.025, angle));
    float taper = pow(max(0.0, sin(clamp((angle-trail) / max(head-trail, 0.001), 0.0, 1.0) * 3.14159)), 0.55);
    float signed_edge = radius - (0.50 + flow);
    float broad = exp(-abs(signed_edge) * 13.0) * angular * taper * sweep_life;
    float body = exp(-abs(signed_edge) * 36.0) * angular * taper * sweep_life;
    float edge = exp(-abs(signed_edge - 0.030) * 105.0) * angular * taper * sweep_life;
    float filaments = pow(max(0.0, sin(angle * 35.0 - radius * 39.0 + attack_age * 22.0 + flow_a * 4.0)), 7.0);
    filaments *= broad * (0.35 + 0.65 * flow_b);

    // Brief contact plus a wider, slower halo; no flashing screen overlay.
    float halo = exp(-radius * 5.4) * (hit * 0.75 + linger * 0.18);
    float core = exp(-radius * 19.0) * hit;
    float ray_a = streak(p, vec2(0.76, -0.65), 4.0, 115.0) * hit;
    float ray_b = streak(p, vec2(0.56, 0.83), 5.5, 140.0) * hit;
    float ring_r = 0.13 + clamp(attack_age, 0.0, 0.65) * 0.46;
    float ring = exp(-abs(radius - ring_r) * 85.0) * linger * 0.25 * (0.5 + 0.5 * flow_a);
    float wisps = exp(-radius * 4.0) * linger * pow(flow_b, 3.0) * 0.35;

    vec3 light = vec3(0.20, 0.08, 0.75) * broad * 0.70;
    light += vec3(0.12, 0.63, 1.0) * body * 0.80;
    light += vec3(0.76, 0.92, 1.0) * (edge * 0.85 + filaments * 0.6);
    light += vec3(0.25, 0.55, 1.0) * (halo + ring + wisps);
    light += vec3(1.0, 0.97, 1.0) * (core + ray_a + ray_b);
    COLOR = vec4(clamp(light, 0.0, 1.0), 1.0);
}
