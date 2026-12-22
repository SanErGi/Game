shader_type spatial;
// Tablero de 8 x 8 casillas de 2 m: la mitad cercana es azul y la lejana, roja.

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 tierra = vec3(0.022, 0.02, 0.017);
	if (abs(mundo.x) < 8.0 && abs(mundo.z) < 8.0) {
		vec2 casilla = floor(mundo.xz / 2.0);
		float ajedrez = mod(casilla.x + casilla.y, 2.0);
		tierra = mix(vec3(0.062, 0.057, 0.045), vec3(0.082, 0.075, 0.06), ajedrez);
		tierra *= mundo.z > 0.0 ? vec3(0.88, 0.97, 1.12) : vec3(1.12, 0.95, 0.88);
		float centro = smoothstep(0.07, 0.04, abs(mundo.z));
		tierra = mix(tierra, vec3(0.35, 0.32, 0.25), centro * 0.6);
	}
	ALBEDO = tierra;
	ROUGHNESS = 0.95;
}
