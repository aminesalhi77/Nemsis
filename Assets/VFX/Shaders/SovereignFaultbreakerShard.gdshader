shader_type canvas_item;

// Faceted shard tint for the Crownfall fragments. The shard texture is a mask:
// red marks the left lit plane, green marks the right lit plane, blue marks the
// dark base near the bottom. Each pooled sprite sets its own tints per instance,
// so one shared material colours every shard without any draw calls.
instance uniform vec4 face_a_tint : source_color = vec4(0.31, 0.24, 0.21, 1.0);
instance uniform vec4 face_b_tint : source_color = vec4(0.48, 0.34, 0.25, 1.0);
instance uniform vec4 base_tint : source_color = vec4(0.13, 0.09, 0.08, 1.0);
instance uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 mask = texture(TEXTURE, UV);
	vec3 planes = mix(face_b_tint.rgb, face_a_tint.rgb, mask.r);
	vec3 col = mix(planes, base_tint.rgb, mask.b);
	COLOR = vec4(col, mask.a * opacity);
}
