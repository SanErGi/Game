extends SceneTree
## Los modelos del estilo estilizado tienen que ir a la par de los de siempre, y el cambio de estilo no debe mezclar los dos:
##   godot --headless --path . --script res://pruebas/pruebas_estilo.gd

## Los rediseñados directamente en el estilo nuevo, sin pasar por pinta.py: pueden tener otros huesos y otros tiempos.
const PROPIOS: Array[String] = ["hormiga_obrera"]

var _fallos := 0


func _initialize() -> void:
	var tipos := 0
	for archivo in DirAccess.get_files_at("res://modelos"):
		if not archivo.ends_with(".glb"):
			continue
		tipos += 1
		var tipo := archivo.get_basename()
		var fotos: Array[Dictionary] = []
		for estilizado: bool in [false, true, false]:
			Estilizado.activo = estilizado
			_comprobar((Estilizado.pintura(tipo) != null) == estilizado, "%s: pintura solo con el estilo puesto" % tipo)
			fotos.append(_describir(tipo))
		_comprobar(fotos[1].malla != fotos[0].malla and fotos[2].malla == fotos[0].malla, "%s: cada estilo usa su modelo" % tipo)
		if PROPIOS.has(tipo):
			for nombre: String in fotos[0].animaciones:
				_comprobar(fotos[1].animaciones.has(nombre), "%s: le falta la animación %s" % [tipo, nombre])
			continue
		_comprobar(fotos[1].huesos == fotos[0].huesos, "%s: mismos huesos en los dos estilos" % tipo)
		_comprobar(fotos[1].animaciones == fotos[0].animaciones,
			"%s: mismas animaciones en los dos estilos (si no, hay que volver a pasar pinta.py)" % tipo)
	_comprobar(tipos >= 10, "hay modelos que comprobar")
	Estilizado.activo = true
	_comprobar(Estilizado.pintura("titan_hercules") == Estilizado.pintura("escarabajo_rinoceronte"), "el titán lleva la pintura del rinoceronte")
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(mini(_fallos, 1))


func _describir(tipo: String) -> Dictionary:
	var modelo := Modelos.crear(tipo)
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	var huesos := []
	for h in esqueleto.get_bone_count():
		huesos.append([esqueleto.get_bone_name(h), esqueleto.get_bone_parent(h)])
	var animaciones := {}
	var animador := Modelos.animador_de(modelo)
	for nombre in animador.get_animation_list():
		animaciones[nombre] = snappedf(animador.get_animation(nombre).length, 0.01)
	var malla: Mesh = Modelos.mallas_de(modelo)[0].mesh
	modelo.free()
	return {"huesos": huesos, "animaciones": animaciones, "malla": malla}


func _comprobar(bien: bool, que: String) -> void:
	if not bien:
		_fallos += 1
		print("FALLO: ", que)
