"""Las animaciones de la araña estilizada, que tiene otro cuerpo que la realista: cuatro brazos y dos piernas.

Uso: python3 arana_tejedora.py     (solo necesita numpy; escribe en ../arana_tejedora.glb)

Usa los mismos movimientos que la realista (../../fuente), con los mismos tiempos: el par de brazos de abajo hace lo que
hacía el tercero. De pie, al andar y al morir parte de lo que se escribe aquí.
Este modelo y su pintura no salen de pinta.py: están hechos aparte, sobre la imagen de Erlantz.
"""
import math
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', '..', 'fuente'))
import ataques
import gestos
import habilidades
import mariquita
import movimientos
from ataques import lados
from esqueleto import Cuerpo, Glb, hacia

TIPO = 'arana_tejedora'
PASO = 16  # fotogramas de dos zancadas
mariquita.PASO, mariquita.MEDIA = PASO, 2.5 * PASO / 30 / 4


def cuatro(hace, encima={}):
    """El mismo movimiento con cuatro brazos. encima: fotograma -> lo que cambia en esa postura."""
    def pasa(d):
        tercero = {k.replace('3', '2'): v for k, v in d.items() if '3.' in k}
        return {**{k: v for k, v in d.items() if '3.' not in k}, **tercero}

    def nuevo():
        datos = hace()
        datos['claves'] = [(f, {**pasa(pose), **encima.get(f, {})}, ritmo) for f, pose, ritmo in datos['claves']]
        datos['retraso'] = pasa(datos.get('retraso', {}))
        return datos
    nuevo.__name__ = hace.__name__
    return nuevo


def victoria():
    """Aquí el par de abajo se queda con lo del segundo, que se levanta más."""
    datos = gestos.gana_arana_tejedora()
    datos['claves'] = [(f, {k: v for k, v in p.items() if '3.' not in k}, r) for f, p, r in datos['claves']]
    datos['retraso'] = {k: v for k, v in datos['retraso'].items() if '3.' not in k}
    return datos


def esperar(f):
    t = 2 * math.pi * f / 48
    return lados(mov=(0, 0, -.03), head=(2 * math.sin(t), 0, 0), quelicero_L=(5 * math.sin(2 * t), 0, 4 * math.sin(2 * t)), palpo_L=(8 * math.sin(2 * t - .6), 0, 0), palpo2_L=(8 * math.sin(2 * t - 1.4), 0, 0),
                 arm_L=(3 * math.sin(t - .4), 0, 0), hand_L=(5 * math.sin(t - 1), 0, 0), dedos_L=(9 * math.sin(t - 1.4), 0, 0), pulgar_L=(6 * math.sin(t - 1.6), 0, 0), hand2_L=(4 * math.sin(t + .6), 0, 0), dedos2_L=(9 * math.sin(t + .2), 0, 0), abdomen=(3 * math.sin(t - .8), 0, 0))


def andar(f):
    t = 4 * math.pi * f / PASO
    return {**lados(mov=(0, -.03, -.09 + .02 * math.cos(t)), pelvis=(10, 0, 0), spine=(4, 0, 0), chest=(4, 0, 0), head=(-15, 0, 0), arm_L=(-6, 0, 0), arm2_L=(8, 0, 0), abdomen=(-6 + 3 * math.cos(t - 1), 0, 0)), **mariquita.zancada(f)}


def morir(cuerpo):
    """Las rodillas ceden, cae de bruces y encoge las ocho extremidades, como una araña muerta."""
    encoge = lambda e: lados(arm_L=hacia(.85, -.55 + .1 * e, -.10), forearm_L=hacia(.55 - 1.1 * e, -.85, -.12), hand_L=hacia(-.2 - .5 * e, -.8, -.25), dedos_L=(-14 * e, 0, 0), arm2_L=hacia(.95, .20 - .4 * e, -.15), forearm2_L=hacia(.55 - 1.2 * e, -.75, -.12), hand2_L=hacia(.1 - .7 * e, -.8, -.2), dedos2_L=(-14 * e, 0, 0),
                             palpo_L=(-34, 0, 0), palpo2_L=(-26, 0, 0), quelicero_L=(-14 * e, 0, 8 * e))
    cede = lados(mov=(0, .06, -.18), pelvis=(-10, 0, 8), spine=(-10, 0, 4), chest=(-14, 0, 0), head=(18, 0, -10), arm_L=hacia(.85, -.10, .60), forearm_L=hacia(.55, -.45, .75), arm2_L=hacia(.9, -.2, -.3), forearm2_L=hacia(.7, -.7, 0))
    rodillas = {**lados(mov=(0, .02, -.42), pelvis=(20, 0, 8), spine=(12, 0, 0), chest=(14, 0, 0), head=(10, 0, 0), arm_L=hacia(.75, -.45, -.50), forearm_L=hacia(.35, -.55, -.80), arm2_L=hacia(.75, .10, -.75), forearm2_L=hacia(.35, -.30, -.90),
                        thigh_L=hacia(.45, -.70, -.60), shin_L=hacia(.10, .95, -.35), foot_L=hacia(.05, .5, -.8), abdomen=(-16, 0, 0)), 'aire': 1}

    def tendida(e, rebote=0):
        p = {**lados(pelvis=(80 - rebote, 0, 6), spine=(3, 0, 0), chest=(2, 0, 0), neck=(-26, 0, 0), head=(-46 + 6 * e, 0, 14), thigh_L=hacia(.72, .55 - .9 * e, .06), shin_L=hacia(.25 - .3 * e, .95, -.12), foot_L=hacia(.35, .8, -.25), abdomen=hacia(0, .95, .05)), **encoge(e), 'aire': 1}
        G, X = cuerpo.coloca(cuerpo.giros_de(p), (0, .10, 0), {l: (0, 0, 0, 0) for l in 'LR'}, {'L': 1, 'R': 1})
        bajo = min((v @ G[h][1]).min() + X[h][1] for h, v in cuerpo.malla.items() if h in ('chest', 'spine', 'pelvis', 'abdomen', 'head', 'shoulder.L', 'shoulder.R', 'thigh.L', 'thigh.R', 'quelicero.L', 'quelicero.R'))
        return {**p, 'mov': (0, .10, -bajo - .01 + .0012 * rebote)}
    return dict(claves=[(0, {}, ''), (5, cede, 'freno'), (11, rodillas, 'golpe'), (13, rodillas, 'suave'), (19, tendida(0), 'golpe'), (22, tendida(.1, 6), 'suave'), (26, tendida(.35), 'suave'), (36, tendida(1), 'suave')])


if __name__ == '__main__':
    ataques.MODELOS = movimientos.MODELOS = os.path.join(AQUI, '..')
    movimientos.BASE = AQUI
    ruta = os.path.join(AQUI, '..', TIPO + '.glb')
    glb = Glb(ruta)
    cuerpo = Cuerpo(glb)
    datos = {'huesos': np.array(glb.orden)}
    datos['esperar_giros'], datos['esperar_cadera'] = mariquita.base(cuerpo, [esperar(f) for f in range(49)])
    datos['andar_giros'], datos['andar_cadera'] = mariquita.base(cuerpo, [andar(f) for f in range(PASO + 1)])
    datos['golpe_giros'], datos['golpe_cadera'] = mariquita.base(cuerpo, [{}, {}, {}])
    np.savez_compressed(os.path.join(AQUI, TIPO + '.npz'), **datos)
    ataques.escribe_una(glb, cuerpo, 'morir', lambda: morir(cuerpo))
    for nombre, hace in (('atacar', ataques.arana_tejedora), ('atacar2', ataques.arana_tejedora_2), ('atacar3', ataques.arana_tejedora_3), ('habilidad', habilidades.red), ('gesto', gestos.arana_tejedora)):
        ataques.escribe_una(glb, cuerpo, nombre, cuatro(hace))
    ataques.escribe_una(glb, cuerpo, 'victoria', victoria)
    glb.guarda(ruta)
    movimientos.escribe(TIPO)
