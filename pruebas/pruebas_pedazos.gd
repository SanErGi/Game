extends SceneTree
## Pruebas de las muertes en pedazos y de los golpes con peso, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_pedazos.gd

const MENOS_TROZOS := 8
const MUERTES_DE_HORMIGA := 6


var _fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	seed(1)
	var unidades := DatosJuego.unidades()
	for tipo: String in unidades:
		_probar_tipo(unidades, tipo)
	_probar_golpes(unidades)
	_probar_direccion(unidades)
	_probar_cortes(unidades)
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _probar_tipo(unidades: Dictionary, tipo: String) -> void:
	var vista := VistaCombate.new()
	vista.unidades = unidades
	root.add_child(vista)
	var combate := Combate.new(unidades, [[tipo, 3, 0]], [["escarabajo_rinoceronte", 3, 0]], 1)
	vista.preparar(combate, true)
	vista.actualizar(0.05, 0.5)
	var cuerpo: MeshInstance3D = vista._cuerpos[0]
	var entera := cuerpo.mesh
	var rotura: Rotura = vista._roturas[0]
	_comprobar(rotura.trozos.size() >= MENOS_TROZOS, "%s: se parte en %d trozos" % [tipo, rotura.trozos.size()])
	_comprobar(rotura.trozos.all(func(t: Rotura.Trozo) -> bool: return t.caja.has_volume()), "%s: ningún trozo está vacío" % tipo)
	var perdidos := 0
	var pesos_mal := 0
	for s in entera.get_surface_count():
		perdidos += maxi(0, entera.surface_get_array_index_len(s) - rotura.malla.surface_get_array_index_len(s))
		var pesos: PackedFloat32Array = rotura.malla.surface_get_arrays(s)[Mesh.ARRAY_WEIGHTS]
		var por_vertice := pesos.size() / rotura.malla.surface_get_array_len(s)
		for v in range(0, pesos.size(), por_vertice):
			var suma := 0.0
			for k in por_vertice:
				suma += pesos[v + k]
			pesos_mal += int(absf(suma - 1.0) > 0.01)
	_comprobar(perdidos == 0 and pesos_mal == 0, "%s: la malla rota conserva todos los triángulos y pesos" % tipo)

	var vida := combate.vida[0]
	combate.vida[0] = 0
	combate.paso_muerte[0] = combate.paso
	for n in 300:
		vista.actualizar(1.0 / 60.0, 0.5)
	var pedazos: Pedazos = vista._pedazos[0]
	_comprobar(cuerpo.mesh == rotura.malla and pedazos._parado, "%s: a los 5 segundos todos los trozos están quietos" % tipo)
	var lejos := 0.0
	var bajo_tierra := false
	for centro in pedazos._centro:
		lejos = maxf(lejos, Vector2(centro.x, centro.z).distance_to(Vector2(combate.x[0], combate.y[0]) / 1000.0))
		bajo_tierra = bajo_tierra or centro.y < 0.0 or centro.y > 1.0
	_comprobar(lejos < 6.0 and not bajo_tierra, "%s: caen al suelo y cerca (el más lejano, a %.1f m)" % [tipo, lejos])

	for n in 600:
		vista.actualizar(1.0 / 60.0, 0.5)
	var con_sombra := cuerpo.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_comprobar(vista._figuras[0].visible and con_sombra == (vista._alto[0] >= Pedazos.ALTO_CON_SOMBRA),
		"%s: los restos siguen ahí; solo los grandes, con sombra" % tipo)

	combate.vida[0] = vida
	vista.actualizar(0.05, 0.5)
	_comprobar(cuerpo.mesh == entera and vista._pedazos[0] == null and vista._animadores[0].active
		and cuerpo.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "%s: si vuelve, vuelve entero" % tipo)
	vista.free()


func _probar_golpes(unidades: Dictionary) -> void:
	var vista := VistaCombate.new()
	vista.unidades = unidades
	root.add_child(vista)
	var combate := Combate.new(unidades, [["hormiga_obrera", 3, 0], ["mantis", 5, 0]], [["escarabajo_rinoceronte", 3, 0]], 1)
	var igual := Combate.new(unidades, [["hormiga_obrera", 3, 0], ["mantis", 5, 0]], [["escarabajo_rinoceronte", 3, 0]], 1)
	vista.preparar(combate, true)
	var alto := 0.0
	var frenados := 0
	while combate.ganador == Combate.EN_CURSO:
		combate.avanzar()
		igual.avanzar()
		vista.actualizar(0.05, 1.0)
		for desvio in vista._desvio:
			alto = maxf(alto, desvio.y)
		while vista.efectos.ritmo(0.05) < 1.0:
			frenados += 1
	_comprobar(alto > 0.5, "el rinoceronte lanza a las hormigas (%.1f m de alto)" % alto)
	_comprobar(frenados > 0, "los golpes fuertes frenan el juego un instante")
	_comprobar(combate.huella() == igual.huella(), "y nada de eso cambia el combate")
	_comprobar(vista.ultima_baja() != Vector3.INF, "se sabe dónde ha caído el último")
	vista.free()


## Un ataque de quien está a la izquierda mata a quien está a la derecha. Devuelve la vista, con el golpe recién dado.
func _duelo(unidades: Dictionary, ataca: String, muere: String, lado: int, ataque := 0) -> VistaCombate:
	var vista := VistaCombate.new()
	vista.unidades = unidades
	root.add_child(vista)
	var combate := Combate.new(unidades, [[ataca, 3, 0]], [[muere, 3, 0]], 1)
	vista.preparar(combate, true)
	var a: int = combate.miembros(combate.escuadrones[0])[0]
	var m: int = combate.miembros(combate.escuadrones[1])[0]
	for i in combate.cantidad:
		combate.y[i] = 6000
	combate.x[a] = -600 * lado
	combate.x[m] = 600 * lado
	combate.y[a] = 0
	combate.y[m] = 0
	combate.x_antes = combate.x.duplicate()
	combate.y_antes = combate.y.duplicate()
	combate.objetivo[a] = m
	combate.objetivo[m] = a
	vista.actualizar(0.5, 0.0)
	combate.paso = 100
	combate.paso_ataque[a] = 100
	vista.ataques._visto[a] = 100  # Que no elija él.
	vista.ataques._toca[a] = ataque
	combate.vida[m] = 0
	combate.paso_muerte[m] = 100
	vista.actualizar(0.01, 0.0)
	vista.set_meta("muerto", m)
	return vista


func _probar_direccion(unidades: Dictionary) -> void:
	for ataca: String in ["escarabajo_rinoceronte", "mantis", "escorpion", "saltamontes", "hormiga_obrera"]:
		for caso in 2 * Ataques.NOMBRES.size():
			var lado := 1 if caso % 2 == 0 else -1
			var nombre := Ataques.NOMBRES[caso / 2]
			# La hormiga es la más pequeña y apenas empuja: con una sola muerte manda el azar de cómo cae el cuerpo.
			var veces := MUERTES_DE_HORMIGA if ataca == "hormiga_obrera" else 1
			var medio := 0.0
			for vez in veces:
				medio += _donde_acaba(unidades, ataca, lado, caso / 2) / veces
			# Un golpe de arriba abajo lo deja caer donde estaba; los demás lo empujan.
			var minimo := -0.05 if Golpe.arma_de(ataca, nombre).hacia.y < -0.8 else 0.05
			_comprobar(medio > minimo, "%s, %s: golpea hacia %s y acaba %.2f m más allá" % [ataca, nombre, "la derecha" if lado > 0 else "la izquierda", medio])


## Metros que acaba el muerto más allá de donde estaba, en la dirección del golpe.
func _donde_acaba(unidades: Dictionary, ataca: String, lado: int, ataque: int) -> float:
	var vista := _duelo(unidades, ataca, "avispa", lado, ataque)
	var m: int = vista.get_meta("muerto")
	var arma := Golpe.arma_de(ataca, Ataques.NOMBRES[ataque])
	var antes := vista._pedazos[m] == null
	for n in ceili(arma.cuando * 60.0) + 1:
		vista.actualizar(1.0 / 60.0, 0.0)
	_comprobar(antes and vista._pedazos[m] != null, "%s, %s: el muerto cae cuando llega el arma, a los %.2f s" % [ataca, Ataques.NOMBRES[ataque], arma.cuando])
	for n in 300:
		vista.actualizar(1.0 / 60.0, 0.0)
	var medio := 0.0
	for centro in vista._pedazos[m]._centro:
		medio += centro.x / vista._pedazos[m]._centro.size()
	vista.free()
	return (medio - 0.6 * lado) * lado


## Un filo que pasa por una articulación corta esa, y lo demás sigue unido.
func _probar_cortes(unidades: Dictionary) -> void:
	for hueso: String in ["arm.L", "arm.R", "head", "thigh.L", "chest"]:
		var vista := VistaCombate.new()
		vista.unidades = unidades
		root.add_child(vista)
		vista.preparar(Combate.new(unidades, [["escorpion", 3, 0]], [["mantis", 3, 0]], 1), true)
		vista.actualizar(0.05, 0.0)
		var esqueleto: Skeleton3D = vista._cuerpos[0].get_node(vista._cuerpos[0].skeleton)
		var golpe := Golpe.new()
		golpe.clase = Golpe.Clase.CORTE
		golpe.sitio = esqueleto.global_transform * esqueleto.get_bone_global_pose(esqueleto.find_bone(hueso)).origin
		golpe.hacia = Vector3.RIGHT
		golpe.filo = Vector3.FORWARD
		var pedazos := Pedazos.new(vista._cuerpos[0], esqueleto, vista._roturas[0], [], golpe, vista._alto[0])
		var sueltos: Array[String] = []
		for n in pedazos._centro.size():
			if pedazos._cortado[n] and pedazos._padre[n] >= 0:
				sueltos.append(esqueleto.get_bone_name(vista._roturas[0].trozos[n].hueso))
		var separado := 0.0
		for n in 200:
			pedazos.avanzar(1.0 / 60.0)
			for t in range(1, pedazos._centro.size()):
				if not pedazos._cortado[t]:
					var p := pedazos._padre[t]
					separado = maxf(separado, pedazos._union(t).distance_to(pedazos._centro[p] + pedazos._postura[p] * pedazos._union_padre[t]))
		_comprobar(sueltos == [hueso], "un tajo en %s corta %s" % [hueso, sueltos])
		_comprobar(separado < 0.12 * vista._alto[0], "y lo que no corta sigue unido (se abre %.0f mm)" % (separado * 1000.0))
		vista.free()


func _comprobar(bien: bool, que: String) -> void:
	if not bien:
		_fallos += 1
	print(("bien   " if bien else "FALLO  ") + que)
