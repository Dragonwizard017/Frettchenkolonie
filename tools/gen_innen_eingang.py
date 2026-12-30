# Baut zu jedem betretbaren Gebaeude den passenden Vorbau mit Tuer (v16.26): gleiche Wand, gleiches Dach, reicht bis in die Hauswand.
#   blender --background --python tools/gen_innen_eingang.py -- [eingang_sawmill blatt_blau ...]      ohne Namen: alle
# Ursprung = Mitte der Schwelle, +z ist draussen. Der Durchblick beginnt genau bei z = 0 (DoorPortal). Neues Gebaeude: Funktion eingang_<id> ergaenzen.
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_innen as gi  # noqa: E402
from gen_innen import TUER_H, TUER_R, bogen_punkte, bogen_ring, gross  # noqa: E402
from gen_gebaeude import B, K, L, R, V, W, bogen, busch, fass, fels, kiste, korb, laterne, sack, stamm, zahnrad  # noqa: E402
from gen_modelle import ball, box, finish, gable, lathe, mesh, rod, roof  # noqa: E402

BR, HOCH, TIEF = 0.40, 0.70, 0.86        # halbe Breite, Wandhoehe, Laenge bis in die Hauswand


def front(b, h, z0, z1, material):
    """Wand mit Rundbogen-Oeffnung."""
    innen = bogen_punkte(TUER_R + 0.02, TUER_H)
    aussen = []
    for x, y in innen:
        if y <= TUER_H + 1e-6:
            aussen.append((math.copysign(b, x), y))
        else:
            dx, dy = x, y - TUER_H
            k = min(b / abs(dx) if abs(dx) > 1e-6 else 1e9, (h - TUER_H) / dy if dy > 1e-6 else 1e9)
            aussen.append((dx * k, TUER_H + dy * k))
    n = len(innen)
    vs = [(x, y, z) for z in (z0, z1) for q in (innen, aussen) for x, y in q]
    fs = []
    for i in range(n - 1):
        fs += [(i, i + 1, n + i + 1, n + i), (2 * n + i, 3 * n + i, 3 * n + i + 1, 2 * n + i + 1), (n + i, n + i + 1, 3 * n + i + 1, 3 * n + i)]
    finish(mesh("Front", vs, fs), 0, 1, material, 40.0)
    for s in (-1, 1):                                                   # Ecken, die der Strahlenkranz auslaesst
        box((0.10, 0.10, abs(z1 - z0) * 0.98), (s * (b - 0.05), h - 0.05, (z0 + z1) / 2), material, 0, 1)


def stock(m="M_Balken", stein="M_Stein"):
    bogen_ring(TUER_R + 0.0065, TUER_R + 0.075, TUER_H, -0.16, 0.0, m, 0.018)
    box((2 * TUER_R + 0.30, 0.035, 0.20), (0, -0.012, -0.12), stein, 0.012, 1)


def lampe(x=0.33, y=0.36, z=0.02):
    laterne(x, y, z + 0.05, s=0.6)
    box((0.03, 0.03, 0.12), (x, y + 0.19, z + 0.01), "M_Balken", 0.008, 1)


def seiten(material, teile=1):
    for s in (-1, 1):
        box((0.08, HOCH, TIEF - 0.06), (s * (BR - 0.04), HOCH / 2, -TIEF / 2 - 0.02), material, 0.01, 1, teilen=teile)


def fundament(m="M_Stein", h=0.13):
    for s in (-1, 1):
        box((0.13, h, TIEF), (s * (BR + 0.01), h / 2, -TIEF / 2 - 0.02), m, 0.03, 1)


def vorbau(wand, dach, giebel=None, pfosten="M_Balken", fuss="M_Stein", rund=False, first=1.12):
    """Der Normalfall: kleiner Windfang im Stil des Hauses."""
    front(BR, HOCH, -0.08, -0.02, wand)
    seiten(wand)
    if fuss:
        fundament(fuss)
    stock()
    for s in (-1, 1):
        if rund:
            rod(0.052, HOCH + 0.03, (s * BR, HOCH / 2, -0.04), pfosten, "y", 8, 0.01)
        else:
            box((0.09, HOCH + 0.02, 0.09), (s * BR, HOCH / 2, -0.04), pfosten, 0.02, 1)
    if rund:
        rod(0.045, 2 * BR + 0.16, (0, HOCH + 0.01, -0.03), pfosten, "x", 8, 0.01)
    else:
        box((2 * BR + 0.10, 0.08, 0.08), (0, HOCH + 0.01, -0.03), pfosten, 0.02, 1)
    # Dach nach hinten bis in die Hauswand
    vor = -TIEF / 2 + 0.02
    gross((0, 0, vor), 90, lambda: roof(dach, TIEF + 0.14, BR + 0.13, HOCH - 0.05, first, 3, thick=0.07, sag=0.0, spalten=4), 1.0)
    gross((0, 0, -0.055), 90, lambda: gable(0.06, 2 * BR - 0.02, HOCH, first - 0.08, 0, giebel or wand), 1.0)
    lampe()


def eingang_sawmill():
    vorbau("M_Holz", B, rund=True)
    # Zeichen im Giebel: Saegeblatt
    rod(0.085, 0.02, (0, 0.88, 0.0), "M_Metall", "z", 14, 0.004)
    for i in range(10):
        a = math.tau * i / 10
        box((0.03, 0.03, 0.018), (0.085 * math.cos(a), 0.88 + 0.085 * math.sin(a), 0.0), "M_Metall", 0, 1, rot=(0, 0, math.degrees(a) + 20))
    rod(0.022, 0.03, (0, 0.88, 0.005), "M_Dunkel", "z", 8, 0)


def eingang_cookhouse():
    vorbau("M_Ziegel", K, "M_Holz", rund=True)
    # Kochloeffel und Topf im Giebel
    lathe([(0, 0.80), (0.06, 0.81), (0.085, 0.86), (0.08, 0.92), (0.095, 0.93), (0, 0.93)], (0, 0, 0.0), "M_Dunkel", 12)
    rod(0.010, 0.14, (0.03, 0.97, 0.0), "M_Hellholz", "y", 6, 0)
    for s in (-1, 1):                                                   # Kraeuter neben der Tuer
        lathe([(0.04, 0), (0.055, 0.075), (0, 0.065)], (s * 0.38, 0, 0.09), "M_Ton", 9)
        busch(s * 0.38, 0.075, 0.09, 0.055)


def eingang_lumberjack():
    front(BR - 0.03, HOCH, -0.12, -0.06, "M_Holz")
    n = 8
    for i in range(n):
        y = 0.045 + 0.088 * i
        for s in (-1, 1):
            stamm(s * (BR - 0.02), y, -TIEF / 2 + 0.01, TIEF, 0.047, "z")
            innen = TUER_R + 0.07 if y < TUER_H else math.sqrt(max(0.0, (TUER_R + 0.07) ** 2 - (y - TUER_H) ** 2))
            l = BR + 0.05 - innen
            stamm(s * (innen + l / 2), y + 0.02, -0.055, l, 0.045)
    stock()
    gross((0, 0, -TIEF / 2 + 0.02), 90, lambda: roof(R, TIEF + 0.16, BR + 0.14, HOCH - 0.03, 1.14, 3, thick=0.07, sag=0.0, spalten=4), 1.0)
    gross((0, 0, -0.055), 90, lambda: gable(0.06, 2 * BR, HOCH + 0.02, 1.06, 0, "M_Holz"), 1.0)
    for s in (-1, 1):                                                   # gekreuzte Aexte
        box((0.022, 0.26, 0.018), (0, 0.86, 0.005), "M_Hellholz", 0.004, 1, rot=(0, 0, s * 48))
        box((0.075, 0.05, 0.022), (s * 0.085, 0.935, 0.008), "M_Metall", 0.006, 1, rot=(0, 0, -s * 42))
    lampe(0.36)


def eingang_berry_gatherer():
    vorbau("M_Holz", K, rund=True, fuss="M_Holz")
    for s in (-1, 1):                                                   # Ranken an den Pfosten und ueber der Tuer
        for i in range(5):
            y = 0.06 + 0.14 * i
            lathe([(0, -0.055), (0.062, -0.015), (0.055, 0.035), (0, 0.06)], (s * (BR + 0.015 * (-1) ** i), y, 0.01), "M_Busch", 7, wobble=0.14)
            ball(0.020, (s * (BR + 0.02), y - 0.02, 0.065), ("M_Rot", "M_Blau")[i % 2], n=6)
    for i in range(6):
        x = -0.32 + 0.128 * i
        lathe([(0, -0.055), (0.066, -0.015), (0.058, 0.035), (0, 0.06)], (x, HOCH + 0.02 - 0.02 * (i % 2), 0.015), "M_Busch", 7, wobble=0.14)
        ball(0.020, (x + 0.03, HOCH - 0.03, 0.07), ("M_Rot", "M_Blau")[i % 2], n=6)


def eingang_research_hut():
    """Rundes Tuermchen wie der grosse Turm."""
    front(BR - 0.02, HOCH + 0.04, -0.10, -0.03, "M_Wand")
    seiten("M_Wand")
    fundament()
    stock()
    for s in (-1, 1):
        rod(0.075, HOCH + 0.06, (s * (BR - 0.02), HOCH / 2 + 0.02, -0.07), "M_Wand", "y", 10, 0.01)
        for y in (0.12, HOCH + 0.01):
            rod(0.088, 0.05, (s * (BR - 0.02), y, -0.07), "M_Balken", "y", 10, 0.008)
    box((2 * BR + 0.08, 0.07, 0.10), (0, HOCH + 0.05, -0.06), "M_Balken", 0.02, 1)
    # Halbtonne als Dach, blau wie die Kuppel
    n = 12
    r = BR + 0.10
    pts = [(r * math.cos(math.pi * i / n), HOCH + 0.06 + 0.36 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    vs = [(x, y, z) for z in (0.05, -TIEF) for x, y in pts]
    finish(mesh("Tonne", vs, [tuple(range(n + 1)), tuple(range(2 * n + 1, n, -1))] + [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)] + [(0, n, 2 * n + 1, n + 1)]), 0.012, 1, V, 50.0)
    rod(0.10, 0.03, (0, HOCH + 0.22, 0.06), "M_Gelb", "z", 14, 0.006)   # Sonne und Mond
    ball(0.030, (0.17, HOCH + 0.17, 0.06), "M_Creme", 0.8, 8)
    ball(0.022, (-0.18, HOCH + 0.16, 0.06), "M_Creme", 0.8, 8)
    lampe(0.37)


def felseingang(felsart, gross_=1.0):
    """Tuer im Fels: Bloecke links, rechts und darueber."""
    random.seed(7)
    front(BR - 0.02, HOCH, -0.16, -0.09, "M_Fels")
    for s in (-1, 1):
        for y, z, r in ((0.02, -0.16, 0.20), (0.30, -0.20, 0.19), (0.04, -0.50, 0.24), (0.34, -0.54, 0.23), (0.10, -0.78, 0.22)):
            fels(s * (BR + 0.06 + r * 0.25), y, z, r * gross_, felsart, 1.0)
    for x, y, z, r in ((-0.22, 0.60, -0.24, 0.20), (0.20, 0.62, -0.24, 0.21), (0.0, 0.68, -0.34, 0.24), (-0.12, 0.56, -0.62, 0.30), (0.16, 0.54, -0.66, 0.29)):
        fels(x, y, z, r * gross_, felsart, 0.85)


def eingang_quarry():
    felseingang("M_Fels")
    # Gewoelbe aus behauenen Steinen
    stock("M_Stein")
    for i in range(7):
        a = math.pi * (i + 0.5) / 7
        box((0.125, 0.13, 0.13), (0.335 * math.cos(a), TUER_H + 0.335 * math.sin(a), -0.055), "M_Stein" if i != 3 else "M_Platte", 0.02, 1, rot=(0, 0, math.degrees(a) - 90))
    for s in (-1, 1):
        for i in range(3):
            box((0.13, 0.115, 0.13), (s * 0.335, 0.06 + 0.12 * i, -0.055), "M_Stein", 0.02, 1)
    lampe(0.46, 0.34)


def eingang_quarry_adv():
    eingang_quarry()
    gross((0, 0, -0.10), 90, lambda: roof(R, 0.42, 0.52, 0.80, 1.10, 2, thick=0.07, sag=0.0, spalten=2), 1.0)
    for s in (-1, 1):
        rod(0.040, 0.86, (s * 0.46, 0.43, 0.02), "M_Balken", "y", 8, 0.008)


def eingang_iron_mine():
    felseingang("M_Fels")
    stock("M_Dunkel")
    for s in (-1, 1):                                                   # Stollenholz wie am alten Mundloch
        box((0.11, 0.84, 0.13), (s * 0.375, 0.41, -0.05), "M_Balken", 0.03, 1, rot=(0, 0, s * 4))
        ball(0.055, (s * 0.52, 0.36, -0.02), "M_Erz", 0.9, 8)
        ball(0.040, (s * 0.50, 0.62, -0.10), "M_Erz", 0.9, 8)
        box((0.028, 0.02, 0.34), (s * 0.13, 0.008, 0.17), "M_Metall", 0.004, 1)       # Gleis
    for z in (0.08, 0.24):
        box((0.42, 0.02, 0.06), (0, 0.002, z), "M_Holz", 0.006, 1)
    box((0.96, 0.13, 0.15), (0, 0.84, -0.04), "M_Balken", 0.03, 1)
    gross((0, 0, -0.10), 90, lambda: roof(R, 0.42, 0.54, 0.88, 1.18, 2, thick=0.07, sag=0.0, spalten=2), 1.0)
    lampe(0.30, 0.50, 0.03)


def eingang_workshop():
    vorbau("M_Holz", B, rund=True)
    amboss()


def amboss():
    box((0.16, 0.045, 0.03), (0, 0.90, 0.0), "M_Metall", 0.01, 1)
    box((0.06, 0.05, 0.03), (0, 0.86, 0.0), "M_Metall", 0.006, 1)
    box((0.11, 0.025, 0.03), (0, 0.83, 0.0), "M_Metall", 0.006, 1)


def eingang_workshop_adv():
    vorbau("M_Wand", B)
    amboss()
    for s in (-1, 1):
        box((0.05, 0.32, 0.05), (s * 0.20, 0.82, -0.02), "M_Balken", 0.012, 1, rot=(0, 0, s * 50))


def eingang_construction_yard_1():
    vorbau("M_Holz", L, rund=True)
    for s in (-1, 1):                                                   # Geruestkreuz
        box((0.035, 0.34, 0.035), (s * 0.10, 0.85, 0.0), "M_Hellholz", 0.008, 1, rot=(0, 0, s * 52))
    lathe([(0.075, 0.86), (0.068, 0.87), (0.055, 0.91), (0.025, 0.935), (0, 0.94)], (0, 0, 0.03), "M_Gelb", 12)      # Helm


def eingang_construction_yard_1_adv():
    eingang_construction_yard_1()


# ── Dorfzeit ────────────────────────────────────────────────────────────────

def eingang_farmhouse():
    vorbau("M_WandRot", K, "M_WandRot", pfosten="M_Creme")
    for s in (-1, 1):                                                   # Scheunenkreuz und Garben
        box((0.03, 0.30, 0.02), (0, 0.88, -0.01), "M_Creme", 0.006, 1, rot=(0, 0, s * 55))
        lathe([(0.055, 0), (0.028, 0.14), (0.065, 0.27), (0, 0.30)], (s * 0.45, 0, 0.09), "M_Heu", 9, wobble=0.08)
        lathe([(0.036, 0.125), (0.031, 0.14), (0.036, 0.155)], (s * 0.45, 0, 0.09), "M_Rot", 9)


def eingang_hunter_hut():
    eingang_lumberjack()
    for s in (-1, 1):                                                   # Geweih und Pfeile statt der Aexte daneben
        box((0.020, 0.17, 0.020), (s * 0.16, 1.02, 0.04), "M_Creme", 0.006, 1, rot=(0, 0, -s * 35))
        box((0.016, 0.09, 0.016), (s * 0.23, 1.05, 0.04), "M_Creme", 0.005, 1, rot=(0, 0, s * 15))


def eingang_tavern():
    vorbau("M_Wand", W)
    for s in (-1, 1):                                                   # Fachwerk, Krug im Giebel, Fass
        box((0.045, 0.26, 0.04), (s * 0.19, 0.84, -0.015), "M_Balken", 0.01, 1, rot=(0, 0, s * 42))
    lathe([(0.050, 0.82), (0.052, 0.93), (0, 0.93)], (0, 0, 0.02), "M_Gelb", 11)
    ball(0.055, (0, 0.94, 0.02), "M_Creme", 0.5, 9)
    box((0.022, 0.065, 0.02), (0.065, 0.875, 0.02), "M_Gelb", 0.006, 1)
    fass(-0.47, 0, 0.08, 0.075, 0.18)


def eingang_bathhouse():
    vorbau("M_Creme", W, pfosten="M_Stein")
    for x, r in ((-0.09, 0.042), (0.0, 0.055), (0.09, 0.040)):          # Tropfen und Schaum
        lathe([(0, 0), (r, r * 0.8), (r * 0.6, r * 1.8), (0, r * 3)], (x, 0.82, 0.01), "M_Wasser", 10)
    for s in (-1, 1):
        lathe([(0.055, 0), (0.07, 0.10), (0, 0.09)], (s * 0.45, 0, 0.09), "M_Stein", 10)
        busch(s * 0.45, 0.10, 0.09, 0.07, "M_Busch", "M_Bluete")


def eingang_town_hall():
    vorbau("M_Wand", W, pfosten="M_Creme", first=1.18)
    for s in (-1, 1):                                                   # Saeulen wie am grossen Portal
        lathe([(0.085, 0), (0.085, 0.05), (0.058, 0.08), (0.052, HOCH - 0.06), (0.085, HOCH)], (s * (BR + 0.01), 0, 0.05), "M_Creme", 12)
    box((2 * BR + 0.22, 0.07, 0.20), (0, HOCH + 0.03, 0.03), "M_Creme", 0.02, 1)
    rod(0.085, 0.03, (0, 0.90, 0.005), "M_Gelb", "z", 16, 0.006)
    rod(0.062, 0.035, (0, 0.90, 0.006), "M_DachWerk", "z", 14, 0)
    ball(0.028, (0, 0.90, 0.03), "M_Gelb", 0.7, 8)


def eingang_large_storage():
    vorbau("M_Holz", L)
    box((0.17, 0.14, 0.03), (0, 0.87, 0.0), "M_Hellholz", 0.012, 1)     # Kiste als Zeichen
    for s in (-1, 1):
        box((0.018, 0.19, 0.02), (0, 0.87, 0.015), "M_Balken", 0, 1, rot=(0, 0, s * 50))
    kiste(-0.50, 0, 0.09, 0.17, 8)


def eingang_food_store():
    vorbau("M_Wand", K)
    ball(0.070, (0, 0.87, 0.015), "M_Rot", 0.95, 12)                    # Apfel wie auf dem Schild
    box((0.014, 0.05, 0.014), (0, 0.95, 0.015), "M_Balken", 0, 1)
    lathe([(0, 0), (0.024, 0.024), (0, 0.075)], (0.015, 0.945, 0.015), "M_Blatt", 6, rot=(0, 0, -50))
    korb(-0.49, 0, 0.09, 0.085, "M_Gelb")
    korb(0.49, 0, 0.09, 0.085, "M_Blatt")


def eingang_water_tower():
    vorbau("M_Stein", K, "M_Holz")
    lathe([(0, 0), (0.060, 0.05), (0.036, 0.12), (0, 0.19)], (0, 0.80, 0.01), "M_Wasser", 11)
    for s in (-1, 1):                                                   # Rohr rahmt die Tuer
        rod(0.030, 0.62, (s * (BR + 0.09), 0.31, 0.0), "M_DachWerk", "y", 9, 0)
        ball(0.036, (s * (BR + 0.09), 0.62, 0.0), "M_DachWerk", 1.0, 9)
        rod(0.040, 0.03, (s * (BR + 0.09), 0.30, 0.0), "M_Metall", "y", 9, 0)
    rod(0.060, 0.02, (BR + 0.09, 0.45, 0.05), "M_Rot", "z", 12, 0.004)


def eingang_garden_adv():
    """Kleines Glashaus wie das grosse dahinter: Holzrahmen, Waende, Giebel und Dach aus Glas."""
    first, vorn = 1.12, 0.10
    seite = BR - 0.02
    front(BR, HOCH, -0.08, -0.02, "M_Hellholz")
    stock()
    fundament("M_Stein")
    laenge, mitte = TIEF + vorn, (vorn - TIEF) / 2
    for s in (-1, 1):
        box((0.09, HOCH + 0.02, 0.09), (s * BR, HOCH / 2, -0.04), "M_Hellholz", 0.02, 1)
        box((0.022, HOCH - 0.16, TIEF - 0.12), (s * seite, 0.13 + (HOCH - 0.16) / 2, -TIEF / 2 - 0.02), "M_Glas", 0, 1)
        box((0.05, HOCH - 0.10, 0.05), (s * seite, 0.10 + (HOCH - 0.10) / 2, -TIEF / 2), "M_Hellholz", 0.01, 1)
        box((0.075, 0.07, laenge), (s * (BR + 0.01), HOCH + 0.01, mitte), "M_Hellholz", 0.016, 1)      # Traufbalken
        w = math.degrees(math.atan2(first - HOCH, BR + 0.05))
        l = math.hypot(first - HOCH, BR + 0.05)
        box((l, 0.022, laenge - 0.03), (s * (BR + 0.05) / 2, (first + HOCH) / 2 + 0.03, mitte), "M_Glas", 0, 1, rot=(0, 0, -s * w))
        for z in (vorn - 0.03, mitte, 0.03 - TIEF):                     # Sparren
            box((l + 0.05, 0.055, 0.05), (s * (BR + 0.05) / 2, (first + HOCH) / 2 + 0.035, z), "M_Hellholz", 0.012, 1, rot=(0, 0, -s * w))
    box((2 * BR + 0.10, 0.08, 0.08), (0, HOCH + 0.01, -0.03), "M_Hellholz", 0.02, 1)
    box((0.09, 0.08, laenge + 0.02), (0, first + 0.05, mitte), "M_Hellholz", 0.02, 1)
    finish(mesh("Giebelglas", [(-BR, HOCH + 0.04, -0.035), (BR, HOCH + 0.04, -0.035), (0, first + 0.01, -0.035), (-BR, HOCH + 0.04, -0.05), (BR, HOCH + 0.04, -0.05), (0, first + 0.01, -0.05)], [(0, 1, 2), (3, 5, 4)]), 0, 1, "M_Glas")
    lampe()
    for s in (-1, 1):
        for i in range(4):
            lathe([(0, -0.05), (0.058, -0.015), (0.050, 0.035), (0, 0.055)], (s * (BR + 0.02 * (-1) ** i), 0.08 + 0.17 * i, 0.01), "M_Blatt", 7, wobble=0.14)
            ball(0.024, (s * (BR + 0.02), 0.07 + 0.17 * i, 0.065), ("M_Bluete", "M_Creme")[i % 2], 0.7, 7)
    for i in range(5):                                                  # Blume im Giebel
        ball(0.036, (0.050 * math.cos(i * 1.257), 0.88 + 0.050 * math.sin(i * 1.257), 0.01), "M_Bluete", 0.8, 8)
    ball(0.030, (0, 0.88, 0.03), "M_Gelb", 0.8, 8)


def eingang_expedition_camp():
    """Zelteingang: schraege Bahnen, blau-weiss gestreift."""
    front(BR - 0.04, HOCH, -0.12, -0.05, "M_Creme")
    seiten("M_Creme")
    stock()
    k = 1.18
    w = math.degrees(math.atan2(k - 0.02, BR + 0.22))
    l = math.hypot(k - 0.02, BR + 0.22)
    for s in (-1, 1):
        for i in range(5):
            z = 0.06 - (TIEF + 0.06) * (i + 0.5) / 5
            box((l + 0.06, 0.035, (TIEF + 0.06) / 5 + 0.004), (s * (BR + 0.22) / 2, k / 2 + 0.03, z), ("M_Blau", "M_Creme")[i % 2], 0.01, 1, rot=(0, 0, -s * w))
        rod(0.022, 0.10, (s * (BR + 0.26), 0.03, 0.02), "M_Balken", "y", 6, 0)
    gross((0, 0, -0.045), 90, lambda: gable(0.04, 2 * BR - 0.24, HOCH, 1.12, 0, "M_Creme"), 1.0)
    rod(0.024, TIEF + 0.16, (0, k + 0.05, -TIEF / 2 + 0.05), "M_Balken", "z", 7, 0)
    rod(0.075, 0.02, (0, 0.88, 0.0), "M_Gelb", "z", 14, 0.004)          # Kompass
    for a in (0, 90):
        box((0.024, 0.13, 0.02), (0, 0.88, 0.012), "M_Rot" if a == 0 else "M_Dunkel", 0.004, 1, rot=(0, 0, a + 20))
    lampe(0.30, 0.42, 0.03)


def eingang_construction_yard_2():
    vorbau("M_Wand", L)
    for s in (-1, 1):
        box((0.035, 0.34, 0.035), (s * 0.10, 0.85, 0.0), "M_Hellholz", 0.008, 1, rot=(0, 0, s * 52))
    lathe([(0.075, 0.86), (0.068, 0.87), (0.055, 0.91), (0.025, 0.935), (0, 0.94)], (0, 0, 0.03), "M_Rot", 12)
    for i in range(3):
        box((0.13, 0.055, 0.08), (0.50 + 0.02 * (i % 2), 0.028 + 0.057 * i, 0.08), "M_Ziegel", 0.008, 1)


def eingang_district_gate():
    vorbau("M_Stein", V, "M_Stein", pfosten="M_Stein")
    lathe([(0.10, 0), (0.10, 0.02), (0.03, 0.04), (0, 0.04)], (0, 0.88, -0.01), "M_Blau", 14, rot=(90, 0, 0))
    box((0.17, 0.028, 0.02), (0, 0.88, 0.03), "M_Gelb", 0.004, 1)
    box((0.028, 0.17, 0.02), (0, 0.88, 0.03), "M_Gelb", 0.004, 1)
    for s in (-1, 1):                                                   # Banner neben der Tuer
        box((0.10, 0.30, 0.012), (s * BR, 0.44, 0.015), "M_Blau", 0.004, 1)
        ball(0.026, (s * BR, 0.47, 0.025), "M_Gelb", 0.8, 8)


# ── Eisen- und Eisenbahnzeit ────────────────────────────────────────────────

def schienen():
    for s in (-1, 1):
        box((0.028, 0.02, 0.34), (s * 0.13, 0.008, 0.17), "M_Metall", 0.004, 1)
    for z in (0.08, 0.24):
        box((0.42, 0.02, 0.06), (0, 0.002, z), "M_Holz", 0.006, 1)


def eingang_coal_mine():
    felseingang("M_FelsDunkel")
    stock("M_Dunkel")
    schienen()
    for s in (-1, 1):
        box((0.11, 0.84, 0.13), (s * 0.375, 0.41, -0.05), "M_Balken", 0.03, 1, rot=(0, 0, s * 4))
        fels(s * 0.52, 0.0, 0.02, 0.10, "M_Kohle", 0.8, 9)
        fels(s * 0.60, 0.0, -0.10, 0.08, "M_Kohle", 0.8, 9)
        fels(s * 0.50, 0.55, -0.10, 0.07, "M_Kohle", 0.9, 9)
    box((0.96, 0.13, 0.15), (0, 0.84, -0.04), "M_Balken", 0.03, 1)
    gross((0, 0, -0.10), 90, lambda: roof(R, 0.42, 0.54, 0.88, 1.18, 2, thick=0.07, sag=0.0, spalten=2), 1.0)
    for s in (-1, 1):                                                   # Schlaegel und Eisen
        box((0.020, 0.24, 0.018), (0, 0.98, 0.10), "M_Hellholz", 0.004, 1, rot=(0, 0, s * 45))
        box((0.10, 0.045, 0.030), (s * 0.075, 1.055, 0.105), "M_Metall", 0.006, 1, rot=(0, 0, -s * 45))
    lampe(0.30, 0.50, 0.03)


def ziegelbau(dach, zeichen_):
    vorbau("M_Ziegel", dach, "M_Ziegel", pfosten="M_Stein")
    for i in range(7):                                                  # gemauerter Bogen um die Tuer
        a = math.pi * (i + 0.5) / 7
        box((0.085, 0.10, 0.05), (0.345 * math.cos(a) * 0.98, TUER_H + 0.315 * math.sin(a), -0.012), "M_Stein" if i % 2 else "M_Platte", 0.012, 1, rot=(0, 0, math.degrees(a) - 90))
    zeichen_()


def eingang_smelter():
    def z():                                                            # Flamme ueber einem Barren
        box((0.20, 0.045, 0.03), (0, 0.80, 0.0), "M_Metall", 0.008, 1, top=0.8)
        lathe([(0, 0.83), (0.048, 0.86), (0.032, 0.92), (0, 0.99)], (0, 0, 0.0), "M_Glut", 9)
    ziegelbau(B, z)


def eingang_blast_furnace():
    def z():
        lathe([(0.075, 0.77), (0.055, 0.86), (0.045, 0.93), (0.055, 0.945), (0, 0.945)], (0, 0, 0.0), "M_Dunkel", 12)
        lathe([(0, 0.94), (0.035, 0.955), (0.022, 1.0), (0, 1.04)], (0, 0, 0.0), "M_Glut", 8)
    ziegelbau(B, z)
    for s in (-1, 1):                                                   # Eisenbaender wie am Ofen
        for y in (0.20, 0.52):
            box((0.02, 0.045, TIEF - 0.10), (s * (BR + 0.012), y, -TIEF / 2 - 0.02), "M_Dunkel", 0.004, 1)


def eingang_machine_factory():
    def z():
        rod(0.075, 0.025, (0, 0.88, 0.0), "M_Gelb", "z", 16, 0.004)
        for i in range(9):
            a = math.tau * i / 9
            box((0.038, 0.034, 0.024), (0.082 * math.cos(a), 0.88 + 0.082 * math.sin(a), 0.0), "M_Gelb", 0.004, 1, rot=(0, 0, math.degrees(a)))
        rod(0.024, 0.035, (0, 0.88, 0.004), "M_Dunkel", "z", 9, 0)
    ziegelbau(B, z)


def eingang_dynamite_workshop():
    vorbau("M_Fels", B, "M_Holz")
    for k, m, d in ((1.0, "M_Dunkel", 0.012), (0.80, "M_Gelb", 0.020)):  # Warndreieck
        finish(mesh("Warn", [(a * k, 0.875 + b * k, c) for c in (-0.01, d) for a, b in ((-0.125, -0.085), (0.125, -0.085), (0, 0.125))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0, 1, m)
    lathe([(0, 0.82), (0.026, 0.845), (0.016, 0.885), (0, 0.93)], (0, 0, 0.022), "M_Rot", 8)
    for i in range(3):                                                  # Pulverfaesser neben der Tuer
        fass(0.52, 0.0, -0.10 - 0.24 * i, 0.10, 0.24, "M_Rot")


def tuerblatt(m, beschlag="M_Dunkel", bretter=False):
    x = TUER_R
    bogen(x, 0.008, 0.025, TUER_R, TUER_H - 0.008, 0.045, m)
    for i in (-1, 0, 1):
        for z in (0.050, 0.000):
            box((0.012, 0.44 if i else 0.52, 0.01), (x + i * 0.115, 0.27, z), beschlag, 0, 1)
    for y in (0.12, 0.38):
        for z in (0.054, -0.004):
            box((0.30 if not bretter else 0.42, 0.035, 0.012), (x - (0.06 if not bretter else 0.0), y, z), beschlag, 0.004, 1)
    for z in (0.072, -0.022):
        ball(0.026, (x + 0.155, 0.27, z), "M_Gelb", n=8)


def blatt_blau():
    tuerblatt("M_Blau")


def blatt_rot():
    tuerblatt("M_WandRot")


def blatt_holz():
    tuerblatt("M_Hellholz", "M_Balken")


def blatt_eisen():
    tuerblatt("M_Holz", "M_Dunkel", True)


def blumenkasten(s, m="M_Bluete"):
    """Kuebel neben der Tuer"""
    box((0.17, 0.12, 0.13), (s * 0.49, 0.06, 0.07), "M_Holz", 0.02, 1)
    for i in range(4):
        ball(0.042, (s * 0.49 + 0.045 * (-1) ** i, 0.145 + 0.02 * (i // 2), 0.045 + 0.05 * (i // 2)), (m, "M_Blatt")[i % 2], 0.9, 7)


def eingang_house():
    vorbau("M_Wand", W)
    blumenkasten(-1)
    ball(0.034, (-0.030, 0.895, 0.015), "M_Rot", 0.9, 9)                # Herz im Giebel
    ball(0.034, (0.030, 0.895, 0.015), "M_Rot", 0.9, 9)
    lathe([(0, -0.075), (0.050, -0.012), (0, 0.0)], (0, 0.895, 0.015), "M_Rot", 9)


def eingang_house_adv():
    vorbau("M_Creme", W)
    blumenkasten(-1)
    blumenkasten(1, "M_Gelb")
    rod(0.062, 0.03, (0, 0.89, 0.005), "M_Hellholz", "z", 15, 0.006)    # rundes Fensterchen
    rod(0.046, 0.036, (0, 0.89, 0.006), "M_Fenster", "z", 13, 0)
    for r in (0, 90):
        box((0.012, 0.095, 0.01), (0, 0.89, 0.028), "M_Hellholz", 0, 1, rot=(0, 0, r))


def eingang_storage():
    vorbau("M_Holz", L)
    for i, x in enumerate((-0.045, 0.045)):                             # zwei Saecke als Zeichen
        lathe([(0.030, 0), (0.044, 0.035), (0.030, 0.075), (0.012, 0.085), (0.022, 0.105), (0, 0.105)], (x, 0.82, 0.02), "M_Sack", 10)
    sack(-0.49, 0, 0.08, 0.11)


def eingang_storage_adv():
    vorbau("M_Creme", L)
    fass(-0.49, 0, 0.08, 0.075, 0.18)
    box((0.11, 0.10, 0.03), (0, 0.86, 0.0), "M_Hellholz", 0.010, 1)
    box((0.08, 0.07, 0.03), (0.01, 0.945, 0.0), "M_Holz", 0.010, 1)


def eingang_warehouse():
    ziegelbau(L, lambda: (box((0.17, 0.14, 0.03), (0, 0.88, 0.0), "M_Hellholz", 0.012, 1), box((0.18, 0.025, 0.036), (0, 0.88, 0.0), "M_Rot", 0, 1), box((0.025, 0.15, 0.036), (0, 0.88, 0.0), "M_Rot", 0, 1)))
    kiste(-0.50, 0, 0.09, 0.17, 10)
    kiste(-0.49, 0.17, 0.09, 0.12, -14)


def eingang_forester():
    vorbau("M_Wand", R)
    for i in range(3):                                                  # Tanne im Giebel
        lathe([(0.072 - 0.014 * i, 0), (0, 0.080)], (0, 0.82 + 0.048 * i, 0.02), "M_Busch", 7)
    for s in (-1, 1):
        lathe([(0.055, 0), (0.070, 0.09), (0, 0.085)], (s * 0.49, 0, 0.08), "M_Ton", 11)
        for i in range(3):
            lathe([(0.085 - 0.018 * i, 0), (0, 0.10)], (s * 0.49, 0.10 + 0.06 * i, 0.08), "M_Busch", 8)


def eingang_baum():
    """Tuer im Frettchenbaum: ein Hoehleneingang zwischen Wurzeln, oben Moos."""
    from gen_baum import rohr                                           # bringt auch die Farben des Baums mit
    front(BR - 0.05, HOCH - 0.04, -0.12, -0.05, "M_Rinde")
    for k, (z, q) in enumerate(((-0.05, 0.085), (-0.22, 0.10), (-0.40, 0.11), (-0.58, 0.12), (-0.76, 0.12))):
        w = [math.pi * i / 10 for i in range(11)]
        b, h = BR - 0.04 + 0.02 * k, HOCH - TUER_R - 0.02 + 0.03 * k
        rohr([(b + 0.09, -0.04, z + 0.06)] + [(b * math.cos(a), h * 0.62 + (h * 0.62) * math.sin(a), z) for a in w] + [(-b - 0.09, -0.04, z + 0.06)], [q * 1.15] + [q] * 11 + [q * 1.15], "M_Rinde", 9)
    stock()
    for x, y, q in ((-0.20, 0.70, 0.10), (0.02, 0.76, 0.12), (0.22, 0.69, 0.09)):
        ball(q, (x, y, -0.16), "M_Busch", 0.55, 9)
    for x, m in ((-0.27, "M_Bluete"), (0.12, "M_Gelb"), (0.29, "M_Creme")):
        ball(0.022, (x, 0.755, -0.10), m, n=7)
    lampe(0.36, 0.34, 0.05)


def eingang_station():
    vorbau("M_Wand", V)
    rod(0.088, 0.03, (0, 0.90, 0.005), "M_Dunkel", "z", 18, 0.006)      # Bahnhofsuhr
    rod(0.072, 0.036, (0, 0.90, 0.006), "M_Creme", "z", 16, 0)
    box((0.010, 0.050, 0.008), (0, 0.920, 0.028), "M_Dunkel", 0, 1)
    box((0.036, 0.010, 0.008), (0.014, 0.90, 0.028), "M_Dunkel", 0, 1)
    box((0.20, 0.12, 0.10), (-0.49, 0.06, 0.07), "M_DachRoh", 0.02, 1)  # Koffer
    box((0.035, 0.125, 0.105), (-0.54, 0.06, 0.07), "M_Balken", 0.004, 1)
    box((0.035, 0.125, 0.105), (-0.44, 0.06, 0.07), "M_Balken", 0.004, 1)


def eingang_depot():
    vorbau("M_Wand", V)
    zahnrad(0, 0.89, 0.01, 0.075, m="M_Blau", zaehne=8, dicke=0.03)
    for s in (-1, 1):
        rod(0.070, 0.035, (s * 0.50, 0.075, 0.05), "M_Rot", "z", 15, 0.006)
        rod(0.024, 0.05, (s * 0.50, 0.075, 0.05), "M_Dunkel", "z", 9, 0.004)


def eingang_observatory():
    vorbau("M_Holz", V)
    for r in (0, 45):                                                   # Stern
        box((0.085, 0.085, 0.025), (0, 0.89, 0.01), "M_Gelb", 0.006, 1, rot=(0, 0, r))
    lathe([(0.030, -0.13), (0.034, 0.02), (0.045, 0.03), (0.045, 0.11), (0, 0.11)], (-0.49, 0.30, 0.06), "M_Gelb", 11, rot=(58, 28, 0))
    for a in (0, 120, 240):
        rod(0.010, 0.27, (-0.49 + 0.04 * math.cos(math.radians(a)), 0.13, 0.06 + 0.04 * math.sin(math.radians(a))), "M_Balken", "y", 6, 0)


def eingang_engineers_guild():
    vorbau("M_Wand", L)
    zahnrad(-0.035, 0.875, 0.01, 0.062, m="M_Gelb", zaehne=8, dicke=0.03)
    zahnrad(0.058, 0.925, 0.01, 0.042, m="M_Metall", zaehne=7, dicke=0.03)
    lathe([(0.055, 0), (0.060, 0.15), (0.050, 0.15), (0, 0.13)], (-0.49, 0, 0.07), "M_Holz", 11)      # Planrollen im Eimer
    for i in range(3):
        rod(0.016, 0.24, (-0.49 + 0.022 * (i - 1), 0.21 + 0.02 * i, 0.07 + 0.015 * (-1) ** i), ("M_Creme", "M_Blau", "M_Creme")[i], "y", 8, 0)


def eingang_construction_office():
    vorbau("M_Wand", L)
    box((0.20, 0.14, 0.025), (0, 0.885, 0.005), "M_Blau", 0.008, 1)     # Bauplan
    box((0.075, 0.055, 0.03), (0, 0.868, 0.006), "M_Creme", 0, 1)
    for s in (-1, 1):
        box((0.062, 0.010, 0.03), (s * 0.022, 0.912, 0.006), "M_Creme", 0, 1, rot=(0, 0, -s * 38))
    blumenkasten(-1)


def eingang_theater():
    vorbau("M_WandRot", W, pfosten="M_Gelb", first=1.18)
    for i in range(5):                                                  # Samtbogen
        lathe([(0.045, -0.055), (0.060, 0.0), (0.048, 0.045)], (-0.22 + 0.11 * i, HOCH + 0.01, 0.055), "M_Rot", 8)
    for s, m in ((-1, "M_Creme"), (1, "M_Gelb")):
        lathe([(0, -0.015), (0.058, -0.010), (0.054, 0.014), (0, 0.022)], (s * 0.062, 0.90, 0.015), m, 13, rot=(90, 0, 0))
        for q in (-1, 1):
            ball(0.011, (s * 0.062 + q * 0.021, 0.912, 0.036), "M_Dunkel", n=6)
        box((0.040, 0.010, 0.010), (s * 0.062, 0.876, 0.036), "M_Dunkel", 0.002, 1)
    for s in (-1, 1):
        rod(0.022, 0.30, (s * 0.50, 0.15, 0.10), "M_Gelb", "y", 9, 0.004)
        ball(0.034, (s * 0.50, 0.32, 0.10), "M_Gelb", 1.0, 9)


def eingang_nursery():
    vorbau("M_WandRosa", W, pfosten="M_Creme")
    for i, m in enumerate(("M_Rot", "M_Gelb", "M_Blau")):               # Kloetze
        box((0.085, 0.085, 0.085), (-0.49 + 0.012 * (-1) ** i, 0.043 + 0.086 * i, 0.08), m, 0.012, 1, rot=(0, 14 * i, 0))
    ball(0.075, (0.49, 0.075, 0.08), "M_Bluete", 1.0, 13)
    ball(0.058, (0, 0.885, 0.0), "M_DachRoh", 0.9, 12)                  # Teddy im Giebel
    for q in (-1, 1):
        ball(0.022, (q * 0.044, 0.930, 0.0), "M_DachRoh", 0.9, 8)
        ball(0.008, (q * 0.020, 0.895, 0.052), "M_Dunkel", n=6)
    ball(0.022, (0, 0.872, 0.046), "M_Creme", 0.8, 8)


def blatt_lila():
    tuerblatt("M_DachLager")


NAMEN = [n for n in list(globals()) if n.startswith(("eingang_", "blatt_"))]
gi.KLEIN = list(gi.KLEIN) + NAMEN

if __name__ == "__main__":
    gi.bauen((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or NAMEN, globals())
