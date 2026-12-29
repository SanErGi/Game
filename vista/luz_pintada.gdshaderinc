// Luz del estilo estilizado: la sombra es de color, no negra, y el paso de luz a sombra es corto.
const vec3 SOMBRA = vec3(0.107, 0.073, 0.342);

void light() {
	// Media luz: la cara en sombra nunca llega a negro y el paso de una a otra es corto.
	float cara = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float luz = smoothstep(0.34, 0.66, cara) * mix(0.25, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += mix(SOMBRA * 0.32, LIGHT_COLOR / PI * 0.95, luz);
	vec3 medio = normalize(LIGHT + VIEW);
	float punto = max(dot(NORMAL, medio), 0.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * SPECULAR_AMOUNT * luz * (smoothstep(0.93, 0.975, punto) * 0.1 + smoothstep(0.6, 1.0, punto) * 0.05);
}
