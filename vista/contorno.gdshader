shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contorno: la misma figura algo más gorda, vista por dentro. Solo asoma por la silueta.

#include "res://vista/animacion.gdshaderinc"

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
const float GROSOR = 0.03; // metros

void vertex() {
	animar(VERTEX, NORMAL, INSTANCE_CUSTOM, CUSTOM0);
	VERTEX += normalize(NORMAL) * GROSOR / length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	ALBEDO = color_bando * 1.4;
}
