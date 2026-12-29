class_name Golpe
extends RefCounted
## Cómo ha muerto un bicho: con qué, por dónde y hacia dónde. De aquí sale qué se le corta y hacia dónde sale. Solo adorna.

enum Clase {
	CORTE,  ## Un filo: separa lo que haya al otro lado.
	CONTUNDENTE,  ## Lo lanza entero; si quien pega es mucho mayor, además lo desmiembra.
	PUNZADA,  ## Lo atraviesa: cae casi entero.
	EXPLOSION,  ## Lo despedaza desde un punto.
	DERRUMBE,  ## Veneno o seda: se le van las fuerzas y se cae.
}

const DE_ATAQUE := {"mordisco": Clase.PUNZADA, "aguja": Clase.PUNZADA, "picadura": Clase.PUNZADA, "golpe": Clase.CONTUNDENTE,
	"topetazo": Clase.CONTUNDENTE, "cuchilla": Clase.CORTE, "pinza": Clase.CORTE, "hilo": Clase.DERRUMBE, "chorro": Clase.EXPLOSION}
const DE_HABILIDAD := {"tajo": Clase.CORTE, "pasada": Clase.CORTE, "mordisco_venenoso": Clase.CORTE, "tenaza": Clase.CORTE,
	"embestida": Clase.CONTUNDENTE, "patada": Clase.CONTUNDENTE, "estampida": Clase.CONTUNDENTE, "aguijonazo": Clase.PUNZADA,
	"aguijon": Clase.PUNZADA, "picado": Clase.PUNZADA, "marea": Clase.PUNZADA, "chorro_hirviendo": Clase.EXPLOSION}
## Metros por segundo que da cada clase a un bicho del tamaño de quien pega.
const EMPUJE := {Clase.CORTE: 1.7, Clase.CONTUNDENTE: 3.0, Clase.PUNZADA: 1.5, Clase.EXPLOSION: 4.2, Clase.DERRUMBE: 0.25}
const EMPUJE_MAXIMO := 4.2

var clase := Clase.DERRUMBE
var sitio := Vector3.ZERO  ## Dónde toca, en el mundo. En una explosión, su centro.
var hacia := Vector3.FORWARD  ## Hacia dónde va el arma, de largo 1.
var filo := Vector3.UP  ## A lo largo del arma, de largo 1.
var poder := 1.0  ## Alto de quien pega entre alto de quien muere.


func empuje() -> float:
	return minf(EMPUJE[clase] * pow(poder, 0.9), EMPUJE_MAXIMO)


## El arma de un tipo de bicho en el momento en que su ataque toca, medida sobre su animación, con el bicho de 1 m mirando a -Z.
class Arma:
	var cuando := 0.05  ## Segundos desde que empieza el ataque.
	var sitio := Vector3(0, 0.6, -0.5)
	var hacia := Vector3.FORWARD
	var filo := Vector3.UP


const MUESTRAS := 30
## En los ataques de varios golpes seguidos cuentan los primeros: el daño ya está hecho.
const TOPE := 0.4
## Hueso con el que pegan los que mueven más deprisa otra parte del cuerpo que su arma.
const ARMAS := {
	"escorpion": {"atacar": "aguijon", "atacar3": "tail09"},
	"avispa": {"atacar": "ab4", "atacar2": "ab4", "atacar3": "head"},
	"ciempies": {"atacar2": "head", "atacar3": "tail09"},
	"libelula": {"atacar2": "abdomen5"},
	"hormiga_obrera": {"atacar3": "gaster"},
	"mariquita": {"atacar": "elytron.R", "atacar2": "head"},
	"hormiga_soldado": {"atacar3": "cabeza"},
	"hormiga_bala": {"atacar": "abdomen2", "atacar2": "cabeza", "atacar3": "abdomen2"},
}
static var _armas := {}


## El arma es la parte del cuerpo que más deprisa avanza hacia delante al atacar: la cuchilla, la pinza, el cuerno, la
## pata del saltamontes. Así vale también para los modelos nuevos sin apuntar nada. Las excepciones, en ARMAS.
static func medir(tipo: String, figura: Node3D, animador: AnimationPlayer, esqueleto: Skeleton3D, rotura: Rotura) -> void:
	var clave := Estilizado.clave(tipo)
	if _armas.has(clave):
		return
	_armas[clave] = {}
	for ataque in Ataques.NOMBRES:
		if animador.has_animation(ataque):
			_armas[clave][ataque] = _medir(ataque, ARMAS.get(tipo, {}).get(ataque, ""), figura, animador, esqueleto, rotura)


## Hay que haberlo medido antes.
static func arma_de(tipo: String, ataque := "atacar") -> Arma:
	return _armas[Estilizado.clave(tipo)][ataque]


static func _medir(ataque: String, hueso_del_arma: String, figura: Node3D, animador: AnimationPlayer, esqueleto: Skeleton3D, rotura: Rotura) -> Arma:
	var arma := Arma.new()
	var a_figura := figura.global_transform.affine_inverse() * esqueleto.global_transform
	var largo := animador.get_animation(ataque).length
	var paso := largo / MUESTRAS
	var solo := rotura.trozo_de[esqueleto.find_bone(hueso_del_arma)] if hueso_del_arma != "" else -1
	var antes := PackedVector3Array()
	antes.resize(rotura.trozos.size())
	var mejor := 0.0
	animador.play(ataque)
	for m in MUESTRAS:
		if m * paso > TOPE:
			break
		animador.seek(m * paso, true)
		for n in rotura.trozos.size():
			var trozo := rotura.trozos[n]
			var hueso := a_figura * esqueleto.get_bone_global_pose(trozo.hueso)
			var centro := trozo.caja.get_center()
			var punta := hueso * (centro + Vector3(0, trozo.caja.size.y * 0.5 * signf(centro.y), 0))
			var v := (punta - antes[n]) / paso
			var valor := v.length() * maxf(0.0, -punta.z) * (0.0 if v.z > 0.0 else 1.0)
			if m > 0 and not trozo.es_ala and valor > mejor and (solo < 0 or solo == n):
				mejor = valor
				arma.cuando = m * paso
				arma.sitio = punta
				arma.hacia = v.normalized()
				arma.filo = (punta - hueso.origin).normalized()
			antes[n] = punta
	animador.stop()
	return arma
