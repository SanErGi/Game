extends SceneTree
## Pruebas de las animaciones de ataque, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_ataques.gd

## Grados que puede moverse un hueso entre el principio y el final: si no vuelve a la guardia, se ve un tirón.
const TIRON := 2.0
## Grados que tiene que separarse algún hueso de dos ataques para darlos por distintos.
const DISTINTOS := 25.0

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
			_comprobar(false, "%s: no tiene ataque propio" % tipo)
			continue
		var animacion: Animation = (Modelos.animador_de(modelo) if con_modelo else figuras[tipo]).get_animation("atacar")
		var cadencia: float = unidades[tipo].espera / float(Combate.PASOS_POR_SEGUNDO)
		_comprobar(animacion.length <= cadencia, "%s: el ataque dura %.2f s y ataca cada %.2f" % [tipo, animacion.length, cadencia])
		_comprobar(_separacion(animacion, 0.0, animacion, animacion.length) < TIRON, "%s: no termina en la postura en que empieza" % tipo)
		if not con_modelo:
			for otro: String in provisionales:
				var mayor := 0.0
				for k in 11:
					mayor = maxf(mayor, _separacion(animacion, k / 30.0, provisionales[otro], k / 30.0))
				_comprobar(mayor > DISTINTOS, "%s y %s atacan igual" % [tipo, otro])
			provisionales[tipo] = animacion
		if modelo != null:
			modelo.free()
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)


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
