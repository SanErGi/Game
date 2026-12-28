class_name Rival
extends Colonia
## El rival de una partida: compra, funde, coloca y elige mejoras con las mismas reglas que el jugador.
##
## Tiene una familia o un rol favoritos, así que cada uno monta un ejército distinto. Antes de comprar ensaya contra
## el ejército que le sacaste en la ronda anterior: el de esta no lo conoce. Solo juega con otras reglas en dos cosas,
## las dos en datos/partida.json: el oro que recibe en cada ronda y el jefe de la última.

var clave: String  # la suya en datos/rivales.json
var nombre: String
var jefe: Dictionary
## Tipos del tablero que compró esta ronda por lo que vio del jugador.
var respuestas: Array[String] = []
## Ids de los escuadrones que suben un nivel solo en esta ronda, porque el jugador ha elegido un combate difícil.
var reforzados := []
var _jugador: JugadorAutomatico


## Un jefe puede llevar su propio "nivel" en datos/rivales.json; si no, vale nivel_del_jefe.
## cual: clave de datos/rivales.json; si no se dice, sale de la semilla.
func _init(semilla: int, cual := "") -> void:
	_azar.seed = semilla + 9000
	var todos := DatosJuego.rivales()
	if cual == "":
		cual = todos.keys()[_azar.randi_range(0, todos.size() - 1)]
	clave = cual
	nombre = todos[cual].nombre
	jefe = todos[cual].jefe
	_jugador = JugadorAutomatico.new(JugadorAutomatico.Estilo.SENSATO, semilla + 9000, todos[cual].favoritas)
	empezar_ronda(1)


## visto y mejoras_vistas: lo que sacó el jugador en la ronda anterior.
func empezar_ronda(cual: int, visto := [], mejoras_vistas := []) -> void:
	if reglas.rondas_con_mejora.has(cual - 1):
		_ofrecer_mejoras()
	ronda = cual
	reforzados.clear()
	oro += reglas.oro_del_rival[cual - 1] + oro_de_mejoras()
	_renovar_ofertas()
	_jugador.visto = visto
	_jugador.mejoras_vistas = mejoras_vistas
	_jugador.preparar_ronda(self)
	respuestas = _jugador.respuestas.filter(func(tipo: String) -> bool:
		return en_tablero().any(func(e: Dictionary) -> bool: return e.tipo == tipo))
	if cual == reglas.rondas:
		_sacar_jefe()


## Los más fuertes del tablero que aún pueden subir. Cuántos, en "refuerzo" de datos/partida.json.
func reforzarse() -> void:
	var cuantos := 0
	for tramo: Dictionary in reglas.refuerzo:
		if ronda >= tramo.desde:
			cuantos = tramo.cuantos
	var pueden := en_tablero().filter(func(e: Dictionary) -> bool: return e.nivel < NIVEL_MAXIMO)
	pueden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var de_a: int = unidades[a.tipo].precio * Combate.POR_NIVEL[a.nivel - 1]
		var de_b: int = unidades[b.tipo].precio * Combate.POR_NIVEL[b.nivel - 1]
		return de_a > de_b if de_a != de_b else a.id < b.id)
	reforzados = pueden.slice(0, cuantos).map(func(e: Dictionary) -> int: return e.id)


func nivel_en_combate(e: Dictionary) -> int:
	return e.nivel + int(reforzados.has(e.id))


func mi_ejercito() -> Array:
	return en_tablero().map(func(e: Dictionary) -> Array: return [e.tipo, e.columna, e.fila, nivel_en_combate(e)])


## Si su jefe es de los grandes, los de datos/jefes.json. Los demás son una unidad normal con más nivel.
func jefe_grande() -> bool:
	return unidades[jefe.tipo].has("segunda")


func _sale_jefe_grande() -> bool:
	return ronda == reglas.rondas and jefe_grande()


## Con un jefe grande salen menos, para que la pelea vaya de él.
func maximo_en_tablero() -> int:
	return reglas.escolta_del_jefe if _sale_jefe_grande() else super()


## Y le dejan libre el centro del frente.
func _dentro(columna: int, fila: int, ancho: int) -> bool:
	if _sale_jefe_grande():
		var u := unidades[jefe.tipo] as Dictionary
		var desde: int = (Combate.COLUMNAS - u.ancho) / 2
		if fila < u.fondo and columna < desde + u.ancho and desde < columna + ancho:
			return false
	return super(columna, fila, ancho)


## Se pone en el primer hueco libre, lo más al frente y al centro que quepa.
func _sacar_jefe() -> void:
	for fila in Combate.FILAS:
		for columna: int in [3, 4, 2, 5, 1, 6, 0, 7]:
			if ocupantes(columna, fila, unidades[jefe.tipo].ancho).is_empty():
				escuadrones.append({"id": _siguiente_id, "tipo": jefe.tipo, "nivel": jefe.get("nivel", reglas.nivel_del_jefe), "columna": columna, "fila": fila, "hueco": -1})
				_siguiente_id += 1
				return


func copia() -> Rival:
	var otro := Rival.new(0, clave)
	otro.recuperar(guardar())
	return otro


## Para que acabe cuanto antes lo que esté pensando en otro hilo, si ya no hace falta.
func dejar_de_pensar() -> void:
	_jugador.con_prisa = true


func guardar() -> Dictionary:
	return super().merged({"clave": clave, "respuestas": respuestas.duplicate(), "reforzados": reforzados.duplicate(), "azar_jugador": str(_jugador._azar.state)})


func recuperar(datos: Dictionary) -> void:
	super(datos)
	_jugador._azar.state = int(datos.azar_jugador)
	respuestas.assign(datos.get("respuestas", []))
	reforzados = datos.get("reforzados", []).duplicate()


func entendible(datos: Dictionary) -> bool:
	return super(datos) and datos.get("clave") == clave and datos.get("azar_jugador") is String \
		and datos.get("reforzados", []) is Array and datos.get("respuestas", []) is Array and datos.get("respuestas", []).all(func(t: Variant) -> bool: return unidades.has(t))
