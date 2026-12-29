"""Las animaciones del escorpión estilizado, que tiene otro cuerpo que el realista: la cola le nace en la cadera.

Uso: python3 escorpion.py     (solo necesita numpy; escribe en ../escorpion.glb)

Usa los mismos movimientos que el realista (../../fuente), partiendo de escorpion.npz. Solo cambian los dos en los que clava
el aguijón: desde la cadera, la cola tiene que subir más recta para pasar por encima de la cabeza.
Este modelo y su pintura no salen de pinta.py: están hechos aparte, sobre la imagen de Erlantz.
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', '..', 'fuente'))
import ataques
import gestos
import habilidades
import movimientos

CLAVA = (54, 92, 117, 134, 148, 160, 170, 179, 188, 198, 222)
HUNDE = (57, 96, 121, 138, 151, 163, 173, 182, 192, 204, 236)
BOMBEA = (55, 93, 118, 135, 148, 160, 170, 179, 188, 199, 226)
COLAS = {
    'atacar': {10: CLAVA, 12: HUNDE, 15: HUNDE},
    'habilidad': {6: CLAVA, 9: HUNDE, 12: BOMBEA, 15: HUNDE, 18: BOMBEA, 21: HUNDE},
}


def con_cola(hace, colas):
    def nuevo():
        datos = hace()
        datos['claves'] = [(f, {**pose, **ataques.cola(*colas[f])} if f in colas else pose, ritmo) for f, pose, ritmo in datos['claves']]
        return datos
    nuevo.__name__ = hace.__name__
    return nuevo


if __name__ == '__main__':
    ataques.MODELOS = movimientos.MODELOS = os.path.join(AQUI, '..')
    movimientos.BASE = AQUI
    ataques.ATAQUES['escorpion'][0] = con_cola(ataques.escorpion, COLAS['atacar'])
    ataques.escribe('escorpion')
    movimientos.escribe('escorpion')
    ruta = os.path.join(AQUI, '..', 'escorpion.glb')
    glb = ataques.Glb(ruta)
    cuerpo = ataques.Cuerpo(glb)
    ataques.escribe_una(glb, cuerpo, 'habilidad', con_cola(habilidades.aguijon, COLAS['habilidad']))
    ataques.escribe_una(glb, cuerpo, 'gesto', gestos.escorpion)
    ataques.escribe_una(glb, cuerpo, 'victoria', gestos.gana_escorpion)
    glb.guarda(ruta)
