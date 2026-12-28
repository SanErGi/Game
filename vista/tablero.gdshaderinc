// El color de la hierba del tablero. Lo comparten el suelo y las briznas que crecen encima, para que se confundan.

uniform sampler2D hierba_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;

// PRUEBA de estilo (ver Estilizado): de 0 a 1, hierba lisa y de color más limpio.
uniform float pintado : hint_range(0.0, 1.0) = 0.0;

// hierba: la textura de cerca; lisa: la misma, borrosa; mancha: el tono de esa zona.
vec3 color_tablero(vec2 p, vec3 hierba, vec3 lisa, float mancha) {
	vec2 casilla = floor(p / 2.0);
	float ajedrez = mod(casilla.x + casilla.y, 2.0);
	// La hierba va suavizada y apagada: los bichos son lo que tiene que destacar.
	vec3 tablero = mix(lisa * mix(0.94, 1.06, mancha), hierba, 0.3);
	tablero = mix(vec3(dot(tablero, vec3(0.3, 0.5, 0.2))), tablero, 0.7) * mix(0.66, 1.0, ajedrez);
	vec3 liso = mix(vec3(0.1, 0.12, 0.034), vec3(0.036, 0.09, 0.052), step(0.0, p.y)) * mix(0.82, 1.0, ajedrez) * mix(0.88, 1.12, mancha);
	if (pintado > 0.0) {
		return mix(tablero, liso, pintado);
	}
	return tablero * (p.y > 0.0 ? vec3(0.84, 0.96, 1.12) : vec3(1.2, 0.92, 0.8));
}
