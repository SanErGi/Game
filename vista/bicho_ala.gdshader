shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, shadows_disabled;
// Alas transparentes de los modelos definitivos: color y transparencia salen de la misma textura.

uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
uniform float viveza = 0.0; // Más de 0 en el estilo estilizado.
uniform float tinte : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 color = texture(textura_color, UV);
	color.rgb = mix(color.rgb, clamp(mix(vec3(dot(color.rgb, vec3(0.3, 0.5, 0.2))), color.rgb, 1.35) * 1.35, 0.0, 1.0), viveza);
	ALBEDO = mix(color.rgb, color_bando, tinte * 0.5);
	ALPHA = color.a;
	ROUGHNESS = 0.38;
	SPECULAR = 0.3;
	EMISSION = color_bando * 0.05 + color.rgb * 0.12 * viveza;
}
