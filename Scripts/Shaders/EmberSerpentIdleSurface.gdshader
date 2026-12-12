shader_type canvas_item;
// Continuous idle texture: bounded inverse UV deformation, not skeletal joints.
uniform float mid_wave = 0.0;
uniform float tail_wave = 0.0;
uniform float head_wave = 0.0;
varying vec4 vertex_tint;
void vertex() { vertex_tint = COLOR; }
void fragment() {
    vec2 uv = UV;
    float mid = exp(-pow((uv.x - 0.48) / 0.28, 2.0));
    float tail = exp(-pow((uv.x - 0.14) / 0.19, 2.0));
    float head = exp(-pow((uv.x - 0.83) / 0.20, 2.0));
    vec2 displacement = vec2(mid * mid_wave * 0.10 + tail * tail_wave * 0.09 + head * head_wave * 0.08,
                             mid * mid_wave * 0.10 + tail * tail_wave * 0.08 - head * head_wave * 0.08);
    vec2 source = uv - displacement;
    vec4 pixel = vec4(0.0);
    if (source.x >= 0.0 && source.x <= 1.0 && source.y >= 0.0 && source.y <= 1.0) {
        pixel = texture(TEXTURE, source);
    }
    COLOR = pixel * vertex_tint;
}
