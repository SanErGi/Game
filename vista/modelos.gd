class_name Modelos
extends RefCounted
## Carga los modelos definitivos. Basta con dejar en /modelos un archivo <tipo de unidad>.glb:
## unas 2 unidades de alto, pies en 0, mirando a +Z y con las animaciones esperar, andar, atacar,
## golpe y morir. Los tipos sin archivo siguen usando la figura provisional.

const ALTO_DE_TRABAJO := 2.0
## Unidades por segundo que recorre "andar" a velocidad 1, para que los pies no patinen.
const PASO_POR_SEGUNDO := 2.2
const EN_BUCLE: Array[String] = ["esperar", "andar"]
const COMPARTIDOS := {"hormiga_obrera_12": "hormiga_obrera"}

static var _escenas := {}


static func escena(tipo: String) -> PackedScene:
	var nombre: String = COMPARTIDOS.get(tipo, tipo)
	if not _escenas.has(nombre):
		var ruta := "res://modelos/%s.glb" % nombre
		_escenas[nombre] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _escenas[nombre]


## Devuelve el modelo mirando a -Z y con 1 m de alto, como las figuras provisionales.
static func crear(tipo: String) -> Node3D:
	var modelo: Node3D = escena(tipo).instantiate()
	modelo.rotation.y = PI
	modelo.scale = Vector3.ONE / ALTO_DE_TRABAJO
	var animador := animador_de(modelo)
	for nombre in EN_BUCLE:
		animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	return modelo


static func animador_de(modelo: Node) -> AnimationPlayer:
	return modelo.find_children("*", "AnimationPlayer", true, false)[0]


static func mallas_de(modelo: Node) -> Array[Node]:
	return modelo.find_children("*", "MeshInstance3D", true, false)
