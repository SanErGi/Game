class_name JugadorAutomatico
extends RefCounted
## Juega partidas solo, para probar el equilibrio. No es un buen jugador: es siempre el mismo.

enum Estilo { AL_AZAR, SENSATO }

var estilo: Estilo
var _azar := RandomNumberGenerator.new()


func _init(cual: Estilo, semilla: int) -> void:
	estilo = cual
	_azar.seed = semilla + 5000


func preparar_ronda(p: Partida) -> void:
	if not p.mejoras_ofrecidas.is_empty():
		p.elegir_mejora(p.mejoras_ofrecidas[_azar.randi_range(0, 2)])
	for intento in 6:
		_comprar(p)
		if p.oro < 3 or p.cambiar_ofertas() != "":
			break
	_colocar(p)


func _comprar(p: Partida) -> void:
	while true:
		var mejor := -1
		var mejor_valor := 0.0
		for n in p.tienda.size():
			if p.tienda[n] == "" or p.unidades[p.tienda[n]].precio > p.oro:
				continue
			var valor := _valor(p, p.tienda[n]) if estilo == Estilo.SENSATO else _azar.randf_range(0.1, 1.0)
			if valor > mejor_valor:
				mejor = n
				mejor_valor = valor
		if mejor < 0:
			return
		if p.comprar(mejor) != "":
			if not _hacer_sitio(p) or p.comprar(mejor) != "":
				return


## Prefiere completar tríos, luego sinergias y luego lo caro.
func _valor(p: Partida, tipo: String) -> float:
	var u: Dictionary = p.unidades[tipo]
	var valor: float = u.precio * 0.5 + p.copias(tipo, 1) * 2.0 + p.copias(tipo, 2) * 1.5
	if p.copias(tipo, 1) + p.copias(tipo, 2) + p.copias(tipo, 3) == 0:
		for otro: String in p.unidades:
			if p.copias(otro, 1) + p.copias(otro, 2) + p.copias(otro, 3) > 0:
				valor += 0.4 * float(p.unidades[otro].familia == u.familia)
				valor += 0.4 * float(u.rol != "" and p.unidades[otro].rol == u.rol)
		# Con el ejército hecho, un tipo nuevo solo compensa si es mejor que lo más flojo que tiene.
		if p.escuadrones.size() >= p.maximo_en_tablero() + 2:
			var flojo := p.escuadrones.map(_fuerza.bind(p)).min() as int
			valor = valor if u.precio * Combate.POR_NIVEL[0] > flojo else 0.0
	return valor


func _fuerza(e: Dictionary, p: Partida) -> int:
	return p.unidades[e.tipo].precio * Combate.POR_NIVEL[e.nivel - 1]


func _hacer_sitio(p: Partida) -> bool:
	_colocar(p)
	if p.hueco_libre() >= 0:
		return true
	var peor: Dictionary = p.escuadrones[0]
	for e in p.escuadrones:
		if _fuerza(e, p) < _fuerza(peor, p):
			peor = e
	p.vender(peor.id)
	return p.hueco_libre() >= 0


func _colocar(p: Partida) -> void:
	var orden := p.escuadrones.duplicate()
	orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _fuerza(a, p) > _fuerza(b, p))
	var hueco := 0
	var salen := orden.slice(0, p.maximo_en_tablero())
	# Se vacía el tablero sobre los datos: es un reparto desde cero, no una jugada.
	for e: Dictionary in orden:
		e.columna = -1
		e.fila = -1
		if salen.has(e):
			e.hueco = 100 + e.id
		else:
			e.hueco = hueco
			hueco += 1
	for e: Dictionary in salen:
		var u: Dictionary = p.unidades[e.tipo]
		var fila := 2 if u.alcance > 2000 else (0 if u.rol == "acorazado" else 1)
		var columnas := [3, 4, 2, 5, 1, 6, 0, 7]
		if estilo == Estilo.AL_AZAR:
			fila = _azar.randi_range(0, 3)
		var puesto := false
		for salto in Combate.FILAS:
			for columna: int in columnas:
				var f := (fila + salto) % Combate.FILAS
				if not puesto and p.ocupantes(columna, f, u.ancho).is_empty() and p.colocar(e.id, columna, f) == "":
					puesto = true
