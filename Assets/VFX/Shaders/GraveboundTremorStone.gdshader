shader_type canvas_item;

// Grave stone and chip tint for the Gravebound Tremor terrain. The mask texture
// holds: red = stone face, green = bevelled side, blue = dark fracture line,
// alpha = coverage. Each pooled sprite sets its own tints per instance, so one
// shared material colours every stone and chip without draw calls.
instance uniform vec4 face_tint : source_color = vec4(0.22, 0.27, 0.22, 1.0);
instance uniform vec4 bevel_tint : source_color = vec4(0.10, 0.15, 0.13, 1.0);
instance uniform vec4 crack_tint : source_color = vec4(0.07, 0.10, 0.08, 1.0);
instance uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 mask = texture(TEXTURE, UV);
	vec3 col = mix(face_tint.rgb, bevel_tint.rgb, mask.g);
	col = mix(col, crack_tint.rgb, mask.b);
	COLOR = vec4(col, mask.a * opacity);
}
