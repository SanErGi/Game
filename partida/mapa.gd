class_name Mapa
extends RefCounted
## El recorrido de una partida. La primera ronda y la del jefe tienen un solo sitio; las demás, tres, y desde cada uno se
## sigue por el mismo carril o por el de al lado. Es una lista por ronda con lo que hay en cada carril.

const CARRILES := 3
const CON_COMBATE: Array[String] = ["combate", "dificil"]
const SIN_COMBATE: Array[String] = ["tienda", "descanso"]


## Lleva su propio azar: así no cambia lo que sale en la tienda. En las rondas especiales hay una parada sin combate, y
## no van seguidas para que no se puedan encadenar.
static func crear(semilla: int, reglas: Dictionary) -> Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla + 13000
	var especiales := _barajar(["tienda", "descanso", "tienda", "descanso"], azar)
	# Justo antes del jefe una vida ya no sirve de nada: siempre hay tienda.
	especiales.append("tienda")
	var mapa := [["combate"]]
	for ronda in range(2, reglas.rondas):
		if reglas.rondas_especiales.has(ronda):
			var cual: String = especiales[reglas.rondas_especiales.find(ronda)]
			mapa.append(_barajar(["combate", "dificil", cual], azar))
		else:
			# El difícil en medio: así se puede elegir desde cualquier carril.
			mapa.append(["combate", "dificil", "combate"])
	mapa.append(["combate"])
	return mapa


static func _barajar(lista: Array, azar: RandomNumberGenerator) -> Array:
	for n in range(lista.size() - 1, 0, -1):
		var otro := azar.randi_range(0, n)
		var guardado: Variant = lista[n]
		lista[n] = lista[otro]
		lista[otro] = guardado
	return lista


## Sitios de la columna indicada (la ronda menos 1) a los que se llega desde ese sitio de la anterior.
static func salidas(mapa: Array, columna: int, desde: int) -> Array[int]:
	var hay: int = mapa[columna].size()
	var todos: Array[int] = []
	todos.assign(range(hay))
	if hay == 1 or mapa[columna - 1].size() == 1:
		return todos
	return todos.filter(func(sitio: int) -> bool: return absi(sitio - desde) <= 1)


static func valido(mapa: Array, rondas: int) -> bool:
	return mapa.size() == rondas and mapa.all(func(sitios: Variant) -> bool:
		return sitios is Array and not sitios.is_empty() and sitios.all(func(p: Variant) -> bool:
			return p in CON_COMBATE or p in SIN_COMBATE))
