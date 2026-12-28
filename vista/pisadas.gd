class_name Pisadas
extends SubViewport
## Imagen pequeña del tablero visto desde arriba con lo que pisan los bichos. Los sombreadores de la hierba la
## leen (pisadas.gdshaderinc) para tumbarla. Cada huella se escribe una vez, al dejarla, y huella.gdshader la borra.

const LADO := 20.0  # metros que abarca, con el centro del tablero en medio
const PIXELES := 192
const DURA := 2.6
const HUELLAS := 512
const PASO := 0.45  # metros entre dos huellas del mismo bicho
const SALTO := 1.5  # si se ha movido más desde la última, ha llegado por el aire o es otro combate
const MARGEN := 0.3  # lo que se abre la hierba más allá del cuerpo
const ALTO_EN_EL_AIRE := 0.25

var _reloj := 0.0
var _material := ShaderMaterial.new()
var _ahora := MultiMesh.new()  # los que están pisando
var _rastro := MultiMesh.new()
var _siguiente := 0
var _ultima := PackedVector2Array()


func _init() -> void:
	size = Vector2i(PIXELES, PIXELES)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	disable_3d = true
	gui_disable_input = true
	var fondo := ColorRect.new()
	fondo.color = Color(0.5, 0.5, 0.0)
	fondo.size = size
	add_child(fondo)
	_material.shader = preload("res://vista/huella.gdshader")
	_material.set_shader_parameter("dura", DURA)
	for mm: MultiMesh in [_rastro, _ahora]:
		var cuadro := QuadMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_custom_data = true
		mm.mesh = cuadro
		var nodo := MultiMeshInstance2D.new()
		nodo.multimesh = mm
		nodo.material = _material
		add_child(nodo)
	_rastro.instance_count = HUELLAS
	vaciar(0)


func vaciar(cuantos: int) -> void:
	for k in HUELLAS:
		_rastro.set_instance_custom_data(k, Color(-100.0, 0.0, 0.0, 0.0))
	_ahora.instance_count = cuantos
	_ultima.resize(cuantos)
	_ultima.fill(Vector2.INF)


## sitios y radios: uno por bicho, en metros. andan: 1 si está vivo; los caídos aplastan la hierba pero no dejan rastro.
func avanzar(delta: float, sitios: PackedVector3Array, radios: PackedFloat32Array, andan: PackedByteArray) -> void:
	_reloj += delta
	_material.set_shader_parameter("ahora", _reloj)
	if sitios.size() != _ultima.size():
		vaciar(sitios.size())
	for i in sitios.size():
		var sitio := Vector2(sitios[i].x, sitios[i].z)
		var en_el_suelo := toca_el_suelo(sitios[i])
		var radio := radios[i] + MARGEN
		_ahora.set_instance_transform_2d(i, _sello(sitio, radio))
		_ahora.set_instance_custom_data(i, Color(0.0, 1.0 if en_el_suelo else 0.0, 0.0, 0.0))
		if not andan[i] or not en_el_suelo:
			continue
		if not _ultima[i].is_finite() or sitio.distance_to(_ultima[i]) > SALTO:
			_ultima[i] = sitio
			continue
		var va := sitio - _ultima[i]
		if va.length() < PASO:
			continue
		var hacia := va.normalized()
		_rastro.set_instance_transform_2d(_siguiente, _sello(_ultima[i], radio))
		_rastro.set_instance_custom_data(_siguiente, Color(_reloj, 0.8, hacia.x, hacia.y))
		_siguiente = (_siguiente + 1) % HUELLAS
		_ultima[i] = sitio


static func toca_el_suelo(sitio: Vector3) -> bool:
	return sitio.y < ALTO_EN_EL_AIRE


func _sello(sitio: Vector2, radio: float) -> Transform2D:
	var escala := PIXELES / LADO
	return Transform2D(0.0, Vector2.ONE * radio * 2.0 * escala, 0.0, (sitio + Vector2.ONE * LADO / 2.0) * escala)
