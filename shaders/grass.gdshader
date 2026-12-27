shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
global uniform vec3 player_pos;
global uniform float wind_time;
uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D color_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D detail_tex : filter_linear, repeat_enable;
uniform vec2 window = vec2(60.0, 48.0);
varying vec3 col;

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
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 centre = player_pos.xz + vec2(0.0, -7.0);
	vec2 p = o.xz + window * round((centre - o.xz) / window);
	vec4 g = textureLod(color_tex, (p + 385.0) / 770.0, 0.0);
	float keep = step(o.y, g.a);
	vec2 e = abs(p - centre) / (window * 0.5);
	keep *= 1.0 - smoothstep(0.86, 1.0, max(e.x, e.y));
	vec3 v = mat3(MODEL_MATRIX) * VERTEX * keep;
	float bend = VERTEX.y * VERTEX.y;
	float gust = textureLod(detail_tex, p * 0.012 + vec2(wind_time * 0.03, 0.0), 0.0).r;
	v.xz += vec2(sin(wind_time * 2.2 + p.x * 0.6 + p.y * 0.4) * 0.16 + (gust - 0.5) * 0.7, 0.0) * bend * keep;
	vec2 away = p - player_pos.xz;
	float dl = length(away);
	v.xz += away / max(dl, 0.01) * smoothstep(1.3, 0.2, dl) * bend * 1.2;
	v.y *= 1.0 - smoothstep(1.2, 0.2, dl) * 0.6;
	vec3 w = vec3(p.x, h_lin(p) - 0.03, p.y) + v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
	col = g.rgb * mix(0.82, 1.5, VERTEX.y > 1e8 ? 0.0 : clamp(UV.y, 0.0, 1.0));
	col += vec3(0.05, 0.05, 0.0) * gust * UV.y;
}

void fragment() {
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
