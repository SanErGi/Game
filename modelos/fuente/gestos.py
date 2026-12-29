"""Lo que hace cada criatura mientras espera ("gesto") y cuando gana ("victoria"). Las escribe en ../<tipo>.glb.

Uso: python3 gestos.py [tipo ...]     (sin nombres, todas)

Se escriben igual que los ataques (ver ataques.py y esqueleto.py). Empiezan y acaban en la guardia, sin moverse del
sitio: el juego las intercala con "esperar". Un modelo que no las traiga simplemente no las hace.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ataques import ruta_de, aleteo, anillos, con, escribe_una, lados
from esqueleto import Cuerpo, Glb, hacia


def ciclo(entra, a, b, veces, paso, fin, sale='suave', desde=None):
    """De la guardia a `desde`, va y viene entre dos posturas y vuelve a la guardia."""
    claves = [(0, {}, ''), (entra, desde or a, 'suave')]
    f = entra
    for n in range(veces):
        claves += [(f + paso, b, 'suave'), (f + 2 * paso, a, 'suave')]
        f += 2 * paso
    return claves + [(fin, {}, sale)]


def cola(lado, *subida):
    """Como la de ataques.py, pero la punta se va hacia un lado."""
    n = len(subida) - 1
    return {'aguijon' if i == 10 else f'tail{i + 1:02d}': hacia(lado * (i / n) ** 1.5, math.cos(math.radians(a)), math.sin(math.radians(a))) for i, a in enumerate(subida)}


# ---------------------------------------------------------------- Mientras espera

def hormiga_obrera():
    """Se peina las antenas: baja una con la mano libre, la repasa y la suelta."""
    coge = lados(mov=(.04, 0, -.04), chest=(4, 0, 6), neck=(6, 0, 8), head=(12, 0, 14), arm__L=hacia(.45, -.75, .55), forearm__L=hacia(-.45, -.30, 1), hand__L=hacia(-.5, .1, .9), ant1__L=(24, 0, -10), ant2__L=(18, 0, 0), gaster=(8, 0, 0))
    tira = con(coge, head=(22, 0, 18), arm__L=hacia(.45, -.95, .15), forearm__L=hacia(-.35, -.75, .65), hand__L=hacia(-.4, -.6, .6), ant1__L=(58, 0, -14), ant2__L=(44, 0, 0))
    return dict(claves=ciclo(12, coge, tira, 3, 9, 80), retraso={'gaster': 2, 'ant2.L': 1})


def escorpion():
    """Balancea la cola despacio de un lado a otro y prueba las pinzas."""
    curva = (-25, 0, 28, 58, 86, 106, 122, 134, 146, 160, 215)
    a = {**lados(mov=(.05, 0, -.04), chest=(0, 0, 6), head=(-4, 0, -8), pinza_movil_L=(0, 0, 26), arm_L=hacia(.85, -.50, -.10), forearm_L=hacia(.35, -1, .15)), **cola(1.0, *curva)}
    b = {**lados(mov=(-.05, 0, -.04), chest=(0, 0, -6), head=(-4, 0, 8), pinza_movil_L=(0, 0, -10), arm_L=hacia(.85, -.50, -.10), forearm_L=hacia(.35, -1, .15)), **cola(-1.0, *curva)}
    return dict(claves=ciclo(16, a, b, 2, 16, 98), retraso={**{f'tail{i:02d}': .8 * i for i in range(1, 11)}, 'aguijon': 9.})


def mantis():
    """Se limpia una cuchilla: se la lleva a la boca y la repasa de la punta al codo."""
    sube = lados(mov=(-.03, .02, -.03), chest=(4, 0, -6), neck=(10, 0, -4), head=(8, 0, -16), arm__R=hacia(-.55, -.80, -.45), forearm__R=hacia(.20, -.30, 1), blade__R=hacia(1, -.10, .10))
    repasa = con(sube, neck=(16, 0, -4), head=(20, 0, -10), arm__R=hacia(-.95, -.55, -.35), forearm__R=hacia(.05, -.45, 1), blade__R=hacia(1, -.15, .30))
    return dict(claves=ciclo(14, sube, repasa, 3, 9, 86), retraso={'gaster2': 1, 'gaster3': 2})


def ciempies():
    """Una ola le recorre las patas de arriba abajo mientras estira el cuello."""
    def ola(x):
        p = {**lados(mov=(.04 * x, .02, -.02), chest=(-6, 0, 6 * x), spine=(-3, 0, 4 * x), neck1=(-6, 0, 6 * x), neck2=(4, 0, 8 * x), head=(6, 0, 10 * x), forcipula_L=(0, 0, 14 + 10 * x))}
        for i in range(1, 4):
            for l in 'LR':
                p[f'pata{i}a.{l}'] = (0, 0, 22 * x * (1 if l == 'L' else -1))
        for i in range(3, 12):
            for l in 'LR':
                p[f'pc{i:02d}.{l}'] = (0, 0, 26 * x * (1 if l == 'L' else -1))
        for i in range(2, 11):
            p[f'tail{i:02d}'] = (0, 0, 5 * x)
        return p
    return dict(claves=ciclo(12, ola(1), ola(-1), 3, 10, 88),
                retraso={**{f'pata{i}a.{l}': 1.2 * i for i in (1, 2, 3) for l in 'LR'}, **{f'pc{i:02d}.{l}': 1.1 * i for i in range(3, 12) for l in 'LR'}, **{f'tail{i:02d}': .9 * i for i in range(1, 11)}, 'neck2': 1, 'head': 2})


def milpies():
    """Se sacude las placas y se rasca la barriga con las dos filas de patas."""
    patas = lambda g: {f'pata{i:02d}_L': (0, g * (1 if i % 2 else -1), 0) for i in range(6)}
    a = lados(mov=(.04, .03, -.05), spine=(6, 0, 4), chest=(10, 0, 5), head=(18, 0, 8), arm_L=hacia(.75, -.55, -.60), forearm_L=hacia(-.55, -.75, -.25), hand_L=hacia(-.7, -.4, -.4), ant_L=(16, 0, 0), **patas(26))
    b = lados(mov=(-.04, .03, -.05), spine=(6, 0, -4), chest=(10, 0, -5), head=(18, 0, -8), arm_L=hacia(.75, -.65, -.45), forearm_L=hacia(-.60, -.70, .10), hand_L=hacia(-.7, -.5, 0), ant_L=(-8, 0, 0), **patas(-26))
    return dict(claves=ciclo(12, a, b, 4, 7, 84), retraso={**{f'pata{i:02d}.{l}': .8 * i for i in range(6) for l in 'LR'}, 'capucha': 1, 'head': 2, 'cola2': 1, 'cola3': 2, 'cola4': 3})


def escarabajo_rinoceronte():
    """Escarba con un pie, como un toro, y se choca los puños."""
    abre = lados(mov=(-.10, .02, -.08), pelvis=(6, 0, 0), chest=(6, 0, 0), head=(10, 0, 0), arm_L=hacia(.85, -.55, -.25), forearm_L=hacia(.10, -1, .35), hand_L=hacia(-.2, -1, .3))
    choca = con(abre, chest=(10, 0, 0), arm_L=hacia(.60, -.80, -.25), forearm_L=hacia(-.75, -.75, .20), hand_L=hacia(-.9, -.3, .1))
    atras, delante = con(choca, mov=(-.16, .02, -.10), head=(20, 0, 0)), con(choca, mov=(-.16, -.02, -.10), head=(14, 0, 0))
    atras.update(pieL=(0, .22, .02, 18), pieR=(0, 0, 0, 0))
    delante.update(pieL=(0, -.10, .10, 0), pieR=(0, 0, 0, 0))
    return dict(claves=[(0, {}, ''), (10, abre, 'suave'), (14, choca, 'golpe'), (20, abre, 'suave'), (24, choca, 'golpe'), (34, delante, 'suave'), (42, atras, 'suave'), (50, delante, 'suave'), (58, atras, 'suave'), (68, choca, 'suave'), (84, {}, 'suave')],
                retraso={'elytron.L': 1, 'elytron.R': 1, 'head': .5})


def arana_tejedora():
    """Devana un hilo invisible: los pares de brazos giran uno detrás de otro."""
    def gira(t):
        c, s = math.cos(t), math.sin(t)
        p = lados(mov=(0, .03, -.04), spine=(4, 0, 0), chest=(6, 0, 0), head=(14, 0, 6 * s), quelicero_L=(8 * s, 0, 0), palpo_L=(-14 * c, 0, 0), abdomen=(6 * s, 0, 0))
        for k, n in enumerate(('', '2')):
            for l, x in (('L', 1), ('R', -1)):
                a = t + (math.pi if l == 'R' else 0) + k * 1.2
                p[f'arm{n}.{l}'] = hacia(.60 * x, -.75, -.25 + .30 * math.sin(a) - .15 * k)
                p[f'forearm{n}.{l}'] = hacia(-.45 * x, -.70 + .30 * math.cos(a), .25 + .45 * math.sin(a))
                p[f'hand{n}.{l}'] = hacia(-.6 * x, -.5, .2 + .5 * math.sin(a - .6))
        return p
    paso = 5
    return dict(claves=[(0, {}, '')] + [(12 + paso * k, gira(k * math.pi / 2), 'suave') for k in range(13)] + [(90, {}, 'suave')], retraso={'abdomen': 2})


def avispa():
    """Se frota las manos y sacude las alas de golpe."""
    a = lados(chest=(8, 0, 0), head=(12, 0, 5), arm_L=hacia(.55, -.80, -.20), forearm_L=hacia(-.45, -.80, .30), hand_L=hacia(-.4, -.8, .4), **{})
    b = con(a, head=(12, 0, -5), forearm__L=hacia(-.45, -.95, .10), forearm__R=hacia(.45, -.65, .50), hand__L=hacia(-.4, -.9, .1), hand__R=hacia(.4, -.6, .7))
    c = con(a, head=(12, 0, 5), forearm__L=hacia(-.45, -.65, .50), forearm__R=hacia(.45, -.95, .10), hand__L=hacia(-.4, -.6, .7), hand__R=hacia(.4, -.9, .1))
    estira = {**lados(mov=(0, 0, .05), chest=(-8, 0, 0), head=(-8, 0, 0), arm_L=hacia(.9, .1, -.45), forearm_L=hacia(.5, -.5, -.7)), **anillos(35, 55, 72, 85)}
    return dict(claves=[(0, {}, ''), (10, b, 'suave'), (15, c, 'suave'), (20, b, 'suave'), (25, c, 'suave'), (30, b, 'suave'), (35, c, 'suave'), (48, estira, 'suave'), (62, estira, 'suave'), (80, {}, 'suave')],
                retraso={'ab2': 1, 'ab3': 2, 'ab4': 3}, extra=lambda f: aleteo(f, 44, 68, 42, ['wingF', 'wingH'], desfase=.08))


def libelula():
    """Se queda clavada, ladea la cabeza a un lado y a otro y curva el abdomen."""
    curva = lambda k: {f'abdomen{i}': hacia(.10 * k * i, 1, -.05 + .09 * i) for i in range(1, 6)}
    a = {**lados(mov=(.04, 0, .02), chest=(0, 0, 8), neck=(0, 10, 8), head=(6, 22, 22), arm_L=hacia(.65, -.70, -.40), forearm_L=hacia(-.35, -.80, .40)), **curva(1)}
    b = {**lados(mov=(-.04, 0, .02), chest=(0, 0, -8), neck=(0, -10, -8), head=(6, -22, -22), arm_L=hacia(.65, -.70, -.40), forearm_L=hacia(-.35, -.80, .40)), **curva(-1)}
    return dict(claves=[(0, {}, ''), (8, a, 'golpe'), (26, a, 'suave'), (34, b, 'golpe'), (52, b, 'suave'), (60, a, 'golpe'), (68, a, 'suave'), (84, {}, 'suave')], retraso={f'abdomen{i}': 1.2 * i for i in range(1, 6)})


def saltamontes():
    """Canta: se frota las alas con las patas de atrás del todo quieto, con el cuerpo vibrando."""
    abre = lambda s: dict(wingF_L=hacia(.75, .85, s), wingH_L=hacia(.7, .95, s - .15))
    a = lados(mov=(0, .02, -.12), pelvis=(4, 0, 0), spine=(-4, 0, 0), chest=(-8, 0, 0), head=(-6, 0, 0), arm_L=hacia(.70, -.55, -.55), forearm_L=hacia(-.2, -.85, .35), arm2_L=hacia(.80, .30, -.55), forearm2_L=hacia(.25, .85, .10), **abre(.30))
    b = con(a, mov=(0, .02, -.09), arm2_L=hacia(.80, .30, -.35), forearm2_L=hacia(.25, .80, .45), **abre(.46))
    return dict(claves=[(0, {}, ''), (12, a, 'suave')] + [(12 + 4 * k, b if k % 2 else a, 'suave') for k in range(1, 15)] + [(84, {}, 'suave')], retraso={'abdomen1': 1, 'abdomen2': 2})


def mariquita():
    """Entreabre la cúpula, la sacude para recolocarla y la cierra; luego chasquea las pinzas."""
    alza = lados(mov=(0, .02, -.02), pelvis=(5, 0, 0), chest=(8, 0, 0), head=(-6, 0, 0), elytron_L=(16, 0, -18), arm_L=hacia(.85, .10, -.60), forearm_L=hacia(.40, -.60, -.75))
    def sacude(x):
        return {**alza, 'mov': (.03 * x, .02, -.06), 'pelvis': (5, 0, 5 * x), 'chest': (8, 5 * x, 8 * x), 'head': (-6, 0, -12 * x)}
    abre, cierra = (lados(mov=(0, -.02, -.04), chest=(6, 0, 0), head=(4, 0, 12), mandible_L=(0, 0, g)) for g in (30, -20))
    return dict(claves=[(0, {}, ''), (12, alza, 'suave'), (17, sacude(1), 'suave'), (22, sacude(-1), 'suave'), (27, sacude(1), 'suave'), (32, sacude(-1), 'suave'), (42, lados(chest=(4, 0, 0)), 'golpe'),
                        (52, abre, 'suave'), (55, cierra, 'golpe'), (61, abre, 'suave'), (64, cierra, 'golpe'), (80, {}, 'suave')])


# ---------------------------------------------------------------- Al ganar

def gana_hormiga_obrera():
    """Levanta la lanza a tirones, con la boca abierta."""
    alza = lados(mov=(0, .02, .03), chest=(-10, 0, -6), neck=(-6, 0, 0), head=(-16, 0, 0), arm__R=hacia(-.45, -.10, 1), forearm__R=hacia(-.10, -.25, 1), arm__L=hacia(.80, -.25, .55), forearm__L=hacia(.20, -.30, 1), mandible_L=(0, 0, 24), ant1_L=(-24, 0, 0), gaster=(14, 0, 0))
    baja = con(alza, mov=(0, .02, -.14), chest=(-2, 0, -4), head=(-6, 0, 0), arm__R=hacia(-.70, -.45, .45), forearm__R=hacia(.05, -.35, 1), arm__L=hacia(.80, -.45, .10), forearm__L=hacia(-.1, -.5, .9), mandible_L=(0, 0, 0))
    return dict(claves=[(0, {}, ''), (8, baja, 'suave'), (13, alza, 'golpe'), (21, baja, 'suave'), (26, alza, 'golpe'), (34, baja, 'suave'), (39, alza, 'golpe'), (50, alza, 'suave'), (68, {}, 'suave')], retraso={'gaster': 1, 'ant1.L': 1, 'ant1.R': 1, 'ant2.L': 2, 'ant2.R': 2})


def gana_escorpion():
    """Levanta las dos pinzas y las chasquea tres veces, con la cola tiesa en alto."""
    alza = {**lados(mov=(0, .04, .02), pelvis=(-4, 0, 0), chest=(-10, 0, 0), head=(-12, 0, 0), arm_L=hacia(.85, -.25, .60), forearm_L=hacia(.25, -.35, 1), hand_L=hacia(.0, -.3, 1), pinza_movil_L=(0, 0, 30)), **cola(0, 0, 25, 50, 72, 86, 92, 96, 100, 108, 120, 165)}
    cierra = {**alza, **lados(mov=(0, .02, -.05), pinza_movil_L=(0, 0, -16), hand_L=hacia(-.1, -.4, 1)), **cola(0, 4, 30, 56, 80, 95, 102, 108, 114, 124, 138, 190)}
    claves = [(0, {}, ''), (12, alza, 'freno')]
    for k in range(3):
        claves += [(17 + 11 * k, cierra, 'golpe'), (23 + 11 * k, alza, 'suave')]
    return dict(claves=claves + [(54, alza, 'suave'), (74, {}, 'suave')], retraso={**{f'tail{i:02d}': .3 * i for i in range(1, 11)}, 'aguijon': 3.})


def gana_mantis():
    """Abre las alas de par en par y cruza las cuchillas por encima de la cabeza."""
    alas = lambda a: dict(wing_a_L=(0, a, 0), wing_b_L=(0, a * .7, 0)) if a < 0 else dict(wing_a_L=hacia(1, .20, .75), wing_b_L=hacia(1, .25, .10))
    junta = lados(mov=(0, .06, -.14), pelvis=(8, 0, 0), chest=(12, 0, 0), head=(14, 0, 0), arm_L=hacia(.35, -.80, -.45), forearm_L=hacia(-.35, -.60, .70), blade_L=hacia(-.3, -.5, .8), **alas(-14))
    abre = lados(mov=(0, .02, .03), pelvis=(-4, 0, 0), spine=(-6, 0, 0), chest=(-12, 0, 0), head=(-10, 0, 0), arm_L=hacia(.70, -.15, .75), forearm_L=hacia(.15, -.25, 1), blade_L=hacia(-.35, -.15, 1), gaster=(-10, 0, 0), **alas(1))
    cruza = con(abre, arm_L=hacia(.45, -.35, .85), forearm_L=hacia(-.40, -.25, 1), blade_L=hacia(-.55, -.15, .9))
    return dict(claves=[(0, {}, ''), (10, junta, 'suave'), (17, abre, 'golpe'), (28, cruza, 'suave'), (34, abre, 'golpe'), (44, cruza, 'suave'), (50, abre, 'golpe'), (58, abre, 'suave'), (76, {}, 'suave')], retraso={'gaster2': 1, 'gaster3': 2, 'wing_b.L': 1, 'wing_b.R': 1})


def gana_ciempies():
    """Se yergue con los brazos abiertos y todas las patas estiradas, temblando de arriba abajo."""
    def alza(x):
        p = lados(mov=(.04 * x, .02, .03), pelvis=(-4, 0, 3 * x), spine=(-8, 0, 5 * x), chest=(-10, 0, 6 * x), neck1=(-6, 0, 4 * x), neck2=(-4, 0, 6 * x), head=(-8, 0, 8 * x), arm_L=hacia(.80, -.20, .65), forearm_L=hacia(.35, -.30, 1), hand_L=hacia(.2, -.5, .9), forcipula_L=(0, 0, 26))
        for i in range(1, 4):
            p[f'pata{i}a.L'], p[f'pata{i}a.R'] = (0, 0, 24 * x), (0, 0, 24 * x)
        for i in range(3, 12):
            p[f'pc{i:02d}.L'], p[f'pc{i:02d}.R'] = (0, 0, 20 * x), (0, 0, 20 * x)
        for i in range(2, 11):
            p[f'tail{i:02d}'] = (0, 0, 7 * x)
        return p
    return dict(claves=ciclo(12, alza(1), alza(-1), 3, 7, 74), retraso={**{f'pata{i}a.{l}': i for i in (1, 2, 3) for l in 'LR'}, **{f'pc{i:02d}.{l}': .7 * i for i in range(3, 12) for l in 'LR'}, **{f'tail{i:02d}': .8 * i for i in range(1, 11)}, 'head': 1})


def gana_milpies():
    """Se golpea el pecho con los dos puños y saca barriga."""
    patas = lambda g: {f'pata{i:02d}_L': (0, g, 0) for i in range(6)}
    abre = lados(mov=(0, .04, .01), pelvis=(-6, 0, 0), spine=(-10, 0, 0), chest=(-12, 0, 0), head=(4, 0, 0), arm_L=hacia(.95, -.35, .05), forearm_L=hacia(.15, -.90, .55), hand_L=hacia(0, -.8, .5), ant_L=(-20, 0, 0), **patas(-24))
    a = con(abre, arm__L=hacia(.75, -.65, -.10), forearm__L=hacia(-.75, -.45, .45), hand__L=hacia(-.9, .1, .2), spine=(-6, 0, -5), **patas(12))
    b = con(abre, arm__R=hacia(-.75, -.65, -.10), forearm__R=hacia(.75, -.45, .45), hand__R=hacia(.9, .1, .2), spine=(-6, 0, 5), **patas(12))
    grita = con(abre, mov=(0, .05, .03), arm_L=hacia(.80, -.10, .70), forearm_L=hacia(.30, -.25, 1), head=(-10, 0, 0))
    return dict(claves=[(0, {}, ''), (9, abre, 'suave'), (14, a, 'golpe'), (20, b, 'golpe'), (26, a, 'golpe'), (32, b, 'golpe'), (42, grita, 'freno'), (56, grita, 'suave'), (76, {}, 'suave')], retraso={**{f'pata{i:02d}.{l}': .6 * i for i in range(6) for l in 'LR'}, 'capucha': 1, 'cola2': 1, 'cola3': 2})


def gana_escarabajo_rinoceronte():
    """Pisa fuerte dos veces, abre los élitros y levanta el cuerno y los puños."""
    def pisa(l, sube):
        x = 1 if l == 'L' else -1
        p = lados(mov=(-.12 * x, .02, -.05 if sube else -.16), pelvis=(0, 0, -5 * x), chest=(6, 0, 4 * x), head=(4, 0, 0), arm_L=hacia(.85, -.35, -.35), forearm_L=hacia(.15, -.85, .45), elytron_L=(0, -6, 0))
        p['pieL'], p['pieR'] = ((.04, -.04, .24, 0), (0, 0, 0, 0)) if l == 'L' else ((0, 0, 0, 0), (-.04, -.04, .24, 0))
        if not sube:
            p['pieL'], p['pieR'] = (.04, 0, 0, 0), (-.04, 0, 0, 0)
        return p
    ruge = lados(mov=(0, .02, .02), pelvis=(-4, 0, 0), spine=(-10, 0, 0), chest=(-14, 0, 0), neck=(-14, 0, 0), head=(-26, 0, 0), arm_L=hacia(.85, -.15, .55), forearm_L=hacia(.25, -.30, 1), hand_L=hacia(0, -.3, 1), elytron_L=(0, -26, 0), wing_L=(0, -30, 0), pieL=(.04, 0, 0, 0))
    return dict(claves=[(0, {}, ''), (8, pisa('L', True), 'suave'), (12, pisa('L', False), 'golpe'), (21, pisa('R', True), 'suave'), (25, pisa('R', False), 'golpe'), (36, ruge, 'freno'), (58, ruge, 'suave'), (80, {}, 'suave')],
                retraso={'elytron.L': 1, 'elytron.R': 1, 'wing.L': 1.5, 'wing.R': 1.5, 'head': 1}, extra=lambda f: aleteo(f, 30, 62, 10, ['wing']))


def gana_arana_tejedora():
    """Levanta los tres pares de brazos uno tras otro y los agita."""
    def abanico(d):
        p = lados(mov=(0, .02, .02 * d), chest=(-8, 0, 0), head=(-10, 0, 0), quelicero_L=(-14, 0, 12), abdomen=(10, 0, 0))
        for n, x, y, z in (('', .40, -.20, 1.), ('2', .80, -.20, .60), ('3', 1., -.15, .15)):
            for l, s in (('L', 1), ('R', -1)):
                p[f'arm{n}.{l}'] = hacia(x * s, y, z - .12 * (1 - d))
                p[f'forearm{n}.{l}'] = hacia((x * .55 + .22 * d) * s, y - .1, z + .45)
                p[f'hand{n}.{l}'] = hacia((x * .4 + .5 * d) * s, y - .2, z + .3)
        return p
    par = {f'{h}{n}.{l}': r for n, r in (('3', 0), ('2', 2.), ('', 4.)) for h in ('arm', 'forearm', 'hand', 'dedos') for l in 'LR'}
    return dict(claves=ciclo(12, abanico(1), abanico(-1), 4, 6, 76), retraso={**par, 'abdomen': 1})


def gana_avispa():
    """Da un salto zumbando, se queda en el aire con los brazos en alto y baja."""
    encoge = lados(mov=(0, .02, -.20), pelvis=(10, 0, 0), chest=(8, 0, 0), head=(-10, 0, 0), arm_L=hacia(.7, .1, -.7), forearm_L=hacia(.2, -.6, -.7))
    sube = {**lados(mov=(0, 0, .42), pelvis=(-6, 0, 0), chest=(-8, 0, 0), head=(-6, 0, 0), arm_L=hacia(.65, -.15, .85), forearm_L=hacia(.15, -.20, 1), hand_L=hacia(0, -.1, 1), thigh_L=hacia(.30, -.45, -.85), shin_L=hacia(.08, .55, -.85), tarsus_L=hacia(.05, 0, -1), foot_L=hacia(.05, -.6, -.8)), 'aire': 1, **anillos(35, 55, 75, 90)}
    flota = {**sube, 'mov': (0, 0, .34), 'chest': (-4, 0, 6)}
    flota2 = {**sube, 'mov': (0, 0, .40), 'chest': (-4, 0, -6)}
    return dict(claves=[(0, {}, ''), (8, encoge, 'suave'), (16, sube, 'freno'), (25, flota, 'suave'), (34, flota2, 'suave'), (43, flota, 'suave'), (56, encoge, 'suave'), (72, {}, 'suave')],
                retraso={'ab2': 1, 'ab3': 2, 'ab4': 3}, extra=lambda f: aleteo(f, 6, 60, 38, ['wingF', 'wingH'], desfase=.08))


def gana_libelula():
    """Sube en vertical, da una vuelta sobre sí misma y se posa."""
    encoge = lados(mov=(0, .02, -.20), pelvis=(10, 0, 0), chest=(6, 0, 0), head=(-10, 0, 0), arm_L=hacia(.7, .1, -.7), forearm_L=hacia(.2, -.6, -.7))
    def aire(giro, z):
        return {**lados(mov=(0, 0, z), pelvis=(0, 0, giro), chest=(-6, 0, 0), head=(-6, 0, 0), arm_L=(0, -50, 0)), 'aire': 1}
    claves = [(0, {}, ''), (8, encoge, 'suave'), (16, aire(0, .36), 'freno')]
    return dict(claves=claves + [(24, aire(40, .42), 'suave'), (36, aire(-40, .40), 'suave'), (48, aire(30, .36), 'suave'), (58, encoge, 'suave'), (74, {}, 'suave')],
                retraso={f'abdomen{i}': .8 * i for i in range(1, 6)}, extra=lambda f: aleteo(f, 6, 62, 34, ['wingF', 'wingH']))


def gana_saltamontes():
    """Dos saltos en el sitio con las alas abiertas y los cuatro brazos arriba."""
    abre = lambda s, a: dict(wingF_L=hacia(1, .35, s), wingH_L=hacia(1, .55, s - a))
    encoge = lados(mov=(0, .04, -.30), pelvis=(12, 0, 0), spine=(4, 0, 0), chest=(4, 0, 0), head=(-14, 0, 0), arm_L=hacia(.75, .30, -.55), forearm_L=hacia(.35, -.60, -.60), arm2_L=hacia(.80, .30, -.55), forearm2_L=hacia(.35, -.5, -.7), **abre(.05, .2))
    salta = {**lados(mov=(0, 0, .46), pelvis=(-6, 0, 0), chest=(-8, 0, 0), head=(-8, 0, 0), arm_L=hacia(.55, -.15, .90), forearm_L=hacia(.15, -.20, 1), arm2_L=hacia(.95, -.15, .40), forearm2_L=hacia(.45, -.25, .95),
                     thigh_L=hacia(.30, -.35, -.90), shin_L=hacia(.08, .30, -.95), tarsus_L=hacia(.05, -.15, -1), foot_L=hacia(.05, -.6, -.8), **abre(.60, .4)), 'aire': 1}
    return dict(claves=[(0, {}, ''), (8, encoge, 'suave'), (15, salta, 'freno'), (23, encoge, 'golpe'), (28, encoge, 'suave'), (35, salta, 'freno'), (43, encoge, 'golpe'), (50, encoge, 'suave'), (68, {}, 'suave')], retraso={'wingH.L': 1, 'wingH.R': 1, 'abdomen1': 1, 'abdomen2': 2})


def gana_mariquita():
    """Se golpea el pecho dos veces y ruge con los brazos en alto y la cúpula abierta de par en par."""
    def pecho(s):
        a, b = ('L', 'R') if s > 0 else ('R', 'L')
        return {**lados(mov=(0, .04, -.10), pelvis=(-4, 0, 6 * s), chest=(-8, 0, 8 * s), head=(-6, 0, -8 * s)), f'arm.{a}': hacia(.75 * s, -.70, -.25), f'forearm.{a}': hacia(-.80 * s, -.50, .30), f'hand.{a}': hacia(-.8 * s, .1, .3),
                f'arm.{b}': hacia(-.95 * s, -.35, .05), f'forearm.{b}': hacia(-.20 * s, -.80, .70)}
    ruge = lambda x: lados(mov=(.03 * x, .04, .02), pelvis=(-6, 0, 0), spine=(-8, 0, 3 * x), chest=(-12, 0, 4 * x), neck=(-8, 0, 0), head=(-18, 0, -6 * x), arm_L=hacia(.85, -.10, .70), forearm_L=hacia(.35, -.25, 1), dedos_L=(-20, 0, 0),
                           mandible_L=(0, 0, 32), elytron_L=(34, 0, -36), ant1_L=(-20, 0, 0))
    return dict(claves=[(0, {}, ''), (7, pecho(1), 'golpe'), (13, pecho(-1), 'golpe'), (19, pecho(1), 'golpe'), (25, pecho(-1), 'golpe'), (33, ruge(0), 'freno'), (40, ruge(1), 'suave'), (47, ruge(-1), 'suave'), (54, ruge(0), 'suave'), (72, {}, 'suave')])


GESTOS = {
    'hormiga_obrera': (hormiga_obrera, gana_hormiga_obrera), 'escorpion': (escorpion, gana_escorpion), 'mantis': (mantis, gana_mantis),
    'ciempies': (ciempies, gana_ciempies), 'milpies': (milpies, gana_milpies), 'arana_tejedora': (arana_tejedora, gana_arana_tejedora),
    'escarabajo_rinoceronte': (escarabajo_rinoceronte, gana_escarabajo_rinoceronte), 'avispa': (avispa, gana_avispa),
    'libelula': (libelula, gana_libelula), 'saltamontes': (saltamontes, gana_saltamontes),
    'mariquita': (mariquita, gana_mariquita),
}

if __name__ == '__main__':
    for tipo, (gesto, gana) in GESTOS.items():
        if len(sys.argv) < 2 or tipo in sys.argv[1:]:
            ruta = ruta_de(tipo)
            glb = Glb(ruta)
            cuerpo = Cuerpo(glb)
            escribe_una(glb, cuerpo, 'gesto', gesto)
            escribe_una(glb, cuerpo, 'victoria', gana)
            glb.guarda(ruta)
