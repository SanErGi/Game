shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled;
// Barra de vida de un bicho: siempre de cara y con un tamaño fijo en píxeles, para que se lea igual a
// cualquier distancia. INSTANCE_CUSTOM: x = vida (0-1), y = ancho en píxeles, z = alto en píxeles.

uniform vec3 color_bando : source_color = vec3(0.2, 0.5, 1.0);
varying flat vec3 datos;

void vertex() {
	datos = INSTANCE_CUSTOM.xyz;
	vec4 centro = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	// Tamaños pensados para una ventana de 900 píxeles de alto.
	vec2 pixeles = (UV - 0.5) * vec2(datos.y, -datos.z) * VIEWPORT_SIZE.y / 900.0;
	POSITION = centro;
	POSITION.xy += pixeles / VIEWPORT_SIZE * 2.0 * centro.w;
}

void fragment() {
	vec2 pixel = UV * datos.yz;
	bool marco = pixel.x < 1.0 || pixel.y < 1.0 || pixel.x > datos.y - 1.0 || pixel.y > datos.z - 1.0;
	bool lleno = (pixel.x - 1.0) / (datos.y - 2.0) < datos.x;
	ALBEDO = !marco && lleno ? mix(color_bando, vec3(1.0), 0.04) : vec3(0.0);
	ALPHA = !marco && lleno ? 1.0 : 0.7;
}
