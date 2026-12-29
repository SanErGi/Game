// Los trozos de un bicho muerto: su mismo aspecto, sin las marcas de bando, y carne por dentro y en los cortes (ver Rotura).

#include "res://vista/sangre.gdshaderinc"
#ifdef ESTILIZADO
#include "res://vista/luz_pintada.gdshaderinc"
#endif

uniform bool con_texturas = true;
uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D textura_rugosidad : hint_roughness_g, filter_linear_mipmap_anisotropic;
uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
// Los mismos que en bicho_modelo.gdshader, para los jefes.
uniform vec3 barniz : source_color = vec3(1.0);
uniform float barnizado : hint_range(0.0, 1.0) = 0.0;
uniform vec3 carne : source_color = vec3(0.64, 0.15, 0.11);
// De 0 a 1: los restos que ya están quietos se apagan para que destaquen los vivos.
instance uniform float apagado : hint_range(0.0, 1.0) = 0.0;
varying vec3 color_pieza;

void vertex() {
	color_pieza = COLOR.rgb;
}

void fragment() {
	bool corte = UV2.x > 0.5;
	if (corte || !FRONT_FACING) {
		// Oscura junto al caparazón y clara y húmeda en el centro.
		ALBEDO = carne * (corte ? mix(0.35, 1.0, smoothstep(0.0, 0.6, UV2.y)) : 0.3);
		ROUGHNESS = 0.22;
		SPECULAR = 0.6;
		EMISSION = carne * (corte ? 0.04 * UV2.y : 0.0);
	} else {
		vec3 color = color_pieza;
		ROUGHNESS = 0.45;
		if (con_texturas) {
			color = texture(textura_color, UV).rgb;
#ifdef ESTILIZADO
			float alfa = texture(textura_color, UV).a;
			float del_bando = smoothstep(0.5, 0.65, alfa) * (1.0 - smoothstep(0.75, 0.85, alfa));
			color = mix(color, color_bando * (0.35 + 1.6 * dot(color, vec3(0.3, 0.5, 0.2))), del_bando * 0.7);
#else
			NORMAL_MAP = texture(textura_normal, UV).rgb;
			ROUGHNESS = texture(textura_rugosidad, UV).g;
#endif
			color = mix(color, barniz * smoothstep(0.0, 0.45, dot(color, vec3(0.3, 0.5, 0.2))), barnizado);
			float roja = sangre_en(UV);
			color = mix(color, sangre, roja);
			ROUGHNESS = mix(ROUGHNESS, 0.2, roja);
		}
		ALBEDO = color * 0.85;
		float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		EMISSION = color_bando * borde * 0.08;
	}
	ALBEDO *= 1.0 - 0.45 * apagado;
	EMISSION *= 1.0 - apagado;
	ROUGHNESS = mix(ROUGHNESS, 0.95, apagado);
	SPECULAR *= 1.0 - 0.6 * apagado;
}
