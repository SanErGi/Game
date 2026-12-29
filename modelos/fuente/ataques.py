"""Los ataques de cada criatura, según su cuerpo. Los escribe en ../<tipo>.glb: "atacar", "atacar2" y "atacar3". No toca
las demás animaciones. El juego los va alternando (vista/ataques.gd).

Uso: python3 ataques.py [tipo ...]     (sin nombres, todas)

Son 30 fotogramas por segundo. El daño se aplica al empezar, así que el golpe tiene que llegar pronto: antes del
fotograma 11. Y el ataque entero tiene que caber en la "espera" de la unidad (datos/unidades.json).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from esqueleto import Cuerpo, Glb, hacia

MODELOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')


def ruta_de(tipo):
    """Las criaturas diseñadas ya en el estilo estilizado solo tienen modelo en modelos/estilizado."""
    ruta = os.path.join(MODELOS, tipo + '.glb')
    return ruta if os.path.exists(ruta) else os.path.join(MODELOS, 'estilizado', tipo + '.glb')


onda = lambda f, periodo, fase=0.: math.sin(2 * math.pi * (f / periodo - fase))


def lados(**d):
    """'x_L' vale para los dos lados, reflejado; 'x__L' y 'x__R', solo para uno."""
    o = {}
    for k, v in d.items():
        if k == 'pieL':
            o['pieL'], o['pieR'] = v, (-v[0],) + tuple(v[1:])
        elif k.endswith('_L') and '__' not in k:
            o[k[:-2] + '.L'] = v
            o[k[:-2] + '.R'] = hacia(-v.d[0], v.d[1], v.d[2], -v.giro) if hasattr(v, 'giro') else (v[0], -v[1], -v[2])
        else:
            o[k.replace('__', '.')] = v
    return o


def con(pose, **d):
    return {**pose, **lados(**d)}


def aleteo(f, desde, hasta, amplitud, alas, periodo=3., desfase=.5):
    """Las alas zumban entre dos fotogramas. Cada par va `desfase` ciclos detrás del anterior."""
    if not desde < f < hasta:
        return {}
    a = amplitud * min(1, (f - desde) / 2, (hasta - f) / 3)
    return {f'{n}.{l}': (0, a * onda(f, periodo, k * desfase) * (-1 if l == 'L' else 1), 0) for k, n in enumerate(alas) for l in 'LR'}


def hormiga_obrera():
    """Se agacha como un muelle, sale disparada a ras de suelo con todo el cuerpo detrás de la lanza y muerde."""
    muelle = lados(mov=(0, .20, -.24), pelvis=(16, 0, 0), spine=(8, 0, 0), chest=(4, 0, 0), head=(-26, 0, 0), gaster=(-48, 0, 0), arm__R=hacia(-.08, .85, -.42), forearm__R=hacia(.02, -1, .05),
                   hand__R=hacia(.1, -1, 0), arm__L=hacia(.5, -.8, -.5), forearm__L=hacia(-.1, -1, .1), ant1_L=(-30, 0, 0), mandible_L=(0, 0, 22), pieR=(0, .10, 0, 18))
    dardo = lados(mov=(0, -.54, -.34), pelvis=(46, 0, 0), spine=(12, 0, 0), chest=(6, 0, 4), head=(-58, 0, -4), gaster=(26, 0, 0), arm__R=hacia(-.12, -1, .10), forearm__R=hacia(.02, -1, .04),
                  hand__R=hacia(.03, -1, .03), arm__L=hacia(.75, .75, .1), forearm__L=hacia(.45, .9, .2), ant1_L=(62, 0, 0), mandible_L=(0, 0, 26), pieL=(0, -.54, 0, 0), pieR=(0, .08, 0, 46))
    dardo['pieR'] = (0, .08, 0, 46)
    dardo['pieL'] = (0, -.54, 0, 0)
    bocado = con(dardo, mov=(0, -.62, -.30), pelvis=(40, 0, 0), chest=(10, 0, -4), head=(-34, 0, 0), neck=(14, 0, 0), arm__R=hacia(-.5, -.8, -.25), forearm__R=hacia(-.1, -1, -.1), mandible_L=(0, 0, -16), gaster=(40, 0, 0))
    bocado['pieR'], bocado['pieL'] = dardo['pieR'], dardo['pieL']
    return dict(claves=[(0, {}, ''), (4, muelle, 'freno'), (7, dardo, 'golpe'), (9, dardo, 'suave'), (11, bocado, 'golpe'), (13, bocado, 'suave'), (21, {}, 'suave')],
                retraso={'gaster': 1, 'ant1.L': 1, 'ant1.R': 1, 'ant2.L': 2, 'ant2.R': 2})


def cola(*subida):
    """Hacia dónde va cada anillo de la cola del escorpión: 0 = atrás, 90 = arriba, 180 = delante, 270 = abajo."""
    return {'aguijon' if i == 10 else f'tail{i + 1:02d}': hacia(0, math.cos(math.radians(a)), math.sin(math.radians(a))) for i, a in enumerate(subida)}


def escorpion():
    """Abre las dos pinzas, atrapa por los lados y clava la cola por encima de la cabeza."""
    abre = {**lados(mov=(0, .10, -.12), pelvis=(-4, 0, 0), chest=(-8, 0, 0), head=(6, 0, 0), arm_L=hacia(1, -.05, .05), forearm_L=hacia(.75, -.75, .1), hand_L=hacia(.35, -1, .1), pinza_movil_L=(0, 0, 26)),
            **cola(-25, 0, 28, 58, 86, 106, 122, 134, 146, 160, 215)}
    atrapa = {**lados(mov=(0, -.26, -.20), pelvis=(16, 0, 0), spine=(6, 0, 0), chest=(6, 0, 0), head=(-24, 0, 0), arm_L=hacia(.50, -1, -.10), forearm_L=hacia(-.10, -1, 0), hand_L=hacia(-.45, -1, 0), pinza_movil_L=(0, 0, 10), pieL=(0, 0, 0, 0)),
              **cola(-30, -10, 14, 42, 70, 92, 110, 124, 138, 154, 215)}
    atrapa.update(pieL=(0, -.10, 0, 0), pieR=(0, 0, 0, 14))
    clava = {**lados(mov=(0, -.20, -.10), pelvis=(26, 0, 0), spine=(8, 0, 0), chest=(8, 0, 0), head=(-20, 0, 0), arm_L=hacia(.62, -.85, -.35), forearm_L=hacia(-.30, -1, .10), hand_L=hacia(-.60, -.9, .1), pinza_movil_L=(0, 0, -16)),
             **cola(35, 64, 84, 98, 114, 134, 156, 174, 188, 202, 222)}
    clava.update(pieL=(0, -.10, 0, 0), pieR=(0, 0, 0, 24))
    hunde = {**clava, **cola(38, 68, 90, 106, 124, 146, 168, 186, 202, 216, 240)}
    return dict(claves=[(0, {}, ''), (3, abre, 'freno'), (6, atrapa, 'golpe'), (7, atrapa, 'suave'), (10, clava, 'golpe'), (12, hunde, 'freno'), (15, hunde, 'suave'), (29, {}, 'suave')],
                retraso={**{f'tail{i:02d}': .12 * i for i in range(1, 11)}, 'aguijon': 1.2})


def mantis():
    """Recoge las dos cuchillas contra el pecho, como rezando; las dispara a la vez, engancha y se lo lleva a la boca."""
    reza = lados(mov=(0, .16, -.02), pelvis=(-10, 0, 8), spine=(-6, 0, 6), chest=(-10, 0, 10), head=(22, 0, -16), arm_L=hacia(.40, -.70, -.60), forearm_L=hacia(-.02, -.55, .85), blade_L=hacia(.05, -.62, -.80),
                 wing_a_L=(0, -24, 0), wing_b_L=(0, -18, 0), gaster=(14, 0, 0))
    dispara = lados(mov=(0, -.34, -.14), pelvis=(24, 0, 8), spine=(10, 0, 6), chest=(10, 0, 8), head=(-34, 0, -14), arm_L=hacia(.22, -1, .16), forearm_L=hacia(.16, -1, .10), blade_L=hacia(.10, -1, .16),
                    wing_a_L=(0, 26, 0), wing_b_L=(0, 16, 0), gaster=(-26, 0, 0))
    dispara.update(pieR=(0, 0, 0, 0), pieL=(0, 0, 0, 20))
    engancha = con(dispara, arm_L=hacia(.30, -1, .02), forearm_L=hacia(-.02, -1, .22), blade_L=hacia(-.22, -.30, -1))
    engancha.update(pieR=dispara['pieR'], pieL=dispara['pieL'])
    muerde = lados(mov=(0, -.10, -.12), pelvis=(16, 0, 8), spine=(12, 0, 6), chest=(16, 0, 8), neck=(16, 0, 0), head=(-10, 0, -12), arm_L=hacia(.55, -.72, -.40), forearm_L=hacia(-.12, -.80, .62), blade_L=hacia(-.40, .10, -.95),
                   wing_a_L=(0, -10, 0), gaster=(-10, 0, 0))
    return dict(claves=[(0, {}, ''), (4, reza, 'freno'), (6, dispara, 'golpe'), (8, engancha, 'golpe'), (9, engancha, 'suave'), (13, muerde, 'suave'), (15, muerde, 'suave'), (22, {}, 'suave')],
                retraso={'gaster2': 1, 'gaster3': 2, 'wing_b.L': 1, 'wing_b.R': 1})


def ciempies():
    """Serpentea: rasga con una garra, luego con la otra, y las filas de patas se cierran en oleada detrás de cada zarpazo."""
    def zarpazo(x, avance):  # x = 1: garra izquierda
        a, b = ('.L', '.R') if x > 0 else ('.R', '.L')
        p = {'mov': (.10 * x, -avance, -.14), 'pelvis': (10, -10 * x, -16 * x), 'spine': (16, 14 * x, -14 * x), 'chest': (12, 16 * x, -20 * x), 'neck1': (-8, -14 * x, 10 * x), 'neck2': (0, -16 * x, 16 * x), 'head': (-8, -6 * x, 18 * x),
             'arm' + a: hacia(.05 * x, -1, -.10), 'forearm' + a: hacia(-.45 * x, -1, -.30), 'hand' + a: hacia(-.60 * x, -.75, -.60), 'arm' + b: hacia(-.75 * x, .45, .55), 'forearm' + b: hacia(-.35 * x, -.25, 1), 'hand' + b: hacia(-.1 * x, -.6, 1),
             'forcipula.L': (0, 0, 24), 'forcipula.R': (0, 0, -24)}
        for i in range(1, 4):
            p[f'pata{i}a{a}'], p[f'pata{i}a{b}'] = (0, 0, -34 * x), (0, 0, -20 * x)
        for i in range(1, 11):
            p[f'tail{i:02d}'] = (-2 if i == 1 else 0, 0, (5 if i < 5 else -9) * x)  # la cola no se hunde al bajar la cadera
        for i in range(3, 12):
            p[f'pc{i:02d}{a}'] = (0, 0, 22 * x)
        return p
    arma = {**zarpazo(1, -.16), 'tail01': (16, 0, 5), 'chest': (-6, 10, -22), 'spine': (-6, 8, -10), 'pelvis': (-6, -6, -8), 'arm.L': hacia(.80, -.40, -.30), 'forearm.L': hacia(.35, -.9, .3), 'hand.L': hacia(.1, -1, .4), 'arm.R': hacia(-.80, .50, .55), 'forearm.R': hacia(-.25, -.15, 1), 'hand.R': hacia(.05, -.5, 1)}
    uno, dos = zarpazo(-1, .30), zarpazo(1, .38)
    uno['pieL'], dos['pieR'], dos['pieL'] = (0, 0, 0, 0), (0, 0, 0, 26), (0, 0, 0, 0)
    fila = {f'pata{i}{k}.{l}': i * .7 for i in (1, 2, 3) for k in 'abc' for l in 'LR'}
    return dict(claves=[(0, {}, ''), (3, arma, 'freno'), (6, uno, 'golpe'), (7, uno, 'suave'), (11, dos, 'golpe'), (13, dos, 'suave'), (24, {}, 'suave')],
                retraso={**fila, **{f'tail{i:02d}': .35 * i for i in range(1, 11)}, **{f'pc{i:02d}.{l}': .4 * i for i in range(3, 12) for l in 'LR'}, 'neck2': .6, 'head': 1})


def milpies():
    """Se yergue, mete la cabeza y cae hecho una bola: pega con el caparazón y con todo su peso, no con los brazos."""
    patas = lambda g, desde=0: {f'pata{i:02d}_L': (0, g, 0) for i in range(desde, 6)}
    yergue = lados(mov=(0, .16, .05), pelvis=(-12, 0, 0), spine=(-16, 0, 0), chest=(-16, 0, 0), capucha=(-8, 0, 0), head=(20, 0, 0), arm_L=hacia(.70, -.60, -.10), forearm_L=hacia(.1, -.6, .9), ant_L=(-26, 0, 0), cola1=(12, 0, 0), **patas(-24))
    bola = lados(mov=(0, -.34, -.26), pelvis=(34, 0, 0), spine=(36, 0, 0), chest=(38, 0, 0), capucha=(16, 0, 0), neck=(20, 0, 0), head=(40, 0, 0), arm_L=(-46, 0, -20), forearm_L=(-64, 0, -26), hand_L=(-30, 0, 0), ant_L=(60, 0, 0), cola1=(-22, 0, 0), **patas(38))
    bota = con(bola, mov=(0, -.30, -.16), pelvis=(26, 0, 0), cola1=(-18, 0, 0), spine=(32, 0, 0))
    return dict(claves=[(0, {}, ''), (6, yergue, 'freno'), (10, bola, 'golpe'), (13, bota, 'freno'), (16, bola, 'golpe'), (20, bola, 'suave'), (38, {}, 'suave')],
                retraso={**{f'pata{i:02d}.{l}': .8 * i for i in range(6) for l in 'LR'}, 'capucha': .5, 'cola2': 1, 'cola3': 2, 'cola4': 3})


def escarabajo_rinoceronte():
    """Baja el cuerno hasta el suelo, lo mete por debajo y levanta de golpe, haciendo palanca con todo el cuerpo."""
    baja = lados(mov=(0, .16, -.34), pelvis=(26, 0, 0), spine=(14, 0, 0), chest=(18, 0, 0), neck=(18, 0, 0), head=(26, 0, 0), arm_L=hacia(.80, .55, -.45), forearm_L=hacia(.55, .1, -.9), hand_L=hacia(.2, -.3, -1), elytron_L=(0, 24, 0), wing_L=(0, 24, 0), pieL=(.10, 0, 0, 0))
    mete = con(baja, mov=(0, -.40, -.36), pelvis=(34, 0, 0), head=(16, 0, 0), pieL=(.10, 0, 0, 0))
    mete.update(pieL=(.10, -.34, 0, 0), pieR=(-.10, 0, 0, 22))
    levanta = lados(mov=(0, -.42, .04), pelvis=(-8, 0, 0), spine=(-14, 0, 0), chest=(-20, 0, 0), neck=(-22, 0, 0), head=(-42, 0, 0), arm_L=hacia(.95, .30, .10), forearm_L=hacia(.55, -.5, .7), hand_L=hacia(.2, -.7, .7), elytron_L=(0, -26, 0), wing_L=(0, -30, 0), abdomen=(14, 0, 0))
    levanta.update(pieL=(.10, -.34, 0, 0), pieR=(-.10, 0, 0, 34))
    return dict(claves=[(0, {}, ''), (6, baja, 'freno'), (9, mete, 'golpe'), (12, levanta, 'freno'), (16, levanta, 'suave'), (32, {}, 'suave')],
                retraso={'neck': .5, 'head': 1, 'elytron.L': 1, 'elytron.R': 1, 'wing.L': 1.5, 'wing.R': 1.5},
                extra=lambda f: aleteo(f, 11, 22, 9, ['wing']))


def arana_tejedora():
    """Mete el abdomen entre las piernas, apunta con las hileras y dispara; los tres pares de brazos lanzan el hilo uno tras otro."""
    apunta = lados(mov=(0, .02, -.04), pelvis=(-14, 0, 0), spine=(14, 0, 0), chest=(16, 0, 0), head=(-18, 0, 0), abdomen=hacia(0, -.62, -.78), arm3_L=hacia(.70, -.35, -.62), forearm3_L=hacia(-.35, -.55, -.75), hand3_L=hacia(-.4, -.4, -.8),
                   arm2_L=hacia(.90, -.10, -.42), forearm2_L=hacia(-.10, -.75, -.65), hand2_L=hacia(-.4, -.6, -.6), arm_L=hacia(.85, .35, .40), forearm_L=hacia(.30, .10, .95), hand_L=hacia(.0, .1, 1), pieL=(.10, 0, 0, 0))
    dispara = con(apunta, mov=(0, .10, .04), pelvis=(-24, 0, 0), abdomen=hacia(0, -.95, -.32), arm3_L=hacia(.45, -.90, .05), forearm3_L=hacia(.05, -1, .15), hand3_L=hacia(0, -1, .1), arm2_L=hacia(.60, -.80, .20), forearm2_L=hacia(.10, -1, .15),
                  hand2_L=hacia(0, -1, .1), arm_L=hacia(.40, -.80, .55), forearm_L=hacia(.05, -1, .20), hand_L=hacia(0, -1, 0), palpo_L=(-24, 0, 0), quelicero_L=(-12, 0, 8), **{f'dedos{n}_L': (-30, 0, 0) for n in ('', '2', '3')})
    tensa = con(dispara, mov=(0, .14, -.06), abdomen=hacia(0, -.80, -.60), arm3_L=hacia(.80, -.50, -.10), forearm3_L=hacia(.10, -1, -.05), arm2_L=hacia(.92, -.35, .15), forearm2_L=hacia(.10, -.95, .25), arm_L=hacia(.75, -.25, .65), forearm_L=hacia(.05, -.75, .65))
    par = {f'{h}{n}.{l}': r for n, r in (('3', 0), ('2', 1.6), ('', 3.2)) for h in ('arm', 'forearm', 'hand', 'dedos', 'pulgar') for l in 'LR'}
    return dict(claves=[(0, {}, ''), (4, apunta, 'freno'), (6, dispara, 'golpe'), (11, dispara, 'suave'), (16, tensa, 'suave'), (30, {}, 'suave')], retraso=par)


def anillos(*bajada):
    """Hacia dónde apunta cada anillo del abdomen: 0 = atrás, 90 = abajo, 180 = delante."""
    return {f'ab{i + 1}': hacia(0, math.cos(math.radians(a)), -math.sin(math.radians(a))) for i, a in enumerate(bajada)}


def avispa():
    """Se echa encima en el aire, se agarra con las cuatro extremidades y pica tres veces seguidas doblando el abdomen."""
    alza = {**lados(mov=(0, .18, .34), pelvis=(-6, 0, 0), chest=(6, 0, 0), arm_L=hacia(.80, -.45, .40), forearm_L=hacia(.30, -.85, .55), hand_L=hacia(-.1, -1, .2), thigh_L=hacia(.35, -.55, -.75), shin_L=hacia(.10, .55, -.85), tarsus_L=hacia(.05, -.1, -1), foot_L=hacia(.05, -.7, -.7)), 'aire': 1, **anillos(20, 30, 40, 50)}
    abraza = lados(pelvis=(-26, 0, 0), spine=(4, 0, 0), chest=(16, 0, 0), head=(-8, 0, 0), arm_L=hacia(.62, -.80, .05), forearm_L=hacia(-.25, -1, .05), hand_L=hacia(-.65, -.75, -.1), thigh_L=hacia(.60, -.85, .05), shin_L=hacia(-.10, -.55, -.85), tarsus_L=hacia(-.35, -.2, -.9), foot_L=hacia(-.4, -.5, -.7))
    pica = {**abraza, 'mov': (0, -.42, .26), 'aire': 1, **anillos(88, 132, 164, 182)}
    saca = {**abraza, 'mov': (0, -.26, .32), 'pelvis': (-14, 0, 0), 'aire': 1, **anillos(62, 88, 108, 120)}
    return dict(claves=[(0, {}, ''), (4, alza, 'freno'), (7, pica, 'golpe'), (9, saca, 'freno'), (11, pica, 'golpe'), (13, saca, 'freno'), (15, pica, 'golpe'), (17, pica, 'suave'), (26, {}, 'suave')],
                retraso={'ab2': .3, 'ab3': .6, 'ab4': .9}, extra=lambda f: aleteo(f, 1, 25, 38, ['wingF', 'wingH'], desfase=.08))


def libelula():
    """Caza al vuelo: se lanza en horizontal, junta brazos y piernas en una cesta, muerde y recula sin girarse."""
    recto = {f'abdomen{i}': hacia(0, 1, .10 - .05 * i) for i in range(1, 6)}
    toma = {**lados(mov=(0, .20, .30), pelvis=(-8, 0, 0), chest=(-4, 0, 0), head=(8, 0, 0), arm_L=hacia(.75, .30, -.50), forearm_L=hacia(.25, -.80, -.50), thigh_L=hacia(.25, -.30, -.90), shin_L=hacia(.08, .60, -.80), tarsus_L=hacia(0, .3, -1), foot_L=hacia(0, -.3, -.9)), 'aire': 1}
    cesta = {**lados(mov=(0, -.50, .14), pelvis=(52, 0, 0), spine=(4, 0, 0), chest=(0, 0, 0), head=(-52, 0, 0), arm_L=hacia(.55, -1, -.10), forearm_L=hacia(.15, -1, -.10), hand_L=hacia(-.1, -1, -.2), fingers_L=(-26, 0, 0),
                     thigh_L=hacia(.45, -.95, -.30), shin_L=hacia(.25, -.90, -.35), tarsus_L=hacia(0, -1, -.2), foot_L=hacia(-.1, -1, 0)), **recto, 'aire': 1}
    cierra = {**cesta, **lados(mov=(0, -.54, .16), neck=(14, 0, 0), head=(-34, 0, 0), arm_L=hacia(.70, -.75, -.35), forearm_L=hacia(-.60, -.80, .10), hand_L=hacia(-.75, -.2, .5), fingers_L=(34, 0, 0), thigh_L=hacia(.55, -.85, -.20), shin_L=hacia(-.30, -.85, .35), tarsus_L=hacia(-.5, -.3, .8), foot_L=hacia(-.4, .2, .8))}
    recula = {**toma, 'mov': (0, .06, .26)}
    return dict(claves=[(0, {}, ''), (4, toma, 'freno'), (8, cesta, 'golpe'), (10, cierra, 'freno'), (13, cierra, 'suave'), (19, recula, 'suave'), (26, {}, 'suave')],
                retraso={f'abdomen{i}': .4 * i for i in range(1, 6)}, extra=lambda f: aleteo(f, 1, 25, 34, ['wingF', 'wingH']))


def saltamontes():
    """Se encoge hasta el suelo, salta y suelta las dos patas traseras a la vez, con las alas abiertas de frenos."""
    encoge = lados(mov=(0, .14, -.46), pelvis=(18, 0, 0), spine=(8, 0, 0), chest=(6, 0, 0), head=(-26, 0, 0), arm_L=hacia(.70, .65, -.30), forearm_L=hacia(.45, .1, -.9), arm2_L=hacia(.75, .55, -.45), forearm2_L=hacia(.4, 0, -.9), abdomen1=(-10, 0, 0))
    encoge.update(pieL=(0, .16, 0, 10), pieR=(0, 0, 0, 10))
    abre = lambda s, a: dict(wingF_L=hacia(1, .35, s), wingH_L=hacia(1, .55, s - a))
    coz = {**lados(mov=(0, -.18, .10), pelvis=(-58, 0, 0), spine=(14, 0, 0), chest=(18, 0, 0), head=(18, 0, 0), thigh_L=hacia(.22, -1, .06), shin_L=hacia(-.04, -1, .10), tarsus_L=hacia(-.04, -1, .22), foot_L=hacia(0, -.35, 1), arm_L=hacia(.95, .20, .25), forearm_L=hacia(.60, -.30, .75),
                   arm2_L=hacia(.95, .35, -.05), forearm2_L=hacia(.70, -.3, .5), abdomen1=(24, 0, 0), abdomen2=(10, 0, 0), **abre(.45, .4)), 'aire': 1}
    recoge = {**lados(mov=(0, .02, .20), pelvis=(-16, 0, 0), thigh_L=hacia(.35, -.90, -.25), shin_L=hacia(.05, .35, -.95), tarsus_L=hacia(.05, -.3, -1), foot_L=hacia(.1, -1, -.2), arm_L=hacia(.9, -.2, .1), arm2_L=hacia(.9, -.1, -.2), **abre(.75, .5)), 'aire': 1}
    posa = con(encoge, mov=(0, .06, -.26), arm_L=hacia(.85, -.1, -.45), forearm_L=hacia(.3, -.9, -.1), arm2_L=hacia(.85, 0, -.5), forearm2_L=hacia(.3, -.9, -.3), **abre(.1, .2))
    return dict(claves=[(0, {}, ''), (5, encoge, 'freno'), (8, coz, 'suave'), (11, coz, 'suave'), (15, recoge, 'suave'), (19, posa, 'golpe'), (29, {}, 'suave')], retraso={'wingH.L': 1, 'wingH.R': 1})


def hormiga_obrera_2():
    """Da un brinco con la lanza en alto y la clava de arriba abajo, con las dos manos."""
    alza = lados(mov=(0, .06, .22), pelvis=(-14, 0, 0), spine=(-8, 0, 0), chest=(-10, 0, 0), head=(14, 0, 0), gaster=(34, 0, 0), arm__R=hacia(-.35, -.10, 1), forearm__R=hacia(.25, -.35, .9), hand__R=hacia(.05, -1, .05),
                 arm__L=hacia(.35, -.10, 1), forearm__L=hacia(-.25, -.35, .9), ant1_L=(-20, 0, 0), thigh_L=hacia(.25, -.35, -.9), shin_L=hacia(.05, .8, -.6), tarsus_L=hacia(0, .5, -.8), foot_L=hacia(0, -.3, -1))
    alza['aire'] = 1
    clava = lados(mov=(0, -.40, -.24), pelvis=(38, 0, 0), spine=(18, 0, 0), chest=(16, 0, 0), head=(-34, 0, 0), gaster=(-46, 0, 0), arm__R=hacia(-.12, -1, -.30), forearm__R=hacia(.20, -.75, -.65), hand__R=hacia(.02, -.80, -.55),
                  arm__L=hacia(.12, -1, -.30), forearm__L=hacia(-.30, -.75, -.60), ant1_L=(40, 0, 0), mandible_L=(0, 0, 18), pieL=(0, -.34, 0, 0), pieR=(0, .02, 0, 34))
    clava['pieL'], clava['pieR'] = (0, -.34, 0, 0), (0, .02, 0, 34)
    return dict(claves=[(0, {}, ''), (5, alza, 'freno'), (8, clava, 'golpe'), (12, clava, 'suave'), (21, {}, 'suave')], retraso={'gaster': 1, 'ant1.L': 1, 'ant1.R': 1, 'ant2.L': 2, 'ant2.R': 2})


def hormiga_obrera_3():
    """Se cuelga del rival con las mandíbulas y le mete el gáster entre las piernas para picar, como las hormigas de verdad."""
    abre = lados(mov=(0, .10, -.06), pelvis=(-10, 0, 0), chest=(-8, 0, 0), head=(-20, 0, 0), arm__R=hacia(-1, -.10, .20), forearm__R=hacia(-.5, -.6, .7), hand__R=hacia(-.4, -.3, 1), arm__L=hacia(1, -.10, .20), forearm__L=hacia(.4, -1, .3), mandible_L=(0, 0, 32), gaster=(20, 0, 0))
    pica = lados(mov=(0, -.62, -.16), pelvis=(-30, 0, 0), spine=(30, 0, 0), chest=(34, 0, 0), head=(-26, 0, 0), arm__R=hacia(-.75, -.65, .35), forearm__R=hacia(-.1, -.7, .8), hand__R=hacia(-.25, -.2, 1), arm__L=hacia(.45, -1, .10), forearm__L=hacia(-.45, -1, .10), mandible_L=(0, 0, -18),
                 gaster=hacia(0, -1, -.25), pieL=(.12, -.44, 0, 0))
    pica['pieR'] = (-.12, -.20, 0, 20)
    tira = con(pica, mov=(0, -.52, -.10), head=(-10, 0, 14), gaster=hacia(0, -1, .02), pieL=(.12, -.44, 0, 0))
    tira['pieR'] = (-.12, -.20, 0, 20)
    return dict(claves=[(0, {}, ''), (4, abre, 'freno'), (8, pica, 'golpe'), (11, tira, 'freno'), (14, pica, 'suave'), (22, {}, 'suave')], retraso={'gaster': .8, 'ant1.L': 1, 'ant1.R': 1})


def escorpion_2():
    """Tijeretazo: mete una pinza abierta, la cierra, y tira mientras entra la otra. La cola se aparta y hace de contrapeso."""
    def pinza(x, avance):  # x = 1: pinza izquierda
        a, b = ('.L', '.R') if x > 0 else ('.R', '.L')
        p = {**cola(-35, -15, 10, 35, 58, 78, 95, 108, 118, 128, 170), 'mov': (0, -avance, -.18), 'pelvis': (18, 0, -20 * x), 'spine': (8, 0, -14 * x), 'chest': (8, 0, -18 * x), 'head': (-20, 0, 34 * x),
             'arm' + a: hacia(.10 * x, -1, .05), 'forearm' + a: hacia(-.12 * x, -1, .02), 'hand' + a: hacia(-.20 * x, -1, 0), 'arm' + b: hacia(-.85 * x, .55, -.10), 'forearm' + b: hacia(-.45 * x, -.75, .10), 'hand' + b: hacia(-.1 * x, -1, .1),
             'pinza_movil' + a: (0, 0, -20 * x), 'pinza_movil' + b: (0, 0, -30 * x)}
        p['pie' + a[1]], p['pie' + b[1]] = (0, -.26, 0, 0), (0, 0, 0, 22)
        return p
    arma = {**pinza(-1, -.12), 'pelvis': (0, 0, -16), 'arm.R': hacia(-.85, .35, .10), 'forearm.R': hacia(-.5, -.8, .1), 'hand.R': hacia(-.1, -1, .1), 'pinza_movil.R': (0, 0, -32), 'arm.L': hacia(.5, -.8, -.2), 'pieL': (0, 0, 0, 0), 'pieR': (0, 0, 0, 0)}
    entra = {**pinza(-1, .24), 'pinza_movil.R': (0, 0, -32)}
    return dict(claves=[(0, {}, ''), (4, arma, 'freno'), (7, entra, 'golpe'), (9, pinza(-1, .24), 'golpe'), (13, pinza(1, .30), 'golpe'), (16, pinza(1, .26), 'suave'), (30, {}, 'suave')],
                retraso={f'tail{i:02d}': .3 * i for i in range(1, 11)})


def rodea(x, *giro, baja=-.10):
    """Hacia dónde va cada anillo de una cola que barre a ras de suelo por el lado x: 0 = atrás, 90 = de lado, 180 = delante."""
    return [hacia(x * math.sin(math.radians(a)), math.cos(math.radians(a)), baja) for a in giro]


def escorpion_3():
    """Coletazo: baja la cola, gira la cadera y barre de lado, como un látigo que pasa por delante."""
    anillos_cola = [f'tail{i:02d}' for i in range(1, 11)] + ['aguijon']
    arma = {**lados(mov=(0, .04, -.16), pelvis=(6, 0, 34), spine=(4, 0, 14), chest=(4, 0, 16), head=(-8, 0, -44), arm_L=hacia(.7, -.7, -.2), forearm_L=hacia(.1, -1, .2)), **dict(zip(anillos_cola, rodea(1, 10, 4, -4, -14, -24, -34, -44, -52, -60, -66, -70, baja=.18)))}
    barre = {**lados(mov=(.10, -.22, -.24), pelvis=(10, 0, -52), spine=(6, 0, -16), chest=(6, 0, -18), head=(-14, 0, 66), arm__L=hacia(.5, -.9, .1), arm__R=hacia(-.9, .2, .3), forearm_L=hacia(.1, -1, .3)), **dict(zip(anillos_cola, rodea(1, 70, 88, 104, 118, 130, 140, 150, 158, 166, 172, 178, baja=.16)))}
    barre.update(pieL=(0, .06, 0, 24), pieR=(0, -.12, 0, 0))
    pasa = {**barre, 'pelvis': (8, 0, -64), **dict(zip(anillos_cola, rodea(1, 80, 102, 122, 140, 156, 170, 182, 194, 206, 216, 226, baja=.16)))}
    return dict(claves=[(0, {}, ''), (5, arma, 'freno'), (9, barre, 'golpe'), (13, pasa, 'freno'), (16, pasa, 'suave'), (33, {}, 'suave')], retraso={h: .14 * i for i, h in enumerate(anillos_cola)})


def mantis_2():
    """Dos tajos cruzados, en aspa: primero una cuchilla de arriba abajo y luego la otra."""
    def tajo(x, avance):  # x = 1: cuchilla izquierda
        a, b = ('.L', '.R') if x > 0 else ('.R', '.L')
        p = {'mov': (0, -avance, -.18), 'pelvis': (18, 0, -14 * x), 'spine': (10, 0, -14 * x), 'chest': (12, 0, -22 * x), 'head': (-24, 0, 36 * x), 'arm' + a: hacia(-.10 * x, -1, -.40), 'forearm' + a: hacia(-.50 * x, -.85, -.45), 'blade' + a: hacia(-.65 * x, -.55, -.75),
             'arm' + b: hacia(-.75 * x, .15, .85), 'forearm' + b: hacia(-.45 * x, -.30, 1), 'blade' + b: hacia(-.20 * x, -.55, .95), 'wing_a.L': (0, 20, 0), 'wing_a.R': (0, -20, 0), 'gaster': (-12, 0, 14 * x)}
        p['pie' + a[1]], p['pie' + b[1]] = (0, -.20, 0, 0), (0, 0, 0, 18)
        return p
    arma = {**tajo(1, -.10), 'pelvis': (-6, 0, -14), 'chest': (-8, 0, -20), 'arm.L': hacia(.5, -.7, -.3), 'forearm.L': hacia(.1, -.8, .5), 'blade.L': hacia(0, -1, -.3), 'pieL': (0, 0, 0, 0), 'pieR': (0, 0, 0, 0)}
    return dict(claves=[(0, {}, ''), (4, arma, 'freno'), (7, tajo(-1, .28), 'golpe'), (8, tajo(-1, .28), 'suave'), (12, tajo(1, .34), 'golpe'), (14, tajo(1, .32), 'suave'), (22, {}, 'suave')], retraso={'gaster2': 1, 'gaster3': 2})


def mantis_3():
    """Abre las alas para parecer mayor, salta y cae con las dos cuchillas desde arriba."""
    alas = lambda a: dict(wing_a_L=(0, a, 0), wing_b_L=(0, a * .7, 0))
    amenaza = {**lados(mov=(0, .02, .34), pelvis=(-12, 0, 0), spine=(-10, 0, 0), chest=(-12, 0, 0), head=(18, 0, 0), arm_L=hacia(.55, .15, 1), forearm_L=hacia(.25, -.10, 1), blade_L=hacia(.05, .35, 1), gaster=(30, 0, 0),
                       thigh_L=hacia(.40, -.75, -.55), shin_L=hacia(.10, .55, -.85), tarsus_L=hacia(0, .1, -1), foot_L=hacia(0, -.5, -.9), **alas(46)), 'aire': 1}
    cae = lados(mov=(0, -.36, -.26), pelvis=(32, 0, 0), spine=(14, 0, 0), chest=(14, 0, 0), head=(-40, 0, 0), arm_L=hacia(.24, -1, -.10), forearm_L=hacia(.06, -.95, -.40), blade_L=hacia(-.04, -.62, -.80), gaster=(-34, 0, 0), pieL=(.08, -.22, 0, 0), **alas(-14))
    cae['pieR'] = (-.08, .04, 0, 26)
    return dict(claves=[(0, {}, ''), (5, amenaza, 'freno'), (8, cae, 'golpe'), (12, cae, 'suave'), (22, {}, 'suave')], retraso={'gaster2': 1, 'gaster3': 2, 'wing_b.L': 1, 'wing_b.R': 1})


def ciempies_2():
    """Se alza, cae con la cabeza por delante y cierra las forcípulas, los colmillos del veneno, abrazándolo con todas las patas."""
    patas = lambda g: {f'pata{i}a_L': (0, 0, g) for i in range(1, 4)}
    alza = lados(mov=(0, .18, .06), pelvis=(-10, 0, 0), spine=(-14, 0, 0), chest=(-18, 0, 0), neck1=(-14, 0, 0), neck2=(-10, 0, 0), head=(22, 0, 0), arm_L=hacia(1, .20, .35), forearm_L=hacia(.55, -.45, .8), hand_L=hacia(.2, -.7, .8), forcipula_L=(0, 0, 34), ant1_L=(-24, 0, 0), tail01=(10, 0, 0), **patas(34))
    muerde = lados(mov=(0, -.34, -.16), pelvis=(26, 0, 0), spine=(20, 0, 0), chest=(20, 0, 0), neck1=(18, 0, 0), neck2=(6, 0, 0), head=(-44, 0, 0), arm_L=hacia(.55, -.95, -.10), forearm_L=hacia(-.35, -1, .05), hand_L=hacia(-.8, -.6, 0), forcipula_L=(0, 0, 30), ant1_L=(34, 0, 0), tail01=(-10, 0, 0), pieL=(0, 0, 0, 14), **patas(-34))
    cierra = con(muerde, mov=(0, -.38, -.20), head=(-30, 0, 0), forcipula_L=(0, 0, -22), pieL=(0, 0, 0, 16))
    sacude = lambda x: {**cierra, 'neck1': (18, 0, 16 * x), 'neck2': (6, 0, 14 * x), 'head': (-30, 14 * x, 0)}
    return dict(claves=[(0, {}, ''), (5, alza, 'freno'), (8, muerde, 'golpe'), (10, cierra, 'golpe'), (13, sacude(1), 'suave'), (16, sacude(-1), 'suave'), (24, {}, 'suave')],
                retraso={**{f'pata{i}{k}.{l}': i * .5 for i in (1, 2, 3) for k in 'abc' for l in 'LR'}, 'ant2.L': 1, 'ant2.R': 1})


def ciempies_3():
    """Barre a ras de suelo con la cola entera, que llega un anillo detrás de otro."""
    anillos_cola = [f'tail{i:02d}' for i in range(1, 11)]
    arma = {**lados(mov=(0, .02, -.08), pelvis=(4, 0, -26), spine=(0, 0, -10), chest=(-4, 0, -14), head=(0, 0, 34), arm_L=hacia(.85, -.2, .5), forearm_L=hacia(.3, -.8, .6)), **dict(zip(anillos_cola, rodea(-1, -4, -10, -18, -26, -34, -42, -50, -58, -64, -70, baja=-.05)))}
    arma['tail01'] = hacia(0, .75, -.65)
    barre = {**lados(mov=(-.08, -.10, -.14), pelvis=(6, 0, 56), spine=(4, 0, 16), chest=(4, 0, 18), neck1=(0, 0, -24), neck2=(0, 0, -20), head=(-6, 0, -26), arm__L=hacia(.8, .5, .5), forearm__L=hacia(.4, -.2, 1), arm__R=hacia(-.7, -.7, .4), forearm__R=hacia(-.2, -1, .4)), **dict(zip(anillos_cola, rodea(-1, 50, 72, 92, 110, 126, 140, 152, 162, 170, 178, baja=.02)))}
    barre['tail01'] = hacia(-.65, .40, -.62)
    barre.update(pieR=(0, .04, 0, 20), pieL=(0, -.10, 0, 0))
    pasa = {**barre, 'pelvis': (6, 0, 66), **dict(zip(anillos_cola[1:], rodea(-1, 86, 108, 128, 146, 162, 176, 188, 200, 210, baja=.02)))}
    return dict(claves=[(0, {}, ''), (5, arma, 'freno'), (9, barre, 'golpe'), (13, pasa, 'freno'), (24, {}, 'suave')], retraso={h: .16 * i for i, h in enumerate(anillos_cola)})


def milpies_2():
    """Se le echa encima y lo pisotea con todas las filas de patas, que bajan en oleada."""
    def monta(f0, avance, x):
        return lados(mov=(0, -avance, -.10), pelvis=(22, 0, 5 * x), spine=(12, 0, 5 * x), chest=(6, 0, 6 * x), capucha=(-8, 0, 0), head=(-10, 0, -10 * x), arm_L=hacia(.45, -1, .30 if x > 0 else -.45), forearm_L=hacia(.05, -.7, -.75 if x > 0 else -.95), hand_L=hacia(0, -.5, -.9),
                     cola1=(-16, 0, 0), **{f'pata{i:02d}_L': (-34 if (i + f0) % 2 else 34, 0, 0) for i in range(6)})
    alza = lados(mov=(0, .10, .04), pelvis=(-10, 0, 0), spine=(-14, 0, 0), chest=(-12, 0, 0), head=(12, 0, 0), arm_L=hacia(.45, -.40, 1), forearm_L=hacia(.15, -.6, .9), hand_L=hacia(0, -.8, .5), cola1=(10, 0, 0), **{f'pata{i:02d}_L': (-44, 0, 0) for i in range(6)})
    return dict(claves=[(0, {}, ''), (6, alza, 'freno'), (10, monta(0, .30, 1), 'golpe'), (14, monta(1, .36, -1), 'suave'), (18, monta(0, .38, 1), 'suave'), (22, monta(1, .36, -1), 'suave'), (38, {}, 'suave')],
                retraso={f'pata{i:02d}.{l}': .6 * i for i in range(6) for l in 'LR'})


def milpies_3():
    """Balancea el tronco hacia un lado y golpea de costado con la coraza, como un ariete que gira."""
    def lado(x, g, avance):
        return lados(mov=(.10 * x, -avance, -.06), pelvis=(8, 12 * x * g, 20 * x), spine=(12, 16 * x * g, 24 * x), chest=(14, 16 * x * g, 26 * x), capucha=(10, 0, 8 * x), neck=(8, 0, 0), head=(12, 0, 10 * x), arm_L=hacia(.50, -.55, -.75), forearm_L=hacia(-.25, -.9, -.2), ant_L=(20, 0, 0), cola1=(-8, 0, -12 * x))
    arma = lado(1, 1, -.10)
    da = con(lado(-1, 1, .34), pelvis=(24, -12, -22), spine=(16, -12, -26))
    return dict(claves=[(0, {}, ''), (6, arma, 'freno'), (10, da, 'golpe'), (13, da, 'suave'), (17, lado(-1, .6, .20), 'suave'), (36, {}, 'suave')],
                retraso={**{f'pata{i:02d}.{l}': .4 * (6 - i) for i in range(6) for l in 'LR'}, 'chest': .6, 'capucha': 1, 'head': 1.2, 'cola2': 1, 'cola3': 2})


def escarabajo_rinoceronte_2():
    """Levanta los dos puños por encima del cuerno y los descarga juntos, como un mazo."""
    alza = lados(mov=(0, .10, .02), pelvis=(-12, 0, 0), spine=(-12, 0, 0), chest=(-14, 0, 0), neck=(8, 0, 0), head=(8, 0, 0), arm_L=hacia(.55, .05, 1), forearm_L=hacia(-.30, .10, 1), hand_L=hacia(-.4, .1, .9), elytron_L=(0, -16, 0), wing_L=(0, -20, 0), abdomen=(12, 0, 0))
    cae = lados(mov=(0, -.34, -.34), pelvis=(34, 0, 0), spine=(18, 0, 0), chest=(16, 0, 0), neck=(-14, 0, 0), head=(-26, 0, 0), arm_L=hacia(.40, -1, -.45), forearm_L=hacia(-.28, -.75, -.75), hand_L=hacia(-.2, -.5, -1), elytron_L=(0, 14, 0), wing_L=(0, 14, 0), pieL=(.10, -.24, 0, 0))
    cae['pieR'] = (-.10, 0, 0, 24)
    bota = con(cae, mov=(0, -.30, -.26), pelvis=(28, 0, 0), pieL=(.10, -.24, 0, 0))
    bota['pieR'] = (-.10, 0, 0, 24)
    return dict(claves=[(0, {}, ''), (6, alza, 'freno'), (10, cae, 'golpe'), (13, bota, 'freno'), (18, bota, 'suave'), (34, {}, 'suave')], retraso={'elytron.L': 1, 'elytron.R': 1, 'wing.L': 1.5, 'wing.R': 1.5})


def escarabajo_rinoceronte_3():
    """Cornada de lado: gira el tronco, carga con el hombro y barre con el cuerno de izquierda a derecha."""
    def cuerno(x, avance, alto=0):
        return lados(mov=(.10 * x, -avance, -.22), pelvis=(20, 0, 16 * x), spine=(16, 0, 18 * x), chest=(18, 0, 20 * x), neck=(16, 0, 18 * x), head=(20 - alto, 0, 26 * x), arm__L=hacia(.85, .4 * x, -.2), forearm__L=hacia(.45, -.6, .5), arm__R=hacia(-.85, -.4 * x, -.2), forearm__R=hacia(-.45, -.6, .5), elytron_L=(0, 10, 0))
    arma, da = cuerno(1, -.12), cuerno(-1, .40, 10)
    da.update(pieR=(-.10, -.30, 0, 0), pieL=(.10, .02, 0, 28))
    return dict(claves=[(0, {}, ''), (6, arma, 'freno'), (10, da, 'golpe'), (14, da, 'suave'), (32, {}, 'suave')], retraso={'neck': .5, 'head': 1, 'chest': .3})


def arana_tejedora_2():
    """Boleadora: voltea el hilo por encima de la cabeza con los brazos de arriba y lo suelta de un latigazo."""
    def volteo(x, y):
        return lados(mov=(.04 * x, .10, -.02), pelvis=(-8, 0, 0), spine=(-6, 0, 0), chest=(-6, 0, 10 * x), head=(8, 0, -8 * x), arm__L=hacia(.45 + .2 * x, .1 + .3 * y, 1), forearm__L=hacia(-.45 + .5 * x, .5 * y, 1), hand__L=hacia(.7 * x, .7 * y, .5),
                     arm__R=hacia(-.45 + .2 * x, .1 + .3 * y, 1), forearm__R=hacia(.45 + .5 * x, .5 * y, 1), hand__R=hacia(.7 * x, .7 * y, .5), arm2_L=hacia(1, .15, .10), forearm2_L=hacia(.5, -.7, .4), arm3_L=hacia(.8, -.1, -.6), forearm3_L=hacia(.3, -.8, -.5), abdomen=(-12, 0, 0))
    suelta = lados(mov=(0, -.20, -.12), pelvis=(18, 0, 0), spine=(12, 0, 0), chest=(14, 0, 0), head=(-28, 0, 0), arm_L=hacia(.28, -1, .25), forearm_L=hacia(-.05, -1, .02), hand_L=hacia(0, -1, -.2), arm2_L=hacia(.95, .45, 0), forearm2_L=hacia(.6, .3, .7), arm3_L=hacia(.8, .5, -.4), forearm3_L=hacia(.5, .3, -.8), abdomen=(-34, 0, 0), pieL=(0, -.18, 0, 0))
    suelta['pieR'] = (0, .04, 0, 26)
    return dict(claves=[(0, {}, ''), (2, volteo(1, 0), 'suave'), (3, volteo(0, 1), 'recta'), (4, volteo(-.6, .8), 'recta'), (6, suelta, 'golpe'), (13, suelta, 'suave'), (28, {}, 'suave')], retraso={'hand.L': .4, 'hand.R': .4, 'abdomen': 1})


def arana_tejedora_3():
    """Se planta en amenaza, con los seis brazos abiertos en abanico, y escupe la seda con los quelíceros."""
    amenaza = lados(mov=(0, .12, .02), pelvis=(-14, 0, 0), spine=(-10, 0, 0), chest=(-12, 0, 0), head=(10, 0, 0), arm_L=hacia(.65, -.05, 1), forearm_L=hacia(.25, -.35, 1), hand_L=hacia(0, -.8, .6), arm2_L=hacia(1, -.05, .30), forearm2_L=hacia(.75, -.35, .6), hand2_L=hacia(.4, -.8, .4), arm3_L=hacia(1, -.05, -.45), forearm3_L=hacia(.85, -.45, -.1), hand3_L=hacia(.5, -.8, -.2),
                    quelicero_L=(-20, 0, 16), palpo_L=(-26, 0, 12), abdomen=(24, 0, 0), pieL=(.12, 0, 0, 0))
    escupe = con(amenaza, mov=(0, -.24, -.16), pelvis=(20, 0, 0), spine=(14, 0, 0), chest=(12, 0, 0), head=(-40, 0, 0), arm_L=hacia(.80, .30, .80), forearm_L=hacia(.55, .10, .9), arm2_L=hacia(1, .40, .15), forearm2_L=hacia(.85, .10, .5), arm3_L=hacia(1, .45, -.40), forearm3_L=hacia(.9, .1, -.3), quelicero_L=(12, 0, -10), palpo_L=(20, 0, 0), abdomen=(-30, 0, 0), pieL=(.12, -.10, 0, 0))
    return dict(claves=[(0, {}, ''), (4, amenaza, 'freno'), (7, escupe, 'golpe'), (12, escupe, 'suave'), (28, {}, 'suave')], retraso={'abdomen': 1, 'hand.L': 1, 'hand.R': 1, 'hand2.L': 1.4, 'hand2.R': 1.4, 'hand3.L': 1.8, 'hand3.R': 1.8})


def avispa_2():
    """Estocada: sube, se pone en horizontal con los pies por delante y entra con el aguijón como una lanza."""
    patas = dict(thigh_L=hacia(.45, .10, -.95), shin_L=hacia(.15, .75, -.6), tarsus_L=hacia(.05, .8, -.5), foot_L=hacia(0, .3, -.9))
    sube = {**lados(mov=(0, .26, .62), pelvis=(-22, 0, 0), spine=(-6, 0, 0), chest=(-4, 0, 0), head=(22, 0, 0), arm_L=hacia(.85, .10, .50), forearm_L=hacia(.5, -.4, .8), hand_L=hacia(.2, -.4, .9), **patas), 'aire': 1, **anillos(50, 74, 94, 110)}
    clava = {**lados(mov=(0, -.34, .30), pelvis=(-50, 0, 0), spine=(6, 0, 0), chest=(14, 0, 0), head=(32, 0, 0), arm_L=hacia(.95, .45, .30), forearm_L=hacia(.8, .5, .4), hand_L=hacia(.5, .8, .2), thigh_L=hacia(.70, -.40, -.60), shin_L=hacia(.30, .20, -1), tarsus_L=hacia(.1, .4, -.9), foot_L=hacia(0, 0, -1)), 'aire': 1, **anillos(168, 176, 180, 182)}
    return dict(claves=[(0, {}, ''), (5, sube, 'freno'), (8, clava, 'golpe'), (12, clava, 'suave'), (17, sube, 'suave'), (26, {}, 'suave')], retraso={'ab2': .2, 'ab3': .4, 'ab4': .6}, extra=lambda f: aleteo(f, 1, 25, 38, ['wingF', 'wingH'], desfase=.08))


def avispa_3():
    """Se lanza de cabeza, lo sujeta con las manos y muerde a tirones con las mandíbulas."""
    recto = anillos(-12, -8, 0, 8)
    toma = {**lados(mov=(0, .20, .26), pelvis=(6, 0, 0), chest=(-6, 0, 0), head=(-10, 0, 0), arm_L=hacia(.95, .10, .10), forearm_L=hacia(.45, -.9, .2), hand_L=hacia(-.1, -1, .2), mandible_L=(0, 0, 26), thigh_L=hacia(.25, .20, -1), shin_L=hacia(.1, .8, -.6), tarsus_L=hacia(0, .9, -.3), foot_L=hacia(0, .7, -.6)), 'aire': 1, **recto}
    muerde = {**toma, **lados(mov=(0, -.44, .22), pelvis=(58, 0, 0), spine=(4, 0, 0), chest=(2, 0, 0), neck=(-6, 0, 0), head=(-48, 0, 0), arm_L=hacia(.50, -1, -.10), forearm_L=hacia(-.25, -1, .10), hand_L=hacia(-.7, -.7, 0), mandible_L=(0, 0, -16), thigh_L=hacia(.20, 1, -.30), shin_L=hacia(.05, 1, .15), tarsus_L=hacia(0, 1, .1), foot_L=hacia(0, 1, -.2)), **anillos(-20, -14, -8, 0)}
    tira = lambda x: {**muerde, 'mov': (0, -.36, .26), 'neck': (-6, 0, 12 * x), 'head': (-40, 18 * x, 14 * x)}
    return dict(claves=[(0, {}, ''), (4, toma, 'freno'), (8, muerde, 'golpe'), (11, tira(1), 'freno'), (14, tira(-1), 'suave'), (17, muerde, 'suave'), (26, {}, 'suave')], retraso={'ab2': .4, 'ab3': .8, 'ab4': 1.2, 'ant1.L': 1, 'ant1.R': 1}, extra=lambda f: aleteo(f, 1, 25, 38, ['wingF', 'wingH'], desfase=.08))


def libelula_2():
    """Coletazo: da media vuelta en el aire y suelta el abdomen, largo como un látigo, de lado."""
    largo = [f'abdomen{i}' for i in range(1, 6)]
    arma = {**lados(mov=(0, .10, .26), pelvis=(0, 0, 40), chest=(0, 0, 14), head=(0, 0, -44), arm_L=hacia(.9, 0, .4), forearm_L=hacia(.5, -.6, .6), thigh_L=hacia(.25, -.35, -.9), shin_L=hacia(.08, .6, -.8), tarsus_L=hacia(0, .3, -1), foot_L=hacia(0, -.3, -.9)), 'aire': 1, **dict(zip(largo, rodea(1, 0, -14, -28, -42, -54, baja=.05)))}
    da = {**arma, **lados(mov=(0, -.66, .30), pelvis=(10, 0, -64), chest=(0, 0, -20), head=(-6, 0, 76), arm__L=hacia(.6, -.7, .5), arm__R=hacia(-.9, .5, .3)), **dict(zip(largo, rodea(1, 96, 118, 138, 156, 170, baja=.08)))}
    pasa = {**da, 'pelvis': (10, 0, -80), **dict(zip(largo, rodea(1, 116, 146, 172, 194, 212, baja=.08)))}
    return dict(claves=[(0, {}, ''), (5, arma, 'freno'), (9, da, 'golpe'), (12, pasa, 'freno'), (26, {}, 'suave')], retraso={h: .3 * i for i, h in enumerate(largo)}, extra=lambda f: aleteo(f, 1, 25, 34, ['wingF', 'wingH']))


def libelula_3():
    """Cae en picado con las patas por delante, como un halcón, y se impulsa en el rival para volver."""
    recto = {f'abdomen{i}': hacia(0, 1, .05 + .10 * i) for i in range(1, 6)}
    sube = {**lados(mov=(0, .24, .66), pelvis=(14, 0, 0), chest=(4, 0, 0), head=(-14, 0, 0), arm_L=hacia(.9, .35, .30), forearm_L=hacia(.5, .1, .8), thigh_L=hacia(.30, -.75, -.45), shin_L=hacia(.08, .45, -.9), tarsus_L=hacia(0, .3, -1), foot_L=hacia(0, -.4, -.9)), **recto, 'aire': 1}
    garras = {**sube, **lados(mov=(0, -.28, .30), pelvis=(-34, 0, 0), spine=(8, 0, 0), chest=(14, 0, 0), head=(10, 0, 0), arm_L=hacia(1, .30, .55), forearm_L=hacia(.8, 0, .8), thigh_L=hacia(.24, -1, .05), shin_L=hacia(.04, -1, -.10), tarsus_L=hacia(0, -1, .25), foot_L=hacia(0, -.6, .8)), **{f'abdomen{i}': hacia(0, .8, -.75 + .14 * i) for i in range(1, 6)}}
    empuja = {**sube, 'mov': (0, .20, .48), 'pelvis': (-20, 0, 0)}
    return dict(claves=[(0, {}, ''), (5, sube, 'freno'), (8, garras, 'golpe'), (11, garras, 'suave'), (16, empuja, 'suave'), (26, {}, 'suave')], retraso={f'abdomen{i}': .4 * i for i in range(1, 6)}, extra=lambda f: aleteo(f, 1, 25, 34, ['wingF', 'wingH']))


def saltamontes_2():
    """Patada giratoria: apoya un pie, gira la cadera y barre a la altura del pecho con la otra pata, larguísima."""
    recoge = lados(mov=(.08, .06, -.10), pelvis=(4, 0, -26), spine=(0, 0, -8), chest=(0, 0, -10), head=(-4, 0, 36), arm_L=hacia(.6, -.7, .3), forearm_L=hacia(0, -.8, .6), arm2_L=hacia(.8, -.5, 0), forearm2_L=hacia(.2, -.9, .3))
    recoge['pieL'], recoge['pieR'] = (0, 0, 0, 0), (0, .10, .12, 30)
    # La pata que pega va suelta; la otra sigue en el suelo.
    def pata(d, m, t):
        return {'suelta': 'R', 'thigh.R': d, 'shin.R': m, 'tarsus.R': t, 'foot.R': hacia(.1, -.6, .8)}
    alza = {**recoge, **pata(hacia(-.9, -.25, .10), hacia(-.5, .75, -.45), hacia(-.4, .8, -.4)), 'pelvis': (0, -14, 0)}
    da = {**lados(mov=(.12, -.12, -.06), pelvis=(-14, -34, 46), spine=(6, 10, 14), chest=(6, 12, 10), head=(4, 10, -56), arm__L=hacia(.7, .7, .3), forearm__L=hacia(.4, .4, .8), arm__R=hacia(-.6, -.4, .8), forearm__R=hacia(-.2, -.5, .9), arm2_L=hacia(.9, .2, .1), wingF_L=hacia(1, .6, .3), wingH_L=hacia(1, .8, .1)), **pata(hacia(-.18, -1, .14), hacia(.10, -1, .06), hacia(.2, -1, .1)), 'pieL': (0, 0, 0, 14)}
    sigue = {**da, 'pelvis': (-14, -34, 66), **pata(hacia(.30, -1, .05), hacia(.45, -.85, -.10), hacia(.5, -.8, -.1))}
    baja = {**recoge, 'pelvis': (6, 0, 16), 'pieR': (0, -.10, .06, 20)}
    return dict(claves=[(0, {}, ''), (3, recoge, 'freno'), (5, alza, 'suave'), (8, da, 'golpe'), (12, sigue, 'freno'), (18, baja, 'suave'), (28, {}, 'suave')], retraso={'wingH.L': 1, 'wingH.R': 1})


def saltamontes_3():
    """Se abalanza y rasga en ráfaga con los cuatro brazos, dos y dos, frotándolos como cuando canta."""
    def rasga(x, avance):
        a, b = ('.L', '.R') if x > 0 else ('.R', '.L')
        p = {**lados(mov=(0, -avance, -.16), pelvis=(26, 0, 0), spine=(10, 0, -5 * x), chest=(10, 0, -12 * x), head=(-34, 0, 12 * x), abdomen1=(-14, 0, 0), wingF_L=hacia(1, .9, .4), wingH_L=hacia(1, .9, .2)),
             'arm' + a: hacia(.10 * x, -1, -.25), 'forearm' + a: hacia(-.25 * x, -.85, -.60), 'hand' + a: hacia(-.3 * x, -.6, -.8), 'arm' + b: hacia(-.60 * x, -.35, .85), 'forearm' + b: hacia(-.20 * x, -.75, .75), 'hand' + b: hacia(0, -1, .4),
             'arm2' + b: hacia(-.15 * x, -1, -.45), 'forearm2' + b: hacia(.25 * x, -.95, -.35), 'arm2' + a: hacia(.90 * x, .15, .20), 'forearm2' + a: hacia(.45 * x, -.8, .5)}
        p.update(pieL=(0, -.22, 0, 0), pieR=(0, .02, 0, 26))
        return p
    arma = {**rasga(1, -.10), 'pelvis': (-6, 0, 0), 'arm.L': hacia(.6, -.3, .85), 'forearm.L': hacia(.2, -.6, .85), 'pieL': (0, 0, 0, 0), 'pieR': (0, 0, 0, 0)}
    return dict(claves=[(0, {}, ''), (4, arma, 'freno'), (7, rasga(1, .30), 'golpe'), (10, rasga(-1, .34), 'golpe'), (13, rasga(1, .36), 'golpe'), (16, rasga(-1, .34), 'golpe'), (28, {}, 'suave')], retraso={'hand.L': .5, 'hand.R': .5})


def mariquita():
    """Esconde la cabeza, se gira y embiste de espaldas: pega con la cúpula, que es lo más duro que tiene."""
    arma = lados(mov=(.03, .12, -.16), pelvis=(8, 0, -22), spine=(8, 0, -10), chest=(8, 0, -12), neck=(10, 0, 4), head=(20, 0, 8), arm_L=hacia(.70, -.45, -.65), forearm_L=hacia(-.15, -.85, -.35), pieL=(.08, 0, 0, 0), ant1_L=(30, 0, 0))
    choca = lados(mov=(.04, -.46, -.20), pelvis=(6, -8, 58), spine=(6, -8, 26), chest=(8, -8, 30), neck=(18, 0, 6), head=(26, 0, 10), arm__L=hacia(.33, .48, -.75), forearm__L=hacia(.84, -.17, .1), arm__R=hacia(.58, -.07, -.75), forearm__R=hacia(.43, .74, .1), ant1_L=(40, 0, 0))
    choca.update(pieL=(-.04, .02, 0, 24), pieR=(.10, -.44, 0, 0))
    bota = {**choca, 'mov': (.04, -.36, -.14), 'chest': (4, -4, 22), 'spine': (4, -4, 20)}
    return dict(claves=[(0, {}, ''), (5, arma, 'freno'), (9, choca, 'golpe'), (12, bota, 'freno'), (15, bota, 'suave'), (30, {}, 'suave')], retraso={'elytron.L': .6, 'elytron.R': .6})


def mariquita_2():
    """Abre las pinzas de par en par, se lanza con la cabeza por delante y las cierra de golpe."""
    abre = lados(mov=(0, .14, -.12), pelvis=(-8, 0, 0), spine=(-8, 0, 0), chest=(-10, 0, 0), neck=(-8, 0, 0), head=(-10, 0, 0), arm_L=hacia(.85, .35, -.55), forearm_L=hacia(.45, -.65, -.70), mandible_L=(0, 0, 34), elytron_L=(8, 0, -8), ant1_L=(-24, 0, 0))
    muerde = lados(mov=(0, -.42, -.24), pelvis=(26, 0, 0), spine=(12, 0, 0), chest=(12, 0, 0), neck=(-4, 0, 0), head=(-22, 0, 0), arm_L=hacia(.80, .55, -.40), forearm_L=hacia(.55, .10, -.85), mandible_L=(0, 0, 30), elytron_L=(16, 0, -14), ant1_L=(34, 0, 0))
    muerde.update(pieL=(.04, -.36, 0, 0), pieR=(-.04, .06, 0, 28))
    cierra = {**muerde, **lados(mov=(0, -.46, -.22), head=(-14, 0, 0), mandible_L=(0, 0, -20))}
    cierra.update(pieL=muerde['pieL'], pieR=muerde['pieR'])
    tira = {**cierra, 'mov': (0, -.34, -.18), 'neck': (-10, 0, 10), 'head': (-20, 0, 16)}
    return dict(claves=[(0, {}, ''), (5, abre, 'freno'), (8, muerde, 'golpe'), (10, cierra, 'golpe'), (14, tira, 'freno'), (17, tira, 'suave'), (31, {}, 'suave')], retraso={'elytron.L': 1, 'elytron.R': 1, 'head': .3})


def mariquita_3():
    """Dos zarpazos cruzados, con toda la cúpula girando detrás de cada brazo."""
    def zarpa(s, avance):
        a, b = ('L', 'R') if s > 0 else ('R', 'L')
        p = lados(mov=(.05 * s, -avance, -.14), pelvis=(12, 0, -20 * s), spine=(8, 0, -14 * s), chest=(8, 0, -18 * s), head=(-14, 0, 34 * s))
        p.update({f'arm.{a}': hacia(.15 * s, -1, .05), f'forearm.{a}': hacia(-.65 * s, -.90, -.05), f'hand.{a}': hacia(-.8 * s, -.6, -.2), f'dedos.{a}': (18, 0, 0),
                  f'arm.{b}': hacia(-.90 * s, .45, -.25), f'forearm.{b}': hacia(-.60 * s, -.65, .35), f'hand.{b}': hacia(-.3 * s, -.9, .3)})
        p[f'pie{a}'], p[f'pie{b}'] = (.04 * s, -.26, 0, 0), (-.04 * s, .02, 0, 24)
        return p
    arma = {**zarpa(-1, -.06), 'pieL': (0, 0, 0, 0), 'pieR': (0, 0, 0, 0), 'pelvis': (2, 0, 14), 'arm.L': hacia(.80, .25, .35), 'forearm.L': hacia(.55, -.55, .65), 'arm.R': hacia(-.6, -.6, -.4), 'forearm.R': hacia(.1, -.9, 0)}
    uno, dos = zarpa(1, .24), zarpa(-1, .34)
    dos['pieL'], dos['pieR'] = uno['pieL'], uno['pieR']
    return dict(claves=[(0, {}, ''), (4, arma, 'freno'), (8, uno, 'golpe'), (10, uno, 'suave'), (15, dos, 'golpe'), (18, dos, 'suave'), (31, {}, 'suave')], retraso={'hand.L': .4, 'hand.R': .4, 'elytron.L': .8, 'elytron.R': .8})


ATAQUES = {
    'hormiga_obrera': [hormiga_obrera, hormiga_obrera_2, hormiga_obrera_3],
    'escorpion': [escorpion, escorpion_2, escorpion_3],
    'mantis': [mantis, mantis_2, mantis_3],
    'ciempies': [ciempies, ciempies_2, ciempies_3],
    'milpies': [milpies, milpies_2, milpies_3],
    'escarabajo_rinoceronte': [escarabajo_rinoceronte, escarabajo_rinoceronte_2, escarabajo_rinoceronte_3],
    'arana_tejedora': [arana_tejedora, arana_tejedora_2, arana_tejedora_3],
    'avispa': [avispa, avispa_2, avispa_3],
    'libelula': [libelula, libelula_2, libelula_3],
    'saltamontes': [saltamontes, saltamontes_2, saltamontes_3],
    'mariquita': [mariquita, mariquita_2, mariquita_3],
}


def escribe(tipo):
    ruta = ruta_de(tipo)
    glb = Glb(ruta)
    cuerpo = Cuerpo(glb)
    for n, ataque in enumerate(ATAQUES[tipo]):
        escribe_una(glb, cuerpo, 'atacar' + (str(n + 1) if n else ''), ataque)
    glb.guarda(ruta)


def escribe_una(glb, cuerpo, nombre, hace):
    datos = hace()
    sobran = {k for _, p, _ in datos['claves'] for k in p} - set(glb.num) - {'mov', 'pieL', 'pieR', 'aire', 'suelta'}
    assert not sobran, f'{hace.__name__}: huesos que no existen: {sorted(sobran)}'
    cuerpo.falta, cuerpo.desvio = 0., {}
    giros, cadera, puestas = cuerpo.anima(**datos)
    suelo = cuerpo.suelo(puestas)
    glb.pon_animacion(nombre, giros, cadera)
    forzadas = {h: round(v) for h, v in cuerpo.desvio.items() if v > 20}
    print(f'{hace.__name__}: {len(cadera) - 1} fotogramas; bajo el suelo {min(suelo)}; al pie le falta {max(0, cuerpo.falta):.2f}; no llegan (grados) {forzadas}')


if __name__ == '__main__':
    for tipo in ATAQUES:
        if len(sys.argv) < 2 or tipo in sys.argv[1:]:
            escribe(tipo)
