extends SceneTree
## Pruebas de la vida de fondo de la pradera, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_vida.gd

var _fallos := 0
var _pradera := Pradera.new()
var _vista := VistaCombate.new()
var _empezado := false


func _initialize() -> void:
	root.add_child(_pradera)
	root.add_child(_vista)


func _process(_delta: float) -> bool:
	if _empezado:
		return true
	_empezado = true
	_mariposas()
	_pisadas()
	_no_cambia_el_combate()
	_apagar()
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)
	return false


func _mariposas() -> void:
	var vida := _pradera.vida
	var dentro := 0
	var vuelos := 0
	var pajaros := 0
	# Sin ventana no se puede leer lo que hay en un MultiMesh: se mira lo que se iba a escribir.
	for paso in 60 * 300:
		var posadas := vida._mariposas.filter(func(m: Dictionary) -> bool: return m.t >= 1.0).size()
		var habia := vida._pajaro.visible
		vida._process(1.0 / 60.0)
		pajaros += int(vida._pajaro.visible and not habia)
		vuelos += int(vida._mariposas.filter(func(m: Dictionary) -> bool: return m.t >= 1.0).size() < posadas)
		for n in VidaDeFondo.MARIPOSAS:
			var sitio := vida._mariposas[n].sitio as Vector3
			dentro += int(maxf(absf(sitio.x), absf(sitio.z)) < Pradera.MEDIO_TABLERO)
	_comprobar(dentro == 0, "en cinco minutos ninguna mariposa pasa por encima del tablero")
	_comprobar(vuelos > 30, "y no se quedan quietas (%d vuelos)" % vuelos)
	_comprobar(pajaros >= 7 and pajaros <= 16, "pasan pájaros de vez en cuando (%d)" % pajaros)


func _pisadas() -> void:
	var p := Pisadas.new()
	var vivo := PackedByteArray([1])
	var radio := PackedFloat32Array([0.3])
	for k in 11:
		p.avanzar(0.1, [Vector3(k * 0.1, 0, 0)], radio, vivo)
	_comprobar(p._siguiente == 2, "un bicho que anda un metro deja dos huellas")
	p.avanzar(0.1, [Vector3(1.0, 1.0, 0)], radio, vivo)
	_comprobar(not Pisadas.toca_el_suelo(Vector3(1.0, 1.0, 0)) and p._siguiente == 2, "en el aire no pisa")
	p.avanzar(0.1, [Vector3(4.0, 0, 0)], radio, vivo)
	_comprobar(p._siguiente == 2, "un salto no deja rastro por donde ha volado")
	p.avanzar(0.1, [Vector3(4.6, 0, 0)], radio, PackedByteArray([0]))
	_comprobar(p._siguiente == 2, "un caído no deja rastro")
	p.free()


func _no_cambia_el_combate() -> void:
	_vista.unidades = DatosJuego.unidades()
	_pradera.vida.vista = _vista
	var ejercito: Dictionary = DatosJuego.ejercitos().maximo
	var visto := Combate.new(_vista.unidades, ejercito.azul, ejercito.rojo, 4)
	var solo := Combate.new(_vista.unidades, ejercito.azul, ejercito.rojo, 4)
	_vista.preparar(visto, false)
	var tardado := 0
	for paso in 200:
		visto.avanzar()
		solo.avanzar()
		_vista.actualizar(0.05, 0.5)
		var t := Time.get_ticks_usec()
		_pradera.vida._process(0.05)
		tardado += Time.get_ticks_usec() - t
	_comprobar(visto.huella() == solo.huella(), "mirar el combate no lo cambia")
	print("  %d bichos: la vida de fondo tarda %.2f ms por fotograma" % [visto.cantidad, tardado / 200000.0])


func _apagar() -> void:
	_pradera.mostrar_vida(false)
	_comprobar(not _pradera.vida.is_processing() and not _pradera.vida.visible and not _pradera._cesped.visible \
		and _pradera.vida.pisadas.render_target_update_mode == SubViewport.UPDATE_DISABLED, "apagada no calcula ni dibuja nada")


func _comprobar(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLO  ") + texto)
	if not bien:
		_fallos += 1
