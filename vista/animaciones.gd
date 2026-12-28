class_name Animaciones
extends RefCounted
## Movimientos de las figuras provisionales: los mismos para esperar y andar, y tres ataques propios para cada cuerpo.
##
## Los de los modelos definitivos van dentro de su .glb; sus ataques salen de modelos/fuente/ataques.py.

const FOTOGRAMAS := 30.0
## Largo del muslo más la pierna, para doblar las rodillas lo justo cuando baja la cadera.
const PIERNA := 0.43

## Los de cada figura, en el orden de Ataques.NOMBRES. Cada uno es una lista de [fotograma, ritmo, pose]. Una pose dice lo que cambia respecto al reposo, en grados:
## +x echa hacia atrás lo que está arriba y levanta hacia delante lo que cuelga. "_x" es lo mismo a los dos lados, reflejado.
## "baja" y "avanza": metros que se mueve la cadera. "pasos": metros que se separan los pies, el izquierdo hacia delante.
const ATAQUES := {
	"mariquita": [
		# Mete la cabeza y las patas y gira como una peonza: pega con la cúpula del caparazón.
		[[4, "freno", {"baja": 0.07, "vuelta": 50, "pecho": Vector3(-10, 0, 0), "cuello": Vector3(-25, 0, 0), "brazo_x": Vector3(30, 0, 25), "antebrazo_x": Vector3(60, 0, 0)}],
			[8, "golpe", {"baja": 0.05, "avanza": 0.24, "vuelta": -180, "pecho": Vector3(24, 0, 0), "cuello": Vector3(-45, 0, 0), "brazo_x": Vector3(50, 0, 20), "antebrazo_x": Vector3(80, 0, 0)}],
			[13, "freno", {"baja": 0.08, "avanza": 0.08, "vuelta": -360, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "brazo_x": Vector3(20, 0, -30)}],
			[22, "suave", {"vuelta": -360}]],
		# Se encoge y salta de cabeza, con todo el peso del caparazón detrás.
		[[5, "freno", {"baja": 0.14, "avanza": -0.09, "pasos": 0.12, "pecho": Vector3(-24, 0, 0), "cuello": Vector3(20, 0, 0), "brazo_x": Vector3(-35, 0, 25)}],
			[8, "golpe", {"baja": -0.05, "avanza": 0.28, "pasos": 0.16, "cadera": Vector3(-26, 0, 0), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(-14, 0, 0), "brazo_x": Vector3(-60, 0, 30)}],
			[12, "freno", {"baja": 0.06, "avanza": 0.12, "pasos": 0.16, "pecho": Vector3(-8, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_x": Vector3(10, 0, 30)}],
			[22, "suave", {}]],
		# Dos puñetazos seguidos, cada uno con el caparazón girando detrás.
		[[3, "freno", {"baja": 0.04, "avanza": -0.05, "pasos": 0.14, "vuelta": -34, "pecho": Vector3(6, 0, 0), "brazo_d": Vector3(20, 0, 20), "antebrazo_d": Vector3(45, 0, 0), "brazo_i": Vector3(50, 0, 0)}],
			[6, "golpe", {"baja": 0.05, "avanza": 0.18, "pasos": 0.2, "vuelta": 44, "pecho": Vector3(-14, 0, 0), "brazo_d": Vector3(86, 0, -10), "antebrazo_d": Vector3(-72, 0, 0), "brazo_i": Vector3(0, 0, -25), "antebrazo_i": Vector3(60, 0, 0)}],
			[8, "suave", {"baja": 0.05, "avanza": 0.16, "pasos": 0.2, "vuelta": 38, "pecho": Vector3(-12, 0, 0), "brazo_d": Vector3(74, 0, -8), "antebrazo_d": Vector3(-56, 0, 0), "brazo_i": Vector3(0, 0, -25), "antebrazo_i": Vector3(60, 0, 0)}],
			[11, "golpe", {"baja": 0.05, "avanza": 0.24, "pasos": 0.2, "vuelta": -44, "pecho": Vector3(-16, 0, 0), "brazo_i": Vector3(86, 0, 10), "antebrazo_i": Vector3(-72, 0, 0), "brazo_d": Vector3(0, 0, 25), "antebrazo_d": Vector3(60, 0, 0)}],
			[22, "suave", {}]],
	],
	"hormiga_soldado": [
		# Junta los dos escudos, embiste como un muro y los abre de golpe para meter las mandíbulas.
		[[3, "freno", {"baja": 0.08, "avanza": -0.07, "pasos": 0.1, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "brazo_x": Vector3(20, 12, -10), "antebrazo_x": Vector3(-8, 0, 0), "abdomen": Vector3(20, 0, 0)}],
			[6, "golpe", {"baja": 0.06, "avanza": 0.2, "pasos": 0.22, "pecho": Vector3(-30, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(66, 14, -10), "antebrazo_x": Vector3(-42, 0, 0), "abdomen": Vector3(-25, 0, 0)}],
			[10, "golpe", {"baja": 0.07, "avanza": 0.24, "pasos": 0.22, "pecho": Vector3(-38, 0, 0), "cuello": Vector3(-14, 0, 0), "cabeza": Vector3(-12, 0, 0), "brazo_x": Vector3(50, -70, 25), "antebrazo_x": Vector3(-20, 0, 0), "abdomen": Vector3(-35, 0, 0)}],
			[12, "suave", {"baja": 0.07, "avanza": 0.22, "pasos": 0.22, "pecho": Vector3(-34, 0, 0), "cuello": Vector3(6, 0, 0), "cabeza": Vector3(14, 0, 0), "brazo_x": Vector3(50, -70, 25), "antebrazo_x": Vector3(-20, 0, 0), "abdomen": Vector3(-30, 0, 0)}],
			[21, "suave", {}]],
		# Esconde el cuerpo detrás de un escudo y da un golpe de revés con él.
		[[4, "freno", {"baja": 0.05, "avanza": -0.04, "pasos": 0.14, "vuelta": 52, "pecho": Vector3(-6, 0, 0), "cuello": Vector3(0, -40, 0), "brazo_i": Vector3(40, 0, -10), "brazo_d": Vector3(56, 50, 0), "antebrazo_d": Vector3(-20, 0, 0)}],
			[8, "golpe", {"baja": 0.06, "avanza": 0.24, "pasos": 0.22, "vuelta": -46, "pecho": Vector3(-14, 0, 0), "cuello": Vector3(0, 36, 0), "brazo_i": Vector3(10, 0, -30), "brazo_d": Vector3(80, 10, 34), "antebrazo_d": Vector3(-40, 0, 0)}],
			[11, "suave", {"baja": 0.06, "avanza": 0.22, "pasos": 0.22, "vuelta": -56, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(0, 44, 0), "brazo_i": Vector3(10, 0, -30), "brazo_d": Vector3(74, 0, 50), "antebrazo_d": Vector3(-34, 0, 0)}],
			[22, "suave", {}]],
		# Echa la cabezota atrás y la deja caer como un martillo, con los escudos abiertos para hacer sitio.
		[[5, "freno", {"baja": 0.0, "avanza": -0.08, "pasos": 0.1, "pecho": Vector3(24, 0, 0), "cuello": Vector3(28, 0, 0), "cabeza": Vector3(16, 0, 0), "brazo_x": Vector3(30, -50, 45), "abdomen": Vector3(30, 0, 0)}],
			[8, "golpe", {"baja": 0.13, "avanza": 0.24, "pasos": 0.26, "cadera": Vector3(-14, 0, 0), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(-26, 0, 0), "cabeza": Vector3(-18, 0, 0), "brazo_x": Vector3(-20, -40, 60), "abdomen": Vector3(-40, 0, 0)}],
			[12, "suave", {"baja": 0.12, "avanza": 0.22, "pasos": 0.26, "cadera": Vector3(-14, 0, 0), "pecho": Vector3(-42, 0, 0), "cuello": Vector3(-20, 0, 0), "cabeza": Vector3(4, 0, 0), "brazo_x": Vector3(-16, -40, 56), "abdomen": Vector3(-36, 0, 0)}],
			[22, "suave", {}]],
	],
	"hormiga_bala": [
		# Se agarra con los dos brazos, dobla el abdomen entre las piernas y deja el aguijón dentro mientras tiembla.
		[[5, "freno", {"baja": 0.03, "avanza": -0.08, "pasos": 0.08, "pecho": Vector3(14, 0, 0), "brazo_x": Vector3(75, 0, 30), "antebrazo_x": Vector3(20, 0, 0), "abdomen": Vector3(-20, 0, 0)}],
			[8, "golpe", {"baja": 0.09, "avanza": 0.14, "abre": 24, "pecho": Vector3(-34, 0, 0), "cuello": Vector3(30, 0, 0), "brazo_x": Vector3(72, 0, -8), "antebrazo_x": Vector3(-48, 0, 0), "abdomen": Vector3(65, 0, 0), "abdomen2": Vector3(35, 0, 0)}],
			[11, "golpe", {"baja": 0.04, "avanza": 0.22, "abre": 24, "cadera": Vector3(18, 0, 0), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(30, 0, 0), "brazo_x": Vector3(62, 0, -14), "antebrazo_x": Vector3(-40, 0, 0), "abdomen": Vector3(100, 0, 0), "abdomen2": Vector3(48, 0, 0)}],
			[13, "recta", {"baja": 0.05, "avanza": 0.21, "abre": 24, "cadera": Vector3(18, 0, 5), "pecho": Vector3(-44, 0, 0), "cuello": Vector3(28, 0, 0), "brazo_x": Vector3(60, 0, -14), "antebrazo_x": Vector3(-36, 0, 0), "abdomen": Vector3(94, 0, 5), "abdomen2": Vector3(50, 0, 0)}],
			[15, "recta", {"baja": 0.04, "avanza": 0.22, "abre": 24, "cadera": Vector3(18, 0, -5), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(30, 0, 0), "brazo_x": Vector3(62, 0, -14), "antebrazo_x": Vector3(-40, 0, 0), "abdomen": Vector3(100, 0, -5), "abdomen2": Vector3(46, 0, 0)}],
			[17, "recta", {"baja": 0.05, "avanza": 0.21, "abre": 24, "cadera": Vector3(18, 0, 4), "pecho": Vector3(-44, 0, 0), "cuello": Vector3(28, 0, 0), "brazo_x": Vector3(60, 0, -14), "antebrazo_x": Vector3(-36, 0, 0), "abdomen": Vector3(95, 0, 4), "abdomen2": Vector3(50, 0, 0)}],
			[30, "suave", {}]],
		# Lo engancha con los brazos, muerde y sacude la cabeza a los lados para desgarrar.
		[[4, "freno", {"baja": 0.05, "avanza": -0.06, "pasos": 0.12, "pecho": Vector3(10, 0, 0), "cuello": Vector3(20, 0, 0), "brazo_x": Vector3(80, -50, 40)}],
			[8, "golpe", {"baja": 0.08, "avanza": 0.24, "pasos": 0.24, "pecho": Vector3(-38, 0, 0), "cuello": Vector3(4, 0, 0), "brazo_x": Vector3(96, 26, 0), "antebrazo_x": Vector3(-30, 0, 0), "abdomen": Vector3(-30, 0, 0)}],
			[12, "suave", {"baja": 0.08, "avanza": 0.2, "pasos": 0.24, "pecho": Vector3(-30, 16, 0), "cuello": Vector3(4, 28, 16), "brazo_x": Vector3(90, 26, 0), "antebrazo_x": Vector3(-26, 0, 0), "abdomen": Vector3(-24, -14, 0)}],
			[16, "suave", {"baja": 0.08, "avanza": 0.2, "pasos": 0.24, "pecho": Vector3(-30, -16, 0), "cuello": Vector3(4, -28, -16), "brazo_x": Vector3(90, 26, 0), "antebrazo_x": Vector3(-26, 0, 0), "abdomen": Vector3(-24, 14, 0)}],
			[30, "suave", {}]],
		# Salta con el abdomen recogido y le clava el aguijón de un solo golpe, cayendo sentada sobre él.
		[[5, "freno", {"baja": 0.16, "avanza": -0.1, "pecho": Vector3(-26, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_x": Vector3(-40, 0, 20), "abdomen": Vector3(-10, 0, 0)}],
			[8, "suave", {"baja": -0.24, "avanza": 0.1, "abre": 30, "pecho": Vector3(-6, 0, 0), "brazo_x": Vector3(140, 0, 30), "abdomen": Vector3(50, 0, 0), "abdomen2": Vector3(30, 0, 0)}],
			[11, "golpe", {"baja": 0.0, "avanza": 0.26, "abre": 34, "cadera": Vector3(34, 0, 0), "pecho": Vector3(-40, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(100, 0, 44), "abdomen": Vector3(92, 0, 0), "abdomen2": Vector3(52, 0, 0)}],
			[16, "suave", {"baja": 0.03, "avanza": 0.24, "abre": 34, "cadera": Vector3(30, 0, 0), "pecho": Vector3(-36, 0, 0), "cuello": Vector3(8, 0, 0), "brazo_x": Vector3(90, 0, 40), "abdomen": Vector3(96, 0, 0), "abdomen2": Vector3(48, 0, 0)}],
			[32, "suave", {}]],
	],
	"escarabajo_bombardero": [
		# Planta los pies, apunta el depósito y suelta el chorro a pulsos: cada uno le empuja el cuerpo hacia atrás.
		[[4, "freno", {"baja": 0.08, "avanza": 0.03, "pasos": 0.16, "abre": 12, "pecho": Vector3(-20, 8, 0), "cuello": Vector3(14, 0, 0), "brazo_d": Vector3(60, 0, 20), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(35, 0, -30)}],
			[7, "golpe", {"baja": 0.10, "avanza": -0.09, "pasos": 0.16, "abre": 12, "pecho": Vector3(20, -14, 0), "cuello": Vector3(-20, 0, 0), "brazo_d": Vector3(40, 0, 30), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(20, 0, -60)}],
			[9, "suave", {"baja": 0.09, "avanza": -0.04, "pasos": 0.16, "abre": 12, "pecho": Vector3(2, 0, 0), "cuello": Vector3(-4, 0, 0), "brazo_d": Vector3(50, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(28, 0, -45)}],
			[11, "golpe", {"baja": 0.10, "avanza": -0.09, "pasos": 0.16, "abre": 12, "pecho": Vector3(14, -10, 0), "cuello": Vector3(-14, 0, 0), "brazo_d": Vector3(40, 0, 30), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(20, 0, -55)}],
			[13, "suave", {"baja": 0.09, "avanza": -0.05, "pasos": 0.16, "abre": 12, "pecho": Vector3(0, 0, 0), "brazo_d": Vector3(50, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(28, 0, -40)}],
			[15, "golpe", {"baja": 0.09, "avanza": -0.08, "pasos": 0.16, "abre": 12, "pecho": Vector3(9, -6, 0), "cuello": Vector3(-9, 0, 0), "brazo_d": Vector3(42, 0, 28), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(22, 0, -45)}],
			[28, "suave", {}]],
		# Barre: gira la cintura de un lado a otro mientras suelta el chorro, como quien riega.
		[[4, "freno", {"baja": 0.08, "pasos": 0.12, "abre": 14, "vuelta": 40, "pecho": Vector3(-8, 0, 0), "cuello": Vector3(0, -30, 0), "brazo_d": Vector3(55, 0, 20), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(50, 0, -10)}],
			[8, "recta", {"baja": 0.1, "avanza": -0.05, "pasos": 0.12, "abre": 14, "vuelta": 0, "pecho": Vector3(8, 0, 0), "brazo_d": Vector3(50, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(40, 0, -30)}],
			[14, "recta", {"baja": 0.1, "avanza": -0.07, "pasos": 0.12, "abre": 14, "vuelta": -44, "pecho": Vector3(10, 0, 0), "cuello": Vector3(0, 32, 0), "brazo_d": Vector3(46, 0, 28), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(20, 0, -50)}],
			[28, "suave", {}]],
		# Hinca la rodilla, apunta alto y suelta un solo cañonazo que lo levanta del suelo.
		[[4, "freno", {"baja": 0.19, "avanza": 0.04, "pasos": 0.26, "pecho": Vector3(16, 0, 0), "cuello": Vector3(-10, 0, 0), "brazo_d": Vector3(70, 0, 14), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(80, 0, 10)}],
			[7, "golpe", {"baja": -0.06, "avanza": -0.2, "pasos": 0.26, "cadera": Vector3(14, 0, 0), "pecho": Vector3(34, 0, 0), "cuello": Vector3(-34, 0, 0), "brazo_d": Vector3(40, 0, 40), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(120, 0, -50)}],
			[11, "golpe", {"baja": 0.15, "avanza": -0.16, "pasos": 0.2, "abre": 10, "pecho": Vector3(-14, 0, 0), "brazo_d": Vector3(45, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(30, 0, -50)}],
			[30, "suave", {}]],
	],
}


## Una biblioteca por tipo de figura.
static func crear() -> Dictionary:
	var bibliotecas := {}
	for tipo: String in ATAQUES:
		bibliotecas[tipo] = _biblioteca(ATAQUES[tipo])
	return bibliotecas


static func _biblioteca(ataques: Array) -> AnimationLibrary:
	var biblioteca := AnimationLibrary.new()
	biblioteca.add_animation("esperar", _animacion(1.6, func(h: String, t: float) -> Vector3:
		return _reposo(h) + Vector3(sin(t * TAU + h.length()) * 0.05, 0, 0)))
	biblioteca.add_animation("andar", _animacion(0.6, _andar))
	for n in ataques.size():
		biblioteca.add_animation(Ataques.NOMBRES[n], _ataque(ataques[n]))
	return biblioteca


static func _animacion(duracion: float, pose: Callable) -> Animation:
	var a := _vacia(duracion)
	a.loop_mode = Animation.LOOP_LINEAR
	for n in Figuras.HUESOS.size():
		var hueso: String = Figuras.HUESOS[n][0]
		for k in 9:
			var t := k / 8.0
			a.rotation_track_insert_key(n, t * duracion, Quaternion.from_euler(pose.call(hueso, t)))
	return a


## Una pista de giro por hueso, en el orden de Figuras.HUESOS, y al final la posición de la cadera.
static func _vacia(duracion: float) -> Animation:
	var a := Animation.new()
	a.length = duracion
	for h in Figuras.HUESOS:
		a.track_set_path(a.add_track(Animation.TYPE_ROTATION_3D), NodePath("Esqueleto:" + h[0]))
	var cadera := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(cadera, NodePath("Esqueleto:cadera"))
	a.position_track_insert_key(cadera, 0.0, Figuras.posicion_hueso("cadera"))
	return a


static func _ataque(claves: Array) -> Animation:
	var fin: int = claves[-1][0]
	var a := _vacia(fin / FOTOGRAMAS)
	for f in fin + 1:
		var desde := {}
		var empieza := 0
		for clave: Array in claves:
			if f <= clave[0]:
				_colocar(a, f / FOTOGRAMAS, desde, clave[2], _ritmo(clave[1], float(f - empieza) / (clave[0] - empieza)))
				break
			desde = clave[2]
			empieza = clave[0]
	return a


static func _ritmo(cual: String, t: float) -> float:
	match cual:
		"golpe":
			return pow(t, 2.2)
		"freno":
			return 1.0 - pow(1.0 - t, 2.2)
		"suave":
			return smoothstep(0.0, 1.0, t)
	return t


## Escribe en la animación la pose que hay entre otras dos.
static func _colocar(a: Animation, cuando: float, una: Dictionary, otra: Dictionary, t: float) -> void:
	var numero := func(que: String) -> float: return lerpf(una.get(que, 0.0), otra.get(que, 0.0), t)
	var baja: float = numero.call("baja")
	var pasos: float = numero.call("pasos")
	var avanza: float = numero.call("avanza")
	var vuelta: float = numero.call("vuelta")
	var cadera := _giro(una, "cadera").lerp(_giro(otra, "cadera"), t)
	for n in Figuras.HUESOS.size():
		var hueso: String = Figuras.HUESOS[n][0]
		var giro := _giro(una, hueso).lerp(_giro(otra, hueso), t)
		if hueso.begins_with("muslo") or hueso.begins_with("pierna") or hueso.begins_with("pie_"):
			giro += _pierna(hueso, baja, avanza, pasos, numero.call("abre")) - (cadera if hueso.begins_with("muslo") else Vector3.ZERO)
		var final := Quaternion.from_euler(_reposo(hueso) + giro * (PI / 180.0))
		if hueso == "cadera":
			final = Quaternion(Vector3.UP, deg_to_rad(vuelta)) * final
		a.rotation_track_insert_key(n, cuando, final)
	a.position_track_insert_key(Figuras.HUESOS.size(), cuando, Figuras.posicion_hueso("cadera") + Vector3(0, -baja, -avanza))


static func _giro(pose: Dictionary, hueso: String) -> Vector3:
	if pose.has(hueso):
		return pose[hueso]
	if hueso.ends_with("_i") or hueso.ends_with("_d"):
		var v: Vector3 = pose.get(hueso.left(-1) + "x", Vector3.ZERO)
		return v if hueso.ends_with("_d") else v * Vector3(1, -1, -1)
	return Vector3.ZERO


## Dobla cadera, rodilla y tobillo para que el pie siga en el suelo aunque la cadera baje o se mueva.
static func _pierna(hueso: String, baja: float, avanza: float, pasos: float, abre: float) -> Vector3:
	var lado := -1.0 if hueso.ends_with("i") else 1.0
	var delante := (0.5 if lado < 0.0 else -0.5) * pasos - avanza  # del pie, visto desde la cadera
	var alto := PIERNA - baja
	var dobla := rad_to_deg(acos(clampf(Vector2(alto, delante).length() / PIERNA, 0.0, 1.0)))
	var inclina := rad_to_deg(atan2(delante, alto))
	if hueso.begins_with("muslo"):
		return Vector3(inclina + dobla, 0, abre * lado)
	if hueso.begins_with("pierna"):
		return Vector3(-2.0 * dobla, 0, 0)
	return Vector3(dobla - inclina, 0, -abre * lado)


static func _reposo(h: String) -> Vector3:
	if h.begins_with("antebrazo"):
		return Vector3(0.25, 0, 0)
	return Vector3.ZERO


static func _andar(h: String, t: float) -> Vector3:
	var s := sin(t * TAU) * (1.0 if h.ends_with("i") else -1.0)
	if h.begins_with("muslo"):
		return Vector3(s * 0.7, 0, 0)
	if h.begins_with("pierna"):
		return Vector3(-0.4 - s * 0.35, 0, 0)
	if h.begins_with("brazo"):
		return Vector3(-s * 0.5, 0, 0)
	if h == "pecho":
		return Vector3(-0.12, sin(t * TAU) * 0.12, 0)
	return _reposo(h) + Vector3(sin(t * TAU * 2.0) * 0.08, 0, 0)
