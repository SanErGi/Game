extends SceneTree
## Pruebas de las muertes en pedazos y de los golpes con peso, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_pedazos.gd

const MENOS_TROZOS := 8

var _fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	seed(1)
	var unidades := DatosJuego.unidades()
	for tipo: String in unidades:
		_probar_tipo(unidades, tipo)
	_probar_golpes(unidades)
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


func _comprobar(bien: bool, que: String) -> void:
	if not bien:
		_fallos += 1
	print(("bien   " if bien else "FALLO  ") + que)
