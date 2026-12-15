shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// 해안 물거품: UV.y 0(해안) → 1(바다). 띠가 해안에서 밀려 나가며 옅어진다.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y = UV.y;
	float wave = fract(y * 1.6 - TIME * 0.35 + sin(world.x * 0.3 + world.z * 0.2) * 0.15);
	float line = smoothstep(0.0, 0.1, wave) * (1.0 - smoothstep(0.1, 0.35, wave));
	float edge = 1.0 - smoothstep(0.0, 0.25, y);
	ALBEDO = vec3(0.95, 0.98, 1.0);
	ALPHA = clamp(edge * 0.8 + line * 0.55, 0.0, 1.0) * (1.0 - y);
}
