"""Genera sonido/efectos/*.wav.

Uso: python3 efectos.py <carpeta sounds de @fastmotion/sfx 0.7.0> <carpeta de salida> [solo estos efectos]
Cada efecto es una suma de capas: grabaciones CC0 de SFX Kit y sonidos sintetizados aquí.
Necesita numpy, scipy y ffmpeg.
"""
import pathlib
import sys
import zlib

import numpy as np

from sintesis import (HZ, aleteo, barrido, burbujas, crujido, db, filtro, guardar_wav, leer, limitar, rampa, siseo, sonoridad)

ORIGEN, SALIDA = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
MUESTRAS = {f.stem: f for f in ORIGEN.rglob("*.flac")}
_leidas = {}


def m(nombre, volumen=0.0, tono=1.0, en=0.0, desde=0.0, dura=None):
    """Una grabación: volumen en dB, tono (2 = una octava arriba), cuándo entra y qué trozo se usa."""
    if nombre not in _leidas:
        x = leer(MUESTRAS[nombre])
        _leidas[nombre] = x / max(1e-9, np.abs(x).max())
    x = _leidas[nombre][int(desde * HZ):]
    x = np.interp(np.arange(0, len(x) - 1, tono), np.arange(len(x)), x)
    if dura is not None:
        x = x[:int(dura * HZ)]
    return rampa(x, 0.001 if desde == 0 else 0.004) * db(volumen), en


def s(x, volumen=0.0, en=0.0):
    """Un sonido sintetizado."""
    return rampa(x / max(1e-9, np.abs(x).max())) * db(volumen), en


# nombre: (variantes, volumen final en dB, función que da las capas a partir del azar y del tono de la variante)
EFECTOS = {
    # --- Ataques: cortos y secos, porque suenan muchos a la vez.
    "mordisco": (4, -21, lambda a, p: [m("click-latch-soft", -6, 0.8 * p), m("impact-light-hard", -4, 1.1 * p), s(crujido(a, 0.04, 6, 1500, 6000), -7)]),
    "golpe": (4, -18, lambda a, p: [m("impact-medium-firm", 0, p), m("click-clip-soft", -10, 0.7 * p), s(crujido(a, 0.07, 9), -9)]),
    "aguja": (3, -19, lambda a, p: [m("swish-medium", -3, 1.1 * p, 0, 0.03), m("impact-light-firm", -2, 1.2 * p, 0.045), s(crujido(a, 0.04, 5, 2000, 7000), -10, 0.045)]),
    "picadura": (3, -17, lambda a, p: [m("swish-hard", -5, p, 0, 0.02), m("impact-medium-hard", 0, 0.85 * p, 0.03), s(barrido(0.12, 190, 70, 18), -4, 0.03), s(crujido(a, 0.06, 8), -8, 0.03)]),
    "cuchilla": (4, -17, lambda a, p: [m("whoosh-fast-hard", 0, 1.15 * p, 0, 0.03), m("swish-hard", -3, 0.8 * p, 0.01, 0.02), m("props-scissors", -13, 1.3 * p, 0.0, 0.0, 0.12), s(crujido(a, 0.05, 7, 1500, 6500), -7, 0.06)]),
    "pinza": (3, -16, lambda a, p: [m("mechanical-latch-heavy", -4, 0.75 * p, 0, 0.06), m("impact-heavy-firm", 0, 1.05 * p), s(crujido(a, 0.1, 14), -6, 0.01)]),
    "topetazo": (3, -14.5, lambda a, p: [m("impact-deep-hard", 0, 1.05 * p, 0, 0, 0.6), m("impact-heavy-soft", -3, 0.9 * p), s(crujido(a, 0.12, 16, 600, 4000), -8, 0.01)]),
    "hilo": (3, -21, lambda a, p: [m("zip-out-soft", -3, 0.9 * p), m("foley-fabric-slide", -5, 1.4 * p, 0, 0.05, 0.2)]),
    "chorro": (3, -18, lambda a, p: [m("pop-large-out", -2, 0.8 * p), s(siseo(a, 0.35, 5000 * p, 1800, 0.008), -5)]),
    # --- Bajas
    "muerte_chica": (4, -20, lambda a, p: [s(crujido(a, 0.1, 13, 1200, 6000), 0), m("pop-small-out", -6, 0.8 * p), m("impact-light-soft", -4, 1.1 * p, 0.06), m("props-splash", -9, 1.7 * p, 0.01, 0, 0.18), s(burbujas(a, 0.14, 6, 300, 900), -9, 0.03)]),
    "muerte_media": (3, -17, lambda a, p: [s(crujido(a, 0.18, 24, 800, 5000), 0), m("impact-medium-soft", -2, 0.9 * p, 0.09), m("pop-medium-out", -8, 0.7 * p), m("props-splash", -5, 1.25 * p, 0.01, 0, 0.35), s(burbujas(a, 0.3, 12, 200, 700), -7, 0.05)]),
    "muerte_grande": (2, -13.5, lambda a, p: [s(crujido(a, 0.35, 44, 500, 4500), -1), m("impact-deep-soft", 0, 0.9 * p, 0.28), m("transform-shrink", -10, 0.7 * p), m("props-splash", -2, 0.85 * p, 0.02, 0, 0.7), s(burbujas(a, 0.7, 22, 130, 500), -5, 0.08), *[m("impact-medium-soft", -8, 0.8 + 0.1 * k, 0.5 + 0.13 * k) for k in range(3)]]),
    # --- Habilidades: largas y distintas entre sí, para reconocerlas sin mirar. Las que saltan caen a los 0,4 s.
    "marea": (1, -14, lambda a, p: [m("whoosh-medium-medium", -5, 1.1), *[s(crujido(a, 0.06, 7, 1500, 6000), -5, 0.36 + 0.035 * k) for k in range(8)], *[m("impact-light-firm", -4, 0.9 + 0.05 * k, 0.37 + 0.04 * k) for k in range(6)], m("impact-heavy-soft", -5, 1, 0.4)]),
    "furia": (1, -14, lambda a, p: [m("cinematic-drum-big", -2, 1.2, 0, 0, 1.2), m("riser-1s-strong", -9, 1.5), s(aleteo(a, 0.8, 58, 1.9), -7, 0.05), m("mechanical-ratchet-heavy", -9, 1.2, 0.1)]),
    "aguijonazo": (1, -13.5, lambda a, p: [m("swish-hard", -4, 0.8), m("impact-heavy-hard", 0, 1, 0.07), s(barrido(0.35, 260, 48, 9), -2, 0.07), m("digital-static", -15, 1.2, 0.09, 0, 0.5)]),
    "red": (1, -15, lambda a, p: [m("whoosh-medium-soft", -3, 1.2), m("zip-in-medium", -7, 0.8), m("foley-fabric-touch", -2, 0.9, 0.3), m("props-tape", -9, 1.3, 0.22, 0, 0.4)]),
    "aguijon": (1, -14, lambda a, p: [m("zip-in-hard", -5, 0.8), m("impact-medium-hard", 0, 0.8, 0.2), s(burbujas(a, 0.7, 16), -7, 0.26), s(siseo(a, 0.8, 4200, 1500), -14, 0.24)]),
    "liquido_toxico": (1, -15.5, lambda a, p: [m("props-splash", -2, 0.85, 0, 0, 0.8), s(burbujas(a, 1.1, 26, 180, 620), -4, 0.1), s(siseo(a, 1.1, 3200, 1100, 0.1), -13, 0.05)]),
    "chorro_hirviendo": (1, -13.5, lambda a, p: [m("impact-heavy-soft", -2, 1.1), s(siseo(a, 1.3, 7000, 1600, 0.02), -4), m("boom-hit-medium", -5, 1.3, 0.02, 0, 0.9)]),
    "embestida": (1, -12.5, lambda a, p: [m("bass-rumble-short", -4, 1.4), m("whoosh-medium-hard", -5, 0.8), *[m("impact-heavy-firm", -7 + k, 0.9, 0.08 * k) for k in range(4)], m("impact-deep-hard", 0, 0.85, 0.36), s(crujido(a, 0.25, 26, 500, 3800), -8, 0.36)]),
    "tajo": (1, -13.5, lambda a, p: [m("reverse-whoosh-short-strong", -5, 1, 0.02), m("whoosh-fast-hard", 0, 0.75, 0.3), m("cinematic-metal-big", -15, 1.7, 0.4, 0.02, 0.7), s(crujido(a, 0.12, 16, 1200, 6000), -5, 0.42), m("impact-medium-hard", -4, 0.8, 0.4)]),
    "pasada": (1, -15, lambda a, p: [s(aleteo(a, 0.9, 105, 1.6), -3), m("whoosh-medium-hard", -4, 1.2, 0.12), *[m("swish-hard", -5, 1 + 0.1 * k, 0.36 + 0.07 * k) for k in range(3)], m("impact-medium-firm", -5, 1, 0.42)]),
    "patada": (1, -14, lambda a, p: [m("swish-hard", -4, 0.9), *[m("impact-heavy-firm", -k, 1.15 - 0.1 * k, 0.05 + 0.07 * k) for k in range(3)], m("whoosh-medium-hard", -5, 1.1, 0.14), s(crujido(a, 0.1, 14, 900, 5000), -8, 0.06)]),
    "picado": (1, -15, lambda a, p: [s(aleteo(a, 0.7, 165, 1.8), -4), m("whoosh-fast-medium", -4, 1.2, 0.15), *[m("impact-medium-hard", -4, 1.15 + 0.12 * k, 0.38 + 0.06 * k) for k in range(3)], s(burbujas(a, 0.4, 9), -10, 0.45)]),
    "blindaje": (1, -14, lambda a, p: [*[s(crujido(a, 0.05, 6, 700, 3800), -5 + 0.4 * k, 0.045 * k) for k in range(9)], m("foley-wood-slide", -8, 0.7), m("impact-deep-firm", 0, 1.1, 0.42), m("mechanical-latch-heavy", -6, 0.6, 0.4, 0.06)]),
    "mordisco_venenoso": (1, -13.5, lambda a, p: [s(siseo(a, 0.5, 6000, 2200, 0.2), -10), m("impact-medium-hard", 0, 0.75, 0.5), m("props-scissors", -10, 0.7, 0.47, 0.0, 0.15), s(crujido(a, 0.16, 20, 700, 4500), -3, 0.5), s(burbujas(a, 0.7, 16), -8, 0.6)]),
    # --- Jefes
    "tenaza": (1, -12.5, lambda a, p: [m("mechanical-latch-heavy", -3, 0.55, 0, 0.06), m("whoosh-medium-hard", -5, 0.7, 0.08), m("impact-deep-hard", 0, 0.75, 0.4), m("impact-heavy-hard", -3, 0.8, 0.41), s(crujido(a, 0.3, 30, 400, 3400), -7, 0.4)]),
    "estampida": (1, -12, lambda a, p: [m("bass-rumble-short", -2, 1.1), m("whoosh-medium-hard", -6, 0.65), *[m("impact-heavy-firm", -7 + k, 0.75, 0.07 * k) for k in range(5)], m("impact-deep-hard", 0, 0.7, 0.38), s(crujido(a, 0.3, 30, 400, 3400), -8, 0.38)]),
    "cambio": (1, -11, lambda a, p: [*[s(crujido(a, 0.12, 14, 500, 4200), -8 + k, 0.13 * k) for k in range(6)], m("cinematic-drum-big", -1, 0.7, 0, 0, 1.6), m("riser-1s-strong", -9, 1.1), m("impact-deep-hard", 0, 0.6, 0.85), s(crujido(a, 0.6, 60, 300, 3600), -5, 0.85)]),
    "jefe": (1, -11, lambda a, p: [m("impact-deep-hard", 0, 0.6), m("cinematic-drum-big", -2, 0.75, 0, 0, 1.6), m("bass-rumble-short", -4, 0.8, 0.05), s(crujido(a, 0.4, 34, 300, 3000), -10, 0.03)]),
    # --- Sinergias y mejoras
    "acido": (2, -19, lambda a, p: [m("pop-large-bubble", -4, 0.8 * p), s(siseo(a, 0.6, 5200 * p, 1700), -3, 0.03)]),
    "esquiva": (2, -22, lambda a, p: [m("whoosh-fast-soft", 0, 1.3 * p), m("swish-soft", -6, 1.2 * p)]),
    "onda": (1, -16, lambda a, p: [m("foley-glass-touch", -5, 0.7), m("boom-hit-soft", 0, 1.3, 0, 0, 0.8), m("whoosh-fast-medium", -4, 0.8)]),
    "vuelve": (1, -17, lambda a, p: [m("reverse-whoosh-short-soft", -3, 1), m("shimmer-short-soft", -3, 0.8, 0.25), m("transform-grow", -8, 1, 0.1)]),
    "veneno": (1, -20, lambda a, p: [s(burbujas(a, 0.35, 9), 0), m("pop-medium-bubble", -4, 0.8)]),
    # --- Tienda y menús
    "clic": (1, -26, lambda a, p: [m("impact-light-firm", 0, 1.3), m("foley-wood-touch", -5, 1.1)]),
    "comprar": (2, -21, lambda a, p: [m("money-coin-drop", -2, 1.05 * p, 0, 0, 0.45), m("impact-light-soft", -4, 1)]),
    "vender": (1, -20, lambda a, p: [m("money-coins-pour", 0, 1.1, 0, 0, 0.8), m("foley-fabric-touch", -8, 1)]),
    "cambiar": (1, -22, lambda a, p: [m("foley-card-slide", 0, 1.1 + 0.07 * k, 0.06 * k, 0, 0.25) for k in range(5)]),
    "coger": (1, -25, lambda a, p: [m("foley-wood-slide", -4, 1.3, 0, 0.05, 0.15), m("pop-small-in", -6, 0.8)]),
    "colocar": (2, -20, lambda a, p: [m("impact-medium-soft", 0, 1.05 * p), m("impact-light-firm", -5, 0.9 * p), m("foley-fabric-touch", -9, 1.2)]),
    "error": (1, -22, lambda a, p: [m("notification-failure-knock", 0, 0.9, 0, 0, 0.6)]),
    "fundir": (1, -17, lambda a, p: [m("transform-grow", -4, 1.1), m("shimmer-medium-bright", -4, 1, 0.35), m("boom-hit-soft", -3, 1.4, 0.45, 0, 0.8), m("click-snap-firm", -9, 0.8, 0.45)]),
    "mejora": (1, -17, lambda a, p: [m("shimmer-medium-soft", 0, 0.8), m("boom-hit-soft", -2, 1.1), m("impact-medium-firm", -7, 0.8)]),
    "pelear": (1, -13, lambda a, p: [m("cinematic-drum-big", 0, 1.0), m("impact-deep-firm", -4, 1.0, 0.24), m("cinematic-drum-big", -2, 1.12, 0.24), m("mechanical-ratchet-light", -14, 0.7, 0.05)]),
}

for nombre, (variantes, volumen, capas) in EFECTOS.items():
    if len(sys.argv) > 3 and nombre not in sys.argv[3:]:
        continue
    for v in range(variantes):
        azar = np.random.default_rng(zlib.crc32(("%s%d" % (nombre, v)).encode()))
        partes = capas(azar, 1.0 if variantes == 1 else 0.93 + 0.14 * v / (variantes - 1))
        x = np.zeros(max(int(en * HZ) + len(p) for p, en in partes))
        for p, en in partes:
            x[int(en * HZ):int(en * HZ) + len(p)] += p
        x = filtro(x, "highpass", 35)
        # Se corta donde ya no se oye nada, para no ocupar voces.
        audible = np.nonzero(np.abs(x) > np.abs(x).max() * 0.004)[0]
        x = rampa(x[:audible[-1] + 1], 0.001, 0.03)
        x = limitar(x * db(volumen + 1 - sonoridad(x)))
        guardar_wav(SALIDA / ("%s_%d.wav" % (nombre, v + 1) if variantes > 1 else nombre + ".wav"), x)
        print("%-18s %d  %.2f s  sonoridad %6.1f  pico %.2f" % (nombre, v + 1, len(x) / HZ, sonoridad(x), np.abs(x).max()))
