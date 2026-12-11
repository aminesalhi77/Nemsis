shader_type canvas_item;
// One continuous image is gently warped by the articulated control rig.
// Sampling a single source texture avoids gaps at every former cutout seam.
uniform float reactor_clock = 0.0;
uniform float power_charge : hint_range(0.0, 1.0) = 0.0;
uniform float shutdown : hint_range(0.0, 1.0) = 0.0;
uniform float torso_angle = 0.0;
uniform float head_angle = 0.0;
uniform float pack_angle = 0.0;
uniform float left_arm_angle = 0.0;
uniform float right_arm_angle = 0.0;
uniform float left_claw_angle = 0.0;
uniform float right_claw_angle = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

float region(vec2 uv, vec2 center, vec2 radius) {
    vec2 p = (uv - center) / radius;
    // Bounded smooth weighting; overlapping regions blend continuously.
    return exp(-dot(p, p) * 2.0);
}

void fragment() {
    vec2 uv = UV;
    float head = region(uv, vec2(0.71, 0.25), vec2(0.28, 0.24));
    float torso = region(uv, vec2(0.49, 0.48), vec2(0.34, 0.34));
    float pack = region(uv, vec2(0.26, 0.19), vec2(0.25, 0.22));
    float left_arm = region(uv, vec2(0.16, 0.55), vec2(0.20, 0.32));
    float right_arm = region(uv, vec2(0.78, 0.55), vec2(0.22, 0.31));
    float left_claw = region(uv, vec2(0.13, 0.73), vec2(0.17, 0.18));
    float right_claw = region(uv, vec2(0.82, 0.69), vec2(0.16, 0.18));
    // Small, controlled inverse-UV shifts prevent foldovers and preserve
    // connected anatomy.  The full skeleton still controls the performance.
    vec2 displacement = vec2(0.0);
    displacement += torso * vec2(torso_angle * 0.032, -abs(torso_angle) * 0.010);
    displacement += head * vec2(head_angle * 0.055, head_angle * 0.018);
    displacement += pack * vec2(pack_angle * 0.045, -pack_angle * 0.018);
    displacement += left_arm * vec2(left_arm_angle * 0.075, -left_arm_angle * 0.022);
    displacement += right_arm * vec2(right_arm_angle * 0.075, right_arm_angle * 0.022);
    displacement += left_claw * vec2(left_claw_angle * 0.035, left_claw_angle * 0.012);
    displacement += right_claw * vec2(right_claw_angle * 0.035, -right_claw_angle * 0.012);
    vec2 source = uv - displacement;
    vec4 pixel = vec4(0.0);
    if (source.x >= 0.0 && source.x <= 1.0 && source.y >= 0.0 && source.y <= 1.0) {
        pixel = texture(TEXTURE, source);
    }
    float green = smoothstep(0.04, 0.30, pixel.g - pixel.r) * smoothstep(0.04, 0.30, pixel.g - pixel.b);
    float cycle = 0.78 + 0.22 * sin(reactor_clock * 1.04719755 - 0.6);
    pixel.rgb *= mix(1.0, mix(cycle + power_charge * 0.35, 0.30, shutdown), green);
    COLOR = pixel * vertex_tint;
}
