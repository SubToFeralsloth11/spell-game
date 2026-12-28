shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
global uniform float wind_time;
uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.09, 0.32, 0.45);
uniform vec3 shallow : source_color = vec3(0.25, 0.62, 0.64);
uniform vec3 foam : source_color = vec3(0.92, 0.98, 0.96);
uniform int mode = 0; // 0 water or ink, 1 cloud, 2 lava
uniform vec3 light_mul = vec3(1.0);
varying vec2 wp;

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
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float dep = -h_lin(wp);
	float n = texture(detail_tex, wp * 0.05 + vec2(wind_time * 0.012, wind_time * 0.008)).r;
	float m = texture(detail_tex, wp * 0.09 - vec2(wind_time * 0.017, 0.0)).b;
	vec3 c;
	if (mode == 1) {
		// A slow sea of cloud, brighter where it piles up.
		float puff = smoothstep(0.30, 0.72, texture(detail_tex, wp * 0.018 + vec2(wind_time * 0.004, 0.0)).r * 0.6 + n * 0.45);
		c = mix(deep, shallow, puff);
		c = mix(c, foam, max(smoothstep(0.62, 0.95, puff * 0.7 + m * 0.4), smoothstep(1.2, 0.0, dep) * 0.7));
		ALBEDO = c * light_mul;
		ALPHA = clamp(0.55 + dep * 0.25, 0.0, 1.0);
	} else if (mode == 2) {
		// Dark crust drifting over glowing rock.
		float crust = smoothstep(0.42, 0.60, n * 0.65 + m * 0.42);
		c = mix(shallow, deep, crust * 0.85);
		c = mix(c, foam, smoothstep(0.34, 0.22, n * 0.6 + m * 0.4) * 0.9);
		c = mix(c, foam, smoothstep(0.5, 0.0, dep + (n - 0.5) * 0.5) * 0.7);
		ALBEDO = c * (1.0 + 0.08 * sin(wind_time * 1.3 + n * 9.0));
		ALPHA = clamp(0.8 + dep * 0.4, 0.0, 1.0);
	} else {
		float glint = smoothstep(0.62, 0.68, n * 0.55 + m * 0.5);
		c = mix(shallow, deep, smoothstep(0.0, 2.6, dep));
		float edge = smoothstep(0.30, 0.0, dep + (n - 0.5) * 0.35 + sin(wind_time * 1.1 + dep * 9.0) * 0.05);
		c = mix(c, foam, max(edge * 0.8, glint * 0.28));
		ALBEDO = c * light_mul;
		ALPHA = clamp(0.62 + dep * 0.2 + edge * 0.3, 0.0, 0.95);
	}
}
