class_name Interfaz
extends CanvasLayer
## Todo lo que es 2D: marcador, sinergias, tienda, banquillo, ficha, resumen y opciones.
## No decide nada: avisa con señales y pinta lo que hay en la Partida.

signal pelear
signal cambiar_ofertas
signal comprar(oferta: int)
signal coger_del_banquillo(id: int)
signal seguir
signal elegir_mejora(cual: String)
signal elegir_camino(sitio: int)
signal nueva_partida
signal ir_al_menu
signal velocidad_cambiada(veces: int)
signal opcion_cambiada
signal medir
## Se ha pulsado un botón corriente; para que suene.
signal pulsado

const ANCHO_CARTA := 226
const ALTO_CARTA := 152
const FONDO := Color("1b1a17")
const FONDO_CLARO := Color("2a2823")
const BORDE := Color("4a4538")
const TEXTO := Color("ece4d2")
const TEXTO_SUAVE := Color("a89f8b")
const ORO := Color("f2c14e")
const BIEN := Color("8fce5a")
const MAL := Color("ff6b57")
const DANO := Color("f0934a")
const AGUANTE := Color("6fb3e0")
const ANCHO_BARRA := 84
const POR_PRECIO: Array[Color] = [Color("8d8778"), Color("5aa06a"), Color("4f8fd8")]
const REINICIAR := "Empezar de nuevo"
const CARGA := {
	"tiempo": "con el tiempo", "atacar": "al atacar", "dano": "al recibir daño", "baja": "cuando cae una compañera",
}

var partida: Partida
## El que enseña el botón «Último combate», y su ronda. Null si aún no ha habido ninguno desde que se abrió la partida.
var ultimo_combate: Combate
var ultima_ronda := 0
var retratos := Retratos.new()
var habilidades := DatosJuego.habilidades()

var barras := Barras.new()
var menu := Menu.new(self)
var guia := Guia.new(self)
var color_mio := ColorPickerButton.new()
var color_rival := ColorPickerButton.new()
var marca := OptionButton.new()
var estilo := OptionButton.new()
var vida := OptionButton.new()
var detallados := CheckButton.new()
var plantas := CheckButton.new()
var fondo_vivo := CheckButton.new()
var destellos := CheckButton.new()
var sangre := OptionButton.new()
var volumen_musica := HSlider.new()
var volumen_efectos := HSlider.new()

var _raiz := Control.new()
var _lado := VBoxContainer.new()  # marcador y sinergias
var _marcador := RichTextLabel.new()
var _sinergias := VBoxContainer.new()
var _panel_inferior := PanelContainer.new()
var _banquillo := HBoxContainer.new()
var _tienda := HBoxContainer.new()
var _zona_tienda := Control.new()
var _vender := PanelContainer.new()
var _texto_vender := Label.new()
var _boton_ofertas: Button
var _boton_pelear: Button
var _boton_ultimo: Button
var _boton_mapa: Button
var _eligiendo := false  # lo que hay en la ventana es el mapa, para elegir
var _colores_del_ultimo: Array[Color] = []
var _ficha := PanelContainer.new()
var _texto_ficha := RichTextLabel.new()
var _aviso := Label.new()
var _controles_combate := HBoxContainer.new()
var _botones_velocidad: Array[Button] = []
var _ventana := PanelContainer.new()
var _opciones := PanelContainer.new()
var _arrastrado := TextureRect.new()
var _movimiento_aviso: Tween
var _boton_reiniciar: Button
var _boton_menu: Button


func _ready() -> void:
	add_child(retratos)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.theme = _tema()
	add_child(_raiz)
	barras.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	barras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(barras)
	_crear_marcador()
	_crear_inferior()
	_crear_ficha()
	_crear_controles_combate()
	_crear_aviso()
	_crear_opciones()
	_crear_ventana()
	_raiz.add_child(guia)
	_raiz.add_child(menu)
	_arrastrado.size = Vector2(84, 84)
	_arrastrado.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrastrado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrastrado.visible = false
	_raiz.add_child(_arrastrado)


# --- Aspecto ------------------------------------------------------------------------------------

static func _caja(fondo: Color, borde := BORDE, margen := 12.0, grosor := 1) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fondo
	c.border_color = borde
	c.set_border_width_all(grosor)
	c.set_corner_radius_all(6)
	c.set_content_margin_all(margen)
	return c


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 17
	t.set_stylebox("panel", "PanelContainer", _caja(Color(FONDO, 0.94)))
	for tipo: String in ["Button", "OptionButton"]:
		t.set_stylebox("normal", tipo, _caja(FONDO_CLARO, BORDE, 9))
		t.set_stylebox("hover", tipo, _caja(Color("3a372f"), Color("7a7058"), 9))
		t.set_stylebox("pressed", tipo, _caja(Color("4a4536"), ORO, 9))
		t.set_stylebox("disabled", tipo, _caja(Color("201f1b"), Color("322f28"), 9))
		t.set_stylebox("focus", tipo, StyleBoxEmpty.new())
		t.set_color("font_color", tipo, TEXTO)
		t.set_color("font_disabled_color", tipo, Color("6d6656"))
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("default_color", "RichTextLabel", TEXTO)
	return t


func _boton(padre: Node, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(pulsado.emit)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _etiqueta(padre: Node, texto: String, tamano := 17, color := TEXTO) -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	padre.add_child(e)
	return e


## "El muro" -> "al muro"; "La corte" -> "a la corte".
static func a_quien(nombre: String) -> String:
	return ("a " + nombre[0].to_lower() + nombre.substr(1)).replace("a el ", "al ")


static func _vaciar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()


static func _tono(color: Color, texto: Variant) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), texto]


# --- Construcción -------------------------------------------------------------------------------

func _crear_marcador() -> void:
	_lado.position = Vector2(14, 14)
	_lado.custom_minimum_size.x = 292
	_lado.add_theme_constant_override("separation", 10)
	_lado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_lado)
	var panel := PanelContainer.new()
	_lado.add_child(panel)
	_marcador.bbcode_enabled = true
	_marcador.fit_content = true
	_marcador.scroll_active = false
	_marcador.custom_minimum_size.x = 266
	panel.add_child(_marcador)
	_marcador.mouse_entered.connect(func() -> void:
		if _panel_inferior.visible:
			mostrar_unidad(partida.rival.jefe.tipo, partida.rival.jefe.get("nivel", partida.reglas.nivel_del_jefe)))
	_marcador.mouse_exited.connect(ocultar_ficha)
	_lado.add_child(guia.globo)
	_sinergias.add_theme_constant_override("separation", 3)
	_lado.add_child(_sinergias)


func _crear_inferior() -> void:
	_panel_inferior.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel_inferior.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel_inferior.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel_inferior.offset_bottom = -8
	_raiz.add_child(_panel_inferior)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	_panel_inferior.add_child(fila)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	fila.add_child(columna)
	_banquillo.add_theme_constant_override("separation", 6)
	columna.add_child(_banquillo)
	columna.add_child(_zona_tienda)
	_zona_tienda.custom_minimum_size = Vector2(5 * ANCHO_CARTA + 4 * 8, ALTO_CARTA)
	_tienda.add_theme_constant_override("separation", 8)
	_zona_tienda.add_child(_tienda)
	_vender.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vender.add_theme_stylebox_override("panel", _caja(Color("3a2a16"), ORO, 12, 2))
	_vender.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vender.visible = false
	_texto_vender.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_vender.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto_vender.add_theme_font_size_override("font_size", 22)
	_vender.add_child(_texto_vender)
	_zona_tienda.add_child(_vender)

	var acciones := VBoxContainer.new()
	acciones.custom_minimum_size.x = 170
	acciones.add_theme_constant_override("separation", 8)
	fila.add_child(acciones)
	_boton_pelear = _boton(acciones, "PELEAR", func() -> void: pelear.emit())
	_boton_pelear.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_boton_pelear.add_theme_font_size_override("font_size", 26)
	_boton_pelear.add_theme_stylebox_override("normal", _caja(Color("7c3a1c"), Color("d9772f"), 9, 2))
	_boton_pelear.add_theme_stylebox_override("hover", _caja(Color("99491f"), Color("ffa256"), 9, 2))
	_boton_ofertas = _boton(acciones, "", func() -> void: cambiar_ofertas.emit())
	_boton_ofertas.custom_minimum_size.y = 62
	_boton_mapa = _boton(acciones, "Mapa", _consultar_mapa)
	_boton_ultimo = _boton(acciones, "Último combate", _mostrar_ultimo_combate)


func _crear_ficha() -> void:
	_ficha.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_ficha.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ficha.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ficha.offset_right = -14
	_ficha.offset_top = -120
	_ficha.offset_bottom = -120
	_ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ficha.visible = false
	_raiz.add_child(_ficha)
	_texto_ficha.bbcode_enabled = true
	_texto_ficha.fit_content = true
	_texto_ficha.scroll_active = false
	_texto_ficha.custom_minimum_size.x = 270
	_texto_ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ficha.add_child(_texto_ficha)


func _crear_controles_combate() -> void:
	_controles_combate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_controles_combate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_controles_combate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_controles_combate.offset_bottom = -14
	_raiz.add_child(_controles_combate)
	for veces: int in [0, 1, 2, 4]:
		var b := _boton(_controles_combate, "Pausa" if veces == 0 else "x%d" % veces,
			func() -> void: velocidad_cambiada.emit(veces))
		b.toggle_mode = true
		b.set_meta("veces", veces)
		b.custom_minimum_size.x = 72
		_botones_velocidad.append(b)


func _crear_aviso() -> void:
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.offset_top = 18
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 23)
	_aviso.add_theme_constant_override("outline_size", 9)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_aviso)


func _crear_ventana() -> void:
	_ventana.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_ventana.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ventana.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ventana.add_theme_stylebox_override("panel", _caja(Color(FONDO, 0.97), BORDE, 26))
	_ventana.visible = false
	_raiz.add_child(_ventana)


func _crear_opciones() -> void:
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	columna.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	columna.offset_right = -14
	columna.offset_top = 14
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(columna)
	var abrir := _boton(columna, "Opciones", func() -> void:
		_opciones.visible = not _opciones.visible
		_boton_reiniciar.text = REINICIAR)
	abrir.size_flags_horizontal = Control.SIZE_SHRINK_END
	_opciones.visible = false
	columna.add_child(_opciones)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.add_theme_constant_override("v_separation", 8)
	_opciones.add_child(rejilla)
	for par: Array in [["Tu color", color_mio], ["Color del rival", color_rival]]:
		_etiqueta(rejilla, par[0])
		par[1].edit_alpha = false
		par[1].custom_minimum_size = Vector2(150, 34)
		par[1].color_changed.connect(func(_c: Color) -> void: opcion_cambiada.emit())
		rejilla.add_child(par[1])
	_etiqueta(rejilla, "Marca del bando")
	for texto: String in ["Círculo", "Suelo iluminado", "Contorno", "Cuerpo teñido"]:
		marca.add_item(texto)
	rejilla.add_child(marca)
	_etiqueta(rejilla, "Estilo")
	for texto: String in ["Estilizado", "Realista"]:
		estilo.add_item(texto)
	rejilla.add_child(estilo)
	_etiqueta(rejilla, "Barras de vida")
	for texto: String in ["Al recibir daño", "Siempre", "Por escuadrón"]:
		vida.add_item(texto)
	rejilla.add_child(vida)
	_etiqueta(rejilla, "Bichos detallados")
	rejilla.add_child(detallados)
	_etiqueta(rejilla, "Hierba y flores")
	rejilla.add_child(plantas)
	_etiqueta(rejilla, "Vida en la pradera")
	rejilla.add_child(fondo_vivo)
	_etiqueta(rejilla, "Chispas, polvo y temblor")
	rejilla.add_child(destellos)
	_etiqueta(rejilla, "Sangre")
	for texto: String in ["Roja", "Verde, de insecto", "Sin sangre"]:
		sangre.add_item(texto)
	rejilla.add_child(sangre)
	for par: Array in [["Música", volumen_musica], ["Efectos de sonido", volumen_efectos]]:
		_etiqueta(rejilla, par[0])
		var barra: HSlider = par[1]
		barra.custom_minimum_size = Vector2(150, 24)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.focus_mode = Control.FOCUS_NONE
		barra.step = 5
		barra.value_changed.connect(func(_v: float) -> void: opcion_cambiada.emit())
		rejilla.add_child(barra)
	# Sin foco: si no, tras tocar una opción, el espacio la cambiaría en vez de pausar.
	for control: Control in [color_mio, color_rival, marca, estilo, vida, detallados, plantas, fondo_vivo, destellos, sangre]:
		control.focus_mode = Control.FOCUS_NONE
	volumen_efectos.drag_ended.connect(func(_cambia: bool) -> void: pulsado.emit())
	marca.item_selected.connect(func(_n: int) -> void: opcion_cambiada.emit())
	estilo.item_selected.connect(func(_n: int) -> void: opcion_cambiada.emit())
	vida.item_selected.connect(func(_n: int) -> void: opcion_cambiada.emit())
	sangre.item_selected.connect(func(_n: int) -> void: opcion_cambiada.emit())
	detallados.toggled.connect(func(_si: bool) -> void: opcion_cambiada.emit())
	plantas.toggled.connect(func(_si: bool) -> void: opcion_cambiada.emit())
	fondo_vivo.toggled.connect(func(_si: bool) -> void: opcion_cambiada.emit())
	destellos.toggled.connect(func(_si: bool) -> void: opcion_cambiada.emit())
	_boton(rejilla, "Medir mi PC", func() -> void: medir.emit())
	_boton_reiniciar = _boton(rejilla, REINICIAR, func() -> void:
		if _boton_reiniciar.text == REINICIAR:
			_boton_reiniciar.text = "¿Seguro? Pulsa otra vez"
			return
		_boton_reiniciar.text = REINICIAR
		_opciones.visible = false
		nueva_partida.emit())
	_boton_menu = _boton(rejilla, "Menú principal", func() -> void:
		_opciones.visible = false
		ir_al_menu.emit())


# --- Pintar -------------------------------------------------------------------------------------

## Con el menú delante solo quedan las opciones.
func mostrar_menu() -> void:
	_panel_inferior.visible = false
	_controles_combate.visible = false
	_ventana.visible = false
	_ficha.visible = false
	_con_partida(false)
	avisar("")
	menu.mostrar_principal()


func _con_partida(si: bool) -> void:
	_lado.visible = si
	_boton_reiniciar.visible = si
	_boton_menu.visible = si


func mostrar_preparacion() -> void:
	_con_partida(true)
	menu.visible = false
	_panel_inferior.visible = true
	_controles_combate.visible = false
	_ventana.visible = false
	refrescar()


## Se está comprando y colocando, sin ninguna ventana delante.
func preparando() -> bool:
	return _panel_inferior.visible and not _ventana.visible


## Tiene delante el mapa y le toca decidir.
func eligiendo_camino() -> bool:
	return _eligiendo and _ventana.visible and not menu.visible


func mostrar_combate(veces: int) -> void:
	_con_partida(true)
	menu.visible = false
	_ventana.visible = false
	_panel_inferior.visible = false
	_controles_combate.visible = true
	_ficha.visible = false
	marcar_velocidad(veces)


func marcar_velocidad(veces: int) -> void:
	for b in _botones_velocidad:
		b.set_pressed_no_signal(b.get_meta("veces") == veces)


func refrescar() -> void:
	var p := partida
	_marcador.text = "[font_size=22]Ronda %d de %d[/font_size]\n%s\n%s   %s\n%s" % [
		p.ronda, p.rondas_totales(),
		_datos_del_rival(),
		_tono(ORO, "[font_size=24]%d de oro[/font_size]" % p.oro),
		_tono(MAL if p.vidas == 1 else TEXTO, "%d %s" % [p.vidas, "vida" if p.vidas == 1 else "vidas"]),
		_tono(TEXTO_SUAVE, "Escuadrones: %d de %d" % [p.en_tablero().size(), p.maximo_en_tablero()])]
	if not p.toca_elegir and p.parada() != "combate":
		_marcador.text += "\n" + _tono(VistaMapa.COLORES[p.parada()], VistaMapa.NOMBRES[p.parada()]) \
			+ "[font_size=14]\n%s[/font_size]" % _tono(TEXTO_SUAVE, VistaMapa.texto(p.parada(), p.reglas))
	_pintar_sinergias()
	_pintar_banquillo()
	_pintar_tienda()
	var cambio := p.precio_de_cambio()
	_boton_ofertas.text = "Cambiar ofertas\n" + ("%d de oro" % cambio if cambio > 0 else "Gratis")
	_boton_ofertas.disabled = p.oro < cambio
	_boton_ultimo.visible = ultimo_combate != null
	_boton_pelear.text = "PELEAR" if p.hay_combate() else "SEGUIR"
	_boton_pelear.disabled = p.hay_combate() and p.en_tablero().is_empty()


## Quién es, qué sinergias tiene activas y qué mejoras ha elegido.
func _datos_del_rival() -> String:
	var rival := partida.rival
	var texto := _tono(MAL, "JEFE: " + rival.jefe.nombre) if partida.es_final() else _tono(TEXTO, "Rival: " + rival.nombre)
	if not partida.es_final():
		texto += "\n[font_size=14]%s[/font_size]" % _tono(TEXTO_SUAVE, "Su jefe: " + rival.jefe.nombre)
	var cuenta := rival.mis_sinergias()
	var activas: Array[String] = []
	for clave: String in cuenta:
		if cuenta[clave].nivel > 0:
			activas.append("%s %d" % [rival.sinergias[clave].nombre, cuenta[clave].cuantas])
	if not activas.is_empty():
		texto += "\n[font_size=14]%s[/font_size]" % _tono(ORO, " · ".join(activas))
	if not rival.mis_mejoras.is_empty():
		texto += "\n[font_size=14]%s[/font_size]" % _tono(Color("cdb4f5"), " · ".join(
			rival.mis_mejoras.map(func(cual: String) -> String: return rival.mejoras[cual].nombre)))
	if not rival.respuestas.is_empty():
		texto += "\n[font_size=14]%s[/font_size]" % _tono(MAL.lightened(0.3), "Te ha visto y trae: " + ", ".join(
			rival.respuestas.map(func(tipo: String) -> String: return rival.unidades[tipo].nombre)))
	return texto


func _pintar_sinergias() -> void:
	_vaciar(_sinergias)
	var cuenta := partida.mis_sinergias()
	var claves := cuenta.keys()
	claves.sort_custom(func(a: String, b: String) -> bool:
		return cuenta[a].nivel * 10 + cuenta[a].cuantas > cuenta[b].nivel * 10 + cuenta[b].cuantas)
	for clave: String in claves:
		var datos: Dictionary = partida.sinergias[clave]
		var nivel: int = cuenta[clave].nivel
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _caja(Color(FONDO, 0.9), ORO if nivel > 0 else Color("322f28"), 5))
		_sinergias.add_child(panel)
		var texto := RichTextLabel.new()
		texto.bbcode_enabled = true
		texto.fit_content = true
		texto.scroll_active = false
		texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texto.add_theme_font_size_override("normal_font_size", 15)
		var siguiente: int = datos.umbrales[mini(nivel, datos.umbrales.size() - 1)]
		texto.text = _tono(ORO if nivel > 0 else TEXTO_SUAVE, "%s  %d/%d" % [datos.nombre, cuenta[clave].cuantas, siguiente])
		panel.add_child(texto)
		panel.mouse_entered.connect(_mostrar_sinergia.bind(clave))
		panel.mouse_exited.connect(ocultar_ficha)
	if partida.ventaja != "":
		var suya: Dictionary = DatosJuego.progreso().ventajas[partida.ventaja]
		_cinta(suya.nombre, "Ventaja", suya.texto, Color("33230f", 0.94), Menu.AMBAR)
	for cual in partida.mis_mejoras:
		var mejora: Dictionary = partida.mejoras[cual]
		_cinta(mejora.nombre, "Mejora", mejora.texto, Color("2c2140", 0.94), Color("a582e0"))


## Una mejora o una ventaja en la lista de la izquierda, con su explicación al pasar el ratón.
func _cinta(nombre: String, que_es: String, texto: String, fondo: Color, color: Color) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _caja(fondo, color, 5))
	_sinergias.add_child(panel)
	_etiqueta(panel, nombre, 15, color.lightened(0.4)).mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.mouse_entered.connect(func() -> void:
		_poner_ficha("[font_size=21]%s[/font_size]\n%s\n\n%s" % [nombre, _tono(TEXTO_SUAVE, que_es), texto]))
	panel.mouse_exited.connect(ocultar_ficha)


func _pintar_banquillo() -> void:
	_vaciar(_banquillo)
	for hueco: int in partida.reglas.banquillo:
		var e := partida.en_hueco(hueco)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(80, 80)
		panel.add_theme_stylebox_override("panel", _caja(Color("141310"), BORDE, 3))
		_banquillo.add_child(panel)
		if e.is_empty():
			continue
		var foto := TextureRect.new()
		foto.texture = retratos.de(e.tipo)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(foto)
		var nivel := _etiqueta(panel, "Nv %d" % e.nivel, 14, ORO if e.nivel > 1 else TEXTO_SUAVE)
		nivel.size_flags_vertical = Control.SIZE_SHRINK_END
		nivel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.gui_input.connect(func(evento: InputEvent) -> void:
			if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
				coger_del_banquillo.emit(e.id))
		panel.mouse_entered.connect(mostrar_unidad.bind(e.tipo, e.nivel))
		panel.mouse_exited.connect(ocultar_ficha)
	var ayuda := _etiqueta(_banquillo,
		"Banquillo. Arrastra los escuadrones a tu mitad del tablero.\nTres iguales se funden en uno de nivel superior.", 14, TEXTO_SUAVE)
	ayuda.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _pintar_tienda() -> void:
	_vaciar(_tienda)
	for n in partida.tienda.size():
		var tipo := partida.tienda[n]
		var carta := Button.new()
		carta.custom_minimum_size = Vector2(ANCHO_CARTA, ALTO_CARTA)
		carta.focus_mode = Control.FOCUS_NONE
		_tienda.add_child(carta)
		if tipo == "":
			carta.disabled = true
			carta.text = "Comprada"
			continue
		var u: Dictionary = partida.unidades[tipo]
		var color := POR_PRECIO[u.precio - 1]
		var nivel := partida.nivel_de_oferta()
		var precio := partida.precio_de_oferta(tipo)
		carta.add_theme_stylebox_override("normal", _caja(FONDO_CLARO, color, 8, 2))
		carta.add_theme_stylebox_override("hover", _caja(Color("3a372f"), color.lightened(0.3), 8, 2))
		if partida.oro < precio:
			carta.modulate = Color(1, 1, 1, 0.45)
		var foto := TextureRect.new()
		foto.texture = retratos.de(tipo)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.position = Vector2(2, 42)
		foto.size = Vector2(88, 88)
		foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carta.add_child(foto)
		_etiqueta(carta, u.nombre, 15).position = Vector2(10, 5)
		_etiqueta(carta, str(precio), 24, ORO).position = Vector2(ANCHO_CARTA - 26, 0)
		_etiqueta(carta, _clases(u), 12, TEXTO_SUAVE).position = Vector2(10, 25)
		if nivel > 1:
			_etiqueta(carta, "Nivel %d" % nivel, 13, ORO).position = Vector2(8, 41)
		var y := 45
		for dato: Array in _estadisticas(u, nivel):
			_etiqueta(carta, dato[0], 13, TEXTO_SUAVE).position = Vector2(88, y)
			_etiqueta(carta, dato[1], 13).position = Vector2(156, y)
			y += 17
		_etiqueta(carta, habilidades[u.habilidad].nombre, 14, ORO).position = Vector2(88, y + 2)
		var iguales := partida.copias(tipo, nivel)
		if iguales > 0:
			_etiqueta(carta, "Tienes %d de 3" % iguales, 12, BIEN if iguales == 2 else ORO).position = Vector2(8, y + 4)
		carta.pressed.connect(func() -> void: comprar.emit(n))
		carta.mouse_entered.connect(mostrar_unidad.bind(tipo, nivel))
		carta.mouse_exited.connect(ocultar_ficha)


func _clases(u: Dictionary) -> String:
	return partida.sinergias[u.familia].nombre + (" · " + partida.sinergias[u.rol].nombre if u.rol != "" else "")


## Pares [nombre, valor], iguales en la carta y en la ficha.
func _estadisticas(u: Dictionary, nivel: int) -> Array[Array]:
	var por_nivel: int = Combate.POR_NIVEL[nivel - 1]
	var vida_bicho: int = u.vida * por_nivel / 100
	var golpes := "%.1f" % (float(Combate.PASOS_POR_SEGUNDO) / u.espera)
	return [
		["Vida", str(vida_bicho) if u.bichos == 1 else "%d × %d" % [u.bichos, vida_bicho]],
		["Daño", "%d%s" % [u.dano * por_nivel / 100, " (zona)" if u.area > 0 else ""]],
		["Ataque", golpes.replace(".", ",") + " por s"],
		["Armadura", str(u.armadura * por_nivel / 100)],
		["Alcance", "a distancia" if u.alcance > 2000 else "cerca"],
	]


func _tamano(u: Dictionary) -> String:
	return "1 bicho" if u.bichos == 1 else "%d bichos" % u.bichos


# --- Ficha --------------------------------------------------------------------------------------

func mostrar_unidad(tipo: String, nivel: int) -> void:
	var u: Dictionary = partida.unidades[tipo]
	var h: Dictionary = habilidades[u.habilidad]
	var texto := "[font_size=21]%s[/font_size]  %s\n" % [u.nombre, _tono(MAL, "Jefe") if u.has("segunda") else _tono(ORO, "nivel %d" % nivel)]
	texto += _tono(TEXTO_SUAVE, "%s · %s\n\n" % [_tamano(u), _clases(u)])
	for dato in _estadisticas(u, nivel):
		texto += "%s  %s\n" % [_tono(TEXTO_SUAVE, dato[0]), dato[1]]
	texto += "\n"
	texto += "%s\n%s" % [_tono(ORO, h.nombre), h.texto]
	if not u.has("segunda"):
		texto += "\n" + _tono(TEXTO_SUAVE, "Se carga %s." % CARGA[h.carga])
	if u.has("segunda"):
		var despues: Dictionary = habilidades[u.segunda.habilidad]
		texto += "\n%s\n%s\n\n%s" % [_tono(ORO, "A media vida: " + despues.nombre), despues.texto, _tono(BIEN, u.consejo)]
	elif not partida.disponibles.has(tipo):
		texto += "\n\n" + _tono(Menu.AMBAR, "No sale en tu tienda: se desbloquea en la Colección.")
	_poner_ficha(texto)


func _mostrar_sinergia(clave: String) -> void:
	var datos: Dictionary = partida.sinergias[clave]
	var texto := "[font_size=21]%s[/font_size]\n" % datos.nombre
	for n: int in datos.umbrales.size():
		texto += "\n%s %s\n" % [_tono(ORO, "%d distintas:" % datos.umbrales[n]), datos.textos[n]]
	texto += "\n" + _tono(TEXTO_SUAVE, "Las unidades:")
	for tipo: String in partida.unidades:
		if partida.unidades[tipo][datos.campo] == clave and not partida.unidades[tipo].has("segunda"):
			texto += "\n" + partida.unidades[tipo].nombre
			if not partida.disponibles.has(tipo):
				texto += _tono(Menu.AMBAR, " (sin desbloquear)")
	_poner_ficha(texto)


func _poner_ficha(texto: String) -> void:
	_texto_ficha.text = texto
	_ficha.visible = true
	_ficha.reset_size()


func ocultar_ficha() -> void:
	_ficha.visible = false


# --- Avisos y arrastre --------------------------------------------------------------------------

func avisar(texto: String, color := TEXTO, segundos := 2.5) -> void:
	if _movimiento_aviso != null:
		_movimiento_aviso.kill()
	_aviso.text = texto
	_aviso.modulate = color
	if segundos > 0.0:
		_movimiento_aviso = create_tween()
		_movimiento_aviso.tween_interval(segundos)
		_movimiento_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.4)


## e: el escuadrón que se arrastra, o {} al soltarlo. con_foto: cuando no se ve en el tablero.
func arrastrar(e: Dictionary, raton: Vector2, con_foto: bool) -> void:
	_vender.visible = not e.is_empty()
	_tienda.visible = e.is_empty()
	_arrastrado.visible = not e.is_empty() and con_foto
	if e.is_empty():
		return
	_ficha.visible = false
	_texto_vender.text = "Suelta aquí para vender por %d de oro" % partida.precio_de_venta(e)
	_arrastrado.texture = retratos.de(e.tipo)
	_arrastrado.position = raton - _arrastrado.size / 2.0


func sobre_vender(raton: Vector2) -> bool:
	return _zona_tienda.get_global_rect().has_point(raton)


func sobre_panel(raton: Vector2) -> bool:
	return _panel_inferior.visible and _panel_inferior.get_global_rect().has_point(raton)


func sobre_opciones(raton: Vector2) -> bool:
	return _opciones.visible and _opciones.get_global_rect().has_point(raton)


## Hueco del banquillo bajo el ratón, o -1.
func hueco_en(raton: Vector2) -> int:
	for n: int in partida.reglas.banquillo:
		if _banquillo.get_child(n).get_global_rect().has_point(raton):
			return n
	return -1


# --- Mejoras ---

func mostrar_mejoras() -> void:
	_eligiendo = false
	_con_partida(true)
	menu.visible = false
	_vaciar(_ventana)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 18)
	_ventana.add_child(columna)
	_etiqueta(columna, "Elige una mejora", 32).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta(columna, "Te dura toda la partida.", 18, TEXTO_SUAVE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	columna.add_child(fila)
	for cual in partida.mejoras_ofrecidas:
		var mejora: Dictionary = partida.mejoras[cual]
		var carta := Button.new()
		carta.custom_minimum_size = Vector2(280, 200)
		carta.focus_mode = Control.FOCUS_NONE
		carta.add_theme_stylebox_override("normal", _caja(Color("2c2140"), Color("a582e0"), 16, 2))
		carta.add_theme_stylebox_override("hover", _caja(Color("3d2e59"), Color("cdb4f5"), 16, 2))
		carta.pressed.connect(func() -> void: elegir_mejora.emit(cual))
		fila.add_child(carta)
		var dentro := VBoxContainer.new()
		dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
		dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dentro.add_theme_constant_override("separation", 12)
		carta.add_child(dentro)
		_etiqueta(dentro, mejora.nombre, 22, Color("cdb4f5"))
		var texto := _etiqueta(dentro, mejora.texto, 17)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ventana.visible = true
	_ventana.reset_size()


# --- Mapa ---------------------------------------------------------------------------------------

## Para elegir por dónde se sigue, o solo para mirarlo.
func mostrar_mapa() -> void:
	var elige := partida.toca_elegir
	_eligiendo = elige
	_con_partida(true)
	menu.visible = false
	_controles_combate.visible = false
	_ficha.visible = false
	if elige:
		_panel_inferior.visible = false
	_vaciar(_ventana)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	_ventana.add_child(columna)
	_etiqueta(columna, "Ronda %d: elige por dónde sigues" % partida.ronda if elige else "Tu camino hasta el jefe", 30) \
		.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mapa := VistaMapa.new(self, partida)
	mapa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mapa.elegido.connect(elegir_camino.emit)
	columna.add_child(mapa)
	var leyenda := HBoxContainer.new()
	leyenda.add_theme_constant_override("separation", 12)
	columna.add_child(leyenda)
	for cual: String in ["combate", "dificil", "tienda", "descanso"]:
		var fila := HBoxContainer.new()
		fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		leyenda.add_child(fila)
		var dibujo := Control.new()
		dibujo.custom_minimum_size = Vector2(34, 34)
		dibujo.draw.connect(func() -> void: VistaMapa.dibujar(dibujo, cual, Vector2(15, 15), 11))
		fila.add_child(dibujo)
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_theme_constant_override("separation", 2)
		fila.add_child(textos)
		_etiqueta(textos, VistaMapa.NOMBRES[cual], 16, VistaMapa.COLORES[cual])
		var texto := _etiqueta(textos, VistaMapa.texto(cual, partida.reglas), 14, TEXTO_SUAVE)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.custom_minimum_size.x = 180
	if not elige:
		_boton(columna, "Volver", func() -> void: _ventana.visible = false).custom_minimum_size.y = 46
	_ventana.visible = true
	_ventana.reset_size()


func _consultar_mapa() -> void:
	if _ventana.visible:
		_ventana.visible = false
	else:
		mostrar_mapa()


# --- Resumen ------------------------------------------------------------------------------------

## ambar: el ganado con la partida, si ha terminado.
## ronda: la de ese combate; la partida ya puede ir por la siguiente.
## dificil: si era un combate difícil.
func mostrar_resumen(combate: Combate, colores: Array[Color], ronda: int, ambar := 0, dificil := false) -> void:
	_eligiendo = false
	_vaciar(_ventana)
	_controles_combate.visible = false
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	_ventana.add_child(columna)
	var titulo := ""
	var color := TEXTO
	var debajo := ""
	var premio := ""
	match combate.ganador:
		Combate.AZUL:
			titulo = "Ganas el combate"
			color = BIEN
			if dificil:
				titulo = "Ganas el combate difícil"
				premio = "Premio: %d de oro y %d de ámbar más." % [partida.reglas.premio_dificil, menu.progreso.reglas.ambar_por_dificil]
		Combate.ROJO:
			titulo = "Pierdes el combate"
			color = MAL
			debajo = "Pierdes una vida."
		_:
			titulo = "Empate"
			debajo = "No pierdes vida."
	if partida.final == Partida.Final.VICTORIA:
		titulo = "¡Has ganado la partida!"
		debajo = "Has derrotado %s." % a_quien(partida.rival.nombre)
	elif partida.final == Partida.Final.DERROTA:
		titulo = "Fin de la partida"
		debajo = "Has llegado a la ronda %d de %d." % [partida.ronda, partida.rondas_totales()]
		if partida.es_final():
			debajo = "Has llegado hasta el jefe. Esa ronda hay que ganarla, aunque te queden vidas."
	elif debajo != "":
		debajo += " Te %s." % ("queda 1" if partida.vidas == 1 else "quedan %d" % partida.vidas)
	_etiqueta(columna, titulo, 32, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if debajo != "":
		_etiqueta(columna, debajo, 18, TEXTO_SUAVE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if premio != "":
		_etiqueta(columna, premio, 18, ORO).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_analisis(columna, combate, colores)
	ultimo_combate = combate
	ultima_ronda = ronda
	_colores_del_ultimo = colores.duplicate()
	var final := partida.final != Partida.Final.JUGANDO
	if final:
		_etiqueta(columna, "Ganas %d de ámbar. Tienes %d para desbloquear bichos y ventajas." % [ambar, menu.progreso.ambar], 18,
			Menu.AMBAR).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := _boton(columna, "Ir al menú" if final else "Siguiente ronda (+%d de oro)" % partida.oro_por_ronda(),
		func() -> void: (ir_al_menu if final else seguir).emit())
	b.custom_minimum_size.y = 52
	_ventana.visible = true
	_ventana.reset_size()


## El mismo análisis, mientras se compra.
func _mostrar_ultimo_combate() -> void:
	_eligiendo = false
	if _ventana.visible:
		_ventana.visible = false
		return
	_vaciar(_ventana)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	_ventana.add_child(columna)
	_etiqueta(columna, "Combate de la ronda %d" % ultima_ronda, 28).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_analisis(columna, ultimo_combate, _colores_del_ultimo)
	_boton(columna, "Volver", func() -> void: _ventana.visible = false).custom_minimum_size.y = 46
	_ventana.visible = true
	_ventana.reset_size()


## Quién ha destacado y qué ha hecho cada escuadrón de los dos bandos, para decidir qué comprar.
func _analisis(columna: Node, combate: Combate, colores: Array[Color]) -> void:
	var destacados := HBoxContainer.new()
	destacados.add_theme_constant_override("separation", 12)
	destacados.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_child(destacados)
	_destacado(destacados, combate, Combate.AZUL, "dano_hecho", "Más daño", "del daño de tu ejército", DANO)
	_destacado(destacados, combate, Combate.AZUL, "aguantado", "Más aguante", "de lo que aguantó tu ejército", AGUANTE)
	_destacado(destacados, combate, Combate.ROJO, "dano_hecho", "El rival más peligroso", "del daño que recibiste", MAL)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 40)
	lados.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_child(lados)
	for lado in 2:
		_tabla(lados, combate, lado, colores[lado].lightened(0.3))
	_etiqueta(columna, "Aguante: vida y escudo perdidos, más lo que pararon la armadura y las esquivas. Inmovilizar, frenar o debilitar no suma.",
		13, TEXTO_SUAVE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _del_bando(combate: Combate, lado: int, campo: String) -> Array[Dictionary]:
	var suyos := combate.escuadrones.filter(func(e: Dictionary) -> bool: return e.bando == lado)
	suyos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[campo] > b[campo])
	return suyos


func _nombre_con_nivel(e: Dictionary) -> String:
	return partida.unidades[e.tipo].nombre + (" nv %d" % e.nivel if e.nivel > 1 else "")


func _destacado(padre: Node, combate: Combate, lado: int, campo: String, titulo: String, de_que: String, color: Color) -> void:
	var suyos := _del_bando(combate, lado, campo)
	if suyos.is_empty() or suyos[0][campo] == 0:
		return
	var total: int = suyos.reduce(func(suma: int, e: Dictionary) -> int: return suma + e[campo], 0)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _caja(FONDO_CLARO, color, 10))
	padre.add_child(panel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	panel.add_child(fila)
	_foto(fila, suyos[0].tipo, 72)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	fila.add_child(textos)
	_etiqueta(textos, titulo, 14, color)
	_etiqueta(textos, _nombre_con_nivel(suyos[0]), 19)
	_etiqueta(textos, "%d %% %s" % [roundi(100.0 * suyos[0][campo] / total), de_que], 13, TEXTO_SUAVE)


func _foto(padre: Node, tipo: String, lado: int) -> void:
	var foto := TextureRect.new()
	foto.texture = retratos.de(tipo)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.custom_minimum_size = Vector2(lado, lado)
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(foto)


## Un escuadrón por fila, del que más daño hizo al que menos.
func _tabla(padre: Node, combate: Combate, lado: int, color: Color) -> void:
	var rejilla := GridContainer.new()
	rejilla.columns = 5
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	padre.add_child(rejilla)
	rejilla.add_child(Control.new())
	_etiqueta(rejilla, "Tu ejército" if lado == Combate.AZUL else "Rival", 17, color)
	for titulo: String in ["Daño", "Aguante", "Quedan"]:
		_etiqueta(rejilla, titulo, 14, TEXTO_SUAVE)
	for e in _del_bando(combate, lado, "dano_hecho"):
		var quedan := combate.miembros(e).filter(func(i: int) -> bool: return combate.vida[i] > 0).size()
		_foto(rejilla, e.tipo, 34)
		_etiqueta(rejilla, _nombre_con_nivel(e), 16)
		_barra(rejilla, combate, e, "dano_hecho", DANO)
		_barra(rejilla, combate, e, "aguantado", AGUANTE)
		_etiqueta(rejilla, "%d de %d" % [quedan, e.bichos], 16, TEXTO if quedan > 0 else MAL)


## El número y una barra debajo. La misma escala para los dos bandos, para poder compararlos.
func _barra(padre: Node, combate: Combate, e: Dictionary, campo: String, color: Color) -> void:
	var mayor := 1
	for otro in combate.escuadrones:
		mayor = maxi(mayor, otro[campo])
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	columna.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	padre.add_child(columna)
	_etiqueta(columna, str(e[campo]), 15)
	var fondo := ColorRect.new()
	fondo.color = Color("141310")
	fondo.custom_minimum_size = Vector2(ANCHO_BARRA, 5)
	columna.add_child(fondo)
	var barra := ColorRect.new()
	barra.color = color
	barra.size = Vector2(ANCHO_BARRA * float(e[campo]) / mayor, 5)
	fondo.add_child(barra)
