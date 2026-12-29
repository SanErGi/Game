shader_type spatial;
render_mode cull_disabled;
// Hierba, hojas y flores. El color viene de la malla; el alfa del vértice dice cuánto lo mueve el viento.

#include "res://vista/pisadas.gdshaderinc"

uniform float pintado : hint_range(0.0, 1.0) = 0.0; // Estilo estilizado.
uniform float viento = 0.16;
varying float tono;

void vertex() {
	vec3 sitio = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.3 + sitio.x * 0.35 + sitio.z * 0.22;
	float racha = 0.6 * sin(t) + 0.4 * sin(t * 2.3 + INSTANCE_CUSTOM.x * 6.3);
	vec3 empuje = vec3(1.0, 0.0, 0.45) * (0.35 + racha) * viento * COLOR.a;
	// Las del borde se apartan cuando un bicho las roza.
	vec3 hollada = pisada((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	empuje += vec3(hollada.r, -0.35 * hollada.b, hollada.g) * 0.7 * COLOR.a;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * empuje) * length(MODEL_MATRIX[1].xyz);
	tono = INSTANCE_CUSTOM.y;
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(0.78, 0.84, 0.8), vec3(1.2, 1.1, 0.95), tono);
	// Pintadas: el pie más oscuro y azulado, la punta más clara. El amarillo ácido tira a verde. Las flores no cambian.
	float verde = smoothstep(0.02, 0.12, COLOR.g - max(COLOR.r, COLOR.b));
	ALBEDO = mix(ALBEDO, ALBEDO * mix(vec3(0.32, 0.55, 0.85), vec3(0.72, 0.95, 0.95), smoothstep(0.0, 0.8, COLOR.a)), pintado * verde);
	// Las dos caras reciben la luz igual y el sol se trasluce un poco.
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	BACKLIGHT = COLOR.rgb * mix(0.45, 0.45 - 0.25 * verde, pintado);
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
}
