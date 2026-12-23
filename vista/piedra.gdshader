shader_type spatial;
// Piedra con musgo en lo que mira hacia arriba.

uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
varying vec3 mundo;
varying vec3 arriba;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	arriba = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 a = texture(manchas, mundo.xz / 3.0 + mundo.y * 0.2).rgb;
	vec3 b = texture(manchas, vec2(mundo.x + mundo.z * 0.6, mundo.y + mundo.z * 0.8) / 2.1).rgb;
	vec3 piedra = mix(vec3(0.07, 0.067, 0.06), vec3(0.22, 0.205, 0.18), a.g * 0.6 + b.b * 0.4);
	float musgo = smoothstep(0.62, 0.85, arriba.y + (a.r - 0.5) * 0.7 + (b.b - 0.5) * 0.4);
	ALBEDO = mix(piedra, vec3(0.1, 0.15, 0.035) * (0.6 + 0.8 * b.b), musgo * 0.85);
	ALBEDO *= mix(0.45, 1.0, smoothstep(0.0, 0.5, mundo.y));
	ROUGHNESS = 0.9;
}
