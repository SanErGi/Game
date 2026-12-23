class_name Partida
extends RefCounted
## Una partida: oro, tienda, escuadrones, rondas y vidas. No sabe nada de pantallas.
##
## Cada escuadrón es un diccionario {id, tipo, nivel, columna, fila, hueco}.
## En el tablero, hueco = -1; en el banquillo, columna = fila = -1.

const NIVEL_MAXIMO := 3
const COPIAS_PARA_SUBIR := 3

enum Final { JUGANDO, VICTORIA, DERROTA }

var unidades := DatosJuego.unidades()
var sinergias := DatosJuego.sinergias()
var reglas := DatosJuego.partida()
var mejoras := DatosJuego.mejoras()
var semilla: int
var ronda := 1
var vidas: int
var oro: int
var final := Final.JUGANDO
var tienda: Array[String] = []  # "" = ya vendida
var escuadrones: Array[Dictionary] = []
var mis_mejoras: Array[String] = []
## Las tres entre las que hay que elegir ahora; vacía si no toca.
var mejoras_ofrecidas: Array[String] = []

var _azar := RandomNumberGenerator.new()
var _siguiente_id := 1


func _init(nueva_semilla: int) -> void:
	semilla = nueva_semilla
	_azar.seed = semilla
	vidas = reglas.vidas
	oro = reglas.oro_por_ronda
	_renovar_ofertas()


# --- Tienda -------------------------------------------------------------------------------------

func _renovar_ofertas() -> void:
	tienda.clear()
	var pesos: Array = []
	for tramo: Dictionary in reglas.probabilidad_por_precio:
		if ronda >= tramo.desde:
			pesos = tramo.pesos
	for n: int in reglas.ofertas:
		var tirada := _azar.randi_range(1, pesos[0] + pesos[1] + pesos[2])
		var precio := 1
		while tirada > pesos[precio - 1]:
			tirada -= pesos[precio - 1]
			precio += 1
		var posibles := unidades.keys().filter(func(t: String) -> bool: return unidades[t].precio == precio)
		tienda.append(posibles[_azar.randi_range(0, posibles.size() - 1)])


## Las acciones devuelven "" si se han hecho o el motivo por el que no se puede.
func cambiar_ofertas() -> String:
	if oro < reglas.cambiar_ofertas:
		return "No te queda oro"
	oro -= reglas.cambiar_ofertas
	_renovar_ofertas()
	return ""


func comprar(oferta: int) -> String:
	var tipo := tienda[oferta]
	if tipo == "":
		return "Ya está vendida"
	if oro < unidades[tipo].precio:
		return "No te llega el oro"
	var hueco := hueco_libre()
	var completa := _copias(tipo, 1).size() == COPIAS_PARA_SUBIR - 1
	if hueco < 0 and not completa:
		return "El banquillo está lleno: coloca o vende algo"
	oro -= unidades[tipo].precio
	tienda[oferta] = ""
	escuadrones.append({"id": _siguiente_id, "tipo": tipo, "nivel": 1, "columna": -1, "fila": -1, "hueco": hueco})
	_siguiente_id += 1
	_fundir(tipo, 1)
	return ""


func precio_de_venta(e: Dictionary) -> int:
	return unidades[e.tipo].precio * roundi(pow(COPIAS_PARA_SUBIR, e.nivel - 1))


func vender(id: int) -> void:
	var e := buscar(id)
	oro += precio_de_venta(e)
	escuadrones.erase(e)


func _copias(tipo: String, nivel: int) -> Array[Dictionary]:
	return escuadrones.filter(func(e: Dictionary) -> bool: return e.tipo == tipo and e.nivel == nivel)


func copias(tipo: String, nivel: int) -> int:
	return _copias(tipo, nivel).size()


## Tres copias iguales se funden en una de nivel superior, en el sitio de la que ya estaba en el tablero.
func _fundir(tipo: String, nivel: int) -> void:
	var iguales := _copias(tipo, nivel)
	if nivel >= NIVEL_MAXIMO or iguales.size() < COPIAS_PARA_SUBIR:
		return
	var queda := iguales[0]
	for e in iguales:
		if e.hueco < 0 and queda.hueco >= 0:
			queda = e
	for e in iguales:
		if e != queda:
			escuadrones.erase(e)
	queda.nivel += 1
	_fundir(tipo, nivel + 1)


# --- Tablero y banquillo ------------------------------------------------------------------------

func buscar(id: int) -> Dictionary:
	for e in escuadrones:
		if e.id == id:
			return e
	return {}


func en_tablero() -> Array[Dictionary]:
	return escuadrones.filter(func(e: Dictionary) -> bool: return e.hueco < 0)


func en_hueco(hueco: int) -> Dictionary:
	for e in escuadrones:
		if e.hueco == hueco:
			return e
	return {}


func maximo_en_tablero() -> int:
	return reglas.maximo_en_tablero + int(mis_mejoras.has("noveno"))


func hueco_libre() -> int:
	for hueco: int in reglas.banquillo:
		if en_hueco(hueco).is_empty():
			return hueco
	return -1


## Escuadrones del tablero que ocupan alguna de esas casillas, sin contar los ids indicados.
func ocupantes(columna: int, fila: int, ancho: int, sin_contar: Array = []) -> Array[Dictionary]:
	return en_tablero().filter(func(e: Dictionary) -> bool:
		return not sin_contar.has(e.id) and e.fila == fila \
			and e.columna < columna + ancho and columna < e.columna + unidades[e.tipo].ancho)


func _dentro(columna: int, fila: int, ancho: int) -> bool:
	return columna >= 0 and columna + ancho <= Combate.COLUMNAS and fila >= 0 and fila < Combate.FILAS


## Lleva un escuadrón a una casilla. Si está ocupada por otro solo, se cambian el sitio.
func colocar(id: int, columna: int, fila: int, solo_mirar := false) -> String:
	var e := buscar(id)
	var ancho: int = unidades[e.tipo].ancho
	if not _dentro(columna, fila, ancho):
		return "Fuera de tu lado del tablero"
	var estorban := ocupantes(columna, fila, ancho, [id])
	if estorban.size() > 1:
		return "No cabe"
	if estorban.is_empty():
		if e.hueco >= 0 and en_tablero().size() >= maximo_en_tablero():
			return "Ya tienes %d escuadrones en el tablero" % maximo_en_tablero()
	else:
		var otro := estorban[0]
		if e.hueco < 0:
			var ancho_otro: int = unidades[otro.tipo].ancho
			var pisa: bool = e.fila == fila and e.columna < columna + ancho and columna < e.columna + ancho_otro
			if pisa or not _dentro(e.columna, e.fila, ancho_otro) \
					or not ocupantes(e.columna, e.fila, ancho_otro, [id, otro.id]).is_empty():
				return "No caben al cambiarse el sitio"
		if not solo_mirar:
			otro.columna = e.columna
			otro.fila = e.fila
			otro.hueco = e.hueco
	if not solo_mirar:
		e.columna = columna
		e.fila = fila
		e.hueco = -1
	return ""


func al_banquillo(id: int, hueco: int) -> String:
	var e := buscar(id)
	var otro := en_hueco(hueco)
	if not otro.is_empty() and otro.id != id:
		if e.hueco < 0:
			return colocar(otro.id, e.columna, e.fila)
		otro.hueco = e.hueco
	e.columna = -1
	e.fila = -1
	e.hueco = hueco
	return ""


# --- Rondas -------------------------------------------------------------------------------------

func datos_ronda() -> Dictionary:
	return reglas.rondas[ronda - 1]


func rondas_totales() -> int:
	return reglas.rondas.size()


func mi_ejercito() -> Array:
	return en_tablero().map(func(e: Dictionary) -> Array: return [e.tipo, e.columna, e.fila, e.nivel])


func mis_sinergias() -> Dictionary:
	return Sinergias.contar(en_tablero().map(func(e: Dictionary) -> String: return e.tipo), unidades, sinergias)


func crear_combate() -> Combate:
	var combate := Combate.new(unidades, mi_ejercito(), datos_ronda().ejercito, semilla * 100 + ronda, mis_mejoras)
	combate.separar_mas()
	return combate


## Apunta el resultado y pasa a la siguiente ronda. Un empate no quita vida, salvo contra el jefe.
func cerrar_ronda(ganador: int) -> void:
	var es_jefe: bool = datos_ronda().get("jefe", false)
	if ganador == Combate.ROJO:
		vidas -= 1
	if vidas <= 0 or (es_jefe and ganador != Combate.AZUL):
		final = Final.DERROTA
	elif ronda == rondas_totales():
		final = Final.VICTORIA
	else:
		if reglas.rondas_con_mejora.has(ronda):
			_ofrecer_mejoras()
		ronda += 1
		oro += oro_por_ronda()
		_renovar_ofertas()


func oro_por_ronda() -> int:
	return reglas.oro_por_ronda + (2 if mis_mejoras.has("despensa") else 0)


# --- Mejoras ------------------------------------------------------------------------------------

func _ofrecer_mejoras() -> void:
	var quedan := mejoras.keys().filter(func(m: String) -> bool: return not mis_mejoras.has(m))
	mejoras_ofrecidas.clear()
	for n in 3:
		mejoras_ofrecidas.append(quedan.pop_at(_azar.randi_range(0, quedan.size() - 1)))


func elegir_mejora(cual: String) -> void:
	if not mejoras_ofrecidas.has(cual):
		return
	mis_mejoras.append(cual)
	mejoras_ofrecidas.clear()
	if cual == "despensa":
		oro += 2
