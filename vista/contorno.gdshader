shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contorno: la misma figura algo más gorda, vista por dentro. Solo asoma por la silueta.

#include "res://vista/animacion.gdshaderinc"

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
uniform float grosor = 0.03; // metros

void vertex() {
	animar(VERTEX, NORMAL, INSTANCE_CUSTOM, CUSTOM0);
	romper(VERTEX, NORMAL, INSTANCE_CUSTOM, CUSTOM0, float(INSTANCE_ID));
	// Los restos no llevan contorno.
	VERTEX += normalize(NORMAL) * (INSTANCE_CUSTOM.w > 0.0 ? 0.0 : grosor) / length(MODEL_MATRIX[1].xyz);
	// Se dibuja algo más lejos de la cámara: el propio cuerpo tapa las líneas interiores
	// y solo queda la silueta.
	vec4 punto = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 lejos = PROJECTION_MATRIX * vec4(punto.xyz + normalize(punto.xyz) * 0.35, 1.0);
	POSITION = PROJECTION_MATRIX * punto;
	POSITION.z = lejos.z / lejos.w * POSITION.w;
}

void fragment() {
	ALBEDO = color_bando * 1.4;
}
