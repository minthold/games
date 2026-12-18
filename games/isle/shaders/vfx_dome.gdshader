shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float energy : hint_range(0.5, 4.0) = 1.8;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

varying float v_y;

void vertex() {
	v_y = VERTEX.y;
}

void fragment() {
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel = pow(clamp(1.0 - ndv, 0.0, 1.0), 2.1);
	// Sweeping shockwave band rising up the dome
	float wave = smoothstep(0.28, 0.0, abs(v_y - progress * 1.15));
	float rim = clamp(fresnel * 0.95 + wave * 0.65 + (1.0 - v_y) * 0.25, 0.0, 1.0);
	vec3 col = mix(tint.rgb, vec3(1.0, 0.98, 0.94), fresnel * 0.55 + wave * 0.35);
	float a = rim * tint.a * alpha_mul;
	ALBEDO = col * energy * a;
	ALPHA = a * 0.72;
}
