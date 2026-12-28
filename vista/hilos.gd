class_name Hilos
extends MultiMeshInstance3D
## La seda de la araña: un cabo sale volando, se pega al rival, el hilo se tensa y al final se suelta. Solo adorna.
##
## Cada hilo es una tira que va de un hueso de la araña al rival. hilo.gdshader la curva y la rompe.

const SITIOS := 64
## Metros que cuelga el hilo por el aire, como mucho.
const COMBA := 0.55
const SEGUNDOS_PEGADO := 0.3
const SEGUNDOS_SUELTO := 0.22

## {de: Callable que dice de dónde sale, a: Callable, sale, llega}, en segundos de _reloj.
var _vivos: Array[Dictionary] = []
var _reloj := 0.0


func _init() -> void:
	var tira := CylinderMesh.new()
	tira.top_radius = 1.0
	tira.bottom_radius = 1.0
	tira.height = 1.0
	tira.radial_segments = 6
	tira.rings = 23
	tira.cap_top = true
	var pintura := ShaderMaterial.new()
	pintura.shader = preload("res://vista/hilo.gdshader")
	tira.material = pintura
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = tira
	multimesh.instance_count = SITIOS
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 10, 24))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func vaciar() -> void:
	_vivos.clear()
	multimesh.visible_instance_count = 0


## de y a devuelven un punto del mundo: la araña y el rival se mueven mientras dura el hilo.
func lanzar(de: Callable, a: Callable, sale: float, llega: float) -> void:
	if _vivos.size() >= SITIOS:
		_vivos.pop_front()
	_vivos.append({"de": de, "a": a, "sale": _reloj + sale, "llega": _reloj + llega, "azar": randf()})


func avanzar(delta: float) -> void:
	_reloj += delta
	_vivos = _vivos.filter(func(h: Dictionary) -> bool: return _reloj < h.llega + SEGUNDOS_PEGADO + SEGUNDOS_SUELTO)
	var n := 0
	for h in _vivos:
		if _reloj < h.sale:
			continue
		var de: Vector3 = h.de.call()
		var hasta: Vector3 = h.a.call()
		var vuela := clampf((_reloj - h.sale) / (h.llega - h.sale), 0.0, 1.0)
		var punta := de.lerp(hasta, vuela)
		var largo := maxf(de.distance_to(punta), 0.05)
		var pegado: float = maxf(0.0, _reloj - h.llega)
		# Va flojo por el aire, se tensa de un tirón al pegarse y tiembla.
		var comba := COMBA * minf(1.0, largo / 3.0) * (sin(vuela * PI * 0.8) if pegado == 0.0 else sin(PI * 0.8) * exp(-pegado * 16.0) * cos(pegado * 55.0))
		var roto := clampf((pegado - SEGUNDOS_PEGADO) / SEGUNDOS_SUELTO, 0.0, 1.0)
		var recto := (punta - de) / largo if largo > 0.05 else Vector3.FORWARD
		var lado := recto.cross(Vector3.UP)
		lado = lado.normalized() if lado.length() > 0.01 else Vector3.RIGHT
		multimesh.set_instance_transform(n, Transform3D(Basis(lado, recto * largo, lado.cross(recto)), (de + punta) * 0.5))
		multimesh.set_instance_custom_data(n, Color(comba, roto, largo, h.azar))
		n += 1
	multimesh.visible_instance_count = n
