shader_type canvas_item;
render_mode blend_mix;
// Una pisada vista desde arriba. Personalizado: hora en que se dejó, fuerza y hacia dónde peina la hierba.
// Sin dirección es un bicho que está ahí ahora mismo y la abre a su alrededor.

uniform float ahora = 0.0;
uniform float dura = 2.6; // igual que Pisadas.DURA
varying flat float fuerza;
varying flat vec2 peina;

void vertex() {
	peina = INSTANCE_CUSTOM.zw;
	float edad = clamp((ahora - INSTANCE_CUSTOM.x) / dura, 0.0, 1.0);
	// Aguanta tumbada un momento y luego se levanta poco a poco.
	fuerza = INSTANCE_CUSTOM.y * (dot(peina, peina) > 0.0 ? 1.0 - smoothstep(0.15, 1.0, edad) : 1.0);
}

void fragment() {
	vec2 desde = UV * 2.0 - 1.0;
	float r = length(desde);
	vec2 va = dot(peina, peina) > 0.0 ? peina * 0.7 : desde / max(r, 0.01) * smoothstep(0.0, 0.35, r);
	COLOR = vec4(va * 0.5 + 0.5, 1.0, fuerza * smoothstep(1.0, 0.45, r));
}
