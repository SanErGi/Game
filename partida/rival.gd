class_name Rival
extends Colonia
## El rival de una partida: compra, funde, coloca y elige mejoras con las mismas reglas que el jugador.
##
## Tiene una familia o un rol favoritos, así que cada uno monta un ejército distinto. Solo hace trampa en dos
## cosas, las dos en datos/partida.json: el oro que recibe en cada ronda y el jefe de la última.

var clave: String  # la suya en datos/rivales.json
var nombre: String
var jefe: Dictionary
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


func empezar_ronda(cual: int) -> void:
	if reglas.rondas_con_mejora.has(cual - 1):
		_ofrecer_mejoras()
	ronda = cual
	oro += reglas.oro_del_rival[cual - 1] + oro_de_mejoras()
	_renovar_ofertas()
	_jugador.preparar_ronda(self)
	if cual == reglas.rondas:
		_sacar_jefe()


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


func guardar() -> Dictionary:
	return super().merged({"clave": clave, "azar_jugador": str(_jugador._azar.state)})


func recuperar(datos: Dictionary) -> void:
	super(datos)
	_jugador._azar.state = int(datos.azar_jugador)


func entendible(datos: Dictionary) -> bool:
	return super(datos) and datos.get("clave") == clave and datos.get("azar_jugador") is String
