shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
// 바다: 잔물결 법선과 반짝임, 섬에서 멀수록 짙어진다.

uniform vec3 shallow : source_color = vec3(0.16, 0.52, 0.62);
uniform vec3 deep : source_color = vec3(0.05, 0.17, 0.30);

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
	vec2 p = world.xz * 0.25;
	float t = TIME * 0.35;
	float n1 = noise(p + vec2(t, t * 0.6));
	float n2 = noise(p * 1.9 - vec2(t * 0.8, t * 0.3));
	float h = n1 * 0.6 + n2 * 0.4;
	float d = clamp((length(world.xz) - 50.0) / 60.0, 0.0, 1.0);
	vec3 col = mix(shallow, deep, d);
	col *= 0.9 + h * 0.2;
	float glint = smoothstep(0.78, 0.9, n1 * n2 * 1.6);
	ALBEDO = col;
	EMISSION = vec3(0.7, 0.9, 1.0) * glint * 0.25;
	vec3 nn = normalize(vec3((n1 - 0.5) * 0.5, 1.0, (n2 - 0.5) * 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = 0.25;
	METALLIC = 0.0;
}
