class_name Retratos
extends Node
## Una foto de cada bicho para la tienda, hecha con el mismo modelo que pelea.

const TAMANO := 224

var _texturas := {}


func de(tipo: String) -> Texture2D:
	if not _texturas.has(tipo):
		_texturas[tipo] = _fotografiar(tipo)
	return _texturas[tipo]


func _fotografiar(tipo: String) -> Texture2D:
	var estudio := SubViewport.new()
	estudio.size = Vector2i(TAMANO, TAMANO)
	estudio.own_world_3d = true
	estudio.transparent_bg = true
	estudio.msaa_3d = Viewport.MSAA_4X
	estudio.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(estudio)
	var luz := Escenario.sol()
	luz.rotation_degrees = Vector3(-35, 150, 0)
	luz.shadow_enabled = false
	estudio.add_child(luz)
	var bicho: Node3D
	if Modelos.escena(tipo) != null:
		bicho = Modelos.crear(tipo)
		luz.light_energy = 4.0  # Sus texturas son oscuras y aquí no hay contorno que las recorte.
		Modelos.animador_de(bicho).ready.connect(func() -> void: Modelos.animador_de(bicho).play("esperar"))
	else:
		var figura := MeshInstance3D.new()
		figura.mesh = Figuras.con_huesos(tipo)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.45
		figura.material_override = material
		bicho = figura
	estudio.add_child(bicho)
	var camara := Camera3D.new()
	camara.fov = 24
	camara.environment = Escenario.ambiente()
	estudio.add_child(camara)
	camara.look_at_from_position(Vector3(-0.95, 1.05, -2.5), Vector3(0, 0.52, 0))
	return estudio.get_texture()
