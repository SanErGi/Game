shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Todas las partículas del combate en un solo dibujo. La CPU escribe cada una al nacer y aquí se calcula
// dónde está en cada momento. En lugar de una transformación, cada instancia guarda (ver efectos.gd):
//   columna 0: velocidad · columna 1: gravedad, freno, giro por segundo
//   columna 2: tamaño al nacer, tamaño al morir, ángulo · columna 3: dónde nace
//   datos: cuándo nace, cuánto dura, forma, cuánto brilla (0 tapa lo de detrás, 1 suma luz)

uniform float reloj = 0.0;
varying flat float forma;
varying flat float brillo;
varying flat float edad;
varying flat vec4 color;
varying flat float semilla;
varying flat float segundos;

const int HUMO = 0;
const int CHISPA = 1;
const int ONDA = 2;
const int TAJO = 3;
const int ESQUIRLA = 4;
const int TELA = 5;
const int DESTELLO = 6;
const int MANCHA = 7;
const int CHARCO = 8;  // se queda hasta el siguiente combate y se va secando
const int GOTA = 9;
const int SALPICON = 10;  // un charco alargado

void vertex() {
	float t = reloj - INSTANCE_CUSTOM.x;
	edad = t / max(INSTANCE_CUSTOM.y, 0.001);
	segundos = t;
	forma = INSTANCE_CUSTOM.z;
	brillo = INSTANCE_CUSTOM.w;
	color = COLOR;
	vec2 esquina = VERTEX.xy * 2.0;
	int f = int(forma + 0.5);
	if (edad < 0.0 || edad >= 1.0) {
		VERTEX = vec3(0.0, 0.0, 10.0);  // Detrás de la cámara: no se dibuja.
	} else {
		vec3 velocidad = MODEL_MATRIX[0].xyz;
		vec3 fuerzas = MODEL_MATRIX[1].xyz;
		vec3 tamanos = MODEL_MATRIX[2].xyz;
		vec3 sitio = MODEL_MATRIX[3].xyz;
		semilla = fract(sitio.x * 7.31 + sitio.z * 3.17 + INSTANCE_CUSTOM.x * 11.7);
		float freno = max(fuerzas.y, 0.001);
		vec3 ahora = sitio + velocidad * (1.0 - exp(-freno * t)) / freno;
		ahora.y = max(ahora.y - 0.5 * fuerzas.x * t * t, min(sitio.y, 0.05));
		float tamano = mix(tamanos.x, tamanos.y, 1.0 - (1.0 - edad) * (1.0 - edad));
		if (f == CHARCO || f == SALPICON) {
			// Los charcos no se mueven: su velocidad guarda lo estrechos que son y lo deprisa que crecen.
			tamano = mix(tamanos.y, tamanos.x, exp(-velocidad.y * t));
			ahora = sitio;
		}
		float angulo = tamanos.z + fuerzas.z * t;
		mat2 giro = mat2(vec2(cos(angulo), sin(angulo)), vec2(-sin(angulo), cos(angulo)));
		if (f == ONDA || f == TELA || f == MANCHA || f == CHARCO || f == SALPICON) {
			vec2 plano = giro * (esquina * vec2(1.0, f == SALPICON ? velocidad.x : 1.0)) * tamano;
			VERTEX = (VIEW_MATRIX * vec4(ahora + vec3(plano.x, 0.0, plano.y), 1.0)).xyz;
		} else {
			vec3 centro = (VIEW_MATRIX * vec4(ahora, 1.0)).xyz;
			if (f == CHISPA || f == GOTA) {
				vec3 v = mat3(VIEW_MATRIX) * (velocidad * exp(-freno * t) - vec3(0.0, fuerzas.x * t, 0.0));
				float rapidez = length(v.xy);
				vec2 largo = rapidez > 0.01 ? v.xy / rapidez : vec2(1.0, 0.0);
				vec2 ancho = vec2(-largo.y, largo.x);
				centro.xy += largo * esquina.x * (tamano + rapidez * (f == GOTA ? 0.013 : 0.045)) + ancho * esquina.y * tamano * 0.5;
			} else {
				centro.xy += giro * esquina * tamano;
			}
			centro.z += 0.4;  // Un poco hacia la cámara, para que no se corte con el cuerpo.
			VERTEX = centro;
		}
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 q = fract(p);
	q = q * q * (3.0 - 2.0 * q);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1.0, 0.0), vec2(12.9, 78.2)),
		dot(i + vec2(0.0, 1.0), vec2(12.9, 78.2)), dot(i + vec2(1.0, 1.0), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, q.x), mix(h.z, h.w, q.x), q.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	int f = int(forma + 0.5);
	float a = 0.0;
	vec3 tono = color.rgb;
	float apaga = 1.0 - edad * edad;
	if (f == HUMO) {
		float bulto = ruido(p * 2.2 + semilla * 40.0) * 0.6 + ruido(p * 5.0 - semilla * 25.0) * 0.4;
		a = smoothstep(1.0, 0.25, r + (bulto - 0.5) * 0.7) * (1.0 - edad) * smoothstep(0.0, 0.08, edad);
		tono *= 0.75 + 0.45 * bulto - p.y * 0.18;
	} else if (f == CHISPA) {
		a = (1.0 - smoothstep(0.0, 1.0, abs(p.y))) * smoothstep(1.0, 0.3, abs(p.x)) * apaga;
		tono = mix(tono, vec3(1.0), (1.0 - abs(p.y)) * 0.45 * (1.0 - edad));
	} else if (f == GOTA) {
		float borde = length(p * vec2(0.9, 1.0));
		a = smoothstep(0.95, 0.6, borde) * smoothstep(1.0, 0.85, edad);
		// Un punto de luz arriba, para que se vea húmeda.
		tono = tono * (0.8 + 0.5 * (1.0 - borde)) + tono * 1.2 * smoothstep(0.35, 0.0, length(p + vec2(0.2, 0.35)));
	} else if (f == CHARCO || f == SALPICON) {
		// Borde irregular con gotas sueltas alrededor.
		vec2 q = p * (f == SALPICON ? vec2(3.0, 1.4) : vec2(3.0));
		float bulto = ruido(q + semilla * 30.0) * 0.65 + ruido(q * 2.7 - semilla * 17.0) * 0.35;
		float grueso = (1.0 - r) + (bulto - 0.62) * 0.9;
		a = smoothstep(0.02, 0.09, grueso);
		float seco = smoothstep(3.0, 14.0, segundos);
		float brillo_humedo = smoothstep(0.62, 0.8, ruido(p * 4.0 + semilla * 9.0)) * smoothstep(0.1, 0.35, grueso);
		tono = tono * mix(1.0, 0.55, max(seco, smoothstep(0.25, 0.03, grueso) * 0.6)) + (tono * 0.6 + 0.012) * brillo_humedo * (1.0 - seco);
	} else if (f == ONDA) {
		a = (smoothstep(1.0, 0.96, r) * smoothstep(0.78, 0.94, r) + smoothstep(1.0, 0.5, r) * 0.16) * apaga;
	} else if (f == TAJO) {
		// Media luna que se abre de un lado al otro.
		float luna = smoothstep(1.0, 0.95, r) * smoothstep(0.62, 0.9, length(p + vec2(0.0, 0.28)));
		float frente = mix(-1.3, 2.4, edad);
		a = luna * smoothstep(frente, frente - 0.35, p.x) * smoothstep(frente - 1.9, frente - 0.9, p.x);
		tono = mix(tono, vec3(1.0), smoothstep(0.8, 1.0, r) * 0.6);
	} else if (f == ESQUIRLA) {
		a = step(abs(p.x) * 1.7 + p.y, 0.7) * step(-0.75, p.y) * smoothstep(1.0, 0.7, edad);
		tono *= 0.75 + 0.5 * step(0.0, p.x);
	} else if (f == TELA) {
		float angulo = atan(p.y, p.x) / TAU * 11.0;
		float radio = abs(fract(angulo) - 0.5);
		float cerca = 0.04 / max(r, 0.12);
		float hilos = smoothstep(cerca, cerca * 0.3, 0.5 - radio);
		float comba = r * (1.0 + 0.13 * radio);
		hilos = max(hilos, smoothstep(0.13, 0.05, abs(fract(comba * 5.5) - 0.5)) * 0.85);
		a = (hilos * 0.9 + 0.14) * smoothstep(1.0, 0.93, r) * smoothstep(1.0, 0.8, edad);
	} else if (f == DESTELLO) {
		float puntas = pow(max(0.0, 1.0 - abs(p.x * p.y) * 9.0), 3.0) * smoothstep(1.0, 0.0, r);
		a = clamp(puntas + smoothstep(0.55, 0.0, r), 0.0, 1.0) * (1.0 - edad);
		tono = mix(tono, vec3(1.0), smoothstep(0.45, 0.0, r));
	} else {
		float borde = r + (ruido(p * 3.0 + semilla * 30.0) - 0.5) * 0.5;
		a = smoothstep(0.9, 0.45, borde) * smoothstep(1.0, 0.6, edad);
		tono *= 0.8 + 0.4 * ruido(p * 6.0 + semilla * 10.0);
	}
	a *= color.a;
	ALBEDO = tono * a;
	ALPHA = a * (1.0 - brillo);
}
