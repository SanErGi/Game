"""El ataque de cada criatura, según su cuerpo. Los escribe en ../<tipo>.glb y solo cambia esa animación.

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
    muelle = lados(mov=(0, .20, -.24), pelvis=(16, 0, 0), spine=(8, 0, 0), chest=(4, 0, -8), head=(-26, 0, 8), gaster=(-48, 0, 0), arm__R=hacia(-.25, .85, -.42), forearm__R=hacia(.02, -1, .05),
                   hand__R=hacia(.1, -1, 0), arm__L=hacia(.5, -.8, -.5), forearm__L=hacia(-.1, -1, .1), ant1_L=(-30, 0, 0), mandible_L=(0, 0, 22), pieR=(0, .10, 0, 18))
    dardo = lados(mov=(0, -.54, -.34), pelvis=(46, 0, 3), spine=(12, 0, 3), chest=(6, 0, 12), head=(-58, 0, -16), gaster=(26, 0, 0), arm__R=hacia(-.12, -1, .10), forearm__R=hacia(.02, -1, .04),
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


TODAS = [hormiga_obrera, escorpion, mantis, ciempies, milpies, escarabajo_rinoceronte, arana_tejedora, avispa, libelula, saltamontes]


def escribe(ataque):
    ruta = os.path.join(MODELOS, ataque.__name__ + '.glb')
    glb = Glb(ruta)
    cuerpo = Cuerpo(glb)
    datos = ataque()
    sobran = {k.replace('__', '.') for _, p, _ in datos['claves'] for k in p} - set(glb.num) - {'mov', 'pieL', 'pieR', 'aire'}
    assert not sobran, f'{ataque.__name__}: huesos que no existen: {sorted(sobran)}'
    giros, cadera, puestas = cuerpo.anima(**datos)
    suelo = cuerpo.suelo(puestas)
    glb.pon_ataque(giros, cadera)
    glb.guarda(ruta)
    print(f'{ataque.__name__}: {len(cadera) - 1} fotogramas; bajo el suelo {min(suelo)}; al pie le falta {max(0, cuerpo.falta):.2f}')


if __name__ == '__main__':
    for ataque in TODAS:
        if len(sys.argv) < 2 or ataque.__name__ in sys.argv[1:]:
            escribe(ataque)
