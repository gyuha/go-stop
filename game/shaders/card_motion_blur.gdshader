shader_type canvas_item;
// 카드가 날아갈 때 이동 방향으로 번지게 한다. blur 는 카드 UV 기준 번짐 길이(방향 포함), 0 이면 원본 그대로.
uniform vec2 blur = vec2(0.0);

void fragment() {
	vec4 acc = vec4(0.0);
	for (int i = 0; i < 25; i++) {
		float t = float(i) / 24.0 - 0.5;
		vec4 c = texture(TEXTURE, UV + blur * t);
		acc += vec4(c.rgb * c.a, c.a);
	}
	COLOR = vec4(acc.rgb / max(acc.a, 0.0001), acc.a / 25.0) * COLOR;
}
