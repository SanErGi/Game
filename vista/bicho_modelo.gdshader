shader_type spatial;
// Modelos definitivos: sus texturas más las marcas de bando de bicho.gdshader.

#include "res://vista/sangre.gdshaderinc"

uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D textura_rugosidad : hint_roughness_g, filter_linear_mipmap_anisotropic;
uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
uniform float tinte : hint_range(0.0, 1.0) = 0.0;
uniform float foco = 0.0;
// Para los jefes: un color por encima de su textura y un brillo de rabia en la silueta.
uniform vec3 barniz : source_color = vec3(1.0);
uniform float barnizado : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rabia : source_color = vec3(0.0);
varying float altura;

void vertex() {
	altura = VERTEX.y / 2.0;
}

void fragment() {
	vec3 color = texture(textura_color, UV).rgb;
	float claridad = dot(color, vec3(0.3, 0.5, 0.2));
	color = mix(color, barniz * smoothstep(0.0, 0.45, claridad), barnizado);
	ALBEDO = mix(color, color_bando * smoothstep(0.0, 0.1, claridad), tinte);
	NORMAL_MAP = texture(textura_normal, UV).rgb;
	ROUGHNESS = texture(textura_rugosidad, UV).g;
	float roja = sangre_en(UV);
	ALBEDO = mix(ALBEDO, sangre, roja);
	ROUGHNESS = mix(ROUGHNESS, 0.2, roja);
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float desde_abajo = 1.0 - smoothstep(0.0, 0.75, altura);
	EMISSION = color_bando * (borde * 0.22 + desde_abajo * foco) + rabia * borde;
}
