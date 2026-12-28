shader_type spatial;
render_mode cull_disabled;
// Personalizado: ángulo de las alas y color (0 blanca, 1 limonera). UV: sitio en el ala, x hacia fuera desde el
// cuerpo; UV2.x: 1 si es ala y 0 si es cuerpo.

varying flat float cual;
varying float ala;

void vertex() {
	cual = INSTANCE_CUSTOM.y;
	ala = UV2.x;
	if (ala > 0.5) {
		float x = VERTEX.x;
		VERTEX.x = x * cos(INSTANCE_CUSTOM.x);
		VERTEX.y += abs(x) * sin(INSTANCE_CUSTOM.x);
	}
}

void fragment() {
	vec3 color = mix(vec3(0.82, 0.8, 0.7), vec3(0.8, 0.68, 0.12), cual);
	float lejos = length(UV);
	// Nervios que salen del cuerpo, punta oscura y un lunar.
	float angulo = atan(UV.y, UV.x);
	color *= 1.0 - 0.28 * smoothstep(0.75, 1.0, abs(sin(angulo * 7.0))) * smoothstep(0.15, 0.4, lejos);
	color = mix(color, vec3(0.09, 0.075, 0.06), smoothstep(0.66, 0.74, lejos) * smoothstep(-0.1, 0.35, UV.y));
	color = mix(color, vec3(0.09, 0.075, 0.06), smoothstep(0.075, 0.05, length(UV - vec2(0.4, 0.2))));
	ALBEDO = mix(vec3(0.05, 0.04, 0.03), color, ala);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = ALBEDO * 0.4 * ala;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
