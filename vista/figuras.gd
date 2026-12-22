class_name Figuras
extends RefCounted
## Bichos provisionales hechos con formas básicas. Cada uno tiene su silueta y nada más.
##
## De la misma descripción salen dos versiones:
## - ligera: pocos triángulos; los movimientos los calcula la tarjeta gráfica (ver bicho.gdshader).
## - con_huesos: entre 8.000 y 10.000 triángulos y esqueleto completo, para que cueste como un bicho definitivo.

const HUESOS: Array[Array] = [
	# nombre, padre, posición (metros, en una figura de 1 m que mira hacia -Z)
	["cadera", "", Vector3(0, 0.46, 0)],
	["pecho", "cadera", Vector3(0, 0.12, 0)],
	["cuello", "pecho", Vector3(0, 0.18, 0)],
	["cabeza", "cuello", Vector3(0, 0.05, 0)],
	["abdomen", "cadera", Vector3(0, 0.02, 0.06)],
	["abdomen2", "abdomen", Vector3(0, -0.08, 0.12)],
	["antena_i", "cabeza", Vector3(-0.05, 0.1, -0.04)],
	["antena_d", "cabeza", Vector3(0.05, 0.1, -0.04)],
	["brazo_i", "pecho", Vector3(-0.15, 0.13, 0)],
	["antebrazo_i", "brazo_i", Vector3(-0.05, -0.18, 0)],
	["mano_i", "antebrazo_i", Vector3(0, -0.04, -0.17)],
	["brazo_d", "pecho", Vector3(0.15, 0.13, 0)],
	["antebrazo_d", "brazo_d", Vector3(0.05, -0.18, 0)],
	["mano_d", "antebrazo_d", Vector3(0, -0.04, -0.17)],
	["muslo_i", "cadera", Vector3(-0.08, 0, 0)],
	["pierna_i", "muslo_i", Vector3(-0.02, -0.22, -0.03)],
	["pie_i", "pierna_i", Vector3(0, -0.21, 0.03)],
	["muslo_d", "cadera", Vector3(0.08, 0, 0)],
	["pierna_d", "muslo_d", Vector3(0.02, -0.22, -0.03)],
	["pie_d", "pierna_d", Vector3(0, -0.21, 0.03)],
	["pata_i1", "pecho", Vector3(-0.07, 0.12, 0.07)],
	["pata_i2", "pecho", Vector3(-0.07, 0.02, 0.07)],
	["pata_d1", "pecho", Vector3(0.07, 0.12, 0.07)],
	["pata_d2", "pecho", Vector3(0.07, 0.02, 0.07)],
]

## Altura en metros, por tipo de unidad.
const ALTURAS := {
	"hormiga_obrera": 0.9, "hormiga_obrera_12": 0.9, "hormiga_soldado": 1.5,
	"arana_saltarina": 1.45, "escarabajo_rinoceronte": 2.9,
}

## Qué gira en la versión ligera: 0 nada, 1 y 2 piernas, 3 y 4 brazos, 5 cabeza, 6 patas de la espalda.
const GRUPO_LIGERO := {
	"muslo_i": 1, "muslo_d": 2, "brazo_i": 3, "brazo_d": 4, "cuello": 5,
	"pata_i1": 6, "pata_i2": 6, "pata_d1": 6, "pata_d2": 6,
}

static var _guardadas := {}


static func ligera(tipo: String) -> ArrayMesh:
	return _malla(tipo, false)


static func con_huesos(tipo: String) -> ArrayMesh:
	return _malla(tipo, true)


static func triangulos(malla: ArrayMesh) -> int:
	return malla.surface_get_array_index_len(0) / 3


static func indice_hueso(nombre: String) -> int:
	for i in HUESOS.size():
		if HUESOS[i][0] == nombre:
			return i
	return -1


static func posicion_hueso(nombre: String) -> Vector3:
	var total := Vector3.ZERO
	while nombre != "":
		var h: Array = HUESOS[indice_hueso(nombre)]
		total += h[2]
		nombre = h[1]
	return total


static func _malla(tipo: String, detallada: bool) -> ArrayMesh:
	var clave := tipo + ("+" if detallada else "")
	if not _guardadas.has(clave):
		_guardadas[clave] = _unir(_piezas(tipo), detallada)
	return _guardadas[clave]


# --- Descripción de cada bicho -------------------------------------------------------------------
# Pieza: [hueso, forma, punto A, punto B, radio en A, radio en B, color]
# "tubo" va de A a B. "bola" está centrada en A y B son sus tres radios. Relativo al hueso.

static func _piezas(tipo: String) -> Array[Array]:
	match tipo:
		"hormiga_soldado":
			return _hormiga(Color("5a2d1c"), Color("2a1512"), true)
		"arana_saltarina":
			return _arana()
		"escarabajo_rinoceronte":
			return _rinoceronte()
	return _hormiga(Color("b5532a"), Color("3a1c14"), false)


static func _cuerpo(p: Array[Array], placa: Color, junta: Color, grosor: float) -> void:
	p.append(["cadera", "bola", Vector3.ZERO, Vector3(0.085, 0.07, 0.07) * grosor, 0, 0, junta])
	p.append(["cadera", "tubo", Vector3.ZERO, Vector3(0, 0.12, 0), 0.045 * grosor, 0.05 * grosor, junta])
	p.append(["cuello", "tubo", Vector3(0, -0.04, 0), Vector3(0, 0.05, 0), 0.04 * grosor, 0.035 * grosor, junta])
	for l: String in ["i", "d"]:
		var s := -1.0 if l == "i" else 1.0
		p.append(["muslo_" + l, "tubo", Vector3.ZERO, Vector3(0.02 * s, -0.22, -0.03), 0.055 * grosor, 0.032 * grosor, placa])
		p.append(["pierna_" + l, "tubo", Vector3.ZERO, Vector3(0, -0.21, 0.03), 0.042 * grosor, 0.022 * grosor, placa])
		p.append(["pierna_" + l, "bola", Vector3.ZERO, Vector3.ONE * 0.035 * grosor, 0, 0, junta])
		p.append(["pie_" + l, "tubo", Vector3(0, 0, 0.02), Vector3(0, -0.015, -0.1), 0.028 * grosor, 0.015 * grosor, junta])
		p.append(["brazo_" + l, "bola", Vector3.ZERO, Vector3.ONE * 0.058 * grosor, 0, 0, placa])
		p.append(["brazo_" + l, "tubo", Vector3.ZERO, Vector3(0.05 * s, -0.18, 0), 0.036 * grosor, 0.026 * grosor, junta])
		p.append(["antebrazo_" + l, "tubo", Vector3.ZERO, Vector3(0, -0.04, -0.17), 0.04 * grosor, 0.024 * grosor, placa])


static func _hormiga(placa: Color, junta: Color, soldado: bool) -> Array[Array]:
	var p: Array[Array] = []
	_cuerpo(p, placa, junta, 1.25 if soldado else 1.0)
	p.append(["pecho", "bola", Vector3(0, 0.07, 0), Vector3(0.13, 0.13, 0.095) * (1.2 if soldado else 1.0), 0, 0, placa])
	# Cabeza grande, antenas acodadas y abdomen colgando por detrás.
	p.append(["cabeza", "bola", Vector3(0, 0.07, -0.02), Vector3(0.125, 0.115, 0.13), 0, 0, placa.lightened(0.08)])
	for s: float in [-1.0, 1.0]:
		var antena := "antena_i" if s < 0 else "antena_d"
		p.append(["cabeza", "bola", Vector3(0.095 * s, 0.09, -0.07), Vector3(0.035, 0.045, 0.045), 0, 0, Color("120c0c")])
		p.append(["cabeza", "tubo", Vector3(0.06 * s, 0.01, -0.12), Vector3(0.015 * s, -0.01, -0.2), 0.024, 0.006, junta])
		p.append([antena, "tubo", Vector3.ZERO, Vector3(0.08 * s, 0.12, -0.02), 0.013, 0.012, junta])
		p.append([antena, "tubo", Vector3(0.08 * s, 0.12, -0.02), Vector3(0.13 * s, 0.1, -0.16), 0.012, 0.016, junta])
	p.append(["abdomen", "tubo", Vector3.ZERO, Vector3(0, -0.06, 0.1), 0.035, 0.04, junta])
	p.append(["abdomen2", "bola", Vector3(0, -0.02, 0.05), Vector3(0.11, 0.14, 0.13), 0, 0, placa.darkened(0.15)])
	if soldado:
		# Dos escudos en los antebrazos.
		for l: String in ["i", "d"]:
			var s := -1.0 if l == "i" else 1.0
			p.append(["mano_" + l, "bola", Vector3(0.03 * s, 0.02, -0.03), Vector3(0.13, 0.22, 0.035), 0, 0, Color("8a5a34")])
	else:
		for l: String in ["i", "d"]:
			p.append(["mano_" + l, "tubo", Vector3.ZERO, Vector3(0, 0.02, -0.1), 0.02, 0.004, junta])
	return p


static func _arana() -> Array[Array]:
	var p: Array[Array] = []
	var placa := Color("6f6a78")
	var junta := Color("26222e")
	_cuerpo(p, placa, junta, 0.85)
	p.append(["pecho", "bola", Vector3(0, 0.06, 0), Vector3(0.12, 0.13, 0.1), 0, 0, placa])
	p.append(["cabeza", "bola", Vector3(0, 0.05, -0.01), Vector3(0.12, 0.085, 0.1), 0, 0, placa.lightened(0.15)])
	for s: float in [-1.0, 1.0]:
		p.append(["cabeza", "bola", Vector3(0.042 * s, 0.065, -0.09), Vector3.ONE * 0.038, 0, 0, Color("0c0c14")])
		p.append(["cabeza", "bola", Vector3(0.095 * s, 0.08, -0.05), Vector3.ONE * 0.024, 0, 0, Color("0c0c14")])
		p.append(["cabeza", "tubo", Vector3(0.03 * s, 0.0, -0.08), Vector3(0.025 * s, -0.08, -0.1), 0.022, 0.005, Color("b9b2a0")])
	p.append(["abdomen2", "bola", Vector3(0, 0.02, 0.03), Vector3(0.13, 0.12, 0.16), 0, 0, placa.darkened(0.25)])
	# Cuatro patas a la espalda, arqueadas por encima de los hombros.
	for l: String in ["i", "d"]:
		var s := -1.0 if l == "i" else 1.0
		p.append(["pata_%s1" % l, "tubo", Vector3.ZERO, Vector3(0.26 * s, 0.34, 0.08), 0.03, 0.022, placa])
		p.append(["pata_%s1" % l, "tubo", Vector3(0.26 * s, 0.34, 0.08), Vector3(0.44 * s, 0.02, -0.02), 0.022, 0.006, junta])
		p.append(["pata_%s2" % l, "tubo", Vector3.ZERO, Vector3(0.34 * s, 0.14, 0.12), 0.03, 0.022, placa])
		p.append(["pata_%s2" % l, "tubo", Vector3(0.34 * s, 0.14, 0.12), Vector3(0.5 * s, -0.24, 0.06), 0.022, 0.006, junta])
		p.append(["mano_" + l, "tubo", Vector3.ZERO, Vector3(0, 0.02, -0.14), 0.022, 0.004, junta])
	return p


static func _rinoceronte() -> Array[Array]:
	var p: Array[Array] = []
	var placa := Color("3d4a2a")
	var junta := Color("17170f")
	var cuerno := Color("6b5a36")
	_cuerpo(p, placa, junta, 1.7)
	p.append(["pecho", "bola", Vector3(0, 0.07, -0.01), Vector3(0.22, 0.17, 0.15), 0, 0, placa])
	# Caparazón ancho: dos élitros a la espalda.
	for s: float in [-1.0, 1.0]:
		p.append(["pecho", "bola", Vector3(0.1 * s, -0.03, 0.12), Vector3(0.16, 0.28, 0.12), 0, 0, placa.lightened(0.12)])
		p.append(["pecho", "bola", Vector3(0.2 * s, 0.17, 0.0), Vector3(0.11, 0.08, 0.11), 0, 0, placa.lightened(0.18)])
		p.append(["cabeza", "bola", Vector3(0.08 * s, 0.03, -0.09), Vector3.ONE * 0.026, 0, 0, Color("c8902a")])
		p.append(["mano_i" if s < 0 else "mano_d", "bola", Vector3.ZERO, Vector3(0.06, 0.06, 0.08), 0, 0, junta])
	p.append(["cabeza", "bola", Vector3(0, 0.02, -0.05), Vector3(0.11, 0.09, 0.12), 0, 0, placa.darkened(0.2)])
	p.append(["cabeza", "tubo", Vector3(0, 0.04, -0.13), Vector3(0, 0.12, -0.3), 0.05, 0.035, cuerno])
	p.append(["cabeza", "tubo", Vector3(0, 0.12, -0.3), Vector3(0, 0.32, -0.36), 0.035, 0.008, cuerno])
	p.append(["pecho", "tubo", Vector3(0, 0.2, -0.04), Vector3(0, 0.36, -0.2), 0.045, 0.008, cuerno])
	return p


# --- Unir las piezas en una sola malla -----------------------------------------------------------

static func _unir(piezas: Array[Array], detallada: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not detallada:
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	# En la versión detallada se reparten unos 10.000 triángulos entre las piezas.
	var lados := 8
	var anillos := 4
	if detallada:
		anillos = maxi(4, int(sqrt(10000.0 / piezas.size() / 4.0)))
		lados = anillos * 2
	var base := 0
	for pieza in piezas:
		var hueso: String = pieza[0]
		var origen := posicion_hueso(hueso)
		var forma: PrimitiveMesh
		var t: Transform3D
		if pieza[1] == "bola":
			var esfera := SphereMesh.new()
			esfera.radius = 1.0
			esfera.height = 2.0
			esfera.radial_segments = lados
			esfera.rings = anillos - 1
			forma = esfera
			t = Transform3D(Basis.from_scale(pieza[3]), origen + pieza[2])
		else:
			var tubo := CylinderMesh.new()
			var eje: Vector3 = pieza[3] - pieza[2]
			tubo.bottom_radius = pieza[4]
			tubo.top_radius = pieza[5]
			tubo.height = eje.length()
			tubo.radial_segments = lados
			tubo.rings = anillos - 1 if detallada else 0
			forma = tubo
			t = Transform3D(Basis(Quaternion(Vector3.UP, eje.normalized())), origen + (pieza[2] + pieza[3]) / 2.0)
		var datos := forma.get_mesh_arrays()
		var vertices: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
		var giro_normal := t.basis.inverse().transposed()
		var articulacion := _articulacion_ligera(hueso)
		var color: Color = pieza[6].srgb_to_linear()
		for i in vertices.size():
			st.set_color(color)
			st.set_normal((giro_normal * normales[i]).normalized())
			if detallada:
				st.set_bones(PackedInt32Array([indice_hueso(hueso), 0, 0, 0]))
				st.set_weights(PackedFloat32Array([1, 0, 0, 0]))
			else:
				st.set_custom(0, articulacion)
			st.add_vertex(t * vertices[i])
		for indice: int in datos[Mesh.ARRAY_INDEX]:
			st.add_index(base + indice)
		base += vertices.size()
	return st.commit()


## Punto de giro (xyz) y grupo (a) del miembro al que pertenece un hueso.
static func _articulacion_ligera(hueso: String) -> Color:
	while hueso != "":
		if GRUPO_LIGERO.has(hueso):
			var c := posicion_hueso(hueso)
			return Color(c.x, c.y, c.z, GRUPO_LIGERO[hueso])
		hueso = HUESOS[indice_hueso(hueso)][1]
	return Color(0, 0, 0, 0)
