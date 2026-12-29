class_name Modelos
extends RefCounted
## Carga los modelos definitivos. Basta con dejar en /modelos un archivo <tipo de unidad>.glb:
## unas 2 unidades de alto, pies en 0, mirando a +Z y con las animaciones esperar, andar, atacar (y, si los tiene, atacar2 y atacar3),
## golpe y morir. Si trae golpe_atras, golpe_izquierda y golpe_derecha, se usan según por dónde le den, y habilidad, o una con el
## nombre de su habilidad, al lanzarla. Si trae gesto y victoria, las hace mientras espera y al ganar. Los tipos sin archivo siguen usando la figura provisional.

const ALTO_DE_TRABAJO := 2.0
## Unidades por segundo que recorre "andar" a velocidad 1, para que los pies no patinen.
const PASO_POR_SEGUNDO := 2.5
const EN_BUCLE: Array[String] = ["esperar", "andar"]

## Colas demasiado largas para su casilla: cuántos grados se dobla de lado cada hueso, sumados a los de la animación.
const RECOGER := {
	"milpies": {"cola2": -25.0, "cola3": -45.0, "cola4": -45.0, "cola5": -30.0, "cola6": 0.0, "cola7": 25.0},
}

## Los que aún no tienen su propio modelo y usan el de otro. En cuanto exista su .glb, manda ese.
const PRESTADOS := {"titan_hercules": "escarabajo_rinoceronte"}

static var _escenas := {}
static var _recogidas := {}  # animaciones ya cambiadas: son las mismas para todos los bichos de un tipo


static func escena(tipo: String) -> PackedScene:
	var clave := Estilizado.clave(tipo)
	if not _escenas.has(clave):
		var ruta := Estilizado.modelo(tipo)
		if ResourceLoader.exists(ruta):
			_escenas[clave] = load(ruta)
		else:
			_escenas[clave] = escena(PRESTADOS[tipo]) if PRESTADOS.has(tipo) else null
	return _escenas[clave]


## Devuelve el modelo mirando a -Z y con 1 m de alto, como las figuras provisionales.
static func crear(tipo: String) -> Node3D:
	var modelo: Node3D = escena(tipo).instantiate()
	modelo.rotation.y = PI
	modelo.scale = Vector3.ONE / ALTO_DE_TRABAJO
	var animador := animador_de(modelo)
	if RECOGER.has(tipo) and not _recogidas.has(Estilizado.clave(tipo)):
		_recogidas[Estilizado.clave(tipo)] = true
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


static func es_prestado(tipo: String) -> bool:
	return PRESTADOS.has(tipo) and escena(tipo) == escena(PRESTADOS[tipo])


## El cuerno largo del escarabajo hércules, mientras el titán use el modelo del rinoceronte: sale del tórax y se curva
## hacia delante por encima de la cabeza.
static func poner_cuerno(modelo: Node, material: Material) -> void:
	const TRAMOS := 14
	const LADOS := 10
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	var puntos: Array[Vector3] = [Vector3(0, 1.72, 0.0), Vector3(0, 2.5, 0.0), Vector3(0, 3.25, 0.75), Vector3(0, 2.75, 1.75)]
	var malla := SurfaceTool.new()
	malla.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in TRAMOS + 1:
		var t := float(n) / TRAMOS
		var centro := puntos[0].bezier_interpolate(puntos[1], puntos[2], puntos[3], t)
		var hacia := puntos[0].bezier_derivative(puntos[1], puntos[2], puntos[3], t).normalized()
		var arriba := hacia.cross(Vector3.RIGHT)
		# Algo más grueso en cada anillo, como los cuernos de verdad.
		var grosor := lerpf(0.17, 0.012, pow(t, 0.8)) * (1.06 if n % 2 == 0 else 0.97)
		for k in LADOS + 1:
			var a := TAU * k / LADOS
			var fuera := Vector3.RIGHT * cos(a) * 0.8 + arriba * sin(a)
			malla.set_normal(fuera.normalized())
			malla.set_uv(Vector2(float(k) / LADOS, t))
			malla.add_vertex(centro + fuera * grosor)
	for n in TRAMOS:
		for k in LADOS:
			var a := n * (LADOS + 1) + k
			var b := a + LADOS + 1
			for indice: int in [a, b, a + 1, a + 1, b, b + 1]:
				malla.add_index(indice)
	var cuerno := MeshInstance3D.new()
	cuerno.mesh = malla.commit()
	cuerno.material_override = material
	var sujeto := BoneAttachment3D.new()
	esqueleto.add_child(sujeto)
	sujeto.bone_name = "chest"
	cuerno.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("chest")).affine_inverse()
	sujeto.add_child(cuerno)
