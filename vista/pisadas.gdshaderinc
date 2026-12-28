// Lo que los bichos apartan al pasar. La imagen la pinta pisadas.gd: rojo y verde, hacia dónde se tumba la
// hierba (x, z); azul, cuánto.

uniform sampler2D pisadas : filter_linear, repeat_disable;
uniform float hay_pisadas = 0.0;
const float LADO_PISADAS = 20.0; // igual que Pisadas.LADO

vec3 pisada(vec2 mundo) {
	vec2 uv = mundo / LADO_PISADAS + 0.5;
	if (hay_pisadas < 0.5 || max(abs(uv.x - 0.5), abs(uv.y - 0.5)) > 0.5) {
		return vec3(0.0);
	}
	vec3 t = textureLod(pisadas, uv, 0.0).rgb;
	return vec3((t.rg * 2.0 - 1.0) * smoothstep(0.0, 0.03, t.b), t.b);
}
