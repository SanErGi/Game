class_name Colonia
extends RefCounted
## Lo que tienen igual el jugador y el rival: oro, tienda, tablero, banquillo y mejoras.
##
## Cada escuadrón es un diccionario {id, tipo, nivel, columna, fila, hueco} y, si se compró más barato, rebaja.
## En el tablero, hueco = -1; en el banquillo, columna = fila = -1.

const NIVEL_MAXIMO := 3
const COPIAS_PARA_SUBIR := 3
## Lo que cambia durante la partida y hay que guardar, además del azar.
const CAMPOS_GUARDADOS: Array[String] = ["ronda", "oro", "tienda", "escuadrones", "mis_mejoras", "mejoras_ofrecidas", "_siguiente_id"]

## También los jefes, que no salen en la tienda.
var unidades := DatosJuego.unidades_y_jefes()
var sinergias := DatosJuego.sinergias()
var reglas := DatosJuego.partida()
var mejoras := DatosJuego.mejoras()
## Los tipos que pueden salir en su tienda. Tiene que haber alguno de cada precio.
var disponibles: Array = DatosJuego.unidades().keys()
var ronda := 1
var oro := 0
var tienda: Array[String] = []  # "" = ya vendida
var escuadrones: Array[Dictionary] = []
var mis_mejoras: Array[String] = []
## Las tres entre las que hay que elegir ahora; vacía si no toca.
var mejoras_ofrecidas: Array[String] = []

var _azar := RandomNumberGenerator.new()
var _siguiente_id := 1


# --- Guardar ------------------------------------------------------------------------------------

func guardar() -> Dictionary:
	# El estado del azar no cabe en un número de JSON sin perder cifras: va como texto.
	var datos := {"azar": str(_azar.state)}
	for campo in CAMPOS_GUARDADOS:
		datos[campo] = get(campo)
	return datos.duplicate(true)


## datos: lo que devolvió guardar(), después de pasar por entendible().
func recuperar(datos: Dictionary) -> void:
	_azar.state = int(datos.azar)
	for campo in CAMPOS_GUARDADOS:
		if datos[campo] is Array:
			get(campo).assign(datos[campo])
		else:
			set(campo, datos[campo])


## Si se puede recuperar con los datos actuales del juego: una versión nueva puede haber quitado un bicho o una mejora.
func entendible(datos: Dictionary) -> bool:
	if not datos.get("azar") is String:
		return false
	for campo in CAMPOS_GUARDADOS:
		if typeof(datos.get(campo)) != typeof(get(campo)):
			return false
	for e: Variant in datos.escuadrones:
		if not e is Dictionary or not e.has_all(["id", "tipo", "nivel", "columna", "fila", "hueco"]) or not unidades.has(e.tipo):
			return false
	return datos.tienda.all(func(t: Variant) -> bool: return t is String and (t == "" or unidades.has(t))) \
		and (datos.mis_mejoras + datos.mejoras_ofrecidas).all(func(m: Variant) -> bool: return mejoras.has(m))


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
		var posibles := unidades.keys().filter(func(t: String) -> bool: return unidades[t].precio == precio and disponibles.has(t))
		tienda.append(posibles[_azar.randi_range(0, posibles.size() - 1)])


func precio_de_cambio() -> int:
	return reglas.cambiar_ofertas


## Nivel y precio al que se vende todo en la tienda de esta ronda.
func nivel_de_oferta() -> int:
	return 1


func precio_de_oferta(tipo: String) -> int:
	return unidades[tipo].precio


## Las acciones devuelven "" si se han hecho o el motivo por el que no se puede.
func cambiar_ofertas() -> String:
	if oro < precio_de_cambio():
		return "No te queda oro"
	oro -= precio_de_cambio()
	_renovar_ofertas()
	return ""


func comprar(oferta: int) -> String:
	var tipo := tienda[oferta]
	if tipo == "":
		return "Ya está vendida"
	if oro < precio_de_oferta(tipo):
		return "No te llega el oro"
	var hueco := hueco_libre()
	var nivel := nivel_de_oferta()
	var completa := _copias(tipo, nivel).size() == COPIAS_PARA_SUBIR - 1
	if hueco < 0 and not completa:
		return "El banquillo está lleno: coloca o vende algo"
	oro -= precio_de_oferta(tipo)
	tienda[oferta] = ""
	var nuevo := {"id": _siguiente_id, "tipo": tipo, "nivel": nivel, "columna": -1, "fila": -1, "hueco": hueco}
	var rebaja := _valor_entero(tipo, nivel) - precio_de_oferta(tipo)
	if rebaja > 0:
		nuevo.rebaja = rebaja
	escuadrones.append(nuevo)
	_siguiente_id += 1
	_fundir(tipo, nivel)
	return ""


## Se devuelve lo que costó: quien compró rebajado no puede ganar oro revendiendo.
func precio_de_venta(e: Dictionary) -> int:
	return _valor_entero(e.tipo, e.nivel) - e.get("rebaja", 0)


func _valor_entero(tipo: String, nivel: int) -> int:
	return unidades[tipo].precio * roundi(pow(COPIAS_PARA_SUBIR, nivel - 1))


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
		# La recién comprada con el banquillo lleno no tiene hueco, pero tampoco está en el tablero.
		if e.columna >= 0 and queda.columna < 0:
			queda = e
	for e in iguales:
		if e != queda:
			if e.has("rebaja"):
				queda.rebaja = queda.get("rebaja", 0) + e.rebaja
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
		return not sin_contar.has(e.id) and fila >= e.fila and fila < e.fila + unidades[e.tipo].get("fondo", 1) \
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


func mi_ejercito() -> Array:
	return en_tablero().map(func(e: Dictionary) -> Array: return [e.tipo, e.columna, e.fila, e.nivel])


func mis_sinergias() -> Dictionary:
	return Sinergias.contar(en_tablero().map(func(e: Dictionary) -> String: return e.tipo), unidades, sinergias)


## Lo que suman las mejoras al oro de cada ronda.
func oro_de_mejoras() -> int:
	return 2 if mis_mejoras.has("despensa") else 0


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
