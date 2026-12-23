class_name Sonido
extends Node
## Música, ambiente y efectos de sonido. Los volúmenes y límites de cada efecto están en datos/efectos.json.
##
## En un combate hay más de cien golpes por segundo. Para que no sea ruido, cada sonido tiene una separación
## mínima y un máximo de voces, los ataques comparten un tope, y una habilidad siempre puede quitarle el
## sitio a un ataque.

const CARPETA := "res://sonido/efectos/"
const MUSICA := "res://sonido/musica/"
const PISTAS: Array[String] = ["preparar", "combate", "jefe"]
const VOCES := 20
const VOCES_DE_ATAQUES := 12
const MS_ENTRE_ATAQUES := 35
const LADOS: Array[String] = ["Izquierda", "Efectos", "Derecha"]

var datos := DatosJuego.efectos()

var _grabaciones := {}  # nombre: Array[AudioStream], una por variante
var _voces: Array[AudioStreamPlayer] = []
var _que_suena: Array[String] = []  # por voz
var _es_ataque := PackedByteArray()  # por voz
var _ahora := 0.0  # en milisegundos
var _ultima_vez := {}
var _ultimo_ataque := -1000.0
var _pistas := {}
var _fundidos := {}
var _pista := ""
var _remate := AudioStreamPlayer.new()
var _vista: VistaCombate


func _ready() -> void:
	_crear_buses()
	for nombre: String in datos.sonidos:
		_grabaciones[nombre] = _cargar(nombre)
	for n in VOCES:
		var voz := AudioStreamPlayer.new()
		add_child(voz)
		_voces.append(voz)
		_que_suena.append("")
	_es_ataque.resize(VOCES)
	for nombre in PISTAS:
		_pistas[nombre] = _crear_bucle(nombre, "Musica")
	_crear_bucle("ambiente", "Efectos").play()
	_remate.bus = "Efectos"
	add_child(_remate)


func _process(delta: float) -> void:
	_ahora += delta * 1000.0


static func _crear_buses() -> void:
	if AudioServer.get_bus_index("Musica") >= 0:
		return  # Ya estaban: se ha vuelto de la prueba de rendimiento.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for nombre: String in ["Musica", "Efectos", "Izquierda", "Derecha"]:
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, nombre)
		if nombre in ["Izquierda", "Derecha"]:
			AudioServer.set_bus_send(bus, "Efectos")
			var reparto := AudioEffectPanner.new()
			reparto.pan = -0.45 if nombre == "Izquierda" else 0.45
			AudioServer.add_bus_effect(bus, reparto)


static func _cargar(nombre: String) -> Array[AudioStream]:
	var lista: Array[AudioStream] = []
	if ResourceLoader.exists(CARPETA + nombre + ".wav"):
		lista.append(load(CARPETA + nombre + ".wav"))
	while ResourceLoader.exists("%s%s_%d.wav" % [CARPETA, nombre, lista.size() + 1]):
		lista.append(load("%s%s_%d.wav" % [CARPETA, nombre, lista.size() + 1]))
	return lista


func _crear_bucle(nombre: String, bus: String) -> AudioStreamPlayer:
	var pista := AudioStreamPlayer.new()
	var grabacion: AudioStreamOggVorbis = load(MUSICA + nombre + ".ogg")
	grabacion.loop = true
	pista.stream = grabacion
	pista.bus = bus
	add_child(pista)
	return pista


## De 0 a 1.
static func poner_volumen(bus: String, cuanto: float) -> void:
	var n := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(n, cuanto * cuanto)  # Al cuadrado, el oído nota el cambio más parejo.
	AudioServer.set_bus_mute(n, cuanto <= 0.0)


# --- Efectos ------------------------------------------------------------------------------------

## lado: de -1 (izquierda del tablero) a 1. Devuelve false si se ha callado por haber demasiados a la vez.
func efecto(nombre: String, lado := 0.0, es_ataque := false) -> bool:
	var ficha: Dictionary = datos.sonidos[nombre]
	if _ahora - _ultima_vez.get(nombre, -10000.0) < ficha.separacion:
		return false
	if es_ataque and _ahora - _ultimo_ataque < MS_ENTRE_ATAQUES:
		return false
	var voz := _buscar_voz(nombre, ficha.voces, es_ataque)
	if voz < 0:
		return false
	_ultima_vez[nombre] = _ahora
	if es_ataque:
		_ultimo_ataque = _ahora
	_que_suena[voz] = nombre
	_es_ataque[voz] = int(es_ataque)
	var v := _voces[voz]
	v.stream = (_grabaciones[nombre] as Array).pick_random()
	v.volume_db = ficha.volumen
	v.pitch_scale = randf_range(0.94, 1.06) if es_ataque else 1.0
	v.bus = LADOS[1 + signi(roundi(lado * 1.4))]
	v.play()
	return true


## Una voz libre o, para lo que no es un ataque, la de un ataque. -1 si no hay sitio.
func _buscar_voz(nombre: String, maximo: int, es_ataque: bool) -> int:
	var libre := -1
	var de_ataque := -1
	var iguales := 0
	var ataques := 0
	for n in VOCES:
		if not _voces[n].playing:
			libre = n
			continue
		iguales += int(_que_suena[n] == nombre)
		if _es_ataque[n]:
			ataques += 1
			de_ataque = n
	if iguales >= maximo or (es_ataque and ataques >= VOCES_DE_ATAQUES):
		return -1
	return libre if libre >= 0 or es_ataque else de_ataque


## Pone sonido a lo que la vista va enseñando.
func seguir(vista: VistaCombate) -> void:
	_vista = vista
	vista.ataque.connect(_al_atacar)
	vista.caida.connect(_al_caer)
	vista.evento.connect(_al_pasar_algo)


func _lado(x: int) -> float:
	return float(x) / Combate.LIMITE_X


func _tipo(i: int) -> String:
	return _vista.combate.escuadrones[_vista.combate.escuadron[i]].tipo


func _al_atacar(i: int, _o: int) -> void:
	efecto(datos.ataques.get(_tipo(i), "golpe"), _lado(_vista.combate.x[i]), true)


func _al_caer(i: int) -> void:
	efecto(datos.muertes[_vista.unidades[_tipo(i)].escuadron], _lado(_vista.combate.x[i]))


func _al_pasar_algo(evento: Dictionary) -> void:
	var nombre: String = evento.que
	if nombre == "habilidad":
		nombre = _vista.combate.escuadrones[evento.escuadron].habilidad
	efecto(nombre, _lado(evento.x))


# --- Música -------------------------------------------------------------------------------------

## Cambia de pista con un fundido; "" la calla. La de preparar sigue por donde iba y las de combate empiezan de cero.
func musica(nombre: String, segundos := 1.0) -> void:
	if nombre == _pista:
		return
	if _pista != "":
		var vieja: AudioStreamPlayer = _pistas[_pista]
		_fundir(_pista, 0.0, segundos).tween_callback(func() -> void: vieja.stream_paused = true)
	_pista = nombre
	if nombre == "":
		return
	var nueva: AudioStreamPlayer = _pistas[nombre]
	if not nueva.playing and not nueva.stream_paused:
		nueva.volume_linear = 0.0
		nueva.play()
	elif nombre != "preparar":
		nueva.play()
	nueva.stream_paused = false
	_fundir(nombre, 1.0, segundos)


func _fundir(nombre: String, hasta: float, segundos: float) -> Tween:
	if _fundidos.has(nombre):
		(_fundidos[nombre] as Tween).kill()
	var t := create_tween()
	t.tween_property(_pistas[nombre], "volume_linear", hasta, segundos)
	_fundidos[nombre] = t
	return t


## Frase corta de final de combate: victoria, derrota, victoria_final o derrota_final.
func rematar(nombre: String) -> void:
	musica("", 0.4)
	_remate.stream = load(MUSICA + nombre + ".ogg")
	_remate.volume_linear = 1.0
	_remate.play()


func callar_remate() -> void:
	if _remate.playing:
		var t := create_tween()
		t.tween_property(_remate, "volume_linear", 0.0, 0.6)
		t.tween_callback(_remate.stop)
