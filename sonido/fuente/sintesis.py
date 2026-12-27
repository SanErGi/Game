"""Piezas comunes: leer, sintetizar, medir y guardar sonido. Todo a 44,1 kHz en decimales de -1 a 1."""
import subprocess
import wave

import numpy as np
from scipy import signal

HZ = 44100


def leer(ruta, canales=1):
    datos = subprocess.run(["ffmpeg", "-v", "error", "-i", str(ruta), "-f", "f32le", "-ac", str(canales), "-ar", str(HZ), "-"],
                           capture_output=True, check=True).stdout
    x = np.frombuffer(datos, np.float32).astype(float)
    return x if canales == 1 else x.reshape(-1, canales)


def guardar_wav(ruta, x):
    with wave.open(str(ruta), "wb") as f:
        f.setnchannels(1 if x.ndim == 1 else x.shape[1])
        f.setsampwidth(2)
        f.setframerate(HZ)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def guardar_ogg(ruta, x, calidad=5):
    f = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", str(x.shape[1]), "-i", "-",
                          "-c:a", "libvorbis", "-q:a", str(calidad), "-fflags", "+bitexact", str(ruta)], stdin=subprocess.PIPE)
    f.communicate(x.astype("<f4").tobytes())
    if f.returncode:
        raise RuntimeError("ffmpeg no ha podido escribir %s" % ruta)


def db(valor):
    return 10 ** (valor / 20)


def filtro(x, tipo, corte, orden=2):
    return signal.sosfilt(signal.butter(orden, corte, tipo, fs=HZ, output="sos"), x, axis=0)


def sonoridad(x, ventana=0.1):
    """Volumen percibido aproximado, en dB: la ventana más fuerte, quitando graves y realzando agudos como el oído."""
    y = filtro(x, "highpass", 120, 1) + 0.6 * filtro(x, "highpass", 1800, 1)
    n = int(ventana * HZ)
    energia = np.convolve(np.pad(y * y, (0, n)), np.ones(n) / n)
    return 10 * np.log10(energia.max() + 1e-12)


def limitar(x, tope=0.94):
    """Aplasta los picos con suavidad en lugar de recortarlos."""
    rodilla = tope * 0.75
    m = np.abs(x)
    alto = rodilla + (tope - rodilla) * np.tanh((m - rodilla) / (tope - rodilla))
    return np.where(m > rodilla, np.sign(x) * alto, x)


def rampa(x, entrada=0.002, salida=0.02):
    x = x.copy()
    a, b = min(len(x), int(entrada * HZ)), min(len(x), int(salida * HZ))
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b) ** 2
    return x


def ruido(azar, segundos):
    return azar.standard_normal(int(segundos * HZ))


def crujido(azar, segundos=0.12, trozos=14, grave=900, agudo=5200):
    """Quitina que se parte: muchos chasquidos resonantes, cada vez más flojos."""
    n = int((segundos + 0.05) * HZ)
    x = np.zeros(n)
    for k in range(trozos):
        inicio = int(segundos * HZ * azar.random() ** 1.7)
        largo = int(HZ * azar.uniform(0.004, 0.02))
        t = np.arange(largo) / HZ
        f = np.exp(azar.uniform(np.log(grave), np.log(agudo)))
        chasquido = (np.sin(2 * np.pi * f * t + azar.uniform(0, 6)) + 0.7 * azar.standard_normal(largo)) * np.exp(-t * azar.uniform(250, 700))
        fin = min(n, inicio + largo)
        x[inicio:fin] += chasquido[:fin - inicio] * azar.uniform(0.3, 1.0) * (1 - 0.6 * inicio / n)
    return filtro(x, "bandpass", [grave * 0.6, 9000])


def siseo(azar, segundos=1.0, desde=6000, hasta=1800, ataque=0.03):
    """Vapor o ácido: ruido cuyo tono baja, con chisporroteo."""
    x = ruido(azar, segundos)
    t = np.linspace(0, 1, len(x))
    claro, oscuro = filtro(x, "bandpass", [desde * 0.5, min(desde * 1.6, 16000)]), filtro(x, "bandpass", [hasta * 0.5, hasta * 1.6])
    chispas = np.repeat(azar.random(len(x) // 180 + 1) ** 5, 180)[:len(x)]
    y = (claro * (1 - t) + oscuro * t) * (0.6 + 1.6 * chispas)
    return y * np.minimum(1, t * segundos / ataque) * (1 - t) ** 1.8


def aleteo(azar, segundos=0.7, tono=75, sube=1.3):
    """Zumbido de alas grandes: diente de sierra con temblor y aire."""
    t = np.arange(int(segundos * HZ)) / HZ
    p = t / segundos
    f = tono * (1 + (sube - 1) * np.sin(p * np.pi)) * (1 + 0.03 * np.sin(2 * np.pi * 9 * t))
    fase = np.cumsum(f) / HZ
    x = signal.sawtooth(2 * np.pi * fase, 0.3) + 0.5 * signal.sawtooth(2 * np.pi * fase * 2.01, 0.6)
    aire = ruido(azar, segundos) * (0.5 + 0.5 * np.sin(2 * np.pi * fase))
    return (filtro(x, "bandpass", [180, 2600]) + 0.5 * filtro(aire, "bandpass", [900, 5000])) * np.sin(np.pi * p) ** 0.8


def burbujas(azar, segundos=0.8, cuantas=14, grave=260, agudo=900):
    n = int((segundos + 0.15) * HZ)
    x = np.zeros(n)
    for k in range(cuantas):
        inicio, largo = int(azar.random() * segundos * HZ), int(azar.uniform(0.03, 0.09) * HZ)
        t = np.arange(largo) / HZ
        f = azar.uniform(grave, agudo)
        x[inicio:inicio + largo] += np.sin(2 * np.pi * (f * t + f * 5 * t * t)) * np.exp(-t * 45) * azar.uniform(0.3, 1)
    return x


def barrido(segundos, desde, hasta, caida=4.0):
    t = np.arange(int(segundos * HZ)) / HZ
    f = desde * (hasta / desde) ** (t / segundos)
    return np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-t * caida)
