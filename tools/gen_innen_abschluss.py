# Baut die letzten Innenraeume (Wohnhaeuser, Lager, Foersterei, Bahn, Bueros, Theater, Kinderstube) und die Gegenstaende ihrer Minispiele (v16.29).
#   blender --background --python tools/gen_innen_abschluss.py -- [name ...]      ohne Namen: alle
# Huelle und Einrichtung stehen in den anderen gen_innen*.py. "requisiten_abschluss" = Teile fuer game/work/ (WorkGame.teil()).
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_innen as gi  # noqa: E402
import gen_gebaeude as gb  # noqa: E402
import gen_innen_siedler as gs  # noqa: E402
import gen_innen_dorf as gd  # noqa: E402
import gen_innen_eisen as ge  # noqa: E402
from gen_innen import an_wand, anker, bank, becher, besen, bild, boden, geschirr, gross, haengelampe, hocker, huelle, innenfenster, kol, kraeuter, stange, steinboden, teppich, werkbank, werkzeugwand  # noqa: E402
from gen_innen_siedler import arbeit, blumentopf, buch, fensterreihe, glas, kamin, platz, regal, sims, tisch, weg  # noqa: E402
from gen_innen_dorf import hochregal, lagerware, packplatz, standuhr, stempel, ware, wimpelkette  # noqa: E402
from gen_gebaeude import busch, dreh, fass, kiste, korb, laterne, runde, sack, schieb, schwing, tanne  # noqa: E402
from gen_modelle import ball, finish, lathe, mesh, rod  # noqa: E402

box = gs.box
tau = math.tau
RINGE = ("M_Rot", "M_Blau", "M_Gelb")                                   # Farben der drei Gleise, wie in game/work/ShuntGame.gd


def zwischen(r, a, b, m, seiten=7):
    """Runder Stab von Punkt a nach Punkt b"""
    va, vb = Vector(gb.g(a)), Vector(gb.g(b))
    d = vb - va
    o = rod(r, d.length, (0, 0, 0), m, "y", seiten, 0)
    bpy.context.view_layer.update()
    o.matrix_world = Matrix.Translation((va + vb) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ o.matrix_world
    return o


# ── Moebel, die mehrere Raeume brauchen ─────────────────────────────────────

def bett(x, z, grad=0, m="M_Rot", y=0.0, kind=False):
    """Bett, Kopfende bei -z"""
    l, b = (1.05, 0.62) if kind else (1.45, 0.85)
    def f():
        for s in (-1, 1):
            box((b + 0.10, (0.62 if s < 0 else 0.42), 0.08), (0, y + (0.31 if s < 0 else 0.21), s * l / 2), "M_Holz", 0.03)
            box((0.07, 0.14, l), (s * b / 2, y + 0.20, 0), "M_Holz", 0.02)
        box((b - 0.06, 0.14, l - 0.08), (0, y + 0.25, 0), "M_Creme", 0.04)
        box((b + 0.02, 0.12, l * 0.62), (0, y + 0.32, l * 0.17), m, 0.05, teilen=2)
        box((b + 0.03, 0.05, 0.14), (0, y + 0.375, -l * 0.11), "M_Creme", 0.02)
        ball(0.17, (0, y + 0.37, -l * 0.34), "M_Creme", 0.45, 12)
    gross((x, 0, z), grad, f, 1.0)
    if y == 0.0:
        quer = abs(math.sin(math.radians(grad))) > 0.7
        kol((x, 0.25, z), (l if quer else b + 0.1, 0.5, b + 0.1 if quer else l))


def sessel(x, z, grad=0, m="M_DachWerk"):
    """Blick nach +z"""
    def f():
        box((0.62, 0.20, 0.56), (0, 0.18, 0.02), m, 0.07)
        box((0.66, 0.66, 0.18), (0, 0.42, -0.25), m, 0.08, rot=(-10, 0, 0))
        for s in (-1, 1):
            box((0.15, 0.34, 0.58), (s * 0.33, 0.25, 0.02), m, 0.06)
            rod(0.03, 0.10, (s * 0.26, 0.05, 0.22), "M_Balken", "y", 7, 0)
        ball(0.13, (0.10, 0.36, -0.08), "M_Gelb", 0.6, 11)
    gross((x, 0, z), grad, f, 1.0)
    kol((x, 0.3, z), (0.75, 0.6, 0.7))


def kommode(b=1.1, h=0.62, m="M_Holz", laden=3):
    """An der Wand, Blick nach +z"""
    box((b, h, 0.40), (0, h / 2, 0.22), m, 0.03)
    box((b + 0.08, 0.05, 0.46), (0, h + 0.02, 0.22), "M_Hellholz", 0.015)
    for i in range(laden):
        y = 0.10 + (h - 0.12) * (i + 0.5) / laden
        box((b - 0.12, (h - 0.12) / laden - 0.04, 0.03), (0, y, 0.425), "M_Hellholz", 0.012)
        for s in (-1, 1):
            ball(0.024, (s * b * 0.25, y, 0.45), "M_Gelb", n=7)


def plan(x, y, z, b=0.9, t=0.62, grad=0, art=0):
    """Blauer Bauplan, liegt flach"""
    def f():
        box((b, 0.008, t), (0, 0.004, 0), "M_Blau", 0.002)
        for q in (-1, 1):
            box((b - 0.08, 0.004, 0.010), (0, 0.009, q * (t / 2 - 0.04)), "M_Creme", 0)
            box((0.010, 0.004, t - 0.08), (q * (b / 2 - 0.04), 0.009, 0), "M_Creme", 0)
        if art == 0:                                                    # Haus
            box((b * 0.36, 0.004, 0.012), (0, 0.009, t * 0.24), "M_Creme", 0)
            for q in (-1, 1):
                box((0.012, 0.004, t * 0.32), (q * b * 0.18, 0.009, t * 0.08), "M_Creme", 0)
                box((b * 0.25, 0.004, 0.012), (q * b * 0.09, 0.009, -t * 0.17), "M_Creme", 0, rot=(0, -q * 38, 0))
        else:                                                           # Zahnraeder und Masse
            for px, r in ((-b * 0.16, 0.13), (b * 0.14, 0.09)):
                for i in range(16):
                    a = i * tau / 16
                    box((r * 0.42, 0.004, 0.012), (px + r * math.cos(a), 0.009, r * math.sin(a)), "M_Creme", 0, rot=(0, 90 - math.degrees(a), 0))
    gross((x, y, z), grad, f, 1.0)


def planwand(b=1.5, h=0.95, y=1.55, art=0):
    """Plan haengt an der Wand, Blick nach +z"""
    box((b + 0.14, h + 0.14, 0.05), (0, y, 0.03), "M_Holz", 0.02)
    gross((0, y, 0.06), 0, lambda: gd.hoch(lambda: plan(0, 0, 0, b, h, 0, art)), 1.0)
    for q in (-1, 1):
        ball(0.022, (q * (b / 2 - 0.06), y + h / 2 - 0.05, 0.08), "M_Rot", n=7)


def rolle(f, x, y, z):
    """Fuellt ein Regal mit Planrollen"""
    for i, (a, c) in enumerate(((0.05, 0.05), (0.15, 0.05), (0.10, 0.135))):
        rod(0.045, 0.30, (x + a, y + c, z), ("M_Creme", "M_Blau", "M_Creme")[(i + f) % 3], "z", 10, 0)
    return 0.26


def spielzeug(f, x, y, z):
    k = random.randrange(5)
    if k == 0:
        for i in range(3):
            box((0.12, 0.12, 0.12), (x + 0.07 + 0.02 * (i % 2), y + 0.06 + 0.12 * i, z), ("M_Rot", "M_Gelb", "M_Blau")[(i + f) % 3], 0.02, rot=(0, 12 * i, 0))
        return 0.22
    if k == 1:
        ball(0.10, (x + 0.10, y + 0.10, z), random.choice(("M_Rot", "M_Blau", "M_Bluete")), 1.0, 12)
        return 0.24
    if k == 2:
        teddy(x + 0.13, y, z, 0.62, random.choice(("M_DachRoh", "M_Sack", "M_Creme")))
        return 0.32
    if k == 3:                                                          # Kreisel
        lathe([(0, 0), (0.09, 0.09), (0.02, 0.12), (0.016, 0.19), (0, 0.19)], (x + 0.10, y, z), "M_Bluete", 14)
        return 0.22
    w = 0.0
    for i in range(3):
        w += buch(f, x + w + 0.03, y, z)
    return w + 0.05


def teddy(x, y, z, s=1.0, m="M_DachRoh"):
    def f():
        ball(0.15, (0, 0.14, 0), m, 0.95, 12)
        ball(0.115, (0, 0.34, 0.01), m, 0.95, 12)
        ball(0.055, (0, 0.32, 0.10), "M_Creme", 0.8, 9)
        ball(0.018, (0, 0.335, 0.150), "M_Dunkel", n=6)
        for q in (-1, 1):
            ball(0.045, (q * 0.085, 0.43, 0), m, 1.0, 8)
            ball(0.014, (q * 0.042, 0.365, 0.108), "M_Dunkel", n=6)
            ball(0.060, (q * 0.13, 0.20, 0.06), m, 1.0, 8)
            ball(0.065, (q * 0.09, 0.05, 0.12), m, 0.9, 8)
    gross((x, y, z), 0, f, s)


def setzling(s=1.0):
    lathe([(0.075, 0), (0.10, 0.14), (0.115, 0.14), (0.115, 0.175), (0, 0.16)], (0, 0, 0), "M_Ton", 13)
    gross((0, 0.13, 0), 0, lambda: tanne(0, 0, 0, 0.42 * s), 1.0)


def wagen(m):
    """Kleiner Gueterwagen: Raeder stehen auf y = 0, Laenge 0.30"""
    box((0.30, 0.030, 0.13), (0, 0.055, 0), "M_Balken", 0.006)
    box((0.27, 0.095, 0.12), (0, 0.115, 0), m, 0.012)
    box((0.29, 0.016, 0.135), (0, 0.165, 0), "M_Creme", 0.004)
    for a in (-1, 1):
        for q in (-1, 1):
            rod(0.032, 0.018, (a * 0.09, 0.032, q * 0.055), "M_Dunkel", "z", 12, 0.003)
        rod(0.011, 0.035, (a * 0.165, 0.055, 0), "M_Metall", "x", 7, 0)


def lok(x, y, z, s=1.0, m="M_Blau"):
    """Dampflok, faehrt nach +z"""
    def f():
        box((0.62, 0.10, 2.10), (0, 0.40, 0), "M_Dunkel", 0.02)
        rod(0.34, 1.25, (0, 0.80, 0.32), m, "z", 22, 0.02)
        for q in (-0.22, 0.20, 0.62):
            rod(0.352, 0.05, (0, 0.80, q), "M_Gelb", "z", 22, 0.004)
        rod(0.30, 0.10, (0, 0.80, 0.97), "M_Dunkel", "z", 20, 0.015)
        rod(0.045, 0.05, (0, 0.80, 1.03), "M_Gelb", "z", 10, 0.006)
        lathe([(0.11, 1.10), (0.10, 1.38), (0.17, 1.50), (0.17, 1.54), (0.12, 1.54), (0, 1.46)], (0, 0, 0.72), "M_Dunkel", 16)
        lathe([(0.15, 1.08), (0.15, 1.20), (0.10, 1.28), (0, 1.31)], (0, 0, 0.15), "M_Gelb", 15)
        box((0.80, 0.78, 0.06), (0, 0.80, -0.34), m, 0.02)
        for q in (-1, 1):
            box((0.05, 0.45, 0.72), (q * 0.40, 0.66, -0.68), m, 0.015)
            box((0.05, 0.62, 0.06), (q * 0.40, 1.18, -1.01), m, 0.012)
            box((0.05, 0.62, 0.06), (q * 0.40, 1.18, -0.36), m, 0.012)
            rod(0.10, 0.03, (q * 0.21, 1.25, -0.30), "M_Fenster", "z", 14, 0)
            rod(0.05, 0.04, (q * 0.24, 0.42, 1.06), "M_Metall", "z", 10, 0.006)
        box((1.00, 0.08, 1.02), (0, 1.53, -0.68), "M_Rot", 0.03)
        box((0.66, 0.16, 0.06), (0, 0.40, 1.06), "M_Rot", 0.02)
        rod(0.09, 0.10, (0, 1.24, 1.0), "M_Gelb", "z", 13, 0.01)
        rod(0.07, 0.03, (0, 1.24, 1.06), "M_Scheibe", "z", 13, 0)
        for q in (-1, 1):
            for w, r in ((0.60, 0.21), (0.10, 0.21), (-0.62, 0.21)):
                rod(r, 0.07, (q * 0.34, r, w), "M_Rot", "x", 18, 0.008)
                rod(r * 0.35, 0.10, (q * 0.35, r, w), "M_Dunkel", "x", 11, 0.006)
            box((0.03, 0.05, 1.32), (q * 0.40, 0.24, -0.01), "M_Metall", 0.01)
    gross((x, y, z), 0, f, s)


def gleis(x, z0, z1, spur=0.68, y=0.0):
    n = round((z1 - z0) / 0.42)
    for i in range(n):
        box((spur + 0.42, 0.06, 0.16), (x, y + 0.03, z0 + (z1 - z0) * (i + 0.5) / n), "M_Balken", 0.015)
    for s in (-1, 1):
        box((0.07, 0.07, z1 - z0), (x + s * spur / 2, y + 0.09, (z0 + z1) / 2), "M_Metall", 0.015)


def signal(x, z, h=1.5, rot_=True):
    lathe([(0.12, 0), (0.10, 0.06), (0.035, 0.08), (0.035, h)], (x, 0, z), "M_Dunkel", 11)
    schwing("Signal%d" % (x * 10), (x, h - 0.10, z + 0.05), [box((0.46, 0.09, 0.025), (x + 0.20, h - 0.10, z + 0.05), "M_Rot", 0.01), box((0.07, 0.092, 0.027), (x + 0.34, h - 0.10, z + 0.05), "M_Creme", 0)], "z", 22, 220, -22)
    ball(0.05, (x, h + 0.03, z), "M_Gelb", n=9)


def globus(x, y, z, r=0.26, name="Globus", m="M_Blau"):
    lathe([(r * 0.7, 0), (r * 0.6, 0.05), (0.035, 0.08), (0.03, 0.22)], (x, y, z), "M_Holz", 14)
    yy = y + 0.24 + r
    t = [ball(r, (x, yy, z), m, 1.0, 20)]
    for i in range(7):
        a, b = i * 2.4, math.sin(i * 1.7) * 0.8
        t.append(ball(r * 0.36, (x + r * 0.74 * math.cos(a) * math.cos(b), yy + r * 0.74 * math.sin(b), z + r * 0.74 * math.sin(a) * math.cos(b)), "M_Blatt" if i % 3 else "M_Sack", 0.9, 9))
    runde(name, (x, yy, z), t, "y", 260)
    gs.ring(r + 0.05, x, yy, z, "M_Gelb", 0.022)


# ── Gegenstaende der Minispiele ─────────────────────────────────────────────

def socke(m="M_Rot"):
    """Ringelsocke, liegt flach, Mitte im Ursprung"""
    for i in range(5):
        rod(0.040, 0.026, (-0.05 + 0.024 * i, 0.040, -0.02), m if i % 2 == 0 else "M_Creme", "x", 11, 0.004)
    ball(0.044, (0.064, 0.040, -0.012), m, 0.95, 10)
    rod(0.038, 0.09, (0.070, 0.038, 0.035), m, "z", 11, 0.006)
    ball(0.040, (0.070, 0.038, 0.085), "M_Creme", 0.95, 10)


def huetchen(m="M_DachWerk"):
    """Umgedrehter Becher, Oeffnung unten bei y = 0"""
    lathe([(0.130, 0), (0.140, 0.012), (0.136, 0.034), (0.095, 0.235), (0.080, 0.250), (0, 0.250)], (0, 0, 0), m, 20)
    lathe([(0.128, 0.055), (0.133, 0.058), (0.126, 0.090)], (0, 0, 0), "M_Creme", 20)
    ball(0.030, (0, 0.262, 0), "M_Gelb", 0.9, 9)


def ahornsamen():
    """Fluegelchen eines Ahornsamens, dreht sich um den Kern im Ursprung"""
    ball(0.034, (0, 0, 0), "M_Erde", 0.9, 9)
    p = [(0.02, 0.012), (0.09, 0.050), (0.18, 0.058), (0.23, 0.030), (0.22, 0.0), (0.12, -0.010), (0.02, -0.014)]
    n = len(p)
    vs = [(a, h, c) for h in (0.004, -0.004) for a, c in p]
    finish(mesh("Fluegel", vs, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]), 0, 1, "M_Heu")


def pflanztopf():
    lathe([(0.110, 0), (0.150, 0.20), (0.172, 0.20), (0.172, 0.255), (0.148, 0.255), (0.142, 0.215), (0, 0.215)], (0, 0, 0), "M_Ton", 20)
    lathe([(0.140, 0.216), (0, 0.226)], (0, 0, 0), "M_Erde", 18, wobble=0.02)


def wiege():
    """Schwingt um den Ursprung, der Korb haengt darunter"""
    y = -0.42
    box((0.86, 0.05, 0.42), (0, y - 0.13, 0), "M_Holz", 0.015)
    for s in (-1, 1):
        box((0.90, 0.25, 0.04), (0, y - 0.02, s * 0.235), "M_Hellholz", 0.015, rot=(s * 12, 0, 0))
        box((0.04, 0.36 if s < 0 else 0.27, 0.50), (s * 0.44, y + (0.03 if s < 0 else -0.01), 0), "M_Hellholz", 0.02)
        stange(0.016, 0.42, (s * 0.44, -0.18, 0), "M_Metall", "y", 7, 0)
    box((0.80, 0.12, 0.40), (0, y - 0.05, 0), "M_Creme", 0.04)
    box((0.50, 0.15, 0.42), (0.14, y + 0.03, 0), "M_Blau", 0.06, teilen=2)
    for i in range(3):
        ball(0.028, (0.02 + 0.13 * i, y + 0.115, 0.06 * (-1) ** i), "M_Gelb", 0.35, 8)
    ball(0.11, (-0.27, y + 0.055, 0), "M_Wand", 0.42, 11)


def wiegenbaby():
    """Schlafendes Frettchen, Kopf im Ursprung, Blick nach +x geneigt"""
    ball(0.092, (0, 0.03, 0), "M_Creme", 0.95, 14)
    ball(0.050, (0.055, 0.030, 0.035), "M_Creme", 0.8, 10)
    ball(0.015, (0.092, 0.042, 0.052), "M_Bluete", n=7)
    box((0.09, 0.028, 0.10), (0.022, 0.066, 0.030), "M_DachRoh", 0.012, rot=(0, 30, 0))
    for q in (-1, 1):
        ball(0.030, (-0.042, 0.085, q * 0.062), "M_DachRoh", 0.95, 8)


def wiegengestell():
    """Gestell, Aufhaengung bei y = 0.86"""
    for s in (-1, 1):
        for q in (-1, 1):
            stange(0.030, 0.92, (s * 0.54, 0.43, q * 0.155), "M_Balken", "y", 9, 0, rot=(q * 19, 0, 0))
        rod(0.045, 0.08, (s * 0.54, 0.86, 0), "M_Gelb", "x", 12, 0.008)
    rod(0.022, 1.06, (0, 0.16, 0.24), "M_Balken", "x", 8, 0)
    rod(0.022, 1.06, (0, 0.16, -0.24), "M_Balken", "x", 8, 0)


def tanzpuppe(m="M_Rot", hut="M_Blau"):
    """Schauspieler auf der Buehne, steht auf y = 0, Blick nach +z"""
    lathe([(0.10, 0.03), (0.155, 0.08), (0.12, 0.30), (0.075, 0.42), (0, 0.43)], (0, 0, 0), m, 16)
    lathe([(0.157, 0.075), (0.162, 0.09), (0.150, 0.115)], (0, 0, 0), "M_Gelb", 16)
    ball(0.115, (0, 0.50, 0), "M_DachRoh", 0.92, 14)
    ball(0.062, (0, 0.475, 0.095), "M_Creme", 0.8, 10)
    ball(0.019, (0, 0.495, 0.150), "M_Dunkel", n=7)
    for q in (-1, 1):
        ball(0.040, (q * 0.088, 0.590, -0.01), "M_DachRoh", 1.0, 9)
        ball(0.018, (q * 0.046, 0.535, 0.098), "M_Dunkel", n=7)
        ball(0.048, (q * 0.065, 0.03, 0.03), "M_Dunkel", 0.7, 8)
        stange(0.028, 0.22, (q * 0.165, 0.37, 0.03), m, "y", 8, 0, rot=(0, 0, q * -58))
        ball(0.036, (q * 0.262, 0.425, 0.03), "M_Creme", 1.0, 8)
    lathe([(0.135, 0.600), (0.135, 0.612), (0.078, 0.616), (0.072, 0.72), (0, 0.725)], (0, 0, 0), hut, 16)
    ball(0.028, (0.07, 0.665, 0.045), "M_Gelb", n=8)
    stange(0.035, 0.30, (0, 0.17, -0.19), "M_DachRoh", "y", 9, 0.01, rot=(-52, 0, 0))


def himmelsrohr():
    """Blick durchs Fernrohr: runder Nachthimmel mit Messingrand, Mitte im Ursprung"""
    rod(0.70, 0.02, (0, 0, -0.02), "M_Nacht", "z", 48, 0)
    gs.ring(0.735, 0, 0, 0.01, "M_Gelb", 0.075)
    gs.ring(0.700, 0, 0, 0.03, "M_Holz", 0.020)
    for i in range(12):
        a = i * tau / 12
        ball(0.018, (0.735 * math.cos(a), 0.735 * math.sin(a), 0.02), "M_Dunkel", n=6)


def karte():
    """Vorlage neben dem Fernrohr"""
    box((0.46, 0.60, 0.02), (0, 0, 0), "M_Holz", 0.012)
    box((0.40, 0.54, 0.02), (0, 0, 0.008), "M_Creme", 0.006)
    ball(0.022, (0, 0.26, 0.022), "M_Rot", n=8)


def rohrkachel(art):
    """Planfeld 0.27 x 0.27 mit Rohr. art 0: gerade (links-rechts), 1: Bogen (rechts-unten), 2: T-Stueck (links-rechts-unten)"""
    box((0.27, 0.27, 0.020), (0, 0, -0.012), "M_Blau", 0.010)
    m = "M_Metall"
    def arm(a):
        x, y = math.cos(a), math.sin(a)
        rod(0.030, 0.135, (0.0675 * x, 0.0675 * y, 0.022), m, "x" if abs(x) > 0.5 else "y", 12, 0)
        rod(0.042, 0.022, (0.122 * x, 0.122 * y, 0.022), "M_Dunkel", "x" if abs(x) > 0.5 else "y", 12, 0.003)
    for a in ((0, math.pi), (0, -math.pi / 2), (0, math.pi, -math.pi / 2))[art]:
        arm(a)
    ball(0.034 if art else 0.031, (0, 0, 0.022), m, 1.0, 12)


def planrahmen():
    """Rahmen um 4 x 3 Felder"""
    b, h = 4 * 0.28 + 0.02, 3 * 0.28 + 0.02
    box((b, h, 0.02), (0, 0, -0.035), "M_Hellholz", 0)
    for s in (-1, 1):
        box((b + 0.12, 0.055, 0.07), (0, s * (h / 2 + 0.027), -0.01), "M_Holz", 0.014)
        box((0.055, h, 0.07), (s * (b / 2 + 0.027), 0, -0.01), "M_Holz", 0.014)


def tank():
    lathe([(0.11, -0.16), (0.12, -0.14), (0.12, 0.14), (0.09, 0.18), (0, 0.19)], (0, 0, 0), "M_Gelb", 18)
    for y in (-0.10, 0.10):
        lathe([(0.121, y - 0.015), (0.126, y), (0.121, y + 0.015)], (0, 0, 0), "M_Dunkel", 18)


def ziel_brunnen():
    lathe([(0.12, -0.16), (0.14, -0.05), (0.13, -0.04), (0.10, -0.07), (0, -0.07)], (0, 0, 0), "M_Stein", 18)
    lathe([(0.03, -0.08), (0.025, 0.06), (0.075, 0.09), (0.07, 0.10), (0, 0.085)], (0, 0, 0), "M_Stein", 15)


SCHUPPEN = 0.70                                                         # hier enden die drei Gleise (game/work/ShuntGame.gd)


def gleisplatte():
    """Modellanlage 2.1 x 1.0, Oberseite y = 0. Stamm von links bis x = -0.25, dann drei Gleise mit z = -0.30, 0, 0.30"""
    box((2.10, 0.06, 1.00), (0, -0.03, 0), "M_Blatt", 0.012, teilen=3)
    for s in (-1, 1):
        box((2.18, 0.09, 0.05), (0, -0.03, s * 0.52), "M_Holz", 0.012)
        box((0.05, 0.09, 1.09), (s * 1.07, -0.03, 0), "M_Holz", 0.012)
    def strecke(p):
        for (x0, z0), (x1, z1) in zip(p, p[1:]):
            l, w = math.hypot(x1 - x0, z1 - z0), math.degrees(math.atan2(-(z1 - z0), x1 - x0))
            n = max(1, round(l / 0.075))
            for i in range(n):
                q = (i + 0.5) / n
                box((0.028, 0.010, 0.17), (x0 + (x1 - x0) * q, 0.005, z0 + (z1 - z0) * q), "M_Balken", 0, rot=(0, w, 0))
            nx, nz = -(z1 - z0) / l * 0.052, (x1 - x0) / l * 0.052
            for s in (-1, 1):
                box((l + 0.006, 0.014, 0.010), ((x0 + x1) / 2 + s * nx, 0.016, (z0 + z1) / 2 + s * nz), "M_Metall", 0, rot=(0, w, 0))
    strecke([(-1.02, 0), (-0.25, 0)])
    for z in (-0.30, 0.0, 0.30):
        strecke([(-0.25, 0), (-0.05, z * 0.35), (0.15, z * 0.80), (0.32, z), (SCHUPPEN + 0.25, z)])
    for i, z in enumerate((-0.30, 0.0, 0.30)):                          # Lokschuppen in drei Farben
        def schuppen():
            for q in (-1, 1):
                box((0.30, 0.22, 0.022), (0, 0.11, q * 0.108), "M_Wand", 0.004)
                box((0.36, 0.022, 0.165), (0, 0.268, q * 0.066), RINGE[i], 0.004, rot=(q * 38, 0, 0))
        gross((SCHUPPEN + 0.16, 0, z), 0, schuppen, 1.0)
    for x, z, s in ((-0.85, -0.35, 0.16), (-0.62, -0.40, 0.12), (-0.90, 0.36, 0.13), (-0.40, 0.38, 0.17), (0.02, -0.42, 0.12)):
        tanne(x, 0, z, s)
    for x, z, m in ((-0.62, 0.33, "M_Creme"),):
        box((0.14, 0.10, 0.12), (x, 0.05, z), m, 0.006)
        lathe([(0.12, 0.10), (0, 0.19)], (x, 0, z), "M_DachWohnen", 4, rot=(0, 45, 0))


def weichenhebel():
    """Hebel, dreht sich um den Ursprung"""
    stange(0.014, 0.24, (0, 0.12, 0), "M_Metall", "y", 8, 0)
    ball(0.034, (0, 0.25, 0), "M_Rot", n=11)


def pflock(m="M_Rot"):
    """Holzpflock auf einer Scheibe, steht auf y = 0"""
    lathe([(0.17, 0), (0.17, 0.035), (0, 0.04)], (0, 0, 0), "M_Hellholz", 20)
    rod(0.030, 0.34, (0, 0.20, 0), "M_Holz", "y", 11, 0.006)
    rod(0.034, 0.07, (0, 0.30, 0), m, "y", 11, 0.004)
    ball(0.040, (0, 0.385, 0), m, n=10)


def wurfring():
    n = 24
    vs, fs = [], []
    for i in range(n):
        a = i * tau / n
        for k in range(8):
            q = k * tau / 8
            r = 0.125 + 0.018 * math.cos(q)
            vs.append((r * math.cos(a), 0.018 * math.sin(q), r * math.sin(a)))
    for i in range(n):
        for k in range(8):
            fs.append((i * 8 + k, i * 8 + (k + 1) % 8, ((i + 1) % n) * 8 + (k + 1) % 8, ((i + 1) % n) * 8 + k))
    finish(mesh("Ring", vs, fs), 0, 1, "M_Gelb", 60.0)


def grablicht(i=0):
    lathe([(0.075, 0), (0.085, 0.015), (0.030, 0.030), (0, 0.030)], (0, 0, 0), "M_Metall", 15)
    h = (0.20, 0.26, 0.23)[i]
    rod(0.034, h, (0, 0.02 + h / 2, 0), "M_Creme", "y", 13, 0.006)
    ball(0.015, (0.030, 0.02 + h * 0.8, 0.012), "M_Creme", 1.6, 6)
    rod(0.004, 0.03, (0, 0.03 + h, 0), "M_Dunkel", "y", 5, 0)


def windschirm():
    """Aufgeklapptes Buch aus Holz: schuetzt von hinten, links und rechts. Vorn offen."""
    for s in (-1, 1):
        box((0.018, 0.40, 0.17), (s * 0.135, 0.20, -0.01), "M_Holz", 0.006, rot=(0, s * -18, 0))
        box((0.022, 0.34, 0.12), (s * 0.135, 0.20, -0.01), "M_Tuer", 0.004, rot=(0, s * -18, 0))
    box((0.24, 0.42, 0.018), (0, 0.21, -0.095), "M_Holz", 0.006)
    box((0.18, 0.34, 0.022), (0, 0.21, -0.095), "M_Tuer", 0.004)
    ball(0.024, (0, 0.44, -0.095), "M_Gelb", n=8)


def grabplatte():
    """Steinbank vor den Kerzen, Oberseite y = 0"""
    box((2.0, 0.10, 0.44), (0, -0.05, 0), "M_Stein", 0.025, teilen=2)
    for s in (-1, 1):
        box((0.26, 0.42, 0.34), (s * 0.70, -0.31, 0), "M_Stein", 0.03)


def plakette():
    """Goldene Tafel 1.24 x 0.76, Vorderseite z = 0"""
    box((1.40, 0.92, 0.10), (0, 0, -0.075), "M_Stein", 0.03)
    box((1.24, 0.76, 0.05), (0, 0, -0.025), "M_Gelb", 0.018)
    for s in (-1, 1):
        for q in (-1, 1):
            ball(0.028, (s * 0.56, q * 0.32, 0.0), "M_Dunkel", 0.8, 9)
    gross((0, 0.03, 0.002), 0, lambda: gd.hoch(lambda: [lathe([(r, 0), (r - 0.012, 0.007), (0, 0.007)], (x, 0, z), "M_DachEssen", 20) for r, x, z in ((0.155, 0, 0.0), (0.050, -0.12, -0.125), (0.050, 0.12, -0.125), (0.075, 0, 0.055))]), 1.0)
    for i, w in enumerate((0.62, 0.42)):
        box((w, 0.026, 0.010), (0, -0.20 - 0.06 * i, 0.002), "M_DachEssen", 0.003)


def putztuch():
    box((0.21, 0.17, 0.040), (0, 0, 0.022), "M_Creme", 0.018, teilen=2)
    for i in (-1, 0, 1):
        box((0.018, 0.165, 0.042), (i * 0.055, 0, 0.023), "M_Rot", 0.006)
    box((0.09, 0.09, 0.05), (0.07, 0.07, 0.035), "M_Creme", 0.018, rot=(0, 0, 32))


def schleuse():
    """Querschnitt durch einen Kanal: links Oberwasser, rechts Unterwasser. Sohle y = 0, Kanal von x = -0.95 bis 0.95"""
    box((2.10, 0.10, 0.50), (0, -0.05, 0), "M_Stein", 0.02, teilen=2)
    box((2.10, 0.86, 0.10), (0, 0.38, -0.30), "M_Stein", 0.02, teilen=2)
    for s in (-1, 1):
        box((0.10, 0.80, 0.50), (s * 1.02, 0.35, 0), "M_Stein", 0.02)
    for q in (-0.23, 0.19):
        box((0.10, 1.34, 0.07), (0, 0.62, q), "M_Balken", 0.015)
    box((0.14, 0.10, 0.54), (0, 1.32, -0.02), "M_Balken", 0.015)


def schleusentor():
    """Unterkante y = 0"""
    box((0.050, 0.78, 0.36), (0, 0.39, -0.02), "M_Holz", 0.010)
    for y in (0.12, 0.40, 0.68):
        box((0.060, 0.055, 0.37), (0, y, -0.02), "M_Dunkel", 0.006)
    stange(0.018, 0.50, (0, 1.00, -0.02), "M_Metall", "y", 8, 0)


def schleusenrad():
    gs.ring(0.150, 0, 0, 0, "M_Rot", 0.030)
    for a in (0, 60, 120):
        box((0.29, 0.022, 0.016), (0, 0, 0), "M_Rot", 0.004, rot=(0, 0, a))
    rod(0.030, 0.06, (0, 0, 0), "M_Dunkel", "z", 11, 0.004)


def requisiten_abschluss():
    def t(name, f):
        vor = set(bpy.data.objects)
        f()
        bpy.context.view_layer.update()
        e = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(e)
        for o in set(bpy.data.objects) - vor - {e}:
            if o.parent is None:
                o.parent = e
    for name, f in (("Socke", socke), ("Huetchen", huetchen), ("Ahornsamen", ahornsamen), ("Pflanztopf", pflanztopf), ("Wiege", wiege), ("Wiegenbaby", wiegenbaby), ("Wiegengestell", wiegengestell),
                    ("Himmelsrohr", himmelsrohr), ("Sternkarte", karte), ("Planrahmen", planrahmen), ("Wassertank", tank), ("Zierbrunnen", ziel_brunnen), ("Gleisplatte", gleisplatte), ("Weichenhebel", weichenhebel),
                    ("Wurfring", wurfring), ("Windschirm", windschirm), ("Kerzenbank", grabplatte), ("Plakette", plakette), ("Putztuch", putztuch),
                    ("Schleuse", schleuse), ("Schleusentor", schleusentor), ("Schleusenrad", schleusenrad)):
        t(name, f)
    for i in range(3):
        t("Rohr_%d" % i, lambda: rohrkachel(i))
        t("Waggon_%d" % i, lambda: wagen(RINGE[i]))
        t("Wurfpflock_%d" % i, lambda: pflock(RINGE[i]))
        t("Grablicht_%d" % i, lambda: grablicht(i))
        t("Tanzpuppe_%d" % i, lambda: tanzpuppe(RINGE[i], RINGE[(i + 1) % 3]))
    t("Keimling", lambda: (rod(0.010, 0.10, (0, 0.05, 0), "M_Blatt", "y", 6, 0), [ball(0.045, (s * 0.045, 0.11, 0), "M_Blatt", 0.4, 9) for s in (-1, 1)], ball(0.022, (0, 0.125, 0), "M_Busch", 1.2, 8)))


# ── Wohnhaeuser ─────────────────────────────────────────────────────────────

def sockentisch(x, z):
    """Esstisch, auf dem das Huetchenspiel laeuft"""
    tisch(x, z, 1.70, 0.86, 0.50)
    weg("HIDE", lambda: [gross((x - 0.45 + 0.45 * i, 0.50, z), 0, huetchen, 1.0) for i in range(3)] + [gross((x + 0.18, 0.50, z + 0.30), 25, socke, 1.0)])
    arbeit("HIDE", x, 0.50, z, (0, 0.80, 1.35))


def sockenleine(b, t, x0, x1, z, y=2.35):
    """Eigenes Detail der Haeuser: Lauter einzelne Socken an der Leine"""
    n = 6
    for i in range(12):
        q0, q1 = i / 12, (i + 1) / 12
        ya, yb = y - 0.16 * 4 * q0 * (1 - q0), y - 0.16 * 4 * q1 * (1 - q1)
        zwischen(0.007, (x0 + (x1 - x0) * q0, ya, z), (x0 + (x1 - x0) * q1, yb, z), "M_Creme", 4)
    for i in range(n):
        q = (i + 0.5) / n
        x, yy = x0 + (x1 - x0) * q, y - 0.16 * 4 * q * (1 - q)
        vor = set(bpy.data.objects)
        gross((x, yy - 0.10, z), 0, lambda: gd.hoch(lambda: gross((0, 0, 0), 90, lambda: socke(("M_Rot", "M_Blau", "M_Busch", "M_DachLager", "M_Gelb", "M_Bluete")[i]), 1.0)), 1.25)
        t = [o for o in bpy.data.objects if o not in vor and o.parent is None]
        t.append(box((0.022, 0.05, 0.022), (x, yy, z), "M_Hellholz", 0.004))
        schwing("Socke%d" % i, (x, yy, z), t, "z", 7, 80 + 8 * i)


def house():
    b, t = 9.4, 7.6
    huelle(b, t, 2.7, 4.6, wand="M_Wand", sockel="M_Hellholz", dach="M_Holz", binder=4)
    boden(b, t)
    h = -t / 2
    kamin(0.0, h, 1.9)
    sims(0.0, 1.42, h + 0.50, 1.3)
    an_wand("hinten", b, t, 2.35, lambda: innenfenster(1.75))
    an_wand("hinten", b, t, -2.35, lambda: innenfenster(1.75))
    teppich(0, -0.35, 1.55)
    sockentisch(0, -0.55)
    for x, z in ((-1.15, -0.55), (1.15, -0.55)):
        hocker(x, z)
    # Links: Schlafecke mit Etagenbett
    ex, ez = -b / 2 + 0.62, -1.55
    for q in (-1, 1):
        for s in (-1, 1):
            box((0.10, 1.85, 0.10), (ex + q * 0.46, 0.92, ez + s * 0.76), "M_Balken", 0.02)
    bett(ex, ez, 0, "M_Blau")
    bett(ex, ez, 0, "M_Rot", 1.02)
    gross((ex + 0.60, 0, ez + 0.25), 90, lambda: gb.leiter(0, 0, 0, 1.45), 1.0)
    an_wand("links", b, t, 1.15, lambda: kommode(1.15, 0.62))
    kol((-b / 2 + 0.25, 0.3, 1.15), (0.5, 0.6, 1.2))
    gross((-b / 2 + 0.26, 0.66, 0.85), 60, lambda: teddy(0, 0, 0, 0.8), 1.0)
    laterne(-b / 2 + 0.26, 0.66, 1.45, 0, 0.9)
    an_wand("links", b, t, 1.15, lambda: bild(0, 1.65))
    # Rechts: kleine Kueche
    an_wand("rechts", b, t, -1.9, lambda: (box((2.1, 0.62, 0.55), (0, 0.31, 0.29), "M_Holz", 0.025), box((2.2, 0.06, 0.62), (0, 0.65, 0.31), "M_Hellholz", 0.015), [box((0.62, 0.46, 0.03), (-0.68 + 0.68 * i, 0.32, 0.57), "M_Tuer", 0.02) for i in range(3)], [ball(0.024, (-0.48 + 0.68 * i, 0.34, 0.60), "M_Gelb", n=7) for i in range(3)], geschirr(1.55, 1.9)))
    kol((b / 2 - 0.3, 0.35, -1.9), (0.65, 0.7, 2.2))
    lathe([(0.17, 0), (0.24, 0.10), (0.25, 0.12), (0.21, 0.11), (0, 0.05)], (b / 2 - 0.34, 0.68, -1.35), "M_DachWerk", 16)
    for i in range(4):
        ball(0.062, (b / 2 - 0.34 + 0.08 * math.cos(i * 1.6), 0.79, -1.35 + 0.08 * math.sin(i * 1.6)), ("M_Rot", "M_Gelb", "M_Blatt")[i % 3], n=9)
    fass(b / 2 - 0.40, 0, -0.35, 0.22, 0.50, oben="M_Wasser")
    # Rechts vorn: Ohrensessel mit Buechern
    sessel(b / 2 - 1.15, 1.75, -125, "M_DachWerk")
    an_wand("rechts", b, t, 2.75, lambda: regal(1.3, 1.45, 3, buch))
    kol((b / 2 - 0.2, 0.7, 2.75), (0.4, 1.4, 1.35))
    teppich(b / 2 - 1.25, 1.85, 0.85, "M_DachLager")
    sockenleine(b, t, -3.6, 0.1, 1.15)
    besen(-b / 2 + 0.35, 2.35)
    blumentopf(-b / 2 + 0.55, t / 2 - 0.55, 0.22, "M_Busch", "M_Bluete")
    fensterreihe(b, t, links=(), rechts=(0.55,), vorn=(-2.7, 2.7), y=1.75)
    haengelampe(0.95, 1.85, -0.30, 0.60, "Tisch", 1.8)
    haengelampe(-2.6, 1.95, 0.2, 0.6, "Links", 1.6)
    haengelampe(2.75, 1.95, 1.2, 0.6, "Lesen", 1.6)
    platz(1, -1.95, 0.95, 60)
    platz(2, 2.0, -1.75, 90)


def house_adv():
    b, t, wh = 11.6, 9.0, 3.6
    huelle(b, t, wh, 5.6, wand="M_Creme", sockel="M_WandRot", dach="M_Hellholz", sockelhoehe=1.05, binder=4)
    boden(b, t)
    h = -t / 2
    # Blickfang: Kamin, darueber die Schlafgalerie links mit Treppe
    kamin(0.4, h, 2.3)
    sims(0.4, 1.42, h + 0.50, 1.7)
    for s in (-1, 1):
        an_wand("hinten", b, t, 0.4 + s * 2.35, lambda: innenfenster(1.85))
    gx, gz, gb_, gt = -b / 2 + 1.45, h + 1.75, 2.9, 3.5
    box((gb_, 0.12, gt), (gx, 1.95, gz), "M_Hellholz", 0.02, teilen=2)
    for x, z in ((gx + gb_ / 2 - 0.12, h + 0.2), (gx + gb_ / 2 - 0.12, h + gt - 0.12), (-b / 2 + 0.15, h + gt - 0.12)):
        box((0.17, 1.95, 0.17), (x, 0.97, z), "M_Balken", 0.03)
        kol((x, 0.97, z), (0.18, 1.9, 0.18))
    for i in range(9):
        box((0.045, 0.52, 0.045), (gx + gb_ / 2 - 0.05, 2.26, h + 0.25 + (gt - 0.4) * i / 8), "M_Hellholz", 0.01)
    box((0.08, 0.07, gt - 0.2), (gx + gb_ / 2 - 0.05, 2.55, h + gt / 2), "M_Balken", 0.02)
    for i in range(6):
        box((0.045, 0.52, 0.045), (gx - 1.35 + 0.42 * i, 2.26, h + gt - 0.05), "M_Hellholz", 0.01)
    box((gb_ - 0.6, 0.07, 0.08), (gx - 0.28, 2.55, h + gt - 0.05), "M_Balken", 0.02)
    bett(-b / 2 + 0.75, h + 0.95, 0, "M_Blau", 2.01)
    bett(-b / 2 + 1.95, h + 0.95, 0, "M_DachLager", 2.01)
    gross((gx + gb_ / 2 - 0.45, 0, h + gt + 0.10), 0, lambda: gb.leiter(0, 0, 0, 2.25), 1.0)
    # unter der Galerie: Kinderhoehle mit Vorhang
    bett(-b / 2 + 0.70, h + 0.95, 0, "M_Busch")
    an_wand("links", b, t, h + 2.45, lambda: kommode(1.25, 0.66))
    kol((-b / 2 + 0.25, 0.3, h + 2.45), (0.5, 0.6, 1.3))
    gross((-b / 2 + 1.75, 0, h + 0.55), 20, lambda: teddy(0, 0, 0, 1.25, "M_Sack"), 1.0)
    laterne(-b / 2 + 0.28, 0.70, h + 2.7, 0, 0.9)
    # Mitte
    teppich(0.4, -0.65, 1.75)
    sockentisch(0.4, -0.85)
    for x, z in ((-0.80, -0.85), (1.60, -0.85)):
        hocker(x, z)
    # Rechts: grosse Kueche mit Herd
    an_wand("rechts", b, t, -2.3, lambda: (box((2.9, 0.62, 0.58), (0, 0.31, 0.30), "M_Holz", 0.025), box((3.0, 0.06, 0.66), (0, 0.65, 0.33), "M_Platte", 0.015), [box((0.62, 0.46, 0.03), (-1.04 + 0.69 * i, 0.32, 0.60), "M_DachWerk", 0.02) for i in range(4)], [ball(0.024, (-0.84 + 0.69 * i, 0.34, 0.63), "M_Gelb", n=7) for i in range(4)], geschirr(1.60, 2.5)))
    kol((b / 2 - 0.32, 0.35, -2.3), (0.70, 0.7, 3.0))
    lathe([(0.20, 0), (0.22, 0.02), (0.22, 0.20), (0.20, 0.20), (0, 0.15)], (b / 2 - 0.36, 0.68, -2.9), "M_Metall", 18)
    for i in range(3):
        gd.kaese(b / 2 - 0.36, 0.68 + 0.09 * i, -1.55, 0.17 - 0.03 * i, 0.09) if i < 2 else None
    for i in range(4):
        kraeuter(b / 2 - 0.45 - 0.02 * i, 2.35, -3.3 + 0.62 * i, ("M_Busch", "M_Heu", "M_Bluete", "M_Blatt")[i])
    # Rechts vorn: Leseecke mit Buecherwand und Standuhr
    an_wand("rechts", b, t, 1.25, lambda: regal(2.2, 2.05, 5, buch))
    kol((b / 2 - 0.2, 1.0, 1.25), (0.42, 2.0, 2.3))
    teppich(b / 2 - 1.75, 1.75, 1.10, "M_DachLager")
    sessel(b / 2 - 1.55, 0.95, -70, "M_Rot")
    sessel(b / 2 - 1.65, 2.60, -115, "M_DachWerk")
    lathe([(0.24, 0.36), (0.26, 0.38), (0.26, 0.40), (0, 0.41)], (b / 2 - 2.35, 0, 1.80), "M_Hellholz", 18)
    rod(0.04, 0.37, (b / 2 - 2.35, 0.18, 1.80), "M_Balken", "y", 8, 0)
    becher(b / 2 - 2.40, 0.41, 1.75)
    standuhr(b / 2 - 0.40, t / 2 - 0.85, -90)
    # Links vorn: Spinnrad
    sx, sz = -b / 2 + 1.05, 2.0
    box((0.95, 0.07, 0.24), (sx, 0.36, sz), "M_Holz", 0.02)
    for q in (-0.38, 0.38):
        for s in (-1, 1):
            stange(0.025, 0.38, (sx + q, 0.18, sz + s * 0.09), "M_Balken", "y", 7, 0, rot=(s * -10, 0, 0))
    runde("Spinnrad", (sx + 0.22, 0.88, sz), ge.schwungrad(sx + 0.22, 0.88, sz, 0.40, "M_Hellholz", "M_Balken", 4, 0.05) or [], "z", 150)
    for q in (-0.07, 0.07):
        stange(0.022, 0.55, (sx + 0.22, 0.62, sz + q), "M_Balken", "y", 7, 0)
    lathe([(0.02, 0.40), (0.10, 0.62), (0.09, 0.80), (0, 0.90)], (sx - 0.36, 0, sz), "M_Creme", 12, wobble=0.04)
    kol((sx, 0.5, sz), (1.05, 1.0, 0.35))
    korb(sx + 0.05, 0, sz + 0.75, 0.24, "M_Bluete")
    sockenleine(b, t, -4.9, -1.1, 0.95, 2.55)
    blumentopf(-b / 2 + 0.55, t / 2 - 0.55, 0.26, "M_Busch", "M_Rot")
    an_wand("vorn", b, t, 2.2, lambda: bild(0, 1.75, "M_DachEssen", "M_DachWerk"))
    fensterreihe(b, t, links=(0.55, 2.7), rechts=(), vorn=(-3.0, 3.35), y=1.95)
    haengelampe(1.45, 2.0, -0.5, 1.2, "Tisch", 2.0)
    haengelampe(-3.0, 2.2, 1.4, 1.1, "Links", 1.8)
    haengelampe(3.6, 2.2, 1.7, 1.1, "Lesen", 1.8)
    anker("Licht_Galerie", (-b / 2 + 1.4, 1.55, h + 1.9))
    platz(1, -b / 2 + 1.0, 2.75, 180)
    platz(2, b / 2 - 1.15, -1.9, 90)
    platz(3, -1.7, 0.75, 55)


# ── Lager ───────────────────────────────────────────────────────────────────

def lagerraum(b, t, h, first, gross_):
    huelle(b, t, h, first, wand="M_Wand" if not gross_ else "M_Creme", sockel="M_Holz", dach="M_Holz", binder=3)
    boden(b, t)
    hi = -t / 2
    rb = b - (3.6 if not gross_ else 4.0)
    an_wand("hinten", b, t, 0, lambda: hochregal(rb, h - 0.55, 3 if not gross_ else 4, lagerware, 0.58))
    kol((0, 1.2, hi + 0.4), (rb + 0.2, 2.4, 0.8))
    # Schubkarre und Saecke links, Faesser rechts
    for i, (x, z, s) in enumerate(((0.55, -0.6, 0.27), (0.52, 0.05, 0.25), (1.10, -0.35, 0.26))):
        sack(-b / 2 + x, 0, z - 0.6, s)
    sack(-b / 2 + 0.62, 0.36, -0.90, 0.24)
    kol((-b / 2 + 0.75, 0.3, -0.95), (1.1, 0.6, 1.3))
    for i, (x, z) in enumerate(((0.42, -1.55), (0.42, -0.92), (0.95, -1.30))):
        gross((b / 2 - x, 0, z), 0, lambda: fass(0, 0, 0, oben=("M_Wasser", None, "M_Heu")[i]), 1.65)
    gross((b / 2 - 0.45, 0.60, -1.22), 0, lambda: fass(0, 0, 0, 0.13, 0.26), 1.4)
    kol((b / 2 - 0.65, 0.3, -1.25), (0.95, 0.6, 1.1))
    packplatz(0, -0.55 if not gross_ else -0.75)


def karre(x, z, grad):
    """Schubkarre voller Ruebchen"""
    def f():
        lathe([(0.22, 0.24), (0.34, 0.52), (0.36, 0.52), (0.36, 0.56), (0.30, 0.55), (0, 0.42)], (0, 0, 0), "M_Hellholz", 4, 0.015, 1, rot=(0, 45, 0))
        rod(0.16, 0.06, (0, 0.16, 0.42), "M_Balken", "x", 15, 0.012)
        for s in (-1, 1):
            zwischen(0.022, (s * 0.10, 0.17, 0.42), (s * 0.24, 0.46, -0.78), "M_Holz")
            stange(0.022, 0.28, (s * 0.20, 0.14, -0.32), "M_Balken", "y", 7, 0)
        for i in range(8):
            ball(0.095, (0.15 * math.cos(i * 0.8 + 0.3), 0.54 + 0.04 * (i % 2), 0.15 * math.sin(i * 0.8 + 0.3)), ("M_Rot", "M_Gelb", "M_Blatt")[i % 3], n=9)
        ball(0.10, (0, 0.64, 0), "M_Rot", n=9)
    gross((x, 0, z), grad, f, 1.0)
    kol((x, 0.3, z), (0.9, 0.6, 0.9))


def storage():
    b, t, h = 9.8, 7.8, 2.9
    lagerraum(b, t, h, 4.7, False)
    # Eigenes Detail: Katzengrosse Maus? Nein: ein Frettchen-Nest im Heu, aus dem Zipfelmuetzen gucken
    an_wand("links", b, t, 1.35, lambda: hochregal(1.9, 1.75, 3, lagerware, 0.50))
    kol((-b / 2 + 0.33, 0.9, 1.35), (0.65, 1.8, 2.0))
    hx, hz = b / 2 - 1.05, 1.65
    lathe([(0.85, 0), (0.70, 0.22), (0.40, 0.36), (0, 0.30)], (hx, 0, hz), "M_Heu", 20, wobble=0.06)
    kol((hx, 0.18, hz), (1.4, 0.36, 1.4))
    for i, (x, z, m) in enumerate(((-0.22, 0.05, "M_Rot"), (0.20, -0.12, "M_Blau"), (0.05, 0.28, "M_Busch"))):
        t_ = [lathe([(0.11, 0), (0.09, 0.09), (0.02, 0.24), (0, 0.25)], (hx + x, 0.34, hz + z), m, 12), lathe([(0.115, -0.01), (0.125, 0.015), (0.112, 0.04)], (hx + x, 0.34, hz + z), "M_Creme", 12), ball(0.034, (hx + x, 0.60, hz + z), "M_Creme", n=8)]
        gb.puls("Muetze%d" % i, (hx + x, 0.34, hz + z), t_, 0.14, 90 + 14 * i)
    karre(-b / 2 + 1.55, t / 2 - 1.15, 60)
    besen(b / 2 - 0.35, 0.35)
    fensterreihe(b, t, links=(-2.2,), rechts=(0.0, 2.6), vorn=(-2.8, 2.8), y=1.85)
    haengelampe(-1.55, 2.0, 0.15, 0.7, "Links", 1.8)
    haengelampe(1.55, 2.0, 0.15, 0.7, "Rechts", 1.8)
    haengelampe(hx - 0.2, 1.95, hz + 0.9, 0.7, "Heu", 1.5)
    platz(1, -b / 2 + 1.75, -1.55, 180)
    platz(2, b / 2 - 1.75, -1.75, 180)


def storage_adv():
    b, t, h = 11.6, 9.2, 3.4
    lagerraum(b, t, h, 5.4, True)
    an_wand("links", b, t, 1.55, lambda: hochregal(2.7, 2.25, 4, lagerware, 0.55))
    kol((-b / 2 + 0.36, 1.1, 1.55), (0.7, 2.2, 2.8))
    an_wand("rechts", b, t, 1.05, lambda: hochregal(2.7, 2.25, 4, lagerware, 0.55))
    kol((b / 2 - 0.36, 1.1, 1.05), (0.7, 2.2, 2.8))
    # Flaschenzug hebt ein Netz mit Saecken
    fx, fz = 3.0, -1.55
    box((0.16, 0.16, 1.7), (fx, h - 0.15, fz + 0.1), "M_Balken", 0.03)
    rod(0.13, 0.07, (fx, h - 0.35, fz), "M_Metall", "x", 14, 0.01)
    last = [rod(0.011, 1.30, (fx, h - 1.0, fz), "M_Heu", "y", 5, 0)]
    vor = set(bpy.data.objects)
    sack(fx - 0.12, h - 2.05, fz, 0.22)
    sack(fx + 0.14, h - 2.02, fz + 0.06, 0.20)
    lathe([(0.10, 0), (0.33, 0.12), (0.35, 0.16), (0.31, 0.17), (0, 0.06)], (fx, h - 2.12, fz), "M_Sack", 15)
    last += [o for o in bpy.data.objects if o not in vor and o.parent is None]
    schieb("Flaschenzug", (fx, h - 0.35, fz), last, [(0, (0, 0, 0)), (70, (0, 0.42, 0)), (130, (0, 0.42, 0)), (200, (0, 0, 0)), (240, (0, 0, 0))])
    # Kontorecke mit Zaehltafel
    px, pz = 3.6, t / 2 - 1.15
    teppich(px, pz, 0.95, "M_DachLager")
    tisch(px, pz, 1.15, 0.70, 0.50)
    gross((px - 0.15, 0.50, pz), 10, lambda: gd.aktenstapel(4, 3), 0.85)
    becher(px + 0.38, 0.50, pz + 0.10)
    hocker(px, pz + 0.68)
    def zaehltafel():
        box((1.10, 0.80, 0.05), (0, 1.70, 0.04), "M_Holz", 0.02)
        box((0.98, 0.68, 0.02), (0, 1.70, 0.065), "M_Dunkel", 0)
        for r in range(3):
            ball(0.045, (-0.38, 1.90 - 0.20 * r, 0.08), ("M_Rot", "M_Holz", "M_Stein")[r], 0.8, 9)
            for i in range((5, 3, 7)[r]):
                box((0.018, 0.12, 0.006), (-0.24 + 0.08 * i, 1.90 - 0.20 * r, 0.08), "M_Creme", 0, rot=(0, 0, -8))
    an_wand("vorn", b, t, px, zaehltafel)
    karre(-3.4, t / 2 - 1.25, 60)
    kiste(-1.9, 0, t / 2 - 0.55, 0.45, 12)
    besen(-b / 2 + 0.35, 3.4)
    fensterreihe(b, t, links=(-1.05,), rechts=(3.4,), vorn=(-2.9,), y=2.1)
    haengelampe(-1.9, 2.1, 0.0, 1.0, "Links", 2.0)
    haengelampe(1.9, 2.1, 0.0, 1.0, "Rechts", 2.0)
    haengelampe(px - 0.75, 2.0, pz - 0.2, 1.0, "Pult", 1.7)
    platz(1, -b / 2 + 1.5, 1.4, -90)
    platz(2, b / 2 - 1.5, 0.9, 90)
    platz(3, -b / 2 + 2.0, -1.9, 180)


def warehouse():
    b, t, h = 14.0, 11.0, 4.4
    huelle(b, t, h, 6.6, wand="M_WandRot", sockel="M_Stein", dach="M_DachLager", sockelhoehe=0.7, binder=4)
    steinboden(b, t, "M_Platte", 1.0)
    hi = -t / 2
    # Blickfang: zwei Stockwerke Regale mit Laufsteg
    an_wand("hinten", b, t, 0, lambda: hochregal(10.4, 1.95, 3, lagerware, 0.70))
    kol((0, 1.0, hi + 0.5), (10.6, 2.0, 0.95))
    sy = 2.20
    box((11.6, 0.12, 1.55), (0, sy, hi + 0.80), "M_Hellholz", 0.02, teilen=3)
    gross((0, sy + 0.06, hi), 0, lambda: hochregal(8.6, 1.45, 2, lagerware, 0.55), 1.0)
    for i in range(5):
        x = -5.6 + 2.8 * i
        box((0.18, sy, 0.18), (x, sy / 2, hi + 1.48), "M_Eisen", 0.02)
        kol((x, 1.0, hi + 1.48), (0.2, 2.0, 0.2))
    for i in range(17):
        box((0.035, 0.55, 0.035), (-5.6 + 11.2 * i / 16, sy + 0.32, hi + 1.52), "M_Dunkel", 0.006)
    box((11.4, 0.06, 0.07), (0, sy + 0.62, hi + 1.52), "M_Gelb", 0.015)
    # Treppe zum Steg
    for i in range(9):
        box((0.95, 0.06, 0.30), (-5.95, 0.20 + 0.235 * i, hi + 3.70 - 0.245 * i), "M_Hellholz", 0.01)
    for s in (-1, 1):
        zwischen(0.045, (-5.95 + s * 0.48, 0.02, hi + 3.88), (-5.95 + s * 0.48, 2.14, hi + 1.64), "M_Eisen", 8)
        zwischen(0.030, (-5.95 + s * 0.48, 0.72, hi + 3.88), (-5.95 + s * 0.48, 2.84, hi + 1.64), "M_Gelb", 8)
        rod(0.026, 0.72, (-5.95 + s * 0.48, 0.36, hi + 3.86), "M_Dunkel", "y", 7, 0)
    kol((-5.95, 0.7, hi + 2.75), (1.05, 1.4, 2.2))
    # Kran auf Schienen: grosse Kiste wandert
    kz = -0.70
    box((b - 0.1, 0.16, 0.14), (0, h - 0.35, kz), "M_Eisen", 0.02)
    ge.niete([(-6.0 + 1.0 * i, h - 0.35, kz + 0.08) for i in range(13)])
    kx = 3.6
    schieb("Laufkatze", (kx, h - 0.5, kz), [box((0.50, 0.24, 0.36), (kx, h - 0.42, kz), "M_Rot", 0.03), rod(0.11, 0.42, (kx, h - 0.60, kz), "M_Metall", "z", 13, 0.01), rod(0.014, 1.0, (kx, h - 1.12, kz), "M_Dunkel", "y", 5, 0),
                                              box((0.72, 0.56, 0.60), (kx, h - 1.90, kz), "M_Hellholz", 0.025), box((0.75, 0.07, 0.63), (kx, h - 1.75, kz), "M_Holz", 0.01), box((0.75, 0.07, 0.63), (kx, h - 2.06, kz), "M_Holz", 0.01)],
           [(0, (0, 0, 0)), (40, (0, 0.2, 0)), (200, (-7.2, 0.2, 0)), (240, (-7.2, 0, 0)), (290, (-7.2, 0.2, 0)), (440, (0, 0.2, 0)), (480, (0, 0, 0))])
    packplatz(0, -0.35)
    for s in (-1, 1):
        an_wand("links" if s < 0 else "rechts", b, t, 1.9 if s < 0 else 0.2, lambda: hochregal(3.6, 2.7, 4, lagerware, 0.62))
        kol((s * (b / 2 - 0.40), 1.35, 1.9 if s < 0 else 0.2), (0.8, 2.7, 3.8))
    # Waage im Boden und Stapel aus gestempelten Kisten
    wx, wz = 4.1, 3.55
    box((1.75, 0.07, 1.35), (wx, 0.035, wz), "M_Eisen", 0.02)
    for q in (-0.55, 0.0):
        gross((wx + q * 0.8 - 0.05, 0.07, wz - 0.10), 6 * q, lambda: ware(2), 1.9)
    gross((wx - 0.25, 0.07 + 0.38, wz - 0.10), 4, lambda: ware(2), 1.5)
    lathe([(0.10, 0), (0.08, 0.05), (0.045, 0.08), (0.045, 1.15)], (wx + 0.70, 0.07, wz - 0.35), "M_Eisen", 12)
    rod(0.24, 0.08, (wx + 0.70, 1.42, wz - 0.35), "M_Gelb", "z", 20, 0.01)
    rod(0.20, 0.09, (wx + 0.70, 1.42, wz - 0.35), "M_Creme", "z", 20, 0)
    schwing("Waagenzeiger", (wx + 0.70, 1.42, wz - 0.28), [box((0.02, 0.16, 0.012), (wx + 0.70, 1.49, wz - 0.28), "M_Rot", 0)], "z", 40, 90)
    kol((wx, 0.5, wz), (1.7, 1.0, 1.0))
    # Buero mit Glaswand? Pult des Lagermeisters links vorn
    px, pz = -4.6, t / 2 - 1.15
    teppich(px, pz, 1.05, "M_Teppich")
    tisch(px, pz, 1.45, 0.75, 0.50)
    gross((px + 0.35, 0.50, pz), -8, lambda: gd.aktenstapel(8, 5), 0.9)
    laterne(px - 0.50, 0.50, pz, 0, 1.0)
    hocker(px, pz + 0.72)
    # Eigenes Detail: Rutsche fuer Pakete vom Steg
    rx = 5.6
    box((0.80, 0.05, 3.25), (rx, 1.28, hi + 2.95), "M_Metall", 0.01, rot=(33, 0, 0))
    for s in (-1, 1):
        box((0.05, 0.20, 3.25), (rx + s * 0.41, 1.36, hi + 2.95), "M_Eisen", 0.01, rot=(33, 0, 0))
    schieb("Paket", (rx, 2.30, hi + 1.70), [box((0.42, 0.30, 0.36), (rx, 2.38, hi + 1.70), "M_Hellholz", 0.02, rot=(33, 0, 0)), box((0.43, 0.06, 0.37), (rx, 2.38, hi + 1.70), "M_Rot", 0.005, rot=(33, 0, 0))], [(0, (0, 0, 0)), (20, (0, 0, 0)), (75, (0, -1.60, 2.46)), (150, (0, -1.60, 2.46)), (151, (0, 0.0, -0.6)), (170, (0, 0, 0))])
    kol((rx, 0.7, hi + 3.3), (0.9, 1.4, 2.2))
    fensterreihe(b, t, links=(-0.9, 4.4), rechts=(3.0, 4.7), vorn=(-2.6, 2.6, 5.2), y=2.6)
    haengelampe(-2.2, 2.4, 0.9, 1.7, "Links", 2.3)
    haengelampe(2.2, 2.4, 0.9, 1.7, "Rechts", 2.3)
    haengelampe(px + 0.2, 2.2, pz - 0.6, 1.6, "Pult", 1.9)
    haengelampe(4.6, 2.3, 2.3, 1.7, "Waage", 1.9)
    platz(1, -b / 2 + 1.7, 2.1, -90)
    platz(2, b / 2 - 1.7, 0.6, 90)
    platz(3, px + 0.2, pz - 0.95, 0)
    platz(4, -2.6, hi + 2.3, 180)


# ── Foersterei ──────────────────────────────────────────────────────────────

def forester():
    b, t = 10.6, 8.6
    huelle(b, t, 3.0, 5.2, wand="M_Hellholz", sockel="M_Busch", dach="M_Holz", sockelhoehe=0.55, binder=3)
    boden(b, t, "M_Diele")
    hi = -t / 2
    # Blickfang: ein lebender Baum waechst mitten durch die Rueckwand
    bx, bz = 0.0, hi + 0.95
    lathe([(0.72, 0), (0.50, 0.25), (0.40, 0.9), (0.38, 2.0), (0.46, 3.0), (0.60, 3.8)], (bx, 0, bz), "M_DachRoh", 14, wobble=0.05)
    for i in range(6):
        a = i * tau / 6 + 0.3
        zwischen(0.12, (bx + 0.25 * math.cos(a), 0.22, bz + 0.25 * math.sin(a)), (bx + 1.02 * math.cos(a), -0.02, bz + 0.85 * math.sin(a)), "M_DachRoh", 9)
    for i, (x, y, z, r) in enumerate(((-0.9, 3.3, 0.1, 0.62), (0.9, 3.4, 0.0, 0.66), (0.0, 3.7, 0.55, 0.72), (-1.7, 3.15, 0.0, 0.45), (1.75, 3.15, 0.1, 0.45), (0.45, 3.15, 0.85, 0.42), (-0.55, 3.1, 0.85, 0.40))):
        schwing("Krone%d" % i, (bx + x, y, bz + z), [ball(r, (bx + x, y, bz + z), ("M_Blatt", "M_Busch")[i % 2], 0.75, 13)], "z", 3, 100 + 11 * i)
    rod(0.17, 0.03, (bx, 1.62, bz + 0.40), "M_Hellholz", "z", 18, 0)
    rod(0.11, 0.032, (bx, 1.62, bz + 0.40), "M_DachRoh", "z", 16, 0)
    schwing("Eichhorn", (bx + 0.05, 1.55, bz + 0.45), [ball(0.09, (bx + 0.02, 1.60, bz + 0.45), "M_Erz", 1.1, 10), ball(0.065, (bx + 0.02, 1.72, bz + 0.50), "M_Erz", 1.0, 10), ball(0.012, (bx + 0.045, 1.735, bz + 0.555), "M_Dunkel", n=6), ball(0.012, (bx - 0.005, 1.735, bz + 0.555), "M_Dunkel", n=6),
                                                       lathe([(0.022, 0), (0, 0.05)], (bx - 0.02, 1.77, bz + 0.49), "M_Erz", 7), lathe([(0.022, 0), (0, 0.05)], (bx + 0.06, 1.77, bz + 0.49), "M_Erz", 7), ball(0.022, (bx + 0.02, 1.695, bz + 0.565), "M_Creme", n=7)], "y", 26, 70)
    kol((bx, 1.0, bz), (1.7, 2.0, 1.5))
    # Mitte: Pflanztisch
    z = -0.95
    box((2.50, 0.09, 0.80), (0, 0.455, z), "M_Hellholz", 0.02, teilen=2)
    for s in (-1, 1):
        box((0.14, 0.42, 0.66), (s * 1.10, 0.21, z), "M_Balken", 0.025)
    kol((0, 0.25, z), (2.5, 0.5, 0.8))
    box((2.1, 0.05, 0.55), (0, 0.13, z), "M_Holz", 0.01)
    for i in range(4):
        korb(-0.75 + 0.5 * i, 0.155, z, 0.16, ("M_Erde", "M_Heu")[i % 2])
    weg("SEED", lambda: [gross((-0.90 + 0.45 * i, 0.50, z), 0, (lambda: setzling(0.8 + 0.12 * (i % 3))) if i != 2 else pflanztopf, 1.0) for i in range(5)])
    arbeit("SEED", 0, 0.50, z, (0, 0.72, 2.05))
    # Links: Anzuchtregal unter dem grossen Fenster
    def zucht(f, x, y, z_):
        stempel("setz%d" % (f % 2), lambda: setzling(0.62 + 0.15 * (f % 2)), (x + 0.13, y, z_), random.uniform(0, 90), 0.95)
        return 0.30
    an_wand("links", b, t, -0.75, lambda: regal(3.2, 1.55, 3, zucht, 0.46))
    kol((-b / 2 + 0.27, 0.8, -0.75), (0.55, 1.6, 3.3))
    # Links hinten: Tanne im Kuebel, wartet auf den Umzug nach draussen
    gross((-b / 2 + 1.15, 0, hi + 1.0), 0, lambda: (fass(0, 0, 0, 0.27, 0.40, oben="M_Erde"), tanne(0, 0.36, 0, 1.25)), 1.0)
    kol((-b / 2 + 1.15, 0.5, hi + 1.0), (0.75, 1.0, 0.75))
    # Rechts: Samenschrank mit vielen Laden, Zapfen und Werkzeug
    def samenschrank():
        box((2.2, 1.75, 0.40), (0, 0.875, 0.21), "M_Holz", 0.03)
        for r in range(5):
            for c in range(6):
                x, y = -0.875 + 0.35 * c, 0.22 + 0.31 * r
                box((0.31, 0.27, 0.035), (x, y, 0.42), "M_Hellholz", 0.012)
                ball(0.020, (x, y - 0.06, 0.45), "M_Gelb", n=6)
                box((0.15, 0.075, 0.008), (x, y + 0.05, 0.441), "M_Creme", 0)
                ball(0.018, (x, y + 0.05, 0.445), ("M_Erde", "M_Blatt", "M_Heu", "M_Rot")[(r * 5 + c) % 4], 0.8, 6)
        box((2.3, 0.07, 0.48), (0, 1.78, 0.22), "M_Hellholz", 0.015)
    an_wand("rechts", b, t, -1.35, samenschrank)
    kol((b / 2 - 0.23, 0.9, -1.35), (0.46, 1.8, 2.3))
    for i in range(3):
        gross((b / 2 - 0.24, 1.82, -2.1 + 0.62 * i), 30 * i, lambda: zapfen(), 1.0)
    an_wand("rechts", b, t, 0.95, lambda: werkzeugwand(1.45, 1.5))
    # Rechts vorn: Pause am Baumstumpf
    px, pz = b / 2 - 1.55, t / 2 - 1.55
    teppich(px, pz, 1.05, "M_DachWerk")
    lathe([(0.42, 0), (0.36, 0.10), (0.34, 0.40), (0, 0.41)], (px, 0, pz), "M_DachRoh", 16, wobble=0.04)
    for r in (0.29, 0.19, 0.09):
        lathe([(r, 0.405), (r - 0.02, 0.412), (0, 0.412)], (px, 0, pz), "M_Hellholz" if r != 0.19 else "M_Holz", 16)
    kol((px, 0.2, pz), (0.7, 0.4, 0.7))
    becher(px + 0.12, 0.41, pz - 0.05, "M_Tuer")
    hocker(px - 0.80, pz + 0.10)
    hocker(px + 0.15, pz + 0.82)
    # Links vorn: Laubharken, Giesskanne, Gummistiefel
    gross((-b / 2 + 0.75, 0.02, 2.35), 30, gd.giesskanne, 1.7)
    for i, m in enumerate(("M_Rot", "M_Rot", "M_Gelb", "M_Gelb")):
        x, z_ = -b / 2 + 0.45 + 0.02 * (i // 2), 2.95 + 0.17 * i + 0.10 * (i // 2)
        box((0.24, 0.09, 0.115), (x + 0.05, 0.045, z_), m, 0.035)
        lathe([(0.062, 0.04), (0.068, 0.27), (0.052, 0.27), (0, 0.18)], (x, 0, z_), m, 11)
    besen(-b / 2 + 0.35, 1.55)
    # Eigenes Detail: Baumscheibe mit Jahresringen und kleinen Faehnchen
    def baumscheibe():
        for i, r in enumerate((0.62, 0.56, 0.44, 0.32, 0.20, 0.09)):
            rod(r, 0.06 + 0.006 * i, (0, 1.75, 0.05), ("M_DachRoh", "M_Hellholz", "M_Holz")[0 if i == 0 else 1 + i % 2], "z", 26, 0)
        for x, y, m in ((0.05, 0.06, "M_Rot"), (0.24, -0.12, "M_Blau"), (-0.40, 0.18, "M_Gelb")):
            ball(0.025, (x, 1.75 + y, 0.10), "M_Dunkel", n=6)
            box((0.16, 0.08, 0.008), (x + 0.09, 1.79 + y, 0.115), m, 0)
    an_wand("vorn", b, t, 3.05, baumscheibe)
    fensterreihe(b, t, hinten=(-3.1, 3.1), links=(2.35,), rechts=(2.75,), vorn=(-3.0,), y=1.9)
    haengelampe(-1.7, 2.0, 0.0, 0.7, "Links", 1.8)
    haengelampe(1.7, 2.0, 0.0, 0.7, "Rechts", 1.8)
    haengelampe(px, 1.95, pz, 0.7, "Pause", 1.6)
    platz(1, -b / 2 + 1.5, -0.6, -90)
    platz(2, b / 2 - 1.4, -1.2, 90)


def zapfen():
    for i in range(6):
        lathe([(0.075 - 0.010 * i, 0), (0.030, 0.035), (0, 0.03)], (0, 0.028 * i, 0), "M_DachRoh", 9, wobble=0.05)


# ── Bahn ────────────────────────────────────────────────────────────────────

def stellpult(x, z):
    """Modellanlage auf Beinen: Hier wird rangiert"""
    box((2.0, 0.08, 0.92), (x, 0.47, z), "M_Holz", 0.015)
    for s in (-1, 1):
        for q in (-1, 1):
            box((0.12, 0.44, 0.12), (x + s * 0.90, 0.22, z + q * 0.36), "M_Balken", 0.02)
    kol((x, 0.3, z), (2.2, 0.6, 1.05))
    weg("SHUNT", lambda: (gross((x, 0.575, z), 0, gleisplatte, 1.0), gross((x - 0.75, 0.598, z), 0, lambda: wagen("M_Rot"), 1.0), gross((x - 0.40, 0.598, z), 0, lambda: wagen("M_Gelb"), 1.0), gross((x + 0.48, 0.598, z), 0, lambda: wagen("M_Blau"), 1.0)))
    arbeit("SHUNT", x, 0.575, z, (0, 1.05, 1.25))


def station():
    b, t = 12.0, 8.8
    huelle(b, t, 3.4, 5.4, wand="M_Creme", sockel="M_DachReise", dach="M_Holz", sockelhoehe=1.0, binder=3)
    steinboden(b, t, "M_Platte", 0.9)
    hi = -t / 2
    # Blickfang: Schalterwand mit grosser Uhr
    box((4.6, 2.55, 0.50), (0, 1.27, hi + 0.28), "M_Holz", 0.03, teilen=2)
    box((4.9, 0.16, 0.66), (0, 2.60, hi + 0.33), "M_Balken", 0.03)
    for x in (-1.35, 1.35):
        gb.bogen(x, 0.98, hi + 0.54, 0.46, 0.55, 0.06, "M_Gelb")
        gb.bogen(x, 0.98, hi + 0.56, 0.39, 0.55, 0.06, "M_Scheibe")
        box((1.15, 0.09, 0.42), (x, 0.93, hi + 0.70), "M_Hellholz", 0.02)
        for i in range(5):
            rod(0.011, 0.62, (x - 0.28 + 0.14 * i, 1.32, hi + 0.61), "M_Gelb", "y", 6, 0)
        box((0.62, 0.16, 0.05), (x, 2.20, hi + 0.55), "M_Blau", 0.012)
        for i in range(4):
            box((0.09, 0.05, 0.012), (x - 0.18 + 0.12 * i, 2.20, hi + 0.58), "M_Creme", 0)
    for x in (-2.25, 0, 2.25):
        box((0.16, 2.5, 0.12), (x, 1.25, hi + 0.56), "M_Balken", 0.02)
    kol((0, 1.2, hi + 0.42), (4.8, 2.4, 0.95))
    ux, uy, uz = 0.0, 3.25, hi + 0.45
    rod(0.52, 0.14, (ux, uy, uz), "M_Gelb", "z", 30, 0.02)
    rod(0.45, 0.16, (ux, uy, uz), "M_Creme", "z", 30, 0)
    for i in range(12):
        a = i * tau / 12
        box((0.03, 0.075 if i % 3 else 0.11, 0.012), (ux + 0.37 * math.sin(a), uy + 0.37 * math.cos(a), uz + 0.085), "M_Dunkel", 0, rot=(0, 0, -math.degrees(a)))
    runde("Minuten", (ux, uy, uz + 0.10), [box((0.026, 0.34, 0.012), (ux, uy + 0.15, uz + 0.10), "M_Dunkel", 0)], "z", 240, -1)
    runde("Stunden", (ux, uy, uz + 0.115), [box((0.036, 0.22, 0.012), (ux, uy + 0.09, uz + 0.115), "M_Rot", 0)], "z", 2880, -1)
    # Mitte
    stellpult(0, -1.05)
    # Links: Wartebereich mit Baenken und Kofferstapel
    for z in (-0.75, 0.95):
        def wartebank():
            box((1.55, 0.07, 0.42), (0, 0.30, 0.25), "M_Hellholz", 0.02)
            box((1.55, 0.42, 0.07), (0, 0.55, 0.06), "M_Hellholz", 0.02, rot=(-7, 0, 0))
            for s in (-1, 1):
                box((0.08, 0.42, 0.46), (s * 0.74, 0.22, 0.24), "M_Dunkel", 0.02)
        an_wand("links", b, t, z, wartebank)
        kol((-b / 2 + 0.28, 0.3, z), (0.55, 0.6, 1.6))
    koffer(-b / 2 + 0.75, 2.35)
    an_wand("links", b, t, 0.1, lambda: fahrplan(1.95))
    # Rechts: Hebelwerk des Stellwerks und Telegraf
    rx = b / 2 - 0.55
    box((0.75, 0.30, 2.5), (rx, 0.15, -1.55), "M_Eisen", 0.03)
    for i in range(7):
        z = -2.55 + 0.33 * i
        w = 24 if i in (2, 5) else -16
        t_ = [stange(0.022, 0.85, (rx, 0.70, z), "M_Metall", "y", 8, 0), rod(0.034, 0.16, (rx, 1.14, z), RINGE[i % 3], "y", 10, 0.01)]
        if i in (2, 5):
            schwing("Hebel%d" % i, (rx, 0.28, z), t_, "z", 20, 160 + 40 * i)
        box((0.10, 0.05, 0.10), (rx, 0.31, z), "M_Dunkel", 0.01)
    kol((rx, 0.5, -1.55), (0.8, 1.0, 2.5))
    an_wand("rechts", b, t, -1.55, lambda: gross((0, 1.65, 0.05), 0, lambda: gleisbild(), 1.0))
    tisch(b / 2 - 0.65, 0.85, 0.80, 1.15, 0.50)
    tx = b / 2 - 0.65
    box((0.36, 0.10, 0.22), (tx, 0.55, 0.65), "M_Hellholz", 0.015)
    for q in (-0.08, 0.08):
        rod(0.045, 0.12, (tx + q, 0.66, 0.65), "M_Gelb", "y", 13, 0.005)
    schwing("Taste", (tx - 0.05, 0.62, 0.95), [box((0.24, 0.022, 0.035), (tx - 0.05, 0.625, 0.95), "M_Gelb", 0.004), ball(0.028, (tx - 0.17, 0.645, 0.95), "M_Dunkel", n=8)], "z", 6, 14)
    box((0.30, 0.09, 0.14), (tx - 0.02, 0.545, 0.95), "M_Holz", 0.01)
    gross((tx, 0.50, 1.25), 10, lambda: gd.aktenstapel(3, 2), 0.7)
    hocker(b / 2 - 1.40, 0.85)
    # Rechts vorn: Tee-Ecke mit Ofen? Nein: Gepaeckwaage und Signal
    signal(b / 2 - 1.05, t / 2 - 0.75, 1.75)
    kol((b / 2 - 1.05, 0.5, t / 2 - 0.75), (0.25, 1.0, 0.25))
    kiste(b / 2 - 0.60, 0, 2.45, 0.60, 8)
    kiste(b / 2 - 0.62, 0.55, 2.48, 0.42, -14, "M_Rot")
    kol((b / 2 - 0.60, 0.4, 2.45), (0.7, 0.9, 0.7))
    # Eigenes Detail: eine Spielzeugbahn faehrt oben auf dem Sims im Kreis? Hier hin und her
    lx = -1.9
    schieb("Kleinzug", (lx, 2.68, hi + 0.62), [o for i, m in enumerate(RINGE) for o in kleinwagen(lx - 0.36 * i, 2.68, hi + 0.62, m)], [(0, (0, 0, 0)), (200, (3.5, 0, 0)), (240, (3.5, 0, 0)), (440, (0, 0, 0)), (480, (0, 0, 0))])
    wimpelkette(-b / 2 + 0.3, b / 2 - 0.3, 2.95, 1.7, 15)
    blumentopf(-b / 2 + 0.50, hi + 0.65, 0.28, "M_Busch", "M_Rot")
    blumentopf(-b / 2 + 0.60, t / 2 - 0.60, 0.22, "M_Busch", "M_Gelb")
    fensterreihe(b, t, hinten=(-4.1, 4.1), links=(3.2,), rechts=(2.1,), vorn=(-3.2, 3.2), y=2.1)
    haengelampe(-1.7, 2.2, -0.1, 1.0, "Links", 2.0)
    haengelampe(1.7, 2.2, -0.1, 1.0, "Rechts", 2.0)
    haengelampe(-b / 2 + 1.4, 2.2, 1.6, 1.0, "Warten", 1.8)
    haengelampe(b / 2 - 1.5, 2.2, 1.6, 1.0, "Telegraf", 1.8)
    platz(1, b / 2 - 1.45, -1.55, 90)
    platz(2, -b / 2 + 1.45, 0.1, 90)


def kleinwagen(x, y, z, m):
    t = [box((0.30, 0.13, 0.14), (x, y + 0.11, z), m, 0.015), box((0.32, 0.025, 0.16), (x, y + 0.185, z), "M_Creme", 0.005)]
    for a in (-0.09, 0.09):
        t.append(rod(0.035, 0.16, (x + a, y + 0.035, z), "M_Dunkel", "z", 11, 0.004))
    return t


def koffer(x, z):
    for i, (b, h, m, g) in enumerate(((0.85, 0.26, "M_DachRoh", 4), (0.68, 0.22, "M_DachWerk", -8), (0.50, 0.18, "M_Rot", 10))):
        y = (0.0, 0.26, 0.48)[i]
        def f():
            box((b, h, 0.46 - 0.05 * i), (0, h / 2, 0), m, 0.035)
            for s in (-1, 1):
                box((0.05, h + 0.008, 0.47 - 0.05 * i), (s * b * 0.30, h / 2, 0), "M_Balken", 0.008)
            box((0.16, 0.04, 0.03), (0, h * 0.62, 0.245 - 0.025 * i), "M_Gelb", 0.01)
        gross((x, y, z), 90 + g, f, 1.0)
    kol((x, 0.35, z), (0.55, 0.7, 0.9))


def fahrplan(y):
    box((1.9, 1.05, 0.07), (0, y, 0.05), "M_Balken", 0.02)
    box((1.76, 0.91, 0.02), (0, y, 0.09), "M_Dunkel", 0)
    box((1.70, 0.13, 0.014), (0, y + 0.36, 0.10), "M_Blau", 0)
    for r in range(4):
        yy = y + 0.19 - 0.16 * r
        ball(0.045, (-0.74, yy, 0.105), RINGE[r % 3], 0.6, 9)
        box((0.52 - 0.08 * (r % 2), 0.045, 0.008), (-0.34 - 0.04 * (r % 2), yy, 0.102), "M_Creme", 0)
        box((0.20, 0.045, 0.008), (0.25, yy, 0.102), "M_Gelb", 0)
        box((0.24, 0.045, 0.008), (0.62, yy, 0.102), "M_Creme" if r != 2 else "M_Rot", 0)


def gleisbild():
    box((1.95, 0.95, 0.05), (0, 0, 0), "M_Holz", 0.02)
    box((1.82, 0.82, 0.02), (0, 0, 0.025), "M_Tuer", 0)
    for (x0, y0), (x1, y1) in (((-0.80, 0), (0.80, 0)), ((-0.45, 0), (-0.10, 0.24)), ((-0.10, 0.24), (0.80, 0.24)), ((-0.15, 0), (0.20, -0.24)), ((0.20, -0.24), (0.80, -0.24))):
        l = math.hypot(x1 - x0, y1 - y0)
        box((l, 0.035, 0.012), ((x0 + x1) / 2, (y0 + y1) / 2, 0.038), "M_Creme", 0, rot=(0, 0, math.degrees(math.atan2(y1 - y0, x1 - x0))))
    for i, y in enumerate((0.24, 0.0, -0.24)):
        ball(0.045, (0.72, y, 0.045), RINGE[i], 0.7, 10)


def depot():
    b, t, h = 14.0, 11.2, 4.2
    huelle(b, t, h, 6.4, wand="M_Wand", sockel="M_Stein", dach="M_DachReise", sockelhoehe=0.8, binder=4)
    steinboden(b, t, "M_Platte", 1.0)
    hi = -t / 2
    # Blickfang: Lok auf dem Gleis, dahinter das grosse Tor
    lx = 3.3
    gb.bogen(lx, 0, hi + 0.10, 1.55, 1.75, 0.16, "M_Balken")
    gb.bogen(lx, 0, hi + 0.16, 1.40, 1.72, 0.12, "M_Holz")
    box((0.05, 3.1, 0.05), (lx, 1.55, hi + 0.24), "M_Dunkel", 0)
    for s in (-1, 1):
        for y in (0.6, 2.0):
            box((1.15, 0.10, 0.05), (lx + s * 0.66, y, hi + 0.25), "M_Eisen", 0.01)
    gleis(lx, hi + 0.3, 2.9)
    lok(lx, 0.125, -1.35, 1.45)
    kol((lx, 1.0, -1.35), (1.5, 2.0, 3.4))
    gb.puls("Dampf", (lx, 2.55, -0.30), [ball(0.20, (lx, 2.55, -0.30), "M_Creme", 0.9, 11), ball(0.15, (lx + 0.16, 2.78, -0.34), "M_Creme", 0.9, 10), ball(0.11, (lx + 0.05, 2.98, -0.30), "M_Creme", 0.9, 9)], 0.16, 60)
    box((1.55, 0.34, 0.16), (lx, 0.30, 2.85), "M_Rot", 0.03)
    for s in (-1, 1):
        box((0.16, 0.42, 0.40), (lx + s * 0.55, 0.21, 3.02), "M_Balken", 0.02)
        rod(0.11, 0.14, (lx + s * 0.34, 0.42, 2.72), "M_Metall", "z", 13, 0.015)
    kol((lx, 0.3, 2.95), (1.6, 0.6, 0.5))
    # Mitte links: Stellpult
    stellpult(-0.9, -0.9)
    # Hinten links: Radsaetze und Drehbank
    for i in range(4):
        x = -5.9 + 0.95 * i
        for s in (-1, 1):
            rod(0.42, 0.08, (x, 0.42, hi + 1.0 + s * 0.42), "M_Rot" if i % 2 else "M_Eisen", "z", 24, 0.012)
            rod(0.15, 0.11, (x, 0.42, hi + 1.0 + s * 0.42), "M_Dunkel", "z", 13, 0.01)
        rod(0.05, 0.95, (x, 0.42, hi + 1.0), "M_Metall", "z", 9, 0)
    for s in (-1, 1):
        box((4.1, 0.05, 0.06), (-4.45, 0.025, hi + 1.0 + s * 0.42), "M_Metall", 0.01)
    kol((-4.45, 0.4, hi + 1.0), (3.9, 0.8, 1.1))
    an_wand("hinten", b, t, -4.4, lambda: werkzeugwand(1.95, 2.4))
    # Links: Werkbank mit Zahnraedern, die laufen
    an_wand("links", b, t, 0.0, lambda: (box((2.9, 0.09, 0.72), (0, 0.56, 0.38), "M_Hellholz", 0.02), [box((0.12, 0.52, 0.60), (s * 1.30, 0.26, 0.37), "M_Balken", 0.02) for s in (-1, 1)], box((2.7, 0.06, 0.55), (0, 0.16, 0.36), "M_Holz", 0.01)))
    kol((-b / 2 + 0.40, 0.3, 0.0), (0.8, 0.6, 3.0))
    wx = -b / 2 + 0.12
    runde("Radgross", (wx, 1.60, -0.45), ge.rad(wx, 1.60, -0.45, 0.45, 24, "M_Gelb", 0.09, "x", "M_Dunkel", 3, 0.03), "x", 240)
    runde("Radklein", (wx, 1.60, 0.225), ge.rad(wx, 1.60, 0.225, 0.225, 12, "M_Metall", 0.09, "x", "M_Dunkel", 0, 0.03), "x", 120, -1)
    for i in range(4):
        gross((-b / 2 + 0.38, 0.605, -1.0 + 0.62 * i), 25 * i, lambda: ge.barren(0, 0, 0, "M_Eisen") if i % 2 else becher(0, 0, 0, "M_Rot"), 1.0)
    # Kohlenbunker und Wasserkran
    kx, kz = -b / 2 + 1.05, 2.75
    for s in (-1, 1):
        box((1.85, 0.60, 0.09), (kx, 0.30, kz + s * 0.72), "M_Holz", 0.02)
        kol((kx, 0.30, kz + s * 0.72), (1.9, 0.6, 0.1))
    box((0.09, 0.60, 1.50), (kx + 0.90, 0.30, kz), "M_Holz", 0.02)
    kol((kx, 0.3, kz), (1.8, 0.6, 1.4))
    lathe([(0.78, 0), (0.62, 0.34), (0.25, 0.60), (0, 0.64)], (kx - 0.02, 0, kz), "M_Kohle", 13, wobble=0.07)
    for i in range(7):
        gb.fels(kx + 0.55 * math.cos(i * 0.9), 0.30 + 0.05 * (i % 2), kz + 0.45 * math.sin(i * 0.9), 0.13, "M_Kohle", 1.0, 9)
    # Rechts: Oelfaesser, Signale, Regal mit Laternen
    def lichter(f, x, y, z):
        stempel("lat", lambda: laterne(0.10, 0, 0, 0, 0.85), (x, y, z), 0, 1.0)
        return 0.30
    an_wand("rechts", b, t, 0.6, lambda: regal(2.4, 1.75, 3, lambda f, x, y, z: lichter(f, x, y, z) if f == 1 else lagerware(f, x, y, z), 0.50))
    kol((b / 2 - 0.27, 0.9, 0.6), (0.55, 1.8, 2.5))
    for i, (x, z) in enumerate(((0.50, -1.45), (0.50, -2.15), (0.50, -2.85))):
        gross((b / 2 - x, 0, z), 0, lambda: fass(0, 0, 0, m=("M_DachWerk", "M_Rot", "M_Holz")[i]), 1.75)
    kol((b / 2 - 0.5, 0.3, -2.15), (0.6, 0.6, 2.0))
    signal(b / 2 - 0.95, 3.05, 1.8)
    # Pause vorn rechts
    px, pz = 5.0, t / 2 - 1.15
    # Eigenes Detail: Namensschild der Lok und ihr kleines Geschwisterchen auf dem Regal
    def schild_():
        box((1.7, 0.42, 0.05), (0, 2.35, 0.04), "M_Gelb", 0.03)
        box((1.6, 0.32, 0.03), (0, 2.35, 0.06), "M_Rot", 0.02)
        for i in range(5):
            box((0.17, 0.045 if i % 2 else 0.16, 0.012), (-0.52 + 0.26 * i, 2.35, 0.08), "M_Creme", 0.003)
    an_wand("rechts", b, t, 0.6, schild_)
    teppich(-3.9, t / 2 - 1.05, 0.85, "M_DachReise")
    bank(-3.9, t / 2 - 0.55, 1.5)
    besen(-2.55, t / 2 - 0.35)
    fensterreihe(b, t, links=(-2.6, 2.2, 4.3), rechts=(-2.4, 3.6), vorn=(-2.6, 2.6, 5.2), y=2.5)
    haengelampe(-2.4, 2.4, 0.4, 1.5, "Links", 2.2)
    haengelampe(0.9, 2.4, 0.4, 1.5, "Mitte", 2.2)
    haengelampe(5.3, 2.5, 0.8, 1.4, "Lok", 2.1)
    haengelampe(-5.0, 2.5, -2.6, 1.4, "Raeder", 1.9)
    platz(1, -b / 2 + 1.6, 0.0, -90)
    platz(2, lx - 1.45, -1.9, 90)
    platz(3, -3.3, hi + 2.2, 180)


# ── Erkundungsstation ───────────────────────────────────────────────────────

def observatory():
    b, t = 10.4, 9.4
    huelle(b, t, 3.4, 5.8, wand="M_DachReise", sockel="M_Holz", dach="M_Nacht", sockelhoehe=1.0, binder=4)
    boden(b, t)
    hi = -t / 2
    random.seed(77)
    # Sterne haengen unter dem Dach
    for i in range(20):
        x, z = random.uniform(-b / 2 + 0.8, b / 2 - 0.8), random.uniform(-t / 2 + 0.8, t / 2 - 0.8)
        y = 3.15 + random.uniform(0.0, 0.6) * (1 - abs(z) / (t / 2))
        dachy = 3.4 + 2.4 * (1 - abs(z) / (t / 2)) - 0.1
        rod(0.005, dachy - y, (x, (y + dachy) / 2, z), "M_Dunkel", "y", 4, 0)
        schwing("Stern%d" % i, (x, y, z), [box((0.13, 0.13, 0.03), (x, y, z), "M_Gelb", 0.008, rot=(0, 0, 45)), box((0.13, 0.13, 0.03), (x, y, z), "M_Gelb", 0.008)], "y", 40, 90 + 7 * i) if i < 9 else [box((0.10, 0.10, 0.10), (x, y, z), "M_Scheibe", 0.02, rot=(45, 0, 45))]
    # Blickfang: Fernrohr auf rundem Podest vor dem offenen Rundfenster
    lathe([(1.45, 0), (1.45, 0.16), (1.30, 0.18), (0, 0.18)], (0, 0, hi + 1.45), "M_Hellholz", 32)
    kol((0, 0.09, hi + 1.45), (2.5, 0.18, 2.4))
    rod(1.05, 0.10, (0, 2.10, hi + 0.04), "M_Holz", "z", 36, 0.02)
    rod(0.92, 0.12, (0, 2.10, hi + 0.045), "M_Nacht", "z", 36, 0)
    for x, y, r in ((-0.45, 0.35, 0.035), (0.30, 0.50, 0.028), (0.55, -0.05, 0.035), (-0.15, -0.35, 0.025), (0.10, 0.10, 0.030), (-0.60, -0.15, 0.025), (0.35, -0.50, 0.030)):
        ball(r, (x, 2.10 + y, hi + 0.12), "M_Scheibe", n=8)
    fz = hi + 1.45
    for i in range(3):
        a = i * tau / 3 + 0.5
        stange(0.045, 1.18, (0.26 * math.cos(a), 0.72, fz + 0.26 * math.sin(a)), "M_Balken", "y", 9, 0, rot=(math.degrees(math.sin(a)) * -0.42, 0, math.degrees(math.cos(a)) * 0.42))
    rohr = [lathe([(0.20, -0.85), (0.22, -0.80), (0.20, -0.78), (0.17, -0.10), (0.19, -0.08), (0.19, -0.02), (0.14, 0.0), (0.12, 0.50), (0.15, 0.52), (0.15, 0.58), (0.09, 0.60), (0.08, 0.80), (0, 0.80)], (0, 1.42, fz), "M_Gelb", 20, rot=(112, 0, 0))]
    schwing("Teleskop", (0, 1.36, fz), rohr, "y", 14, 300)
    ball(0.13, (0, 1.30, fz), "M_Dunkel", 1.0, 12)
    kol((0, 0.9, fz), (0.9, 1.5, 0.9))
    # Mitte: Kartentisch, an dem die Sternbilder gezogen werden
    z = -0.35
    tisch(0, z, 1.9, 0.95, 0.50)
    weg("STARS", lambda: (gross((0, 0.50, z), 0, lambda: plan(0, 0, 0, 1.15, 0.70, 0, 1), 1.0), gross((0.72, 0.50, z + 0.10), 20, lambda: gd.aktenstapel(2, 4), 0.6), [rod(0.025, 0.46, (-0.72, 0.53 + 0.045 * (i == 2), z - 0.10 + 0.055 * i * (i < 2)), "M_Creme", "x", 9, 0) for i in range(3)]))
    arbeit("STARS", 0, 1.22, z, (0, 0.10, 1.72))
    # Links: Planetenmaschine
    ox, oz = -b / 2 + 1.55, -1.30
    lathe([(0.42, 0), (0.36, 0.08), (0.07, 0.14), (0.06, 1.05)], (ox, 0, oz), "M_Holz", 18)
    ball(0.17, (ox, 1.22, oz), "M_Glut", 1.0, 15)
    kol((ox, 0.6, oz), (0.7, 1.2, 0.7))
    for i, (r, pr, m, n) in enumerate(((0.38, 0.055, "M_Erz", 150), (0.60, 0.080, "M_Blau", 260), (0.86, 0.110, "M_DachLager", 420))):
        y = 1.02 - 0.09 * i
        a = 1.9 * i
        t_ = [zwischen(0.012, (ox, y, oz), (ox + r * math.cos(a), y, oz + r * math.sin(a)), "M_Gelb", 6), rod(0.010, 1.22 - y, (ox + r * math.cos(a), (1.22 + y) / 2, oz + r * math.sin(a)), "M_Gelb", "y", 6, 0), ball(pr, (ox + r * math.cos(a), 1.22, oz + r * math.sin(a)), m, 1.0, 13)]
        if i == 2:
            t_.append(lathe([(0.19, -0.006), (0.19, 0.006), (0.135, 0.006), (0.135, -0.006), (0.19, -0.006)], (ox + r * math.cos(a), 1.22, oz + r * math.sin(a)), "M_Gelb", 22, rot=(18, 0, 0)))
        runde("Planet%d" % i, (ox, y, oz), t_, "y", n)
    # Rechts: Globus und Regal mit Karten
    globus(b / 2 - 1.35, 0.0, -2.35, 0.42)
    kol((b / 2 - 1.35, 0.6, -2.35), (0.8, 1.2, 0.8))
    an_wand("rechts", b, t, -0.55, lambda: regal(2.3, 1.95, 4, lambda f, x, y, z: rolle(f, x, y, z) if (f + int(x * 3)) % 2 else buch(f, x, y, z), 0.40))
    kol((b / 2 - 0.22, 1.0, -0.55), (0.45, 2.0, 2.4))
    # Rechts vorn: Decken-Nest zum Sternegucken
    px, pz = b / 2 - 1.55, 2.55
    teppich(px, pz, 1.15, "M_DachLager")
    for x, z_, r, m in ((-0.35, 0.1, 0.36, "M_Blau"), (0.35, 0.28, 0.34, "M_Rot"), (0.12, -0.40, 0.32, "M_Gelb")):
        ball(r, (px + x, 0.12, pz + z_), m, 0.42, 15)
    becher(px - 0.65, 0.02, pz - 0.55, "M_DachWerk")
    kol((px, 0.12, pz), (1.2, 0.25, 1.1))
    # Links vorn: Ausruestung fuer Kundschafter
    an_wand("links", b, t, 1.35, lambda: planwand(1.55, 0.95, 1.75, 1))
    gross((-b / 2 + 0.55, 0, 1.0), 80, lambda: rucksack(), 1.0)
    gross((-b / 2 + 0.55, 0, 1.75), 100, lambda: rucksack("M_DachWerk"), 1.0)
    kol((-b / 2 + 0.55, 0.3, 1.4), (0.6, 0.6, 1.3))
    for i in range(3):
        stange(0.018, 1.45, (-b / 2 + 0.18, 0.72, 2.35 + 0.13 * i), "M_Holz", "y", 7, 0, rot=(0, 0, 5))
    # Eigenes Detail: Mond aus Kaese
    def mond():
        rod(0.42, 0.10, (0, 1.85, 0.08), "M_Gelb", "z", 28, 0.03)
        for x, y, r in ((-0.15, 0.12, 0.09), (0.14, -0.08, 0.11), (0.10, 0.20, 0.055), (-0.18, -0.16, 0.065)):
            rod(r, 0.012, (x, 1.85 + y, 0.130), "M_DachEssen", "z", 14, 0)
        box((0.20, 0.30, 0.13), (0.38, 2.10, 0.08), "M_DachReise", 0.0, rot=(0, 0, 40))
    an_wand("vorn", b, t, 2.75, mond)
    fensterreihe(b, t, links=(-1.5,), rechts=(1.5,), vorn=(-2.9,), y=2.0)
    haengelampe(-1.9, 2.1, 0.5, 1.1, "Links", 1.8)
    haengelampe(1.9, 2.1, 0.5, 1.1, "Rechts", 1.8)
    haengelampe(-b / 2 + 1.0, 2.0, 1.9, 1.0, "Karte", 1.6)
    haengelampe(b / 2 - 1.0, 2.0, 2.3, 1.0, "Nest", 1.6)
    platz(1, 0.75, hi + 2.75, 200)
    platz(2, b / 2 - 1.35, -0.5, 90)


def rucksack(m="M_DachRoh"):
    box((0.44, 0.50, 0.28), (0, 0.27, 0), m, 0.08)
    box((0.42, 0.22, 0.30), (0, 0.44, 0.02), "M_Balken", 0.05)
    box((0.26, 0.20, 0.10), (0, 0.17, 0.17), m, 0.03)
    rod(0.09, 0.52, (0, 0.60, 0), "M_Blau", "x", 13, 0.02)
    for s in (-1, 1):
        rod(0.094, 0.03, (s * 0.15, 0.60, 0), "M_Gelb", "x", 13, 0)
        box((0.035, 0.12, 0.02), (s * 0.12, 0.33, 0.175), "M_Gelb", 0.004)


# ── Bueros ──────────────────────────────────────────────────────────────────

def zeichenbrett(x, z, grad, art):
    """Schraeges Brett auf Staender, Blick nach +z"""
    def f():
        for s in (-1, 1):
            stange(0.030, 1.15, (s * 0.46, 0.54, 0.0), "M_Balken", "y", 8, 0, rot=(-6, 0, 0))
            stange(0.026, 0.95, (s * 0.46, 0.42, -0.20), "M_Balken", "y", 8, 0, rot=(26, 0, 0))
        def brett():
            box((1.35, 0.045, 0.90), (0, 0, 0), "M_Hellholz", 0.012)
            plan(0, 0.024, 0, 1.12, 0.72, 0, art)
            box((1.30, 0.020, 0.045), (0, 0.040, 0.18), "M_Rot", 0.004)
        vor = set(bpy.data.objects)
        brett()
        bpy.context.view_layer.update()
        for o in set(bpy.data.objects) - vor:
            if o.parent is None:
                o.matrix_world = Matrix.Translation(gb.g((0, 0.98, 0.06))) @ Matrix.Rotation(math.radians(52), 4, "X") @ o.matrix_world
        rod(0.02, 0.92, (0, 0.60, -0.03), "M_Balken", "x", 7, 0)
    gross((x, 0, z), grad, f, 1.0)
    kol((x, 0.5, z), (1.0, 1.0, 0.8))


def planpult(x, z):
    """Hier wird der Bauplan gelegt (steht im Spiel aufrecht auf dem Tisch)"""
    tisch(x, z, 2.0, 0.95, 0.50)
    weg("PLAN", lambda: (gross((x, 0.50, z), 0, lambda: plan(0, 0, 0, 1.35, 0.74, 0, 0), 1.0), box((0.60, 0.016, 0.04), (x + 0.30, 0.52, z + 0.20), "M_Hellholz", 0.003, rot=(0, 24, 0)), rod(0.014, 0.24, (x - 0.55, 0.525, z + 0.24), "M_Rot", "x", 7, 0), laterne(x + 0.86, 0.50, z - 0.28, 0, 0.9)))
    arbeit("PLAN", x, 1.02, z - 0.05, (0, 0.34, 1.62))


def engineers_guild():
    b, t = 12.0, 9.4
    huelle(b, t, 3.6, 5.8, wand="M_Creme", sockel="M_Holz", dach="M_Holz", sockelhoehe=1.05, binder=3)
    boden(b, t)
    hi = -t / 2
    # Blickfang: Zahnradwand mit Riesenuhr
    y = 2.10
    z = hi + 0.18
    box((5.2, 3.0, 0.08), (0, 1.75, hi + 0.05), "M_Holz", 0.02, teilen=2)
    runde("Gross", (0, y, z), ge.rad(0, y, z, 0.90, 36, "M_Gelb", 0.10, "z", "M_Dunkel", 3, 0.045), "z", 360)
    for i, (w, r, n, m) in enumerate(((20, 0.50, 20, "M_Metall"), (160, 0.40, 16, "M_Erz"), (-42, 0.40, 16, "M_DachWerk"), (222, 0.50, 20, "M_Metall"))):
        a, d = math.radians(w), 0.90 + r
        x_, y_ = d * math.cos(a), y + d * math.sin(a)
        # der Zahn steht in der Luecke des grossen Rades
        rest = (w * 36 / 360.0) % 1.0
        start = math.degrees(a) + 180 - (0.5 - rest) * 360.0 / n
        vor = set(bpy.data.objects)
        gross((x_, y_, z), 0, lambda: ge.rad(0, 0, 0, r, n, m, 0.10, "z", "M_Dunkel", 3 if r > 0.45 else 0, 0.045), 1.0)
        t_ = [o for o in bpy.data.objects if o not in vor and o.parent is None]
        for o in t_:                                                    # Ausgangsstellung
            c = gb.g((x_, y_, z))
            o.matrix_world = Matrix.Translation(c) @ Matrix.Rotation(math.radians(-start), 4, "Y") @ Matrix.Translation(-Vector(c)) @ o.matrix_world
        runde("Klein%d" % i, (x_, y_, z), t_, "z", round(360 * n / 36), -1)
    kol((0, 1.2, hi + 0.2), (5.2, 2.4, 0.4))
    planpult(0, -1.15)
    # Links: Zeichenbretter
    zeichenbrett(-b / 2 + 1.35, -1.55, 65, 1)
    zeichenbrett(-b / 2 + 1.35, 0.45, 90, 0)
    an_wand("links", b, t, -0.55, lambda: planwand(1.7, 1.0, 2.05, 1))
    # Rechts: Modell einer Bruecke auf dem Sockel, Regal mit Rollen
    mx, mz = b / 2 - 1.35, -1.55
    box((1.10, 0.52, 2.0), (mx, 0.26, mz), "M_Holz", 0.03)
    box((1.18, 0.06, 2.08), (mx, 0.55, mz), "M_Hellholz", 0.015)
    kol((mx, 0.4, mz), (1.15, 0.8, 2.05))
    box((0.95, 0.03, 0.62), (mx, 0.585, mz), "M_Wasser", 0)
    for s in (-1, 1):
        box((1.0, 0.16, 0.62), (mx, 0.66, mz + s * 0.66), "M_Blatt", 0.03)
        box((0.34, 0.50, 0.14), (mx, 0.83, mz + s * 0.42), "M_Stein", 0.02)
    box((0.30, 0.05, 1.90), (mx, 0.93, mz), "M_Hellholz", 0.008)
    for s in (-1, 1):
        for i in range(9):
            q = -0.42 + 0.105 * i
            hh = 0.10 + 0.95 * (q ** 2) * 1.6
            rod(0.006, hh, (mx + s * 0.14, 0.95 + hh / 2, mz + q), "M_Metall", "y", 5, 0)
            if i < 8:
                q2 = q + 0.105
                h2 = 0.10 + 0.95 * (q2 ** 2) * 1.6
                zwischen(0.010, (mx + s * 0.14, 0.95 + hh, mz + q), (mx + s * 0.14, 0.95 + h2, mz + q2), "M_Dunkel", 5)
    schieb("Modellwagen", (mx, 0.955, mz - 0.75), [box((0.12, 0.08, 0.20), (mx, 1.02, mz - 0.75), "M_Rot", 0.012), rod(0.03, 0.15, (mx, 0.985, mz - 0.80), "M_Dunkel", "x", 9, 0), rod(0.03, 0.15, (mx, 0.985, mz - 0.70), "M_Dunkel", "x", 9, 0)], [(0, (0, 0, 0)), (150, (0, 0, 1.5)), (190, (0, 0, 1.5)), (340, (0, 0, 0)), (380, (0, 0, 0))])
    an_wand("rechts", b, t, 1.15, lambda: regal(2.2, 2.0, 5, lambda f, x, y_, z_: rolle(f, x, y_, z_) if f % 2 else buch(f, x, y_, z_), 0.40))
    kol((b / 2 - 0.22, 1.0, 1.15), (0.45, 2.0, 2.3))
    # Vorn rechts: Klubsessel der Gilde
    teppich(b / 2 - 2.05, 2.95, 1.15, "M_DachLager")
    sessel(b / 2 - 1.25, 3.25, -110, "M_Rot")
    sessel(b / 2 - 2.80, 3.35, 120, "M_Rot")
    lathe([(0.24, 0.36), (0.26, 0.38), (0.26, 0.40), (0, 0.41)], (b / 2 - 2.0, 0, 3.05), "M_Hellholz", 18)
    rod(0.04, 0.37, (b / 2 - 2.0, 0.18, 3.05), "M_Balken", "y", 8, 0)
    becher(b / 2 - 1.95, 0.41, 3.0)
    # Links vorn: Erfinderecke mit Flugapparat an der Decke
    werkbank(-b / 2 + 0.75, 2.45, 1.7, 90)
    flug(-2.6, 2.95, 1.4)
    blumentopf(-2.3, t / 2 - 0.55, 0.24, "M_Busch", None)
    fensterreihe(b, t, hinten=(-4.0, 4.0), links=(2.45,), rechts=(3.2,), vorn=(-3.6, 3.0), y=2.05)
    haengelampe(-1.35, 2.25, -0.35, 1.2, "Links", 1.9)
    haengelampe(1.35, 2.25, -0.35, 1.2, "Rechts", 1.9)
    haengelampe(-b / 2 + 1.9, 2.1, 1.35, 1.2, "Bretter", 1.7)
    haengelampe(b / 2 - 2.0, 2.0, 2.35, 1.2, "Klub", 1.7)
    platz(1, -b / 2 + 2.35, -0.95, -110)
    platz(2, -b / 2 + 2.35, 0.55, -90)
    platz(3, b / 2 - 1.4, 0.95, 90)


def flug(x, y, z):
    """Fluggeraet mit schlagenden Stofffluegeln"""
    rod(0.008, 1.4, (x, y + 0.8, z), "M_Dunkel", "y", 4, 0)
    box((0.12, 0.12, 0.95), (x, y, z), "M_Hellholz", 0.03)
    for s in (-1, 1):
        vs = [(x + s * 0.06, y + 0.05, z + 0.32), (x + s * 0.95, y + 0.10, z + 0.22), (x + s * 0.70, y + 0.06, z - 0.18), (x + s * 0.06, y + 0.03, z - 0.22)]
        vs += [(a, c - 0.02, d) for a, c, d in vs]
        fl = finish(mesh("Fluegel", vs, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]), 0, 1, "M_Creme")
        dreh("Fluegel%d" % s, (x + s * 0.06, y + 0.04, z), [fl], "z", [(8 * i, s * 14 * math.sin(tau * i / 12)) for i in range(13)])
    box((0.40, 0.02, 0.22), (x, y + 0.02, z - 0.50), "M_Rot", 0.006)
    runde("Propeller", (x, y, z + 0.52), [box((0.42, 0.05, 0.015), (x, y, z + 0.52), "M_Rot", 0.006), ball(0.04, (x, y, z + 0.53), "M_Gelb", n=9)], "z", 24)


def construction_office():
    b, t = 11.0, 8.8
    huelle(b, t, 3.2, 5.2, wand="M_Wand", sockel="M_DachLager", dach="M_Holz", sockelhoehe=0.95, binder=4)
    boden(b, t)
    hi = -t / 2
    # Blickfang: Modell der Kolonie auf einem grossen Tisch unter der Planwand
    an_wand("hinten", b, t, 0, lambda: planwand(3.0, 1.35, 2.15, 0))
    mz = hi + 0.80
    box((3.5, 0.52, 1.05), (0, 0.26, mz), "M_Holz", 0.03, teilen=2)
    box((3.6, 0.06, 1.15), (0, 0.55, mz), "M_Blatt", 0.012, teilen=2)
    kol((0, 0.4, mz), (3.6, 0.8, 1.15))
    for x, z_, m, s in ((-1.35, 0.15, "M_DachWohnen", 1.0), (-0.85, -0.22, "M_DachWerk", 1.1), (-0.30, 0.20, "M_DachWohnen", 0.9), (0.95, 0.18, "M_DachLager", 1.2), (1.42, -0.20, "M_DachReise", 1.0)):
        def haeuschen():
            box((0.26, 0.20, 0.22), (0, 0.10, 0), "M_Creme", 0.01)
            for q in (-1, 1):
                box((0.32, 0.025, 0.19), (0, 0.255, q * 0.072), m, 0.006, rot=(q * 42, 0, 0))
        gross((x, 0.58, mz + z_), 0, haeuschen, s)
    for x, z_ in ((-1.62, -0.30), (-0.45, -0.35), (0.45, -0.38), (0.62, 0.38), (1.62, 0.36), (-1.02, 0.40)):
        tanne(x, 0.58, mz + z_, 0.17)
    # im Modell entsteht gerade ein Haus: Dach wandert am Kran
    gb.box((0.26, 0.18, 0.22), (0.28, 0.67, mz - 0.02), "M_Hellholz", 0.006)
    box((0.04, 0.72, 0.04), (0.02, 0.94, mz - 0.30), "M_Gelb", 0.006)
    schwing("Modellkran", (0.02, 1.28, mz - 0.30), [box((0.62, 0.035, 0.035), (0.20, 1.28, mz - 0.30), "M_Gelb", 0.005), rod(0.004, 0.28, (0.44, 1.13, mz - 0.30), "M_Dunkel", "y", 4, 0), box((0.24, 0.05, 0.18), (0.44, 0.98, mz - 0.30), "M_DachWohnen", 0.01)], "y", 24, 200)
    planpult(0, -0.75)
    # Links: Karteischrank
    def kartei():
        for c in range(3):
            box((0.70, 1.35, 0.50), (-0.75 + 0.75 * c, 0.68, 0.26), "M_Holz", 0.025)
            for r in range(4):
                box((0.60, 0.27, 0.04), (-0.75 + 0.75 * c, 0.22 + 0.32 * r, 0.52), "M_Hellholz", 0.012)
                box((0.20, 0.07, 0.012), (-0.75 + 0.75 * c, 0.26 + 0.32 * r, 0.545), "M_Creme", 0)
                rod(0.014, 0.14, (-0.75 + 0.75 * c, 0.15 + 0.32 * r, 0.56), "M_Gelb", "x", 6, 0)
    an_wand("links", b, t, -1.25, kartei)
    kol((-b / 2 + 0.28, 0.7, -1.25), (0.56, 1.4, 2.3))
    for i in range(4):
        gross((-b / 2 + 0.28, 1.36, -2.05 + 0.52 * i), 90 + 8 * (-1) ** i, lambda: gd.aktenstapel(3 + 2 * (i % 3), i), 0.8)
    zeichenbrett(-b / 2 + 1.25, 1.35, 100, 0)
    # Rechts: Schreibtisch mit Stempeln, Materialproben im Regal
    def proben(f, x, y, z):
        m = ("M_Holz", "M_Stein", "M_DachWohnen", "M_Ziegel", "M_DachLager", "M_Metall", "M_Fels", "M_Hellholz")[(f * 3 + int((x + 2) * 5)) % 8]
        if f % 2:
            box((0.22, 0.22, 0.04), (x + 0.12, y + 0.115, z), m, 0.01, rot=(-10, 0, 0))
        else:
            for i in range(2):
                box((0.22, 0.075, 0.16), (x + 0.12, y + 0.04 + 0.08 * i, z), m, 0.01, rot=(0, 5 * i, 0))
        return 0.30
    an_wand("rechts", b, t, -1.35, lambda: regal(2.3, 1.95, 4, proben, 0.42))
    kol((b / 2 - 0.23, 1.0, -1.35), (0.46, 2.0, 2.4))
    px, pz = b / 2 - 1.45, 1.55
    tisch(px, pz, 0.85, 1.45, 0.50)
    gross((px, 0.50, pz - 0.35), 90, lambda: gd.aktenstapel(9, 9), 0.85)
    gross((px + 0.05, 0.50, pz + 0.30), 90, lambda: gd.antrag(), 0.85)
    gross((px - 0.02, 0.505, pz + 0.52), 0, lambda: gd.stempelgriff(0), 0.75)
    hocker(px + 0.75, pz + 0.1)
    # Helme an Haken, Massband und Lot als Detail
    def helme():
        box((1.7, 0.10, 0.05), (0, 1.75, 0.03), "M_Balken", 0.015)
        for i, m in enumerate(("M_Gelb", "M_Rot", "M_Blau")):
            x = -0.56 + 0.56 * i
            rod(0.018, 0.16, (x, 1.75, 0.11), "M_Dunkel", "z", 7, 0)
            lathe([(0.20, 0), (0.21, 0.012), (0.155, 0.03), (0.135, 0.11), (0.07, 0.165), (0, 0.175)], (x, 1.62, 0.16), m, 18)
            box((0.05, 0.03, 0.26), (x, 1.755, 0.16), m, 0.01)
    an_wand("vorn", b, t, -3.2, helme)
    schwing("Lot", (-1.75, 2.75, 1.75), [rod(0.005, 1.25, (-1.75, 2.12, 1.75), "M_Creme", "y", 4, 0), lathe([(0, -0.18), (0.055, -0.05), (0.05, 0.02), (0.015, 0.05), (0, 0.05)], (-1.75, 1.46, 1.75), "M_Gelb", 12)], "x", 12, 70)
    rod(0.006, 0.9, (-1.75, 3.15, 1.75), "M_Creme", "y", 4, 0)
    blumentopf(b / 2 - 0.50, t / 2 - 0.55, 0.26, "M_Busch", "M_Bluete")
    besen(-b / 2 + 0.35, 2.75)
    fensterreihe(b, t, hinten=(-3.4, 3.4), links=(2.35,), rechts=(0.65, 2.55), vorn=(2.9,), y=1.95)
    haengelampe(-1.45, 2.1, 0.05, 0.9, "Links", 1.8)
    haengelampe(1.45, 2.1, 0.05, 0.9, "Rechts", 1.8)
    haengelampe(px - 0.2, 2.0, pz, 0.9, "Pult", 1.7)
    platz(1, -b / 2 + 2.2, 1.25, -90)
    platz(2, b / 2 - 1.45, -1.3, 90)


# ── Theater und Kinderstube ─────────────────────────────────────────────────

def theater():
    b, t, h = 14.0, 11.6, 4.6
    huelle(b, t, h, 6.8, wand="M_WandRot", sockel="M_Holz", dach="M_Nacht", sockelhoehe=1.1, binder=4)
    boden(b, t)
    hi = -t / 2
    by, bt = 0.42, 3.3                                                  # Buehnenhoehe und -tiefe
    box((9.6, by, bt), (0, by / 2, hi + bt / 2), "M_Holz", 0.03, teilen=3)
    box((9.7, 0.05, bt + 0.05), (0, by - 0.01, hi + bt / 2), "M_Hellholz", 0.012, teilen=3)
    kol((0, by / 2, hi + bt / 2), (9.6, by, bt))
    for i in range(9):                                                  # Rampenlichter in Muscheln
        x = -4.0 + i
        lathe([(0.12, 0), (0.15, 0.10), (0.10, 0.17), (0, 0.17)], (x, by, hi + bt - 0.12), "M_Gelb", 11)
        ball(0.05, (x, by + 0.13, hi + bt - 0.20), "M_Glut", n=8)
    # Portal
    for s in (-1, 1):
        box((0.50, 3.95, 0.55), (s * 4.75, 1.97, hi + bt - 0.45), "M_Gelb", 0.05, teilen=2)
        box((0.36, 3.6, 0.60), (s * 4.75, 1.95, hi + bt - 0.45), "M_Rot", 0.03)
        ball(0.22, (s * 4.75, 4.05, hi + bt - 0.40), "M_Gelb", 1.0, 13)
        kol((s * 4.75, 1.9, hi + bt - 0.45), (0.55, 3.8, 0.6))
    box((9.9, 0.55, 0.55), (0, 3.70, hi + bt - 0.45), "M_Gelb", 0.05, teilen=3)
    for i in range(9):                                                  # Samtbogen oben
        lathe([(0.10, -0.40), (0.46, -0.22), (0.55, 0.0), (0.42, 0.16)], (-4.1 + 1.025 * i, 3.45, hi + bt - 0.42), "M_Rot", 14)
        ball(0.055, (-4.1 + 1.025 * i, 3.02, hi + bt - 0.42), "M_Gelb", n=9)
    for s, m in ((-1, "M_Creme"), (1, "M_Gelb")):
        maske(s * 0.40, 3.98, hi + bt - 0.12, m, s)
    for s in (-1, 1):                                                   # Vorhang gerafft, atmet
        teile = []
        for i in range(6):
            x = s * (4.35 - 0.23 * i)
            teile.append(lathe([(0.15, by + 0.02), (0.13, by + 1.0), (0.10, by + 1.35), (0.15, by + 1.9), (0.17, 3.45)], (x, 0, hi + bt - 0.75 + 0.05 * (i % 2)), "M_Rot", 10))
        gb.clip(gb.pivot("PIV_%s_Vorhang%d" % (gb.AN, s), (s * 4.4, by, hi + bt - 0.72), teile), gb.AN + "_Work", "scale", [(0, (1, 1, 1)), (90, (1.07, 1, 1)), (180, (1, 1, 1))])
        box((1.35, 0.10, 0.30), (s * 3.78, by + 1.36, hi + bt - 0.70), "M_Gelb", 0.03)
    # Kulisse: Huegel, Mond, Wolken an Seilen
    box((9.3, 3.1, 0.05), (0, by + 1.55, hi + 0.36), "M_Nacht", 0, teilen=1)
    for x, y in ((-2.6, 2.9), (-1.5, 3.2), (0.4, 3.0), (1.3, 3.25), (3.0, 3.1), (-3.3, 2.4), (2.2, 2.6)):
        box((0.10, 0.10, 0.02), (x, y, hi + 0.40), "M_Gelb", 0, rot=(0, 0, 45))
    rod(0.42, 0.06, (2.7, 2.55, hi + 0.42), "M_Creme", "z", 26, 0.01)
    for z_, y0, m, p in ((0.46, 0.85, "M_DachWerk", 0.6), (0.62, 0.48, "M_Busch", 1.9)):
        n = 24
        gross((0, by, hi + z_), 0, lambda: gd.huegel([(-4.3 + 8.6 * i / n, y0 + 0.30 * math.sin(i * 0.55 + p) + 0.05 * math.sin(i * 1.7)) for i in range(n + 1)], 0, m), 1.0)
    for i, (x, y) in enumerate(((-1.9, 2.45), (0.75, 2.30))):
        vor = [ball(0.24, (x + 0.24 * k, y + 0.06 * (k % 2), hi + 0.75), "M_Creme", 0.6, 11) for k in range(4)]
        vor.append(rod(0.008, 1.5, (x + 0.36, y + 0.85, hi + 0.75), "M_Heu", "y", 4, 0))
        schieb("Wolke%d" % i, (x, y, hi + 0.75), vor, [(0, (0, 0, 0)), (180, (0.8 * (-1) ** i, 0, 0)), (360, (0, 0, 0))])
    for x in (-3.3, 3.4):
        gross((x, by, hi + 0.95), 0, lambda: (box((0.07, 0.9, 0.05), (0, 0.45, 0), "M_Balken", 0.01), [lathe([(0.62 - 0.14 * i, 0), (0, 0.55)], (0, 0.55 + 0.34 * i, 0), "M_Busch", 3, rot=(0, 30, 0)) for i in range(3)]), 0.9)
    # Schauspieler sind im Spiel da, sonst steht hier die Requisite
    weg("SPOT", lambda: (gross((-1.0, by, hi + 1.75), 25, lambda: tanzpuppe("M_Rot", "M_Blau"), 1.35), gross((0.9, by, hi + 1.55), -20, lambda: tanzpuppe("M_Blau", "M_Gelb"), 1.35)))
    arbeit("SPOT", 0, by + 0.02, hi + 1.95, (0, 1.75, 4.15))
    # Zuschauer: vier Reihen Baenke mit Kissen, Mittelgang frei
    for r in range(2):
        for s in (-1, 1):
            x, z_ = s * 3.35, 1.35 + 1.45 * r
            box((3.3, 0.09, 0.46), (x, 0.28, z_), "M_Holz", 0.02)
            box((3.3, 0.44, 0.08), (x, 0.52, z_ + 0.24), "M_Holz", 0.025, rot=(8, 0, 0))
            for q in (-1, 1):
                box((0.10, 0.46, 0.55), (x + q * 1.62, 0.23, z_ + 0.05), "M_Balken", 0.02)
            for i in range(4):
                box((0.66, 0.09, 0.42), (x - 1.17 + 0.78 * i, 0.36, z_ - 0.01), "M_Rot", 0.04)
            kol((x, 0.3, z_ + 0.05), (3.35, 0.6, 0.6))
    box((1.35, 0.018, 7.5), (0, 0.010, 1.85), "M_Teppich", 0.004)
    for s in (-1, 1):
        box((0.07, 0.024, 7.5), (s * 0.62, 0.011, 1.85), "M_Gelb", 0)
    # Scheinwerfer an den Seitenwaenden
    for s in (-1, 1):
        x, y, z_ = s * (b / 2 - 0.55), 3.1, 0.2
        box((0.55, 0.06, 0.06), (s * (b / 2 - 0.27), y, z_), "M_Dunkel", 0.01)
        schwing("Strahler%d" % s, (x, y, z_), [lathe([(0.12, -0.25), (0.15, 0), (0.22, 0.22), (0.19, 0.22), (0, 0.10)], (x, y, z_), "M_Eisen", 15, rot=(-104, s * -28, 0)), ], "y", 9, 170)
        anker("Licht_Strahler%d" % s, (s * 3.0, 2.5, hi + 2.2))
    # Eigenes Detail: Garderobe voller Huete und ein Flickenkostuem
    def huete():
        box((2.1, 0.10, 0.05), (0, 1.95, 0.03), "M_Balken", 0.015)
        for i, m in enumerate(("M_Blau", "M_Gelb", "M_DachLager", "M_Busch")):
            x = -0.78 + 0.52 * i
            rod(0.018, 0.18, (x, 1.95, 0.12), "M_Dunkel", "z", 7, 0)
            lathe([(0.20, 0), (0.20, 0.018), (0.115, 0.022), (0.105 if i % 2 else 0.02, 0.24), (0, 0.245)], (x, 1.80, 0.18), m, 16)
            box((0.07, 0.07, 0.02), (x + 0.08, 1.87, 0.28), "M_Rot", 0.01, rot=(0, 0, 45))
    an_wand("vorn", b, t, -4.2, huete)
    gross((4.6, 0, t / 2 - 0.85), 180, lambda: (box((1.5, 0.75, 0.50), (0, 0.375, 0), "M_Holz", 0.03), box((1.6, 0.06, 0.58), (0, 0.78, 0), "M_Gelb", 0.015), [box((0.40, 0.42, 0.03), (-0.46 + 0.46 * i, 0.38, 0.26), "M_Rot", 0.02) for i in range(3)]), 1.0)
    kol((4.6, 0.4, t / 2 - 0.85), (1.6, 0.8, 0.6))
    for i in range(4):                                                  # Popcorn-Tueten
        lathe([(0.05, 0), (0.085, 0.17), (0, 0.17)], (4.05 + 0.24 * i, 0.81, t / 2 - 0.85), "M_Rot" if i % 2 else "M_Creme", 8)
        for k in range(4):
            ball(0.035, (4.05 + 0.24 * i + 0.035 * math.cos(k * 1.6), 0.99, t / 2 - 0.85 + 0.035 * math.sin(k * 1.6)), "M_Creme", n=6)
    # Kronleuchter
    ky = 3.55
    rod(0.025, 2.6, (0, ky + 1.5, 1.6), "M_Gelb", "y", 6, 0)
    lathe([(0.62, 0), (0.66, 0.03), (0.60, 0.07), (0.56, 0.03)], (0, ky, 1.6), "M_Gelb", 28)
    lathe([(0.06, 0), (0.10, 0.12), (0.05, 0.25)], (0, ky, 1.6), "M_Gelb", 12)
    for i in range(8):
        a = i * tau / 8
        if i % 2 == 0:
            zwischen(0.014, (0, ky + 0.16, 1.6), (0.60 * math.cos(a), ky + 0.04, 1.6 + 0.60 * math.sin(a)), "M_Gelb", 6)
        rod(0.030, 0.12, (0.62 * math.cos(a), ky + 0.12, 1.6 + 0.62 * math.sin(a)), "M_Creme", "y", 9, 0)
        lathe([(0.022, 0), (0.026, 0.03), (0, 0.09)], (0.62 * math.cos(a), ky + 0.18, 1.6 + 0.62 * math.sin(a)), "M_Glut", 8)
    anker("Licht_Krone", (0, ky - 0.25, 1.6))
    fensterreihe(b, t, links=(2.2, 4.4), rechts=(2.2, 4.4), vorn=(-2.3, 2.3), y=2.6)
    haengelampe(-4.6, 2.3, 3.6, 1.8, "Links", 1.9)
    haengelampe(4.6, 2.3, 3.6, 1.8, "Rechts", 1.9)
    platz(1, -3.0, 0.45, 180)
    platz(2, 3.0, 0.45, 180)


def maske(x, y, z, m, s):
    t_ = [lathe([(0, -0.05), (0.28, -0.03), (0.30, 0.03), (0.22, 0.09), (0, 0.11)], (x, y, z), m, 20, rot=(90, 0, 0))]
    for q in (-1, 1):
        t_.append(ball(0.050, (x + q * 0.105, y + 0.07, z + 0.085), "M_Dunkel", 1.0, 9))
    for i in range(5):
        q = (i - 2) / 2
        t_.append(box((0.075, 0.034, 0.03), (x + 0.12 * q, y - 0.12 + s * 0.055 * q * q, z + 0.095), "M_Dunkel", 0.006, rot=(0, 0, s * 38 * q)))
    schwing("Maske%d" % s, (x, y + 0.28, z), t_, "z", 7 * s, 130)


def nursery():
    b, t = 10.6, 8.6
    huelle(b, t, 2.9, 4.9, wand="M_WandRosa", sockel="M_Creme", dach="M_Hellholz", sockelhoehe=0.95, binder=3)
    boden(b, t, "M_Hellholz")
    hi = -t / 2
    # Blickfang: Spielhaus mit Rutsche an der Rueckwand
    hx, hz = 0.0, hi + 0.85
    box((2.3, 0.10, 1.35), (hx, 0.95, hz - 0.10), "M_Hellholz", 0.02)
    for x in (-1.05, 1.05):
        for z_ in (hi + 0.18, hz + 0.50):
            box((0.13, 2.05, 0.13), (hx + x, 1.02, z_), "M_Rot", 0.03)
    for s in (-1, 1):
        box((2.75, 0.07, 1.05), (hx, 2.33, hz - 0.10 + s * 0.40), "M_Blau", 0.02, rot=(s * 38, 0, 0))
    for i in range(7):
        box((0.05, 0.42, 0.05), (hx - 0.95 + 0.316 * i, 1.20, hz + 0.52), "M_Creme", 0.012)
    box((2.1, 0.06, 0.07), (hx, 1.42, hz + 0.52), "M_Gelb", 0.015)
    rutsch = [box((1.75, 0.05, 0.62), (hx + 1.85, 0.52, hz - 0.10), "M_Gelb", 0.012, rot=(0, 0, -31))]
    for s in (-1, 1):
        rutsch.append(box((1.75, 0.15, 0.05), (hx + 1.85, 0.59, hz - 0.10 + s * 0.31), "M_Rot", 0.015, rot=(0, 0, -31)))
    gross((hx - 1.22, 0, hz + 0.05), -90, lambda: gb.leiter(0, 0, 0, 1.0), 1.0)
    kol((hx, 1.0, hz - 0.1), (2.4, 2.0, 1.4))
    kol((hx + 1.85, 0.3, hz - 0.1), (1.6, 0.6, 0.7))
    for i in range(6):                                                  # Baellebad unter dem Haus
        for k in range(3):
            ball(0.13, (hx - 0.82 + 0.33 * i, 0.12 + 0.05 * ((i + k) % 2), hi + 0.42 + 0.34 * k), ("M_Rot", "M_Blau", "M_Gelb", "M_Blatt", "M_Bluete")[(i * 2 + k) % 5], 1.0, 10)
    box((2.0, 0.24, 0.08), (hx, 0.12, hz + 0.46), "M_Creme", 0.02)
    # Mitte: Wiege
    z = -0.75
    teppich(0, z + 0.15, 1.45, "M_DachWerk")
    weg("CRADLE", lambda: (gross((0, 0, z), 0, wiegengestell, 1.0), gross((0, 0.86, z), 0, lambda: (wiege(), gross((-0.27, -0.33, 0.0), 0, wiegenbaby, 1.0)), 1.0)))
    kol((0, 0.4, z), (1.15, 0.8, 0.6))
    arbeit("CRADLE", 0, 0, z, (0, 1.30, 1.60))
    # Mobile ueber der Wiege
    mt = [rod(0.010, 1.0, (0, 2.12, z), "M_Hellholz", "x", 6, 0), rod(0.010, 1.0, (0, 2.12, z), "M_Hellholz", "z", 6, 0)]
    for i, (x, q) in enumerate(((0.48, 0), (-0.48, 0), (0, 0.48), (0, -0.48))):
        mt.append(rod(0.004, 0.24, (x, 2.0, z + q), "M_Creme", "y", 4, 0))
        if i % 2:
            mt.append(ball(0.07, (x, 1.84, z + q), "M_Bluete", 1.0, 10))
        else:
            mt += [box((0.13, 0.13, 0.035), (x, 1.84, z + q), "M_Gelb", 0.01, rot=(0, 0, a)) for a in (0, 45)]
    runde("Mobile", (0, 2.12, z), mt, "y", 260)
    rod(0.006, 1.9, (0, 3.05, z), "M_Creme", "y", 4, 0)
    # Links: drei Kinderbetten
    for i, m in enumerate(("M_Rot", "M_Blau", "M_Gelb")):
        bett(-b / 2 + 0.70, -2.55 + 1.05 * i, 90, m, 0.0, True)
        teddy(-b / 2 + 0.40, 0.36, -2.55 + 1.05 * i, 0.62, ("M_DachRoh", "M_Sack", "M_Creme")[i]) if i != 1 else None
    # Rechts: Spielzeugregal, davor Schaukelpferd
    an_wand("rechts", b, t, -1.15, lambda: regal(2.6, 1.55, 3, spielzeug, 0.42, "M_Creme"))
    kol((b / 2 - 0.23, 0.8, -1.15), (0.46, 1.6, 2.7))
    pferd(b / 2 - 1.95, 0.75)
    # Vorn rechts: Maltisch
    px, pz = b / 2 - 1.35, t / 2 - 1.35
    lathe([(0.55, 0.34), (0.57, 0.36), (0.57, 0.39), (0, 0.40)], (px, 0, pz), "M_Gelb", 26)
    lathe([(0.22, 0), (0.20, 0.03), (0.06, 0.07), (0.05, 0.36)], (px, 0, pz), "M_Creme", 14)
    kol((px, 0.2, pz), (0.85, 0.4, 0.85))
    for i in range(3):
        a = i * 2.1 + 0.4
        box((0.24, 0.006, 0.18), (px + 0.28 * math.cos(a), 0.403, pz + 0.28 * math.sin(a)), "M_Creme", 0, rot=(0, 30 * i, 0))
        ball(0.035, (px + 0.28 * math.cos(a), 0.405, pz + 0.28 * math.sin(a)), ("M_Rot", "M_Blau", "M_Busch")[i], 0.15, 9)
        hocker(px + 0.82 * math.cos(a + 0.9), pz + 0.82 * math.sin(a + 0.9), 0.20, 0.15) if i != 1 else None
    for i, m in enumerate(("M_Rot", "M_Blau", "M_Busch", "M_DachLager")):
        rod(0.012, 0.13, (px - 0.06 + 0.04 * i, 0.415, pz + 0.03 * (-1) ** i), m, "z", 6, 0)
    # Links vorn: Turm aus Kloetzen, Eisenbahn auf dem Boden
    kx, kz = -b / 2 + 1.35, 2.35
    teppich(kx, kz, 1.05, "M_DachLager")
    for i in range(5):
        box((0.26 - 0.02 * i,) * 3, (kx - 0.45, 0.14 + 0.235 * i, kz - 0.35), ("M_Rot", "M_Gelb", "M_Blau", "M_Busch", "M_Bluete")[i], 0.03, rot=(0, 14 * i, 0))
    bahn = []
    for i, m in enumerate(RINGE):
        a = -0.42 * i
        vor = set(bpy.data.objects)
        gross((kx + 0.62 * math.cos(a), 0.03, kz + 0.62 * math.sin(a)), 90 - math.degrees(a), lambda: wagen(m), 0.95)
        bahn += [o for o in bpy.data.objects if o not in vor and o.parent is None]
    runde("Bodenbahn", (kx, 0.03, kz), bahn, "y", 220, -1)
    for i in range(28):
        a = i * tau / 28
        box((0.16, 0.012, 0.03), (kx + 0.62 * math.cos(a), 0.034, kz + 0.62 * math.sin(a)), "M_Balken", 0, rot=(0, -math.degrees(a), 0))
    teddy(kx + 0.05, 0.03, kz, 0.9, "M_Sack")
    # Eigenes Detail: Messlatte mit Pfotenabdruecken
    def messlatte():
        box((0.42, 1.75, 0.04), (0, 0.98, 0.03), "M_Gelb", 0.015)
        for i in range(9):
            box((0.20 if i % 2 else 0.30, 0.018, 0.012), (-0.04 if i % 2 else 0, 0.25 + 0.18 * i, 0.055), "M_Dunkel", 0)
        for i, (y, m) in enumerate(((0.55, "M_Rot"), (0.82, "M_Blau"), (1.12, "M_Busch"))):
            ball(0.05, (0.42, y, 0.03), m, 0.5, 9)
            for k in range(3):
                ball(0.022, (0.38 + 0.04 * k, y + 0.065, 0.03), m, 0.6, 7)
    an_wand("vorn", b, t, 2.0, messlatte)
    wimpelkette(-b / 2 + 0.3, b / 2 - 0.3, 2.62, 1.55, 15)
    fensterreihe(b, t, hinten=(-3.4, 3.6), links=(1.6,), rechts=(1.3,), vorn=(-2.8, 3.5), y=1.85)
    haengelampe(-1.55, 1.95, 0.55, 0.7, "Links", 1.6)
    haengelampe(1.55, 1.95, 0.55, 0.7, "Rechts", 1.6)
    haengelampe(-b / 2 + 1.6, 1.95, -1.5, 0.7, "Betten", 1.5)
    haengelampe(px - 0.2, 1.95, pz - 0.2, 0.7, "Malen", 1.5)
    platz(1, -b / 2 + 2.15, -1.5, -90)
    platz(2, px - 1.35, pz - 0.35, 70)


def pferd(x, z):
    t_ = []
    for s in (-1, 1):
        for i in range(7):
            a = math.radians(-36 + 12 * i)
            t_.append(box((0.05, 0.05, 0.20), (x + s * 0.15, 0.93 - 0.90 * math.cos(a), z + 0.90 * math.sin(a)), "M_Rot", 0.012, rot=(-math.degrees(a), 0, 0)))
        for q in (-1, 1):
            t_.append(stange(0.030, 0.36, (x + s * 0.12, 0.24, z + q * 0.24), "M_Hellholz", "y", 8, 0, rot=(q * -12, 0, 0)))
    t_ += [box((0.24, 0.24, 0.62), (x, 0.50, z), "M_Hellholz", 0.09), box((0.27, 0.05, 0.28), (x, 0.63, z - 0.04), "M_Blau", 0.02), box((0.13, 0.42, 0.17), (x, 0.74, z + 0.33), "M_Hellholz", 0.05, rot=(24, 0, 0)), box((0.14, 0.16, 0.32), (x, 0.93, z + 0.48), "M_Hellholz", 0.05, rot=(14, 0, 0)),
           box((0.05, 0.40, 0.09), (x, 0.80, z + 0.23), "M_DachRoh", 0.02, rot=(24, 0, 0)), rod(0.018, 0.34, (x, 0.88, z + 0.40), "M_Rot", "x", 8, 0), lathe([(0.02, 0), (0.05, 0.10), (0.03, 0.26), (0, 0.30)], (x, 0.60, z - 0.32), "M_DachRoh", 9, rot=(-125, 0, 0))]
    for s in (-1, 1):
        t_.append(ball(0.022, (x + s * 0.072, 0.96, z + 0.50), "M_Dunkel", n=7))
        t_.append(lathe([(0.03, 0), (0, 0.09)], (x + s * 0.045, 1.0, z + 0.38), "M_Hellholz", 7))
    schwing("Pferd", (x, 0.93, z), t_, "x", 7, 70)
    kol((x, 0.4, z), (0.5, 0.8, 1.1))


RAEUME = ["house", "house_adv", "storage", "storage_adv", "warehouse", "forester", "station", "depot", "observatory", "engineers_guild", "construction_office", "theater", "nursery"]
gi.KLEIN = list(gi.KLEIN) + ["requisiten_abschluss"]


if __name__ == "__main__":
    gi.bauen((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ["requisiten_abschluss"] + RAEUME, globals())
