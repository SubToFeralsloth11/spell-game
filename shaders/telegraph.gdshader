shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform int shape = 0; // 0 circle, 1 line, 2 cone, 3 ring, 4 rune
uniform float progress = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float cone = 0.7;
uniform float inner = 0.0;
varying vec2 q;
varying vec2 real;

float h_lin(vec2 p) {
	vec2 u = (p + 384.0) / 2.0;
	ivec2 i = ivec2(floor(u));
	vec2 f = fract(u);
	float a = texelFetch(height_tex, clamp(i, ivec2(0), ivec2(384)), 0).r;
	float b = texelFetch(height_tex, clamp(i + ivec2(1, 0), ivec2(0), ivec2(384)), 0).r;
	float c = texelFetch(height_tex, clamp(i + ivec2(0, 1), ivec2(0), ivec2(384)), 0).r;
	float d = texelFetch(height_tex, clamp(i + ivec2(1, 1), ivec2(0), ivec2(384)), 0).r;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	q = VERTEX.xz * 2.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	real = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz)) * 0.5;
	w.y = max(h_lin(w.xz), 0.0) + 0.14;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float r = length(q);
	float a = 0.0;
	if (shape == 0) {
		float e = 0.14 / max(real.x, 0.1);
		a = step(r, 1.0) * (0.16 + 0.34 * step(r, progress)) + smoothstep(1.0 - e * 2.0, 1.0 - e, r) * step(r, 1.0) * 0.8;
	} else if (shape == 1) {
		vec2 d = (vec2(1.0) - abs(q)) * real;
		float t = q.y * 0.5 + 0.5;
		a = 0.16 + 0.34 * step(t, progress) + step(min(d.x, d.y), 0.13) * 0.7;
	} else if (shape == 2) {
		float an = abs(atan(q.x, q.y));
		float ins = step(r, 1.0) * step(an, cone);
		a = ins * (0.16 + 0.34 * step(r, progress));
		a += ins * max(step(1.0 - 0.13 / real.x, r), step((cone - an) * r * real.x, 0.13)) * 0.7;
	} else if (shape == 3) {
		a = step(inner, r) * step(r, 1.0) * (0.2 + 0.4 * progress) + step(1.0 - 0.14 / real.x, r) * step(r, 1.0) * 0.6;
	} else {
		float an = atan(q.y, q.x) + progress;
		a = smoothstep(0.90, 0.93, r) * step(r, 0.98) + smoothstep(0.66, 0.68, r) * step(r, 0.71);
		a += step(0.72, r) * step(r, 0.9) * step(0.62, fract(an * 1.9098)) * 0.55 + smoothstep(1.0, 0.0, r) * 0.2;
	}
	ALBEDO = color.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * color.a;
}
