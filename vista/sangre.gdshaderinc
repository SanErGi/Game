// Sangre salpicada sobre el caparazón, de 0 a 1: la suya, al ir herido, y la de los que mata.
instance uniform float manchado : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sangre : source_color = vec3(0.45, 0.05, 0.04);

float _ruido_sangre(vec2 p) {
	vec2 i = floor(p);
	vec2 q = fract(p);
	q = q * q * (3.0 - 2.0 * q);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1.0, 0.0), vec2(12.9, 78.2)),
		dot(i + vec2(0.0, 1.0), vec2(12.9, 78.2)), dot(i + vec2(1.0, 1.0), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, q.x), mix(h.z, h.w, q.x), q.y);
}

// Cuánta sangre hay en un punto del cuerpo.
float sangre_en(vec2 uv) {
	if (manchado <= 0.01) {
		return 0.0;
	}
	float n = _ruido_sangre(uv * 22.0) * 0.6 + _ruido_sangre(uv * 61.0) * 0.4;
	float corte = 1.0 - manchado * 0.62;
	return smoothstep(corte, corte + 0.07, n + 0.12) * 0.9;
}
