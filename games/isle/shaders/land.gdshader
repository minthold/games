shader_type spatial;
render_mode specular_disabled;
// 섬 땅: 칸 색(COLOR) 위에 세계 좌표 잡음으로 얼룩과 잔결을 얹고, 옆면(절벽)은 지층 줄무늬를 넣는다.

varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float big = noise(world.xz * 0.12) * 0.6 + noise(world.xz * 0.35) * 0.4;
	float fine = noise(world.xz * 2.3);
	vec3 col = base * (0.82 + big * 0.3) * (0.95 + fine * 0.1);
	// 옆면: 지층
	float side = 1.0 - abs(NORMAL.y);
	float strata = 0.85 + 0.15 * sin(world.y * 9.0 + noise(world.xz * 0.8) * 3.0);
	col = mix(col, base * strata * (0.75 + 0.25 * clamp(world.y + 1.6, 0.0, 1.0)), step(0.5, side));
	ALBEDO = col;
	ROUGHNESS = 0.95;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.3) / 1.3, 0.0, 1.0);
	float band = smoothstep(0.2, 0.45, wrap) * 0.7 + wrap * 0.3;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
