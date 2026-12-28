"""Cambia una animación de un .glb sin tocar malla, texturas ni las demás animaciones. Solo necesita numpy.

Ejes de las poses, los mismos que en Blender: +x = izquierda de la criatura, -y = delante, +z = arriba.
Cada pose es un diccionario con lo que cambia respecto a la guardia (el primer fotograma de "atacar"):
  hueso: (x, y, z)      grados que gira arrastrado por su padre. +x inclina hacia delante, +y hacia su izquierda, +z gira a su izquierda
  hueso: hacia(x, y, z) apunta el hueso a esa dirección del mundo; `giro` lo retuerce sobre sí mismo
  "mov": (x, y, z)      desplaza la cadera. Las criaturas miden unas 2 unidades
  "pieL", "pieR": (x, y, z, talon)  desplaza el pie. Sin esto se queda clavado donde estaba
  "aire": 1             las piernas no buscan el suelo: se mueven con sus propios huesos
  "suelta": "R"         lo mismo, pero solo esa pierna
"""
import json
import math
import struct
from collections import namedtuple

import numpy as np

FPS = 30
Hacia = namedtuple('Hacia', 'd giro')
A_GLB = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)  # de los ejes de las poses a los del archivo


def hacia(x, y, z, giro=0.):
    return Hacia(unidad(np.array([x, y, z], float)), giro)


def unidad(v):
    return v / np.linalg.norm(v)


def eje_angulo(eje, grados):
    x, y, z = unidad(np.asarray(eje, float))
    a = math.radians(grados)
    K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + math.sin(a) * K + (1 - math.cos(a)) * K @ K


def euler(g):
    return eje_angulo((0, 0, 1), g[2]) @ eje_angulo((0, 1, 0), g[1]) @ eje_angulo((1, 0, 0), g[0])


def giro_minimo(a, b):
    a, b = unidad(a), unidad(b)
    eje = np.cross(a, b)
    s = np.linalg.norm(eje)
    if s < 1e-6:
        return np.eye(3) if a @ b > 0 else eje_angulo(np.cross(a, [1, 0, 0]) + np.cross(a, [0, 1, 0]), 180)
    return eje_angulo(eje, math.degrees(math.atan2(s, a @ b)))


def a_cuaternion(R):
    w, v = np.linalg.eigh(np.array([
        [R[0, 0] - R[1, 1] - R[2, 2], 0, 0, 0],
        [R[0, 1] + R[1, 0], R[1, 1] - R[0, 0] - R[2, 2], 0, 0],
        [R[0, 2] + R[2, 0], R[1, 2] + R[2, 1], R[2, 2] - R[0, 0] - R[1, 1], 0],
        [R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1], R[0, 0] + R[1, 1] + R[2, 2]]]) / 3)
    q = v[:, np.argmax(w)]
    return q if q[3] >= 0 else -q


def a_matriz(q):
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def entre(a, b, t):
    c = a @ b
    if c < 0:
        b, c = -b, -c
    if c > .9995:
        return unidad(a + (b - a) * t)
    o = math.acos(c)
    return (math.sin((1 - t) * o) * a + math.sin(t * o) * b) / math.sin(o)


RITMO = {'suave': lambda t: t * t * (3 - 2 * t), 'golpe': lambda t: t ** 2.2, 'freno': lambda t: 1 - (1 - t) ** 2.2, 'recta': lambda t: t}


class Glb:
    def __init__(self, ruta):
        b = open(ruta, 'rb').read()
        n = struct.unpack('<I', b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        self.bin = b[28 + n:]
        self.nodos = self.j['nodes']
        padre = {c: i for i, x in enumerate(self.nodos) for c in x.get('children', [])}
        self.huesos = self.j['skins'][0]['joints']
        self.nombre = {i: self.nodos[i]['name'] for i in self.huesos}
        self.num = {v: k for k, v in self.nombre.items()}
        self.padre = {self.nombre[i]: self.nombre.get(padre.get(i)) for i in self.huesos}
        self.orden = []
        while len(self.orden) < len(self.huesos):
            self.orden += [h for h in self.padre if h not in self.orden and (self.padre[h] is None or self.padre[h] in self.orden)]

    def lee(self, n):
        a = self.j['accessors'][n]
        v = self.j['bufferViews'][a['bufferView']]
        tipo = {5126: '<f4', 5123: '<u2', 5121: 'u1', 5125: '<u4'}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
        ini = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        ancho = np.dtype(tipo).itemsize * k
        paso = v.get('byteStride', ancho)
        crudo = np.frombuffer(self.bin, 'u1', count=paso * (a['count'] - 1) + ancho, offset=ini)
        filas = np.lib.stride_tricks.as_strided(crudo, (a['count'], ancho), (paso, 1))
        return np.frombuffer(filas.tobytes(), tipo).reshape(a['count'], k)

    def animacion(self, nombre):
        return next(a for a in self.j['animations'] if a['name'] == nombre)

    def guardia(self):
        """Posición y giro locales de cada hueso en el primer fotograma de "atacar"."""
        pos = {h: np.array(self.nodos[i].get('translation', [0, 0, 0]), float) for h, i in self.num.items()}
        rot = {h: np.array(self.nodos[i].get('rotation', [0, 0, 0, 1]), float) for h, i in self.num.items()}
        a = self.animacion('atacar')
        for c in a['channels']:
            h = self.nombre[c['target']['node']]
            v = self.lee(a['samplers'][c['sampler']]['output'])[0].astype(float)
            if c['target']['path'] == 'translation':
                pos[h] = v
            elif c['target']['path'] == 'rotation':
                rot[h] = v
        return pos, rot

    def pon_ataque(self, nombre, giros, cadera):
        """Cambia esa animación o la crea. giros: hueso -> [fotogramas, 4]; cadera: [fotogramas, 3]."""
        molde = self.animacion('atacar')
        a = {'name': nombre, 'channels': [{'target': dict(c['target']), 'sampler': c['sampler']} for c in molde['channels']], 'samplers': molde['samplers']}
        otras = [x for x in self.j['animations'] if x['name'] != nombre]
        lugar = next((k for k, x in enumerate(self.j['animations']) if x['name'] == nombre), len(otras))
        self.j['animations'] = otras[:lugar] + [a] + otras[lugar:]
        N = len(cadera)
        extra = bytearray()

        def nuevo(datos, tipo):
            datos = np.asarray(datos, '<f4')
            v = {'buffer': 0, 'byteOffset': len(self.bin) + len(extra), 'byteLength': datos.nbytes}
            extra.extend(datos.tobytes())
            self.j['bufferViews'].append(v)
            acc = {'bufferView': len(self.j['bufferViews']) - 1, 'componentType': 5126, 'count': len(datos), 'type': tipo}
            if tipo == 'SCALAR':
                acc.update(min=[float(datos.min())], max=[float(datos.max())])
            self.j['accessors'].append(acc)
            return len(self.j['accessors']) - 1

        tiempos, uno = nuevo(np.arange(N) / FPS, 'SCALAR'), nuevo([0.], 'SCALAR')
        muestras = []
        for c in a['channels']:
            h, camino = self.nombre[c['target']['node']], c['target']['path']
            viejo = a['samplers'][c['sampler']]
            if camino == 'rotation':
                m = {'input': tiempos, 'output': nuevo(giros[h], 'VEC4'), 'interpolation': 'LINEAR'}
            elif camino == 'translation' and h == 'pelvis':
                m = {'input': tiempos, 'output': nuevo(cadera, 'VEC3'), 'interpolation': 'LINEAR'}
            else:
                m = {'input': uno, 'output': nuevo(self.lee(viejo['output'])[:1], 'VEC3'), 'interpolation': 'STEP'}
            muestras.append(m)
        for k, c in enumerate(a['channels']):
            c['sampler'] = k
        a['samplers'] = muestras
        self.bin = bytes(self.bin) + bytes(extra)

    def guarda(self, ruta):
        """Escribe el archivo sin los datos que ya no usa nadie."""
        j = self.j
        usados = {s[k] for a in j['animations'] for s in a['samplers'] for k in ('input', 'output')}
        for m in j['meshes']:
            for p in m['primitives']:
                usados |= set(p['attributes'].values()) | {p['indices']}
                for t in p.get('targets', []):
                    usados |= set(t.values())
        usados |= {s['inverseBindMatrices'] for s in j['skins']}
        acc = {v: k for k, v in enumerate(sorted(usados))}
        for a in j['animations']:
            for s in a['samplers']:
                s['input'], s['output'] = acc[s['input']], acc[s['output']]
        for m in j['meshes']:
            for p in m['primitives']:
                p['attributes'] = {k: acc[v] for k, v in p['attributes'].items()}
                p['indices'] = acc[p['indices']]
                p.update({'targets': [{k: acc[v] for k, v in t.items()} for t in p['targets']]} if 'targets' in p else {})
        for s in j['skins']:
            s['inverseBindMatrices'] = acc[s['inverseBindMatrices']]
        j['accessors'] = [j['accessors'][v] for v in sorted(usados)]
        vistas = {a['bufferView'] for a in j['accessors']} | {i['bufferView'] for i in j.get('images', []) if 'bufferView' in i}
        nueva, datos = {}, bytearray()
        for k, v in enumerate(sorted(vistas)):
            nueva[v] = k
            b = j['bufferViews'][v]
            o = b.get('byteOffset', 0)
            trozo = self.bin[o:o + b['byteLength']]
            b['byteOffset'] = len(datos)
            datos.extend(trozo + b'\0' * (-len(trozo) % 4))
        for x in j['accessors'] + [i for i in j.get('images', []) if 'bufferView' in i]:
            x['bufferView'] = nueva[x['bufferView']]
        j['bufferViews'] = [j['bufferViews'][v] for v in sorted(vistas)]
        j['buffers'] = [{'byteLength': len(datos)}]
        t = json.dumps(j, separators=(',', ':')).encode()
        t += b' ' * (-len(t) % 4)
        with open(ruta, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(datos)))
            f.write(struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(datos), 0x004E4942) + datos)


class Cuerpo:
    """El esqueleto en guardia, y cómo se coloca en una pose."""

    def __init__(self, glb):
        self.g = glb
        self.pos, self.rot = glb.guardia()
        self.R0, self.X0 = {}, {}
        for h in glb.orden:
            p = glb.padre[h]
            R = a_matriz(self.rot[h])
            self.R0[h] = R if p is None else self.R0[p] @ R
            self.X0[h] = self.pos[h] if p is None else self.X0[p] + self.R0[p] @ self.pos[h]
        self.tobillo = 'tarsus' if 'tarsus.L' in glb.num else 'foot'
        self.punta = {}
        for l in 'LR':
            p = self.R0['foot.' + l][:, 1] * [1, 0, 1]
            self.punta[l] = unidad(p) * .22 - [0, self.X0['foot.' + l][1], 0]
        self.falta = 0.

    def giros_de(self, pose):
        """De una pose a cuánto gira cada hueso respecto a su padre, en los ejes del archivo."""
        A, o = {}, {}
        for h in self.g.orden:
            p = self.g.padre[h]
            Ap = np.eye(3) if p is None else A[p]
            v = pose.get(h)
            if v is None:
                D = np.eye(3)
            elif isinstance(v, Hacia):
                d = A_GLB @ v.d
                D = Ap.T @ eje_angulo(d, v.giro) @ giro_minimo(Ap @ self.R0[h][:, 1], d) @ Ap
            else:
                D = A_GLB @ euler(v) @ A_GLB.T
            A[h] = Ap @ D
            o[h] = a_cuaternion(D)
        return o

    def coloca(self, giros, mov, pies, aire):
        """Giro y posición globales de cada hueso. aire: por pierna, 0 = pie en su sitio, 1 = suelta."""
        A, X = {}, {}
        for h in self.g.orden:
            p = self.g.padre[h]
            Ap = np.eye(3) if p is None else A[p]
            X[h] = self.pos[h] if p is None else X[p] + Ap @ self.R0[p] @ self.pos[h]
            if h == 'pelvis':
                X[h] = X[h] + A_GLB @ mov
            A[h] = Ap @ a_matriz(giros[h])
        for l in 'LR':
            if aire[l] >= 1:
                continue
            m, r, t, pie = 'thigh.' + l, 'shin.' + l, self.tobillo + '.' + l, 'foot.' + l
            dx, dy, dz, talon = pies[l]
            l1, l2 = np.linalg.norm(self.X0[r] - self.X0[m]), np.linalg.norm(self.X0[t] - self.X0[r])
            F = self.X0[pie] + A_GLB @ np.array([dx, dy, dz])
            for extra in range(0, 66, 3):  # si no llega, despega el talón
                T = A_GLB @ eje_angulo((1, 0, 0), talon + extra) @ A_GLB.T
                punta = np.zeros(3) if t != pie else self.punta[l]  # sin tarso, el pie entero gira sobre la punta
                O = F + punta + T @ (self.X0[t] - self.X0[pie] - punta)
                d = np.linalg.norm(O - X[m])
                if d <= (l1 + l2) * .995:
                    break
            self.falta = max(self.falta, d - (l1 + l2))
            d = min(d, (l1 + l2) * .999)
            u = unidad(O - X[m])
            medio = self.X0[r] - (self.X0[m] + self.X0[t]) / 2
            polo = A['pelvis'] @ medio
            polo = unidad(polo - u * (polo @ u))
            c = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
            rodilla = X[m] + u * l1 * c + polo * l1 * math.sqrt(max(0, 1 - c * c))
            final = X[m] + u * d
            nuevo = {m: giro_minimo(self.X0[r] - self.X0[m], rodilla - X[m]), r: giro_minimo(self.X0[t] - self.X0[r], final - rodilla)}
            nuevo[t] = T
            nuevo[pie] = np.eye(3) if t != pie else T
            for h, G in nuevo.items():
                if aire[l] > 0:
                    G = a_matriz(entre(a_cuaternion(G), a_cuaternion(A[h]), aire[l]))
                A[h] = G
        for h in self.g.orden:
            p = self.g.padre[h]
            if p is not None and h != 'pelvis':
                X[h] = X[p] + A[p] @ self.R0[p] @ self.pos[h]
        return {h: A[h] @ self.R0[h] for h in A}, X

    def anima(self, claves, retraso=None, extra=None):
        """claves: [(fotograma, pose, ritmo)]. retraso: hueso -> fotogramas que va por detrás. extra: f -> pose que se suma."""
        retraso = retraso or {}
        lista = [(f, self.giros_de(p), p, r) for f, p, r in claves]
        N = claves[-1][0]

        def tramo(f):
            for a, b in zip(lista, lista[1:]):
                if f <= b[0]:
                    return a, b, RITMO[b[3]](max(0., f - a[0]) / (b[0] - a[0]))
            return lista[-1], lista[-1], 1.

        giros, cadera, puestas = {h: [] for h in self.g.orden}, [], []
        for f in range(N + 1):
            q = {}
            for h in self.g.orden:
                g = f if f in (0, N) else f - retraso.get(h, 0) * min(1, (N - f) / 4)
                a, b, t = tramo(max(0, g))
                q[h] = entre(a[1][h], b[1][h], t)
            if extra:
                for h, e in extra(f).items():
                    q[h] = a_cuaternion(a_matriz(q[h]) @ (A_GLB @ euler(e) @ A_GLB.T))
            a, b, t = tramo(f)
            mezcla = lambda k, cero: np.array(a[2].get(k, cero), float) * (1 - t) + np.array(b[2].get(k, cero), float) * t
            suelta = lambda p, l: float(p.get('suelta') == l or p.get('aire', 0))
            G, X = self.coloca(q, mezcla('mov', (0, 0, 0)), {l: mezcla('pie' + l, (0, 0, 0, 0)) for l in 'LR'}, {l: suelta(a[2], l) * (1 - t) + suelta(b[2], l) * t for l in 'LR'})
            puestas.append((G, X))
            for h in self.g.orden:
                p = self.g.padre[h]
                c = a_cuaternion(G[h] if p is None else G[p].T @ G[h])
                giros[h].append(-c if giros[h] and giros[h][-1] @ c < 0 else c)
            p = self.g.padre['pelvis']
            cadera.append(G[p].T @ (X['pelvis'] - X[p]))
        return giros, np.array(cadera), puestas

    def suelo(self, puestas):
        """Lo más bajo del cuerpo en cada fotograma, sin contar las alas. Debe quedar cerca de 0."""
        j = self.g.j
        inv = self.g.lee(j['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        P, J, W = [], [], []
        for m in j['meshes']:
            for p in m['primitives']:
                a = p['attributes']
                P.append(self.g.lee(a['POSITION'])), J.append(self.g.lee(a['JOINTS_0'])), W.append(self.g.lee(a['WEIGHTS_0']))
        P, J, W = np.vstack(P), np.vstack(J), np.vstack(W)
        k = J[np.arange(len(J)), W.argmax(1)]
        nombres = [self.g.nombre[i] for i in self.g.huesos]
        quita = np.array([n.startswith(('wing', 'elytron')) for n in nombres])[k]
        P, k = np.c_[P, np.ones(len(P))][~quita], k[~quita]
        bajo = []
        for G, X in puestas:
            M = np.array([np.r_[np.c_[G[n], X[n]], [[0, 0, 0, 1]]] for n in nombres]) @ inv
            y = np.einsum('ij,ij->i', M[k, 1, :], P)
            i = y.argmin()
            bajo.append((round(float(y[i]), 2), nombres[k[i]]))
        return bajo
