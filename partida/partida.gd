class_name Partida
extends Colonia
## Una partida: la colonia del jugador, su rival, las rondas y las vidas. No sabe nada de pantallas.

enum Final { JUGANDO, VICTORIA, DERROTA }

## Se sube cuando cambia lo que se guarda y las partidas viejas dejan de servir.
const VERSION_GUARDADO := 2
const CAMPOS_DE_PARTIDA: Array[String] = ["semilla", "vidas", "rondas_ganadas", "ventaja", "peleando", "_cambio_gratis_usado", "disponibles",
	"mapa", "camino", "toca_elegir", "dificiles_ganados"]

var semilla: int
var vidas: int
var final := Final.JUGANDO
var rondas_ganadas := 0
## La ventaja desbloqueada que se lleva puesta, "" si ninguna. Están en datos/progreso.json.
var ventaja: String
## Ya se ha pulsado PELEAR en esta ronda. Al continuar se repite el mismo combate: cerrar el juego no sirve para
## cambiar un ejército que iba a perder.
var peleando := false
var rival: Rival
## El recorrido entero, a la vista desde el principio: una lista de paradas por ronda. Ver Mapa.
var mapa := []
## En qué sitio de cada ronda has parado, hasta la actual.
var camino := [0]
## Hay que elegir a dónde ir en esta ronda antes de nada. Si no se elige, es un combate normal.
var toca_elegir := false
var dificiles_ganados := 0

var _cambio_gratis_usado := false
## El rival de la ronda siguiente, si se está preparando en otro hilo, y la tarea que lo hace.
var _rival_siguiente: Rival
var _tarea := -1


## Sin decir los disponibles, salen todos los bichos.
func _init(nueva_semilla: int, sus_disponibles := [], su_ventaja := "") -> void:
	semilla = nueva_semilla
	ventaja = su_ventaja
	if not sus_disponibles.is_empty():
		disponibles = sus_disponibles
	_azar.seed = semilla
	vidas = reglas.vidas
	oro = reglas.oro_por_ronda
	match ventaja:
		"reserva":
			oro += 3
		"muda":
			vidas += 1
	_renovar_ofertas()
	mapa = Mapa.crear(semilla, reglas)
	rival = Rival.new(semilla)


func rondas_totales() -> int:
	return reglas.rondas


## En la última ronda sale el jefe del rival y hay que ganar.
func es_final() -> bool:
	return ronda == rondas_totales()


# --- Camino -------------------------------------------------------------------------------------

## Lo que hay en la ronda actual: "combate", "dificil", "tienda" o "descanso".
func parada() -> String:
	return "combate" if toca_elegir else mapa[ronda - 1][camino[-1]]


func hay_combate() -> bool:
	return parada() in Mapa.CON_COMBATE


## Los sitios de esta ronda a los que se puede ir desde el anterior.
func salidas() -> Array[int]:
	return Mapa.salidas(mapa, ronda - 1, camino[-1]) if toca_elegir else ([] as Array[int])


func elegir_camino(sitio: int) -> String:
	if not salidas().has(sitio):
		return "Desde donde estás no se llega ahí"
	var cual: String = mapa[ronda - 1][sitio]
	if cual == "descanso" and oro < reglas.coste_descanso:
		return "No te llega el oro para descansar"
	toca_elegir = false
	camino.append(sitio)
	match cual:
		"descanso":
			oro -= reglas.coste_descanso
			vidas += 1
		"dificil":
			rival.reforzarse()
	return ""


## Cierra una ronda sin combate. El rival no ve tu ejército, así que en la siguiente compra sin mirarlo.
func pasar_de_ronda() -> void:
	if not hay_combate():
		_siguiente_ronda([], [])


## En la tienda especial todo es de nivel 2 y cuesta menos que juntar las tres copias.
func nivel_de_oferta() -> int:
	return 2 if parada() == "tienda" else 1


func precio_de_oferta(tipo: String) -> int:
	return super(tipo) * (reglas.copias_que_cobra_la_especial if parada() == "tienda" else 1)


# --- Rondas -------------------------------------------------------------------------------------

func crear_combate() -> Combate:
	var combate := Combate.new(unidades, mi_ejercito(), rival.mi_ejercito() if hay_combate() else [], semilla * 100 + ronda, mis_mejoras, rival.mis_mejoras)
	combate.separar_mas()
	return combate


## El rival prepara ya la ronda siguiente en otro hilo, mientras se ve el combate: ensayar le lleva un par de segundos.
## Se puede porque no depende de quién gane. Llamarlo es opcional; el resultado es el mismo.
func adelantar_rival() -> void:
	if es_final() or _tarea >= 0:
		return
	var siguiente := rival.copia()
	var preparar := siguiente.empezar_ronda.bind(ronda + 1, mi_ejercito(), mis_mejoras.duplicate())
	_rival_siguiente = siguiente
	_tarea = WorkerThreadPool.add_task(preparar)


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and _tarea >= 0:
		_rival_siguiente.dejar_de_pensar()
		WorkerThreadPool.wait_for_task_completion(_tarea)


## Apunta el resultado y pasa a la siguiente ronda. Un empate no quita vida, salvo contra el jefe.
func cerrar_ronda(ganador: int) -> void:
	peleando = false
	rondas_ganadas += int(ganador == Combate.AZUL)
	if ganador == Combate.AZUL and parada() == "dificil":
		oro += reglas.premio_dificil
		dificiles_ganados += 1
	if ganador == Combate.ROJO:
		vidas -= 1
	if vidas <= 0 or (es_final() and ganador != Combate.AZUL):
		final = Final.DERROTA
	elif es_final():
		final = Final.VICTORIA
	else:
		_siguiente_ronda(mi_ejercito(), mis_mejoras.duplicate())


func _siguiente_ronda(visto: Array, mejoras_vistas: Array) -> void:
	if reglas.rondas_con_mejora.has(ronda):
		_ofrecer_mejoras()
	if toca_elegir:  # Ha jugado la ronda sin elegir: un combate normal por donde iba.
		camino.append(salidas()[0])
	ronda += 1
	# Al jefe solo se llega por un sitio.
	toca_elegir = not es_final()
	if es_final():
		camino.append(0)
	_cambio_gratis_usado = false
	oro += oro_por_ronda()
	_renovar_ofertas()
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
		rival = _rival_siguiente
		_rival_siguiente = null
	else:
		rival.empezar_ronda(ronda, visto, mejoras_vistas)


## Las ofertas de la primera ronda guiada: dan justo para fundir tres iguales y activar una sinergia.
func poner_tienda_guiada() -> void:
	tienda.assign(reglas.tienda_guiada)


func oro_por_ronda() -> int:
	return reglas.oro_por_ronda + oro_de_mejoras()


func precio_de_cambio() -> int:
	return 0 if ventaja == "olfato" and not _cambio_gratis_usado else super()


func cambiar_ofertas() -> String:
	var error := super()
	if error == "":
		_cambio_gratis_usado = true
	return error


# --- Guardar ------------------------------------------------------------------------------------

func guardar() -> Dictionary:
	var datos := super()
	datos.version = VERSION_GUARDADO
	for campo in CAMPOS_DE_PARTIDA:
		datos[campo] = get(campo)
	datos.rival = rival.guardar()
	# El camino sigue creciendo: lo guardado tiene que ser una copia.
	return datos.duplicate(true)


func recuperar(datos: Dictionary) -> void:
	datos = datos.duplicate(true)
	super(datos)
	for campo in CAMPOS_DE_PARTIDA:
		set(campo, datos[campo])
	rival.recuperar(datos.rival)


func entendible(datos: Dictionary) -> bool:
	for campo in CAMPOS_DE_PARTIDA:
		if typeof(datos.get(campo)) != typeof(get(campo)):
			return false
	if not Mapa.valido(datos.mapa, reglas.rondas) or datos.camino.size() != datos.ronda - int(datos.toca_elegir):
		return false
	return super(datos) and datos.disponibles.all(func(t: Variant) -> bool: return unidades.has(t)) and rival.entendible(datos.rival)


## La partida guardada, o null si es de una versión que ya no se entiende.
static func de_datos(datos: Dictionary) -> Partida:
	datos = _al_dia(datos)
	if datos.get("version") != VERSION_GUARDADO or not datos.get("semilla") is int or not datos.get("rival") is Dictionary:
		return null
	var clave_del_rival: Variant = datos.rival.get("clave")
	if not clave_del_rival is String or not DatosJuego.rivales().has(clave_del_rival):
		return null
	var p := Partida.new(datos.semilla)
	# Si se añaden rivales, la misma semilla puede dar otro: manda el que se guardó.
	p.rival = Rival.new(datos.semilla, clave_del_rival)
	if not p.entendible(datos):
		return null
	p.recuperar(datos)
	return p


## Las guardadas antes de que hubiera mapa siguen por la ronda en la que estaban, como si todo hubieran sido combates.
static func _al_dia(datos: Dictionary) -> Dictionary:
	if datos.get("version") != 1 or not datos.get("semilla") is int or not datos.get("ronda") is int:
		return datos
	datos = datos.duplicate(true)
	var nuevo := Mapa.crear(datos.semilla, DatosJuego.partida())
	var hecho := []
	for n in mini(datos.ronda, nuevo.size()):
		nuevo[n] = nuevo[n].map(func(_p: String) -> String: return "combate")
		hecho.append(nuevo[n].size() / 2)
	return datos.merged({"version": VERSION_GUARDADO, "mapa": nuevo, "camino": hecho, "toca_elegir": false, "dificiles_ganados": 0}, true)
