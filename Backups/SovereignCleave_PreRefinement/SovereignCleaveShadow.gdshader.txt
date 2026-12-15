shader_type canvas_item;
render_mode unshaded, blend_mix;

// A local, translucent contrast pocket, not a full-screen dark overlay.
uniform float attack_age = -1.0;
void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    float r = length(p * vec2(0.90, 1.0));
    float onset = smoothstep(-0.18, 0.02, attack_age);
    float fade = 1.0 - smoothstep(0.26, 0.74, attack_age);
    float shape = 1.0 - smoothstep(0.48, 0.98, r);
    COLOR = vec4(0.018, 0.006, 0.065, shape * onset * fade * 0.30);
}
