class_name VistaCombate
extends Node3D
## Dibuja un Combate. Solo lee de él; nunca lo modifica.

## Formas de marcar el bando.
enum Marca { CIRCULO, FOCO, CONTORNO, TENIDO }

const SEGUNDOS_CADAVER := 1.2
const SEGUNDOS_GOLPE := 0.35

var combate: Combate
var con_huesos := false
var marca := Marca.CIRCULO
var colores: Array[Color] = [Color("2f8dff"), Color("ff3b30")]
var triangulos_totales := 0

var _materiales: Array[Dictionary] = []  # {material, bando}, para cambiar el color sin reiniciar
var _alto := PackedFloat32Array()
var _rumbo := PackedFloat32Array()
var _fase := PackedFloat32Array()
var _anda := PackedFloat32Array()
var _grupos: Array[Dictionary] = []  # versión ligera: un MultiMesh por tipo y bando
var _anillos: Array[MultiMesh] = []
var _figuras: Array[Node3D] = []  # versión con huesos: un nodo por bicho
var _animadores: Array[AnimationPlayer] = []


func preparar(nuevo: Combate, huesos: bool) -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	_materiales.clear()
	_grupos.clear()
	_anillos.clear()
	_figuras.clear()
	_animadores.clear()
	combate = nuevo
	con_huesos = huesos
	triangulos_totales = 0
	var n := combate.cantidad
	_alto.resize(n)
	_rumbo.resize(n)
	_fase.resize(n)
	_anda.resize(n)
	for i in n:
		_alto[i] = Figuras.ALTURAS[combate.escuadrones[combate.escuadron[i]].tipo]
		_rumbo[i] = 0.0 if combate.bando[i] == Combate.AZUL else PI
		_fase[i] = i * 1.7
		_anda[i] = 0.0
	_crear_anillos()
	if huesos:
		_crear_con_huesos()
	else:
		_crear_ligeros()
	actualizar(0.0, 0.0)


func _crear_anillos() -> void:
	for lado in 2:
		var plano := PlaneMesh.new()
		plano.size = Vector2.ONE
		plano.material = _nuevo_material(lado,
			preload("res://vista/foco.gdshader") if marca == Marca.FOCO else preload("res://vista/anillo.gdshader"))
		var mm := _multimalla(plano, combate.bando.count(lado), false)
		_anillos.append(mm)


func _crear_ligeros() -> void:
	var por_clave := {}
	for i in combate.cantidad:
		var tipo: String = combate.escuadrones[combate.escuadron[i]].tipo
		var clave := "%s/%d" % [tipo, combate.bando[i]]
		if not por_clave.has(clave):
			por_clave[clave] = {"tipo": tipo, "bando": combate.bando[i], "bichos": PackedInt32Array()}
		por_clave[clave].bichos.append(i)
	for grupo: Dictionary in por_clave.values():
		var malla := Figuras.ligera(grupo.tipo)
		var mm := _multimalla(malla, grupo.bichos.size(), true)
		var nodo: MultiMeshInstance3D = get_child(-1)
		nodo.material_override = _material_cuerpo(grupo.bando,
			preload("res://vista/bicho.gdshader"), preload("res://vista/contorno.gdshader"))
		triangulos_totales += Figuras.triangulos(malla) * grupo.bichos.size()
		grupo.multimalla = mm
		_grupos.append(grupo)


func _crear_con_huesos() -> void:
	var materiales: Array[ShaderMaterial] = []
	for lado in 2:
		materiales.append(_material_cuerpo(lado,
			preload("res://vista/bicho_huesos.gdshader"), preload("res://vista/contorno_huesos.gdshader")))
	var animaciones := Animaciones.crear()
	for i in combate.cantidad:
		var malla := Figuras.con_huesos(combate.escuadrones[combate.escuadron[i]].tipo)
		var figura := Node3D.new()
		add_child(figura)
		var esqueleto := Skeleton3D.new()
		esqueleto.name = "Esqueleto"
		for h in Figuras.HUESOS:
			var indice := esqueleto.add_bone(h[0])
			if h[1] != "":
				esqueleto.set_bone_parent(indice, esqueleto.find_bone(h[1]))
			esqueleto.set_bone_rest(indice, Transform3D(Basis.IDENTITY, h[2]))
		esqueleto.reset_bone_poses()
		figura.add_child(esqueleto)
		var cuerpo := MeshInstance3D.new()
		cuerpo.mesh = malla
		cuerpo.material_override = materiales[combate.bando[i]]
		cuerpo.skin = esqueleto.create_skin_from_rest_transforms()
		esqueleto.add_child(cuerpo)
		cuerpo.skeleton = NodePath("..")
		var animador := AnimationPlayer.new()
		animador.add_animation_library("", animaciones)
		figura.add_child(animador)
		animador.root_node = NodePath("..")
		animador.play("esperar")
		animador.seek(fmod(i * 0.37, 1.0))
		_figuras.append(figura)
		_animadores.append(animador)
		triangulos_totales += Figuras.triangulos(malla)


func _multimalla(malla: Mesh, cuantos: int, con_datos: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = con_datos
	mm.mesh = malla
	mm.instance_count = cuantos
	mm.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 6, 20))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	add_child(nodo)
	return mm


func _nuevo_material(lado: int, sombreador: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = sombreador
	material.set_shader_parameter("color_bando", colores[lado])
	_materiales.append({"material": material, "bando": lado})
	return material


func _material_cuerpo(lado: int, sombreador: Shader, contorno: Shader) -> ShaderMaterial:
	var material := _nuevo_material(lado, sombreador)
	material.set_shader_parameter("tinte", 0.6 if marca == Marca.TENIDO else 0.0)
	material.set_shader_parameter("foco", 0.55 if marca == Marca.FOCO else 0.0)
	if marca == Marca.CONTORNO:
		material.next_pass = _nuevo_material(lado, contorno)
	return material


func cambiar_color(lado: int, color: Color) -> void:
	colores[lado] = color
	for m in _materiales:
		if m.bando == lado:
			m.material.set_shader_parameter("color_bando", color)


## entre_pasos (0-1): cuánto falta para el siguiente paso del combate, para que el movimiento sea suave.
func actualizar(delta: float, entre_pasos: float) -> void:
	if combate == null:
		return
	var transformadas: Array[Transform3D] = []
	transformadas.resize(combate.cantidad)
	var golpes := PackedFloat32Array()
	golpes.resize(combate.cantidad)
	var usados: Array[int] = [0, 0]
	var ahora := combate.paso - 1 + entre_pasos

	for i in combate.cantidad:
		var antes := Vector3(combate.x_antes[i], 0, combate.y_antes[i]) / 1000.0
		var despues := Vector3(combate.x[i], 0, combate.y[i]) / 1000.0
		var sitio := antes.lerp(despues, entre_pasos)
		var vivo := combate.vida[i] > 0
		var metros := antes.distance_to(despues) * Combate.PASOS_POR_SEGUNDO

		if vivo and combate.objetivo[i] >= 0:
			var o := combate.objetivo[i]
			var hacia := Vector3(combate.x[o], 0, combate.y[o]) / 1000.0 - despues
			_rumbo[i] = lerp_angle(_rumbo[i], atan2(-hacia.x, -hacia.z), minf(1.0, delta * 10.0))
		var andando := vivo and metros > 0.6 and combate.ganador == Combate.EN_CURSO
		_anda[i] = move_toward(_anda[i], 1.0 if andando else 0.0, delta * 6.0)
		_fase[i] += delta * (2.0 + _anda[i] * 5.0 * maxf(metros, 1.0) / _alto[i])
		var desde_golpe := (ahora - combate.paso_ataque[i]) / Combate.PASOS_POR_SEGUNDO
		if vivo and desde_golpe >= 0.0 and desde_golpe < SEGUNDOS_GOLPE:
			golpes[i] = sin(desde_golpe / SEGUNDOS_GOLPE * PI)

		var base := Basis(Vector3.UP, _rumbo[i])
		var escala := _alto[i]
		if not vivo:
			# Cae de espaldas y desaparece, para no llenar el suelo de cadáveres.
			var caida := (ahora - combate.paso_muerte[i]) / Combate.PASOS_POR_SEGUNDO
			base *= Basis(Vector3.RIGHT, clampf(caida * 5.0, 0.0, 1.0) * PI / 2.0)
			escala *= clampf((SEGUNDOS_CADAVER - caida) * 3.0, 0.0, 1.0)
		transformadas[i] = Transform3D(base.scaled(Vector3.ONE * maxf(escala, 0.0001)), sitio)

		var lado := combate.bando[i]
		var ancho := combate.radio[i] * (4.6 if marca == Marca.FOCO else 2.5) / 1000.0 if vivo else 0.0001
		_anillos[lado].set_instance_transform(usados[lado],
			Transform3D(Basis.from_scale(Vector3(ancho, 1, ancho)), sitio + Vector3(0, 0.02 + i * 0.0001, 0)))
		usados[lado] += 1

	if con_huesos:
		_mover_figuras(transformadas, golpes)
	else:
		for grupo in _grupos:
			var mm: MultiMesh = grupo.multimalla
			var k := 0
			for i: int in grupo.bichos:
				mm.set_instance_transform(k, transformadas[i])
				mm.set_instance_custom_data(k, Color(fmod(_fase[i], TAU * 2.0), _anda[i], golpes[i], 0))
				k += 1


func _mover_figuras(transformadas: Array[Transform3D], golpes: PackedFloat32Array) -> void:
	for i in _figuras.size():
		_figuras[i].transform = transformadas[i]
		var visible_ahora := transformadas[i].basis.x.length() > 0.001
		_figuras[i].visible = visible_ahora
		var animador := _animadores[i]
		if combate.vida[i] <= 0:
			if animador.active:
				animador.active = false
			continue
		var quiere := "esperar"
		if golpes[i] > 0.0:
			quiere = "atacar"
		elif _anda[i] > 0.5:
			quiere = "andar"
		if animador.current_animation != quiere:
			animador.play(quiere, 0.12)


## Dónde poner la barra de vida de un escuadrón: encima del centro de los que quedan vivos.
func centro_escuadron(e: int) -> Vector3:
	var datos := combate.escuadrones[e]
	var suma := Vector3.ZERO
	var vivos := 0
	for i in range(datos.primero, datos.primero + datos.bichos):
		if combate.vida[i] > 0:
			suma += Vector3(combate.x[i], 0, combate.y[i]) / 1000.0
			vivos += 1
	return suma / maxi(vivos, 1) + Vector3(0, _alto[datos.primero] * 1.15, 0)
