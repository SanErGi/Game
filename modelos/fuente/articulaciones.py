"""Hasta dónde gira cada articulación, en qué orden arranca cada parte del cuerpo y cuáles van sueltas, por inercia.

Los codos y las rodillas son bisagras: solo doblan en un plano. Para apuntar el antebrazo a otro lado gira el hombro, igual
que en un cuerpo de verdad. Los ángulos son grados respecto a la guardia, salvo en las bisagras, donde 0 es estirado.
"""
import re

# (hueso de arriba, hueso de abajo, extremo, flexión mínima, flexión máxima, cuánto puede girar el de arriba sobre sí mismo)
BISAGRAS = [
    ('arm', 'forearm', 'hand|blade', 4, 145, 115),
    ('arm2', 'forearm2', 'hand2', 4, 145, 115),
    ('arm3', 'forearm3', 'hand3', 4, 145, 115),
    ('thigh', 'shin', 'tarsus|foot', 4, 150, 60),
]

# Lo que puede separarse de la guardia cada hueso, arrastrado por su padre. Manda el primero que encaja.
LIMITES = [(re.compile(p), g) for p, g in [
    (r'hand\d?\.|blade', 80), (r'tarsus', 95), (r'foot', 60), (r'shoulder', 30),
    (r'spine|chest', 40), (r'capucha', 30), (r'neck', 40), (r'head', 60),
    (r'tail|aguijon', 60), (r'cola', 35), (r'gaster[23]', 35), (r'gaster', 125), (r'ab1', 130), (r'ab[2-4]', 60), (r'abdomen1', 80), (r'abdomen[2-5]', 50), (r'abdomen', 130),
]]

# Fotogramas que se adelanta (+) o se retrasa (-) cada parte: el impulso sale de la cadera y acaba en la mano.
CADENA = [(re.compile(p), g) for p, g in [
    (r'pelvis', 1.), (r'spine', .7), (r'chest|capucha', .35), (r'neck|head', .5), (r'arm\d?\.|shoulder', 0.), (r'forearm', -.35), (r'hand|blade|pinza', -.7),
]]

# Partes que nadie mueve a propósito: (frecuencia en Hz, amortiguación, cuánto pueden quedarse atrás en grados).
SUELTAS = [(re.compile(p), g) for p, g in [
    (r'ant\d|antenna', (4.5, .35, 32)), (r'tail|aguijon', (4.5, .55, 16)), (r'cola', (4., .7, 8)), (r'gaster|abdomen|ab\d', (4., .5, 18)),
    (r'pata|pc\d', (6., .45, 24)), (r'palpo|quelicero|mandible|forcipula', (8., .5, 14)), (r'wing|elytron', (6.5, .5, 14)), (r'dedo|finger|pulgar|thumb', (8., .55, 14)),
    (r'neck|head', (6., .6, 14)), (r'forearm|hand', (6., .6, 12)),
]]


def busca(tabla, hueso, si_no=None):
    return next((v for p, v in tabla if p.match(hueso)), si_no)
