class_name Pedazos
extends RefCounted
## Un bicho hecho pedazos: cada trozo de su malla vuela, rebota y se queda tumbado en el suelo. Solo es adorno.
##
## No crea objetos: cambia la malla del bicho por la rota (Rotura) y mueve sus huesos. Los restos se quedan hasta el
## final del combate; cuando paran dejan de calcularse, se apagan y los pequeños pierden la sombra, así que cuestan menos que un bicho vivo.

## Un trozo toca el suelo por primera vez.
signal choca(sitio: Vector3, tamano: float, fuerza: float)
## Un trozo grande va soltando gotas por el aire.
signal gotea(sitio: Vector3, velocidad: Vector3)

const GRAVEDAD := 14.0
const GRAVEDAD_ALA := 4.5
## A partir de esta altura del bicho, sus restos conservan la sombra: sin ella parece que floten.
const ALTO_CON_SOMBRA := 2.0
const AIRE_ALA := 2.6
const SEGUNDOS_SACUDIDAS := 2.2
const SEGUNDOS_GOTEO := 0.7
const AIRE := 1.1  # Freno del aire, para que no acaben lejos de donde cayó.
const REBOTE := 0.32
const ROCE := 0.55  # Lo que conserva de su velocidad al tocar el suelo.
const PASO_MAXIMO := 1.0 / 30.0
## Lo que tardan los restos, ya quietos, en apagarse para que destaquen los vivos.
const SEGUNDOS_APAGARSE := 1.5

var _cuerpo: MeshInstance3D
var _esqueleto: Skeleton3D
var _rotura: Rotura
var _entera: Mesh
var _materiales: Array[Material] = []
var _material_unico: Material  # el de las figuras provisionales, que tapa a los demás
var _a_esqueleto: Transform3D
var _parado := false
var _con_sombra := false
var _descanso := 0.0  # segundos desde que pararon todos

# Un elemento por trozo.
var _centro := PackedVector3Array()
var _velocidad := PackedVector3Array()
var _giro := PackedVector3Array()  # radianes por segundo
var _base: Array[Basis] = []  # ejes del trozo, sin escala
var _mitad := PackedVector3Array()  # media caja, en metros
var _del_centro: Array[Transform3D] = []  # del centro del trozo a su hueso
var _padre := PackedInt32Array()  # trozo del que cuelga su hueso
var _desde_padre: Array[Transform3D] = []  # inversa de la posición del hueso padre respecto a su trozo
var _tumbado := PackedByteArray()
var _quieto := PackedByteArray()
var _sacude := PackedFloat32Array()  # segundos que le quedan de sacudidas
var _edad := 0.0


## empuje: hacia dónde y con cuánta fuerza le dieron el último golpe. alto: el del bicho, en metros.
func _init(cuerpo: MeshInstance3D, esqueleto: Skeleton3D, rotura: Rotura, materiales: Array[Material], empuje: Vector3, alto: float) -> void:
	_cuerpo = cuerpo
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

	var huesos: Array[Transform3D] = []
	var en_medio := Vector3.ZERO
	for trozo in rotura.trozos:
		var hueso := esqueleto.global_transform * esqueleto.get_bone_global_pose(trozo.hueso)
		huesos.append(hueso)
		var centro := hueso * trozo.caja.get_center()
		_centro.append(centro)
		en_medio += centro / rotura.trozos.size()
		_base.append(hueso.basis.orthonormalized())
		_mitad.append(trozo.caja.size * hueso.basis.get_scale().abs() * 0.5)
		_del_centro.append(Transform3D(_base[-1], centro).affine_inverse() * hueso)
	# Los grandes tardan más en caer, así que a los pequeños se les da menos altura.
	var brio := sqrt(GRAVEDAD * alto)
	for n in rotura.trozos.size():
		var padre := esqueleto.get_bone_parent(rotura.trozos[n].hueso)
		var suyo := rotura.trozo_de[padre] if padre >= 0 else -1
		_padre.append(suyo)
		_desde_padre.append(Transform3D.IDENTITY if suyo < 0 else
			(esqueleto.global_transform * esqueleto.get_bone_global_pose(padre)).affine_inverse() * huesos[suyo])
		var fuera := _centro[n] - en_medio
		fuera.y = maxf(fuera.y, 0.0) * 0.5
		var pesado := clampf(_mitad[n].length() / alto * 3.0, 0.5, 1.6)
		_velocidad.append((empuje * randf_range(0.4, 1.0) + fuera / alto * brio * randf_range(0.7, 1.5)
			+ Vector3(randf_range(-0.25, 0.25), randf_range(0.4, 1.0), randf_range(-0.25, 0.25)) * brio) / pesado)
		_giro.append(Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)) * 11.0 / pesado / sqrt(alto))
	_tumbado.resize(rotura.trozos.size())
	_quieto.resize(rotura.trozos.size())
	for trozo in rotura.trozos:
		_sacude.append(randf_range(0.5, 1.0) * SEGUNDOS_SACUDIDAS if trozo.es_miembro and randf() < 0.45 else 0.0)


## Deja el bicho como estaba.
func recomponer() -> void:
	_cuerpo.mesh = _entera
	_cuerpo.material_override = _material_unico
	for s in _materiales.size():
		_cuerpo.set_surface_override_material(s, _materiales[s])
	_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_esqueleto.reset_bone_poses()


func avanzar(delta: float) -> void:
	if delta <= 0.0:
		return
	if _parado:
		if _descanso < SEGUNDOS_APAGARSE:
			_descanso += delta
			_cuerpo.set_instance_shader_parameter("apagado", minf(_descanso / SEGUNDOS_APAGARSE, 1.0))
			if _descanso >= SEGUNDOS_APAGARSE and not _con_sombra:
				_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var pasos := ceili(delta / PASO_MAXIMO)
	_edad += delta
	_parado = true
	for n in _centro.size():
		for p in pasos:
			if not _quieto[n]:
				_mover(n, delta / pasos)
		if _edad < SEGUNDOS_GOTEO and not _tumbado[n] and _mitad[n].length() > 0.22 and randf() < delta * 14.0:
			gotea.emit(_centro[n], _velocidad[n])
		_parado = _parado and _quieto[n] == 1
	var huesos: Array[Transform3D] = []
	for n in _centro.size():
		huesos.append(Transform3D(_base[n], _centro[n]) * _del_centro[n])
	for n in _centro.size():
		var donde := _a_esqueleto * huesos[n]
		if _padre[n] >= 0:
			donde = _desde_padre[n] * huesos[_padre[n]].affine_inverse() * huesos[n]
		_esqueleto.set_bone_pose(_rotura.trozos[n].hueso, donde)


func _mover(n: int, delta: float) -> void:
	var v := _velocidad[n]
	var ala := _rotura.trozos[n].es_ala and not _tumbado[n] and v.y < 0.0
	v.y -= (GRAVEDAD_ALA if ala else GRAVEDAD) * delta
	v -= v * minf(1.0, (AIRE_ALA if ala else AIRE) * delta)
	if ala:
		# Se mece de lado a lado mientras baja.
		v += _base[n].x * sin(_edad * 7.0 + n) * 5.0 * delta
	var centro := _centro[n] + v * delta
	var giro := _giro[n]
	if giro.length_squared() > 1e-6:
		_base[n] = Basis(giro.normalized(), giro.length() * delta) * _base[n]
	if _tumbado[n]:
		_base[n] = _tumbar(_base[n], _mitad[n], minf(1.0, delta * 9.0))
	# Media altura de la caja tal como está girada.
	var b := _base[n]
	var bajo := absf(b.x.y) * _mitad[n].x + absf(b.y.y) * _mitad[n].y + absf(b.z.y) * _mitad[n].z
	bajo *= 0.8  # La caja siempre es mayor que el trozo.
	if centro.y < bajo:
		centro.y = bajo
		if not _tumbado[n]:
			_tumbado[n] = 1
			choca.emit(centro, _mitad[n].length(), -v.y)
		v = Vector3(v.x * ROCE, -v.y * REBOTE if v.y < -1.0 else 0.0, v.z * ROCE)
		giro *= 0.6
		if v.length_squared() < 0.01 and _acostado(b, _mitad[n]):
			if _sacude[n] > 0.0:
				_sacudir(n, delta)
			else:
				_quieto[n] = 1
	_centro[n] = centro
	_velocidad[n] = v
	_giro[n] = giro


## Las patas arrancadas de un insecto siguen moviéndose un rato: tirones cortos, cada vez más débiles.
func _sacudir(n: int, delta: float) -> void:
	_sacude[n] -= delta
	if sin(_edad * 5.0 + n * 1.7) > 0.1:
		var fuerza := 9.0 * _sacude[n] / SEGUNDOS_SACUDIDAS
		_base[n] = Basis(Vector3.UP, sin(_edad * 34.0 + n) * fuerza * delta) * _base[n]


## El eje que acaba en vertical: el más corto, salvo el Y, que va a lo largo del hueso. Así ningún trozo se queda de pie.
static func _corto(b: Basis, mitad: Vector3) -> Vector3:
	var eje := b.x if mitad.x < mitad.z else b.z
	return eje if eje.y >= 0.0 else -eje


static func _acostado(b: Basis, mitad: Vector3) -> bool:
	return _corto(b, mitad).y > 0.99


static func _tumbar(b: Basis, mitad: Vector3, cuanto: float) -> Basis:
	var eje := _corto(b, mitad)
	var giro := eje.cross(Vector3.UP)
	if giro.length_squared() < 1e-8:
		return b
	return (Basis(giro.normalized(), eje.angle_to(Vector3.UP) * cuanto) * b).orthonormalized()
