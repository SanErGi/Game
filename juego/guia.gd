class_name Guia
extends Control
## Los avisos de la primera partida: qué hacer ahora y dónde. No para el juego ni impide hacer otra cosa.
##
## Cada aviso sale una sola vez por jugador (Progreso.avisos_vistos) y se va cuando se hace lo que pide, se haga como
## se haga. Si ya estaba hecho, no llega a salir.
##
## Para añadir uno, basta con otro diccionario en _crear_pasos():
##   clave: con la que se apunta como visto.
##   titulo, texto: el texto es una función, para que pueda hablar de lo que hay en pantalla.
##   hecho: función que dice si ya se ha hecho lo que pide.
##   senala: función que da los contornos que se resaltan (PackedVector2Array, en píxeles).
##   cuando: opcional, función que dice si ya toca. Los que la llevan salen sueltos, sin número: no son de la primera ronda.

## Se ha dado por visto algún aviso; para guardarlo.
signal cambiada

const GROSOR := 4.0
const MARGEN := 5.0

## La ronda del jefe de prueba no lleva avisos.
var permitida := true
var globo := PanelContainer.new()

var _interfaz: Interfaz
var _pasos: Array[Dictionary] = []
var _actual := {}
var _numero := Label.new()
var _titulo := Label.new()
var _texto := RichTextLabel.new()
var _reloj := 0.0


func _init(interfaz: Interfaz) -> void:
	_interfaz = interfaz
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crear_pasos()
	interfaz.elegir_camino.connect(func(_sitio: int) -> void:
		if _actual.get("clave") == "mapa":
			_dar_por_visto(_actual))


func _ready() -> void:
	globo.visible = false
	globo.add_theme_stylebox_override("panel", Interfaz._caja(Color("33290f", 0.97), Interfaz.ORO, 12, 2))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	globo.add_child(columna)
	_numero.add_theme_font_size_override("font_size", 13)
	_numero.add_theme_color_override("font_color", Interfaz.TEXTO_SUAVE)
	_numero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cabecera := HBoxContainer.new()
	columna.add_child(cabecera)
	_titulo.add_theme_font_size_override("font_size", 21)
	_titulo.add_theme_color_override("font_color", Interfaz.ORO)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(_titulo)
	cabecera.add_child(_numero)
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.custom_minimum_size.x = 266
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_font_size_override("normal_font_size", 16)
	columna.add_child(_texto)
	var botones := HBoxContainer.new()
	columna.add_child(botones)
	_interfaz._boton(botones, "Quitar la guía", quitar)
	var siguiente := _interfaz._boton(botones, "Siguiente", func() -> void: _dar_por_visto(_actual))
	siguiente.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _crear_pasos() -> void:
	_pasos = [
		{
			"clave": "tienda", "titulo": "Compra en la tienda",
			"texto": func() -> String:
				return "Cada ronda te da %d de oro, y lo que no gastes se guarda. Haz clic en una carta para comprarla: irá al banquillo.\n\nEl número amarillo es su precio." % _partida().oro_por_ronda(),
			"hecho": func() -> bool: return not _partida().escuadrones.is_empty(),
			"senala": func() -> Array: return _cartas(_para_fundir() if not _para_fundir().is_empty() else _partida().tienda),
		},
		{
			"clave": "fusion", "titulo": "Junta tres iguales",
			"texto": func() -> String:
				return "Tres escuadrones iguales se funden en uno de nivel 2, con más vida y más daño. Cada carta te dice cuántos llevas." \
					+ (_consejo("Compra hasta juntar tres", _para_fundir()[0]) if not _para_fundir().is_empty() else ""),
			"hecho": func() -> bool: return _partida().escuadrones.any(func(e: Dictionary) -> bool: return e.nivel > 1),
			"senala": func() -> Array:
				return _cartas(_para_fundir()) if not _para_fundir().is_empty() else [_contorno(_interfaz._boton_ofertas)],
		},
		{
			"clave": "colocacion", "titulo": "Colócalos en el tablero",
			"texto": func() -> String:
				return "Arrastra un escuadrón del banquillo a tu mitad, la de abajo.\n\nLos que atacan de cerca, delante. Los que atacan a distancia, detrás. Puedes recolocarlos en cada ronda.",
			"hecho": func() -> bool: return not _partida().en_tablero().is_empty(),
			"senala": func() -> Array: return _huecos(_en_banquillo()) + [_mi_mitad()],
		},
		{
			"clave": "sinergias", "titulo": "Activa una sinergia",
			"texto": func() -> String:
				var ayudan := _activan_sinergia()
				return "Los insectos distintos de una misma familia o rol se ayudan si están juntos en el tablero. Aquí abajo ves cuántos te faltan." \
					+ (_consejo("Prueba a poner", ayudan[0]) if not ayudan.is_empty() else ""),
			"hecho": func() -> bool: return _hay_sinergia(_partida().mis_sinergias()),
			"senala": func() -> Array:
				var ayudan := _activan_sinergia()
				var listos := _en_banquillo().filter(func(e: Dictionary) -> bool: return ayudan.has(e.tipo))
				return [_contorno(_interfaz._sinergias)] + (_cartas(ayudan) if listos.is_empty() else _huecos(listos) + [_mi_mitad()]),
		},
		{
			"clave": "pelear", "titulo": "¡A pelear!",
			"texto": func() -> String:
				return "Lo que se quede en el banquillo no pelea. Cuando lo tengas listo, pulsa PELEAR: luchan solos.\n\nCada derrota quita una vida. En la ronda %d hay que ganar al jefe." % _partida().rondas_totales(),
			"hecho": func() -> bool: return _partida().peleando or _partida().ronda > 1,
			"senala": func() -> Array: return [_contorno(_interfaz._boton_pelear)],
		},
		{
			"clave": "mapa", "titulo": "Elige camino",
			"texto": func() -> String:
				return "Antes de cada ronda eliges a dónde ir: sigues por tu fila o por la de al lado.\n\nMira lo que viene después. Si se acerca una tienda especial, guarda oro.",
			"cuando": func() -> bool: return _interfaz.eligiendo_camino(),
			"hecho": func() -> bool: return false,  # Lo dice la señal elegir_camino.
			"senala": func() -> Array: return [],  # Los sitios a los que se puede ir ya laten en el mapa.
		},
	]


# --- Qué aviso toca -----------------------------------------------------------------------------

func _partida() -> Partida:
	return _interfaz.partida


func _vistos() -> Array[String]:
	return _interfaz.menu.progreso.avisos_vistos


## Todavía no ha pasado del primer aviso: la partida que empiece será la guiada.
func por_empezar() -> bool:
	return not _vistos().has(_pasos[0].clave)


func repetir() -> void:
	_vistos().clear()
	cambiada.emit()


func quitar() -> void:
	for paso in _pasos:
		if not _vistos().has(paso.clave):
			_vistos().append(paso.clave)
	cambiada.emit()


func _dar_por_visto(paso: Dictionary) -> void:
	if paso.is_empty() or _vistos().has(paso.clave):
		return
	_vistos().append(paso.clave)
	cambiada.emit()


## El primero sin ver que ya toque, o {}. Los que ya están hechos se dan por vistos por el camino.
func _siguiente() -> Dictionary:
	for paso in _pasos:
		# Con el mapa delante, los de la tienda esperan.
		if _interfaz.eligiendo_camino() and not paso.has("cuando"):
			continue
		if _vistos().has(paso.clave) or (paso.has("cuando") and not paso.cuando.call()):
			continue
		if not paso.hecho.call():
			return paso
		_dar_por_visto(paso)
	return {}


func _process(delta: float) -> void:
	var toca := _siguiente() if permitida and _partida() != null and not _interfaz.menu.visible else {}
	var se_ve := not toca.is_empty() and (_interfaz.preparando() or _interfaz.eligiendo_camino())
	visible = se_ve
	globo.visible = se_ve
	if not se_ve:
		return
	if _actual.get("clave") != toca.clave:
		_actual = toca
		_reloj = 0.0
	var numerados := _pasos.filter(func(p: Dictionary) -> bool: return not p.has("cuando"))
	_numero.visible = not toca.has("cuando")
	_numero.text = "%d de %d" % [numerados.find(toca) + 1, numerados.size()]
	_titulo.text = toca.titulo
	var texto: String = toca.texto.call()
	if _texto.text != texto:
		_texto.text = texto
	_reloj += delta
	# Al cambiar de aviso, el globo da un destello para que se note.
	globo.modulate = Color.WHITE.lerp(Color(1.7, 1.7, 1.7), clampf(1.0 - _reloj * 2.0, 0.0, 1.0))
	queue_redraw()


# --- Qué se resalta -----------------------------------------------------------------------------

func _draw() -> void:
	if _actual.is_empty():
		return
	var color := Color(Interfaz.ORO, 0.65 + 0.35 * cos(_reloj * 5.0))
	for contorno: PackedVector2Array in _actual.senala.call():
		contorno.append(contorno[0])
		draw_polyline(contorno, color, GROSOR, true)


func _contorno(control: Control) -> PackedVector2Array:
	var r := control.get_global_rect().grow(MARGEN)
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


## Las cartas a la venta de esos tipos.
func _cartas(tipos: Array) -> Array:
	var salida := []
	if _interfaz._tienda.visible:
		for n in _partida().tienda.size():
			if _partida().tienda[n] != "" and tipos.has(_partida().tienda[n]):
				salida.append(_contorno(_interfaz._tienda.get_child(n)))
	return salida


func _en_banquillo() -> Array:
	return _partida().escuadrones.filter(func(e: Dictionary) -> bool: return e.hueco >= 0)


func _huecos(suyos: Array) -> Array:
	return suyos.map(func(e: Dictionary) -> PackedVector2Array: return _contorno(_interfaz._banquillo.get_child(e.hueco)))


func _mi_mitad() -> PackedVector2Array:
	var ancho := Combate.COLUMNAS / 2 * 2.0
	var fondo := Combate.FILAS * 2.0
	var salida := PackedVector2Array()
	for esquina: Vector3 in [Vector3(-ancho, 0, 0), Vector3(ancho, 0, 0), Vector3(ancho, 0, fondo), Vector3(-ancho, 0, fondo)]:
		salida.append(_interfaz.barras.camara.unproject_position(esquina))
	return salida


func _consejo(que: String, tipo: String) -> String:
	return "\n\n%s: %s." % [que, Interfaz._tono(Interfaz.ORO, _partida().unidades[tipo].nombre)]


## Los tipos a la venta de los que se pueden juntar tres sin cambiar las ofertas, contando los que ya se tienen.
func _para_fundir() -> Array:
	var p := _partida()
	return p.tienda.filter(func(t: String) -> bool:
		return t != "" and p.copias(t, 1) + p.tienda.count(t) >= Colonia.COPIAS_PARA_SUBIR)


static func _hay_sinergia(cuenta: Dictionary) -> bool:
	return cuenta.values().any(func(s: Dictionary) -> bool: return s.nivel > 0)


## Los tipos del banquillo o, si no hay, de la tienda que activarían una sinergia al ponerlos en el tablero.
func _activan_sinergia() -> Array:
	var p := _partida()
	var puestos := p.en_tablero().map(func(e: Dictionary) -> String: return e.tipo)
	var activa := func(tipo: String) -> bool:
		return tipo != "" and _hay_sinergia(Sinergias.contar(puestos + [tipo], p.unidades, p.sinergias))
	var guardados := _en_banquillo().map(func(e: Dictionary) -> String: return e.tipo).filter(activa)
	return guardados if not guardados.is_empty() else p.tienda.filter(activa)
