class_name JugadorAutomatico
extends RefCounted
## Juega solo: es el rival de la partida y también quien prueba el equilibrio en pruebas/simulador.gd.

enum Estilo { AL_AZAR, SENSATO }

## Cuánto vale en el tablero cada nivel de sinergia, en la misma medida que _fuerza: 100 = un escuadrón de 1 de oro.
const VALOR_SINERGIA := 250
## Un nivel de sinergia de sus favoritas vale este tanto por ciento de otro.
const PREFERENCIA := 200

var estilo: Estilo
var favoritas: Array
var _azar := RandomNumberGenerator.new()


func _init(cual: Estilo, semilla: int, sus_favoritas := []) -> void:
	estilo = cual
	favoritas = sus_favoritas
	_azar.seed = semilla + 5000


func preparar_ronda(c: Colonia) -> void:
	if not c.mejoras_ofrecidas.is_empty():
		c.elegir_mejora(c.mejoras_ofrecidas[_azar.randi_range(0, 2)])
	for intento in 6:
		_comprar(c)
		if c.oro < 3 or c.cambiar_ofertas() != "":
			break
	_colocar(c)


func _comprar(c: Colonia) -> void:
	while true:
		var mejor := -1
		var mejor_valor := 0.0
		for n in c.tienda.size():
			if c.tienda[n] == "" or c.unidades[c.tienda[n]].precio > c.oro:
				continue
			var valor := _valor(c, c.tienda[n]) if estilo == Estilo.SENSATO else _azar.randf_range(0.1, 1.0)
			if valor > mejor_valor:
				mejor = n
				mejor_valor = valor
		if mejor < 0:
			return
		if c.comprar(mejor) != "":
			if not _hacer_sitio(c) or c.comprar(mejor) != "":
				return


## Prefiere completar tríos, luego lo que acerca a una sinergia y luego lo caro.
func _valor(c: Colonia, tipo: String) -> float:
	var u: Dictionary = c.unidades[tipo]
	var copias := c.copias(tipo, 1) + c.copias(tipo, 2) + c.copias(tipo, 3)
	var valor: float = u.precio * 0.5 + c.copias(tipo, 1) * 2.0 + c.copias(tipo, 2) * 1.5
	for clave: String in [u.familia, u.rol]:
		if favoritas.has(clave):
			valor += 1.0
	if copias == 0:
		var tipos := c.escuadrones.map(func(e: Dictionary) -> String: return e.tipo)
		valor += (_valor_de_sinergias(c, tipos + [tipo]) - _valor_de_sinergias(c, tipos)) / 150.0
		# Con el ejército hecho, un tipo nuevo solo compensa si es mejor que lo más flojo que tiene.
		if c.escuadrones.size() >= c.maximo_en_tablero() + 2:
			var flojo := c.escuadrones.map(_fuerza.bind(c)).min() as int
			valor = valor if u.precio * Combate.POR_NIVEL[0] > flojo else 0.0
	return valor


## Un nivel a medias cuenta un poco, para que vaya juntando las piezas.
func _valor_de_sinergias(c: Colonia, tipos: Array) -> float:
	var total := 0.0
	var cuenta := Sinergias.contar(tipos, c.unidades, c.sinergias)
	for clave: String in cuenta:
		var umbrales: Array = c.sinergias[clave].umbrales
		var nivel: int = cuenta[clave].nivel
		var valor := float(nivel)
		if nivel < umbrales.size():
			var desde: int = umbrales[nivel - 1] if nivel > 0 else 0
			valor += 0.4 * (cuenta[clave].cuantas - desde) / (umbrales[nivel] - desde)
		total += valor * VALOR_SINERGIA * (PREFERENCIA if favoritas.has(clave) else 100) / 100.0
	return total


func _fuerza(e: Dictionary, c: Colonia) -> int:
	return c.unidades[e.tipo].precio * Combate.POR_NIVEL[e.nivel - 1]


func _hacer_sitio(c: Colonia) -> bool:
	_colocar(c)
	if c.hueco_libre() >= 0:
		return true
	var peor: Dictionary = {}
	for e in c.escuadrones:
		if e.hueco >= 0 and (peor.is_empty() or _fuerza(e, c) < _fuerza(peor, c)):
			peor = e
	c.vender(peor.id)
	return true


## Los que van al tablero. El sensato mira a la vez la fuerza de cada uno y las sinergias que forman juntos.
func _elegir_equipo(c: Colonia) -> Array[Dictionary]:
	var quedan := c.escuadrones.duplicate()
	quedan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _fuerza(a, c) > _fuerza(b, c))
	if estilo == Estilo.AL_AZAR:
		return quedan.slice(0, c.maximo_en_tablero())
	var equipo: Array[Dictionary] = []
	var tipos := []
	while equipo.size() < c.maximo_en_tablero() and not quedan.is_empty():
		var mejor: Dictionary = {}
		var mejor_valor := -INF
		for e in quedan:
			var valor := _fuerza(e, c) + _valor_de_sinergias(c, tipos + [e.tipo])
			if valor > mejor_valor:
				mejor = e
				mejor_valor = valor
		equipo.append(mejor)
		tipos.append(mejor.tipo)
		quedan.erase(mejor)
	return equipo


func _colocar(c: Colonia) -> void:
	var salen := _elegir_equipo(c)
	var hueco := 0
	# Se vacía el tablero sobre los datos: es un reparto desde cero, no una jugada.
	for e in c.escuadrones:
		e.columna = -1
		e.fila = -1
		if salen.has(e):
			e.hueco = 100 + e.id
		else:
			e.hueco = hueco
			hueco += 1
	for e in salen:
		var u: Dictionary = c.unidades[e.tipo]
		var fila := 2 if u.alcance > 2000 else (0 if u.rol == "acorazado" else 1)
		var columnas := [3, 4, 2, 5, 1, 6, 0, 7]
		if estilo == Estilo.AL_AZAR:
			fila = _azar.randi_range(0, 3)
		var puesto := false
		for salto in Combate.FILAS:
			for columna: int in columnas:
				var f := (fila + salto) % Combate.FILAS
				if not puesto and c.ocupantes(columna, f, u.ancho).is_empty() and c.colocar(e.id, columna, f) == "":
					puesto = true
