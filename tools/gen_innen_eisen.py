# Baut die Innenraeume der Eisen- und Eisenbahnzeit (Kohle, Barren, Stahl, Maschinen, Dynamit) und die Gegenstaende ihrer Minispiele (v16.28).
#   blender --background --python tools/gen_innen_eisen.py -- [name ...]      ohne Namen: alle
# Huelle und Einrichtung stehen in gen_innen.py, gen_innen_siedler.py und gen_innen_dorf.py. "requisiten_eisen" = Teile fuer game/work/ (WorkGame.teil()).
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
import gen_innen_dorf as gd  # noqa: E402
from gen_innen import an_wand, anker, becher, besen, gross, haengelampe, hocker, huelle, innenfenster, kol, kristall, stange, steinboden, stollen, stuetze, teppich, werkbank, werkzeugwand  # noqa: E402
from gen_innen_siedler import arbeit, fensterreihe, platz, regal, tisch, weg  # noqa: E402
from gen_innen_dorf import stempel  # noqa: E402
from gen_gebaeude import busch, dreh, fass, fels, kiste, korb, laterne, puls, runde, sack, schieb, schwing  # noqa: E402
from gen_modelle import ball, finish, lathe, mesh, rod  # noqa: E402

box = gs.box
tau = math.tau
RADIEN = (0.10, 0.15, 0.20, 0.25)                                       # Zahnraeder: Teilkreis, Zaehne = Radius * 80 (game/work/GearGame.gd)


# ── Bausteine ───────────────────────────────────────────────────────────────

def rad(x, y, z, r, zaehne, m="M_Metall", d=0.05, achse="z", nabe="M_Dunkel", speichen=0, hoch=None):
    """Zahnrad, dessen Zaehne wirklich ineinandergreifen: r = Teilkreis. Ein Zahn zeigt nach +x."""
    h = hoch or min(0.022, r * 0.16)
    p = []
    for i in range(zaehne):
        for q, w in ((-0.36, -1), (-0.17, 1), (0.17, 1), (0.36, -1)):
            a = tau * (i + q) / zaehne
            p.append(((r + w * h) * math.cos(a), (r + w * h) * math.sin(a)))
    n = len(p)
    dreh_ = {"z": lambda a, b, c: (x + a, y + b, z + c), "x": lambda a, b, c: (x + c, y + b, z + a), "y": lambda a, b, c: (x + a, y + c, z + b)}[achse]
    ri = r * 0.70 if speichen else 0.0
    if speichen:                                                        # Kranz mit Speichen
        vs = [dreh_(a, b, c) for c in (-d / 2, d / 2) for a, b in p] + [dreh_(a * ri / r, b * ri / r, c) for c in (-d / 2, d / 2) for a, b in p]
        fs = []
        for i in range(n):
            j = (i + 1) % n
            fs += [(i, j, n + j, n + i), (2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i), (i, j, 2 * n + j, 2 * n + i), (n + i, n + j, 3 * n + j, 3 * n + i)]
    else:
        vs = [dreh_(a, b, c) for c in (-d / 2, d / 2) for a, b in p] + [dreh_(a * 0.80 / 1, b * 0.80, c) for c in (-d / 2, d / 2) for a, b in ((r * math.cos(tau * i / n), r * math.sin(tau * i / n)) for i in range(n))]
        fs = [f for i in range(n) for f in ((i, (i + 1) % n, n + (i + 1) % n, n + i), (2 * n + i, 2 * n + (i + 1) % n, (i + 1) % n, i), (3 * n + i, n + i, n + (i + 1) % n, 3 * n + (i + 1) % n))] + [tuple(range(3 * n - 1, 2 * n - 1, -1)), tuple(range(3 * n, 4 * n))]
    t = [finish(mesh("Zahnrad", vs, fs), 0, 1, m, 40.0)]
    for i in range(speichen):
        a = 180.0 * i / speichen
        rot = {"z": (0, 0, a), "x": (a, 0, 0), "y": (0, a, 0)}[achse]
        gr = {"z": (2 * ri + 0.02, r * 0.16, d * 0.7), "x": (d * 0.7, 2 * ri + 0.02, r * 0.16), "y": (2 * ri + 0.02, d * 0.7, r * 0.16)}[achse]
        t.append(box(gr, (x, y, z), m, 0.008, rot=rot))
    t.append(rod(r * 0.22, d + 0.03, (x, y, z), nabe, achse, 12, 0.004))
    return t


def schwungrad(x, y, z, r, m="M_Rot", nabe="M_Dunkel", speichen=3, d=0.14):
    """Glattes Rad mit Speichen, Achse in z"""
    k = r * 0.13
    n, profil = 40, ((r - k, -d / 2), (r - 0.02, -d / 2), (r, -d / 2 + 0.02), (r, d / 2 - 0.02), (r - 0.02, d / 2), (r - k, d / 2))
    vs = [(x + q * math.cos(tau * i / n), y + q * math.sin(tau * i / n), z + c) for q, c in profil for i in range(n)]
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) % 6 * n + (i + 1) % n, (j + 1) % 6 * n + i) for j in range(6) for i in range(n)]
    t = [finish(mesh("Schwungrad", vs, fs), 0, 1, m, 40.0)]
    for i in range(speichen):
        t.append(box((2 * r - k, r * 0.11, d * 0.55), (x, y, z), m, 0.012, rot=(0, 0, 180.0 * i / speichen)))
    t.append(rod(r * 0.17, d + 0.06, (x, y, z), nabe, "z", 14, 0.006))
    return t


def niete(punkte, r=0.022, m="M_Dunkel"):
    for q in punkte:
        ball(r, q, m, 0.8, 7)


def barren(x, y, z, m="M_Eisen", grad=0, s=1.0):
    return stempel("barren" + m, lambda: box((0.40, 0.11, 0.18), (0, 0.055, 0), m, 0.014, top=0.80), (x, y, z), grad, s)


def barrenstapel(x, z, lagen=4, m="M_Eisen", grad=0):
    def f():
        box((0.95, 0.07, 0.95), (0, 0.035, 0), "M_Holz", 0.015)
        for k in range(lagen):
            for i in range(4 if k < lagen - 1 else 2):
                q = -0.33 + 0.22 * i
                barren(*((-0.22, 0.07 + 0.115 * k, q) if k % 2 == 0 else (q, 0.07 + 0.115 * k, -0.22)), m, 0 if k % 2 == 0 else 90)
                barren(*((0.22, 0.07 + 0.115 * k, q) if k % 2 == 0 else (q, 0.07 + 0.115 * k, 0.22)), m, 0 if k % 2 == 0 else 90)
    gross((x, 0, z), grad, f, 1.0)
    kol((x, 0.25, z), (0.95, 0.5 + 0.02 * lagen, 0.95), grad)


def kohle(x, y, z, r, n=7):
    """Haufen aus Kohlebrocken"""
    lathe([(r, 0), (r * 0.72, r * 0.30), (r * 0.30, r * 0.62), (0, r * 0.68)], (x, y, z), "M_Kohle", 11, wobble=0.08)
    for i in range(n):
        a = i * 2.4
        q = r * (0.95 - 0.75 * i / n)
        stempel("kohle%d" % (i % 3), lambda: fels(0, -0.05, 0, 0.12, "M_Kohle", 0.9, 9), (x + q * math.cos(a), y + r * 0.62 * (1 - q / r) ** 0.8, z + q * math.sin(a)), a * 57, 0.7 + 0.5 * r)


def lore_leer(tief=0.0):
    """Wagen mit drei offenen Faechern, je 0.27 breit, Boden bei y = 0.30, Rand hinten 0.62, vorn 0.50. Raeder stehen auf y = 0.09."""
    box((0.90, 0.06, 0.50), (0, 0.27, 0), "M_Dunkel", 0.012)
    box((0.92, 0.34, 0.04), (0, 0.46, -0.24), "M_Holz", 0.012)
    box((0.92, 0.20, 0.04), (0, 0.39, 0.24), "M_Holz", 0.012)
    box((0.96, 0.035, 0.055), (0, 0.50, 0.24), "M_Metall", 0.008)
    box((0.96, 0.035, 0.055), (0, 0.635, -0.24), "M_Metall", 0.008)
    for i in range(4):
        x = -0.435 + 0.29 * i
        box((0.035, 0.26, 0.46), (x, 0.40, 0), "M_Holz" if i in (0, 3) else "M_Hellholz", 0.008)
        box((0.045, 0.22, 0.012), (x, 0.39, 0.266), "M_Metall", 0.004)
    for a in (-1, 1):
        for q in (-1, 1):
            rod(0.10, 0.045, (a * 0.27, 0.19, q * 0.24), "M_Dunkel", "z", 14, 0.008)
            rod(0.035, 0.06, (a * 0.27, 0.19, q * 0.245), "M_Metall", "z", 9, 0)
        rod(0.022, 0.16, (a * 0.53, 0.27, 0), "M_Metall", "x", 7, 0)


def rutsche():
    """Haengt an einer Laufschiene, Oeffnung bei y = 0"""
    lathe([(0.34, 0.62), (0.32, 0.60), (0.135, 0.18), (0.135, 0.02), (0.165, 0.02), (0.165, 0.19), (0.36, 0.62)], (0, 0, 0), "M_DachWerk", 4, 0.008, rot=(0, 45, 0))
    lathe([(0.185, 0.0), (0.185, 0.04), (0.13, 0.04), (0.13, 0.0)], (0, 0, 0), "M_Gelb", 4, 0.004, rot=(0, 45, 0))
    for s in (-1, 1):
        box((0.035, 0.26, 0.05), (s * 0.20, 0.66, 0), "M_Dunkel", 0.006)
        rod(0.05, 0.05, (s * 0.20, 0.76, 0), "M_Metall", "z", 12, 0.006)
    kohle(0, 0.50, 0, 0.19, 5)


def tiegel():
    """Ursprung = Schnauze. Der Topf haengt links daneben und kippt nach rechts."""
    x = -0.30
    lathe([(0, -0.34), (0.15, -0.33), (0.21, -0.24), (0.235, 0.02), (0.205, 0.02), (0.185, -0.20), (0, -0.27)], (x, 0, 0), "M_Dunkel", 20, 0.005)
    for y in (-0.20, -0.06):
        lathe([(0.222 + 0.05 * (y + 0.2), y), (0.232 + 0.05 * (y + 0.2), y + 0.015), (0.224 + 0.05 * (y + 0.2), y + 0.03)], (x, 0, 0), "M_Metall", 20)
    box((0.15, 0.03, 0.11), (-0.045, -0.012, 0), "M_Dunkel", 0.006, rot=(0, 0, -8))
    for s in (-1, 1):
        box((0.13, 0.045, 0.016), (-0.045, 0.010, s * 0.050), "M_Dunkel", 0.004, rot=(0, 0, -8))
        rod(0.028, 0.06, (x, -0.10, s * 0.245), "M_Metall", "z", 9, 0)
    lathe([(0.200, -0.035), (0, -0.034)], (x, 0, 0), "M_Glut", 20)


def buegel():
    """Traegt den Tiegel am Zapfen, Ursprung = Zapfen"""
    for s in (-1, 1):
        box((0.045, 0.52, 0.022), (0, 0.24, s * 0.262), "M_Metall", 0.006)
    box((0.055, 0.03, 0.56), (0, 0.50, 0), "M_Metall", 0.008)
    for i in range(7):
        rod(0.022 if i % 2 else 0.028, 0.07, (0, 0.55 + 0.07 * i, 0), "M_Dunkel", "y", 6, 0)


def huelse():
    """Pappröhre, offen, steht auf y = 0"""
    lathe([(0, 0.004), (0.074, 0.0), (0.078, 0.01), (0.078, 0.30), (0.064, 0.30), (0.064, 0.05), (0, 0.05)], (0, 0, 0), "M_Rot", 18, 0.002)
    lathe([(0.080, 0.10), (0.082, 0.11), (0.082, 0.18), (0.080, 0.19)], (0, 0, 0), "M_Creme", 18)


def huelse_deckel():
    lathe([(0.082, 0.0), (0.084, 0.03), (0.05, 0.05), (0, 0.052)], (0, 0, 0), "M_Dunkel", 18, 0.003)
    for i in range(5):
        stange(0.009, 0.05, (0.012 * math.sin(i * 1.4), 0.07 + 0.038 * i, 0.012 * math.cos(i * 1.9)), "M_Sack", "y", 6, 0, rot=(12 * (-1) ** i, 0, 16 * (-1) ** (i // 2)))


def pulverloeffel():
    """Ursprung = Mitte der Schaufel, Stiel nach vorn rechts oben"""
    lathe([(0, -0.045), (0.075, -0.030), (0.105, 0.012), (0.112, 0.026), (0.098, 0.026), (0.070, -0.012), (0, -0.022)], (0, 0, 0), "M_Hellholz", 18, 0.003)
    stange(0.014, 0.42, (0.17, 0.10, 0.15), "M_Hellholz", "y", 8, 0, rot=(55, 0, -50))


def flasche(i):
    """Hindernis auf dem Tisch: 0 flacher Moerser, 1 Flasche, 2 hohe Kanne. Hoehen 0.18 / 0.32 / 0.46 (game/work/PowderGame.gd)."""
    if i == 0:
        lathe([(0.05, 0), (0.06, 0.03), (0.095, 0.13), (0.10, 0.15), (0.08, 0.15), (0, 0.07)], (0, 0, 0), "M_Stein", 16, 0.004)
        stange(0.018, 0.15, (0.02, 0.10, 0), "M_Hellholz", "y", 8, 0, rot=(0, 0, -20))
    elif i == 1:
        lathe([(0.075, 0), (0.09, 0.02), (0.09, 0.16), (0.032, 0.23), (0.030, 0.29), (0.040, 0.295)], (0, 0, 0), "M_DachWerk", 16, 0.004)
        rod(0.026, 0.05, (0, 0.30, 0), "M_Hellholz", "y", 9, 0)
        box((0.10, 0.075, 0.01), (0, 0.10, 0.088), "M_Creme", 0)
    else:
        lathe([(0.095, 0), (0.10, 0.03), (0.075, 0.30), (0.085, 0.38), (0.07, 0.38), (0, 0.30)], (0, 0, 0), "M_Blau", 16, 0.004)
        lathe([(0.088, 0.37), (0.05, 0.43), (0.015, 0.44), (0.02, 0.46), (0, 0.46)], (0, 0, 0), "M_Metall", 14)
        gs.ring(0.075, 0.115, 0.20, 0, "M_Blau", 0.018, 360)


def pulverfass():
    lathe([(0.17, 0), (0.205, 0.10), (0.205, 0.20), (0.185, 0.30), (0.160, 0.30), (0.16, 0.20), (0, 0.20)], (0, 0, 0), "M_Rot", 20, 0.004)
    for y, r in ((0.06, 0.195), (0.235, 0.202)):
        lathe([(r, y), (r + 0.008, y + 0.012), (r, y + 0.026)], (0, 0, 0), "M_Dunkel", 20)
    lathe([(0.160, 0.24), (0.09, 0.285), (0, 0.31)], (0, 0, 0), "M_Kohle", 18, wobble=0.03)


def handbalg():
    """Blasebalg mit Duese nach hinten (-z), steht auf y = 0"""
    box((0.34, 0.035, 0.40), (0, 0.018, 0), "M_Holz", 0.010)
    box((0.29, 0.15, 0.35), (0, 0.11, 0), "M_DachRoh", 0.03)
    for y in (0.075, 0.115, 0.155):
        box((0.31, 0.012, 0.37), (0, y, 0), "M_Dunkel", 0.004)
    box((0.34, 0.035, 0.40), (0, 0.20, 0), "M_Holz", 0.010)
    rod(0.022, 0.24, (0, 0.24, 0.10), "M_Rot", "x", 9, 0.004)
    stange(0.035, 0.26, (0, 0.10, -0.30), "M_Metall", "y", 11, 0, rot=(72, 0, 0))


def warnzeichen(s=1.0):
    """Dreieck mit Flamme, Blick nach +z, Mitte bei (0, 0)"""
    for k, m, d in ((1.0, "M_Dunkel", 0.02), (0.84, "M_Gelb", 0.035)):
        finish(mesh("Warn", [(a * k * s, b * k * s, c) for c in (0, d) for a, b in ((-0.36, -0.24), (0.36, -0.24), (0, 0.40))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0, 1, m)
    lathe([(0, -0.17 * s), (0.085 * s, -0.10 * s), (0.055 * s, 0.03 * s), (0, 0.17 * s)], (0, 0, 0.03), "M_Rot", 10)


# ── Gegenstaende der Minispiele ─────────────────────────────────────────────

def requisiten_eisen():
    def t(name, f):
        vor = set(bpy.data.objects)
        f()
        bpy.context.view_layer.update()
        e = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(e)
        for o in set(bpy.data.objects) - vor - {e}:
            if o.parent is None:
                o.parent = e
    for name, f in (("Lore3", lore_leer), ("Rutsche", rutsche), ("Tiegel", tiegel), ("Buegel", buegel), ("Huelse", huelse), ("Huelsendeckel", huelse_deckel),
                    ("Pulverloeffel", pulverloeffel), ("Pulverfass", pulverfass), ("Handbalg", handbalg)):
        t(name, f)
    t("Kohlefuellung", lambda: (lathe([(0.17, 0), (0.16, 0.06), (0.08, 0.10), (0, 0.115)], (0, 0, 0), "M_Kohle", 9, wobble=0.09), [fels(0.075 * math.cos(i * 1.9), 0.035 + 0.012 * (i % 3), 0.085 * math.sin(i * 1.9), 0.055, "M_Kohle", 0.9, 9) for i in range(6)]))
    t("Kohlebrocken", lambda: [fels(a, y, c, r, "M_Kohle", 1.0, 9) for a, y, c, r in ((0, -0.05, 0, 0.075), (0.07, -0.02, 0.03, 0.052), (-0.06, -0.01, 0.02, 0.050))])
    for i, r in enumerate(RADIEN):
        t("Rad_%d" % i, lambda: rad(0, 0, 0, r, round(r * 80), ("M_Gelb", "M_Metall", "M_Erz", "M_DachWerk")[i], 0.055))
    t("Radzapfen", lambda: (rod(0.030, 0.10, (0, 0, 0), "M_Dunkel", "z", 12, 0.004), rod(0.048, 0.02, (0, 0, -0.04), "M_Metall", "z", 14, 0.004)))
    t("Radkurbel", lambda: (box((0.045, 0.21, 0.03), (0, 0.085, 0), "M_Metall", 0.010), rod(0.040, 0.05, (0, 0, 0), "M_Dunkel", "z", 11, 0.004), rod(0.022, 0.11, (0, 0.18, 0.06), "M_Rot", "z", 10, 0.004)))
    t("Blechfrettchen", blechfrettchen)
    t("Dampfpfeife", lambda: (rod(0.045, 0.22, (0, 0.11, 0), "M_Gelb", "y", 14, 0.006), lathe([(0.065, 0.20), (0.065, 0.24), (0.03, 0.30), (0, 0.31)], (0, 0, 0), "M_Gelb", 14, 0.004), box((0.05, 0.03, 0.10), (0, 0.15, 0.03), "M_Dunkel", 0.004)))
    for i in range(3):
        t("Hindernis_%d" % i, lambda: flasche(i))


def blechfrettchen():
    """Aufziehfigur, die am Ende des Raederwerks tanzt. Steht auf y = 0."""
    box((0.20, 0.05, 0.14), (0, 0.025, 0), "M_Holz", 0.012)
    rod(0.055, 0.20, (0, 0.17, 0), "M_Metall", "y", 14, 0.02)
    rod(0.058, 0.03, (0, 0.13, 0), "M_Rot", "y", 14, 0.004)
    ball(0.068, (0, 0.315, 0), "M_Metall", 0.9, 14)
    lathe([(0.036, 0), (0.024, 0.045), (0, 0.055)], (0, 0.300, 0.045), "M_Creme", 10, rot=(90, 0, 0))
    ball(0.013, (0, 0.302, 0.102), "M_Dunkel", n=7)
    for s in (-1, 1):
        ball(0.022, (s * 0.048, 0.375, 0), "M_Rot", 1.0, 8)
        ball(0.012, (s * 0.026, 0.335, 0.055), "M_Dunkel", n=7)
        stange(0.014, 0.13, (s * 0.085, 0.21, 0.01), "M_Metall", "y", 7, 0, rot=(0, 0, s * 38))


# ── Kohlemine ───────────────────────────────────────────────────────────────

def coal_mine():
    b, t, h = 12.4, 10.0, 4.1
    stollen(b, t, h, "M_Dunkel", "M_FelsDunkel", "M_FelsDunkel")
    hinten = -t / 2
    for s in (-1, 1):                                                   # das Floez laeuft an den Seiten weiter
        for i in range(9):
            q = hinten + 0.6 + 0.82 * i
            fels(s * (b / 2 - 0.42), 1.75 + 0.30 * math.sin(i * 0.8 + s), q, 0.56 + 0.10 * (i % 3), "M_Kohle", 0.75, 11)
            if i % 2:
                fels(s * (b / 2 - 0.50), 2.45 + 0.30 * math.sin(i * 0.8 + s), q + 0.3, 0.38, "M_Kohle", 0.8, 10)
    # Blickfang: dickes Kohlefloez quer durch die Rueckwand, davor der Bunker, den ein Becherwerk fuellt
    for i in range(13):
        q = -5.4 + 0.9 * i
        fels(q, 1.85 + 0.35 * math.sin(i * 0.7), hinten + 0.40, 0.62 + 0.12 * (i % 3), "M_Kohle", 0.75, 12)
        if i % 2:
            fels(q + 0.3, 2.55 + 0.35 * math.sin(i * 0.7), hinten + 0.42, 0.40, "M_Kohle", 0.8, 11)
    for x, y in ((-3.4, 2.35), (-4.8, 1.75), (3.1, 2.45), (4.5, 2.15), (2.4, 1.7)):       # Kohle glitzert
        kristall(x, y, hinten + 0.86, 0.13, "M_Kristall", 40 * x, 60)
    bz = hinten + 1.30                                                  # Bunker auf vier Beinen
    for s in (-1, 1):
        for q in (-0.42, 0.42):
            box((0.18, 1.95, 0.18), (s * 1.20, 0.97, bz + q), "M_Balken", 0.03)
        box((0.12, 0.12, 1.0), (s * 1.20, 0.55, bz), "M_Balken", 0.02)
        stange(0.05, 1.25, (s * 0.88, 1.45, bz + 0.45), "M_Balken", "y", 7, 0, rot=(0, 0, s * 48))
    o = lathe([(0.60, 1.62), (1.62, 2.35), (1.62, 3.05), (1.50, 3.05), (1.50, 2.80), (0, 2.80)], (0, 0, 0), "M_Holz", 4, 0.02, rot=(0, 45, 0))
    bpy.context.view_layer.update()
    o.matrix_world = Matrix.Translation(gi.g((0, 0, bz))) @ Matrix.Diagonal((1, 0.5, 1, 1)) @ o.matrix_world      # breiter als tief
    for y, k in ((2.44, 1.155), (2.92, 1.155)):
        for s in (-1, 1):
            box((2 * k + 0.06, 0.08, 0.05), (0, y, bz + s * 0.585), "M_Metall", 0.01)
            box((0.05, 0.08, 1.18), (s * (k + 0.01), y, bz), "M_Metall", 0.01)
    kohle(-0.35, 2.80, bz, 0.55, 8)
    kohle(0.45, 2.80, bz, 0.48, 7)
    kol((0, 1.0, bz), (2.6, 2.0, 1.1))
    # Becherwerk: Band steigt von links unten auf
    x0, y0, x1, y1 = -4.55, 0.42, -1.05, 3.22
    w = math.degrees(math.atan2(y1 - y0, x1 - x0))
    l = math.hypot(x1 - x0, y1 - y0)
    for q in (-1, 1):
        box((l + 0.3, 0.16, 0.07), ((x0 + x1) / 2, (y0 + y1) / 2 - 0.06, bz + q * 0.33), "M_Balken", 0.02, rot=(0, 0, w))
    box((l + 0.1, 0.03, 0.58), ((x0 + x1) / 2, (y0 + y1) / 2 + 0.01, bz), "M_Sack", 0, rot=(0, 0, w), teilen=1)
    for k in (0.15, 0.55, 0.88):
        x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
        for q in (-1, 1):
            box((0.12, y, 0.12), (x, y / 2 - 0.06, bz + q * 0.33), "M_Balken", 0.02)
    n = 7
    teile = []
    for i in range(n):
        k = (i + 0.12) / n
        x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
        teile += stempel("ladung", lambda: [fels(0.02, -0.02, -0.08, 0.16, "M_Kohle", 0.8, 9), fels(-0.10, -0.02, 0.10, 0.12, "M_Kohle", 0.8, 9)], (x, y + 0.03, bz))
        teile.append(box((0.05, 0.09, 0.56), (x - 0.17, y - 0.08, bz), "M_Metall", 0.006, rot=(0, 0, w)))
    schieb("Band", (x0, y0, bz), teile, [(0, (0, 0, 0)), (60, ((x1 - x0) / n, (y1 - y0) / n, 0))])
    for x, y in ((x0, y0), (x1, y1)):
        runde("Rolle%d" % int(x), (x, y - 0.03, bz), [rod(0.15, 0.74, (x, y - 0.03, bz), "M_Dunkel", "z", 12, 0.01), box((0.32, 0.05, 0.78), (x, y - 0.03, bz), "M_Metall", 0.006)], "z", 60, -1)
    kol((-3.4, 0.8, bz), (2.9, 1.6, 0.9))
    kohle(-5.0, 0, bz + 0.15, 0.62, 9)
    # Arbeitsplatz: Gleis quer durch den Raum, links und rechts Holztunnel
    z = -2.35
    for i in range(27):
        box((0.13, 0.05, 0.74), (-5.85 + 0.45 * i, 0.025, z), "M_Balken", 0.012)
    for s in (-1, 1):
        box((11.9, 0.055, 0.05), (0, 0.075, z + s * 0.24), "M_Metall", 0.008, teilen=1)
    for s in (-1, 1):
        x = s * 1.93
        for q in (-0.50, 0.50):
            box((0.13, 1.05, 0.10), (x + q, 0.52, z + 0.42), "M_Balken", 0.02)
            box((0.13, 1.05, 0.10), (x + q, 0.52, z - 0.42), "M_Balken", 0.02)
        for i in range(5):
            box((1.10, 0.185, 0.045), (x, 0.13 + 0.195 * i, z + 0.40), "M_Hellholz" if i % 2 else "M_Holz", 0.012)
        box((1.16, 1.0, 0.04), (x, 0.52, z - 0.40), "M_Holz", 0)
        box((1.26, 0.08, 1.02), (x, 1.07, z), "M_Balken", 0.02)
        box((0.04, 0.98, 0.72), (x + s * 0.50, 0.52, z), "M_Dunkel", 0)
        box((1.0, 0.94, 0.04), (x, 0.50, z - 0.36), "M_Dunkel", 0)
        gross((x + s * 0.18, 1.11, z), 0, lambda: laterne(0, 0, 0, s=1.0), 1.1)
        kol((x, 0.6, z), (1.25, 1.2, 1.0))
        kol((s * 4.0, 0.12, z), (3.0, 0.24, 0.7))
    kol((0, 0.3, z), (2.7, 0.6, 0.55))
    rod(0.035, 3.0, (0, 1.72, z), "M_Metall", "x", 9, 0)                # Laufschiene der Rutsche
    for s in (-1, 1):
        box((0.10, 0.10, 1.35), (s * 1.42, 1.78, z - 0.62), "M_Balken", 0.02)
    weg("COAL", lambda: (gross((0.35, 0.96, z), 0, rutsche, 1.0), gross((-0.35, 0, z), 0, lambda: (lore_leer(), [stempel("fuell", lambda: kohle(0, 0, 0, 0.15, 5), (-0.29 + 0.29 * i, 0.36, 0)) for i in range(3)]), 1.0)))
    # Rechts: volle Loren auf dem Abstellgleis und Grubenholz
    for i in range(7):
        gross((4.75 + 0.02 * (i % 2), 0.16 + 0.27 * (i // 3) + 0.0, 0.05 + 0.30 * (i % 3) + 0.15 * (i // 3)), 0, lambda: (rod(0.135, 2.0, (0, 0, 0), "M_Balken", "x", 10, 0), rod(0.115, 2.02, (0, 0, 0), "M_Hellholz", "x", 10, 0)), 1.0)
    kol((4.75, 0.4, 0.4), (2.1, 0.8, 1.1))
    gross((4.55, 0, 2.05), 90, lambda: (lore_leer(), [kohle(-0.29 + 0.29 * i, 0.42, 0, 0.17, 5) for i in range(3)]), 1.25)
    kol((4.55, 0.4, 2.05), (0.8, 0.8, 1.3))
    for q in (0.0, 0.32):
        def f():
            rod(0.026, 0.95, (0, 0.50, 0), "M_Hellholz", "y", 7, 0)
            box((0.56, 0.07, 0.07), (0, 0.95, 0), "M_Metall", 0.02, rot=(0, 0, 4))
        gross((5.35, 0, 3.05 + q), -84 + 20 * q, f, 1.0)
    # Links vorn: Kaue mit Helmen, Tisch und Kanarienvogel (eigenes Detail)
    px, pz = -3.85, 2.55
    teppich(px, pz, 1.0, "M_DachWerk")
    tisch(px, pz, 1.05, 0.72, 0.40)
    laterne(px - 0.28, 0.40, pz - 0.05, s=1.0)
    becher(px + 0.12, 0.40, pz + 0.15)
    lathe([(0, 0), (0.11, 0.01), (0.13, 0.05), (0.09, 0.11), (0, 0.12)], (px + 0.30, 0.40, pz - 0.10), "M_Hellholz", 13)
    for q in ((-0.72, 0.35), (0.10, 0.80), (0.85, -0.05)):
        hocker(px + q[0], pz + q[1])
    def helme():
        box((1.7, 0.10, 0.05), (0, 1.52, 0.55), "M_Hellholz", 0.015)
        for i, m in enumerate(("M_Gelb", "M_Rot", "M_Gelb", "M_DachWerk")):
            x = -0.63 + 0.42 * i
            rod(0.014, 0.14, (x, 1.52, 0.62), "M_Dunkel", "z", 6, 0)
            lathe([(0.155, 0), (0.15, 0.015), (0.118, 0.025), (0.112, 0.09), (0.07, 0.135), (0, 0.15)], (x, 1.42, 0.70), m, 15, 0.003, rot=(62, 0, 0))
            rod(0.034, 0.05, (x, 1.40, 0.82), "M_Creme", "z", 10, 0.004)
    an_wand("links", b, t, pz + 0.25, helme)
    kx, kz = -1.75, 1.30
    def kaefig():
        for i in range(10):
            a = tau * i / 10
            stange(0.007, 0.30, (kx + 0.15 * math.cos(a), 1.83, kz + 0.15 * math.sin(a)), "M_Gelb", "y", 4, 0)
        for y, r in ((1.68, 0.165), (1.84, 0.155), (1.98, 0.155)):
            lathe([(r, y - 0.008), (r + 0.006, y), (r, y + 0.008), (r - 0.012, y)], (kx, 0, kz), "M_Gelb", 16)
        lathe([(0.165, 1.665), (0, 1.67)], (kx, 0, kz), "M_Holz", 16)
        lathe([(0.155, 1.98), (0.09, 2.09), (0.02, 2.13)], (kx, 0, kz), "M_Gelb", 10)
        rod(0.007, 0.26, (kx, 1.76, kz), "M_Balken", "x", 5, 0)
        return ball(0.055, (kx, 1.825, kz), "M_Gelb", 1.1, 10), ball(0.036, (kx, 1.895, kz + 0.025), "M_Gelb", 1.0, 9), lathe([(0.012, 0), (0, 0.03)], (kx, 1.892, kz + 0.055), "M_Glut", 5, rot=(90, 0, 0)), ball(0.007, (kx + 0.02, 1.905, kz + 0.055), "M_Dunkel", n=5)
    vor = set(bpy.data.objects)
    kaefig()
    rod(0.010, 0.75, (kx, 2.48, kz), "M_Dunkel", "y", 5, 0)
    schwing("Kanarienvogel", (kx, 2.85, kz), [o for o in bpy.data.objects if o not in vor], "z", 5, 72)
    # Fossil im Fels
    def ammonit():
        for i in range(26):
            a = i * 0.50
            q = 0.012 * i
            ball(0.022 + 0.0030 * i, (q * math.cos(a), 1.35 + q * math.sin(a), 0.66), "M_Creme", 0.9, 7)
    an_wand("rechts", b, t, 1.15, ammonit)
    for q in (0.35, 3.35):
        stuetze(q, 6.3, 2.95)
    gross((-5.1, 0, 0.55), 20, lambda: fass(0, 0, 0, oben="M_Wasser"), 1.7)
    kol((-5.1, 0.3, 0.55), (0.55, 0.6, 0.55))
    gross((2.55, 0, 4.35), -8, lambda: kiste(0, 0, 0, 0.30), 1.6)
    gross((2.55, 0.44, 4.35), 0, lambda: korb(0, 0, 0, 0.15, "M_Kohle"), 1.5)
    kol((2.55, 0.35, 4.35), (0.6, 0.7, 0.6))
    haengelampe(1.55, 2.0, -0.75, 0.45, "Gleis", 1.9)
    haengelampe(-2.4, 2.1, -0.75, 0.40, "Band", 1.8)
    haengelampe(2.4, 2.0, 1.6, 0.45, "Rechts", 1.8)
    haengelampe(px + 0.5, 2.05, pz - 0.2, 0.45, "Kaue", 1.7)
    anker("Kristall_1", (3.6, 2.2, hinten + 1.7))
    arbeit("COAL", 0, 0.0, z, (0, 1.12, 2.05))
    platz(1, -5.15, -2.55 + 1.05, 170)
    platz(2, 2.95, -3.95, 160)
    platz(3, 3.35, 0.45, -90)


# ── Schmelze ────────────────────────────────────────────────────────────────

def ofenmaul(x, y, z, r=0.62, h=0.42, name="Maul"):
    """Bogen mit glimmendem Feuer dahinter, Blick nach +z"""
    for i in range(9):
        a = math.pi * (i + 0.5) / 9
        box((0.27, 0.30, 0.34), (x + (r + 0.12) * math.cos(a), y + h + (r + 0.12) * math.sin(a), z), "M_Stein" if i != 4 else "M_Platte", 0.03, rot=(0, 0, math.degrees(a) - 90))
    for s in (-1, 1):
        for k in range(2):
            box((0.30, h / 2 - 0.02, 0.34), (x + s * (r + 0.12), y + h * (k + 0.5) / 2, z), "M_Stein", 0.03)
    gb.bogen(x, y, z - 0.08, r, h, 0.08, "M_Dunkel")
    puls(name, (x, y + 0.1, z - 0.02), [gb.bogen(x, y + 0.02, z - 0.01, r * 0.80, h * 0.85, 0.05, "M_Glut")], 0.05, 60)
    for i in range(5):
        fels(x - r * 0.6 + r * 0.3 * i, y - 0.05, z + 0.06, 0.13 + 0.03 * (i % 2), "M_Kohle", 0.8, 9)
    for i in range(3):
        fels(x - r * 0.4 + r * 0.4 * i, y - 0.02, z + 0.12, 0.10, "M_Glut", 0.8, 9)


def smelter():
    b, t = 11.8, 9.4
    huelle(b, t, 3.6, 5.8, wand="M_Stein", sockel=None, dach="M_Holz", binder=3)
    steinboden(b, t, "M_Platte", 0.95)
    hinten = -t / 2
    # Blickfang: bauchiger Schmelzofen mit Eisenreifen und Schornstein
    oz = hinten + 1.25
    lathe([(1.62, 0), (1.66, 0.5), (1.45, 1.5), (0.98, 2.55), (0.72, 3.1), (0.62, 5.6)], (0, 0, oz), "M_Ziegel", 24, 0.02, wobble=0.008)
    for y, r in ((0.62, 1.665), (1.62, 1.435), (2.52, 1.02)):
        lathe([(r, y), (r + 0.025, y + 0.02), (r + 0.01, y + 0.13), (r - 0.03, y + 0.14)], (0, 0, oz), "M_Dunkel", 24)
    niete([(1.67 * math.sin(a * 0.35), 0.69, oz + 1.67 * math.cos(a * 0.35)) for a in range(-4, 5) if abs(a) > 2], 0.035, "M_Metall")
    ofenmaul(0, 0.10, oz + 1.58, 0.56, 0.36)
    kol((0, 1.2, oz), (3.3, 2.4, 3.2))
    anker("Feuer_Ofen", (0, 0.7, oz + 2.3))
    # Abstichrinne vom Ofen zum Giesstisch, das Eisen glueht darin
    z = -0.85
    box((0.36, 0.10, 0.62), (0, 0.42, oz + 2.02), "M_FelsDunkel", 0.02)
    # Links: zwei grosse Baelge treten abwechselnd
    gs.blasebalg(-2.55, hinten + 1.15)
    gs.blasebalg(-3.45, hinten + 1.15)
    for x in (-2.55, -3.45):
        rod(0.06, 0.55, (x, 0.45, hinten + 0.50), "M_Dunkel", "z", 9, 0)
    rod(0.075, 2.1, (-2.45, 0.45, hinten + 0.28), "M_Dunkel", "x", 10, 0.01)
    # Links: Erz und Holz
    for i in range(9):
        fels(-b / 2 + 0.55 + 0.42 * (i % 3), -0.05 + 0.22 * (i // 6), -1.05 + 0.40 * (i // 3 % 2) + 0.18 * (i % 2), 0.27, ("M_Erz", "M_Fels", "M_Erz")[i % 3], 0.85, 11)
    kol((-b / 2 + 0.95, 0.3, -0.85), (1.6, 0.6, 1.2))
    for k in range(5):
        for i in range(6 - k % 2):
            rod(0.115, 0.62, (-b / 2 + 0.42, 0.13 + 0.215 * k, 0.55 + 0.24 * i + 0.12 * (k % 2)), "M_Balken", "x", 8, 0)
            rod(0.095, 0.64, (-b / 2 + 0.42, 0.13 + 0.215 * k, 0.55 + 0.24 * i + 0.12 * (k % 2)), "M_Hellholz", "x", 8, 0)
    for q in (0.36, 2.02):
        box((0.10, 1.25, 0.10), (-b / 2 + 0.70, 0.62, q), "M_Balken", 0.02)
    kol((-b / 2 + 0.42, 0.6, 1.2), (0.75, 1.2, 1.7))
    # Mitte: Giesstisch mit Laufkatze fuer den Tiegel
    box((2.9, 0.10, 0.95), (0, 0.45, z), "M_FelsDunkel", 0.02, teilen=2)
    for s in (-1, 1):
        box((0.34, 0.42, 0.80), (s * 1.18, 0.21, z), "M_Ziegel", 0.03)
    box((2.0, 0.06, 0.70), (0, 0.10, z), "M_Holz", 0.01)
    for i in range(3):
        barren(-0.62 + 0.55 * i, 0.13, z, "M_Eisen", 8 * i)
    kol((0, 0.25, z), (2.95, 0.55, 1.0))
    for s in (-1, 1):
        box((0.16, 2.30, 0.16), (s * 1.72, 1.15, z - 0.25), "M_Balken", 0.03)
        kol((s * 1.72, 1.15, z - 0.25), (0.2, 2.3, 0.2))
    box((3.7, 0.18, 0.18), (0, 2.32, z - 0.25), "M_Balken", 0.03)
    box((3.4, 0.05, 0.10), (0, 2.21, z - 0.25), "M_Metall", 0.008)
    weg("IRON_BARS", lambda: (gross((-0.62, 1.42, z), 0, lambda: (tiegel(), gross((-0.30, -0.10, 0), 0, buegel, 1.0)), 1.0), [gross((-0.55 + 0.95 * i, 0.50, z + 0.02), 0, lambda: gussform(), 1.0) for i in range(2)]))
    # Rechts: Barrenlager
    barrenstapel(b / 2 - 0.85, hinten + 0.85, 5)
    barrenstapel(b / 2 - 0.85, hinten + 2.05, 4, grad=90)
    barrenstapel(b / 2 - 2.0, hinten + 0.85, 3)
    def zangen():
        box((2.0, 0.09, 0.05), (0, 1.62, 0.05), "M_Hellholz", 0.012)
        for i in range(5):
            x = -0.8 + 0.4 * i
            if i % 2:                                                   # Zange
                for s in (-1, 1):
                    stange(0.013, 0.80, (x + s * 0.03, 1.20, 0.10), "M_Dunkel", "y", 6, 0, rot=(0, 0, s * 5))
                    stange(0.013, 0.17, (x + s * 0.045, 0.75, 0.10), "M_Dunkel", "y", 6, 0, rot=(0, 0, -s * 24))
            else:                                                       # Giesskelle
                stange(0.014, 0.85, (x, 1.18, 0.10), "M_Metall", "y", 6, 0)
                lathe([(0.03, -0.05), (0.09, 0.0), (0.095, 0.05), (0.08, 0.05), (0, 0)], (x, 0.70, 0.12), "M_Dunkel", 12)
    an_wand("rechts", b, t, 0.55, zangen)
    gross((b / 2 - 0.65, 0, 0.55), 0, lambda: fass(0, 0, 0, oben="M_Wasser"), 1.9)
    kol((b / 2 - 0.65, 0.3, 0.55), (0.6, 0.7, 0.6))
    # Vorn rechts: Brotzeit auf warmen Steinen, vorn links Formenregal
    px, pz = b / 2 - 1.75, t / 2 - 1.55
    teppich(px, pz, 1.05, "M_DachRoh")
    tisch(px, pz, 1.05, 0.72, 0.40)
    lathe([(0.11, 0), (0.11, 0.08), (0, 0.08)], (px - 0.25, 0.40, pz), "M_Gelb", 14)
    lathe([(0.06, 0), (0.09, 0.09), (0.05, 0.18), (0.07, 0.22), (0, 0.19)], (px + 0.30, 0.40, pz - 0.10), "M_DachWerk", 11)
    becher(px + 0.02, 0.40, pz + 0.18)
    for q in ((-0.80, 0.10), (0.15, 0.80), (0.82, -0.10)):
        hocker(px + q[0], pz + q[1])
    def formen(f, x_, y, z_):
        i = int(x_ * 3 + f * 2) % 3
        if i == 0:
            box((0.30, 0.14, 0.20), (x_ + 0.15, y + 0.07, z_), "M_Sack", 0.012)
            box((0.20, 0.02, 0.11), (x_ + 0.15, y + 0.142, z_), "M_Dunkel", 0)
        elif i == 1:
            barren(x_ + 0.18, y, z_, ("M_Eisen", "M_Erz")[f % 2], 0, 0.75)
        else:
            lathe([(0.06, 0), (0.10, 0.14), (0.11, 0.15), (0.09, 0.15), (0, 0.05)], (x_ + 0.13, y, z_), "M_Dunkel", 13)
        return 0.36
    an_wand("links", b, t, 3.25, lambda: regal(1.9, 1.75, 3, formen, 0.36))
    kol((-b / 2 + 0.2, 0.9, 3.25), (0.42, 1.8, 1.95))
    # Eigenes Detail: Katze schlaeft auf einem warmen Ziegelstapel am Ofen
    cx, cz = 2.35, hinten + 2.75
    for i in range(6):
        box((0.42, 0.13, 0.20), (cx - 0.21 + 0.43 * (i % 2) , 0.065 + 0.135 * (i // 2), cz + 0.02 * (i // 2)), "M_Ziegel", 0.012)
        box((0.42, 0.13, 0.20), (cx - 0.21 + 0.43 * (i % 2) , 0.065 + 0.135 * (i // 2), cz + 0.21), "M_Ziegel", 0.012)
    y = 0.41
    puls("Katze", (cx, y, cz + 0.1), [ball(0.20, (cx, y + 0.11, cz + 0.1), "M_DachRoh", 0.62, 14), ball(0.105, (cx - 0.21, y + 0.10, cz + 0.18), "M_DachRoh", 0.9, 12), ball(0.045, (cx - 0.25, y + 0.07, cz + 0.27), "M_Creme", 0.8, 9)] +
         [lathe([(0.030, 0), (0, 0.065)], (cx - 0.21 + s * 0.055, y + 0.175, cz + 0.17), "M_DachRoh", 4) for s in (-1, 1)] +
         [ball(0.05, (cx + 0.19 * math.cos(a) + 0.02, y + 0.05, cz + 0.12 + 0.20 * math.sin(a)), "M_DachRoh" if i < 5 else "M_Creme", 0.9, 8) for i, a in enumerate((0.0, 0.3, 0.6, 0.9, 1.2, 1.5))], 0.05, 80)
    kol((cx, 0.3, cz + 0.1), (0.95, 0.6, 0.5))
    fensterreihe(b, t, links=(1.9,), rechts=(-1.0, 2.7), vorn=(-2.9, 2.9), y=2.3)
    haengelampe(-1.5, 2.15, 1.3, 0.8, "Mitte", 1.9)
    haengelampe(3.4, 2.15, -1.3, 0.8, "Lager", 1.8)
    haengelampe(-3.9, 2.15, -0.6, 0.8, "Links", 1.7)
    haengelampe(px, 2.1, pz, 0.85, "Tisch", 1.7)
    arbeit("IRON_BARS", 0, 0.50, z, (0, 0.72, 1.75))
    platz(1, -3.0, hinten + 2.35, 180)
    platz(2, 1.75, 0.35, 160)
    platz(3, b / 2 - 1.75, hinten + 2.3, 130)


def gussform():
    box((0.62, 0.40, 0.30), (0, 0.20, 0), "M_Sack", 0.02)
    for s in (-1, 1):
        box((0.05, 0.42, 0.34), (s * 0.31, 0.21, 0), "M_Holz", 0.01)
    box((0.34, 0.02, 0.14), (0, 0.402, 0), "M_Glut", 0)


# ── Hochofen ────────────────────────────────────────────────────────────────

def blast_furnace():
    b, t = 13.2, 10.6
    huelle(b, t, 4.8, 7.4, wand="M_Ziegel", sockel=None, dach="M_DachWerk", binder=3)
    steinboden(b, t, "M_FelsDunkel", 1.0)
    hinten = -t / 2
    oz = hinten + 1.45
    # Blickfang: der Hochofen reicht bis unters Dach
    lathe([(1.95, 0), (1.95, 1.75), (1.60, 2.0), (1.72, 3.2), (1.28, 5.2), (1.28, 6.6)], (0, 0, oz), "M_Ziegel", 26, 0.02)
    lathe([(2.02, 0), (2.02, 0.22), (1.90, 0.24)], (0, 0, oz), "M_Stein", 26, 0.02)
    for y, r in ((1.72, 1.94), (3.12, 1.71), (4.3, 1.48)):
        lathe([(r, y), (r + 0.05, y + 0.02), (r + 0.04, y + 0.17), (r - 0.04, y + 0.19)], (0, 0, oz), "M_Dunkel", 26)
        niete([((r + 0.045) * math.sin(a * 0.30), y + 0.10, oz + (r + 0.045) * math.cos(a * 0.30)) for a in range(-4, 5)], 0.035, "M_Metall")
    kol((0, 1.6, oz), (4.0, 3.2, 3.7))
    # Ringleitung mit heissem Wind
    n = 14
    for i in range(n):
        a = -1.75 + 3.5 * (i + 0.5) / n
        gross((2.12 * math.sin(a), 2.55, oz + 2.12 * math.cos(a)), math.degrees(a), lambda: rod(0.13, 3.5 * 2.12 / n + 0.05, (0, 0, 0), "M_DachWerk", "x", 10, 0), 1.0)
        if i % 3 == 1:
            gross((2.12 * math.sin(a), 2.55, oz + 2.12 * math.cos(a)), math.degrees(a), lambda: rod(0.155, 0.10, (0, 0, 0), "M_Metall", "x", 12, 0.008), 1.0)
    # Arbeitsplatz: drei Feuerkammern in einem Vorbau, davor Duesen
    z = oz + 2.34
    kammern(0, 0, z)
    for i in range(3):
        rod(0.055, 0.9, (-0.62 + 0.62 * i, 1.98, z + 0.02), "M_DachWerk", "y", 9, 0)
    kol((0, 0.7, z - 0.02), (2.35, 1.4, 0.75))
    anker("Feuer_Kammer", (0, 0.9, z + 0.9))
    # Abstich: gluehender Bach laeuft nach rechts in Kokillen
    pts = [(1.35, 1.25), (2.25, 1.05), (3.15, 0.55), (3.75, -0.35)]
    pts = [(x, z + q - 1.15) for x, q in pts]
    for (xa, za), (xb, zb) in zip(pts, pts[1:]):
        l, w = math.hypot(xb - xa, zb - za), math.degrees(math.atan2(-(zb - za), xb - xa))
        box((l + 0.18, 0.09, 0.44), ((xa + xb) / 2, 0.035, (za + zb) / 2), "M_FelsDunkel", 0.02, rot=(0, w, 0))
        box((l + 0.10, 0.095, 0.22), ((xa + xb) / 2, 0.040, (za + zb) / 2), "M_Glut", 0, rot=(0, w, 0))
    anker("Feuer_Bach", (3.0, 0.5, z - 0.4))
    kx, kz = pts[-1][0] + 0.55, pts[-1][1] - 0.75
    for i in range(3):
        box((1.25, 0.20, 0.34), (kx, 0.10, kz + 0.42 * i - 0.2), "M_Dunkel", 0.02)
        box((1.05, 0.21, 0.18), (kx, 0.10, kz + 0.42 * i - 0.2), "M_Glut" if i > 0 else "M_Erz", 0)
    kol((kx, 0.12, kz + 0.2), (1.3, 0.24, 1.4))
    # Links: Geblaesemaschine mit grossem Schwungrad
    gx, gz = -b / 2 + 1.75, hinten + 1.75
    box((2.5, 0.30, 1.5), (gx, 0.15, gz), "M_Stein", 0.03, teilen=1)
    rod(0.52, 1.35, (gx - 0.75, 0.98, gz), "M_DachWerk", "y", 20, 0.03)
    for y in (0.42, 1.55):
        rod(0.57, 0.08, (gx - 0.75, y, gz), "M_Metall", "y", 20, 0.01)
    box((0.14, 1.35, 0.14), (gx + 0.95, 0.97, gz - 0.30), "M_Dunkel", 0.02)
    box((0.14, 1.35, 0.14), (gx + 0.95, 0.97, gz + 0.30), "M_Dunkel", 0.02)
    runde("Schwungrad", (gx + 0.95, 1.62, gz), schwungrad(gx + 0.95, 1.62, gz, 1.18), "z", 96, -1)
    rod(0.07, 0.95, (gx + 0.95, 1.62, gz), "M_Metall", "z", 10, 0.01)
    schieb("Kolben", (gx - 0.75, 1.9, gz), [rod(0.07, 1.0, (gx - 0.75, 1.80, gz), "M_Metall", "y", 10, 0.008), rod(0.16, 0.12, (gx - 0.75, 2.32, gz), "M_Dunkel", "y", 12, 0.01)], [(96 * i / 12, (0, 0.26 * math.sin(tau * i / 12), 0)) for i in range(13)])
    rod(0.11, 2.3, (gx + 0.3, 2.95, hinten + 0.42), "M_DachWerk", "x", 10, 0.01)
    kol((gx, 0.8, gz), (2.7, 1.6, 1.6))
    # Links vorn: Kohle und Barren als Vorrat
    kohle(-b / 2 + 0.95, 0, 0.35, 0.75, 12)
    kohle(-b / 2 + 0.75, 0, 1.35, 0.50, 8)
    kol((-b / 2 + 0.9, 0.3, 0.7), (1.5, 0.6, 1.9))
    barrenstapel(-b / 2 + 0.85, 2.55, 4)
    # Rechts: Stahltraeger und Schrägaufzug mit Huette
    def traeger(y, z_, m="M_Eisen"):
        box((2.9, 0.03, 0.20), (0, y + 0.015, z_), m, 0)
        box((2.9, 0.17, 0.035), (0, y + 0.10, z_), m, 0)
        box((2.9, 0.03, 0.20), (0, y + 0.185, z_), m, 0)
    def lager():
        for q in (-1.0, 1.0):
            box((0.12, 0.10, 1.1), (q, 0.05, 0.55), "M_Balken", 0.02)
            box((0.10, 0.95, 0.10), (q, 0.47, 1.12), "M_Balken", 0.02)
        for k in range(3):
            for i in range(4 - k):
                traeger(0.10 + 0.205 * k, 0.18 + 0.245 * i + 0.12 * k)
    an_wand("rechts", b, t, 1.25, lager)
    kol((b / 2 - 0.6, 0.5, 1.25), (1.2, 1.0, 3.0))
    ax0, ay0, ax1, ay1 = b / 2 - 0.75, 0.25, 1.35, 5.0
    w, l = math.degrees(math.atan2(ay1 - ay0, ax1 - ax0)), math.hypot(ax1 - ax0, ay1 - ay0)
    az = hinten + 0.62
    for q in (-1, 1):
        box((l, 0.10, 0.08), ((ax0 + ax1) / 2, (ay0 + ay1) / 2, az + q * 0.28), "M_Balken", 0.015, rot=(0, 0, w))
    for i in range(12):
        k = (i + 0.5) / 12
        box((0.09, 0.05, 0.62), (ax0 + (ax1 - ax0) * k, ay0 + (ay1 - ay0) * k - 0.05, az), "M_Holz", 0.01)
    for k in (0.3, 0.62):
        x, y = ax0 + (ax1 - ax0) * k, ay0 + (ay1 - ay0) * k
        for q in (-1, 1):
            box((0.12, y, 0.12), (x, y / 2, az + q * 0.28), "M_Balken", 0.02)
    kx0, ky0 = ax0 + (ax1 - ax0) * 0.06, ay0 + (ay1 - ay0) * 0.06 + 0.12
    wagen = [box((0.62, 0.36, 0.46), (kx0, ky0 + 0.26, az), "M_Rot", 0.03), box((0.66, 0.05, 0.50), (kx0, ky0 + 0.44, az), "M_Metall", 0.01)]
    wagen += [rod(0.09, 0.05, (kx0 + a * 0.2, ky0 + 0.06, az + q * 0.28), "M_Dunkel", "z", 11, 0.006) for a in (-1, 1) for q in (-1, 1)]
    wagen += [fels(kx0 + a, ky0 + 0.42, az + c, 0.16, "M_Kohle", 0.8, 9) for a, c in ((-0.14, 0.05), (0.12, -0.06), (0.0, 0.1))]
    ziel = ((ax1 - ax0) * 0.80, (ay1 - ay0) * 0.80, 0)
    schieb("Aufzug", (kx0, ky0, az), wagen, [(0, (0, 0, 0)), (40, (0, 0, 0)), (170, ziel), (210, ziel), (320, (0, 0, 0))])
    kol((b / 2 - 1.6, 0.6, az), (3.0, 1.2, 0.8))
    # Vorn rechts: Meisterecke mit Schreibpult, vorn links Werkbank
    px, pz = b / 2 - 1.9, t / 2 - 1.6
    teppich(px, pz, 1.1, "M_DachReise")
    tisch(px, pz, 1.15, 0.76, 0.42)
    # Eigenes Detail: Spiegelei brät auf einer heißen Stahlplatte
    box((0.46, 0.05, 0.34), (px - 0.22, 0.445, pz), "M_Dunkel", 0.012)
    lathe([(0.115, 0), (0.10, 0.014), (0, 0.016)], (px - 0.22, 0.47, pz), "M_Creme", 15, wobble=0.10)
    puls("Dotter", (px - 0.22, 0.48, pz), [ball(0.045, (px - 0.22, 0.49, pz), "M_Gelb", 0.7, 12)], 0.10, 40)
    becher(px + 0.30, 0.42, pz + 0.12, "M_DachWohnen")
    lathe([(0.06, 0), (0.09, 0.09), (0.05, 0.18), (0.07, 0.22), (0, 0.19)], (px + 0.42, 0.42, pz - 0.16), "M_DachRoh", 11)
    for q in ((-0.85, 0.05), (0.10, 0.82), (0.85, 0.2)):
        hocker(px + q[0], pz + q[1])
    an_wand("links", b, t, 4.05, lambda: werkzeugwand(1.5, 1.7))
    werkbank(-b / 2 + 0.45, 4.05, 1.6, 90)
    fensterreihe(b, t, links=(-0.2, 1.9), rechts=(-0.6, 3.3), vorn=(-3.2, 3.2), y=3.0)
    besen(-b / 2 + 0.35, 3.1, 8)
    haengelampe(-2.3, 2.7, 0.9, 1.4, "Mitte", 2.1)
    haengelampe(2.3, 2.7, 1.2, 1.4, "Mitte2", 2.1)
    haengelampe(-4.4, 2.8, -1.6, 1.3, "Links", 1.9)
    haengelampe(px, 2.4, pz, 1.7, "Tisch", 1.8)
    arbeit("STEEL", 0, 0.0, z + 0.32, (0, 1.18, 1.95))
    platz(1, gx + 0.4, gz + 1.35, 180)
    platz(2, 2.05, z + 1.05, 140)
    platz(3, b / 2 - 1.75, 1.4, 90)
    platz(4, -b / 2 + 2.1, 0.6, -90)


KAMMER_B, KAMMER_H = 0.62, 0.98                                         # Abstand und Hoehe der Kammern (game/work/BlastGame.gd)


def kammern(x, y, z):
    """Vorbau mit drei hohen Feuerkammern, vorn offen. Vorderkante bei z + 0.32."""
    b = 3 * KAMMER_B
    box((b + 0.36, 0.30, 0.66), (x, y + 0.15, z), "M_Stein", 0.03, teilen=1)
    box((b + 0.30, 1.40, 0.10), (x, y + 0.98, z - 0.28), "M_Dunkel", 0, teilen=1)
    for i in range(4):
        box((0.13, KAMMER_H + 0.12, 0.56), (x - b / 2 + KAMMER_B * i, y + 0.36 + KAMMER_H / 2, z), "M_Ziegel", 0.02)
    box((b + 0.36, 0.26, 0.66), (x, y + 0.42 + KAMMER_H + 0.12, z), "M_Ziegel", 0.03, teilen=1)
    box((b + 0.44, 0.08, 0.72), (x, y + 0.42 + KAMMER_H + 0.27, z), "M_Dunkel", 0.02)
    for i in range(3):
        q = x + (i - 1) * KAMMER_B
        for k in range(4):
            fels(q - 0.15 + 0.10 * k, y + 0.27, z + 0.05 + 0.10 * (k % 2), 0.10, "M_Kohle", 0.8, 9)


# ── Maschinenfabrik ─────────────────────────────────────────────────────────

def machine_factory():
    b, t = 13.4, 10.4
    huelle(b, t, 4.3, 6.6, wand="M_Ziegel", sockel="M_DachWerk", dach="M_Hellholz", sockelhoehe=1.1, binder=3)
    gi.boden(b, t, "M_Diele")
    hinten = -t / 2
    # Blickfang: Dampfmaschine mit mannshohem Schwungrad, Welle und Riemen unter der Decke
    box((5.6, 0.30, 1.35), (0, 0.15, hinten + 0.95), "M_Stein", 0.03, teilen=2)
    rx, ry, rz = 1.55, 2.02, hinten + 0.85
    runde("Schwungrad", (rx, ry, rz), schwungrad(rx, ry, rz, 1.62, "M_Rot", "M_Gelb", 4, 0.18), "z", 96, -1)
    for q in (-1, 1):
        box((0.20, 1.75, 0.16), (rx, 1.15, rz + q * 0.34), "M_DachWerk", 0.02, top=0.7)
    rod(0.09, 1.05, (rx, ry, rz), "M_Metall", "z", 11, 0.01)
    rod(0.44, 1.75, (-1.70, 0.98, hinten + 0.98), "M_DachWerk", "x", 20, 0.03)        # liegender Zylinder
    for x in (-2.50, -1.70, -0.90):
        rod(0.475, 0.08, (x, 0.98, hinten + 0.98), "M_Gelb", "x", 20, 0.01)
    for x in (-2.3, -1.1):
        box((0.22, 0.42, 0.80), (x, 0.48, hinten + 0.98), "M_Dunkel", 0.02)
    teile = [rod(0.055, 1.35, (-0.30, 0.98, hinten + 1.28), "M_Metall", "x", 10, 0.006), box((0.20, 0.22, 0.18), (0.36, 0.98, hinten + 1.28), "M_Gelb", 0.015)]
    schieb("Kolben", (-0.3, 0.98, hinten + 1.28), teile, [(96 * i / 12, (0.34 * math.cos(tau * i / 12), 0, 0)) for i in range(13)])
    # Fliehkraftregler dreht sich obenauf
    fx, fz = -1.70, hinten + 0.98
    rod(0.03, 0.75, (fx, 1.78, fz), "M_Dunkel", "y", 8, 0)
    runde("Regler", (fx, 1.95, fz), [x for s in (-1, 1) for x in (stange(0.014, 0.40, (fx + s * 0.13, 1.98, fz), "M_Metall", "y", 6, 0, rot=(0, 0, s * 40)), ball(0.080, (fx + s * 0.26, 1.82, fz), "M_Gelb", n=11))], "y", 32)
    # Dampfkessel links daneben
    lathe([(0.72, 0), (0.72, 1.9), (0.50, 2.25), (0.16, 2.35), (0.16, 5.8)], (-4.15, 0, hinten + 1.0), "M_Metall", 22, 0.02)
    for y in (0.30, 1.0, 1.75):
        lathe([(0.725, y), (0.745, y + 0.02), (0.745, y + 0.08), (0.72, y + 0.10)], (-4.15, 0, hinten + 1.0), "M_Dunkel", 22)
        niete([(-4.15 + 0.745 * math.sin(a * 0.42), y + 0.05, hinten + 1.0 + 0.745 * math.cos(a * 0.42)) for a in range(-3, 4)], 0.022, "M_Gelb")
    gb.bogen(-4.15, 0.36, hinten + 1.70, 0.24, 0.20, 0.08, "M_Dunkel")
    puls("Kesselglut", (-4.15, 0.4, hinten + 1.74), [gb.bogen(-4.15, 0.39, hinten + 1.74, 0.17, 0.17, 0.05, "M_Glut")], 0.06, 50)
    stange(0.075, 1.3, (-3.05, 1.72, hinten + 0.98), "M_Gelb", "y", 10, 0, rot=(0, 0, 62))
    anker("Feuer_Kessel", (-4.15, 0.55, hinten + 2.4))
    kol((-0.2, 1.2, hinten + 0.9), (6.2, 2.4, 1.5))
    kol((-4.15, 1.1, hinten + 1.0), (1.5, 2.2, 1.5))
    # Transmission: Welle quer durch die Halle mit Riemenscheiben
    wy, wz = 3.55, -1.65
    welle = [rod(0.05, b - 1.0, (0, wy, wz), "M_Metall", "x", 9, 0)]
    for x, r, m in ((-4.6, 0.30, "M_Rot"), (-1.9, 0.24, "M_Gelb"), (2.7, 0.30, "M_Rot"), (4.9, 0.24, "M_Gelb")):
        welle += [rod(r, 0.14, (x, wy, wz), m, "x", 18, 0.01), box((0.15, r * 1.7, 0.06), (x, wy, wz), "M_Dunkel", 0)]
    runde("Welle", (0, wy, wz), welle, "x", 64)
    for x in (-3.2, 3.6):
        box((0.12, 0.75, 0.12), (x, wy + 0.42, wz), "M_Balken", 0.02)
        rod(0.10, 0.14, (x, wy, wz), "M_Dunkel", "x", 11, 0.01)
    # Drehbank rechts und Bohrmaschine links, beide am Riemen
    mx, mz = 4.75, -1.65
    box((0.95, 0.10, 1.9), (mx, 0.56, mz), "M_DachWerk", 0.02)
    for q in (-0.7, 0.7):
        box((0.70, 0.50, 0.24), (mx, 0.26, mz + q), "M_DachWerk", 0.03)
    box((0.55, 0.42, 0.36), (mx, 0.82, mz - 0.62), "M_DachWerk", 0.03)
    runde("Drehteil", (mx, 0.92, mz + 0.1), [rod(0.13, 0.12, (mx, 0.92, mz - 0.36), "M_Dunkel", "z", 14, 0.01), rod(0.075, 0.85, (mx, 0.92, mz + 0.10), "M_Metall", "z", 12, 0.006), box((0.07, 0.16, 0.84), (mx, 0.92, mz + 0.10), "M_Metall", 0.004)], "z", 20)
    box((0.24, 0.30, 0.20), (mx, 0.78, mz + 0.72), "M_Gelb", 0.02)
    kol((mx, 0.45, mz), (1.0, 0.9, 2.0))
    dx, dz = -4.75, -1.55
    box((0.85, 0.12, 0.75), (dx, 0.06, dz), "M_DachWerk", 0.02)
    rod(0.10, 1.85, (dx - 0.22, 0.98, dz), "M_Metall", "y", 12, 0.01)
    box((0.55, 0.08, 0.55), (dx + 0.08, 0.62, dz), "M_DachWerk", 0.015)
    box((0.70, 0.30, 0.34), (dx + 0.02, 1.72, dz), "M_DachWerk", 0.03)
    runde("Bohrer", (dx + 0.22, 1.2, dz), [rod(0.045, 0.55, (dx + 0.22, 1.34, dz), "M_Metall", "y", 10, 0), lathe([(0, -0.02), (0.028, 0.06), (0.028, 0.24)], (dx + 0.22, 0.85, dz), "M_Dunkel", 6), box((0.11, 0.07, 0.05), (dx + 0.22, 1.12, dz), "M_Gelb", 0)], "y", 16)
    rad(dx + 0.10, 0.69, dz + 0.02, 0.17, 12, "M_Metall", 0.05, "y")
    kol((dx, 0.6, dz), (0.95, 1.2, 0.85))
    for x, y0, zz in ((-4.6, 1.85, dz), (4.9, 1.0, mz - 0.62)):         # Riemen
        for q in (-0.10, 0.10):
            box((0.09, wy - y0, 0.016), (x, (wy + y0) / 2, (wz + zz) / 2 + q), "M_DachRoh", 0, rot=(math.degrees(math.atan2(wz - zz, wy - y0)), 0, 0))
    # Arbeitsplatz: Montagetafel auf einer Werkbank
    z = -1.55
    montagetafel(0, 0, z)
    kol((0, 0.7, z), (2.5, 1.4, 0.75))
    weg("MACHINES", lambda: ([gross((x, y, z + 0.055), 0, lambda: rad(0, 0, 0, RADIEN[i], round(RADIEN[i] * 80), ("M_Gelb", "M_Metall", "M_Erz", "M_DachWerk")[i], 0.055), 1.0) for x, y, i in ((-0.72, 1.12, 2), (-0.42, 1.12, 0), (-0.15, 1.27, 2), (0.24, 1.18, 2))], None))
    # Links vorn: Regal mit Raedern und Teilen, rechts vorn Zeichentisch
    def teileregal(f, x_, y, z_):
        i = int(x_ * 4 + f) % 4
        if i < 2:
            stempel("regalrad%d" % i, lambda: rad(0, 0, 0, 0.14 + 0.03 * i, 12 + 2 * i, ("M_Metall", "M_Gelb")[i], 0.05), (x_ + 0.17, y + 0.19, z_))
            return 0.40
        if i == 2:
            for k in range(3):
                stempel("feder", lambda: [lathe([(0.045, 0.045 * q), (0.055, 0.045 * q + 0.012), (0.045, 0.045 * q + 0.024), (0.035, 0.045 * q + 0.012)], (0, 0, 0), "M_Metall", 10) for q in range(5)], (x_ + 0.06 + 0.13 * k, y, z_))
            return 0.44
        gross((x_ + 0.16, y, z_), 0, lambda: korb(0, 0, 0, 0.12, "M_Metall"), 1.0)
        return 0.36
    an_wand("links", b, t, 1.35, lambda: regal(2.9, 2.15, 4, teileregal, 0.42))
    kol((-b / 2 + 0.24, 1.05, 1.35), (0.5, 2.1, 3.0))
    # Eigenes Detail: halb fertige Lokomotive auf Boecken
    lx, lz = 3.95, 1.35
    def lok():
        rod(0.36, 1.45, (0, 0.86, 0), "M_DachReise", "x", 18, 0.02)
        for x in (-0.60, 0.0, 0.60):
            rod(0.375, 0.05, (x, 0.86, 0), "M_Gelb", "x", 18, 0.006)
        lathe([(0.10, 1.15), (0.09, 1.42), (0.16, 1.58), (0.16, 1.62), (0.10, 1.62)], (-0.48, 0, 0), "M_Dunkel", 14, 0.006)
        lathe([(0.12, 1.18), (0.11, 1.28), (0, 1.36)], (0.10, 0, 0), "M_Gelb", 14)
        box((1.95, 0.12, 0.52), (0.15, 0.46, 0), "M_Dunkel", 0.02)
        box((0.10, 0.62, 0.66), (0.80, 0.86, 0), "M_DachReise", 0.02)
        for q in (-1, 1):
            schwungrad(-0.30, 0.34, q * 0.36, 0.28, d=0.07)
            for x in (-0.75, 0.95):
                box((0.12, 0.42, 0.14), (x, 0.20, q * 0.22), "M_Hellholz", 0.015)
        rad(0.55, 0.05, 0.55, 0.28, 24, "M_Rot", 0.07, "y", "M_Dunkel", 3, 0.004)
        rod(0.075, 0.07, (-0.78, 0.92, 0), "M_Fenster", "x", 13, 0.006)
    gross((lx, 0, lz), 62, lok, 1.0)
    kol((lx, 0.6, lz), (2.2, 1.2, 0.9), 62)
    px, pz = -b / 2 + 1.95, t / 2 - 1.25
    teppich(px, pz, 0.95, "M_DachWerk")
    def zeichentisch():
        for s in (-1, 1):
            box((0.08, 0.62, 0.08), (s * 0.48, 0.31, 0), "M_Balken", 0.015)
        box((1.25, 0.05, 0.80), (0, 0.66, 0), "M_Hellholz", 0.015, rot=(24, 0, 0))
        box((1.02, 0.01, 0.60), (0, 0.692, 0.008), "M_Blau", 0, rot=(24, 0, 0))
        for i in range(3):
            box((0.85 - 0.2 * i, 0.012, 0.012), (-0.05 * i, 0.694 - 0.07 * (i - 1), -0.155 * -(i - 1)), "M_Creme", 0, rot=(24, 0, 0))
    gross((px, 0, pz), 160, zeichentisch, 1.0)
    kol((px, 0.3, pz), (1.2, 0.65, 0.8), 160)
    hocker(px + 0.15, pz - 0.80)
    gross((b / 2 - 0.75, 0, t / 2 - 0.75), -10, lambda: kiste(0, 0, 0, 0.34), 1.9)
    gross((b / 2 - 0.75, 0.60, t / 2 - 0.75), 0, lambda: korb(0, 0, 0, 0.15, "M_Metall"), 1.5)
    gross((b / 2 - 1.55, 0, t / 2 - 0.60), 0, lambda: fass(0, 0, 0), 1.7)
    kol((b / 2 - 1.1, 0.4, t / 2 - 0.7), (1.5, 0.8, 0.8))
    fensterreihe(b, t, links=(-0.65, 3.3), rechts=(-3.4, 0.1, 3.0), vorn=(-3.3, 3.3), y=2.65)
    for p in (4.4,):
        an_wand("hinten", b, t, p, lambda: innenfenster(2.7, 0.95, 1.1, False))
    haengelampe(-1.9, 2.4, 0.6, 1.25, "Mitte", 2.0)
    haengelampe(1.9, 2.4, 0.6, 1.25, "Mitte2", 2.0)
    haengelampe(-4.2, 2.4, 0.4, 1.2, "Regal", 1.8)
    haengelampe(4.6, 2.4, 2.4, 1.2, "Lok", 1.8)
    arbeit("MACHINES", 0, 1.02, z + 0.03, (0, 0.12, 1.72))
    platz(1, dx + 1.0, dz + 0.45, -110)
    platz(2, mx - 1.05, mz + 0.2, 90)
    platz(3, lx - 1.35, lz + 0.75, 100)
    platz(4, px + 0.9, pz - 1.6, -150)


def montagetafel(x, y, z):
    """Tafel 2.3 x 1.06, Mitte bei y + 1.02, Vorderseite bei z + 0.03. Davor eine Ablage bei y + 0.42 (game/work/GearGame.gd)."""
    box((2.36, 1.10, 0.06), (x, y + 1.02, z), "M_DachRoh", 0.012, teilen=1)
    for s in (-1, 1):
        box((0.12, 1.62, 0.12), (x + s * 1.22, y + 0.81, z), "M_Balken", 0.02)
        ball(0.075, (x + s * 1.22, y + 1.67, z), "M_Gelb", n=10)
        box((0.10, 0.40, 0.44), (x + s * 1.02, y + 0.20, z + 0.22), "M_Balken", 0.02)
    for q in (0.44, 1.60):
        box((2.48, 0.08, 0.10), (x, y + q, z + 0.01), "M_Balken", 0.015)
    box((2.36, 0.06, 0.50), (x, y + 0.42, z + 0.24), "M_Hellholz", 0.015, teilen=1)
    box((2.36, 0.05, 0.03), (x, y + 0.46, z + 0.48), "M_Holz", 0.008)
    niete([(x + s * 1.10, y + q, z + 0.035) for s in (-1, 1) for q in (0.55, 1.02, 1.49)], 0.022, "M_Gelb")


# ── Sprengstoffwerk ─────────────────────────────────────────────────────────

def dynamitstange(x, y, z, m="M_Rot"):
    return stempel("dyn", lambda: (rod(0.042, 0.30, (0, 0.042, 0), m, "z", 10, 0), rod(0.044, 0.07, (0, 0.042, 0.02), "M_Creme", "z", 10, 0), stange(0.006, 0.08, (0, 0.06, 0.18), "M_Sack", "z", 4, 0, rot=(60, 0, 0))), (x, y, z))


def dynamitkiste(x, y, z, grad=0, offen=False):
    def f():
        box((0.62, 0.32, 0.42), (0, 0.16, 0), "M_WandRot", 0.015)
        for q in (-0.24, 0.24):
            box((0.06, 0.33, 0.44), (q, 0.16, 0), "M_Hellholz", 0.008)
        gross((0, 0.15, 0.212), 0, lambda: warnzeichen(0.28), 1.0)
        if offen:
            box((0.54, 0.02, 0.35), (0, 0.322, 0), "M_Dunkel", 0)
            for i in range(5):
                dynamitstange(-0.20 + 0.10 * i, 0.315, 0)
        else:
            box((0.65, 0.035, 0.45), (0, 0.335, 0), "M_Holz", 0.008)
    stempel("dkiste%d" % offen, f, (x, y, z), grad)


def dynamite_workshop():
    b, t = 11.0, 8.8
    huelle(b, t, 3.2, 5.0, wand="M_Fels", sockel=None, dach="M_DachWerk", binder=3)
    steinboden(b, t, "M_Platte", 0.92)
    hinten = -t / 2
    # Blickfang: rote Mischtrommel in einer dicken Bogennische, darueber das Warnschild
    for i in range(13):
        a = math.pi * (i + 0.5) / 13
        box((0.42, 0.44, 0.75), (1.62 * math.cos(a), 1.15 + 1.62 * math.sin(a) * 0.95, hinten + 0.36), "M_Stein" if i % 2 else "M_Platte", 0.03, rot=(0, 0, math.degrees(a) - 90))
    for s in (-1, 1):
        for k in range(3):
            box((0.46, 0.37, 0.75), (s * 1.62, 0.19 + 0.385 * k, hinten + 0.36), "M_Platte" if k % 2 else "M_Stein", 0.03)
    gb.bogen(0, 0.0, hinten + 0.17, 1.45, 1.15, 0.10, "M_Dunkel")
    ty, tz = 1.12, hinten + 0.92
    trommel = [rod(0.66, 1.35, (0, ty, tz), "M_Rot", "x", 22, 0.03)]
    for x in (-0.60, 0.0, 0.60):
        trommel.append(rod(0.685, 0.07, (x, ty, tz), "M_Gelb", "x", 22, 0.006))
    for i in range(4):
        trommel.append(box((1.30, 0.06, 0.05), (0, ty + 0.665 * math.sin(i * tau / 4 + 0.4), tz + 0.665 * math.cos(i * tau / 4 + 0.4)), "M_Creme", 0.006, rot=(-math.degrees(i * tau / 4 + 0.4), 0, 0)))
    trommel.append(box((0.30, 0.24, 0.06), (0.28, ty, tz + 0.65), "M_Dunkel", 0.01))
    runde("Trommel", (0, ty, tz), trommel, "x", 160)
    runde("Trommelrad", (1.02, ty, tz), rad(1.02, ty, tz, 0.46, 22, "M_Gelb", 0.08, "x", "M_Dunkel", 3, 0.03), "x", 160)
    for s in (-1, 1):
        box((0.14, 1.12, 0.62), (s * 0.82, 0.56, tz), "M_Balken", 0.02, top=0.8)
    rod(0.05, 2.35, (0, ty, tz), "M_Dunkel", "x", 9, 0)
    kol((0, 1.0, hinten + 0.75), (3.9, 2.0, 1.5))
    schwing("Warnschild", (0, 3.35, hinten + 0.85), [stange(0.010, 0.42, (s * 0.20, 3.18, hinten + 0.85), "M_Dunkel", "y", 4, 0) for s in (-1, 1)] + tafel(0, 2.74, hinten + 0.84), "x", 3, 110)
    # Links: Lager mit roten Kisten im Holzregal, gut gesichert
    def kistenregal():
        for i in range(3):
            for q in (0.08, 0.60):
                box((0.11, 1.75, 0.11), (-1.35 + 1.35 * i, 0.87, q), "M_Balken", 0.02)
        for k in range(3):
            box((2.85, 0.07, 0.66), (0, 0.14 + 0.62 * k, 0.33), "M_Hellholz", 0.012, teilen=1)
            for i in range(4):
                if (k, i) != (2, 2):
                    dynamitkiste(-1.02 + 0.68 * i, 0.175 + 0.62 * k, 0.34, random.uniform(-3, 3), (k * 3 + i) % 4 == 1)
    an_wand("links", b, t, -1.55, kistenregal)
    kol((-b / 2 + 0.36, 0.9, -1.55), (0.75, 1.8, 3.0))
    # Links vorn: Loeschecke mit Wasserfaessern, Sandeimern und Schaufel
    def loeschen():
        box((1.75, 0.85, 0.05), (0, 1.45, 0.05), "M_Rot", 0.015)
        for i in range(3):
            x = -0.56 + 0.56 * i
            rod(0.012, 0.12, (x, 1.70, 0.12), "M_Dunkel", "z", 6, 0)
            lathe([(0.10, 1.26), (0.135, 1.52), (0.12, 1.52), (0.09, 1.30), (0, 1.46)], (x, 0, 0.22), "M_Metall", 14, 0.004)
            lathe([(0.115, 1.49), (0, 1.53)], (x, 0, 0.22), "M_Heu", 13)
            gs.ring(0.125, x, 1.54, 0.16, "M_Dunkel", 0.012, 180)
    an_wand("links", b, t, 1.45, loeschen)
    for i in range(3):
        gross((-b / 2 + 0.45, 0, 0.90 + 0.55 * i), 0, lambda: fass(0, 0, 0, oben="M_Wasser", m="M_DachWerk"), 1.65)
    kol((-b / 2 + 0.45, 0.3, 1.45), (0.55, 0.6, 1.7))
    # Mitte: Fuelltisch
    z = -1.30
    fuelltisch(0, z)
    kol((0, 0.25, z), (2.75, 0.55, 0.9))
    weg("DYNAMITE", lambda: (gross((-0.95, 0.50, z), 0, pulverfass, 1.0), [gross((0.55 + 0.24 * i, 0.50, z), 0, lambda: (huelse(), gross((0, 0.30, 0), 0, huelse_deckel, 1.0)), 1.0) for i in range(3)], gross((-0.35, 0.50, z), 0, lambda: flasche(1), 1.0), gross((0.05, 0.50, z), 0, lambda: flasche(0), 1.0)))
    # Rechts: Zuendschnur auf grossen Rollen, Regal mit Huelsen und Pulver
    def rollen():
        for i, m in enumerate(("M_Sack", "M_Creme", "M_Rot")):
            x = -0.75 + 0.75 * i
            for q in (-0.13, 0.13):
                rod(0.30, 0.04, (x, 1.42, 0.30 + q), "M_Hellholz", "z", 20, 0.006)
            for k in range(5):
                lathe([(0.20, -0.02), (0.222, 0), (0.20, 0.02)], (x, 1.42, 0.22 + 0.042 * k), m, 18, rot=(90, 0, 0))
            rod(0.04, 0.50, (x, 1.42, 0.24), "M_Dunkel", "z", 9, 0)
            stange(0.012, 0.55, (x + 0.20, 1.15, 0.30), m, "y", 5, 0)
        box((2.4, 0.12, 0.08), (0, 1.42, 0.05), "M_Balken", 0.015)
    an_wand("rechts", b, t, -2.35, rollen)
    def huelsen(f, x_, y, z_):
        if (f + int(x_ * 2)) % 2:
            for k in range(3):
                stempel("huelse", huelse, (x_ + 0.09 + 0.17 * k, y, z_), 0, 0.95)
            return 0.56
        stempel("pfass", pulverfass, (x_ + 0.18, y, z_), 0, 0.85)
        return 0.42
    an_wand("rechts", b, t, 0.05, lambda: regal(2.1, 1.70, 3, huelsen, 0.44))
    kol((b / 2 - 0.25, 0.85, 0.05), (0.5, 1.7, 2.2))
    gross((b / 2 - 0.70, 0, hinten + 0.75), 0, lambda: fass(0, 0, 0, m="M_Rot", oben="M_Kohle"), 1.9)
    gross((b / 2 - 1.45, 0, hinten + 0.65), 0, lambda: fass(0, 0, 0, m="M_Rot"), 1.75)
    kol((b / 2 - 1.05, 0.35, hinten + 0.7), (1.5, 0.7, 0.7))
    # Vorn rechts: Pausenecke, natuerlich ohne Ofen
    px, pz = b / 2 - 1.75, t / 2 - 1.5
    teppich(px, pz, 1.0, "M_DachLager")
    tisch(px, pz, 0.95, 0.70, 0.40)
    lathe([(0.10, 0), (0.12, 0.05), (0.10, 0.06), (0, 0.04)], (px - 0.15, 0.40, pz), "M_DachWerk", 14)
    for i in range(4):
        ball(0.045, (px - 0.15 + 0.045 * math.cos(i * 1.6), 0.475, pz + 0.045 * math.sin(i * 1.6)), ("M_Rot", "M_Bluete")[i % 2], n=9)
    becher(px + 0.25, 0.40, pz + 0.12)
    for q in ((-0.75, 0.12), (0.12, 0.78), (0.78, -0.12)):
        hocker(px + q[0], pz + q[1])
    # Eigenes Detail: Tafel "Tage ohne Knall" und der Russumriss eines Frettchens an der Wand
    def knall():
        lathe([(0.66, 0), (0, 0.006)], (0, 1.18, 0.012), "M_Dunkel", 15, rot=(90, 0, 0), wobble=0.12)
        for i in range(9):
            a = i * tau / 9 + 0.2
            box((0.46, 0.10, 0.006), (0.74 * math.cos(a), 1.18 + 0.74 * math.sin(a), 0.012), "M_Dunkel", 0, rot=(0, 0, math.degrees(a)))
        for q in ((0, 0.92, 0.20, 1.5), (0, 1.38, 0.17, 0.9)):          # heller Umriss: hier stand jemand
            lathe([(q[2], 0), (0, 0.012)], (q[0], q[1], 0.018), "M_Fels", 16, rot=(90, 0, 0))
        box((0.26, 0.40, 0.012), (0, 1.12, 0.020), "M_Fels", 0)
        for s in (-1, 1):
            lathe([(0.055, 0), (0, 0.012)], (s * 0.13, 1.51, 0.018), "M_Fels", 10, rot=(90, 0, 0))
            box((0.32, 0.075, 0.012), (s * 0.27, 1.17, 0.020), "M_Fels", 0, rot=(0, 0, s * 32))
            box((0.09, 0.24, 0.012), (s * 0.09, 0.72, 0.020), "M_Fels", 0)
    an_wand("vorn", b, t, 3.55, knall)
    def tage():
        box((0.95, 0.72, 0.05), (0, 1.62, 0.04), "M_Holz", 0.02)
        box((0.83, 0.60, 0.02), (0, 1.62, 0.065), "M_Dunkel", 0)
        for i in range(8):
            k = i % 4
            box((0.018, 0.17, 0.006), (-0.27 + 0.30 * (i // 4) + 0.055 * k, 1.68, 0.08), "M_Creme", 0, rot=(0, 0, -6 + 3 * k))
        for q in (0,):
            box((0.24, 0.018, 0.006), (-0.19, 1.68, 0.083), "M_Creme", 0, rot=(0, 0, 32))
        gross((0.0, 1.47, 0.08), 0, lambda: warnzeichen(0.18), 1.0)
    an_wand("rechts", b, t, 2.55, tage)
    fensterreihe(b, t, links=(3.0,), vorn=(-2.7,), y=2.0)
    an_wand("rechts", b, t, 1.55, lambda: innenfenster(2.05, 0.75, 0.95, False))
    for s in (-1, 1):
        an_wand("hinten", b, t, s * 3.2, lambda: innenfenster(2.05, 0.85, 1.05, False))
    haengelampe(-1.75, 2.05, 0.25, 0.55, "Mitte", 1.9)
    haengelampe(1.75, 2.05, 0.25, 0.55, "Mitte2", 1.9)
    haengelampe(px, 2.0, pz, 0.65, "Tisch", 1.7)
    haengelampe(-3.5, 2.0, -1.4, 0.65, "Lager", 1.7)
    arbeit("DYNAMITE", 0, 0.50, z, (0, 0.78, 1.62))
    platz(1, 2.15, hinten + 1.75, 150)
    platz(2, -b / 2 + 1.65, -0.6, -90)


def tafel(x, y, z):
    vor = set(bpy.data.objects)
    gross((x, y, z), 0, lambda: warnzeichen(0.85), 1.0)
    return [o for o in bpy.data.objects if o not in vor and o.parent is None]


def fuelltisch(x, z):
    box((2.75, 0.09, 0.86), (x, 0.455, z), "M_Hellholz", 0.02, teilen=2)
    for s in (-1, 1):
        box((0.16, 0.42, 0.72), (x + s * 1.18, 0.21, z), "M_Balken", 0.03)
    box((2.2, 0.06, 0.60), (x, 0.13, z), "M_Holz", 0.012)
    for i in range(3):
        dynamitkiste(x - 0.70 + 0.70 * i, 0.16, z, 0, False) if i != 1 else None
    box((2.70, 0.012, 0.80), (x, 0.496, z), "M_DachWerk", 0.004)


RAEUME = ["coal_mine", "smelter", "blast_furnace", "machine_factory", "dynamite_workshop"]
gi.KLEIN = list(gi.KLEIN) + ["requisiten_eisen"]


if __name__ == "__main__":
    gi.bauen((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ["requisiten_eisen"] + RAEUME, globals())
