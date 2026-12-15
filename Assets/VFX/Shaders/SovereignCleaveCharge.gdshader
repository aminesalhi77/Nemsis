shader_type canvas_item;
render_mode unshaded, blend_add;
// A small local shader quad follows the real sword tip during anticipation.
uniform float attack_age = -1.0;
uniform float charge = 0.0;
void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    float r = length(p);
    float angle = atan(p.y, p.x + 0.000001);
    float rim = exp(-abs(r - (0.38 - charge * 0.09)) * 35.0) * charge;
    float spokes = pow(max(cos(angle * 6.0 - attack_age * 3.0), 0.0), 12.0);
    float rays = spokes * exp(-r * 3.5) * charge;
    float core = exp(-r * 10.0) * charge;
    float fade = 1.0 - smoothstep(0.80, 0.99, r);
    vec3 light = (vec3(0.24, 0.38, 0.95) * rim * 0.42 +
                  vec3(0.40, 0.75, 1.0) * rays * 0.38 +
                  vec3(0.86, 0.95, 1.0) * core * 0.65) * fade;
    COLOR = vec4(clamp(light, 0.0, 1.0), 1.0);
}
