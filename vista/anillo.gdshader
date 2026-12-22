shader_type spatial;
render_mode unshaded, shadows_disabled;
// Círculo de color en el suelo que indica el bando.

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = color_bando;
	ALPHA = (smoothstep(1.0, 0.94, r) * smoothstep(0.72, 0.8, r)) * 0.95 + smoothstep(1.0, 0.9, r) * 0.22;
}
