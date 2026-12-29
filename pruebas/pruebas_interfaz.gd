extends SceneTree
## Pruebas de la pantalla de juego con ratón y teclado simulados, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_interfaz.gd

const CARPETA := "user://pruebas_interfaz/"

var _fallos := 0
var _juego: Node


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	# Con sus propios archivos, para no tocar los del jugador.
	Guardado.carpeta = CARPETA
	DirAccess.make_dir_recursive_absolute(CARPETA)
	_limpiar()
	change_scene_to_file("res://juego/juego.tscn")
	await _esperar(5)
	_juego = current_scene
	var interfaz: Interfaz = _juego.interfaz
	_juego.empezar(2)
	await _esperar(40)  # Hasta que la cámara llegue a su sitio.

	await _pulsar(interfaz._tienda.get_child(0).get_global_rect().get_center())
	_comprobar(_juego.partida.escuadrones.size() == 1, "un clic en una carta la compra")
	_juego._hacer(_juego.partida.colocar(_juego.partida.escuadrones[0].id, 3, 1), "colocar")
	await _mover(_juego.camara.unproject_position(Vector3(-1, 0, 3)))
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

	for estilizado: bool in [false, true]:
		interfaz.estilo.selected = 0 if estilizado else 1
		interfaz.opcion_cambiada.emit()
		await _esperar(2)
		_comprobar(Estilizado.activo == estilizado and _juego.get_world_3d().environment.adjustment_enabled == estilizado,
			"el estilo se cambia en pleno combate")

	var antes: Partida = _juego.partida
	await _pulsar(interfaz._boton_reiniciar.get_global_rect().get_center())
	_comprobar(_juego.partida == antes, "empezar de nuevo pide confirmación")
	await _pulsar(interfaz._boton_reiniciar.get_global_rect().get_center())
	_comprobar(_juego.partida != antes, "y al confirmar empieza otra")

	_comprobar(Interfaz.a_quien("El gran rinoceronte") == "al gran rinoceronte" and Interfaz.a_quien("La mantis reina") == "a la mantis reina",
		"los nombres de los rivales encajan en las frases")

	await _menu_y_guardado()
	await _guia()

	_limpiar()
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _limpiar() -> void:
	for archivo in DirAccess.get_files_at(CARPETA):
		DirAccess.remove_absolute(CARPETA + archivo)


## Cierra el juego de golpe y lo vuelve a abrir.
func _reabrir() -> void:
	change_scene_to_file("res://juego/juego.tscn")
	await _esperar(5)
	_juego = current_scene


## El botón visible cuyo texto empieza así.
func _boton(empieza: String) -> Button:
	for b: Button in _juego.interfaz.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.begins_with(empieza):
			return b
	return null


func _hay_texto(empieza: String) -> bool:
	return _juego.interfaz.find_children("*", "Label", true, false).any(func(e: Label) -> bool:
		return e.is_visible_in_tree() and e.text.begins_with(empieza))


func _pulsar_boton(empieza: String) -> void:
	var b := _boton(empieza)
	_comprobar(b != null, "hay un botón «%s»" % empieza)
	if b != null:
		await _pulsar(b.get_global_rect().get_center())
		await _esperar(3)


## Elige en el mapa la parada de ese carril.
func _ir_a(sitio: int) -> void:
	await _esperar(3)
	var mapa: VistaMapa = _juego.interfaz.find_children("*", "VistaMapa", true, false)[0]
	await _pulsar(mapa.global_position + mapa._centro(_juego.partida.ronda - 1, sitio))
	await _esperar(3)


func _menu_y_guardado() -> void:
	_limpiar()
	await _reabrir()
	_comprobar(_juego.fase == _juego.Fase.MENU and _boton("Continuar") == null, "sin nada guardado no se puede continuar")
	await _pulsar_boton("Partida nueva")
	_comprobar(_juego.fase == _juego.Fase.PREPARAR, "sin ventajas se empieza directamente")
	_juego.empezar(2)
	await _pulsar(_juego.interfaz._tienda.get_child(0).get_global_rect().get_center())
	_juego._hacer(_juego.partida.colocar(_juego.partida.escuadrones[0].id, 3, 1), "colocar")
	var antes: Dictionary = _juego.partida.guardar()
	await _reabrir()
	await _pulsar_boton("Continuar")
	_comprobar(_juego.fase == _juego.Fase.PREPARAR and _juego.partida.guardar() == antes, "tras reabrir, la partida sigue igual")

	_juego._pelear()
	await _esperar(20)
	await _reabrir()
	await _pulsar_boton("Continuar")
	_comprobar(_juego.fase == _juego.Fase.COMBATE, "si se cierra peleando, se repite el combate y no se puede recolocar")
	_juego._cambiar_velocidad(4)
	for n in 2000:
		if _juego.fase != _juego.Fase.COMBATE:
			break
		await _esperar(1)
	var tras_el_combate: Dictionary = _juego.partida.guardar()
	_comprobar(_juego.partida.ronda == 2, "acaba la ronda")
	_comprobar(_hay_texto("Más daño") and _hay_texto("Más aguante"), "el resumen destaca quién hizo más daño y quién aguantó más")
	await _pulsar_boton("Siguiente ronda")
	_comprobar(_juego.fase == _juego.Fase.MAPA and _hay_texto("Ronda 2: elige"), "tras el resumen sale el mapa")
	_comprobar(_hay_texto("Elige camino"), "la primera vez, la guía explica el mapa")
	await _ir_a(0)
	_comprobar(_juego.progreso.avisos_vistos.has("mapa"), "y al elegir no vuelve a salir")
	await _pulsar_boton("Último combate")
	_comprobar(_hay_texto("Más daño") and _hay_texto("Combate de la ronda 1"), "el resumen se puede volver a ver mientras se compra")
	await _pulsar_boton("Volver")
	_comprobar(not _juego.interfaz._ventana.visible and _juego.fase == _juego.Fase.PREPARAR, "y al cerrarlo se sigue preparando")
	_juego.empezar(3)
	await _esperar(3)
	_comprobar(_boton("Último combate") == null, "en una partida nueva no sale el combate de la anterior")
	Guardado.escribir(Guardado.PARTIDA, tras_el_combate)
	await _reabrir()
	_comprobar(_juego.partida.guardar() == tras_el_combate, "el resultado del combate queda guardado")

	await _pulsar_boton("Continuar")
	_comprobar(_juego.fase == _juego.Fase.MAPA, "si se cierra sin elegir, al volver hay que elegir")
	_juego.partida.mapa[1] = ["dificil", "tienda", "descanso"]
	_juego._preparar()
	await _ir_a(0)
	_comprobar(_juego.fase == _juego.Fase.PREPARAR and _juego.partida.parada() == "dificil" and not _juego.interfaz._ventana.visible,
		"un clic en una parada va a ella")
	await _pulsar_boton("Mapa")
	_comprobar(_hay_texto("Tu camino"), "el mapa se puede consultar mientras se compra")
	await _pulsar_boton("Volver")
	_comprobar(not _juego.interfaz._ventana.visible, "y se cierra")
	_juego.partida.cerrar_ronda(Combate.AZUL)
	_juego.partida.mapa[2] = ["tienda", "tienda", "tienda"]
	_juego._preparar()
	await _ir_a(1)
	_juego.partida.oro = 9
	_juego.interfaz.refrescar()
	await _pulsar(_juego.interfaz._tienda.get_child(0).get_global_rect().get_center())
	_comprobar(_juego.partida.escuadrones.any(func(e: Dictionary) -> bool: return e.nivel == 2), "en la tienda especial se compra a nivel 2")
	await _pulsar_boton("SEGUIR")
	_comprobar(_juego.partida.ronda == 4 and _juego.interfaz._ventana.visible and not _juego.partida.mejoras_ofrecidas.is_empty(),
		"y se sigue sin pelear, con la mejora de la ronda 3")
	Guardado.escribir(Guardado.PARTIDA, tras_el_combate)
	await _reabrir()

	# Cerrar cuando toca elegir mejora: al volver, hay que elegirla.
	_juego.partida._ofrecer_mejoras()
	_juego._guardar()
	var ofrecidas: Array = _juego.partida.mejoras_ofrecidas.duplicate()
	await _reabrir()
	await _pulsar_boton("Continuar")
	_comprobar(not _juego.interfaz.menu.visible and _juego.interfaz._ventana.visible and _juego.partida.mejoras_ofrecidas == ofrecidas,
		"si faltaba elegir mejora, salen las mismas tres")
	_juego.interfaz.elegir_mejora.emit(ofrecidas[0])
	await _esperar(3)
	await _reabrir()
	_comprobar(_juego.partida.mis_mejoras == [ofrecidas[0]], "y la elegida queda guardada")

	# Una partida que se pierde: cobra una sola vez y ya no se puede continuar.
	await _pulsar_boton("Continuar")
	_juego.partida.vidas = 1
	_juego.partida.rondas_ganadas = 5
	_juego.partida.cerrar_ronda(Combate.ROJO)
	_juego.fase = _juego.Fase.RESUMEN
	_juego.interfaz.mostrar_resumen(_juego.vista.combate, _juego.vista.colores, 1, _juego._terminar())
	await _esperar(3)
	_comprobar(_juego.progreso.ambar == 5, "al perder se cobra el ámbar")
	await _pulsar_boton("Ir al menú")
	_comprobar(_boton("Continuar") == null, "y una partida acabada no se continúa")
	await _reabrir()
	_comprobar(_juego.progreso.ambar == 5 and _juego.progreso.partidas == 1, "no se cobra dos veces")

	await _pulsar_boton("Colección")
	var carta: TextureRect = _juego.interfaz.menu.find_children("*", "TextureRect", true, false)[0]
	await _pulsar(carta.get_global_rect().get_center())
	_comprobar(_juego.progreso.desbloqueados == ["saltamontes"] and _juego.progreso.ambar == 0, "un clic desbloquea y cobra")
	carta = _juego.interfaz.menu.find_children("*", "TextureRect", true, false)[1]
	await _pulsar(carta.get_global_rect().get_center())
	_comprobar(_juego.progreso.desbloqueados.size() == 1, "sin ámbar no se desbloquea")
	await _pulsar_boton("Desbloquear todo")
	await _pulsar_boton("¿Todo gratis?")
	await _pulsar_boton("Volver")
	await _pulsar_boton("Partida nueva")
	await _pulsar_boton("Sin ventaja")
	_comprobar(_juego.partida.ventaja == "" and _juego.partida.disponibles.size() == 14, "con todo desbloqueado salen los 14 bichos")
	_juego._ir_al_menu()
	await _esperar(3)
	await _pulsar_boton("Partida nueva")
	_comprobar(_juego.fase == _juego.Fase.MENU, "con una guardada, pide confirmación")
	await _pulsar_boton("¿Abandonar")
	_juego.interfaz.menu.nueva.emit("muda")
	await _esperar(3)
	_comprobar(_juego.partida.ventaja == "muda" and _juego.partida.vidas == 4, "la ventaja elegida se aplica")
	_comprobar(_juego.progreso.partidas == 2, "la abandonada cuenta como jugada")

	# Probar el jefe no cambia ni la partida guardada ni el ámbar.
	_juego._ir_al_menu()
	await _esperar(3)
	var guardada := FileAccess.get_file_as_string(CARPETA + Guardado.PARTIDA)
	var progreso_antes = [_juego.progreso.ambar, _juego.progreso.partidas]
	await _pulsar_boton("Colección")
	await _pulsar_boton("Probar el titán")
	_comprobar(_juego.fase == _juego.Fase.PREPARAR and _juego.partida.es_final() and _juego.partida.crear_combate().jefe >= 0,
		"se puede ir directo al titán")
	var prueba: Partida = _juego.partida
	_juego.interfaz.nueva_partida.emit()
	await _esperar(3)
	_comprobar(_juego.partida != prueba and _juego.partida.es_final(), "empezar de nuevo repite la prueba")
	_juego.interfaz.pelear.emit()
	await _esperar(3)
	_comprobar(_juego._terminar() == 0 and progreso_antes == [_juego.progreso.ambar, _juego.progreso.partidas]
		and FileAccess.get_file_as_string(CARPETA + Guardado.PARTIDA) == guardada, "y no da ámbar ni toca la partida guardada")

	# Una partida guardada que no se entiende.
	FileAccess.open(CARPETA + Guardado.PARTIDA, FileAccess.WRITE).store_string("{\"version\": 0}")
	await _reabrir()
	_comprobar(_boton("Continuar") == null and _juego.interfaz.menu.nota != "", "si no se puede continuar, lo dice")


## La primera partida, hecha con el ratón tal como la piden los avisos.
func _guia() -> void:
	_limpiar()
	await _reabrir()
	await _pulsar_boton("Partida nueva")
	await _esperar(40)
	var guia: Guia = _juego.interfaz.guia
	var tienda: HBoxContainer = _juego.interfaz._tienda
	_comprobar(_aviso() == "tienda", "la primera partida empieza con el aviso de la tienda")
	_comprobar(_senala_dentro(guia), "lo que resalta está en la pantalla")
	await _pulsar(tienda.get_child(4).get_global_rect().get_center())
	await _esperar(2)
	_comprobar(_aviso() == "fusion" and guia._actual.senala.call().size() == 3, "compre lo que compre, pide fundir y resalta las tres iguales")
	await _pulsar(tienda.get_child(0).get_global_rect().get_center())
	await _pulsar(tienda.get_child(1).get_global_rect().get_center())
	await _reabrir()
	await _pulsar_boton("Continuar")
	await _esperar(40)
	guia = _juego.interfaz.guia
	tienda = _juego.interfaz._tienda
	_comprobar(_aviso() == "fusion", "si se cierra a medias, la guía sigue por donde iba")
	await _pulsar(tienda.get_child(2).get_global_rect().get_center())
	await _esperar(2)
	_comprobar(_aviso() == "colocacion" and _senala_dentro(guia), "al fundirse pide colocar")
	await _arrastrar_del_banquillo(1, Vector3(0, 0, 1))
	_comprobar(_aviso() == "sinergias" and guia._activan_sinergia() == ["hormiga_soldado"], "al colocar pide una sinergia y dice con quién")
	await _pulsar(tienda.get_child(3).get_global_rect().get_center())
	await _esperar(2)
	_comprobar(_aviso() == "sinergias", "comprarla no basta: hay que ponerla")
	await _arrastrar_del_banquillo(1, Vector3(3, 0, 1))
	await _arrastrar_del_banquillo(0, Vector3(-3, 0, 1))
	_comprobar(_aviso() == "pelear", "con la sinergia activa, pide pelear")
	_comprobar(not guia.globo.get_global_rect().intersects(_juego.interfaz._panel_inferior.get_global_rect())
		and _juego.interfaz._lado.get_global_rect().end.y < _juego.interfaz._panel_inferior.get_global_rect().position.y,
		"el globo y las sinergias no tapan la tienda ni el banquillo")
	await _pulsar_boton("PELEAR")
	_comprobar(_aviso() == "" and _juego.fase == _juego.Fase.COMBATE, "al pelear se acaba la guía")
	await _reabrir()
	_juego.empezar(5)
	await _esperar(3)
	_comprobar(_aviso() == "", "la segunda partida va sin avisos")

	_juego._ir_al_menu()
	await _esperar(3)
	await _pulsar_boton("Partida guiada")
	await _pulsar_boton("¿Abandonar la guardada?")
	_comprobar(_aviso() == "tienda" and _juego.fase == _juego.Fase.PREPARAR, "se puede repetir desde el menú")
	for n in 5:
		await _pulsar_boton("Siguiente")
	_comprobar(_aviso() == "", "se puede pasar de un aviso a otro sin hacer lo que pide")
	_juego.interfaz.guia.repetir()
	await _esperar(3)
	await _pulsar_boton("Quitar la guía")
	_comprobar(_aviso() == "", "se puede quitar entera")
	await _reabrir()
	await _pulsar_boton("Continuar")
	_comprobar(_aviso() == "", "y quitada se queda")

	# El progreso de antes de la guía no la tiene apuntada.
	_limpiar()
	Guardado.escribir(Guardado.PROGRESO, {"ambar": 3, "desbloqueados": [], "partidas": 2, "victorias": 0})
	await _reabrir()
	await _pulsar_boton("Partida nueva")
	_comprobar(_aviso() == "" and _juego.progreso.ambar == 3, "a quien ya había jugado no se le enseña")
	_limpiar()
	await _reabrir()
	_juego._probar_jefe()
	await _esperar(3)
	_comprobar(_aviso() == "" and _juego.interfaz.guia.por_empezar(), "la prueba del jefe va sin avisos y no los gasta")


## La clave del aviso a la vista, o "".
func _aviso() -> String:
	var guia: Guia = _juego.interfaz.guia
	return guia._actual.clave if guia.globo.is_visible_in_tree() else ""


func _senala_dentro(guia: Guia) -> bool:
	var contornos: Array = guia._actual.senala.call()
	return not contornos.is_empty() and contornos.all(func(c: PackedVector2Array) -> bool:
		return Array(c).all(func(p: Vector2) -> bool: return root.get_visible_rect().grow(Guia.MARGEN).has_point(p)))


func _arrastrar_del_banquillo(hueco: int, hasta: Vector3) -> void:
	var desde: Vector2 = _juego.interfaz._banquillo.get_child(hueco).get_global_rect().get_center()
	await _mover(desde)
	await _boton_del_raton(desde, true)
	var destino: Vector2 = _juego.camara.unproject_position(hasta)
	await _mover(destino)
	await _boton_del_raton(destino, false)
	await _esperar(2)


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
		await _boton_del_raton(donde, abajo)


func _boton_del_raton(donde: Vector2, abajo: bool) -> void:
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
