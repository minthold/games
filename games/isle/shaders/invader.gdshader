shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// 침략자: 종류별 MultiMesh 하나. INSTANCE_CUSTOM.x = 걸음 위상, .y = 맞은 반짝임(0~1).
// 걸음은 뼈대 없이 정점을 흔들어 낸다(VAT로 바꾸기 전 자리).

uniform float step_rate = 9.0;
varying float flash;

void vertex() {
	flash = INSTANCE_CUSTOM.y;
	float t = TIME * step_rate + INSTANCE_CUSTOM.x * 6.2831;
	float up = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.y += abs(sin(t)) * 0.08;
	VERTEX.x += sin(t) * 0.06 * up;
	if (VERTEX.y < 0.35) {
		VERTEX.z += sin(t + sign(VERTEX.x) * 1.57) * 0.12 * (0.35 - VERTEX.y) / 0.35;
	}
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.95, 0.85), flash);
	EMISSION = vec3(1.0, 0.8, 0.6) * flash * 0.6;
}
