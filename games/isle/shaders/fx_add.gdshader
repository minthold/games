shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D tex : hint_default_black, filter_linear_mipmap, repeat_disable;

// 밝은 모래 위에서도 보이도록 바탕을 조금 가린 뒤 빛을 더한다.
void fragment() {
	vec2 e = min(UV, 1.0 - UV);
	float t = max(texture(tex, UV).r - 0.04, 0.0) * smoothstep(0.0, 0.1, min(e.x, e.y)) * COLOR.a;
	ALBEDO = COLOR.rgb * t * 1.3;
	ALPHA = t * 0.45;
}
