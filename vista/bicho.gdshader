shader_type spatial;
// Versión ligera: el movimiento lo calcula la tarjeta gráfica.

#include "res://vista/animacion.gdshaderinc"

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
// 0 = colores naturales; 1 = cuerpo entero del color del bando.
uniform float tinte : hint_range(0.0, 1.0) = 0.0;
// Luz del color del bando que sube desde el suelo.
uniform float foco = 0.0;
varying vec3 color_pieza;
varying float altura;
varying flat float vivo;
varying flat float restos;  // 0 vivo o recién muerto, 1 muerto hace rato

void vertex() {
	color_pieza = COLOR.rgb;
	vivo = INSTANCE_CUSTOM.w > 0.0 ? 0.1 : 1.0;
	restos = smoothstep(2.0, 3.5, INSTANCE_CUSTOM.w);
	altura = VERTEX.y;
	animar(VERTEX, NORMAL, INSTANCE_CUSTOM, CUSTOM0);
	romper(VERTEX, NORMAL, INSTANCE_CUSTOM, CUSTOM0, float(INSTANCE_ID));
}

void fragment() {
	// Se tiñe según la claridad de cada pieza, para que las articulaciones sigan oscuras.
	float claridad = dot(color_pieza, vec3(0.3, 0.5, 0.2));
	ALBEDO = mix(color_pieza, color_bando * smoothstep(0.0, 0.16, claridad), tinte) * (1.0 - 0.45 * restos);
	ROUGHNESS = 0.45;
	SPECULAR = 0.5;
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float desde_abajo = 1.0 - smoothstep(0.0, 0.75, altura);
	EMISSION = color_bando * (borde * 0.9 + desde_abajo * foco) * vivo;
}
