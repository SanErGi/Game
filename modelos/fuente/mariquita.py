"""Lo que los demás modelos traían ya de Blender y la mariquita no: escribe su base/ (esperar y andar) y su "morir".

Uso, tras exportar el modelo: python3 mariquita.py; luego movimientos.py, ataques.py, habilidades.py y gestos.py con "mariquita".
"""
import math
import os

import numpy as np

from ataques import lados, ruta_de
from esqueleto import A_GLB, Cuerpo, Glb, a_cuaternion, hacia

TIPO = 'mariquita'
PASO = 14  # fotogramas de dos zancadas: cortas y rápidas
MEDIA = 2.5 * PASO / 30 / 4  # lo que se adelanta cada pie para que no patine a 2,5 unidades por segundo


def zancada(f):
    o = {}
    for l, fase in (('L', 0.), ('R', .5)):
        t = (f / PASO + fase) % 1
        if t < .5:
            y, z, talon = -MEDIA + 4 * MEDIA * t, 0., max(0, t - .32) * 110
        else:
            u = (t - .5) * 2
            y, z, talon = MEDIA * math.cos(math.pi * u), .13 * math.sin(math.pi * u), 20 * (1 - u)
        o['pie' + l] = (0, y, z, talon)
    return o


def base(cuerpo, poses):
    """Los mismos datos que guardan los demás: cuánto gira cada hueso y cuánto se mueve la cadera, respecto a la guardia."""
    giros, movs, pies = [], [], []
    for p in poses:
        giros.append(cuerpo.giros_de(p))
        movs.append(np.array(p.get('mov', (0, 0, 0)), float))
        pies.append({l: np.array(p.get('pie' + l, (0, 0, 0, 0)), float) for l in 'LR'})
    _, _, puestas = cuerpo.termina(giros, movs, pies, [{'L': 0., 'R': 0.}] * len(poses), set(cuerpo.g.orden), True)
    q, m = [], []
    for G, X in puestas:
        A = {h: G[h] @ cuerpo.R0[h].T for h in G}
        q.append([a_cuaternion(A[h] if cuerpo.g.padre[h] is None else A[cuerpo.g.padre[h]].T @ A[h]) for h in cuerpo.g.orden])
        m.append(A_GLB.T @ (X['pelvis'] - cuerpo.X0['pelvis']))
    return np.array(q, np.float32), np.array(m, np.float32)


def esperar(f):
    t = 2 * math.pi * f / 48
    return lados(mov=(0, 0, -.03), head=(2 * math.sin(t), 0, 0), mandible_L=(0, 0, 7 * math.sin(2 * t)), ant1_L=(7 * math.sin(t), 0, 0), ant2_L=(8 * math.sin(t - .8), 0, 0), dedos_L=(6 * math.sin(t - .5), 0, 0))


def andar(f):
    t = 4 * math.pi * f / PASO
    return {**lados(mov=(0, -.03, -.10 + .02 * math.cos(t)), pelvis=(9, 0, 0), spine=(4, 0, 0), chest=(4, 0, 0), head=(-14, 0, 0), elytron_L=(2.5 * math.sin(t), 0, 0), arm_L=(-4, 0, 0)), **zancada(f)}


def morir(cuerpo):
    """Trastabilla, cae de espaldas sobre la cúpula, se balancea en ella con las patas al aire y las encoge."""
    def tumbada(balanceo, encoge):
        p = {**lados(pelvis=(-88 + balanceo, 0, 6), spine=(6, 0, 0), chest=(6, 0, 0), neck=(10, 0, 0), head=(10 + 20 * encoge, 0, 0), arm_L=hacia(.75 - .3 * encoge, -.30, .80), forearm_L=hacia(.2 - .8 * encoge, -.4, .9), hand_L=hacia(-.1 - .5 * encoge, -.6, .5),
                     thigh_L=hacia(.40, -.55, .75), shin_L=hacia(.05, -.75 + 1.3 * encoge, .65 - .3 * encoge), foot_L=hacia(0, -.2, 1), ant1_L=(20 * encoge, 0, 0)), 'aire': 1}
        cupula = np.vstack([cuerpo.g.lee(q['attributes']['POSITION']) for m in cuerpo.g.j['meshes'] for q in m['primitives']])
        huesos = np.vstack([np.take_along_axis(cuerpo.g.lee(q['attributes']['JOINTS_0']).astype(int), cuerpo.g.lee(q['attributes']['WEIGHTS_0']).argmax(1)[:, None], 1) for m in cuerpo.g.j['meshes'] for q in m['primitives']])[:, 0]
        mia = cupula[np.isin(huesos, [n for n, i in enumerate(cuerpo.g.huesos) if cuerpo.g.nombre[i].startswith('elytron')])]
        G, X = cuerpo.coloca(cuerpo.giros_de(p), (0, .30, 0), {l: (0, 0, 0, 0) for l in 'LR'}, {'L': 1, 'R': 1})
        A = G['chest'] @ cuerpo.R0['chest'].T
        bajo = ((mia - cuerpo.X0['chest']) @ A.T + X['chest'])[:, 1].min()
        return {**p, 'mov': (0, .30, -bajo)}
    cede = lados(mov=(0, .10, -.16), pelvis=(-14, 0, 6), spine=(-10, 0, 0), chest=(-14, 0, 0), head=(16, 0, 0), arm_L=hacia(.85, -.50, .20), forearm_L=hacia(.45, -.70, .50), pieL=(0, .06, 0, 0))
    return dict(claves=[(0, {}, ''), (5, cede, 'freno'), (13, tumbada(0, 0), 'golpe'), (17, tumbada(-14, .1), 'suave'), (22, tumbada(10, .3), 'suave'), (28, tumbada(-5, .8), 'suave'), (34, tumbada(0, 1), 'suave')])


if __name__ == '__main__':
    glb = Glb(ruta_de(TIPO))
    cuerpo = Cuerpo(glb)
    datos = {'huesos': np.array(cuerpo.g.orden)}
    datos['esperar_giros'], datos['esperar_cadera'] = base(cuerpo, [esperar(f) for f in range(49)])
    datos['andar_giros'], datos['andar_cadera'] = base(cuerpo, [andar(f) for f in range(PASO + 1)])
    datos['golpe_giros'], datos['golpe_cadera'] = base(cuerpo, [{}, lados(elytron_L=(16, 0, -18)), {}])
    np.savez_compressed(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'base', TIPO + '.npz'), **datos)
    giros, cadera, puestas = cuerpo.anima(**morir(cuerpo))
    glb.pon_animacion('morir', giros, cadera)
    glb.guarda(ruta_de(TIPO))
