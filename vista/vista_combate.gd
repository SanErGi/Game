class_name VistaCombate
extends Node3D
## Dibuja un Combate. Solo lee de él; nunca lo modifica.

## Lo nuevo desde el fotograma anterior, para quien ponga el sonido.
signal ataque(i: int, o: int)
signal caida(i: int)
signal evento(datos: Dictionary)

## Formas de marcar el bando.
enum Marca { CIRCULO, FOCO, CONTORNO, TENIDO }

## Qué barras de vida se ven. AL_HERIR: la de los bichos heridos y siempre la de los solitarios.
enum Vida { AL_HERIR, SIEMPRE, ESCUADRON }

## Ancho y alto en píxeles de la barra de cada bicho, según su escuadrón.
const BARRAS := {"enjambre": Vector2(24, 5), "grupo": Vector2(40, 6), "solitario": Vector2(84, 9)}
## Un golpe de un solitario lanza por los aires a los bichos de enjambre que alcanza. Solo se ve: caen donde estaban,
## porque moverlos de verdad cambiaría el equilibrio.
const SEGUNDOS_LANZADO := 0.5
const METROS_LANZADO := 0.75
const RADIO_LANZAR := 1.1
## Cuerpos que pueden caer a la vez antes de calcularlos con menos detalle.
const CUERPOS_CON_DETALLE := 16
const SEGUNDOS_GOLPE := 0.35
## Desde que empieza el ataque: cuándo sale el proyectil de los que atacan de lejos y cuándo llega.
const SEGUNDOS_SUELTA := 0.2
const SEGUNDOS_PROYECTIL := 0.42
const ALTO_SALTO := 1.4
## Lo que se ladea al recibir un golpe quien está a medio atacar o a medio hacer una habilidad: segundos y grados.
const SEGUNDOS_SACUDIDA := 0.3
const GRADOS_SACUDIDA := 13.0
## Un golpe cuenta como de lado si llega a más de estos grados de donde mira, y por la espalda si se pasa de los otros.
const GRADOS_DE_LADO := 50.0
const GRADOS_DE_ESPALDA := 130.0
const REACCIONES: Array[String] = ["golpe", "golpe_atras", "golpe_izquierda", "golpe_derecha"]
const HABILIDADES: Array[String] = ["habilidad", "tenaza"]
## Parte de la animación de habilidad que un ataque no puede cortar.
const HABILIDAD_ENTERA := 0.6
## Lo que tarda en verse un golpe normal.
const SEGUNDOS_DE_GOLPE := float(Combate.PASOS_DE_GOLPE) / Combate.PASOS_POR_SEGUNDO
## Mientras espera a que empiece el combate, segundos entre un gesto y el siguiente de cada bicho.
const ENTRE_GESTOS := Vector2(6.0, 18.0)
## Al ganar no empiezan todos a la vez, y lo repiten mientras se mira el resumen.
const TARDA_EN_CELEBRAR := 0.45
const ENTRE_CELEBRACIONES := Vector2(1.5, 5.0)
## De qué hueso sale la seda en cada ataque de la araña.
const HILERAS := {"atacar": "abdomen", "atacar2": "hand.R", "atacar3": "head"}
const MANOS_DE_LA_RED: Array[String] = ["hand.L", "hand.R", "hand2.L", "hand2.R", "hand3.L", "hand3.R"]
const SEGUNDOS_ENTRE_BURBUJAS := 0.35
## El jefe salta al presentarse; luego, sus carreras van casi a ras de suelo.
const SALTO_DE_ENTRADA := 2.6
const SALTO_DEL_JEFE := 0.35
const BARNIZ_JEFE := Color("8f7a2e")
const BARNIZ_JEFE_ROTO := Color("6b2415")
const RABIA_JEFE := Color("ff3a12")

## Color de la señal que flota sobre un bicho afectado.
const COLOR_ATURDIDO := Color("ffd84a")
const COLOR_VENENO := Color("7be04a")
const COLOR_DEBIL := Color("b06cff")

var combate: Combate
var con_huesos := false
var marca := Marca.CIRCULO
var barras := Vida.AL_HERIR
var unidades := {}
var colores: Array[Color] = [Color("2f8dff"), Color("ff3b30")]
var triangulos_totales := 0
## Dónde se ha dibujado cada bicho en el último fotograma.
var sitios: Array[Transform3D] = []
var efectos := Efectos.new()
var hilos := Hilos.new()
## Mientras se arrastra un escuadrón, cuánto se aparta de su sitio. -1 = ninguno.
var arrastrado := -1
var desplazamiento := Vector3.ZERO
## De 0 a 1, por dónde va el salto con el que se presenta el jefe.
var salto_de_entrada := 0.0

var _materiales: Array[Dictionary] = []  # {material, bando}, para cambiar el color sin reiniciar
var _alto := PackedFloat32Array()
var _rumbo := PackedFloat32Array()
var _fase := PackedFloat32Array()
var _anda := PackedFloat32Array()
var _grupos: Array[Dictionary] = []  # versión ligera: un MultiMesh por tipo y bando
var _anillos: Array[MultiMesh] = []
var _barras: Array[MultiMesh] = []
var _senales: MultiMesh  # aturdido, envenenado o debilitado
var _proyectiles: MultiMesh
var _eventos_vistos := 0
var ataques := Ataques.new()
var _ataque_contado := PackedInt32Array()
var _caida_contada := PackedByteArray()
var _burbujas := 0.0
var _tamano_barra := PackedVector2Array()
var _bajas_hechas := PackedInt32Array()  # cuántos ha matado cada uno: se va manchando
var _manchado := PackedFloat32Array()
var _rotos: Array[ShaderMaterial] = []
var _reloj := 0.0
var _lanzado_en := PackedFloat32Array()
var _lanzado_hacia := PackedVector3Array()
var _desvio := PackedVector3Array()  # lo que se aparta de su sitio; al morir se queda como estaba
var _figuras: Array[Node3D] = []  # versión con huesos: un nodo por bicho
var _animadores: Array[AnimationPlayer] = []
var _ataque_visto := PackedInt32Array()
var _herida_vista := PackedInt32Array()
var _empujon := PackedVector3Array()  # hacia dónde lo acaban de golpear; cero si nada nuevo
var _sacudido_en := PackedFloat32Array()
var _sacudida := PackedVector3Array()  # hacia dónde se ladea, de largo 0 a 1
var _gesto_en := PackedFloat32Array()  # cuándo le toca el próximo gesto o la próxima celebración
var _celebra := PackedByteArray()  # 1 si ya sabe que ha ganado
var _frena_hasta := PackedFloat32Array()  # tras una embestida, cuándo puede volverse
var _corre := PackedByteArray()  # 1 si va a avanzar pegado al suelo en vez de saltando
var _habilidades := DatosJuego.habilidades()
var _toca_habilidad := PackedByteArray()  # 1 si debe empezar su animación de habilidad
var _golpes: Array[Dictionary] = []  # ataques cuya arma aún no ha llegado: {en, autor, a, herido}
var _cae_en := PackedFloat32Array()  # cuándo se ve caer a cada muerto: al tocarlo el arma. INF si está vivo
var _golpe_mortal: Array[Golpe] = []
var _habilidades_caidas: Array[Dictionary] = []  # dónde y cuándo cae cada habilidad, para saber qué mató a quién
var _pedazos: Array[Pedazos] = []  # null mientras el bicho está entero
var _cayendo := 0
var _cuerpos: Array[MeshInstance3D] = []
var _roturas: Array[Rotura] = []
var _materiales_rotos: Array[Array] = []  # por bicho, uno por superficie


var _piel_del_jefe: Array[ShaderMaterial] = []


func preparar(nuevo: Combate, huesos: bool) -> void:
	for hijo in get_children():
		if hijo != efectos and hijo != hilos:
			remove_child(hijo)
			hijo.queue_free()
	if efectos.get_parent() == null:
		add_child(efectos)
		add_child(hilos)
	efectos.vaciar()
	hilos.vaciar()
	_materiales.clear()
	_rotos.clear()
	_piel_del_jefe.clear()
	salto_de_entrada = 0.0
	_grupos.clear()
	_anillos.clear()
	_barras.clear()
	_figuras.clear()
	_animadores.clear()
	combate = nuevo
	ataques.empezar(combate)
	con_huesos = huesos
	triangulos_totales = 0
	var n := combate.cantidad
	_alto.resize(n)
	_rumbo.resize(n)
	_fase.resize(n)
	_anda.resize(n)
	_ataque_visto = combate.paso_ataque.duplicate()
	_herida_vista = combate.paso_herida.duplicate()
	_empujon = PackedVector3Array()
	_empujon.resize(n)
	_sacudida = PackedVector3Array()
	_sacudida.resize(n)
	_sacudido_en.resize(n)
	_sacudido_en.fill(-10.0)
	_corre = PackedByteArray()
	_corre.resize(n)
	_celebra = PackedByteArray()
	_celebra.resize(n)
	_gesto_en.resize(n)
	for i in n:
		_gesto_en[i] = _reloj + randf_range(1.0, ENTRE_GESTOS.y)
	_frena_hasta.resize(n)
	_frena_hasta.fill(0.0)
	_ataque_contado = combate.paso_ataque.duplicate()
	_caida_contada = PackedByteArray()
	_caida_contada.resize(n)
	_golpes.clear()
	_habilidades_caidas.clear()
	_cae_en.resize(n)
	_cae_en.fill(INF)
	_golpe_mortal.clear()
	_golpe_mortal.resize(n)
	_pedazos.clear()
	_cuerpos.clear()
	_roturas.clear()
	_materiales_rotos.clear()
	_toca_habilidad = PackedByteArray()
	_toca_habilidad.resize(n)
	for i in n:
		_alto[i] = Figuras.ALTURAS[combate.escuadrones[combate.escuadron[i]].tipo]
		_rumbo[i] = 0.0 if combate.bando[i] == Combate.AZUL else PI
		_fase[i] = i * 1.7
		_anda[i] = 0.0
	_tamano_barra.resize(n)
	_bajas_hechas = PackedInt32Array()
	_bajas_hechas.resize(n)
	_manchado = PackedFloat32Array()
	_manchado.resize(n)
	_lanzado_en.resize(n)
	_lanzado_en.fill(-10.0)
	_lanzado_hacia.resize(n)
	_desvio.resize(n)
	_desvio.fill(Vector3.ZERO)
	for i in n:
		_tamano_barra[i] = BARRAS[unidades[combate.escuadrones[combate.escuadron[i]].tipo].escuadron]
	_crear_anillos()
	_crear_barras()
	_crear_senales()
	_eventos_vistos = 0
	arrastrado = -1
	if huesos:
		_crear_con_huesos()
		cambiar_sangre(efectos.sangre)
	else:
		_crear_ligeros()
	actualizar(0.0, 0.0)


func _crear_anillos() -> void:
	for lado in 2:
		var plano := PlaneMesh.new()
		plano.size = Vector2.ONE
		plano.material = _nuevo_material(lado,
			preload("res://vista/foco.gdshader") if marca == Marca.FOCO else preload("res://vista/anillo.gdshader"))
		var mm := _multimalla(plano, combate.bando.count(lado), false)
		_anillos.append(mm)


func _crear_barras() -> void:
	for lado in 2:
		var plano := QuadMesh.new()
		var material := _nuevo_material(lado, preload("res://vista/barra_vida.gdshader"))
		material.render_priority = 10
		plano.material = material
		_barras.append(_multimalla(plano, combate.bando.count(lado), true))


func _crear_senales() -> void:
	var aro := TorusMesh.new()
	aro.inner_radius = 0.13
	aro.outer_radius = 0.2
	aro.rings = 12
	aro.ring_segments = 6
	aro.material = _material_de_color()
	_senales = _multimalla(aro, combate.cantidad, false, true)
	var gota := SphereMesh.new()
	gota.radius = 0.14
	gota.height = 0.28
	gota.radial_segments = 8
	gota.rings = 4
	gota.material = _material_de_color()
	_proyectiles = _multimalla(gota, combate.cantidad, false, true)


func _material_de_color() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	return material


func _barra_visible(i: int) -> bool:
	if combate.vida[i] <= 0 or barras == Vida.ESCUADRON or i == combate.jefe:  # La del jefe va arriba, en Barras.
		return false
	return barras == Vida.SIEMPRE or combate.vida[i] < combate.vida_maxima[i] \
		or _tamano_barra[i] == BARRAS.solitario


func _crear_ligeros() -> void:
	var por_clave := {}
	for i in combate.cantidad:
		var tipo: String = combate.escuadrones[combate.escuadron[i]].tipo
		var clave := "%s/%d" % [tipo, combate.bando[i]]
		if not por_clave.has(clave):
			por_clave[clave] = {"tipo": tipo, "bando": combate.bando[i], "bichos": PackedInt32Array()}
		por_clave[clave].bichos.append(i)
	for grupo: Dictionary in por_clave.values():
		var malla := Figuras.ligera(grupo.tipo)
		var mm := _multimalla(malla, grupo.bichos.size(), true)
		var nodo: MultiMeshInstance3D = get_child(-1)
		nodo.material_override = _material_cuerpo(grupo.bando,
			preload("res://vista/bicho.gdshader"), preload("res://vista/contorno.gdshader"))
		triangulos_totales += Figuras.triangulos(malla) * grupo.bichos.size()
		grupo.multimalla = mm
		_grupos.append(grupo)


func _crear_con_huesos() -> void:
	var materiales: Array[ShaderMaterial] = []
	for lado in 2:
		materiales.append(_material_cuerpo(lado,
			preload("res://vista/bicho_estilizado.gdshader") if Estilizado.activo else preload("res://vista/bicho_huesos.gdshader"),
			preload("res://vista/contorno_huesos.gdshader")))
		materiales[lado].set_shader_parameter("con_texturas", false)
	var rotos: Array[ShaderMaterial] = []
	for lado in 2:
		rotos.append(_nuevo_material(lado, _sombreador_roto(Estilizado.activo)))
		rotos[lado].set_shader_parameter("con_texturas", false)
		_rotos.append(rotos[lado])
	var animaciones := Animaciones.crear()
	var materiales_modelo := {}
	for i in combate.cantidad:
		var tipo: String = combate.escuadrones[combate.escuadron[i]].tipo
		if Modelos.escena(tipo) != null:
			_crear_modelo(i, tipo, materiales_modelo)
			continue
		var malla := Figuras.con_huesos(combate.escuadrones[combate.escuadron[i]].tipo)
		var figura := Node3D.new()
		add_child(figura)
		var esqueleto := Skeleton3D.new()
		esqueleto.name = "Esqueleto"
		for h in Figuras.HUESOS:
			var indice := esqueleto.add_bone(h[0])
			if h[1] != "":
				esqueleto.set_bone_parent(indice, esqueleto.find_bone(h[1]))
			esqueleto.set_bone_rest(indice, Transform3D(Basis.IDENTITY, h[2]))
		esqueleto.reset_bone_poses()
		figura.add_child(esqueleto)
		var cuerpo := MeshInstance3D.new()
		cuerpo.mesh = malla
		cuerpo.material_override = materiales[combate.bando[i]]
		cuerpo.skin = esqueleto.create_skin_from_rest_transforms()
		esqueleto.add_child(cuerpo)
		cuerpo.skeleton = NodePath("..")
		_poder_romper(tipo, cuerpo, esqueleto, [false], [rotos[combate.bando[i]]])
		var animador := AnimationPlayer.new()
		# Los demás tipos solo usan estas figuras si les falta su modelo.
		animador.add_animation_library("", animaciones.get(tipo, animaciones.hormiga_soldado))
		figura.add_child(animador)
		animador.root_node = NodePath("..")
		animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		Golpe.medir(tipo, figura, animador, esqueleto, _roturas[i])
		animador.play("esperar")
		animador.seek(fmod(i * 0.37, 1.0))
		_figuras.append(figura)
		_animadores.append(animador)
		triangulos_totales += Figuras.triangulos(malla)


func _sombreador_roto(estilizado: bool) -> Shader:
	return preload("res://vista/bicho_roto_estilizado.gdshader") if estilizado else preload("res://vista/bicho_roto.gdshader")


func _poder_romper(tipo: String, cuerpo: MeshInstance3D, esqueleto: Skeleton3D, es_ala: Array[bool], rotos: Array[Material]) -> void:
	_cuerpos.append(cuerpo)
	_roturas.append(Rotura.de(tipo, cuerpo, esqueleto, es_ala))
	_materiales_rotos.append(rotos)
	_pedazos.append(null)


func _crear_modelo(i: int, tipo: String, materiales: Dictionary) -> void:
	var figura := Node3D.new()
	add_child(figura)
	var modelo := Modelos.crear(tipo)
	figura.add_child(modelo)
	for malla: MeshInstance3D in Modelos.mallas_de(modelo):
		var alas: Array[bool] = []
		var rotos: Array[Material] = []
		for s in malla.mesh.get_surface_count():
			var original: BaseMaterial3D = malla.mesh.surface_get_material(s)
			var clave := [original, combate.bando[i], i == combate.jefe]
			var es_ala := original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			if not materiales.has(clave):
				var material := _material_cuerpo(combate.bando[i],
					preload("res://vista/bicho_ala.gdshader") if es_ala else preload("res://vista/bicho_modelo.gdshader"),
					preload("res://vista/contorno_huesos.gdshader"))
				if es_ala:
					material.next_pass = null  # El contorno rodearía cada ala entera.
				material.set_shader_parameter("foco", 0.2 if marca == Marca.FOCO else 0.0)
				if material.next_pass != null:
					(material.next_pass as ShaderMaterial).set_shader_parameter("grosor", 0.022)
				material.set_shader_parameter("textura_color", original.albedo_texture)
				material.set_shader_parameter("textura_normal", original.normal_texture)
				material.set_shader_parameter("textura_rugosidad", original.roughness_texture)
				var pintura := Estilizado.pintura(tipo)
				if pintura != null and not es_ala:
					material.shader = preload("res://vista/bicho_estilizado.gdshader")
					material.set_shader_parameter("textura_color", pintura)
				elif pintura != null:
					material.set_shader_parameter("viveza", 1.0)
				materiales[clave] = material
				if i == combate.jefe and not es_ala and Modelos.es_prestado(tipo):
					material.set_shader_parameter("barniz", BARNIZ_JEFE)
					material.set_shader_parameter("barnizado", 0.6)
					_piel_del_jefe.append(material)
					var cuerno := StandardMaterial3D.new()
					cuerno.albedo_color = Color("9a7636") if Estilizado.activo else Color("3a3018")
					cuerno.roughness = 0.35
					if material.next_pass != null:
						cuerno.next_pass = material.next_pass
					Modelos.poner_cuerno(modelo, cuerno)
				var roto := material
				if not es_ala:
					roto = _nuevo_material(combate.bando[i], _sombreador_roto(pintura != null))
					_rotos.append(roto)
					for textura: String in ["textura_color", "textura_normal", "textura_rugosidad"]:
						roto.set_shader_parameter(textura, material.get_shader_parameter(textura))
				materiales[clave + ["roto"]] = roto
			malla.set_surface_override_material(s, materiales[clave])
			alas.append(es_ala)
			rotos.append(materiales[clave + ["roto"]])
			triangulos_totales += malla.mesh.surface_get_array_index_len(s) / 3
		_poder_romper(tipo, malla, malla.get_node(malla.skeleton), alas, rotos)
	var animador := Modelos.animador_de(modelo)
	animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	Golpe.medir(tipo, figura, animador, _cuerpos[i].get_node(_cuerpos[i].skeleton), _roturas[i])
	animador.play("esperar")
	animador.seek(fmod(i * 0.37, 1.0))
	_figuras.append(figura)
	_animadores.append(animador)


func _multimalla(malla: Mesh, cuantos: int, con_datos: bool, con_color := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = con_datos
	mm.use_colors = con_color
	mm.mesh = malla
	mm.instance_count = cuantos
	mm.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 6, 20))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	add_child(nodo)
	return mm


func _nuevo_material(lado: int, sombreador: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = sombreador
	material.set_shader_parameter("color_bando", colores[lado])
	_materiales.append({"material": material, "bando": lado})
	return material


func _material_cuerpo(lado: int, sombreador: Shader, contorno: Shader) -> ShaderMaterial:
	var material := _nuevo_material(lado, sombreador)
	material.set_shader_parameter("tinte", 0.6 if marca == Marca.TENIDO else 0.0)
	material.set_shader_parameter("foco", 0.55 if marca == Marca.FOCO else 0.0)
	if marca == Marca.CONTORNO:
		material.next_pass = _nuevo_material(lado, contorno)
	return material


func cambiar_color(lado: int, color: Color) -> void:
	colores[lado] = color
	for m in _materiales:
		if m.bando == lado:
			m.material.set_shader_parameter("color_bando", color)


func cambiar_sangre(cual: Efectos.Sangre) -> void:
	efectos.sangre = cual
	for m in _materiales:
		m.material.set_shader_parameter("sangre", Efectos.COLOR_SANGRE[cual].darkened(0.25))
	for roto in _rotos:
		roto.set_shader_parameter("carne", Efectos.COLOR_CARNE[cual])
	_manchado.fill(0.0)
	for cuerpo in _cuerpos:
		cuerpo.set_instance_shader_parameter("manchado", 0.0)


## Se mancha con su sangre, según lo herido que esté, y con la de los que mata.
func _manchar(i: int) -> void:
	if not con_huesos or efectos.sangre == Efectos.Sangre.NINGUNA:
		return
	var herido := 1.0 - float(combate.vida[i]) / combate.vida_maxima[i]
	var cuanto := clampf(maxf(0.0, herido - 0.2) * 0.75 + _bajas_hechas[i] * 0.1, 0.0, 0.6)
	if absf(cuanto - _manchado[i]) > 0.03:
		_manchado[i] = cuanto
		_cuerpos[i].set_instance_shader_parameter("manchado", cuanto)


## entre_pasos (0-1): cuánto falta para el siguiente paso del combate, para que el movimiento sea suave.
func actualizar(delta: float, entre_pasos: float) -> void:
	if combate == null:
		return
	var transformadas: Array[Transform3D] = []
	transformadas.resize(combate.cantidad)
	var golpes := PackedFloat32Array()
	golpes.resize(combate.cantidad)
	var usados: Array[int] = [0, 0]
	var ahora := combate.paso - 1 + entre_pasos
	_reloj += delta

	for i in combate.cantidad:
		var antes := Vector3(combate.x_antes[i], 0, combate.y_antes[i]) / 1000.0
		var despues := Vector3(combate.x[i], 0, combate.y[i]) / 1000.0
		var sitio := antes.lerp(despues, entre_pasos)
		var vivo := combate.vida[i] > 0
		if combate.escuadron[i] == arrastrado:
			sitio += desplazamiento
		var falta_salto := combate.salto_hasta[i] - ahora
		if vivo and falta_salto > 0.0 and falta_salto <= Combate.PASOS_SALTO:
			if not _corre[i]:
				sitio.y = sin(falta_salto / Combate.PASOS_SALTO * PI) * (SALTO_DEL_JEFE if i == combate.jefe else ALTO_SALTO)
		elif falta_salto <= 0.0:
			_corre[i] = 0
		if i == combate.jefe:
			sitio.y += sin(salto_de_entrada * PI) * SALTO_DE_ENTRADA
			if combate.cambiando():
				sitio.x += sin(ahora * 9.0) * 0.06  # Tiembla mientras se le rompe el caparazón.
		var metros := antes.distance_to(despues) * Combate.PASOS_POR_SEGUNDO

		if vivo and combate.objetivo[i] >= 0:
			var o := combate.objetivo[i]
			var hacia := Vector3(combate.x[o], 0, combate.y[o]) / 1000.0 - despues
			var gira := 10.0
			if _corre[i] and metros > 0.0:
				# En una embestida mira hacia donde corre, aunque ya haya dejado atrás a su rival.
				hacia = despues - antes
				gira = 25.0
				_frena_hasta[i] = _reloj + 0.2
			elif _reloj < _frena_hasta[i]:
				gira = 0.0  # Frena de frente antes de volverse.
			_rumbo[i] = lerp_angle(_rumbo[i], atan2(-hacia.x, -hacia.z), minf(1.0, delta * gira))
		var andando := vivo and metros > 0.6 and combate.ganador == Combate.EN_CURSO
		_anda[i] = move_toward(_anda[i], 1.0 if andando else 0.0, delta * 6.0)
		_fase[i] += delta * (2.0 + _anda[i] * 5.0 * maxf(metros, 1.0) / _alto[i])
		var desde_golpe := (ahora - combate.paso_ataque[i]) / Combate.PASOS_POR_SEGUNDO
		if vivo and desde_golpe >= 0.0 and desde_golpe < SEGUNDOS_GOLPE:
			golpes[i] = sin(desde_golpe / SEGUNDOS_GOLPE * PI)

		var base := Basis(Vector3.UP, _rumbo[i])
		var escala := _alto[i]
		if vivo:
			var vuelo := (_reloj - _lanzado_en[i]) / SEGUNDOS_LANZADO
			var lejos := sin(vuelo * PI) if vuelo < 1.0 else 0.0
			var hacia := _lanzado_hacia[i]
			_desvio[i] = (hacia * METROS_LANZADO + Vector3.UP * 0.8) * lejos
			if lejos > 0.0:
				base = Basis(Vector3.UP.cross(hacia).normalized(), lejos * 1.1) * base
			var sacudido := (_reloj - _sacudido_en[i]) / SEGUNDOS_SACUDIDA
			if sacudido < 1.0:
				# Sube de golpe y vuelve despacio.
				var cuanto := sin(pow(sacudido, 0.5) * PI) * deg_to_rad(GRADOS_SACUDIDA)
				var va := _sacudida[i]
				base = Basis(Vector3.UP.cross(va).normalized(), cuanto * va.length()) * base
		sitio += _desvio[i]
		transformadas[i] = Transform3D(base.scaled(Vector3.ONE * escala), sitio)

		var lado := combate.bando[i]
		var ancho := combate.radio[i] * (4.6 if marca == Marca.FOCO else 2.5) / 1000.0 if vivo else 0.0001
		_anillos[lado].set_instance_transform(usados[lado],
			Transform3D(Basis.from_scale(Vector3(ancho, 1, ancho)), sitio + Vector3(0, 0.02 + i * 0.0001, 0)))
		var tamano := _tamano_barra[i] if _barra_visible(i) else Vector2.ZERO
		_barras[lado].set_instance_transform(usados[lado],
			Transform3D(Basis.IDENTITY, sitio + Vector3(0, _alto[i] * 1.12, 0)))
		_barras[lado].set_instance_custom_data(usados[lado],
			Color(float(combate.vida[i]) / combate.vida_maxima[i], tamano.x, tamano.y))
		usados[lado] += 1
		_senalar(i, sitio, vivo)
		_disparar(i, sitio, ahora)

	sitios = transformadas
	efectos.avanzar(delta)
	hilos.avanzar(delta)
	ataques.elegir(_animadores)
	_contar_novedades(delta)
	if con_huesos:
		_mover_figuras(transformadas, delta)
	else:
		for grupo in _grupos:
			var mm: MultiMesh = grupo.multimalla
			var k := 0
			for i: int in grupo.bichos:
				mm.set_instance_transform(k, transformadas[i])
				mm.set_instance_custom_data(k, Color(fmod(_fase[i], TAU * 2.0), _anda[i], golpes[i],
					0.0 if combate.vida[i] > 0 else maxf(_desde_muerte(i, ahora), 0.001)))
				k += 1


func _desde_muerte(i: int, ahora: float) -> float:
	return (ahora - combate.paso_muerte[i]) / Combate.PASOS_POR_SEGUNDO


func _senalar(i: int, sitio: Vector3, vivo: bool) -> void:
	var color := Color.BLACK
	if vivo and combate.tiene(i, Combate.Estado.ATURDIR):
		color = COLOR_ATURDIDO
	elif vivo and combate.paso <= combate.veneno_hasta[i]:
		color = COLOR_VENENO
	elif vivo and combate.tiene(i, Combate.Estado.DEBILITAR):
		color = COLOR_DEBIL
	var escala := 0.0001 if color == Color.BLACK else 0.6 + _alto[i] * 0.35
	_senales.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * escala), sitio + Vector3(0, _alto[i] * 1.03, 0)))
	_senales.set_instance_color(i, color)


## Los que atacan de lejos lanzan una gota. El daño ya está hecho; esto es solo lo que se ve.
func _disparar(i: int, sitio: Vector3, ahora: float) -> void:
	var t := ((ahora - combate.paso_ataque[i]) / Combate.PASOS_POR_SEGUNDO - SEGUNDOS_SUELTA) / (SEGUNDOS_PROYECTIL - SEGUNDOS_SUELTA)
	var o := combate.objetivo[i]
	var escala := 0.0001
	var donde := sitio
	var tipo: String = combate.escuadrones[combate.escuadron[i]].tipo
	if t >= 0.0 and t < 1.0 and o >= 0 and unidades[tipo].alcance > 2000 and tipo != "arana_tejedora":  # La seda va en Hilos.
		escala = 1.0
		donde = (sitio + Vector3(0, _alto[i] * 0.6, 0)).lerp(
			Vector3(combate.x[o], 0, combate.y[o]) / 1000.0 + Vector3(0, _alto[o] * 0.5, 0), t)
		donde.y += sin(t * PI) * 0.5
	_proyectiles.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * escala), donde))
	_proyectiles.set_instance_color(i, Color("ff9a2e"))


## Un hilo de seda desde un hueso de la araña hasta el cuerpo del rival.
func _tirar_hilo(i: int, hueso: String, o: int, sale: float, llega: float) -> void:
	var esqueleto: Skeleton3D = null
	var n := -1
	if con_huesos:
		esqueleto = _cuerpos[i].get_node(_cuerpos[i].skeleton)
		n = esqueleto.find_bone(hueso)
		if n < 0:  # La araña estilizada tiene dos pares de manos; la realista, tres.
			n = esqueleto.find_bone(hueso.replace("3", "2"))
	var a_un_lado := Vector3(randf_range(-0.15, 0.15), randf_range(0.4, 0.62), randf_range(-0.15, 0.15)) * _alto[o]
	hilos.lanzar(func() -> Vector3:
			if n < 0:
				return _sitio(i) + Vector3(0, _alto[i] * 0.6, 0)
			return esqueleto.global_transform * esqueleto.get_bone_global_pose(n).origin,
		func() -> Vector3: return (_figuras[o].position if con_huesos else _sitio(o)) + a_un_lado, sale, llega)


## Avisa de lo que ha pasado desde el fotograma anterior y le pone su efecto.
func _contar_novedades(delta: float) -> void:
	_burbujas += delta
	var toca_burbuja := _burbujas >= SEGUNDOS_ENTRE_BURBUJAS
	if toca_burbuja:
		_burbujas = 0.0
	while _eventos_vistos < combate.eventos.size():
		var nuevo := combate.eventos[_eventos_vistos]
		_eventos_vistos += 1
		_adornar(nuevo)
		evento.emit(nuevo)
	for i in combate.cantidad:
		if combate.paso_ataque[i] != _ataque_contado[i]:
			_ataque_contado[i] = combate.paso_ataque[i]
			var o := combate.objetivo[i]
			if o >= 0:
				# Si lo ha esquivado o parado con el escudo, no hay herida.
				_golpes.append({"en": _reloj + _tarda(i), "autor": i, "a": o, "herido": combate.paso_herida[o] >= combate.paso_ataque[i]})
				if combate.escuadrones[combate.escuadron[i]].tipo == "arana_tejedora":
					_tirar_hilo(i, HILERAS[ataques.animacion(i)], o, SEGUNDOS_SUELTA, SEGUNDOS_PROYECTIL)
		if combate.vida[i] > 0:
			_caida_contada[i] = 0  # Una hormiga puede volver.
			_cae_en[i] = INF
			if toca_burbuja and combate.paso <= combate.veneno_hasta[i]:
				efectos.burbuja_de_veneno(_sitio(i), _alto[i])
			_manchar(i)
			if toca_burbuja and combate.vida[i] * 100 < combate.vida_maxima[i] * 35 and randf() < 0.5:
				efectos.gotear(_sitio(i), _alto[i])
		elif not _caida_contada[i]:
			_caida_contada[i] = 1
			_preparar_caida(i)
	for i in combate.cantidad:
		if combate.paso_herida[i] != _herida_vista[i]:
			_herida_vista[i] = combate.paso_herida[i]
			_herida_sin_golpe(i)
	var esperan: Array[Dictionary] = []
	for golpe in _golpes:
		if golpe.en <= _reloj:
			_golpear(golpe.autor, golpe.a, golpe.herido)
		else:
			esperan.append(golpe)
	_golpes = esperan
	for i in combate.cantidad:
		if _cae_en[i] <= _reloj and _caida_contada[i] == 1:
			_caida_contada[i] = 2
			efectos.caida(_sitio(i) + _desvio[i], _alto[i], _golpe_mortal[i])
			if combate.paso_muerte[i] <= combate.veneno_hasta[i]:
				efectos.veneno_derramado(_sitio(i) + _desvio[i], _alto[i])
			caida.emit(i)


## Segundos desde que un bicho empieza su ataque hasta que el arma, o lo que lanza, toca al rival.
func _tarda(i: int) -> float:
	var tipo: String = combate.escuadrones[combate.escuadron[i]].tipo
	if unidades[tipo].alcance > 2000:
		return SEGUNDOS_PROYECTIL
	return _arma(i).cuando if con_huesos else 0.05


func _arma(i: int) -> Golpe.Arma:
	return Golpe.arma_de(combate.escuadrones[combate.escuadron[i]].tipo, ataques.animacion(i))


## Averigua qué ha matado a un bicho y por dónde le ha dado, y espera a que el arma llegue para que caiga.
func _preparar_caida(i: int) -> void:
	var golpe := Golpe.new()
	_golpe_mortal[i] = golpe
	_cae_en[i] = _reloj
	var aqui := _sitio(i) + _desvio[i]
	golpe.sitio = aqui + Vector3(0, _alto[i] * 0.6, 0)
	golpe.hacia = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	if combate.paso_muerte[i] < combate.paso - 1:
		return
	for h in _habilidades_caidas:
		if combate.paso_muerte[i] < h.desde - 1 or combate.paso_muerte[i] > h.paso + 1 or h.bando == combate.bando[i]:
			continue
		var cerca := Geometry3D.get_closest_point_to_segment(aqui, h.a, h.hasta)
		if cerca.distance_to(aqui) > h.radio + combate.radio[i] / 1000.0:
			continue
		var desde: Vector3 = h.a if h.clase == Golpe.Clase.EXPLOSION else h.de
		var va := Vector3(aqui.x - desde.x, 0, aqui.z - desde.z)
		_tocar(i, h.clase, h.alto / _alto[i], va.normalized() if va.length() > 0.05 else golpe.hacia, 0.6, randf_range(-0.2, 0.2))
		_contar_baja(_autor(i))
		return
	var autor := _autor(i)
	if autor < 0:
		return
	_contar_baja(autor)
	if combate.paso_ataque[autor] < combate.paso_muerte[i] - 1:
		return  # Lo ha rematado el veneno.
	var tipo: String = combate.escuadrones[combate.escuadron[autor]].tipo
	var clase: Golpe.Clase = Golpe.DE_ATAQUE.get(ataques.estilo(autor), Golpe.Clase.CONTUNDENTE)
	var va := (aqui - _sitio(autor)).normalized()
	_cae_en[i] = _reloj + _tarda(autor)
	if clase == Golpe.Clase.EXPLOSION and combate.objetivo[autor] != i:
		va = (aqui - _sitio(combate.objetivo[autor])).normalized()
	if unidades[tipo].alcance > 2000 or not con_huesos:
		_tocar(i, clase, _alto[autor] / _alto[i], va, randf_range(0.45, 0.8), randf_range(-0.25, 0.25))
		return
	# Un arma de verdad: pasa por donde la lleva la animación de quien ataca.
	var arma := _arma(autor)
	var base := Basis(Vector3.UP, atan2(-va.x, -va.z))
	var punta := base * arma.sitio * _alto[autor]
	_tocar(i, clase, _alto[autor] / _alto[i], va, punta.y / _alto[i], punta.dot(va.cross(Vector3.UP)) / _alto[i])
	golpe.hacia = (base * arma.hacia + va * 0.35).normalized()
	golpe.filo = base * arma.filo


## va: de quien pega a quien recibe. altura y a_un_lado: dónde le da, en partes de su alto. Nunca dos veces igual.
func _tocar(i: int, clase: Golpe.Clase, poder: float, va: Vector3, altura: float, a_un_lado: float) -> void:
	var golpe := _golpe_mortal[i]
	golpe.clase = clase
	golpe.poder = poder
	golpe.hacia = va
	var lado := va.cross(Vector3.UP)
	golpe.filo = (lado + Vector3(0, randf_range(-0.7, 0.7), 0)).normalized()
	if clase == Golpe.Clase.EXPLOSION:
		golpe.sitio = _sitio(i) + _desvio[i] - va * _alto[i] * 0.45 + Vector3(0, 0.1, 0)
		return
	golpe.sitio = _sitio(i) + _desvio[i] + (lado * (clampf(a_un_lado, -0.25, 0.25) + randf_range(-0.12, 0.12)) - va * 0.08
		+ Vector3.UP * clampf(clampf(altura, 0.35, 0.75) + randf_range(-0.15, 0.08), 0.25, 0.8)) * _alto[i]


func _contar_baja(autor: int) -> void:
	if autor >= 0:
		_bajas_hechas[autor] += 1


func _sitio(i: int) -> Vector3:
	return Vector3(combate.x[i], 0, combate.y[i]) / 1000.0


func _golpear(i: int, o: int, herido: bool) -> void:
	var tipo: String = combate.escuadrones[combate.escuadron[i]].tipo
	var de := _sitio(i)
	var a := _sitio(o)
	var hacia := (a - de).normalized()
	# Da en la cara que mira al atacante, a la altura del más bajo de los dos.
	var donde := a - hacia * combate.radio[o] / 1000.0 * 0.7 + Vector3(0, minf(_alto[i] * 0.7, _alto[o] * 0.6), 0)
	efectos.golpe(ataques.estilo(i), donde, hacia)
	if herido:
		_empujar(o, hacia, _alto[i] / _alto[o])
		var sale := hacia
		if con_huesos and unidades[tipo].alcance <= 2000:
			sale = Basis(Vector3.UP, atan2(-hacia.x, -hacia.z)) * _arma(i).hacia * Vector3(1, 0.3, 1)
		efectos.sangrar(donde, (sale + Vector3.UP * 0.2).normalized(), Efectos.SANGRE_DE_GOLPE.get(ataques.estilo(i), 0.0))
	if unidades[tipo].escuadron == "solitario":
		_lanzar_enjambre(i, a, hacia)
	ataque.emit(i, o)


## Le han dado: en cuanto pueda, reacciona hacia donde lo empuja el golpe. fuerza: 1 si quien pega es de su tamaño.
func _empujar(i: int, hacia: Vector3, fuerza := 1.0) -> void:
	hacia.y = 0.0
	if hacia.length() < 0.01:
		return
	_empujon[i] = hacia.normalized() * clampf(fuerza, 0.25, 1.4)


## Una herida que no viene del ataque de nadie contra él: una habilidad o lo que salpica a los de al lado. El veneno no empuja.
func _herida_sin_golpe(i: int) -> void:
	var cuando := combate.paso_herida[i]
	for golpe in _golpes:
		if golpe.a == i and golpe.herido and absi(combate.paso_ataque[golpe.autor] - cuando) <= 1:
			return
	var aqui := _sitio(i)
	for h in _habilidades_caidas:
		if cuando < h.desde - 1 or cuando > h.paso + 1 or h.bando == combate.bando[i]:
			continue
		if Geometry3D.get_closest_point_to_segment(aqui, h.a, h.hasta).distance_to(aqui) <= h.radio + combate.radio[i] / 1000.0:
			_empujar(i, aqui - (h.a if h.clase == Golpe.Clase.EXPLOSION else h.de), h.alto / _alto[i])
			return
	for j in combate.cantidad:
		var o := combate.objetivo[j]
		if combate.bando[j] != combate.bando[i] and o >= 0 and o != i and absi(combate.paso_ataque[j] - cuando) <= 1 \
				and _sitio(o).distance_to(aqui) < 2.5:
			_empujar(i, aqui - _sitio(o), 0.7)
			return


## La animación de recibir un golpe que empuja hacia ahí, según hacia dónde mira.
func _reaccion(i: int, hacia: Vector3) -> String:
	var suyo := Basis(Vector3.UP, -_rumbo[i]) * -hacia  # De dónde viene, visto por él: -z es delante y +x, su derecha.
	var angulo := rad_to_deg(atan2(suyo.x, -suyo.z))
	if absf(angulo) < GRADOS_DE_LADO:
		return "golpe"
	if absf(angulo) > GRADOS_DE_ESPALDA:
		return "golpe_atras"
	return "golpe_derecha" if angulo > 0.0 else "golpe_izquierda"


func _lanzar_enjambre(autor: int, donde: Vector3, hacia: Vector3) -> void:
	for j in combate.cantidad:
		if combate.bando[j] == combate.bando[autor] or _reloj - _lanzado_en[j] < SEGUNDOS_LANZADO * 1.5 \
				or unidades[combate.escuadrones[combate.escuadron[j]].tipo].escuadron != "enjambre":
			continue
		var aparte := _sitio(j) - donde
		if aparte.length() < RADIO_LANZAR:
			_lanzado_en[j] = _reloj
			_lanzado_hacia[j] = (hacia + aparte * 0.8).normalized()


## Dónde ha caído el último, para acercar la cámara. Vector3.INF si no ha muerto nadie en el último paso.
func ultima_baja() -> Vector3:
	for i in combate.cantidad:
		if combate.vida[i] <= 0 and combate.paso_muerte[i] >= combate.paso - 1:
			return _sitio(i)
	return Vector3.INF


func _adornar(nuevo: Dictionary) -> void:
	var quien := combate.escuadrones[nuevo.escuadron]
	var donde := Vector3(nuevo.x, 0, nuevo.y) / 1000.0
	var color := colores[quien.bando].lightened(0.35)
	if nuevo.que == "cambio":
		_romper_caparazon()
	if nuevo.que != "habilidad":
		if nuevo.que == "acido":
			_habilidades_caidas.append({"clase": Golpe.Clase.EXPLOSION, "bando": quien.bando, "de": donde, "a": donde, "hasta": donde,
				"radio": nuevo.radio / 1000.0, "alto": 1.0, "paso": nuevo.paso, "desde": nuevo.paso})
		efectos.suceso(nuevo.que, donde, nuevo.radio / 1000.0, color)
		return
	for i: int in combate.miembros(quien):
		if combate.paso_habilidad[i] != nuevo.paso:
			continue
		_toca_habilidad[i] = 1
		_corre[i] = int(quien.habilidad in ["embestida", "estampida"])
	var suyos := _sitios_vivos(nuevo.escuadron)
	if suyos.is_empty():
		return
	# El que la recibe es el rival vivo más cercano a donde cae.
	var rival := -1
	for i in combate.cantidad:
		if combate.vida[i] > 0 and combate.bando[i] != quien.bando \
				and (rival < 0 or _sitio(i).distance_squared_to(donde) < _sitio(rival).distance_squared_to(donde)):
			rival = i
	var rivales: Array[Vector3] = []
	if rival >= 0:
		rivales = _sitios_vivos(combate.escuadron[rival])
	# Cuándo le llega: con el gesto o al caer del salto. El primero de una embestida, casi al momento.
	var gesto: int = _habilidades[quien.habilidad].gesto
	var llega := float(gesto) / Combate.PASOS_POR_SEGUNDO
	if Golpe.DE_HABILIDAD.has(quien.habilidad):
		# Las embestidas dan a todo lo que pillan por el camino.
		var recorre := Vector3.ZERO
		if quien.habilidad == "embestida":
			recorre = (donde - suyos[0]).normalized() * 4.5
		elif quien.habilidad == "estampida":
			recorre = donde - suyos[0]
		_habilidades_caidas.append({"clase": Golpe.DE_HABILIDAD[quien.habilidad], "bando": quien.bando, "de": suyos[0],
			"a": suyos[0] if recorre != Vector3.ZERO else donde, "hasta": suyos[0] + recorre if recorre != Vector3.ZERO else donde,
			"radio": maxf(nuevo.radio / 1000.0, 0.7), "alto": _alto[quien.primero],
			"paso": nuevo.paso + gesto, "desde": nuevo.paso + (1 if recorre != Vector3.ZERO else gesto)})
	if quien.habilidad == "red" and rival >= 0:
		var k := 0
		for o: int in combate.miembros(combate.escuadrones[combate.escuadron[rival]]):
			if combate.vida[o] > 0:
				var de: int = combate.miembros(quien).filter(func(i: int) -> bool: return combate.vida[i] > 0)[k % suyos.size()]
				_tirar_hilo(de, MANOS_DE_LA_RED[k % MANOS_DE_LA_RED.size()], o, 0.1, llega - 0.1 + 0.02 * k)
				k += 1
	efectos.habilidad(quien.habilidad, suyos[0], donde, nuevo.radio / 1000.0, color, suyos, rivales, llega)
	if rival >= 0 and Efectos.SANGRE_DE_HABILIDAD.has(quien.habilidad):
		efectos.sangrar(donde + Vector3(0, _alto[rival] * 0.55, 0), (donde - suyos[0]).normalized(),
			Efectos.SANGRE_DE_HABILIDAD[quien.habilidad], llega)


## La segunda mitad del titán: pierde los élitros y se pone al rojo.
func _romper_caparazon() -> void:
	for material in _piel_del_jefe:
		material.set_shader_parameter("barniz", BARNIZ_JEFE_ROTO)
		material.set_shader_parameter("rabia", RABIA_JEFE)
	if not con_huesos:
		return
	var esqueletos := _figuras[combate.jefe].find_children("*", "Skeleton3D", true, false)
	var esqueleto: Skeleton3D = esqueletos[0]
	# La animación vuelve a poner cada hueso en su sitio, así que se encogen justo después de ella.
	_animadores[combate.jefe].mixer_applied.connect(func() -> void:
		for hueso: String in ["elytron.L", "elytron.R"]:
			var n := esqueleto.find_bone(hueso)
			if n >= 0:
				esqueleto.set_bone_pose_scale(n, Vector3.ONE * 0.001))


func _sitios_vivos(e: int) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for i: int in combate.miembros(combate.escuadrones[e]):
		if combate.vida[i] > 0:
			lista.append(_sitio(i))
	return lista


func _mover_figuras(transformadas: Array[Transform3D], delta: float) -> void:
	var cayendo := 0
	for i in _figuras.size():
		_figuras[i].transform = transformadas[i]
		if combate.vida[i] > 0:
			_animar(i, _animadores[i])
		if combate.vida[i] > 0 or _cae_en[i] > _reloj:
			# Con el reloj del juego: así las animaciones también van a cámara lenta, y el arma llega cuando debe.
			_animadores[i].advance(delta)
			continue
		if _pedazos[i] == null:
			_igualar_barniz(i)
			_animadores[i].active = false
			_pedazos[i] = Pedazos.new(_cuerpos[i], _cuerpos[i].get_node(_cuerpos[i].skeleton), _roturas[i],
				_materiales_rotos[i], _golpe_mortal[i], _alto[i])
			_pedazos[i].choca.connect(efectos.trozo_al_suelo)
			_pedazos[i].chorrea.connect(efectos.chorro_de_sangre)
			_pedazos[i].arrastra.connect(efectos.rastro)
			_pedazos[i].encharca.connect(efectos.charco_de_herida)
			if efectos.sangre != Efectos.Sangre.NINGUNA:
				_cuerpos[i].set_instance_shader_parameter("manchado", 0.38)
		cayendo += int(not _pedazos[i]._parado)
		_pedazos[i].avanzar(delta, _cayendo > CUERPOS_CON_DETALLE)
	_cayendo = cayendo


## Los jefes cambian de color durante el combate: sus restos llevan el último.
func _igualar_barniz(i: int) -> void:
	for s in _materiales_rotos[i].size():
		var entero := _cuerpos[i].get_surface_override_material(s) as ShaderMaterial
		if entero != null:
			for cual: String in ["barniz", "barnizado"]:
				_materiales_rotos[i][s].set_shader_parameter(cual, entero.get_shader_parameter(cual))
	# Lo que lleve colgado de un hueso, como el cuerno del titán, tampoco conserva el contorno.
	for sujeto in _figuras[i].find_children("*", "BoneAttachment3D", true, false):
		for pieza: MeshInstance3D in sujeto.find_children("*", "MeshInstance3D", true, false):
			if pieza.material_override != null:
				pieza.material_override.next_pass = null


## El que ha matado a un bicho: el rival que lo atacó más tarde. -1 si no hay ninguno.
func _autor(i: int) -> int:
	var autor := -1
	for j in combate.cantidad:
		if combate.objetivo[j] == i and combate.bando[j] != combate.bando[i] \
				and (autor < 0 or combate.paso_ataque[j] > combate.paso_ataque[autor]):
			autor = j
	return autor


func _animar(i: int, animador: AnimationPlayer) -> void:
	if _pedazos[i] != null:
		# Ha vuelto (sinergia de hormigas).
		_pedazos[i].recomponer()
		_pedazos[i] = null
		_manchado[i] = -1.0  # Para que se vuelva a calcular.
		animador.active = true
		animador.play("esperar")
	var haciendo := animador.current_animation
	animador.speed_scale = 0.0 if combate.tiene(i, Combate.Estado.ATURDIR) and combate.ganador == Combate.EN_CURSO else 1.0
	var ocupado := haciendo in Ataques.NOMBRES or haciendo in HABILIDADES
	if _toca_habilidad[i]:
		_toca_habilidad[i] = 0
		# El titán lleva el cuerpo de otro, así que su modelo puede traer una con el nombre de cada habilidad.
		var suya: String = combate.escuadrones[combate.escuadron[i]].habilidad
		var cual := suya if animador.has_animation(suya) else "habilidad"
		if animador.has_animation(cual):
			if haciendo == cual:
				animador.stop(true)
			animador.play(cual, 0.06, 1.0)
			return
	if combate.paso_ataque[i] != _ataque_visto[i]:
		_ataque_visto[i] = combate.paso_ataque[i]
		if haciendo not in HABILIDADES or animador.current_animation_position > animador.current_animation_length * HABILIDAD_ENTERA:
			if haciendo == ataques.animacion(i):
				animador.stop(true)
			animador.play(ataques.animacion(i), 0.1, 1.0)
			_empujon[i] = Vector3.ZERO
			return
	if _empujon[i] != Vector3.ZERO:
		var hacia := _empujon[i]
		_empujon[i] = Vector3.ZERO
		if ocupado:
			_sacudida[i] = hacia
			_sacudido_en[i] = _reloj
		else:
			var cual := _reaccion(i, hacia)
			if not animador.has_animation(cual):
				cual = "golpe"
			if haciendo == cual:
				animador.stop(true)
			animador.play(cual, 0.05, 1.0)
			return
	# Al llegar andando, el primer golpe tiene que verse entero antes de volver a mover los pies.
	var golpeando := haciendo in Ataques.NOMBRES and animador.current_animation_position < SEGUNDOS_DE_GOLPE
	if _anda[i] > 0.5 and haciendo not in HABILIDADES and not golpeando:
		var metros := Vector2(combate.x[i] - combate.x_antes[i], combate.y[i] - combate.y_antes[i]).length() / 1000.0 * Combate.PASOS_POR_SEGUNDO
		var natural := Modelos.PASO_POR_SEGUNDO * _alto[i] / Modelos.ALTO_DE_TRABAJO
		animador.play("andar", 0.12, clampf(metros / natural, 0.6, 3.0))
	elif not ocupado and haciendo not in REACCIONES:
		_descansar(i, animador, haciendo)


## Cuando no pelea: gestos propios antes de empezar y celebración si su bando ha ganado.
func _descansar(i: int, animador: AnimationPlayer, haciendo: String) -> void:
	var gana := combate.ganador == combate.bando[i]
	if gana and not _celebra[i]:
		_celebra[i] = 1
		_gesto_en[i] = _reloj + randf_range(0.0, TARDA_EN_CELEBRAR)
	var suyo := "victoria" if gana else "gesto"
	if haciendo == suyo and (gana or combate.paso == 0):
		return
	if (gana or combate.paso == 0) and _reloj >= _gesto_en[i] and combate.escuadron[i] != arrastrado and animador.has_animation(suyo):
		var cada := ENTRE_CELEBRACIONES if gana else ENTRE_GESTOS
		_gesto_en[i] = _reloj + animador.get_animation(suyo).length + randf_range(cada.x, cada.y)
		animador.play(suyo, 0.15, 1.0)
	else:
		animador.play("esperar", 0.15, 1.0)


## Dónde poner la barra de vida de un escuadrón: encima del centro de los que quedan vivos.
func centro_escuadron(e: int) -> Vector3:
	var datos := combate.escuadrones[e]
	var suma := Vector3.ZERO
	var vivos := 0
	for i in range(datos.primero, datos.primero + datos.bichos):
		if combate.vida[i] > 0:
			suma += Vector3(combate.x[i], 0, combate.y[i]) / 1000.0
			vivos += 1
	return suma / maxi(vivos, 1) + Vector3(0, _alto[datos.primero] * 1.15, 0)
