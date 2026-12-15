shader_type canvas_item;
render_mode unshaded;
// Skeleton King Sovereign Drive: gather at the staff, a deforming gold-violet
// lance that travels to a short contact flash, and a retracting afterglow.
// Everything is procedural; no static picture is moved or faded.
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float gather = 0.0;
uniform float drive = 0.0;
uniform float contact = 0.0;
uniform float flash = 0.0;
uniform float retract = 0.0;
uniform float fade = 0.0;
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
               mix(hash21(id + vec2(0.0, 1.0)), hash21(id + vec2(1.0)), f.x), f.y);
}

void fragment() {
    vec3 gold = vec3(1.0, 0.84, 0.56);
    vec3 violet = vec3(0.62, 0.30, 0.90);
    float span = max(target_u - source_u, 0.001);
    float x = (UV.x - source_u) / span;
    float y = (UV.y - 0.5) * 2.0;
    // Gather glow around the staff tip.
    vec2 g = vec2((UV.x - source_u) * aspect_ratio, UV.y - 0.5) * 2.0;
    float gather_glow = (1.0 - smoothstep(0.0, 0.35, length(g))) * gather * (1.0 - 0.5 * retract) * (1.0 - fade);
    // Lance lane up to the advancing, retracting head.
    float head = drive * (1.0 - 0.92 * retract);
    float inside = step(0.0, x) * (1.0 - smoothstep(head - 0.02, head + 0.01, x));
    float n = detail_level > 0.5 ? noise2(vec2(x * 7.0 - elapsed * 3.0, y * 4.0 + elapsed)) : 0.5;
    float lane = exp(-y * y * 16.0) * inside * (0.35 + 0.65 * n) * drive * (1.0 - fade);
    float core = exp(-y * y * 60.0) * inside * drive * (1.0 - fade);
    // Contact shock ring and short flash at the target.
    vec2 c = vec2((UV.x - target_u) * aspect_ratio, UV.y - 0.5) * 2.0;
    float cr = length(c);
    float ring_r = 0.12 + 0.5 * (1.0 - flash);
    float shock = (1.0 - smoothstep(0.0, 0.06, abs(cr - ring_r))) * contact;
    float bloom = (1.0 - smoothstep(0.0, 0.3, cr)) * flash;
    vec3 col = gold * (core * 1.2 + bloom * 0.9) + violet * (lane * 0.8 + shock * 0.6 + gather_glow * 0.7) + gold * gather_glow * 0.3;
    float alpha = clamp(lane * 0.7 + core + shock * 0.8 + bloom * 0.9 + gather_glow * 0.6, 0.0, 1.0);
    COLOR = vec4(clamp(col, 0.0, 1.0), alpha);
}
