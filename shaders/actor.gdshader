shader_type spatial;
global uniform float fx_time;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float flash = 0.0;
uniform float fade = 0.0;

void fragment() {
	vec3 c = COLOR.rgb * tint;
	if (fade > 0.01) {
		float d = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (d < fade) discard;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 3.0);
	// Glowing parts keep their colour at the edge, run hot in the middle, and breathe.
	float glow = COLOR.a * (0.85 + 0.2 * sin(fx_time * 2.6));
	ALBEDO = mix(c * (1.0 - COLOR.a * 0.55), flash_color, flash * 0.7);
	EMISSION = c * glow * (0.7 + 0.55 * facing) + flash_color * flash * 0.6 + mix(c, vec3(0.75, 0.88, 1.0), 0.35) * rim * 0.5;
	ROUGHNESS = 0.55;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float d = smoothstep(-0.25, 0.05, n) * 0.55 + smoothstep(0.05, 0.7, n) * 0.5;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 34.0);
	SPECULAR_LIGHT += smoothstep(0.25, 0.75, s) * 0.055 * ATTENUATION * LIGHT_COLOR;
}
