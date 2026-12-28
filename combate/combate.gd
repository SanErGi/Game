class_name Combate
extends RefCounted
## El combate, sin nada visual: no conoce cámaras, modelos ni fotogramas.
##
## Reglas para que la misma semilla dé siempre el mismo resultado:
## - Solo enteros (posiciones en milímetros, tiempo en pasos de 1/20 s). La única operación con
##   decimales es la raíz cuadrada, que el estándar IEEE 754 obliga a redondear igual en todas partes.
## - Azar propio, que depende solo de la semilla.
## - En cada paso todos deciden mirando el mismo estado, y movimientos, daños y estados se aplican
##   a la vez: nadie gana por ir antes en la lista.

const PASOS_POR_SEGUNDO := 20
const PASOS_MAXIMOS := 60 * PASOS_POR_SEGUNDO
## Desde aquí nadie se cura y la armadura no cuenta, para que un combate atascado se decida antes del empate.
const PASOS_HASTA_AGOTARSE := 40 * PASOS_POR_SEGUNDO
const CASILLA := 2000
const COLUMNAS := 8
const FILAS := 4
const LIMITE_X := COLUMNAS * CASILLA / 2
const LIMITE_Y := FILAS * CASILLA
const PASOS_ENTRE_BUSQUEDAS := 8
# Mayor que la distancia máxima a la que dos cuerpos se apartan (dos rinocerontes con hueco amplio).
const CELDA := 2200
# Con un jefe en el tablero, que es más ancho.
const CELDA_CON_JEFE := 2700
const CELDAS_X := 8
const CELDAS_Y := 8

const AZUL := 0
const ROJO := 1
const EMPATE := 2
const EN_CURSO := -1

## Vida y daño según el nivel del escuadrón, en tanto por ciento.
const POR_NIVEL: Array[int] = [100, 180, 320]

## Armadura que da la sinergia Acorazado, a nivel 1.
const ARMADURA_ACORAZADO := 5
## La que ganan los propios acorazados con la sinergia completa, a nivel 1.
const ARMADURA_COMPLETA := 12
## Mejora Colonia mixta: tanto por ciento de vida y daño por cada familia distinta.
const COLONIA_MIXTA := 3
## Con los alados al completo, su daño en tanto por ciento.
const DANO_ALADOS := 140
## Por mucha armadura que haya, de cada golpe pasa al menos este tanto por ciento.
const GOLPE_MINIMO := 33

const PASOS_SALTO := 8
const PASOS_VENENO := 10  # El veneno hace daño cada medio segundo.
## Lo que tarda en verse un golpe normal desde que se da: hasta entonces, no se lanza una habilidad encima.
const PASOS_DE_GOLPE := 8
## Si el rival cae mientras dura el gesto, lo recibe otro que esté a esta distancia.
const AL_ALCANCE := 2500
## Sinergia de miriápodos: tanto por ciento de su vida que recuperan cada segundo.
const REGENERACION := 3

## Lo que tarda un jefe en pasar a su segunda mitad. Mientras, ni pelea ni se le puede herir.
const PASOS_CAMBIO := 50
## A los que tiene cerca los aparta al cambiar.
const ONDA_CAMBIO := 3600
## Las inmovilizaciones le duran este tanto por ciento.
const ATURDIR_JEFE := 40

enum Estado { ATURDIR, FRENAR, DEBILITAR, ACELERAR }

var paso := 0
var ganador := EN_CURSO
var cantidad := 0
## Para medir el rendimiento sin que baje el número de bichos.
var sin_bajas := false
## Hueco extra, en milímetros, entre compañeros del mismo escuadrón y de escuadrones distintos.
var hueco_escuadron := 0
var hueco_bando := 0
## Y entre rivales, para que en el choque se vea a cada uno.
var hueco_rival := 0

# Un elemento por bicho.
var bando := PackedInt32Array()
var escuadron := PackedInt32Array()
var x := PackedInt64Array()
var y := PackedInt64Array()
var x_antes := PackedInt64Array()
var y_antes := PackedInt64Array()
var vida := PackedInt64Array()
var vida_maxima := PackedInt64Array()
var escudo := PackedInt64Array()
## Lo que se resta a cada golpe. El veneno la ignora.
var armadura := PackedInt64Array()
var objetivo := PackedInt32Array()
var paso_ataque := PackedInt32Array()
## Último paso en que tomó parte en la habilidad de su escuadrón.
var paso_habilidad := PackedInt32Array()
var paso_muerte := PackedInt32Array()
var paso_herida := PackedInt32Array()
## Hasta qué paso dura cada estado; un vector por valor de Estado.
var estados: Array[PackedInt32Array] = []
var veneno_hasta := PackedInt32Array()
var salto_hasta := PackedInt32Array()
var radio := PackedInt64Array()
var _veneno := PackedInt64Array()
var _veneno_de := PackedInt32Array()
var _veneno_salta := PackedByteArray()
var _salto_x := PackedInt64Array()
var _salto_y := PackedInt64Array()
var _esquiva := PackedByteArray()
var _inmoviliza := PackedByteArray()
## Número de cada bicho dentro de su ejército. Los turnos se reparten con él: con el número
## global, un bando buscaría rival siempre unos pasos antes que el otro.
var _puesto := PackedInt32Array()
var _listo_en := PackedInt32Array()
var _dano := PackedInt64Array()
var _alcance := PackedInt64Array()
var _espera := PackedInt32Array()
var _velocidad := PackedInt64Array()
var _area := PackedInt64Array()

## Un diccionario por escuadrón: tipo, bando, nivel, columna, fila, primero, bichos, vida_total,
## habilidad, carga, cargas (veces lanzada), dano_recibido (carga habilidades) y,
## solo para el resumen, dano_hecho (vida y escudo que ha quitado) y aguantado (vida y escudo que ha perdido, más lo
## que han parado su armadura y sus esquivas).
var escuadrones: Array[Dictionary] = []
var vivos: Array[int] = [0, 0]
## Sinergias de cada bando, como las devuelve Sinergias.contar.
var sinergias: Array[Dictionary] = [{}, {}]
## Mejoras de cada bando (claves de datos/mejoras.json).
var mejoras: Array[Array] = [[], []]
## Lo que ha pasado y no se deduce del estado; lo usa la vista para los efectos.
## Cada uno: {paso, que, escuadron, x, y, radio}.
var eventos: Array[Dictionary] = []

var _azar: int
var _unidades: Dictionary
var _habilidades: Dictionary
var _golpes := PackedInt64Array()
var _danos_veneno := PackedInt64Array()
## El bicho que es el jefe, o -1. Sus datos están en datos/jefes.json.
var jefe := -1
var _cambio_hasta := -1
var _celda_lado := CELDA
## Para el resumen: lo que la armadura ha parado a cada bicho en este paso, y quién le ha pegado: {bicho: [[escuadrón, daño, es veneno]]}.
var _frenados := PackedInt64Array()
var _autores := {}
var _estados_nuevos: Array[PackedInt32Array] = []
var _venenos_nuevos: Array[PackedInt64Array] = []
var _saltos_nuevos: Array[PackedInt64Array] = []
var _empujones_nuevos: Array[PackedInt64Array] = []
## Lo que hará una habilidad cuando llegue el gesto o termine el salto: "paso", "autor", "o" (a quién) y sus efectos.
var _aplazados: Array[Dictionary] = []
## Hasta cuándo está cada bicho con el gesto de su habilidad. Mientras, no da golpes normales.
var _ocupado_hasta := PackedInt32Array()
## Charcos de ácido de las hormigas caídas en el paso anterior: [bicho, daño].
## Cuántos tienen a cada bicho como objetivo, al empezar el paso.
var _atacantes := PackedInt32Array()
var _acidos: Array[PackedInt64Array] = []
var _hormigas_han_vuelto: Array[bool] = [false, false]


## ejercito: lista de [tipo, columna, fila, nivel]; la fila 0 es la más cercana al rival y el nivel,
## de 1 a 3, se puede omitir.
func _init(unidades: Dictionary, azul: Array, rojo: Array, semilla: int,
		mejoras_azul: Array = [], mejoras_rojo: Array = []) -> void:
	_azar = semilla & 0x7fffffff
	_unidades = unidades
	_habilidades = DatosJuego.habilidades()
	for n in Estado.size():
		estados.append(PackedInt32Array())
	var ejercitos := [azul, rojo]
	mejoras = [mejoras_azul, mejoras_rojo]
	for lado in 2:
		sinergias[lado] = Sinergias.contar(
			ejercitos[lado].map(func(p: Array) -> String: return p[0]), unidades, DatosJuego.sinergias())
		for puesto: Array in ejercitos[lado]:
			_desplegar(lado, puesto[0], puesto[1], puesto[2], puesto[3] if puesto.size() > 3 else 1, semilla)
	_proteger_a_los_de_detras()
	_mejorar_ejercitos()
	x_antes = x.duplicate()
	y_antes = y.duplicate()


func nivel_sinergia(lado: int, cual: String) -> int:
	return sinergias[lado][cual].nivel if sinergias[lado].has(cual) else 0


func tiene_mejora(lado: int, cual: String) -> bool:
	return mejoras[lado].has(cual)


func separar_mas() -> void:
	hueco_escuadron = 380
	hueco_bando = 600
	hueco_rival = 220


func _desplegar(lado: int, tipo: String, columna: int, fila: int, nivel: int, semilla: int) -> void:
	var u: Dictionary = _unidades[tipo]
	var centro_x: int = columna * CASILLA + u.ancho * CASILLA / 2 - LIMITE_X
	var centro_y: int = fila * CASILLA + u.get("fondo", 1) * CASILLA / 2
	var por_fila: int = u.por_fila
	var bichos: int = u.bichos
	if u.escuadron == "enjambre" and tiene_mejora(lado, "nido_lleno"):
		bichos += 2
		por_fila += 1
	var filas: int = (bichos + por_fila - 1) / por_fila
	var vida_bicho: int = u.vida * POR_NIVEL[nivel - 1] / 100
	var escudo_bicho: int = vida_bicho * 20 * nivel_sinergia(lado, "escarabajos") / 100 if u.familia == "escarabajos" and not u.has("segunda") else 0
	var armadura_extra: int = [0, ARMADURA_ACORAZADO, ARMADURA_COMPLETA][nivel_sinergia(lado, "acorazado")] if u.rol == "acorazado" else 0
	var dano_bicho: int = u.dano * POR_NIVEL[nivel - 1] / 100
	if u.familia == "alados" and nivel_sinergia(lado, "alados") > 1:
		dano_bicho = dano_bicho * DANO_ALADOS / 100
	# El desorden depende solo del puesto: al comprar o mover un escuadrón, los demás no se mueven.
	var azar_partida := _azar
	_azar = _mezclar(semilla * 7919 + lado * 1009 + columna * 101 + fila * 13 + 1)
	_aleatorio(0, 1)
	escuadrones.append({
		"tipo": tipo, "bando": lado, "nivel": nivel, "columna": columna, "fila": fila,
		"primero": cantidad, "bichos": bichos, "vida_total": bichos * vida_bicho,
		"habilidad": u.habilidad, "carga": 0, "cargas": 0, "dano_recibido": 0, "dano_hecho": 0, "aguantado": 0,
	})
	if u.has("segunda"):
		jefe = cantidad
		_celda_lado = CELDA_CON_JEFE
		escuadrones[-1].segunda_mitad = false
	for n: int in bichos:
		var en_esta_fila := mini(por_fila, bichos - (n / por_fila) * por_fila)
		var px: int = centro_x + ((n % por_fila) * 2 - (en_esta_fila - 1)) * u.separacion / 2
		var py: int = centro_y + ((n / por_fila) * 2 - (filas - 1)) * u.separacion / 2
		# Pequeño desorden para que no parezcan soldaditos en formación.
		var desorden: int = u.separacion / 8
		px += _aleatorio(-desorden, desorden)
		py += _aleatorio(-desorden, desorden)
		_puesto.append(vivos[lado] + n)
		bando.append(lado)
		escuadron.append(escuadrones.size() - 1)
		x.append(px)
		y.append(py if lado == AZUL else -py)
		vida.append(vida_bicho)
		vida_maxima.append(vida_bicho)
		escudo.append(escudo_bicho)
		objetivo.append(-1)
		paso_ataque.append(-1000)
		paso_habilidad.append(-1000)
		_ocupado_hasta.append(-1)
		paso_muerte.append(-1)
		paso_herida.append(-1000)
		for estado in estados:
			estado.append(-1)
		veneno_hasta.append(-1)
		_veneno.append(0)
		_veneno_de.append(-1)
		_veneno_salta.append(0)
		salto_hasta.append(-1)
		_salto_x.append(0)
		_salto_y.append(0)
		_esquiva.append(int(u.familia == "alados" and nivel_sinergia(lado, "alados") > 0))
		_inmoviliza.append(int(u.familia == "aracnidos" and nivel_sinergia(lado, "aracnidos") > 0))
		armadura.append((u.armadura + armadura_extra) * POR_NIVEL[nivel - 1] / 100)
		_listo_en.append(_aleatorio(0, u.espera / 2))
		_dano.append(dano_bicho)
		_alcance.append(u.alcance)
		_espera.append(u.espera)
		_velocidad.append(u.velocidad)
		radio.append(u.radio)
		_area.append(u.area)
		cantidad += 1
	vivos[lado] += bichos
	_azar = azar_partida


## Las mejoras que cambian cómo empieza el ejército. Las demás actúan durante el combate.
func _mejorar_ejercitos() -> void:
	for lado in 2:
		if mejoras[lado].is_empty():
			continue
		var suyos := escuadrones.filter(func(e: Dictionary) -> bool: return e.bando == lado)
		var familias := {}
		var solitarios := 0
		for e: Dictionary in suyos:
			familias[_unidades[e.tipo].familia] = true
			solitarios += int(_unidades[e.tipo].escuadron == "solitario" and not _es_jefe(e))
		var extra := familias.size() * COLONIA_MIXTA if tiene_mejora(lado, "colonia_mixta") else 0
		for e: Dictionary in suyos:
			var u: Dictionary = _unidades[e.tipo]
			var mas_vida := extra
			var mas_dano := extra
			if u.escuadron == "enjambre" and tiene_mejora(lado, "nido_lleno"):
				mas_vida -= 10
			if u.alcance > 2000 and e.fila == FILAS - 1 and tiene_mejora(lado, "tiro_lejano"):
				mas_dano += 40
			if tiene_mejora(lado, "sangre_caliente"):
				e.carga = _habilidades[e.habilidad].cuanto / 2
			for i: int in miembros(e):
				vida[i] = vida[i] * (100 + mas_vida) / 100
				vida_maxima[i] = vida[i]
				_dano[i] = _dano[i] * (100 + mas_dano) / 100
				if e.fila == 0 and tiene_mejora(lado, "primera_linea") and not _es_jefe(e):
					escudo[i] += vida[i] / 4
				if u.escuadron == "solitario" and not _es_jefe(e) and solitarios == 1 and tiene_mejora(lado, "lobo_solitario"):
					_espera[i] /= 2
			e.vida_total = e.bichos * vida[e.primero]


## Acorazado, nivel 2: el escuadrón situado justo detrás de un acorazado también gana armadura.
## Quien ya la tiene por ser acorazado, o por otro que tenga delante, no la suma otra vez.
func _proteger_a_los_de_detras() -> void:
	for detras in escuadrones:
		var u: Dictionary = _unidades[detras.tipo]
		if u.rol == "acorazado" or nivel_sinergia(detras.bando, "acorazado") < 2:
			continue
		var protegido := escuadrones.any(func(delante: Dictionary) -> bool:
			var otro: Dictionary = _unidades[delante.tipo]
			return delante.bando == detras.bando and otro.rol == "acorazado" and detras.fila == delante.fila + 1 \
				and detras.columna < delante.columna + otro.ancho and delante.columna < detras.columna + u.ancho)
		if protegido:
			for i: int in miembros(detras):
				armadura[i] += ARMADURA_ACORAZADO * POR_NIVEL[detras.nivel - 1] / 100


func miembros(e: Dictionary) -> Array:
	return range(e.primero, e.primero + e.bichos)


func _es_jefe(e: Dictionary) -> bool:
	return e.primero == jefe


## Si el jefe está pasando a su segunda mitad.
func cambiando() -> bool:
	return paso <= _cambio_hasta


## De 0 a 1, la parte de su vida inicial que conserva un bando.
func vida_que_queda(lado: int) -> float:
	var queda := 0
	var total := 0
	for i in cantidad:
		if bando[i] == lado:
			queda += vida[i]
			total += vida_maxima[i]
	return float(queda) / maxi(1, total)


func agotados() -> bool:
	return paso >= PASOS_HASTA_AGOTARSE


func tiene(i: int, estado: Estado) -> bool:
	return paso <= estados[estado][i]


func avanzar() -> void:
	if ganador != EN_CURSO:
		return
	paso += 1
	x_antes = x.duplicate()
	y_antes = y.duplicate()
	_borrar_golpes()
	_mover_y_atacar()
	_golpes_aplazados()
	_hacer_dano_veneno()
	_lanzar_habilidades()
	_aplicar_estados()
	if not sin_bajas:
		_aplicar_golpes()
		_regenerar()
		_volver_hormigas()
		_comprobar_final()


func _borrar_golpes() -> void:
	_golpes = PackedInt64Array()
	_golpes.resize(cantidad)
	_danos_veneno = _golpes.duplicate()
	_frenados = _golpes.duplicate()
	_autores.clear()


func _mover_y_atacar() -> void:
	var celdas := _repartir_en_celdas()
	_atacantes = PackedInt32Array()
	_atacantes.resize(cantidad)
	for i in cantidad:
		if vida[i] > 0 and objetivo[i] >= 0:
			_atacantes[objetivo[i]] += 1
	var x_nueva := x.duplicate()
	var y_nueva := y.duplicate()
	for i in cantidad:
		if vida[i] <= 0:
			continue
		if paso <= _ocupado_hasta[i] and tiene(i, Estado.ATURDIR):
			_ocupado_hasta[i] += 1  # Se queda a medio gesto.
		if paso <= salto_hasta[i]:
			x_nueva[i] = clampi(x[i] + _salto_x[i], radio[i] - LIMITE_X, LIMITE_X - radio[i])
			y_nueva[i] = clampi(y[i] + _salto_y[i], radio[i] - LIMITE_Y, LIMITE_Y - radio[i])
			continue
		var o := objetivo[i]
		if o < 0 or vida[o] <= 0 or (paso + _puesto[i]) % PASOS_ENTRE_BUSQUEDAS == 0:
			o = _buscar_objetivo(i)
			objetivo[i] = o
		if o < 0:
			continue
		var velocidad := _velocidad[i]
		if tiene(i, Estado.ATURDIR) or (i == jefe and cambiando()):
			velocidad = 0
		elif tiene(i, Estado.FRENAR):
			velocidad = velocidad * 60 / 100
		var dx := x[o] - x[i]
		var dy := y[o] - y[i]
		var distancia := maxi(1, int(sqrt(float(dx * dx + dy * dy))))
		var hueco := distancia - radio[i] - radio[o]
		var mx := 0
		var my := 0
		if hueco > _alcance[i]:
			var avance := mini(velocidad, hueco)
			mx = dx * avance / distancia
			my = dy * avance / distancia
		elif paso >= _listo_en[i] and paso > _ocupado_hasta[i] and not tiene(i, Estado.ATURDIR) and not (i == jefe and cambiando()):
			_atacar(i, o)

		var avance_x := mx
		var avance_y := my
		var cede := false
		# Los cuerpos se apartan entre sí. Un bicho grande empuja más de lo que le empujan.
		var cx := _celda(x[i], CELDAS_X)
		var cy := _celda(y[i], CELDAS_Y)
		for vy in range(maxi(0, cy - 1), mini(CELDAS_Y, cy + 2)):
			for vx in range(maxi(0, cx - 1), mini(CELDAS_X, cx + 2)):
				for j: int in celdas[vy * CELDAS_X + vx]:
					if j == i:
						continue
					var sx := x[i] - x[j]
					var sy := y[i] - y[j]
					var minimo := radio[i] + radio[j]
					if bando[i] == bando[j]:
						minimo += hueco_escuadron if escuadron[i] == escuadron[j] else hueco_bando
					else:
						minimo += hueco_rival
					var d2 := sx * sx + sy * sy
					if d2 >= minimo * minimo:
						continue
					if d2 == 0:
						sx = 1 if i > j else -1
						d2 = 1
					var d := maxi(1, int(sqrt(float(d2))))
					var empuje := (minimo - d) * radio[j] / (radio[i] + radio[j])
					mx += sx * empuje / d
					my += sy * empuje / d
					# Si estorba justo delante, rodearlo en vez de empujar de frente.
					if hueco > _alcance[i] and -(sx * dx + sy * dy) * 2 > d * distancia:
						# Con hueco amplio, además espera su turno detrás en vez de apretar.
						if hueco_escuadron > 0 and bando[i] == bando[j]:
							cede = true
						var lado := 1 if (sx * dy - sy * dx) > 0 or (sx * dy == sy * dx and _puesto[i] % 2 == 0) else -1
						mx += lado * dy * velocidad / distancia / 2
						my -= lado * dx * velocidad / distancia / 2

		if cede:
			mx -= avance_x
			my -= avance_y
		var tope := _velocidad[i] * 3 / 2
		var m := int(sqrt(float(mx * mx + my * my)))
		if m > tope:
			mx = mx * tope / m
			my = my * tope / m
		x_nueva[i] = clampi(x[i] + mx, radio[i] - LIMITE_X, LIMITE_X - radio[i])
		y_nueva[i] = clampi(y[i] + my, radio[i] - LIMITE_Y, LIMITE_Y - radio[i])
	x = x_nueva
	y = y_nueva


# --- Ataques ------------------------------------------------------------------------------------

func _atacar(i: int, o: int) -> void:
	paso_ataque[i] = paso
	_listo_en[i] = paso + _espera_ahora(i)
	_golpear(i, o, _dano[i], _area[i])
	_cargar(escuadron[i], "atacar", 1000 / escuadrones[escuadron[i]].bichos)
	if _inmoviliza[i]:
		_inmoviliza[i] = 0
		_poner_estado(Estado.ATURDIR, o, 30)
	var u: Dictionary = _unidades[escuadrones[escuadron[i]].tipo]
	var venenoso := nivel_sinergia(bando[i], "venenoso")
	if u.rol == "venenoso" and venenoso > 0:
		_envenenar(i, o, maxi(1, _dano[i] * (30 if venenoso > 1 else 10) / 100), 60, false)
		if venenoso > 1:
			_poner_estado(Estado.FRENAR, o, 60)


func _espera_ahora(i: int) -> int:
	var espera := _espera[i]
	if tiene(i, Estado.ACELERAR):
		espera /= 2
	if _familia(i) == "hormigas" and nivel_sinergia(bando[i], "hormigas") > 0:
		var cerca := 0
		for j in cantidad:
			if j != i and bando[j] == bando[i] and vida[j] > 0 and _distancia(i, j) < 1800 \
					and _familia(j) == "hormigas":
				cerca += 1
		espera = espera * (100 - mini(30, cerca * 6)) / 100
	return maxi(4, espera)


func _golpear(autor: int, o: int, dano: int, zona: int) -> void:
	_anotar_golpe(autor, o, dano)
	if zona > 0:
		_golpear_zona(autor, x[o], y[o], dano, zona, o)


func _golpear_zona(autor: int, cx: int, cy: int, dano: int, zona: int, menos: int) -> void:
	for j in cantidad:
		if j != menos and vida[j] > 0 and bando[j] != bando[autor] and _dentro(j, cx, cy, zona):
			_anotar_golpe(autor, j, dano)


func _anotar_golpe(autor: int, o: int, dano: int) -> void:
	if o == jefe and cambiando():
		return
	if tiene(autor, Estado.DEBILITAR):
		dano = dano * 60 / 100
	if tiene(o, Estado.ATURDIR) and tiene_mejora(bando[autor], "a_por_ellos"):
		dano = dano * 150 / 100
	var entero := dano
	if not agotados():
		dano = maxi(maxi(1, dano * GOLPE_MINIMO / 100), dano - armadura[o])
	_golpes[o] += dano
	_frenados[o] += entero - dano
	_anotar_autor(autor, o, dano)


func _anotar_autor(autor: int, o: int, dano: int, es_veneno := false) -> void:
	if not _autores.has(o):
		_autores[o] = []
	_autores[o].append([escuadron[autor], dano, es_veneno])


## Reparte lo que de verdad ha perdido un bicho entre quienes le han pegado en este paso, según la fuerza de cada uno.
## Así, un golpe de 500 a un bicho al que le quedan 10 cuenta como 10.
func _repartir_dano(o: int, quitado: int) -> void:
	var total := 0
	for a: Array in _autores[o]:
		total += a[1]
	var llevan := 0
	var dado := 0
	for a: Array in _autores[o]:
		llevan += a[1]
		# Sobre el acumulado, para que al redondear no se pierda nada.
		var hasta := quitado * llevan / total
		escuadrones[a[0]].dano_hecho += hasta - dado
		dado = hasta


func _golpes_aplazados() -> void:
	var siguen: Array[Dictionary] = []
	for g in _aplazados:
		var autor: int = g.autor
		if vida[autor] <= 0:
			continue
		# Inmovilizado, el gesto se le queda a medias; en el aire, cae igual.
		if tiene(autor, Estado.ATURDIR) and paso > salto_hasta[autor]:
			g.paso += 1
		if g.paso > paso:
			siguen.append(g)
		else:
			_cumplir(g)
	_aplazados = siguen
	for a in _acidos:
		_golpear_zona(a[0], x[a[0]], y[a[0]], a[1], 1200, -1)
		_evento("acido", escuadron[a[0]], x[a[0]], y[a[0]], 1200)
	_acidos.clear()


func _cumplir(g: Dictionary) -> void:
	var autor: int = g.autor
	match g.get("que", ""):
		"furia":
			_poner_estado(Estado.ACELERAR, autor, g.pasos)
			return
		"blindaje":
			escudo[autor] += g.escudo
			return
		"red":
			for j: int in miembros(escuadrones[g.red]):
				if vida[j] > 0:
					_poner_estado(Estado.ATURDIR, j, g.pasos)
			return
		"liquido_toxico":
			for j in cantidad:
				if vida[j] > 0 and bando[j] != bando[autor] and _dentro(j, x[autor], y[autor], g.zona):
					_poner_estado(Estado.DEBILITAR, j, g.pasos)
			return
		"chorro_hirviendo":
			_golpear_zona(autor, g.x, g.y, g.dano, g.zona, -1)
			return
	var o: int = g.o
	if vida[o] <= 0:
		o = objetivo[autor]
		if not g.has("de_cerca") or o < 0 or vida[o] <= 0 or _distancia(autor, o) >= AL_ALCANCE:
			return
	if g.dano > 0:
		_golpear(autor, o, g.dano, g.zona)
	if g.has("aturdir"):
		_poner_estado(Estado.ATURDIR, o, g.aturdir)
	if g.has("veneno"):
		_envenenar(autor, o, g.veneno, g.pasos, g.get("salta", false))
	if g.has("lejos"):
		_lanzar_por_los_aires(o, g.get("x", x[autor]), g.get("y", y[autor]), g.lejos)


func _aplicar_golpes() -> void:
	for i in cantidad:
		if vida[i] <= 0 or (_golpes[i] == 0 and _danos_veneno[i] == 0):
			continue
		var golpe := _golpes[i]
		var e := escuadron[i]
		var escudo_antes := escudo[i]
		if golpe > 0 and _esquiva[i]:
			_esquiva[i] = 0
			escuadrones[e].aguantado += mini(golpe, vida[i] + escudo[i])
			golpe = 0
			_frenados[i] = 0
			# Solo le hace daño el veneno que ya llevaba.
			_autores[i] = _autores[i].filter(func(a: Array) -> bool: return a[2])
			_evento("esquiva", escuadron[i], x[i], y[i], 0)
		if golpe > 0 and escudo[i] > 0:
			var parado := mini(golpe, escudo[i])
			escudo[i] -= parado
			golpe -= parado
			if escudo[i] == 0 and _familia(i) == "escarabajos" and nivel_sinergia(bando[i], "escarabajos") > 1:
				_onda_de_escudo(i)
		golpe += _danos_veneno[i]
		var quitado := escudo_antes - escudo[i] + mini(vida[i], golpe)
		if quitado > 0:
			_repartir_dano(i, quitado)
		escuadrones[e].aguantado += quitado + _frenados[i]
		if golpe == 0:
			continue
		if i == jefe and not escuadrones[escuadron[i]].segunda_mitad and vida[i] - golpe <= vida_maxima[i] / 2:
			# Por fuerte que sea el golpe, la segunda mitad se juega siempre entera.
			golpe = vida[i] - vida_maxima[i] / 2
			_cambiar_jefe()
		vida[i] = maxi(0, vida[i] - golpe)
		paso_herida[i] = paso
		# Se divide el total acumulado: con cada golpe por separado, los pequeños se perderían al redondear.
		var antes: int = escuadrones[e].dano_recibido * 1000 / escuadrones[e].vida_total
		escuadrones[e].dano_recibido += golpe
		_cargar(e, "dano", escuadrones[e].dano_recibido * 1000 / escuadrones[e].vida_total - antes)
		if vida[i] == 0:
			paso_muerte[i] = paso
			vivos[bando[i]] -= 1
			_cargar(e, "baja", 1000)
			if _familia(i) == "hormigas" and tiene_mejora(bando[i], "sangre_acida"):
				_acidos.append(PackedInt64Array([i, vida_maxima[i] * 40 / 100]))
			if tiene_mejora(bando[i], "hermandad") and _unidades[escuadrones[e].tipo].escuadron == "grupo":
				for j: int in miembros(escuadrones[e]):
					if vida[j] > 0:
						vida[j] = mini(vida_maxima[j], vida[j] + vida_maxima[j] * 35 / 100)
			if _veneno_salta[i] and paso <= veneno_hasta[i]:
				_saltar_veneno(i)


## A media vida, el jefe pasa a los números y la habilidad de "segunda", en datos/jefes.json.
func _cambiar_jefe() -> void:
	var e := escuadrones[escuadron[jefe]]
	var nuevo: Dictionary = _unidades[e.tipo].segunda
	e.segunda_mitad = true
	e.habilidad = nuevo.habilidad
	e.carga = 0
	armadura[jefe] = nuevo.armadura
	_velocidad[jefe] = nuevo.velocidad
	_espera[jefe] = nuevo.espera
	_cambio_hasta = paso + PASOS_CAMBIO
	veneno_hasta[jefe] = -1
	for estado in estados:
		estado[jefe] = -1
	_evento("cambio", escuadron[jefe], x[jefe], y[jefe], ONDA_CAMBIO)
	for j in cantidad:
		if vida[j] > 0 and bando[j] != bando[jefe] and _dentro(j, x[jefe], y[jefe], ONDA_CAMBIO):
			_lanzar_por_los_aires(j, x[jefe], y[jefe], 1800)
	_aplicar_saltos()


## Escarabajos, nivel 2.
func _onda_de_escudo(i: int) -> void:
	_evento("onda", escuadron[i], x[i], y[i], 1600)
	for j in cantidad:
		if vida[j] > 0 and bando[j] != bando[i] and _dentro(j, x[i], y[i], 1600):
			_lanzar_por_los_aires(j, x[i], y[i], 1000)
	_aplicar_saltos()


## Miriápodos: a los que siguen vivos les vuelven a crecer las patas.
func _regenerar() -> void:
	if paso % PASOS_POR_SEGUNDO != 0 or agotados():
		return
	for i in cantidad:
		if vida[i] > 0 and _familia(i) == "miriapodos" and nivel_sinergia(bando[i], "miriapodos") > 0:
			vida[i] = mini(vida_maxima[i], vida[i] + vida_maxima[i] * REGENERACION / 100)


## Hormigas, nivel 2: al caer la mitad, la mitad de las caídas vuelve con media vida donde cayó.
func _volver_hormigas() -> void:
	for lado in 2:
		if _hormigas_han_vuelto[lado] or nivel_sinergia(lado, "hormigas") < 2:
			continue
		var total := 0
		var caidas: Array[int] = []
		for i in cantidad:
			if bando[i] == lado and _familia(i) == "hormigas":
				total += 1
				if vida[i] <= 0:
					caidas.append(i)
		if caidas.size() * 2 < total:
			continue
		_hormigas_han_vuelto[lado] = true
		for n in range(0, caidas.size(), 2):
			var i := caidas[n]
			vida[i] = vida_maxima[i] / 2
			veneno_hasta[i] = -1
			paso_muerte[i] = -1
			objetivo[i] = -1
			vivos[lado] += 1
			_evento("vuelve", escuadron[i], x[i], y[i], 500)


# --- Estados ------------------------------------------------------------------------------------
# Se apuntan durante el paso y se aplican al final.

func _poner_estado(estado: Estado, i: int, pasos: int) -> void:
	if i == jefe:
		if cambiando():
			return
		if estado == Estado.ATURDIR:
			pasos = pasos * ATURDIR_JEFE / 100
	_estados_nuevos.append(PackedInt32Array([estado, i, paso + pasos]))


func _envenenar(autor: int, o: int, dano: int, pasos: int, salta: bool) -> void:
	if o == jefe and cambiando():
		return
	if tiene_mejora(bando[autor], "veneno_lento"):
		pasos *= 2
	_venenos_nuevos.append(PackedInt64Array([autor, o, dano, paso + pasos, int(salta)]))


## Mueve a un bicho por el aire hasta un punto; mientras tanto, ni ataca ni choca.
func _saltar_a(i: int, destino_x: int, destino_y: int) -> void:
	_saltos_nuevos.append(PackedInt64Array([i, (destino_x - x[i]) / PASOS_SALTO, (destino_y - y[i]) / PASOS_SALTO]))


func _lanzar_por_los_aires(j: int, desde_x: int, desde_y: int, lejos: int) -> void:
	if j == jefe:
		return
	var dx := x[j] - desde_x
	var dy := y[j] - desde_y
	var d := maxi(1, int(sqrt(float(dx * dx + dy * dy))))
	# A los grandes cuesta más lanzarlos.
	lejos = lejos * 340 / maxi(340, radio[j])
	_empujones_nuevos.append(PackedInt64Array([j, dx * lejos / d / PASOS_SALTO, dy * lejos / d / PASOS_SALTO]))


func _aplicar_estados() -> void:
	for n in _estados_nuevos:
		estados[n[0]][n[1]] = maxi(estados[n[0]][n[1]], n[2])
	_estados_nuevos.clear()
	for v in _venenos_nuevos:
		var o := v[1]
		# Un veneno no se acumula con otro: manda el más fuerte.
		if paso > veneno_hasta[o] or v[2] >= _veneno[o]:
			_veneno[o] = v[2]
			_veneno_de[o] = v[0]
			veneno_hasta[o] = v[3]
			_veneno_salta[o] = v[4]
	_venenos_nuevos.clear()
	_aplicar_saltos()


## Si en el mismo paso uno salta y además lo empujan, manda el empujón, sea del bando que sea.
func _aplicar_saltos() -> void:
	for s in _saltos_nuevos + _empujones_nuevos:
		_salto_x[s[0]] = s[1]
		_salto_y[s[0]] = s[2]
		salto_hasta[s[0]] = paso + PASOS_SALTO
	_saltos_nuevos.clear()
	_empujones_nuevos.clear()


func _hacer_dano_veneno() -> void:
	if paso % PASOS_VENENO != 0:
		return
	for i in cantidad:
		if vida[i] > 0 and paso <= veneno_hasta[i]:
			_danos_veneno[i] = _veneno[i]
			_anotar_autor(_veneno_de[i], i, _veneno[i], true)


func _saltar_veneno(muerto: int) -> void:
	var otro := -1
	for j in cantidad:
		if vida[j] > 0 and bando[j] == bando[muerto] and (otro < 0 or _distancia(muerto, j) < _distancia(muerto, otro)):
			otro = j
	if otro >= 0:
		_evento("veneno", escuadron[_veneno_de[muerto]], x[otro], y[otro], 600)
		_envenenar(_veneno_de[muerto], otro, _veneno[muerto], 100, true)


# --- Habilidades --------------------------------------------------------------------------------

## como: "tiempo" (1 por paso), "atacar" (1000 = un ataque de cada miembro),
## "dano" (1000 = toda la vida del escuadrón) o "baja" (1000 por compañera caída).
func _cargar(e: int, como: String, cuanto: int) -> void:
	if _habilidades[escuadrones[e].habilidad].carga == como:
		escuadrones[e].carga += cuanto


func carga_de(e: int) -> float:
	return clampf(float(escuadrones[e].carga) / _habilidades[escuadrones[e].habilidad].cuanto, 0.0, 1.0)


func _lanzar_habilidades() -> void:
	var listos: Array[int] = []
	for e in escuadrones.size():
		_cargar(e, "tiempo", 1)
		if escuadrones[e].carga < _habilidades[escuadrones[e].habilidad].cuanto:
			continue
		if _capaces(e).size() > 0 and not (_es_jefe(escuadrones[e]) and cambiando()) and _han_acabado(e):
			listos.append(e)
	for e in listos:
		if _lanzar(e, _capaces(e)):
			escuadrones[e].carga = 0
			escuadrones[e].cargas += 1


## Si alguno tiene un golpe normal a medias, el escuadrón espera a que lo termine y nadie empieza otro.
func _han_acabado(e: int) -> bool:
	var suyos := miembros(escuadrones[e])
	if suyos.all(func(i: int) -> bool: return vida[i] <= 0 or paso - paso_ataque[i] >= PASOS_DE_GOLPE):
		return true
	for i: int in suyos:
		_ocupado_hasta[i] = maxi(_ocupado_hasta[i], paso + 1)
	return false


## Miembros vivos que pueden lanzar: ni inmovilizados ni en el aire.
func _capaces(e: int) -> Array[int]:
	var lista: Array[int] = []
	for i: int in miembros(escuadrones[e]):
		if vida[i] > 0 and not tiene(i, Estado.ATURDIR) and paso > salto_hasta[i]:
			lista.append(i)
	return lista


## Devuelve false si no hay a quién lanzarla; entonces la barra sigue llena.
func _lanzar(e: int, capaces: Array[int]) -> bool:
	var datos: Dictionary = _habilidades[escuadrones[e].habilidad]
	var lider := capaces[0]
	var o := objetivo[lider]
	if o < 0 or vida[o] <= 0:
		return false
	# Con menos miembros, la habilidad pierde fuerza.
	var fuerza: int = capaces.size() * 100 / escuadrones[e].bichos
	var pasos: int = datos.pasos * fuerza / 100
	var zona: int = datos.radio
	var ex := x[o]
	var ey := y[o]
	var gesto: int = datos.gesto
	var lanzan := capaces
	match escuadrones[e].habilidad:
		"marea":
			for n in capaces.size():
				var i := capaces[n]
				objetivo[i] = o
				var dx := x[i] - ex
				var dy := y[i] - ey
				var d := maxi(1, int(sqrt(float(dx * dx + dy * dy))))
				var cerca := radio[i] + radio[o] + 150
				if d > cerca:
					_saltar_a(i, ex + dx * cerca / d, ey + dy * cerca / d)
				_aplazar(gesto, i, o, {"dano": _dano[i] * datos.dano / 100})
			_poner_estado(Estado.ATURDIR, o, pasos)
			zona = 700
		"furia":
			# La excepción: crece con las bajas, así que no se le resta fuerza.
			for i in capaces:
				_aplazar(gesto, i, o, {"que": "furia", "pasos": datos.pasos})
			ex = x[lider]
			ey = y[lider]
			zona = 900
		"aguijonazo":
			lanzan = _con_rival_cerca(capaces)
			for i in lanzan:
				_aplazar(gesto, i, objetivo[i], {"de_cerca": true, "dano": _dano[i] * datos.dano / 100, "aturdir": datos.pasos})
			zona = 700
		"red":
			_aplazar(gesto, lider, o, {"que": "red", "red": escuadron[o], "pasos": pasos})
			zona = 1300
		"aguijon":
			_aplazar(gesto, lider, o, {"de_cerca": true, "veneno": _dano[lider] * datos.dano / 100, "pasos": datos.pasos, "salta": true})
			zona = 600
		"liquido_toxico":
			ex = x[lider]
			ey = y[lider]
			_aplazar(gesto, lider, o, {"que": "liquido_toxico", "zona": zona, "pasos": pasos})
		"chorro_hirviendo":
			_aplazar(gesto, lider, o, {"que": "chorro_hirviendo", "x": ex, "y": ey, "zona": zona,
				"dano": _dano[lider] * datos.dano * fuerza / 10000})
		"embestida":
			_embestir(lider, o, datos)
		"tajo":
			for j in cantidad:
				if vida[j] > 0 and bando[j] != bando[lider] and vida[j] < vida[o]:
					o = j
			ex = x[o]
			ey = y[o]
			_saltar_junto_a(lider, o)
			_aplazar(gesto, lider, o, {"dano": _dano[lider] * datos.dano / 100})
			zona = 700
		"pasada":
			# Los de atrás: los más alejados del centro, hacia su lado del tablero.
			for j in cantidad:
				if vida[j] > 0 and bando[j] != bando[lider] and (y[j] - y[o]) * (1 if bando[j] == AZUL else -1) > 0:
					o = j
			ex = x[o]
			ey = y[o]
			for n in capaces.size():
				var i := capaces[n]
				_saltar_junto_a(i, o, (n * 2 - capaces.size() + 1) * 450)
				_aplazar(gesto, i, o, {"dano": _dano[i] * datos.dano / 100, "zona": zona})
		"patada":
			lanzan = _con_rival_cerca(capaces)
			for i in lanzan:
				_aplazar(gesto, i, objetivo[i], {"de_cerca": true, "dano": _dano[i] * datos.dano / 100, "lejos": 1800})
			zona = 900
		"picado":
			var elegidos := {}
			for i in capaces:
				var rival := _rival_sin_elegir(i, elegidos)
				elegidos[rival] = true
				_saltar_junto_a(i, rival)
				_aplazar(gesto, i, rival, {"dano": _dano[i] * datos.dano / 100,
					"veneno": maxi(1, _dano[i] * datos.veneno / 100), "pasos": datos.pasos})
			zona = 700
		"blindaje":
			for i in capaces:
				_aplazar(gesto, i, o, {"que": "blindaje", "escudo": vida_maxima[i] * datos.dano / 100})
			ex = x[lider]
			ey = y[lider]
			zona = 900
		"tenaza":
			if _distancia(lider, o) - radio[lider] - radio[o] > 1500:
				return false
			# Lo estampa contra el compañero que tenga más cerca; si está solo, contra el suelo.
			var blanco := -1
			for j in cantidad:
				if j != o and vida[j] > 0 and bando[j] == bando[o] and (blanco < 0 or _distancia(o, j) < _distancia(o, blanco)):
					blanco = j
			if blanco >= 0:
				ex = x[blanco]
				ey = y[blanco]
				_empujones_nuevos.append(PackedInt64Array([o, (ex - x[o]) / PASOS_SALTO, (ey - y[o]) / PASOS_SALTO]))
			_poner_estado(Estado.ATURDIR, o, datos.pasos)
			_aplazar(gesto, lider, o, {"dano": _dano[lider] * datos.dano / 100, "zona": zona})
		"estampida":
			# Hacia el más lejano, para que cruce el tablero.
			for j in cantidad:
				if vida[j] > 0 and bando[j] != bando[lider] and _distancia(lider, j) > _distancia(lider, o):
					o = j
			var fin := _embestir(lider, o, datos)
			ex = fin.x
			ey = fin.y
		"mordisco_venenoso":
			for i in capaces:
				if objetivo[i] >= 0 and vida[objetivo[i]] > 0:
					_aplazar(gesto, i, objetivo[i], {"de_cerca": true, "dano": _dano[i] * datos.dano / 100,
						"veneno": maxi(1, _dano[i] * datos.veneno / 100), "pasos": datos.pasos})
			zona = 700
	if lanzan.is_empty():
		return false
	for i in lanzan:
		paso_habilidad[i] = paso
		_ocupado_hasta[i] = paso + datos.ocupa
	_evento("habilidad", e, ex, ey, zona)
	return true


## El enemigo vivo más cercano que no esté en la lista; si ya están todos, el más cercano.
func _rival_sin_elegir(i: int, elegidos: Dictionary) -> int:
	var mejor := -1
	for j in cantidad:
		if vida[j] <= 0 or bando[j] == bando[i]:
			continue
		if mejor < 0 or (elegidos.has(mejor) and not elegidos.has(j)) \
				or (elegidos.has(mejor) == elegidos.has(j) and _distancia(i, j) < _distancia(i, mejor)):
			mejor = j
	return mejor


func _con_rival_cerca(quienes: Array[int]) -> Array[int]:
	return quienes.filter(func(i: int) -> bool:
		return objetivo[i] >= 0 and vida[objetivo[i]] > 0 and _distancia(i, objetivo[i]) < AL_ALCANCE)


func _aplazar(pasos: int, autor: int, o: int, efectos: Dictionary) -> void:
	var g := {"paso": paso + pasos, "autor": autor, "o": o, "dano": 0, "zona": 0}
	g.merge(efectos, true)
	_aplazados.append(g)


## a_un_lado: para que los que saltan sobre el mismo no caigan en el mismo punto.
func _saltar_junto_a(i: int, o: int, a_un_lado := 0) -> void:
	objetivo[i] = o
	var dx := x[i] - x[o]
	var dy := y[i] - y[o]
	var d := maxi(1, int(sqrt(float(dx * dx + dy * dy))))
	var cerca := radio[i] + radio[o] + 100
	_saltar_a(i, x[o] + (dx * cerca - dy * a_un_lado) / d, y[o] + (dy * cerca + dx * a_un_lado) / d)


## Devuelve dónde acaba.
func _embestir(i: int, o: int, datos: Dictionary) -> Vector2i:
	var lejos: int = datos.get("lejos", 4500)
	var dx := x[o] - x[i]
	var dy := y[o] - y[i]
	var d := maxi(1, int(sqrt(float(dx * dx + dy * dy))))
	for j in cantidad:
		if vida[j] <= 0 or bando[j] == bando[i]:
			continue
		var jx := x[j] - x[i]
		var jy := y[j] - y[i]
		var adelante := (jx * dx + jy * dy) / d
		var a_un_lado := absi(jx * dy - jy * dx) / d
		if adelante > 0 and adelante < lejos + radio[i] and a_un_lado < datos.radio + radio[j]:
			# A cada uno, cuando llega hasta él.
			var tarda := clampi((adelante - radio[i] - radio[j]) * PASOS_SALTO / lejos + 1, 1, PASOS_SALTO)
			_aplazar(tarda, i, j, {"dano": _dano[i] * datos.dano / 100, "aturdir": datos.pasos, "x": x[i], "y": y[i], "lejos": 1500})
	var fin := Vector2i(x[i] + dx * lejos / d, y[i] + dy * lejos / d)
	_saltar_a(i, fin.x, fin.y)
	var tope := Vector2i(LIMITE_X - radio[i], LIMITE_Y - radio[i])
	return fin.clamp(-tope, tope)


func _evento(que: String, e: int, ex: int, ey: int, zona: int) -> void:
	eventos.append({"paso": paso, "que": que, "escuadron": e, "x": ex, "y": ey, "radio": zona})


# --- Utilidades ---------------------------------------------------------------------------------

func _familia(i: int) -> String:
	return _unidades[escuadrones[escuadron[i]].tipo].familia


func _distancia(i: int, j: int) -> int:
	var dx := x[j] - x[i]
	var dy := y[j] - y[i]
	return int(sqrt(float(dx * dx + dy * dy)))


func _dentro(j: int, cx: int, cy: int, zona: int) -> bool:
	var dx := x[j] - cx
	var dy := y[j] - cy
	return dx * dx + dy * dy <= zona * zona


func _comprobar_final() -> void:
	if vivos[AZUL] == 0 and vivos[ROJO] == 0:
		ganador = EMPATE
	elif vivos[ROJO] == 0:
		ganador = AZUL
	elif vivos[AZUL] == 0:
		ganador = ROJO
	elif paso >= PASOS_MAXIMOS:
		ganador = EMPATE


func _buscar_objetivo(i: int) -> int:
	var mejor := -1
	var mejor_d := 0
	for j in cantidad:
		if vida[j] <= 0 or bando[j] == bando[i]:
			continue
		var d := maxi(0, _distancia(i, j) - radio[j])
		if j == objetivo[i]:
			d -= 300  # No cambiar de objetivo por una diferencia mínima.
		elif hueco_rival > 0:
			# Con separación amplia, prefieren rivales con menos gente encima: el frente se abre.
			d += mini(6, _atacantes[j]) * 250 * 340 / radio[j]
		if mejor < 0 or d < mejor_d:
			mejor = j
			mejor_d = d
	return mejor


func _celda(valor: int, total: int) -> int:
	return clampi((valor + LIMITE_X) / _celda_lado, 0, total - 1)


func _repartir_en_celdas() -> Array[PackedInt32Array]:
	var celdas: Array[PackedInt32Array] = []
	celdas.resize(CELDAS_X * CELDAS_Y)
	for i in cantidad:
		if vida[i] > 0:
			celdas[_celda(y[i], CELDAS_Y) * CELDAS_X + _celda(x[i], CELDAS_X)].append(i)
	return celdas


func vida_escuadron(e: int) -> int:
	var total := 0
	for i: int in miembros(escuadrones[e]):
		total += vida[i]
	return total


## Resumen del estado: si dos combates dan la misma huella en cada paso, son idénticos.
func huella() -> int:
	return hash([paso, x, y, vida, escudo, objetivo, estados, veneno_hasta, salto_hasta, _listo_en, _ocupado_hasta, _aplazados, _acidos, _azar, _cambio_hasta])


## Generador congruencial (constantes de "minimal standard"): idéntico en cualquier versión de Godot.
## Sin mezclar, dos semillas parecidas dan números desplazados siempre lo mismo: un bando
## sacaría en todas las partidas casi los del otro, y con ejércitos iguales eso daba ventaja.
func _mezclar(semilla: int) -> int:
	for vuelta in 3:
		semilla = ((semilla ^ (semilla >> 15)) * 0x2c1b3c6d) & 0x7fffffff
	return semilla ^ (semilla >> 15)


func _aleatorio(desde: int, hasta: int) -> int:
	_azar = (_azar * 48271 + 11) % 2147483647
	return desde + _azar % (hasta - desde + 1)
