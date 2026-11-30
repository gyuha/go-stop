shader_type canvas_item;
render_mode unshaded;

// Reuse the exact original frame UV/alpha. Only its gold contour is emphasized.
uniform vec4 highlight_color : source_color = vec4(1.0, 0.90, 0.48, 1.0);

float gold_mask(vec4 c) {
	return c.a * smoothstep(0.10, 0.25, c.r - c.b)
		* smoothstep(0.04, 0.12, c.g - c.b)
		* smoothstep(0.12, 0.25, c.r);
}

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	float core = gold_mask(source);
	vec2 offset = TEXTURE_PIXEL_SIZE * 2.0;
	float halo = max(max(gold_mask(texture(TEXTURE, UV + vec2(offset.x, 0.0))),
		gold_mask(texture(TEXTURE, UV - vec2(offset.x, 0.0)))),
		max(gold_mask(texture(TEXTURE, UV + vec2(0.0, offset.y))),
		gold_mask(texture(TEXTURE, UV - vec2(0.0, offset.y)))));
	float alpha = max(core * 0.65, halo * (1.0 - core) * 0.18);
	COLOR = vec4(mix(source.rgb, highlight_color.rgb, 0.60), alpha);
}
