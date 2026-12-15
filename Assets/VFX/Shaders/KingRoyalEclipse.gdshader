shader_type canvas_item;
render_mode unshaded;
// Skeleton King Royal Eclipse. Two bounded uses: the attack field (corona,
// contact bloom, stream haze) and the feet-anchored cracked seal (draw_seal).
// All motion is procedural; nothing here is a static picture.
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float charge = 0.0;
uniform float reach = 0.0;
uniform float body = 0.0;
uniform float contact = 0.0;
uniform float pulse = 0.0;
uniform float fade = 0.0;
uniform float detail_level = 1.0;
uniform bool draw_seal = false;
uniform float seal = 0.0;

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
               mix(hash21(id + vec2(0.0, 1.0)), hash21(id + vec2(1.0)), f.x), f.y);
}

// Soft ring around radius; width is in the same units as radius.
float ring(float r, float radius, float width) {
    return 1.0 - smoothstep(0.0, width, abs(r - radius));
}

void fragment() {
    vec3 violet = vec3(0.45, 0.18, 0.88);
    vec3 silver = vec3(0.88, 0.82, 1.0);
    vec3 abyss = vec3(0.03, 0.0, 0.07);
    if (draw_seal) {
        vec2 p = (UV - vec2(0.5)) * 2.0;
        p.x *= aspect_ratio;
        float r = length(p);
        float a = atan(p.y, p.x);
        float open_r = 0.18 + 0.62 * seal;
        float wobble = detail_level > 0.5 ? (noise2(vec2(a * 2.2, elapsed * 1.3)) - 0.5) * 0.06 : 0.0;
        float crack = step(0.42, noise2(vec2(a * 5.0, 3.0 + floor(seal * 3.0))));
        float edge = ring(r, open_r + wobble, 0.035) * (0.55 + 0.45 * crack);
        float inner = (1.0 - smoothstep(open_r - 0.25, open_r, r)) * 0.22 * seal;
        float alpha = clamp((edge * 0.9 + inner) * seal, 0.0, 1.0) * (1.0 - fade);
        COLOR = vec4(mix(violet, silver, edge), alpha);
        return;
    }
    float span = max(target_u - source_u, 0.001);
    float x = (UV.x - source_u) / span;
    float y = (UV.y - 0.5) * 2.0;
    vec2 q = vec2((UV.x - target_u) * aspect_ratio, UV.y - 0.5) * 2.0;
    float r = length(q);
    float angle = atan(q.y, q.x);
    float wobble = detail_level > 0.5 ? noise2(vec2(angle * 3.0 + elapsed * 2.0, elapsed * 0.7)) : 0.5;
    float corona_r = 0.30 + 0.12 * pulse + 0.10 * contact;
    float activity = clamp(contact + pulse * 0.5 + body * 0.4, 0.0, 1.0);
    float corona = ring(r, corona_r + (wobble - 0.5) * 0.06, 0.035) * (0.45 + 0.55 * wobble) * activity;
    float disc = (1.0 - smoothstep(0.22, 0.30, r)) * contact;
    float reached = 1.0 - smoothstep(reach - 0.02, reach + 0.01, x);
    float lane = exp(-y * y * 14.0) * step(0.0, x) * step(x, 1.0);
    float n = detail_level > 0.5 ? noise2(vec2(x * 6.0 - elapsed * 2.5, y * 3.0 + elapsed * 0.6)) : 0.5;
    float haze = lane * reached * body * (0.28 + 0.5 * n) * (detail_level > 0.5 ? 1.0 : 0.6);
    vec3 col = violet * (haze + corona * 0.8) + silver * corona * 0.6;
    float alpha = clamp(haze + corona * 0.85, 0.0, 1.0);
    col = mix(col, abyss, disc);
    alpha = max(alpha, disc * 0.55);
    alpha *= (1.0 - fade * 0.8);
    COLOR = vec4(col, alpha);
}
