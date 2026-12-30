# Baut die Innenraeume der Dorfzeit (Epoche 2) und die Gegenstaende ihrer Minispiele (v16.27).
#   blender --background --python tools/gen_innen_dorf.py -- [name ...]      ohne Namen: alle
# Huelle und Einrichtung stehen in gen_innen.py und gen_innen_siedler.py. "requisiten_dorf" = Teile fuer game/work/ (WorkGame.teil()).
import math
import os
import random
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_innen as gi  # noqa: E402
import gen_gebaeude as gb  # noqa: E402
import gen_innen_siedler as gs  # noqa: E402
from gen_innen import (an_wand, anker, bank, becher, besen, bild, boden, geschirr, gross, haengelampe, hocker, huelle, innenfenster, kol,  # noqa: E402
                       kraeuter, ofen, spaene, stange, steinboden, teppich, werkbank, werkzeugwand)
from gen_innen_siedler import arbeit, blumentopf, buch, fensterreihe, glas, kamin, platz, regal, ring, sims, tisch, weg  # noqa: E402
from gen_gebaeude import busch, fass, feuer, fels, kiste, kohl, korb, laterne, puls, runde, sack, schieb, schwing, tomate, zahnrad  # noqa: E402
from gen_modelle import ball, finish, g, lathe, mesh, rod  # noqa: E402

box = gs.box
tau = math.tau


# ── Gegenstaende der Minispiele ─────────────────────────────────────────────

def bogenwaffe():
    p = [(0.42 * q, 0.10 - 0.17 * (1 - q * q)) for q in (-1, -0.75, -0.45, -0.15, 0.15, 0.45, 0.75, 1)]
    for (y0, z0), (y1, z1) in zip(p, p[1:]):
        stange(0.017 - 0.006 * abs(y0 + y1) / 0.84, math.hypot(y1 - y0, z1 - z0) + 0.01, (0, (y0 + y1) / 2, (z0 + z1) / 2), "M_Holz", "y", 8, 0, rot=(math.degrees(math.atan2(z1 - z0, y1 - y0)), 0, 0))
    rod(0.024, 0.13, (0, 0, -0.07), "M_Rot", "y", 9, 0.004)
    for s in (-1, 1):
        stange(0.004, 0.44, (0, s * 0.21, 0.16), "M_Creme", "y", 4, 0, rot=(-s * 16, 0, 0))
        rod(0.016, 0.03, (0, s * 0.41, 0.10), "M_Balken", "y", 7, 0)


def pfeil():
    rod(0.008, 0.52, (0, 0, 0), "M_Hellholz", "z", 6, 0)
    lathe([(0.020, 0), (0, 0.06)], (0, 0, -0.26), "M_Metall", 6, rot=(-90, 0, 0))
    for a in (0, 120, 240):
        box((0.004, 0.035, 0.10), (0.02 * math.sin(math.radians(a)), 0.02 * math.cos(math.radians(a)), 0.20), "M_Rot", 0, rot=(0, 0, -a))


def zielscheibe(r=0.21):
    rod(r, 0.07, (0, 0, 0), "M_Balken", "z", 18, 0.012)
    for q, z, m in ((0.93, 0.004, "M_Hellholz"), (0.70, 0.007, "M_Rot"), (0.46, 0.010, "M_Creme"), (0.22, 0.013, "M_Rot")):
        rod(r * q, 0.07, (0, 0, z), m, "z", 18, 0)
    rod(0.018, 0.05, (0, r + 0.01, 0), "M_Dunkel", "y", 6, 0)


def worfel():
    lathe([(0.17, 0), (0.215, 0.05), (0.232, 0.055), (0.232, 0.075), (0.205, 0.075), (0.165, 0.028), (0, 0.022)], (0, 0, 0), "M_Hellholz", 22, 0.004)
    for r, y in ((0.186, 0.018), (0.206, 0.040)):
        lathe([(r, y), (r + 0.006, y + 0.007), (r, y + 0.014)], (0, 0, 0), "M_Holz", 22)
    for s in (-1, 1):
        box((0.04, 0.03, 0.10), (s * 0.24, 0.06, 0), "M_Balken", 0.012)


def windmast():
    lathe([(0.17, 0), (0.15, 0.05), (0.05, 0.08)], (0, 0, 0), "M_Stein", 12, 0.01)
    rod(0.026, 1.42, (0, 0.72, 0), "M_Holz", "y", 9, 0)
    ball(0.045, (0, 1.45, 0), "M_Gelb", n=10)
    rod(0.034, 0.10, (0, 1.36, 0), "M_Dunkel", "y", 9, 0)


def packregal(voll=False):
    """Boden bei y = 0.12, sechs Plaetze zu 0.225 breit, vier Reihen zu 0.215 (game/work/PackGame.gd)."""
    b = 6 * 0.225
    box((b + 0.16, 0.10, 0.40), (0, 0.07, 0), "M_Holz", 0.02)
    for s in (-1, 1):
        box((0.07, 1.10, 0.38), (s * (b / 2 + 0.045), 0.60, 0), "M_Balken", 0.018)
        for q in (-1, 1):
            box((0.10, 0.06, 0.10), (s * (b / 2 - 0.05), 0.0, q * 0.13), "M_Dunkel", 0.015)
    for i in range(5):
        box((b, 0.21, 0.03), (0, 0.23 + 0.215 * i, -0.17), ("M_Diele", "M_Holz")[i % 2], 0.008)
    box((b + 0.24, 0.07, 0.42), (0, 1.18, 0), "M_Holz", 0.02)
    box((0.62, 0.36, 0.34), (1.06, 0.20, 0.10), "M_Hellholz", 0.02)      # Hocker fuer die naechste Ware
    box((0.66, 0.04, 0.38), (1.06, 0.40, 0.10), "M_Holz", 0.012)
    if voll:
        for x, y, n in ((-0.45, 0, 2), (-0.11, 0, 1), (0.34, 0, 3), (-0.56, 1, 1), (-0.11, 1, 3), (0.45, 1, 2), (-0.34, 2, 3), (0.22, 2, 2)):
            gross((x, 0.12 + 0.215 * y, 0), 0, lambda: ware(n), 1.0)


def ware(n):
    if n == 1:                                                          # Faesschen, Truhe, lange Kiste
        lathe([(0.080, 0), (0.102, 0.09), (0.102, 0.12), (0.080, 0.20), (0, 0.205)], (0, 0, 0), "M_DachRoh", 14, 0.006)
        for y in (0.045, 0.15):
            lathe([(0.097, y), (0.103, y + 0.010), (0.097, y + 0.022)], (0, 0, 0), "M_Dunkel", 14)
    elif n == 2:
        box((0.43, 0.20, 0.27), (0, 0.10, 0), "M_DachWerk", 0.018)
        for x in (-0.14, 0.14):
            box((0.035, 0.206, 0.278), (x, 0.10, 0), "M_Hellholz", 0.008)
        box((0.05, 0.06, 0.02), (0, 0.13, 0.138), "M_Gelb", 0.008)
    else:
        box((0.655, 0.20, 0.27), (0, 0.10, 0), "M_Hellholz", 0.014)
        for y in (0.035, 0.165):
            box((0.66, 0.030, 0.278), (0, y, 0), "M_Holz", 0.006)
        for x in (-0.31, 0, 0.31):
            box((0.036, 0.20, 0.284), (x, 0.10, 0), "M_Holz", 0.006)


def zuber(r=0.19, h=0.30, m="M_Holz"):
    lathe([(r * 0.86, 0), (r, h), (r * 0.93, h), (r * 0.80, 0.03), (0, 0.03)], (0, 0, 0), m, 18, 0.004)
    for q in (0.18, 0.74):
        lathe([(r * (0.875 + 0.14 * q), h * q), (r * (0.915 + 0.14 * q), h * q + 0.014), (r * (0.875 + 0.14 * q), h * q + 0.028)], (0, 0, 0), "M_Metall", 18)


def wanne():
    zuber(0.60, 0.44)
    for a in (40, 140, 220, 320):
        box((0.12, 0.05, 0.12), (0.45 * math.cos(math.radians(a)), 0.0, 0.45 * math.sin(math.radians(a))), "M_Balken", 0.015)


def mischer():
    rod(0.05, 1.00, (0, 0.50, -0.52), "M_DachWerk", "y", 12, 0.008)
    rod(0.035, 0.62, (0, 0.80, -0.50), "M_DachWerk", "x", 10, 0.006)
    for s in (-1, 1):
        rod(0.035, 0.16, (s * 0.24, 0.80, -0.43), "M_DachWerk", "z", 10, 0.006)
        rod(0.040, 0.06, (s * 0.24, 0.79, -0.36), "M_DachWerk", "y", 10, 0.006)
        ball(0.055, (s * 0.33, 0.80, -0.50), "M_Blau" if s < 0 else "M_Rot", n=10)
    ball(0.065, (0, 0.99, -0.52), "M_DachWerk", n=12)
    lathe([(0.11, 0), (0.08, 0.05)], (0, 0, -0.52), "M_Metall", 12)


def thermometer():
    box((0.20, 1.10, 0.05), (0, 0.60, 0), "M_Hellholz", 0.025)
    box((0.075, 0.92, 0.02), (0, 0.59, 0.03), "M_Creme", 0.01)
    ball(0.055, (0, 0.14, 0.05), "M_Rot", 1.0, 11)
    for i in range(9):
        box((0.030 + 0.018 * (i % 2 == 0), 0.008, 0.01), (0.066, 0.18 + 0.105 * i, 0.028), "M_Dunkel", 0)
    ball(0.03, (0, 1.19, 0), "M_Gelb", n=9)
    box((0.30, 0.06, 0.24), (0, 0.03, 0), "M_Balken", 0.02)


def zeichen(i):
    """Worum es im Antrag geht, flach in der Ebene: 0 Haus, 1 Beeren, 2 Wassertropfen. Mitte bei (0, 0), etwa 0.16 gross."""
    if i == 0:
        box((0.115, 0.014, 0.085), (0, 0, 0.032), "M_Hellholz", 0.003)
        finish(mesh("Dach", [(-0.085, h, -0.008) for h in (-0.008, 0.010)] + [(0.085, h, -0.008) for h in (-0.008, 0.010)] + [(0, h, -0.085) for h in (-0.008, 0.010)], [(1, 3, 5), (0, 4, 2), (0, 2, 3, 1), (2, 4, 5, 3), (4, 0, 1, 5)]), 0, 1, "M_Rot")
        box((0.030, 0.018, 0.050), (0, 0.001, 0.050), "M_Balken", 0)
    elif i == 1:
        for x, z in ((-0.036, 0.020), (0.036, 0.026), (0.0, -0.030)):
            ball(0.036, (x, 0, z), "M_Bluete", 0.5, 11)
        for q in (-1, 1):
            box((0.055, 0.012, 0.026), (q * 0.030, 0.004, -0.072), "M_Blatt", 0.004, rot=(0, q * 28, 0))
    else:
        rod(0.050, 0.014, (0, 0, 0.026), "M_Wasser", "y", 18, 0)
        finish(mesh("Spitze", [(-0.047, h, 0.010) for h in (-0.007, 0.007)] + [(0.047, h, 0.010) for h in (-0.007, 0.007)] + [(0, h, -0.085) for h in (-0.007, 0.007)], [(1, 3, 5), (0, 4, 2), (0, 2, 3, 1), (2, 4, 5, 3), (4, 0, 1, 5)]), 0, 1, "M_Wasser")


STEMPELFARBE = ("M_Rot", "M_Bluete", "M_Blau", "M_Dunkel")


def stempelgriff(i):
    """Stempel steht auf y = 0. Vorn auf dem Fuss und oben auf dem Schild sieht man, wofuer er ist. 3 = zurueck."""
    m = STEMPELFARBE[i]
    box((0.20, 0.055, 0.17), (0, 0.028, 0), m, 0.016)
    lathe([(0.030, 0.05), (0.022, 0.10), (0.040, 0.15), (0.046, 0.19), (0.030, 0.225), (0, 0.232)], (0, 0, 0), "M_Holz", 14, 0.003)


def staender(i):
    """Schild hinter dem Stempel mit grossem Zeichen"""
    box((0.27, 0.035, 0.27), (0, 0.016, 0), "M_Holz", 0.012)
    box((0.27, 0.26, 0.022), (0, 0.42, -0.125), "M_Creme", 0.012)
    for q in (-1, 1):
        box((0.026, 0.55, 0.026), (q * 0.135, 0.275, -0.125), "M_Balken", 0.006)
    box((0.31, 0.030, 0.030), (0, 0.555, -0.125), STEMPELFARBE[i], 0.006)
    if i < 3:
        gross((0, 0.42, -0.110), 0, lambda: hoch(lambda: zeichen(i)), 1.25)
    else:
        for q in (-1, 1):
            box((0.20, 0.034, 0.014), (0, 0.42, -0.108), "M_Rot", 0.004, rot=(0, 0, q * 45))


def hoch(f):
    """Flach liegendes Teil aufrichten, damit man es von vorn sieht"""
    vor = set(bpy.data.objects)
    f()
    bpy.context.view_layer.update()
    for o in set(bpy.data.objects) - vor:
        if o.parent is None:
            o.matrix_world = Matrix.Rotation(math.radians(90), 4, "X") @ o.matrix_world


def antrag():
    box((0.36, 0.010, 0.46), (0, 0.005, 0), "M_Creme", 0.002)
    for i in range(3):
        box((0.24 - 0.05 * (i == 2), 0.003, 0.012), (-0.025 * (i == 2), 0.0115, 0.055 + 0.036 * i), "M_Balken", 0)
    box((0.30, 0.003, 0.012), (0, 0.0115, -0.205), "M_Gelb", 0)


def siegel():
    lathe([(0.046, 0), (0.040, 0.012), (0.030, 0.013), (0.028, 0.009), (0, 0.009)], (0, 0, 0), "M_Rot", 13, wobble=0.10)
    for q in (-1, 1):
        box((0.022, 0.004, 0.075), (q * 0.018, 0.001, 0.055), "M_Rot", 0, rot=(0, q * 14, 0))


def aktenstapel(n, seed=1):
    r = random.Random(seed)
    for i in range(n):
        box((0.36, 0.016, 0.46), (r.uniform(-0.012, 0.012), 0.009 + 0.018 * i, r.uniform(-0.012, 0.012)), ("M_Creme", "M_Wand", "M_Sack")[i % 3], 0.002, rot=(0, r.uniform(-6, 6), 0))


def schreibtisch():
    """Der Ratstisch, wie er im Raum steht, wenn gerade niemand stempelt"""
    for i in range(4):
        gross((-0.60 + 0.40 * i, 0, -0.10), 0, lambda: (staender(i), gross((0, 0.03, 0.02), 0, lambda: stempelgriff(i), 1.0)), 1.0)
    gross((0, 0, 0.22), 6, lambda: (antrag(), gross((0, 0.012, -0.08), 0, lambda: zeichen(0), 1.0)), 0.8)


BEET_X, BEET_Z = 0.36, 0.36                                             # Abstand der Pflanzen (game/work/PlantGame.gd)


def beetkasten():
    b, t = 4 * BEET_X + 0.06, 2 * BEET_Z + 0.06
    box((b, 0.12, t), (0, 0.07, 0), "M_Erde", 0.01, teilen=2)
    for q in (-1, 1):
        box((b + 0.12, 0.17, 0.05), (0, 0.085, q * (t / 2 + 0.02)), "M_Holz", 0.014)
        box((0.05, 0.17, t + 0.04), (q * (b / 2 + 0.03), 0.085, 0), "M_Holz", 0.014)
        for k in (-1, 1):
            box((0.075, 0.21, 0.075), (q * (b / 2 + 0.03), 0.105, k * (t / 2 + 0.02)), "M_Balken", 0.014)


def beetpflanze():
    """Ausgewachsen 0.30 hoch, das Spiel macht sie kleiner. Beeren kommen einzeln dazu."""
    rod(0.011, 0.20, (0, 0.10, 0), "M_Blatt", "y", 6, 0)
    busch(0, 0.12, 0, 0.115, "M_Blatt")
    busch(0, 0.22, 0, 0.080, "M_Busch")


def unkraut():
    for i in range(6):
        a = i * tau / 6
        stange(0.012, 0.17, (0.030 * math.cos(a), 0.075, 0.030 * math.sin(a)), "M_DachWohnen" if i % 2 else "M_DachWerk", "y", 5, 0, rot=(26 * math.sin(a), 0, -26 * math.cos(a)))
    ball(0.034, (0, 0.17, 0), "M_Gelb", 0.7, 9)
    for i in range(7):
        a = i * tau / 7
        ball(0.017, (0.036 * math.cos(a), 0.17, 0.036 * math.sin(a)), "M_Creme", 0.6, 6)


def giesskanne():
    """Ursprung am Brausekopf, die Kanne haengt rechts daneben und kippt nach links"""
    lathe([(0.085, 0), (0.105, 0.02), (0.095, 0.19), (0.080, 0.20), (0.078, 0.17), (0, 0.16)], (0.30, -0.02, 0), "M_DachWerk", 16, 0.004)
    lathe([(0.108, 0.05), (0.112, 0.06), (0.108, 0.07)], (0.30, -0.02, 0), "M_Gelb", 16)
    stange(0.017, 0.24, (0.118, 0.020, 0), "M_DachWerk", "y", 8, 0, rot=(0, 0, 70))
    lathe([(0.020, 0.05), (0.052, 0.004), (0, 0)], (0, 0.055, 0), "M_Gelb", 13, rot=(0, 0, 28))
    ring(0.075, 0.335, 0.115, 0, "M_Gelb", 0.018, 360)


def huegel(punkte, z, m, dicke=0.06):
    """Scheibe mit gewellter Oberkante: punkte = [(x, y)], unten bei y = 0."""
    n = len(punkte)
    vs = [(x, y, q) for q in (z, z - dicke) for x, y in punkte] + [(x, 0, q) for q in (z, z - dicke) for x, _ in punkte]
    fs = [(i, i + 1, 2 * n + i + 1, 2 * n + i) for i in range(n - 1)] + [(i, n + i, n + i + 1, i + 1) for i in range(n - 1)]
    finish(mesh("Huegel", vs, fs), 0, 1, m)


def tal(b=3.3, h=1.95):
    """Aussicht ins Tal: Himmel, Berge, Huegel, Fluss. Steht auf y = 0, die Dinge des Spiels stehen bei z = 0.1 davor."""
    box((b, h, 0.02), (0, h / 2, -0.34), "M_Blau", 0, teilen=1)
    box((b, h * 0.45, 0.02), (0, h * 0.42, -0.33), "M_Creme", 0)
    ball(0.15, (0.95, 1.58, -0.32), "M_Gelb", 1.0, 14)
    for x, y, s in ((-0.95, 1.66, 1.0), (0.15, 1.78, 0.7)):
        for i in range(4):
            ball(0.10 * s, (x + 0.12 * s * i, y + 0.03 * (i % 2), -0.31), "M_Wand", 0.7, 9)
    x = [-b / 2 + b * i / 22 for i in range(23)]
    huegel([(q, 1.02 + 0.34 * abs(math.sin(q * 2.3 + 0.6)) + 0.06 * math.sin(q * 9)) for q in x], -0.26, "M_DachWerk")
    huegel([(q, 0.82 + 0.16 * math.sin(q * 2.0 + 1.0) + 0.05 * math.sin(q * 5)) for q in x], -0.18, "M_Blatt")
    huegel([(q, 0.56 + 0.14 * math.sin(q * 1.7 + 2.4) + 0.03 * math.sin(q * 6)) for q in x], -0.08, "M_Busch")
    huegel([(q, 0.26 + 0.05 * math.sin(q * 2.6)) for q in x], 0.0, "M_Wasser")
    huegel([(q, 0.10 + 0.06 * math.sin(q * 3.1 + 1)) for q in x], 0.06, "M_Blatt")
    for i in range(16):
        q = -1.5 + 0.2 * i
        y = 0.52 + 0.14 * math.sin(q * 1.7 + 2.4) + 0.03 * math.sin(q * 6)
        lathe([(0.055, 0), (0, 0.16)], (q + 0.03 * (i % 3), y, -0.05), "M_Busch" if i % 3 else "M_Blatt", 6)


def turm():
    lathe([(0.075, 0), (0.06, 0.22), (0.075, 0.23), (0.075, 0.26), (0, 0.26)], (0, 0, 0), "M_Stein", 12)
    lathe([(0.095, 0.26), (0, 0.38)], (0, 0, 0), "M_Rot", 12)
    box((0.03, 0.06, 0.02), (0, 0.17, 0.06), "M_Dunkel", 0)


def baumriese():
    rod(0.028, 0.18, (0, 0.09, 0), "M_Balken", "y", 7, 0)
    busch(0, 0.14, 0, 0.13, "M_Busch")
    busch(0, 0.24, 0, 0.09, "M_Blatt")


def felsnadel():
    fels(0, -0.03, 0, 0.13, "M_Stein", 1.0, 10)
    lathe([(0.075, 0), (0.05, 0.20), (0.02, 0.33), (0, 0.34)], (0.02, 0, 0), "M_Stein", 6, wobble=0.06)
    lathe([(0.045, 0), (0.025, 0.14), (0, 0.19)], (-0.09, 0, 0.02), "M_Fels", 6, wobble=0.06)


def boot():
    lathe([(0.05, 0), (0.10, 0.06), (0.085, 0.06), (0, 0.03)], (0, 0, 0), "M_Holz", 12)
    box((0.26, 0.03, 0.07), (0, 0.055, 0), "M_Holz", 0.012)
    rod(0.007, 0.28, (0, 0.20, 0), "M_Balken", "y", 6, 0)
    finish(mesh("Segel", [(0.012, 0.10, 0), (0.14, 0.12, 0), (0.012, 0.33, 0), (0.012, 0.10, 0.006), (0.14, 0.12, 0.006), (0.012, 0.33, 0.006)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]), 0, 1, "M_Creme")


def lagerfeuer():
    for a in (0, 60, 120):
        rod(0.012, 0.17, (0, 0.02, 0), "M_Balken", "x", 6, 0) if a == 0 else stange(0.012, 0.17, (0, 0.03, 0), "M_Balken", "y", 6, 0, rot=(0, 0, a))
    lathe([(0.045, 0.02), (0.05, 0.07), (0.02, 0.14), (0, 0.19)], (0, 0, 0), "M_Glut", 9)
    for i in range(4):
        ball(0.030 + 0.012 * i, (0.02 * (-1) ** i + 0.015 * i, 0.22 + 0.06 * i, -0.02), "M_Creme", 0.9, 8)


def pumpe():
    lathe([(0.20, 0), (0.20, 0.06), (0.12, 0.09), (0.105, 0.84), (0.135, 0.88), (0.135, 0.94), (0.05, 1.00), (0, 1.00)], (0, 0, 0), "M_DachWerk", 16, 0.008)
    rod(0.05, 0.36, (0.24, 0.72, 0.05), "M_DachWerk", "x", 11, 0.008)
    rod(0.055, 0.10, (0.42, 0.72, 0.10), "M_DachWerk", "y", 11, 0.008)
    rod(0.05, 0.10, (0.42, 0.74, 0.06), "M_DachWerk", "z", 11, 0.006)
    rod(0.085, 0.03, (0, 0.66, 0.125), "M_Dunkel", "z", 16, 0.004)
    rod(0.072, 0.03, (0, 0.66, 0.130), "M_Creme", "z", 16, 0)
    for a, m in ((-62, "M_Busch"), (-30, "M_Busch"), (30, "M_Gelb"), (62, "M_Rot")):
        box((0.012, 0.022, 0.006), (0.058 * math.sin(math.radians(a)), 0.66 + 0.058 * math.cos(math.radians(a)), 0.146), m, 0, rot=(0, 0, -a))
    for s in (-1, 1):
        box((0.035, 0.16, 0.05), (0, 0.98, s * 0.05), "M_Dunkel", 0.01)


def schwengel():
    box((0.70, 0.050, 0.045), (-0.27, 0.0, 0), "M_Holz", 0.012)
    rod(0.030, 0.16, (-0.62, 0.0, 0), "M_Rot", "z", 10, 0.006)
    rod(0.022, 0.15, (0, 0, 0), "M_Metall", "z", 9, 0)


def requisiten_dorf():
    def t(name, f):
        vor = set(bpy.data.objects)
        f()
        bpy.context.view_layer.update()
        e = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(e)
        for o in set(bpy.data.objects) - vor - {e}:
            if o.parent is None:
                o.parent = e
    for name, f in (("Bogen", bogenwaffe), ("Pfeil", pfeil), ("Scheibe", zielscheibe), ("Worfel", worfel), ("Windmast", windmast), ("Regal", packregal), ("Wanne", wanne),
                    ("Mischer", mischer), ("Thermometer", thermometer), ("Antrag", antrag), ("Siegel", siegel), ("Beetkasten", beetkasten), ("Beetpflanze", beetpflanze), ("Unkraut", unkraut), ("Giesskanne", giesskanne), ("Akten", lambda: aktenstapel(5)), ("Tal", tal), ("Turm", turm), ("Baumriese", baumriese),
                    ("Felsnadel", felsnadel), ("Boot", boot), ("Lagerfeuer", lagerfeuer), ("Pumpe", pumpe), ("Schwengel", schwengel), ("Zuber", zuber)):
        t(name, f)
    for i in (1, 2, 3):
        t("Ware_%d" % i, lambda: ware(i))
    t("Kornhaufen", lambda: (lathe([(0.42, 0), (0.30, 0.10), (0.14, 0.24), (0, 0.29)], (0, 0, 0), "M_Heu", 20, wobble=0.04), lathe([(0.20, 0), (0.09, 0.09), (0, 0.11)], (0.36, 0, 0.08), "M_Heu", 14, wobble=0.05)))
    t("Platte", lambda: (box((0.57, 0.05, 0.57), (0, 0.025, 0), "M_Holz", 0.02), rod(0.25, 0.012, (0, 0.050, 0), "M_Hellholz", "y", 24, 0)))
    t("Mischhebel", lambda: (rod(0.018, 0.30, (0, 0.16, 0), "M_Metall", "y", 8, 0), ball(0.045, (0, 0.32, 0), "M_Gelb", n=11), rod(0.045, 0.05, (0, 0, 0.02), "M_Metall", "z", 10, 0.005)))
    for i in range(4):
        t("Stempel_%d" % i, lambda: stempelgriff(i))
        t("Staender_%d" % i, lambda: staender(i))
    for i in range(3):
        t("Anliegen_%d" % i, lambda: zeichen(i))


_stempel = {}


def stempel(name, f, pos, grad=0, s=1.0):
    """Haeufiges Teil: einmal bauen, danach nur kopieren. Volle Regale und Beete dauern sonst Minuten."""
    if name not in _stempel:
        vor = set(bpy.data.objects)
        f()
        bpy.context.view_layer.update()
        neu = [o for o in bpy.data.objects if o not in vor]
        bpy.ops.object.select_all(action="DESELECT")
        for o in neu:
            o.select_set(True)
        bpy.context.view_layer.objects.active = neu[0]
        bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        o.data.transform(o.matrix_world)
        _stempel[name] = o.data.copy()
        _stempel[name].use_fake_user = True
        bpy.data.objects.remove(o)
    o = bpy.data.objects.new("Teil", _stempel[name].copy())
    bpy.context.collection.objects.link(o)
    o.matrix_world = Matrix.Translation(g(pos)) @ Matrix.Rotation(math.radians(grad), 4, "Z") @ Matrix.Scale(s, 4)
    return [o]


# ── Einrichtung, die mehrere Raeume brauchen ────────────────────────────────

def packplatz(x, z):
    weg("PACK", lambda: gross((x, 0, z), 0, lambda: packregal(True), 1.0))
    kol((x + 0.12, 0.6, z), (1.95, 1.2, 0.42))
    arbeit("PACK", x, 0.0, z, (0, 1.0, 2.05))


def hochregal(b, h, faecher, fuellen, tiefe=0.60):
    """Schweres Lagerregal, Blick nach +z."""
    n = max(2, round(b / 1.5) + 1)
    for i in range(n):
        for z in (0.06, tiefe):
            box((0.11, h, 0.11), (-b / 2 + b * i / (n - 1), h / 2, z), "M_Balken", 0.02)
    for f in range(faecher):
        y = 0.16 + (h - 0.25) * f / faecher
        box((b + 0.1, 0.07, tiefe + 0.06), (0, y, tiefe / 2 + 0.03), "M_Hellholz", 0.012, teilen=1)
        x = -b / 2 + 0.12
        while x < b / 2 - 0.45:
            x += fuellen(f, x, y + 0.035, tiefe / 2 + 0.04) * 1.25 + (0.35 if random.random() < 0.2 else 0)
    box((b + 0.16, 0.09, 0.12), (0, h, tiefe), "M_Balken", 0.02)


def lagerware(f, x, y, z):
    art = random.randrange(6)
    if art == 0:
        stempel("w2", lambda: ware(2), (x + 0.24, y, z), random.uniform(-6, 6), 1.05)
        return 0.52
    if art == 1:
        stempel("w3", lambda: ware(3), (x + 0.36, y, z), random.uniform(-3, 3), 1.05)
        return 0.76
    if art in (2, 3):
        stempel("w1", lambda: ware(1), (x + 0.15, y, z), random.uniform(0, 90), 1.35)
        return 0.34
    if art == 4:
        stempel("sack", lambda: sack(0, 0, 0, 0.17), (x + 0.20, y, z), random.uniform(-40, 40), 1.1)
        return 0.42
    m = random.choice(("M_Rot", "M_Gelb", "M_Blatt"))
    stempel("korb" + m, lambda: korb(0, 0, 0, 0.16, m), (x + 0.20, y, z), random.uniform(0, 90))
    return 0.42


def wimpelkette(x0, x1, y, z, n=11):
    farben = ("M_Rot", "M_Gelb", "M_DachWerk", "M_Creme")
    for i in range(n):
        q = (i + 0.5) / n
        yy = y - 0.30 * 4 * q * (1 - q)
        x = x0 + (x1 - x0) * q
        box(((x1 - x0) / n * 1.04, 0.014, 0.014), (x, yy, z), "M_Heu", 0, rot=(0, 0, -math.degrees(math.atan(0.30 * 4 * (1 - 2 * q) / (x1 - x0)))))
        lathe([(0.10, -0.012), (0.10, 0.012)], (x, yy - 0.07, z), farben[i % 4], 3, rot=(90, 0, 0))


def standuhr(x, z, grad=0, m="M_Holz"):
    def f():
        box((0.56, 0.24, 0.36), (0, 0.12, 0), m, 0.03)
        for s in (-1, 1):
            box((0.07, 1.05, 0.28), (s * 0.18, 0.75, 0), m, 0.015)
        box((0.40, 1.05, 0.03), (0, 0.75, -0.13), "M_Balken", 0)
        box((0.56, 0.52, 0.36), (0, 1.52, 0), m, 0.03)
        box((0.66, 0.09, 0.44), (0, 1.82, 0), "M_Balken", 0.025)
        rod(0.20, 0.02, (0, 1.52, 0.185), "M_Creme", "z", 20, 0.004)
        for i in range(12):
            box((0.010, 0.030, 0.006), (0.165 * math.sin(tau * i / 12), 1.52 + 0.165 * math.cos(tau * i / 12), 0.198), "M_Dunkel", 0, rot=(0, 0, -30 * i))
        box((0.014, 0.13, 0.006), (0.0, 1.57, 0.200), "M_Dunkel", 0)
        box((0.09, 0.014, 0.006), (0.035, 1.52, 0.200), "M_Dunkel", 0)
        schwing("Pendel", (0, 1.24, 0.02), [rod(0.010, 0.62, (0, 0.92, 0.02), "M_Metall", "y", 6, 0), rod(0.085, 0.03, (0, 0.60, 0.02), "M_Gelb", "z", 16, 0.006)], "z", 9, 48)
    gross((x, 0, z), grad, f, 1.0)
    kol((x, 0.9, z), (0.6, 1.8, 0.42), grad)


def ente(name, x, y, z, m="M_Gelb"):
    return [ball(0.10, (x, y, z), m, 0.8, 11), ball(0.065, (x, y + 0.11, z + 0.07), m, 1.0, 11), lathe([(0.026, 0), (0, 0.06)], (x, y + 0.105, z + 0.13), "M_Glut", 6, rot=(90, 0, 0)),
            ball(0.012, (x - 0.035, y + 0.135, z + 0.115), "M_Dunkel", n=6), ball(0.012, (x + 0.035, y + 0.135, z + 0.115), "M_Dunkel", n=6)]


def blume(x, y, z, m):
    rod(0.008, 0.16, (x, y + 0.08, z), "M_Blatt", "y", 5, 0)
    for i in range(5):
        ball(0.026, (x + 0.034 * math.cos(i * 1.257), y + 0.17, z + 0.034 * math.sin(i * 1.257)), m, 0.6, 7)
    ball(0.022, (x, y + 0.18, z), "M_Gelb", 0.8, 7)


# ── Bauernhof ───────────────────────────────────────────────────────────────

def farmhouse():
    b, t = 11.4, 8.8
    huelle(b, t, 3.2, 5.6, wand="M_Creme", sockel="M_WandRot", dach="M_Hellholz", sockelhoehe=1.25, binder=3)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: Heuboden hinter einem offenen Scheunentor mit Weizengarben
    def ballen(x, y, z, l=0.95, r=0.40):
        rod(r, l, (x, y + r, z), "M_Heu", "x", 14, 0.03)
        for s in (-1, 1):
            rod(r + 0.012, 0.05, (x + s * l * 0.26, y + r, z), "M_Balken", "x", 14, 0)
            rod(r * 0.55, l + 0.012, (x, y + r, z), "M_Sack", "x", 12, 0)
    for r, n in enumerate((5, 4, 3)):
        for i in range(n):
            ballen((i - (n - 1) / 2) * 1.02, 0.70 * r, hinten + 0.50 + 0.03 * (i % 2))
    kol((0, 1.0, hinten + 0.5), (5.3, 2.0, 1.0))
    for s in (-1, 1):                                                   # Garben
        for i in range(3):
            gross((s * (3.15 + 0.52 * i), 0, hinten + 0.45 + 0.1 * (i % 2)), 0, lambda: (lathe([(0.16, 0), (0.07, 0.42), (0.20, 0.86), (0, 0.95)], (0, 0, 0), "M_Heu", 11, wobble=0.08), lathe([(0.10, 0.38), (0.085, 0.42), (0.10, 0.48)], (0, 0, 0), "M_Rot", 11),
                [ball(0.035, (0.17 * math.cos(q * 0.9), 0.93 + 0.05 * (q % 2), 0.17 * math.sin(q * 0.9)), "M_Gelb", 2.0, 6) for q in range(7)]), 1.15)
        kol((s * 3.7, 0.5, hinten + 0.45), (1.7, 1.0, 0.7))
    # Arbeitsplatz: hier wird geworfelt
    x, z = 0.0, -1.35
    lathe([(1.25, 0), (1.22, 0.016), (0, 0.018)], (x, 0, z), "M_Sack", 28)
    weg("WHEAT", lambda: (gross((x, 0, z), 0, lambda: (tisch_klein(0, 0, 0.5, 0.34), None), 1.0), gross((x, 0.34, z), 0, worfel, 1.0), lathe([(0.17, 0), (0.08, 0.05), (0, 0.06)], (x, 0.37, z), "M_Heu", 14)))
    # Links: Muehlsteine, vom Goepel gedreht
    mx, mz = -b / 2 + 1.35, -0.75
    lathe([(0.78, 0), (0.80, 0.46), (0.70, 0.50), (0, 0.50)], (mx, 0, mz), "M_Ziegel", 20, 0.02)
    lathe([(0.66, 0.50), (0.66, 0.66), (0, 0.66)], (mx, 0, mz), "M_Stein", 22, 0.02)
    runde("Muehlstein", (mx, 0.78, mz), [lathe([(0.62, 0.67), (0.62, 0.86), (0.14, 0.88), (0, 0.84)], (mx, 0, mz), "M_Platte", 22, 0.02), rod(0.05, 1.1, (mx, 1.35, mz), "M_Balken", "y", 9, 0)] +
          [box((1.12, 0.022, 0.05), (mx, 0.885, mz), "M_Stein", 0, rot=(0, a, 0)) for a in (0, 60, 120)] + zahnrad(mx, 1.86, mz, 0.42, "y", "M_Holz", 12), "y", 192)
    box((0.14, 0.14, 1.9), (mx, 1.98, mz), "M_Balken", 0.03)
    lathe([(0.10, 1.02), (0.34, 1.42), (0.36, 1.42), (0.11, 0.98)], (mx + 0.24, 0, mz + 0.18), "M_Hellholz", 4, 0.01, rot=(0, 45, 0))
    kol((mx, 0.45, mz), (1.6, 0.9, 1.6))
    for i, (dx, dz) in enumerate(((0.05, 1.25), (0.55, 1.35), (0.25, 1.70))):
        sack(mx - 0.55 + dx, 0, mz + dz, 0.25)
    kol((mx - 0.25, 0.3, mz + 1.45), (1.0, 0.6, 0.8))
    # Rechts: Geraete, Saatgutregal, Pflug
    an_wand("rechts", b, t, -1.6, lambda: regal(2.2, 1.9, 4, lambda f, x_, y, z_: glas(f, x_, y, z_, ("M_Heu", "M_Gelb", "M_DachRoh", "M_Blatt")), 0.32, "M_WandRot"))
    kol((b / 2 - 0.18, 0.95, -1.6), (0.38, 1.9, 2.3))
    def geraete():
        box((1.9, 0.09, 0.05), (0, 1.55, 0.06), "M_Holz", 0.015)
        for i in range(4):
            q = -0.72 + 0.48 * i
            rod(0.022, 1.25, (q, 0.95, 0.12), "M_Hellholz", "y", 7, 0)
            if i % 2:
                [box((0.018, 0.24, 0.018), (q + 0.06 * k, 0.24, 0.12), "M_Metall", 0) for k in (-1, 0, 1)], box((0.15, 0.022, 0.022), (q, 0.36, 0.12), "M_Metall", 0)
            else:
                box((0.36, 0.045, 0.05), (q, 0.33, 0.13), "M_Balken", 0.01), [box((0.016, 0.10, 0.016), (q - 0.15 + 0.06 * k, 0.27, 0.13), "M_Hellholz", 0) for k in range(6)]
    an_wand("rechts", b, t, 0.85, geraete)
    # Vorn rechts: Brotzeit
    px, pz = b / 2 - 1.75, t / 2 - 1.55
    teppich(px, pz, 1.05, "M_WandRot")
    tisch(px, pz, 1.25, 0.75, 0.42)
    lathe([(0, 0), (0.13, 0.01), (0.15, 0.06), (0.10, 0.13), (0, 0.14)], (px - 0.22, 0.42, pz), "M_Hellholz", 14)
    lathe([(0.11, 0), (0.11, 0.07), (0, 0.07)], (px + 0.12, 0.42, pz + 0.12), "M_Gelb", 14)
    lathe([(0.06, 0), (0.09, 0.09), (0.05, 0.18), (0.07, 0.22), (0, 0.19)], (px + 0.38, 0.42, pz - 0.10), "M_DachWerk", 11)
    becher(px - 0.42, 0.42, pz + 0.18)
    for q in ((-0.25, 0.68), (0.35, 0.72), (0.0, -0.70)):
        hocker(px + q[0], pz + q[1])
    # Vorn links: Huhn auf dem Nest als eigenes Detail
    nx, nz = -b / 2 + 1.05, t / 2 - 0.9
    gross((nx, 0, nz), 10, lambda: kiste(0, 0, 0, 0.36), 1.6)
    lathe([(0.27, 0), (0.30, 0.10), (0.20, 0.08), (0, 0.05)], (nx, 0.56, nz), "M_Heu", 14, wobble=0.06)
    for i in range(3):
        ball(0.055, (nx - 0.20 + 0.12 * i, 0.66, nz + 0.16), "M_Creme", 1.25, 9)
    schwing("Huhn", (nx, 0.62, nz - 0.03), [ball(0.17, (nx, 0.76, nz - 0.03), "M_Wand", 0.85, 12), ball(0.085, (nx + 0.12, 0.95, nz + 0.02), "M_Wand", 1.0, 11), lathe([(0.024, 0), (0, 0.06)], (nx + 0.19, 0.95, nz + 0.03), "M_Glut", 6, rot=(0, 0, -90)),
                                             ball(0.030, (nx + 0.12, 1.04, nz + 0.02), "M_Rot", 1.2, 7), ball(0.022, (nx + 0.08, 1.03, nz + 0.02), "M_Rot", 1.2, 7), ball(0.012, (nx + 0.175, 0.975, nz + 0.07), "M_Dunkel", n=6),
                                             lathe([(0.09, 0), (0.05, 0.14), (0, 0.18)], (nx - 0.13, 0.80, nz - 0.03), "M_Wand", 8, rot=(0, 0, 48))], "z", 5, 60)
    kol((nx, 0.4, nz), (0.7, 0.8, 0.7))
    gross((nx + 1.05, 0, nz + 0.25), 0, lambda: fass(0, 0, 0, oben="M_Heu"), 1.6)
    kol((nx + 1.05, 0.3, nz + 0.25), (0.5, 0.6, 0.5))
    fensterreihe(b, t, links=(-2.6, 1.6), rechts=(2.6,), vorn=(-2.8, 2.8), y=2.15)
    for p in (-4.4, 4.4):
        an_wand("hinten", b, t, p, lambda: innenfenster(2.2, 0.9, 1.05, False))
    haengelampe(-1.9, 2.05, -0.4, 0.6, "Mitte", 1.8)
    haengelampe(1.9, 2.05, -0.4, 0.6, "Mitte2", 1.8)
    haengelampe(px, 2.0, pz, 0.6, "Tisch", 1.7)
    haengelampe(-3.6, 2.05, 2.0, 0.6, "Links", 1.6)
    arbeit("WHEAT", x, 0.0, z, (0, 1.10, 1.75))
    platz(1, mx + 1.35, mz + 0.55, -90)
    platz(2, 3.1, -2.35, 150)
    platz(3, b / 2 - 1.15, 0.75, 90)
    platz(4, -2.6, -2.45, -160)


def tisch_klein(x, z, b, h):
    box((b, 0.05, b * 0.8), (x, h - 0.025, z), "M_Hellholz", 0.015)
    for a in (-1, 1):
        for q in (-1, 1):
            box((0.06, h - 0.05, 0.06), (x + a * (b / 2 - 0.06), (h - 0.05) / 2, z + q * (b * 0.4 - 0.06)), "M_Balken", 0.012)


# ── Jaegerhuette ────────────────────────────────────────────────────────────

def hunter_hut():
    b, t = 9.4, 9.6
    huelle(b, t, 2.9, 4.9, wand="M_Hellholz", dach="M_Holz", binder=3)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: Schiessstand mit schwingenden Scheiben vor einer Strohwand
    for r in range(4):
        for i in range(5):
            box((0.72, 0.46, 0.46), (-1.46 + 0.73 * i + (0.18 if r % 2 else -0.05), 0.25 + 0.47 * r, hinten + 0.42), "M_Heu", 0.05, rot=(0, random.uniform(-3, 3), 0))
            box((0.74, 0.03, 0.47), (-1.46 + 0.73 * i + (0.18 if r % 2 else -0.05), 0.25 + 0.47 * r, hinten + 0.425), "M_Sack", 0)
    kol((0, 1.0, hinten + 0.42), (4.0, 2.0, 0.6))
    z = hinten + 1.25
    for s in (-1, 1):
        box((0.13, 2.3, 0.13), (s * 1.75, 1.15, z), "M_Balken", 0.03)
        box((0.09, 0.8, 0.09), (s * 1.50, 1.98, z), "M_Holz", 0.02, rot=(0, 0, s * 45))
        kol((s * 1.75, 1.0, z), (0.2, 2.0, 0.2))
    box((3.9, 0.14, 0.14), (0, 2.22, z), "M_Balken", 0.03)
    def scheiben():
        for i, l in enumerate((1.0, 0.8, 1.2)):
            x = (i - 1) * 0.78
            schwing("Scheibe%d" % i, (x, 2.15, z), [rod(0.010, l, (x, 2.15 - l / 2, z), "M_Heu", "y", 5, 0), rod(0.21, 0.07, (x, 2.15 - l, z), "M_Balken", "z", 18, 0.012),
                                                 rod(0.19, 0.07, (x, 2.15 - l, z + 0.004), "M_Hellholz", "z", 18, 0), rod(0.13, 0.07, (x, 2.15 - l, z + 0.008), "M_Rot", "z", 18, 0), rod(0.05, 0.07, (x, 2.15 - l, z + 0.012), "M_Creme", "z", 14, 0)], "z", 9 + i * 2, 48 + 8 * i)
    weg("MEAT", scheiben)
    for x, y in ((-1.1, 1.2), (0.35, 0.8), (1.25, 1.35)):                # Pfeile vom Ueben
        gross((x, y, hinten + 0.80), 0, pfeil, 1.0)
    box((2.2, 0.05, 0.12), (0, 0.022, z + 2.85), "M_Rot", 0.01)         # Abwurflinie
    # Links: Kamin, davor Fell und Sessel
    def kamin_links():
        kamin(0, 0, 1.7)
        sims(0, 1.42, 0.72, 1.1)
    gross((-b / 2, 0, 0.35), 90, kamin_links, 1.0)
    kol((-b / 2 + 0.45, 1.0, 0.35), (1.0, 2.0, 1.9))
    lathe([(0.95, 0), (0.92, 0.03), (0, 0.035)], (-b / 2 + 2.05, 0, 0.45), "M_DachRoh", 15, wobble=0.10)
    lathe([(0.62, 0.02), (0.60, 0.042), (0, 0.045)], (-b / 2 + 2.05, 0, 0.45), "M_Creme", 13, wobble=0.12)
    def sessel():
        box((0.74, 0.26, 0.66), (0, 0.22, 0), "M_WandRot", 0.07)
        box((0.74, 0.70, 0.18), (0, 0.56, -0.30), "M_WandRot", 0.07)
        for s in (-1, 1):
            box((0.16, 0.42, 0.66), (s * 0.36, 0.30, 0), "M_WandRot", 0.06)
        box((0.46, 0.09, 0.46), (0, 0.38, 0.04), "M_Creme", 0.04)
    gross((-b / 2 + 2.15, 0, 1.95), 215, sessel, 1.0)
    kol((-b / 2 + 2.15, 0.35, 1.95), (0.8, 0.7, 0.8))
    # Links hinten: Raeucherkammer mit Wuersten und Schinken
    rx, rz = -b / 2 + 0.75, hinten + 1.1
    for s in (-1, 1):
        for q in (-1, 1):
            box((0.09, 1.9, 0.09), (rx + s * 0.50, 0.95, rz + q * 0.42), "M_Balken", 0.02)
    for y in (1.45, 1.85):
        for q in (-0.3, 0.0, 0.3):
            rod(0.018, 1.05, (rx, y, rz + q), "M_Holz", "x", 6, 0)
    for i in range(6):
        lathe([(0, 0), (0.035, 0.03), (0.040, 0.14), (0.034, 0.25), (0, 0.28)], (rx - 0.40 + 0.16 * i, 1.16, rz + 0.3 * (i % 3 - 1)), "M_Rot" if i % 2 else "M_DachRoh", 9)
    for i in range(3):
        lathe([(0, 0), (0.11, 0.06), (0.10, 0.20), (0.03, 0.34), (0, 0.36)], (rx - 0.30 + 0.30 * i, 1.48, rz + 0.3 * (1 - i)), "M_Bluete", 11)
    gross((rx, 0.02, rz), 0, lambda: feuer(0, 0, 0, 0.8, True, "Rauchfeuer"), 1.0)
    anker("Feuer_Rauch", (rx + 0.5, 0.5, rz + 0.3))
    kol((rx, 0.9, rz), (1.15, 1.8, 1.0))
    # Rechts: Bogenwand und Werkbank fuer Pfeile
    def bogenwand():
        box((2.3, 0.95, 0.05), (0, 1.55, 0.04), "M_Holz", 0.02)
        for i in range(4):
            gross((-0.80 + 0.53 * i, 1.55, 0.18), 90, bogenwaffe, 0.95)
    an_wand("rechts", b, t, -1.9, bogenwand)
    werkbank(b / 2 - 0.45, -1.9, 1.9, -90)
    for i in range(5):
        gross((b / 2 - 0.42 + 0.04 * (i % 2), 0.54 + 0.018 * i, -2.25 + 0.07 * i), 4 * i, pfeil, 0.9)
    def koecher(x, z):
        lathe([(0.10, 0), (0.12, 0.55), (0.105, 0.55), (0, 0.10)], (x, 0, z), "M_DachRoh", 12, 0.008)
        for i in range(5):
            a = i * 1.3
            rod(0.008, 0.40, (x + 0.05 * math.cos(a), 0.55, z + 0.05 * math.sin(a)), "M_Hellholz", "y", 5, 0)
            box((0.05, 0.10, 0.006), (x + 0.05 * math.cos(a), 0.72, z + 0.05 * math.sin(a)), ("M_Rot", "M_Blau")[i % 2], 0, rot=(0, 40 * i, 0))
    koecher(b / 2 - 0.35, -0.65)
    koecher(b / 2 - 0.62, -0.42)
    # Rechts vorn: Bett und Schrank
    def bett():
        box((1.9, 0.22, 0.95), (0, 0.22, 0), "M_Holz", 0.04)
        box((1.78, 0.14, 0.85), (0, 0.37, 0), "M_Creme", 0.05)
        box((1.25, 0.09, 0.90), (0.26, 0.45, 0), "M_Busch", 0.04, teilen=2)
        box((0.40, 0.13, 0.62), (-0.68, 0.48, 0), "M_Wand", 0.05)
        for s in (-1, 1):
            box((0.10, 0.75 if s < 0 else 0.52, 0.98), (s * 0.95, 0.37 if s < 0 else 0.26, 0), "M_Balken", 0.03)
    gross((b / 2 - 0.62, 0, 1.35), 90, bett, 1.0)
    kol((b / 2 - 0.62, 0.3, 1.35), (1.0, 0.6, 2.0))
    gross((b / 2 - 0.55, 0, t / 2 - 0.65), 0, lambda: fass(0, 0, 0, oben="M_Rot"), 1.7)
    gross((b / 2 - 1.25, 0, t / 2 - 0.55), 0, lambda: kiste(0, 0, 0, 0.3, 8), 1.5)
    kol((b / 2 - 0.9, 0.3, t / 2 - 0.6), (1.2, 0.6, 0.6))
    # Geweihe an der Wand, Trophaeenschild
    for p in (-1.0, 1.0):
        def geweih():
            box((0.34, 0.42, 0.05), (0, 2.35, 0.04), "M_Balken", 0.05)
            for s in (-1, 1):
                stange(0.022, 0.42, (s * 0.15, 2.55, 0.12), "M_Creme", "y", 7, 0, rot=(12, 0, -s * 38))
                stange(0.016, 0.22, (s * 0.26, 2.60, 0.14), "M_Creme", "y", 6, 0, rot=(12, 0, s * 12))
                stange(0.016, 0.18, (s * 0.33, 2.74, 0.15), "M_Creme", "y", 6, 0, rot=(12, 0, -s * 70))
        an_wand("hinten", b, t, p * 3.0, geweih)
    # Eigenes Detail: Falke auf der Stange
    fx, fz = 2.75, hinten + 1.15
    rod(0.035, 1.15, (fx, 0.57, fz), "M_Balken", "y", 8, 0)
    rod(0.030, 0.50, (fx, 1.15, fz), "M_Holz", "x", 8, 0)
    lathe([(0.20, 0), (0.18, 0.05)], (fx, 0, fz), "M_Stein", 12)
    schwing("Falke", (fx, 1.18, fz), [lathe([(0, 0), (0.09, 0.07), (0.10, 0.18), (0.05, 0.30), (0, 0.31)], (fx, 1.17, fz), "M_DachRoh", 11), ball(0.075, (fx, 1.51, fz + 0.02), "M_Creme", 0.95, 11), lathe([(0.022, 0), (0, 0.055)], (fx, 1.505, fz + 0.085), "M_Gelb", 6, rot=(100, 0, 0)),
                                      ball(0.014, (fx - 0.035, 1.53, fz + 0.075), "M_Dunkel", n=6), ball(0.014, (fx + 0.035, 1.53, fz + 0.075), "M_Dunkel", n=6)] +
            [box((0.035, 0.27, 0.12), (fx + s * 0.095, 1.32, fz - 0.02), "M_Balken", 0.015, rot=(0, 0, s * 7)) for s in (-1, 1)], "y", 26, 150)
    fensterreihe(b, t, links=(-1.6, 2.7), rechts=(0.15, 2.9), vorn=(-2.4, 2.4))
    haengelampe(-1.35, 2.0, -0.6, 0.5, "Links", 1.7)
    haengelampe(1.35, 2.0, -0.6, 0.5, "Rechts", 1.7)
    haengelampe(0.0, 2.05, 2.6, 0.5, "Vorn", 1.7)
    arbeit("MEAT", 0, 0.0, z, (0, 1.15, 3.1))
    platz(1, b / 2 - 1.35, -1.85, 90)
    platz(2, -b / 2 + 1.75, hinten + 1.3, -90)


# ── Taverne ─────────────────────────────────────────────────────────────────

def bierkrug(x, y, z):
    lathe([(0.060, 0), (0.064, 0.13), (0, 0.13)], (x, y, z), "M_Gelb", 11, 0.004)
    ball(0.062, (x, y + 0.14, z), "M_Creme", 0.45, 10)
    box((0.028, 0.08, 0.02), (x + 0.075, y + 0.065, z), "M_Hellholz", 0.006)


def tavern():
    b, t = 11.8, 9.0
    huelle(b, t, 3.1, 5.2, wand="M_WandRosa", sockel="M_Holz", dach="M_Holz", binder=2)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: Buehne mit Vorhang, Trommeln und Laute
    box((4.6, 0.20, 1.35), (0, 0.10, hinten + 0.68), "M_Hellholz", 0.03, teilen=2)
    kol((0, 0.35, hinten + 0.68), (4.6, 0.7, 1.35))
    box((4.4, 2.5, 0.06), (0, 1.45, hinten + 0.10), "M_WandRot", 0, teilen=3)
    for s in (-1, 1):
        for i in range(4):
            lathe([(0.12, 0), (0.09, 1.2), (0.11, 2.45)], (s * (2.28 - 0.17 * i), 0.20, hinten + 0.25 + 0.05 * (i % 2)), "M_Rot", 9)
        lathe([(0.24, 0), (0.24, 0.03)], (s * 2.05, 1.15, hinten + 0.27), "M_Gelb", 12)
    box((4.9, 0.30, 0.22), (0, 2.78, hinten + 0.25), "M_Balken", 0.04)
    for i in range(9):
        lathe([(0.27, -0.02), (0.27, 0.02)], (-2.12 + 0.53 * i, 2.62, hinten + 0.38), ("M_Rot", "M_Gelb")[i % 2], 14, rot=(90, 0, 0))
    def trommel(x, z, r, h, m):
        lathe([(r * 0.92, 0), (r, h * 0.5), (r * 0.92, h), (0, h)], (x, 0.20, z), m, 16, 0.01)
        lathe([(r * 0.95, h - 0.02), (r * 0.95, h + 0.025), (0, h + 0.03)], (x, 0.20, z), "M_Creme", 16)
    trommel(-1.15, hinten + 0.75, 0.30, 0.42, "M_DachWerk")
    trommel(-0.55, hinten + 0.62, 0.22, 0.34, "M_Gelb")
    def laute():
        lathe([(0, -0.02), (0.20, 0.0), (0.22, 0.12), (0.13, 0.30), (0.03, 0.40)], (0, 0, 0), "M_DachRoh", 14, rot=(0, 0, 0))
        rod(0.022, 0.55, (0, 0.62, 0), "M_Balken", "y", 7, 0)
        rod(0.06, 0.02, (0, 0.13, 0.215), "M_Dunkel", "z", 12, 0)
    gross((0.75, 0.22, hinten + 0.55), -14, laute, 1.15)
    def notenstaender():
        rod(0.016, 0.85, (0, 0.42, 0), "M_Dunkel", "y", 6, 0)
        box((0.42, 0.30, 0.02), (0, 0.92, 0), "M_Hellholz", 0.01, rot=(-22, 0, 0))
        box((0.34, 0.22, 0.01), (0, 0.925, 0.018), "M_Creme", 0, rot=(-22, 0, 0))
    gross((1.45, 0.20, hinten + 0.70), -20, notenstaender, 1.0)
    # Tanzflaeche: hier wird getanzt
    x, z = 0.0, -1.55
    for i in range(6):
        for k in range(3):
            box((0.58, 0.022, 0.58), (x - 1.5 + 0.60 * i, 0.004, z - 0.60 + 0.60 * k), ("M_Diele", "M_Hellholz")[(i + k) % 2], 0.006)
    # Links: Theke mit Faessern
    tx = -b / 2 + 1.55
    box((0.62, 0.62, 3.1), (tx, 0.31, -0.55), "M_Holz", 0.03, teilen=2)
    box((0.80, 0.08, 3.3), (tx, 0.66, -0.55), "M_Hellholz", 0.03, teilen=2)
    for i in range(5):
        box((0.03, 0.44, 0.46), (tx + 0.32, 0.32, -1.80 + 0.62 * i), "M_WandRot", 0.015)
    kol((tx, 0.35, -0.55), (0.82, 0.7, 3.3))
    for i, q in enumerate((-1.75, -1.1, 0.35, 0.75)):
        bierkrug(tx + 0.10 * (-1) ** i, 0.70, q)
    lathe([(0.10, 0), (0.15, 0.03), (0.15, 0.05), (0, 0.04)], (tx, 0.70, -0.35), "M_Creme", 14)
    for i in range(5):
        ball(0.040, (tx + 0.06 * math.cos(i * 1.26), 0.77, -0.35 + 0.06 * math.sin(i * 1.26)), "M_Heu", 0.8, 7)
    for i in range(4):                                                  # liegende Faesser an der Wand
        for k in range(2 if i < 3 else 1):
            y, q = 0.42 + 0.80 * k, -1.75 + 0.80 * i + 0.40 * k
            rod(0.36, 0.72, (-b / 2 + 0.42, y, q), "M_Holz", "x", 14, 0.03)
            for d in (-0.22, 0.22):
                rod(0.372, 0.05, (-b / 2 + 0.42 + d, y, q), "M_Dunkel", "x", 14, 0)
            rod(0.022, 0.12, (-b / 2 + 0.84, y - 0.18, q), "M_Gelb", "x", 7, 0)
    kol((-b / 2 + 0.42, 0.8, -0.6), (0.85, 1.6, 3.4))
    an_wand("links", b, t, -0.6, lambda: geschirr(2.05, 2.6))
    # Rechts: Tische zum Sitzen, Kamin
    def kamin_rechts():
        kamin(0, 0, 1.7)
        sims(0, 1.42, 0.72, 1.1)
    gross((b / 2, 0, -1.25), -90, kamin_rechts, 1.0)
    kol((b / 2 - 0.45, 1.0, -1.25), (1.0, 2.0, 1.9))
    for i, (px, pz) in enumerate(((3.65, 1.05), (3.75, 3.15), (-3.55, 2.85))):
        lathe([(0.62, 0.42), (0.64, 0.47), (0.60, 0.50), (0, 0.50)], (px, 0, pz), "M_Hellholz", 20, 0.01)
        lathe([(0.24, 0), (0.10, 0.10), (0.09, 0.44)], (px, 0, pz), "M_Balken", 12)
        kol((px, 0.25, pz), (1.1, 0.5, 1.1))
        for k in range(4):
            a = 0.6 + k * tau / 4 + i
            hocker(px + 0.95 * math.cos(a), pz + 0.95 * math.sin(a), 0.27, 0.18)
        for k in range(3):
            a = k * 2.1 + i
            bierkrug(px + 0.34 * math.cos(a), 0.50, pz + 0.34 * math.sin(a))
        lathe([(0.045, 0), (0.055, 0.09), (0, 0.09)], (px, 0.50, pz), "M_Creme", 10)
        ball(0.028, (px, 0.625, pz), "M_Glut", 1.6, 8)
    wimpelkette(-b / 2 + 0.3, 0, 2.85, -0.2)
    wimpelkette(0, b / 2 - 0.3, 2.85, -0.2)
    wimpelkette(-b / 2 + 0.3, b / 2 - 0.3, 2.95, 2.6, 19)
    an_wand("rechts", b, t, 2.1, lambda: bild(0, 1.8, "M_Bluete", "M_DachWerk"))
    # Eigenes Detail: Dartscheibe und ein Papagei auf der Schaukel
    an_wand("links", b, t, 2.65, lambda: (rod(0.34, 0.06, (0, 1.75, 0.05), "M_Balken", "z", 20, 0.01), [rod(0.30 - 0.075 * i, 0.06, (0, 1.75, 0.055 + 0.004 * i), ("M_Creme", "M_Rot", "M_Creme", "M_Rot")[i], "z", 20, 0) for i in range(4)]))
    sx, sy, sz = -2.7, 2.05, 0.9
    schwing("Papagei", (sx, 3.0, sz), [rod(0.008, 0.90, (sx + s * 0.14, 2.52, sz), "M_Heu", "y", 5, 0) for s in (-1, 1)] + [rod(0.016, 0.34, (sx, sy, sz), "M_Holz", "x", 7, 0),
        lathe([(0, 0), (0.07, 0.06), (0.075, 0.16), (0.03, 0.25), (0, 0.26)], (sx, sy, sz), "M_Blatt", 11), ball(0.065, (sx, sy + 0.30, sz + 0.01), "M_Rot", 1.0, 11), lathe([(0.028, 0), (0, 0.06)], (sx, sy + 0.295, sz + 0.06), "M_Gelb", 7, rot=(120, 0, 0)),
        ball(0.012, (sx - 0.035, sy + 0.32, sz + 0.05), "M_Dunkel", n=6), ball(0.012, (sx + 0.035, sy + 0.32, sz + 0.05), "M_Dunkel", n=6), box((0.05, 0.28, 0.02), (sx, sy - 0.08, sz - 0.06), "M_Blau", 0.008, rot=(14, 0, 0))], "x", 8, 84)
    fensterreihe(b, t, links=(1.35,), rechts=(0.65, 3.1), vorn=(-4.3, 4.3))
    for p in (-4.1, 4.1):
        an_wand("hinten", b, t, p, lambda: innenfenster(1.95, 0.9, 1.1))
    haengelampe(-1.6, 2.05, -1.2, 0.5, "Buehne", 1.8)
    haengelampe(1.6, 2.05, -1.2, 0.5, "Buehne2", 1.8)
    haengelampe(3.6, 2.0, 2.1, 0.55, "Tische", 1.7)
    haengelampe(-3.5, 2.0, 2.0, 0.55, "Ecke", 1.7)
    arbeit("DANCE", x, 0.015, z, (0, 1.25, 2.35))
    platz(1, tx - 0.62, 0.55, 90)
    platz(2, 2.45, 0.35, 120)


# ── Badehaus ────────────────────────────────────────────────────────────────

def saeule(x, z, h, m="M_Creme"):
    lathe([(0.26, 0), (0.26, 0.12), (0.19, 0.20), (0.165, 1.2), (0.16, h - 0.32), (0.21, h - 0.24), (0.27, h - 0.12), (0.27, h)], (x, 0, z), m, 16, 0.01)
    kol((x, h / 2, z), (0.45, h, 0.45))


def bathhouse():
    b, t = 11.6, 9.4
    huelle(b, t, 3.3, 5.1, wand="M_Creme", sockel="M_DachWerk", dach="M_Hellholz", sockelhoehe=1.10, binder=3)
    steinboden(b, t, "M_Platte", 0.95)
    hinten = -t / 2
    # Blickfang: grosses Becken zwischen Saeulen, Wasserfall aus der Wand
    bz = hinten + 1.35
    for s in (-1, 1):
        box((0.36, 0.46, 2.5), (s * 2.55, 0.23, bz), "M_Stein", 0.05, teilen=1)
        box((5.4, 0.46, 0.36), (0, 0.23, bz + s * 1.08), "M_Stein", 0.05, teilen=2)
    box((5.6, 0.08, 0.50), (0, 0.49, bz + 1.08), "M_Platte", 0.02, teilen=1)
    box((4.9, 0.30, 1.9), (0, 0.15, bz), "M_DachWerk", 0)
    puls("Becken", (0, 0.36, bz), [box((4.85, 0.05, 1.86), (0, 0.36, bz), "M_Wasser", 0, teilen=2)], 0.012, 72)
    kol((0, 0.4, bz), (5.6, 0.8, 2.6))
    for s in (-1, 1):
        saeule(s * 2.95, bz + 1.1, 3.25)
    box((1.3, 1.35, 0.40), (0, 1.75, hinten + 0.18), "M_Stein", 0.06, teilen=1)
    lathe([(0.24, 0), (0.30, 0.20), (0.24, 0.42), (0, 0.45)], (0, 1.62, hinten + 0.38), "M_Gelb", 14)       # goldenes Frettchengesicht speit Wasser
    for s in (-1, 1):
        ball(0.075, (s * 0.20, 2.04, hinten + 0.42), "M_Gelb", 1.0, 9)
        ball(0.030, (s * 0.10, 1.90, hinten + 0.64), "M_Dunkel", n=7)
    schieb("Fall", (0, 1.0, hinten + 0.75), [box((0.30, 1.35, 0.06), (0, 1.02, hinten + 0.72), "M_Wasser", 0.02, teilen=1)], [(0, (0, 0, 0)), (12, (0, 0.03, 0.01)), (24, (0, 0, 0))])
    for i, (x, z) in enumerate(((0.05, 0.10), (0.35, 0.02), (-0.30, 0.06), (0.15, 0.30), (-0.15, 0.28))):
        ball(0.10 - 0.01 * i, (x, 0.39, hinten + 0.78 + z), "M_Creme", 0.6, 8)
    # Entchen schwimmt als eigenes Detail im Kreis
    runde("Ente", (1.35, 0.44, bz), ente("Ente", 1.35, 0.46, bz + 0.55), "y", 288)
    # Arbeitsplatz: Zuber mit Mischer
    x, z = 0.0, -0.55
    lathe([(1.15, 0), (1.12, 0.018), (0, 0.02)], (x, 0, z), "M_Hellholz", 28)
    weg("BATH", lambda: (gross((x, 0, z), 0, wanne, 1.0), gross((x, 0, z), 0, mischer, 1.0), gross((x + 0.86, 0, z), 0, thermometer, 1.0), lathe([(0.53, 0.37), (0, 0.375)], (x, 0, z), "M_Wasser", 24),
                         gross((x, 0.98, z - 0.52), 0, lambda: (rod(0.018, 0.30, (0, 0.16, 0), "M_Metall", "y", 8, 0), ball(0.045, (0, 0.32, 0), "M_Gelb", n=11)), 1.0)))
    kol((x, 0.25, z), (1.1, 0.5, 1.1))
    # Links: Schwitzstube mit heissen Steinen
    ox, oz = -b / 2 + 0.85, -1.05
    box((1.15, 0.70, 1.15), (ox, 0.35, oz), "M_Ziegel", 0.05, teilen=1)
    box((1.22, 0.08, 1.22), (ox, 0.72, oz), "M_Dunkel", 0.02)
    puls("Glut", (ox + 0.56, 0.30, oz), [box((0.06, 0.26, 0.42), (ox + 0.57, 0.30, oz), "M_Glut", 0.02)], 0.06)
    for i in range(12):
        fels(ox - 0.33 + 0.22 * (i % 4), 0.72 + 0.10 * (i // 8), oz - 0.26 + 0.26 * ((i // 4) % 3) * (1 if i < 8 else 0.6), 0.15, "M_Fels", n=9)
    schieb("Dampf", (ox, 1.0, oz), [ball(0.11, (ox - 0.15, 1.0, oz), "M_Creme", 0.9, 9), ball(0.08, (ox + 0.16, 1.18, oz + 0.12), "M_Creme", 0.9, 9), ball(0.06, (ox, 1.36, oz - 0.1), "M_Creme", 0.9, 8)], [(0, (0, -0.4, 0)), (110, (0, 1.3, 0)), (111, (0, -0.4, 0)), (118, (0, -0.4, 0))])
    kol((ox, 0.45, oz), (1.25, 0.9, 1.25))
    anker("Feuer_Steine", (ox + 0.85, 0.5, oz))
    for i in range(2):
        box((0.62, 0.08, 2.1), (-b / 2 + 0.36 + 0.56 * (1 - i), 0.32 + 0.34 * i, 1.35), "M_Hellholz", 0.02, teilen=1)
        for q in (-0.9, 0.9):
            box((0.50, 0.28 + 0.34 * i, 0.10), (-b / 2 + 0.36 + 0.56 * (1 - i), 0.14 + 0.17 * i, 1.35 + q), "M_Balken", 0.02)
    kol((-b / 2 + 0.62, 0.35, 1.35), (1.2, 0.7, 2.1))
    gross((-b / 2 + 0.95, 0.36, 0.75), 0, lambda: zuber(0.13, 0.17), 1.0)
    # Rechts: Handtuchregal, Seifen, Spiegel und Waschtisch
    def tuecher(f, x_, y, z_):
        m = ("M_Bluete", "M_DachWerk", "M_Creme", "M_Gelb")[(f + int(x_ * 5)) % 4]
        for k in range(3):
            box((0.32, 0.075, 0.24), (x_ + 0.18, y + 0.04 + 0.08 * k, z_), m, 0.03)
        return 0.40
    an_wand("rechts", b, t, -1.35, lambda: regal(2.3, 1.95, 4, tuecher, 0.36, "M_DachWerk"))
    kol((b / 2 - 0.2, 0.95, -1.35), (0.42, 1.95, 2.4))
    def waschtisch():
        box((1.7, 0.62, 0.52), (0, 0.31, 0.28), "M_Hellholz", 0.03)
        box((1.8, 0.07, 0.60), (0, 0.65, 0.30), "M_Platte", 0.02)
        for s in (-1, 1):
            lathe([(0.08, 0), (0.20, 0.09), (0.21, 0.11), (0.17, 0.11), (0, 0.05)], (s * 0.45, 0.68, 0.32), "M_Wand", 16)
            lathe([(0.165, 0.09), (0, 0.092)], (s * 0.45, 0.68, 0.32), "M_Wasser", 14)
            lathe([(0.33, 0), (0.33, 0.04), (0.28, 0.05)], (s * 0.45, 1.45, 0.04), "M_Gelb", 20, rot=(90, 0, 0))
            lathe([(0.27, 0.052), (0, 0.054)], (s * 0.45, 1.45, 0.04), "M_Scheibe", 20, rot=(90, 0, 0))
        for i in range(3):
            box((0.10, 0.05, 0.07), (-0.10 + 0.10 * i, 0.71, 0.22), ("M_Bluete", "M_Gelb", "M_Blatt")[i], 0.018)
    an_wand("rechts", b, t, 1.55, waschtisch)
    kol((b / 2 - 0.3, 0.35, 1.55), (0.65, 0.7, 1.85))
    # Vorn: Ruheliegen und Gruenpflanzen
    for i, q in enumerate((3.05, 4.35)):
        def liege():
            box((0.72, 0.08, 1.25), (0, 0.26, 0.15), "M_Hellholz", 0.02)
            box((0.72, 0.08, 0.62), (0, 0.42, -0.62), "M_Hellholz", 0.02, rot=(38, 0, 0))
            box((0.62, 0.07, 1.15), (0, 0.33, 0.15), ("M_Bluete", "M_DachWerk")[i], 0.03)
            for s in (-1, 1):
                box((0.07, 0.24, 1.1), (s * 0.30, 0.12, 0.15), "M_Balken", 0.015)
        gross((q, 0, t / 2 - 1.15), 180, liege, 1.0)
        kol((q, 0.2, t / 2 - 1.15), (0.75, 0.4, 1.6))
    for x_, z_, r in ((-b / 2 + 0.5, t / 2 - 0.55, 0.28), (-b / 2 + 1.25, t / 2 - 0.5, 0.22), (b / 2 - 0.45, t / 2 - 0.45, 0.24), (-4.2, hinten + 0.6, 0.30), (4.2, hinten + 0.6, 0.30)):
        blumentopf(x_, z_, r, "M_Blatt", "M_Bluete" if r < 0.25 else None)
    kol((-b / 2 + 0.85, 0.3, t / 2 - 0.5), (1.3, 0.6, 0.6))
    fensterreihe(b, t, links=(-2.9, 2.9), rechts=(3.2,), vorn=(-2.9, 2.9), y=2.15)
    for p in (-4.85, 4.85):
        an_wand("hinten", b, t, p, lambda: innenfenster(2.2, 0.9, 1.1, False))
    haengelampe(-1.9, 2.15, 0.7, 0.55, "Links", 1.7)
    haengelampe(1.9, 2.15, 0.7, 0.55, "Rechts", 1.7)
    haengelampe(0.0, 2.35, 3.0, 0.45, "Vorn", 1.6)
    haengelampe(-1.75, 2.3, bz, 0.45, "Becken", 1.6)
    haengelampe(1.75, 2.3, bz, 0.45, "Becken2", 1.6)
    arbeit("BATH", x, 0.0, z, (0, 1.30, 1.95))
    platz(1, -2.35, -0.55, -90)
    platz(2, 3.9, 0.15, 60)


# ── Rathaus ─────────────────────────────────────────────────────────────────

def town_hall():
    b, t = 12.4, 10.0
    huelle(b, t, 3.6, 5.8, wand="M_Wand", sockel="M_DachWohnen", dach="M_Holz", sockelhoehe=1.15, binder=4)
    steinboden(b, t, "M_Platte", 1.0)
    hinten = -t / 2
    # Blickfang: rundes buntes Fenster ueber dem Ratstisch
    fy = 2.55
    lathe([(1.12, 0), (1.12, 0.14), (0.96, 0.16)], (0, fy, hinten + 0.02), "M_Stein", 30, rot=(90, 0, 0))
    for i in range(12):                                                 # Glasstuecke, leuchten mit der Tageszeit
        a = tau * (i + 0.5) / 12
        box((0.36, 0.40, 0.03), (0.70 * math.sin(a), fy + 0.70 * math.cos(a), hinten + 0.21), ("M_Scheibe", "M_Gelb", "M_Rot", "M_Scheibe", "M_Blau", "M_Blatt")[i % 6], 0, top=1.0, rot=(0, 0, -math.degrees(a)))
    lathe([(0.96, 0), (0, 0.01)], (0, fy, hinten + 0.19), "M_Scheibe", 28, rot=(90, 0, 0))
    rod(0.42, 0.05, (0, fy, hinten + 0.23), "M_Gelb", "z", 22, 0.01)
    lathe([(0, -0.24), (0.15, -0.16), (0.18, 0.02), (0.08, 0.20), (0, 0.22)], (0, fy, hinten + 0.25), "M_Dunkel", 12)    # Wappen: Frettchenkopf
    for s in (-1, 1):
        ball(0.055, (s * 0.13, fy + 0.17, hinten + 0.27), "M_Dunkel", 1.0, 8)
        ball(0.026, (s * 0.07, fy + 0.03, hinten + 0.41), "M_Creme", n=7)
    for i in range(12):
        a = tau * i / 12
        box((0.035, 0.52, 0.05), (0.69 * math.sin(a), fy + 0.69 * math.cos(a), hinten + 0.23), "M_Dunkel", 0, rot=(0, 0, -math.degrees(a)))
    box((5.0, 0.16, 1.75), (0, 0.08, hinten + 0.9), "M_Holz", 0.03, teilen=2)
    def thron(m, s):
        box((0.62 * s, 0.34, 0.55), (0, 0.33, 0), "M_Holz", 0.03)
        box((0.62 * s, 1.05 * s, 0.14), (0, 0.78 * s, -0.24), "M_Holz", 0.05)
        box((0.46 * s, 0.70 * s, 0.05), (0, 0.80 * s, -0.16), m, 0.03)
        box((0.50 * s, 0.09, 0.46), (0, 0.53, 0.03), m, 0.03)
        ball(0.06, (0, 1.36 * s, -0.24), "M_Gelb", n=10)
        for q in (-1, 1):
            box((0.09, 0.26, 0.50), (q * 0.30 * s, 0.60, 0), "M_Holz", 0.025)
    for x_, m, s in ((-1.25, "M_DachWerk", 1.0), (0, "M_Rot", 1.15), (1.25, "M_DachWerk", 1.0)):
        gross((x_, 0.16, hinten + 0.50), 0, lambda: thron(m, s), 1.0)
    kol((0, 0.6, hinten + 0.75), (4.8, 1.2, 1.5))
    # Arbeitsplatz: Antraege stempeln am Ratstisch
    x, z, h = 0.0, -1.95, 0.56
    box((2.6, 0.09, 0.85), (x, h - 0.045, z), "M_Hellholz", 0.03, teilen=2)
    box((2.3, 0.44, 0.62), (x, 0.23, z), "M_Holz", 0.03, teilen=1)
    for s in (-1, 0, 1):
        box((0.52, 0.30, 0.02), (x + s * 0.74, 0.25, z + 0.315), "M_Hellholz", 0.02)
    box((2.0, 0.012, 0.42), (x, h + 0.004, z), "M_Rot", 0)
    kol((x, h / 2, z), (2.6, h, 0.85))
    box((0.75, 0.34, 0.55), (x, 0.33, z - 1.34), "M_Holz", 0.03)          # Tritt fuer die Buerger, die einen Antrag bringen
    box((0.79, 0.04, 0.59), (x, 0.51, z - 1.34), "M_Hellholz", 0.012)
    kol((x, 0.3, z - 1.34), (0.75, 0.6, 0.55))
    weg("STAMP", lambda: gross((x, h + 0.01, z), 0, schreibtisch, 1.0))
    for s in (-1, 1):                                                   # Aktenstapel an den Tischenden
        gross((x + s * 1.07, h, z + 0.05), 8 * s, lambda: aktenstapel(5 + 2 * s, 3 + s), 0.75)
    # Mittelgang mit Laeufer, links und rechts Baenke fuer die Buergerschaft
    box((1.35, 0.014, 5.2), (0, 0.004, 1.75), "M_Rot", 0, teilen=2)
    for s in (-1, 1):
        box((0.06, 0.018, 5.2), (s * 0.60, 0.006, 1.75), "M_Gelb", 0)
        for i in range(3):
            q = 0.55 + 1.15 * i
            gross((s * 2.55, 0, q), 0, lambda: (bank(0, 0, 2.3), box((2.3, 0.34, 0.05), (0, 0.46, 0.14), "M_Hellholz", 0.02), [box((0.07, 0.62, 0.07), (k * 0.98, 0.31, 0.14), "M_Balken", 0.015) for k in (-1, 1)]), 1.0)
            kol((s * 2.55, 0.25, q), (2.3, 0.5, 0.35))
    # Links: Ratsarchiv und Karte der Kolonie, rechts: Standuhr, Wahlurne, Fahnen
    an_wand("links", b, t, -1.7, lambda: regal(2.9, 2.35, 5, buch, 0.32, "M_DachWohnen"))
    kol((-b / 2 + 0.18, 1.2, -1.7), (0.38, 2.4, 3.0))
    def karte():
        box((1.9, 1.25, 0.05), (0, 1.75, 0.04), "M_Balken", 0.02)
        box((1.76, 1.11, 0.02), (0, 1.75, 0.065), "M_Creme", 0)
        lathe([(0.50, 0), (0.50, 0.01), (0, 0.011)], (-0.25, 1.72, 0.075), "M_Blatt", 16, wobble=0.12, rot=(90, 0, 0))
        lathe([(0.26, 0), (0.26, 0.01), (0, 0.011)], (0.42, 1.90, 0.075), "M_Busch", 13, wobble=0.14, rot=(90, 0, 0))
        for i in range(7):
            box((0.075, 0.075, 0.012), (-0.50 + 0.15 * i, 1.60 + 0.14 * (i % 3), 0.092), ("M_Rot", "M_DachWerk", "M_Gelb")[i % 3], 0.004, rot=(0, 0, 45 * (i % 2)))
        for i in range(9):
            box((0.09, 0.012, 0.006), (-0.60 + 0.13 * i, 1.42 + 0.05 * math.sin(i), 0.088), "M_Blau", 0)
    an_wand("links", b, t, 1.55, karte)
    standuhr(b / 2 - 0.32, -2.55, -90, "M_DachRoh")
    ux, uz = b / 2 - 0.55, -1.25
    box((0.50, 0.55, 0.50), (ux, 0.275, uz), "M_Holz", 0.03)
    box((0.40, 0.30, 0.34), (ux, 0.70, uz), "M_Hellholz", 0.02)
    box((0.03, 0.02, 0.18), (ux, 0.855, uz), "M_Dunkel", 0)
    box((0.14, 0.012, 0.10), (ux + 0.02, 0.90, uz), "M_Creme", 0, rot=(10, 20, 66))
    kol((ux, 0.4, uz), (0.55, 0.9, 0.55))
    # Eigenes Detail: goldenes Gruenderfrettchen mit Schriftrolle
    gx, gz = b / 2 - 0.75, 0.55
    box((0.80, 0.55, 0.80), (gx, 0.275, gz), "M_Stein", 0.05)
    box((0.90, 0.09, 0.90), (gx, 0.58, gz), "M_Platte", 0.02)
    lathe([(0.17, 0), (0.20, 0.14), (0.16, 0.42), (0.12, 0.62), (0, 0.66)], (gx, 0.62, gz), "M_Gelb", 14)
    ball(0.17, (gx, 1.40, gz), "M_Gelb", 0.92, 13)
    ball(0.075, (gx - 0.13, 1.36, gz + 0.03), "M_Gelb", 0.8, 10)
    ball(0.022, (gx - 0.20, 1.38, gz + 0.035), "M_Dunkel", n=6)
    for q in (-1, 1):
        ball(0.055, (gx, 1.54, gz + q * 0.12), "M_Gelb", 1.0, 8)
        ball(0.018, (gx - 0.13, 1.45, gz + 0.02 + q * 0.07), "M_Dunkel", n=6)
        stange(0.045, 0.32, (gx - 0.14, 1.05, gz + q * 0.12), "M_Gelb", "y", 8, 0, rot=(0, 0, -62))
    rod(0.035, 0.36, (gx - 0.28, 1.12, gz), "M_Creme", "z", 10, 0)
    kol((gx, 0.8, gz), (0.9, 1.6, 0.9))
    for i, (p, m) in enumerate(((-3.0, "M_DachWohnen"), (3.0, "M_DachWerk"))):   # Fahnen neben dem Fenster
        rod(0.03, 1.3, (p, 3.05, hinten + 0.14), "M_Balken", "x", 7, 0)
        schwing("Banner%d" % i, (p, 3.05, hinten + 0.16), [box((1.05, 1.55, 0.03), (p, 2.25, hinten + 0.16), m, 0.01, teilen=2), box((1.05, 0.10, 0.034), (p, 1.52, hinten + 0.16), "M_Gelb", 0.01),
                                                            rod(0.20, 0.036, (p, 2.35, hinten + 0.162), "M_Gelb", "z", 16, 0), box((0.20, 0.20, 0.04), (p, 2.35, hinten + 0.164), m, 0.02, rot=(0, 0, 45))], "x", 2.0, 110 + 14 * i)
    blumentopf(-b / 2 + 0.55, t / 2 - 0.6, 0.27, "M_Busch", "M_Bluete")
    blumentopf(b / 2 - 0.55, t / 2 - 0.6, 0.27, "M_Busch", "M_Gelb")
    fensterreihe(b, t, links=(3.6,), rechts=(2.0, 3.6), vorn=(-3.2, 3.2), y=2.25)
    # Radleuchter in der Mitte
    for a in range(16):
        q = tau * a / 16
        box((0.07, 0.06, 0.32), (0.76 * math.cos(q), 2.67, 1.2 + 0.76 * math.sin(q)), "M_Balken", 0.01, rot=(0, -math.degrees(q), 0))
    for a in range(8):
        q = tau * a / 8
        lathe([(0.035, 0), (0.032, 0.14), (0, 0.14)], (0.76 * math.cos(q), 2.70, 1.2 + 0.76 * math.sin(q)), "M_Creme", 9)
        ball(0.028, (0.76 * math.cos(q), 2.87, 1.2 + 0.76 * math.sin(q)), "M_Glut", 1.6, 7)
    for a in (0, 90):
        box((1.5, 0.05, 0.06), (0, 2.67, 1.2), "M_Balken", 0.01, rot=(0, a, 0))
    rod(0.014, 1.0, (0, 3.2, 1.2), "M_Dunkel", "y", 5, 0)
    anker("Licht_Rad", (0, 2.60, 1.2))
    haengelampe(-3.6, 2.2, -0.6, 0.7, "Links", 1.8)
    haengelampe(3.6, 2.2, -0.6, 0.7, "Rechts", 1.8)
    arbeit("STAMP", x, h + 0.01, z, (0, 1.02, 1.50))


# ── Grosses Lager und Lebensmittellager ─────────────────────────────────────

def large_storage():
    b, t, h = 13.0, 10.4, 4.0
    huelle(b, t, h, 6.2, wand="M_Holz", sockel=None, dach="M_Hellholz", binder=4)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: Regalwand bis unter die Decke mit Leiter und Flaschenzug
    an_wand("hinten", b, t, 0, lambda: hochregal(9.0, 3.5, 5, lagerware, 0.62))
    kol((0, 1.7, hinten + 0.4), (9.2, 3.4, 0.85))
    gross((-2.6, 0, hinten + 0.95), 0, lambda: gb.leiter(0, 0, 0, 3.4), 1.0)
    for s in (-1, 1):
        an_wand("links" if s < 0 else "rechts", b, t, -1.6, lambda: hochregal(4.3, 2.7, 4, lagerware, 0.60))
        kol((s * (b / 2 - 0.38), 1.35, -1.6), (0.8, 2.7, 4.5))
    # Laufkran hebt eine Kiste
    kx, kz = 2.6, -1.9
    rod(0.09, b - 0.2, (0, h - 0.35, kz), "M_Balken", "x", 10, 0.01)
    schieb("Kranlast", (kx, h - 0.5, kz), [box((0.42, 0.22, 0.32), (kx, h - 0.40, kz), "M_Dunkel", 0.03), rod(0.10, 0.36, (kx, h - 0.54, kz), "M_Metall", "z", 12, 0.01), rod(0.014, 1.35, (kx, h - 1.2, kz), "M_Heu", "y", 5, 0),
                                            box((0.62, 0.50, 0.50), (kx, h - 2.10, kz), "M_Hellholz", 0.025), box((0.65, 0.06, 0.53), (kx, h - 1.98, kz), "M_Holz", 0.01), box((0.65, 0.06, 0.53), (kx, h - 2.24, kz), "M_Holz", 0.01)],
           [(0, (0, 0, 0)), (60, (0, 0.35, 0)), (170, (-5.0, 0.35, 0)), (210, (-5.0, 0, 0)), (250, (-5.0, 0.35, 0)), (350, (0, 0.35, 0)), (384, (0, 0, 0))])
    packplatz(0, -0.95)
    # Stapel auf Paletten
    def palette(x, z, art):
        for i in range(4):
            box((1.1, 0.05, 0.20), (x, 0.13, z - 0.39 + 0.26 * i), "M_Hellholz", 0.01)
        for q in (-1, 0, 1):
            box((0.10, 0.10, 0.98), (x + q * 0.46, 0.05, z), "M_Balken", 0.01)
        if art == 0:
            for r in range(3):
                for i in range(3 - r):
                    sack(x - 0.32 + 0.34 * i + 0.16 * r, 0.16 + 0.25 * r, z - 0.18, 0.21)
                    if r < 2:
                        sack(x - 0.32 + 0.34 * i + 0.16 * r, 0.16 + 0.25 * r, z + 0.24, 0.21)
        elif art == 1:
            for r in range(3):
                for i in range(2):
                    gross((x - 0.27 + 0.54 * i, 0.16 + 0.34 * r, z), random.uniform(-4, 4), lambda: ware(2), 1.6 if r < 2 else 1.4) if r < 2 or i == 0 else None
        else:
            for i in range(4):
                gross((x - 0.26 + 0.52 * (i % 2), 0.16, z - 0.25 + 0.50 * (i // 2)), 0, lambda: fass(0, 0, 0, oben=("M_Wasser", None)[i % 2]), 1.55)
        kol((x, 0.5, z), (1.15, 1.0, 1.05))
    palette(-4.0, 1.35, 0)
    palette(-4.0, 2.75, 2)
    palette(4.4, 1.55, 1)
    # Schreibpult der Lagermeisterin
    px, pz = 4.35, t / 2 - 1.15
    teppich(px, pz + 0.05, 1.0, "M_DachLager")
    tisch(px, pz, 1.35, 0.75, 0.50)
    box((0.46, 0.05, 0.34), (px - 0.15, 0.525, pz), "M_Rot", 0.01, rot=(0, 8, 0))
    box((0.42, 0.055, 0.30), (px - 0.15, 0.528, pz), "M_Creme", 0.005, rot=(0, 8, 0))
    for i in range(3):
        rod(0.024, 0.34, (px + 0.38, 0.525 + 0.04 * (i == 2), pz - 0.05 + 0.05 * i * (i < 2)), "M_Creme", "x", 8, 0)
    becher(px + 0.10, 0.50, pz + 0.24, "M_DachWerk")
    hocker(px, pz + 0.72)
    # Balkenwaage
    wx, wz = -3.2, t / 2 - 1.0
    lathe([(0.26, 0), (0.22, 0.06), (0.05, 0.10), (0.045, 1.05)], (wx, 0, wz), "M_DachWerk", 14)
    teile = [box((1.05, 0.05, 0.05), (wx, 1.06, wz), "M_Gelb", 0.012)]
    for s in (-1, 1):
        teile += [rod(0.006, 0.42, (wx + s * 0.48 + q, 0.84, wz), "M_Dunkel", "y", 4, 0) for q in (-0.12, 0.12)] + [lathe([(0.08, 0), (0.20, 0.05), (0.19, 0.06), (0, 0.02)], (wx + s * 0.48, 0.60, wz), "M_Gelb", 14)]
    teile += [ball(0.10, (wx - 0.48, 0.70, wz), "M_Rot", 0.9, 9), box((0.12, 0.12, 0.12), (wx + 0.48, 0.70, wz), "M_Metall", 0.02)]
    schwing("Waage", (wx, 1.06, wz), teile, "z", 6, 84)
    kol((wx, 0.5, wz), (1.2, 1.0, 0.4))
    # Eigenes Detail: Maus mit Kaese auf dem Regal rechts vorn
    mx, mz = b / 2 - 0.45, 3.0
    gross((mx, 0, mz), 0, lambda: kiste(0, 0, 0, 0.36, 5), 1.7)
    kol((mx, 0.3, mz), (0.65, 0.6, 0.65))
    lathe([(0.17, 0), (0.17, 0.11), (0, 0.11)], (mx, 0.58, mz), "M_Gelb", 16)
    schwing("Maus", (mx - 0.20, 0.60, mz + 0.18), [ball(0.075, (mx - 0.20, 0.65, mz + 0.18), "M_Metall", 0.95, 10), ball(0.048, (mx - 0.26, 0.71, mz + 0.20), "M_Metall", 0.95, 10), ball(0.030, (mx - 0.24, 0.765, mz + 0.16), "M_Bluete", 0.8, 8),
                                                   ball(0.030, (mx - 0.24, 0.765, mz + 0.24), "M_Bluete", 0.8, 8), ball(0.010, (mx - 0.305, 0.72, mz + 0.20), "M_Dunkel", n=6)], "y", 22, 60)
    fensterreihe(b, t, links=(1.9, 3.6), rechts=(1.7, 3.6), vorn=(-3.3, 3.3), y=2.7)
    haengelampe(-2.0, 2.3, 0.4, 0.8, "Links", 2.0)
    haengelampe(2.0, 2.3, 0.4, 0.8, "Rechts", 2.0)
    haengelampe(px, 2.0, pz, 0.9, "Pult", 1.7)
    haengelampe(-4.0, 2.3, 2.6, 0.8, "Ecke", 1.8)
    platz(1, -b / 2 + 1.55, -1.4, -90)
    platz(2, b / 2 - 1.55, -1.9, 90)
    platz(3, px + 0.1, pz - 0.85, 0)


def kaese(x, y, z, r=0.17, h=0.13, m="M_Gelb"):
    lathe([(r * 0.95, 0), (r, 0.02), (r, h - 0.02), (r * 0.95, h), (0, h)], (x, y, z), m, 18)


def food_store():
    b, t = 11.0, 8.8
    huelle(b, t, 3.1, 4.9, wand="M_Wand", sockel="M_DachEssen", dach="M_Holz", sockelhoehe=0.80, binder=3)
    steinboden(b, t, "M_Platte", 0.9)
    hinten = -t / 2
    # Blickfang: Kaese- und Brotregal, darueber Wuerste, Knoblauch und Maiskolben
    def vorrat(f, x, y, z):
        if f == 0:
            gross((x + 0.24, y, z), 0, lambda: korb(0, 0, 0, 0.17, random.choice(("M_Rot", "M_Gelb", "M_Blatt", "M_DachLager"))), 1.05)
            return 0.50
        if f == 1:
            kaese(x + 0.21, y, z, 0.18, 0.13, ("M_Gelb", "M_Rot", "M_Heu")[int(x * 3) % 3])
            kaese(x + 0.21, y + 0.13, z, 0.16, 0.11, "M_Gelb") if int(x * 7) % 2 else None
            return 0.44
        if f == 2:
            lathe([(0, 0), (0.12, 0.01), (0.14, 0.06), (0.09, 0.13), (0, 0.14)], (x + 0.17, y, z), ("M_Hellholz", "M_Heu", "M_DachRoh")[int(x * 5) % 3], 13)
            return 0.33
        return glas(f, x, y, z) * 1.1
    an_wand("hinten", b, t, 0, lambda: hochregal(5.6, 2.35, 4, vorrat, 0.50))
    kol((0, 1.2, hinten + 0.3), (5.8, 2.4, 0.66))
    rod(0.035, 7.4, (0, 2.78, hinten + 0.95), "M_Balken", "x", 8, 0)
    for i in range(15):
        x = -3.4 + 0.486 * i
        rod(0.006, 0.16, (x, 2.70, hinten + 0.95), "M_Heu", "y", 4, 0)
        if i % 3 == 0:
            for k in range(3):
                lathe([(0, 0), (0.035, 0.03), (0.040, 0.09), (0.034, 0.15), (0, 0.17)], (x + 0.02 * (-1) ** k, 2.47 - 0.17 * k, hinten + 0.95), "M_Rot", 9)
        elif i % 3 == 1:
            for k in range(5):
                ball(0.05, (x + 0.035 * (-1) ** k, 2.60 - 0.075 * k, hinten + 0.95), "M_Creme", 0.9, 8)
        else:
            lathe([(0, 0), (0.05, 0.05), (0.045, 0.22), (0, 0.27)], (x, 2.36, hinten + 0.95), "M_Gelb", 9)
    packplatz(0, -0.95)
    # Links: Eiskeller mit Bloecken, rechts: Faesser und Oelkruege
    ex, ez = -b / 2 + 0.95, -1.35
    box((1.6, 0.50, 2.2), (ex, 0.25, ez), "M_Stein", 0.05, teilen=1)
    for i in range(5):
        box((0.52, 0.38, 0.52), (ex - 0.36 + 0.62 * (i % 2), 0.62 + 0.36 * (i // 4), ez - 0.62 + 0.62 * ((i % 4) // 2) + 0.2 * (i // 4)), "M_Glas", 0.05, rot=(0, random.uniform(-8, 8), 0))
        box((0.46, 0.32, 0.46), (ex - 0.36 + 0.62 * (i % 2), 0.62 + 0.36 * (i // 4), ez - 0.62 + 0.62 * ((i % 4) // 2) + 0.2 * (i // 4)), "M_Scheibe", 0.04)
    for i, m in enumerate(("M_DachWerk", "M_Metall", "M_DachWerk")):    # Fische auf Eis
        gross((ex + 0.35, 0.56, ez + 0.52 + 0.17 * i), 6 * i, lambda: (ball(0.075, (0, 0.05, 0), m, 0.55, 9), lathe([(0.055, 0), (0.05, 0.10), (0.012, 0.24)], (0.05, 0.05, 0), m, 9, rot=(0, 0, -90)), lathe([(0.06, -0.008), (0.06, 0.008)], (0.31, 0.05, 0), m, 3, rot=(90, 0, 0))), 1.0)
    kol((ex, 0.45, ez), (1.65, 0.9, 2.25))
    for i in range(3):
        for k in range(2 if i < 2 else 1):
            y, q = 0.40 + 0.76 * k, -2.1 + 0.76 * i + 0.38 * k
            rod(0.35, 0.80, (b / 2 - 0.46, y, q), "M_DachRoh", "x", 14, 0.03)
            for d in (-0.24, 0.24):
                rod(0.362, 0.05, (b / 2 - 0.46 + d, y, q), "M_Dunkel", "x", 14, 0)
            rod(0.022, 0.12, (b / 2 - 0.92, y - 0.16, q), "M_Gelb", "x", 7, 0)
    kol((b / 2 - 0.46, 0.75, -1.35), (0.95, 1.5, 2.3))
    for i in range(4):
        lathe([(0.10, 0), (0.17, 0.16), (0.14, 0.34), (0.07, 0.42), (0.09, 0.47), (0, 0.42)], (b / 2 - 0.35 - 0.36 * (i % 2), 0, 0.35 + 0.34 * (i // 2)), ("M_Ton", "M_DachEssen")[i % 2], 13)
    kol((b / 2 - 0.55, 0.25, 0.5), (0.8, 0.5, 0.75))
    # Vorn links: Probiertisch
    px, pz = -b / 2 + 1.85, t / 2 - 1.6
    teppich(px, pz, 1.05, "M_DachEssen")
    tisch(px, pz, 1.35, 0.80, 0.44)
    box((0.55, 0.03, 0.34), (px - 0.25, 0.455, pz), "M_Diele", 0.012)
    kaese(px - 0.32, 0.47, pz, 0.12, 0.09)
    lathe([(0.10, 0), (0.10, 0.07), (0, 0.07)], (px - 0.10, 0.47, pz + 0.05), "M_Rot", 3)
    bierkrug(px + 0.28, 0.44, pz + 0.12)
    lathe([(0.07, 0), (0.15, 0.05), (0.16, 0.08), (0.13, 0.08), (0, 0.04)], (px + 0.35, 0.44, pz - 0.16), "M_Creme", 13)
    for i in range(4):
        ball(0.045, (px + 0.35 + 0.05 * math.cos(i * 1.6), 0.54, pz - 0.16 + 0.05 * math.sin(i * 1.6)), ("M_Rot", "M_Gelb")[i % 2], n=8)
    for q in ((-0.35, 0.72), (0.35, 0.74), (0.95, 0.0)):
        hocker(px + q[0], pz + q[1])
    # Vorn rechts: Kuerbisse, Kohl und Saecke
    for i, (x, z, r) in enumerate(((0.0, 0.0, 0.26), (-0.52, 0.10, 0.20), (0.10, -0.50, 0.18))):
        lathe([(0, 0), (r * 0.8, r * 0.12), (r, r * 0.65), (r * 0.78, r * 1.25), (0.03, r * 1.32), (0.025, r * 1.6), (0, r * 1.6)], (b / 2 - 0.55 + x, 0, t / 2 - 0.65 + z), "M_Glut", 11, wobble=0.05)
    for i in range(3):
        sack(b / 2 - 1.75 - 0.42 * i, 0, t / 2 - 0.50, 0.24 - 0.02 * i)
    kol((b / 2 - 1.1, 0.25, t / 2 - 0.55), (2.0, 0.5, 0.7))
    # Eigenes Detail: Maeusefamilie schaut hinter dem Kaese hervor
    mx, mz = b / 2 - 0.42, 1.95
    an_wand("rechts", b, t, 1.95, lambda: (box((1.3, 0.06, 0.34), (0, 1.30, 0.17), "M_Holz", 0.015), kaese(-0.28, 1.33, 0.18, 0.17, 0.14), kaese(0.30, 1.33, 0.18, 0.15, 0.12, "M_Rot")))
    schwing("Maus", (mx + 0.20, 1.36, mz), [ball(0.070, (mx + 0.20, 1.40, mz), "M_Metall", 0.95, 10), ball(0.046, (mx + 0.13, 1.46, mz), "M_Metall", 0.95, 10), ball(0.028, (mx + 0.15, 1.51, mz - 0.04), "M_Bluete", 0.8, 8),
                                             ball(0.028, (mx + 0.15, 1.51, mz + 0.04), "M_Bluete", 0.8, 8), ball(0.010, (mx + 0.088, 1.47, mz), "M_Dunkel", n=6)], "y", 24, 66)
    fensterreihe(b, t, links=(0.75, 2.6), rechts=(3.2,), vorn=(-2.8, 2.8), y=2.05)
    for p in (-4.5, 4.5):
        an_wand("hinten", b, t, p, lambda: innenfenster(1.95, 0.9, 1.05, False))
    haengelampe(-1.9, 2.05, 0.5, 0.5, "Links", 1.7)
    haengelampe(1.9, 2.05, 0.5, 0.5, "Rechts", 1.7)
    haengelampe(px, 1.95, pz, 0.55, "Tisch", 1.6)
    platz(1, ex + 1.35, ez + 0.4, -90)
    platz(2, b / 2 - 1.55, -1.2, 90)


# ── Wasserturm ──────────────────────────────────────────────────────────────

def rohr(p, r=0.09, m="M_DachWerk"):
    """Rohr entlang achsparalleler Punkte, mit Kugeln in den Ecken und Flanschen."""
    for (x0, y0, z0), (x1, y1, z1) in zip(p, p[1:]):
        a = "x" if x0 != x1 else ("y" if y0 != y1 else "z")
        l = abs(x1 - x0) + abs(y1 - y0) + abs(z1 - z0)
        c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
        rod(r, l, c, m, a, 12, 0)
        rod(r * 1.35, 0.06, c, "M_Metall", a, 12, 0.006)
    for q in p:
        ball(r * 1.12, q, m, 1.0, 11)


def water_tower():
    b, t = 9.8, 9.2
    huelle(b, t, 3.5, 5.4, wand="M_Stein", sockel="M_DachWerk", dach="M_Holz", sockelhoehe=0.90, binder=3)
    steinboden(b, t, "M_Platte", 0.9)
    hinten = -t / 2
    # Blickfang: der grosse Wassertank mit Sichtfenster, darin schwimmen Fische
    tz = hinten + 1.45
    for s in (-1, 1):
        for q in (-1, 1):
            box((0.22, 0.75, 0.22), (s * 0.95, 0.37, tz + q * 0.75), "M_Balken", 0.04)
    box((2.7, 0.14, 2.2), (0, 0.78, tz), "M_Hellholz", 0.03)
    lathe([(1.28, 0.85), (1.34, 2.0), (1.28, 3.30), (0, 3.34)], (0, 0, tz), "M_Holz", 26, 0.02)
    for y in (1.0, 1.42, 2.62, 3.10):
        lathe([(1.31 + 0.03 * math.sin((y - 0.85) * 1.28), y), (1.355 + 0.03 * math.sin((y - 0.85) * 1.28), y + 0.04), (1.31 + 0.03 * math.sin((y - 0.85) * 1.28), y + 0.09)], (0, 0, tz), "M_Dunkel", 26)
    kol((0, 1.6, tz), (2.6, 3.2, 2.5))
    lathe([(0.56, 0), (0.56, 0.12), (0.46, 0.14)], (0, 2.02, tz + 1.28), "M_Gelb", 24, rot=(90, 0, 0))
    lathe([(0.48, 0), (0, 0.02)], (0, 2.02, tz + 1.42), "M_Scheibe", 22, rot=(90, 0, 0))
    lathe([(0.47, 0), (0, 0.02)], (0, 2.02, tz + 1.425), "M_Wasser", 22, rot=(90, 0, 0))
    def fisch(x, y, m):
        z = tz + 1.49
        return [ball(0.075, (x, y, z), m, 0.75, 10), lathe([(0.055, -0.010), (0.055, 0.010)], (x - 0.10, y, z), m, 3, rot=(90, 0, 0)), ball(0.012, (x + 0.045, y + 0.02, z + 0.05), "M_Dunkel", n=5)]
    schieb("Fisch1", (0, 2.1, tz), fisch(0, 2.12, "M_Glut"), [(0, (-0.24, 0, 0)), (60, (0.24, 0.05, 0)), (120, (-0.24, 0, 0))])
    schieb("Fisch2", (0, 1.9, tz), fisch(0, 1.88, "M_Gelb"), [(0, (0.22, 0, 0)), (80, (-0.20, -0.04, 0)), (160, (0.22, 0, 0))])
    # Rohre und Ventile
    rohr([(1.2, 1.2, tz), (2.6, 1.2, tz), (2.6, 2.7, tz), (b / 2 - 0.35, 2.7, tz), (b / 2 - 0.35, 2.7, 1.6), (b / 2 - 0.35, 0.2, 1.6)])
    rohr([(-1.2, 1.2, tz), (-2.6, 1.2, tz), (-2.6, 0.45, tz), (-2.6, 0.45, -0.6)], 0.075, "M_Gelb")
    for i, (x, y) in enumerate(((2.6, 1.9), (-2.6, 0.95))):
        runde("Ventil%d" % i, (x, y, tz + 0.20), [rod(0.20, 0.045, (x, y, tz + 0.20), "M_Rot", "z", 16, 0.01), rod(0.13, 0.05, (x, y, tz + 0.20), "M_Dunkel", "z", 14, 0)] + [box((0.36, 0.035, 0.055), (x, y, tz + 0.20), "M_Rot", 0, rot=(0, 0, a)) for a in (0, 60, 120)], "z", 288, (-1) ** i)
    # Anzeigen an der Wand
    def anzeigen():
        box((1.9, 0.75, 0.06), (0, 1.75, 0.05), "M_Holz", 0.03)
        for i in range(3):
            q = -0.60 + 0.60 * i
            rod(0.24, 0.05, (q, 1.78, 0.09), "M_Gelb", "z", 20, 0.008)
            rod(0.20, 0.05, (q, 1.78, 0.10), "M_Creme", "z", 20, 0)
            for k in range(7):
                a = math.radians(-120 + 40 * k)
                box((0.012, 0.035, 0.006), (q + 0.16 * math.sin(a), 1.78 + 0.16 * math.cos(a), 0.13), "M_Rot" if k > 4 else "M_Dunkel", 0, rot=(0, 0, -math.degrees(a)))
            schwing("Zeiger%d" % i, (q, 1.78, 0.13), [box((0.016, 0.15, 0.008), (q, 1.84, 0.13), "M_Rot", 0)], "z", 22 + 12 * i, 72 + 20 * i)
    an_wand("links", b, t, -1.3, anzeigen)
    # Arbeitsplatz: Pumpe
    x, z = 0.0, -0.85
    lathe([(0.95, 0), (0.92, 0.03), (0, 0.035)], (x, 0, z), "M_Stein", 24)
    weg("PUMP", lambda: (gross((x, 0, z), 0, pumpe, 1.0), gross((x, 0.98, z), 0, schwengel, 1.0), gross((x + 0.42, 0, z + 0.10), 0, zuber, 1.0)))
    kol((x, 0.5, z), (0.5, 1.0, 0.5))
    # Rechts: Raederwerk
    rx, rz = b / 2 - 0.55, -1.4
    an_wand("rechts", b, t, -1.4, lambda: box((1.9, 1.75, 0.06), (0, 1.15, 0.04), "M_Balken", 0.03))
    runde("Rad1", (rx + 0.28, 1.35, rz), zahnrad(rx + 0.28, 1.35, rz, 0.46, "x", "M_Holz", 14, 0.10) + [rod(0.07, 0.5, (rx + 0.28, 1.35, rz), "M_Metall", "x", 9, 0)], "x", 224)
    runde("Rad2", (rx + 0.28, 0.72, rz + 0.55), zahnrad(rx + 0.28, 0.72, rz + 0.55, 0.30, "x", "M_Gelb", 9, 0.10), "x", 144, -1)
    kol((rx + 0.1, 0.9, rz), (0.8, 1.8, 1.9))
    # Vorn: Werkbank, Eimerregal, Fuehrerstuehlchen mit Tee
    werkbank(-b / 2 + 0.45, 1.25, 1.7, 90)
    an_wand("links", b, t, 1.25, lambda: werkzeugwand(1.55, 1.7))
    def eimer(f, x_, y, z_):
        gross((x_ + 0.18, y, z_), 0, lambda: zuber(0.14, 0.24, ("M_Holz", "M_DachWerk", "M_Hellholz")[(f + int(x_ * 3)) % 3]), 1.0)
        return 0.38
    an_wand("rechts", b, t, 3.0, lambda: regal(1.6, 1.55, 3, eimer, 0.36))
    kol((b / 2 - 0.2, 0.8, 3.0), (0.42, 1.6, 1.7))
    px, pz = -b / 2 + 1.45, t / 2 - 1.15
    teppich(px, pz, 0.92, "M_DachWerk")
    tisch(px, pz, 0.62, 0.62, 0.36)
    becher(px - 0.12, 0.36, pz)
    lathe([(0.08, 0), (0.12, 0.07), (0.07, 0.14), (0, 0.17)], (px + 0.12, 0.36, pz + 0.05), "M_DachWohnen", 12)
    hocker(px - 0.05, pz + 0.66)
    hocker(px + 0.70, pz - 0.05)
    # Eigenes Detail: Frosch in der Pfuetze unter dem Rohr
    fx, fz = b / 2 - 1.05, 1.55
    lathe([(0.48, 0), (0.44, 0.012), (0, 0.014)], (fx, 0, fz), "M_Wasser", 16, wobble=0.10)
    puls("Frosch", (fx, 0.02, fz), [ball(0.12, (fx, 0.10, fz), "M_Blatt", 0.75, 11), ball(0.085, (fx - 0.09, 0.17, fz), "M_Blatt", 0.8, 11)] + [ball(0.034, (fx - 0.10, 0.245, fz + s * 0.05), "M_Creme", 1.0, 8) for s in (-1, 1)] +
         [ball(0.016, (fx - 0.128, 0.25, fz + s * 0.05), "M_Dunkel", n=6) for s in (-1, 1)] + [ball(0.055, (fx + 0.04, 0.045, fz + s * 0.12), "M_Blatt", 0.6, 8) for s in (-1, 1)], 0.07, 44)
    fensterreihe(b, t, links=(3.1,), rechts=(0.2,), vorn=(-2.6, 2.6), y=2.2)
    for p in (-4.05, 4.05):
        an_wand("hinten", b, t, p, lambda: innenfenster(2.25, 0.85, 1.1, False))
    haengelampe(-1.9, 2.15, 0.2, 0.7, "Links", 1.8)
    haengelampe(1.9, 2.15, 0.2, 0.7, "Rechts", 1.8)
    haengelampe(0.0, 2.25, 2.9, 0.7, "Vorn", 1.7)
    arbeit("PUMP", x, 0.03, z, (0, 1.05, 1.95))
    platz(1, -2.35, -0.95, -100)
    platz(2, b / 2 - 1.65, -1.1, 90)


# ── Gewaechshaus ────────────────────────────────────────────────────────────

def garden_adv():
    b, t = 11.4, 9.0
    huelle(b, t, 2.6, 4.9, wand="M_Creme", sockel="M_Stein", dach="M_Scheibe", sockelhoehe=0.62, binder=4)
    steinboden(b, t, "M_Platte", 0.95)
    hinten = -t / 2
    for seite, l in (("hinten", b), ("links", t), ("rechts", t)):       # Glaswaende
        n = round(l / 1.25)
        for i in range(n):
            an_wand(seite, b, t, -l / 2 + l * (i + 0.5) / n, lambda: (box((l / n - 0.16, 1.70, 0.05), (0, 1.62, 0.03), "M_Scheibe", 0), box((0.10, 1.9, 0.12), (-l / n / 2, 1.62, 0.05), "M_Hellholz", 0.02),
                                                                        box((l / n, 0.06, 0.08), (0, 1.90, 0.05), "M_Hellholz", 0.012)))
    for p in (-2.7, 2.7):
        an_wand("vorn", b, t, p, lambda: innenfenster(1.65, 1.5, 1.3, False))
    for s in (-1, 1):                                                   # Sprossen im Glasdach
        w = math.degrees(math.atan2(2.3, t / 2))
        for i in range(11):
            box((0.07, 0.07, math.hypot(2.3, t / 2)), (-b / 2 + b * (i + 0.5) / 11, 3.80, s * t / 4), "M_Hellholz", 0.012, rot=(s * w, 0, 0))
    # Blickfang: grosser Beerenbaum im Hochbeet mit Blumen
    lathe([(1.35, 0), (1.38, 0.42), (1.22, 0.46), (0, 0.42)], (0, 0, hinten + 1.45), "M_Ziegel", 22, 0.02)
    lathe([(1.20, 0.44), (0.6, 0.50), (0, 0.52)], (0, 0, hinten + 1.45), "M_Erde", 18, wobble=0.04)
    kol((0, 0.4, hinten + 1.45), (2.6, 0.8, 2.6))
    stange(0.17, 1.6, (0, 1.15, hinten + 1.45), "M_Balken", "y", 10, 0.02, rot=(0, 0, 4))
    for s in (-1, 1):
        stange(0.08, 0.95, (s * 0.34, 2.0, hinten + 1.45), "M_Balken", "y", 8, 0, rot=(0, 0, -s * 48))
    schwing("Krone", (0, 1.7, hinten + 1.45), busch(0, 1.75, hinten + 1.45, 0.78, "M_Busch", "M_Rot") + busch(-0.78, 1.72, hinten + 1.50, 0.52, "M_Blatt", "M_Rot") + busch(0.80, 1.78, hinten + 1.40, 0.55, "M_Busch", "M_Blau"), "z", 1.6, 132)
    for i in range(9):
        a = 0.35 + i * 0.32
        blume(1.02 * math.cos(a), 0.44, hinten + 1.45 + 1.02 * math.sin(a), ("M_Bluete", "M_Rot", "M_Creme", "M_DachLager")[i % 4])
    # Arbeitsplatz: Anzuchtbeet auf dem Pflanztisch
    x, z = 0.0, -0.85
    tisch(x, z, 1.9, 0.95, 0.40)
    def beet():
        gross((x, 0.40, z), 0, beetkasten, 1.0)
        for i in range(8):
            gross((x + (i % 4 - 1.5) * BEET_X, 0.52, z + (i // 4 - 0.5) * BEET_Z), 40 * i, beetpflanze, 0.75 + 0.08 * (i % 3))
    weg("BEETE", beet)
    # Beete an beiden Seiten: Tomaten an Stangen, Kohl, Erdbeeren
    for s in (-1, 1):
        bx = s * (b / 2 - 0.85)
        for zz in (-2.15, 0.85):
            for q in (-1, 1):
                box((0.09, 0.42, 2.5), (bx + q * 0.58, 0.21, zz), "M_Holz", 0.02, teilen=1)
                box((1.24, 0.42, 0.09), (bx, 0.21, zz + q * 1.22), "M_Holz", 0.02)
            box((1.12, 0.36, 2.4), (bx, 0.18, zz), "M_Erde", 0, teilen=2)
            kol((bx, 0.25, zz), (1.3, 0.5, 2.55))
            for i in range(4):
                pz = zz - 0.87 + 0.58 * i
                for q in (-0.28, 0.28):
                    if (s < 0) == (zz < 0):                              # Tomaten
                        rod(0.014, 1.25, (bx + q, 0.96, pz), "M_Hellholz", "y", 5, 0)
                        for k in range(2):
                            stempel("tomate", lambda: busch(0, 0, 0, 0.17, "M_Blatt", "M_Rot"), (bx + q, 0.38 + 0.42 * k, pz), random.uniform(0, 360), 1.15 - 0.15 * k)
                    elif s < 0:
                        stempel("kohl", lambda: kohl(0, 0, 0), (bx + q, 0.36, pz), random.uniform(0, 360), 2.1)
                    else:                                               # Erdbeeren
                        stempel("erdbeere", lambda: (busch(0, 0, 0, 0.17, "M_Busch", "M_Rot"), blume(0.10, 0.06, 0.12, "M_Creme")), (bx + q, 0.34, pz), random.uniform(0, 360))
    # Giessanlage: Wagen faehrt ueber die Beete
    for s in (-1, 1):
        rod(0.03, 5.8, (s * (b / 2 - 0.85), 2.25, -0.65), "M_DachWerk", "z", 8, 0)
    gx = -b / 2 + 0.85
    schieb("Giesser", (gx, 2.2, -0.65), [box((0.30, 0.16, 0.24), (gx, 2.14, -0.65), "M_Gelb", 0.03), lathe([(0.04, 0.16), (0.17, 0.0), (0, 0.01)], (gx, 1.90, -0.65), "M_DachWerk", 14)] +
           [rod(0.007, 0.55, (gx + 0.10 * math.cos(i * 1.05), 1.60 - 0.06 * (i % 2), -0.65 + 0.10 * math.sin(i * 1.05)), "M_Wasser", "y", 4, 0) for i in range(6)], [(0, (0, 0, -2.3)), (160, (0, 0, 2.5)), (320, (0, 0, -2.3))])
    # Vorn links: Pflanztisch, vorn rechts: Teeplatz unter der Laube
    px, pz = -b / 2 + 1.35, t / 2 - 0.75
    tisch(px, pz, 1.9, 0.65, 0.52)
    for i in range(5):
        m = ("M_Bluete", "M_Rot", "M_Gelb")[i % 3]
        lathe([(0.075, 0), (0.10, 0.13), (0.108, 0.13), (0.108, 0.17), (0, 0.15)], (px - 0.72 + 0.36 * i, 0.52, pz), "M_Ton", 10)
        blume(px - 0.72 + 0.36 * i, 0.66, pz, m)
    qx, qz = b / 2 - 2.0, t / 2 - 1.45
    teppich(qx, qz, 0.95, "M_Bluete")
    lathe([(0.40, 0.36), (0.42, 0.40), (0, 0.41)], (qx, 0, qz), "M_Wand", 20, 0.008)
    lathe([(0.20, 0), (0.05, 0.06), (0.05, 0.38)], (qx, 0, qz), "M_Metall", 12)
    kol((qx, 0.2, qz), (0.7, 0.4, 0.7))
    lathe([(0.08, 0), (0.12, 0.07), (0.07, 0.14), (0, 0.17)], (qx, 0.41, qz), "M_Bluete", 12)
    becher(qx - 0.22, 0.41, qz + 0.08)
    becher(qx + 0.20, 0.41, qz + 0.14)
    hocker(qx - 0.78, qz + 0.15)
    hocker(qx + 0.35, qz + 0.75)
    for p in (-1.5, 1.5):
        schwing("Ampel%d" % (p > 0), (p, 2.6, 1.1), [rod(0.010, 0.60, (p, 2.32, 1.1), "M_Heu", "y", 5, 0)] + korb(p, 1.86, 1.1, 0.16, "M_Bluete", 6) + busch(p, 1.98, 1.1, 0.19, "M_Blatt", "M_Bluete"), "z", 4, 120)
    # Eigenes Detail: Kolibri vor den Blueten
    runde("Kolibri", (0, 1.25, hinten + 1.45), [ball(0.045, (1.75, 1.25, hinten + 1.45), "M_Blatt", 1.0, 9), ball(0.034, (1.75, 1.31, hinten + 1.51), "M_Rot", 1.0, 9), lathe([(0.008, 0), (0, 0.09)], (1.75, 1.31, hinten + 1.54), "M_Dunkel", 5, rot=(90, 0, 0)),
                                                box((0.20, 0.008, 0.05), (1.75, 1.29, hinten + 1.44), "M_DachWerk", 0)], "y", 240)
    haengelampe(-1.9, 1.85, -0.6, 0.55, "Links", 1.6)
    haengelampe(1.9, 1.85, -0.6, 0.55, "Rechts", 1.6)
    haengelampe(qx, 1.8, qz, 0.6, "Laube", 1.6)
    arbeit("BEETE", x, 0.40, z, (0, 1.20, 1.25))
    platz(1, -b / 2 + 2.05, -1.7, -90)
    platz(2, b / 2 - 2.05, 0.45, 90)


# ── Expeditionslager ────────────────────────────────────────────────────────

def expedition_camp():
    b, t = 10.8, 8.8
    huelle(b, t, 2.5, 4.9, wand="M_Sack", sockel=None, dach="M_Creme", binder=2)
    boden(b, t, "M_Hellholz")
    hinten = -t / 2
    for s in (-1, 1):                                                   # bunte Zeltbahnen
        w = math.degrees(math.atan2(2.4, t / 2))
        for i in range(5):
            box((b / 11, 0.02, math.hypot(2.4, t / 2) - 0.1), (-b / 2 + b * (2 * i + 1.5) / 11, 3.74, s * t / 4 + 0.0), "M_DachWerk", 0, rot=(s * w, 0, 0), teilen=3)
    # Blickfang: offene Zeltwand mit Blick ins Tal
    z = hinten + 0.42
    weg("SCOUT", lambda: gross((0, 0.35, z), 0, tal, 1.0))
    for s in (-1, 1):
        box((0.14, 2.6, 0.16), (s * 1.72, 1.30, z + 0.02), "M_Balken", 0.03)
        for i in range(3):
            lathe([(0.13, 0), (0.09, 1.0), (0.12, 2.3)], (s * (1.92 + 0.19 * i), 0.12, z - 0.05 + 0.05 * (i % 2)), "M_DachWerk", 9)
        lathe([(0.24, 0), (0.24, 0.04)], (s * 2.08, 1.10, z - 0.02), "M_Gelb", 12)
    box((3.7, 0.34, 0.24), (0, 0.17, z), "M_Holz", 0.03)
    box((3.7, 0.12, 0.20), (0, 2.42, z), "M_Balken", 0.03)
    kol((0, 1.2, z), (4.4, 2.4, 0.4))
    # Fernrohr auf Dreibein, etwas neben der Sichtlinie
    fx, fz = 1.35, z + 1.35
    for a in (20, 140, 260):
        q = math.radians(a)
        stange(0.030, 1.05, (fx + 0.20 * math.cos(q), 0.50, fz + 0.20 * math.sin(q)), "M_Balken", "y", 7, 0, rot=(math.degrees(0.36 * -math.sin(q)), 0, math.degrees(0.36 * math.cos(q))))
    schwing("Fernrohr", (fx, 1.05, fz), [lathe([(0.105, -0.36), (0.095, -0.05), (0.078, -0.03), (0.070, 0.26), (0.055, 0.27), (0.05, 0.44)], (fx, 1.12, fz), "M_Gelb", 14, 0.006, rot=(78, 0, 0)), ball(0.07, (fx, 1.05, fz), "M_Dunkel", n=10)], "y", 10, 170)
    kol((fx, 0.5, fz), (0.6, 1.0, 0.6))
    # Links: Kartentisch mit Gelaendemodell
    px, pz = -b / 2 + 1.55, -0.95
    tisch(px, pz, 1.7, 1.45, 0.50)
    box((1.55, 0.02, 1.30), (px, 0.51, pz), "M_Creme", 0)
    lathe([(0.52, 0), (0.50, 0.03), (0, 0.035)], (px - 0.10, 0.515, pz), "M_Blatt", 17, wobble=0.12)
    lathe([(0.20, 0), (0.09, 0.14), (0, 0.24)], (px - 0.25, 0.54, pz - 0.12), "M_Stein", 9, wobble=0.10)
    lathe([(0.14, 0), (0.07, 0.10), (0, 0.17)], (px - 0.02, 0.54, pz - 0.28), "M_Stein", 9, wobble=0.10)
    for i in range(6):
        lathe([(0.035, 0), (0, 0.09)], (px + 0.10 + 0.07 * (i % 3), 0.54, pz + 0.05 + 0.09 * (i // 3)), "M_Busch", 6)
    for i, m in enumerate(("M_Rot", "M_Blau", "M_Gelb")):
        rod(0.005, 0.16, (px + 0.45 - 0.35 * i, 0.60, pz + 0.38 - 0.1 * i), "M_Dunkel", "y", 4, 0)
        box((0.07, 0.045, 0.005), (px + 0.485 - 0.35 * i, 0.66, pz + 0.38 - 0.1 * i), m, 0)
    rod(0.10, 0.04, (px + 0.55, 0.54, pz - 0.40), "M_Gelb", "y", 16, 0.008)          # Kompass
    rod(0.082, 0.042, (px + 0.55, 0.542, pz - 0.40), "M_Creme", "y", 16, 0)
    schwing("Nadel", (px + 0.55, 0.57, pz - 0.40), [box((0.012, 0.006, 0.13), (px + 0.55, 0.568, pz - 0.40), "M_Rot", 0)], "y", 24, 54)
    def reiseplan():
        box((2.0, 1.2, 0.04), (0, 1.55, 0.04), "M_Balken", 0.02)
        box((1.86, 1.06, 0.02), (0, 1.55, 0.06), "M_Creme", 0)
        for i in range(9):
            box((0.10, 0.018, 0.006), (-0.72 + 0.18 * i, 1.35 + 0.22 * math.sin(i * 0.8), 0.075), "M_Rot", 0, rot=(0, 0, 35 * math.cos(i * 0.8)))
        for q, y, m in ((-0.72, 1.35, "M_DachWerk"), (0.05, 1.72, "M_Blatt"), (0.74, 1.40, "M_Rot")):
            rod(0.075, 0.02, (q, y, 0.075), m, "z", 14, 0)
    an_wand("links", b, t, -0.95, reiseplan)
    # Rechts: Haengematte und Rucksackregal
    hx = b / 2 - 1.05
    for q in (-0.35, 2.15):
        rod(0.06, 1.75, (hx, 0.87, q), "M_Balken", "y", 9, 0)
    n = 10
    teile = []
    for i in range(n):
        q = (i + 0.5) / n
        teile.append(box((0.78, 0.035, 2.3 / n + 0.03), (hx, 1.20 - 0.62 * 4 * q * (1 - q) * 0.9, -0.25 + 2.3 * q), ("M_DachWerk", "M_Creme")[i % 2], 0.01, rot=(math.degrees(math.atan(0.62 * 0.9 * 4 * (1 - 2 * q) / 2.3)), 0, 0)))
    teile += [box((0.52, 0.12, 0.30), (hx, 0.98, 1.72), "M_Bluete", 0.05, rot=(-30, 0, 0))]
    schwing("Haengematte", (hx, 1.45, 0.9), teile, "z", 7, 96)
    kol((hx, 0.5, 0.9), (0.8, 1.0, 2.6))
    def rucksack(m):
        box((0.36, 0.46, 0.24), (0, 0.23, 0), m, 0.07)
        box((0.34, 0.14, 0.28), (0, 0.44, 0.01), "M_Balken", 0.05)
        rod(0.075, 0.44, (0, 0.58, 0), "M_Creme", "x", 11, 0.01)
        box((0.22, 0.18, 0.09), (0, 0.16, 0.14), "M_Balken", 0.03)
    for i, m in enumerate(("M_Rot", "M_Blatt", "M_DachWerk", "M_Gelb")):
        gross((b / 2 - 0.45 - 0.05 * (i % 2), 0, -2.95 + 0.52 * i), -90, lambda: rucksack(m), 1.05)
    kol((b / 2 - 0.4, 0.3, -2.2), (0.6, 0.6, 2.2))
    # Vorn links: Feuerschale mit Sitzkissen; vorn rechts: Vorraete
    qx, qz = -b / 2 + 1.75, t / 2 - 1.75
    teppich(qx, qz, 1.1, "M_DachReise")
    lathe([(0.12, 0), (0.10, 0.10), (0.36, 0.24), (0.38, 0.28), (0.32, 0.27), (0, 0.18)], (qx, 0, qz), "M_Dunkel", 16)
    gross((qx, 0.20, qz), 0, lambda: feuer(0, 0, 0, 0.75, False, "Lagerfeuer"), 1.0)
    anker("Feuer_Schale", (qx, 0.60, qz))
    kol((qx, 0.2, qz), (0.7, 0.4, 0.7))
    for i, m in enumerate(("M_Rot", "M_Gelb", "M_DachWerk", "M_Bluete")):
        a = 0.8 + 1.45 * i
        ball(0.26, (qx + 0.92 * math.cos(a), 0.10, qz + 0.92 * math.sin(a)), m, 0.45, 13)
    gross((b / 2 - 0.6, 0, t / 2 - 0.65), 0, lambda: kiste(0, 0, 0, 0.36, 8), 1.6)
    gross((b / 2 - 1.35, 0, t / 2 - 0.55), 0, lambda: fass(0, 0, 0, oben="M_Wasser"), 1.6)
    gross((b / 2 - 0.6, 0.55, t / 2 - 0.65), 0, lambda: korb(0, 0, 0, 0.16, "M_Rot"), 1.3)
    kol((b / 2 - 0.95, 0.35, t / 2 - 0.6), (1.3, 0.7, 0.7))
    # Eigenes Detail: Brieftaube im Kaefig mit Post
    kx, kz = -1.55, z + 1.30
    rod(0.03, 1.15, (kx - 0.65, 0.57, kz), "M_Balken", "y", 8, 0)
    lathe([(0.24, 1.15), (0.24, 1.19), (0, 1.19)], (kx - 0.65, 0, kz), "M_Holz", 14)
    for i in range(10):
        a = tau * i / 10
        rod(0.007, 0.42, (kx - 0.65 + 0.21 * math.cos(a), 1.39, kz + 0.21 * math.sin(a)), "M_Gelb", "y", 4, 0)
    lathe([(0.22, 1.59), (0.13, 1.72), (0, 1.77)], (kx - 0.65, 0, kz), "M_Gelb", 12)
    schwing("Taube", (kx - 0.65, 1.20, kz), [ball(0.085, (kx - 0.65, 1.28, kz), "M_Metall", 0.85, 10), ball(0.052, (kx - 0.65, 1.38, kz + 0.06), "M_Metall", 1.0, 10), lathe([(0.014, 0), (0, 0.035)], (kx - 0.65, 1.375, kz + 0.105), "M_Glut", 5, rot=(90, 0, 0))], "x", 12, 40)
    kol((kx - 0.65, 0.6, kz), (0.45, 1.2, 0.45))
    for p in (-4.0, 4.0):
        an_wand("vorn", b, t, p, lambda: innenfenster(1.6, 1.0, 0.95, False))
    an_wand("links", b, t, 2.4, lambda: innenfenster(1.6, 1.0, 0.95, False))
    an_wand("rechts", b, t, -2.0, lambda: innenfenster(1.6, 1.0, 0.95, False))
    wimpelkette(-b / 2 + 0.3, b / 2 - 0.3, 2.45, 1.6, 17)
    haengelampe(-2.0, 1.85, 0.6, 0.5, "Links", 1.7)
    haengelampe(2.0, 1.85, 0.6, 0.5, "Rechts", 1.7)
    haengelampe(0.0, 1.95, 2.9, 0.45, "Vorn", 1.6)
    arbeit("SCOUT", 0, 0.35, z, (0, 1.05, 2.7))


# ── Grosser Bauhof ──────────────────────────────────────────────────────────

def construction_yard_2():
    b, t = 13.4, 10.6
    gs.bauhof(b, t, 3.8, 6.0, False)
    hinten = -t / 2
    # Drehkran mit Ausleger hinten links, Brueckenmodell und Brennofen hinten rechts
    x, z = -b / 2 + 2.95, hinten + 1.35
    lathe([(0.55, 0), (0.52, 0.18), (0.20, 0.22)], (x, 0, z), "M_Stein", 16, 0.02)
    box((0.24, 2.9, 0.24), (x, 1.55, z), "M_Balken", 0.04)
    schwing("Drehkran", (x, 2.9, z), [box((2.0, 0.16, 0.16), (x + 0.55, 2.95, z), "M_Holz", 0.03), box((0.10, 0.10, 1.0), (x - 0.35, 2.95, z), "M_Holz", 0.02), box((0.42, 0.34, 0.42), (x - 0.45, 2.74, z), "M_Stein", 0.04),
                                       rod(0.012, 1.25, (x + 1.40, 2.30, z), "M_Heu", "y", 5, 0), box((0.62, 0.40, 0.42), (x + 1.40, 1.52, z), "M_Ziegel", 0.03), box((0.65, 0.05, 0.45), (x + 1.40, 1.52, z), "M_Heu", 0.01)], "y", 26, 260)
    kol((x, 1.0, z), (1.0, 2.0, 1.0))
    ox, oz = b / 2 - 1.55, hinten + 1.15
    lathe([(0.92, 0), (0.95, 0.65), (0.78, 1.25), (0.40, 1.75), (0.30, 1.85), (0.28, 3.9)], (ox, 0, oz), "M_Ziegel", 18, 0.02, wobble=0.012)
    gb.bogen(ox, 0.14, oz + 0.86, 0.30, 0.24, 0.12, "M_Stein")
    gb.bogen(ox, 0.16, oz + 0.92, 0.22, 0.20, 0.08, "M_Dunkel")
    puls("Brand", (ox, 0.3, oz + 0.95), [ball(0.16, (ox, 0.32, oz + 0.94), "M_Glut", 0.8, 10)], 0.12)
    kol((ox, 0.8, oz), (1.9, 1.6, 1.9))
    anker("Feuer_Brand", (ox, 0.6, oz + 1.6))
    for i in range(6):                                                  # frische Ziegel
        box((0.26, 0.12, 0.14), (ox - 1.25 + 0.03 * (i % 2), 0.06 + 0.125 * (i // 2), oz + 0.75 + 0.17 * (i % 2)), "M_Ziegel", 0.01)
    platz(5, ox - 1.15, oz + 1.65, 150)


# ── Bezirkstor ──────────────────────────────────────────────────────────────

def district_gate():
    b, t = 10.8, 8.8
    huelle(b, t, 3.3, 5.1, wand="M_Stein", sockel=None, dach="M_DachReise", binder=3)
    steinboden(b, t, "M_Platte", 0.95)
    hinten = -t / 2
    # Blickfang: das grosse Tor mit Fallgitter, Winde und Wappen
    lathe([(1.45, 0), (1.45, 0.16), (1.15, 0.18)], (0, 1.35, hinten + 0.04), "M_Platte", 28, 0.01, rot=(90, 0, 0))
    for s in (-1, 1):
        box((0.32, 1.40, 0.24), (s * 1.30, 0.70, hinten + 0.12), "M_Platte", 0.03)
    box((2.3, 1.45, 0.05), (0, 0.72, hinten + 0.21), "M_Dunkel", 0)
    lathe([(1.14, 0), (0, 0.01)], (0, 1.35, hinten + 0.225), "M_Dunkel", 26, rot=(90, 0, 0))
    gitter = [box((0.09, 2.25, 0.09), (-0.90 + 0.36 * i, 1.32 - 0.10 * (abs(i - 2.5) > 2), hinten + 0.30), "M_Metall", 0.012) for i in range(6)] + [box((2.1, 0.08, 0.10), (0, 0.45 + 0.52 * i, hinten + 0.31), "M_Metall", 0.012) for i in range(4)]
    gitter += [lathe([(0.055, 0), (0, 0.14)], (-0.90 + 0.36 * i, 0.20, hinten + 0.30), "M_Metall", 4, rot=(180, 0, 0)) for i in range(6)]
    schieb("Gitter", (0, 1.3, hinten + 0.16), gitter, [(0, (0, 0, 0)), (90, (0, 0.35, 0)), (170, (0, 0.35, 0)), (260, (0, 0, 0)), (320, (0, 0, 0))])
    kol((0, 1.2, hinten + 0.2), (3.2, 2.4, 0.5))
    for s in (-1, 1):                                                   # Winde mit Kette
        rod(0.025, 1.7, (s * 2.05, 2.05, hinten + 0.30), "M_Metall", "y", 6, 0)
    runde("Winde", (2.05, 1.05, hinten + 0.55), [rod(0.18, 0.55, (2.05, 1.05, hinten + 0.55), "M_Holz", "x", 14, 0.01)] + [box((0.05, 0.95, 0.06), (2.38, 1.05, hinten + 0.55), "M_Balken", 0.01, rot=(a, 0, 0)) for a in (0, 60, 120)], "x", 320)
    for q in (-1, 1):
        box((0.10, 1.10, 0.30), (2.05 + q * 0.42 - 0.06, 0.55, hinten + 0.55), "M_Balken", 0.02)
    kol((2.1, 0.7, hinten + 0.5), (1.1, 1.4, 0.8))
    for i, (p, m) in enumerate(((-4.5, "M_Blau"), (4.5, "M_Rot"))):      # Banner
        schwing("Banner%d" % i, (p, 2.95, hinten + 0.14), [box((0.95, 1.6, 0.03), (p, 2.12, hinten + 0.14), m, 0.01, teilen=2), rod(0.22, 0.04, (p, 2.25, hinten + 0.145), "M_Gelb", "z", 16, 0), rod(0.03, 1.15, (p, 2.95, hinten + 0.14), "M_Balken", "x", 7, 0)], "x", 2.0, 100 + 20 * i)
    packplatz(-0.35, -1.0)
    # Links: Zolltisch mit Waage und Stempeln, rechts: Handkarren mit Fracht
    px, pz = -b / 2 + 1.35, -0.85
    tisch(px, pz, 1.1, 2.0, 0.54, "M_DachReise")
    box((0.40, 0.05, 0.50), (px, 0.565, pz + 0.45), "M_Rot", 0.01, rot=(0, 6, 0))
    box((0.36, 0.055, 0.46), (px, 0.568, pz + 0.45), "M_Creme", 0, rot=(0, 6, 0))
    for i in range(3):
        rod(0.045, 0.05, (px + 0.30, 0.565, pz + 0.10 - 0.14 * i), "M_Holz", "y", 10, 0.005)
        ball(0.040, (px + 0.30, 0.64, pz + 0.10 - 0.14 * i), ("M_Rot", "M_Blau", "M_Gelb")[i], n=9)
    wx, wz = px - 0.05, pz - 0.60
    lathe([(0.13, 0), (0.10, 0.03), (0.022, 0.05), (0.02, 0.50)], (wx, 0.54, wz), "M_Gelb", 12)
    teile = [box((0.04, 0.03, 0.62), (wx, 1.04, wz), "M_Gelb", 0.008)]
    for s in (-1, 1):
        teile += [rod(0.005, 0.26, (wx, 0.90, wz + s * 0.28), "M_Dunkel", "y", 4, 0), lathe([(0.04, 0), (0.11, 0.03), (0.10, 0.035), (0, 0.01)], (wx, 0.75, wz + s * 0.28), "M_Gelb", 12)]
    schwing("Waage", (wx, 1.04, wz), teile + [ball(0.045, (wx, 0.81, wz - 0.28), "M_Rot", n=8)], "x", 7, 78)
    cx, cz = b / 2 - 1.45, -0.85
    box((1.15, 0.08, 1.75), (cx, 0.42, cz), "M_Hellholz", 0.02)
    for s in (-1, 1):
        box((0.06, 0.28, 1.75), (cx + s * 0.55, 0.58, cz), "M_Holz", 0.015)
        rod(0.36, 0.08, (cx + s * 0.68, 0.36, cz), "M_Holz", "x", 18, 0.01)
        rod(0.09, 0.12, (cx + s * 0.68, 0.36, cz), "M_Dunkel", "x", 10, 0)
        for a in (0, 60, 120):
            box((0.09, 0.62, 0.05), (cx + s * 0.68, 0.36, cz), "M_Balken", 0, rot=(a, 0, 0))
        rod(0.030, 1.05, (cx + s * 0.40, 0.40, cz + 1.35), "M_Balken", "z", 7, 0)
    for i in range(4):
        gross((cx - 0.26 + 0.52 * (i % 2), 0.46, cz - 0.45 + 0.75 * (i // 2)), 0, lambda: ware((1, 2)[i in (1, 2)]), 1.35 if i in (0, 3) else 1.1)
    kol((cx, 0.45, cz), (1.5, 0.9, 1.9))
    # Vorn links: Wachstube mit Schluesselbrett, vorn rechts: Ofen
    def schluessel():
        box((1.35, 0.72, 0.05), (0, 1.60, 0.04), "M_Holz", 0.03)
        for i in range(8):
            q, y = -0.51 + 0.34 * (i % 4), 1.78 - 0.32 * (i // 4)
            rod(0.010, 0.07, (q, y, 0.09), "M_Dunkel", "z", 5, 0)
            lathe([(0.045, 0), (0.050, 0.008), (0.045, 0.016), (0.030, 0.016), (0.030, 0)], (q, y - 0.04, 0.09), "M_Gelb", 12, rot=(90, 0, 0))
            box((0.016, 0.13, 0.012), (q, y - 0.14, 0.10), "M_Gelb", 0)
            box((0.04, 0.016, 0.012), (q + 0.02, y - 0.19, 0.10), "M_Gelb", 0)
    an_wand("links", b, t, 2.55, schluessel)
    qx, qz = -b / 2 + 1.75, t / 2 - 1.45
    teppich(qx, qz, 0.98, "M_DachReise")
    tisch(qx, qz, 0.75, 0.75, 0.38)
    for i in range(5):                                                  # Kartenspiel
        box((0.09, 0.006, 0.13), (qx - 0.16 + 0.08 * i, 0.385 + 0.002 * i, qz + 0.05 * (i % 2)), ("M_Creme", "M_Rot")[i % 2], 0, rot=(0, 25 * i, 0))
    becher(qx + 0.25, 0.38, qz - 0.20)
    for q in ((-0.72, 0.10), (0.15, 0.78), (0.74, -0.15)):
        hocker(qx + q[0], qz + q[1])
    ofen(b / 2 - 0.65, t / 2 - 0.65)
    gross((b / 2 - 1.55, 0, t / 2 - 0.55), 0, lambda: fass(0, 0, 0), 1.55)
    kol((b / 2 - 1.55, 0.3, t / 2 - 0.55), (0.5, 0.6, 0.5))
    # Schilde an der Wand
    for p, m, m2 in ((0.9, "M_Blau", "M_Gelb"), (2.1, "M_Rot", "M_Creme")):
        an_wand("rechts", b, t, p, lambda: (lathe([(0.34, 0), (0.34, 0.04), (0.10, 0.09), (0, 0.10)], (0, 1.85, 0.03), m, 18, rot=(90, 0, 0)), box((0.60, 0.09, 0.03), (0, 1.85, 0.09), m2, 0.01), box((0.09, 0.60, 0.03), (0, 1.85, 0.09), m2, 0.01), ball(0.07, (0, 1.85, 0.11), "M_Metall", 1.0, 10)))
    # Eigenes Detail: Wachhund schlaeft auf seiner Decke
    dx, dz = 2.65, 2.35
    lathe([(0.52, 0), (0.50, 0.03), (0, 0.035)], (dx, 0, dz), "M_Rot", 18, wobble=0.04)
    puls("Hund", (dx, 0.03, dz), [ball(0.24, (dx, 0.17, dz), "M_DachRoh", 0.62, 13), ball(0.13, (dx - 0.28, 0.14, dz + 0.10), "M_DachRoh", 0.8, 12), ball(0.075, (dx - 0.38, 0.10, dz + 0.13), "M_Creme", 0.75, 9), ball(0.024, (dx - 0.45, 0.12, dz + 0.14), "M_Dunkel", n=6)] +
         [ball(0.06, (dx - 0.24, 0.20, dz + 0.10 + s * 0.11), "M_Balken", 0.5, 8) for s in (-1, 1)] + [lathe([(0.04, 0), (0.03, 0.16), (0, 0.22)], (dx + 0.20, 0.10, dz + 0.10), "M_DachRoh", 7, rot=(60, 0, -30))], 0.045, 66)
    kol((dx, 0.12, dz), (0.8, 0.24, 0.6))
    fensterreihe(b, t, links=(1.0,), rechts=(3.2,), vorn=(-2.8, 2.8), y=2.1)
    haengelampe(-1.8, 2.1, 0.5, 0.6, "Links", 1.8)
    haengelampe(1.8, 2.1, 0.5, 0.6, "Rechts", 1.8)
    haengelampe(qx, 2.0, qz, 0.65, "Wache", 1.6)
    platz(1, px + 1.0, pz + 0.3, -90)


# town_hall.glb kommt seit v16.51 aus gen_innen_baum.py
RAEUME = ["farmhouse", "hunter_hut", "tavern", "bathhouse", "large_storage", "food_store", "water_tower", "garden_adv", "expedition_camp", "construction_yard_2", "district_gate"]
gi.KLEIN = list(gi.KLEIN) + ["requisiten_dorf"]

if __name__ == "__main__":
    gi.bauen((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ["requisiten_dorf"] + RAEUME, globals())
