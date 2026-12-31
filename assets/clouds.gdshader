shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec4 cloud_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shade_color : source_color = vec4(0.62, 0.70, 0.82, 1.0);
uniform float coverage = 0.50;
uniform float density = 0.72;
uniform float cloud_scale = 0.00042;
uniform float drift = 0.0035;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = rot * p * 2.02;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * cloud_scale + vec2(TIME * drift, TIME * drift * 0.55);
	float n = fbm(uv);
	float n2 = fbm(uv * 1.9 + vec2(5.2, 1.3));
	float mask = smoothstep(coverage, coverage + 0.28, n * 0.75 + n2 * 0.25);
	float edge = smoothstep(0.0, 0.35, n2);
	ALBEDO = mix(shade_color.rgb, cloud_color.rgb, edge);
	ALPHA = mask * density;
}
