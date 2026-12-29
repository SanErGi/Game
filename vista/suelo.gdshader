shader_type spatial;
// Pradera. El tablero (8 x 8 casillas de 2 m) es hierba corta segada a cuadros: la mitad cercana tira a
// azul y la lejana a rojo. Fuera, la hierba es más oscura porque la tapan las plantas de pradera.gd.

#include "res://vista/tablero.gdshaderinc"

uniform sampler2D hierba_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	vec3 mancha = texture(manchas, p / 23.0).rgb;
	vec3 fina = texture(manchas, p / 5.0).rgb;
	// Dos escalas de la misma textura, mezcladas a manchas, para que no se note que se repite.
	float cual = smoothstep(0.4, 0.6, mancha.g);
	vec3 hierba = mix(texture(hierba_color, p / 4.3).rgb, texture(hierba_color, p.yx / 5.9 + 0.37).rgb, cual);
	hierba *= mix(vec3(0.86, 0.92, 0.9), vec3(1.16, 1.06, 0.95), mancha.r);

	float fuera = max(abs(p.x), abs(p.y)) - 8.0;
	float borde = fuera + (fina.b - 0.5) * 0.35;
	float dentro = 1.0 - smoothstep(-0.02, 0.1, borde);

	vec3 tablero = color_tablero(p, hierba, texture(hierba_color, p / 4.3, 4.5).rgb, mancha.r);
	// Línea fina entre casillas y senda de tierra clara en el centro.
	vec2 a_linea = abs(fract(p / 2.0 + 0.5) - 0.5) * 2.0;
	tablero *= 1.0 - 0.3 * smoothstep(0.045, 0.015, min(a_linea.x, a_linea.y));
	float senda = smoothstep(0.17, 0.08, abs(p.y) + (fina.b - 0.5) * 0.12);
	tablero = mix(tablero, vec3(0.42, 0.34, 0.21) * (0.75 + 0.5 * fina.b), senda * 0.9);

	vec3 campo = mix(hierba, vec3(0.07, 0.17, 0.05) * mix(0.8, 1.25, mancha.r), 0.85 * pintado) * mix(0.38, 0.6, smoothstep(1.0, 9.0, fuera));
	// Franja de tierra pisada alrededor del tablero.
	float tierra = smoothstep(0.75, 0.2, abs(borde - 0.25)) * smoothstep(0.25, 0.6, fina.r + 0.15);
	campo = mix(campo, vec3(0.13, 0.095, 0.055) * (0.6 + 0.8 * fina.b), tierra * 0.85);

	ALBEDO = mix(campo, tablero, dentro);
	NORMAL_MAP = mix(texture(hierba_normal, p / 4.3).rgb, texture(hierba_normal, p.yx / 5.9 + 0.37).rgb, cual);
	NORMAL_MAP_DEPTH = mix(0.9, 0.35, dentro) * (1.0 - 0.85 * pintado);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
