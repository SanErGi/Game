shader_type spatial;
// Animación en la tarjeta gráfica para la versión ligera.
// INSTANCE_CUSTOM: x = fase del paso, y = cuánto anda (0-1), z = golpe (0-1).

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
// 0 = colores naturales; 1 = cuerpo entero del color del bando.
uniform float tinte : hint_range(0.0, 1.0) = 0.0;
varying vec3 color_pieza;

mat3 giro_x(float a) {
	float s = sin(a);
	float c = cos(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

void vertex() {
	color_pieza = COLOR.rgb;
	float fase = INSTANCE_CUSTOM.x;
	float anda = INSTANCE_CUSTOM.y;
	float golpe = INSTANCE_CUSTOM.z;
	float grupo = CUSTOM0.a;
	float a = 0.0;
	if (grupo > 5.5) {
		a = sin(fase + CUSTOM0.y * 40.0) * 0.12 + golpe * 0.5;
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
	VERTEX = g * (VERTEX - CUSTOM0.xyz) + CUSTOM0.xyz;
	NORMAL = g * NORMAL;
	VERTEX.y += abs(cos(fase)) * 0.03 * anda;
}

void fragment() {
	// Se tiñe según la claridad de cada pieza, para que las articulaciones sigan oscuras.
	float claridad = dot(color_pieza, vec3(0.3, 0.5, 0.2));
	ALBEDO = mix(color_pieza, color_bando * smoothstep(0.0, 0.16, claridad), tinte);
	ROUGHNESS = 0.45;
	SPECULAR = 0.5;
	// Borde de luz con el color del bando.
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = color_bando * borde * 0.9;
}
