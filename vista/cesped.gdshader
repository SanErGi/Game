shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Hierba corta del tablero. Tiene el color del suelo que pisa, así que los cuadros se siguen viendo, y se
// tumba donde hay bichos. UV: el pie de la brizna dentro de su mata; UV2.x: de 0 en el pie a 1 en la punta.

#include "res://vista/tablero.gdshaderinc"
#include "res://vista/pisadas.gdshaderinc"

varying flat vec2 pie;
varying float alto;
varying float tumbada;

void vertex() {
	pie = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xz;
	alto = UV2.x;
	vec3 hollada = pisada(pie);
	tumbada = hollada.b;
	float t = TIME * 1.3 + pie.x * 0.35 + pie.y * 0.22;
	float brisa = (0.35 + 0.6 * sin(t) + 0.4 * sin(t * 2.3 + INSTANCE_CUSTOM.x * 6.3)) * 0.05 * alto;
	float h = VERTEX.y;
	VERTEX.xz += vec2(1.0, 0.45) * brisa * (1.0 - hollada.b) + hollada.rg * h * 1.1;
	VERTEX.y = h * (1.0 - 0.85 * hollada.b);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	// Toda la brizna lee el mismo punto, así que hay que decir a mano qué nivel de la textura.
	float mancha = textureLod(manchas, pie / 23.0, 0.0).r;
	vec3 color = color_tablero(pie, textureLod(hierba_color, pie / 4.3, 2.0).rgb, textureLod(hierba_color, pie / 4.3, 5.0).rgb, mancha);
	ALBEDO = color * mix(mix(0.85, 1.25, alto), mix(0.8, 1.5, alto), pintado) * (1.0 + 0.3 * tumbada); // Tumbada enseña el lado claro.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// Sin levantar el punto donde se mira la sombra, el envés de las briznas saldría negro.
	LIGHT_VERTEX = VERTEX + NORMAL * mix(0.12, 0.3, pintado);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
