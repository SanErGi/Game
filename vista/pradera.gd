class_name Pradera
extends Node3D
## La pradera que rodea el tablero, a escala de insecto: briznas y flores más altas que los bichos.
## Es solo decorado: nada entra en el tablero y siempre sale igual.

const MEDIO_TABLERO := 8.0
const RADIO := 27.0  # hasta dónde hay plantas
const LADO_SUELO := 120.0
const PASO_SUELO := 2.0

const VERDE_RAIZ := Color(0.035, 0.06, 0.015)
const VERDE := Color(0.095, 0.175, 0.035)
const VERDE_PUNTA := Color(0.205, 0.29, 0.07)
const SECO := Color(0.3, 0.25, 0.12)

const MANCHAS := preload("res://vista/texturas/manchas.png")

var _azar := RandomNumberGenerator.new()
var _relieve := FastNoiseLite.new()
var _plantas := Node3D.new()
var _cesped: MultiMeshInstance3D
var _que_se_apartan: Array[ShaderMaterial] = []
var _pintables: Array[ShaderMaterial] = []
var _flores: Array[Vector3] = []  # lo alto de cada flor
var vida: VidaDeFondo


func _init() -> void:
	_azar.seed = 11
	_relieve.seed = 3
	_relieve.frequency = 0.045
	_crear_suelo()
	add_child(_plantas)
	var hoja := _material_planta(0.16)
	var flor := _material_planta(0.09)
	# Malla, material, cuántas, distancia mínima al tablero, escala mínima y máxima, da sombra y
	# qué parte del radio ocupa.
	_sembrar(_mata(9, 1.0, 0.08), hoja, 1500, 0.15, 0.4, 0.8, false, 0.12)
	_sembrar(_mata(9, 1.6, 0.1), hoja, 2300, 0.5, 0.45, 0.95, false)
	_sembrar(_mata(8, 3.4, 0.19), hoja, 1300, 1.5, 0.6, 1.3, false)
	_sembrar(_trebol(), flor, 380, 0.3, 0.6, 1.3, false)
	_apuntar_flores(_sembrar(_margarita(), flor, 95, 1.0, 0.7, 1.35, true), 2.2)
	_apuntar_flores(_sembrar(_boton_de_oro(), flor, 110, 0.7, 0.6, 1.2, true), 1.65)
	_sembrar(_flor_de_trebol(), flor, 80, 0.8, 0.6, 1.2, true)
	var piedra := ShaderMaterial.new()
	piedra.shader = preload("res://vista/piedra.gdshader")
	piedra.set_shader_parameter("manchas", MANCHAS)
	_sembrar(_piedra(), piedra, 60, 0.75, 0.2, 0.65, true)
	_sembrar(_piedra(), piedra, 14, 3.0, 1.2, 2.4, true)
	_plantar_cesped()
	vida = VidaDeFondo.new(_flores)
	add_child(vida)
	for material: ShaderMaterial in [hoja, flor, _cesped.material_override]:
		material.set_shader_parameter("pisadas", vida.pisadas.get_texture())
		_que_se_apartan.append(material)
		_pintables.append(material)
	pintar()
	mostrar_vida(true)


## Con el estilo que haya puesto ahora.
func pintar() -> void:
	for material in _pintables:
		material.set_shader_parameter("pintado", Estilizado.pintado())


## Se puede quitar la vegetación en ordenadores justos; el suelo se queda.
func mostrar_plantas(si: bool) -> void:
	_plantas.visible = si


## La hierba del tablero, la que se aparta, el polen, las mariposas y los pájaros.
func mostrar_vida(si: bool) -> void:
	vida.encender(si)
	_cesped.visible = si
	for material in _que_se_apartan:
		material.set_shader_parameter("hay_pisadas", 1.0 if si else 0.0)


func triangulos() -> int:
	var total := 0
	for nodo: MultiMeshInstance3D in _plantas.get_children():
		total += Figuras.triangulos(nodo.multimesh.mesh) * nodo.multimesh.instance_count
	return total


# --- Suelo --------------------------------------------------------------------------------------

static func _fuera(x: float, z: float) -> float:
	return maxf(absf(x), absf(z)) - MEDIO_TABLERO


## Llano en el tablero y ondulado lejos. Por delante sigue llano, para no tapar la vista.
func _altura(x: float, z: float) -> float:
	var lejos := smoothstep(2.0, 12.0, _fuera(x, z)) * (1.0 - smoothstep(4.0, 10.0, z))
	return lejos * (1.0 + _relieve.get_noise_2d(x, z) * 2.4)


func _crear_suelo() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(LADO_SUELO / PASO_SUELO)
	for fila in n + 1:
		for columna in n + 1:
			var x := columna * PASO_SUELO - LADO_SUELO / 2.0
			var z := fila * PASO_SUELO - LADO_SUELO / 2.0
			st.set_uv(Vector2(x, z))
			st.set_normal(Vector3(_altura(x - 0.5, z) - _altura(x + 0.5, z), 1.0, _altura(x, z - 0.5) - _altura(x, z + 0.5)).normalized())
			st.add_vertex(Vector3(x, _altura(x, z), z))
	for fila in n:
		for columna in n:
			var a := fila * (n + 1) + columna
			for k: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_tangents()
	var suelo := MeshInstance3D.new()
	suelo.mesh = st.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/suelo.gdshader")
	material.set_shader_parameter("hierba_color", preload("res://vista/texturas/hierba_color.jpg"))
	material.set_shader_parameter("hierba_normal", preload("res://vista/texturas/hierba_normal.jpg"))
	material.set_shader_parameter("manchas", MANCHAS)
	suelo.material_override = material
	_pintables.append(material)
	add_child(suelo)


# --- Siembra ------------------------------------------------------------------------------------

func _material_planta(viento: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/planta.gdshader")
	material.set_shader_parameter("viento", viento)
	return material


func _sembrar(malla: Mesh, material: Material, cuantas: int, margen: float, menor: float, mayor: float, sombra: bool, reparto := 1.0) -> Array[Transform3D]:
	var caja := malla.get_aabb()
	var alto := caja.end.y
	var ancho := maxf(-caja.position.x, caja.end.x)
	var puestas: Array[Transform3D] = []
	for intento in cuantas * 12:
		if puestas.size() == cuantas:
			break
		# Más densa cerca del tablero, que es donde se mira.
		var lejos := RADIO * reparto * pow(_azar.randf(), 0.75)
		var a_lo_largo := _azar.randf_range(-1.0, 1.0) * (MEDIO_TABLERO + lejos)
		var punto := Vector2(MEDIO_TABLERO + lejos, a_lo_largo).rotated(_azar.randi_range(0, 3) * PI / 2.0)
		var x := punto.x
		var z := punto.y
		var escala := _azar.randf_range(menor, mayor)
		var fuera := _fuera(x, z)
		if fuera < margen + ancho * escala * 0.5:
			continue
		# Entre la cámara y el tablero, solo plantas bajas.
		if z > MEDIO_TABLERO and escala * alto > 0.3 + fuera * 0.55:
			escala = (0.3 + fuera * 0.55) / alto
			if escala < menor * 0.4:
				continue
		var base := Basis(Vector3.UP, _azar.randf() * TAU).scaled(Vector3.ONE * escala)
		puestas.append(Transform3D(base, Vector3(x, _altura(x, z), z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = puestas.size()
	for i in puestas.size():
		mm.set_instance_transform(i, puestas[i])
		mm.set_instance_custom_data(i, Color(_azar.randf(), _azar.randf(), 0))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plantas.add_child(nodo)
	return puestas


func _apuntar_flores(puestas: Array[Transform3D], alto: float) -> void:
	for sitio in puestas:
		_flores.append(sitio * Vector3(0, alto, 0))


## Hierba corta en el tablero, una mata por hueco de una cuadrícula movida al azar. Sin sombra propia y del color
## del suelo, para que los cuadros y los bichos se sigan viendo.
func _plantar_cesped() -> void:
	const POR_LADO := 56
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mata_corta()
	mm.instance_count = POR_LADO * POR_LADO
	var hueco := MEDIO_TABLERO * 2.0 / POR_LADO
	for i in mm.instance_count:
		var x := (i % POR_LADO + _azar.randf()) * hueco - MEDIO_TABLERO
		var z := (i / POR_LADO + _azar.randf()) * hueco - MEDIO_TABLERO
		# En la senda del centro casi no crece.
		var escala := _azar.randf_range(0.7, 1.15) * (0.35 if absf(z) < 0.25 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _azar.randf() * TAU).scaled(Vector3.ONE * escala), Vector3(x, 0, z)))
		mm.set_instance_custom_data(i, Color(_azar.randf(), 0, 0, 0))
	_cesped = MultiMeshInstance3D.new()
	_cesped.multimesh = mm
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/cesped.gdshader")
	material.set_shader_parameter("hierba_color", preload("res://vista/texturas/hierba_color.jpg"))
	material.set_shader_parameter("manchas", MANCHAS)
	_cesped.material_override = material
	_cesped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plantas.add_child(_cesped)


# --- Mallas -------------------------------------------------------------------------------------

func _empezar() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _triangulo(st: SurfaceTool, puntos: Array[Vector3], colores: Array[Color], normal: Vector3) -> void:
	for k in 3:
		st.set_color(colores[k])
		st.set_normal(normal)
		st.add_vertex(puntos[k])


## Tira que sigue una curva y acaba en punta: brizna, hoja o pétalo. El alfa del color es el viento.
func _tira(st: SurfaceTool, curva: Array[Vector3], anchos: Array[float], colores: Array[Color], lado: Vector3) -> void:
	for s in curva.size() - 1:
		var a := curva[s]
		var b := curva[s + 1]
		var normal := lado.cross(b - a).normalized()
		if normal.y < 0.0:
			normal = -normal
		# Hacia arriba, para que la hierba se ilumine como una masa y no como láminas sueltas.
		normal = (normal + Vector3.UP).normalized()
		var a1 := a - lado * anchos[s] / 2.0
		var a2 := a + lado * anchos[s] / 2.0
		var b1 := b - lado * anchos[s + 1] / 2.0
		var b2 := b + lado * anchos[s + 1] / 2.0
		_triangulo(st, [a1, a2, b1], [colores[s], colores[s], colores[s + 1]], normal)
		if anchos[s + 1] > 0.0:
			_triangulo(st, [a2, b2, b1], [colores[s], colores[s + 1], colores[s + 1]], normal)


func _mata(briznas: int, alto: float, ancho: float) -> Mesh:
	var st := _empezar()
	for n in briznas:
		var angulo := TAU * n / briznas + _azar.randf_range(-0.4, 0.4)
		var hacia := Vector3(cos(angulo), 0, sin(angulo))
		var lado := hacia.cross(Vector3.UP).rotated(Vector3.UP, _azar.randf_range(-0.6, 0.6))
		var pie := hacia * _azar.randf_range(0.03, 0.22)
		var h := alto * _azar.randf_range(0.6, 1.0)
		var vuelo := h * _azar.randf_range(0.2, 0.6)
		var punta := VERDE_PUNTA.lerp(SECO, 1.0 if _azar.randf() < 0.14 else _azar.randf() * 0.25)
		var medio := VERDE.lerp(punta, 0.35)
		_tira(st, [pie, pie + hacia * vuelo * 0.16 + Vector3(0, h * 0.42, 0),
				pie + hacia * vuelo * 0.5 + Vector3(0, h * 0.8, 0), pie + hacia * vuelo + Vector3(0, h * 0.97, 0)],
			[ancho * 0.8, ancho, ancho * 0.7, 0.0],
			[Color(VERDE_RAIZ, 0.0), Color(VERDE, 0.25), Color(medio, 0.7), Color(punta, 1.0)], lado)
	st.index()
	return st.commit()


func _mata_corta() -> Mesh:
	var st := _empezar()
	for n in 6:
		var angulo := TAU * n / 6 + _azar.randf_range(-0.5, 0.5)
		var hacia := Vector3(cos(angulo), 0, sin(angulo))
		var lado := hacia.cross(Vector3.UP).rotated(Vector3.UP, _azar.randf_range(-0.7, 0.7)) * 0.024
		var pie := hacia * _azar.randf_range(0.02, 0.17)
		var h := _azar.randf_range(0.16, 0.34)
		var medio := pie + hacia * h * 0.18 + Vector3(0, h * 0.55, 0)
		var punta := pie + hacia * h * 0.55 + Vector3(0, h, 0)
		st.set_uv(Vector2(pie.x, pie.z))
		for v: Array in [[pie - lado, 0.0], [pie + lado, 0.0], [medio - lado, 0.55], [medio - lado, 0.55], [pie + lado, 0.0],
				[medio + lado, 0.55], [medio - lado, 0.55], [medio + lado, 0.55], [punta, 1.0]]:
			st.set_uv2(Vector2(v[1], 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	st.index()
	return st.commit()


func _tallo(st: SurfaceTool, alto: float, grosor: float) -> void:
	for giro in 2:
		var lado := Vector3.RIGHT.rotated(Vector3.UP, giro * PI / 2.0)
		_tira(st, [Vector3.ZERO, Vector3(0, alto / 2.0, 0), Vector3(0, alto, 0)], [grosor, grosor, grosor * 0.8],
			[Color(VERDE_RAIZ, 0.0), Color(VERDE, 0.4), Color(VERDE_PUNTA * 0.8, 1.0)], lado)


## Media esfera achatada para el centro de las flores.
func _cupula(st: SurfaceTool, centro: Vector3, radio: float, alto: float, abajo: Color, arriba: Color) -> void:
	const GAJOS := 10
	const ANILLOS := 3
	for g in GAJOS:
		for r in ANILLOS:
			var p: Array[Vector3] = []
			var c: Array[Color] = []
			for k: Vector2 in [Vector2(g, r), Vector2(g + 1, r), Vector2(g + 1, r + 1), Vector2(g, r + 1)]:
				var a := k.x * TAU / GAJOS
				var e := k.y * PI / 2.0 / ANILLOS
				p.append(Vector3(cos(a) * cos(e) * radio, sin(e) * alto, sin(a) * cos(e) * radio))
				c.append(abajo.lerp(arriba, k.y / ANILLOS))
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				for k: int in t:
					st.set_color(c[k])
					st.set_normal((p[k] / Vector3(radio * radio, alto * alto, radio * radio)).normalized())
					st.add_vertex(centro + p[k])


func _corola(st: SurfaceTool, centro: Vector3, petalos: int, largo: float, ancho: float, sube: float, dentro: Color, fuera: Color) -> void:
	for n in petalos:
		var angulo := TAU * n / petalos + _azar.randf_range(-0.08, 0.08)
		var hacia := Vector3(cos(angulo), 0, sin(angulo))
		var lado := Vector3.UP.cross(hacia)
		var l := largo * _azar.randf_range(0.9, 1.05)
		var pie := centro + Vector3(0, 0.004 * (n % 3), 0)
		_tira(st, [pie, pie + hacia * l * 0.45 + Vector3(0, sube * 0.6, 0), pie + hacia * l * 0.85 + Vector3(0, sube, 0),
				pie + hacia * l + Vector3(0, sube * 0.85, 0)],
			[ancho * 0.45, ancho, ancho * 0.85, ancho * 0.25], [dentro, fuera.lerp(dentro, 0.3), fuera, fuera], lado)


func _margarita() -> Mesh:
	var st := _empezar()
	_tallo(st, 2.1, 0.07)
	var alto := Vector3(0, 2.1, 0)
	_corola(st, alto, 16, 0.72, 0.21, 0.08, Color(0.55, 0.56, 0.42), Color(0.6, 0.6, 0.56))
	_cupula(st, alto, 0.23, 0.14, Color(0.6, 0.3, 0.02), Color(0.95, 0.62, 0.05))
	st.index()
	return st.commit()


func _boton_de_oro() -> Mesh:
	var st := _empezar()
	_tallo(st, 1.5, 0.05)
	var alto := Vector3(0, 1.5, 0)
	_corola(st, alto, 5, 0.36, 0.38, 0.2, Color(0.75, 0.42, 0.02), Color(0.95, 0.7, 0.05))
	_cupula(st, alto, 0.1, 0.1, Color(0.5, 0.4, 0.03), Color(0.75, 0.65, 0.1))
	st.index()
	return st.commit()


func _flor_de_trebol() -> Mesh:
	var st := _empezar()
	_tallo(st, 1.35, 0.06)
	for piso in 4:
		var centro := Vector3(0, 1.3 + piso * 0.11, 0)
		var claro := Color(0.72, 0.48, 0.7).lerp(Color(0.85, 0.72, 0.82), piso / 3.0)
		_corola(st, centro, 11, [0.3, 0.33, 0.27, 0.15][piso], 0.11, 0.1 + piso * 0.05, Color(0.4, 0.2, 0.38), claro)
	st.index()
	return st.commit()


## Mata baja de hojas de tres lóbulos.
func _trebol() -> Mesh:
	var st := _empezar()
	for n in 5:
		var angulo := TAU * n / 5 + _azar.randf_range(-0.4, 0.4)
		var centro := Vector3(cos(angulo), 0, sin(angulo)) * _azar.randf_range(0.2, 0.6) + Vector3(0, _azar.randf_range(0.3, 0.6), 0)
		var pie := centro * Vector3(0.3, 0, 0.3)
		_tira(st, [pie, centro], [0.03, 0.03], [Color(VERDE_RAIZ, 0.0), Color(VERDE, 0.5)], Vector3.RIGHT)
		var claro := Color(0.07, 0.18, 0.045, 0.5)
		for lobulo in 3:
			var a := angulo + lobulo * TAU / 3.0
			var hacia := Vector3(cos(a), 0, sin(a))
			_tira(st, [centro, centro + hacia * 0.2 + Vector3(0, 0.05, 0), centro + hacia * 0.36 + Vector3(0, 0.04, 0), centro + hacia * 0.42],
				[0.05, 0.3, 0.32, 0.14], [claro * 0.7, claro.lightened(0.05), claro, claro * 0.8], Vector3.UP.cross(hacia))
	st.index()
	return st.commit()


func _piedra() -> Mesh:
	var esfera := SphereMesh.new()
	esfera.radial_segments = 20
	esfera.rings = 10
	var datos := esfera.get_mesh_arrays()
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var bultos := FastNoiseLite.new()
	bultos.seed = _azar.randi()
	bultos.frequency = 0.9
	for i in puntos.size():
		puntos[i] *= Vector3(2.3, 1.5, 1.8) * (1.0 + bultos.get_noise_3dv(puntos[i]) * 0.9)
	datos[Mesh.ARRAY_VERTEX] = puntos
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var st := SurfaceTool.new()
	st.create_from(malla, 0)
	st.generate_normals()
	return st.commit()
