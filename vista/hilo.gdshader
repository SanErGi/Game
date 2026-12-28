shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Un hilo de seda (ver hilos.gd). La malla es un cilindro de 1 m a lo largo de Y y radio 1: aquí se afina y se curva.
// datos: cuánto cuelga (m), cuánto se ha roto (0 a 1), largo (m) y un número al azar.

const float GRUESO = 0.016;
// El pegote de la punta, en metros.
const float PEGOTE = 0.04;

varying flat float roto;
varying flat float largo;
varying flat float azar;
varying float t;

void vertex() {
	roto = INSTANCE_CUSTOM.y;
	largo = INSTANCE_CUSTOM.z;
	azar = INSTANCE_CUSTOM.w;
	t = VERTEX.y + 0.5;
	float desde_punta = (1.0 - t) * largo;
	float grueso = GRUESO * (1.0 + 0.25 * sin(t * largo * 23.0 + azar * 6.0));
	// En la punta va una gota alargada, que al chocar se aplasta.
	grueso += PEGOTE * smoothstep(0.24, 0.05, desde_punta) * smoothstep(-0.01, 0.05, desde_punta) * (1.0 - roto);
	// En la araña el hilo nace de un abanico de hebras.
	grueso += 0.02 * smoothstep(0.25, 0.0, t * largo);
	VERTEX.xz *= grueso;
	float onda = 4.0 * t * (1.0 - t);
	VERTEX.z -= INSTANCE_CUSTOM.x * onda;
	VERTEX.x += 0.05 * onda * sin(t * largo * 4.0 + azar * 20.0) * min(1.0, abs(INSTANCE_CUSTOM.x) * 6.0 + roto);
	VERTEX.z -= roto * roto * 0.6 * onda;
}

void fragment() {
	// Se deshace desde el rival hacia la araña, a hebras.
	float hebra = fract(sin(floor(t * largo * 40.0) * 12.9898 + azar * 78.233) * 43758.5453);
	if (roto > 0.0 && t > 1.0 - roto * 1.15 + hebra * 0.15) {
		discard;
	}
	float trenza = 0.5 + 0.5 * sin(t * largo * 60.0 + UV.x * 12.566);
	ALBEDO = mix(vec3(0.72, 0.77, 0.88), vec3(1.0), 0.5 + 0.5 * trenza);
}
