shader_type spatial;
render_mode specular_disabled;
uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D color_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform float half_size = 384.0;
uniform float cell = 2.0;
varying vec2 wp;
varying float wy;

float h_at(ivec2 p) {
	return texelFetch(height_tex, clamp(p, ivec2(0), ivec2(384)), 0).r;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 p = ivec2(floor((w.xz + half_size) / cell + 0.5));
	float h = h_at(p);
	VERTEX.y = h;
	NORMAL = normalize(vec3(h_at(p - ivec2(1, 0)) - h_at(p + ivec2(1, 0)), 2.0 * cell, h_at(p - ivec2(0, 1)) - h_at(p + ivec2(0, 1))));
	wp = w.xz;
	wy = h;
}

void fragment() {
	vec3 d1 = texture(detail_tex, wp * 0.045).rgb;
	vec3 d2 = texture(detail_tex, wp * 0.16).rgb;
	vec2 uv = (wp + (d1.rb - 0.5) * 5.0 + half_size + cell * 0.5) / (cell * 385.0);
	vec3 c = texture(color_tex, uv).rgb;
	float k = (d1.r - 0.5) * 0.3 + (smoothstep(0.52, 0.6, d2.g) - 0.5) * 0.10 + (d2.b - 0.5) * 0.16;
	c *= 1.0 + k;
	c = mix(c, c * vec3(0.55, 0.62, 0.7), smoothstep(0.25, -0.3, wy));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.9) * mix(0.92, 0.70, smoothstep(0.35, 0.9, dot(c, vec3(0.333))));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}

void light() {
	float d = smoothstep(-0.1, 0.8, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
