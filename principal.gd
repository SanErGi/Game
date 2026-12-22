extends Node3D
## Prueba técnica: ¿se distinguen 192 bichos y va fluido?

const SEGUNDOS_PASO := 1.0 / Combate.PASOS_POR_SEGUNDO
const ORDEN: Array[String] = ["duelo", "mezcla", "maximo", "plan_b"]

var unidades := DatosJuego.unidades()
var ejercitos := DatosJuego.ejercitos()
var escenario := "mezcla"
var semilla := 1
var con_huesos := false
var tenidos := true
var en_pausa := false

var vista := VistaCombate.new()
var camara := Camera3D.new()
var barras := Barras.new()
var medidor := Medidor.new()
var _acumulado := 0.0
var _zoom := 1.0
var _ms_combate := 0.0
var _texto := Label.new()
var _resultado := Label.new()
var _botones := HBoxContainer.new()
var _boton_modelo: Button
var _boton_bando: Button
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
	for n in ORDEN.size():
		_boton("%d · %s" % [n + 1, ejercitos[ORDEN[n]].nombre], _elegir.bind(ORDEN[n]))
	_boton("R · Repetir igual", empezar)
	_boton("N · Otro combate", _otra_semilla)
	_boton("Espacio · Pausa", _pausar)
	_boton_modelo = _boton("", _cambiar_modelo)
	_boton_bando = _boton("", _cambiar_bando)
	_boton("M · MEDIR MI PC", medir)

	medidor.terminado.connect(_al_terminar_medicion)
	add_child(medidor)
	capa.add_child(medidor.panel)


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(accion)
	_botones.add_child(b)
	return b


func empezar() -> void:
	_iniciar(false)


func _iniciar(sin_bajas: bool) -> void:
	var e: Dictionary = ejercitos[escenario]
	var combate := Combate.new(unidades, e.azul, e.rojo, semilla)
	combate.sin_bajas = sin_bajas
	vista.tinte = 0.6 if tenidos else 0.0
	vista.preparar(combate, con_huesos)
	_acumulado = -0.8  # Un momento para ver la colocación antes de que arranquen.
	en_pausa = false
	_resultado.text = ""
	_boton_modelo.text = "T · Modelos: " + ("pesados" if con_huesos else "ligeros")
	_boton_bando.text = "C · Bando: " + ("cuerpo teñido" if tenidos else "solo círculo y borde")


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


func _cambiar_bando() -> void:
	tenidos = not tenidos
	empezar()


## La usa el medidor: 192 bichos que pelean sin morir.
func preparar_medicion(huesos: bool) -> void:
	escenario = "maximo"
	con_huesos = huesos
	_iniciar(true)


func medir() -> void:
	_botones.visible = false
	medidor.empezar(self)


func _al_terminar_medicion() -> void:
	_botones.visible = true
	con_huesos = false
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
		_resultado.text = ["Gana el azul", "Gana el rojo", "Empate"][combate.ganador]
	_ultimo_texto += delta
	if _ultimo_texto > 0.25:
		_ultimo_texto = 0.0
		_actualizar_texto()


func _actualizar_texto() -> void:
	var c := vista.combate
	var rid := get_viewport().get_viewport_rid()
	var tope := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	_texto.text = "%d FPS%s\nBichos vivos: %d (azul %d, rojo %d)\nGráfica: %.1f ms · Combate: %.1f ms por paso\nTriángulos en bichos: %d mil\n%s\nCombate n.º %d" % [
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
				_cambiar_bando()
			KEY_M:
				medir()
