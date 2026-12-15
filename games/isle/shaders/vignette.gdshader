shader_type canvas_item;
// 화면 가장자리와 한쪽을 어둡게: 메뉴 글자가 섬 위에서 묻히지 않게 한다.

uniform vec4 tint : source_color = vec4(0.05, 0.11, 0.17, 1.0);
uniform float center = 0.25;
uniform float edge = 0.85;
uniform float left = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	float v = mix(center, edge, smoothstep(0.2, 0.75, length(p * vec2(1.25, 1.0))));
	v = max(v, left * smoothstep(0.62, 0.0, UV.x));
	COLOR = vec4(tint.rgb, v);
}
