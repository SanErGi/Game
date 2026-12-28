class_name Medidor
extends Node
## Mide el peor caso: 128 bichos peleando sin morir. Las últimas fases añaden una barra de vida por bicho
## y quitan la vida de fondo, las plantas y los efectos, para saber cuánto cuesta cada cosa.

signal terminado

const SEGUNDOS_CALENTAR := 3.0
const SEGUNDOS_MEDIR := 10.0
const FASES: Array[Array] = [
	# título, modelos detallados, barras, plantas de la pradera, chispas y polvo, vida en la pradera
	["Figuras sencillas", false, VistaCombate.Vida.ESCUADRON, true, true, true],
	["Modelos detallados, barra por escuadrón", true, VistaCombate.Vida.ESCUADRON, true, true, true],
	["Modelos detallados, 128 barras de vida", true, VistaCombate.Vida.SIEMPRE, true, true, true],
	["Lo mismo, sin vida en la pradera", true, VistaCombate.Vida.SIEMPRE, true, true, false],
	["Además, sin hierba ni flores", true, VistaCombate.Vida.SIEMPRE, false, true, false],
	["Sin hierba, flores, chispas ni polvo", true, VistaCombate.Vida.SIEMPRE, false, false, false],
]

var midiendo := false
var informe := ""
var panel := PanelContainer.new()

var _texto := Label.new()
var _cerrar := Button.new()
var _principal: Node
var _fase := 0
var _tiempo := 0.0
var _anterior := 0
var _fotogramas := PackedFloat32Array()
var _gpu := 0.0
var _vsync: DisplayServer.VSyncMode


func _ready() -> void:
	set_process(false)
	panel.visible = false
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.06, 0.08, 0.95)
	fondo.set_content_margin_all(24)
	fondo.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", fondo)
	var columna := VBoxContainer.new()
	panel.add_child(columna)
	_texto.add_theme_font_size_override("font_size", 20)
	columna.add_child(_texto)
	_cerrar.text = "Cerrar"
	_cerrar.pressed.connect(func() -> void: panel.visible = false)
	columna.add_child(_cerrar)


func empezar(principal: Node) -> void:
	if midiendo:
		return
	_principal = principal
	midiendo = true
	panel.visible = false
	_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var ventana := DisplayServer.window_get_size()
	informe = "MEDICIÓN (versión 22, bando: %s): 128 bichos peleando sin bajas\n%s\n%s\n%d x %d · %s\n" % [
		principal.MARCAS[principal.marca],
		RenderingServer.get_video_adapter_name(), OS.get_processor_name(),
		ventana.x, ventana.y, RenderingServer.get_current_rendering_driver_name()]
	_iniciar_fase(0)
	set_process(true)


func _iniciar_fase(fase: int) -> void:
	_fase = fase
	_tiempo = 0.0
	_gpu = 0.0
	_fotogramas.clear()
	_principal.preparar_medicion(FASES[fase][1], FASES[fase][2], FASES[fase][3], FASES[fase][4], FASES[fase][5])
	_anterior = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	# Reloj propio: el delta de Godot se suaviza y escondería los tirones.
	var ahora := Time.get_ticks_usec()
	var ms := (ahora - _anterior) / 1000.0
	_anterior = ahora
	_tiempo += ms / 1000.0
	if _tiempo < SEGUNDOS_CALENTAR:
		return
	_fotogramas.append(ms)
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _tiempo < SEGUNDOS_CALENTAR + SEGUNDOS_MEDIR:
		return
	informe += "\n" + _resumen(FASES[_fase][0])
	if _fase + 1 < FASES.size():
		_iniciar_fase(_fase + 1)
	else:
		_acabar()


func _resumen(titulo: String) -> String:
	var orden := _fotogramas.duplicate()
	orden.sort()
	var total := 0.0
	for ms in orden:
		total += ms
	var media := total / orden.size()
	# El 1 % de fotogramas más lentos: es lo que se nota como tirones.
	var lentos := orden.slice(orden.size() - maxi(1, orden.size() / 100))
	var suma_lentos := 0.0
	for ms in lentos:
		suma_lentos += ms
	var fps_lentos := 1000.0 * lentos.size() / suma_lentos
	var veredicto := "va fluido" if fps_lentos >= 60.0 else ("justo" if fps_lentos >= 30.0 else "va a tirones")
	return "%s (%d mil triángulos)\n   Media: %d FPS (%.2f ms) · Peores momentos: %d FPS · Gráfica: %.1f ms\n   Resultado: %s\n" % [
		titulo, _principal.vista.triangulos_totales / 1000, roundi(1000.0 / media), media, roundi(fps_lentos),
		_gpu / _fotogramas.size(), veredicto]


func _acabar() -> void:
	set_process(false)
	midiendo = false
	DisplayServer.window_set_vsync_mode(_vsync)
	DisplayServer.clipboard_set(informe)
	print(informe)
	_texto.text = informe + "\nYa está copiado: pégalo en el chat con Ctrl+V."
	panel.visible = true
	terminado.emit()
