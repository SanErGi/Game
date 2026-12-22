class_name DatosJuego
extends RefCounted
## Lee las unidades y los ejércitos de /datos. Los números se cambian allí, no en el código.

const CAMPOS_ENTEROS: Array[String] = [
	"bichos", "por_fila", "ancho", "separacion", "vida", "dano",
	"alcance", "espera", "velocidad", "radio", "area",
]


static func unidades() -> Dictionary:
	var datos: Dictionary = _leer("res://datos/unidades.json")
	# JSON da todos los números con decimales; el combate solo trabaja con enteros.
	for clave: String in datos:
		for campo in CAMPOS_ENTEROS:
			datos[clave][campo] = int(datos[clave][campo])
	return datos


static func ejercitos() -> Dictionary:
	return _leer("res://datos/ejercitos.json")


static func _leer(ruta: String) -> Dictionary:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary:
		return datos
	push_error("No se puede leer %s: revisa comas y comillas." % ruta)
	return {}
