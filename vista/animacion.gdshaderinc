// Animación en la tarjeta gráfica de la versión ligera; la comparten el cuerpo y su contorno.
// datos (INSTANCE_CUSTOM): x = fase del paso, y = cuánto anda (0-1), z = golpe (0-1).
// miembro (CUSTOM0): xyz = punto de giro, a = grupo.

mat3 giro_x(float a) {
	float s = sin(a);
	float c = cos(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

void animar(inout vec3 vertice, inout vec3 normal, vec4 datos, vec4 miembro) {
	float fase = datos.x;
	float anda = datos.y;
	float golpe = datos.z;
	float grupo = miembro.a;
	float a = 0.0;
	if (grupo > 5.5) {
		a = sin(fase + miembro.y * 40.0) * 0.12 + golpe * 0.5;
	} else if (grupo > 4.5) {
		a = sin(fase * 0.5) * 0.06 - golpe * 0.35;
	} else if (grupo > 2.5) {
		float lado = grupo > 3.5 ? -1.0 : 1.0;
		a = -lado * sin(fase) * 0.5 * anda + golpe * 1.5;
	} else if (grupo > 0.5) {
		float lado = grupo > 1.5 ? -1.0 : 1.0;
		a = lado * sin(fase) * 0.7 * anda;
	}
	mat3 g = giro_x(a);
	vertice = g * (vertice - miembro.xyz) + miembro.xyz;
	normal = g * normal;
	vertice.y += abs(cos(fase)) * 0.03 * anda;
}
