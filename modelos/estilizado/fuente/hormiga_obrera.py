"""Las animaciones de la hormiga obrera estilizada: sin lanza, con mandíbulas y garras. Los tiempos son los de la realista.

Uso: python3 hormiga_obrera.py     (solo necesita numpy; escribe en ../hormiga_obrera.glb)

Hay que pasarlo cada vez que se vuelve a exportar el modelo desde Blender. Este modelo y su pintura no salen de pinta.py: están
hechos aparte, sobre la imagen de Erlantz.
"""
import math
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', '..', 'fuente'))
import ataques
import habilidades
import mariquita
import movimientos
from ataques import con, lados
from esqueleto import Cuerpo, Glb, hacia
from gestos import ciclo

TIPO = 'hormiga_obrera'
RUTA = os.path.join(AQUI, '..', TIPO + '.glb')
PASO = 18
MEDIA = 1.3 * PASO / 30 / 2
CUELGA = {'gaster': 1, 'gaster2': 1.6, 'gaster3': 2.2, 'ant1.L': 1, 'ant1.R': 1, 'ant2.L': 2, 'ant2.R': 2}


def guardia():
    """El modelo está de pie, recto, como en la imagen de frente. En el juego espera echada hacia delante, como en la de lado."""
    p = lados(mov=(0, -.02, -.07), pelvis=(9, 0, 0), spine=(5, 0, 0), chest=(7, 0, 0), neck=(-6, 0, 0), head=(-10, 0, 0), arm_L=(-6, 0, 0), forearm_L=(-14, 0, 0), gaster=(-6, 0, 0), pieL=(.03, 0, 0, 0))
    return {**p, 'pieL': (.03, -.06, 0, 0), 'pieR': (-.03, .06, 0, 0)}


# ---------------------------------------------------------------- Ataques

def hormiga_obrera():
    """Se agacha como un muelle, sale disparada a ras de suelo, engancha con las dos garras y cierra las mandíbulas."""
    muelle = lados(mov=(0, .18, -.22), pelvis=(12, 0, 0), spine=(8, 0, 0), chest=(4, 0, 0), head=(-24, 0, 0), gaster=(-22, 0, 0), arm_L=hacia(.75, .60, -.35), forearm_L=hacia(.55, -.60, .35), hand_L=hacia(.35, -.9, .3), dedos_L=(-20, 0, 0), ant1_L=(-30, 0, 0), mandible_L=(0, 0, 30))
    dardo = lados(mov=(0, -.52, -.30), pelvis=(34, 0, 0), spine=(12, 0, 0), chest=(8, 0, 0), head=(-44, 0, 0), gaster=(18, 0, 0), gaster2=(8, 0, 0), arm_L=hacia(.55, -1, -.05), forearm_L=hacia(-.10, -1, .05), hand_L=hacia(-.45, -1, -.1), dedos_L=(-14, 0, 0), ant1_L=(50, 0, 0), mandible_L=(0, 0, 34))
    dardo['pieL'], dardo['pieR'] = (0, -.52, 0, 0), (0, .06, 0, 44)
    bocado = con(dardo, mov=(0, -.58, -.27), pelvis=(30, 0, 0), chest=(12, 0, 0), neck=(14, 0, 0), head=(-26, 0, 0), arm_L=hacia(.70, -.75, -.25), forearm_L=hacia(-.35, -.85, .10), hand_L=hacia(-.6, -.7, -.2), dedos_L=(26, 0, 0), mandible_L=(0, 0, -20), gaster=(28, 0, 0))
    bocado['pieL'], bocado['pieR'] = dardo['pieL'], dardo['pieR']
    return dict(claves=[(0, {}, ''), (4, muelle, 'freno'), (7, dardo, 'golpe'), (9, dardo, 'suave'), (11, bocado, 'golpe'), (13, bocado, 'suave'), (21, {}, 'suave')], retraso=CUELGA)


def hormiga_obrera_2():
    """Da un brinco con los dos brazos en alto y rasga de arriba abajo con las dos garras."""
    alza = lados(mov=(0, .06, .22), pelvis=(-14, 0, 0), spine=(-8, 0, 0), chest=(-12, 0, 0), head=(14, 0, 0), gaster=(20, 0, 0), arm_L=hacia(.60, .05, 1), forearm_L=hacia(.15, -.15, 1), hand_L=hacia(.05, -.6, .8), dedos_L=(-24, 0, 0), ant1_L=(-20, 0, 0), mandible_L=(0, 0, 20),
                 thigh_L=hacia(.25, -.40, -.9), shin_L=hacia(.05, .75, -.6), foot_L=hacia(0, -.3, -1))
    alza['aire'] = 1
    rasga = lados(mov=(0, -.40, -.24), pelvis=(32, 0, 0), spine=(16, 0, 0), chest=(14, 0, 0), head=(-34, 0, 0), gaster=(-26, 0, 0), gaster2=(-10, 0, 0), arm_L=hacia(.35, -1, -.35), forearm_L=hacia(-.18, -.85, -.65), hand_L=hacia(-.3, -.6, -.9), dedos_L=(18, 0, 0), ant1_L=(40, 0, 0), mandible_L=(0, 0, 14))
    rasga['pieL'], rasga['pieR'] = (0, -.34, 0, 0), (0, .02, 0, 34)
    hunde = con(rasga, mov=(0, -.38, -.29), arm_L=hacia(.45, -.55, -.80), forearm_L=hacia(-.05, -.35, -1), hand_L=hacia(-.2, .1, -1))
    hunde['pieL'], hunde['pieR'] = rasga['pieL'], rasga['pieR']
    return dict(claves=[(0, {}, ''), (5, alza, 'freno'), (8, rasga, 'golpe'), (11, hunde, 'freno'), (13, hunde, 'suave'), (21, {}, 'suave')], retraso=CUELGA)


def hormiga_obrera_3():
    """Se cuelga del rival con las mandíbulas y las garras y le mete el gáster entre las piernas para picar."""
    abre = lados(mov=(0, .10, -.06), pelvis=(-10, 0, 0), chest=(-8, 0, 0), head=(-20, 0, 0), arm_L=hacia(1, -.15, .25), forearm_L=hacia(.45, -.9, .4), hand_L=hacia(.2, -1, .3), dedos_L=(-20, 0, 0), mandible_L=(0, 0, 34), gaster=(20, 0, 0))
    pica = lados(mov=(0, -.60, -.06), pelvis=(-28, 0, 0), spine=(28, 0, 0), chest=(32, 0, 0), head=(-26, 0, 0), arm_L=hacia(.50, -1, .15), forearm_L=hacia(-.40, -1, .10), hand_L=hacia(-.7, -.8, 0), dedos_L=(24, 0, 0), mandible_L=(0, 0, -20), gaster=hacia(0, -.95, -.28), gaster2=hacia(0, -1, .15), gaster3=hacia(0, -1, .30))
    pica['pieL'], pica['pieR'] = (.16, -.44, 0, 0), (-.16, -.20, 0, 20)
    tira = {**pica, **lados(mov=(0, -.52, -.02), head=(-10, 0, 14), gaster2=hacia(0, -1, .15), gaster3=hacia(0, -.9, .5))}
    return dict(claves=[(0, {}, ''), (4, abre, 'freno'), (8, pica, 'golpe'), (11, tira, 'freno'), (14, pica, 'suave'), (22, {}, 'suave')], retraso={'gaster': .4, 'gaster2': .6, 'gaster3': .8, 'ant1.L': 1, 'ant1.R': 1})


# ---------------------------------------------------------------- Habilidad, gesto y victoria

def marea():
    """La de la realista, con las manos abiertas al caer y el gáster suelto. Aquí el pie no tiene hueso de tarso."""
    datos = habilidades.marea()
    claves = []
    for f, p, r in datos['claves']:
        p = {h: v for h, v in p.items() if not h.startswith('tarsus')}
        if p:
            p.update(lados(dedos_L=(-24, 0, 0) if f < 10 else (20, 0, 0), mandible_L=(0, 0, 32 if f < 10 else -18)))
            p['gaster'] = tuple(.7 * x for x in p.get('gaster', (0, 0, 0)))
        claves.append((f, p, r))
    return {**datos, 'claves': claves, 'retraso': CUELGA}


def gesto():
    """Se peina las antenas: baja una con la garra, la repasa y la suelta."""
    coge = lados(mov=(.04, 0, -.03), chest=(2, 0, 6), neck=(4, 0, 8), head=(8, 0, 14), arm__L=hacia(.70, -.80, .35), forearm__L=hacia(-.15, -.35, 1), hand__L=hacia(-.3, 0, 1), ant1__L=(18, 0, -10), ant2__L=(14, 0, 0), gaster=(6, 0, 0))
    tira = con(coge, head=(16, 0, 18), arm__L=hacia(.70, -.95, .05), forearm__L=hacia(-.15, -.80, .65), hand__L=hacia(-.3, -.6, .6), ant1__L=(44, 0, -14), ant2__L=(30, 0, 0))
    return dict(claves=ciclo(12, coge, tira, 3, 9, 80), retraso={'gaster': 2, 'gaster2': 3, 'ant2.L': 1})


def victoria():
    """Alza las dos garras a tirones, con las mandíbulas abiertas."""
    alza = lados(mov=(0, .02, .06), pelvis=(-8, 0, 0), chest=(-12, 0, 0), neck=(-6, 0, 0), head=(-14, 0, 0), arm_L=hacia(.80, -.10, .75), forearm_L=hacia(.20, -.25, 1), hand_L=hacia(0, -.3, 1), dedos_L=(-22, 0, 0), mandible_L=(0, 0, 34), ant1_L=(-24, 0, 0), gaster=(14, 0, 0))
    baja = con(alza, mov=(0, .02, -.12), pelvis=(0, 0, 0), chest=(-2, 0, 0), head=(-4, 0, 0), arm_L=hacia(.90, -.40, .10), forearm_L=hacia(.10, -.6, .85), dedos_L=(20, 0, 0), mandible_L=(0, 0, -10))
    return dict(claves=[(0, {}, ''), (8, baja, 'suave'), (13, alza, 'golpe'), (21, baja, 'suave'), (26, alza, 'golpe'), (34, baja, 'suave'), (39, alza, 'golpe'), (50, alza, 'suave'), (68, {}, 'suave')], retraso=CUELGA)


# ---------------------------------------------------------------- Lo que se repite, y morir

def esperar(f):
    t = 2 * math.pi * f / 42
    return lados(mandible_L=(0, 0, 6 * math.sin(2 * t)), ant1_L=(6 * math.sin(t), 0, 4 * math.sin(2 * t)), ant2_L=(7 * math.sin(t - .8), 0, 0), dedos_L=(6 * math.sin(t - .5), 0, 0), gaster=(3 * math.sin(t), 0, 4 * math.sin(t - .5)), gaster2=(3 * math.sin(t - .7), 0, 3 * math.sin(t - 1.2)), gaster3=(3 * math.sin(t - 1.4), 0, 0))


def andar(f):
    t = 4 * math.pi * f / PASO
    p = lados(mov=(0, -.03, -.05 + .02 * math.cos(t)), pelvis=(6, 0, 0), spine=(3, 0, 0), chest=(3, 0, 0), head=(-11, 0, 0), arm_L=hacia(.42, -.10, -.90), forearm_L=hacia(.18, -.62, -.70), ant1_L=(-8 + 4 * math.sin(t), 0, 0), gaster=(3 * math.sin(t), 0, 5 * math.sin(t / 2)), gaster2=(3 * math.sin(t - .7), 0, 5 * math.sin(t / 2 - .6)))
    for l, fase in (('L', 0.), ('R', .5)):
        u = (f / PASO + fase) % 1
        medio = -.06 if l == 'L' else .06  # las dos zancadas, iguales, aunque en guardia un pie vaya delante
        if u < .5:
            y, z, talon = -MEDIA + 4 * MEDIA * u, 0., max(0, u - .32) * 110
        else:
            v = (u - .5) * 2
            y, z, talon = MEDIA * math.cos(math.pi * v), .15 * math.sin(math.pi * v), 20 * (1 - v)
        p['pie' + l] = (0, y - medio, z, talon)
    return p


def morir(cuerpo):
    """Se le doblan las rodillas, cae de lado y encoge las patas, como una hormiga muerta."""
    def tumbada(encoge, giro=0.):
        p = {**lados(pelvis=(12 + 10 * encoge, 84 + giro, 0), spine=(10 * encoge, 0, 0), chest=(14 * encoge, 0, 0), head=(18 * encoge, 0, 0), arm_L=(-30 - 30 * encoge, 0, 0), forearm_L=(-30 - 50 * encoge, 0, 0), dedos_L=(30 * encoge, 0, 0),
                     thigh_L=(-30 - 45 * encoge, 0, 0), shin_L=(40 + 55 * encoge, 0, 0), gaster=(-20 - 40 * encoge, 0, 0), gaster2=(-25 * encoge, 0, 0), gaster3=(-20 * encoge, 0, 0), ant1_L=(30 * encoge, 0, 0)), 'aire': 1}
        G, X = cuerpo.coloca(cuerpo.giros_de(p), (0, 0, 0), {l: (0, 0, 0, 0) for l in 'LR'}, {'L': 1, 'R': 1})
        bajo = min(float((v @ G[h].T)[:, 1].min() + X[h][1]) for h, v in cuerpo.malla.items() if not h.startswith(('ant', 'mandible')))
        return {**p, 'mov': (.25, 0, -bajo)}
    cede = lados(mov=(.05, .06, -.26), pelvis=(-6, 14, 0), spine=(8, 6, 0), chest=(12, 0, 0), head=(16, 0, 0), arm_L=(-20, 0, 0), forearm_L=(-30, 0, 0), mandible_L=(0, 0, 24))
    return dict(claves=[(0, {}, ''), (6, cede, 'freno'), (13, tumbada(.1), 'golpe'), (16, tumbada(.3, -5), 'suave'), (24, tumbada(1), 'suave')])


def una(nombre, hace):
    ataques.escribe_una(glb, cuerpo, nombre, hace)


if __name__ == '__main__':
    glb = Glb(RUTA)
    recta = Cuerpo(glb)
    if not any(a['name'] == 'atacar2' for a in glb.j['animations']):  # recién salida de Blender: todavía de pie, recta
        giros, cadera, _ = recta.anima([(0, guardia(), ''), (1, guardia(), 'suave')], sueltas=[])
        glb.pon_animacion('atacar', giros, cadera)
        glb.guarda(RUTA)
        glb = Glb(RUTA)
    cuerpo = Cuerpo(glb)
    datos = {'huesos': np.array(cuerpo.g.orden)}
    datos['esperar_giros'], datos['esperar_cadera'] = mariquita.base(cuerpo, [esperar(f) for f in range(43)])
    datos['andar_giros'], datos['andar_cadera'] = mariquita.base(cuerpo, [andar(f) for f in range(PASO + 1)])
    datos['golpe_giros'], datos['golpe_cadera'] = mariquita.base(cuerpo, [{}, {}, {}])
    np.savez_compressed(os.path.join(AQUI, TIPO + '.npz'), **datos)
    giros, cadera, _ = cuerpo.anima(**morir(cuerpo))
    glb.pon_animacion('morir', giros, cadera)
    for nombre, hace in (('atacar', hormiga_obrera), ('atacar2', hormiga_obrera_2), ('atacar3', hormiga_obrera_3), ('habilidad', marea), ('gesto', gesto), ('victoria', victoria)):
        una(nombre, hace)
    glb.guarda(RUTA)
    ataques.MODELOS = movimientos.MODELOS = os.path.join(AQUI, '..')
    movimientos.BASE = AQUI
    movimientos.ANDAR[TIPO] = (7, 8, 18, 18)
    movimientos.escribe(TIPO)
