shader_type spatial;
// PRUEBA de estilo: pintura limpia, sombra de color en vez de negra y luz marcada en los bordes de arriba. Ver Estilizado.

#include "res://vista/sangre.gdshaderinc"

// Alfa: 1 en los ojos, 0,6 en el caparazón y 0,25 en las juntas.
uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
uniform float tinte : hint_range(0.0, 1.0) = 0.0;
uniform float foco = 0.0;
uniform vec3 sombra : source_color = vec3(0.36, 0.30, 0.62);
uniform vec3 brillo : source_color = vec3(1.0, 0.95, 0.82);
varying float altura;
varying vec3 arriba;

void vertex() {
	altura = VERTEX.y / 2.0;
}

void fragment() {
	vec4 pintura = texture(textura_color, UV);
	float ojo = smoothstep(0.8, 0.95, pintura.a);
	float placa = smoothstep(0.3, 0.55, pintura.a);
	ALBEDO = mix(pintura.rgb, color_bando, tinte);
	float roja = sangre_en(UV);
	ALBEDO = mix(ALBEDO, sangre, roja);
	arriba = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	SPECULAR = placa * (1.0 - roja * 0.5);
	ROUGHNESS = 0.4;
	float canto = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// El borde de arriba recoge la luz del cielo; el de abajo, el color de su bando.
	float cielo = smoothstep(-0.1, 0.7, dot(NORMAL, arriba));
	float filo = smoothstep(0.52, 0.8, canto);
	float desde_abajo = 1.0 - smoothstep(0.0, 0.75, altura);
	EMISSION = brillo * ALBEDO * filo * cielo * 0.55 + brillo * filo * cielo * 0.03
		+ color_bando * (filo * (1.0 - cielo) * 0.12 + desde_abajo * foco)
		+ pintura.rgb * ojo * 0.5;
}

void light() {
	// Media luz: la cara en sombra nunca llega a negro y el paso de una a otra es corto.
	float cara = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float luz = smoothstep(0.34, 0.66, cara) * mix(0.25, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += mix(sombra * 0.32, LIGHT_COLOR / PI * 0.95, luz);
	vec3 medio = normalize(LIGHT + VIEW);
	float punto = max(dot(NORMAL, medio), 0.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * SPECULAR_AMOUNT * luz * (smoothstep(0.93, 0.975, punto) * 0.1 + smoothstep(0.6, 1.0, punto) * 0.05);
}
