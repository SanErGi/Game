"""Las animaciones de la mantis estilizada, que tiene otro cuerpo que la realista: brazo, fémur, tibia con púas y cuchilla.

Uso, tras exportar el modelo: python3 mantis.py     (solo necesita numpy; escribe en ../mantis.glb)

Los ataques, la habilidad y los gestos son los mismos que los de la realista (../../fuente), pasados a sus huesos: lo que allí
hacía la cuchilla lo hacen aquí la tibia y la cuchilla juntas, y las alas, que van plegadas a la espalda, se abren hacia fuera.
Aquí están además los que la realista traía de Blender: esperar, andar y morir.
Este modelo y su pintura no salen de pinta.py: están hechos aparte, sobre las imágenes de Erlantz.
"""
import math
import os
import re
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', '..', 'fuente'))
import articulaciones
import ataques
import gestos
import habilidades
import mariquita
import movimientos
from ataques import lados
from esqueleto import Cuerpo, Glb, hacia

RUTA = os.path.join(AQUI, '..', 'mantis.glb')
# En guardia la tibia va plegada contra el fémur: para estirarla del todo tiene que girar mucho más que una mano.
articulaciones.LIMITES.insert(0, (re.compile(r'hand'), 165))
PASO = 18
MEDIA = 2.5 * PASO / 30 / 4  # lo que se adelanta cada pie para que no patine a 2,5 unidades por segundo


def adapta(pose):
    """De los huesos de la realista a los de esta."""
    o = {}
    for hueso, v in pose.items():
        if hueso.startswith('tarsus'):
            continue
        if hueso.startswith('blade'):
            o[hueso.replace('blade', 'hand')] = v
        elif hueso.startswith('wing') and not hasattr(v, 'giro'):
            s = 1 if hueso.endswith('.L') else -1
            abre = v[1] * s
            o[hueso] = (.55 * abre, -1.25 * abre * s, 0) if abre > 0 else (.3 * abre, 0, 0)
        else:
            o[hueso] = v
    return o


def adaptado(hace):
    def nuevo():
        datos = hace()
        datos['claves'] = [(f, adapta(pose), ritmo) for f, pose, ritmo in datos['claves']]
        datos['retraso'] = {h.replace('blade', 'hand'): v for h, v in datos.get('retraso', {}).items()}
        return datos
    nuevo.__name__ = hace.__name__
    return nuevo


def esperar(f):
    """Se mece despacio, como las de verdad, y ladea la cabeza."""
    t = 2 * math.pi * f / 60
    s = math.sin
    return {**lados(mov=(0, 0, -.03), arm_L=(-3 * s(t - .4), 0, 0), hand_L=(5 * s(t - .9), 0, 0), ant1_L=(6 * s(t), 0, 0), ant2_L=(8 * s(t - .8), 0, 0), wing_a_L=(1.5 + 1.5 * s(2 * t), 0, 0), wing_b_L=(2 + 2 * s(2 * t - .5), 0, 0)),
            'head': (0, 5 * s(t), 6 * s(t - .3)), 'chest': (0, 0, 2 * s(t)), 'gaster': (3 * s(t - .5), 0, 0)}


def andar(f):
    t = 4 * math.pi * f / PASO
    o = {**lados(mov=(0, -.04, -.10 + .02 * math.cos(t)), pelvis=(10, 0, 0), spine=(4, 0, 0), chest=(5, 0, 0), head=(-17, 0, 0), wing_a_L=(5 + 2 * math.sin(t), 0, 0), wing_b_L=(7 + 3 * math.sin(t - .6), 0, 0), arm_L=(-5, 0, 0)), 'gaster': (6 + 2 * math.sin(t), 0, 0)}
    for l, fase in (('L', 0.), ('R', .5)):
        u = (f / PASO + fase) % 1
        if u < .5:
            y, z, talon = -MEDIA + 4 * MEDIA * u, 0., max(0, u - .30) * 120
        else:
            u = (u - .5) * 2
            y, z, talon = MEDIA * math.cos(math.pi * u), .15 * math.sin(math.pi * u), 24 * (1 - u)
        o['pie' + l] = (-.05 if l == 'L' else .05, y, z, talon)
    return o


def apoyada(cuerpo, pose, baja=0.):
    """La misma postura, con lo más bajo del cuerpo justo en el suelo."""
    x, y, _ = pose['mov']
    G, X = cuerpo.coloca(cuerpo.giros_de(pose), (x, y, 0), {l: (0, 0, 0, 0) for l in 'LR'}, {'L': 1, 'R': 1})
    bajo = min((v @ G[h].T + X[h])[:, 1].min() for h, v in cuerpo.malla.items())
    return {**pose, 'mov': (x, y, -bajo - baja)}


def morir(cuerpo):
    """Retrocede, le fallan las rodillas, clava las cuchillas para no caer y se desploma hacia delante."""
    cede = lados(mov=(0, .10, -.14), pelvis=(-10, 0, 6), spine=(-10, 0, 0), chest=(-14, 0, 4), head=(18, 0, 10), arm_L=hacia(.75, -.30, .10), forearm_L=hacia(.55, -.50, .75), hand_L=hacia(.45, -.70, .40), wing_a_L=(14, -34, 0), wing_b_L=(12, -24, 0))
    rodillas = {**lados(mov=(0, -.02, 0), pelvis=(16, 0, 0), spine=(14, 0, 0), chest=(16, 0, 0), head=(14, 0, 0), arm_L=hacia(.45, -.70, -.50), forearm_L=hacia(.25, -.90, .10), hand_L=hacia(.05, -.30, -1),
                        thigh_L=hacia(.35, -.60, -.70), shin_L=hacia(.10, .95, -.35), foot_L=hacia(.1, .5, -.9), gaster=(-20, 0, 0), wing_a_L=(8, -14, 0), wing_b_L=(6, -10, 0)), 'aire': 1}
    def tumbada(cabeza, ala):
        return apoyada(cuerpo, {**lados(mov=(0, -.10, 0), pelvis=(78, 0, 0), spine=(4, 0, 0), chest=(2, 0, 0), neck=(-8, 0, 0), head=(cabeza, 0, 0), arm_L=hacia(.80, -.60, -.05), forearm_L=hacia(.45, -.85, .10), hand_L=hacia(.20, -1, -.12),
                                        thigh_L=hacia(.40, .90, -.05), shin_L=hacia(.10, 1, .05), foot_L=hacia(.2, .8, -.5), gaster=(-6, 0, 0), wing_a_L=(ala, -ala * 1.6, 0), wing_b_L=(ala, -ala, 0)), 'aire': 1}, .02)
    return dict(claves=[(0, {}, ''), (5, cede, 'freno'), (12, apoyada(cuerpo, rodillas), 'golpe'), (16, apoyada(cuerpo, rodillas), 'suave'), (22, tumbada(-30, 18), 'golpe'), (26, tumbada(-42, 8), 'freno'), (30, tumbada(-28, 4), 'golpe'), (34, tumbada(-28, 4), 'suave')],
                retraso={'gaster2': 1, 'gaster3': 2})


if __name__ == '__main__':
    ataques.MODELOS = movimientos.MODELOS = os.path.join(AQUI, '..')
    movimientos.BASE = AQUI
    glb = Glb(RUTA)
    cuerpo = Cuerpo(glb)
    datos = {'huesos': np.array(cuerpo.g.orden)}
    datos['esperar_giros'], datos['esperar_cadera'] = mariquita.base(cuerpo, [esperar(f) for f in range(61)])
    datos['andar_giros'], datos['andar_cadera'] = mariquita.base(cuerpo, [andar(f) for f in range(PASO + 1)])
    datos['golpe_giros'], datos['golpe_cadera'] = mariquita.base(cuerpo, [{}, lados(wing_a_L=(18, -40, 0), wing_b_L=(15, -28, 0)), {}])
    np.savez_compressed(os.path.join(AQUI, 'mantis.npz'), **datos)
    ataques.escribe_una(glb, cuerpo, 'morir', lambda: morir(cuerpo))
    glb.guarda(RUTA)
    movimientos.escribe('mantis')
    glb = Glb(RUTA)
    cuerpo = Cuerpo(glb)
    for nombre, hace in zip(('atacar', 'atacar2', 'atacar3'), ataques.ATAQUES['mantis']):
        ataques.escribe_una(glb, cuerpo, nombre, adaptado(hace))
    ataques.escribe_una(glb, cuerpo, 'habilidad', adaptado(habilidades.tajo))
    ataques.escribe_una(glb, cuerpo, 'gesto', adaptado(gestos.mantis))
    ataques.escribe_una(glb, cuerpo, 'victoria', adaptado(gestos.gana_mantis))
    glb.guarda(RUTA)
