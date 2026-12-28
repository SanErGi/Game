extends SceneTree
## Pruebas del guardado y del progreso entre partidas, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_guardado.gd

const CARPETA := "user://pruebas/"

var _fallos := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	Guardado.carpeta = CARPETA
	_limpiar()
	_seguida_o_guardada()
	_estropeadas()
	_disponibles()
	_ventajas()
	_progreso()
	_limpiar()
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _limpiar() -> void:
	for archivo in DirAccess.get_files_at(CARPETA):
		DirAccess.remove_absolute(CARPETA + archivo)


func _por_el_disco(p: Partida) -> Partida:
	Guardado.escribir(Guardado.PARTIDA, p.guardar())
	return Partida.de_datos(Guardado.leer(Guardado.PARTIDA))


## Guardar y recuperar en cada paso tiene que dar exactamente la misma partida que jugarla seguida. Si falla tras
## añadir algo al jugador o al rival, seguramente falte en su guardar() y recuperar().
func _seguida_o_guardada() -> void:
	for semilla in range(1, 7):
		var seguida := Partida.new(semilla, [], "olfato")
		var guardada := Partida.new(semilla, [], "olfato")
		var iguales := true
		var rondas := 0
		var paradas := {}
		while seguida.final == Partida.Final.JUGANDO and iguales:
			rondas += 1
			guardada = _por_el_disco(guardada)
			for p: Partida in [seguida, guardada]:
				# Con las vidas llenas se llega siempre al jefe.
				p.vidas = 3
				var jugador := JugadorAutomatico.new(JugadorAutomatico.Estilo.SENSATO, semilla * 100 + rondas)
				jugador.elegir_camino(p, ["dificil", "tienda", "descanso"][semilla % 3])
				jugador.preparar_ronda(p)
				p.peleando = p.hay_combate()
			paradas[seguida.parada()] = true
			guardada = _por_el_disco(guardada)
			iguales = guardada.peleando == guardada.hay_combate()
			if not seguida.hay_combate():
				seguida.pasar_de_ronda()
				guardada.pasar_de_ronda()
				iguales = iguales and seguida.guardar() == guardada.guardar()
				continue
			var huellas := []
			for p: Partida in [seguida, guardada]:
				var c := p.crear_combate()
				while c.ganador == Combate.EN_CURSO:
					c.avanzar()
				huellas.append(c.huella())
				p.cerrar_ronda(c.ganador)
			iguales = iguales and huellas[0] == huellas[1] and seguida.guardar() == guardada.guardar() and seguida.final == guardada.final
		_comprobar(iguales and rondas == 12, "semilla %d: guardada y seguida son iguales (%d rondas: %s)" % [semilla, rondas, ", ".join(paradas.keys())])


func _estropeadas() -> void:
	_comprobar(Guardado.leer(Guardado.PARTIDA) != {}, "hay algo guardado")
	Guardado.borrar(Guardado.PARTIDA)
	_comprobar(Guardado.leer(Guardado.PARTIDA) == {}, "borrar la quita")
	var bien := Partida.new(1).guardar()
	var raro := func(cambio: Callable) -> bool:
		var datos: Dictionary = bien.duplicate(true)
		cambio.call(datos)
		return Partida.de_datos(datos) == null
	_comprobar(not raro.call(func(_d: Dictionary) -> void: pass), "la buena se entiende")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.version = 0), "de otra versión: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.erase("oro")), "sin un dato: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.tienda[0] = "cucaracha"), "con un bicho que ya no existe: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.mis_mejoras.append("nada")), "con una mejora que ya no existe: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.rival.clave = "nadie"), "con un rival que ya no existe: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.rival.escuadrones = [3]), "con el rival estropeado: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.mapa[3] = ["circo"]), "con una parada que ya no existe: no")
	_comprobar(raro.call(func(d: Dictionary) -> void: d.camino = []), "sin saber por dónde va: no")
	# Una de antes del mapa, a media partida.
	var vieja := Partida.new(1)
	for n in 4:
		vieja.cerrar_ronda(Combate.AZUL)
	var datos := vieja.guardar()
	datos.version = 1
	for campo: String in ["mapa", "camino", "toca_elegir", "dificiles_ganados"]:
		datos.erase(campo)
	datos.rival.erase("reforzados")
	var seguida := Partida.de_datos(datos)
	_comprobar(seguida != null and seguida.ronda == 5 and seguida.parada() == "combate" and not seguida.toca_elegir, "una de antes del mapa se puede seguir")
	seguida.cerrar_ronda(Combate.AZUL)
	_comprobar(seguida.toca_elegir and seguida.salidas().size() == 3 and Partida.de_datos(seguida.guardar()) != null, "y desde la ronda siguiente ya se elige camino")
	_comprobar(Partida.de_datos(DatosJuego.prueba_del_jefe()) != null, "la prueba del titán también")
	FileAccess.open(CARPETA + Guardado.PROGRESO, FileAccess.WRITE).store_string("{\"ambar\": 4")
	_comprobar(Progreso.cargar().ambar == 0 and FileAccess.file_exists(CARPETA + Guardado.PROGRESO + ".roto"),
		"un archivo cortado no rompe el juego y se conserva aparte")


func _disponibles() -> void:
	var p := Progreso.new()
	var bichos := p.bichos()
	_comprobar(bichos.size() == 10, "se empieza con 10 bichos")
	var precios := {}
	for tipo: String in bichos:
		precios[DatosJuego.unidades()[tipo].precio] = true
	_comprobar(precios.size() == 3, "los hay de los tres precios")
	var solo := true
	for semilla in 40:
		var partida := Partida.new(semilla, bichos)
		for vez in 10:
			solo = solo and partida.tienda.all(bichos.has)
			partida.oro = 10
			partida.cambiar_ofertas()
	_comprobar(solo, "en la tienda no sale nada bloqueado")
	_comprobar(Partida.new(1, bichos).rival.disponibles.size() == 14, "el rival los usa todos")


func _ventajas() -> void:
	_comprobar(Partida.new(1, [], "reserva").oro == 9, "reserva: 3 de oro más")
	var p := Partida.new(1, [], "muda")
	_comprobar(p.oro == 6 and p.vidas == 4, "muda: una vida más")
	p = Partida.new(1, [], "olfato")
	p.cambiar_ofertas()
	_comprobar(p.oro == 6 and p.precio_de_cambio() == 1, "olfato: el primer cambio es gratis")
	p.cambiar_ofertas()
	_comprobar(p.oro == 5, "olfato: el segundo se paga")
	p.cerrar_ronda(Combate.AZUL)
	_comprobar(p.precio_de_cambio() == 0, "olfato: gratis otra vez en la ronda siguiente")


func _progreso() -> void:
	var p := Progreso.new()
	var partida := Partida.new(1)
	partida.cerrar_ronda(Combate.AZUL)
	partida.cerrar_ronda(Combate.AZUL)
	partida.cerrar_ronda(Combate.ROJO)
	_comprobar(p.cobrar(partida) == 2, "un ámbar por ronda ganada")
	partida.dificiles_ganados = 1
	_comprobar(p.ambar_de(partida) == 3, "y otro por cada combate difícil ganado")
	partida.dificiles_ganados = 0
	partida.ronda = partida.rondas_totales()
	partida.cerrar_ronda(Combate.AZUL)
	_comprobar(p.ambar_de(partida) == 8, "y 5 más por ganar al jefe")
	_comprobar(p.desbloquear("saltamontes") != "" and p.ambar == 2, "sin ámbar no se desbloquea")
	p.ambar = 11
	_comprobar(p.desbloquear("saltamontes") == "" and p.ambar == 6 and p.bichos().has("saltamontes"), "desbloquear cobra y lo añade")
	_comprobar(p.desbloquear("saltamontes") != "" and p.ambar == 6, "no se paga dos veces")
	p.desbloquear("reserva")
	p.guardar()
	var otra := Progreso.cargar()
	_comprobar(otra.ambar == 0 and otra.desbloqueados == p.desbloqueados and otra.partidas == 1 and otra.ventajas() == ["reserva"],
		"el progreso se guarda y se recupera")


func _comprobar(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLO  ") + texto)
	if not bien:
		_fallos += 1
