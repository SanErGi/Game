class_name Barras
extends Control
## Lo que se dibuja encima del tablero: nivel y barra de habilidad de cada escuadrón, los nombres de
## las habilidades al lanzarse y, si se elige, una barra de vida por escuadrón.

const SEGUNDOS_LETRERO := 1.3
const COLOR_CARGA := Color("ffd84a")

var vista: VistaCombate
var camara: Camera3D
var habilidades := DatosJuego.habilidades()

var _letreros: Array[Dictionary] = []
var _vistos := 0
var _combate: Combate


func _process(delta: float) -> void:
	if vista != null and vista.combate != null:
		_leer_eventos(delta)
	queue_redraw()


func _leer_eventos(delta: float) -> void:
	if vista.combate != _combate:
		_combate = vista.combate
		_letreros.clear()
		_vistos = 0
	for l in _letreros:
		l.tiempo += delta
	_letreros = _letreros.filter(func(l: Dictionary) -> bool: return l.tiempo < SEGUNDOS_LETRERO)
	while _vistos < _combate.eventos.size():
		var evento := _combate.eventos[_vistos]
		_vistos += 1
		var texto := ""
		match evento.que:
			"habilidad":
				texto = habilidades[_combate.escuadrones[evento.escuadron].habilidad].nombre
			"vuelve":
				texto = "¡Vuelve!"
			"esquiva":
				texto = "Esquiva"
		# Si vuelven o esquivan varias del mismo escuadrón a la vez, un solo letrero.
		var repetido := _letreros.any(func(l: Dictionary) -> bool:
			return l.escuadron == evento.escuadron and l.texto == texto and l.tiempo < 0.4)
		if texto != "" and not repetido:
			_letreros.append({"texto": texto, "tiempo": 0.0, "escuadron": evento.escuadron, "bando": _combate.escuadrones[evento.escuadron].bando,
				"grande": evento.que == "habilidad", "sitio": vista.centro_escuadron(evento.escuadron)})


func _draw() -> void:
	if vista == null or vista.combate == null:
		return
	for e in vista.combate.escuadrones.size():
		_dibujar_escuadron(e)
	for l in _letreros:
		var sitio := camara.unproject_position(l.sitio) - Vector2(0, 26 + l.tiempo * 24)
		var color: Color = vista.colores[l.bando].lightened(0.55)
		color.a = clampf((SEGUNDOS_LETRERO - l.tiempo) * 3.0, 0.0, 1.0)
		_escribir(sitio, l.texto, 24 if l.grande else 16, color)


func _dibujar_escuadron(e: int) -> void:
	var c := vista.combate
	var datos := c.escuadrones[e]
	var vida := c.vida_escuadron(e)
	if vida <= 0:
		return
	var donde := vista.centro_escuadron(e)
	if e == vista.arrastrado:
		donde += vista.desplazamiento
	var sitio := camara.unproject_position(donde) - Vector2(0, 12)
	var caja := Rect2(sitio - Vector2(27, 0), Vector2(54, 5))
	if c.paso > 0:
		draw_rect(caja.grow(1.5), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(caja.position, Vector2(caja.size.x * c.carga_de(e), caja.size.y)), COLOR_CARGA)
	if datos.nivel > 1:
		# Un rombo por nivel; la letra del juego no trae estrellas.
		for n: int in datos.nivel:
			var centro := sitio + Vector2((n - (datos.nivel - 1) / 2.0) * 15, -9)
			for tamano: float in [7.0, 5.0]:
				draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -tamano), centro + Vector2(tamano, 0),
					centro + Vector2(0, tamano), centro + Vector2(-tamano, 0)]), Color.BLACK if tamano > 6.0 else COLOR_CARGA)
	if vista.barras != VistaCombate.Vida.ESCUADRON:
		return
	caja.position.y += 8
	draw_rect(caja.grow(1.5), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(caja.position, Vector2(caja.size.x * vida / datos.vida_total, caja.size.y)),
		vista.colores[datos.bando].lightened(0.15))


func _escribir(centro: Vector2, texto: String, tamano: int, color: Color) -> void:
	var letra := get_theme_default_font()
	var donde := centro - Vector2(letra.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x / 2.0, 0)
	draw_string_outline(letra, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, 7, Color(0, 0, 0, color.a))
	draw_string(letra, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, color)
