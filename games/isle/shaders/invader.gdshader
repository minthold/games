shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// 침략자: (종류 × 걸음 프레임)마다 MultiMesh 하나. 모델은 Kenney 미니 캐릭터를 걸음 자세 4장으로 굳힌 것.
// INSTANCE_CUSTOM.x = 위상, .y = 맞은 반짝임(0~1). COLOR = 진영색(옷감).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
varying float flash;

void vertex() {
	flash = INSTANCE_CUSTOM.y;
}

void fragment() {
	// 모델의 청록 옷감 부분만 진영색(COLOR)으로 바꾼다. 피부·쇠붙이는 그대로.
	vec3 base = texture(albedo_tex, UV).rgb;
	float cloth = smoothstep(0.06, 0.18, min(base.g, base.b) - base.r);
	float lum = dot(base, vec3(0.3, 0.5, 0.2));
	base = mix(base, COLOR.rgb * lum * 1.9, cloth);
	ALBEDO = mix(base, vec3(1.0, 0.95, 0.85), flash);
	EMISSION = vec3(1.0, 0.8, 0.6) * flash * 0.6;
	// 위쪽 가장자리를 조금 밝혀 어두운 땅 위에서도 실루엣이 보이게
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += base * rim * 0.35;
}
