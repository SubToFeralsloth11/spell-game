shader_type spatial;
render_mode specular_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float flash = 0.0;
uniform float fade = 0.0;

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * tint;
	if (fade > 0.01) {
		float d = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (d < fade) discard;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, flash_color, flash * 0.7);
	EMISSION = c * COLOR.a * 1.5 + flash_color * flash * 0.6 + c * rim * 0.45;
	ROUGHNESS = 1.0;
}

void light() {
	float d = smoothstep(-0.2, 0.55, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
