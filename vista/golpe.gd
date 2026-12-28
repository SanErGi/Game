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
static var _armas := {}


## El arma es la parte del cuerpo que más deprisa avanza hacia delante al atacar: la cuchilla, la pinza, el cuerno, la
## pata del saltamontes o el aguijón de la avispa. Así vale también para los modelos nuevos sin apuntar nada.
static func arma_de(tipo: String, figura: Node3D, animador: AnimationPlayer, esqueleto: Skeleton3D, rotura: Rotura) -> Arma:
	if _armas.has(tipo):
		return _armas[tipo]
	var arma := Arma.new()
	_armas[tipo] = arma
	var a_figura := figura.global_transform.affine_inverse() * esqueleto.global_transform
	var largo := animador.get_animation("atacar").length
	var paso := largo / MUESTRAS
	var antes := PackedVector3Array()
	antes.resize(rotura.trozos.size())
	var mejor := 0.0
	animador.play("atacar")
	for m in MUESTRAS:
		animador.seek(m * paso, true)
		for n in rotura.trozos.size():
			var trozo := rotura.trozos[n]
			var hueso := a_figura * esqueleto.get_bone_global_pose(trozo.hueso)
			var centro := trozo.caja.get_center()
			var punta := hueso * (centro + Vector3(0, trozo.caja.size.y * 0.5 * signf(centro.y), 0))
			var v := (punta - antes[n]) / paso
			var valor := v.length() * maxf(0.0, -punta.z) * (0.0 if v.z > 0.0 else 1.0)
			if m > 0 and not trozo.es_ala and valor > mejor:
				mejor = valor
				arma.cuando = m * paso
				arma.sitio = punta
				arma.hacia = v.normalized()
				arma.filo = (punta - hueso.origin).normalized()
			antes[n] = punta
	animador.stop()
	return arma
