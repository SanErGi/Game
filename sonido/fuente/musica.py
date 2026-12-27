"""Compone la música y el ambiente, y los guarda en sonido/musica/*.ogg.

Uso: python3 musica.py <FluidR3_GM.sf2> <carpeta de salida>
Necesita numpy, scipy, mido, fluidsynth y ffmpeg. Los bucles repiten sin corte: lo que sigue sonando
al acabar la última nota se suma al principio.
"""
import pathlib
import subprocess
import sys
import tempfile

import mido
import numpy as np

from sintesis import HZ, db, filtro, guardar_ogg, leer, limitar, ruido

BANCO, SALIDA = sys.argv[1], pathlib.Path(sys.argv[2])
NOTAS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
NEGRA = 480
# Percusión General MIDI (canal 10)
BOMBO, CAJA, AGITADOR, TOM_GRAVE, TOM_MEDIO, TOM_ALTO, PLATO, CLAVES, MADERA, GUIRO = 36, 38, 82, 41, 45, 48, 49, 75, 76, 73


def nota(nombre):
    """'A3', 'Bb2', 'F#4' -> número MIDI."""
    altura = NOTAS[nombre[0]] + nombre.count("#") - nombre[1:].count("b")
    return altura + 12 * (int(nombre[-1]) + 1)


class Pieza:
    def __init__(self, tiempo, compases, semilla):
        self.tiempo, self.compases, self.azar = tiempo, compases, np.random.default_rng(semilla)
        self.canales = {}
        self.eventos = []

    def instrumento(self, nombre, programa, volumen, lado=64, eco=50):
        canal = 9 if programa is None else [c for c in range(16) if c != 9][len([c for c in self.canales.values() if c != 9])]
        self.canales[nombre] = canal
        if programa is not None:
            self.eventos.append((0, mido.Message("program_change", channel=canal, program=programa)))
        for control, valor in ((7, volumen), (10, lado), (91, eco)):
            self.eventos.append((0, mido.Message("control_change", channel=canal, control=control, value=valor)))

    def toca(self, quien, altura, negra, dura, fuerza, humano=6):
        """negra: en qué negra desde el principio. humano: desajuste máximo, en partes de 480."""
        altura = nota(altura) if isinstance(altura, str) else altura
        inicio = max(0, int(negra * NEGRA + self.azar.integers(-humano, humano + 1)))
        fuerza = int(np.clip(fuerza + self.azar.integers(-6, 7), 1, 127))
        canal = self.canales[quien]
        self.eventos.append((inicio, mido.Message("note_on", channel=canal, note=altura, velocity=fuerza)))
        self.eventos.append((inicio + max(20, int(dura * NEGRA)), mido.Message("note_off", channel=canal, note=altura)))

    def sonar(self, ganancia=0.5):
        archivo = mido.MidiFile(ticks_per_beat=NEGRA)
        pista = mido.MidiTrack()
        archivo.tracks.append(pista)
        pista.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.tiempo)))
        antes = 0
        # Al coincidir, se apaga una nota antes de volver a tocarla.
        for cuando, mensaje in sorted(self.eventos, key=lambda e: (e[0], e[1].type == "note_on")):
            pista.append(mensaje.copy(time=cuando - antes))
            antes = cuando
        with tempfile.TemporaryDirectory() as carpeta:
            midi, wav = carpeta + "/a.mid", carpeta + "/a.wav"
            archivo.save(midi)
            subprocess.run(["fluidsynth", "-ni", "-q", "-g", str(ganancia), "-r", str(HZ), "-F", wav, BANCO, midi], check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return leer(wav, 2)

    def bucle(self):
        x = self.sonar()
        n = round(self.compases * 4 * 60 / self.tiempo * HZ)
        x = np.pad(x, ((0, max(0, n - len(x))), (0, 0)))
        y = x[:n].copy()
        cola = x[n:2 * n]
        y[:len(cola)] += cola
        return y


def nivelar(x, rms):
    """Menos retumbe, algo más de brillo y el volumen pedido."""
    # Se filtra el bucle dos veces seguido y se guarda la segunda: así el final empalma con el principio.
    dos = np.concatenate((x, x))
    dos = filtro(dos, "highpass", 32) - 0.45 * filtro(dos, "lowpass", 110, 1) + 0.5 * filtro(dos, "highpass", 1500, 1)
    x = dos[len(x):]
    return limitar(x * db(rms) / np.sqrt((x ** 2).mean()), 0.92)


def preparar():
    """Tranquila: marimba y kalimba sobre cuerdas suaves, con una flauta que entra y sale. Re dórico."""
    p = Pieza(92, 32, 1)
    p.instrumento("marimba", 12, 92, 46, 55)
    p.instrumento("kalimba", 108, 88, 84, 65)
    p.instrumento("bajo", 32, 92, 64, 20)
    p.instrumento("cuerdas", 48, 50, 64, 80)
    p.instrumento("flauta", 75, 70, 74, 85)
    p.instrumento("pizzicato", 45, 72, 34, 60)
    p.instrumento("percusion", None, 62, 64, 45)
    acordes = [("D", ["D3", "A3", "D4", "F4"]), ("G", ["G3", "B3", "D4", "F4"]), ("A", ["A3", "C4", "E4", "G4"]), ("D", ["D3", "A3", "E4", "F4"]),
               ("F", ["F3", "A3", "C4", "E4"]), ("G", ["G3", "B3", "D4", "E4"]), ("B", ["Bb2", "F3", "D4", "F4"]), ("A", ["A2", "E3", "C4", "E4"])]
    bajos = ["D2", "G2", "A2", "D2", "F2", "G2", "Bb1", "A1"]
    dibujos = [[0, 2, 1, 3, 2, 1, 3, 2], [0, 1, 2, 3, 1, 2, 3, 1], [0, 3, 2, 1, 3, 2, 1, 2]]
    melodia = {  # compás: [(negra, dura, nota)]
        0: [(0, 1.5, "A5"), (1.5, .5, "G5"), (2, 1, "F5"), (3, 1, "E5")], 1: [(0, 2.5, "D5"), (3, .5, "E5"), (3.5, .5, "F5")],
        2: [(0, 1.5, "G5"), (1.5, .5, "E5"), (2, 2, "C5")], 3: [(0, 3, "D5")],
        4: [(0, 1, "C5"), (1, 1, "E5"), (2, 1.5, "A5"), (3.5, .5, "G5")], 5: [(0, 1.5, "B5"), (1.5, .5, "A5"), (2, 2, "G5")],
        6: [(0, 1, "F5"), (1, 1, "D5"), (2, 1, "F5"), (3, 1, "G5")], 7: [(0, 3.5, "E5")]}
    for c in range(p.compases):
        t, vuelta, (_, notas) = c * 4, c // 8, acordes[c % 8]
        dibujo = dibujos[(c // 4) % 3]
        for k in range(8):
            if vuelta == 2 and k % 2:
                continue
            p.toca("marimba", notas[dibujo[k]], t + k / 2, .4, 70 if k % 4 == 0 else 52)
        p.toca("bajo", bajos[c % 8], t, 1.4, 78)
        p.toca("bajo", nota(bajos[c % 8]) + (7 if c % 2 else 12), t + 2.5, .8, 58)
        for n in notas[1:]:
            p.toca("cuerdas", n, t, 4.05, 54, 0)
        if vuelta in (1, 3):
            for negra, dura, n in melodia[c % 8]:
                p.toca("flauta", n, t + negra, dura * .95, 74)
        if vuelta in (0, 2, 3):
            for negra in ((1.5, 3) if c % 2 else (0.5, 2, 3.5)):
                p.toca("kalimba", nota(notas[int(p.azar.integers(1, 4))]) + 12, t + negra, 1, 62)
        if vuelta >= 1:
            for negra in (1, 3):
                p.toca("pizzicato", notas[2], t + negra, .3, 58)
                p.toca("pizzicato", notas[3], t + negra, .3, 54)
        for k in range(8):
            p.toca("percusion", AGITADOR, t + k / 2, .1, 46 if k % 2 else 30)
        if vuelta != 2:
            p.toca("percusion", MADERA, t + 1.5, .1, 36)
            p.toca("percusion", CLAVES, t + 3, .1, 30)
        if c % 8 == 7:
            p.toca("percusion", GUIRO, t + 3.5, .2, 44)
    return nivelar(p.bucle(), -23)


def tambores(p, t, c, fuerte):
    """Taikos en corcheas y semicorcheas; cada cuarto compás remata."""
    golpes = [(0, 118), (.75, 82), (1.5, 96), (2, 108), (2.75, 80), (3.5, 92)] if c % 2 == 0 else \
             [(0, 116), (.5, 74), (1.5, 98), (2.25, 84), (2.5, 100), (3.25, 82), (3.5, 96)]
    if c % 4 == 3:
        golpes = [(0, 116), (1, 98)] + [(2 + k / 4, 78 + k * 6) for k in range(8)]
    for negra, fuerza in golpes:
        p.toca("taiko", 48 if fuerza > 100 else 53, t + negra, .5, fuerza + fuerte)
    for negra in (1, 3):
        p.toca("percusion", TOM_MEDIO, t + negra, .2, 84 + fuerte)
    for k in range(8 if fuerte < 0 else 16):
        paso = .5 if fuerte < 0 else .25
        p.toca("percusion", AGITADOR, t + k * paso, .1, 62 if k % 4 == 0 else 38)


def combate():
    """Tensión y tambores: cuerdas graves en corcheas, trompas y una marimba nerviosa. Re menor."""
    p = Pieza(134, 32, 2)
    p.instrumento("taiko", 116, 112, 64, 45)
    p.instrumento("percusion", None, 78, 64, 40)
    p.instrumento("graves", 43, 104, 58, 35)
    p.instrumento("violas", 48, 84, 76, 45)
    p.instrumento("marimba", 12, 88, 42, 45)
    p.instrumento("trompas", 60, 92, 84, 65)
    p.instrumento("metal", 61, 70, 50, 55)
    raices = ["D", "D", "Bb", "C", "D", "F", "G", "A"]
    tema = {0: [(0, 1.5, "D4"), (1.5, .5, "F4"), (2, 2, "A4")], 1: [(0, 1.5, "G4"), (1.5, .5, "F4"), (2, 2, "E4")],
            2: [(0, 1.5, "F4"), (1.5, .5, "D4"), (2, 2, "Bb3")], 3: [(0, 1.5, "G4"), (1.5, .5, "E4"), (2, 2, "C4")],
            4: [(0, 1.5, "A4"), (1.5, .5, "D5"), (2, 2, "C5")], 5: [(0, 1, "A4"), (1, 1, "G4"), (2, 2, "F4")],
            6: [(0, 1, "Bb4"), (1, 1, "A4"), (2, 1, "G4"), (3, 1, "D4")], 7: [(0, 3.5, "E4")]}
    terceras = {"D": 3, "Bb": 4, "C": 4, "F": 4, "G": 3, "A": 4}
    for c in range(p.compases):
        t, vuelta, raiz = c * 4, c // 8, raices[c % 8]
        baja = nota(raiz + ("1" if raiz in ("Bb", "A") else "2"))
        tercera = terceras[raiz]
        tambores(p, t, c, -14 if vuelta == 2 else 0)
        for k in range(8):
            altura = baja + (12 if k in (3, 6) else 0)
            p.toca("graves", altura, t + k / 2, .3, 104 if k in (0, 3, 6) else 78)
            p.toca("violas", altura + 12, t + k / 2, .25, 84 if k in (0, 3, 6) else 60)
        for k in range(16):
            if (k * 3 + c) % 8 in (0, 3, 5) or (vuelta == 2 and k % 2 == 0):
                p.toca("marimba", baja + 24 + (0, 7, 12, 12 + tercera)[(k + c) % 4], t + k / 4, .2, 70)
        if vuelta in (1, 3):
            for negra, dura, n in tema[c % 8]:
                p.toca("trompas", n, t + negra, dura * .95, 96)
                if vuelta == 3:
                    p.toca("metal", nota(n) + 12, t + negra, dura * .9, 84)
        elif c % 2 == 0:
            for intervalo in (12, 12 + tercera, 19):
                p.toca("metal", baja + intervalo, t, .35, 92)
                p.toca("metal", baja + intervalo, t + 1.5, .3, 80)
        if c % 8 == 0:
            p.toca("percusion", PLATO, t, 2, 84)
    return nivelar(p.bucle(), -20)


def jefe():
    """La reina escorpión: más lenta y oscura, con coro, metal grave y el semitono de mi a fa."""
    p = Pieza(116, 32, 3)
    p.instrumento("taiko", 116, 118, 64, 55)
    p.instrumento("percusion", None, 78, 64, 45)
    p.instrumento("graves", 43, 108, 58, 40)
    p.instrumento("tuba", 58, 96, 64, 50)
    p.instrumento("coro", 52, 92, 64, 85)
    p.instrumento("tremolo", 44, 74, 78, 60)
    p.instrumento("trombon", 57, 94, 48, 60)
    p.instrumento("campanas", 14, 70, 64, 85)
    raices = ["E2", "E2", "F2", "E2", "E2", "G2", "F2", "D#2"]
    tema = {0: [(0, 3, "E3"), (3, 1, "F3")], 1: [(0, 4, "E3")], 2: [(0, 2, "A3"), (2, 2, "C4")], 3: [(0, 4, "E3")],
            4: [(0, 3, "B3"), (3, 1, "C4")], 5: [(0, 2, "B3"), (2, 2, "G3")], 6: [(0, 2, "A3"), (2, 1, "F3"), (3, 1, "A3")], 7: [(0, 4, "B3")]}
    acordes = [["E3", "B3", "G4"], ["E3", "B3", "G4"], ["F3", "C4", "A4"], ["E3", "B3", "G#4"], ["E3", "B3", "G4"], ["G3", "D4", "B4"], ["F3", "C4", "A4"], ["D#3", "B3", "F#4"]]
    for c in range(p.compases):
        t, vuelta, baja = c * 4, c // 8, nota(raices[c % 8])
        tambores(p, t, c, 6 if vuelta != 2 else -14)
        for k in range(8):
            p.toca("graves", baja + (1 if k == 5 else 12 if k == 3 else 0), t + k / 2, .35, 108 if k in (0, 3, 5) else 80)
        p.toca("tuba", baja, t, 1.3, 104)
        p.toca("tuba", baja, t + 2.5, .9, 92)
        for n in acordes[c % 8]:
            p.toca("tremolo", nota(n) + 12, t, 4, 56, 0)
            if vuelta != 1:
                p.toca("coro", n, t, 4, 88, 0)
        if vuelta in (1, 3):
            for negra, dura, n in tema[c % 8]:
                p.toca("trombon", n, t + negra, dura * .95, 104)
                p.toca("trombon", nota(n) + 12, t + negra, dura * .95, 84)
        if c % 4 == 0:
            p.toca("campanas", "E4", t, 4, 88)
            p.toca("percusion", PLATO, t, 2, 80)
    return nivelar(p.bucle(), -19.5)


def remate(notas, tiempo, instrumentos, rms, segundos):
    """Frase corta de final de combate. notas: [(quién, nota, negra, dura, fuerza)]."""
    p = Pieza(tiempo, 1, 4)
    for datos in instrumentos:
        p.instrumento(*datos)
    for quien, altura, negra, dura, fuerza in notas:
        p.toca(quien, altura, negra, dura, fuerza, 3)
    x = p.sonar()[:int(segundos * HZ)]
    x = np.pad(x, ((0, max(0, int(segundos * HZ) - len(x))), (0, 0)))
    n = int(0.8 * HZ)
    x[-n:] *= np.linspace(1, 0, n)[:, None] ** 2
    fuerte = max((x[k:k + HZ] ** 2).mean() for k in range(0, len(x) - HZ, HZ // 4))
    return limitar(x * db(rms + 3) / np.sqrt(fuerte), 0.92)


ORQUESTA = [("trompas", 60, 100, 74, 70), ("metal", 61, 88, 50, 65), ("cuerdas", 48, 84, 64, 70), ("timbal", 47, 108, 64, 60), ("marimba", 12, 96, 44, 60), ("percusion", None, 84, 64, 60)]


def acorde(notas, negra, dura, fuerza, quienes=("trompas", "metal", "cuerdas")):
    return [(q, n, negra, dura, fuerza) for q in quienes for n in notas]


def victoria():
    return remate([("marimba", n, k / 4, .3, 90) for k, n in enumerate(["D4", "F#4", "A4", "D5"])] +
                  acorde(["G3", "B3", "D4"], 1, .7, 92) + acorde(["A3", "C#4", "E4"], 1.75, .7, 96) + acorde(["D3", "A3", "D4", "F#4"], 2.5, 2.6, 108) +
                  [("timbal", "D2", 2.5, 1, 112), ("percusion", PLATO, 2.5, 2, 80), ("marimba", "D6", 2.5, 1, 80)], 132, ORQUESTA, -17, 4.2)


def derrota():
    return remate(acorde(["D3", "A3", "F4"], 0, 1.4, 88, ("trompas", "cuerdas")) + acorde(["C3", "G3", "E4"], 1.5, 1.4, 80, ("trompas", "cuerdas")) +
                  acorde(["Bb2", "F3", "D4"], 3, 3, 74, ("trompas", "cuerdas")) + [("timbal", "D2", 0, 1, 100), ("timbal", "Bb1", 3, 2, 92)], 104, ORQUESTA, -19, 4.6)


def victoria_final():
    subida = [("marimba", n, k / 4, .3, 84 + k) for k, n in enumerate(["D4", "A4", "D5", "F#4", "A4", "D5", "F#5", "A5"])]
    return remate(subida + acorde(["Bb2", "F3", "D4"], 2, .9, 100) + acorde(["C3", "G3", "E4"], 3, .9, 104) + acorde(["D3", "A3", "D4", "F#4"], 4, 1.4, 112) +
                  acorde(["G3", "B3", "G4"], 5.5, .9, 104) + acorde(["A3", "C#4", "A4"], 6.5, .9, 108) + acorde(["D3", "A3", "F#4", "D5"], 7.5, 5, 120) +
                  [("timbal", "D2", 4, 1, 110), ("timbal", "A1", 6.5, 1, 110), ("percusion", PLATO, 4, 2, 84), ("percusion", PLATO, 7.5, 4, 100)] +
                  [("timbal", "D2", 7.5 + k / 4, .3, 118 - k * 5) for k in range(10)], 126, ORQUESTA, -16, 7.5)


def derrota_final():
    return remate(acorde(["D3", "A3", "F4"], 0, 1.9, 96, ("trompas", "cuerdas")) + acorde(["Bb2", "F3", "D4"], 2, 1.9, 88, ("trompas", "cuerdas")) +
                  acorde(["G2", "D3", "Bb3"], 4, 1.9, 80, ("trompas", "cuerdas")) + acorde(["D2", "A2", "D3"], 6, 4, 76, ("trompas", "cuerdas")) +
                  [("timbal", "D2", k, 1, 104 - k * 7) for k in (0, 2, 4, 6)] + [("marimba", "D4", 7, 1, 50)], 92, ORQUESTA, -18, 8.0)


def ambiente():
    """Pradera: brisa, grillos lejanos y algún pájaro. Cuarenta segundos en bucle."""
    azar = np.random.default_rng(5)
    n = 40 * HZ
    t = np.arange(n) / HZ
    x = np.zeros((n, 2))
    for lado in (0, 1):
        # El doble de ruido y un fundido entre los extremos: así el bucle no salta.
        r = ruido(azar, 44)
        r = filtro(r, "bandpass", [140, 900]) + 0.25 * filtro(r, "bandpass", [2000, 6000])
        m = 4 * HZ
        v = np.linspace(0, 1, m)
        r[:m] = r[:m] * np.sqrt(v) + r[n:n + m] * np.sqrt(1 - v)
        racha = 0.55 + 0.25 * np.sin(2 * np.pi * (2 * t / 40 + lado * .1)) + 0.2 * np.sin(2 * np.pi * (5 * t / 40 + .3))
        x[:, lado] = r[:n] * racha * 0.55 / r.std()

    def poner(y, inicio, lado, volumen):
        y = y * volumen
        i = np.arange(int(inicio * HZ), int(inicio * HZ) + len(y)) % n
        x[i, 0] += y * np.cos(lado * np.pi / 2)
        x[i, 1] += y * np.sin(lado * np.pi / 2)

    for tono, lado, periodo, volumen in ((4300, .2, .8, .16), (4750, .85, 1.0, .11), (3900, .6, 1.25, .08)):
        for k in range(int(40 / periodo)):
            if azar.random() < .15:
                continue
            tt = np.arange(int(.17 * HZ)) / HZ
            canto = np.sin(2 * np.pi * tono * azar.uniform(.995, 1.005) * tt) * np.sin(np.pi * np.clip((tt % .042) / .032, 0, 1)) ** 2
            poner(canto * np.sin(np.pi * tt / .17), k * periodo + azar.uniform(0, .04), lado, volumen)
    for k in range(9):
        inicio, lado, base = k * 4.4 + azar.uniform(0, 2), azar.uniform(.05, .95), azar.uniform(2600, 4200)
        for silaba in range(azar.integers(2, 6)):
            largo = azar.uniform(.06, .14)
            tt = np.arange(int(largo * HZ)) / HZ / largo
            f = base * (1 + azar.uniform(-.25, .3) * tt + .12 * np.sin(np.pi * tt))
            pio = np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.sin(np.pi * tt) ** 1.5
            poner(pio, inicio + silaba * .17, lado, .17)
    # Una sala abierta: ecos muy flojos para alejar los pájaros y grillos.
    eco = x.copy()
    for retraso, volumen in ((.061, .3), (.113, .22), (.197, .14)):
        eco += np.roll(x[:, ::-1], int(retraso * HZ), axis=0) * volumen
    return limitar(eco * db(-30) / np.sqrt((eco ** 2).mean()), 0.92)


if __name__ == "__main__":
    pedidas = sys.argv[3:] or ["preparar", "combate", "jefe", "victoria", "derrota", "victoria_final", "derrota_final", "ambiente"]
    for nombre in pedidas:
        x = globals()[nombre]()
        guardar_ogg(SALIDA / (nombre + ".ogg"), x)
        print("%-15s %5.1f s  RMS %.1f dB  pico %.2f" % (nombre, len(x) / HZ, 10 * np.log10((x ** 2).mean()), np.abs(x).max()))
