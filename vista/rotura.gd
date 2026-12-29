class_name Rotura
extends RefCounted
## Parte la malla de un bicho en trozos rígidos (cabeza, brazos, patas, alas, abdomen, torso) sin tocar el modelo.
##
## La malla rota lleva el mismo esqueleto y las mismas texturas, pero cada triángulo pertenece a un solo trozo: al mover
## el hueso del que cuelga un trozo, se va entero sin estirar lo de al lado. Los cortes se tapan con carne, marcada en
## UV2: x = 1 si es carne, y = 1 en el centro del corte.

## Huesos de los que nace un trozo. Los demás van con el trozo de su hueso padre y los que no cuelgan de ninguno, con la cadera.
const CORTES := "^(head|cabeza|chest|pecho" \
	+ "|(arm|forearm)\\d?[.][LR]|(brazo|antebrazo)_[id]" \
	+ "|(thigh|shin)[.][LR]|(muslo|pierna)_[id]|pata_[id][12]" \
	+ "|(wing|elytron).*" \
	+ "|abdomen|abdomen1|abdomen3|gaster|ab1|ab3|tail01|tail04|tail07|cola1|cola3|cola5)$"

## Cuánto se dobla cada articulación de un cuerpo sin vida, en grados, según cómo empieza el nombre de su hueso.
const DOBLAN := {"head": 50, "cabeza": 50, "chest": 40, "pecho": 40, "arm": 95, "brazo": 95, "forearm": 85, "antebrazo": 85,
	"thigh": 80, "muslo": 80, "shin": 95, "pierna": 95, "pata": 80, "wing": 45, "elytron": 40}

const MIEMBROS: Array[String] = ["arm", "forearm", "thigh", "shin", "brazo", "antebrazo", "muslo", "pierna", "pata"]

## Un trozo: hueso del que cuelga (-1 = la cadera) y su caja, en el espacio de ese hueso en reposo.
class Trozo:
	var hueso: int
	var caja: AABB
	var es_ala := false  # Cae planeando.
	var es_miembro := false  # Puede dar sacudidas en el suelo.
	var padre := -1  # Trozo del que cuelga; -1 = ninguno.
	var limite := 0.7  # Radianes que puede doblarse su articulación desde el reposo.

var malla: ArrayMesh
var trozos: Array[Trozo] = []
## A qué trozo pertenece cada hueso del esqueleto.
var trozo_de := PackedInt32Array()

static var _hechas := {}


## La rotura de un tipo; se calcula una vez. es_ala: por superficie, para no tapar con carne los cortes de las alas.
static func de(tipo: String, cuerpo: MeshInstance3D, esqueleto: Skeleton3D, es_ala: Array[bool]) -> Rotura:
	var clave := Estilizado.clave(tipo)
	if not _hechas.has(clave):
		_hechas[clave] = Rotura.new(cuerpo.mesh, cuerpo.skin, esqueleto, es_ala)
	return _hechas[clave]


func _init(entera: Mesh, piel: Skin, esqueleto: Skeleton3D, es_ala: Array[bool]) -> void:
	# Los vértices no nombran huesos del esqueleto, sino entradas de la piel.
	var hueso_de := PackedInt32Array()
	for n in piel.get_bind_count():
		var hueso := piel.get_bind_bone(n)
		hueso_de.append(hueso if hueso >= 0 else esqueleto.find_bone(piel.get_bind_name(n)))
	var superficies: Array[Array] = []
	var usados := {}
	for s in entera.get_surface_count():
		superficies.append(entera.surface_get_arrays(s))
		var huesos: PackedInt32Array = superficies[s][Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = superficies[s][Mesh.ARRAY_WEIGHTS]
		for k in huesos.size():
			if pesos[k] > 0.0:
				usados[hueso_de[huesos[k]]] = true
	_repartir_huesos(esqueleto, usados)
	var a_hueso: Array[Transform3D] = []
	for trozo in trozos:
		a_hueso.append(esqueleto.get_bone_global_rest(trozo.hueso).affine_inverse())
	var cajas := {}
	var importador := ImporterMesh.new()
	for s in superficies.size():
		var datos := _romper(superficies[s], hueso_de, a_hueso, cajas, not es_ala[s])
		importador.add_surface(Mesh.PRIMITIVE_TRIANGLES, datos)
	# Las mismas versiones simplificadas para la distancia que tienen los modelos importados.
	importador.generate_lods(60.0, 25.0, [])
	malla = importador.get_mesh()
	for n in trozos.size():
		trozos[n].caja = cajas.get(n, AABB())


## usados: los huesos que mueven algo. En los demás no se corta, porque saldría un trozo vacío.
func _repartir_huesos(esqueleto: Skeleton3D, usados: Dictionary) -> void:
	var corte := RegEx.create_from_string(CORTES)
	trozo_de.resize(esqueleto.get_bone_count())
	var cadera := 0
	for nombre: String in ["pelvis", "cadera"]:
		cadera = maxi(cadera, esqueleto.find_bone(nombre))
	_nuevo_trozo(cadera, "cadera")
	# Los padres siempre van antes que los hijos.
	for h in esqueleto.get_bone_count():
		var padre := esqueleto.get_bone_parent(h)
		if usados.has(h) and corte.search(esqueleto.get_bone_name(h)):
			trozo_de[h] = trozos.size()
			_nuevo_trozo(h, esqueleto.get_bone_name(h))
			trozos[-1].padre = trozo_de[padre] if padre >= 0 else 0
		else:
			trozo_de[h] = trozo_de[padre] if padre >= 0 else 0


func _nuevo_trozo(hueso: int, nombre: String) -> void:
	var trozo := Trozo.new()
	trozo.es_ala = nombre.begins_with("wing")
	trozo.es_miembro = MIEMBROS.any(func(m: String) -> bool: return nombre.begins_with(m))
	for empieza: String in DOBLAN:
		if nombre.begins_with(empieza):
			trozo.limite = deg_to_rad(DOBLAN[empieza])
	trozo.hueso = hueso
	trozos.append(trozo)


func _romper(datos: Array, hueso_de: PackedInt32Array, a_hueso: Array[Transform3D], cajas: Dictionary, con_carne: bool) -> Array:
	var vertices: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
	var huesos: PackedInt32Array = datos[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = datos[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	var tangentes: PackedFloat32Array = datos[Mesh.ARRAY_TANGENT] if datos[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var uvs: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV] if datos[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var colores: PackedColorArray = datos[Mesh.ARRAY_COLOR] if datos[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var por_vertice := huesos.size() / vertices.size()
	# Entrada de la piel de la que cuelga cada trozo.
	var entrada := PackedInt32Array()
	for trozo in trozos:
		entrada.append(maxi(0, hueso_de.find(trozo.hueso)))

	# De qué trozo es cada vértice: del que más tira de él. Un triángulo es del trozo de la mayoría.
	var suyo := PackedInt32Array()
	suyo.resize(vertices.size())
	var suma := PackedFloat32Array()
	suma.resize(trozos.size())
	for v in vertices.size():
		var mejor := 0
		suma.fill(0.0)
		for k in range(v * por_vertice, (v + 1) * por_vertice):
			if pesos[k] > 0.0:
				var t := trozo_de[hueso_de[huesos[k]]]
				suma[t] += pesos[k]
				if suma[t] > suma[mejor]:
					mejor = t
		suyo[v] = mejor

	var n_vertices := PackedVector3Array()
	var n_normales := PackedVector3Array()
	var n_tangentes := PackedFloat32Array()
	var n_uvs := PackedVector2Array()
	var n_uv2 := PackedVector2Array()
	var n_colores := PackedColorArray()
	var n_huesos := PackedInt32Array()
	var n_pesos := PackedFloat32Array()
	var n_indices := PackedInt32Array()
	var nuevo_de := {}
	var aristas := {}  # de cada trozo que toca otro: [punto a, punto b] -> [vértice a, vértice b]
	var puntos := {}  # vértices en el mismo sitio, aunque la textura los separe
	var punto_de := PackedInt32Array()
	punto_de.resize(vertices.size())
	for v in vertices.size():
		var sitio := Vector3i(vertices[v] * 20000.0)
		if not puntos.has(sitio):
			puntos[sitio] = puntos.size()
		punto_de[v] = puntos[sitio]
	# Puntos por los que pasa más de un trozo: solo ahí puede haber cortes.
	var trozo_del_punto := PackedInt32Array()
	trozo_del_punto.resize(puntos.size())
	trozo_del_punto.fill(-1)
	var de_quien := PackedInt32Array()
	for n in range(0, indices.size(), 3):
		var a := suyo[indices[n]]
		var b := suyo[indices[n + 1]]
		var c := suyo[indices[n + 2]]
		var t := b if b == c else a
		de_quien.append(t)
		for k in 3:
			var p := punto_de[indices[n + k]]
			if trozo_del_punto[p] == -1:
				trozo_del_punto[p] = t
			elif trozo_del_punto[p] != t:
				trozo_del_punto[p] = -2

	for n in range(0, indices.size(), 3):
		var t := de_quien[n / 3]
		for k in 3:
			var v := indices[n + k]
			var clave := v * 64 + t
			var nuevo: int = nuevo_de.get(clave, -1)
			if nuevo < 0:
				nuevo = n_vertices.size()
				nuevo_de[clave] = nuevo
				n_vertices.append(vertices[v])
				n_normales.append(normales[v])
				if not tangentes.is_empty():
					n_tangentes.append_array(tangentes.slice(v * 4, v * 4 + 4))
				if not uvs.is_empty():
					n_uvs.append(uvs[v])
				if not colores.is_empty():
					n_colores.append(colores[v])
				n_uv2.append(Vector2.ZERO)
				# Lo que tiraba hacia otros trozos pasa al hueso del suyo.
				var suelto := 0.0
				var hueco := -1
				for i in por_vertice:
					var peso := pesos[v * por_vertice + i]
					var hueso := huesos[v * por_vertice + i]
					if peso > 0.0 and trozo_de[hueso_de[hueso]] != t:
						suelto += peso
						peso = 0.0
					if peso <= 0.0:
						hueso = 0
						hueco = i
					n_huesos.append(hueso)
					n_pesos.append(peso)
				if suelto > 0.0:
					n_huesos[nuevo * por_vertice + hueco] = entrada[t]
					n_pesos[nuevo * por_vertice + hueco] = suelto
				var en_hueso := a_hueso[t] * vertices[v]
				cajas[t] = (cajas[t] as AABB).expand(en_hueso) if cajas.has(t) else AABB(en_hueso, Vector3.ZERO)
			n_indices.append(nuevo)
		if con_carne:
			for k in 3:
				var v := indices[n + k]
				var w := indices[n + (k + 1) % 3]
				if trozo_del_punto[punto_de[v]] == -2 and trozo_del_punto[punto_de[w]] == -2:
					if not aristas.has(t):
						aristas[t] = {}
					aristas[t][Vector2i(punto_de[v], punto_de[w])] = Vector2i(nuevo_de[v * 64 + t], nuevo_de[w * 64 + t])

	for t: int in aristas:
		for borde: Array in _bordes(aristas, t):
			var centro := Vector3.ZERO
			for arista: Vector2i in borde:
				centro += n_vertices[arista.x] + n_vertices[arista.y]
			centro /= borde.size() * 2.0
			var normal := Vector3.ZERO
			for arista: Vector2i in borde:
				normal += (n_vertices[arista.y] - centro).cross(n_vertices[arista.x] - centro)
			normal = -normal.normalized() if normal.length() > 1e-9 else Vector3.UP
			var primero := n_vertices.size()
			for arista: Vector2i in borde + [Vector2i(-1, -1)]:
				var del_centro := arista.x < 0
				for viejo: int in ([borde[0].x] if del_centro else [arista.x, arista.y]):
					n_vertices.append(centro if del_centro else n_vertices[viejo])
					n_normales.append(normal)
					if not tangentes.is_empty():
						n_tangentes.append_array(n_tangentes.slice(viejo * 4, viejo * 4 + 4))
					if not uvs.is_empty():
						n_uvs.append(n_uvs[viejo])
					if not colores.is_empty():
						n_colores.append(n_colores[viejo])
					n_uv2.append(Vector2(1, 1 if del_centro else 0))
					n_huesos.append_array(n_huesos.slice(viejo * por_vertice, (viejo + 1) * por_vertice))
					n_pesos.append_array(n_pesos.slice(viejo * por_vertice, (viejo + 1) * por_vertice))
			for i in borde.size():
				n_indices.append_array([primero + i * 2 + 1, primero + i * 2, primero + borde.size() * 2])

	var salida := []
	salida.resize(Mesh.ARRAY_MAX)
	salida[Mesh.ARRAY_VERTEX] = n_vertices
	salida[Mesh.ARRAY_NORMAL] = n_normales
	if not tangentes.is_empty():
		salida[Mesh.ARRAY_TANGENT] = n_tangentes
	if not uvs.is_empty():
		salida[Mesh.ARRAY_TEX_UV] = n_uvs
	if not colores.is_empty():
		salida[Mesh.ARRAY_COLOR] = n_colores
	salida[Mesh.ARRAY_TEX_UV2] = n_uv2
	salida[Mesh.ARRAY_BONES] = n_huesos
	salida[Mesh.ARRAY_WEIGHTS] = n_pesos
	salida[Mesh.ARRAY_INDEX] = n_indices
	return salida


## Aristas de un trozo que siguen en otro, agrupadas en cortes separados.
func _bordes(aristas: Dictionary, t: int) -> Array[Array]:
	var suyas: Dictionary = aristas[t]
	var grupo := {}
	var cortadas: Array[Vector2i] = []
	for arista: Vector2i in suyas:
		var vuelta := Vector2i(arista.y, arista.x)
		if suyas.has(vuelta):
			continue
		for otro: int in aristas:
			if otro != t and aristas[otro].has(vuelta):
				cortadas.append(arista)
				grupo[arista.x] = grupo.get(arista.x, arista.x)
				grupo[arista.y] = grupo.get(arista.y, arista.y)
				grupo[_raiz(grupo, arista.x)] = _raiz(grupo, arista.y)
				break
	var cortes := {}
	for arista in cortadas:
		var raiz := _raiz(grupo, arista.x)
		if not cortes.has(raiz):
			cortes[raiz] = []
		cortes[raiz].append(suyas[arista])
	var lista: Array[Array] = []
	for corte: Array in cortes.values():
		if corte.size() >= 3:
			lista.append(corte)
	return lista


static func _raiz(grupo: Dictionary, p: int) -> int:
	while grupo[p] != p:
		p = grupo[p]
	return p
