class_name Guardado
extends RefCounted
## Lee y escribe los archivos del jugador: la partida a medias y el progreso. En Windows están en
## %APPDATA%/Godot/app_userdata/Auto-battler de insectos.

const PARTIDA := "partida.json"
const PROGRESO := "progreso.json"

## Las pruebas la cambian para no tocar los archivos del jugador.
static var carpeta := "user://"


## Se escribe aparte y se cambia de nombre al final: si se va la luz a medias, queda el archivo anterior.
static func escribir(nombre: String, datos: Dictionary) -> bool:
	var ruta := carpeta + nombre
	var archivo := FileAccess.open(ruta + ".tmp", FileAccess.WRITE)
	if archivo == null:
		push_warning("No se puede escribir %s: %s" % [ruta, error_string(FileAccess.get_open_error())])
		return false
	var bien := archivo.store_string(JSON.stringify(datos, "\t"))
	archivo.close()
	return bien and DirAccess.rename_absolute(ruta + ".tmp", ruta) == OK


## {} si no existe o no se entiende. Lo que no se entiende se aparta como .roto, no se borra.
static func leer(nombre: String) -> Dictionary:
	var ruta := carpeta + nombre
	if not FileAccess.file_exists(ruta):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(ruta)) == OK and json.data is Dictionary:
		return DatosJuego.a_enteros(json.data)
	apartar(nombre)
	return {}


static func apartar(nombre: String) -> void:
	DirAccess.rename_absolute(carpeta + nombre, carpeta + nombre + ".roto")


static func borrar(nombre: String) -> void:
	if FileAccess.file_exists(carpeta + nombre):
		DirAccess.remove_absolute(carpeta + nombre)
