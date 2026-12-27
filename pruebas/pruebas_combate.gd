extends SceneTree
## Pruebas del combate, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_combate.gd
## Para repartirlas en varios procesos, se puede pasar un escenario: ... -- maximo

var _fallos := 0


func _initialize() -> void:
	var unidades := DatosJuego.unidades()
	var ejercitos := DatosJuego.ejercitos()
	var m: Dictionary = ejercitos.maximo
	for elegido in OS.get_cmdline_user_args():
		ejercitos = {elegido: ejercitos[elegido]}

	_comprobar(Combate.new(unidades, m.azul, m.rojo, 1).cantidad == 128, "el escenario máximo tiene 128 bichos")
	for tipo: String in unidades:
		var esperado: int = {"enjambre": 8, "grupo": 3, "solitario": 1}[unidades[tipo].escuadron]
		_comprobar(unidades[tipo].bichos == esperado, "%s: %d por escuadrón" % [tipo, esperado])

	for nombre: String in ejercitos:
		for amplia: bool in [false, true]:
			_probar(unidades, ejercitos[nombre], nombre, amplia)

	for nombre: String in ejercitos:
		var a := _huellas(unidades, ejercitos[nombre], 7)
		_comprobar(a == _huellas(unidades, ejercitos[nombre], 7), "%s: misma semilla, mismo combate paso a paso" % nombre)
		_comprobar(a != _huellas(unidades, ejercitos[nombre], 8), "%s: otra semilla cambia el combate" % nombre)

	var quieto := Combate.new(unidades, m.azul, m.rojo, 1)
	quieto.sin_bajas = true
	for n in 600:
		quieto.avanzar()
	_comprobar(quieto.vivos[0] + quieto.vivos[1] == 128, "sin bajas: siguen los 128 tras 30 s")

	_medidas(unidades)

	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _probar(unidades: Dictionary, e: Dictionary, nombre: String, amplia: bool) -> void:
	var titulo := nombre + (" (separación amplia)" if amplia else "")
	var cuenta := [0, 0, 0]
	var segundos: Array[float] = []
	var coste := 0
	var pasos := 0
	for semilla in range(1, 41):
		var c := Combate.new(unidades, e.azul, e.rojo, semilla)
		if amplia:
			c.separar_mas()
		var t := Time.get_ticks_usec()
		while c.ganador == Combate.EN_CURSO:
			c.avanzar()
		coste += Time.get_ticks_usec() - t
		pasos += c.paso
		cuenta[c.ganador] += 1
		segundos.append(float(c.paso) / Combate.PASOS_POR_SEGUNDO)
	segundos.sort()
	print("  %s: azul %d, rojo %d, empate %d; dura %.0f-%.0f s; %.2f ms por paso" % [
		titulo, cuenta[0], cuenta[1], cuenta[2], segundos[0], segundos[-1], coste / 1000.0 / pasos])
	_comprobar(segundos[-1] < 45.0, "%s: ningún combate pasa de 45 s" % titulo)
	if e.azul == e.rojo:
		# Con ejércitos iguales, 40 combates repartidos por azar caen entre 10 y 30 (más de 3 sigmas).
		_comprobar(cuenta[0] >= 10 and cuenta[0] <= 30, "%s: ejércitos iguales, ningún bando con ventaja" % titulo)


## Lo que enseña el resumen: daño hecho y aguantado por cada escuadrón.
func _medidas(unidades: Dictionary) -> void:
	# Sin escudos, curas ni esquivas, el daño hecho a un bando es justo la vida que ha perdido.
	var c := _pelear(unidades, [["mantis", 3, 0], ["hormiga_obrera", 5, 0]], [["escarabajo_rinoceronte", 3, 0], ["libelula", 1, 0]])
	for lado in 2:
		_comprobar(_sumar(c, lado, "dano_hecho") == _vida_perdida(c, 1 - lado), "el daño hecho no cuenta lo que sobra al rematar")
	var rino := c.escuadrones[2]
	_comprobar(rino.aguantado > _vida_perdida(c, 1, rino), "el aguante cuenta lo que para la armadura")

	# Los escudos gastados cuentan como daño para quien pega y como aguante para quien los lleva.
	c = _pelear(unidades, [["mantis", 3, 0, 3]], [["escarabajo_rinoceronte", 3, 0], ["mariquita", 1, 0], ["escarabajo_bombardero", 6, 0]])
	var escudos := 0
	for i in c.cantidad:
		escudos += _escudo_inicial[i] - c.escudo[i]
	_comprobar(escudos > 0 and _sumar(c, 0, "dano_hecho") == _vida_perdida(c, 1) + escudos, "gastar un escudo cuenta como daño")
	_comprobar(_sumar(c, 1, "aguantado") >= _vida_perdida(c, 1) + escudos, "y como aguante")

	# Los alados esquivan el primer golpe con su sinergia: no es daño, pero sí aguante.
	c = Combate.new(unidades, [["libelula", 1, 0], ["avispa", 5, 0]], [["mantis", 3, 0, 3]], 1)
	c._borrar_golpes()
	c._anotar_golpe(c.escuadrones[2].primero, 0, 100000)
	c._aplicar_golpes()
	_comprobar(c.escuadrones[2].dano_hecho == 0 and c.escuadrones[0].aguantado == c.vida_maxima[0],
		"un golpe esquivado no es daño, y cuenta como aguante hasta la vida que habría quitado")
	# El veneno sí le entra, aunque en el mismo paso esquive un golpe apuntado después.
	c = Combate.new(unidades, [["libelula", 1, 0], ["avispa", 5, 0]], [["mantis", 3, 0, 3], ["escorpion", 6, 0]], 1)
	c._borrar_golpes()
	c._danos_veneno[0] = 5
	c._anotar_autor(c.escuadrones[3].primero, 0, 5, true)
	c._anotar_golpe(c.escuadrones[2].primero, 0, 100)
	c._aplicar_golpes()
	_comprobar(c.escuadrones[2].dano_hecho == 0 and c.escuadrones[3].dano_hecho == 5, "el daño del veneno es del que envenenó")


var _escudo_inicial: PackedInt64Array


func _pelear(unidades: Dictionary, azul: Array, rojo: Array) -> Combate:
	var c := Combate.new(unidades, azul, rojo, 1)
	_escudo_inicial = c.escudo.duplicate()
	while c.ganador == Combate.EN_CURSO:
		c.avanzar()
	return c


func _sumar(c: Combate, lado: int, campo: String) -> int:
	var total := 0
	for e in c.escuadrones:
		if e.bando == lado:
			total += e[campo]
	return total


## De todo el bando, o de un solo escuadrón.
func _vida_perdida(c: Combate, lado: int, solo := {}) -> int:
	var total := 0
	for i in c.cantidad:
		if c.bando[i] == lado and (solo.is_empty() or c.escuadrones[c.escuadron[i]] == solo):
			total += c.vida_maxima[i] - c.vida[i]
	return total


func _huellas(unidades: Dictionary, e: Dictionary, semilla: int) -> Array[int]:
	var c := Combate.new(unidades, e.azul, e.rojo, semilla)
	var lista: Array[int] = [c.huella()]
	while c.ganador == Combate.EN_CURSO:
		c.avanzar()
		lista.append(c.huella())
	return lista


func _comprobar(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLO  ") + texto)
	if not bien:
		_fallos += 1
