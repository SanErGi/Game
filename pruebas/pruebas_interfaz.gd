extends SceneTree
## Pruebas de la pantalla de juego con ratón y teclado simulados, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_interfaz.gd

var _fallos := 0
var _juego: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	change_scene_to_file("res://juego/juego.tscn")
	await _esperar(5)
	_juego = current_scene
	var interfaz: Interfaz = _juego.interfaz
	_juego.empezar(2)
	await _esperar(40)  # Hasta que la cámara llegue a su sitio.

	await _pulsar(interfaz._tienda.get_child(0).get_global_rect().get_center())
	_comprobar(_juego.partida.escuadrones.size() == 1, "un clic en una carta la compra")
	_juego._hacer(_juego.partida.colocar(_juego.partida.escuadrones[0].id, 3, 1), "colocar")
	await _mover(_juego.camara.unproject_position(Vector3(0, 0, 3)))
	_comprobar(interfaz._ficha.visible, "la ficha sale al pasar por encima de un escuadrón")
	await _mover(interfaz._boton_pelear.get_global_rect().get_center())
	_comprobar(not interfaz._ficha.visible, "y se quita al pasar a los botones")
	await _mover(interfaz._tienda.get_child(1).get_global_rect().get_center())
	_comprobar(interfaz._ficha.visible, "la ficha de una carta de la tienda sale")

	interfaz._opciones.visible = true
	await _esperar(2)
	for n in 2:
		await _pulsar(interfaz.destellos.get_global_rect().get_center())
	var destellos: bool = interfaz.destellos.button_pressed
	interfaz.pelear.emit()
	await _tecla(KEY_SPACE)
	_comprobar(_juego._velocidad == 0 and interfaz.destellos.button_pressed == destellos,
		"tras tocar una opción, el espacio pausa y no cambia la opción")

	var antes: Partida = _juego.partida
	await _pulsar(interfaz._boton_reiniciar.get_global_rect().get_center())
	_comprobar(_juego.partida == antes, "empezar de nuevo pide confirmación")
	await _pulsar(interfaz._boton_reiniciar.get_global_rect().get_center())
	_comprobar(_juego.partida != antes, "y al confirmar empieza otra")

	_comprobar(Interfaz.a_quien("El gran rinoceronte") == "al gran rinoceronte" and Interfaz.a_quien("La mantis reina") == "a la mantis reina",
		"los nombres de los rivales encajan en las frases")

	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _esperar(fotogramas: int) -> void:
	for n in fotogramas:
		await process_frame


func _mover(donde: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = donde
	e.global_position = donde
	root.push_input(e, true)
	await _esperar(1)


func _pulsar(donde: Vector2) -> void:
	await _mover(donde)
	for abajo: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = donde
		e.global_position = donde
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = abajo
		root.push_input(e, true)
		await _esperar(1)


func _tecla(cual: Key) -> void:
	for abajo: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = cual
		e.pressed = abajo
		root.push_input(e, true)
		await _esperar(1)


func _comprobar(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLO  ") + texto)
	if not bien:
		_fallos += 1
