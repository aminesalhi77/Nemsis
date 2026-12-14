shader_type canvas_item;
render_mode unshaded, blend_mix;

// Original procedural fire: UV-local shape, rising turbulent noise and hot core.
// Vertex red is a per-plume seed; alpha is the native/fallback envelope.
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float n = 0.0;
    n += 0.5714 * noise2(p);
    n += 0.2857 * noise2(p * 2.03 + vec2(17.1, 9.2));
    n += 0.1429 * noise2(p * 4.11 + vec2(3.7, 21.8));
    return n;
}

void fragment() {
    float seed = COLOR.r * 23.0;
    float rise = 1.0 - UV.y;
    float t = TIME;
    vec2 flow = vec2(UV.x * 3.0 + seed, UV.y * 3.5 + t * 1.4);
    float warp = fbm(flow * 0.7 + vec2(8.0, 0.0)) - 0.5;
    float turbulence = fbm(flow + vec2(warp * 1.4, 0.0));
    float sway = (warp * 0.38 + sin(t * 2.0 + seed) * 0.06) * rise;
    float width = mix(0.48, 0.04, pow(rise, 0.7));
    float silhouette = 1.0 - smoothstep(width * 0.50, width, abs(UV.x - 0.5 - sway));
    float body = silhouette * (1.0 - smoothstep(0.45, 1.0, rise));
    float tongues = smoothstep(0.34 + rise * 0.26, 0.64 + rise * 0.26, turbulence + body * 0.25);
    float base_fade = smoothstep(0.0, 0.10, UV.y) * smoothstep(0.0, 0.06, 1.0 - UV.y);
    float alpha = clamp(silhouette * tongues * base_fade * COLOR.a * 1.4, 0.0, 1.0);
    float heat = clamp((1.0 - rise) * 0.65 + turbulence * 0.52 + body * 0.30, 0.0, 1.0);
    vec3 color = mix(vec3(0.48, 0.015, 0.002), vec3(1.0, 0.18, 0.008), smoothstep(0.22, 0.58, heat));
    color = mix(color, vec3(1.0, 0.70, 0.08), smoothstep(0.55, 0.87, heat));
    color = mix(color, vec3(1.0, 0.96, 0.63), smoothstep(0.84, 1.0, heat) * 0.8);
    COLOR = vec4(color, alpha);
}
