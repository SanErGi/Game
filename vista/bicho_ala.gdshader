shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, shadows_disabled;
// Alas transparentes de los modelos definitivos: color y transparencia salen de la misma textura.

uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
uniform float tinte : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 color = texture(textura_color, UV);
	ALBEDO = mix(color.rgb, color_bando, tinte * 0.5);
	ALPHA = color.a;
	ROUGHNESS = 0.38;
	SPECULAR = 0.3;
	EMISSION = color_bando * 0.05;
}
