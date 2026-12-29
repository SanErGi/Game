class_name Retratos
extends Node
## Una foto de cada bicho para la tienda, hecha con el mismo modelo que pelea.

const TAMANO := 224

var _estudios := {}


func de(tipo: String) -> Texture2D:
	if not _estudios.has(tipo):
		var estudio := SubViewport.new()
		estudio.size = Vector2i(TAMANO, TAMANO)
		estudio.own_world_3d = true
		estudio.transparent_bg = true
		estudio.msaa_3d = Viewport.MSAA_4X
		add_child(estudio)
		_estudios[tipo] = estudio
		_fotografiar(tipo, estudio)
	return _estudios[tipo].get_texture()


## Al cambiar de estilo. Las fotos que ya se ven en la tienda cambian solas.
func repetir() -> void:
	for tipo: String in _estudios:
		for cosa: Node in _estudios[tipo].get_children():
			_estudios[tipo].remove_child(cosa)
			cosa.queue_free()
		_fotografiar(tipo, _estudios[tipo])


func _fotografiar(tipo: String, estudio: SubViewport) -> void:
	estudio.render_target_update_mode = SubViewport.UPDATE_ONCE
	var luz := Escenario.sol()
	luz.rotation_degrees = Vector3(-35, 150, 0)
	luz.shadow_enabled = false
	estudio.add_child(luz)
	var bicho: Node3D
	if Modelos.escena(tipo) != null:
		bicho = Modelos.crear(tipo)
		Modelos.animador_de(bicho).ready.connect(func() -> void: Modelos.animador_de(bicho).play("esperar"))
		var pintura := Estilizado.pintura(tipo)
		if pintura != null:
			_pintar(bicho, pintura)
		else:
			luz.light_energy = 4.0  # Sus texturas son oscuras y aquí no hay contorno que las recorte.
	else:
		var figura := MeshInstance3D.new()
		figura.mesh = Figuras.con_huesos(tipo)
		if Estilizado.activo:
			var pintado := ShaderMaterial.new()
			pintado.shader = preload("res://vista/bicho_estilizado.gdshader")
			pintado.set_shader_parameter("con_texturas", false)
			pintado.set_shader_parameter("color_bando", Color.BLACK)
			figura.material_override = pintado
		else:
			var material := StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			material.roughness = 0.45
			figura.material_override = material
		bicho = figura
	estudio.add_child(bicho)
	var camara := Camera3D.new()
	camara.fov = 26
	camara.environment = Escenario.ambiente()
	estudio.add_child(camara)
	camara.look_at_from_position(Vector3(-0.95, 1.05, -2.5), Vector3(0, 0.52, 0))


func _pintar(bicho: Node3D, pintura: Texture2D) -> void:
	for malla: MeshInstance3D in Modelos.mallas_de(bicho):
		for s in malla.mesh.get_surface_count():
			var original: BaseMaterial3D = malla.mesh.surface_get_material(s)
			var es_ala := original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			var material := ShaderMaterial.new()
			material.shader = preload("res://vista/bicho_ala.gdshader") if es_ala else preload("res://vista/bicho_estilizado.gdshader")
			material.set_shader_parameter("textura_color", original.albedo_texture if es_ala else pintura)
			if es_ala:
				material.set_shader_parameter("viveza", 1.0)
			malla.set_surface_override_material(s, material)
