shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
// 정령 테두리 빛: 모델 위에 겹쳐 그린다(material_overlay). 원소색으로 가장자리가 빛난다.

uniform vec4 rim_color : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pulse = 0.8 + 0.2 * sin(TIME * 4.0);
	ALBEDO = rim_color.rgb * rim * strength * pulse * 1.6;
}
