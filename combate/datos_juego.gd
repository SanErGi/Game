class_name DatosJuego
extends RefCounted
## Lee los archivos de /datos. Los números se cambian allí, no en el código.


static func unidades() -> Dictionary:
	return _leer("res://datos/unidades.json")


## Los jefes tienen los mismos campos que una unidad y, en "segunda", lo que cambia a media vida. No se pueden comprar.
static func jefes() -> Dictionary:
	return _leer("res://datos/jefes.json")


## Todo lo que puede salir a pelear.
static func unidades_y_jefes() -> Dictionary:
	return unidades().merged(jefes())


static func habilidades() -> Dictionary:
	return _leer("res://datos/habilidades.json")


static func sinergias() -> Dictionary:
	return _leer("res://datos/sinergias.json")


static func mejoras() -> Dictionary:
	return _leer("res://datos/mejoras.json")


static func rivales() -> Dictionary:
	return _leer("res://datos/rivales.json")


static func ejercitos() -> Dictionary:
	return _leer("res://datos/ejercitos.json")


static func partida() -> Dictionary:
	return _leer("res://datos/partida.json")


## Lo que se desbloquea entre partidas y lo que cuesta.
static func progreso() -> Dictionary:
	return _leer("res://datos/progreso.json")


## Una partida guardada justo antes del jefe, para verlo sin jugar once rondas.
static func prueba_del_jefe() -> Dictionary:
	return _leer("res://datos/prueba_del_jefe.json")


## Qué sonido y qué destello le toca a cada ataque; no afecta al combate.
static func efectos() -> Dictionary:
	return _leer("res://datos/efectos.json")


static func _leer(ruta: String) -> Dictionary:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary:
		return a_enteros(datos)
	push_error("No se puede leer %s: revisa comas y comillas." % ruta)
	return {}


## JSON da todos los números con decimales; el juego solo calcula con enteros.
static func a_enteros(valor: Variant) -> Variant:
	if valor is float:
		return int(valor)
	if valor is Array:
		return valor.map(a_enteros)
	if valor is Dictionary:
		for clave: Variant in valor:
			valor[clave] = a_enteros(valor[clave])
	return valor
