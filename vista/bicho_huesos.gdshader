shader_type spatial;
// Mismo aspecto que bicho.gdshader; aquí el movimiento viene del esqueleto.

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
// 0 = colores naturales; 1 = cuerpo entero del color del bando.
uniform float tinte : hint_range(0.0, 1.0) = 0.0;
varying vec3 color_pieza;

void vertex() {
	color_pieza = COLOR.rgb;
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
