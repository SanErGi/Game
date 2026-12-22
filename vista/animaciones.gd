class_name Animaciones
extends RefCounted
## Tres movimientos muy simples (esperar, andar, atacar) que mueven los 24 huesos.


static func crear() -> AnimationLibrary:
	var biblioteca := AnimationLibrary.new()
	biblioteca.add_animation("esperar", _animacion(1.6, true, func(h: String, t: float) -> Vector3:
		return _reposo(h) + Vector3(sin(t * TAU + h.length()) * 0.05, 0, 0)))
	biblioteca.add_animation("andar", _animacion(0.6, true, _andar))
	biblioteca.add_animation("atacar", _animacion(0.35, false, _atacar))
	return biblioteca


static func _animacion(duracion: float, repetir: bool, pose: Callable) -> Animation:
	var a := Animation.new()
	a.length = duracion
	a.loop_mode = Animation.LOOP_LINEAR if repetir else Animation.LOOP_NONE
	for h in Figuras.HUESOS:
		var pista := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(pista, NodePath("Esqueleto:" + h[0]))
		for k in 9:
			var t := k / 8.0
			a.rotation_track_insert_key(pista, t * duracion, Quaternion.from_euler(pose.call(h[0], t)))
	return a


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


static func _atacar(h: String, t: float) -> Vector3:
	var g := sin(t * PI)
	if h.begins_with("brazo"):
		return Vector3(g * 1.4, 0, 0)
	if h == "pecho" or h == "cabeza":
		return Vector3(-g * 0.25, 0, 0)
	if h.begins_with("pata"):
		return Vector3(g * 0.5, 0, 0)
	return _reposo(h)
