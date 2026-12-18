shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 1.8;
uniform float energy : hint_range(0.5, 4.0) = 1.65;
uniform float scroll_speed : hint_range(-12.0, 12.0) = 5.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

varying float v_y;

void vertex() {
	v_y = VERTEX.y;
}

void fragment() {
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel = pow(clamp(1.0 - ndv, 0.0, 1.0), rim_power);
	float band = 0.78 + 0.22 * sin(v_y * 7.0 - TIME * scroll_speed);
	vec3 base = tint.rgb * COLOR.rgb;
	vec3 hot = mix(base, vec3(1.0, 0.98, 0.92), fresnel * 0.65);
	float a = clamp((0.52 + fresnel * 0.48) * tint.a * COLOR.a * alpha_mul, 0.0, 1.0);
	ALBEDO = hot * energy * band * a;
	ALPHA = a * 0.82;
}
