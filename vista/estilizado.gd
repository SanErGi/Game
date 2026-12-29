class_name Estilizado
extends RefCounted
## El aspecto del juego: estilizado (pintura limpia, luz marcada y cabezas y armas agrandadas) o el realista de antes.
## Las criaturas con archivos en /modelos/estilizado cambian de modelo y de pintura; se generan con modelos/estilizado/fuente/pinta.py.
## Una criatura diseñada ya en este estilo no pasa por pinta.py: se dejan ahí su <tipo>.glb y su <tipo>_color.png, y se ven tal cual.
## Si no tiene versión en /modelos, sale igual en los dos aspectos.

const CARPETA := "res://modelos/estilizado/"

## Se cambia con el juego en marcha: quien lo haga tiene que volver a preparar la vista (ver juego.gd).
static var activo := true
## Con las cabezas y armas agrandadas; si no, solo color y luz.
static var exagerado := true


## Para guardar lo ya calculado de cada tipo sin mezclar los dos aspectos.
static func clave(tipo: String) -> String:
	return tipo + ("*" if activo and exagerado else "")


static func modelo(tipo: String) -> String:
	var ruta := CARPETA + tipo + ".glb"
	var realista := "res://modelos/%s.glb" % tipo
	return ruta if ResourceLoader.exists(ruta) and (activo and exagerado or not ResourceLoader.exists(realista)) else realista


## La pintura de un tipo, o null si no tiene o el estilo está apagado. Los que usan el modelo de otro llevan también su pintura.
static func pintura(tipo: String) -> Texture2D:
	if not activo and ResourceLoader.exists("res://modelos/%s.glb" % _de(tipo)):
		return null
	var ruta := CARPETA + _de(tipo) + "_color.png"
	return load(ruta) if ResourceLoader.exists(ruta) else null


static func _de(tipo: String) -> String:
	return tipo if not Modelos.es_prestado(tipo) else Modelos.PRESTADOS[tipo] as String


## Cuánto se pintan el suelo y las plantas.
static func pintado() -> float:
	return 1.0 if activo else 0.0


static func ambientar(entorno: Environment) -> void:
	entorno.ambient_light_color = Color("a8b4ff") if activo else Color("a9b8d0")
	entorno.ambient_light_energy = 0.5 if activo else 0.7
	entorno.adjustment_enabled = activo
	entorno.adjustment_saturation = 1.12
	entorno.adjustment_contrast = 1.04
