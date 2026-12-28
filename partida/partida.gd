class_name Partida
extends Colonia
## Una partida: la colonia del jugador, su rival, las rondas y las vidas. No sabe nada de pantallas.

enum Final { JUGANDO, VICTORIA, DERROTA }

## Se sube cuando cambia lo que se guarda y las partidas viejas dejan de servir.
const VERSION_GUARDADO := 1
const CAMPOS_DE_PARTIDA: Array[String] = ["semilla", "vidas", "rondas_ganadas", "ventaja", "peleando", "_cambio_gratis_usado", "disponibles"]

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
	rival = Rival.new(semilla)


func rondas_totales() -> int:
	return reglas.rondas


## En la última ronda sale el jefe del rival y hay que ganar.
func es_final() -> bool:
	return ronda == rondas_totales()


func crear_combate() -> Combate:
	var combate := Combate.new(unidades, mi_ejercito(), rival.mi_ejercito(), semilla * 100 + ronda, mis_mejoras, rival.mis_mejoras)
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
	if ganador == Combate.ROJO:
		vidas -= 1
	if vidas <= 0 or (es_final() and ganador != Combate.AZUL):
		final = Final.DERROTA
	elif es_final():
		final = Final.VICTORIA
	else:
		var visto := mi_ejercito()
		var mejoras_vistas := mis_mejoras.duplicate()
		if reglas.rondas_con_mejora.has(ronda):
			_ofrecer_mejoras()
		ronda += 1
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
	return datos


func recuperar(datos: Dictionary) -> void:
	super(datos)
	for campo in CAMPOS_DE_PARTIDA:
		set(campo, datos[campo])
	rival.recuperar(datos.rival)


func entendible(datos: Dictionary) -> bool:
	for campo in CAMPOS_DE_PARTIDA:
		if typeof(datos.get(campo)) != typeof(get(campo)):
			return false
	return super(datos) and datos.disponibles.all(func(t: Variant) -> bool: return unidades.has(t)) and rival.entendible(datos.rival)


## La partida guardada, o null si es de una versión que ya no se entiende.
static func de_datos(datos: Dictionary) -> Partida:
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
