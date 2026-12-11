shader_type canvas_item;
// The clock is driven by the rig, so pausing and scrubbing pause the fire too.
uniform float flame_clock = 0.0;
uniform float flame_strength : hint_range(0.0, 1.0) = 1.0;
uniform float cooling : hint_range(0.0, 1.0) = 0.0;
uniform float flare : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    // Only the painted orange/yellow pixels flicker; the dark body stays still.
    float heat = smoothstep(0.28, 0.7, original.r) * smoothstep(0.04, 0.2, original.r - original.b);
    float flicker = sin(flame_clock * 8.0 + UV.y * 34.0) * sin(flame_clock * 5.1 + UV.x * 29.0);
    float shift = 0.004 * flicker * flame_strength;
    vec3 displaced = texture(TEXTURE, clamp(UV + vec2(shift, shift * 0.7), vec2(0.0), vec2(1.0))).rgb;
    vec3 animated = mix(original.rgb, displaced, 0.25 * heat * flame_strength);
    animated *= mix(1.0, mix(0.65, 1.0, flame_strength), heat);
    animated *= 1.0 + heat * flame_strength * (0.08 * flicker + 0.04 * sin(flame_clock * 11.0));
    // Ash-grey, fissured volcanic rock replaces the living colours on defeat.
    // Coordinates use source pixels so each body piece keeps fine cracks.
    vec2 p = UV / TEXTURE_PIXEL_SIZE;
    float vein = abs(sin(p.x * 0.071 + sin(p.y * 0.045) * 2.0) * sin(p.y * 0.063 + sin(p.x * 0.037) * 1.8));
    float crack = 1.0 - smoothstep(0.025, 0.09, vein);
    float lightness = dot(original.rgb, vec3(0.299, 0.587, 0.114));
    vec3 stone = mix(vec3(0.12, 0.115, 0.11), vec3(0.48, 0.46, 0.43), lightness);
    stone = mix(stone, vec3(0.07, 0.055, 0.045), crack * 0.75);
    stone += vec3(0.14, 0.035, 0.008) * heat * (1.0 - crack * 0.5);
    animated = mix(animated, stone, cooling);
    animated += vec3(0.25, 0.07, 0.01) * flare * (0.2 + heat * 0.8);
    COLOR = vec4(animated, original.a) * vertex_tint;
}
