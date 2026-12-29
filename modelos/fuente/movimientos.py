"""Esperar, andar y recibir un golpe, con el cuerpo entero acompañando. Escribe esas animaciones en ../<tipo>.glb.

Uso: python3 movimientos.py [tipo ...]     (sin nombres, todas)

Parte de los movimientos con los que se modeló cada criatura, guardados en base/, así que se puede repetir sin que se
acumule nada. De ellos conserva las pisadas, los aleteos y los gestos. Añade lo que hace un cuerpo de verdad: la cadera y
el pecho giran al revés, los brazos compensan a las piernas, la cabeza se queda quieta, el peso pasa de un pie a otro
y todo lo que cuelga va por detrás. Los límites de cada articulación están en articulaciones.py.
"""
import math
import os
import re
import sys
from functools import partial

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from articulaciones import SUELTAS
from ataques import ATAQUES, ruta_de
from esqueleto import A_GLB, Cuerpo, Glb, a_cuaternion, a_matriz, eje_angulo, entre, euler

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'base')
VUELAN = ('avispa', 'libelula')
QUIETO = np.array([0, 0, 0, 1.])

# Grados al andar: giro de la cadera, giro contrario del pecho, balanceo del brazo izquierdo y del derecho.
ANDAR = {
    'hormiga_obrera': (7, 7, 20, 7),  # la lanza va apuntada
    'escorpion': (6, 8, 11, 11),
    'mantis': (6, 6, 9, 9),
    'ciempies': (6, 9, 14, 14),
    'milpies': (3, 4, 3, 3),
    'escarabajo_rinoceronte': (6, 9, 16, 16),
    'arana_tejedora': (6, 7, 13, 13),
    'saltamontes': (0, 0, 0, 0),
    'avispa': (0, 0, 0, 0),
    'libelula': (0, 0, 0, 0),
    'mariquita': (7, 8, 13, 13),
}

# Cuánto lo zarandea un golpe: los ligeros salen despedidos, los pesados casi ni se mueven.
GOLPE = {
    'hormiga_obrera': 1., 'avispa': 1.05, 'libelula': 1.05, 'saltamontes': 1., 'mantis': .85, 'arana_tejedora': .85, 'ciempies': .7,
    'escorpion': .6, 'milpies': .5, 'escarabajo_rinoceronte': .5, 'mariquita': .75,
}
# Al recibir, los brazos y la cabeza también van sueltos.
SUELTAS_GOLPE = [(re.compile(p), g) for p, g in [
    (r'neck|head', (4.5, .42, 24)), (r'arm\d?\.', (3.8, .5, 34)), (r'forearm', (4.2, .45, 34)), (r'hand|blade', (5.5, .45, 24)), (r'tail', (4., .5, 9)),
    (r'gaster|abdomen|ab\d', (3.6, .42, 26)), (r'ant', (4.5, .3, 45)),
]] + SUELTAS


class Movimiento:
    """Una animación como la usa Cuerpo.termina: giros, cadera y pies de cada fotograma."""

    def __init__(self, cuerpo, base, nombre, veces=1):
        self.c = cuerpo
        huesos = [str(h) for h in base['huesos']]
        q, m = base[nombre + '_giros'].astype(float), base[nombre + '_cadera'].astype(float)
        indices = [i for _ in range(veces) for i in range(len(q) - 1)] + [len(q) - 1]
        self.N = len(indices) - 1
        self.giros = [{h: q[i][n] / np.linalg.norm(q[i][n]) for n, h in enumerate(huesos)} for i in indices]
        self.movs = [m[i].copy() for i in indices]
        t = cuerpo.tobillo
        self.pies = []
        for g, mov in zip(self.giros, self.movs):
            A = {}
            for h in cuerpo.g.orden:
                p = cuerpo.g.padre[h]
                A[h] = (np.eye(3) if p is None else A[p]) @ a_matriz(g[h])
            X = cuerpo.sitios(A, mov)
            self.pies.append({l: (X[f'{t}.{l}'], A[f'{t}.{l}'], A[f'foot.{l}']) for l in 'LR'})

    def suma(self, n, hueso, giro):
        """Añade un giro (grados, en los ejes de las poses) a lo que ya hace ese hueso."""
        if hueso in self.giros[n]:
            self.giros[n][hueso] = a_cuaternion(A_GLB @ euler(giro) @ A_GLB.T @ a_matriz(self.giros[n][hueso]))

    def dobla(self, n, codo, grados):
        if codo in self.c.bisagra:
            self.giros[n][codo] = a_cuaternion(eje_angulo(self.c.bisagra[codo][1], grados) @ a_matriz(self.giros[n][codo]))

    def pisa(self):
        """Sube el pie que se hunda en el suelo."""
        c = self.c
        for pies in self.pies:
            for l, (O, T, Tpie) in pies.items():
                pie, t = f'foot.{l}', f'{c.tobillo}.{l}'
                X = O if t == pie else O + T @ (c.X0[pie] - c.X0[t])
                hondo = (c.malla[pie] @ (Tpie @ c.R0[pie]).T)[:, 1].min() + X[1]
                pies[l] = (O + [0, max(0, -hondo), 0], T, Tpie)

    def termina(self, movidos, bucle=True):
        self.pisa()
        for g in self.giros:
            self.c.endereza(g)
        return self.c.termina(self.giros, self.movs, self.pies, [{'L': 0., 'R': 0.}] * (self.N + 1), movidos, bucle)

    def movidos(self, patron, tope=40):
        """Los huesos del patrón y los que ya se mueven mucho por su cuenta, como las alas en vuelo."""
        o = {h for h in self.giros[0] if re.match(patron, h)}
        for h in self.giros[0]:
            if h.startswith(('wing', 'elytron')) and max(2 * math.degrees(math.acos(min(1, abs(g[h] @ self.giros[0][h])))) for g in self.giros) > tope:
                o.add(h)
        return o


def esperar(cuerpo, base, tipo):
    """Respira, pasa el peso de una pierna a otra y el resto del cuerpo lo compensa."""
    m = Movimiento(cuerpo, base, 'esperar', 2)
    for n in range(m.N + 1):
        t = 2 * math.pi * n / m.N
        lado, aire = math.sin(t), math.sin(2 * t - .6)
        m.movs[n] = m.movs[n] + [.05 * lado, .012 * math.cos(t), -.016 * (1 - math.cos(2 * t)) + .006 * aire]
        m.suma(n, 'pelvis', (0, 2.2 * lado, 3 * math.sin(t - .3)))
        m.suma(n, 'spine', (-1.2 * aire, -1.6 * lado, -2 * math.sin(t - .5)))
        m.suma(n, 'chest', (-2.4 * aire, -1.4 * lado, -2.2 * math.sin(t - .7)))
        m.suma(n, 'neck', (1.4 * aire, 0, .8 * math.sin(t - .7)))
        m.suma(n, 'head', (2 * aire, .8 * lado, 0))
        for k, brazo in enumerate(('arm', 'arm2', 'arm3')):
            for l, s in (('L', 1), ('R', -1)):
                m.suma(n, f'shoulder.{l}', (0, -1.4 * s * aire, 0) if k == 0 else (0, 0, 0))
                m.suma(n, f'{brazo}.{l}', (3 * math.sin(2 * t - 1.2 - k) + 1.5 * s * lado, -1.5 * s * aire, 0))
                m.dobla(n, f'fore{brazo}.{l}', 4 * math.sin(2 * t - 1.9 - k))
    return m.termina(m.movidos(r'forearm|hand|blade|neck|head', 12))


def andar(cuerpo, base, tipo):
    m = Movimiento(cuerpo, base, 'andar')
    cadera, pecho, izquierdo, derecho = ANDAR[tipo]
    delante = np.array([p['L'][0][2] - p['R'][0][2] for p in m.pies[:-1]])
    fase = np.angle(np.sum(delante * np.exp(-2j * np.pi * np.arange(m.N) / m.N)))
    vuela, salta = tipo in VUELAN, tipo == 'saltamontes'
    for n in range(m.N + 1):
        t = 2 * math.pi * n / m.N + fase  # 0: el pie izquierdo, delante del todo
        paso = lambda atras=0.: math.cos(t - atras)
        if vuela:
            sube = np.array([.02 * math.sin(t), 0, .05 * math.cos(t)])
            m.movs[n] = m.movs[n] + sube
            m.suma(n, 'pelvis', (2.5 * math.cos(t - .8), 2 * math.sin(t), 0))
            m.suma(n, 'chest', (-2.5 * math.cos(t - 1.4), -2 * math.sin(t), 0))
            m.suma(n, 'head', (-1.5 * math.cos(t - 1.4), 0, 0))
            for l, s in (('L', 1), ('R', -1)):
                O, T, Tpie = m.pies[n][l]
                m.pies[n][l] = (O + A_GLB @ (sube * .6 + [0, .05 * math.cos(t - 1.6 - .4 * s), 0]), T, Tpie)  # las piernas cuelgan
                m.suma(n, f'arm.{l}', (4 * math.cos(t - 1.5 - .3 * s), 0, 0))
                m.dobla(n, f'forearm.{l}', 7 * math.cos(t - 2.2 - .3 * s))
            continue
        if salta:
            continue
        m.suma(n, 'pelvis', (0, 2.5 * math.sin(t), -cadera * paso()))
        giro = (cadera + pecho) / 2
        m.suma(n, 'spine', (1.5 * math.cos(2 * t - .4), -1.2 * math.sin(t), giro * paso(.15)))
        m.suma(n, 'chest', (1.5 * math.cos(2 * t - .9), -1.3 * math.sin(t), giro * paso(.3)))
        m.suma(n, 'neck', (-1.4 * math.cos(2 * t - .9), 0, -.45 * pecho * paso(.3)))
        m.suma(n, 'head', (-1.4 * math.cos(2 * t - .9), 0, -.45 * pecho * paso(.3)))
        for k, brazo in enumerate(('arm', 'arm2', 'arm3')):
            for l, s, a in (('L', 1, izquierdo), ('R', -1, derecho)):
                atras = .35 + k * 1.1  # los brazos de más abajo, un poco después, como las patas de una araña
                m.suma(n, f'{brazo}.{l}', (a * s * paso(atras), 0, 0))
                m.dobla(n, f'fore{brazo}.{l}', -.9 * a * s * paso(atras + .55))
                m.suma(n, f'hand{brazo[3:]}.{l}', (.4 * a * s * paso(atras + 1.), 0, 0))
    return m.termina(m.movidos(r'arm|forearm|hand|blade|neck|head'))


def golpe(cuerpo, base, tipo, desde='delante'):
    """El golpe empuja el pecho. La cabeza y los brazos se quedan donde estaban, dan el latigazo y vuelven; un pie sale hacia donde cae el cuerpo para sujetarlo."""
    k = GOLPE[tipo]
    detras = 'L' if cuerpo.X0['foot.L'][2] < cuerpo.X0['foot.R'][2] else 'R'
    if desde in ('izquierda', 'derecha'):
        s = 1 if desde == 'izquierda' else -1  # le dan por la izquierda: cae hacia su derecha
        sujeta = 'R' if s > 0 else 'L'
        impacto = {'mov': (-.12 * k * s, 0, -.06 * k), 'pelvis': (0, -8 * k * s, 6 * k * s), 'spine': (3 * k, -14 * k * s, 7 * k * s), 'chest': (4 * k, -18 * k * s, 9 * k * s)}
        aguanta = {'mov': (-.17 * k * s, 0, -.15 * k), 'pelvis': (3 * k, 5 * k * s, 3 * k * s), 'spine': (3 * k, 6 * k * s, 2 * k * s), 'chest': (4 * k, 8 * k * s, 0), f'pie{sujeta}': (-.24 * k * s, 0, 0, 0)}
    elif desde == 'atras':
        delante = 'L' if detras == 'R' else 'R'
        giro = 1 if delante == 'R' else -1
        impacto = {'mov': (0, -.13 * k, -.06 * k), 'pelvis': (9 * k, 0, 5 * k * giro), 'spine': (14 * k, 2 * k * giro, 5 * k * giro), 'chest': (19 * k, 3 * k * giro, 6 * k * giro)}
        aguanta = {'mov': (0, -.18 * k, -.17 * k), 'pelvis': (4 * k, 0, 3 * k * giro), 'spine': (-4 * k, 0, 2 * k * giro), 'chest': (-7 * k, 0, 0), f'pie{delante}': (0, -.24 * k, 0, 0)}
    else:
        giro = 1 if detras == 'L' else -1
        impacto = {'mov': (0, .11 * k, -.07 * k), 'pelvis': (-7 * k, 0, 7 * k * giro), 'spine': (-11 * k, 3 * k * giro, 6 * k * giro), 'chest': (-15 * k, 4 * k * giro, 8 * k * giro)}
        aguanta = {'mov': (0, .15 * k, -.16 * k), 'pelvis': (5 * k, 0, 4 * k * giro), 'spine': (5 * k, 0, 2 * k * giro), 'chest': (7 * k, 0, 0), f'pie{detras}': (0, .20 * k, 0, 0)}
    q = base['golpe_giros'].astype(float)
    huesos = [str(h) for h in base['huesos']]
    alas = [h for h in huesos if h.startswith(('wing', 'elytron'))]
    abiertas = {h: max((g[huesos.index(h)] for g in q), key=lambda g: -abs(g[3])) for h in alas}
    N = 14
    giros, cadera, puestas = cuerpo.anima([(0, {}, ''), (3, impacto, 'golpe'), (7, aguanta, 'suave'), (N, {}, 'suave')], sueltas=SUELTAS_GOLPE)
    for h in alas:  # las alas se abren de golpe para recuperar el equilibrio
        p = cuerpo.g.padre[h]
        for f in range(N + 1):
            cuanto = .7 * math.sin(math.pi * min(1, f / N) ** .55) ** 2
            G, Gp = puestas[f][0][h], puestas[f][0][p]
            D = a_matriz(entre(QUIETO, abiertas[h] if abiertas[h][3] >= 0 else -abiertas[h], cuanto))
            Ap = Gp @ cuerpo.R0[p].T
            c = a_cuaternion(Gp.T @ (Ap @ D @ Ap.T @ G))
            giros[h][f] = -c if f and giros[h][f - 1] @ c < 0 else c
    return giros, cadera, puestas


def habilidad(cuerpo, base, tipo):
    m = Movimiento(cuerpo, base, 'habilidad')
    return m.termina(m.movidos(r'arm|forearm|hand|neck|head|ant|forcipula'), False)


def escribe(tipo):
    ruta = ruta_de(tipo)
    glb = Glb(ruta)
    cuerpo = Cuerpo(glb)
    base = np.load(os.path.join(BASE, tipo + '.npz'))
    todas = {h.__name__: h for h in (esperar, andar, golpe, habilidad)}
    for lado in ('atras', 'izquierda', 'derecha'):
        todas['golpe_' + lado] = partial(golpe, desde=lado)
    for nombre, hace in todas.items():
        if nombre.split('_')[0] + '_giros' not in base:
            continue
        cuerpo.falta = 0.
        giros, cadera, puestas = hace(cuerpo, base, tipo)
        glb.pon_animacion(nombre, giros, cadera)
        print(f'{tipo}, {nombre}: {len(cadera) - 1} fotogramas; bajo el suelo {min(cuerpo.suelo(puestas))}; al pie le falta {max(0, cuerpo.falta):.2f}')
    glb.guarda(ruta)


if __name__ == '__main__':
    for tipo in ATAQUES:
        if len(sys.argv) < 2 or tipo in sys.argv[1:]:
            escribe(tipo)
