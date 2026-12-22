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
		if tipo != "hormiga_obrera_12":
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
