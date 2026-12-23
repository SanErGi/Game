extends SceneTree
## Pruebas del sonido y de los efectos visuales, sin ventana:
##   godot --headless --path . --script res://pruebas/pruebas_sonido.gd

var _fallos := 0
var _sonido := Sonido.new()
var _vista := VistaCombate.new()
var _empezado := false


func _initialize() -> void:
	root.add_child(_sonido)
	root.add_child(_vista)


func _process(_delta: float) -> bool:
	if _empezado:
		return true
	_empezado = true
	_vista.unidades = DatosJuego.unidades()
	_sonido.seguir(_vista)
	_archivos()
	_limites()
	_no_cambia_el_combate()
	print("TODO BIEN" if _fallos == 0 else "%d FALLOS" % _fallos)
	quit(1 if _fallos else 0)
	return false


func _archivos() -> void:
	var datos := DatosJuego.efectos()
	for tipo: String in _vista.unidades:
		_comprobar(datos.sonidos.has(datos.ataques.get(tipo, "")), "%s: su ataque tiene sonido" % tipo)
	for cual: String in DatosJuego.habilidades():
		_comprobar(datos.sonidos.has(cual), "%s: la habilidad tiene sonido" % cual)
	for cual: String in datos.sonidos:
		_comprobar(not Sonido._cargar(cual).is_empty(), "%s: hay grabación" % cual)
	for cual: String in ["victoria", "derrota", "victoria_final", "derrota_final"]:
		_comprobar(ResourceLoader.exists(Sonido.MUSICA + cual + ".ogg"), "%s: hay música" % cual)


func _limites() -> void:
	_sonido._process(10.0)
	_comprobar(_sonido.efecto("golpe", 0.0, true), "un golpe suena")
	_comprobar(not _sonido.efecto("golpe", 0.0, true), "otro igual en el mismo instante, no")
	for n in 200:
		_sonido._process(0.04)
		for cual: String in _sonido.datos.ataques.values():
			_sonido.efecto(cual, 0.0, true)
	var ataques := 0
	for n in Sonido.VOCES:
		ataques += int(_sonido._voces[n].playing and _sonido._es_ataque[n] == 1)
	_comprobar(ataques <= Sonido.VOCES_DE_ATAQUES, "los ataques no pasan de su tope (%d voces)" % ataques)
	_comprobar(_sonido.efecto("embestida"), "con todo lleno de golpes, una habilidad suena")


## El mismo combate, visto y sin ver, debe ser idéntico; y de paso se mide lo que cuestan los efectos.
func _no_cambia_el_combate() -> void:
	var m: Dictionary = DatosJuego.ejercitos().maximo
	var coste := [0, 0]
	for con_efectos: int in 2:
		var visto := Combate.new(_vista.unidades, m.azul, m.rojo, 3)
		var solo := Combate.new(_vista.unidades, m.azul, m.rojo, 3)
		_vista.efectos.completos = con_efectos == 1
		_vista.preparar(visto, false)
		var iguales := true
		var pasos := 0
		while visto.ganador == Combate.EN_CURSO:
			visto.avanzar()
			solo.avanzar()
			var t := Time.get_ticks_usec()
			_vista.actualizar(0.05, 0.5)
			coste[con_efectos] += Time.get_ticks_usec() - t
			pasos += 1
			iguales = iguales and visto.huella() == solo.huella()
		coste[con_efectos] /= pasos
		_comprobar(iguales, "mirar el combate no lo cambia (%s efectos)" % ("con" if con_efectos else "sin"))
	print("  128 bichos: la vista tarda %.2f ms por paso sin efectos y %.2f ms con ellos" % [coste[0] / 1000.0, coste[1] / 1000.0])


func _comprobar(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLO  ") + texto)
	if not bien:
		_fallos += 1
