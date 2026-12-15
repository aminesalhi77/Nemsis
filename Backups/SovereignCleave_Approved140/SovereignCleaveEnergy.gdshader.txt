shader_type canvas_item;
// Premultiplied compositing combines the contrast pocket and energy in ONE
// bounded pass; no screen copy, engine-wide glow or RTX features are needed.
render_mode unshaded, blend_premul_alpha;

uniform float attack_age = -1.0;
uniform float facing = 1.0;
uniform float detail_level = 1.0;
uniform float sweep_progress = 0.0;
uniform float sweep_opacity = 0.0;
uniform float impact = 0.0;
uniform float fracture = 0.0;
uniform float shards = 0.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
               mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), f.x), f.y);
}
float soft_band(float x, float width) {
    return 1.0 - smoothstep(width * 0.35, width, abs(x));
}
void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    p.x *= facing;
    float r = length(p);
    float bounds = 1.0 - smoothstep(0.84, 0.99, r);
    vec3 glow = vec3(0.0);
    float shadow = 0.0;
    // Uniform branch keeps the more costly interior calculations away from
    // the transparent corners; the single quad has a fixed local footprint.
    if (r < 0.99) {
        float a = atan(p.y, p.x + 0.000001);
        float head = -2.48 + 2.90 * sweep_progress;
        float tail = max(-2.48, head - 2.10);
        float arc_span = max(head - tail, 0.001);
        float progress = clamp((a - tail) / arc_span, 0.0, 1.0);
        float arc = smoothstep(tail, tail + 0.16, a) * (1.0 - smoothstep(head - 0.07, head + 0.025, a));
        float taper = pow(max(sin(progress * 3.14159), 0.0), 0.65);
        float drift = attack_age * 1.7;
        float n = noise2(vec2(a * 2.8 + drift, r * 8.0 - drift));
        float n2 = n;
        if (detail_level > 0.5) {
            n2 = noise2(vec2(a * 5.0 - drift, r * 14.0 + drift));
        }
        // Curved energy volume: asymmetrical, refractive layers move through
        // one another instead of a flat filled polygon or static slash image.
        float bend = (n - 0.5) * 0.048 + (n2 - 0.5) * 0.020;
        float depth = r - (0.51 + bend + 0.028 * sin(a * 2.3 + drift));
        float shell = exp(-abs(depth) * 8.0) * arc * taper * sweep_opacity;
        float body = exp(-abs(depth + 0.016) * 23.0) * arc * taper * sweep_opacity;
        float edge = exp(-abs(depth - 0.034) * 83.0) * arc * taper * sweep_opacity;
        float inner = exp(-abs(depth + 0.038) * 55.0) * arc * taper * sweep_opacity;
        float filaments = pow(max(0.0, sin(a * 26.0 - r * 32.0 + drift * 7.0 + n * 3.0)), 5.0);
        filaments *= body * (0.30 + 0.70 * n2);
        float tip = exp(-abs(a - head + 0.055) * 15.0) * exp(-abs(depth) * 20.0) * sweep_opacity;
        vec3 deep = vec3(0.24, 0.045, 0.62);
        vec3 cold = vec3(0.12, 0.55, 0.90);
        vec3 pearl = vec3(0.78, 0.92, 1.0);
        glow += deep * shell * 0.35 + cold * body * 0.58;
        glow += pearl * (edge * 0.56 + inner * 0.19 + filaments * 0.24 + tip * 0.42);
        // Short impact core, expanding refraction and sparse animated glints.
        float core = exp(-r * 16.0) * impact;
        float halo = exp(-r * 5.0) * (impact * 0.60 + fracture * 0.16);
        float ring_r = 0.10 + clamp(attack_age, 0.0, 0.65) * 0.44;
        float ring = soft_band(r - ring_r, 0.020 + 0.014 * n) * fracture * 0.23;
        float cracks = pow(max(0.0, cos(a * 7.0 + n * 1.7)), 22.0);
        cracks *= exp(-r * 4.7) * fracture * 0.20;
        // Cell-locked spark motes move radially; no particle texture or
        // repeated per-fragment particle loop is needed.
        vec2 field = p * 12.0 / (1.0 + max(attack_age, 0.0) * 0.75);
        vec2 cell = floor(field);
        vec2 local = fract(field) - 0.5;
        vec2 jitter = vec2(hash21(cell + 4.1), hash21(cell + 17.7)) - 0.5;
        float spark = exp(-length(local - jitter * 0.6) * 26.0);
        spark *= step(0.78, hash21(cell + 38.2)) * shards * smoothstep(0.04, 0.20, r) * 0.30;
        glow += cold * (halo + ring + cracks + spark);
        glow += pearl * core * 0.78;
        // Local background contrast is deliberately limited so combat remains
        // legible. Premultiplied blending makes the darkening and glow one pass.
        shadow = (1.0 - smoothstep(0.35, 0.88, r)) * fracture * 0.18;
    }
    glow *= bounds;
    shadow *= bounds;
    COLOR = vec4(clamp(glow, 0.0, 1.0), clamp(shadow, 0.0, 0.25));
}
