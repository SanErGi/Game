class_name Ataques
extends RefCounted
## Qué ataque hace cada bicho. Todos tienen varios, según su cuerpo, y nunca repiten el mismo dos veces seguidas.
## Es solo lo que se ve y se oye: el daño y la cadencia son los mismos con cualquiera.

## Las animaciones de ataque. Un modelo puede traer solo la primera.
const NOMBRES: Array[String] = ["atacar", "atacar2", "atacar3"]

var _combate: Combate
var _visto := PackedInt32Array()
var _toca := PackedByteArray()
var _datos := DatosJuego.efectos()


func empezar(combate: Combate) -> void:
	_combate = combate
	_visto = combate.paso_ataque.duplicate()
	_toca = PackedByteArray()
	_toca.resize(combate.cantidad)


## Elige el siguiente ataque de los que acaban de atacar. animadores: uno por bicho, o ninguno en la versión ligera.
func elegir(animadores: Array[AnimationPlayer]) -> void:
	for i in animadores.size():
		if _combate.paso_ataque[i] != _visto[i]:
			_visto[i] = _combate.paso_ataque[i]
			var tiene := 1
			while tiene < NOMBRES.size() and animadores[i].has_animation(NOMBRES[tiene]):
				tiene += 1
			if tiene > 1:
				_toca[i] = (_toca[i] + randi_range(1, tiene - 1)) % tiene


func animacion(i: int) -> String:
	return NOMBRES[_toca[i]]


## Con qué pega esta vez: decide cómo suena (datos/efectos.json).
func estilo(i: int) -> String:
	var tipo: String = _combate.escuadrones[_combate.escuadron[i]].tipo
	return _datos.otros_ataques.get(tipo, {}).get(animacion(i), _datos.ataques.get(tipo, "golpe"))
