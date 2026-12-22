class_name Combate
extends RefCounted
## El combate, sin nada visual: no conoce cámaras, modelos ni fotogramas.
##
## Reglas para que la misma semilla dé siempre el mismo resultado:
## - Solo enteros (posiciones en milímetros, tiempo en pasos de 1/20 s). La única operación con
##   decimales es la raíz cuadrada, que el estándar IEEE 754 obliga a redondear igual en todas partes.
## - Azar propio, que depende solo de la semilla.
## - En cada paso todos deciden mirando el mismo estado, y movimientos y daños se aplican a la vez:
##   nadie gana por ir antes en la lista.

const PASOS_POR_SEGUNDO := 20
const PASOS_MAXIMOS := 60 * PASOS_POR_SEGUNDO
const CASILLA := 2000
const COLUMNAS := 8
const FILAS := 4
const LIMITE_X := COLUMNAS * CASILLA / 2
const LIMITE_Y := FILAS * CASILLA
const PASOS_ENTRE_BUSQUEDAS := 8
# Mayor que la distancia máxima a la que dos cuerpos se apartan (dos rinocerontes con hueco amplio).
const CELDA := 2200
const CELDAS_X := 8
const CELDAS_Y := 8

const AZUL := 0
const ROJO := 1
const EMPATE := 2
const EN_CURSO := -1

var paso := 0
var ganador := EN_CURSO
var cantidad := 0
## Para medir el rendimiento sin que baje el número de bichos.
var sin_bajas := false
## Hueco extra, en milímetros, entre compañeros del mismo escuadrón y de escuadrones distintos.
var hueco_escuadron := 0
var hueco_bando := 0

# Un elemento por bicho.
var bando := PackedInt32Array()
var escuadron := PackedInt32Array()
var x := PackedInt64Array()
var y := PackedInt64Array()
var x_antes := PackedInt64Array()
var y_antes := PackedInt64Array()
var vida := PackedInt64Array()
var vida_maxima := PackedInt64Array()
var objetivo := PackedInt32Array()
var paso_ataque := PackedInt32Array()
var paso_muerte := PackedInt32Array()
var paso_herida := PackedInt32Array()
var _listo_en := PackedInt32Array()
var _dano := PackedInt64Array()
var _alcance := PackedInt64Array()
var _espera := PackedInt32Array()
var _velocidad := PackedInt64Array()
var radio := PackedInt64Array()
var _area := PackedInt64Array()

## Un diccionario por escuadrón: tipo, bando, primero, bichos, vida_total.
var escuadrones: Array[Dictionary] = []
var vivos: Array[int] = [0, 0]

var _azar: int


## ejercito: lista de [tipo, columna, fila]; la fila 0 es la más cercana al rival.
func _init(unidades: Dictionary, azul: Array, rojo: Array, semilla: int) -> void:
	_azar = semilla & 0x7fffffff
	for lado in 2:
		for puesto: Array in (azul if lado == AZUL else rojo):
			_desplegar(unidades, lado, puesto[0], int(puesto[1]), int(puesto[2]))
	x_antes = x.duplicate()
	y_antes = y.duplicate()


func separar_mas() -> void:
	hueco_escuadron = 380
	hueco_bando = 600


func _desplegar(unidades: Dictionary, lado: int, tipo: String, columna: int, fila: int) -> void:
	var u: Dictionary = unidades[tipo]
	var centro_x: int = columna * CASILLA + u.ancho * CASILLA / 2 - LIMITE_X
	var centro_y := fila * CASILLA + CASILLA / 2
	var por_fila: int = u.por_fila
	var filas: int = (u.bichos + por_fila - 1) / por_fila
	escuadrones.append({
		"tipo": tipo, "bando": lado, "primero": cantidad,
		"bichos": u.bichos, "vida_total": u.bichos * u.vida,
	})
	for n: int in u.bichos:
		var en_esta_fila := mini(por_fila, u.bichos - (n / por_fila) * por_fila)
		var px: int = centro_x + ((n % por_fila) * 2 - (en_esta_fila - 1)) * u.separacion / 2
		var py: int = centro_y + ((n / por_fila) * 2 - (filas - 1)) * u.separacion / 2
		# Pequeño desorden para que no parezcan soldaditos en formación.
		var desorden: int = u.separacion / 8
		px += _aleatorio(-desorden, desorden)
		py += _aleatorio(-desorden, desorden)
		bando.append(lado)
		escuadron.append(escuadrones.size() - 1)
		x.append(px)
		y.append(py if lado == AZUL else -py)
		vida.append(u.vida)
		vida_maxima.append(u.vida)
		objetivo.append(-1)
		paso_ataque.append(-1000)
		paso_muerte.append(-1)
		paso_herida.append(-1000)
		_listo_en.append(_aleatorio(0, u.espera / 2))
		_dano.append(u.dano)
		_alcance.append(u.alcance)
		_espera.append(u.espera)
		_velocidad.append(u.velocidad)
		radio.append(u.radio)
		_area.append(u.area)
		cantidad += 1
	vivos[lado] += u.bichos


func avanzar() -> void:
	if ganador != EN_CURSO:
		return
	paso += 1
	x_antes = x.duplicate()
	y_antes = y.duplicate()
	var celdas := _repartir_en_celdas()
	var golpes := PackedInt64Array()
	golpes.resize(cantidad)
	var x_nueva := x.duplicate()
	var y_nueva := y.duplicate()

	for i in cantidad:
		if vida[i] <= 0:
			continue
		var o := objetivo[i]
		if o < 0 or vida[o] <= 0 or (paso + i) % PASOS_ENTRE_BUSQUEDAS == 0:
			o = _buscar_objetivo(i)
			objetivo[i] = o
		if o < 0:
			continue
		var dx := x[o] - x[i]
		var dy := y[o] - y[i]
		var distancia := maxi(1, int(sqrt(float(dx * dx + dy * dy))))
		var hueco := distancia - radio[i] - radio[o]
		var mx := 0
		var my := 0
		if hueco > _alcance[i]:
			var avance := mini(_velocidad[i], hueco)
			mx = dx * avance / distancia
			my = dy * avance / distancia
		elif paso >= _listo_en[i]:
			_golpear(i, o, golpes)
			_listo_en[i] = paso + _espera[i]
			paso_ataque[i] = paso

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
						var lado := 1 if (sx * dy - sy * dx) > 0 or (sx * dy == sy * dx and i % 2 == 0) else -1
						mx += lado * dy * _velocidad[i] / distancia / 2
						my -= lado * dx * _velocidad[i] / distancia / 2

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
	if not sin_bajas:
		_aplicar_golpes(golpes)
		_comprobar_final()


func _golpear(i: int, o: int, golpes: PackedInt64Array) -> void:
	golpes[o] += _dano[i]
	if _area[i] == 0:
		return
	for j in cantidad:
		if j == o or vida[j] <= 0 or bando[j] == bando[i]:
			continue
		var dx := x[j] - x[o]
		var dy := y[j] - y[o]
		if dx * dx + dy * dy <= _area[i] * _area[i]:
			golpes[j] += _dano[i]


func _aplicar_golpes(golpes: PackedInt64Array) -> void:
	for i in cantidad:
		if golpes[i] == 0 or vida[i] <= 0:
			continue
		vida[i] = maxi(0, vida[i] - golpes[i])
		paso_herida[i] = paso
		if vida[i] == 0:
			paso_muerte[i] = paso
			vivos[bando[i]] -= 1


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
		var dx := x[j] - x[i]
		var dy := y[j] - y[i]
		var d := maxi(0, int(sqrt(float(dx * dx + dy * dy))) - radio[j])
		if j == objetivo[i]:
			d -= 300  # No cambiar de objetivo por una diferencia mínima.
		if mejor < 0 or d < mejor_d:
			mejor = j
			mejor_d = d
	return mejor


func _celda(valor: int, total: int) -> int:
	return clampi((valor + LIMITE_X) / CELDA, 0, total - 1)


func _repartir_en_celdas() -> Array[PackedInt32Array]:
	var celdas: Array[PackedInt32Array] = []
	celdas.resize(CELDAS_X * CELDAS_Y)
	for i in cantidad:
		if vida[i] > 0:
			celdas[_celda(y[i], CELDAS_Y) * CELDAS_X + _celda(x[i], CELDAS_X)].append(i)
	return celdas


func vida_escuadron(e: int) -> int:
	var total := 0
	for i in range(escuadrones[e].primero, escuadrones[e].primero + escuadrones[e].bichos):
		total += vida[i]
	return total


## Resumen del estado: si dos combates dan la misma huella en cada paso, son idénticos.
func huella() -> int:
	return hash([paso, x, y, vida, objetivo, _listo_en, _azar])


## Generador congruencial (constantes de "minimal standard"): idéntico en cualquier versión de Godot.
func _aleatorio(desde: int, hasta: int) -> int:
	_azar = (_azar * 48271 + 11) % 2147483647
	return desde + _azar % (hasta - desde + 1)
