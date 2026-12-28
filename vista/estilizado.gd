class_name Estilizado
extends RefCounted
## PRUEBA: aspecto estilizado (colores limpios, luz marcada y formas algo exageradas). Apagado salvo que alguien lo active
## antes de crear la vista. Solo cambia los tipos que tienen archivos en /modelos/estilizado; el resto sigue igual.

const CARPETA := "res://modelos/estilizado/"

static var activo := false
## Con la malla de cabezas y armas agrandadas; si no, solo color y luz.
static var exagerado := true


static func modelo(tipo: String) -> String:
	var ruta := CARPETA + tipo + ".glb"
	return ruta if activo and exagerado and ResourceLoader.exists(ruta) else "res://modelos/%s.glb" % tipo


static func pintura(tipo: String) -> Texture2D:
	var ruta := CARPETA + tipo + "_color.png"
	return load(ruta) if activo and ResourceLoader.exists(ruta) else null


static func ambientar(entorno: Environment) -> void:
	if not activo:
		return
	entorno.ambient_light_color = Color("a8b4ff")
	entorno.ambient_light_energy = 0.5
	entorno.adjustment_enabled = true
	entorno.adjustment_saturation = 1.12
	entorno.adjustment_contrast = 1.04
