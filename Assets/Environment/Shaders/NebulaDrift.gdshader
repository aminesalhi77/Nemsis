shader_type canvas_item;

uniform sampler2D nebula : source_color, filter_linear;
uniform float drift_speed = 0.004;

void fragment() {
    // Triangle-wave mirroring avoids a hard seam as the authored art drifts.
    float x = 1.0 - abs(1.0 - mod(UV.x + TIME * drift_speed, 2.0));
    COLOR = texture(nebula, vec2(x, UV.y));
}
