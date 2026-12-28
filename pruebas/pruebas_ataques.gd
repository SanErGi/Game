extends SceneTree
## Pruebas de las animaciones, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_ataques.gd

## Grados que puede moverse un hueso entre el principio y el final: si no vuelve a la guardia, se ve un tirón.
const TIRON := 2.0
## Grados que tiene que separarse algún hueso de dos ataques para darlos por distintos.
const DISTINTOS := 25.0
## Grados que un codo o una rodilla puede salirse de su bisagra.
const TORCIDO := 10.0
## Grados que tiene que separarse algún hueso, en el momento del impacto, de dos golpes recibidos por sitios distintos.
const REACCION_DISTINTA := 8.0

var _fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var unidades := DatosJuego.unidades()
	var figuras := Animaciones.crear()
	var provisionales := {}
	for tipo: String in unidades:
		var con_modelo := Modelos.escena(tipo) != null
		var modelo: Node = Modelos.crear(tipo) if con_modelo else null
		if not con_modelo and not figuras.has(tipo):
			_comprobar(false, "%s: no tiene ataques propios" % tipo)
			continue
		var suyos := {}
		var cadencia: float = unidades[tipo].espera / float(Combate.PASOS_POR_SEGUNDO)
		for ataque in Ataques.NOMBRES:
			var nombre := "%s, %s" % [tipo, ataque]
			var animaciones: Variant = Modelos.animador_de(modelo) if con_modelo else figuras[tipo]
			if not animaciones.has_animation(ataque):
				_comprobar(false, "%s: no existe" % nombre)
				continue
			var animacion: Animation = animaciones.get_animation(ataque)
			_comprobar(animacion.length <= cadencia, "%s: dura %.2f s y ataca cada %.2f" % [nombre, animacion.length, cadencia])
			_comprobar(_separacion(animacion, 0.0, animacion, animacion.length) < TIRON, "%s: no termina en la postura en que empieza" % nombre)
			_comprobar(suyos.is_empty() or _separacion(animacion, 0.0, suyos.values()[0], 0.0) < TIRON, "%s: no empieza en la guardia" % nombre)
			_sin_repetir(nombre, animacion, suyos if con_modelo else provisionales)
			suyos[nombre] = animacion
			if not con_modelo:
				provisionales[nombre] = animacion
		_reacciones_y_habilidad(tipo, Modelos.animador_de(modelo) if con_modelo else figuras[tipo], suyos.values()[0] if not suyos.is_empty() else null, unidades[tipo].habilidad)
		_bucles(tipo, Modelos.animador_de(modelo) if con_modelo else figuras[tipo])
		if modelo != null:
			_bisagras(tipo, modelo)
			modelo.free()
	_alternancia(unidades)
	_direcciones(unidades)
	_en_combate(unidades)
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


func _sin_repetir(nombre: String, animacion: Animation, otras: Dictionary) -> void:
	for otro: String in otras:
		var mayor := 0.0
		for k in 11:
			mayor = maxf(mayor, _separacion(animacion, k / 30.0, otras[otro], k / 30.0))
		_comprobar(mayor > DISTINTOS, "%s y %s son iguales" % [nombre, otro])


## Esperar y andar se repiten: el final tiene que ser igual que el principio.
func _bucles(tipo: String, animaciones: Variant) -> void:
	for nombre in ["esperar", "andar"]:
		var a: Animation = animaciones.get_animation(nombre)
		_comprobar(_separacion(a, 0.0, a, a.length) < TIRON, "%s, %s: da un tirón al repetirse" % [tipo, nombre])


## Todos reaccionan distinto según por dónde les den y tienen un movimiento para su habilidad; todo vuelve a la guardia.
func _reacciones_y_habilidad(tipo: String, animaciones: Variant, ataque: Animation, habilidad: String) -> void:
	var suya := habilidad if animaciones.has_animation(habilidad) else "habilidad"
	var golpes := {}
	for nombre: String in VistaCombate.REACCIONES + ([suya] as Array[String]):
		if not animaciones.has_animation(nombre):
			_comprobar(false, "%s: no tiene %s" % [tipo, nombre])
			continue
		var a: Animation = animaciones.get_animation(nombre)
		_comprobar(_separacion(a, 0.0, a, a.length) < TIRON, "%s, %s: no termina en la postura en que empieza" % [tipo, nombre])
		_comprobar(ataque == null or _separacion(a, 0.0, ataque, 0.0) < TIRON * 2.0, "%s, %s: no empieza en la guardia" % [tipo, nombre])
		if nombre == suya:
			continue
		for otro: String in golpes:
			_comprobar(_separacion(a, 0.1, golpes[otro], 0.1) > REACCION_DISTINTA, "%s: %s y %s son iguales" % [tipo, nombre, otro])
		golpes[nombre] = a


## Codos y rodillas doblan en un solo plano, el que marcan en la guardia, en todos los movimientos.
func _bisagras(tipo: String, modelo: Node) -> void:
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	var animador := Modelos.animador_de(modelo)
	for doblez in [["forearm", ["hand", "blade"]], ["shin", ["tarsus", "foot"]]]:
		for lado in [".L", ".R"]:
			var hueso := esqueleto.find_bone(doblez[0] + lado)
			var punta := esqueleto.find_bone(doblez[1][0] + lado)
			if punta < 0:
				punta = esqueleto.find_bone(doblez[1][1] + lado)
			var arriba := esqueleto.get_bone_rest(hueso).origin
			var abajo := esqueleto.get_bone_rest(punta).origin.normalized()
			var eje := arriba.cross(_giro_de(animador, "atacar", hueso, esqueleto, 0.0) * abajo).normalized()
			for nombre: String in ["andar"] + VistaCombate.REACCIONES + VistaCombate.HABILIDADES + Ataques.NOMBRES:
				if not animador.has_animation(nombre):
					continue  # Solo el del titán trae "tenaza".
				var peor := 0.0
				for f in int(animador.get_animation(nombre).length * 30.0) + 1:
					peor = maxf(peor, absf(rad_to_deg(asin(clampf(eje.dot(_giro_de(animador, nombre, hueso, esqueleto, f / 30.0) * abajo), -1.0, 1.0)))))
				_comprobar(peor < TORCIDO, "%s, %s: %s se tuerce %d grados" % [tipo, nombre, doblez[0] + lado, peor])


func _giro_de(animador: AnimationPlayer, nombre: String, hueso: int, esqueleto: Skeleton3D, t: float) -> Quaternion:
	var a := animador.get_animation(nombre)
	for pista in a.get_track_count():
		if a.track_get_type(pista) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(pista)).ends_with(":" + esqueleto.get_bone_name(hueso)):
			return a.rotation_track_interpolate(pista, t)
	return esqueleto.get_bone_rest(hueso).basis.get_rotation_quaternion()


## En un combate, cada bicho usa todos sus ataques y no repite el último; y el estilo de cada uno tiene su sonido.
func _alternancia(unidades: Dictionary) -> void:
	var efectos := DatosJuego.efectos()
	for tipo: String in unidades:
		var vista := VistaCombate.new()
		vista.unidades = unidades
		root.add_child(vista)
		var combate := Combate.new(unidades, [[tipo, 3, 0]], [["mantis", 3, 0]], 1)
		vista.preparar(combate, true)
		var vistos := {}
		var antes := ""
		var repetidos := 0
		for n in 40:
			combate.paso_ataque[0] = n + 1
			vista.ataques.elegir(vista._animadores)
			var ataque := vista.ataques.animacion(0)
			repetidos += int(ataque == antes)
			antes = ataque
			vistos[ataque] = true
			_comprobar(efectos.sonidos.has(vista.ataques.estilo(0)), "%s, %s: sin sonido" % [tipo, ataque])
		_comprobar(vistos.size() == Ataques.NOMBRES.size(), "%s: usa %d ataques" % [tipo, vistos.size()])
		_comprobar(repetidos <= 1, "%s: repite ataque" % tipo)
		vista.free()


## Un golpe desde cada lado se recibe con la animación de ese lado, mire el bicho a donde mire.
func _direcciones(unidades: Dictionary) -> void:
	var vista := VistaCombate.new()
	vista.unidades = unidades
	root.add_child(vista)
	vista.preparar(Combate.new(unidades, [["mantis", 3, 0]], [["mantis", 3, 0]], 1), true)
	for rumbo: float in [0.0, 1.0, PI, -2.0]:
		vista._rumbo[0] = rumbo
		var mira := Basis(Vector3.UP, rumbo)
		for desde: Array in [["golpe", Vector3.FORWARD], ["golpe_atras", Vector3.BACK], ["golpe_izquierda", Vector3.LEFT], ["golpe_derecha", Vector3.RIGHT]]:
			var cual := vista._reaccion(0, mira * -(desde[1] as Vector3))
			_comprobar(cual == desde[0], "mirando a %.1f, desde %s sale %s" % [rumbo, desde[0], cual])
	vista.free()


## En combates de verdad: cada cual hace la animación de su habilidad, salen golpes de todos los lados y la araña tira hilos.
func _en_combate(unidades: Dictionary) -> void:
	var faltan := unidades.keys()
	var vistas := {}
	var hilos := 0
	var pares := []
	for n in unidades.size():
		pares.append([unidades.keys()[n], "milpies" if n % 2 == 0 else "arana_tejedora"])
	for par: Array in pares:
		var vista := VistaCombate.new()
		vista.unidades = unidades
		root.add_child(vista)
		var combate := Combate.new(unidades, [[par[0], 3, 0], ["mantis", 5, 0]], [[par[1], 3, 0], ["milpies", 5, 0]], 1)
		vista.preparar(combate, true)
		while combate.ganador == Combate.EN_CURSO and combate.paso < 900:
			combate.avanzar()
			for k in 2:
				vista.actualizar(0.025, 0.5 * (k + 1))
			hilos = maxi(hilos, vista.hilos.multimesh.visible_instance_count)
			for i in combate.cantidad:
				var haciendo := vista._animadores[i].current_animation
				vistas[haciendo] = true
				if haciendo in VistaCombate.HABILIDADES:
					faltan.erase(combate.escuadrones[combate.escuadron[i]].tipo)
		vista.free()
	_comprobar(faltan.is_empty(), "en combate no se ve la habilidad de %s" % [faltan])
	for nombre in VistaCombate.REACCIONES:
		_comprobar(vistas.has(nombre), "en combate no se ve %s" % nombre)
	_comprobar(hilos > 0, "la araña no tira hilos")


## Lo que más se separa un hueso entre dos momentos, en grados. Las dos animaciones llevan las pistas en el mismo orden.
func _separacion(una: Animation, t: float, otra: Animation, u: float) -> float:
	var mayor := 0.0
	for pista in una.get_track_count():
		if una.track_get_type(pista) == Animation.TYPE_ROTATION_3D:
			mayor = maxf(mayor, rad_to_deg(una.rotation_track_interpolate(pista, t).angle_to(otra.rotation_track_interpolate(pista, u))))
	return mayor


func _comprobar(bien: bool, que: String) -> void:
	if not bien:
		_fallos += 1
		print("FALLO: ", que)
