class_name VidaDeFondo
extends Node3D
## Lo que se mueve en la pradera sin tener que ver con el combate: la hierba que apartan los bichos, el polen, las
## mariposas y la sombra de algún pájaro. Solo adorna, y nada visible vuela por encima del tablero.

const MOTAS := 200
const CAJA := AABB(Vector3(-17, 0.3, -14), Vector3(34, 6.5, 25))
const MARIPOSAS := 6
const TAMANO_MARIPOSA := 0.75  # metros de cada ala
const METROS_POR_SEGUNDO := 2.6
const SE_ASUSTA := 2.4  # si un bicho se acerca más, echa a volar
const BORDE := Pradera.MEDIO_TABLERO + 0.9  # más cerca del tablero no vuelan
const ENTRE_PAJAROS := Vector2(18.0, 35.0)  # segundos, mínimo y máximo
const PAJARO_VUELA := 15.0  # metros por segundo
const PAJARO_ALTO := 16.0
const PAJARO_RECORRE := 70.0

var pisadas := Pisadas.new()
var vista: VistaCombate

var _azar := RandomNumberGenerator.new()
var _flores: Array[Vector3] = []
var _mariposas: Array[Dictionary] = []  # {de, a, por, t, dura, espera, fase, rumbo, sitio}
var _malla_mariposas := MultiMesh.new()
var _pajaro := MeshInstance3D.new()
var _falta_pajaro := 9.0
var _pajaro_por := Vector3.ZERO  # por dónde pasa su sombra
var _pajaro_va := Vector3.ZERO
var _pajaro_en := INF  # metros recorridos; INF si no hay ninguno
var _combate: Combate
var _radios := PackedFloat32Array()
var _sitios := PackedVector3Array()
var _vivos := PackedByteArray()


## flores: dónde se pueden posar las mariposas.
func _init(flores: Array[Vector3]) -> void:
	_azar.seed = 5
	for flor in flores:
		if flor.z < 9.5 and flor.z > -14.0 and absf(flor.x) < 15.0 and maxf(absf(flor.x), absf(flor.z)) > BORDE:
			_flores.append(flor)
	add_child(pisadas)
	_crear_polen()
	_crear_mariposas()
	_crear_pajaro()


func encender(si: bool) -> void:
	visible = si
	set_process(si)
	pisadas.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if vista != null and vista.combate != null:
		_leer_bichos()
		pisadas.avanzar(delta, _sitios, _radios, _vivos)
	_mover_mariposas(delta)
	_mover_pajaro(delta)


func _leer_bichos() -> void:
	var c := vista.combate
	if c != _combate:
		_combate = c
		_radios.resize(c.cantidad)
		_sitios.resize(c.cantidad)
		_vivos.resize(c.cantidad)
		for i in c.cantidad:
			_radios[i] = c.radio[i] / 1000.0
	for i in c.cantidad:
		_sitios[i] = vista.sitios[i].origin
		_vivos[i] = int(c.vida[i] > 0)


# --- Polen --------------------------------------------------------------------------------------

func _crear_polen() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/polen.gdshader")
	material.set_shader_parameter("esquina", CAJA.position)
	material.set_shader_parameter("caja", CAJA.size)
	var cuadro := QuadMesh.new()
	cuadro.material = material
	var mm := _multimalla(cuadro, MOTAS)
	for i in MOTAS:
		var sitio := CAJA.position + CAJA.size * Vector3(_azar.randf(), _azar.randf(), _azar.randf())
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, sitio))
		mm.set_instance_custom_data(i, Color(_azar.randf(), _azar.randf_range(0.05, 0.09), _azar.randf_range(0.5, 1.4), _azar.randf_range(0.35, 0.8)))
	_anadir(mm, false)


func _multimalla(malla: Mesh, cuantas: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = cuantas
	mm.custom_aabb = CAJA.grow(3.0)
	return mm


func _anadir(mm: MultiMesh, sombra: bool) -> void:
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)


# --- Mariposas ----------------------------------------------------------------------------------

func _crear_mariposas() -> void:
	var malla := _mariposa()
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/mariposa.gdshader")
	malla.surface_set_material(0, material)
	_malla_mariposas = _multimalla(malla, MARIPOSAS)
	_anadir(_malla_mariposas, true)
	for n in MARIPOSAS:
		var flor := _flores[_azar.randi() % _flores.size()]
		_mariposas.append({"de": flor, "a": flor, "por": flor, "t": 1.0, "dura": 1.0, "espera": _azar.randf_range(0.5, 6.0),
			"fase": _azar.randf() * TAU, "rumbo": _azar.randf() * TAU})


## Mira a -Z. Cada ala es un abanico desde el cuerpo: la de delante, más larga, y la de detrás, redonda.
func _mariposa() -> ArrayMesh:
	const DELANTE: Array[Vector2] = [Vector2(0.04, 0.12), Vector2(0.45, 0.62), Vector2(0.82, 0.78), Vector2(0.95, 0.62), Vector2(0.86, 0.3), Vector2(0.62, 0.02), Vector2(0.04, -0.05)]
	const DETRAS: Array[Vector2] = [Vector2(0.04, 0.0), Vector2(0.6, 0.02), Vector2(0.72, -0.22), Vector2(0.62, -0.5), Vector2(0.4, -0.64), Vector2(0.18, -0.5), Vector2(0.04, -0.2)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for lado: float in [-1.0, 1.0]:
		for ala: Array[Vector2] in [DETRAS, DELANTE]:
			for k in range(1, ala.size() - 1):
				for p: Vector2 in [ala[0], ala[k], ala[k + 1]]:
					st.set_uv(p)
					st.set_uv2(Vector2.RIGHT)
					st.add_vertex(Vector3(p.x * lado, 0.01 if ala == DELANTE else 0.0, -p.y) * TAMANO_MARIPOSA)
	st.set_uv2(Vector2.ZERO)
	var cuerpo: Array[Vector3] = [Vector3(0, 0.03, -0.32), Vector3(0.05, 0.03, -0.05), Vector3(0, 0.03, 0.42), Vector3(-0.05, 0.03, -0.05)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(cuerpo[k] * TAMANO_MARIPOSA)
	return st.commit()


func _mover_mariposas(delta: float) -> void:
	for n in MARIPOSAS:
		var m := _mariposas[n]
		var sitio: Vector3 = m.a
		var angulo := 0.0
		if m.t >= 1.0:
			m.espera -= delta
			m.fase += delta * 1.6
			angulo = 0.75 + 0.6 * sin(m.fase)  # Posada, abre y cierra las alas despacio.
			if m.espera <= 0.0 or _hay_bicho_cerca(m.a):
				_despegar(m)
		else:
			m.t = minf(1.0, m.t + delta / m.dura)
			m.fase += delta * 24.0
			angulo = 0.35 + 0.95 * sin(m.fase)
			var t: float = smoothstep(0.0, 1.0, m.t)
			sitio = (m.de as Vector3).lerp(m.por, t).lerp((m.por as Vector3).lerp(m.a, t), t)
			var antes: Vector3 = m.de if t < 0.01 else m.por
			var va: Vector3 = (m.a - antes).normalized()
			# Vuela a trompicones, como las de verdad.
			var suelta := sin(m.t * PI)
			sitio += Vector3(sin(m.fase * 0.21), 0.9 * sin(m.fase * 0.33), cos(m.fase * 0.17)) * 0.3 * suelta
			m.rumbo = lerp_angle(m.rumbo, atan2(-va.x, -va.z) + 0.5 * sin(m.fase * 0.21), minf(1.0, delta * 5.0))
			if m.t >= 1.0:
				m.espera = _azar.randf_range(2.5, 8.0)
		m.sitio = sitio
		_malla_mariposas.set_instance_transform(n, Transform3D(Basis(Vector3.UP, m.rumbo), sitio + Vector3(0, 0.06, 0)))
		_malla_mariposas.set_instance_custom_data(n, Color(angulo, n % 2, 0, 0))


func _hay_bicho_cerca(sitio: Vector3) -> bool:
	for i in _sitios.size():
		if _vivos[i] and Vector2(_sitios[i].x - sitio.x, _sitios[i].z - sitio.z).length() < SE_ASUSTA:
			return true
	return false


## Elige otra flor a la que se llegue sin cruzar el tablero.
func _despegar(m: Dictionary) -> void:
	for intento in 12:
		var a := _flores[_azar.randi() % _flores.size()]
		var lejos := a.distance_to(m.a)
		if lejos < 1.5 or lejos > 10.0 or cruza_el_tablero(m.a, a) or _hay_bicho_cerca(a):
			continue
		m.de = m.a
		m.a = a
		m.por = (m.de + a) / 2.0 + Vector3(0, _azar.randf_range(1.5, 3.0), 0)
		m.dura = lejos / METROS_POR_SEGUNDO + 0.8
		m.t = 0.0
		return
	m.espera = 1.0


static func cruza_el_tablero(de: Vector3, a: Vector3) -> bool:
	for k in 21:
		var p := de.lerp(a, k / 20.0)
		if maxf(absf(p.x), absf(p.z)) < BORDE:
			return true
	return false


# --- Pájaro -------------------------------------------------------------------------------------

## Solo se ve su sombra, y es una sombra de verdad: cae sobre la hierba y sobre los bichos.
func _crear_pajaro() -> void:
	const PERFIL: Array[Vector2] = [Vector2(0, 1.5), Vector2(0.28, 1.1), Vector2(0.4, 0.55), Vector2(1.6, 0.85), Vector2(2.7, 0.5),
		Vector2(4.0, -0.45), Vector2(2.6, -0.2), Vector2(1.4, -0.3), Vector2(0.42, -0.45), Vector2(0.25, -1.2), Vector2(0.65, -2.1), Vector2(0, -1.9)]
	var puntos := PackedVector2Array(PERFIL)
	for k in range(PERFIL.size() - 2, 0, -1):
		puntos.append(PERFIL[k] * Vector2(-1, 1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in Geometry2D.triangulate_polygon(puntos):
		st.add_vertex(Vector3(puntos[k].x, 0, -puntos[k].y))
	_pajaro.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pajaro.material_override = material
	_pajaro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_pajaro.visible = false
	add_child(_pajaro)


func _mover_pajaro(delta: float) -> void:
	if _pajaro_en == INF:
		_falta_pajaro -= delta
		if _falta_pajaro <= 0.0:
			soltar_pajaro()
		return
	_pajaro_en += delta * PAJARO_VUELA
	if _pajaro_en > PAJARO_RECORRE:
		_pajaro_en = INF
		_pajaro.visible = false
		_falta_pajaro = _azar.randf_range(ENTRE_PAJAROS.x, ENTRE_PAJAROS.y)
		return
	var sombra := _pajaro_por + _pajaro_va * (_pajaro_en - PAJARO_RECORRE / 2.0)
	var luz := Escenario.hacia_donde_da_el_sol()
	_pajaro.position = sombra - luz * (PAJARO_ALTO / -luz.y)
	# Planea, y de vez en cuando da unos aletazos: desde abajo se ve como que encoge las alas.
	var aletea := smoothstep(0.55, 0.7, sin(_pajaro_en * 0.16))
	_pajaro.scale = Vector3(1.0 - 0.32 * aletea * (0.5 + 0.5 * sin(_pajaro_en * 1.1)), 1, 1)


func soltar_pajaro() -> void:
	var rumbo := _azar.randf() * TAU
	_pajaro_va = Vector3(-sin(rumbo), 0, -cos(rumbo))
	_pajaro_por = Vector3(_azar.randf_range(-7, 7), 0, _azar.randf_range(-6, 6))
	_pajaro.rotation.y = rumbo
	_pajaro_en = 0.0
	_pajaro.visible = true
