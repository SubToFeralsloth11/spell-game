shader_type spatial;
render_mode specular_disabled;
global uniform vec3 player_pos;
global uniform float wind_time;
uniform float sway = 0.0;
varying float shade;
varying vec3 vp;
varying vec3 pp;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float k = sway * max(VERTEX.y - 0.6, 0.0) * 0.03;
	VERTEX.x += sin(wind_time * 1.5 + o.x * 0.35 + o.z * 0.2 + VERTEX.y * 0.6) * k;
	VERTEX.z += cos(wind_time * 1.2 + o.x * 0.25) * k * 0.6;
	shade = 0.9 + 0.2 * fract(sin(dot(floor(o.xz), vec2(12.9898, 78.233))) * 43758.5453);
	vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pp = (VIEW_MATRIX * vec4(player_pos + vec3(0.0, 1.0, 0.0), 1.0)).xyz;
}

void fragment() {
	// Anything between the camera and the wizard dissolves so you never lose sight of them.
	if (vp.z > pp.z + 0.8) {
		float r = length(vp.xy / vp.z - pp.xy / pp.z);
		float keep = smoothstep(0.07, 0.15, r);
		float d = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (d > keep + 0.12) discard;
	}
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * shade;
	ALBEDO = c;
	EMISSION = c * COLOR.a * 1.5;
	ROUGHNESS = 1.0;
}

void light() {
	float d = smoothstep(-0.25, 0.6, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
