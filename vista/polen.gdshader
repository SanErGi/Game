shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Motas que flotan a contraluz. Se mueven solas: la gráfica las lleva en bucle por una caja alrededor del tablero.
// Personalizado: fase, tamaño en metros, velocidad y brillo.

uniform vec3 esquina;
uniform vec3 caja;
varying flat float brillo;

void vertex() {
	float fase = INSTANCE_CUSTOM.x * 6.283;
	vec3 deriva = vec3(0.45, 0.07, 0.2) * TIME * INSTANCE_CUSTOM.z;
	vec3 cual = fract((MODEL_MATRIX[3].xyz - esquina + deriva) / caja);
	vec3 centro = esquina + cual * caja;
	centro += vec3(sin(TIME * 0.7 + fase), sin(TIME * 0.9 + fase * 2.0), cos(TIME * 0.6 + fase)) * 0.35;
	// Aparece y desaparece en los bordes de la caja, no de golpe.
	vec3 borde = smoothstep(vec3(0.0), vec3(0.12), cual) * smoothstep(vec3(1.0), vec3(0.88), cual);
	// Encima del tablero, mucho más tenue: ahí hay que ver la pelea.
	float dentro = smoothstep(9.0, 7.0, max(abs(centro.x), abs(centro.z)));
	brillo = INSTANCE_CUSTOM.w * borde.x * borde.y * borde.z * mix(1.0, 0.35, dentro);
	vec4 a_camara = VIEW_MATRIX * vec4(centro, 1.0);
	a_camara.xy += VERTEX.xy * INSTANCE_CUSTOM.y;
	POSITION = PROJECTION_MATRIX * a_camara;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.95, 0.74);
	ALPHA = smoothstep(1.0, 0.0, r) * brillo;
}
