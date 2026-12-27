shader_type spatial;
// One draw call for every spark in the game. Motion is solved here, so the CPU only writes on spawn.
// basis.x = velocity | basis.y = size0, size1, gravity | basis.z = drag, life, birth
// custom = type, spin, additive, stretch
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
global uniform float fx_time;
varying vec4 tint;
varying vec2 quad;
varying float kind;
varying float age;
varying float addk;

void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 sz = MODEL_MATRIX[1].xyz;
	vec3 lf = MODEL_MATRIX[2].xyz;
	vec3 pos = MODEL_MATRIX[3].xyz;
	float t = fx_time - lf.z;
	age = t / max(lf.y, 0.001);
	kind = floor(INSTANCE_CUSTOM.x + 0.5);
	addk = INSTANCE_CUSTOM.z;
	quad = VERTEX.xy * 2.0;
	tint = COLOR;
	if (age < 0.0 || age >= 1.0 || lf.y <= 0.0) {
		VERTEX = vec3(0.0, 0.0, 100.0);
	} else {
		if (lf.x >= 0.0) {
			float s = lf.x > 0.01 ? (1.0 - exp(-lf.x * t)) / lf.x : t;
			pos += vel * s;
			pos.y -= 0.5 * sz.z * t * t;
		}
		float size = mix(sz.x, sz.y, age);
		vec3 v = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
		vec2 c = VERTEX.xy;
		if (kind == 1.0) {
			vec3 now_v = vel; now_v.y -= sz.z * t * step(0.0, lf.x);
			vec2 d = (VIEW_MATRIX * vec4(now_v, 0.0)).xy;
			d = length(d) > 0.001 ? normalize(d) : vec2(0.0, 1.0);
			v.xy += d * c.y * size * INSTANCE_CUSTOM.w + vec2(-d.y, d.x) * c.x * size;
		} else {
			float a = INSTANCE_CUSTOM.y * (t + 1.0);
			float cs = cos(a), sn = sin(a);
			v.xy += vec2(c.x * cs - c.y * sn, c.x * sn + c.y * cs) * size;
			v.z += clamp(size * 0.4, 0.3, 6.0);
		}
		VERTEX = v;
	}
}

void fragment() {
	float r = length(quad);
	float a = 0.0;
	float core = 0.0;
	if (kind == 0.0) { a = pow(max(1.0 - r, 0.0), 2.0); core = smoothstep(0.35, 0.0, r); }
	else if (kind == 1.0) { a = max(1.0 - abs(quad.x), 0.0) * smoothstep(1.0, 0.4, abs(quad.y)); core = smoothstep(0.5, 0.0, abs(quad.x)); }
	else if (kind == 2.0) { a = smoothstep(0.62, 0.86, r) * smoothstep(1.0, 0.9, r); }
	else if (kind == 3.0) { a = step(abs(quad.x) * 1.7 + abs(quad.y), 0.95); core = step(quad.x, 0.0) * 0.5; }
	else if (kind == 4.0) { float s = max(0.0, 1.0 - (abs(quad.x) * abs(quad.y)) * 22.0) * max(1.0 - r, 0.0); a = s; core = smoothstep(0.3, 0.0, r); }
	else if (kind == 5.0) { a = smoothstep(1.0, 0.55, r) * 0.7; }
	else { a = step(length(vec2(quad.x * 2.0, quad.y)) , 0.9); }
	a *= tint.a * (1.0 - smoothstep(0.55, 1.0, age));
	vec3 c = mix(tint.rgb, vec3(1.0), core * 0.6 * addk);
	ALBEDO = c * a;
	ALPHA = a * (1.0 - addk * 0.55); // keeps some colour over bright ground
}
