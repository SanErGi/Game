"""La animación con la que cada criatura lanza su habilidad. La escribe como "habilidad" en ../<tipo>.glb.

Uso: python3 habilidades.py [tipo ...]     (sin nombres, todas)

Se escriben igual que los ataques (ver ataques.py y esqueleto.py). La del ciempiés sale de movimientos.py.
El combate dice cuándo pega cada una (combate.gd), y la postura del impacto tiene que caer ahí:
  las que saltan (marea, tajo, pasada, picado) y la carrera de la embestida, en el fotograma 12; el juego ya mueve al
  bicho hasta su sitio y lo levanta del suelo, así que aquí van solo las posturas del cuerpo.
  las demás hacen efecto con el gesto, en los fotogramas 5 a 9 ("gesto" en datos/habilidades.json).
Las del titán van en el modelo que le presta el rinoceronte, con el nombre de su habilidad.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ataques import ruta_de, aleteo, anillos, cola, con, escribe_una, lados
from esqueleto import Cuerpo, Glb, hacia

CAE = 12


def marea():
    """Hormiga obrera. Salta con todo abierto, cae encima a cuatro patas y muerde a sacudidas sin soltarlo."""
    encoge = lados(mov=(0, .04, -.34), pelvis=(26, 0, 0), spine=(12, 0, 0), chest=(8, 0, 0), head=(-34, 0, 0), arm_L=hacia(.75, .70, -.30), forearm_L=hacia(.4, .2, -.9), gaster=(-24, 0, 0))
    vuela = {**lados(mov=(0, .05, .10), pelvis=(-16, 0, 0), spine=(-10, 0, 0), chest=(-12, 0, 0), head=(16, 0, 0), arm_L=hacia(.70, -.35, .95), forearm_L=hacia(.35, -.60, .80), gaster=(26, 0, 0), ant1_L=(-26, 0, 0),
                     thigh_L=hacia(.40, -.55, -.75), shin_L=hacia(.15, .60, -.80), tarsus_L=hacia(0, .3, -1), foot_L=hacia(0, -.4, -.9)), 'aire': 1}
    agarra = lados(mov=(0, -.24, -.30), pelvis=(38, 0, 0), spine=(14, 0, 0), chest=(12, 0, 0), head=(-30, 0, 0), arm_L=hacia(.45, -.95, -.30), forearm_L=hacia(-.15, -.80, -.65), gaster=(-30, 0, 0), pieL=(.08, -.16, 0, 0))
    agarra['pieR'] = (-.08, .06, 0, 24)
    def sacude(x):
        return {**agarra, 'mov': (.05 * x, -.26, -.32), 'chest': (16, 0, 14 * x), 'neck': (0, 0, 14 * x), 'head': (-14, 10 * x, 22 * x)}
    return dict(claves=[(0, {}, ''), (3, encoge, 'freno'), (7, vuela, 'suave'), (CAE, agarra, 'golpe'), (16, sacude(1), 'suave'), (20, sacude(-1), 'suave'), (24, sacude(.5), 'suave'), (34, {}, 'suave')],
                retraso={'gaster': 1.2, 'ant1.L': 1, 'ant1.R': 1, 'ant2.L': 2, 'ant2.R': 2})


def aguijon():
    """Escorpión. Se agacha con las pinzas clavadas a los lados, la cola entera restalla por encima y bombea el veneno."""
    planta = {**lados(mov=(0, .10, -.30), pelvis=(10, 0, 0), spine=(6, 0, 0), chest=(4, 0, 0), head=(-14, 0, 0), arm_L=hacia(1, -.35, -.35), forearm_L=hacia(.45, -.70, -.60), hand_L=hacia(.2, -.7, -.7), pinza_movil_L=(0, 0, 24), pieL=(.14, 0, 0, 0)),
              **cola(-10, 18, 42, 62, 78, 88, 96, 104, 114, 130, 170)}
    clava = {**lados(mov=(0, -.20, -.36), pelvis=(34, 0, 0), spine=(12, 0, 0), chest=(10, 0, 0), head=(-32, 0, 0), arm_L=hacia(1, -.45, -.50), forearm_L=hacia(.60, -.60, -.70), hand_L=hacia(.3, -.8, -.6), pinza_movil_L=(0, 0, -14), pieL=(.14, 0, 0, 0)),
             **cola(40, 66, 90, 112, 134, 158, 180, 200, 216, 230, 246)}
    clava['pieL'], clava['pieR'] = (.14, -.12, 0, 0), (-.14, .04, 0, 18)
    aprieta = {**clava, 'mov': (0, -.24, -.40), **cola(44, 72, 98, 122, 146, 172, 194, 214, 230, 244, 262)}
    afloja = {**clava, 'mov': (0, -.17, -.33), **cola(38, 63, 86, 107, 128, 151, 173, 193, 210, 225, 242)}
    return dict(claves=[(0, {}, ''), (3, planta, 'freno'), (6, clava, 'golpe'), (9, aprieta, 'freno'), (12, afloja, 'suave'), (15, aprieta, 'suave'), (18, afloja, 'suave'), (21, aprieta, 'suave'), (36, {}, 'suave')],
                retraso={**{f'tail{i:02d}': .10 * i for i in range(1, 11)}, 'aguijon': 1.})


def tajo():
    """Mantis. Vuela con las alas abiertas y las cuchillas cruzadas sobre el pecho, y al caer las abre de un tajo en aspa."""
    alas = lambda a: dict(wing_a_L=(0, a, 0), wing_b_L=(0, a * .7, 0))
    encoge = lados(mov=(0, .02, -.30), pelvis=(22, 0, 0), spine=(8, 0, 0), chest=(8, 0, 0), head=(-26, 0, 0), arm_L=hacia(.70, .30, -.60), forearm_L=hacia(.3, -.6, -.7), blade_L=hacia(.1, -.9, -.3), gaster=(-16, 0, 0), **alas(-16))
    cruza = {**lados(mov=(0, 0, .14), pelvis=(6, 0, 0), spine=(4, 0, 0), chest=(4, 0, 0), head=(-10, 0, 0), arm_L=hacia(.20, -1, .50), forearm_L=hacia(-.90, -.35, .50), blade_L=hacia(-.70, .10, .80), gaster=(26, 0, 0),
                     thigh_L=hacia(.36, -.60, -.70), shin_L=hacia(.10, .70, -.75), tarsus_L=hacia(0, .3, -1), foot_L=hacia(0, -.4, -.9), **alas(50)), 'aire': 1}
    abre = lados(mov=(0, -.40, -.34), pelvis=(30, 0, 0), spine=(12, 0, 0), chest=(10, 0, 0), head=(-36, 0, 0), arm_L=hacia(.80, -.75, -.30), forearm_L=hacia(.85, -.60, -.45), blade_L=hacia(.90, -.10, -.70), gaster=(-30, 0, 0), pieL=(.10, -.24, 0, 0), **alas(20))
    abre['pieR'] = (-.10, .06, 0, 26)
    clava = {**abre, **lados(arm_L=hacia(1, -.15, -.40), forearm_L=hacia(.95, .10, -.50), blade_L=hacia(.7, .7, -.4))}
    return dict(claves=[(0, {}, ''), (3, encoge, 'freno'), (8, cruza, 'freno'), (10, cruza, 'suave'), (CAE, abre, 'golpe'), (15, clava, 'freno'), (20, clava, 'suave'), (34, {}, 'suave')],
                retraso={'gaster2': 1, 'gaster3': 2, 'wing_b.L': 1, 'wing_b.R': 1, 'blade.L': .4, 'blade.R': .4})


def blindaje():
    """Milpiés. Se encierra de abajo arriba: se sienta, mete patas, brazos y cabeza y las placas se cierran una tras otra."""
    patas = lambda g: {f'pata{i:02d}_L': (0, g, 0) for i in range(6)}
    hincha = lados(mov=(0, .06, .04), pelvis=(-8, 0, 0), spine=(-12, 0, 0), chest=(-14, 0, 0), capucha=(-10, 0, 0), head=(16, 0, 0), arm_L=hacia(.95, -.30, .10), forearm_L=hacia(.5, -.8, .5), ant_L=(-26, 0, 0), cola1=(10, 0, 0), **patas(-26))
    cierra = lados(mov=(0, .16, -.20), pelvis=(16, 0, 0), spine=(38, 0, 0), chest=(40, 0, 0), capucha=(28, 0, 0), neck=(28, 0, 0), head=(50, 0, 0), arm_L=(-40, 0, -22), forearm_L=(-70, 0, -26), hand_L=(-30, 0, 0), ant_L=(70, 0, 0), cola1=(-10, 0, 0), **patas(40))
    tensa = con(cierra, mov=(0, .16, -.24), spine=(40, 0, 0))
    return dict(claves=[(0, {}, ''), (4, hincha, 'freno'), (9, cierra, 'golpe'), (12, tensa, 'suave'), (16, cierra, 'suave'), (22, tensa, 'suave'), (28, cierra, 'suave'), (34, con(hincha, mov=(0, .02, .01), spine=(-6, 0, 0), chest=(-7, 0, 0)), 'suave'), (42, {}, 'suave')],
                retraso={**{f'pata{i:02d}.{l}': .7 * (5 - i) for i in range(6) for l in 'LR'}, 'chest': 1, 'capucha': 1.8, 'neck': 2, 'head': 2.4, 'cola2': -1})


def zancadas(f, desde, hasta, periodo, largo, alto):
    """Los dos pies corriendo: cada uno pisa delante, empuja hacia atrás y vuelve por el aire."""
    entra = min(1, max(0, (f - desde) / 2), max(0, (hasta - f) / 2))
    o = {}
    for l, fase in (('L', 0.), ('R', .5)):
        t = ((f - desde) / periodo + fase) % 1
        if t < .4:
            y, z, talon = -largo * (1 - 2 * t / .4), 0., 24 * t / .4
        else:
            u = (t - .4) / .6
            y, z, talon = largo * math.cos(math.pi * u), alto * math.sin(math.pi * u), 24 * (1 - u)
        o['pie' + l] = (0, y * entra, z * entra, talon * entra)
    return o


def carrera(periodo, vaiven, topa, remata, fin):
    """Baja el cuerno, corre a zancadas con todo el peso delante, topa y levanta lo que lleve por delante."""
    baja = lados(mov=(0, .10, -.24), pelvis=(16, 0, 0), spine=(12, 0, 0), chest=(10, 0, 0), neck=(16, 0, 0), head=(18, 0, 0), arm_L=hacia(.70, .55, -.40), forearm_L=hacia(.45, -.35, -.80), elytron_L=(0, 10, 0))
    corre = con(baja, mov=(0, -.16, -.20), pelvis=(28, 0, 0), spine=(14, 0, 0), chest=(12, 0, 0), neck=(10, 0, 0), head=(4, 0, 0), arm_L=hacia(.75, .70, -.20), forearm_L=hacia(.45, .20, -.90), elytron_L=(0, 26, 0))
    claves = [(0, {}, ''), (2, baja, 'freno')]
    n, s = 4, 1
    while n < topa - 1:
        claves.append((n, {**con(corre, mov=(.05 * s, -.16, -.20 + .05 * (s > 0)), chest=(12, 0, vaiven * s), pelvis=(28, 0, -.7 * vaiven * s)), **{'arm.L': hacia(.75, .70 - .7 * (s > 0), -.20), 'arm.R': hacia(-.75, .70 - .7 * (s < 0), -.20)}}, 'suave'))
        n, s = n + periodo / 2, -s
    choca = con(corre, mov=(0, -.36, -.26), pelvis=(34, 0, 0), neck=(20, 0, 0), head=(14, 0, 0))
    alza = con(corre, mov=(0, -.26, -.04), pelvis=(4, 0, 0), spine=(-10, 0, 0), chest=(-14, 0, 0), neck=(-24, 0, 0), head=(-26, 0, 0), arm_L=hacia(.90, -.25, .20), forearm_L=hacia(.6, -.6, .6), elytron_L=(0, 34, 0))
    claves += [(topa, choca, 'golpe'), (remata, alza, 'freno'), (remata + 5, alza, 'suave'), (fin, {}, 'suave')]
    return dict(claves=claves, extra=lambda f: zancadas(f, 1, topa + 2, periodo, .34, .22) if 1 < f < topa + 2 else {}, retraso={'elytron.L': 1, 'elytron.R': 1, 'head': .6})


def embestida():
    """Rinoceronte. Dos zancadas largas con el cuerno por delante."""
    return carrera(6, 9, CAE, 16, 34)


def tenaza():
    """Titán. Mete el cuerno por debajo, lo sujeta en alto y lo estampa contra el suelo."""
    mete = lados(mov=(0, -.10, -.34), pelvis=(26, 0, 0), spine=(14, 0, 0), chest=(12, 0, 0), neck=(20, 0, 0), head=(16, 0, 0), arm_L=hacia(.70, -.70, -.40), forearm_L=hacia(.10, -1, -.20), pieL=(.10, 0, 0, 0))
    alza = lados(mov=(0, .06, .02), pelvis=(-16, 0, 0), spine=(-14, 0, 0), chest=(-18, 0, 0), neck=(-26, 0, 0), head=(-20, 0, 0), arm_L=hacia(.50, -.60, .90), forearm_L=hacia(-.10, -.70, .75), elytron_L=(0, 30, 0), pieL=(.10, 0, 0, 0))
    estampa = lados(mov=(0, -.40, -.42), pelvis=(42, 0, 0), spine=(18, 0, 0), chest=(20, 0, 0), neck=(26, 0, 0), head=(20, 0, 0), arm_L=hacia(.45, -.85, -.70), forearm_L=hacia(-.05, -.70, -.85), elytron_L=(0, 8, 0), pieL=(.10, -.26, 0, 0))
    estampa['pieR'] = (-.10, .04, 0, 24)
    return dict(claves=[(0, {}, ''), (3, mete, 'golpe'), (8, alza, 'freno'), (CAE, estampa, 'golpe'), (17, estampa, 'suave'), (36, {}, 'suave')], retraso={'elytron.L': 1, 'elytron.R': 1, 'head': .5})


def red():
    """Araña. Recoge la seda con los seis brazos sobre la cabeza y la abre entera de un manotazo, como un pescador."""
    recoge = lados(mov=(0, .12, -.10), pelvis=(-12, 0, 0), spine=(-10, 0, 0), chest=(-12, 0, 0), head=(12, 0, 0), arm_L=hacia(.30, .15, 1), forearm_L=hacia(-.15, .10, 1), hand_L=hacia(-.3, -.2, 1), arm2_L=hacia(.65, .20, .85), forearm2_L=hacia(-.30, .15, 1), hand2_L=hacia(-.4, 0, .9),
                   arm3_L=hacia(.85, .25, .55), forearm3_L=hacia(-.10, .20, 1), hand3_L=hacia(-.4, .1, .9), abdomen=(24, 0, 0), quelicero_L=(-14, 0, 12), pieL=(.10, .04, 0, 0))
    abre = lados(mov=(0, -.26, -.24), pelvis=(26, 0, 0), spine=(14, 0, 0), chest=(14, 0, 0), head=(-34, 0, 0), arm_L=hacia(.45, -1, .30), forearm_L=hacia(.35, -1, .15), hand_L=hacia(.5, -.9, 0), arm2_L=hacia(.85, -.75, .05), forearm2_L=hacia(.75, -.80, 0), hand2_L=hacia(.8, -.7, 0),
                 arm3_L=hacia(.95, -.45, -.30), forearm3_L=hacia(.90, -.60, -.25), hand3_L=hacia(.9, -.5, -.2), abdomen=(-34, 0, 0), quelicero_L=(12, 0, -8), pieL=(.10, -.26, 0, 0), **{f'dedos{n}_L': (-28, 0, 0) for n in ('', '2', '3')})
    abre['pieR'] = (-.10, .06, 0, 26)
    tira = con(abre, mov=(0, -.06, -.20), pelvis=(10, 0, 0), chest=(4, 0, 0), arm_L=hacia(.65, -.55, .10), forearm_L=hacia(-.10, -1, .10), arm2_L=hacia(.95, -.20, 0), forearm2_L=hacia(.05, -1, 0), arm3_L=hacia(.9, .15, -.35), forearm3_L=hacia(.25, -.9, -.30), **{f'dedos{n}_L': (22, 0, 0) for n in ('', '2', '3')})
    tira['pieR'] = (-.10, .06, 0, 10)
    par = {f'{h}{n}.{l}': r for n, r in (('', 0), ('2', .5), ('3', 1.)) for h in ('arm', 'forearm', 'hand', 'dedos') for l in 'LR'}
    return dict(claves=[(0, {}, ''), (4, recoge, 'freno'), (7, abre, 'golpe'), (11, abre, 'suave'), (17, tira, 'suave'), (22, tira, 'suave'), (36, {}, 'suave')], retraso={**par, 'abdomen': 1})


def picado():
    """Avispa. Sube hecha un ovillo, se da la vuelta y cae con el aguijón por delante y las alas pegadas."""
    ovillo = {**lados(mov=(0, .10, .30), pelvis=(24, 0, 0), spine=(12, 0, 0), chest=(12, 0, 0), head=(-14, 0, 0), arm_L=hacia(.55, -.80, .10), forearm_L=hacia(-.35, -.60, .75), hand_L=hacia(-.3, -.2, .9), thigh_L=hacia(.35, -.90, -.10), shin_L=hacia(.05, .60, -.85), tarsus_L=hacia(0, .4, -.9), foot_L=hacia(0, -.4, -.9)),
              'aire': 1, **anillos(60, 85, 110, 130)}
    lanza = {**lados(mov=(0, -.10, .34), pelvis=(-58, 0, 0), spine=(4, 0, 0), chest=(10, 0, 0), head=(38, 0, 0), arm_L=hacia(.80, .70, .35), forearm_L=hacia(.45, .95, .30), hand_L=hacia(.2, 1, .2), thigh_L=hacia(.55, -.70, .35), shin_L=hacia(.25, -.30, -.90), tarsus_L=hacia(.1, .2, -1), foot_L=hacia(0, 0, -1),
                     wingF_L=(0, -26, 0), wingH_L=(0, -20, 0)), 'aire': 1, **anillos(160, 172, 180, 186)}
    hunde = {**lanza, 'mov': (0, -.38, .08), 'pelvis': (-46, 0, 0), **anillos(166, 180, 190, 198)}
    sale = {**ovillo, 'mov': (0, .06, .34), 'pelvis': (0, 0, 0), **anillos(40, 60, 80, 95)}
    return dict(claves=[(0, {}, ''), (4, ovillo, 'freno'), (9, lanza, 'suave'), (CAE, hunde, 'golpe'), (16, hunde, 'suave'), (22, sale, 'suave'), (32, {}, 'suave')],
                retraso={'ab2': .2, 'ab3': .4, 'ab4': .6}, extra=lambda f: {**aleteo(f, 1, 8, 36, ['wingF', 'wingH'], desfase=.08), **aleteo(f, 14, 31, 38, ['wingF', 'wingH'], desfase=.08)})


def pasada():
    """Libélula. Vuela tendida como una flecha y, al cruzarse, rasga hacia abajo con las cuatro extremidades y remonta."""
    recto = lambda sube: {f'abdomen{i}': hacia(0, 1, sube * i) for i in range(1, 6)}
    flecha = {**lados(mov=(0, -.10, .10), pelvis=(68, 0, 0), spine=(4, 0, 0), chest=(2, 0, 0), head=(-58, 0, 0), arm_L=hacia(.55, .85, .05), forearm_L=hacia(.25, 1, .05), hand_L=hacia(.1, 1, 0), thigh_L=hacia(.18, .95, -.15), shin_L=hacia(.05, 1, -.05), tarsus_L=hacia(0, 1, 0), foot_L=hacia(0, 1, -.1)), **recto(.02), 'aire': 1}
    toma = {**flecha, 'mov': (0, .06, .24), 'pelvis': (30, 0, 0), 'head': (-26, 0, 0)}
    rasga = {**lados(mov=(0, -.40, 0), pelvis=(46, 0, 0), spine=(8, 0, 0), chest=(8, 0, 0), head=(-50, 0, 0), arm_L=hacia(.45, -.85, -.55), forearm_L=hacia(.20, -.70, -.80), hand_L=hacia(0, -.8, -.6), fingers_L=(-24, 0, 0), thigh_L=hacia(.35, -.75, -.60), shin_L=hacia(.15, -.80, -.60), tarsus_L=hacia(0, -.9, -.5), foot_L=hacia(0, -1, .1)), **recto(-.05), 'aire': 1}
    remonta = {**lados(mov=(0, .02, .40), pelvis=(-10, 0, 0), chest=(-6, 0, 0), head=(6, 0, 0), arm_L=hacia(.80, .45, -.30), forearm_L=hacia(.4, .3, -.8), thigh_L=hacia(.25, -.20, -.95), shin_L=hacia(.08, .60, -.80), tarsus_L=hacia(0, .3, -1), foot_L=hacia(0, -.3, -.9)), **recto(.10), 'aire': 1}
    return dict(claves=[(0, {}, ''), (3, toma, 'freno'), (7, flecha, 'suave'), (9, flecha, 'suave'), (CAE, rasga, 'golpe'), (14, rasga, 'suave'), (20, remonta, 'suave'), (32, {}, 'suave')],
                retraso={f'abdomen{i}': .4 * i for i in range(1, 6)}, extra=lambda f: aleteo(f, 1, 31, 36, ['wingF', 'wingH']))


def patada():
    """Saltamontes. Se deja caer hacia atrás sobre las alas y las cuatro manos, y estira las dos patas a la vez, tumbado en el aire."""
    abre = lambda s, a: dict(wingF_L=hacia(1, .35, s), wingH_L=hacia(1, .55, s - a))
    pliega = {**lados(mov=(0, .20, -.10), pelvis=(-40, 0, 0), spine=(4, 0, 0), chest=(6, 0, 0), head=(20, 0, 0), thigh_L=hacia(.30, -.80, .60), shin_L=hacia(.05, .45, -.90), tarsus_L=hacia(0, -.3, -.9), foot_L=hacia(0, -.9, .3), arm_L=hacia(.80, .70, -.30), forearm_L=hacia(.5, .6, -.7), arm2_L=hacia(.85, .65, -.35), forearm2_L=hacia(.5, .5, -.8), **abre(.3, .3)), 'aire': 1}
    suelta = {**lados(mov=(0, -.14, .06), pelvis=(-80, 0, 0), spine=(4, 0, 0), chest=(8, 0, 0), head=(44, 0, 0), thigh_L=hacia(.14, -1, .10), shin_L=hacia(0, -1, .12), tarsus_L=hacia(0, -1, .20), foot_L=hacia(0, -.2, 1), arm_L=hacia(.70, .60, -.60), forearm_L=hacia(.40, .35, -.95), arm2_L=hacia(.70, .45, -.70), forearm2_L=hacia(.4, .2, -1), abdomen1=(30, 0, 0), abdomen2=(12, 0, 0), **abre(.55, .4)), 'aire': 1}
    vuelve = {**lados(mov=(0, .02, .26), pelvis=(-14, 0, 0), thigh_L=hacia(.35, -.90, -.25), shin_L=hacia(.05, .35, -.95), tarsus_L=hacia(.05, -.3, -1), foot_L=hacia(.1, -1, -.2), arm_L=hacia(.95, -.1, .3), arm2_L=hacia(.95, 0, 0), **abre(.8, .5)), 'aire': 1}
    posa = lados(mov=(0, .06, -.32), pelvis=(18, 0, 0), spine=(8, 0, 0), head=(-24, 0, 0), arm_L=hacia(.85, -.1, -.45), forearm_L=hacia(.3, -.9, -.1), arm2_L=hacia(.85, 0, -.5), forearm2_L=hacia(.3, -.9, -.3), **abre(.1, .2))
    return dict(claves=[(0, {}, ''), (3, pliega, 'freno'), (6, suelta, 'golpe'), (11, suelta, 'suave'), (16, vuelve, 'suave'), (20, posa, 'golpe'), (32, {}, 'suave')], retraso={'wingH.L': 1, 'wingH.R': 1})


def liquido_toxico():
    """Mariquita. Se encoge bajo la cúpula, la abre de golpe con los brazos y salpica a los lados sacudiéndose, como cuando sangran por las rodillas para que no se las coman."""
    encoge = lados(mov=(0, .06, -.26), pelvis=(16, 0, 0), spine=(14, 0, 0), chest=(14, 0, 0), neck=(16, 0, 0), head=(22, 0, 0), arm_L=hacia(.35, -.75, -.70), forearm_L=hacia(-.60, -.75, .20), hand_L=hacia(-.7, -.4, .5), ant1_L=(44, 0, 0), elytron_L=(-3, 0, 0), pieL=(.08, 0, 0, 0))
    def abre(x):
        return lados(mov=(.05 * x, -.04, -.08), pelvis=(-6, 0, 5 * x), spine=(-8, 4 * x, 6 * x), chest=(-12, 5 * x, 8 * x), neck=(-6, 0, -6 * x), head=(-14, 0, -10 * x), arm_L=hacia(.95, -.20, .15), forearm_L=hacia(.70, -.45, .60), hand_L=hacia(.5, -.4, .8), dedos_L=(-22, 0, 0),
                     mandible_L=(0, 0, 30), elytron_L=(30, 0, -34), ant1_L=(-20, 0, 0), pieL=(.08, 0, 0, 0))
    return dict(claves=[(0, {}, ''), (3, encoge, 'freno'), (6, abre(0), 'golpe'), (10, abre(1), 'suave'), (14, abre(-1), 'suave'), (18, abre(1), 'suave'), (22, abre(0), 'suave'), (34, {}, 'suave')], retraso={'hand.L': .4, 'hand.R': .4})


# Cada modelo, con las animaciones que lleva. Vista_combate.gd busca primero la que se llama como la habilidad.
HABILIDADES = {
    'hormiga_obrera': {'habilidad': marea}, 'escorpion': {'habilidad': aguijon}, 'mantis': {'habilidad': tajo}, 'milpies': {'habilidad': blindaje},
    'escarabajo_rinoceronte': {'habilidad': embestida, 'tenaza': tenaza}, 'arana_tejedora': {'habilidad': red}, 'avispa': {'habilidad': picado},
    'libelula': {'habilidad': pasada}, 'saltamontes': {'habilidad': patada},
    'mariquita': {'habilidad': liquido_toxico},
}

if __name__ == '__main__':
    for tipo in HABILIDADES:
        if len(sys.argv) < 2 or tipo in sys.argv[1:]:
            ruta = ruta_de(tipo)
            glb = Glb(ruta)
            cuerpo = Cuerpo(glb)
            for nombre, hace in HABILIDADES[tipo].items():
                escribe_una(glb, cuerpo, nombre, hace)
            glb.guarda(ruta)
