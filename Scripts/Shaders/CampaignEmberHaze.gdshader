shader_type canvas_item;
render_mode unshaded, blend_mix;

// Presentation only: deliberately low opacity, with a quiet center for labels.
uniform vec4 glow_color : source_color = vec4(1.0, 0.28, 0.045, 1.0);
uniform float strength : hint_range(0.0, 0.3) = 0.12;
uniform float motion_speed : hint_range(0.0, 2.0) = 0.35;

void fragment() {
    float t = TIME * motion_speed;
    float left = 1.0 - smoothstep(0.02, 0.38, UV.x);
    float right = smoothstep(0.62, 0.98, UV.x);
    float lower = smoothstep(0.25, 1.0, UV.y);
    float shimmer = 0.72 + 0.18 * sin(t * 1.3 + UV.y * 8.0) + 0.10 * sin(t * 2.1 + UV.x * 12.0);
    float alpha = clamp((left + right) * lower * shimmer * strength, 0.0, 0.3);
    COLOR = vec4(glow_color.rgb, alpha * glow_color.a);
}
