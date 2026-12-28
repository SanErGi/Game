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

from articulaciones import BISAGRAS, CADENA, LIMITES, SUELTAS, busca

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

    def pon_animacion(self, nombre, giros, cadera):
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


def a_vector(R):
    """Eje por ángulo, en radianes."""
    q = a_cuaternion(R)
    n = np.linalg.norm(q[:3])
    return np.zeros(3) if n < 1e-9 else q[:3] / n * 2 * math.atan2(n, q[3])


def de_vector(v):
    a = np.linalg.norm(v)
    return np.eye(3) if a < 1e-9 else eje_angulo(v, math.degrees(a))


def recorta(R, tope):
    """El mismo giro, sin pasar de `tope` grados. Cerca del tope frena poco a poco."""
    v = a_vector(R)
    a = math.degrees(np.linalg.norm(v))
    blando = .75 * tope
    if a <= blando:
        return R
    return de_vector(v / a * (blando + (tope - blando) * math.tanh((a - blando) / (tope - blando))))


def marco(u, n):
    """Base con el hueso a lo largo de u y el eje de la bisagra en n."""
    n = unidad(n - u * (n @ u))
    return np.c_[u, n, np.cross(u, n)]


class Curva:
    """Pasa por todas las claves sin pararse en las de paso. Donde el valor da la vuelta, se detiene.

    Un tramo 'golpe' llega al final con toda su velocidad; el choque la frena, pero no del todo, y por eso se pasa un poco."""

    def __init__(self, f, v, ritmos):
        f, v = np.array(f, float), np.array(v, float)
        dt = np.diff(f)[:, None]
        s = np.diff(v, axis=0) / dt
        entra, sale = np.zeros_like(v), np.zeros_like(v)
        for i in range(1, len(f) - 1):
            a, b = s[i - 1], s[i]
            w1, w2 = 2 * dt[i] + dt[i - 1], dt[i] + 2 * dt[i - 1]
            with np.errstate(divide='ignore', invalid='ignore'):
                m = np.where(a * b > 0, (w1 + w2) / (w1 / a + w2 / b), 0.)
            entra[i] = sale[i] = np.nan_to_num(m)
            if ritmos[i] == 'golpe':
                entra[i] = 1.8 * a
                sale[i] = np.where(a * b > 0, m, .45 * a)
        self.f, self.v, self.entra, self.sale = f, v, entra, sale

    def __call__(self, x):
        f = self.f
        i = int(np.clip(np.searchsorted(f, x, 'right') - 1, 0, len(f) - 2))
        d = f[i + 1] - f[i]
        t = min(1., max(0., (x - f[i]) / d))
        return ((1 + 2 * t) * (1 - t) ** 2 * self.v[i] + t * (1 - t) ** 2 * d * self.sale[i]
                + t * t * (3 - 2 * t) * self.v[i + 1] - t * t * (1 - t) * d * self.entra[i + 1])


class Cuerpo:
    """El esqueleto en guardia, y cómo se coloca en una pose sin forzar ninguna articulación."""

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
        self.malla = self.lee_malla()
        self.punta = {l: self.busca_punta('foot.' + l) for l in 'LR'}
        self.bisagra = {}  # hueso de abajo: (el de arriba, eje en guardia, dirección de cada uno, mínimo, máximo, giro)
        for a, b, c, menor, mayor, giro in BISAGRAS:
            for l in 'LR':
                extremo = next((x + '.' + l for x in c.split('|') if x + '.' + l in glb.num), None)
                a_, b_ = f'{a}.{l}', f'{b}.{l}'
                if a_ in glb.num and extremo:
                    u, v = unidad(self.X0[b_] - self.X0[a_]), unidad(self.X0[extremo] - self.X0[b_])
                    self.bisagra[b_] = (a_, unidad(np.cross(u, v)), u, v, menor, mayor, giro)
        self.arriba = {v[0]: k for k, v in self.bisagra.items()}
        self.falta, self.desvio = 0., {}
        self.colas = self.busca_colas()

    def lee_malla(self):
        """Cada vértice con el hueso que más pesa en él, sin las alas."""
        P, J, W = [], [], []
        for m in self.g.j['meshes']:
            for p in m['primitives']:
                a = p['attributes']
                P.append(self.g.lee(a['POSITION'])), J.append(self.g.lee(a['JOINTS_0'])), W.append(self.g.lee(a['WEIGHTS_0']))
        P, J, W = np.vstack(P), np.vstack(J), np.vstack(W)
        k = J[np.arange(len(J)), W.argmax(1)]
        inv = self.g.lee(self.g.j['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        o = {}
        for n, i in enumerate(self.g.huesos):
            h = self.g.nombre[i]
            v = P[k == n]
            if len(v) and not h.startswith(('wing', 'elytron')):
                o[h] = (np.c_[v, np.ones(len(v))] @ inv[n].T)[:, :3]
        return o

    def busca_punta(self, pie):
        """Del origen del pie al punto sobre el que rueda al levantar el talón: lo más adelantado de la planta."""
        v = self.malla[pie] @ self.R0[pie].T
        planta = v[v[:, 1] < v[:, 1].min() + .04]
        p = unidad(self.R0[pie][:, 1] * [1, 0, 1])
        return planta[(planta @ p).argmax()] * [1, 1, 1]

    def busca_colas(self):
        """Huesos que arrastran por detrás y no deben entrar en el suelo: (hueso, sus puntos con los de sus patas, holgura en guardia)."""
        o = []
        for h in self.g.orden:
            if h.startswith(('tail', 'cola', 'gaster', 'abdomen', 'ab')) and h in self.malla:
                puntos = [self.malla[h]]
                for b in self.g.orden:
                    if self.g.padre[b] == h and b.startswith(('pc', 'pata')) and b in self.malla:
                        puntos.append((self.malla[b] @ self.R0[b].T + self.X0[b] - self.X0[h]) @ self.R0[h])
                puntos = np.vstack(puntos)
                o.append((h, puntos, min(0, float((puntos @ self.R0[h].T)[:, 1].min() + self.X0[h][1]))))
        return o

    def giros_de(self, pose):
        """De una pose a cuánto gira cada hueso respecto a su padre, en los ejes del archivo y dentro de sus límites."""
        A, o = {}, {}
        for h in self.g.orden:
            p = self.g.padre[h]
            Ap = np.eye(3) if p is None else A[p]
            v = pose.get(h)
            abajo = self.arriba.get(h)
            if h in self.bisagra and isinstance(v, Hacia):
                D = self.dobla(h, Ap, A_GLB @ v.d)
            elif v is None:
                D = np.eye(3)
            elif isinstance(v, Hacia):
                d = A_GLB @ v.d
                D = Ap.T @ eje_angulo(d, v.giro) @ giro_minimo(Ap @ self.R0[h][:, 1], d) @ Ap
                if abajo and isinstance(pose.get(abajo), Hacia):
                    D = Ap.T @ self.gira_hombro(abajo, Ap @ D, A_GLB @ pose[abajo].d)
            else:
                D = A_GLB @ euler(v) @ A_GLB.T
            tope = busca(LIMITES, h)
            if tope:
                D = recorta(D, tope)
            A[h] = Ap @ D
            o[h] = a_cuaternion(D)
        return o

    def gira_hombro(self, abajo, A, f):
        """Gira el hueso de arriba sobre sí mismo hasta que el de abajo pueda apuntar a f doblando solo la bisagra."""
        _, eje, u0, _, _, _, giro = self.bisagra[abajo]
        u, n = A @ u0, A @ eje
        quiere = np.cross(u, f)
        s = np.linalg.norm(quiere)
        if s < .08:
            return A
        a = math.degrees(math.atan2(np.cross(n, quiere / s) @ u, n @ quiere / s))
        a *= min(1., (s - .08) / .3)  # casi estirado no hay un plano claro
        return eje_angulo(u, max(-giro, min(giro, a))) @ A

    def dobla(self, h, Ap, f):
        """Flexión de la bisagra que más acerca el hueso a f."""
        _, eje, u0, v0, menor, mayor, _ = self.bisagra[h]
        l = Ap.T @ f
        plano = l - eje * (l @ eje)
        ang = lambda v: math.degrees(math.atan2(np.cross(u0, v) @ eje, u0 @ v))
        a = ang(plano) if np.linalg.norm(plano) > .05 else ang(v0)
        a = max(menor, min(mayor, a if a > -120 else a + 360))
        D = eje_angulo(eje, a - ang(v0))
        self.desvio[h] = max(self.desvio.get(h, 0), math.degrees(math.acos(np.clip((D @ v0) @ l, -1, 1))))
        return D

    def endereza(self, giros):
        """Pasa al hombro lo que los codos giran fuera de su bisagra. Cambia `giros`."""
        A = {}
        for h in self.g.orden:
            p = self.g.padre[h]
            Ap = np.eye(3) if p is None else A[p]
            A[h] = Ap @ a_matriz(giros[h])
            b = self.arriba.get(h)
            if b and h.startswith('arm'):
                Ab = A[h] @ a_matriz(giros[b])
                f = Ab @ self.bisagra[b][3]
                A[h] = self.gira_hombro(b, A[h], f)
                giros[h] = a_cuaternion(Ap.T @ A[h])
                giros[b] = a_cuaternion(self.dobla(b, A[h], f))
                mano = next(x for x in self.g.orden if self.g.padre[x] == b and x.startswith(('hand', 'blade')))
                giros[mano] = a_cuaternion(recorta((A[h] @ a_matriz(giros[b])).T @ Ab @ a_matriz(giros[mano]), busca(LIMITES, mano)))

    def coloca(self, giros, mov, pies, aire):
        """Giro y posición globales de cada hueso. aire: por pierna, 0 = pie en su sitio, 1 = suelta.

        pies: por pierna, (x, y, z, talón) o (posición del tobillo, giro del tobillo, giro del pie) en los ejes del archivo."""
        A = {}
        for h in self.g.orden:
            p = self.g.padre[h]
            A[h] = (np.eye(3) if p is None else A[p]) @ a_matriz(giros[h])
        X = self.sitios(A, mov)
        for l in 'LR':
            if aire[l] >= 1:
                continue
            m, r, t, pie = 'thigh.' + l, 'shin.' + l, self.tobillo + '.' + l, 'foot.' + l
            l1, l2 = np.linalg.norm(self.X0[r] - self.X0[m]), np.linalg.norm(self.X0[t] - self.X0[r])
            if len(pies[l]) == 3:
                O, T, Tpie = pies[l]
            else:
                dx, dy, dz, talon = pies[l]
                F = self.X0[pie] + A_GLB @ np.array([dx, dy, dz])
                punta = self.punta[l]
                for extra in range(0, 66 if aire[l] == 0 else 24, 2):  # si no llega, despega el talón
                    T = A_GLB @ eje_angulo((1, 0, 0), talon + extra) @ A_GLB.T
                    O = F + punta + T @ (self.X0[t] - self.X0[pie] - punta)
                    if np.linalg.norm(O - X[m]) <= (l1 + l2) * .99:
                        break
                Tpie = T if t == pie else np.eye(3)
            d = np.linalg.norm(O - X[m])
            self.falta = max(self.falta, (d - (l1 + l2)) * (1 - aire[l]))
            if d > l1 + l2:  # no llega: el pie se queda en el aire, pero nunca por debajo del suelo
                P = X[m] + (O - X[m]) * (l1 + l2) * .995 / d
                tobillo_a_pie = np.zeros(3) if t == pie else T @ (self.X0[pie] - self.X0[t])
                hondo = -.005 - (self.malla[pie] @ (Tpie @ self.R0[pie]).T)[:, 1].min() - (P + tobillo_a_pie)[1]
                if hondo > 0:
                    O = P + [0, hondo, 0]
                    d = np.linalg.norm(O - X[m])
            d = min(d, (l1 + l2) * .995)
            u = unidad(O - X[m])
            _, eje, u0, v0, *_ = self.bisagra[r]
            medio = self.X0[r] - (self.X0[m] + self.X0[t]) / 2
            polo = A['pelvis'] @ medio
            polo = unidad(polo - u * (polo @ u))
            c = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
            rodilla = X[m] + u * l1 * c + polo * l1 * math.sqrt(max(0, 1 - c * c))
            final = X[m] + u * d
            n = np.cross(rodilla - X[m], final - rodilla)
            nuevo = {m: marco(unidad(rodilla - X[m]), n) @ marco(u0, eje).T, r: marco(unidad(final - rodilla), n) @ marco(v0, eje).T}
            nuevo[t] = T
            nuevo[pie] = Tpie
            for h, G in nuevo.items():
                A[h] = a_matriz(entre(a_cuaternion(G), a_cuaternion(A[h]), aire[l])) if aire[l] > 0 else G
        X = self.sitios(A, mov)
        return {h: A[h] @ self.R0[h] for h in A}, X

    def sitios(self, A, mov):
        X = {}
        for h in self.g.orden:
            p = self.g.padre[h]
            X[h] = self.pos[h] if p is None else X[p] + A[p] @ self.R0[p] @ self.pos[h]
            if h == 'pelvis':
                X[h] = X[h] + A_GLB @ np.asarray(mov, float)
        return X

    def anima(self, claves, retraso=None, extra=None, sueltas=SUELTAS):
        """claves: [(fotograma, pose, ritmo)]. retraso: hueso -> fotogramas que va por detrás. extra: f -> giros y pies que se suman."""
        retraso = retraso or {}
        N = claves[-1][0]
        F, ritmos = [c[0] for c in claves], [c[2] for c in claves]
        lista = [self.giros_de(c[1]) for c in claves]
        curvas = {}
        for h in self.g.orden:
            q = [lista[0][h]]
            for g in lista[1:]:
                q.append(-g[h] if g[h] @ q[-1] < 0 else g[h])
            curvas[h] = Curva(F, q, ritmos)
        suelta = lambda p, l: float(p.get('suelta') == l or p.get('aire', 0))
        numeros = lambda saca: Curva(F, [np.atleast_1d(np.array(saca(c[1]), float)) for c in claves], ritmos)
        mov = numeros(lambda p: p.get('mov', (0, 0, 0)))
        pie = {l: numeros(lambda p: p.get('pie' + l, (0, 0, 0, 0))) for l in 'LR'}
        aire = {l: numeros(lambda p: suelta(p, l)) for l in 'LR'}

        def paso(l, f):
            """Un pie que cambia de sitio se levanta por el camino."""
            v = pie[l](f).copy()
            for (a, p, _), (b, o, _) in zip(claves, claves[1:]):
                if a < f < b:
                    lejos = np.linalg.norm(np.subtract(o.get('pie' + l, (0,) * 4), p.get('pie' + l, (0,) * 4))[:2])
                    v[2] += .35 * min(.5, lejos) * math.sin(math.pi * (f - a) / (b - a))
            return v

        giros, movs, pies, aires = [], [], [], []
        for f in range(N + 1):
            borde = min(1, f / 3, (N - f) / 4)
            q = {}
            for h in self.g.orden:
                v = unidad(curvas[h](f + (busca(CADENA, h, 0.) - retraso.get(h, 0)) * borde))
                q[h] = a_cuaternion(a_matriz(v))
            suma = dict(extra(f)) if extra else {}
            anda = {l: np.array(suma.pop('pie' + l, (0, 0, 0, 0)), float) for l in 'LR'}
            for h, e in suma.items():
                q[h] = a_cuaternion(a_matriz(q[h]) @ (A_GLB @ euler(e) @ A_GLB.T))
            giros.append(q)
            movs.append(mov(f + borde))
            pies.append({l: paso(l, f) + anda[l] for l in 'LR'})
            aires.append({l: min(1., max(0., float(aire[l](f)[0]))) for l in 'LR'})
        movidos = {h for _, p, _ in claves for h in p} | {h for f in range(N + 1) for h in (extra(f) if extra else {})} - {'pieL', 'pieR'}
        return self.termina(giros, movs, pies, aires, movidos, sueltas=sueltas)

    def termina(self, giros, movs, pies, aires, movidos=(), bucle=False, sueltas=SUELTAS):
        """Añade la inercia de lo que nadie mueve, saca del suelo lo que se hunda y devuelve las pistas de la animación."""
        N = len(giros) - 1
        puestas = [self.coloca(*x) for x in zip(giros, movs, pies, aires)]
        self.inercia(puestas, giros, movidos, bucle, sueltas)
        # Si una pierna no llega al suelo ni de puntillas, el cuerpo se agacha.
        baja = np.zeros(N + 1)
        for _ in range(5):
            corto = np.zeros(N + 1)
            for n in range(N + 1):
                self.falta = 0.
                puestas[n] = self.coloca(giros[n], np.asarray(movs[n], float) - [0, 0, baja[n]], pies[n], {l: 0. if a < .02 else 1. for l, a in aires[n].items()})
                corto[n] = self.falta
            if corto.max() < .01:
                break
            corto = np.array([max(corto[max(0, n - 1):n + 2]) for n in range(N + 1)])
            baja = np.minimum(baja + 1.3 * np.convolve(np.pad(corto, 1, 'wrap' if bucle else 'edge'), [.25, .5, .25], 'valid'), .3)
            if not bucle:
                baja[0] = baja[-1] = 0
        movs = [np.asarray(m, float) - [0, 0, b] for m, b in zip(movs, baja)]
        self.falta = 0.
        puestas = [self.coloca(*x) for x in zip(giros, movs, pies, aires)]
        for n in range(N + 1):
            self.levanta_colas(puestas[n], giros[n])
            puestas[n] = self.coloca(giros[n], movs[n], pies[n], aires[n])
        # Si algo sigue bajo el suelo, sube la cadera. Suavizado, para que no se note el empujón.
        for _ in range(3):
            hondo = np.array([max(0., -.01 - b) for b, _ in self.suelo(puestas, True)])
            if hondo.max() < .01:
                break
            sube = np.array([max(hondo[max(0, n - 1):n + 2]) for n in range(N + 1)])
            sube = np.convolve(np.pad(sube, 1, 'edge'), [.25, .5, .25], 'valid')
            if bucle:
                sube[0] = sube[-1] = max(sube[0], sube[-1])
            else:
                sube[0] = sube[-1] = 0
            for n in range(N + 1):
                movs[n] = np.asarray(movs[n], float) + [0, 0, sube[n]]
                puestas[n] = self.coloca(giros[n], movs[n], pies[n], aires[n])
        pistas, cadera = {h: [] for h in self.g.orden}, []
        for G, X in puestas:
            for h in self.g.orden:
                p = self.g.padre[h]
                c = a_cuaternion(G[h] if p is None else G[p].T @ G[h])
                pistas[h].append(-c if pistas[h] and pistas[h][-1] @ c < 0 else c)
            p = self.g.padre['pelvis']
            cadera.append(G[p].T @ (X['pelvis'] - X[p]))
        return pistas, np.array(cadera), puestas

    def inercia(self, puestas, giros, movidos, bucle, sueltas):
        """Lo que va suelto sigue a su padre como con un muelle: se queda atrás al arrancar y se pasa al parar."""
        N = len(giros) - 1
        muelles = {h: busca(sueltas, h) for h in self.g.orden if h not in movidos and busca(sueltas, h)}
        if not muelles:
            return
        colgados = {h for h in self.g.orden if self.cuelga(h, muelles)}
        metas = [dict(q) for q in giros]
        A = {h: puestas[0][0][h] @ self.R0[h].T for h in self.g.orden}
        W = {h: np.zeros(3) for h in muelles}
        dobla, w_dobla, antes = {h: 0. for h in muelles}, {h: 0. for h in muelles}, {}
        trozos, vueltas = 6, 3 if bucle else 1
        dt = 1 / FPS / trozos
        for n in range(vueltas * N if bucle else N + 1):
            k = n % N if bucle else n
            final = 1. if bucle else min(1., (N - k) / 5)
            for h in self.g.orden:
                p = self.g.padre[h]
                if h not in muelles:
                    A[h] = A[p] @ a_matriz(metas[k][h]) if h in colgados else puestas[k][0][h] @ self.R0[h].T
                    continue
                hz, freno, tope = muelles[h]
                w = 2 * math.pi * hz
                meta = A[p] @ a_matriz(metas[k][h])
                if h in self.bisagra:  # un codo solo puede quedarse atrás doblándose o estirándose
                    eje = A[p] @ self.bisagra[h][1]
                    gira = a_vector(A[p] @ antes.get(h, A[p]).T) @ eje * FPS
                    antes[h] = A[p]
                    w_dobla[h] -= gira - antes.get(h + ' gira', gira)
                    antes[h + ' gira'] = gira
                    for _ in range(trozos):
                        w_dobla[h] += (-w * w * dobla[h] - 2 * freno * w * w_dobla[h]) * dt
                        dobla[h] += w_dobla[h] * dt
                    D = a_matriz(metas[k][h])
                    _, e, u, v, menor, mayor, _ = self.bisagra[h]
                    ahora = math.degrees(math.acos(np.clip(u @ D @ v, -1, 1)))
                    a = tope * math.tanh(math.degrees(dobla[h]) / tope) * final
                    A[h] = A[p] @ eje_angulo(e, max(menor - ahora, min(mayor - ahora, a))) @ D
                else:
                    for _ in range(trozos if n else 0):
                        W[h] = W[h] + (w * w * a_vector(meta @ A[h].T) - 2 * freno * w * W[h]) * dt
                        A[h] = de_vector(W[h] * dt) @ A[h]
                    A[h] = de_vector(a_vector(recorta(A[h] @ meta.T, tope)) * final) @ meta
                if not bucle or n >= (vueltas - 1) * N:
                    giros[k][h] = a_cuaternion(A[p].T @ A[h])
        if bucle:
            giros[N] = dict(giros[0])

    def cuelga(self, h, muelles):
        p = self.g.padre[h]
        while p is not None:
            if p in muelles:
                return True
            p = self.g.padre[p]
        return False

    def levanta_colas(self, puesta, giros):
        """Dobla hacia arriba la cola que entraría en el suelo, empezando por el anillo más cercano al cuerpo."""
        G, X = puesta[0], dict(puesta[1])
        A = {h: G[h] @ self.R0[h].T for h in G}
        for n, (h, puntos, holgura) in enumerate(self.colas):
            for _ in range(150):
                for c, _, _ in self.colas[:n + 1]:
                    p = self.g.padre[c]
                    X[c] = X[p] + A[p] @ self.R0[p] @ self.pos[c]
                    A[c] = A[p] @ a_matriz(giros[c])
                v = puntos @ (A[h] @ self.R0[h]).T + X[h]
                bajo = v[v[:, 1].argmin()]
                falta = holgura - .004 - bajo[1]
                if falta <= 0:
                    break
                # Dobla el anillo que tenga brazo de palanca: él mismo o, si no, el anterior.
                quien = next((c for c in [h] + [x[0] for x in self.colas[:n][::-1]] if np.linalg.norm((bajo - X[c]) * [1, 0, 1]) > max(.12, min(.6, 2 * falta))), None)
                if quien is None:
                    break
                brazo = (bajo - X[quien]) * [1, 0, 1]
                R = eje_angulo(np.cross(brazo, [0, 1, 0]), min(4., math.degrees(falta / np.linalg.norm(brazo)) + .1))
                giros[quien] = a_cuaternion(A[self.g.padre[quien]].T @ R @ A[quien])
        # Las patitas que cuelgan de la cola se pliegan hacia su postura de guardia lo justo para no clavarse.
        for h in self.g.orden:
            c = self.g.padre[h]
            if h in self.malla and h.startswith(('pc', 'pata')) and c in A and c.startswith(('tail', 'cola')):
                q, sitio = giros[h], (X[c] + A[c] @ self.R0[c] @ self.pos[h])[1]
                baja = lambda q: (self.malla[h] @ (A[c] @ a_matriz(q) @ self.R0[h])[1]).min() + sitio
                if baja(q) < -.03:
                    bien, mal = 0., 1.
                    for _ in range(6):
                        t = (bien + mal) / 2
                        bien, mal = (t, mal) if baja(entre(np.array([0, 0, 0, 1.]), q, t)) >= -.03 else (bien, t)
                    giros[h] = entre(np.array([0, 0, 0, 1.]), q, bien)

    def suelo(self, puestas, sin_colas=False):
        """Lo más bajo del cuerpo en cada fotograma, sin contar las alas. Debe quedar cerca de 0."""
        cuenta = {h: v for h, v in self.malla.items() if not sin_colas or not h.startswith(('tail', 'cola', 'gaster', 'abdomen', 'ab', 'pc', 'pata'))}
        return [min((round(float((v @ G[h][1]).min() + X[h][1]), 3), h) for h, v in cuenta.items()) for G, X in puestas]
