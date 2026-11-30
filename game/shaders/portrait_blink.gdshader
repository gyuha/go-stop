shader_type canvas_item;

uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D portrait_source : source_color, filter_linear, repeat_disable;
// Eye bounds are calibrated in the portrait's 512px art coordinates.
uniform vec4 eye_left = vec4(0.0);
uniform vec4 eye_right = vec4(0.0);
uniform float angle_left = 0.0;
uniform float angle_right = 0.0;
uniform vec4 skin_left : source_color = vec4(0.9, 0.64, 0.44, 1.0);
uniform vec4 skin_right : source_color = vec4(0.9, 0.64, 0.44, 1.0);
varying vec4 portrait_tint;

void vertex() {
	portrait_tint = COLOR;
}

vec4 close_eye(vec2 uv, vec4 original, vec4 eye, float angle, vec4 skin) {
	if (eye.z <= 0.0 || blink <= 0.0) { return original; }
	float c = cos(angle);
	float s = sin(angle);
	mat2 rotation = mat2(vec2(c, s), vec2(-s, c));
	vec2 p = transpose(rotation) * (uv * 512.0 - eye.xy);
	vec2 q = p / eye.zw;
	float mask = 1.0 - smoothstep(0.78, 1.0, length(q));
	if (mask <= 0.0) { return original; }
	float opening = max(0.012, 1.0 - blink);
	vec2 open_uv = (eye.xy + rotation * vec2(p.x, p.y / opening)) / 512.0;
	vec4 open_eye = texture(portrait_source, open_uv);
	// Calibrated cheek color avoids pulling a glasses rim into the closed eyelid.
	vec2 skin_uv = (eye.xy + rotation * vec2(p.x * 0.5, eye.w * 1.4)) / 512.0;
	vec4 nearby = texture(portrait_source, skin_uv);
	float similarity = 1.0 - smoothstep(0.10, 0.28, distance(nearby.rgb, skin.rgb));
	skin.rgb = mix(skin.rgb, nearby.rgb, similarity * 0.8);
	float slit = 1.0 - smoothstep(opening * 0.80, opening, abs(q.y));
	slit *= 1.0 - smoothstep(0.90, 1.0, blink);
	vec4 lid = mix(skin, open_eye, slit);
	float curve = 0.10 * (1.0 - q.x * q.x);
	float line = (1.0 - smoothstep(0.4, 1.0, abs(p.y - curve * eye.w)))
		* (1.0 - smoothstep(0.68, 0.95, abs(q.x))) * smoothstep(0.80, 0.98, blink);
	lid.rgb = mix(lid.rgb, vec3(0.19, 0.09, 0.065), line);
	vec4 result = mix(original, lid, mask * smoothstep(0.0, 0.15, blink));
	result.a = original.a;
	return result;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	art = close_eye(UV, art, eye_left, angle_left, skin_left);
	art = close_eye(UV, art, eye_right, angle_right, skin_right);
	COLOR = art * portrait_tint;
}
