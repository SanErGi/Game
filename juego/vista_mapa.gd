class_name VistaMapa
extends Control
## El recorrido de la partida, de izquierda a derecha: por dónde has ido, a dónde puedes ir ahora y lo que queda.

signal elegido(sitio: int)

const PASO := Vector2(76, 76)
const LADO := 54.0
## Hueco de arriba para los números de ronda.
const CABECERA := 26.0
const ROJO := Color("ff6b57")
const VERDE := Color("8fce5a")
const COLORES := {
	"combate": Interfaz.TEXTO, "dificil": ROJO, "tienda": Interfaz.ORO, "descanso": VERDE, "jefe": ROJO,
}
const NOMBRES := {
	"combate": "Combate", "dificil": "Combate difícil", "tienda": "Tienda especial", "descanso": "Descanso", "jefe": "Jefe",
}

var _partida: Partida
var _interfaz: Interfaz


func _init(interfaz: Interfaz, partida: Partida) -> void:
	_interfaz = interfaz
	_partida = partida
	custom_minimum_size = Vector2(PASO.x * partida.mapa.size(), CABECERA + PASO.y * Mapa.CARRILES)


## Qué hace cada parada, con los números de datos/partida.json.
static func texto(cual: String, reglas: Dictionary) -> String:
	match cual:
		"dificil":
			return "Los mejores escuadrones del rival suben un nivel. Si ganas, %d de oro y 1 de ámbar más." % reglas.premio_dificil
		"tienda":
			return "No se pelea. Todo sale ya a nivel 2, por el precio de %d copias en vez de 3." % reglas.copias_que_cobra_la_especial
		"descanso":
			return "No se pelea. Recuperas una vida a cambio de %d de oro." % reglas.coste_descanso
	return "Como siempre: si pierdes, te quita una vida."


func _ready() -> void:
	var salidas := _partida.salidas()
	for columna in _partida.mapa.size():
		var numero := _interfaz._etiqueta(self, str(columna + 1), 14, Interfaz.ORO if columna == _partida.ronda - 1 else Interfaz.TEXTO_SUAVE)
		numero.size = Vector2(PASO.x, 20)
		numero.position = Vector2(columna * PASO.x, 0)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for sitio: int in _partida.mapa[columna].size():
			var toca := columna == _partida.ronda - 1 and salidas.has(sitio)
			_crear_parada(columna, sitio, toca)


func _crear_parada(columna: int, sitio: int, toca: bool) -> void:
	var cual: String = "jefe" if columna == _partida.mapa.size() - 1 else _partida.mapa[columna][sitio]
	var visitada: bool = columna < _partida.camino.size() and _partida.camino[columna] == sitio
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(LADO, LADO)
	b.position = _centro(columna, sitio) - b.size / 2.0
	b.pivot_offset = b.size / 2.0
	b.disabled = not toca
	var borde: Color = Interfaz.ORO if toca or visitada else COLORES[cual].darkened(0.45)
	for estado: String in ["normal", "disabled", "hover", "pressed"]:
		var fondo := Color("3d3a30") if toca else Color("4d3c17") if visitada else Interfaz.FONDO_CLARO
		var caja := Interfaz._caja(fondo.lightened(0.15) if estado == "hover" else fondo, borde, 0, 3 if toca or visitada else 1)
		caja.set_corner_radius_all(int(LADO / 2.0))
		b.add_theme_stylebox_override(estado, caja)
	# Lo que ya no se puede pisar se apaga.
	if not visitada and not toca and columna < _partida.ronda:
		b.modulate.a = 0.35
	b.draw.connect(func() -> void: dibujar(b, cual, b.size / 2.0, LADO * 0.3))
	b.mouse_entered.connect(func() -> void:
		_interfaz._poner_ficha("[font_size=21]%s[/font_size]\n%s\n\n%s" % [NOMBRES[cual],
			Interfaz._tono(Interfaz.TEXTO_SUAVE, "Ronda %d" % (columna + 1)),
			"%s. Hay que ganar, aunque te queden vidas." % _partida.rival.jefe.nombre if cual == "jefe" else texto(cual, _partida.reglas)]))
	b.mouse_exited.connect(_interfaz.ocultar_ficha)
	add_child(b)
	if toca:
		b.pressed.connect(func() -> void: elegido.emit(sitio))
		var late := b.create_tween().set_loops()
		late.tween_property(b, "scale", Vector2.ONE * 1.1, 0.55).set_trans(Tween.TRANS_SINE)
		late.tween_property(b, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


func _centro(columna: int, sitio: int) -> Vector2:
	var carril: float = sitio + (Mapa.CARRILES - _partida.mapa[columna].size()) / 2.0
	return Vector2((columna + 0.5) * PASO.x, CABECERA + (carril + 0.5) * PASO.y)


func _draw() -> void:
	var camino := _partida.camino
	for columna in range(1, _partida.mapa.size()):
		for desde: int in _partida.mapa[columna - 1].size():
			for hasta in Mapa.salidas(_partida.mapa, columna, desde):
				var andado: bool = columna < camino.size() and camino[columna - 1] == desde and camino[columna] == hasta
				var toca: bool = _partida.toca_elegir and columna == camino.size() and camino[-1] == desde
				var pasado := columna < _partida.ronda and not toca
				var color := Interfaz.ORO if andado or toca else Color(Interfaz.BORDE, 0.35 if pasado else 1.0)
				draw_line(_centro(columna - 1, desde), _centro(columna, hasta), color, 4.0 if andado else 3.0 if toca else 1.5, true)


## El dibujo de cada parada, hecho con líneas para que se vea igual en cualquier ordenador.
static func dibujar(en: CanvasItem, cual: String, centro: Vector2, r: float) -> void:
	var color: Color = COLORES[cual]
	match cual:
		"combate", "dificil":
			var baja := Vector2(0, r * 0.18) if cual == "dificil" else Vector2.ZERO
			for lado: float in [-1.0, 1.0]:
				var punta := centro + baja + Vector2(lado, -1) * r * 0.85
				var mango := centro + baja + Vector2(-lado, 1) * r * 0.85
				en.draw_line(mango, punta, color, 3.5, true)
				var guarda := mango.lerp(punta, 0.25)
				en.draw_line(guarda + Vector2(-1, -lado) * r * 0.32, guarda + Vector2(1, lado) * r * 0.32, color, 3.0, true)
			if cual == "dificil":
				en.draw_polyline([centro + Vector2(-0.4, -0.75) * r, centro + Vector2(0, -1.15) * r, centro + Vector2(0.4, -0.75) * r], color, 3.0, true)
		"tienda":
			en.draw_circle(centro, r * 0.95, color, true, -1.0, true)
			en.draw_circle(centro, r * 0.66, color.darkened(0.45), false, 2.5, true)
			en.draw_line(centro + Vector2(0, -0.35) * r, centro + Vector2(0, 0.35) * r, color.darkened(0.45), 3.5, true)
		"descanso":
			var puntos := PackedVector2Array()
			for n in 32:
				var a := TAU * n / 32.0
				puntos.append(centro + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
			en.draw_colored_polygon(puntos, color)
		"jefe":
			var corona := PackedVector2Array()
			for punto: Vector2 in [Vector2(-1, 0.7), Vector2(-1, -0.6), Vector2(-0.45, 0.0), Vector2(0, -0.9), Vector2(0.45, 0.0), Vector2(1, -0.6), Vector2(1, 0.7)]:
				corona.append(centro + punto * r)
			en.draw_colored_polygon(corona, color)
