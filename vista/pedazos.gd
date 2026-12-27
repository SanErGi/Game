class_name Pedazos
extends RefCounted
## Un bicho muerto: un cuerpo articulado que cae, resbala y rueda por el suelo. Solo es adorno.
##
## Cada trozo (Rotura) es un sólido con su peso, unido al siguiente por una articulación que se dobla hasta un límite.
## El golpe que lo mata corta unas articulaciones y empuja: lo cortado sale por su lado y lo demás cae como un cuerpo.
## Lleva su propia física, y no la de Godot, para que obedezca a la pausa, a la cámara lenta y a la velocidad del juego.
##
## No crea objetos: cambia la malla del bicho por la rota y mueve sus huesos. Cuando para deja de calcularse, se apaga y
## los pequeños pierden la sombra, así que cuesta menos que un bicho vivo.

## Un trozo toca el suelo por primera vez.
signal choca(sitio: Vector3, tamano: float, fuerza: float)
## Sale sangre de una herida.
signal chorrea(sitio: Vector3, velocidad: Vector3, cuanto: float)
## Un trozo que sangra se arrastra por el suelo.
signal arrastra(sitio: Vector3, hacia: Vector3, ancho: float)
## Una herida grande deja un charco que crece.
signal encharca(sitio: Vector3, radio: float)

const GRAVEDAD := 14.0
const GRAVEDAD_ALA := 4.5
## A partir de esta altura del bicho, sus restos conservan la sombra: sin ella parece que floten.
const ALTO_CON_SOMBRA := 2.0
const AIRE_ALA := 2.6
const AIRE := 0.35
const SEGUNDOS_SACUDIDAS := 2.2
const REBOTE := 0.22
const ROCE := 0.75
const PASO := 1.0 / 90.0
## Con muchos cuerpos cayendo a la vez se calcula con menos detalle.
const PASO_CON_PRISA := 1.0 / 55.0
const PASOS_MAXIMOS := 6
## Recién golpeado, las articulaciones se corrigen dos veces por paso para que no se estiren.
const SEGUNDOS_DE_TIRON := 0.5
const VELOCIDAD_MAXIMA := 13.0
## La caja siempre es mayor que el trozo.
const CAJA := 0.78
## Lo que tardan los restos, ya quietos, en apagarse para que destaquen los vivos.
const SEGUNDOS_APAGARSE := 1.5
## Pasado este tiempo se paran aunque sigan temblando un poco.
const SEGUNDOS_MAXIMOS := 3.4
const SEGUNDOS_SANGRANDO := 1.7


## Un sitio por el que sangra un trozo.
class Herida:
	var trozo: int
	var sitio: Vector3  # en los ejes del trozo
	var hacia: Vector3
	var cuanto: float  # 1 = el cuello de un bicho mediano
	var con_charco := false
	var pendiente := 0.0


var _cuerpo: MeshInstance3D
var _esqueleto: Skeleton3D
var _rotura: Rotura
var _entera: Mesh
var _materiales: Array[Material] = []
var _material_unico: Material  # el de las figuras provisionales, que tapa a los demás
var _a_esqueleto: Transform3D
var _alto: float
var _parado := false
var _con_sombra := false
var _descanso := 0.0  # segundos desde que pararon todos
var _edad := 0.0
var _heridas: Array[Herida] = []

# Un elemento por trozo.
var _centro := PackedVector3Array()
var _velocidad := PackedVector3Array()
var _giro := PackedVector3Array()  # radianes por segundo
var _postura: Array[Quaternion] = []
var _mitad := PackedVector3Array()  # media caja, en metros
var _ligereza := PackedFloat32Array()  # 1 / masa
var _agilidad := PackedFloat32Array()  # 1 / resistencia a girar
var _del_centro: Array[Transform3D] = []  # del centro del trozo a su hueso
var _padre := PackedInt32Array()  # trozo del que cuelga su hueso
var _desde_padre: Array[Transform3D] = []  # inversa de la posición del hueso padre respecto a su trozo
var _cortado := PackedByteArray()  # 1 si ya no está unido a su padre
var _union_padre := PackedVector3Array()  # la articulación, en los ejes del padre y en los suyos
var _union_suya := PackedVector3Array()
var _recto: Array[Quaternion] = []  # inversa de su postura en reposo respecto al padre
var _grupo := PackedInt32Array()  # los trozos que siguen unidos comparten grupo
var _toca := PackedByteArray()  # está en el suelo
var _ha_tocado := PackedByteArray()
var _dormido := PackedByteArray()
var _calma := PackedFloat32Array()  # segundos que lleva quieto cada grupo
var _sacude := PackedFloat32Array()  # segundos que le quedan de sacudidas
var _arrastrado := PackedFloat32Array()  # metros desde la última marca
var _sangra := PackedByteArray()


func _init(cuerpo: MeshInstance3D, esqueleto: Skeleton3D, rotura: Rotura, materiales: Array[Material], golpe: Golpe, alto: float) -> void:
	_cuerpo = cuerpo
	_alto = alto
	_con_sombra = alto >= ALTO_CON_SOMBRA
	_esqueleto = esqueleto
	_rotura = rotura
	_entera = cuerpo.mesh
	for s in _entera.get_surface_count():
		_materiales.append(cuerpo.get_surface_override_material(s))
	_material_unico = cuerpo.material_override
	cuerpo.material_override = null
	cuerpo.mesh = rotura.malla
	for s in materiales.size():
		cuerpo.set_surface_override_material(s, materiales[s])
	_a_esqueleto = esqueleto.global_transform.affine_inverse()
	_montar()
	_cortar(golpe)
	_agrupar()
	_empujar(golpe)
	_abrir_heridas(golpe)


## Pone cada trozo donde lo deja la última postura del bicho vivo.
func _montar() -> void:
	var trozos := _rotura.trozos
	var huesos: Array[Transform3D] = []
	var mayor := 0.0
	var volumen := PackedFloat32Array()
	for trozo in trozos:
		var hueso := _esqueleto.global_transform * _esqueleto.get_bone_global_pose(trozo.hueso)
		huesos.append(hueso)
		var centro := hueso * trozo.caja.get_center()
		var base := hueso.basis.orthonormalized()
		var mitad := trozo.caja.size * hueso.basis.get_scale().abs() * 0.5 * CAJA
		_centro.append(centro)
		_postura.append(base.get_rotation_quaternion())
		_mitad.append(mitad)
		_del_centro.append(Transform3D(base, centro).affine_inverse() * hueso)
		volumen.append(mitad.x * mitad.y * mitad.z * (0.15 if trozo.es_ala else 1.0))
		mayor = maxf(mayor, volumen[-1])
	for n in trozos.size():
		# Los muy ligeros se acercan al mayor: con mucha diferencia las articulaciones se estiran.
		var masa := maxf(volumen[n] / mayor, 0.05)
		_ligereza.append(1.0 / masa)
		_agilidad.append(1.0 / (masa * maxf(_mitad[n].length_squared() * 0.23, 0.0004 * _alto * _alto)))
		var hueso_padre := _esqueleto.get_bone_parent(trozos[n].hueso)
		var suyo := trozos[n].padre
		_padre.append(suyo)
		_cortado.append(int(suyo < 0))
		if suyo < 0:
			_desde_padre.append(Transform3D.IDENTITY)
			_union_padre.append(Vector3.ZERO)
			_union_suya.append(Vector3.ZERO)
			_recto.append(Quaternion.IDENTITY)
		else:
			_desde_padre.append((_esqueleto.global_transform * _esqueleto.get_bone_global_pose(hueso_padre)).affine_inverse() * huesos[suyo])
			_union_padre.append(_postura[suyo].inverse() * (huesos[n].origin - _centro[suyo]))
			_union_suya.append(_postura[n].inverse() * (huesos[n].origin - _centro[n]))
			_recto.append((_reposo(suyo).inverse() * _reposo(n)).inverse())
		_sacude.append(randf_range(0.5, 1.0) * SEGUNDOS_SACUDIDAS if trozos[n].es_miembro and randf() < 0.35 else 0.0)
	var cuantos := trozos.size()
	_velocidad.resize(cuantos)
	_giro.resize(cuantos)
	_grupo.resize(cuantos)
	_toca.resize(cuantos)
	_ha_tocado.resize(cuantos)
	_dormido.resize(cuantos)
	_calma.resize(cuantos)
	_arrastrado.resize(cuantos)
	_sangra.resize(cuantos)


func _reposo(n: int) -> Quaternion:
	return _esqueleto.get_bone_global_rest(_rotura.trozos[n].hueso).basis.orthonormalized().get_rotation_quaternion()


func _union(n: int) -> Vector3:
	return _centro[n] + _postura[n] * _union_suya[n]


# --- El golpe -----------------------------------------------------------------------------------

## Qué articulaciones se lleva el golpe. Un filo corta por la que tiene más cerca su plano: si pasa por el hombro cae el
## brazo; si pasa por la cintura, medio cuerpo.
func _cortar(golpe: Golpe) -> void:
	var plano := golpe.hacia.cross(golpe.filo)
	plano = plano.normalized() if plano.length_squared() > 0.01 else Vector3.UP
	var cercana := -1
	var menos := INF
	for n in _centro.size():
		if _cortado[n]:
			continue
		var aparte := _union(n) - golpe.sitio
		var lejos := aparte.length() / _alto
		var del_plano := absf(aparte.dot(plano)) / _alto
		var valor := lejos + (del_plano * 2.0 if golpe.clase == Golpe.Clase.CORTE else 0.0) + (0.2 if _rotura.trozos[n].es_ala else 0.0)
		if valor < menos:
			menos = valor
			cercana = n
		match golpe.clase:
			Golpe.Clase.CORTE:
				# Un filo mucho mayor que el bicho se lo lleva todo por delante.
				if golpe.poder > 1.4 and lejos < 0.5 and del_plano < 0.05 * golpe.poder:
					_cortado[n] = 1
			Golpe.Clase.CONTUNDENTE:
				_cortado[n] = int(randf() < clampf((golpe.poder - 1.0) * 0.5, 0.05, 0.75) * (1.15 - lejos))
			Golpe.Clase.PUNZADA:
				_cortado[n] = int(randf() < clampf((golpe.poder - 1.2) * 0.25, 0.0, 0.4) * (1.0 - lejos))
			Golpe.Clase.EXPLOSION:
				_cortado[n] = int(randf() < 0.7)
	if cercana >= 0 and (golpe.clase == Golpe.Clase.CORTE or golpe.clase == Golpe.Clase.CONTUNDENTE and randf() < 0.4
			or golpe.clase == Golpe.Clase.PUNZADA and randf() < 0.45):
		_cortado[cercana] = 1


## Los padres siempre van antes que los hijos.
func _agrupar() -> void:
	for n in _centro.size():
		_grupo[n] = n if _cortado[n] else _grupo[_padre[n]]


func _empujar(golpe: Golpe) -> void:
	var masa := 0.0
	var medio := Vector3.ZERO
	for n in _centro.size():
		masa += 1.0 / _ligereza[n]
		medio += _centro[n] / _ligereza[n]
	medio /= masa
	var fuerza := golpe.empuje()
	var plano := golpe.hacia.cross(golpe.filo).normalized()
	var llano := Vector3(golpe.hacia.x, 0, golpe.hacia.z).normalized()
	# Todo el cuerpo recibe el empujón y, si le dan lejos de su centro, gira hacia ese lado.
	var v := golpe.hacia * fuerza * Vector3(1.0, 0.5, 1.0)
	var giro := (golpe.sitio - medio).cross(v) / (0.12 * _alto * _alto)
	match golpe.clase:
		Golpe.Clase.CONTUNDENTE:
			v = llano * fuerza + Vector3.UP * fuerza * 0.42
			giro = (golpe.sitio - medio).cross(v) / (0.12 * _alto * _alto) + llano.cross(Vector3.DOWN) * fuerza * 0.5
		Golpe.Clase.DERRUMBE:
			giro = Vector3.UP.cross(llano) * 0.6
	giro = giro.limit_length(7.0)
	for n in _centro.size():
		var aparte := _centro[n] - medio
		var cerca := clampf(1.0 - (_centro[n] - golpe.sitio).length() / _alto, 0.0, 1.0)
		if golpe.clase == Golpe.Clase.EXPLOSION:
			var fuera := _centro[n] - golpe.sitio
			_velocidad[n] = (fuera.normalized() + Vector3.UP * 0.5) * fuerza * randf_range(0.6, 1.2)
			_giro[n] = _al_azar() * 9.0 / sqrt(_alto)
			continue
		_velocidad[n] = v * (0.75 + 0.5 * cerca) + giro.cross(aparte)
		_giro[n] = giro
	# Lo cortado sale despedido hacia donde iba el arma, girando.
	for n in _centro.size():
		var cabeza := _grupo[n]
		if cabeza == 0 or golpe.clase == Golpe.Clase.EXPLOSION:
			continue
		var corte := _union(cabeza)
		var lado := plano * signf((_centro[cabeza] - corte).dot(plano)) if golpe.clase == Golpe.Clase.CORTE else (_centro[cabeza] - medio).normalized()
		# Cada grupo saca siempre el mismo azar, para que no se deforme.
		var suerte := 0.7 + 0.6 * fposmod(sin(cabeza * 12.9 + _centro[0].x * 78.2) * 43758.5, 1.0)
		var peso := clampf(sqrt(_ligereza[cabeza]) * 0.5, 0.6, 1.5)
		var suelto := (llano * (1.0 + fuerza * 0.45) + lado * 0.8 + Vector3.UP * (1.2 + fuerza * 0.2)) * suerte * peso * sqrt(minf(_alto, 2.0))
		var vueltas := (golpe.hacia.cross(Vector3.DOWN) * 5.0 + lado * 2.0) * suerte
		_velocidad[n] += suelto + vueltas.cross(_centro[n] - corte)
		_giro[n] += vueltas
	for n in _centro.size():
		_velocidad[n] = _velocidad[n].limit_length(VELOCIDAD_MAXIMA)


func _abrir_heridas(golpe: Golpe) -> void:
	for n in _centro.size():
		if _padre[n] < 0 or not _cortado[n] or _rotura.trozos[n].es_ala:
			continue
		var grueso := minf(_mitad[n].x, _mitad[n].z) / _alto * 9.0
		_herir(_padre[n], _union_padre[n], clampf(grueso, 0.35, 1.5))
		_herir(n, _union_suya[n], clampf(grueso, 0.35, 1.5) * 0.45)
	if golpe.clase in [Golpe.Clase.PUNZADA, Golpe.Clase.CONTUNDENTE]:
		var cerca := 0
		for n in _centro.size():
			if (_centro[n] - golpe.sitio).length_squared() < (_centro[cerca] - golpe.sitio).length_squared():
				cerca = n
		# Sale por el otro lado, en la dirección del golpe.
		_herir(cerca, _postura[cerca].inverse() * (golpe.hacia * minf(_mitad[cerca].x, _mitad[cerca].z)), 0.8)


func _herir(trozo: int, sitio: Vector3, cuanto: float) -> void:
	var herida := Herida.new()
	herida.trozo = trozo
	herida.sitio = sitio
	herida.hacia = sitio.normalized() if sitio.length_squared() > 1e-8 else Vector3.UP
	herida.cuanto = cuanto
	_sangra[trozo] = 1
	_heridas.append(herida)


static func _al_azar() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))


# --- El movimiento ------------------------------------------------------------------------------

## Deja el bicho como estaba.
func recomponer() -> void:
	_cuerpo.mesh = _entera
	_cuerpo.material_override = _material_unico
	for s in _materiales.size():
		_cuerpo.set_surface_override_material(s, _materiales[s])
	_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_cuerpo.set_instance_shader_parameter("apagado", 0.0)
	_esqueleto.reset_bone_poses()


func avanzar(delta: float, con_prisa := false) -> void:
	if delta <= 0.0:
		return
	if _parado:
		if _descanso < SEGUNDOS_APAGARSE:
			_descanso += delta
			_cuerpo.set_instance_shader_parameter("apagado", minf(_descanso / SEGUNDOS_APAGARSE, 1.0))
			if _descanso >= SEGUNDOS_APAGARSE and not _con_sombra:
				_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var pasos := clampi(ceili(delta / (PASO_CON_PRISA if con_prisa else PASO)), 1, PASOS_MAXIMOS)
	for p in pasos:
		_paso(delta / pasos)
	_edad += delta
	_sangrar(delta)
	_dormir(delta)
	_mover_huesos()


## Un paso de la física. Primero se mueve cada trozo por su cuenta; luego se corrigen los sitios para que las
## articulaciones sigan unidas y nada atraviese el suelo, y de lo que se ha movido de verdad sale la velocidad.
func _paso(h: float) -> void:
	var cuantos := _centro.size()
	var antes := _centro.duplicate()
	var postura_antes: Array[Quaternion] = _postura.duplicate()
	var caida := PackedFloat32Array()
	caida.resize(cuantos)
	for n in cuantos:
		if _dormido[n]:
			continue
		var v := _velocidad[n]
		var ala := _cortado[n] and _rotura.trozos[n].es_ala and not _ha_tocado[n] and v.y < 0.0
		v.y -= (GRAVEDAD_ALA if ala else GRAVEDAD) * h
		v *= 1.0 - (AIRE_ALA if ala else AIRE) * h
		if ala:
			# Se mece de lado a lado mientras baja.
			v += (_postura[n] * Vector3.RIGHT) * sin(_edad * 7.0 + n) * 5.0 * h
		if _sacude[n] > 0.0 and _toca[n]:
			_sacudir(n, h)
		_velocidad[n] = v
		caida[n] = v.y
		_centro[n] += v * h
		_postura[n] = _girar(_postura[n], _giro[n] * h)
	for n in range(1, cuantos):
		if not _cortado[n] and not _dormido[n]:
			_unir(n)
	if _edad < SEGUNDOS_DE_TIRON:
		for n in range(cuantos - 1, 0, -1):
			if not _cortado[n] and not _dormido[n]:
				_unir(n)
	for n in cuantos:
		if not _dormido[n]:
			_apoyar(n, antes[n], postura_antes[n])
	# Pasado lo gordo, un cuerpo blando se asienta; sin esto las patas seguirían temblando contra el tope.
	var asienta := maxf(0.0, 1.0 - clampf(_edad - 0.8, 0.0, 2.0) * 9.0 * h)
	for n in cuantos:
		if _dormido[n]:
			continue
		var v := (_centro[n] - antes[n]) / h
		var cambio: Quaternion = _postura[n] * postura_antes[n].inverse()
		var w := Vector3(cambio.x, cambio.y, cambio.z) * (2.0 if cambio.w >= 0.0 else -2.0) / h
		if _toca[n]:
			if caida[n] < -1.2 and v.y > caida[n] * 0.5:
				v.y = maxf(v.y, -caida[n] * REBOTE)
			w *= maxf(0.0, 1.0 - 5.0 * h) * asienta
			v *= maxf(0.0, 1.0 - 3.5 * h) * asienta
		if not _cortado[n]:
			# Las articulaciones rozan: un cuerpo no se balancea como una cadena.
			w = w.lerp(_giro[_padre[n]], minf(1.0, 7.0 * h)) * asienta
		_velocidad[n] = v.limit_length(VELOCIDAD_MAXIMA)
		_giro[n] = w.limit_length(22.0)


static func _girar(q: Quaternion, giro: Vector3) -> Quaternion:
	var cuanto := giro.length()
	return (Quaternion(giro / cuanto, cuanto) * q).normalized() if cuanto > 1e-6 else q


func _unir(n: int) -> void:
	var p := _padre[n]
	var rp := _postura[p] * _union_padre[n]
	var rn := _postura[n] * _union_suya[n]
	var falta := (_centro[n] + rn) - (_centro[p] + rp)
	var cuanto := falta.length()
	if cuanto > 1e-5:
		var eje := falta / cuanto
		var reparto := _ligereza[p] + _ligereza[n] + rp.cross(eje).length_squared() * _agilidad[p] + rn.cross(eje).length_squared() * _agilidad[n]
		var tiron := eje * (cuanto / reparto)
		_centro[p] += tiron * _ligereza[p]
		_centro[n] -= tiron * _ligereza[n]
		_postura[p] = _girar(_postura[p], rp.cross(tiron) * _agilidad[p])
		_postura[n] = _girar(_postura[n], -rn.cross(tiron) * _agilidad[n])
	# No se dobla más de la cuenta.
	var doblado := _postura[p].inverse() * _postura[n] * _recto[n]
	if doblado.w < 0.0:
		doblado = -doblado
	var angulo := 2.0 * acos(minf(doblado.w, 1.0))
	var limite := _rotura.trozos[n].limite
	if angulo > limite:
		var eje := _postura[p] * Vector3(doblado.x, doblado.y, doblado.z).normalized()
		var sobra := (angulo - limite) * 0.4 / (_agilidad[p] + _agilidad[n])
		_postura[p] = _girar(_postura[p], eje * sobra * _agilidad[p])
		_postura[n] = _girar(_postura[n], -eje * sobra * _agilidad[n])


## El suelo empuja por el punto más bajo de la caja, así que un trozo que cae de canto rueda hasta quedar tumbado.
func _apoyar(n: int, antes: Vector3, postura_antes: Quaternion) -> void:
	_toca[n] = 0
	var mitad := _mitad[n]
	if _centro[n].y > mitad.x + mitad.y + mitad.z:
		return
	var b := Basis(_postura[n])
	# Casi plano, el apoyo se acerca al centro: así no baila de esquina en esquina.
	var esquina := Vector3(clampf(-b.x.y * 8.0, -1, 1) * mitad.x, clampf(-b.y.y * 8.0, -1, 1) * mitad.y, clampf(-b.z.y * 8.0, -1, 1) * mitad.z)
	var r := b * esquina
	var hundido := -(_centro[n].y + r.y)
	if hundido < 0.0:
		return
	_toca[n] = 1
	if not _ha_tocado[n]:
		_ha_tocado[n] = 1
		choca.emit(_centro[n], mitad.length(), -_velocidad[n].y)
	var brazo := r.cross(Vector3.UP)
	# Lo que ya estaba hundido al morir sale poco a poco.
	var fuerza := minf(hundido, 0.04 * _alto) / (_ligereza[n] + brazo.length_squared() * _agilidad[n])
	_centro[n].y += fuerza * _ligereza[n]
	_postura[n] = _girar(_postura[n], brazo * fuerza * _agilidad[n])
	var resbala := (_centro[n] + r) - (antes + postura_antes * esquina)
	resbala.y = 0.0
	var cuanto := resbala.length()
	if cuanto > 1e-6:
		var eje := resbala / cuanto
		var palanca := r.cross(eje)
		var freno := minf(cuanto / (_ligereza[n] + palanca.length_squared() * _agilidad[n]), fuerza * ROCE)
		_centro[n] -= eje * freno * _ligereza[n]
		_postura[n] = _girar(_postura[n], -palanca * freno * _agilidad[n])


## Las patas de un insecto recién muerto siguen moviéndose un rato: tirones cortos, cada vez más débiles.
func _sacudir(n: int, h: float) -> void:
	_sacude[n] -= h
	if sin(_edad * 5.0 + n * 1.7) > 0.1:
		_giro[n] += Vector3.UP * sin(_edad * 34.0 + n) * 120.0 * h * _sacude[n] / SEGUNDOS_SACUDIDAS


## Los trozos unidos se duermen a la vez, cuando todos llevan un momento quietos.
func _dormir(delta: float) -> void:
	var movido := PackedByteArray()
	movido.resize(_centro.size())
	var apoyado := movido.duplicate()
	var paciencia := lerpf(0.03, 0.35, clampf(_edad - 1.0, 0.0, 1.0))
	for n in _centro.size():
		if _toca[n]:
			apoyado[_grupo[n]] = 1
		if _velocidad[n].length_squared() > paciencia or _giro[n].length_squared() > paciencia * 25.0 or (_sacude[n] > 0.0 and _toca[n]):
			movido[_grupo[n]] = 1
	_parado = true
	for n in _centro.size():
		if _grupo[n] == n:
			_calma[n] = _calma[n] + delta if apoyado[n] and not movido[n] else 0.0
		if _calma[_grupo[n]] > 0.2 or (_edad > SEGUNDOS_MAXIMOS and apoyado[_grupo[n]]):
			_dormido[n] = 1
		_parado = _parado and _dormido[n] == 1


func _sangrar(delta: float) -> void:
	for herida in _heridas:
		var n := herida.trozo
		var sitio := _centro[n] + _postura[n] * herida.sitio
		if _edad < SEGUNDOS_SANGRANDO:
			# A latidos, cada vez con menos fuerza.
			var queda := 1.0 - _edad / SEGUNDOS_SANGRANDO
			var latido := 0.35 + 0.65 * maxf(0.0, sin(_edad * 13.0 + 1.2))
			herida.pendiente += delta * 110.0 * herida.cuanto * queda * latido
			while herida.pendiente >= 1.0:
				herida.pendiente -= 1.0
				var sale := (_postura[n] * herida.hacia + Vector3.UP * 0.25) * (0.7 + 2.3 * latido * queda) * sqrt(_alto)
				chorrea.emit(sitio, sale + _velocidad[n] * 0.8 + _al_azar() * 0.3, herida.cuanto)
		if not herida.con_charco and _dormido[n] or (_toca[n] and _edad > 0.9 and not herida.con_charco):
			herida.con_charco = true
			if herida.cuanto > 0.3:
				encharca.emit(sitio, _alto * 0.21 * sqrt(herida.cuanto))
	for n in _centro.size():
		if _toca[n] and _sangra[n]:
			var llano := Vector3(_velocidad[n].x, 0, _velocidad[n].z)
			_arrastrado[n] += llano.length() * delta
			var ancho := clampf(minf(_mitad[n].x, _mitad[n].z), 0.05, 0.22)
			if _arrastrado[n] > ancho * 1.6:
				_arrastrado[n] = 0.0
				arrastra.emit(_centro[n], llano, ancho)


func _mover_huesos() -> void:
	var huesos: Array[Transform3D] = []
	for n in _centro.size():
		huesos.append(Transform3D(Basis(_postura[n]), _centro[n]) * _del_centro[n])
	for n in _centro.size():
		var donde := _a_esqueleto * huesos[n]
		if _padre[n] >= 0:
			donde = _desde_padre[n] * huesos[_padre[n]].affine_inverse() * huesos[n]
		_esqueleto.set_bone_pose(_rotura.trozos[n].hueso, donde)
