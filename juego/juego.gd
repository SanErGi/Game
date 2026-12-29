extends Node3D
## La partida en pantalla: prepara, enseña el combate y pasa de ronda. Las reglas están en Partida y Combate.

enum Fase { MENU, MAPA, PREPARAR, COMBATE, RESUMEN }

const SEGUNDOS_PASO := 1.0 / Combate.PASOS_POR_SEGUNDO
const OPCIONES := "user://opciones.cfg"
## Giro máximo de la cámara al temblar, en radianes.
const TEMBLOR := 0.006
## Presentación de un jefe: lo que dura y en qué momentos salta y cae.
const SEGUNDOS_ENTRADA := 3.0
const ENTRADA_SALTA := 0.9
const ENTRADA_CAE := 1.5
## La última muerte se ve a cámara lenta y de cerca, desde que el arma va de camino. Segundos de reloj real.
const SEGUNDOS_LENTOS := 2.6
const VELOCIDAD_LENTA := 0.22
## Lo que se ve celebrar a los que ganan antes de que salga el resumen.
const SEGUNDOS_CELEBRANDO := 2.0
## A dónde mira la cámara.
const CENTRO := Vector3(0, 0, 0.7)
const COLOR_CABE := Color(0.55, 0.9, 0.4, 0.4)
const COLOR_NO_CABE := Color(1.0, 0.3, 0.2, 0.4)

var partida: Partida
var fase := Fase.MENU
var progreso := Progreso.cargar()
var vista := VistaCombate.new()
var pradera: Pradera
var camara := Camera3D.new()
var interfaz := Interfaz.new()
var sonido := Sonido.new()

var _de_prueba := false  # ni se guarda ni da ámbar, y no toca la partida que haya a medias
var _velocidad := 1
var _acumulado := 0.0
var _espera_final := 0.0
## Dónde ha caído el último y cuánto queda de cámara lenta.
var _remate := Vector3.ZERO
var _lento := 0.0
var _mirando := CENTRO
var _zoom := 1.0
var _entrada := 0.0  # segundos que quedan de la presentación del jefe
var _agotados := false  # ya se ha avisado en este combate
## La ficha a la vista es de un escuadrón del tablero: hay que quitarla al pasar a los paneles.
var _ficha_del_tablero := false
var _arrastrando := -1  # id del escuadrón
var _casilla := Vector2i(-1, -1)
var _huella := MeshInstance3D.new()
var _niveles := {}  # id de escuadrón: nivel, para saber cuál acaba de subir


func _ready() -> void:
	pradera = Escenario.montar(self)
	camara.fov = 38.0
	add_child(camara)
	_crear_huella()
	add_child(vista)
	pradera.vida.vista = vista
	add_child(interfaz)
	add_child(sonido)
	sonido.seguir(vista)
	interfaz.pulsado.connect(sonido.efecto.bind("clic"))
	interfaz.barras.vista = vista
	interfaz.barras.camara = camara
	interfaz.pelear.connect(_pelear)
	interfaz.comprar.connect(func(n: int) -> void: _hacer(partida.comprar(n), "comprar"))
	interfaz.cambiar_ofertas.connect(func() -> void: _hacer(partida.cambiar_ofertas(), "cambiar"))
	interfaz.coger_del_banquillo.connect(_coger)
	interfaz.seguir.connect(_preparar)
	interfaz.elegir_mejora.connect(func(cual: String) -> void:
		partida.elegir_mejora(cual)
		_guardar()
		sonido.efecto("mejora")
		_preparar())
	interfaz.elegir_camino.connect(_elegir_camino)
	interfaz.nueva_partida.connect(func() -> void:
		if _de_prueba:
			_probar_jefe()
			return
		_abandonar()
		empezar())
	interfaz.ir_al_menu.connect(_ir_al_menu)
	interfaz.menu.progreso = progreso
	interfaz.menu.continuar.connect(_continuar)
	interfaz.menu.nueva.connect(func(ventaja: String) -> void:
		_abandonar()
		empezar(randi() % 1000000, ventaja))
	interfaz.menu.guiada.connect(func() -> void:
		_abandonar()
		interfaz.guia.repetir()
		empezar())
	interfaz.guia.cambiada.connect(func() -> void: progreso.guardar())
	interfaz.menu.desbloquear.connect(_desbloquear)
	interfaz.menu.desbloquear_todo.connect(func() -> void:
		progreso.desbloquear_todo()
		_progreso_cambiado("mejora"))
	interfaz.menu.probar_jefe.connect(_probar_jefe)
	interfaz.menu.borrar_progreso.connect(func() -> void:
		progreso = Progreso.new()
		interfaz.menu.progreso = progreso
		_progreso_cambiado("vender"))
	interfaz.menu.salir.connect(func() -> void: get_tree().quit())
	interfaz.velocidad_cambiada.connect(_cambiar_velocidad)
	interfaz.opcion_cambiada.connect(_aplicar_opciones)
	interfaz.medir.connect(func() -> void: get_tree().change_scene_to_file("res://juego/prueba_rendimiento.tscn"))
	_leer_opciones()
	_ir_al_menu()


func _crear_huella() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_huella.mesh = PlaneMesh.new()
	_huella.material_override = material
	_huella.visible = false
	add_child(_huella)


func empezar(semilla := randi() % 1000000, ventaja := "") -> void:
	_poner_partida(Partida.new(semilla, progreso.bichos(), ventaja))
	var guiada := interfaz.guia.por_empezar()
	if guiada:
		partida.poner_tienda_guiada()
	_guardar()
	_preparar()
	if not guiada:
		interfaz.avisar("Compra escuadrones abajo, arrástralos a tu mitad del tablero y pulsa PELEAR", Color.WHITE, 9.0)


## Va directo a la ronda del jefe con un ejército ya hecho, para verlo sin jugar once rondas.
func _probar_jefe() -> void:
	_poner_partida(Partida.de_datos(DatosJuego.prueba_del_jefe()))
	_de_prueba = true
	interfaz.guia.permitida = false
	_preparar()
	interfaz.avisar("Ejército de prueba: puedes recolocarlo. No da ámbar ni toca tu partida guardada", Color.WHITE, 9.0)


func _poner_partida(cual: Partida) -> void:
	partida = cual
	_de_prueba = false
	interfaz.guia.permitida = true
	interfaz.partida = cual
	interfaz.ultimo_combate = null
	_niveles.clear()
	for e in cual.escuadrones:
		_niveles[e.id] = e.nivel


# --- Menú y guardado ----------------------------------------------------------------------------

## La partida se guarda sola tras cada jugada; aquí se vuelve a leer del disco, así que continuar desde el menú y
## continuar tras cerrar el juego son lo mismo.
func _ir_al_menu() -> void:
	_soltar_arrastre()
	fase = Fase.MENU
	_zoom = 1.0
	_velocidad = 1
	var hay := FileAccess.file_exists(Guardado.carpeta + Guardado.PARTIDA)
	var guardada := Partida.de_datos(Guardado.leer(Guardado.PARTIDA))
	interfaz.menu.guardada = guardada
	interfaz.menu.nota = ""
	if hay and guardada == null:
		Guardado.apartar(Guardado.PARTIDA)
		interfaz.menu.nota = "La partida guardada es de otra versión o está dañada, y no se puede continuar."
	_poner_partida(guardada if guardada != null else Partida.new(randi() % 1000000, progreso.bichos()))
	_redibujar()
	sonido.callar_remate()
	sonido.musica("preparar", 1.5)
	interfaz.mostrar_menu()


func _continuar() -> void:
	if partida.peleando:
		_pelear()
	else:
		_preparar()


func _guardar() -> void:
	if _de_prueba:
		return
	if not Guardado.escribir(Guardado.PARTIDA, partida.guardar()):
		interfaz.avisar("No se puede guardar la partida: ¿queda sitio en el disco?", Interfaz.MAL)


## Cobra el ámbar y quita la partida guardada. Se llama una vez por partida.
func _terminar() -> int:
	if _de_prueba:
		return 0
	var ganado := progreso.cobrar(partida)
	Guardado.borrar(Guardado.PARTIDA)
	progreso.guardar()
	return ganado


func _abandonar() -> void:
	if FileAccess.file_exists(Guardado.carpeta + Guardado.PARTIDA):
		_terminar()


func _desbloquear(clave: String) -> void:
	var error := progreso.desbloquear(clave)
	if error != "":
		interfaz.avisar(error, Interfaz.MAL)
		sonido.efecto("error")
		return
	_progreso_cambiado("mejora")


func _progreso_cambiado(suena: String) -> void:
	progreso.guardar()
	sonido.efecto(suena)
	interfaz.ocultar_ficha()
	interfaz.menu.mostrar_coleccion()


# --- Opciones -----------------------------------------------------------------------------------

func _leer_opciones() -> void:
	var archivo := ConfigFile.new()
	archivo.load(OPCIONES)  # Si no existe, valen los valores por defecto.
	interfaz.color_mio.color = archivo.get_value("bando", "mio", vista.colores[0])
	interfaz.color_rival.color = archivo.get_value("bando", "rival", vista.colores[1])
	interfaz.marca.selected = archivo.get_value("bando", "marca", VistaCombate.Marca.CONTORNO)
	interfaz.estilo.selected = 0 if archivo.get_value("grafica", "estilizado", true) else 1
	interfaz.vida.selected = archivo.get_value("bando", "vida", VistaCombate.Vida.AL_HERIR)
	interfaz.detallados.set_pressed_no_signal(archivo.get_value("bando", "detallados", true))
	interfaz.plantas.set_pressed_no_signal(archivo.get_value("grafica", "plantas", true))
	interfaz.fondo_vivo.set_pressed_no_signal(archivo.get_value("grafica", "vida", true))
	interfaz.destellos.set_pressed_no_signal(archivo.get_value("grafica", "destellos", true))
	interfaz.sangre.selected = archivo.get_value("grafica", "sangre", Efectos.Sangre.ROJA)
	interfaz.volumen_musica.set_value_no_signal(archivo.get_value("sonido", "musica", 60))
	interfaz.volumen_efectos.set_value_no_signal(archivo.get_value("sonido", "efectos", 80))
	_pasar_opciones()


func _pasar_opciones() -> void:
	vista.unidades = DatosJuego.unidades_y_jefes()
	if Estilizado.activo != (interfaz.estilo.selected == 0):
		Estilizado.activo = interfaz.estilo.selected == 0
		Estilizado.ambientar(get_world_3d().environment)
		pradera.pintar()
		interfaz.retratos.repetir()
	vista.cambiar_color(Combate.AZUL, interfaz.color_mio.color)
	vista.cambiar_color(Combate.ROJO, interfaz.color_rival.color)
	vista.marca = interfaz.marca.selected as VistaCombate.Marca
	vista.barras = interfaz.vida.selected as VistaCombate.Vida
	pradera.mostrar_plantas(interfaz.plantas.button_pressed)
	pradera.mostrar_vida(interfaz.fondo_vivo.button_pressed)
	vista.efectos.completos = interfaz.destellos.button_pressed
	if vista.efectos.sangre != interfaz.sangre.selected:
		vista.cambiar_sangre(interfaz.sangre.selected as Efectos.Sangre)
	Sonido.poner_volumen("Musica", interfaz.volumen_musica.value / 100.0)
	Sonido.poner_volumen("Efectos", interfaz.volumen_efectos.value / 100.0)


func _aplicar_opciones() -> void:
	var marca_antes := vista.marca
	var estilo_antes := Estilizado.activo
	_pasar_opciones()
	if marca_antes != vista.marca or estilo_antes != Estilizado.activo or vista.con_huesos != interfaz.detallados.button_pressed:
		vista.preparar(vista.combate, interfaz.detallados.button_pressed)
	var archivo := ConfigFile.new()
	archivo.set_value("bando", "mio", interfaz.color_mio.color)
	archivo.set_value("bando", "rival", interfaz.color_rival.color)
	archivo.set_value("bando", "marca", interfaz.marca.selected)
	archivo.set_value("bando", "vida", interfaz.vida.selected)
	archivo.set_value("bando", "detallados", interfaz.detallados.button_pressed)
	archivo.set_value("grafica", "plantas", interfaz.plantas.button_pressed)
	archivo.set_value("grafica", "estilizado", Estilizado.activo)
	archivo.set_value("grafica", "vida", interfaz.fondo_vivo.button_pressed)
	archivo.set_value("grafica", "destellos", interfaz.destellos.button_pressed)
	archivo.set_value("grafica", "sangre", interfaz.sangre.selected)
	archivo.set_value("sonido", "musica", interfaz.volumen_musica.value)
	archivo.set_value("sonido", "efectos", interfaz.volumen_efectos.value)
	archivo.save(OPCIONES)


# --- Fases --------------------------------------------------------------------------------------

func _preparar() -> void:
	if not partida.mejoras_ofrecidas.is_empty():
		interfaz.mostrar_mejoras()
		return
	fase = Fase.MAPA if partida.toca_elegir else Fase.PREPARAR
	_zoom = 1.0
	sonido.callar_remate()
	sonido.musica("preparar", 1.5)
	if fase == Fase.MAPA:
		interfaz.refrescar()
		interfaz.mostrar_mapa()
		_redibujar()
		return
	interfaz.mostrar_preparacion()
	_redibujar()
	if partida.es_final():
		interfaz.avisar("Última ronda: si no ganas %s, se acaba la partida" % Interfaz.a_quien(partida.rival.jefe.nombre), Interfaz.MAL, 9.0)


func _elegir_camino(sitio: int) -> void:
	if fase != Fase.MAPA:
		return
	var error := partida.elegir_camino(sitio)
	if error != "":
		interfaz.avisar(error, Interfaz.MAL)
		sonido.efecto("error")
		return
	_guardar()
	sonido.efecto("pelear" if partida.parada() == "dificil" else "clic" if partida.hay_combate() else "mejora")
	_preparar()
	match partida.parada():
		"dificil":
			interfaz.avisar("Combate difícil: %d de sus escuadrones suben un nivel" % partida.rival.reforzados.size(), Interfaz.MAL, 5.0)
		"tienda":
			interfaz.avisar("Tienda especial: hoy no se pelea y todo sale a nivel 2", Interfaz.ORO, 5.0)
		"descanso":
			interfaz.avisar("Descansas: recuperas una vida y hoy no se pelea", Interfaz.BIEN, 5.0)


## Repite lo que se ve en el tablero: es el mismo combate que se va a jugar, todavía sin empezar.
func _redibujar() -> void:
	vista.preparar(partida.crear_combate(), interfaz.detallados.button_pressed)


## error: lo que devuelve la Partida, "" si ha ido bien. suena: el efecto si ha ido bien.
func _hacer(error: String, suena: String) -> void:
	if error != "":
		interfaz.avisar(error, Interfaz.MAL)
		sonido.efecto("error")
		return
	_guardar()
	interfaz.refrescar()
	_redibujar()
	sonido.efecto(suena)
	_celebrar_subidas()


func _celebrar_subidas() -> void:
	var antes := _niveles
	_niveles = {}
	for e in partida.escuadrones:
		_niveles[e.id] = e.nivel
		if e.nivel > antes.get(e.id, 1):
			sonido.efecto("fundir")
			if e.hueco < 0:
				vista.efectos.subida_de_nivel(_centro(e))


## Centro de las casillas que ocupa un escuadrón propio del tablero.
func _centro(e: Dictionary) -> Vector3:
	return Vector3((e.columna - Combate.COLUMNAS / 2) * 2.0 + partida.unidades[e.tipo].ancho, 0, e.fila * 2.0 + 1.0)


func _pelear() -> void:
	if fase not in [Fase.MENU, Fase.PREPARAR]:
		return
	if not partida.hay_combate():
		_soltar_arrastre()
		partida.pasar_de_ronda()
		_guardar()
		_preparar()
		return
	if partida.en_tablero().is_empty():
		return
	_soltar_arrastre()
	fase = Fase.COMBATE
	partida.peleando = true
	_guardar()
	partida.adelantar_rival()
	_acumulado = 0.0
	_espera_final = 0.0
	_lento = 0.0
	_agotados = false
	if _velocidad == 0:
		_velocidad = 1
	interfaz.mostrar_combate(_velocidad)
	_entrada = SEGUNDOS_ENTRADA if vista.combate.jefe >= 0 else 0.0
	interfaz.avisar(partida.rival.jefe.nombre if partida.es_final() else partida.rival.nombre, Interfaz.TEXTO, maxf(2.5, _entrada))
	sonido.efecto("pelear")
	sonido.musica("jefe" if partida.es_final() else "combate", 0.6)


func _cambiar_velocidad(veces: int) -> void:
	_velocidad = veces
	interfaz.marcar_velocidad(veces)


func _process(delta: float) -> void:
	_mover_camara(delta)
	if fase in [Fase.MENU, Fase.MAPA, Fase.PREPARAR]:
		vista.actualizar(delta, 0.0)
		return
	if _entrada > 0.0:
		_presentar_jefe(delta)
		return
	var avance := delta * _velocidad * vista.efectos.ritmo(delta if _velocidad > 0 else 0.0)
	if _lento > 0.0 and _velocidad > 0:
		_lento -= delta
		# Al final vuelve poco a poco a la velocidad normal.
		avance = delta * lerpf(1.0, VELOCIDAD_LENTA, clampf(_lento * 3.0, 0.0, 1.0))
	_acumulado += minf(avance, 0.5)
	while _acumulado >= SEGUNDOS_PASO:
		_acumulado -= SEGUNDOS_PASO
		var peleando := vista.combate.ganador == Combate.EN_CURSO
		vista.combate.avanzar()
		if peleando and vista.combate.ganador != Combate.EN_CURSO and vista.ultima_baja() != Vector3.INF:
			_remate = vista.ultima_baja()
			_lento = SEGUNDOS_LENTOS
			break
	vista.actualizar(avance, clampf(_acumulado / SEGUNDOS_PASO, 0.0, 1.0))
	if fase == Fase.COMBATE and not _agotados and vista.combate.agotados():
		_agotados = true
		interfaz.avisar("Agotamiento: la armadura ya no protege y nadie se cura")
	if fase == Fase.COMBATE and vista.combate.ganador != Combate.EN_CURSO:
		if _lento <= 0.0:
			_espera_final += delta
		if _espera_final > SEGUNDOS_CELEBRANDO:
			fase = Fase.RESUMEN
			var ronda := partida.ronda
			var dificil := partida.parada() == "dificil"
			partida.cerrar_ronda(vista.combate.ganador)
			if partida.final == Partida.Final.JUGANDO:
				_guardar()
				interfaz.mostrar_resumen(vista.combate, vista.colores, ronda, 0, dificil)
			else:
				interfaz.mostrar_resumen(vista.combate, vista.colores, ronda, _terminar(), dificil)
			_rematar()


## La cámara se acerca, el jefe salta y cae. El combate no empieza hasta que acaba.
func _presentar_jefe(delta: float) -> void:
	var antes := SEGUNDOS_ENTRADA - _entrada
	_entrada = maxf(0.0, _entrada - delta)
	var ahora := SEGUNDOS_ENTRADA - _entrada
	vista.salto_de_entrada = clampf(inverse_lerp(ENTRADA_SALTA, ENTRADA_CAE, ahora), 0.0, 1.0)
	if antes < ENTRADA_CAE and ahora >= ENTRADA_CAE:
		vista.efectos.llegada_de_jefe(_sitio_del_jefe())
		sonido.efecto("jefe")
	vista.actualizar(delta, 0.0)


func _saltar_presentacion() -> void:
	_entrada = 0.0
	vista.salto_de_entrada = 0.0


func _sitio_del_jefe() -> Vector3:
	var c := vista.combate
	return Vector3(c.x[c.jefe], 0, c.y[c.jefe]) / 1000.0


func _rematar() -> void:
	if partida.final != Partida.Final.JUGANDO:
		sonido.rematar("victoria_final" if partida.final == Partida.Final.VICTORIA else "derrota_final")
	elif vista.combate.ganador == Combate.EMPATE:
		sonido.musica("", 1.5)
	else:
		sonido.rematar("victoria" if vista.combate.ganador == Combate.AZUL else "derrota")


## Al preparar, el tablero se ve más arriba, para que la tienda no lo tape.
func _mover_camara(delta: float) -> void:
	var baja := 1.0 if fase == Fase.PREPARAR else 0.0
	camara.v_offset = lerpf(camara.v_offset, -2.6 * baja, minf(1.0, delta * 6.0))
	var lejos := _zoom * (1.0 + 0.17 * baja)
	# En combate se mira desde más arriba: los de delante tapan menos a los de detrás.
	var destino := (Vector3(0, 19.5, 16.5) if fase == Fase.PREPARAR else Vector3(0, 22.5, 12)) * lejos
	var mirar := CENTRO
	if _entrada > 0.8:  # Se aparta un poco antes de empezar, para no perderse el choque.
		mirar = _sitio_del_jefe() + Vector3(0, 2.4, 0)
		destino = _sitio_del_jefe() + Vector3(0, 6.5, 11.5)
	elif _lento > 0.0:
		mirar = CENTRO.lerp(_remate, 0.7)
		destino = destino * 0.62 + mirar - CENTRO
	_mirando = _mirando.lerp(mirar, minf(1.0, delta * 6.0))
	camara.position = destino if camara.position == Vector3.ZERO else camara.position.lerp(destino, minf(1.0, delta * 6.0))
	camara.look_at(_mirando)
	if _velocidad > 0:
		var fuerza := vista.efectos.temblor * vista.efectos.temblor * TEMBLOR
		camara.rotate_object_local(Vector3.RIGHT, randf_range(-fuerza, fuerza))
		camara.rotate_object_local(Vector3.UP, randf_range(-fuerza, fuerza))


# --- Ratón --------------------------------------------------------------------------------------

func _en_el_suelo(raton: Vector2) -> Vector3:
	var punto: Variant = Plane.PLANE_XZ.intersects_ray(camara.project_ray_origin(raton), camara.project_ray_normal(raton))
	return punto if punto != null else Vector3.INF


## Escuadrón propio o del rival bajo el ratón: {tipo, nivel, id (solo los propios)}, o {}.
func _escuadron_en(raton: Vector2) -> Dictionary:
	var punto := _en_el_suelo(raton)
	if not punto.is_finite() or absf(punto.x) >= 8.0 or absf(punto.z) >= 8.0:
		return {}
	var columna := floori(punto.x / 2.0) + Combate.COLUMNAS / 2
	var fila := floori(absf(punto.z) / 2.0)
	if punto.z >= 0.0:
		var mios := partida.ocupantes(columna, fila, 1)
		return {} if mios.is_empty() else mios[0]
	var suyos := partida.rival.ocupantes(columna, fila, 1)
	return {} if suyos.is_empty() or not partida.hay_combate() \
		else {"tipo": suyos[0].tipo, "nivel": partida.rival.nivel_en_combate(suyos[0])}


func _coger(id: int) -> void:
	if fase != Fase.PREPARAR:
		return
	_arrastrando = id
	sonido.efecto("coger")
	_arrastrar(get_viewport().get_mouse_position())


func _arrastrar(raton: Vector2) -> void:
	var e := partida.buscar(_arrastrando)
	var u: Dictionary = partida.unidades[e.tipo]
	var punto := _en_el_suelo(raton)
	_casilla = Vector2i(-1, -1)
	if punto.is_finite() and not interfaz.sobre_panel(raton):
		_casilla = Vector2i(roundi(punto.x / 2.0 + Combate.COLUMNAS / 2 - u.ancho / 2.0), floori(punto.z / 2.0))
	_huella.visible = _casilla.x >= 0 and _casilla.x + u.ancho <= Combate.COLUMNAS and _casilla.y >= 0 and _casilla.y < Combate.FILAS
	(_huella.mesh as PlaneMesh).size = Vector2(u.ancho * 2.0 - 0.08, 1.92)
	_huella.position = Vector3((_casilla.x - Combate.COLUMNAS / 2) * 2.0 + u.ancho, 0.03, _casilla.y * 2.0 + 1.0)
	var cabe := partida.colocar(_arrastrando, _casilla.x, _casilla.y, true) == ""
	(_huella.material_override as StandardMaterial3D).albedo_color = COLOR_CABE if cabe else COLOR_NO_CABE
	var en_tablero: bool = e.hueco < 0
	if en_tablero:
		vista.arrastrado = _indice_en_vista(e)
		vista.desplazamiento = punto - Vector3((e.columna - Combate.COLUMNAS / 2) * 2.0 + u.ancho, -0.3, e.fila * 2.0 + 1.0)
	interfaz.arrastrar(e, raton, not en_tablero or interfaz.sobre_panel(raton))


func _indice_en_vista(e: Dictionary) -> int:
	for n in vista.combate.escuadrones.size():
		var otro := vista.combate.escuadrones[n]
		if otro.bando == Combate.AZUL and otro.columna == e.columna and otro.fila == e.fila:
			return n
	return -1


func _soltar_arrastre() -> void:
	_arrastrando = -1
	_huella.visible = false
	vista.arrastrado = -1
	interfaz.arrastrar({}, Vector2.ZERO, false)


func _soltar(raton: Vector2) -> void:
	var id := _arrastrando
	_soltar_arrastre()
	var hueco := interfaz.hueco_en(raton)
	if interfaz.sobre_vender(raton):
		partida.vender(id)
		_hacer("", "vender")
	elif hueco >= 0:
		_hacer(partida.al_banquillo(id, hueco), "colocar")
	elif not interfaz.sobre_panel(raton):
		var error := partida.colocar(id, _casilla.x, _casilla.y)
		_hacer(error, "colocar")
		if error == "":
			var e := partida.buscar(id)
			vista.efectos.llegada(_centro(e), partida.unidades[e.tipo].ancho * 0.8)


func _input(evento: InputEvent) -> void:
	if _ficha_del_tablero and evento is InputEventMouseMotion \
			and (interfaz.sobre_panel(evento.position) or interfaz.sobre_opciones(evento.position)):
		_ficha_del_tablero = false
		interfaz.ocultar_ficha()
	if _arrastrando < 0:
		return
	if evento is InputEventMouseMotion:
		_arrastrar(evento.position)
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:
		_arrastrar(evento.position)
		_soltar(evento.position)


func _unhandled_input(evento: InputEvent) -> void:
	if fase == Fase.COMBATE and _entrada > 0.0 and evento.is_pressed() \
			and (evento is InputEventKey or (evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT)):
		_saltar_presentacion()
		return
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(0.4, _zoom - 0.07)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(1.3, _zoom + 0.07)
		elif evento.button_index == MOUSE_BUTTON_LEFT and fase == Fase.PREPARAR:
			var e := _escuadron_en(evento.position)
			if e.has("id"):
				_coger(e.id)
	elif evento is InputEventMouseMotion and fase == Fase.PREPARAR and _arrastrando < 0:
		var e := _escuadron_en(evento.position)
		_ficha_del_tablero = not e.is_empty()
		if e.is_empty():
			interfaz.ocultar_ficha()
		else:
			interfaz.mostrar_unidad(e.tipo, e.nivel)
	elif evento is InputEventKey and evento.pressed and not evento.echo and fase == Fase.COMBATE:
		match evento.keycode:
			KEY_SPACE:
				_cambiar_velocidad(0 if _velocidad > 0 else 1)
			KEY_1, KEY_2:
				_cambiar_velocidad(evento.keycode - KEY_0)
			KEY_4:
				_cambiar_velocidad(4)
