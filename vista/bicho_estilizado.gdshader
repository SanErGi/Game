shader_type spatial;
// Los bichos en el estilo estilizado: pintura limpia, luz marcada en los bordes de arriba y sombra de color. Ver Estilizado.
// Sirve para los modelos (con_texturas) y para las figuras provisionales, que llevan el color en la malla.

#include "res://vista/sangre.gdshaderinc"
#include "res://vista/luz_pintada.gdshaderinc"

uniform bool con_texturas = true;
// Alfa: 1 en los ojos, 0,7 donde va el color del bando, 0,4 en el caparazón y 0,1 en las juntas.
uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
uniform float tinte : hint_range(0.0, 1.0) = 0.0;
uniform float foco = 0.0;
// Para los jefes, como en bicho_modelo.gdshader.
uniform vec3 barniz : source_color = vec3(1.0);
uniform float barnizado : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rabia : source_color = vec3(0.0);
const vec3 BRILLO = vec3(1.0, 0.89, 0.64);
varying float altura;
varying vec3 color_pieza;

void vertex() {
	altura = con_texturas ? VERTEX.y / 2.0 : VERTEX.y;
	color_pieza = COLOR.rgb;
}

void fragment() {
	vec4 pintura = con_texturas ? texture(textura_color, UV) : vec4(color_pieza, 0.4);
	float claridad = dot(pintura.rgb, vec3(0.3, 0.5, 0.2));
	float ojo = smoothstep(0.85, 0.95, pintura.a);
	float placa = smoothstep(0.15, 0.35, pintura.a);
	float del_bando = smoothstep(0.5, 0.65, pintura.a) * (1.0 - smoothstep(0.75, 0.85, pintura.a));
	vec3 color = mix(pintura.rgb, barniz * smoothstep(0.0, 0.14, claridad), barnizado * (1.0 - ojo));
	color = mix(color, color_bando * (0.25 + 1.5 * claridad), del_bando);
	ALBEDO = mix(color, color_bando * smoothstep(0.0, 0.1, claridad), tinte);
	float roja = sangre_en(UV);
	ALBEDO = mix(ALBEDO, sangre, roja);
	SPECULAR = placa * (1.0 - roja * 0.5);
	ROUGHNESS = 0.4;
	float canto = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// El borde de arriba recoge la luz del cielo; el de abajo, el color de su bando.
	float cielo = smoothstep(-0.1, 0.7, dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float filo = smoothstep(0.52, 0.8, canto);
	float desde_abajo = 1.0 - smoothstep(0.0, 0.75, altura);
	EMISSION = BRILLO * filo * cielo * (ALBEDO * 0.55 + 0.03)
		+ color_bando * (con_texturas ? filo * (1.0 - cielo) * 0.12 : pow(canto, 2.5) * 0.9)
		+ color_bando * desde_abajo * foco
		+ pintura.rgb * ojo * 0.5 + rabia * pow(canto, 2.5);
}
