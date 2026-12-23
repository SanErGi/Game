class_name Sinergias
extends RefCounted
## Cuenta las unidades distintas de cada familia y rol. Las copias no suman.


## Devuelve {sinergia: {"cuantas": n, "nivel": 0, 1 o 2}}, solo de las que tienen alguna unidad.
static func contar(tipos: Array, unidades: Dictionary, sinergias: Dictionary) -> Dictionary:
	var vistos := {}
	var resultado := {}
	for tipo: String in tipos:
		if vistos.has(tipo):
			continue
		vistos[tipo] = true
		for clave: String in [unidades[tipo].familia, unidades[tipo].rol]:
			if clave != "":
				if not resultado.has(clave):
					resultado[clave] = {"cuantas": 0, "nivel": 0}
				resultado[clave].cuantas += 1
	for clave: String in resultado:
		for umbral: int in sinergias[clave].umbrales:
			if resultado[clave].cuantas >= umbral:
				resultado[clave].nivel += 1
	return resultado
