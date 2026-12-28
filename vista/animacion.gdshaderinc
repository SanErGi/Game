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

// Versión ligera de la muerte en pedazos (la de verdad es pedazos.gd). datos.w = segundos desde la muerte, 0 si está vivo.
// Cada miembro sale despedido, gira y se queda en el suelo. semilla: distinta para cada bicho.
void romper(inout vec3 vertice, inout vec3 normal, vec4 datos, vec4 miembro, float semilla) {
	if (datos.w <= 0.0) {
		return;
	}
	vec3 centro = miembro.a < 0.5 ? vec3(0.0, 0.5, 0.0) : miembro.xyz;
	vec3 azar = fract(sin(vec3(1.0, 2.0, 3.0) * (semilla * 12.98 + miembro.a * 78.2 + miembro.x * 37.7 + miembro.y * 91.3)) * 43758.5);
	vec3 v = vec3(sign(centro.x) * 1.2, 2.2 + azar.y * 2.0, 0.0) + (azar.zyx - 0.5) * vec3(3.0, 0.0, 3.0);
	float g = 12.0;
	float suelo = 0.07;
	// Lo que tarda en caer al suelo.
	float cae = (v.y + sqrt(v.y * v.y + 2.0 * g * (centro.y - suelo))) / g;
	float t = min(datos.w, cae);
	vec3 ahora = centro + v * t - vec3(0.0, 0.5 * g * t * t, 0.0);
	// Acaba tumbado: un cuarto de vuelta justo, más una vuelta entera algunas veces.
	float vueltas = (azar.x > 0.5 ? 1.0 : -1.0) * (0.25 + floor(azar.z * 2.0));
	mat3 m = giro_x(vueltas * 6.2832 * t / cae);
	vertice = m * (vertice - centro) + ahora;
	vertice.y = max(vertice.y, 0.01);
	normal = m * normal;
}
