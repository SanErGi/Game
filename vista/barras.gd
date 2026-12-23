class_name Barras
extends Control
## Lo que se dibuja encima del tablero: nivel y barra de habilidad de cada escuadrón, los nombres de
## las habilidades al lanzarse y, si se elige, una barra de vida por escuadrón.

const SEGUNDOS_LETRERO := 1.3
const LETREROS_MAXIMOS := 6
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
			return l.texto == texto and l.bando == _combate.escuadrones[evento.escuadron].bando \
				and (l.escuadron == evento.escuadron or evento.que != "habilidad") and l.tiempo < 0.7)
		if texto != "" and not repetido:
			if _letreros.size() >= LETREROS_MAXIMOS:
				_letreros.pop_front()
			_letreros.append({"texto": texto, "tiempo": 0.0, "escuadron": evento.escuadron, "bando": _combate.escuadrones[evento.escuadron].bando,
				"grande": evento.que == "habilidad", "sitio": vista.centro_escuadron(evento.escuadron)})


func _draw() -> void:
	if vista == null or vista.combate == null:
		return
	for e in vista.combate.escuadrones.size():
		_dibujar_escuadron(e)
	# Los letreros no se pisan: el que no cabe sube hasta encontrar hueco.
	var ocupado: Array[Rect2] = []
	for l in _letreros:
		var sitio := camara.unproject_position(l.sitio) - Vector2(0, 30)
		var ancho := get_theme_default_font().get_string_size(l.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 24 if l.grande else 16).x + 12.0
		var caja := Rect2(sitio - Vector2(ancho / 2.0, 22), Vector2(ancho, 28))
		for otra in ocupado:
			if caja.intersects(otra):
				caja.position.y = otra.position.y - 28
		ocupado.append(caja)
		sitio.y = caja.position.y + 22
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
	var caja := Rect2(sitio - Vector2(20, 0), Vector2(40, 4))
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
