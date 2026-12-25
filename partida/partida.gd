class_name Partida
extends Colonia
## Una partida: la colonia del jugador, su rival, las rondas y las vidas. No sabe nada de pantallas.

enum Final { JUGANDO, VICTORIA, DERROTA }

var semilla: int
var vidas: int
var final := Final.JUGANDO
var rival: Rival


func _init(nueva_semilla: int) -> void:
	semilla = nueva_semilla
	_azar.seed = semilla
	vidas = reglas.vidas
	oro = reglas.oro_por_ronda
	_renovar_ofertas()
	rival = Rival.new(semilla)


func rondas_totales() -> int:
	return reglas.rondas


## En la última ronda sale el jefe del rival y hay que ganar.
func es_final() -> bool:
	return ronda == rondas_totales()


func crear_combate() -> Combate:
	var combate := Combate.new(unidades, mi_ejercito(), rival.mi_ejercito(), semilla * 100 + ronda, mis_mejoras, rival.mis_mejoras)
	combate.separar_mas()
	return combate


## Apunta el resultado y pasa a la siguiente ronda. Un empate no quita vida, salvo contra el jefe.
func cerrar_ronda(ganador: int) -> void:
	if ganador == Combate.ROJO:
		vidas -= 1
	if vidas <= 0 or (es_final() and ganador != Combate.AZUL):
		final = Final.DERROTA
	elif es_final():
		final = Final.VICTORIA
	else:
		if reglas.rondas_con_mejora.has(ronda):
			_ofrecer_mejoras()
		ronda += 1
		oro += oro_por_ronda()
		_renovar_ofertas()
		rival.empezar_ronda(ronda)


func oro_por_ronda() -> int:
	return reglas.oro_por_ronda + oro_de_mejoras()
