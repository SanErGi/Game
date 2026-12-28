class_name Modelos
extends RefCounted
## Carga los modelos definitivos. Basta con dejar en /modelos un archivo <tipo de unidad>.glb:
## unas 2 unidades de alto, pies en 0, mirando a +Z y con las animaciones esperar, andar, atacar (y, si los tiene, atacar2 y atacar3),
## golpe y morir. Si trae otra llamada habilidad, se usa al lanzarla. Los tipos sin archivo siguen usando la figura provisional.

const ALTO_DE_TRABAJO := 2.0
## Unidades por segundo que recorre "andar" a velocidad 1, para que los pies no patinen.
const PASO_POR_SEGUNDO := 2.5
const EN_BUCLE: Array[String] = ["esperar", "andar"]

## Colas demasiado largas para su casilla: cuántos grados se dobla de lado cada hueso, sumados a los de la animación.
const RECOGER := {
	"milpies": {"cola2": -25.0, "cola3": -45.0, "cola4": -45.0, "cola5": -30.0, "cola6": 0.0, "cola7": 25.0},
}

static var _escenas := {}
static var _recogidas := {}  # animaciones ya cambiadas: son las mismas para todos los bichos de un tipo


static func escena(tipo: String) -> PackedScene:
	if not _escenas.has(tipo):
		var ruta := "res://modelos/%s.glb" % tipo
		_escenas[tipo] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _escenas[tipo]


## Devuelve el modelo mirando a -Z y con 1 m de alto, como las figuras provisionales.
static func crear(tipo: String) -> Node3D:
	var modelo: Node3D = escena(tipo).instantiate()
	modelo.rotation.y = PI
	modelo.scale = Vector3.ONE / ALTO_DE_TRABAJO
	var animador := animador_de(modelo)
	if RECOGER.has(tipo) and not _recogidas.has(tipo):
		_recogidas[tipo] = true
		_recoger(modelo, animador, RECOGER[tipo])
	for nombre in EN_BUCLE:
		animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	return modelo


static func _recoger(modelo: Node, animador: AnimationPlayer, grados: Dictionary) -> void:
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for nombre in animador.get_animation_list():
		var animacion := animador.get_animation(nombre)
		for pista in animacion.get_track_count():
			var hueso := animacion.track_get_path(pista).get_concatenated_subnames()
			if animacion.track_get_type(pista) != Animation.TYPE_ROTATION_3D or not grados.has(hueso):
				continue
			# El giro es sobre la vertical del mundo, así que se pasa a los ejes del hueso padre.
			var padre := esqueleto.get_bone_global_rest(esqueleto.get_bone_parent(esqueleto.find_bone(hueso))).basis.get_rotation_quaternion()
			var giro := padre.inverse() * Quaternion(Vector3.UP, -deg_to_rad(grados[hueso])) * padre
			for clave in animacion.track_get_key_count(pista):
				animacion.track_set_key_value(pista, clave, giro * (animacion.track_get_key_value(pista, clave) as Quaternion))


static func animador_de(modelo: Node) -> AnimationPlayer:
	return modelo.find_children("*", "AnimationPlayer", true, false)[0]


static func mallas_de(modelo: Node) -> Array[Node]:
	return modelo.find_children("*", "MeshInstance3D", true, false)
