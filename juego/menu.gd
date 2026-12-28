class_name Menu
extends PanelContainer
## El menú principal, la colección de desbloqueos y la elección de ventaja.
## Como la Interfaz: no decide nada, avisa con señales y pinta el Progreso.

signal continuar
signal nueva(ventaja: String)
signal guiada
signal desbloquear(clave: String)
signal desbloquear_todo
signal probar_jefe
signal borrar_progreso
signal salir

const AMBAR := Color("ffab3d")
const ANCHO_BICHO := 218
const GUIADA := "Partida guiada: aprende a jugar"

var progreso: Progreso
## La partida a medias, o null si no hay.
var guardada: Partida
## Algo que contar en el menú, por ejemplo que la partida guardada ya no sirve.
var nota := ""

var _interfaz: Interfaz
var _columna := VBoxContainer.new()


func _init(interfaz: Interfaz) -> void:
	_interfaz = interfaz
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", Interfaz._caja(Color(Interfaz.FONDO, 0.97), Interfaz.BORDE, 26))
	_columna.add_theme_constant_override("separation", 12)
	add_child(_columna)


func _empezar_pantalla(titulo: String, debajo := "") -> void:
	Interfaz._vaciar(_columna)
	_centrada(titulo, 34)
	if debajo != "":
		_centrada(debajo, 17, Interfaz.TEXTO_SUAVE)
	visible = true
	_ajustar.call_deferred()


func _ajustar() -> void:
	reset_size()


func _centrada(texto: String, tamano := 17, color := Interfaz.TEXTO) -> void:
	_interfaz._etiqueta(_columna, texto, tamano, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _boton(padre: Node, texto: String, accion: Callable) -> Button:
	var b := _interfaz._boton(padre, texto, accion)
	b.custom_minimum_size.y = 46
	return b


## Botón que pide una segunda pulsación, para lo que no tiene vuelta atrás.
func _boton_con_aviso(padre: Node, texto: String, aviso: String, accion: Callable) -> Button:
	var b := _boton(padre, texto, func() -> void: pass)
	b.pressed.connect(func() -> void:
		if b.text == aviso:
			accion.call()
		else:
			b.text = aviso)
	return b


# --- Pantallas ----------------------------------------------------------------------------------

func mostrar_principal() -> void:
	_empezar_pantalla("Auto-battler de insectos")
	if nota != "":
		_centrada(nota, 16, Interfaz.MAL)
	if guardada != null:
		var b := _boton(_columna, "Continuar\nRonda %d de %d · %d %s" % [
			guardada.ronda, guardada.rondas_totales(), guardada.vidas, "vida" if guardada.vidas == 1 else "vidas"],
			continuar.emit)
		b.add_theme_stylebox_override("normal", Interfaz._caja(Color("7c3a1c"), Color("d9772f"), 9, 2))
		b.add_theme_stylebox_override("hover", Interfaz._caja(Color("99491f"), Color("ffa256"), 9, 2))
		b.add_theme_font_size_override("font_size", 20)
		var ganado := progreso.ambar_de(guardada)
		_boton_con_aviso(_columna, "Partida nueva",
			"¿Abandonar la guardada%s? Pulsa otra vez" % (" y cobrar %d de ámbar" % ganado if ganado > 0 else ""), mostrar_ventajas)
		_boton_con_aviso(_columna, GUIADA, "¿Abandonar la guardada? Pulsa otra vez", guiada.emit)
	else:
		_boton(_columna, "Partida nueva", mostrar_ventajas).add_theme_font_size_override("font_size", 20)
		_boton(_columna, GUIADA, guiada.emit)
	var asequible: bool = (progreso.reglas.bichos.keys() + progreso.reglas.ventajas.keys()).any(func(c: String) -> bool:
		return not progreso.desbloqueados.has(c) and progreso.ambar >= progreso.precio(c))
	var coleccion := _boton(_columna, "Colección · %d de ámbar" % progreso.ambar, mostrar_coleccion)
	if asequible:
		coleccion.text += "\nPuedes desbloquear algo"
		coleccion.add_theme_color_override("font_color", AMBAR)
	_boton(_columna, "Salir", salir.emit)
	if progreso.partidas > 0:
		_centrada("Partidas: %d · Victorias: %d" % [progreso.partidas, progreso.victorias], 14, Interfaz.TEXTO_SUAVE)
	for b: Node in _columna.get_children():
		if b is Button:
			b.custom_minimum_size.x = 420


## Sin ventajas desbloqueadas no hay nada que elegir: empieza ya.
func mostrar_ventajas() -> void:
	if progreso.ventajas().is_empty():
		nueva.emit("")
		return
	_empezar_pantalla("Elige una ventaja", "Solo puedes llevar una por partida.")
	var fila := _fila()
	for clave: String in progreso.ventajas():
		var carta := _carta_de_ventaja(fila, clave)
		carta.pressed.connect(func() -> void: nueva.emit(clave))
	var abajo := _fila()
	_boton(abajo, "Volver", mostrar_principal)
	_boton(abajo, "Sin ventaja", func() -> void: nueva.emit(""))


func mostrar_coleccion() -> void:
	_empezar_pantalla("Colección", "Ganas %d de ámbar por ronda ganada y %d más por derrotar al jefe, aunque pierdas la partida." % [
		progreso.reglas.ambar_por_ronda_ganada, progreso.reglas.ambar_por_jefe])
	_centrada("%d de ámbar" % progreso.ambar, 24, AMBAR)
	_centrada("Bichos: al desbloquearlos salen en tu tienda", 17)
	var fila := _fila()
	for tipo: String in progreso.reglas.bichos:
		_carta_de_bicho(fila, tipo)
	_centrada("Ventajas: eliges una al empezar cada partida", 17)
	fila = _fila()
	for clave: String in progreso.reglas.ventajas:
		var carta := _carta_de_ventaja(fila, clave)
		_poner_precio(carta, clave)
	var abajo := _fila()
	_boton(abajo, "Volver", mostrar_principal)
	_boton_con_aviso(abajo, "Desbloquear todo (para probar)", "¿Todo gratis? Pulsa otra vez", desbloquear_todo.emit)
	_boton(abajo, "Probar el titán Hércules", probar_jefe.emit)
	_boton_con_aviso(abajo, "Borrar el progreso", "¿Borrar todo? Pulsa otra vez", borrar_progreso.emit)
	_centrada("Lo que desbloquees vale para las partidas nuevas, no para la que tengas a medias.", 14, Interfaz.TEXTO_SUAVE)


# --- Cartas -------------------------------------------------------------------------------------

func _fila() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 14)
	_columna.add_child(fila)
	return fila


func _carta(fila: Node, tamano: Vector2) -> Button:
	var carta := Button.new()
	carta.custom_minimum_size = tamano
	carta.focus_mode = Control.FOCUS_NONE
	carta.add_theme_stylebox_override("normal", Interfaz._caja(Interfaz.FONDO_CLARO, Interfaz.BORDE, 12, 2))
	carta.add_theme_stylebox_override("hover", Interfaz._caja(Color("3a372f"), AMBAR, 12, 2))
	carta.pressed.connect(_interfaz.pulsado.emit)
	fila.add_child(carta)
	return carta


func _carta_de_ventaja(fila: Node, clave: String) -> Button:
	var datos: Dictionary = progreso.reglas.ventajas[clave]
	var carta := _carta(fila, Vector2(290, 150))
	var dentro := VBoxContainer.new()
	dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carta.add_child(dentro)
	_interfaz._etiqueta(dentro, datos.nombre, 20)
	_interfaz._etiqueta(dentro, datos.texto, 16, Interfaz.TEXTO_SUAVE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return carta


func _carta_de_bicho(fila: Node, tipo: String) -> void:
	var u: Dictionary = _interfaz.partida.unidades[tipo]
	var carta := _carta(fila, Vector2(ANCHO_BICHO, 214))
	_interfaz._etiqueta(carta, u.nombre, 18).position = Vector2(12, 8)
	_interfaz._etiqueta(carta, _interfaz._clases(u), 13, Interfaz.TEXTO_SUAVE).position = Vector2(12, 33)
	_interfaz._etiqueta(carta, str(u.precio), 24, Interfaz.ORO).position = Vector2(ANCHO_BICHO - 28, 2)
	var foto := TextureRect.new()
	foto.texture = _interfaz.retratos.de(tipo)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.position = Vector2(ANCHO_BICHO / 2.0 - 60, 54)
	foto.size = Vector2(120, 120)
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carta.add_child(foto)
	carta.mouse_entered.connect(_interfaz.mostrar_unidad.bind(tipo, 1))
	carta.mouse_exited.connect(_interfaz.ocultar_ficha)
	_poner_precio(carta, tipo)


func _poner_precio(carta: Button, clave: String) -> void:
	var precio := progreso.precio(clave)
	var suyo := progreso.desbloqueados.has(clave)
	var llega := progreso.ambar >= precio
	var texto := ("Desbloqueada" if progreso.reglas.ventajas.has(clave) else "Desbloqueado") if suyo else ("Desbloquear: %d de ámbar" if llega else "Cuesta %d de ámbar") % precio
	var pie := _interfaz._etiqueta(carta, texto, 15, Interfaz.BIEN if suyo else (AMBAR if llega else Interfaz.TEXTO_SUAVE))
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pie.position += Vector2(12, -8)
	if suyo:
		carta.add_theme_stylebox_override("normal", Interfaz._caja(Color("26301f"), Interfaz.BIEN, 12, 2))
	else:
		carta.pressed.connect(func() -> void: desbloquear.emit(clave))
