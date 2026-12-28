class_name Animaciones
extends RefCounted
## Movimientos de las figuras provisionales: los mismos para esperar, andar y recibir golpes, y tres ataques y una
## habilidad propios para cada cuerpo.
##
## Los de los modelos definitivos van dentro de su .glb y salen de modelos/fuente/. Aquí se aplican las mismas reglas: codos
## y rodillas doblan en un solo plano, el impulso sale de la cadera y acaba en la mano, y los pies pisan donde deben.

const FOTOGRAMAS := 30.0
## Largo del muslo más la pierna, para doblar las rodillas lo justo cuando baja la cadera.
const PIERNA := 0.43
## Fotogramas que se adelanta cada parte al resto del cuerpo; en negativo, se retrasa.
const CADENA := {"cadera": 1.0, "pecho": 0.6, "cuello": 0.4, "antebrazo": -0.4, "mano": -0.7, "abdomen2": -1.0}
## Lo que dura una vuelta completa al andar, en segundos.
const PASEO := 0.6
## Al recibir un golpe: el pecho cede, la cabeza y los brazos dan el latigazo y un pie retrocede.
const GOLPE := [
	[3, "golpe", {"baja": 0.03, "avanza": -0.06, "cadera": Vector3(6, -7, 0), "pecho": Vector3(20, -12, 0), "cuello": Vector3(-16, 0, 0), "brazo_x": Vector3(26, 0, 14), "antebrazo_x": Vector3(18, 0, 0), "abdomen": Vector3(-14, 0, 0)}],
	[7, "suave", {"baja": 0.07, "avanza": -0.09, "pasos": 0.1, "cadera": Vector3(-3, -3, 0), "pecho": Vector3(-9, -4, 0), "cuello": Vector3(12, 0, 0), "brazo_x": Vector3(-14, 0, 8), "antebrazo_x": Vector3(8, 0, 0), "abdomen": Vector3(9, 0, 0)}],
	[14, "suave", {}],
]
## Por la espalda: el pecho se va hacia delante, la cabeza se queda atrás y un pie se adelanta.
const GOLPE_ATRAS := [
	[3, "golpe", {"baja": 0.03, "avanza": 0.07, "cadera": Vector3(-8, 6, 0), "pecho": Vector3(-26, 8, 0), "cuello": Vector3(24, 0, 0), "brazo_x": Vector3(-30, 0, 16), "antebrazo_x": Vector3(14, 0, 0), "abdomen": Vector3(16, 0, 0)}],
	[7, "suave", {"baja": 0.08, "avanza": 0.1, "pasos": 0.14, "cadera": Vector3(-3, 3, 0), "pecho": Vector3(8, 3, 0), "cuello": Vector3(-14, 0, 0), "brazo_x": Vector3(20, 0, 10), "antebrazo_x": Vector3(12, 0, 0), "abdomen": Vector3(-10, 0, 0)}],
	[14, "suave", {}],
]
## Por la izquierda: el cuerpo se dobla hacia la derecha, los brazos se abren y el pie de ese lado lo sujeta. Por la derecha, lo mismo reflejado.
const GOLPE_IZQUIERDA := [
	[3, "golpe", {"baja": 0.03, "lado": 0.06, "cadera": Vector3(0, 6, -9), "pecho": Vector3(-5, 12, -24), "cuello": Vector3(0, -8, 24), "brazo_i": Vector3(10, 0, -34), "brazo_d": Vector3(14, 0, 8), "antebrazo_x": Vector3(20, 0, 0), "abdomen": Vector3(0, 0, 12)}],
	[7, "suave", {"baja": 0.07, "lado": 0.08, "abre": 10, "cadera": Vector3(0, 3, 4), "pecho": Vector3(-4, 4, 10), "cuello": Vector3(0, -3, -14), "brazo_i": Vector3(4, 0, -8), "brazo_d": Vector3(8, 0, 38), "antebrazo_x": Vector3(12, 0, 0), "abdomen": Vector3(0, 0, -8)}],
	[14, "suave", {}],
]

## Los de cada figura, en el orden de Ataques.NOMBRES. Cada uno es una lista de [fotograma, ritmo, pose]. Una pose dice lo que cambia respecto al reposo, en grados:
## +x echa hacia atrás lo que está arriba y levanta hacia delante lo que cuelga. "_x" es lo mismo a los dos lados, reflejado.
## "baja", "avanza" y "lado": metros que se mueve la cadera; "lado", hacia su derecha. "pasos": metros que se separan los pies, el izquierdo hacia delante.
const ATAQUES := {
	"mariquita": [
		# Mete la cabeza y las patas y gira como una peonza: pega con la cúpula del caparazón.
		[[4, "freno", {"baja": 0.07, "vuelta": 50, "pecho": Vector3(-10, 0, 0), "cuello": Vector3(-25, 0, 0), "brazo_x": Vector3(30, 0, 25), "antebrazo_x": Vector3(60, 0, 0)}],
			[8, "golpe", {"baja": 0.05, "avanza": 0.24, "vuelta": -180, "pecho": Vector3(24, 0, 0), "cuello": Vector3(-45, 0, 0), "brazo_x": Vector3(50, 0, 20), "antebrazo_x": Vector3(80, 0, 0)}],
			[13, "freno", {"baja": 0.08, "avanza": 0.08, "vuelta": -360, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "brazo_x": Vector3(20, 0, -30)}],
			[22, "suave", {"vuelta": -360}]],
		# Se encoge y salta de cabeza, con todo el peso del caparazón detrás.
		[[5, "freno", {"baja": 0.14, "avanza": -0.09, "pasos": 0.12, "pecho": Vector3(-24, 0, 0), "cuello": Vector3(20, 0, 0), "brazo_x": Vector3(-35, 0, 25)}],
			[8, "golpe", {"baja": -0.05, "avanza": 0.28, "pasos": 0.16, "cadera": Vector3(-26, 0, 0), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(-14, 0, 0), "brazo_x": Vector3(-60, 0, 30)}],
			[12, "freno", {"baja": 0.06, "avanza": 0.12, "pasos": 0.16, "pecho": Vector3(-8, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_x": Vector3(10, 0, 30)}],
			[22, "suave", {}]],
		# Dos puñetazos seguidos, cada uno con el caparazón girando detrás.
		[[3, "freno", {"baja": 0.04, "avanza": -0.05, "pasos": 0.14, "vuelta": -34, "pecho": Vector3(6, 0, 0), "brazo_d": Vector3(20, 0, 20), "antebrazo_d": Vector3(45, 0, 0), "brazo_i": Vector3(50, 0, 0)}],
			[6, "golpe", {"baja": 0.05, "avanza": 0.18, "pasos": 0.2, "vuelta": 44, "pecho": Vector3(-14, 0, 0), "brazo_d": Vector3(86, 0, -10), "antebrazo_d": Vector3(-72, 0, 0), "brazo_i": Vector3(0, 0, -25), "antebrazo_i": Vector3(60, 0, 0)}],
			[8, "suave", {"baja": 0.05, "avanza": 0.16, "pasos": 0.2, "vuelta": 38, "pecho": Vector3(-12, 0, 0), "brazo_d": Vector3(74, 0, -8), "antebrazo_d": Vector3(-56, 0, 0), "brazo_i": Vector3(0, 0, -25), "antebrazo_i": Vector3(60, 0, 0)}],
			[11, "golpe", {"baja": 0.05, "avanza": 0.24, "pasos": 0.2, "vuelta": -44, "pecho": Vector3(-16, 0, 0), "brazo_i": Vector3(86, 0, 10), "antebrazo_i": Vector3(-72, 0, 0), "brazo_d": Vector3(0, 0, 25), "antebrazo_d": Vector3(60, 0, 0)}],
			[22, "suave", {}]],
	],
	"hormiga_soldado": [
		# Junta los dos escudos, embiste como un muro y los abre de golpe para meter las mandíbulas.
		[[3, "freno", {"baja": 0.08, "avanza": -0.07, "pasos": 0.1, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "brazo_x": Vector3(20, 12, -10), "antebrazo_x": Vector3(-8, 0, 0), "abdomen": Vector3(20, 0, 0)}],
			[6, "golpe", {"baja": 0.06, "avanza": 0.2, "pasos": 0.22, "pecho": Vector3(-30, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(66, 14, -10), "antebrazo_x": Vector3(-42, 0, 0), "abdomen": Vector3(-25, 0, 0)}],
			[10, "golpe", {"baja": 0.07, "avanza": 0.24, "pasos": 0.22, "pecho": Vector3(-38, 0, 0), "cuello": Vector3(-14, 0, 0), "cabeza": Vector3(-12, 0, 0), "brazo_x": Vector3(50, -70, 25), "antebrazo_x": Vector3(-20, 0, 0), "abdomen": Vector3(-35, 0, 0)}],
			[12, "suave", {"baja": 0.07, "avanza": 0.22, "pasos": 0.22, "pecho": Vector3(-34, 0, 0), "cuello": Vector3(6, 0, 0), "cabeza": Vector3(14, 0, 0), "brazo_x": Vector3(50, -70, 25), "antebrazo_x": Vector3(-20, 0, 0), "abdomen": Vector3(-30, 0, 0)}],
			[21, "suave", {}]],
		# Esconde el cuerpo detrás de un escudo y da un golpe de revés con él.
		[[4, "freno", {"baja": 0.05, "avanza": -0.04, "pasos": 0.14, "vuelta": 52, "pecho": Vector3(-6, 0, 0), "cuello": Vector3(0, -40, 0), "brazo_i": Vector3(40, 0, -10), "brazo_d": Vector3(56, 50, 0), "antebrazo_d": Vector3(-20, 0, 0)}],
			[8, "golpe", {"baja": 0.06, "avanza": 0.24, "pasos": 0.22, "vuelta": -46, "pecho": Vector3(-14, 0, 0), "cuello": Vector3(0, 36, 0), "brazo_i": Vector3(10, 0, -30), "brazo_d": Vector3(80, 10, 34), "antebrazo_d": Vector3(-40, 0, 0)}],
			[11, "suave", {"baja": 0.06, "avanza": 0.22, "pasos": 0.22, "vuelta": -56, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(0, 44, 0), "brazo_i": Vector3(10, 0, -30), "brazo_d": Vector3(74, 0, 50), "antebrazo_d": Vector3(-34, 0, 0)}],
			[22, "suave", {}]],
		# Echa la cabezota atrás y la deja caer como un martillo, con los escudos abiertos para hacer sitio.
		[[5, "freno", {"baja": 0.0, "avanza": -0.08, "pasos": 0.1, "pecho": Vector3(24, 0, 0), "cuello": Vector3(28, 0, 0), "cabeza": Vector3(16, 0, 0), "brazo_x": Vector3(30, -50, 45), "abdomen": Vector3(30, 0, 0)}],
			[8, "golpe", {"baja": 0.13, "avanza": 0.24, "pasos": 0.26, "cadera": Vector3(-14, 0, 0), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(-26, 0, 0), "cabeza": Vector3(-18, 0, 0), "brazo_x": Vector3(-20, -40, 60), "abdomen": Vector3(-40, 0, 0)}],
			[12, "suave", {"baja": 0.12, "avanza": 0.22, "pasos": 0.26, "cadera": Vector3(-14, 0, 0), "pecho": Vector3(-42, 0, 0), "cuello": Vector3(-20, 0, 0), "cabeza": Vector3(4, 0, 0), "brazo_x": Vector3(-16, -40, 56), "abdomen": Vector3(-36, 0, 0)}],
			[22, "suave", {}]],
	],
	"hormiga_bala": [
		# Se agarra con los dos brazos, dobla el abdomen entre las piernas y deja el aguijón dentro mientras tiembla.
		[[5, "freno", {"baja": 0.03, "avanza": -0.08, "pasos": 0.08, "pecho": Vector3(14, 0, 0), "brazo_x": Vector3(75, 0, 30), "antebrazo_x": Vector3(20, 0, 0), "abdomen": Vector3(-20, 0, 0)}],
			[8, "golpe", {"baja": 0.09, "avanza": 0.14, "abre": 24, "pecho": Vector3(-34, 0, 0), "cuello": Vector3(30, 0, 0), "brazo_x": Vector3(72, 0, -8), "antebrazo_x": Vector3(-48, 0, 0), "abdomen": Vector3(65, 0, 0), "abdomen2": Vector3(35, 0, 0)}],
			[11, "golpe", {"baja": 0.04, "avanza": 0.22, "abre": 24, "cadera": Vector3(18, 0, 0), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(30, 0, 0), "brazo_x": Vector3(62, 0, -14), "antebrazo_x": Vector3(-40, 0, 0), "abdomen": Vector3(100, 0, 0), "abdomen2": Vector3(48, 0, 0)}],
			[13, "recta", {"baja": 0.05, "avanza": 0.21, "abre": 24, "cadera": Vector3(18, 0, 5), "pecho": Vector3(-44, 0, 0), "cuello": Vector3(28, 0, 0), "brazo_x": Vector3(60, 0, -14), "antebrazo_x": Vector3(-36, 0, 0), "abdomen": Vector3(94, 0, 5), "abdomen2": Vector3(50, 0, 0)}],
			[15, "recta", {"baja": 0.04, "avanza": 0.22, "abre": 24, "cadera": Vector3(18, 0, -5), "pecho": Vector3(-46, 0, 0), "cuello": Vector3(30, 0, 0), "brazo_x": Vector3(62, 0, -14), "antebrazo_x": Vector3(-40, 0, 0), "abdomen": Vector3(100, 0, -5), "abdomen2": Vector3(46, 0, 0)}],
			[17, "recta", {"baja": 0.05, "avanza": 0.21, "abre": 24, "cadera": Vector3(18, 0, 4), "pecho": Vector3(-44, 0, 0), "cuello": Vector3(28, 0, 0), "brazo_x": Vector3(60, 0, -14), "antebrazo_x": Vector3(-36, 0, 0), "abdomen": Vector3(95, 0, 4), "abdomen2": Vector3(50, 0, 0)}],
			[30, "suave", {}]],
		# Lo engancha con los brazos, muerde y sacude la cabeza a los lados para desgarrar.
		[[4, "freno", {"baja": 0.05, "avanza": -0.06, "pasos": 0.12, "pecho": Vector3(10, 0, 0), "cuello": Vector3(20, 0, 0), "brazo_x": Vector3(80, -50, 40)}],
			[8, "golpe", {"baja": 0.08, "avanza": 0.24, "pasos": 0.24, "pecho": Vector3(-38, 0, 0), "cuello": Vector3(4, 0, 0), "brazo_x": Vector3(96, 26, 0), "antebrazo_x": Vector3(-30, 0, 0), "abdomen": Vector3(-30, 0, 0)}],
			[12, "suave", {"baja": 0.08, "avanza": 0.2, "pasos": 0.24, "pecho": Vector3(-30, 16, 0), "cuello": Vector3(4, 28, 16), "brazo_x": Vector3(90, 26, 0), "antebrazo_x": Vector3(-26, 0, 0), "abdomen": Vector3(-24, -14, 0)}],
			[16, "suave", {"baja": 0.08, "avanza": 0.2, "pasos": 0.24, "pecho": Vector3(-30, -16, 0), "cuello": Vector3(4, -28, -16), "brazo_x": Vector3(90, 26, 0), "antebrazo_x": Vector3(-26, 0, 0), "abdomen": Vector3(-24, 14, 0)}],
			[30, "suave", {}]],
		# Salta con el abdomen recogido y le clava el aguijón de un solo golpe, cayendo sentada sobre él.
		[[5, "freno", {"baja": 0.16, "avanza": -0.1, "pecho": Vector3(-26, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_x": Vector3(-40, 0, 20), "abdomen": Vector3(-10, 0, 0)}],
			[8, "suave", {"baja": -0.24, "avanza": 0.1, "abre": 30, "pecho": Vector3(-6, 0, 0), "brazo_x": Vector3(140, 0, 30), "abdomen": Vector3(50, 0, 0), "abdomen2": Vector3(30, 0, 0)}],
			[11, "golpe", {"baja": 0.0, "avanza": 0.26, "abre": 34, "cadera": Vector3(34, 0, 0), "pecho": Vector3(-40, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(100, 0, 44), "abdomen": Vector3(92, 0, 0), "abdomen2": Vector3(52, 0, 0)}],
			[16, "suave", {"baja": 0.03, "avanza": 0.24, "abre": 34, "cadera": Vector3(30, 0, 0), "pecho": Vector3(-36, 0, 0), "cuello": Vector3(8, 0, 0), "brazo_x": Vector3(90, 0, 40), "abdomen": Vector3(96, 0, 0), "abdomen2": Vector3(48, 0, 0)}],
			[32, "suave", {}]],
	],
	"escarabajo_bombardero": [
		# Planta los pies, apunta el depósito y suelta el chorro a pulsos: cada uno le empuja el cuerpo hacia atrás.
		[[4, "freno", {"baja": 0.08, "avanza": 0.03, "pasos": 0.16, "abre": 12, "pecho": Vector3(-20, 8, 0), "cuello": Vector3(14, 0, 0), "brazo_d": Vector3(60, 0, 20), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(35, 0, -30)}],
			[7, "golpe", {"baja": 0.10, "avanza": -0.09, "pasos": 0.16, "abre": 12, "pecho": Vector3(20, -14, 0), "cuello": Vector3(-20, 0, 0), "brazo_d": Vector3(40, 0, 30), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(20, 0, -60)}],
			[9, "suave", {"baja": 0.09, "avanza": -0.04, "pasos": 0.16, "abre": 12, "pecho": Vector3(2, 0, 0), "cuello": Vector3(-4, 0, 0), "brazo_d": Vector3(50, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(28, 0, -45)}],
			[11, "golpe", {"baja": 0.10, "avanza": -0.09, "pasos": 0.16, "abre": 12, "pecho": Vector3(14, -10, 0), "cuello": Vector3(-14, 0, 0), "brazo_d": Vector3(40, 0, 30), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(20, 0, -55)}],
			[13, "suave", {"baja": 0.09, "avanza": -0.05, "pasos": 0.16, "abre": 12, "pecho": Vector3(0, 0, 0), "brazo_d": Vector3(50, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(28, 0, -40)}],
			[15, "golpe", {"baja": 0.09, "avanza": -0.08, "pasos": 0.16, "abre": 12, "pecho": Vector3(9, -6, 0), "cuello": Vector3(-9, 0, 0), "brazo_d": Vector3(42, 0, 28), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(22, 0, -45)}],
			[28, "suave", {}]],
		# Barre: gira la cintura de un lado a otro mientras suelta el chorro, como quien riega.
		[[4, "freno", {"baja": 0.08, "pasos": 0.12, "abre": 14, "vuelta": 40, "pecho": Vector3(-8, 0, 0), "cuello": Vector3(0, -30, 0), "brazo_d": Vector3(55, 0, 20), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(50, 0, -10)}],
			[8, "recta", {"baja": 0.1, "avanza": -0.05, "pasos": 0.12, "abre": 14, "vuelta": 0, "pecho": Vector3(8, 0, 0), "brazo_d": Vector3(50, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(40, 0, -30)}],
			[14, "recta", {"baja": 0.1, "avanza": -0.07, "pasos": 0.12, "abre": 14, "vuelta": -44, "pecho": Vector3(10, 0, 0), "cuello": Vector3(0, 32, 0), "brazo_d": Vector3(46, 0, 28), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(20, 0, -50)}],
			[28, "suave", {}]],
		# Hinca la rodilla, apunta alto y suelta un solo cañonazo que lo levanta del suelo.
		[[4, "freno", {"baja": 0.19, "avanza": 0.04, "pasos": 0.26, "pecho": Vector3(16, 0, 0), "cuello": Vector3(-10, 0, 0), "brazo_d": Vector3(70, 0, 14), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(80, 0, 10)}],
			[7, "golpe", {"baja": -0.06, "avanza": -0.2, "pasos": 0.26, "cadera": Vector3(14, 0, 0), "pecho": Vector3(34, 0, 0), "cuello": Vector3(-34, 0, 0), "brazo_d": Vector3(40, 0, 40), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(120, 0, -50)}],
			[11, "golpe", {"baja": 0.15, "avanza": -0.16, "pasos": 0.2, "abre": 10, "pecho": Vector3(-14, 0, 0), "brazo_d": Vector3(45, 0, 25), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(30, 0, -50)}],
			[30, "suave", {}]],
	],
}

## La de cada habilidad. El gesto llega en los fotogramas 6 a 8, y el efecto con él: es el "gesto" de datos/habilidades.json.
const HABILIDADES := {
	# Líquido tóxico: se encoge sobre el vientre, revienta hacia fuera y se sacude para salpicar a todos.
	"mariquita": [
		[3, "freno", {"baja": 0.15, "avanza": -0.03, "pecho": Vector3(-34, 0, 0), "cuello": Vector3(-24, 0, 0), "brazo_x": Vector3(60, 0, -14), "antebrazo_x": Vector3(70, 0, 0)}],
		[6, "golpe", {"baja": -0.03, "abre": 16, "pecho": Vector3(26, 0, 0), "cuello": Vector3(22, 0, 0), "brazo_x": Vector3(20, 0, 84), "antebrazo_x": Vector3(-8, 0, 0)}],
		[10, "suave", {"baja": 0.07, "abre": 16, "vuelta": 34, "pecho": Vector3(14, 0, 9), "cuello": Vector3(12, 0, -10), "brazo_x": Vector3(26, 0, 70), "antebrazo_x": Vector3(6, 0, 0)}],
		[14, "suave", {"baja": 0.04, "abre": 16, "vuelta": -34, "pecho": Vector3(14, 0, -9), "cuello": Vector3(12, 0, 10), "brazo_x": Vector3(26, 0, 78), "antebrazo_x": Vector3(-6, 0, 0)}],
		[18, "suave", {"baja": 0.07, "abre": 12, "vuelta": 20, "pecho": Vector3(8, 0, 5), "cuello": Vector3(6, 0, -6), "brazo_x": Vector3(22, 0, 52), "antebrazo_x": Vector3(4, 0, 0)}],
		[28, "suave", {}],
	],
	# Furia: ruge con la cabezota atrás y golpea un escudo contra otro, dos veces.
	"hormiga_soldado": [
		[4, "freno", {"baja": 0.13, "avanza": -0.03, "pasos": 0.12, "pecho": Vector3(-30, 0, 0), "cuello": Vector3(-22, 0, 0), "brazo_x": Vector3(34, 0, 12), "antebrazo_x": Vector3(20, 0, 0), "abdomen": Vector3(-20, 0, 0)}],
		[8, "golpe", {"baja": -0.02, "avanza": 0.02, "pasos": 0.12, "abre": 12, "pecho": Vector3(24, 0, 0), "cuello": Vector3(26, 0, 0), "cabeza": Vector3(16, 0, 0), "brazo_x": Vector3(30, -30, 70), "antebrazo_x": Vector3(10, 0, 0), "abdomen": Vector3(34, 0, 0)}],
		[11, "suave", {"baja": 0.0, "avanza": 0.02, "pasos": 0.12, "abre": 12, "pecho": Vector3(26, 0, 0), "cuello": Vector3(22, 0, 0), "cabeza": Vector3(18, 0, 0), "brazo_x": Vector3(34, -30, 76), "antebrazo_x": Vector3(10, 0, 0), "abdomen": Vector3(30, 0, 0)}],
		[14, "golpe", {"baja": 0.06, "avanza": 0.06, "pasos": 0.16, "abre": 12, "pecho": Vector3(-8, 0, 0), "cuello": Vector3(4, 0, 0), "brazo_x": Vector3(74, 26, -16), "antebrazo_x": Vector3(-10, 0, 0), "abdomen": Vector3(-8, 0, 0)}],
		[17, "suave", {"baja": 0.02, "avanza": 0.04, "pasos": 0.16, "abre": 12, "pecho": Vector3(8, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(60, -20, 40), "abdomen": Vector3(8, 0, 0)}],
		[20, "golpe", {"baja": 0.07, "avanza": 0.07, "pasos": 0.16, "abre": 12, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(2, 0, 0), "brazo_x": Vector3(76, 28, -16), "antebrazo_x": Vector3(-10, 0, 0), "abdomen": Vector3(-10, 0, 0)}],
		[32, "suave", {}],
	],
	# Aguijonazo: se tira de espaldas y mete el abdomen entero por debajo, con todo el peso detrás.
	"hormiga_bala": [
		[3, "freno", {"baja": 0.16, "avanza": -0.08, "abre": 14, "pecho": Vector3(-24, 0, 0), "cuello": Vector3(18, 0, 0), "brazo_x": Vector3(-20, 0, 30), "abdomen": Vector3(-30, 0, 0)}],
		[6, "golpe", {"baja": 0.1, "avanza": 0.26, "abre": 34, "cadera": Vector3(52, 0, 0), "pecho": Vector3(8, 0, 0), "cuello": Vector3(-44, 0, 0), "brazo_x": Vector3(-64, 0, 36), "antebrazo_x": Vector3(10, 0, 0), "abdomen": Vector3(84, 0, 0), "abdomen2": Vector3(42, 0, 0)}],
		[9, "suave", {"baja": 0.12, "avanza": 0.24, "abre": 34, "cadera": Vector3(48, 0, 4), "pecho": Vector3(8, 0, 0), "cuello": Vector3(-42, 0, 0), "brazo_x": Vector3(-62, 0, 36), "antebrazo_x": Vector3(12, 0, 0), "abdomen": Vector3(80, 0, 0), "abdomen2": Vector3(50, 0, 0)}],
		[12, "golpe", {"baja": 0.09, "avanza": 0.28, "abre": 34, "cadera": Vector3(56, 0, -4), "pecho": Vector3(8, 0, 0), "cuello": Vector3(-46, 0, 0), "brazo_x": Vector3(-66, 0, 36), "antebrazo_x": Vector3(8, 0, 0), "abdomen": Vector3(90, 0, 0), "abdomen2": Vector3(46, 0, 0)}],
		[17, "suave", {"baja": 0.11, "avanza": 0.25, "abre": 32, "cadera": Vector3(48, 0, 0), "pecho": Vector3(6, 0, 0), "cuello": Vector3(-40, 0, 0), "brazo_x": Vector3(-58, 0, 34), "antebrazo_x": Vector3(12, 0, 0), "abdomen": Vector3(80, 0, 0), "abdomen2": Vector3(42, 0, 0)}],
		[34, "suave", {}],
	],
	# Chorro hirviendo: clava los pies y aguanta un chorro largo que lo va arrastrando hacia atrás.
	"escarabajo_bombardero": [
		[3, "freno", {"baja": 0.14, "avanza": 0.05, "pasos": 0.22, "abre": 16, "pecho": Vector3(-30, 0, 0), "cuello": Vector3(22, 0, 0), "brazo_d": Vector3(66, 0, 10), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(70, 0, 16)}],
		[6, "golpe", {"baja": 0.15, "avanza": -0.1, "pasos": 0.26, "abre": 16, "pecho": Vector3(18, 0, 0), "cuello": Vector3(-24, 0, 0), "brazo_d": Vector3(56, 0, 14), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(60, 0, 18)}],
		[9, "suave", {"baja": 0.16, "avanza": -0.12, "pasos": 0.26, "abre": 16, "vuelta": 7, "pecho": Vector3(8, 0, 4), "cuello": Vector3(-14, 0, 0), "brazo_d": Vector3(60, 0, 12), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(64, 0, 18)}],
		[12, "suave", {"baja": 0.14, "avanza": -0.14, "pasos": 0.26, "abre": 16, "vuelta": -7, "pecho": Vector3(16, 0, -4), "cuello": Vector3(-22, 0, 0), "brazo_d": Vector3(56, 0, 14), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(60, 0, 18)}],
		[15, "suave", {"baja": 0.16, "avanza": -0.15, "pasos": 0.26, "abre": 16, "vuelta": 6, "pecho": Vector3(8, 0, 3), "cuello": Vector3(-14, 0, 0), "brazo_d": Vector3(60, 0, 12), "antebrazo_d": Vector3(50, 0, 0), "brazo_i": Vector3(64, 0, 18)}],
		[19, "suave", {"baja": 0.1, "avanza": -0.1, "pasos": 0.2, "abre": 12, "pecho": Vector3(-16, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_d": Vector3(40, 0, 16), "antebrazo_d": Vector3(40, 0, 0), "brazo_i": Vector3(30, 0, 0)}],
		[34, "suave", {}],
	],
}

## Lo que hace mientras espera y al ganar: los modelos los sacan de modelos/fuente/gestos.py.
const GESTOS := {
	# Se queda mirando a un lado y a otro y se frota las manos.
	"mariquita": [
		[[12, "suave", {"vuelta": 14, "cuello": Vector3(6, 0, 0), "cabeza": Vector3(4, 34, 0), "brazo_x": Vector3(30, 0, 8)}],
		[24, "suave", {"vuelta": 14, "cuello": Vector3(6, 0, 0), "cabeza": Vector3(4, 34, 0), "brazo_x": Vector3(30, 0, 8)}],
		[36, "suave", {"vuelta": -14, "cuello": Vector3(6, 0, 0), "cabeza": Vector3(4, -34, 0), "brazo_x": Vector3(30, 0, 8)}],
		[48, "suave", {"vuelta": -14, "cuello": Vector3(6, 0, 0), "cabeza": Vector3(4, -34, 0), "brazo_x": Vector3(30, 0, 8)}],
		[56, "suave", {"baja": 0.04, "pecho": Vector3(-10, 0, 0), "brazo_i": Vector3(64, 0, -18), "brazo_d": Vector3(44, 0, 18), "antebrazo_x": Vector3(50, 0, 0)}],
		[61, "suave", {"baja": 0.04, "pecho": Vector3(-10, 0, 0), "brazo_i": Vector3(44, 0, -18), "brazo_d": Vector3(64, 0, 18), "antebrazo_x": Vector3(50, 0, 0)}],
		[66, "suave", {"baja": 0.04, "pecho": Vector3(-10, 0, 0), "brazo_i": Vector3(64, 0, -18), "brazo_d": Vector3(44, 0, 18), "antebrazo_x": Vector3(50, 0, 0)}],
		[82, "suave", {}]],
		[[8, "suave", {"baja": 0.18, "pecho": Vector3(-12, 0, 0), "brazo_x": Vector3(-24, 0, 14)}],
		[14, "freno", {"baja": -0.05, "pecho": Vector3(10, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(150, 0, 24), "antebrazo_x": Vector3(20, 0, 0)}],
		[22, "suave", {"baja": 0.18, "pecho": Vector3(-6, 0, 0), "brazo_x": Vector3(110, 0, 40), "antebrazo_x": Vector3(40, 0, 0)}],
		[28, "freno", {"baja": -0.05, "vuelta": 14, "pecho": Vector3(10, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(150, 0, 24), "antebrazo_x": Vector3(20, 0, 0)}],
		[36, "suave", {"baja": 0.18, "pecho": Vector3(-6, 0, 0), "brazo_x": Vector3(110, 0, 40), "antebrazo_x": Vector3(40, 0, 0)}],
		[42, "freno", {"baja": -0.05, "vuelta": -14, "pecho": Vector3(10, 0, 0), "cuello": Vector3(10, 0, 0), "brazo_x": Vector3(150, 0, 24), "antebrazo_x": Vector3(20, 0, 0)}],
		[66, "suave", {}]],
	],
	# Pasa el peso de una pierna a otra y se da dos golpes en el escudo.
	"hormiga_soldado": [
		[[14, "suave", {"lado": 0.07, "baja": 0.04, "cuello": Vector3(8, 0, 0), "cabeza": Vector3(0, 20, 0)}],
		[30, "suave", {"lado": -0.07, "baja": 0.04, "cuello": Vector3(8, 0, 0), "cabeza": Vector3(0, -20, 0)}],
		[42, "suave", {"baja": 0.05, "brazo_x": Vector3(50, -20, 40), "antebrazo_x": Vector3(20, 0, 0)}],
		[46, "golpe", {"baja": 0.07, "pecho": Vector3(-6, 0, 0), "brazo_x": Vector3(72, 24, -14), "antebrazo_x": Vector3(10, 0, 0)}],
		[53, "suave", {"baja": 0.05, "brazo_x": Vector3(50, -20, 40), "antebrazo_x": Vector3(20, 0, 0)}],
		[57, "golpe", {"baja": 0.07, "pecho": Vector3(-6, 0, 0), "brazo_x": Vector3(72, 24, -14), "antebrazo_x": Vector3(10, 0, 0)}],
		[78, "suave", {}]],
		[[8, "suave", {"baja": 0.14, "pecho": Vector3(-14, 0, 0), "brazo_x": Vector3(50, 0, 30), "antebrazo_x": Vector3(30, 0, 0)}],
		[14, "golpe", {"baja": -0.02, "pecho": Vector3(12, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_d": Vector3(158, 0, 10), "brazo_i": Vector3(60, 0, 40), "antebrazo_x": Vector3(14, 0, 0)}],
		[24, "suave", {"baja": 0.1, "pecho": Vector3(-6, 0, 0), "brazo_d": Vector3(120, 0, 24), "brazo_i": Vector3(90, 0, 30), "antebrazo_x": Vector3(34, 0, 0)}],
		[30, "golpe", {"baja": -0.02, "pecho": Vector3(12, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_x": Vector3(158, 0, 10), "antebrazo_x": Vector3(14, 0, 0)}],
		[48, "suave", {"baja": 0.0, "pecho": Vector3(12, 0, 0), "cuello": Vector3(16, 0, 0), "brazo_x": Vector3(152, 0, 16), "antebrazo_x": Vector3(18, 0, 0)}],
		[70, "suave", {}]],
	],
	# Estira la espalda, mete el abdomen por debajo y prueba el aguijón.
	"hormiga_bala": [
		[[14, "suave", {"baja": -0.02, "pecho": Vector3(18, 0, 0), "cuello": Vector3(14, 0, 0), "brazo_x": Vector3(-30, 0, 30), "abdomen": Vector3(-24, 0, 0)}],
		[26, "suave", {"baja": -0.02, "pecho": Vector3(18, 0, 0), "cuello": Vector3(14, 0, 0), "brazo_x": Vector3(-34, 0, 34), "abdomen": Vector3(-28, 0, 0)}],
		[40, "suave", {"baja": 0.09, "abre": 14, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "abdomen": Vector3(52, 0, 0), "abdomen2": Vector3(30, 0, 0)}],
		[46, "suave", {"baja": 0.09, "abre": 14, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "abdomen": Vector3(40, 0, 0), "abdomen2": Vector3(50, 0, 0)}],
		[52, "suave", {"baja": 0.09, "abre": 14, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "abdomen": Vector3(52, 0, 0), "abdomen2": Vector3(30, 0, 0)}],
		[58, "suave", {"baja": 0.09, "abre": 14, "pecho": Vector3(-12, 0, 0), "cuello": Vector3(-20, 0, 0), "abdomen": Vector3(40, 0, 0), "abdomen2": Vector3(50, 0, 0)}],
		[80, "suave", {}]],
		[[8, "suave", {"baja": 0.14, "pecho": Vector3(-20, 0, 0), "brazo_x": Vector3(40, 0, 20), "antebrazo_x": Vector3(80, 0, 0)}],
		[14, "golpe", {"baja": 0.0, "pecho": Vector3(16, 0, 0), "cuello": Vector3(22, 0, 0), "brazo_x": Vector3(60, 0, 74), "antebrazo_x": Vector3(76, 0, 0), "abdomen": Vector3(-30, 0, 0)}],
		[24, "suave", {"baja": 0.05, "vuelta": 16, "pecho": Vector3(12, 0, 0), "cuello": Vector3(20, 0, 0), "brazo_x": Vector3(60, 0, 66), "antebrazo_x": Vector3(90, 0, 0), "abdomen": Vector3(-14, 0, 0)}],
		[34, "suave", {"baja": 0.05, "vuelta": -16, "pecho": Vector3(12, 0, 0), "cuello": Vector3(20, 0, 0), "brazo_x": Vector3(60, 0, 66), "antebrazo_x": Vector3(90, 0, 0), "abdomen": Vector3(-14, 0, 0)}],
		[42, "golpe", {"baja": 0.0, "pecho": Vector3(18, 0, 0), "cuello": Vector3(24, 0, 0), "brazo_x": Vector3(60, 0, 78), "antebrazo_x": Vector3(70, 0, 0), "abdomen": Vector3(-34, 0, 0)}],
		[68, "suave", {}]],
	],
	# Sopesa el cañón, se lo acerca a la cara para mirarlo y le da unas palmadas.
	"escarabajo_bombardero": [
		[[14, "suave", {"baja": 0.03, "cuello": Vector3(-20, 0, 0), "cabeza": Vector3(0, -18, 0), "brazo_d": Vector3(30, 0, 0), "antebrazo_d": Vector3(40, 0, 0)}],
		[30, "suave", {"baja": 0.03, "cuello": Vector3(-20, 0, 0), "cabeza": Vector3(0, -18, 0), "brazo_d": Vector3(38, 0, 0), "antebrazo_d": Vector3(44, 0, 0)}],
		[38, "suave", {"baja": 0.03, "vuelta": -10, "cuello": Vector3(-18, 0, 0), "brazo_d": Vector3(38, 0, 0), "antebrazo_d": Vector3(44, 0, 0), "brazo_i": Vector3(84, 0, 10), "antebrazo_i": Vector3(20, 0, 0)}],
		[42, "golpe", {"baja": 0.05, "vuelta": -14, "cuello": Vector3(-18, 0, 0), "brazo_d": Vector3(34, 0, 0), "antebrazo_d": Vector3(44, 0, 0), "brazo_i": Vector3(56, 0, -26), "antebrazo_i": Vector3(40, 0, 0)}],
		[49, "suave", {"baja": 0.03, "vuelta": -10, "cuello": Vector3(-18, 0, 0), "brazo_d": Vector3(38, 0, 0), "antebrazo_d": Vector3(44, 0, 0), "brazo_i": Vector3(84, 0, 10), "antebrazo_i": Vector3(20, 0, 0)}],
		[53, "golpe", {"baja": 0.05, "vuelta": -14, "cuello": Vector3(-18, 0, 0), "brazo_d": Vector3(34, 0, 0), "antebrazo_d": Vector3(44, 0, 0), "brazo_i": Vector3(56, 0, -26), "antebrazo_i": Vector3(40, 0, 0)}],
		[78, "suave", {}]],
		[[8, "suave", {"baja": 0.14, "pecho": Vector3(-12, 0, 0), "brazo_x": Vector3(30, 0, 10)}],
		[16, "golpe", {"baja": -0.02, "pecho": Vector3(14, 0, 0), "cuello": Vector3(14, 0, 0), "brazo_d": Vector3(146, 0, 14), "antebrazo_d": Vector3(16, 0, 0), "brazo_i": Vector3(30, 0, 60), "antebrazo_i": Vector3(80, 0, 0)}],
		[26, "suave", {"baja": 0.08, "pecho": Vector3(2, 0, 0), "brazo_d": Vector3(118, 0, 20), "antebrazo_d": Vector3(40, 0, 0), "brazo_i": Vector3(30, 0, 50), "antebrazo_i": Vector3(80, 0, 0)}],
		[32, "golpe", {"baja": -0.02, "pecho": Vector3(14, 0, 0), "cuello": Vector3(14, 0, 0), "brazo_d": Vector3(150, 0, 14), "antebrazo_d": Vector3(12, 0, 0), "brazo_i": Vector3(30, 0, 60), "antebrazo_i": Vector3(80, 0, 0)}],
		[48, "suave", {"baja": 0.0, "pecho": Vector3(12, 0, 0), "cuello": Vector3(12, 0, 0), "brazo_d": Vector3(146, 0, 16), "antebrazo_d": Vector3(16, 0, 0), "brazo_i": Vector3(30, 0, 56), "antebrazo_i": Vector3(84, 0, 0)}],
		[70, "suave", {}]],
	],
}


## Una biblioteca por tipo de figura.
static func crear() -> Dictionary:
	var bibliotecas := {}
	for tipo: String in ATAQUES:
		bibliotecas[tipo] = _biblioteca(ATAQUES[tipo], HABILIDADES[tipo], GESTOS[tipo])
	return bibliotecas


static func _biblioteca(ataques: Array, habilidad: Array, gestos: Array) -> AnimationLibrary:
	var biblioteca := AnimationLibrary.new()
	biblioteca.add_animation("esperar", _bucle(3.2, 32, _esperar))
	biblioteca.add_animation("andar", _bucle(PASEO, 18, _andar))
	biblioteca.add_animation("golpe", _con_claves(GOLPE))
	biblioteca.add_animation("golpe_atras", _con_claves(GOLPE_ATRAS))
	biblioteca.add_animation("golpe_izquierda", _con_claves(GOLPE_IZQUIERDA))
	biblioteca.add_animation("golpe_derecha", _con_claves(_reflejo(GOLPE_IZQUIERDA)))
	for n in ataques.size():
		biblioteca.add_animation(Ataques.NOMBRES[n], _con_claves(ataques[n]))
	biblioteca.add_animation("habilidad", _con_claves(habilidad))
	biblioteca.add_animation("gesto", _con_claves(gestos[0]))
	biblioteca.add_animation("victoria", _con_claves(gestos[1]))
	return biblioteca


## Los mismos movimientos vistos en un espejo.
static func _reflejo(claves: Array) -> Array:
	return claves.map(func(clave: Array) -> Array:
		var pose := {}
		for que: String in clave[2]:
			var valor: Variant = clave[2][que]
			if que.ends_with("_i") or que.ends_with("_d"):
				pose[que.left(-1) + ("d" if que.ends_with("i") else "i")] = valor * Vector3(1, -1, -1)
			elif valor is Vector3 and not que.ends_with("_x"):
				pose[que] = valor * Vector3(1, -1, -1)
			else:
				pose[que] = -valor if que in ["lado", "vuelta", "pasos"] else valor
		return [clave[0], clave[1], pose])


static func _bucle(duracion: float, partes: int, pose: Callable) -> Animation:
	var a := _vacia(duracion)
	a.loop_mode = Animation.LOOP_LINEAR
	for k in partes + 1:
		_escribir(a, duracion * k / partes, pose.call(TAU * k / partes))
	return a


## Una pista de giro por hueso, en el orden de Figuras.HUESOS, y al final la posición de la cadera.
static func _vacia(duracion: float) -> Animation:
	var a := Animation.new()
	a.length = duracion
	for h in Figuras.HUESOS:
		a.track_set_path(a.add_track(Animation.TYPE_ROTATION_3D), NodePath("Esqueleto:" + h[0]))
	a.track_set_path(a.add_track(Animation.TYPE_POSITION_3D), NodePath("Esqueleto:cadera"))
	return a


## Pasa por todas las posturas sin pararse en las de camino.
static func _con_claves(claves: Array) -> Animation:
	var todas := [[0, "", {}]] + claves
	var fin: int = claves[-1][0]
	var a := _vacia(fin / FOTOGRAMAS)
	var canales := {}
	for h in Figuras.HUESOS:
		canales[h[0]] = todas.map(func(c: Array) -> Vector3: return _giro(c[2], h[0]))
	for que in ["baja", "avanza", "lado", "pasos", "abre", "vuelta"]:
		canales[que] = todas.map(func(c: Array) -> Vector3: return Vector3(c[2].get(que, 0.0), 0, 0))
	for f in fin + 1:
		var pose := {}
		var borde := minf(1.0, minf(f / 3.0, (fin - f) / 4.0))
		for canal: String in canales:
			var antes: float = CADENA.get(canal.trim_suffix("_i").trim_suffix("_d"), 0.0)
			var valor := _curva(todas, canales[canal], f + antes * borde)
			pose[canal] = valor if Figuras.indice_hueso(canal) >= 0 else valor.x
		pose["antena_i"] = _latigazo(todas, canales, f) * minf(1.0, (fin - f) / 5.0)
		pose["antena_d"] = pose["antena_i"]
		_escribir(a, f / FOTOGRAMAS, pose)
	return a


## Las antenas van por detrás de la cabeza.
static func _latigazo(claves: Array, canales: Dictionary, f: float) -> Vector3:
	var ahora := 0.0
	var hace_poco := 0.0
	for h in ["cadera", "pecho", "cuello", "cabeza"]:
		ahora += _curva(claves, canales[h], f).x
		hace_poco += _curva(claves, canales[h], maxf(0.0, f - 2.0)).x
	return Vector3(clampf((hace_poco - ahora) * 0.7, -40.0, 40.0), 0, 0)


## Donde el valor da la vuelta se detiene. Un tramo "golpe" llega con toda su velocidad y se pasa un poco.
static func _curva(claves: Array, valores: Array, f: float) -> Vector3:
	var n := 0
	while n < claves.size() - 2 and f >= claves[n + 1][0]:
		n += 1
	var dura := float(claves[n + 1][0] - claves[n][0])
	var t := clampf((f - claves[n][0]) / dura, 0.0, 1.0)
	return _hermite(valores[n], valores[n + 1], _pendiente(claves, valores, n, false) * dura, _pendiente(claves, valores, n + 1, true) * dura, t)


static func _hermite(a: Vector3, b: Vector3, sale: Vector3, entra: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return a * (1.0 + 2.0 * t) * u * u + sale * t * u * u + b * t * t * (3.0 - 2.0 * t) - entra * t * t * u


## Velocidad al pasar por una clave, al llegar o al salir de ella.
static func _pendiente(claves: Array, valores: Array, n: int, al_llegar: bool) -> Vector3:
	if n == 0 or n == claves.size() - 1:
		return Vector3.ZERO
	var antes: Vector3 = (valores[n] - valores[n - 1]) / (claves[n][0] - claves[n - 1][0])
	var luego: Vector3 = (valores[n + 1] - valores[n]) / (claves[n + 1][0] - claves[n][0])
	var golpea: bool = claves[n][1] == "golpe"
	if golpea and al_llegar:
		return antes * 1.8
	var v := Vector3.ZERO
	for eje in 3:
		if antes[eje] * luego[eje] > 0.0:
			v[eje] = 2.0 * antes[eje] * luego[eje] / (antes[eje] + luego[eje])
		elif golpea:
			v[eje] = 0.45 * antes[eje]
	return v


## Escribe una postura en la animación. "pisa_i" y "pisa_d" pueden decir dónde pisa cada pie: (adelante, arriba), en metros.
static func _escribir(a: Animation, cuando: float, pose: Dictionary) -> void:
	var baja: float = pose.get("baja", 0.0)
	var avanza: float = pose.get("avanza", 0.0)
	var a_un_lado: float = pose.get("lado", 0.0)
	var ladea := rad_to_deg(atan2(a_un_lado, PIERNA))  # Las piernas se inclinan para que los pies no se vayan con la cadera.
	var cadera: Vector3 = _giro(pose, "cadera")
	for n in Figuras.HUESOS.size():
		var hueso: String = Figuras.HUESOS[n][0]
		var giro := _giro(pose, hueso)
		if hueso.begins_with("muslo") or hueso.begins_with("pierna") or hueso.begins_with("pie_"):
			var lado := -1.0 if hueso.ends_with("i") else 1.0
			var pisa: Vector2 = pose.get("pisa" + hueso.right(2), Vector2(-0.5 * lado * pose.get("pasos", 0.0), 0.0))
			giro += _pierna(hueso, pisa.x - avanza, PIERNA - baja - pisa.y, pose.get("abre", 0.0) * lado) - (cadera + Vector3(0, 0, ladea) if hueso.begins_with("muslo") else Vector3.ZERO)
			if hueso.begins_with("pie_"):
				giro.z += ladea
		var final := Quaternion.from_euler(_reposo(hueso) + giro * (PI / 180.0))
		if hueso == "cadera":
			final = Quaternion(Vector3.UP, deg_to_rad(pose.get("vuelta", 0.0))) * final
		a.rotation_track_insert_key(n, cuando, final)
	a.position_track_insert_key(Figuras.HUESOS.size(), cuando, Figuras.posicion_hueso("cadera") + Vector3(a_un_lado, -baja, -avanza))


static func _giro(pose: Dictionary, hueso: String) -> Vector3:
	if pose.has(hueso):
		return pose[hueso]
	if hueso.ends_with("_i") or hueso.ends_with("_d"):
		var v: Vector3 = pose.get(hueso.left(-1) + "x", Vector3.ZERO)
		return v if hueso.ends_with("_d") else v * Vector3(1, -1, -1)
	return Vector3.ZERO


## Dobla cadera, rodilla y tobillo para que el pie llegue a donde pisa, visto desde la cadera.
static func _pierna(hueso: String, delante: float, alto: float, abre: float) -> Vector3:
	var dobla := rad_to_deg(acos(clampf(Vector2(alto, delante).length() / PIERNA, 0.0, 1.0)))
	var inclina := rad_to_deg(atan2(delante, alto))
	if hueso.begins_with("muslo"):
		return Vector3(inclina + dobla, 0, abre)
	if hueso.begins_with("pierna"):
		return Vector3(-2.0 * dobla, 0, 0)
	return Vector3(dobla - inclina, 0, -abre)


static func _reposo(h: String) -> Vector3:
	if h.begins_with("antebrazo"):
		return Vector3(0.25, 0, 0)
	return Vector3.ZERO


## Respira y pasa el peso de una pierna a otra.
static func _esperar(t: float) -> Dictionary:
	var peso := sin(t)
	var aire := sin(2.0 * t - 0.6)
	return {
		"baja": 0.012 + 0.006 * cos(2.0 * t), "lado": 0.012 * peso,
		"cadera": Vector3(0, 3.0 * sin(t - 0.3), 0), "pecho": Vector3(2.0 * aire, -4.0 * sin(t - 0.6), 1.5 * peso), "cuello": Vector3(-1.5 * aire, 0, -peso),
		"cabeza": Vector3(0, 7.0 * sin(t - 1.2), 0), "brazo_x": Vector3(3.0 * sin(2.0 * t - 1.2), 0, 1.5 * aire), "antebrazo_x": Vector3(4.0 * sin(2.0 * t - 1.9), 0, 0),
		"abdomen": Vector3(3.0 * sin(2.0 * t - 1.6), -3.0 * sin(t - 0.9), 0), "abdomen2": Vector3(3.0 * sin(2.0 * t - 2.4), 0, 0), "antena_x": Vector3(6.0 * sin(3.0 * t), 0, 4.0 * sin(2.0 * t)),
	}


## t: 0 cuando el pie izquierdo pisa más adelante. Cada pie va media vuelta en el suelo, a la velocidad a la que avanza el cuerpo, y media en el aire.
static func _andar(t: float) -> Dictionary:
	var paso := cos(t)
	var zancada := Modelos.PASO_POR_SEGUNDO / Modelos.ALTO_DE_TRABAJO * PASEO * 0.5
	return {
		"baja": 0.055 + 0.014 * cos(2.0 * t), "lado": -0.012 * sin(t),
		"pisa_i": _pisada(t, zancada), "pisa_d": _pisada(t + PI, zancada),
		"cadera": Vector3(-3.0, -8.0 * paso, 0), "pecho": Vector3(-6.0 + 1.5 * cos(2.0 * t - 0.6), 17.0 * cos(t - 0.25), 0), "cuello": Vector3(7.0 - 1.5 * cos(2.0 * t - 0.6), -8.0 * cos(t - 0.25), 0),
		"brazo_i": Vector3(-24.0 * cos(t - 0.3), 0, -3), "brazo_d": Vector3(24.0 * cos(t - 0.3), 0, 3),
		"antebrazo_i": Vector3(8.0 - 16.0 * cos(t - 0.85), 0, 0), "antebrazo_d": Vector3(8.0 + 16.0 * cos(t - 0.85), 0, 0),
		"abdomen": Vector3(4.0 * cos(2.0 * t - 1.3), 9.0 * cos(t - 1.0), 0), "abdomen2": Vector3(4.0 * cos(2.0 * t - 2.1), 7.0 * cos(t - 1.6), 0), "antena_x": Vector3(7.0 * cos(2.0 * t - 1.8), 0, 0),
	}


static func _pisada(t: float, zancada: float) -> Vector2:
	var vuelta := fposmod(t, TAU) / PI
	if vuelta <= 1.0:
		return Vector2(zancada * (0.5 - vuelta), 0.0)
	return Vector2(zancada * (smoothstep(1.0, 2.0, vuelta) - 0.5), 0.09 * sin(PI * (vuelta - 1.0)))
