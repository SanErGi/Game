class_name Progreso
extends RefCounted
## Lo que queda entre partidas: el ámbar ganado y lo que se ha desbloqueado con él.
##
## Los bichos desbloqueados salen en la tienda. De las ventajas solo se lleva una por partida.
## Precios y recompensas, en datos/progreso.json.

## Los de la primera ronda. A quien ya había jugado antes de que existiera la guía no se le enseñan.
const AVISOS_BASICOS: Array[String] = ["tienda", "fusion", "colocacion", "sinergias", "pelear"]

var reglas := DatosJuego.progreso()
var ambar := 0
var desbloqueados: Array[String] = []
var partidas := 0
var victorias := 0
## Avisos de la guía que ya han salido (juego/guia.gd).
var avisos_vistos: Array[String] = []


static func cargar() -> Progreso:
	var p := Progreso.new()
	var datos := Guardado.leer(Guardado.PROGRESO)
	for campo: String in ["ambar", "partidas", "victorias"]:
		if datos.get(campo) is int:
			p.set(campo, maxi(0, datos[campo]))
	if datos.get("desbloqueados") is Array:
		for clave: Variant in datos.desbloqueados:
			# Lo que ya no exista en los datos del juego se ignora.
			if clave is String and p.precio(clave) > 0 and not p.desbloqueados.has(clave):
				p.desbloqueados.append(clave)
	if datos.get("avisos_vistos") is Array:
		p.avisos_vistos.assign(datos.avisos_vistos.filter(func(a: Variant) -> bool: return a is String))
	elif p.partidas > 0:
		p.avisos_vistos.assign(AVISOS_BASICOS)
	return p


func guardar() -> bool:
	return Guardado.escribir(Guardado.PROGRESO, {
		"ambar": ambar, "desbloqueados": desbloqueados, "partidas": partidas, "victorias": victorias,
		"avisos_vistos": avisos_vistos})


## 0 si no es algo que se desbloquee.
func precio(clave: String) -> int:
	if reglas.ventajas.has(clave):
		return reglas.ventajas[clave].precio
	return reglas.bichos.get(clave, 0)


func desbloquear(clave: String) -> String:
	if desbloqueados.has(clave):
		return "Ya lo tienes"
	if ambar < precio(clave):
		return "No te llega el ámbar"
	ambar -= precio(clave)
	desbloqueados.append(clave)
	return ""


func desbloquear_todo() -> void:
	desbloqueados.assign(reglas.bichos.keys() + reglas.ventajas.keys())


## Los bichos que pueden salir en la tienda del jugador.
func bichos() -> Array:
	return DatosJuego.unidades().keys().filter(func(tipo: String) -> bool:
		return not reglas.bichos.has(tipo) or desbloqueados.has(tipo))


func ventajas() -> Array:
	return reglas.ventajas.keys().filter(desbloqueados.has)


func ambar_de(partida: Partida) -> int:
	return partida.rondas_ganadas * reglas.ambar_por_ronda_ganada \
		+ partida.dificiles_ganados * reglas.ambar_por_dificil \
		+ (reglas.ambar_por_jefe if partida.final == Partida.Final.VICTORIA else 0)


## Al acabar una partida, o al abandonarla: lo ganado hasta ahí no se pierde.
func cobrar(partida: Partida) -> int:
	var ganado := ambar_de(partida)
	ambar += ganado
	partidas += 1
	victorias += int(partida.final == Partida.Final.VICTORIA)
	return ganado
