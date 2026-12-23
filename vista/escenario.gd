class_name Escenario
extends RefCounted
## Suelo, luz y ambiente, iguales en el juego y en la prueba de rendimiento.


static func montar(padre: Node3D) -> void:
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 60)
	suelo.mesh = plano
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/suelo.gdshader")
	suelo.material_override = material
	padre.add_child(suelo)
	padre.add_child(sol())
	var entorno := WorldEnvironment.new()
	entorno.environment = ambiente()
	padre.add_child(entorno)


static func sol() -> DirectionalLight3D:
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-55, -35, 0)
	luz.light_energy = 1.5
	luz.light_color = Color("fff1dc")
	luz.shadow_enabled = true
	luz.directional_shadow_max_distance = 45.0
	return luz


static func ambiente() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("14161a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a9b8d0")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e
