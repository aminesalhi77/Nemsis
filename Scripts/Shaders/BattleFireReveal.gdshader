shader_type canvas_item;
render_mode unshaded, blend_mix;

// Presentation only. Progress 0: clear; 0.5: covered; 1: clear.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 origin = vec2(0.92, 0.9);
uniform float aspect_ratio = 1.7778;
uniform float reach = 2.5;
uniform sampler2D flame_texture : source_color, filter_linear;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
    float t = TIME;
    vec2 metric = (UV - origin) * vec2(aspect_ratio, 1.0);
    float d = length(metric);
    // Uneven, upward-streaming tongues, with a second scale for broken edges.
    float broad = noise21(vec2(UV.x * 13.0 + t * 0.7, UV.y * 9.0 + t * 1.8));
    float fine = noise21(vec2(UV.x * 31.0 - t * 0.9, UV.y * 22.0 + t * 2.8));
    float warp = (broad - 0.5) * 0.24 + (fine - 0.5) * 0.075;
    float advance = clamp(progress * 2.0, 0.0, 1.0);
    float withdraw = clamp(progress * 2.0 - 1.0, 0.0, 1.0);
    float incoming = mix(-0.50, reach, advance);
    float outgoing = mix(-0.50, reach, withdraw);
    float front_in = incoming - d + warp;
    float front_out = d - outgoing + warp;
    float cover = smoothstep(-0.10, 0.10, front_in) * smoothstep(-0.10, 0.10, front_out);
    float burn_edge = max(1.0 - smoothstep(0.0, 0.20, abs(front_in)),
                          1.0 - smoothstep(0.0, 0.20, abs(front_out)));
    float hot = burn_edge * (0.55 + 0.45 * fine);
    vec3 smoke = mix(vec3(0.018, 0.007, 0.012), vec3(0.19, 0.025, 0.008), broad * 0.75);
    vec3 ember = mix(vec3(0.82, 0.07, 0.008), vec3(1.0, 0.47, 0.045), fine);
    vec3 color = mix(smoke, ember, clamp(hot * 0.58, 0.0, 1.0));
    // Layer original high-detail fire over the irregular front. Sampling is
    // smooth and additive over dark smoke, not enlarged pixel triangles.
    vec2 fire_uv = vec2(fract(UV.x * 3.5 + broad * 0.18), fract(UV.y * 1.4 + t * 0.19));
    vec2 fire_uv2 = vec2(fract(UV.x * 4.3 + 0.31 - fine * 0.08), fract(UV.y * 1.7 + t * 0.27 + 0.38));
    vec3 plume = max(texture(flame_texture, fire_uv).rgb, texture(flame_texture, fire_uv2).rgb * 0.72);
    float front_glow = max(1.0 - smoothstep(0.0, 0.36, abs(front_in)), 1.0 - smoothstep(0.0, 0.36, abs(front_out)));
    color += plume * front_glow * 1.35;
    color += vec3(0.35, 0.16, 0.025) * pow(hot, 3.0);
    COLOR = vec4(color, cover);
}
