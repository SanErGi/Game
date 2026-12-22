shader_type spatial;
render_mode unshaded, shadows_disabled;
// Mancha de luz bajo cada bicho. Las de un mismo escuadrón se funden en un solo charco de luz.

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = color_bando * 1.2;
	ALPHA = smoothstep(1.0, 0.25, r) * 0.75;
}
