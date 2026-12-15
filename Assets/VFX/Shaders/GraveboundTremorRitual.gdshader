shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Two local instances: a gathering rune and a contact eruption. They are
// presentation-only and are driven by the attack's absolute sampled clock.
uniform float elapsed = 0.0;
uniform float mode = 0.0;
uniform float intensity = 0.0;
uniform float aftermath = 0.0;
uniform float detail_level = 1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 41.73);
    return fract(p.x * p.y);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float soft_ring(float radius, float center, float width) {
    return exp(-abs(radius - center) * width);
}

void fragment() {
    vec2 p = (UV - 0.5) * 2.0;
    float time = elapsed;
    float n = noise2(p * 5.0 + vec2(time * 0.38, -time * 0.7));
    float fine = n;
    if (detail_level > 0.5) {
        fine = noise2(p * 12.0 + vec2(-time * 0.8, time * 0.46));
    }
    vec3 deep = vec3(0.09, 0.25, 0.14);
    vec3 green = vec3(0.28, 0.64, 0.35);
    vec3 pale = vec3(0.70, 0.96, 0.62);
    vec3 radiance = vec3(0.0);
    float shadow = 0.0;

    if (mode < 0.5) {
        // Elliptical broken rune: rotating marks and a living inner glow.
        vec2 ground = vec2(p.x, p.y * 2.7);
        float radius = length(ground);
        float angle = atan(ground.y, ground.x);
        float broken = smoothstep(0.12, 0.22, fract(angle * 1.43 + 0.04 * time));
        float outer = soft_ring(radius, 0.53, 55.0) * broken;
        float inner = soft_ring(radius, 0.31 + 0.015 * sin(time * 3.0), 65.0);
        float sigils = pow(max(0.0, cos(angle * 6.0 - time * 0.8 + n)), 12.0);
        sigils *= exp(-abs(radius - 0.42) * 14.0);
        float pulse = 0.82 + 0.18 * sin(time * 6.0 + n * 2.0);
        radiance += green * (outer * 0.45 + inner * 0.25) * intensity;
        radiance += pale * sigils * intensity * 0.17;
        radiance += deep * exp(-radius * 3.0) * intensity * pulse * 0.25;
    } else {
        // Contact spreads over the floor while a short irregular ghost plume
        // curls upward. Contact intensity is exactly zero before frame 30.
        vec2 ground = vec2(p.x, p.y * 2.5);
        float radius = length(ground);
        float expansion = 0.10 + (1.0 - intensity) * 0.52;
        float ring = soft_ring(radius, expansion, 36.0) * intensity;
        float broken_ring = ring * (0.60 + 0.40 * smoothstep(0.28, 0.73, fine));
        float column_x = p.x + (n - 0.5) * 0.14;
        float column = exp(-abs(column_x) * 7.0);
        float above = 1.0 - smoothstep(-0.40, 0.26, p.y);
        float curl = smoothstep(0.32, 0.75, n * 0.64 + fine * 0.36);
        float plume = column * above * curl * intensity;
        float core = exp(-length(p) * 10.0) * intensity;
        radiance += green * broken_ring * 0.52;
        radiance += green * plume * 0.30;
        radiance += pale * core * 0.42;
        shadow += plume * 0.07;
        // Fine lingering fog never creates an additional hit or target cue.
        float drift = noise2(p * 7.0 + vec2(time * 0.25, time * 0.9));
        float lingering = exp(-abs(p.y) * 5.0) * exp(-abs(p.x) * 2.4);
        lingering *= smoothstep(0.35, 0.76, drift) * aftermath;
        radiance += deep * lingering * 0.16;
        shadow += lingering * 0.07;
    }

    // Radial cutoff avoids translucent square corners around either instance.
    float boundary = 1.0 - smoothstep(0.78, 0.97, length(p));
    COLOR = vec4(clamp(radiance * boundary, 0.0, 1.0), clamp(shadow * boundary, 0.0, 0.18));
}
