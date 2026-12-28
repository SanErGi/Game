class_name Efectos
extends MultiMeshInstance3D
## Chispas, polvo, tajos y ondas. Solo adorna: no cambia nada del combate.
##
## Cada partícula se escribe una vez, al nacer, y efectos.gdshader la mueve; por eso cuesta casi nada tener
## cientos. Cuando se acaban los sitios, la nueva ocupa el de la más vieja. Una partícula puede nacer en el
## futuro: así caen a tiempo los golpes que siguen a un salto.

## Deben coincidir con las constantes del sombreador.
enum Forma { HUMO, CHISPA, ONDA, TAJO, ESQUIRLA, TELA, DESTELLO, MANCHA, CHARCO, GOTA, SALPICON }

enum Sangre { ROJA, DE_INSECTO, NINGUNA }

const SITIOS := 4096
const CHARCOS := 1024
const COLOR_SANGRE: Array[Color] = [Color("6d0b08"), Color("7f8a18"), Color("b9a67e")]
## La carne que se ve en los cortes. Sin sangre es del color del caparazón por dentro.
const COLOR_CARNE: Array[Color] = [Color("8c2219"), Color("998f38"), Color("7a6a4c")]
## Cuánta sangre hace cada ataque y cada habilidad. Los que no están (hilo, chorro, red...) no cortan.
const SANGRE_DE_GOLPE := {"mordisco": 0.25, "aguja": 0.4, "golpe": 0.3, "picadura": 0.5, "cuchilla": 1.0, "pinza": 0.9, "topetazo": 0.8}
const SANGRE_DE_HABILIDAD := {"tajo": 2.2, "aguijonazo": 1.2, "embestida": 1.6, "mordisco_venenoso": 1.8, "patada": 0.8, "picado": 0.8,
	"pasada": 1.0, "marea": 0.8, "aguijon": 0.8, "tenaza": 2.0, "estampida": 1.8}
## Segundos de juego entre dos frenazos: seguidos parecerían tirones del ordenador.
const ENTRE_FRENAZOS := 0.8
const VELOCIDAD_FRENAZO := 0.04
## Golpes adornados del todo en un mismo fotograma; los demás llevan solo un destello.
const GOLPES_COMPLETOS := 8
const SALTO := float(Combate.PASOS_SALTO) / Combate.PASOS_POR_SEGUNDO
const ARRIBA := Vector3.UP
## Cómo vuelan las gotas de sangre.
const GRAVEDAD_GOTA := 12.0
const FRENO_GOTA := 0.7

const POLVO := Color("b9a67e")
const SAVIA := Color("cfe07a")
const BLANCO := Color("fff6dc")
const FUEGO := Color("ff8a2b")
const VENENO := Color("86e23f")
const LODO := Color("b9b83a")
const SEDA := Color("eef3ff")
const ORO := Color("ffd257")
const FURIA := Color("ff4a24")
const MAGENTA := Color("ff5fc4")

## Sin destellos solo quedan las ondas del suelo, que dicen dónde ha caído una habilidad.
var completos := true
var sangre := Sangre.ROJA
## Cuánto tiembla la cámara ahora mismo, de 0 a 1. La pantalla de juego lo lee.
var temblor := 0.0
## Segundos de reloj real que el juego debe quedarse casi parado, para que se note un golpe fuerte.
var frenazo := 0.0

var _reloj := 0.0
var _siguiente := 0
var _golpes_ahora := 0
var _temblores: Array[Vector2] = []  # cuándo y cuánto
var _frenazos: Array[Vector2] = []  # cuándo y cuánto dura
var _ultimo_frenazo := -10.0
var _charcos := MultiMesh.new()  # aparte, porque las partículas nuevas pisan a las viejas y estos se quedan
var _siguiente_charco := 0


func _init() -> void:
	var cuadro := QuadMesh.new()
	var pintura := ShaderMaterial.new()
	pintura.shader = preload("res://vista/efectos.gdshader")
	pintura.render_priority = 2
	cuadro.material = pintura
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = cuadro
	multimesh.instance_count = SITIOS
	multimesh.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 10, 24))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charcos.transform_format = MultiMesh.TRANSFORM_3D
	_charcos.use_colors = true
	_charcos.use_custom_data = true
	_charcos.mesh = cuadro
	_charcos.instance_count = CHARCOS
	_charcos.custom_aabb = multimesh.custom_aabb
	var suelo := MultiMeshInstance3D.new()
	suelo.multimesh = _charcos
	suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	suelo.sorting_offset = -5.0  # Debajo del polvo y las chispas.
	add_child(suelo)
	vaciar()


func vaciar() -> void:
	_reloj = 0.0
	temblor = 0.0
	_temblores.clear()
	frenazo = 0.0
	_frenazos.clear()
	_ultimo_frenazo = -10.0
	for n in CHARCOS:
		_charcos.set_instance_custom_data(n, Color(-10, 0.01, 0, 0))
	for n in SITIOS:
		multimesh.set_instance_custom_data(n, Color(-10, 0.01, 0, 0))


func avanzar(delta: float) -> void:
	_reloj += delta
	_golpes_ahora = 0
	temblor = move_toward(temblor, 0.0, delta * 2.5)
	for t: Vector2 in _temblores.duplicate():
		if t.x <= _reloj:
			temblor = maxf(temblor, t.y)
			_temblores.erase(t)
	for f: Vector2 in _frenazos.duplicate():
		if f.x <= _reloj:
			_frenazos.erase(f)
			if _reloj - _ultimo_frenazo > ENTRE_FRENAZOS:
				_ultimo_frenazo = _reloj
				frenazo = f.y
	((multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("reloj", _reloj)


func _temblar(cuanto: float, en := 0.0) -> void:
	if completos:
		_temblores.append(Vector2(_reloj + en, cuanto))


func _frenar(cuanto: float, en := 0.0) -> void:
	if completos:
		_frenazos.append(Vector2(_reloj + en, cuanto))


## A qué velocidad debe ir el juego en este fotograma, de 0 a 1. delta: el de reloj real.
func ritmo(delta: float) -> float:
	if frenazo <= 0.0:
		return 1.0
	frenazo -= delta
	return VELOCIDAD_FRENAZO


## Mancha que se queda hasta el siguiente combate. opciones: en, color, forma, angulo, estrecho (ancho entre largo de un
## salpicón) y crece (qué parte de lo que le falta crece por segundo: 3 es de golpe; 0.8, un charco que se va llenando).
func _charco(sitio: Vector3, radio: float, opciones := {}) -> void:
	if not completos or sangre == Sangre.NINGUNA:
		return
	var n := _siguiente_charco
	_siguiente_charco = (_siguiente_charco + 1) % CHARCOS
	var crece: float = opciones.get("crece", 3.0)
	_charcos.set_instance_transform(n, Transform3D(Vector3(opciones.get("estrecho", 0.3), crece, 0.0), Vector3.ZERO,
		Vector3(radio * (0.4 if crece > 2.0 else 0.15), radio, opciones.get("angulo", randf() * TAU)), Vector3(sitio.x, 0.03 + n * 0.00005, sitio.z)))
	var color: Color = opciones.get("color", COLOR_SANGRE[sangre])
	var lineal := color.darkened(randf_range(0.1, 0.3)).srgb_to_linear()
	lineal.a = 0.82
	_charcos.set_instance_color(n, lineal)
	_charcos.set_instance_custom_data(n, Color(_reloj + opciones.get("en", 0.0), 1000.0, opciones.get("forma", Forma.CHARCO), 0))


## Un chorro de sangre hacia donde va el golpe. cuanto: 1 es un buen tajo.
func sangrar(sitio: Vector3, hacia: Vector3, cuanto: float, en := 0.0) -> void:
	if sangre == Sangre.NINGUNA:
		return
	for n in ceili(cuanto * 26.0):
		# Un abanico estrecho: las rápidas son pequeñas y van juntas; las lentas, gruesas y sueltas.
		var rapida := randf()
		var v := hacia * lerpf(0.8, 5.0, rapida) * (0.6 + cuanto * 0.4) + _al_azar(0.5 + 0.7 * (1.0 - rapida), 0.8)
		_gota(sitio, v, lerpf(0.055, 0.02, rapida) * randf_range(0.6, 1.3) * (0.85 + cuanto * 0.2), en, 0.09)


## Una gota que vuela, cae y, a veces, deja una mancha justo donde cae, alargada hacia donde iba.
func _gota(sitio: Vector3, velocidad: Vector3, tamano: float, en := 0.0, mancha := 0.0) -> void:
	# El vuelo es el mismo que calcula el sombreador.
	var cae := 0.3
	for n in 4:
		var y := sitio.y + velocidad.y * (1.0 - exp(-FRENO_GOTA * cae)) / FRENO_GOTA - 0.5 * GRAVEDAD_GOTA * cae * cae
		var baja := velocidad.y * exp(-FRENO_GOTA * cae) - GRAVEDAD_GOTA * cae
		cae = clampf(cae - y / minf(baja, -0.5), 0.02, 1.6)
	_poner(Forma.GOTA, sitio, COLOR_SANGRE[sangre].darkened(randf_range(0.0, 0.3)), tamano, cae, {
		"velocidad": velocidad, "gravedad": GRAVEDAD_GOTA, "freno": FRENO_GOTA, "hasta": tamano * 0.8, "en": en})
	if randf() < mancha:
		var donde := sitio + velocidad * (1.0 - exp(-FRENO_GOTA * cae)) / FRENO_GOTA
		var llano := Vector2(velocidad.x, velocidad.z) * exp(-FRENO_GOTA * cae)
		var rapidez := llano.length()
		# Cuanto más rasante cae, más larga es la mancha.
		var radio := tamano * randf_range(1.5, 3.0)
		if rapidez > 0.8:
			_charco(donde, radio * (1.0 + minf(rapidez * 0.35, 1.6)), {"en": en + cae, "forma": Forma.SALPICON, "angulo": llano.angle(),
				"estrecho": clampf(0.75 - rapidez * 0.13, 0.22, 0.7)})
		else:
			_charco(donde, radio, {"en": en + cae})


## Sangre que sale de una herida abierta (ver Pedazos).
func chorro_de_sangre(sitio: Vector3, velocidad: Vector3, cuanto: float) -> void:
	if sangre != Sangre.NINGUNA:
		_gota(sitio, velocidad, randf_range(0.02, 0.05) * (0.8 + 0.4 * cuanto), 0.0, 0.08)


func charco_de_herida(sitio: Vector3, radio: float) -> void:
	_charco(sitio, radio * randf_range(0.85, 1.2), {"crece": 0.7})


func rastro(sitio: Vector3, hacia: Vector3, ancho: float) -> void:
	_charco(sitio, ancho * 1.9, {"forma": Forma.SALPICON, "angulo": atan2(hacia.z, hacia.x), "estrecho": 0.5})


## Un trozo de bicho que golpea el suelo. fuerza: a qué velocidad cae.
func trozo_al_suelo(sitio: Vector3, tamano: float, fuerza: float) -> void:
	if fuerza < 1.5:
		return
	if tamano > 0.3:
		_humo(Vector3(sitio.x, 0.1, sitio.z), POLVO, 2, tamano * 0.5, tamano * 0.7, 0.5, {"opaco": 0.4})
	if sangre != Sangre.NINGUNA and tamano > 0.12:
		for n in 3:
			_gota(Vector3(sitio.x, 0.08, sitio.z), _al_azar(0.5 + fuerza * 0.25, 0.7), 0.035, 0.0, 0.4)


## Un herido que va dejando rastro.
func gotear(sitio: Vector3, alto: float) -> void:
	if sangre != Sangre.NINGUNA:
		_gota(sitio + Vector3(randf_range(-0.12, 0.12), 0.45, randf_range(-0.12, 0.12)) * alto, Vector3.ZERO, 0.03 + alto * 0.008, 0.0, 1.0)


## Sale del cuerpo de un envenenado: la sangre va mezclada con el veneno, que sigue burbujeando.
func veneno_derramado(sitio: Vector3, alto: float) -> void:
	_charco(sitio, alto * 0.3, {"en": 0.15, "color": VENENO.darkened(0.35), "crece": 1.2})
	for n in 5 + int(alto * 2.0):
		_humo(sitio + ARRIBA * 0.08, VENENO, 1, alto * 0.25, 0.08, 0.6, {"velocidad": Vector3(0, 0.6, 0), "hasta": 0.17, "opaco": 0.7, "brillo": 0.3, "en": 0.2 + randf() * 2.5})


## opciones: velocidad, gravedad, freno, giro, angulo, hasta (tamaño al morir), en (segundos que tarda en nacer),
## brillo (0 tapa, 1 suma luz) y opaco (0 a 1).
func _poner(forma: Forma, sitio: Vector3, color: Color, tamano: float, dura: float, opciones := {}) -> void:
	if not completos and forma != Forma.ONDA:
		return
	var n := _siguiente
	_siguiente = (_siguiente + 1) % SITIOS
	multimesh.set_instance_transform(n, Transform3D(
		opciones.get("velocidad", Vector3.ZERO),
		Vector3(opciones.get("gravedad", 0.0), opciones.get("freno", 0.0), opciones.get("giro", 0.0)),
		Vector3(tamano, opciones.get("hasta", tamano), opciones.get("angulo", 0.0)), sitio))
	var lineal := color.srgb_to_linear()
	lineal.a = opciones.get("opaco", 1.0)
	multimesh.set_instance_color(n, lineal)
	multimesh.set_instance_custom_data(n, Color(_reloj + opciones.get("en", 0.0), dura, forma, opciones.get("brillo", 0.0)))


# --- Piezas -------------------------------------------------------------------------------------

func _al_azar(fuerza: float, hacia_arriba := 0.5) -> Vector3:
	var a := randf() * TAU
	return Vector3(cos(a), randf_range(0.2, 1.0) * hacia_arriba * 2.0, sin(a)) * fuerza * randf_range(0.5, 1.0)


func _chispas(sitio: Vector3, color: Color, cuantas: int, fuerza: float, hacia := Vector3.ZERO, en := 0.0) -> void:
	for n in cuantas:
		_poner(Forma.CHISPA, sitio, color, randf_range(0.07, 0.12), randf_range(0.2, 0.42), {
			"velocidad": _al_azar(fuerza) + hacia * fuerza, "gravedad": 9.0, "freno": 2.0, "hasta": 0.02, "en": en, "brillo": 0.7})


func _esquirlas(sitio: Vector3, color: Color, cuantas: int, fuerza: float, tamano := 0.1, en := 0.0) -> void:
	for n in cuantas:
		_poner(Forma.ESQUIRLA, sitio, color.darkened(randf_range(0.0, 0.35)), tamano * randf_range(0.35, 0.85), randf_range(0.45, 0.8), {
			"velocidad": _al_azar(fuerza, 0.9), "gravedad": 14.0, "freno": 0.8, "giro": randf_range(-14, 14), "angulo": randf() * TAU, "en": en})


func _humo(sitio: Vector3, color: Color, cuantos: int, radio: float, tamano: float, dura: float, opciones := {}) -> void:
	for n in cuantos:
		var a := randf() * TAU
		var lejos := sqrt(randf()) * radio
		var suyas := {"velocidad": Vector3(cos(a) * 0.5, randf_range(0.3, 0.9), sin(a) * 0.5), "freno": 1.5, "opaco": 0.6,
			"hasta": tamano * 1.8, "angulo": randf() * TAU, "giro": randf_range(-0.8, 0.8)}
		suyas.merge(opciones, true)
		_poner(Forma.HUMO, sitio + Vector3(cos(a) * lejos, 0, sin(a) * lejos), color, tamano * randf_range(0.75, 1.25), dura * randf_range(0.7, 1.2), suyas)


func _polvareda(sitio: Vector3, radio: float, cuantos: int, en := 0.0) -> void:
	for n in cuantos:
		var a := TAU * (n + randf() * 0.6) / cuantos
		var hacia := Vector3(cos(a), 0.12, sin(a))
		_poner(Forma.HUMO, sitio + hacia * radio * 0.3 + ARRIBA * 0.12, POLVO, radio * 0.25, randf_range(0.45, 0.75), {
			"velocidad": hacia * radio * 3.2, "freno": 4.0, "hasta": radio * 0.55, "opaco": 0.5, "angulo": randf() * TAU, "en": en})


func _onda(sitio: Vector3, color: Color, radio: float, dura := 0.5, en := 0.0) -> void:
	_poner(Forma.ONDA, Vector3(sitio.x, 0.06, sitio.z), color, radio * 0.25, dura, {"hasta": radio, "en": en, "brillo": 0.35})


func _destello(sitio: Vector3, color: Color, tamano: float, dura := 0.14, en := 0.0) -> void:
	_poner(Forma.DESTELLO, sitio, color, tamano * 0.6, dura, {"hasta": tamano, "angulo": randf() * TAU, "en": en, "brillo": 0.85})


func _tajo(sitio: Vector3, color: Color, tamano: float, dura := 0.2, en := 0.0) -> void:
	_poner(Forma.TAJO, sitio, color, tamano, dura, {"hasta": tamano * 1.15, "opaco": 0.55, "angulo": randf_range(-0.9, 0.9) + (PI if randf() < 0.5 else 0.0), "en": en, "brillo": 0.6})


# --- Lo que pasa en el combate ------------------------------------------------------------------

## Un ataque que llega. sitio: dónde da; hacia: dirección del golpe, de largo 1; en: lo que tarda en llegar.
func golpe(estilo: String, sitio: Vector3, hacia: Vector3, en := 0.0) -> void:
	_golpes_ahora += 1
	if _golpes_ahora > GOLPES_COMPLETOS:
		_destello(sitio, BLANCO, 0.31, 0.12, en)
		return
	match estilo:
		"mordisco":
			_destello(sitio, BLANCO, 0.34, 0.12, en)
			_chispas(sitio, SAVIA, 2, 1.6, hacia * 0.4, en)
		"aguja":
			_poner(Forma.CHISPA, sitio - hacia * 0.25, BLANCO, 0.1, 0.14, {"velocidad": hacia * 7.0, "freno": 5.0, "en": en, "brillo": 0.7})
			_destello(sitio, BLANCO, 0.45, 0.12, en)
			_chispas(sitio, SAVIA, 2, 1.8, hacia * 0.6, en)
		"picadura":
			_destello(sitio, ORO, 0.70, 0.16, en)
			_chispas(sitio, ORO, 5, 2.6, hacia * 0.5, en)
			_esquirlas(sitio, SAVIA, 2, 2.0, 0.08, en)
		"cuchilla":
			_tajo(sitio, Color("d9ffd0"), 1.0, 0.2, en)
			_chispas(sitio, SAVIA, 4, 2.6, hacia * 0.7, en)
			_esquirlas(sitio, SAVIA, 2, 2.2, 0.08, en)
		"pinza":
			_destello(sitio, BLANCO, 0.77, 0.15, en)
			_esquirlas(sitio, Color("8d7a55"), 4, 2.6, 0.1, en)
			_temblar(0.14, en)
			_humo(Vector3(sitio.x, 0.15, sitio.z), POLVO, 2, 0.4, 0.3, 0.5, {"en": en, "opaco": 0.4})
		"topetazo":
			_destello(sitio, BLANCO, 1.05, 0.16, en)
			_polvareda(Vector3(sitio.x, 0, sitio.z), 0.85, 7, en)
			_esquirlas(sitio, Color("6f5a3c"), 5, 3.2, 0.12, en)
			_temblar(0.28, en)
		"hilo":
			_humo(sitio, SEDA, 2, 0.1, 0.2, 0.35, {"en": en})
			_chispas(sitio, SEDA, 3, 1.8, Vector3.ZERO, en)
		"chorro":
			_destello(sitio, FUEGO, 0.70, 0.16, en)
			_humo(sitio, Color("ffc27a"), 3, 0.35, 0.32, 0.5, {"en": en, "brillo": 0.3})
			_chispas(sitio, FUEGO, 4, 2.4, Vector3.ZERO, en)
		_:
			_destello(sitio, BLANCO, 0.50, 0.13, en)
			_esquirlas(sitio, Color("a08a5c"), 3, 2.2, 0.08, en)


## Lo que salta en el momento de morir. Lo que sangra después cada herida lo dice Pedazos.
func caida(sitio: Vector3, alto: float, golpe: Golpe) -> void:
	var tamano := 0 if alto < 1.0 else (1 if alto < 2.0 else 2)
	var flojo := golpe.clase == Golpe.Clase.DERRUMBE
	if not flojo:
		_esquirlas(golpe.sitio, Color("6d5b3a"), [2, 5, 12][tamano], 1.6 + alto, 0.05 + alto * 0.025)
	if sangre != Sangre.NINGUNA and not flojo:
		var cuanto: float = [0.9, 1.6, 3.2][tamano]
		if golpe.clase == Golpe.Clase.EXPLOSION:
			for n in ceili(cuanto * 34.0):
				_gota(sitio + ARRIBA * alto * 0.4, _al_azar(2.0 + alto, 0.9), randf_range(0.022, 0.055) * (0.8 + alto * 0.25), 0.0, 0.1)
		else:
			# Hacia donde iba el arma, un poco levantado para que se abra en el aire.
			sangrar(golpe.sitio, (golpe.hacia * Vector3(1, 0.35, 1) + ARRIBA * 0.25).normalized(), cuanto * (0.7 if golpe.clase == Golpe.Clase.PUNZADA else 1.0))
		_humo(golpe.sitio, COLOR_SANGRE[sangre], [2, 4, 6][tamano], alto * 0.1, 0.12 + alto * 0.1, 0.3, {"opaco": 0.5, "velocidad": golpe.hacia * 1.5})
	if alto > 2.0:
		_temblar(0.55)
		_frenar(0.11, 0.05)  # Con el corte ya abierto, para que se vea.


func burbuja_de_veneno(sitio: Vector3, alto: float) -> void:
	_humo(sitio + ARRIBA * alto * 0.6, VENENO, 1, alto * 0.25, 0.09, 0.7, {"velocidad": Vector3(0, 0.9, 0), "hasta": 0.16, "opaco": 0.75, "brillo": 0.3})


func llegada(sitio: Vector3, ancho: float) -> void:
	_polvareda(sitio, ancho, 10)


## El jefe cae de su salto de presentación.
func llegada_de_jefe(sitio: Vector3) -> void:
	_onda(sitio, ORO, 4.5, 0.8)
	_polvareda(sitio, 3.6, 24)
	_esquirlas(sitio + ARRIBA * 0.2, Color("6f5a3c"), 24, 6.0, 0.16)
	_temblar(1.0)


func subida_de_nivel(sitio: Vector3) -> void:
	_onda(sitio, ORO, 1.5, 0.7)
	_destello(sitio + ARRIBA, ORO, 1.6, 0.35)
	_ascuas(sitio, ORO, 22, 1.0, 0.5)


## Chispas que suben despacio.
func _ascuas(sitio: Vector3, color: Color, cuantas: int, radio: float, durante: float, en := 0.0) -> void:
	for n in cuantas:
		var a := randf() * TAU
		var lejos := sqrt(randf()) * radio
		_poner(Forma.CHISPA, sitio + Vector3(cos(a) * lejos, randf() * 0.4, sin(a) * lejos), color, randf_range(0.06, 0.11), randf_range(0.5, 0.95), {
			"velocidad": Vector3(0, randf_range(1.6, 3.4), 0), "freno": 0.9, "hasta": 0.02, "en": en + randf() * durante, "brillo": 0.8})


## Una habilidad de un escuadrón. de: quien la lanza; a: dónde cae; suyos y rivales: sitios de los bichos vivos
## de quien la lanza y del escuadrón que la recibe.
func habilidad(cual: String, de: Vector3, a: Vector3, radio: float, color: Color, suyos: Array[Vector3], rivales: Array[Vector3], llega: float) -> void:
	var hacia := Vector3(a.x - de.x, 0, a.z - de.z).normalized()
	_onda(a, color, radio, 0.55, llega)
	match cual:
		"marea":
			for s in suyos:
				_humo(s + ARRIBA * 0.1, POLVO, 2, 0.15, 0.2, 0.45, {"opaco": 0.5})
			_polvareda(a, 1.0, 9, SALTO)
			_chispas(a + ARRIBA * 0.6, SAVIA, 10, 2.8, Vector3.ZERO, SALTO)
			_destello(a + ARRIBA * 0.7, BLANCO, 0.9, 0.2, SALTO)
		"furia":
			_onda(de, FURIA, 1.5, 0.6, llega)
			for s in suyos:
				_destello(s + ARRIBA * 0.8, FURIA, 1.0, 0.3, llega)
				_ascuas(s, FURIA, 26, 0.4, 5.0)
			_temblar(0.15, llega)
		"aguijonazo":
			_destello(a + ARRIBA * 0.8, ORO, 1.6, 0.28, llega)
			for r in 9:
				var lado := Vector3(cos(r * TAU / 9), 0.25, sin(r * TAU / 9))
				_poner(Forma.CHISPA, a + ARRIBA * 0.7, ORO, 0.13, 0.32, {"velocidad": lado * 7.0, "freno": 6.0, "hasta": 0.02, "brillo": 0.85, "en": llega})
			_chispas(a + ARRIBA * 0.8, BLANCO, 8, 3.5, Vector3.ZERO, llega)
			_temblar(0.25, llega)
		"red":
			for s in rivales:
				_poner(Forma.CHISPA, de + ARRIBA, SEDA, 0.09, 0.3, {"velocidad": (s - de) * 3.4, "freno": 0.2, "brillo": 0.5})
				_poner(Forma.TELA, Vector3(s.x, 0.07 + randf() * 0.02, s.z), SEDA, 0.25, 2.5, {"hasta": 1.15, "angulo": randf() * TAU, "en": llega, "opaco": 0.8})
				_humo(s + ARRIBA * 0.5, SEDA, 3, 0.4, 0.22, 0.5, {"en": llega, "opaco": 0.5})
		"aguijon":
			_poner(Forma.CHISPA, de + ARRIBA * 1.9, VENENO, 0.16, llega, {"velocidad": (a + ARRIBA * 0.6 - de - ARRIBA * 1.9) * 5.0, "freno": 0.3, "brillo": 0.6})
			_destello(a + ARRIBA * 0.7, VENENO, 1.2, 0.25, llega)
			_esquirlas(a + ARRIBA * 0.7, VENENO, 9, 3.0, 0.1, llega)
			_humo(a + ARRIBA * 0.4, VENENO, 6, 0.4, 0.35, 0.9, {"en": llega, "opaco": 0.55})
			_poner(Forma.MANCHA, Vector3(a.x, 0.05, a.z), VENENO, 0.3, 4.0, {"hasta": 0.8, "en": llega, "opaco": 0.5})
		"liquido_toxico":
			_poner(Forma.MANCHA, Vector3(de.x, 0.05, de.z), LODO, 0.4, 4.0, {"hasta": radio * 0.9, "opaco": 0.26, "en": llega, "angulo": randf() * TAU})
			_humo(de + ARRIBA * 0.3, LODO, 22, radio * 0.85, 0.5, 1.7, {"opaco": 0.26, "en": llega})
			_esquirlas(de + ARRIBA * 0.6, LODO, 12, 4.0, 0.11, llega)
		"chorro_hirviendo":
			var tramo := de.distance_to(a)
			for n in 12:
				var parte := n / 11.0
				_poner(Forma.HUMO, de.lerp(a, parte) + ARRIBA * (0.7 + sin(parte * PI) * 0.5), FUEGO.lerp(BLANCO, 0.35), 0.18 + parte * 0.25, 0.4, {
					"velocidad": hacia * tramo * 0.4, "hasta": 0.35 + parte * 0.4, "en": llega * (0.4 + 0.6 * parte), "brillo": 0.5, "angulo": randf() * TAU, "opaco": 0.8})
			_destello(a + ARRIBA * 0.5, FUEGO, 2.0, 0.3, llega)
			_onda(a, FUEGO, radio, 0.6, llega)
			_humo(a + ARRIBA * 0.3, Color("ffa24f"), 11, radio * 0.85, 0.45, 0.8, {"en": llega, "opaco": 0.3, "brillo": 0.25})
			_humo(a + ARRIBA * 0.5, Color("f3ece0"), 8, radio * 0.7, 0.45, 1.5, {"en": llega + 0.2, "opaco": 0.2})
			_chispas(a + ARRIBA * 0.4, FUEGO, 18, 5.0, Vector3.ZERO, llega)
			_temblar(0.35, llega)
		"embestida", "estampida":
			var tramo := de.distance_to(a) if cual == "estampida" else 4.5
			for n in 14:
				var parte := n / 13.0
				var paso := de + hacia * tramo * parte + ARRIBA * 0.15
				_humo(paso, POLVO, 2, 0.6, 0.45, 0.9, {"en": parte * SALTO, "opaco": 0.55})
				_esquirlas(paso, Color("5d6b32"), 1, 3.0, 0.12, parte * SALTO)
			for s in rivales:
				_destello(s + ARRIBA * 0.6, BLANCO, 0.9, 0.18, 0.08)
			_onda(de + hacia * tramo, color, 1.5, 0.5, SALTO)
			_polvareda(de + hacia * tramo, 1.5, 12, SALTO)
			_temblar(0.45)
			_temblar(0.8, SALTO)
			_frenar(0.08, 0.1)
		"tajo":
			for n in 7:
				_poner(Forma.CHISPA, de + ARRIBA * randf_range(0.5, 1.8), MAGENTA, 0.1, 0.35, {"velocidad": hacia * randf_range(4, 8), "freno": 2.0, "en": n * 0.03, "brillo": 0.7})
			for n in 2:
				_tajo(a + ARRIBA * 0.8, MAGENTA if n == 0 else BLANCO, 1.7, 0.28, SALTO + n * 0.07)
			_destello(a + ARRIBA * 0.8, MAGENTA, 1.3, 0.22, SALTO)
			_esquirlas(a + ARRIBA * 0.7, SAVIA, 9, 3.6, 0.1, SALTO)
			_temblar(0.5, SALTO)
			_frenar(0.08, SALTO + 0.05)
		"pasada":
			for s in suyos:
				for n in 5:
					_poner(Forma.CHISPA, s + Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 1.6), randf_range(-0.3, 0.3)), Color("bfeaff"), 0.08, 0.35, {
						"velocidad": (a - s) * 1.8, "freno": 0.8, "en": n * 0.05, "brillo": 0.7})
			for n in 3:
				_tajo(a + Vector3(randf_range(-0.6, 0.6), 0.7, randf_range(-0.4, 0.4)), Color("bfeaff"), 0.95, 0.2, SALTO + n * 0.06)
			_polvareda(a, radio, 8, SALTO)


		"patada":
			for s in suyos:
				_polvareda(s, 0.6, 5)
				_poner(Forma.TAJO, s + hacia * 0.7 + ARRIBA * 0.7, SAVIA, 1.1, 0.22, {"en": llega, "hasta": 1.3, "angulo": randf_range(-0.4, 0.4), "brillo": 0.6})
			for s in rivales:
				_destello(s + ARRIBA * 0.6, BLANCO, 1.0, 0.18, llega)
				_poner(Forma.HUMO, s + ARRIBA * 0.3, POLVO, 0.3, 0.5, {"velocidad": hacia * 4.0, "freno": 3.0, "hasta": 0.7, "opaco": 0.5, "en": llega})
			_temblar(0.25, llega)
		"picado":
			for s in suyos:
				for n in 4:
					_poner(Forma.CHISPA, s + ARRIBA * randf_range(0.8, 1.6), ORO, 0.09, 0.35, {
						"velocidad": (a - s) * 1.8 + _al_azar(0.8), "freno": 0.8, "en": n * 0.05, "brillo": 0.7})
			for s in rivales:
				_destello(s + ARRIBA * 0.7, ORO, 0.9, 0.2, SALTO)
				_esquirlas(s + ARRIBA * 0.6, VENENO, 4, 2.4, 0.08, SALTO)
				_humo(s + ARRIBA * 0.4, VENENO, 2, 0.3, 0.28, 0.8, {"en": SALTO, "opaco": 0.5})
		"tenaza":
			_destello(de + hacia * 1.6 + ARRIBA * 1.2, ORO, 1.8, 0.25)
			_onda(a, ORO, radio, 0.5, SALTO)
			_polvareda(a, radio, 14, SALTO)
			_esquirlas(a + ARRIBA * 0.4, Color("6f5a3c"), 14, 4.5, 0.14, SALTO)
			_destello(a + ARRIBA * 0.6, BLANCO, 1.8, 0.22, SALTO)
			_temblar(0.7, SALTO)
		"blindaje":
			_onda(de, ORO, 1.4, 0.6, llega)
			_polvareda(de, 1.2, 9)
			# Un cerco de esquirlas que gira hacia dentro y se cierra.
			for r in 14:
				var lado := Vector3(cos(r * TAU / 14), 0, sin(r * TAU / 14))
				_poner(Forma.ESQUIRLA, de + lado * 1.3 + ARRIBA * randf_range(0.3, 1.8), Color("a8b45a"), 0.17, 0.5, {
					"velocidad": -lado * 1.6 + lado.cross(ARRIBA) * 2.4, "freno": 1.0, "giro": 8.0, "angulo": randf() * TAU})
			_destello(de + ARRIBA * 1.1, ORO, 2.0, 0.35, llega)
		"mordisco_venenoso":
			_ascuas(de, VENENO, 8, 0.4, llega)
			for n in 2:
				_poner(Forma.TAJO, a + ARRIBA * 0.8, BLANCO if n == 0 else VENENO, 1.3, 0.24, {
					"hasta": 1.0, "angulo": PI * n, "en": llega, "brillo": 0.6})
			_destello(a + ARRIBA * 0.8, VENENO, 1.4, 0.25, llega)
			_esquirlas(a + ARRIBA * 0.7, SAVIA, 8, 3.2, 0.1, llega)
			_humo(a + ARRIBA * 0.5, VENENO, 6, 0.4, 0.35, 0.9, {"en": llega, "opaco": 0.55})
			_poner(Forma.MANCHA, Vector3(a.x, 0.05, a.z), VENENO, 0.3, 4.0, {"hasta": 0.9, "en": llega, "opaco": 0.5})
			_temblar(0.3, llega)


## Lo demás que anuncia el combate: ácido, esquiva, onda de escudo, hormigas que vuelven y veneno que salta.
func suceso(que: String, sitio: Vector3, radio: float, color: Color) -> void:
	if radio > 0.0:
		_onda(sitio, color, radio)
	match que:
		"acido":
			_poner(Forma.MANCHA, Vector3(sitio.x, 0.05, sitio.z), VENENO, 0.3, 1.6, {"hasta": radio * 0.8, "angulo": randf() * TAU, "opaco": 0.45})
			_humo(sitio + ARRIBA * 0.2, VENENO, 5, radio * 0.6, 0.25, 0.7, {"opaco": 0.5})
			_esquirlas(sitio + ARRIBA * 0.4, VENENO, 5, 2.6, 0.08)
		"esquiva":
			_humo(sitio + ARRIBA * 0.6, SEDA, 3, 0.3, 0.25, 0.4, {"opaco": 0.4})
		"onda":
			_destello(sitio + ARRIBA * 0.8, Color("bfeaff"), 1.6, 0.25)
			_chispas(sitio + ARRIBA * 0.8, Color("bfeaff"), 10, 4.0)
			_temblar(0.25)
		"cambio":
			_destello(sitio + ARRIBA * 2.2, FUEGO, 5.0, 0.5)
			for n in 3:
				_esquirlas(sitio + ARRIBA * 2.6, Color("8f7a2e"), 16, 5.0 + n * 1.5, 0.34, n * 0.12)
			_polvareda(sitio, radio * 0.8, 20)
			_ascuas(sitio, FURIA, 60, 1.4, 2.2, 0.3)
			_temblar(1.0)
			_temblar(0.7, 0.35)
		"vuelve":
			_ascuas(sitio, ORO, 12, 0.35, 0.4)
			_destello(sitio + ARRIBA * 0.5, ORO, 0.8, 0.3)
		"veneno":
			_humo(sitio + ARRIBA * 0.5, VENENO, 5, 0.3, 0.25, 0.7, {"opaco": 0.6})
			_chispas(sitio + ARRIBA * 0.6, VENENO, 6, 2.2)
