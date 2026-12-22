extends Node3D
## Prueba técnica: ¿se distinguen 128 bichos y va fluido?

const SEGUNDOS_PASO := 1.0 / Combate.PASOS_POR_SEGUNDO
const MARCAS: Array[String] = ["Círculo", "Suelo iluminado", "Contorno", "Cuerpo teñido"]
const BARRAS: Array[String] = ["al recibir daño", "siempre", "por escuadrón"]
const ORDEN: Array[String] = ["duelo", "mezcla", "maximo", "antes_192"]

var unidades := DatosJuego.unidades()
var ejercitos := DatosJuego.ejercitos()
var escenario := "mezcla"
var semilla := 1
var con_huesos := true
var marca := VistaCombate.Marca.CONTORNO
var separados := true
var en_pausa := false

var vista := VistaCombate.new()
var camara := Camera3D.new()
var barras := Barras.new()
var medidor := Medidor.new()
var _acumulado := 0.0
var _zoom := 0.9
var _ms_combate := 0.0
var _texto := Label.new()
var _resultado := Label.new()
var _botones := VBoxContainer.new()
var _boton_modelo: Button
var _botones_marca: Array[Button] = []
var _boton_separacion: Button
var _boton_barras: Button
var _ultimo_texto := 0.0


func _ready() -> void:
	_crear_mundo()
	_crear_interfaz()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	empezar()


func _crear_mundo() -> void:
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 60)
	suelo.mesh = plano
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/suelo.gdshader")
	suelo.material_override = material
	add_child(suelo)

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -35, 0)
	sol.light_energy = 1.5
	sol.light_color = Color("fff1dc")
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 45.0
	add_child(sol)

	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = Color("14161a")
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color("a9b8d0")
	entorno.environment.ambient_light_energy = 0.7
	entorno.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(entorno)

	camara.fov = 38.0
	add_child(camara)
	_colocar_camara()
	vista.unidades = unidades
	add_child(vista)


func _colocar_camara() -> void:
	# Inclinación fija; la rueda del ratón solo acerca o aleja.
	camara.position = Vector3(0, 19.5, 16.5) * _zoom
	camara.look_at(Vector3(0, 0, 0.7 * _zoom))


func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	barras.vista = vista
	barras.camara = camara
	barras.set_anchors_preset(Control.PRESET_FULL_RECT)
	barras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(barras)

	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	capa.add_child(panel)
	panel.add_child(_texto)

	_resultado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_resultado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_resultado.offset_top = 14
	_resultado.add_theme_font_size_override("font_size", 30)
	_resultado.add_theme_constant_override("outline_size", 8)
	_resultado.add_theme_color_override("font_outline_color", Color.BLACK)
	capa.add_child(_resultado)

	_botones.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_botones.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_botones.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_botones.offset_bottom = -14
	capa.add_child(_botones)
	var fila := _fila()
	for n in ORDEN.size():
		_boton(fila, "%d · %s" % [n + 1, ejercitos[ORDEN[n]].nombre], _elegir.bind(ORDEN[n]))
	_boton(fila, "R · Repetir igual", empezar)
	_boton(fila, "N · Otro combate", _otra_semilla)
	_boton(fila, "Espacio · Pausa", _pausar)
	_boton_modelo = _boton(fila, "", _cambiar_modelo)
	_boton(fila, "M · MEDIR MI PC", medir)

	fila = _fila()
	_etiqueta(fila, "C · Bando:")
	for n in MARCAS.size():
		var b := _boton(fila, MARCAS[n], _marcar.bind(n))
		b.toggle_mode = true
		_botones_marca.append(b)
	_selector_color(fila, "   Tu color", Combate.AZUL)
	_selector_color(fila, "Rival", Combate.ROJO)
	_boton_separacion = _boton(fila, "", _cambiar_separacion)
	_boton_barras = _boton(fila, "", _cambiar_barras)
	_cambiar_barras(0)

	medidor.terminado.connect(_al_terminar_medicion)
	add_child(medidor)
	capa.add_child(medidor.panel)


func _fila() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	_botones.add_child(fila)
	return fila


func _etiqueta(fila: HBoxContainer, texto: String) -> void:
	var e := Label.new()
	e.text = texto
	e.add_theme_constant_override("outline_size", 6)
	e.add_theme_color_override("font_outline_color", Color.BLACK)
	fila.add_child(e)


func _selector_color(fila: HBoxContainer, texto: String, lado: int) -> void:
	_etiqueta(fila, texto)
	var b := ColorPickerButton.new()
	b.color = vista.colores[lado]
	b.edit_alpha = false
	b.custom_minimum_size = Vector2(60, 0)
	b.focus_mode = Control.FOCUS_NONE
	b.color_changed.connect(func(color: Color) -> void: vista.cambiar_color(lado, color))
	fila.add_child(b)


func _boton(fila: HBoxContainer, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(accion)
	fila.add_child(b)
	return b


func empezar() -> void:
	_iniciar(false)


func _iniciar(sin_bajas: bool) -> void:
	var e: Dictionary = ejercitos[escenario]
	var combate := Combate.new(unidades, e.azul, e.rojo, semilla)
	combate.sin_bajas = sin_bajas
	if separados:
		combate.separar_mas()
	vista.marca = marca
	vista.preparar(combate, con_huesos)
	_acumulado = -0.8  # Un momento para ver la colocación antes de que arranquen.
	en_pausa = false
	_resultado.text = ""
	_boton_modelo.text = "T · Modelos: " + ("detallados" if con_huesos else "sencillos")
	for n in MARCAS.size():
		_botones_marca[n].button_pressed = n == marca
	_boton_separacion.text = "S · Separación: " + ("amplia" if separados else "normal")


func _elegir(cual: String) -> void:
	escenario = cual
	empezar()


func _otra_semilla() -> void:
	semilla += 1
	empezar()


func _pausar() -> void:
	en_pausa = not en_pausa


func _cambiar_modelo() -> void:
	con_huesos = not con_huesos
	empezar()


func _marcar(cual: int) -> void:
	marca = cual as VistaCombate.Marca
	empezar()


## Sin reiniciar, para comparar sobre el mismo momento del combate.
func _cambiar_barras(cual := (vista.barras + 1) % BARRAS.size()) -> void:
	vista.barras = cual as VistaCombate.Vida
	_boton_barras.text = "B · Vida: " + BARRAS[cual]
	if vista.combate != null:
		vista.actualizar(0.0, clampf(_acumulado / SEGUNDOS_PASO, 0.0, 1.0))


func _cambiar_separacion() -> void:
	separados = not separados
	empezar()


## La usa el medidor: 128 bichos que pelean sin morir.
func preparar_medicion(huesos: bool, vida: VistaCombate.Vida) -> void:
	_cambiar_barras(vida)
	escenario = "maximo"
	con_huesos = huesos
	_iniciar(true)


func medir() -> void:
	_botones.visible = false
	medidor.empezar(self)


func _al_terminar_medicion() -> void:
	_botones.visible = true
	_cambiar_barras(VistaCombate.Vida.AL_HERIR)
	con_huesos = true
	empezar()


func _process(delta: float) -> void:
	var combate := vista.combate
	if not en_pausa:
		_acumulado += minf(delta, 0.25)
		while _acumulado >= SEGUNDOS_PASO:
			_acumulado -= SEGUNDOS_PASO
			var t := Time.get_ticks_usec()
			combate.avanzar()
			_ms_combate = lerpf(_ms_combate, (Time.get_ticks_usec() - t) / 1000.0, 0.1)
		vista.actualizar(delta, clampf(_acumulado / SEGUNDOS_PASO, 0.0, 1.0))
	if combate.ganador != Combate.EN_CURSO and _resultado.text == "":
		_resultado.text = ["Ganas tú", "Gana el rival", "Empate"][combate.ganador]
	_ultimo_texto += delta
	if _ultimo_texto > 0.25:
		_ultimo_texto = 0.0
		_actualizar_texto()


func _actualizar_texto() -> void:
	var c := vista.combate
	var rid := get_viewport().get_viewport_rid()
	var tope := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	_texto.text = "%d FPS%s\nBichos vivos: %d (tuyos %d, rival %d)\nGráfica: %.1f ms · Combate: %.1f ms por paso\nTriángulos en bichos: %d mil\n%s\nCombate n.º %d" % [
		Engine.get_frames_per_second(), " (con el tope de tu pantalla)" if tope else " (sin tope)",
		c.vivos[0] + c.vivos[1], c.vivos[0], c.vivos[1],
		RenderingServer.viewport_get_measured_render_time_gpu(rid), _ms_combate,
		vista.triangulos_totales / 1000, RenderingServer.get_video_adapter_name(), semilla,
	]


func _unhandled_input(evento: InputEvent) -> void:
	if medidor.midiendo:
		return
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(0.35, _zoom - 0.07)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(1.3, _zoom + 0.07)
		_colocar_camara()
	if evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				_elegir(ORDEN[evento.keycode - KEY_1])
			KEY_R:
				empezar()
			KEY_N:
				_otra_semilla()
			KEY_SPACE:
				_pausar()
			KEY_T:
				_cambiar_modelo()
			KEY_C:
				_marcar((marca + 1) % MARCAS.size())
			KEY_S:
				_cambiar_separacion()
			KEY_B:
				_cambiar_barras()
			KEY_M:
				medir()
