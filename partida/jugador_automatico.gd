class_name JugadorAutomatico
extends RefCounted
## Juega solo: es el rival de la partida y también quien prueba el equilibrio en pruebas/simulador.gd.

enum Estilo { AL_AZAR, SENSATO }

## Cuánto vale en el tablero cada nivel de sinergia, en la misma medida que _fuerza: 100 = un escuadrón de 1 de oro.
const VALOR_SINERGIA := 250
## Un nivel de sinergia de sus favoritas vale este tanto por ciento de otro.
const PREFERENCIA := 200
## Cuánto pesa en una compra lo que mejora el ensayo, que va de -1 (caen todos los suyos) a 1 (caen todos los del otro).
const PESO_DEL_ENSAYO := 10.0
## Tope de combates por ronda y de pasos por combate: es lo que tarda en decidir.
const ENSAYOS_POR_RONDA := 14
const PASOS_DE_ENSAYO := 15 * Combate.PASOS_POR_SEGUNDO
## Cuánto vale cada mejora si le sirve a todo el ejército, en rondas ganadas de más de cada 100. Son aproximadas:
## salen de simular partidas en las que el rival la recibe tras la ronda 3.
const VALOR_DE_MEJORA := {"tiro_lejano": 22.0, "sangre_acida": 17.0, "primera_linea": 16.0, "nido_lleno": 14.0,
	"a_por_ellos": 12.0, "hermandad": 9.0, "veneno_lento": 2.0, "sangre_caliente": 5.0}

var estilo: Estilo
var favoritas: Array
## Ejército y mejoras del contrario, como los vio en el último combate. Con el ejército vacío, compra sin mirarlo.
var visto := []
var mejoras_vistas := []
## Lo que ha comprado porque le iba mejor contra ese ejército; sin ensayar habría elegido otra cosa.
var respuestas: Array[String] = []
## Para dejar de ensayar cuando ya no interesa lo que decida.
var con_prisa := false
var _ensayos := {}
var _azar := RandomNumberGenerator.new()


func _init(cual: Estilo, semilla: int, sus_favoritas := []) -> void:
	estilo = cual
	favoritas = sus_favoritas
	_azar.seed = semilla + 5000


## Por dónde sigue. manera: "sensato", o a lo que va siempre que puede ("combate", "dificil", "tienda", "descanso", "azar").
func elegir_camino(p: Partida, manera := "sensato") -> void:
	if not p.toca_elegir:
		return
	var hay := {}
	for sitio in p.salidas():
		hay[p.mapa[p.ronda - 1][sitio]] = sitio
	var orden: Array = [manera]
	match manera:
		"sensato":
			orden = ["descanso", "tienda", "combate"] if p.vidas == 1 else ["tienda", "combate", "descanso"] if p.vidas == 2 \
				else ["tienda", "dificil"]
		"tienda", "descanso":
			orden = [manera, "combate", "tienda", "descanso"]
		"combate":
			orden = ["combate", "tienda", "descanso"]
		"azar":
			orden = [hay.keys()[_azar.randi_range(0, hay.size() - 1)]]
	for cual: String in orden + ["dificil", "combate"]:
		if hay.has(cual) and p.elegir_camino(hay[cual]) == "":
			return


func preparar_ronda(c: Colonia) -> void:
	if not c.mejoras_ofrecidas.is_empty():
		c.elegir_mejora(_mejor_mejora(c))
	_ensayos.clear()
	respuestas.clear()
	for intento in 6:
		_comprar(c)
		if c.oro < 3 or c.cambiar_ofertas() != "":
			break
	_colocar(c)


func _comprar(c: Colonia) -> void:
	while true:
		var mejor := -1
		var mejor_valor := 0.0
		var sin_mirar := -1
		var valor_sin_mirar := 0.0
		for n in c.tienda.size():
			if c.tienda[n] == "" or c.precio_de_oferta(c.tienda[n]) > c.oro:
				continue
			var valor := _valor(c, c.tienda[n]) if estilo == Estilo.SENSATO else _azar.randf_range(0.1, 1.0)
			if valor > valor_sin_mirar:
				sin_mirar = n
				valor_sin_mirar = valor
			if valor > 0.0 and not visto.is_empty():
				valor += PESO_DEL_ENSAYO * _ganancia(c, c.tienda[n])
			if valor > mejor_valor:
				mejor = n
				mejor_valor = valor
		if mejor < 0:
			return
		var tipo := c.tienda[mejor]
		var responde := sin_mirar >= 0 and tipo != c.tienda[sin_mirar]
		if c.comprar(mejor) != "":
			if not _hacer_sitio(c) or c.comprar(mejor) != "":
				return
		if responde and not respuestas.has(tipo):
			respuestas.append(tipo)


# --- Mirar al contrario -------------------------------------------------------------------------

## Cuánto mejora el combate contra el ejército que vio si añade uno de ese tipo.
func _ganancia(c: Colonia, tipo: String) -> float:
	# Completar un trío ya vale mucho por sí solo.
	if c.copias(tipo, c.nivel_de_oferta()) == Colonia.COPIAS_PARA_SUBIR - 1:
		return 0.0
	var ahora: Variant = _ensayar(c, "")
	var con_el: Variant = _ensayar(c, tipo)
	return con_el - ahora if ahora != null and con_el != null else 0.0


## De -1 a 1, cómo le va con lo que tiene y uno más de ese tipo ("" = ninguno); null si ya no le quedan ensayos.
## Juega con un azar que no es el del combate de verdad: ensaya, no adivina.
func _ensayar(c: Colonia, con_tipo: String) -> Variant:
	var firma := str(c.escuadrones.map(func(e: Dictionary) -> Array: return [e.tipo, e.nivel]), con_tipo)
	if _ensayos.has(firma):
		return _ensayos[firma]
	if con_prisa or _ensayos.size() >= ENSAYOS_POR_RONDA:
		return null
	var como_estaban := c.escuadrones.duplicate(true)
	if con_tipo != "":
		c.escuadrones.append({"id": 0, "tipo": con_tipo, "nivel": c.nivel_de_oferta(), "columna": -1, "fila": -1, "hueco": 0})
	_colocar(c)
	var combate := Combate.new(c.unidades, visto, c.mi_ejercito(), 31, mejoras_vistas, c.mis_mejoras)
	c.escuadrones.assign(como_estaban)
	combate.separar_mas()
	while combate.ganador == Combate.EN_CURSO and combate.paso < PASOS_DE_ENSAYO and not con_prisa:
		combate.avanzar()
	_ensayos[firma] = combate.vida_que_queda(Combate.ROJO) - combate.vida_que_queda(Combate.AZUL)
	return _ensayos[firma]


# --- Valorar ------------------------------------------------------------------------------------

func _mejor_mejora(c: Colonia) -> String:
	if estilo == Estilo.AL_AZAR:
		return c.mejoras_ofrecidas[_azar.randi_range(0, 2)]
	var mejor := c.mejoras_ofrecidas[0]
	for cual in c.mejoras_ofrecidas:
		if valor_de_mejora(c, cual) > valor_de_mejora(c, mejor):
			mejor = cual
	return mejor


## Lo que le sirve una mejora al ejército que tiene ahora en el tablero.
func valor_de_mejora(c: Colonia, cual: String) -> float:
	var familias := {}
	var solitarios: Array[int] = []
	var total := 0
	var parte := 0
	for e in c.en_tablero():
		var u: Dictionary = c.unidades[e.tipo]
		var fuerza := _fuerza(e, c)
		total += fuerza
		parte += fuerza * int(_le_sirve(cual, u))
		familias[u.familia] = true
		if u.escuadron == "solitario":
			solitarios.append(fuerza)
	match cual:
		"despensa":
			return 1.8 * (c.reglas.rondas - c.ronda + 1)
		"noveno":
			return 8.0 if c.escuadrones.size() > c.maximo_en_tablero() else 3.0
		"colonia_mixta":
			return 1.4 * Combate.COLONIA_MIXTA * familias.size()
		"lobo_solitario":
			return 30.0 * solitarios[0] / total if solitarios.size() == 1 else 2.0
	return VALOR_DE_MEJORA[cual] * parte / maxi(1, total)


func _le_sirve(cual: String, u: Dictionary) -> bool:
	match cual:
		"tiro_lejano":
			return _de_lejos(u)
		"primera_linea":
			return not _de_lejos(u)
		"hermandad":
			return u.escuadron == "grupo"
		"nido_lleno":
			return u.escuadron == "enjambre"
		"sangre_acida":
			return u.familia == "hormigas"
		"a_por_ellos":
			return u.familia == "aracnidos"
		"veneno_lento":
			return u.rol == "venenoso"
	return true


func _de_lejos(u: Dictionary) -> bool:
	return u.alcance > 2000


## Prefiere completar tríos, luego lo que acerca a una sinergia y luego lo caro.
func _valor(c: Colonia, tipo: String) -> float:
	var u: Dictionary = c.unidades[tipo]
	var copias := c.copias(tipo, 1) + c.copias(tipo, 2) + c.copias(tipo, 3)
	var nivel := c.nivel_de_oferta()
	var valor: float = u.precio * 0.5 + c.copias(tipo, 1) * 2.0 + c.copias(tipo, 2) * (1.5 if nivel == 1 else 3.0)
	for clave: String in [u.familia, u.rol]:
		if favoritas.has(clave):
			valor += 1.0
	if copias == 0:
		var tipos := c.escuadrones.map(func(e: Dictionary) -> String: return e.tipo)
		valor += (_valor_de_sinergias(c, tipos + [tipo]) - _valor_de_sinergias(c, tipos)) / 150.0
		# Con el ejército hecho, un tipo nuevo solo compensa si es mejor que lo más flojo que tiene.
		if c.escuadrones.size() >= c.maximo_en_tablero() + 2:
			var flojo := c.escuadrones.map(_fuerza.bind(c)).min() as int
			valor = valor if u.precio * Combate.POR_NIVEL[nivel - 1] > flojo else 0.0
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
		var fila := 2 if _de_lejos(u) else (0 if u.rol == "acorazado" else 1)
		if _de_lejos(u) and c.mis_mejoras.has("tiro_lejano"):
			fila = Combate.FILAS - 1
		elif not _de_lejos(u) and c.mis_mejoras.has("primera_linea"):
			fila = 0
		var columnas := [3, 4, 2, 5, 1, 6, 0, 7]
		if estilo == Estilo.AL_AZAR:
			fila = _azar.randi_range(0, 3)
		var puesto := false
		for salto in Combate.FILAS:
			for columna: int in columnas:
				var f := (fila + salto) % Combate.FILAS
				if not puesto and c.ocupantes(columna, f, u.ancho).is_empty() and c.colocar(e.id, columna, f) == "":
					puesto = true
