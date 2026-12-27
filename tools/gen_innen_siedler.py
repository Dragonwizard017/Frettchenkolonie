# Baut die Innenraeume der Siedlerzeit: Holzfaeller, Steinbruch, Beerensammler, Brunnen, Werkstatt, Forschungsstube, Bauhof (v16.26).
#   blender --background --python tools/gen_innen_siedler.py -- [name ...]      ohne Namen: alle
# Huelle, Einrichtung und Regeln fuer Anker stehen in gen_innen.py. Neu hier: Teile unter "Weg_<WARE>" verschwinden, solange das Minispiel laeuft.
import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_innen as gi  # noqa: E402
import gen_gebaeude as gb  # noqa: E402
from gen_innen import (an_wand, anker, bank, becher, besen, bild, boden, gross, grosser_stamm, hackklotz, haengelampe, hocker, huelle,  # noqa: E402
                       innenfenster, kol, kraeuter, ofen, spaene, stange, steinboden, teppich, brunnenring, werkbank, werkzeugwand)
from gen_gebaeude import busch, fass, fels, feuer, kiste, korb, laterne, puls, runde, sack, schieb, schwing, zahnrad  # noqa: E402
from gen_modelle import ball, box, lathe, rod  # noqa: E402

# Einfache Kanten genuegen in diesen Raeumen: halb so grosse Dateien
_box = gi.box
gi.box = lambda size, pos, material, bevel=0.05, segs=1, **k: _box(size, pos, material, bevel, 1, **k)
box = gi.box


def weg(ware, f):
    """Steht im Raum, ist aber waehrend des Minispiels unsichtbar (InteriorManager)."""
    vor = set(bpy.data.objects)
    f()
    bpy.context.view_layer.update()
    e = bpy.data.objects.new("Weg_" + ware, None)
    bpy.context.collection.objects.link(e)
    for o in set(bpy.data.objects) - vor - {e}:
        if o.parent is None:
            o.parent = e


def platz(nr, x, z, grad):
    anker("Platz_%d" % nr, (x, 0, z), grad)


def arbeit(ware, x, y, z, kamera, grad=0):
    anker("Arbeit_" + ware, (x, y, z), grad)
    anker("Kamera_" + ware, (x + kamera[0], y + kamera[1], z + kamera[2]))


def ring(r, x, y, z, m="M_Creme", d=0.014, bogen_=360):
    n = max(10, int(r * 60))
    for i in range(n):
        a = math.radians(bogen_) * i / n
        box((2 * math.pi * r / n * 1.05 * bogen_ / 360, d, 0.008), (x + r * math.cos(a), y + r * math.sin(a), z), m, 0, rot=(0, 0, math.degrees(a) + 90))


def tisch(x, z, b, t, h=0.50, m="M_Hellholz", fest=True):
    box((b, 0.08, t), (x, h - 0.04, z), m, 0.025, teilen=1)
    for a in (-1, 1):
        for q in (-1, 1):
            box((0.09, h - 0.08, 0.09), (x + a * (b / 2 - 0.09), (h - 0.08) / 2, z + q * (t / 2 - 0.09)), "M_Balken", 0.02)
    box((b - 0.2, 0.05, 0.05), (x, 0.14, z), "M_Balken", 0.015)
    if fest:
        kol((x, h / 2, z), (b, h, t))


def regal(b, h, faecher, fuellen, tiefe=0.34, m="M_Holz"):
    """Blick nach +z, Rueckseite an der Wand. fuellen(fach, x) stellt etwas an die Stelle (x, 0, 0) des Fachs."""
    for s in (-1, 1):
        box((0.07, h, tiefe), (s * b / 2, h / 2, tiefe / 2), "M_Balken", 0.02)
    box((b, h, 0.04), (0, h / 2, 0.03), m, 0, teilen=2)
    for f in range(faecher + 1):
        box((b, 0.05, tiefe), (0, 0.06 + (h - 0.10) * f / faecher, tiefe / 2), "M_Hellholz", 0.012)
    for f in range(faecher):
        x = -b / 2 + 0.12
        while x < b / 2 - 0.10:
            x += fuellen(f, x, 0.085 + (h - 0.10) * f / faecher, tiefe / 2 + 0.02)


def buch(f, x, y, z):
    b, h = random.uniform(0.045, 0.085), random.uniform(0.20, 0.29)
    box((b - 0.006, h, 0.19), (x, y + h / 2, z), random.choice(("M_Rot", "M_Blau", "M_DachWerk", "M_DachLager", "M_Gelb", "M_DachWohnen", "M_Creme")), 0.010, rot=(0, 0, random.choice((0, 0, 0, -8))))
    return b


def glas(f, x, y, z, farben=("M_Rot", "M_Blau", "M_DachEssen", "M_DachLager")):
    m = farben[(f + int(x * 7)) % len(farben)]
    lathe([(0.055, 0), (0.062, 0.02), (0.062, 0.12), (0.045, 0.14)], (x, y, z), m, 10)
    lathe([(0.052, 0.14), (0.058, 0.17), (0, 0.18)], (x, y, z), "M_Creme", 10)
    return 0.155


def kamin(x, z, b=1.9, name="Kamin"):
    """Offener Kamin an der Rueckwand, Vorderkante bei z + 0.9."""
    for s in (-1, 1):
        box((0.42, 1.25, 0.80), (x + s * (b / 2 - 0.21), 0.62, z + 0.40), "M_Stein", 0.05, teilen=2)
        for k in range(3):
            box((0.46, 0.05, 0.84), (x + s * (b / 2 - 0.21), 0.30 + 0.40 * k, z + 0.40), "M_FelsDunkel", 0.015)
    box((b + 0.35, 0.18, 1.0), (x, 1.33, z + 0.45), "M_Balken", 0.05, teilen=2)
    box((b - 0.3, 3.6, 0.62), (x, 3.2, z + 0.31), "M_Stein", 0.06, top=0.72, teilen=3)
    box((b, 0.10, 1.35), (x, 0.03, z + 0.62), "M_Platte", 0.03)
    box((b - 0.8, 1.2, 0.05), (x, 0.62, z + 0.05), "M_Dunkel", 0, teilen=1)
    gross((x, 0.08, z + 0.45), 0, lambda: feuer(0, 0, 0, 1.0, False, "Flamme_" + name), 1.45)
    kol((x, 1.0, z + 0.45), (b + 0.2, 2.0, 1.0))
    anker("Feuer_" + name, (x, 0.55, z + 1.25))


def sims(x, y, z, l):
    """Kleinkram auf dem Kaminsims."""
    for i, m in enumerate(("M_Ton", "M_DachWerk", "M_Creme")):
        lathe([(0.06, 0), (0.09, 0.08), (0.05, 0.16), (0.065, 0.20), (0, 0.17)], (x - l / 2 + l * i / 2, y, z), m, 10)


def fensterreihe(b, t, hinten=(), links=(), rechts=(), vorn=(), y=1.9):
    for seite, stellen in (("hinten", hinten), ("links", links), ("rechts", rechts), ("vorn", vorn)):
        for i, p in enumerate(stellen):
            an_wand(seite, b, t, p, lambda: innenfenster(y, 0.90, 1.08, i % 2 == 0))


def blumentopf(x, z, r=0.2, m="M_Busch", punkte=None):
    lathe([(r * 0.75, 0), (r, r * 1.3), (r * 1.08, r * 1.3), (r * 1.08, r * 1.55), (0, r * 1.4)], (x, 0, z), "M_Ton", 12, 0.01)
    busch(x, r * 1.4, z, r * 1.25, m, punkte)


# ── Holzfaeller ─────────────────────────────────────────────────────────────

def lumberjack():
    b, t = 9.6, 7.8
    huelle(b, t, 2.9, 4.7, wand="M_Hellholz", binder=2)
    boden(b, t)
    # Blickfang: Kamin, links und rechts bis unter die Decke gestapeltes Brennholz
    kamin(0, -t / 2, 1.9)
    sims(0, 1.42, -t / 2 + 0.72, 1.3)
    for s in (-1, 1):
        an_wand("hinten", b, t, s * 2.35, lambda: (
            [box((0.10, 2.35, 0.62), (q * 1.02, 1.17, 0.34), "M_Balken", 0.03) for q in (-1, 1)], box((2.2, 0.10, 0.70), (0, 2.38, 0.36), "M_Balken", 0.03),
            [(rod(0.128, 0.55 + random.uniform(-0.04, 0.06), (-0.84 + 0.28 * i + 0.14 * (k % 2), 0.15 + 0.245 * k, 0.33), "M_Balken", "z", 8, 0),
              rod(0.108, 0.66, (-0.84 + 0.28 * i + 0.14 * (k % 2), 0.15 + 0.245 * k, 0.33), ("M_Hellholz", "M_Diele", "M_Heu")[(i * 2 + k) % 3], "z", 8, 0))
             for k in range(9) for i in range(7 - k % 2)]))
        kol((s * 2.35, 1.2, -t / 2 + 0.35), (2.2, 2.4, 0.75))
    # Hackklotz in der Mitte
    x, z = -0.2, -0.75
    hackklotz(x, 0, z)
    kol((x, 0.2, z), (0.55, 0.4, 0.55))
    weg("WOOD", lambda: (lathe([(0.19, 0.28), (0.185, 0.60)], (x, 0, z), "M_Balken", 14), lathe([(0.17, 0.605), (0, 0.606)], (x, 0, z), "M_Hellholz", 14),
                         stange(0.02, 0.66, (x + 0.24, 0.84, z), "M_Hellholz", "y", 8, 0, rot=(0, 0, -52)), box((0.20, 0.13, 0.045), (x - 0.02, 0.63, z), "M_Metall", 0.012, rot=(0, 0, 35))))
    spaene(x + 0.75, z - 0.35, 0.30)
    for i in range(7):
        gross((x - 0.75 + 0.1 * (i % 3), 0.02 + 0.10 * (i // 3), z - 0.35 + 0.16 * (i % 3)), 35 * i, lambda: box((0.36, 0.10, 0.12), (0, 0.05, 0), "M_Hellholz", 0.02), 1.0)
    # Links: Staemme, Schrotsaege, Aexte
    for i, (y, q) in enumerate(((0.26, 0.28), (0.26, 0.84), (0.72, 0.56))):
        grosser_stamm(-b / 2 + q, y, -0.95 + 0.1 * i, 2.2, 0.27)
    kol((-b / 2 + 0.55, 0.5, -0.95), (1.15, 1.0, 2.3))
    an_wand("links", b, t, 1.9, lambda: werkzeugwand(1.45, 1.9))
    an_wand("links", b, t, -0.95, lambda: (box((1.7, 0.16, 0.02), (0, 1.95, 0.10), "M_Metall", 0.004), [box((0.05, 0.05, 0.02), (-0.8 + 0.1 * i, 1.86, 0.10), "M_Metall", 0, rot=(0, 0, 45)) for i in range(17)],
                                            [rod(0.03, 0.24, (q * 0.90, 2.02, 0.12), "M_Holz", "y", 8, 0.008) for q in (-1, 1)]))
    werkbank(-b / 2 + 0.45, 2.05, 1.7, 90)
    # Rechts: Schlafecke und Tisch
    def bett():
        box((1.9, 0.22, 0.95), (0, 0.22, 0), "M_Holz", 0.04)
        box((1.78, 0.14, 0.85), (0, 0.37, 0), "M_Creme", 0.05)
        box((1.25, 0.09, 0.90), (0.26, 0.45, 0), "M_DachWohnen", 0.04, teilen=2)
        box((0.40, 0.13, 0.62), (-0.68, 0.48, 0), "M_Wand", 0.05)
        for s in (-1, 1):
            box((0.10, 0.75 if s < 0 else 0.52, 0.98), (s * 0.95, 0.37 if s < 0 else 0.26, 0), "M_Balken", 0.03)
    gross((b / 2 - 0.62, 0, -1.35), 90, bett, 1.0)
    kol((b / 2 - 0.62, 0.3, -1.35), (1.0, 0.6, 2.0))
    teppich(2.6, 1.55, 0.95, "M_DachWerk")
    lathe([(0.34, 0.30), (0.36, 0.35), (0, 0.36)], (2.6, 0, 1.55), "M_Hellholz", 16, 0.01)
    rod(0.07, 0.30, (2.6, 0.15, 1.55), "M_Balken", "y", 9)
    becher(2.48, 0.36, 1.62)
    becher(2.74, 0.36, 1.46, "M_DachWohnen")
    kol((2.6, 0.18, 1.55), (0.55, 0.36, 0.55))
    for q in ((1.95, 1.9), (3.25, 1.35), (2.75, 2.25)):
        hocker(*q)
    an_wand("rechts", b, t, 2.5, lambda: regal(1.5, 1.7, 3, lambda f, x_, y, z_: glas(f, x_, y, z_, ("M_DachEssen", "M_Rot", "M_Heu")), 0.30))
    kol((b / 2 - 0.18, 0.85, 2.5), (0.36, 1.7, 1.55))
    gross((-3.9, 0, 3.3), 0, lambda: fass(0, 0, 0), 1.6)
    gross((-3.3, 0, 3.4), 0, lambda: kiste(0, 0, 0, 0.28, 12), 1.5)
    kol((-3.6, 0.3, 3.35), (1.1, 0.6, 0.55))
    fensterreihe(b, t, links=(0.55,), rechts=(-1.35, 0.7), vorn=(-2.5, 2.5))
    # Eigenes Detail: Eichhoernchen auf dem Balken
    schwing("Eichhorn", (2.4, 2.93, 0.4), [ball(0.085, (2.4, 3.13, 0.4), "M_Erz", 1.2, 9), ball(0.062, (2.33, 3.25, 0.4), "M_Erz", 1.0, 9), ball(0.012, (2.28, 3.27, 0.44), "M_Dunkel", n=6),
                                             lathe([(0, 0), (0.07, 0.05), (0.09, 0.18), (0.05, 0.27), (0, 0.30)], (2.50, 3.05, 0.4), "M_DachRoh", 9, rot=(0, 0, -14))], "z", 7, 72)
    haengelampe(0.0, 1.95, 1.2, 0.45, "Mitte", 1.8)
    haengelampe(-3.0, 1.95, 1.4, 0.45, "Links", 1.6)
    haengelampe(2.6, 1.95, 1.4, 0.45, "Rechts", 1.6)
    arbeit("WOOD", x, 0.28, z, (0.30, 1.12, 0.92))
    platz(1, -3.0, -1.75, 200)
    platz(2, 2.65, -1.75, 160)


# ── Steinbruch ──────────────────────────────────────────────────────────────

def quader(x, y, z, b, h, t, m="M_Stein", grad=0):
    gross((x, y, z), grad, lambda: box((b, h, t), (0, h / 2, 0), m, 0.035, teilen=1), 1.0)


def steinfrettchen(x, y, z, s):
    """Halb fertige Steinfigur: ein sitzendes Frettchen waechst aus dem Block."""
    def f():
        box((0.80, 0.55, 0.62), (0, 0.27, 0), "M_Platte", 0.05, teilen=2)
        lathe([(0.27, 0), (0.29, 0.20), (0.22, 0.48), (0.17, 0.62), (0, 0.66)], (0, 0.50, 0), "M_Platte", 14, 0.01)
        ball(0.20, (0, 1.24, 0.03), "M_Platte", 0.88, 13)
        ball(0.095, (0, 1.19, 0.20), "M_Platte", 0.8, 10)
        ball(0.028, (0, 1.22, 0.29), "M_FelsDunkel", n=7)
        for q in (-1, 1):
            ball(0.062, (q * 0.14, 1.41, 0.0), "M_Platte", 1.0, 8)
            ball(0.022, (q * 0.075, 1.29, 0.19), "M_FelsDunkel", n=6)
            stange(0.055, 0.30, (q * 0.15, 0.86, 0.20), "M_Platte", "y", 8, 0.01, rot=(-38, 0, q * 16))
    gross((x, y, z), 0, f, s)


def steinbruch(b, t, h, first, gross_):
    huelle(b, t, h, first, wand="M_Platte", sockel=None, dach="M_Holz", binder=3)
    steinboden(b, t, "M_Platte", 1.05)
    hinten = -t / 2
    # Blickfang: Felswand mit abgebauten Stufen, davor die Figur
    for i in range(7):
        q = (i + 0.5) / 7
        hh = (2.9 if gross_ else 2.4) * (1.0 - 0.75 * abs(q - 0.5)) + random.uniform(-0.15, 0.15)
        box((b / 7 + 0.06, hh, 1.1), (-b / 2 + b * q, hh / 2, hinten + 0.50 + 0.12 * (i % 2)), "M_Fels", 0.10, top=0.94, teilen=2)
        box((b / 7 - 0.12, hh * 0.45, 0.60), (-b / 2 + b * q, hh * 0.22, hinten + 1.15 + 0.10 * (i % 3)), "M_Fels", 0.08, teilen=2)
        for k in range(3):                                              # Bohrspuren
            rod(0.018, hh * 0.40, (-b / 2 + b * q - 0.3 + 0.3 * k, hh * 0.72, hinten + 1.055 + 0.12 * (i % 2)), "M_FelsDunkel", "y", 5, 0)
    kol((0, 1.2, hinten + 0.75), (b, 2.4, 1.5))
    fx = -b * 0.27
    steinfrettchen(fx, 0, hinten + 2.15, 1.25 if gross_ else 1.05)
    kol((fx, 0.8, hinten + 2.15), (1.1, 1.6, 0.9))
    for q in (-1, 1):                                                   # Geruest an der Figur
        box((0.08, 1.7, 0.08), (fx + q * 0.72, 0.85, hinten + 1.65), "M_Balken", 0.02)
    box((1.65, 0.06, 0.34), (fx, 0.95, hinten + 1.62), "M_Hellholz", 0.015)
    # Arbeitsplatz: Block auf dem Boden
    x, z = 0.35, -0.75
    weg("STONE", lambda: (box((1.02, 0.42, 0.52), (x, 0.21, z), "M_Stein", 0.045, teilen=2), [box((0.07, 0.10, 0.045), (x - 0.33 + 0.22 * i, 0.46, z), "M_Metall", 0.006, top=1.5) for i in range(4)],
                          gross((x + 0.75, 0.05, z + 0.25), 30, lambda: (rod(0.02, 0.42, (0, 0, 0.2), "M_Hellholz", "z", 7, 0), box((0.10, 0.16, 0.10), (0, 0.02, 0), "M_Metall", 0.018)), 1.0)))
    kol((x, 0.2, z), (1.0, 0.4, 0.5))
    for i in range(11):
        fels(x + random.uniform(-0.9, 0.9), -0.03, z - 0.55 + random.uniform(-0.15, 0.15), random.uniform(0.04, 0.09), "M_Stein", n=8)
    # Portalkran haelt einen Quader
    kx = b * 0.27
    for q in (-1, 1):
        stange(0.075, 2.7, (kx + q * 0.62, 1.32, hinten + 2.4), "M_Balken", "y", 8, 0.015, rot=(0, 0, q * 13))
    rod(0.07, 0.9, (kx, 2.62, hinten + 2.4), "M_Holz", "x", 9, 0.01)
    rod(0.12, 0.10, (kx, 2.50, hinten + 2.4), "M_Metall", "x", 12, 0.01)
    schwing("Quader", (kx, 2.5, hinten + 2.4), [rod(0.016, 1.15, (kx, 1.88, hinten + 2.4), "M_Heu", "y", 6, 0), box((0.62, 0.44, 0.46), (kx, 1.12, hinten + 2.4), "M_Stein", 0.04, teilen=1),
                                                box((0.65, 0.06, 0.08), (kx, 1.12, hinten + 2.4), "M_Heu", 0.01), box((0.08, 0.47, 0.49), (kx, 1.12, hinten + 2.4), "M_Heu", 0.01)], "x", 4, 144)
    kol((kx, 0.6, hinten + 2.4), (1.5, 1.2, 0.5))
    # Lager: Quader rechts, Saeulen links
    for i in range(10 if gross_ else 7):
        r, k = divmod(i, 4)
        quader(b / 2 - 0.42 - 0.02 * r, 0.36 * r, -0.75 + 0.62 * k + 0.31 * r, 0.62, 0.35, 0.58, ("M_Stein", "M_Fels", "M_Platte")[i % 3], random.uniform(-4, 4))
    kol((b / 2 - 0.42, 0.45, 0.2), (0.75, 0.9, 2.6))
    for i in range(3 if gross_ else 2):
        lz = -0.55 + 0.75 * i
        lathe([(0.30, 0), (0.30, 0.12), (0.23, 0.18), (0.21, 1.15 - 0.25 * i), (0.27, 1.22 - 0.25 * i), (0.29, 1.32 - 0.25 * i), (0, 1.32 - 0.25 * i)], (-b / 2 + 0.45, 0, lz), "M_Stein", 16, 0.012)
    kol((-b / 2 + 0.45, 0.6, 0.1), (0.7, 1.2, 2.2))
    an_wand("links", b, t, 2.35, lambda: werkzeugwand(1.45, 2.0))
    werkbank(-b / 2 + 0.45, 2.35, 1.8, 90)
    # Pausenecke mit Ofen
    teppich(b / 2 - 1.75, t / 2 - 1.45, 0.92, "M_DachReise")
    ofen(b / 2 - 0.65, t / 2 - 0.65)
    tisch(b / 2 - 1.75, t / 2 - 1.45, 0.62, 0.62, 0.34, fest=True)
    becher(b / 2 - 1.85, 0.34, t / 2 - 1.40, "M_DachWerk")
    lathe([(0, 0), (0.10, 0.02), (0.10, 0.06), (0, 0.10)], (b / 2 - 1.62, 0.34, t / 2 - 1.55), "M_Heu", 9)
    for q in ((-0.62, 0.15), (0.1, -0.68)):
        hocker(b / 2 - 1.75 + q[0], t / 2 - 1.45 + q[1])
    gross((-b / 2 + 0.65, 0, t / 2 - 0.55), 0, lambda: fass(0, 0, 0, oben="M_Wasser"), 1.7)
    gross((-b / 2 + 1.25, 0, t / 2 - 0.50), 0, lambda: kiste(0, 0, 0, 0.30, 10), 1.5)
    kol((-b / 2 + 0.95, 0.3, t / 2 - 0.5), (1.2, 0.6, 0.6))
    if gross_:                                                          # Seilsaege mit Schwungrad
        sx, sz = -b * 0.22, 1.35
        tisch(sx, sz, 1.7, 0.85, 0.42, "M_Stein")
        quader(sx, 0.42, sz, 0.85, 0.34, 0.55, "M_Fels")
        for q in (-1, 1):
            box((0.10, 1.5, 0.12), (sx + q * 0.98, 0.75, sz), "M_Balken", 0.025)
        schieb("Saege", (sx, 0.85, sz), [box((1.8, 0.10, 0.02), (sx, 0.80, sz), "M_Metall", 0.004), box((1.9, 0.07, 0.07), (sx, 1.12, sz), "M_Holz", 0.015),
                                        box((0.05, 0.36, 0.05), (sx - 0.88, 0.96, sz), "M_Holz", 0.01), box((0.05, 0.36, 0.05), (sx + 0.88, 0.96, sz), "M_Holz", 0.01)],
               [(0, (-0.12, 0, 0)), (24, (0.12, 0, 0)), (48, (-0.12, 0, 0))])
    fensterreihe(b, t, links=(0.6,), rechts=(-0.4, 1.9), vorn=(-2.9, 2.9), y=h - 1.05)
    # Eigenes Detail: ein Farn in einer Felsritze, Versteinerung an der Wand
    busch(b * 0.05, 1.35 if gross_ else 1.15, hinten + 1.35, 0.17)
    an_wand("rechts", b, t, 0.75, lambda: [ring(0.05 * k + 0.04, 0.012 * k, h - 1.0, 0.03, "M_Creme", 0.03) for k in range(5)])
    haengelampe(0.2, 2.1, 0.6, 0.5, "Mitte", 1.9)
    haengelampe(-b * 0.30, 2.1, 1.8, 0.5, "Links", 1.7)
    haengelampe(b * 0.30, 2.1, 1.8, 0.5, "Rechts", 1.7)
    arbeit("STONE", x, 0.0, z, (0, 1.20, 1.15))
    platz(1, fx - 1.05, hinten + 2.45, 130)
    platz(2, -1.7, 0.15, 200)
    platz(3, 2.35, 0.35, 90)
    platz(4, 2.1, -1.25, 140)


def quarry():
    steinbruch(10.4, 8.6, 3.2, 5.0, False)


def quarry_adv():
    steinbruch(12.8, 10.0, 3.6, 5.8, True)


# ── Beerensammler ───────────────────────────────────────────────────────────

def ranke(x, y0, y1, z, m="M_Busch", punkte=("M_Rot", "M_Blau")):
    n = int((y1 - y0) / 0.24)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        q = 0.07 * math.sin(i * 1.7)
        lathe([(0, -0.10), (0.11, -0.03), (0.10, 0.06), (0, 0.11)], (x + q, y, z), m, 7, wobble=0.14)
        ball(0.036, (x + q + 0.06, y - 0.05, z + 0.09), punkte[i % 2], n=7)


def berry_gatherer():
    b, t = 9.8, 8.0
    huelle(b, t, 2.8, 4.8, wand="M_Creme", sockel="M_Tuer", dach="M_Hellholz", sockelhoehe=0.72, binder=2)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: grosse Beerenlaube vor einer Fensterwand
    for p in (-2.7, -1.35, 0, 1.35, 2.7):
        an_wand("hinten", b, t, p, lambda: (box((1.28, 1.75, 0.10), (0, 1.75, 0.04), "M_Hellholz", 0.03), box((1.10, 1.57, 0.08), (0, 1.75, 0.07), "M_Scheibe", 0.01),
                                            box((0.05, 1.57, 0.05), (0, 1.75, 0.12), "M_Hellholz", 0.01), box((1.10, 0.05, 0.05), (0, 1.95, 0.12), "M_Hellholz", 0.01)))
    box((7.6, 0.42, 0.85), (0, 0.21, hinten + 0.50), "M_Holz", 0.04, teilen=2)
    box((7.4, 0.10, 0.68), (0, 0.41, hinten + 0.50), "M_Erde", 0.02, teilen=2)
    kol((0, 0.4, hinten + 0.50), (7.7, 0.8, 0.95))
    for i in range(6):
        x = -3.2 + 1.28 * i
        schwing("Busch%d" % i, (x, 0.42, hinten + 0.55), busch(x, 0.42, hinten + 0.55, 0.36 + 0.05 * (i % 2), punkte=("M_Rot", "M_Blau")[i % 2]), "z", 2.2, 96 + 12 * i)
    for s in (-1, 1):
        box((0.10, 2.7, 0.10), (s * 3.75, 1.35, hinten + 0.95), "M_Balken", 0.025)
        ranke(s * 3.75, 0.5, 2.6, hinten + 1.0)
    box((7.7, 0.12, 0.12), (0, 2.72, hinten + 0.95), "M_Balken", 0.03)
    for i in range(12):
        lathe([(0, -0.11), (0.13, -0.03), (0.12, 0.06), (0, 0.11)], (-3.4 + 0.62 * i, 2.70 - 0.05 * (i % 3), hinten + 0.98), "M_Busch", 7, wobble=0.14)
        ball(0.04, (-3.32 + 0.62 * i, 2.56, hinten + 1.06), ("M_Rot", "M_Blau")[i % 2], n=7)
    # Lesetisch: hier wird der Zweig geschuettelt
    x, z = 0.0, -1.05
    tisch(x, z, 1.9, 0.75, 0.46)
    weg("BERRIES", lambda: (korb(x - 0.55, 0.46, z, 0.15, "M_Rot"), korb(x, 0.46, z + 0.05, 0.15, "M_Blau"), korb(x + 0.55, 0.46, z, 0.15, "M_Rot")))
    # Links: Marmeladenkueche
    an_wand("links", b, t, -1.0, lambda: regal(2.3, 1.95, 4, glas, 0.32))
    kol((-b / 2 + 0.18, 0.95, -1.0), (0.38, 1.95, 2.35))
    ox, oz = -b / 2 + 0.75, 1.35
    lathe([(0.50, 0), (0.52, 0.42), (0.46, 0.46), (0, 0.46)], (ox, 0, oz), "M_Ziegel", 16, 0.02)
    gb.bogen(ox + 0.0, 0.06, oz + 0.44, 0.16, 0.10, 0.10, "M_Dunkel")
    puls("Glut", (ox, 0.08, oz + 0.50), [ball(0.11, (ox, 0.15, oz + 0.50), "M_Glut", 0.8, 9)], 0.12)
    lathe([(0, 0.47), (0.28, 0.48), (0.40, 0.60), (0.42, 0.76), (0.45, 0.79), (0.38, 0.79), (0.37, 0.70), (0, 0.70)], (ox, 0, oz), "M_DachEssen", 18, 0.008)
    lathe([(0.37, 0.72), (0, 0.73)], (ox, 0, oz), "M_Rot", 18)
    runde("Loeffel", (ox, 0.75, oz), [stange(0.022, 0.75, (ox + 0.16, 1.02, oz), "M_Hellholz", "y", 7, 0, rot=(0, 0, -20))], "y", 144)
    schieb("Dampf", (ox, 0.9, oz), [ball(0.05, (ox - 0.08, 0.95, oz), "M_Creme", 1.0, 8), ball(0.035, (ox + 0.05, 1.08, oz + 0.05), "M_Creme", 1.0, 8)], [(0, (0, -0.25, 0)), (90, (0, 0.55, 0)), (91, (0, -0.25, 0)), (96, (0, -0.25, 0))])
    kol((ox, 0.4, oz), (1.0, 0.8, 1.0))
    anker("Feuer_Topf", (ox, 0.40, oz + 0.95))
    # Rechts: Pflanztisch mit Setzlingen und Koerbeturm
    gross((b / 2 - 0.45, 0, -0.65), -90, lambda: (tisch(0, 0, 2.2, 0.70, 0.52, fest=False), [
        (lathe([(0.075, 0), (0.10, 0.13), (0.108, 0.13), (0.108, 0.17), (0, 0.15)], (-0.85 + 0.34 * i, 0.52, 0.06 * (-1) ** i), "M_Ton", 10), busch(-0.85 + 0.34 * i, 0.66, 0.06 * (-1) ** i, 0.10 + 0.02 * (i % 3), "M_Blatt")) for i in range(6)]), 1.0)
    kol((b / 2 - 0.45, 0.35, -0.65), (0.75, 0.7, 2.25))
    for i, (dx, dz, dy) in enumerate(((0, 0, 0), (-0.52, 0.1, 0), (-0.24, 0.02, 0.32))):
        gross((b / 2 - 0.55 + dx, dy, 1.25 + dz), 0, lambda: korb(0, 0, 0, 0.17, ("M_Blau", "M_Rot", "M_Rot")[i]), 1.45)
    kol((b / 2 - 0.8, 0.3, 1.3), (1.05, 0.6, 0.55))
    # Vorn rechts: Naschecke
    teppich(2.95, 2.55, 0.95, "M_Bluete")
    tisch(2.95, 2.55, 0.75, 0.75, 0.36)
    lathe([(0.05, 0), (0.17, 0.04), (0.18, 0.07), (0.15, 0.07), (0, 0.04)], (2.95, 0.36, 2.55), "M_Creme", 14)
    for i in range(7):
        ball(0.045, (2.95 + 0.085 * math.cos(i * 1.05) * (i < 6), 0.44 + 0.04 * (i == 6), 2.55 + 0.085 * math.sin(i * 1.05) * (i < 6)), ("M_Rot", "M_Blau")[i % 2], n=8)
    for q in ((2.25, 2.35), (3.65, 2.7), (2.95, 3.25)):
        hocker(*q)
    blumentopf(-b / 2 + 0.5, t / 2 - 0.55, 0.24, "M_Busch", "M_Blau")
    blumentopf(-b / 2 + 1.25, t / 2 - 0.50, 0.19, "M_Blatt", "M_Rot")
    blumentopf(b / 2 - 0.5, t / 2 - 0.5, 0.22, "M_Busch", "M_Rot")
    kol((-b / 2 + 0.85, 0.3, t / 2 - 0.5), (1.3, 0.6, 0.6))
    fensterreihe(b, t, links=(1.35, 3.0), rechts=(-0.65, 1.3, 3.0), vorn=(-2.5, 2.5), y=1.75)
    for p in (-1.6, 1.6):                                               # haengende Koerbe
        schwing("Ampel%d" % (p > 0), (p, 2.75, 0.55), [rod(0.010, 0.75, (p, 2.40, 0.55), "M_Heu", "y", 5, 0)] + korb(p, 1.86, 0.55, 0.15, "M_Bluete", 5), "z", 4, 120)
    # Eigenes Detail: Schmetterling
    runde("Falter", (0.3, 2.0, -1.6), [box((0.10, 0.012, 0.13), (1.35 + 0.065 * s, 2.0, -1.6), "M_Gelb", 0.004, rot=(0, 0, s * 28)) for s in (-1, 1)] + [rod(0.010, 0.12, (1.35, 1.985, -1.6), "M_Dunkel", "z", 5, 0)], "y", 288)
    haengelampe(0, 1.98, 1.35, 0.42, "Mitte", 1.8)
    haengelampe(-3.1, 1.95, 1.9, 0.42, "Links", 1.6)
    haengelampe(3.0, 1.95, 2.0, 0.42, "Rechts", 1.6)
    arbeit("BERRIES", x, 0.46, z, (0, 0.72, 1.45))
    platz(1, -3.35, -0.9, -90)
    platz(2, 3.35, -0.55, 90)


# ── Brunnen ─────────────────────────────────────────────────────────────────

def well():
    b, t = 9.4, 8.2
    huelle(b, t, 3.0, 4.6, wand="M_Stein", sockel=None, dach="M_Balken", binder=3)
    steinboden(b, t, "M_Platte", 0.8)
    hinten = -t / 2
    # Blickfang: Quelle in einer Nische, das Wasser faellt in ein Becken
    for y, r in ((0.6, 0.62), (1.5, 0.66), (2.3, 0.55)):
        for s in (-1, 1):
            fels(s * 1.45, y - 0.45, hinten + 0.20, r, "M_Fels", 0.95, 12)
            fels(s * 2.35, y - 0.55, hinten + 0.08, r * 0.9, "M_Fels", 0.95, 12)
    for x in (-0.75, 0, 0.75):
        fels(x, 2.25, hinten + 0.16, 0.52, "M_Fels", 0.8, 12)
    box((2.2, 2.4, 0.12), (0, 1.2, hinten + 0.06), "M_FelsDunkel", 0, teilen=2)
    lathe([(1.35, 0), (1.42, 0.36), (1.45, 0.42), (1.18, 0.42), (1.14, 0.30)], (0, 0, hinten + 0.85), "M_Stein", 22, 0.03, wobble=0.02)
    schieb("Becken", (0, 0.30, hinten + 0.85), [lathe([(1.18, 0.29), (1.18, 0.32), (0, 0.325)], (0, 0, hinten + 0.85), "M_Wasser", 22)], [(0, (0, 0, 0)), (24, (0, 0.022, 0)), (48, (0, 0, 0))])
    for i, (x, w) in enumerate(((-0.22, 0.16), (0.0, 0.24), (0.22, 0.15))):
        schieb("Fall%d" % i, (x, 1.2, hinten + 0.42), [box((w, 2.0, 0.07), (x, 1.24, hinten + 0.42 + 0.03 * i), "M_Wasser", 0.02, teilen=1)], [(0, (0, 0, 0)), (7 + 2 * i, (0.012, -0.05, 0.01)), (14 + 4 * i, (0, 0, 0))])
    for i in range(7):
        a = i * 0.9
        schieb("Schaum%d" % i, (0, 0, 0), [ball(0.07, (0.30 * math.cos(a), 0.34, hinten + 0.62 + 0.18 * math.sin(a)), "M_Creme", 0.5, 8)], [(0, (0, 0, 0)), (6 + i, (0, 0.05, 0)), (12 + 2 * i, (0, 0, 0))])
    kol((0, 0.6, hinten + 0.8), (3.6, 1.2, 1.9))
    for x, z, r in ((-1.75, hinten + 1.35, 0.24), (1.8, hinten + 1.25, 0.28), (2.35, hinten + 0.95, 0.2), (-2.5, hinten + 0.9, 0.2)):
        busch(x, -0.02, z, r, "M_Blatt")
    # Schacht in der Raummitte
    x, z = 0.0, -0.85
    lathe([(0.95, 0), (0.92, 0.05), (0, 0.055)], (x, 0, z), "M_Stein", 24, 0.01)
    brunnenring(x, 0.0, z, 0.42)
    kol((x, 0.25, z), (1.15, 0.5, 1.0))
    def winde():
        for s in (-1, 1):
            box((0.10, 1.32, 0.11), (x + s * 0.50, 0.66, z), "M_Balken", 0.03)
        rod(0.03, 1.18, (x, 1.16, z), "M_Dunkel", "x", 9, 0)
        rod(0.075, 0.44, (x, 1.16, z), "M_Sack", "x", 14, 0.012)
        box((0.035, 0.27, 0.045), (x + 0.60, 1.275, z), "M_Balken", 0.01)
        rod(0.024, 0.16, (x + 0.68, 1.39, z), "M_Hellholz", "x", 8, 0)
        rod(0.011, 0.36, (x, 0.95, z), "M_Heu", "y", 6, 0)
        lathe([(0.088, 0.56), (0.118, 0.77), (0.105, 0.77), (0, 0.72)], (x, 0, z), "M_Holz", 14)
    weg("WATER", winde)
    # Rinne vom Becken nach rechts zu den Faessern
    for i in range(4):
        box((0.85, 0.05, 0.34), (1.75 + 0.80 * i * 0.9, 0.46 - 0.035 * i, -2.05), "M_Holz", 0.012, rot=(0, 0, -3))
        for q in (-1, 1):
            box((0.85, 0.14, 0.04), (1.75 + 0.72 * i, 0.52 - 0.035 * i, -2.05 + q * 0.16), "M_Holz", 0.012, rot=(0, 0, -3))
        box((0.07, 0.42 - 0.03 * i, 0.26), (1.75 + 0.72 * i, 0.21, -2.05), "M_Balken", 0.015)
    box((2.75, 0.02, 0.27), (2.8, 0.50, -2.05), "M_Wasser", 0, rot=(0, 0, -2.6))
    kol((2.9, 0.3, -2.05), (3.0, 0.6, 0.4))
    for q in ((b / 2 - 0.50, -1.35, 1.9), (b / 2 - 0.50, -0.65, 1.9), (b / 2 - 0.48, 0.0, 1.7)):
        gross((q[0], 0, q[1]), 0, lambda: fass(0, 0, 0, oben="M_Wasser"), q[2])
    kol((b / 2 - 0.5, 0.35, -0.65), (0.6, 0.7, 2.0))
    # Links: Eimerregal, Waschtrog
    def eimer(f, x_, y, z_):
        lathe([(0.085, 0), (0.115, 0.20), (0.10, 0.20), (0, 0.16)], (x_ + 0.08, y, z_), ("M_Holz", "M_Hellholz", "M_DachWerk")[f % 3], 12, 0.004)
        lathe([(0.112, 0.145), (0.119, 0.16), (0.114, 0.175)], (x_ + 0.08, y, z_), "M_Metall", 12)
        return 0.31
    an_wand("links", b, t, -1.15, lambda: regal(2.2, 1.55, 3, eimer, 0.36))
    kol((-b / 2 + 0.2, 0.8, -1.15), (0.42, 1.55, 2.25))
    def trog():
        box((1.5, 0.38, 0.62), (0, 0.32, 0), "M_Holz", 0.04, teilen=1)
        box((1.36, 0.03, 0.48), (0, 0.50, 0), "M_Wasser", 0)
        for q in (-1, 1):
            box((0.12, 0.16, 0.70), (q * 0.55, 0.08, 0), "M_Balken", 0.02)
        for i in range(5):
            ball(0.045 + 0.015 * (i % 2), (-0.35 + 0.13 * i, 0.53, 0.08 * (-1) ** i), "M_Creme", 0.8, 8)
    gross((-b / 2 + 0.55, 0, 1.25), 90, trog, 1.0)
    kol((-b / 2 + 0.55, 0.3, 1.25), (0.7, 0.6, 1.55))
    rod(0.014, 2.6, (-b / 2 + 1.0, 2.05, 2.05), "M_Heu", "z", 5, 0)      # Waescheleine
    for i, m in enumerate(("M_Rot", "M_Creme", "M_Blau", "M_Gelb")):
        schwing("Tuch%d" % i, (-b / 2 + 1.0, 2.05, 1.15 + 0.58 * i), [box((0.02, 0.42, 0.40), (-b / 2 + 1.0, 1.83, 1.15 + 0.58 * i), m, 0.006, teilen=1)], "z", 5, 84 + 12 * i)
    # Rechts vorn: Teestube
    teppich(3.0, 2.35, 0.95, "M_DachReise")
    tisch(3.0, 2.35, 0.80, 0.70, 0.36)
    lathe([(0, 0), (0.09, 0.01), (0.12, 0.08), (0.08, 0.15), (0, 0.18)], (3.02, 0.36, 2.30), "M_DachReise", 12)
    becher(2.78, 0.36, 2.48)
    becher(3.26, 0.36, 2.42)
    for q in ((2.3, 2.5), (3.7, 2.15), (3.1, 3.05)):
        hocker(*q)
    ofen(b / 2 - 0.62, t / 2 - 0.62)
    fensterreihe(b, t, links=(1.25,), rechts=(-0.65, 1.6), vorn=(-2.6, 2.6), y=1.95)
    # Eigenes Detail: Frosch auf dem Beckenrand
    puls("Frosch", (0.95, 0.43, hinten + 1.78), [ball(0.10, (0.95, 0.49, hinten + 1.78), "M_Busch", 0.7, 10), ball(0.030, (0.90, 0.57, hinten + 1.82), "M_Creme", n=7), ball(0.030, (1.00, 0.57, hinten + 1.82), "M_Creme", n=7),
                                                      ball(0.014, (0.90, 0.58, hinten + 1.85), "M_Dunkel", n=6), ball(0.014, (1.00, 0.58, hinten + 1.85), "M_Dunkel", n=6)], 0.10, 40)
    haengelampe(-1.55, 2.1, 0.45, 0.45, "Mitte", 1.8)
    haengelampe(-3.0, 2.0, 2.5, 0.45, "Links", 1.6)
    haengelampe(3.0, 2.05, 1.9, 0.45, "Rechts", 1.7)
    arbeit("WATER", x, 0.0, z, (0, 1.30, 1.55))
    platz(1, 2.65, -0.95, 120)


# ── Werkstatt ───────────────────────────────────────────────────────────────

def amboss(x, z, s=1.0):
    lathe([(0.24, 0), (0.21, 0.08), (0.21, 0.24)], (x, 0, z), "M_Balken", 14, 0.012)
    box((0.42, 0.06, 0.26), (x, 0.27, z), "M_Dunkel", 0.02)
    box((0.26, 0.10, 0.16), (x, 0.34, z), "M_Dunkel", 0.02)
    box((0.80, 0.12, 0.24), (x, 0.44, z), "M_Dunkel", 0.025, teilen=1)
    lathe([(0.105, 0), (0.08, 0.16), (0, 0.30)], (x - 0.38, 0.445, z), "M_Dunkel", 12, rot=(0, 0, 90))
    kol((x, 0.25, z), (0.85, 0.5, 0.4))


def esse(x, z, b=2.2):
    """Schmiedefeuer an der Rueckwand mit Haube und Blasebalg."""
    box((b, 0.62, 1.05), (x, 0.31, z + 0.55), "M_Ziegel", 0.05, teilen=2)
    box((b + 0.12, 0.10, 1.15), (x, 0.64, z + 0.55), "M_Stein", 0.03)
    box((b * 0.55, 0.06, 0.62), (x, 0.69, z + 0.58), "M_Kohle", 0.02)
    puls("Glut", (x, 0.70, z + 0.58), [fels(x + 0.17 * math.cos(i * 1.3) * (i > 0), 0.66, z + 0.58 + 0.15 * math.sin(i * 1.3) * (i > 0), 0.10, "M_Glut", n=9) for i in range(5)], 0.10)
    gross((x, 0.72, z + 0.55), 0, lambda: feuer(0, -0.05, 0, 0.8, False, "Flamme"), 1.25)
    for s in (-1, 1):
        box((0.20, 1.15, 0.24), (x + s * (b / 2 - 0.10), 1.25, z + 0.95), "M_Ziegel", 0.03)
    lathe([(b * 0.80, 1.80), (b * 0.76, 1.95), (0.62, 3.05), (0.55, 4.9)], (x, 0, z + 0.45), "M_Ziegel", 4, 0.04, 1, rot=(0, 45, 0))
    lathe([(b * 0.83, 1.74), (b * 0.83, 1.84)], (x, 0, z + 0.45), "M_Dunkel", 4, 0.02, 1, rot=(0, 45, 0))
    kol((x, 0.9, z + 0.55), (b + 0.1, 1.8, 1.15))
    anker("Feuer_Esse", (x, 1.05, z + 1.35))


def blasebalg(x, z):
    box((0.62, 0.10, 0.95), (x, 0.36, z), "M_Holz", 0.03)
    for q in (-1, 1):
        box((0.09, 0.34, 0.09), (x + q * 0.22, 0.17, z + 0.3), "M_Balken", 0.02)
        box((0.09, 0.34, 0.09), (x + q * 0.22, 0.17, z - 0.3), "M_Balken", 0.02)
    puls("Balg", (x, 0.40, z), [box((0.56, 0.30, 0.86), (x, 0.56, z), "M_DachRoh", 0.06, teilen=1)], 0.32, 60)
    schieb("Deckel", (x, 0.74, z), [box((0.62, 0.07, 0.95), (x, 0.75, z), "M_Holz", 0.025), rod(0.025, 0.55, (x, 0.80, z + 0.65), "M_Balken", "z", 7, 0)],
           [(60 * i / 8, (0, 0.11 * math.sin(2 * math.pi * i / 8), 0)) for i in range(9)])
    kol((x, 0.4, z), (0.7, 0.8, 1.0))


def schleifstein(x, z):
    for q in (-1, 1):
        box((0.08, 0.62, 0.50), (x + q * 0.17, 0.31, z), "M_Balken", 0.02, top=0.8)
    runde("Schleifstein", (x, 0.60, z), [rod(0.30, 0.12, (x, 0.60, z), "M_Stein", "x", 20, 0.015), rod(0.03, 0.55, (x, 0.60, z), "M_Metall", "x", 8, 0), box((0.03, 0.22, 0.04), (x + 0.27, 0.68, z), "M_Metall", 0.005),
                                          rod(0.07, 0.125, (x, 0.60, z), "M_Dunkel", "x", 10, 0)], "x", 72)
    kol((x, 0.4, z), (0.6, 0.8, 0.6))


def werkstatt(b, t, h, first, gross_):
    huelle(b, t, h, first, wand="M_Wand", binder=3)
    boden(b, t, "M_Diele")
    hinten = -t / 2
    box((3.4, 0.03, 2.6), (0, 0.01, hinten + 2.0), "M_Platte", 0.01, teilen=2)   # Steine um das Feuer
    esse(0, hinten, 2.6 if gross_ else 2.2)
    blasebalg(-2.05 if gross_ else -1.85, hinten + 0.85)
    x, z = 0.0, hinten + 2.75
    amboss(x, z)
    weg("TOOLS", lambda: (box((0.42, 0.045, 0.10), (x - 0.05, 0.525, z), "M_Glut", 0.01), gross((x + 0.27, 0.52, z), 25, lambda: (rod(0.02, 0.36, (0, 0.03, 0.10), "M_Hellholz", "z", 7, 0), box((0.10, 0.09, 0.16), (0, 0.045, -0.08), "M_Metall", 0.015)), 1.0)))
    gross((1.05, 0, z - 0.45), 0, lambda: fass(0, 0, 0, oben="M_Wasser"), 1.55)
    kol((1.05, 0.25, z - 0.45), (0.45, 0.5, 0.45))
    # Rechts: Regal mit fertigen Werkzeugen, links Werkbaenke
    def werkzeug(f, x_, y, z_):
        i = int(x_ * 5 + f) % 3
        if i == 0:
            rod(0.016, 0.30, (x_ + 0.06, y + 0.15, z_), "M_Hellholz", "y", 6, 0)
            box((0.15, 0.075, 0.06), (x_ + 0.06, y + 0.29, z_), "M_Metall", 0.012)
        elif i == 1:
            box((0.16, 0.13, 0.18), (x_ + 0.06, y + 0.065, z_), ("M_Rot", "M_DachWerk", "M_Gelb")[f % 3], 0.015)
            rod(0.010, 0.12, (x_ + 0.06, y + 0.17, z_), "M_Dunkel", "x", 5, 0)
        else:
            zahnrad(x_ + 0.06, y + 0.10, z_, 0.095, "z", "M_Metall", 8, 0.04)
        return 0.235
    an_wand("rechts", b, t, -0.9, lambda: regal(2.6, 2.05, 4, werkzeug, 0.36))
    kol((b / 2 - 0.2, 1.0, -0.9), (0.42, 2.0, 2.65))
    an_wand("links", b, t, -0.6, lambda: werkzeugwand(1.45, 2.2))
    werkbank(-b / 2 + 0.45, -0.6, 2.1, 90)
    werkbank(-b / 2 + 0.45, 1.75, 1.7, 90)
    an_wand("links", b, t, 1.75, lambda: innenfenster(1.85, 0.95, 1.05, False))
    schleifstein(b / 2 - 1.6, hinten + 1.35)
    for i in range(6):                                                  # Eisenstangen und Holzvorrat
        stange(0.018, 1.7, (b / 2 - 0.55 - 0.09 * i, 0.84, hinten + 0.22), "M_Metall", "y", 6, 0, rot=(-7, 0, 0))
    gross((-b / 2 + 0.75, 0, hinten + 0.75), 0, lambda: kiste(0, 0, 0, 0.32, 5), 1.7)
    gross((-b / 2 + 0.75, 0.52, hinten + 0.75), 0, lambda: korb(0, 0, 0, 0.15, "M_Kohle"), 1.5)
    kol((-b / 2 + 0.75, 0.45, hinten + 0.75), (0.7, 0.9, 0.7))
    # Vorn rechts: Entwurfstisch und Sitzecke
    rx, rz = b / 2 - 1.65, t / 2 - 1.45
    teppich(rx, rz, 0.98, "M_DachWerk")
    tisch(rx, rz, 0.95, 0.68, 0.38)
    box((0.62, 0.010, 0.42), (rx - 0.08, 0.387, rz), "M_Blau", 0, rot=(0, 8, 0))
    for i in range(4):
        box((0.40 - 0.07 * i, 0.012, 0.012), (rx - 0.10, 0.392, rz - 0.12 + 0.08 * i), "M_Creme", 0, rot=(0, 8, 0))
    becher(rx + 0.36, 0.38, rz + 0.18, "M_DachWohnen")
    for q in ((-0.80, 0.1), (0.15, 0.78), (0.80, -0.2)):
        hocker(rx + q[0], rz + q[1])
    gross((-b / 2 + 0.6, 0, t / 2 - 0.55), 0, lambda: fass(0, 0, 0), 1.7)
    gross((-b / 2 + 1.2, 0, t / 2 - 0.5), 0, lambda: kiste(0, 0, 0, 0.30, -8), 1.5)
    kol((-b / 2 + 0.9, 0.35, t / 2 - 0.5), (1.2, 0.7, 0.6))
    if gross_:                                                          # Fallhammer mit Raederwerk
        gx, gz = -2.9, 1.0
        for q in (-1, 1):
            box((0.16, 2.5, 0.20), (gx + q * 0.48, 1.25, gz), "M_Balken", 0.035)
        box((1.25, 0.20, 0.26), (gx, 2.52, gz), "M_Balken", 0.04)
        box((0.95, 0.42, 0.62), (gx, 0.21, gz), "M_Stein", 0.05, teilen=1)
        box((0.46, 0.10, 0.36), (gx, 0.47, gz), "M_Metall", 0.02)
        schieb("Fallhammer", (gx, 1.2, gz), [box((0.42, 0.48, 0.34), (gx, 0.80, gz), "M_Metall", 0.04), box((0.13, 1.35, 0.13), (gx, 1.70, gz), "M_Holz", 0.02)],
               [(0, (0, 0.75, 0)), (10, (0, 0.75, 0)), (16, (0, 0, 0)), (24, (0, 0, 0)), (72, (0, 0.75, 0))])
        runde("Antrieb", (gx + 0.95, 1.9, gz), zahnrad(gx + 0.95, 1.9, gz, 0.52, "x", "M_Holz", 14, 0.12), "x", 144)
        rod(0.05, 1.0, (gx + 0.75, 1.9, gz), "M_Dunkel", "x", 8, 0)
        kol((gx, 0.8, gz), (1.3, 1.6, 0.8))
        werkbank(2.35, 0.75, 1.7, 0)
    fensterreihe(b, t, hinten=(-b * 0.36, b * 0.36), rechts=(1.4,), vorn=(-2.8, 2.8), y=h - 1.05)
    # Eigenes Detail: Kuckucksuhr mit Pendel
    an_wand("rechts", b, t, 2.65, lambda: (box((0.42, 0.42, 0.16), (0, 1.75, 0.10), "M_Holz", 0.03), box((0.56, 0.06, 0.24), (-0.15, 2.03, 0.12), "M_DachWohnen", 0.012, rot=(0, 0, 32)), box((0.56, 0.06, 0.24), (0.15, 2.03, 0.12), "M_DachWohnen", 0.012, rot=(0, 0, -32)),
                                          rod(0.13, 0.03, (0, 1.72, 0.19), "M_Creme", "z", 16, 0), box((0.012, 0.10, 0.012), (0, 1.76, 0.21), "M_Dunkel", 0), box((0.07, 0.012, 0.012), (0.03, 1.72, 0.21), "M_Dunkel", 0)))
    schwing("Pendel", (b / 2 - 0.12, 1.55, 2.65), [rod(0.008, 0.40, (b / 2 - 0.12, 1.35, 2.65), "M_Gelb", "y", 5, 0), ball(0.05, (b / 2 - 0.12, 1.14, 2.65), "M_Gelb", 0.9, 10)], "x", 14, 48)
    haengelampe(0.0, 2.05, 0.75, 0.5, "Mitte", 1.9)
    haengelampe(-b * 0.32, 2.05, 1.9, 0.5, "Links", 1.7)
    haengelampe(b * 0.32, 2.05, 1.9, 0.5, "Rechts", 1.7)
    arbeit("TOOLS", x, 0.50, z, (0, 0.80, 0.95))
    platz(1, -2.15, z + 0.35, 160)
    platz(2, -b / 2 + 1.25, 1.75, -90)
    platz(3, b / 2 - 1.3, -0.6, 90)


def workshop():
    werkstatt(10.2, 8.4, 3.1, 5.0, False)


def workshop_adv():
    werkstatt(12.6, 9.8, 3.5, 5.8, True)


# ── Forschungsstube ─────────────────────────────────────────────────────────

def research_hut():
    b, t = 10.0, 8.6
    huelle(b, t, 3.5, 5.2, wand="M_Wand", sockel="M_DachReise", dach="M_DachReise", sockelhoehe=0.85, binder=2)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: grosses Fernrohr vor einem runden Fenster
    an_wand("hinten", b, t, 0, lambda: (rod(1.22, 0.14, (0, 2.15, 0.06), "M_Balken", "z", 30, 0.02), rod(1.05, 0.16, (0, 2.15, 0.07), "M_Scheibe", "z", 30, 0),
                                        [box((0.05, 2.1, 0.05), (0, 2.15, 0.17), "M_Hellholz", 0.01, rot=(0, 0, a)) for a in (0, 60, 120)]))
    lathe([(1.15, 0), (1.12, 0.16), (0, 0.17)], (0, 0, hinten + 1.15), "M_Holz", 24, 0.02)
    lathe([(0.98, 0.16), (0.96, 0.24), (0, 0.25)], (0, 0, hinten + 1.15), "M_Hellholz", 24, 0.015)
    for i in range(3):
        a = 2.09 * i + 0.5
        stange(0.045, 1.15, (0.26 * math.cos(a), 0.78, hinten + 1.15 + 0.26 * math.sin(a)), "M_Balken", "y", 8, 0, rot=(-25 * math.sin(a), 0, 25 * math.cos(a)))
    ball(0.13, (0, 1.32, hinten + 1.15), "M_Gelb", 1.0, 12)
    rohr = [lathe([(0.10, -0.75), (0.13, -0.70), (0.13, -0.2), (0.17, -0.18), (0.17, 0.45), (0.21, 0.47), (0.21, 0.95), (0.23, 0.96), (0.23, 1.03), (0.18, 1.03), (0.18, 0.95), (0, 0.95)], (0, 1.45, hinten + 1.15), "M_DachWerk", 18, 0.006, rot=(-48, 0, 0))]
    rohr += [lathe([(r, y), (r + 0.012, y + 0.03), (r, y + 0.06)], (0, 1.45, hinten + 1.15), "M_Gelb", 18, rot=(-48, 0, 0)) for r, y in ((0.13, -0.45), (0.17, 0.10), (0.21, 0.60), (0.23, 0.96))]
    schwing("Fernrohr", (0, 1.32, hinten + 1.15), rohr, "y", 14, 240)
    kol((0, 0.6, hinten + 1.15), (2.1, 1.2, 1.9))
    # Links: Buecherwand mit Leiter
    an_wand("links", b, t, -1.25, lambda: regal(3.6, 2.7, 6, buch, 0.32, "M_Balken"))
    kol((-b / 2 + 0.2, 1.3, -1.25), (0.42, 2.7, 3.7))
    for s in (-1, 1):
        stange(0.030, 2.5, (-b / 2 + 0.72, 1.20, -0.55 + s * 0.17), "M_Hellholz", "y", 7, 0, rot=(0, 0, 14))
    for i in range(7):
        rod(0.020, 0.36, (-b / 2 + 0.98 - 0.081 * i, 0.22 + 0.32 * i, -0.55), "M_Hellholz", "z", 6, 0)
    # Mitte: Labortisch
    x, z = 0.0, -0.75
    tisch(x, z, 1.9, 0.95, 0.50, "M_Holz")
    def labor():
        for i, m in enumerate(("M_Rot", "M_Gelb", "M_Busch", "M_Blau")):
            q = x + (i - 1.5) * 0.30
            lathe([(0.03, 0), (0.088, 0.025), (0.10, 0.075), (0.075, 0.13), (0.032, 0.165), (0.03, 0.235), (0, 0.24)], (q, 0.50, z + 0.24), m, 14)
            lathe([(0.026, 0.225), (0.032, 0.275), (0, 0.28)], (q, 0.50, z + 0.24), "M_Diele", 9)
        lathe([(0, 0.05), (0.19, 0.13), (0.20, 0.20), (0.175, 0.235), (0.20, 0.265), (0.165, 0.265), (0.16, 0.20), (0, 0.20)], (x, 0.50, z - 0.18), "M_Dunkel", 18)
        lathe([(0.165, 0.215), (0, 0.22)], (x, 0.50, z - 0.18), "M_Wasser", 18)
    weg("SCIENCE", labor)
    box((0.26, 0.035, 0.19), (x + 0.76, 0.52, z - 0.25), "M_Rot", 0.008, rot=(0, 22, 0))
    box((0.24, 0.03, 0.18), (x + 0.75, 0.553, z - 0.25), "M_Creme", 0.006, rot=(0, 10, 0))
    # Rechts: Tafel, Schreibtisch, Globus
    an_wand("rechts", b, t, -1.35, lambda: (box((2.3, 1.35, 0.07), (0, 1.75, 0.07), "M_Holz", 0.025), box((2.12, 1.17, 0.03), (0, 1.75, 0.105), "M_Tuer", 0.004),
                                            [ring(r, -0.55, 1.80, 0.125) for r in (0.13, 0.25, 0.37)],
                                            ball(0.05, (-0.55, 1.80, 0.13), "M_Gelb", 0.6, 9), ball(0.028, (-0.30, 1.80, 0.13), "M_Creme", n=7), ball(0.028, (-0.80, 2.08, 0.13), "M_Creme", n=7),
                                            [box((0.62 - 0.12 * (i % 2), 0.018, 0.006), (0.50, 2.08 - 0.13 * i, 0.125), "M_Creme", 0) for i in range(5)], box((1.4, 0.04, 0.10), (0, 1.05, 0.14), "M_Holz", 0.01)))
    gross((b / 2 - 0.50, 0, -1.35), -90, lambda: (tisch(0, 0, 1.9, 0.72, 0.46, fest=False), box((0.44, 0.012, 0.32), (-0.35, 0.468, 0.05), "M_Creme", 0, rot=(0, -8, 0)),
        [box((0.24, 0.05, 0.18), (0.62, 0.487 + 0.052 * i, -0.05), m, 0.008, rot=(0, 9 * i, 0)) for i, m in enumerate(("M_Rot", "M_Blau", "M_Gelb"))], laterne(0.12, 0.46, -0.12, s=1.0)), 1.0)
    kol((b / 2 - 0.5, 0.3, -1.35), (0.8, 0.6, 1.95))
    hocker(b / 2 - 1.2, -1.45)
    gx, gz = b / 2 - 0.85, 0.75
    lathe([(0.26, 0), (0.24, 0.05), (0.05, 0.10), (0.04, 0.42), (0, 0.43)], (gx, 0, gz), "M_Balken", 14, 0.008)
    lathe([(0.375, -0.02), (0.39, 0.0), (0.375, 0.02)], (gx, 0.80, gz), "M_Gelb", 24, rot=(90, 0, 20))
    runde("Globus", (gx, 0.80, gz), [ball(0.33, (gx, 0.80, gz), "M_Blau", 1.0, 18)] + [ball(0.10 + 0.03 * (i % 2), (gx + 0.25 * math.cos(i * 1.4), 0.80 + 0.13 * math.sin(i * 2.3), gz + 0.25 * math.sin(i * 1.4)), ("M_Busch", "M_Heu")[i % 2], 0.8, 8) for i in range(5)], "y", 288)
    kol((gx, 0.5, gz), (0.6, 1.0, 0.6))
    # Planeten am Dachstuhl
    px, py, pz = 0.0, 2.95, 1.35
    rod(0.016, 1.6, (px, py + 0.85, pz), "M_Gelb", "y", 6, 0)
    ball(0.17, (px, py, pz), "M_Gelb", 1.0, 14)
    for i, (r, k, m) in enumerate(((0.45, 0.065, "M_Erz"), (0.72, 0.09, "M_DachWerk"), (1.02, 0.115, "M_DachWohnen"), (1.32, 0.08, "M_Creme"))):
        a = i * 1.9
        teile = [stange(0.009, r, (px + r / 2 * math.cos(a), py, pz + r / 2 * math.sin(a)), "M_Gelb", "y", 5, 0, rot=(0, -math.degrees(a), 90)), ball(k, (px + r * math.cos(a), py, pz + r * math.sin(a)), m, 1.0, 12)]
        if i == 2:
            teile.append(lathe([(0.15, 0), (0.21, 0.008), (0.15, 0.016)], (px + r * math.cos(a), py, pz + r * math.sin(a)), "M_Heu", 18, rot=(18, 0, 0)))
        runde("Planet%d" % i, (px, py, pz), teile, "y", 192 * (i + 1))
    # Vorn: Leseecke links, Kisten rechts
    lx, lz = -b / 2 + 1.45, t / 2 - 1.4
    teppich(lx, lz, 1.0, "M_DachLager")
    def sessel():
        box((0.62, 0.22, 0.58), (0, 0.17, 0), "M_DachWohnen", 0.06)
        box((0.62, 0.55, 0.16), (0, 0.42, -0.26), "M_DachWohnen", 0.06)
        for s in (-1, 1):
            box((0.13, 0.34, 0.56), (s * 0.31, 0.27, 0), "M_DachWohnen", 0.05)
    gross((lx - 0.55, 0, lz + 0.25), 115, sessel, 1.0)
    kol((lx - 0.55, 0.3, lz + 0.25), (0.75, 0.6, 0.75))
    tisch(lx + 0.35, lz + 0.35, 0.42, 0.42, 0.34)
    becher(lx + 0.30, 0.34, lz + 0.30, "M_DachWerk")
    box((0.22, 0.04, 0.16), (lx + 0.42, 0.36, lz + 0.42), "M_Gelb", 0.006, rot=(0, 30, 0))
    ofen(b / 2 - 0.65, t / 2 - 0.65)
    gross((b / 2 - 1.5, 0, t / 2 - 0.5), 0, lambda: kiste(0, 0, 0, 0.30, 12), 1.4)
    for i in range(4):
        rod(0.035, 0.62, (b / 2 - 1.62 + 0.08 * i, 0.60, t / 2 - 0.52), "M_Creme", "y", 9, 0)
    kol((b / 2 - 1.5, 0.3, t / 2 - 0.5), (0.5, 0.6, 0.5))
    for p in (-3.2, 3.2):
        an_wand("hinten", b, t, p, lambda: regal(1.5, 2.2, 4, glas if p > 0 else buch, 0.30, "M_Balken"))
        kol((p, 1.1, hinten + 0.18), (1.55, 2.2, 0.36))
    fensterreihe(b, t, links=(1.7,), rechts=(0.75, 2.6), vorn=(-2.7, 2.7), y=2.1)
    # Eigenes Detail: Eule auf dem Buecherregal
    ex, ey, ez = -b / 2 + 0.24, 2.76, -2.3
    schwing("Eule", (ex, ey, ez), [ball(0.14, (ex, ey + 0.14, ez), "M_DachRoh", 1.15, 11), ball(0.11, (ex, ey + 0.34, ez), "M_DachRoh", 0.9, 11), lathe([(0.018, 0), (0, 0.045)], (ex + 0.105, ey + 0.32, ez), "M_Glut", 6, rot=(0, 0, -100))] +
            [ball(0.036, (ex + 0.085, ey + 0.36, ez + s * 0.045), "M_Creme", n=8) for s in (-1, 1)] + [ball(0.017, (ex + 0.115, ey + 0.36, ez + s * 0.045), "M_Dunkel", n=6) for s in (-1, 1)], "y", 32, 168)
    haengelampe(-1.7, 2.15, 0.35, 0.45, "Mitte", 1.7)
    haengelampe(-3.3, 2.1, 2.2, 0.5, "Links", 1.6)
    haengelampe(3.2, 2.1, 1.9, 0.5, "Rechts", 1.6)
    arbeit("SCIENCE", x, 0.50, z, (0, 0.78, 1.10))
    platz(1, -3.7, -1.9, -90)
    platz(2, 2.55, -0.85, 100)


# ── Bauhof ──────────────────────────────────────────────────────────────────

def bauhof(b, t, h, first, gross_):
    huelle(b, t, h, first, wand="M_Wand", sockel="M_Holz", dach="M_Hellholz", binder=3)
    boden(b, t)
    hinten = -t / 2
    # Blickfang: das Geruest eines Hauses, das hier gezimmert wird
    hx, hz, hb, ht = (0.0, hinten + 1.65, 3.6, 1.8) if gross_ else (0.0, hinten + 1.45, 3.0, 1.5)
    hh = 1.9 if gross_ else 1.65
    for sx in (-1, 0, 1):
        for sz in (-1, 1):
            box((0.14, hh, 0.14), (hx + sx * hb / 2, hh / 2, hz + sz * ht / 2), "M_Hellholz", 0.03)
    for y in (0.08, hh):
        for sz in (-1, 1):
            box((hb + 0.25, 0.14, 0.14), (hx, y, hz + sz * ht / 2), "M_Hellholz", 0.03, teilen=1)
        for sx in (-1, 1):
            box((0.14, 0.14, ht + 0.2), (hx + sx * hb / 2, y, hz), "M_Hellholz", 0.03)
    for sx in (-1, 1):
        box((0.09, hh * 1.05, 0.09), (hx + sx * hb / 4, hh / 2, hz + ht / 2), "M_Holz", 0.02, rot=(0, 0, sx * 38))
    w = math.degrees(math.atan2(0.95, ht / 2 + 0.2))
    for i in range(5):
        x = hx - hb / 2 + hb * i / 4
        for sz in (-1, 1):
            box((0.10, 0.10, math.hypot(0.95, ht / 2 + 0.2)), (x, hh + 0.50, hz + sz * (ht / 4 + 0.05)), "M_Hellholz", 0.02, rot=(sz * w, 0, 0))
    box((hb + 0.3, 0.12, 0.12), (hx, hh + 0.98, hz), "M_Balken", 0.025)
    for i in range(6):
        box((hb / 2 - 0.1, 0.16, 0.05), (hx - hb / 4, 0.24 + 0.17 * i, hz - ht / 2 - 0.02), "M_WandRot", 0.012)
    kol((hx, 0.9, hz), (hb + 0.2, 1.8, ht + 0.2))
    gross((hx + hb / 2 + 0.42, 0, hz + 0.25), 0, lambda: gb.leiter(0, 0, 0, 1.9), 1.0)
    # Laufkran unter dem Dach
    kx = hx + 0.35
    schieb("Laufkran", (kx, h - 0.25, hz + ht / 2 + 0.55), [box((0.34, 0.18, 0.26), (kx, h - 0.22, hz + ht / 2 + 0.55), "M_Dunkel", 0.03), rod(0.012, 0.75, (kx, h - 0.65, hz + ht / 2 + 0.55), "M_Heu", "y", 5, 0),
                                                           box((0.95, 0.13, 0.13), (kx, h - 1.08, hz + ht / 2 + 0.55), "M_Hellholz", 0.025), box((0.05, 0.16, 0.16), (kx, h - 1.08, hz + ht / 2 + 0.55), "M_Heu", 0.01)],
           [(0, (-1.1, 0, 0)), (110, (0.9, 0, 0)), (150, (0.9, 0, 0)), (260, (-1.1, 0, 0)), (288, (-1.1, 0, 0))])
    rod(0.05, b - 0.4, (0, h - 0.10, hz + ht / 2 + 0.55), "M_Metall", "x", 8, 0)
    # Arbeitsplatz: Wandrahmen
    x, z = 0.0, hz + ht / 2 + 1.05
    def rahmen():
        for s in (-1, 1):
            box((0.12, 1.02, 0.16), (x + s * 0.79, 0.51, z), "M_Balken", 0.03)
        box((1.86, 0.05, 0.30), (x, 0.0, z), "M_Stein", 0.015)
        for i in range(4):
            box((1.44, 0.105, 0.11), (x, 0.06 + 0.115 * i, z), ("M_Hellholz", "M_Diele")[i % 2], 0.014)
    weg("BUILD", rahmen)
    kol((x, 0.4, z), (1.9, 0.8, 0.25))
    # Links: Holzregal, rechts: Steine und Ziegel
    for zz in (-2.4, -1.1, 0.2):
        for xx in (-b / 2 + 0.20, -b / 2 + 1.18):
            box((0.11, 2.0, 0.11), (xx, 1.0, zz), "M_Balken", 0.03)
        for y in (0.20, 0.85, 1.50):
            box((1.10, 0.09, 0.09), (-b / 2 + 0.70, y, zz), "M_Balken", 0.02)
    for e, y in enumerate((0.25, 0.90, 1.55)):
        for i in range((3, 3, 2)[e]):
            for k in range(3):
                box((0.28, 0.09, 2.9 + random.uniform(-0.12, 0.12)), (-b / 2 + 0.40 + k * 0.30, y + 0.05 + i * 0.10, -1.1 + random.uniform(-0.06, 0.06)), ("M_Hellholz", "M_Diele", "M_Heu")[(i + k) % 3], 0.015)
    kol((-b / 2 + 0.70, 1.0, -1.1), (1.2, 2.0, 3.0))
    for i in range(14):
        r, k = divmod(i, 5)
        quader(b / 2 - 0.35 - 0.02 * r, 0.20 * r, -2.2 + 0.46 * k + 0.23 * (r % 2), 0.52, 0.19, 0.42, "M_Ziegel" if r != 1 else "M_Stein", random.uniform(-3, 3))
    kol((b / 2 - 0.38, 0.4, -1.3), (0.7, 0.8, 2.5))
    for i, m in enumerate(("M_DachWohnen", "M_DachWerk", "M_DachEssen")):   # Dachziegel zum Aussuchen
        for k in range(4):
            box((0.40, 0.045, 0.30), (b / 2 - 0.42, 0.03 + 0.048 * k, 0.45 + 0.44 * i), m, 0.012, rot=(0, random.uniform(-4, 4), 0))
    kol((b / 2 - 0.42, 0.15, 0.9), (0.5, 0.3, 1.35))
    an_wand("rechts", b, t, 0.9, lambda: werkzeugwand(1.45, 1.9))
    # Vorn: Planungstisch
    px, pz = -b / 2 + 1.75, t / 2 - 1.55
    teppich(px, pz, 1.05, "M_DachLager")
    tisch(px, pz, 1.35, 0.85, 0.42)
    box((0.95, 0.010, 0.62), (px, 0.427, pz), "M_Blau", 0, rot=(0, 5, 0))
    for a, c, d, e in ((0, 0.12, 0.42, 0.012), (0, -0.12, 0.42, 0.012), (-0.2, 0, 0.012, 0.24), (0.2, 0, 0.012, 0.24)):
        box((d, 0.012, e), (px + a, 0.431, pz + c), "M_Creme", 0, rot=(0, 5, 0))
    for s in (-1, 1):
        box((0.26, 0.012, 0.012), (px + s * 0.10, 0.431, pz - 0.19), "M_Creme", 0, rot=(0, 5 - s * 35, 0))
    def modellhaus():
        box((0.26, 0.16, 0.20), (0, 0.08, 0), "M_Wand", 0.01)
        for s in (-1, 1):
            box((0.30, 0.025, 0.17), (0, 0.205, s * 0.065), "M_DachWohnen", 0.006, rot=(s * 40, 0, 0))
        box((0.05, 0.09, 0.01), (0, 0.045, 0.102), "M_Tuer", 0)
    gross((px + 0.48, 0.42, pz - 0.18), 20, modellhaus, 1.0)
    becher(px - 0.55, 0.42, pz + 0.25)
    for q in ((-0.2, 0.75), (0.95, 0.25), (-1.0, -0.1)):
        hocker(px + q[0], pz + q[1])
    ofen(b / 2 - 0.65, t / 2 - 0.65)
    gross((b / 2 - 1.6, 0, t / 2 - 0.55), 0, lambda: fass(0, 0, 0, oben="M_Heu"), 1.55)
    kol((b / 2 - 1.6, 0.3, t / 2 - 0.55), (0.5, 0.6, 0.5))
    spaene(1.55, z + 0.25, 0.28)
    # Saegebock
    sx, sz = b / 2 - 1.75, z + 0.35
    for q in (-1, 1):
        for a in (-1, 1):
            stange(0.035, 0.72, (sx + q * 0.42, 0.33, sz + a * 0.02), "M_Balken", "y", 7, 0, rot=(a * 34, 0, 0))
    rod(0.11, 1.35, (sx, 0.52, sz), "M_Balken", "x", 11, 0.012)
    rod(0.095, 1.36, (sx, 0.52, sz), "M_Hellholz", "x", 11, 0)
    kol((sx, 0.3, sz), (1.3, 0.6, 0.45))
    if gross_:                                                          # Tretrad des Krans, Modellregal
        runde("Tretrad", (-b * 0.24, 1.25, hinten + 0.75), [lathe([(1.0, -0.16), (1.08, -0.16), (1.08, 0.16), (1.0, 0.16)], (-b * 0.24, 1.25, hinten + 0.75), "M_Holz", 24, rot=(90, 0, 0))] +
              [box((0.09, 2.0, 0.07), (-b * 0.24, 1.25, hinten + 0.75), "M_Balken", 0.015, rot=(0, 0, a)) for a in (0, 45, 90, 135)], "z", 384)
        kol((-b * 0.24, 1.0, hinten + 0.5), (2.2, 2.0, 0.9))
        def haus(f, x_, y, z_):
            gross((x_ + 0.13, y, z_), 0, modellhaus, 0.9)
            return 0.36
        an_wand("rechts", b, t, 2.75, lambda: regal(1.6, 1.6, 3, haus, 0.32))
        kol((b / 2 - 0.2, 0.8, 2.75), (0.4, 1.6, 1.65))
    fensterreihe(b, t, hinten=(-b * 0.38, b * 0.38), links=(1.6,), rechts=(-1.3,), vorn=(-2.9, 2.9), y=h - 1.1)
    # Eigenes Detail: Helmhaken mit bunten Helmen
    an_wand("links", b, t, 2.75, lambda: (box((1.3, 0.10, 0.05), (0, 1.55, 0.06), "M_Holz", 0.015), [(rod(0.014, 0.12, (-0.45 + 0.45 * i, 1.55, 0.12), "M_Dunkel", "z", 6, 0),
        lathe([(0.17, 0), (0.155, 0.02), (0.13, 0.09), (0.07, 0.135), (0, 0.145)], (-0.45 + 0.45 * i, 1.46, 0.17), m, 14, rot=(20, 0, 0))) for i, m in enumerate(("M_Gelb", "M_Rot", "M_DachReise"))]))
    haengelampe(0.6, 2.05, z + 1.15, 0.5, "Mitte", 1.8)
    haengelampe(-b * 0.31, 2.05, 1.7, 0.5, "Links", 1.7)
    haengelampe(b * 0.31, 2.05, 1.5, 0.5, "Rechts", 1.7)
    arbeit("BUILD", x, 0.0, z, (0, 0.95, 1.85))
    platz(1, sx - 0.1, sz + 0.75, 180)
    platz(2, -b / 2 + 1.95, -0.6, -90)
    platz(3, b / 2 - 1.35, 0.4, 90)
    platz(4, px + 1.3, pz - 0.9, -120)


def construction_yard():
    bauhof(11.0, 9.0, 3.4, 5.4, False)


def construction_yard_adv():
    bauhof(13.0, 10.4, 3.8, 6.2, True)


RAEUME = ["lumberjack", "quarry", "quarry_adv", "berry_gatherer", "well", "workshop", "workshop_adv", "research_hut", "construction_yard", "construction_yard_adv"]

if __name__ == "__main__":
    gi.bauen((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or RAEUME, globals())
