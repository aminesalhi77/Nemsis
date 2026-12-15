shader_type canvas_item;
render_mode unshaded;
// Skeleton King Sovereign Drive: a spiral gather at the staff, a shimmering
// gold-violet lance that follows the eased reach, a contact shock with radial
// rays, and an ember haze on the return. Everything is procedural; the native
// sampler supplies the timing, so no static picture is moved or faded.
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float gather = 0.0;
uniform float drive = 0.0;
uniform float contact = 0.0;
uniform float retract = 0.0;
uniform float ember = 0.0;
uniform float fade = 0.0;
uniform float flash = 0.0;
uniform float reach = 0.0;
uniform float release = 1.0;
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

float fbm2(vec2 p) {
    return 0.6 * noise2(p) + 0.4 * noise2(p * 2.03 + vec2(7.1, 3.7));
}

void fragment() {
    vec3 gold = vec3(1.0, 0.84, 0.56);
    vec3 violet = vec3(0.62, 0.30, 0.90);
    float span = max(target_u - source_u, 0.001);
    float x = (UV.x - source_u) / span;
    float y = (UV.y - 0.5) * 2.0;

    // Gather: a spiral of light around the staff tip that tightens as it charges.
    vec2 g = vec2((UV.x - source_u) * aspect_ratio, UV.y - 0.5) * 2.0;
    float gr = length(g);
    float ang = atan(g.y, g.x);
    float spiral = 0.5 + 0.5 * sin(3.0 * ang + 9.0 * gr - elapsed * 9.0);
    float gather_glow = (1.0 - smoothstep(0.0, 0.4, gr)) * gather * (1.0 - drive) * (1.0 - fade);
    gather_glow *= 0.6 + 0.4 * spiral;

    // Lance: follows the eased reach so the head matches the native lance points.
    // The head stays on the target through the return; the lance only lets go at release.
    float head = reach;
    float inside = step(0.0, x) * (1.0 - smoothstep(head - 0.02, head + 0.01, x));
    float n = detail_level > 0.5 ? fbm2(vec2(x * 7.0 - elapsed * 3.0, y * 4.0 + elapsed)) : 0.5;
    float streak = 0.5 + 0.5 * sin(x * 40.0 - elapsed * 18.0);
    float lane = exp(-y * y * 16.0) * inside * (0.35 + 0.65 * n) * drive * release * (1.0 - fade);
    float core = exp(-y * y * 60.0) * inside * drive * release * (1.0 - fade);
    float shimmer = lane * streak * detail_level * 0.35;
    // A bright sheen rides the lance toward the head, so the body looks energised.
    float sheen_x = fract(elapsed * 0.9) * max(head, 0.001);
    float sheen = exp(-pow((x - sheen_x) * 18.0, 2.0)) * inside * drive * release * (1.0 - fade) * detail_level * 0.6;

    // Contact: a shock ring, a bloom and radial rays at the target.
    vec2 c = vec2((UV.x - target_u) * aspect_ratio, UV.y - 0.5) * 2.0;
    float cr = length(c);
    float ca = atan(c.y, c.x);
    float ring_r = 0.12 + 0.5 * (1.0 - flash);
    float shock = (1.0 - smoothstep(0.0, 0.06, abs(cr - ring_r))) * contact;
    float bloom = (1.0 - smoothstep(0.0, 0.3, cr)) * flash;
    float rays = pow(abs(sin(ca * 6.0 + 1.0)), 10.0) * (1.0 - smoothstep(0.0, 0.55, cr)) * flash * detail_level;

    // Ember haze: a faint violet glow along the return path, strongest mid-way.
    float haze_x = exp(-pow((x - 0.5) * 2.0, 2.0));
    float haze = ember * haze_x * exp(-y * y * 5.0) * (1.0 - 0.5 * fade) * 0.35;

    // Chromatic fringe on the contact shock: warm inside, cool outside.
    float fringe = shock * detail_level;
    vec3 col = gold * (core * 1.2 + bloom * 0.9 + shimmer * 0.5 + sheen * 0.6)
        + vec3(fringe * 0.25, 0.0, fringe * 0.15)
        + violet * (lane * 0.8 + shock * 0.6 + gather_glow * 0.7 + rays * 0.5 + haze * 0.6)
        + gold * (gather_glow * 0.3 + rays * 0.4);
    float alpha = clamp(lane * 0.7 + core + shock * 0.8 + bloom * 0.9 + gather_glow * 0.6
        + rays * 0.7 + haze + shimmer * 0.3 + sheen * 0.4, 0.0, 1.0);
    COLOR = vec4(clamp(col, 0.0, 1.0), alpha);
}
