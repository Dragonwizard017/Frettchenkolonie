"""Schmuck fuer Innenraeume je Ausbaustufe und Gegenstaende fuer die Minispiele der Stufen 2 bis 5 (Epochen-Plan, ab Phase 3).
Aufruf: blender --background --factory-startup --python tools/gen_innen_stil.py -- [stil requisiten_stufen]
stil.glb: Rand_<n> = 1 m Schmuck unter der Decke (y = 0 oben, Wand bei z = 0), Prunk_<n> = Schaustueck auf dem Boden (Platz 1.1 x 0.9 m),
Bild_<n> = haengt an der Wand, Andenken = Sockel fuer Meisterstuecke. Ein Knoten "Rad" darin dreht sich im Spiel (rendering/InteriorStil.gd)."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import gen_gebaeude as gb
import gen_innen as gi
import gen_baum  # noqa: F401  Farben
from gen_baum import rohr
from gen_gebaeude import busch, feuer, kiste, zahnrad
from gen_modelle import ball, box, lathe, pivot, rod

P = math.pi


def t(name, f):
    """Alles, was f baut, haengt an einem Knoten mit diesem Namen."""
    vor = set(bpy.data.objects)
    f()
    bpy.context.view_layer.update()
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    for o in set(bpy.data.objects) - vor - {e}:
        if o.parent is None:
            o.parent = e


def rad(pos, f, name="Rad"):
    vor = set(bpy.data.objects)
    f()
    pivot(name, pos, [o for o in bpy.data.objects if o not in vor and o.parent is None])


def frettchen(x, y, z, s, m, sockel=True):
    """Sitzende Figur"""
    def f():
        lathe([(0.27, 0), (0.29, 0.20), (0.22, 0.48), (0.17, 0.62), (0, 0.66)], (0, 0, 0), m, 14, 0.01)
        ball(0.20, (0, 0.74, 0.03), m, 0.88, 13)
        ball(0.095, (0, 0.69, 0.20), m, 0.8, 10)
        ball(0.028, (0, 0.72, 0.29), "M_Dunkel", n=7)
        for q in (-1, 1):
            ball(0.062, (q * 0.14, 0.91, 0.0), m, 1.0, 8)
            ball(0.022, (q * 0.075, 0.79, 0.19), "M_Dunkel", n=6)
            gi.stange(0.055, 0.30, (q * 0.15, 0.36, 0.20), m, "y", 8, 0.01, rot=(-38, 0, q * 16))
        rohr([(0.10, 0.06, -0.20), (0.34, 0.08, -0.16), (0.42, 0.16, 0.06), (0.36, 0.24, 0.20)], [0.09, 0.10, 0.08, 0.03], m, 9)
    gi.gross((x, y, z), 0, f, s)


# ── Schmuck unter der Decke ────────────────────────────────────────────

def rand_1():
    rohr([(-0.5, -0.06, 0.07), (-0.25, -0.13, 0.08), (0, -0.16, 0.08), (0.25, -0.13, 0.08), (0.5, -0.06, 0.07)], 0.018, "M_Sack", 6)
    for i, m in enumerate(("M_Tuch", "M_Rot", "M_Tuch", "M_Erz")):
        x = -0.36 + 0.24 * i
        box((0.13, 0.20, 0.015), (x, -0.25 + 0.03 * abs(i - 1.5), 0.085), m, 0.01, 1, top=1.5)


def rand_2():
    rohr([(-0.5, -0.05, 0.08), (-0.25, -0.15, 0.10), (0, -0.19, 0.11), (0.25, -0.15, 0.10), (0.5, -0.05, 0.08)], 0.030, "M_Busch", 7)
    for i in range(7):
        x = -0.42 + 0.14 * i
        y = -0.19 + 0.56 * x * x
        ball(0.055, (x, y - 0.02 * (i % 2), 0.13), ("M_Bluete", "M_Blatt", "M_Gelb", "M_Busch")[i % 4], n=8)


def rand_3():
    box((1.0, 0.09, 0.03), (0, -0.10, 0.04), "M_Eisen", 0.01, 1)
    for i in range(4):
        ball(0.024, (-0.375 + 0.25 * i, -0.10, 0.06), "M_Metall", n=7)
    lathe([(0, 0), (0.13, 0.0), (0.15, 0.02), (0.05, 0.05), (0, 0.06)], (0, -0.12, 0.05), "M_Metall", 14, 0.005, rot=(90, 0, 0))


def rand_4():
    for y, r in ((-0.09, 0.045), (-0.22, 0.032)):
        rod(r, 1.0, (0, y, 0.10), "M_Rohr", "x", 9, 0)
    for x in (-0.5, 0.5):
        rod(0.058, 0.05, (x * 0.98, -0.09, 0.10), "M_Messing", "x", 9, 0.01)
    box((0.05, 0.30, 0.08), (0.18, -0.15, 0.05), "M_Eisen", 0.01, 1)
    rod(0.065, 0.02, (-0.18, -0.22, 0.16), "M_Rot", "z", 11, 0.006)
    rod(0.014, 0.08, (-0.18, -0.22, 0.12), "M_Messing", "z", 6, 0)


def rand_5():
    box((1.0, 0.07, 0.08), (0, -0.05, 0.05), "M_Gold", 0.02, 1)
    for s in (-1, 1):
        rohr([(s * 0.5, -0.10, 0.07), (s * 0.40, -0.20, 0.09), (s * 0.22, -0.26, 0.10), (0, -0.20, 0.10)], [0.05, 0.045, 0.04, 0.03], "M_Teppich", 8)
    ball(0.045, (0, -0.19, 0.12), "M_Gold", n=9)
    box((0.10, 0.22, 0.03), (0.49, -0.21, 0.07), "M_Teppich", 0.01, 1, top=0.6)


# ── Schaustuecke ───────────────────────────────────────────────────────

def prunk_1():
    lathe([(0.48, 0.0), (0.46, 0.02), (0, 0.025)], (0, 0, 0), "M_Erz", 11, wobble=0.10)
    feuer(0, 0.0, 0, 0.95, name="Stil")
    for i in range(3):
        a = 2 * P * i / 3
        rohr([(0.34 * math.cos(a), 0, 0.34 * math.sin(a)), (-0.03 * math.cos(a), 0.95, -0.03 * math.sin(a))], 0.022, "M_Balken", 6)
    rod(0.008, 0.36, (0, 0.72, 0), "M_Dunkel", "y", 5, 0)
    lathe([(0, 0.36), (0.13, 0.38), (0.17, 0.46), (0.15, 0.55), (0.165, 0.56), (0, 0.53)], (0, 0, 0), "M_Dunkel", 14)


def prunk_2():
    for x in (-0.30, 0.30):
        lathe([(0.15, 0), (0.19, 0.26), (0.20, 0.26), (0.20, 0.30), (0, 0.28)], (x, 0, 0), "M_Holz", 12, 0.01)
        rod(0.198, 0.03, (x, 0.08, 0), "M_Metall", "y", 12, 0)
        busch(x, 0.28, 0, 0.24, "M_Busch", "M_Bluete" if x < 0 else "M_Gelb")
    box((0.62, 0.05, 0.24), (0, 0.24, 0.24), "M_Hellholz", 0.015, 1)
    for x in (-0.24, 0.24):
        box((0.06, 0.24, 0.20), (x, 0.12, 0.24), "M_Holz", 0.015, 1)
    lathe([(0.05, 0), (0.07, 0.10), (0.055, 0.16), (0.06, 0.17), (0, 0.15)], (0.0, 0.265, 0.24), "M_Blau", 11)


def prunk_3():
    lathe([(0.20, 0), (0.17, 0.10), (0.17, 0.26)], (-0.18, 0, 0), "M_Balken", 11, 0.015)
    box((0.20, 0.10, 0.18), (-0.18, 0.31, 0), "M_Eisen", 0.02, top=0.7)
    box((0.42, 0.11, 0.20), (-0.18, 0.42, 0), "M_Metall", 0.02)
    lathe([(0.10, 0), (0, 0.24)], (0.10, 0.42, 0), "M_Metall", 9, rot=(0, 0, -90))
    rod(0.028, 1.15, (0.36, 0.58, -0.06), "M_Eisen", "y", 8, 0)          # Standleuchter
    for i in range(3):
        a = 2 * P * i / 3 + 0.5
        rohr([(0.36, 0.10, -0.06), (0.36 + 0.17 * math.cos(a), 0.0, -0.06 + 0.17 * math.sin(a))], 0.018, "M_Eisen", 6)
        rohr([(0.36, 0.98, -0.06), (0.36 + 0.16 * math.cos(a), 0.98, -0.06 + 0.16 * math.sin(a)), (0.36 + 0.18 * math.cos(a), 1.12, -0.06 + 0.18 * math.sin(a))], 0.015, "M_Eisen", 6)
        rod(0.026, 0.12, (0.36 + 0.18 * math.cos(a), 1.18, -0.06 + 0.18 * math.sin(a)), "M_Creme", "y", 8, 0)
        ball(0.022, (0.36 + 0.18 * math.cos(a), 1.27, -0.06 + 0.18 * math.sin(a)), "M_Glut", 1.5, 7)


def prunk_4():
    box((0.96, 0.10, 0.56), (0, 0.05, 0), "M_Back", 0.03)
    rod(0.20, 0.62, (-0.12, 0.42, -0.04), "M_Eisen", "x", 16, 0.03)
    for x in (-0.36, -0.12, 0.12):
        rod(0.212, 0.04, (x, 0.42, -0.04), "M_Messing", "x", 16, 0.008)
    for x in (-0.32, 0.08):
        box((0.08, 0.20, 0.34), (x, 0.17, -0.04), "M_Eisen", 0.02, 1)
    rod(0.055, 0.50, (-0.30, 0.82, -0.04), "M_Eisen", "y", 10, 0.01)
    lathe([(0.055, 0), (0.09, 0.10), (0.09, 0.13)], (-0.30, 1.04, -0.04), "M_Messing", 12)
    rad((0.36, 0.40, 0.14), lambda: (zahnrad(0.36, 0.40, 0.14, 0.25, "z", "M_Messing", 12, 0.05), box((0.05, 0.20, 0.05), (0.36, 0.48, 0.19), "M_Metall", 0.01, 1)))
    box((0.07, 0.34, 0.07), (0.36, 0.20, 0.04), "M_Eisen", 0.015, 1)
    rod(0.075, 0.03, (-0.02, 0.70, 0.06), "M_Creme", "z", 14, 0.005)
    rod(0.088, 0.02, (-0.02, 0.70, 0.05), "M_Messing", "z", 14, 0.005)
    box((0.012, 0.06, 0.01), (0.0, 0.72, 0.08), "M_Rot", 0, 1, rot=(0, 0, -35))


def prunk_5():
    box((0.74, 0.08, 0.74), (0, 0.04, 0), "M_Marmor", 0.02)
    lathe([(0.32, 0.08), (0.32, 0.14), (0.24, 0.20), (0.22, 0.52), (0.30, 0.58), (0.30, 0.62), (0, 0.62)], (0, 0, 0), "M_Marmor", 16, 0.01)
    lathe([(0.235, 0.24), (0.245, 0.27), (0.235, 0.30)], (0, 0, 0), "M_Gold", 16)
    frettchen(0, 0.62, 0, 0.62, "M_Gold")


def bild_(n):
    """Gerahmtes Erinnerungsstueck an der Wand, z = 0 ist die Wand."""
    rahmen = {2: "M_Hellholz", 3: "M_Eisen", 4: "M_Messing", 5: "M_Gold"}[n]
    box((0.62, 0.50, 0.04), (0, 0, 0.03), rahmen, 0.02)
    box((0.52, 0.40, 0.04), (0, 0, 0.04), "M_Teppich" if n == 5 else "M_Tuch", 0.01, 1)


def andenken():
    """Marmorsockel mit Goldrand: Darauf steht das Meisterstueck."""
    lathe([(0.24, 0), (0.24, 0.05), (0.18, 0.09), (0.16, 0.40), (0.22, 0.45), (0.22, 0.48), (0, 0.48)], (0, 0, 0), "M_Marmor", 16, 0.008)
    lathe([(0.223, 0.445), (0.232, 0.46), (0.223, 0.475)], (0, 0, 0), "M_Gold", 16)
    box((0.16, 0.08, 0.02), (0, 0.25, 0.165), "M_Gold", 0.008, 1)


def stil():
    for i, f in enumerate((rand_1, rand_2, rand_3, rand_4, rand_5)):
        t("Rand_%d" % (i + 1), f)
    for i, f in enumerate((prunk_1, prunk_2, prunk_3, prunk_4, prunk_5)):
        t("Prunk_%d" % (i + 1), f)
    for n in (2, 3, 4, 5):
        t("Bild_%d" % n, lambda: bild_(n))
    t("Andenken", andenken)


# ── Gegenstaende der spaeteren Minispiele ──────────────────────────────

def requisiten_stufen():
    holz()
    stein()
    bretter()
    werkzeug()
    bauen()
    samen()


def stein():
    def gestell():
        for z in (-0.17, 0.17):
            box((1.30, 0.05, 0.05), (0, 0.375, z), "M_Holz", 0.012, 1)
            rod(0.012, 1.26, (0, 0.405, z), "M_Sack", "x", 7, 0)
        for x in (-0.60, 0.60):
            for z in (-0.17, 0.17):
                box((0.06, 0.36, 0.06), (x, 0.18, z), "M_Balken", 0.012, 1)
            box((0.05, 0.05, 0.36), (x, 0.10, 0), "M_Balken", 0.012, 1)
    t("Klanggestell", gestell)
    t("Klangstein", lambda: box((0.235, 0.075, 0.46), (0, 0.040, 0), "M_Stein", 0.022, 2))
    for n, m in enumerate(("M_Kristall", "M_Kristall2", "M_Erz")):
        def krist():
            for r, h, x, z, a, b in ((0.055, 0.24, 0, 0, 0, 0), (0.038, 0.17, 0.055, 0.02, 0, -18), (0.035, 0.15, -0.05, 0.025, 8, 20), (0.030, 0.12, 0.01, 0.055, 22, 0), (0.028, 0.11, -0.01, -0.05, -20, 0)):
                lathe([(r * 0.8, 0), (r, h * 0.68), (0, h)], (x, 0, z), m, 6, 0.003, rot=(a, 0, b))
        t("Kristall_%d" % n, krist)
    t("Felskappe", lambda: (gb.fels(0, 0.13, 0, 0.15, "M_Stein", 0.95, 14), gb.fels(0.07, 0.06, 0.06, 0.09, "M_Fels", 0.8, 11), gb.fels(-0.08, 0.05, 0.05, 0.08, "M_Fels", 0.8, 11)))
    def wagen():
        box((0.50, 0.06, 0.98), (0, 0.075, 0), "M_Eisen", 0.02, 1)
        for x in (-0.17, 0.17):
            for z in (-0.42, 0.42):
                rod(0.06, 0.05, (x, 0.05, z), "M_Messing", "z", 14, 0.008)
        for s in (-1, 1):
            box((0.06, 0.52, 0.08), (s * 0.13, 0.36, 0), "M_Eisen", 0.015, 1)
        box((0.36, 0.08, 0.14), (0, 0.62, 0), "M_Eisen", 0.02, 1)
        rod(0.11, 0.30, (0, 0.80, 0), "M_Messing", "y", 16, 0.02)
        rod(0.13, 0.36, (-0.02, 0.24, -0.30), "M_Rohr", "x", 16, 0.02)
        rohr([(0.0, 0.34, -0.30), (0.0, 0.66, -0.26), (0.0, 0.86, -0.10)], 0.026, "M_Rohr", 8)
    t("Bohrwagen", wagen)
    t("Bohrmeissel", lambda: (rod(0.034, 0.44, (0, 0.28, 0), "M_Metall", "y", 10, 0.004), lathe([(0.0, 0), (0.030, 0.07), (0.030, 0.10)], (0, -0.02, 0), "M_Dunkel", 8)))
    t("Marmorfrettchen", lambda: frettchen(0, 0, 0, 0.82, "M_Marmor"))
    t("Statuette", lambda: (frettchen(0, 0, 0, 0.42, "M_Marmor"), krone(0, 0.41, 0, 0.42)))
    t("Marmorbrocken", lambda: box((0.225, 0.26, 0.46), (0, 0, 0), "M_Marmor", 0.035, 2))
    t("Goldkrone", lambda: krone(0, 0, 0, 0.82))


def krone(x, y, z, s):
    def f():
        lathe([(0.115, 0), (0.125, 0.05), (0.105, 0.05), (0.10, 0)], (0, 0, 0), "M_Gold", 18)
        for i in range(6):
            a = P * i / 3
            lathe([(0.026, 0), (0, 0.075)], (0.114 * math.cos(a), 0.045, 0.114 * math.sin(a)), "M_Gold", 7)
            ball(0.016, (0.114 * math.cos(a), 0.125, 0.114 * math.sin(a)), "M_Rot" if i % 2 else "M_Kristall", n=7)
    gi.gross((x, y, z), 0, f, s)


def bretter():
    t("Nagel", lambda: (rod(0.008, 0.06, (0, 0.03, 0), "M_Eisen", "y", 7, 0), rod(0.021, 0.010, (0, 0.062, 0), "M_Erz", "y", 12, 0.002)))
    def blatt2():
        box((0.10, 0.62, 0.012), (0.05, 0.27, 0), "M_Metall", 0, 1)
        for i in range(11):
            box((0.026, 0.026, 0.012), (0.0, 0.0 + 0.055 * i, 0), "M_Metall", 0, 1, rot=(0, 0, 45))
        box((0.16, 0.05, 0.08), (0.05, 0.60, 0), "M_Messing", 0.012, 1)
    t("Zweitblatt", blatt2)
    def laub():
        rod(0.004, 0.16, (0, 0.06, 0), "M_Metall", "y", 6, 0)
        rohr([(0, 0.135, 0), (0, 0.16, 0.05), (0, 0.17, 0.22), (0, 0.13, 0.32)], 0.011, "M_Messing", 7)
        rod(0.022, 0.12, (0, 0.20, 0), "M_Hellholz", "y", 10, 0.008)
    t("Laubsaege", laub)
    def bild():
        box((0.36, 0.44, 0.03), (0, 0.24, 0), "M_Hellholz", 0.008, 1)
        for sx, sy, x, y in ((0.42, 0.05, 0, 0.025), (0.42, 0.05, 0, 0.455), (0.05, 0.48, -0.19, 0.24), (0.05, 0.48, 0.19, 0.24)):
            box((sx, sy, 0.05), (x, y, 0), "M_Gold", 0.012, 1)
        for r, x, y, q in ((0.075, -0.02, 0.15, 1.35), (0.055, -0.04, 0.29, 1.0), (0.020, -0.08, 0.345, 1.0), (0.020, 0.00, 0.35, 1.0), (0.032, 0.075, 0.10, 0.8), (0.028, 0.11, 0.135, 0.9)):
            ball(r, (x, y, 0.012), "M_Balken", q, 12)
    t("Laubsaegebild", bild)
    t("Handsaege", lambda: (box((0.42, 0.11, 0.012), (0.05, 0.02, 0), "M_Metall", 0, 1), box((0.11, 0.13, 0.03), (-0.20, 0.02, 0), "M_Balken", 0.02, 2)))


def werkzeug():
    def gestell():
        for s in (-1, 1):
            box((0.10, 1.66, 0.14), (s * 0.55, 0.30, -0.10), "M_Eisen", 0.02, 1)
            for y in (-0.38, 0.40, 1.02):
                box((0.13, 0.05, 0.17), (s * 0.55, y, -0.10), "M_Messing", 0.01, 1)
        box((1.24, 0.14, 0.18), (0, 1.16, -0.10), "M_Eisen", 0.03, 1)
        rod(0.12, 0.30, (0, 1.36, -0.10), "M_Messing", "y", 16, 0.015)
        rohr([(0.10, 1.44, -0.10), (0.40, 1.50, -0.12), (0.62, 1.30, -0.18), (0.66, 0.50, -0.20)], 0.030, "M_Rohr", 8)
        rod(0.022, 0.40, (0.50, 0.46, 0.06), "M_Eisen", "y", 8, 0)
    t("Hammergestell", gestell)
    t("Hammerkopf", lambda: (box((0.135, 0.20, 0.22), (0, 0.15, 0), "M_Eisen", 0.02, 1), box((0.115, 0.05, 0.19), (0, 0.055, 0), "M_Metall", 0.008, 1), rod(0.034, 0.95, (0, 0.70, -0.06), "M_Metall", "y", 10, 0)))
    t("Goldhammer", lambda: (rod(0.024, 0.46, (0, 0.0, 0), "M_Hellholz", "y", 10, 0.006), rod(0.030, 0.05, (0, -0.21, 0), "M_Gold", "y", 10, 0.006), rod(0.062, 0.21, (0, 0.23, 0), "M_Gold", "x", 12, 0.014), rod(0.068, 0.03, (0.07, 0.23, 0), "M_Rot", "x", 12, 0.004), rod(0.068, 0.03, (-0.07, 0.23, 0), "M_Rot", "x", 12, 0.004)))
    t("Steinhammer", lambda: (rod(0.018, 0.40, (0, 0, 0), "M_Balken", "y", 8, 0), box((0.20, 0.11, 0.10), (0, 0.17, 0), "M_Fels", 0.035, 2), box((0.05, 0.13, 0.12), (0, 0.17, 0), "M_Sack", 0.01, 1)))


def bauen():
    t("Eisentraeger", lambda: (box((0.46, 0.022, 0.12), (0, 0.044, 0), "M_Eisen", 0.004, 1), box((0.46, 0.022, 0.12), (0, -0.044, 0), "M_Eisen", 0.004, 1), box((0.46, 0.08, 0.026), (0, 0, 0), "M_Eisen", 0, 1),
                               [rod(0.012, 0.034, (x, 0.0, 0.0), "M_Messing", "z", 8, 0) for x in (-0.18, -0.06, 0.06, 0.18)]))
    def stock():
        box((0.27, 0.085, 0.22), (0, 0.045, 0), "M_Marmor", 0.008, 1)
        box((0.30, 0.018, 0.25), (0, 0.096, 0), "M_Holz", 0.005, 1)
        for x in (-0.075, 0.0, 0.075):
            box((0.036, 0.050, 0.01), (x, 0.048, 0.111), "M_Fenster", 0, 1)
        for x in (-0.128, 0.128):
            box((0.02, 0.09, 0.235), (x, 0.045, 0), "M_Kupfer", 0.004, 1)
    t("Stockwerk", stock)
    def wetter():
        lathe([(0.17, 0), (0.05, 0.10), (0.012, 0.18), (0.010, 0.30)], (0, 0, 0), "M_Kupfer", 12)
        for s in (-1, 1):
            rod(0.007, 0.16, (s * 0.08, 0.22, 0), "M_Gold", "x", 7, 0)
        ball(0.018, (0, 0.225, 0), "M_Gold", n=9)
        ball(0.050, (0.0, 0.34, 0), "M_Gold", 0.62, 11)
        ball(0.042, (-0.055, 0.332, 0), "M_Gold", 0.7, 10)
        ball(0.030, (0.065, 0.372, 0), "M_Gold", 0.95, 10)
        ball(0.012, (0.095, 0.366, 0), "M_Gold", n=7)
        for z in (-1, 1):
            ball(0.010, (0.055, 0.400, z * 0.018), "M_Gold", n=7)
        rohr([(-0.09, 0.335, 0), (-0.14, 0.35, 0), (-0.18, 0.385, 0)], [0.022, 0.024, 0.008], "M_Gold", 8)
    t("Wetterfrettchen", wetter)
    def turm():
        for i in range(3):
            gi.gross((0, 0.105 * i, 0), 0, stock, 1.0)
        gi.gross((0, 0.315, 0), 0, wetter, 1.0)
    t("Turmmodell", turm)
    t("Altplan", lambda: (box((0.42, 0.28, 0.008), (0, 0, 0), "M_Blau", 0, 1), [box((0.20, 0.010, 0.004), (0, y, 0.006), "M_Creme", 0, 1) for y in (-0.08, 0.02)], box((0.010, 0.11, 0.004), (-0.10, -0.03, 0.006), "M_Creme", 0, 1), box((0.010, 0.11, 0.004), (0.10, -0.03, 0.006), "M_Creme", 0, 1),
                          box((0.15, 0.010, 0.004), (-0.055, 0.065, 0.006), "M_Creme", 0, 1, rot=(0, 0, 38)), box((0.15, 0.010, 0.004), (0.055, 0.065, 0.006), "M_Creme", 0, 1, rot=(0, 0, -38))))


def samen():
    def maus():
        ball(0.105, (0, 0.06, 0), "M_FelsDunkel", 1.15, 13)
        ball(0.045, (0, 0.075, 0.085), "M_Fels", 0.85, 10)
        ball(0.018, (0, 0.085, 0.128), "M_WandRosa", n=8)
        for s in (-1, 1):
            ball(0.038, (s * 0.075, 0.165, 0.0), "M_FelsDunkel", 1.0, 9)
            ball(0.022, (s * 0.075, 0.165, 0.022), "M_WandRosa", 1.0, 8)
            ball(0.013, (s * 0.038, 0.115, 0.088), "M_Kohle", n=7)
            box((0.014, 0.024, 0.006), (s * 0.008, 0.045, 0.125), "M_Creme", 0, 1)
            ball(0.026, (s * 0.085, 0.02, 0.075), "M_WandRosa", 0.7, 8)
    t("Wuehlmaus", maus)
    def kind():
        ball(0.095, (0, 0.05, 0), "M_Hellholz", 1.2, 12)
        ball(0.085, (0, 0.155, 0.01), "M_Creme", 0.9, 12)
        ball(0.038, (0, 0.140, 0.085), "M_Creme", 0.8, 9)
        ball(0.013, (0, 0.150, 0.120), "M_Dunkel", n=7)
        for s in (-1, 1):
            ball(0.026, (s * 0.058, 0.225, 0), "M_Hellholz", 1.0, 8)
            ball(0.011, (s * 0.034, 0.175, 0.082), "M_Dunkel", n=7)
        rod(0.006, 0.18, (0.115, 0.12, 0.05), "M_Busch", "y", 6, 0)
        for i in range(5):
            ball(0.020, (0.115 + 0.026 * math.cos(P * 0.4 * i), 0.225 + 0.026 * math.sin(P * 0.4 * i), 0.05), "M_Rot", 0.8, 7)
        ball(0.016, (0.115, 0.225, 0.062), "M_Gelb", n=7)
    t("Frettchenkind", kind)
    t("Gloeckchen", lambda: (lathe([(0.075, 0), (0.060, 0.03), (0.045, 0.09), (0.0, 0.115)], (0, 0, 0), "M_Messing", 14), ball(0.020, (0, -0.005, 0), "M_Dunkel", n=8), rod(0.013, 0.13, (0, 0.17, 0), "M_Holz", "y", 8, 0.004)))
    t("Sonnentropfen", lambda: (lathe([(0, 0), (0.045, 0.045), (0.030, 0.095), (0, 0.135)], (0, -0.05, 0), "M_Glut", 10), [ball(0.012, (0.085 * math.cos(P * i / 3), 0.085 * math.sin(P * i / 3), 0), "M_Gelb", n=6) for i in range(6)]))
    def dorn():
        ball(0.055, (0, 0, 0), "M_WandRot", 1.0, 10)
        for a in range(6):
            for b in (-40, 20):
                w, u = math.radians(a * 60 + b), math.radians(b)
                d = (math.cos(w) * math.cos(u), math.sin(u), math.sin(w) * math.cos(u))
                gi_kegel(d, 0.05, 0.10, 0.014, "M_Dunkel")
    t("Dornenkugel", dorn)
    t("Goldknospe", lambda: (lathe([(0.012, 0), (0.040, 0.05), (0.028, 0.10), (0, 0.14)], (0, -0.02, 0), "M_Gold", 9), [box((0.09, 0.010, 0.035), (s * 0.05, 0.0, 0), "M_Busch", 0.004, 1, rot=(0, 0, s * 28)) for s in (-1, 1)]))
    t("Rankenblatt", lambda: lathe([(0, 0), (0.030, 0.05), (0.022, 0.10), (0, 0.15)], (0, 0, 0), "M_Busch", 5))
    def baum():
        rohr([(0, 0, 0), (0.05, 0.09, 0.02), (-0.03, 0.18, -0.01), (0.02, 0.27, 0.01), (0, 0.34, 0)], [0.034, 0.028, 0.024, 0.018, 0.012], "M_Balken", 9)
        for r, x, y, z, m in ((0.095, 0, 0.40, 0, "M_Gold"), (0.075, 0.09, 0.33, 0.02, "M_Gelb"), (0.075, -0.09, 0.32, 0.01, "M_Gelb"), (0.065, 0.02, 0.33, 0.09, "M_Gold"), (0.060, 0.0, 0.34, -0.09, "M_Gold")):
            busch(x, y - r * 0.5, z, r, m)
        for x, y, z in ((0.11, 0.27, 0.07), (-0.08, 0.27, 0.08), (0.0, 0.30, 0.15)):
            ball(0.017, (x, y, z), "M_Glut", n=7)
    t("Sonnenbaum", baum)
    t("Goldbaum", lambda: (lathe([(0.075, 0), (0.10, 0.10), (0.085, 0.10), (0, 0.09)], (0, 0, 0), "M_Ton", 14), gi.gross((0, 0.08, 0), 0, baum, 0.85)))


def requisiten_ernte():
    """Wasser, Beeren, Kueche, Hof und Jagd (Phase 4b)"""
    ernte_tiere()
    ernte_kueche()
    ernte_hof()
    ernte_wasser()


def ernte_tiere():
    def elster():
        ball(0.085, (0, 0, 0), "M_Kohle", 0.85, 12)
        ball(0.060, (0, -0.022, 0.028), "M_Creme", 0.85, 11)
        ball(0.055, (0, 0.070, 0.055), "M_Kohle", 0.95, 11)
        lathe([(0.016, 0), (0, 0.055)], (0, 0.064, 0.100), "M_Gelb", 7, rot=(90, 0, 0))
        box((0.045, 0.012, 0.15), (0, 0.015, -0.13), "M_Blau", 0.005, 1, rot=(14, 0, 0))
        for q in (-1, 1):
            ball(0.012, (q * 0.030, 0.085, 0.092), "M_Creme", n=7)
            ball(0.007, (q * 0.031, 0.086, 0.102), "M_Dunkel", n=6)
    t("Elster", elster)
    t("Fluegel", lambda: (box((0.15, 0.010, 0.085), (0.075, 0, 0), "M_Kohle", 0.004, 1), box((0.075, 0.011, 0.050), (0.075, 0.002, 0.0), "M_Creme", 0.003, 1)))
    def biene():
        ball(0.040, (0, 0, 0), "M_Gelb", 0.9, 11)
        for x in (-0.012, 0.016):
            rod(0.040, 0.011, (x, 0, 0), "M_Dunkel", "x", 12, 0)
        ball(0.024, (0.042, 0.004, 0), "M_Dunkel", 1.0, 9)
        for q in (-1, 1):
            ball(0.028, (-0.004, 0.044, q * 0.024), "M_Glas", 0.35, 9)
            ball(0.006, (0.058, 0.010, q * 0.011), "M_Creme", n=6)
    t("Biene", biene)
    def bluete():
        rod(0.008, 0.20, (0, 0.10, 0), "M_Busch", "y", 7, 0)
        box((0.09, 0.008, 0.035), (0.045, 0.07, 0), "M_Busch", 0.003, 1, rot=(0, 0, 25))
        ball(0.030, (0, 0.215, 0), "M_Gelb", 0.7, 10)
    t("Bluetenstiel", bluete)
    t("Bluetenkranz", lambda: [ball(0.032, (0.050 * math.cos(P * i / 3), 0, 0.050 * math.sin(P * i / 3)), "M_Creme", 0.45, 9) for i in range(6)])
    def frosch():
        ball(0.070, (0, 0.035, 0), "M_Busch", 0.75, 12)
        for q in (-1, 1):
            ball(0.024, (q * 0.034, 0.090, 0.030), "M_Busch", 1.0, 9)
            ball(0.015, (q * 0.034, 0.096, 0.045), "M_Creme", 1.0, 8)
            ball(0.008, (q * 0.034, 0.097, 0.058), "M_Dunkel", n=6)
            ball(0.030, (q * 0.062, 0.018, 0.012), "M_Busch", 0.7, 8)
    t("Frosch", frosch)
    def ente():
        ball(0.105, (0, 0.10, 0), "M_Gelb", 0.72, 13)
        ball(0.062, (0.075, 0.205, 0), "M_Gelb", 1.0, 11)
        lathe([(0.024, 0), (0.0, 0.055)], (0.125, 0.198, 0), "M_Erz", 7, rot=(0, 0, -90))
        ball(0.040, (-0.105, 0.135, 0), "M_Gelb", 0.8, 9)
        for z in (-1, 1):
            ball(0.010, (0.100, 0.222, z * 0.044), "M_Dunkel", n=7)
            ball(0.055, (-0.015, 0.115, z * 0.075), "M_Heu", 0.6, 9)
    t("Blechente", ente)


def requisiten_metall():
    """Minen, Schmelze, Hochofen und Dynamit (Phase 4c)"""
    def maulwurf():                                                     # faehrt nach +x
        rod(0.062, 0.13, (-0.015, 0, 0), "M_Kupfer", "x", 14, 0.012)
        for x in (-0.06, 0.03):
            rod(0.066, 0.014, (x, 0, 0), "M_Messing", "x", 14, 0.003)
        ball(0.030, (-0.02, 0.0, 0.055), "M_Glas", 0.6, 11)
        rod(0.034, 0.012, (-0.02, 0, 0.052), "M_Messing", "z", 14, 0.002)
        rod(0.014, 0.06, (-0.045, 0.075, 0), "M_Dunkel", "y", 9, 0.003)
        for q in (-1, 1):
            rod(0.030, 0.022, (-0.045, -0.055, q * 0.045), "M_Dunkel", "z", 11, 0.004)
            rod(0.030, 0.022, (0.020, -0.055, q * 0.045), "M_Dunkel", "z", 11, 0.004)
        teile = [lathe([(0.058, 0), (0.044, 0.030), (0.046, 0.034), (0.026, 0.068), (0.028, 0.072), (0, 0.105)], (0, 0, 0), "M_Metall", 9, 0.002, rot=(0, 0, -90))]
        teile += [box((0.075, 0.010, 0.014), (0.035, 0.036 * math.cos(i * 2 * P / 3), 0.036 * math.sin(i * 2 * P / 3)), "M_Dunkel", 0.002, 1) for i in range(3)]
        pivot("Bohrer", (0.055, 0, 0), teile)
    t("Dampfmaulwurf", maulwurf)
    for i, m in enumerate(("M_Erde", "M_Balken", "M_Diele", "M_Wasser")):
        t("Erdblock_%d" % (i + 1), lambda: box((0.168, 0.168, 0.15), (0, 0, 0), m, 0.028, 2))
    t("Erzknolle", lambda: [ball(r, (x, y, 0.070), "M_Erz", 0.9, 8) for x, y, r in ((0, 0, 0.052), (0.044, 0.026, 0.030), (-0.036, 0.034, 0.028), (-0.018, -0.042, 0.032))])
    t("Spiegelkristall", lambda: (box((0.27, 0.050, 0.10), (0, 0, 0), "M_Kristall", 0.018, 1), box((0.21, 0.056, 0.05), (0, 0, 0.012), "M_Glas", 0.010, 1), [ball(0.026, (q * 0.135, 0, 0), "M_Messing", 1.0, 9) for q in (-1, 1)]))
    def grubenlampe():
        rod(0.055, 0.10, (0, 0, 0), "M_Messing", "x", 14, 0.010)
        rod(0.066, 0.022, (0.05, 0, 0), "M_Kupfer", "x", 14, 0.004)
        ball(0.046, (0.05, 0, 0), "M_Gelb", 0.8, 11)
        box((0.03, 0.10, 0.03), (-0.02, -0.08, 0), "M_Dunkel", 0.006, 1)
    t("Grubenlampe", grubenlampe)
    t("Kristalldruse", lambda: (ball(0.13, (0, 0.02, 0), "M_FelsDunkel", 0.45, 11), gi.kristall(0, 0.05, 0, 0.17, "M_Kristall", 20)))
    def korb_():
        box((0.33, 0.022, 0.20), (0, 0, 0), "M_Hellholz", 0.005, 1)
        box((0.33, 0.026, 0.20), (0, 0.255, 0), "M_Rot", 0.008, 1)
        for x in (-0.155, 0.155):
            for z in (-0.09, 0.09):
                rod(0.009, 0.25, (x, 0.13, z), "M_Messing", "y", 8, 0)
        lathe([(0.03, 0), (0.012, 0.05)], (0, 0.265, 0), "M_Messing", 10)
    t("Foerderkorb", korb_)
    t("Foerderrad", lambda: (rohr([(0.115 * math.cos(2 * P * i / 28), 0.115 * math.sin(2 * P * i / 28), 0) for i in range(29)], 0.014, "M_Rot", 7), rod(0.026, 0.05, (0, 0, 0), "M_Messing", "z", 11, 0.003), [box((0.22, 0.016, 0.012), (0, 0, 0), "M_Rot", 0.003, 1, rot=(0, 0, i * 60)) for i in range(3)]))
    t("Kohlesack", lambda: (lathe([(0.055, 0), (0.075, 0.03), (0.072, 0.09), (0.048, 0.13), (0.056, 0.15)], (0, 0, 0), "M_Sack", 11, 0.004), [ball(0.026, (0.030 * math.cos(i * 1.6), 0.150, 0.030 * math.sin(i * 1.6)), "M_Kohle", 0.8, 7) for i in range(4)], ball(0.030, (0, 0.158, 0), "M_Kohle", 0.8, 7)))
    def fahrer():
        frettchen(0, 0, 0, 0.30, "M_Hellholz")
        lathe([(0.062, 0), (0.060, 0.028), (0.036, 0.052), (0, 0.058)], (0, 0.250, 0.008), "M_Gelb", 13, 0.003)
        rod(0.016, 0.02, (0, 0.272, 0.066), "M_Creme", "z", 10, 0.002)
    t("Lorenfahrer", fahrer)
    diamant = lambda: lathe([(0, 0), (0.095, 0.095), (0.062, 0.135), (0, 0.135)], (0, -0.07, 0), "M_Kristall", 8)
    t("Rohdiamant", diamant)
    t("Glocke", lambda: (lathe([(0.03, 0), (0.075, -0.02), (0.098, -0.10), (0.115, -0.22), (0.165, -0.32), (0.170, -0.34), (0.145, -0.34), (0.09, -0.22), (0, -0.05)], (0, 0, 0), "M_Messing", 20, 0.003), rod(0.022, 0.05, (0, 0.015, 0), "M_Dunkel", "y", 9, 0.003), rod(0.010, 0.25, (0, -0.22, 0), "M_Dunkel", "y", 7, 0), ball(0.036, (0, -0.355, 0), "M_Dunkel", 1.0, 10)))
    t("Schmiedehammer_klein", lambda: (rod(0.011, 0.30, (0, 0, 0), "M_Hellholz", "y", 8, 0), rod(0.034, 0.11, (0, 0.15, 0), "M_Kupfer", "x", 12, 0.006)))
    def rakete(m, k):
        rod(0.042, 0.17, (0, 0.13, 0), m, "y", 12, 0.004)
        for y in (0.07, 0.19):
            rod(0.044, 0.018, (0, y, 0), k, "y", 12, 0.002)
        lathe([(0.056, 0), (0, 0.095)], (0, 0.215, 0), k, 12, 0.002)
        for i in range(3):
            a = i * 2 * P / 3
            box((0.050, 0.070, 0.008), (0.056 * math.cos(a), 0.055, 0.056 * math.sin(a)), k, 0.003, 1, rot=(0, -120 * i, 0), top=0.4)
    t("Rakete", lambda: rakete("M_Rot", "M_Gelb"))
    t("Blechdose", lambda: (rod(0.055, 0.11, (0, 0.055, 0), "M_Metall", "y", 13, 0.004), rod(0.057, 0.045, (0, 0.055, 0), "M_Blau", "y", 13, 0.002), box((0.08, 0.004, 0.07), (0.045, 0.125, 0), "M_Metall", 0.002, 1, rot=(0, 0, 35))))
    t("Zuendholz", lambda: (rod(0.006, 0.13, (0, 0.03, 0), "M_Hellholz", "y", 6, 0), ball(0.015, (0, -0.035, 0), "M_Glut", 1.2, 8)))
    t("Feuerwerksrohr", lambda: (lathe([(0.075, 0), (0.062, 0.02), (0.060, 0.15), (0.066, 0.16), (0.050, 0.16), (0.048, 0.06), (0, 0.06)], (0, 0, 0), "M_DachWerk", 14, 0.003), rod(0.064, 0.016, (0, 0.05, 0), "M_Messing", "y", 14, 0.002)))
    # Meisterstuecke
    t("Leuchtdruse", lambda: (ball(0.15, (0, 0.05, 0), "M_FelsDunkel", 0.55, 11), gi.kristall(0, 0.09, 0, 0.24, "M_Kristall", 20)))
    t("Grubendiamant", lambda: (lathe([(0.10, 0), (0.07, 0.03), (0.045, 0.07), (0.055, 0.09)], (0, 0, 0), "M_Gold", 12, 0.003), gi.gross((0, 0.21, 0), 0, diamant, 1.6)))
    def glockenstuhl():
        for q in (-1, 1):
            box((0.035, 0.42, 0.05), (q * 0.15, 0.21, 0), "M_Balken", 0.008, 1)
        box((0.38, 0.04, 0.06), (0, 0.43, 0), "M_Balken", 0.008, 1)
        lathe([(0.02, 0), (0.05, -0.013), (0.065, -0.07), (0.077, -0.15), (0.11, -0.22), (0.112, -0.235), (0.09, -0.23), (0, -0.04)], (0, 0.40, 0), "M_Gold", 18, 0.002)
        ball(0.022, (0, 0.155, 0), "M_Dunkel", 1.0, 9)
    t("Glockenstuhl", glockenstuhl)
    def drahtfrettchen():                                               # aus einem Stueck Stahldraht gebogen
        p = [(-0.20, 0.02), (-0.24, 0.10), (-0.17, 0.13), (-0.12, 0.06), (-0.10, 0.18), (-0.06, 0.27), (-0.07, 0.36), (-0.03, 0.39), (0.0, 0.36), (0.04, 0.39), (0.075, 0.36), (0.13, 0.31), (0.08, 0.27), (0.06, 0.20), (0.12, 0.17), (0.06, 0.13), (0.08, 0.03), (0.13, 0.01), (-0.02, 0.01), (-0.12, 0.01)]
        q = []
        for i in range(len(p) - 1):
            a, b, c, d = p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]
            for k in range(5):
                u = k / 5
                q.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * u + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * u * u + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * u ** 3) for j in (0, 1)))
        rohr([(x, y + 0.02, 0) for x, y in q], 0.014, "M_Metall", 7)
        ball(0.014, (0.045, 0.345, 0), "M_Gold", 1.0, 8)
    t("Drahtfrettchen", drahtfrettchen)
    t("Goldrakete", lambda: gi.gross((0, 0.02, 0), 0, lambda: rakete("M_Gold", "M_Rot"), 1.35))


def requisiten_fest():
    """Lager, Taverne, Bad, Wohnen, Theater, Wissen und Feste (Phase 4d)"""
    def kahn():
        box((1.62, 0.10, 0.44), (0, 0.0, 0), "M_Hellholz", 0.03, 2)
        for q in (-1, 1):
            box((0.10, 0.13, 0.36), (q * 0.82, 0.03, 0), "M_Rot", 0.03, 2, rot=(0, 0, -q * 25))
            box((1.60, 0.05, 0.03), (0, 0.06, q * 0.215), "M_Balken", 0.008, 1)
        for x in (-3, -2, -1, 1, 2, 3):
            box((0.19, 0.012, 0.34), (x * 0.235, 0.055, 0), "M_Diele", 0.003, 1)
        rod(0.015, 0.34, (0, 0.22, -0.12), "M_Balken", "y", 8, 0)
        box((0.13, 0.085, 0.008), (0.07, 0.345, -0.12), "M_Gelb", 0.002, 1)
    t("Lastkahn", kahn)
    def kiste_(m, r):
        box((0.21, 0.118, 0.24), (0, 0.06, 0), m, 0.010, 1)
        for y in (0.022, 0.098):
            box((0.218, 0.020, 0.248), (0, y, 0), r, 0.004, 1)
        for x in (-0.095, 0.095):
            box((0.022, 0.118, 0.250), (x, 0.06, 0), r, 0.004, 1)
    t("Packkiste", lambda: kiste_("M_Hellholz", "M_Balken"))
    t("Kistenklappe", lambda: (box((0.36, 0.265, 0.022), (0, 0, 0), "M_Hellholz", 0.008, 1), [box((0.365, 0.028, 0.030), (0, y, 0), "M_Balken", 0.004, 1) for y in (-0.10, 0.10)], box((0.030, 0.30, 0.028), (0, 0, 0), "M_Balken", 0.004, 1, rot=(0, 0, 48)), ball(0.018, (0, -0.10, 0.022), "M_Messing", 1.0, 8)))
    def disco(y=0.0):
        ball(0.155, (0, y, 0), "M_Metall", 1.0, 16)
        for i in range(1, 6):
            w = P * i / 6
            n = max(5, round(13 * math.sin(w)))
            for k in range(n):
                a = 2 * P * k / n + i
                box((0.044, 0.044, 0.010), (0.155 * math.sin(w) * math.sin(a), y + 0.155 * math.cos(w), 0.155 * math.sin(w) * math.cos(a)), ("M_Glas", "M_Creme", "M_Kristall", "M_Blau")[(k + i) % 4], 0.003, 1, rot=(math.degrees(w) - 90, math.degrees(a), 0))
    t("Discokugel", disco)
    for i, m in enumerate(("M_Rot", "M_Gelb", "M_Busch")):
        def kind():
            frettchen(0, 0, 0, 0.24, "M_Hellholz" if i % 2 else "M_Creme")
            rohr([(0.075 * math.cos(2 * P * k / 20), 0.055, 0.075 * math.sin(2 * P * k / 20)) for k in range(21)], 0.024, m, 8)
        t("Badekind_%d" % (i + 1), kind)
        t("Faehnchen_%d" % (i + 1), lambda: (rod(0.014, 0.62, (0, 0.31, 0), "M_Hellholz", "y", 8, 0), box((0.20, 0.13, 0.012), (0.10, 0.54, 0), m, 0.004, 1), ball(0.024, (0, 0.63, 0), "M_Gold", 1.0, 8)))
    t("Strumpf", lambda: (box((0.110, 0.200, 0.058), (0, -0.095, 0), "M_Creme", 0.018, 2), box((0.175, 0.080, 0.058), (0.034, -0.205, 0), "M_Creme", 0.028, 2)))
    def schaf(m="M_Creme", g="M_Balken"):                               # Frettchen im Schafspelz, schaut nach -x
        for x, y, z, r in ((0, 0.115, 0, 0.082), (0.055, 0.125, 0.02, 0.058), (-0.05, 0.13, 0.015, 0.056), (0.01, 0.16, 0.0, 0.062), (0.05, 0.10, -0.03, 0.052), (-0.03, 0.10, 0.045, 0.050), (0.03, 0.10, 0.05, 0.048)):
            ball(r, (x, y, z), m, 0.95, 9)
        ball(0.050, (-0.115, 0.155, 0), g, 0.95, 11)
        ball(0.030, (-0.150, 0.143, 0), g, 0.85, 9)
        ball(0.009, (-0.178, 0.148, 0), "M_Dunkel", n=6)
        ball(0.032, (-0.105, 0.195, 0), m, 0.8, 8)
        for q in (-1, 1):
            ball(0.016, (-0.100, 0.190, q * 0.040), g, 1.0, 7)
            ball(0.008, (-0.150, 0.166, q * 0.026), "M_Dunkel", n=6)
            for x in (-0.05, 0.05):
                rod(0.013, 0.06, (x, 0.03, q * 0.035), g, "y", 7, 0.002)
    t("Schaefchen", schaf)
    t("Gatter", lambda: ([box((0.030, 0.23, 0.030), (0, 0.115, q * 0.13), "M_Creme", 0.006, 1) for q in (-1, 1)], [box((0.018, 0.026, 0.34), (0, y, 0), "M_Creme", 0.005, 1) for y in (0.08, 0.17)]))
    t("Eisstein", lambda: (box((0.100, 0.100, 0.035), (0, 0, 0), "M_Kristall", 0.016, 2), [box((0.074, 0.010, 0.010), (0, 0, 0.018), "M_Creme", 0.002, 1, rot=(0, 0, i * 60)) for i in range(3)]))
    for n, m in (("rot", "M_Rot"), ("blau", "M_Blau"), ("gelb", "M_Gelb")):
        def tier():
            ball(0.036, (0, 0, 0), m, 0.85, 11)
            for i in range(6):
                ball(0.010, (0.040 * math.cos(i * P / 3), 0.036 * math.sin(i * P / 3), 0), m, 1.0, 6)
            for q in (-1, 1):
                ball(0.012, (q * 0.013, 0.008, 0.030), "M_Creme", 1.0, 8)
                ball(0.006, (q * 0.013, 0.008, 0.041), "M_Dunkel", n=6)
        t("Tierchen_" + n, tier)
    t("Eierloeffel", lambda: (lathe([(0, 0.0), (0.15, 0.012), (0.185, 0.034), (0.172, 0.040), (0.14, 0.022), (0, 0.012)], (0, 0, 0), "M_Hellholz", 20, 0.003), box((0.055, 0.030, 0.62), (0, 0.012, 0.46), "M_Hellholz", 0.012, 1)))
    t("Ei", lambda: ball(0.058, (0, 0, 0), "M_Creme", 1.22, 13))
    t("Lukashammer", lambda: (rod(0.018, 0.62, (0, 0, 0), "M_Hellholz", "y", 8, 0), rod(0.075, 0.24, (0, 0.30, 0), "M_Balken", "x", 13, 0.012), [rod(0.079, 0.020, (x, 0.30, 0), "M_Messing", "x", 13, 0.002) for x in (-0.09, 0.09)]))
    # Meisterstuecke und Erinnerungen
    t("Goldkiste", lambda: gi.gross((0, 0, 0), 25, lambda: kiste_("M_Gold", "M_Messing"), 1.35))
    t("Discotisch", lambda: (gi.gross((0, 0.23, 0), 0, disco, 0.95), lathe([(0.10, 0), (0.06, 0.03), (0.035, 0.09)], (0, 0, 0), "M_Messing", 14, 0.002)))
    t("Goldente", lambda: gi.gross((0, 0, 0), -25, lambda: (ball(0.105, (0, 0.09, 0), "M_Gold", 0.78, 13), ball(0.062, (0.075, 0.20, 0), "M_Gold", 1.0, 11), lathe([(0.024, 0), (0.0, 0.055)], (0.125, 0.195, 0), "M_Kupfer", 7, rot=(0, 0, -90)), ball(0.040, (-0.105, 0.13, 0), "M_Gold", 0.8, 9), [ball(0.010, (0.10, 0.215, z * 0.044), "M_Dunkel", n=7) for z in (-1, 1)]), 1.3))
    t("Goldsocke", lambda: (box((0.110, 0.20, 0.058), (0, 0.23, 0), "M_Gold", 0.018, 2), box((0.175, 0.080, 0.058), (0.034, 0.12, 0), "M_Gold", 0.028, 2), [box((0.118, 0.022, 0.066), (0, 0.27 - i * 0.05, 0), "M_Rot", 0.004, 1) for i in range(2)], rod(0.012, 0.10, (0.03, 0.05, 0), "M_Messing", "y", 8, 0), rod(0.07, 0.02, (0.03, 0.01, 0), "M_Messing", "y", 14, 0.003)))
    t("Schattenmaske", lambda: (box((0.30, 0.34, 0.02), (0, 0.22, 0), "M_Creme", 0.02, 1), box((0.34, 0.04, 0.06), (0, 0.03, 0), "M_Gold", 0.008, 1), gi.gross((0, 0.08, 0.02), 0, lambda: frettchen(0, 0, 0, 0.30, "M_Dunkel"), 1.0)))
    t("Goldschaf", lambda: gi.gross((0.02, 0, 0), 20, lambda: schaf("M_Gold", "M_Balken"), 1.35))
    def kreisel():
        rohr([(0.13 * math.cos(2 * P * k / 28), 0.20 + 0.13 * math.sin(2 * P * k / 28), 0) for k in range(29)], 0.020, "M_Metall", 8)
        for k in range(6):
            a = k * P / 3 + 0.5
            box((0.055, 0.050, 0.055), (0.13 * math.cos(a), 0.20 + 0.13 * math.sin(a), 0), "M_Kupfer", 0.006, 1, rot=(0, 0, math.degrees(a)))
        ball(0.040, (0, 0.20, 0), "M_Kristall", 1.0, 11)
        lathe([(0.10, 0), (0.05, 0.02), (0.02, 0.06)], (0, 0, 0), "M_Messing", 14, 0.002)
    t("Kreiselmodell", kreisel)
    t("Kometglas", lambda: (lathe([(0.11, 0), (0.09, 0.025), (0.05, 0.05)], (0, 0, 0), "M_Messing", 14, 0.002), ball(0.045, (0.07, 0.30, 0), "M_Gold", 1.0, 11), rohr([(0.07, 0.30, 0), (0.0, 0.27, 0), (-0.06, 0.20, 0), (-0.05, 0.11, 0), (0, 0.04, 0)], [0.040, 0.034, 0.026, 0.018, 0.012], "M_Kristall", 9)))


def beere(r, m):
    ball(r, (0, 0, 0), m, 1.0, 13)
    for i in range(5):
        box((r * 0.55, r * 0.10, r * 0.26), (r * 0.26 * math.cos(P * 0.4 * i), r * 0.98, r * 0.26 * math.sin(P * 0.4 * i)), "M_Busch", 0.002, 1, rot=(0, -72 * i, -14))


def ernte_kueche():
    def tuch():
        lathe([(0.17, 0.0), (0.175, 0.012), (0.10, -0.006), (0, -0.012)], (0, 0, 0), "M_Rot", 22)
        lathe([(0.178, -0.012), (0.196, 0.004), (0.178, 0.020), (0.165, 0.004), (0.178, -0.012)], (0, 0, 0), "M_Hellholz", 22)
    t("Sprungtuch", tuch)
    t("Goldbeere", lambda: beere(0.13, "M_Gold"))
    def torte(r, h, m, sahne):
        lathe([(r, 0), (r, h - 0.012), (r - 0.012, h), (0, h)], (0, 0, 0), m, 28)
        n = int(r * 90)
        for i in range(n):
            ball(0.017, (r * math.cos(2 * P * i / n), 0.010, r * math.sin(2 * P * i / n)), sahne, 0.9, 7)
        lathe([(r + 0.004, h * 0.45), (r + 0.006, h * 0.55), (r + 0.004, h * 0.65)], (0, 0, 0), "M_Rot", 28)
    for i, (r, h) in enumerate(((0.27, 0.12), (0.19, 0.11), (0.115, 0.10))):
        t("Torte_%d" % i, lambda: torte(r, h, "M_WandRosa" if i == 1 else "M_Creme", "M_Creme" if i == 1 else "M_WandRosa"))
    t("Tortenerdbeere", lambda: (lathe([(0, -0.035), (0.026, -0.008), (0.028, 0.012), (0, 0.022)], (0, 0.03, 0), "M_Rot", 10), [box((0.026, 0.004, 0.012), (0.012 * math.cos(P * 0.5 * i), 0.054, 0.012 * math.sin(P * 0.5 * i)), "M_Busch", 0, 1, rot=(0, -90 * i, -10)) for i in range(4)]))
    def fest():
        y = 0
        for i, (r, h) in enumerate(((0.17, 0.09), (0.12, 0.08), (0.07, 0.07))):
            gi.gross((0, y, 0), 0, lambda: torte(r, h, "M_WandRosa" if i == 1 else "M_Creme", "M_Creme" if i == 1 else "M_WandRosa"), 1.0)
            y += h
        gi.gross((0, y + 0.035, 0), 0, lambda: beere(0.034, "M_Gold"), 1.0)
    t("Festtorte", fest)
    def lok():
        box((0.34, 0.05, 0.17), (0, 0.065, 0), "M_Eisen", 0.012, 1)
        rod(0.070, 0.20, (0.05, 0.155, 0), "M_Rot", "x", 16, 0.008)
        rod(0.074, 0.016, (0.09, 0.155, 0), "M_Messing", "x", 16, 0)
        lathe([(0.020, 0), (0.026, 0.09), (0.042, 0.13), (0.028, 0.13)], (0.11, 0.20, 0), "M_Dunkel", 12)
        ball(0.026, (0.02, 0.232, 0), "M_Messing", n=9)
        box((0.12, 0.18, 0.16), (-0.11, 0.17, 0), "M_Rot", 0.012, 1)
        box((0.16, 0.022, 0.20), (-0.11, 0.27, 0), "M_Dunkel", 0.008, 1)
        for z in (-1, 1):
            box((0.06, 0.06, 0.006), (-0.11, 0.20, z * 0.081), "M_Fenster", 0, 1)
            for x in (-0.10, 0.02, 0.12):
                rod(0.040, 0.020, (x, 0.040, z * 0.085), "M_Messing", "z", 14, 0.003)
    t("Kuechenlok", lok)
    def wagen():
        box((0.26, 0.035, 0.18), (0, 0.075, 0), "M_Holz", 0.008, 1)
        lathe([(0.075, 0), (0.105, 0.045), (0.095, 0.045), (0, 0.012)], (0, 0.092, 0), "M_Creme", 18)
        for z in (-1, 1):
            for x in (-0.08, 0.08):
                rod(0.034, 0.020, (x, 0.036, z * 0.080), "M_Messing", "z", 12, 0.003)
        rod(0.008, 0.09, (0.17, 0.060, 0), "M_Eisen", "x", 6, 0)
    t("Kuechenwagen", wagen)
    def pinsel():
        rod(0.014, 0.28, (0, 0.24, 0), "M_Hellholz", "y", 9, 0.004)
        box((0.085, 0.045, 0.030), (0, 0.095, 0), "M_Messing", 0.004, 1)
        box((0.080, 0.075, 0.026), (0, 0.040, 0), "M_Sack", 0.006, 1)
    t("Bratenpinsel", pinsel)
    def haube():
        lathe([(0.125, 0), (0.120, 0.05), (0.075, 0.10), (0, 0.115)], (0, 0, 0), "M_Metall", 20)
        ball(0.018, (0, 0.125, 0), "M_Gold", n=9)
    t("Servierhaube", haube)


def ernte_hof():
    def garbe():
        for q in (0, 180):
            lathe([(0.085, 0), (0.035, 0.12), (0.095, 0.27), (0.060, 0.30), (0, 0.29)], (0, 0, 0), "M_Heu", 11, wobble=0.012, rot=(0, q, 0))
        lathe([(0.044, 0.105), (0.050, 0.12), (0.044, 0.135)], (0, 0, 0), "M_Rot", 12)
        for i in range(9):
            a = 2 * P * i / 9
            ball(0.018, (0.080 * math.cos(a), 0.300, 0.080 * math.sin(a)), "M_Gelb", 1.7, 7)
    t("Garbe", garbe)
    def muehle():
        lathe([(0.34, 0), (0.30, 0.10), (0.21, 0.86), (0, 0.88)], (0, 0, 0), "M_Wand", 14, 0.008)
        for i in range(7):
            a = 2 * P * i / 7
            box((0.035, 0.80, 0.03), (0.262 * math.cos(a), 0.46, 0.262 * math.sin(a)), "M_Balken", 0.006, 1, rot=(0, -math.degrees(a) + 90, 0))
        box((0.15, 0.24, 0.05), (0, 0.13, 0.31), "M_Tuer", 0.015, 1)
        box((0.10, 0.10, 0.04), (0, 0.56, 0.235), "M_Fenster", 0.01, 1)
    t("Muehlenturm", muehle)
    t("Muehlenkopf", lambda: (lathe([(0.25, 0), (0.22, 0.10), (0, 0.30)], (0, 0, 0), "M_DachEssen", 14), rod(0.030, 0.40, (0, 0.10, 0.16), "M_Balken", "z", 9, 0), box((0.02, 0.16, 0.30), (0, 0.10, -0.30), "M_Rot", 0.004, 1)))
    def kreuz():
        ball(0.045, (0, 0, 0.02), "M_Messing", n=10)
        for i in range(4):
            a = P * i / 2
            c, d = math.cos(a), math.sin(a)
            box((0.52, 0.026, 0.018), (0.27 * c, 0.27 * d, 0), "M_Balken", 0, 1, rot=(0, 0, math.degrees(a)))
            box((0.36, 0.12, 0.008), (0.33 * c - 0.055 * d, 0.33 * d + 0.055 * c, 0.004), "M_Creme", 0, 1, rot=(0, 0, math.degrees(a)))
    t("Muehlenkreuz", kreuz)
    def dresch():
        for q in (-1, 1):
            box((0.10, 0.90, 0.46), (q * 0.42, 0.45, 0), "M_DachWerk", 0.02, 1)
            rod(0.10, 0.05, (q * 0.49, 0.55, 0), "M_Messing", "x", 16, 0.006)
        box((0.98, 0.30, 0.50), (0, 1.02, 0), "M_DachWerk", 0.03, 2)
        box((0.80, 0.06, 0.03), (0, 1.02, 0.26), "M_Messing", 0.008, 1)
        lathe([(0.05, 0), (0.05, 0.22), (0.075, 0.26), (0.05, 0.26)], (0.28, 1.16, -0.05), "M_Dunkel", 12)
    t("Dreschmaschine", dresch)
    t("Dreschwalze", lambda: (rod(0.10, 0.66, (0, 0, 0), "M_Eisen", "x", 14, 0.008), [box((0.60, 0.035, 0.026), (0, 0.105 * math.sin(P * i / 4), 0.105 * math.cos(P * i / 4)), "M_Messing", 0.004, 1, rot=(-45 * i, 0, 0)) for i in range(8)]))
    # Strohfrettchen: flach von vorn, jedes Teil um seinen Mittelpunkt
    def bauch():
        lathe([(0.10, -0.16), (0.155, -0.06), (0.125, 0.10), (0.06, 0.17), (0, 0.18)], (0, 0, 0), "M_Heu", 14, wobble=0.006)
        for y in (-0.08, 0.07):
            lathe([(0.142, y - 0.012), (0.150, y), (0.142, y + 0.012)], (0, 0, 0), "M_Rot", 14)
    def kopf():
        ball(0.115, (0, 0, 0), "M_Heu", 0.88, 13)
        ball(0.055, (0, -0.030, 0.085), "M_Creme", 0.8, 10)
        ball(0.018, (0, -0.015, 0.135), "M_Dunkel", n=7)
        for q in (-1, 1):
            ball(0.040, (q * 0.080, 0.090, 0), "M_Heu", 1.0, 9)
            ball(0.015, (q * 0.045, 0.025, 0.098), "M_Dunkel", n=7)
    def arm():
        rohr([(0.0, 0.10, 0), (0.030, 0.02, 0.01), (0.10, -0.06, 0.02)], [0.036, 0.034, 0.026], "M_Heu", 8)
        ball(0.034, (0.105, -0.065, 0.02), "M_Creme", 0.9, 9)
    def bein():
        rohr([(0.0, 0.10, 0), (0, -0.04, 0), (0.07, -0.08, 0.02)], [0.045, 0.040, 0.034], "M_Heu", 8)
        ball(0.036, (0.085, -0.080, 0.02), "M_Creme", 0.8, 9)
    def schwanz():
        rohr([(-0.13, -0.10, 0), (-0.02, -0.12, 0), (0.08, -0.03, 0), (0.07, 0.10, 0), (0.0, 0.15, 0)], [0.030, 0.042, 0.052, 0.045, 0.012], "M_Heu", 9)
        ball(0.020, (0.0, 0.15, 0), "M_Creme", n=8)
    teile = {"Bauch": bauch, "Kopf": kopf, "Arm": arm, "Bein": bein, "Schwanz": schwanz}
    for n, f in teile.items():
        t("Stroh" + n, f)
    def ganz():
        for f, x, y, z, w in ((bauch, 0, 0.26, 0, 0), (kopf, 0, 0.52, 0.01, 0), (arm, 0.12, 0.33, 0.03, 0), (arm, -0.12, 0.33, 0.03, 180), (bein, 0.07, 0.10, 0.02, 0), (bein, -0.07, 0.10, 0.02, 180), (schwanz, 0.22, 0.22, -0.05, 0)):
            gi.gross((x, y, z), w, f, 1.0)
    t("Strohfrettchen", lambda: gi.gross((0, 0, 0), 0, ganz, 0.72))
    def gold():
        lathe([(0.17, 0), (0.17, 0.03), (0, 0.03)], (0, 0.20, 0), "M_Gold", 24, rot=(90, 0, 0))
        lathe([(0.12, 0.03), (0.12, 0.038), (0, 0.038)], (0, 0.20, 0), "M_Rot", 22, rot=(90, 0, 0))
        lathe([(0.055, 0.038), (0.055, 0.046), (0, 0.046)], (0, 0.20, 0), "M_Gold", 18, rot=(90, 0, 0))
        rod(0.008, 0.26, (0, 0.20, 0.16), "M_Messing", "z", 7, 0)
        for q in (0, 90):
            box((0.05, 0.004, 0.06), (0, 0.20, 0.27), "M_Creme", 0, 1, rot=(0, 0, q))
        for q in (-1, 1):
            rod(0.012, 0.24, (q * 0.09, 0.09, -0.03), "M_Hellholz", "y", 7, 0)
    t("Goldscheibe", gold)
    def hecke():
        frettchen(0, 0.05, 0, 0.40, "M_Busch")
        lathe([(0.15, 0), (0.17, 0.05), (0.14, 0.05), (0, 0.045)], (0, 0, 0), "M_Ton", 16)
    t("Heckenfrettchen", hecke)
    t("Heckenschere", lambda: (box((0.022, 0.20, 0.008), (-0.018, 0.10, 0), "M_Metall", 0.002, 1, rot=(0, 0, 9)), box((0.022, 0.20, 0.008), (0.018, 0.10, 0.006), "M_Metall", 0.002, 1, rot=(0, 0, -9)),
                               rod(0.014, 0.12, (-0.035, -0.06, 0), "M_Rot", "y", 8, 0.004), rod(0.014, 0.12, (0.035, -0.06, 0), "M_Rot", "y", 8, 0.004), ball(0.014, (0, 0.0, 0.008), "M_Messing", n=8)))


def ernte_wasser():
    def rad8(r, n, dick):
        rohr([(r * math.cos(2 * P * i / 36), r * math.sin(2 * P * i / 36), 0) for i in range(37)], 0.014, "M_Kupfer", 7)
        for i in range(n):
            a = 2 * P * i / n
            box((r, dick, dick), (r * 0.5 * math.cos(a), r * 0.5 * math.sin(a), 0), "M_Holz", 0, 1, rot=(0, 0, math.degrees(a)))
        rod(r * 0.10, 0.10, (0, 0, 0), "M_Messing", "z", 14, 0.006)
    t("Riesenrad", lambda: rad8(0.52, 6, 0.024))
    def gondel(m="M_Rot"):
        lathe([(0.070, 0), (0.092, 0.03), (0.095, 0.085), (0.085, 0.085), (0.080, 0.03), (0, 0.02)], (0, -0.20, 0), m, 16)
        for q in (-1, 1):
            rod(0.006, 0.13, (q * 0.085, -0.055, 0), "M_Messing", "y", 6, 0)
        lathe([(0.115, 0), (0, 0.055)], (0, 0.0, 0), "M_Creme", 14)
    for i, m in enumerate(("M_Rot", "M_Blau", "M_Gelb")):
        t("Gondel_%d" % i, lambda: gondel(m))
    def modell():
        gi.gross((0, 0.27, 0), 0, lambda: rad8(0.20, 6, 0.014), 1.0)
        for i in range(6):
            a = 2 * P * i / 6
            lathe([(0.030, 0), (0.036, 0.035), (0, 0.030)], (0.20 * math.cos(a), 0.235 + 0.20 * math.sin(a), 0), ("M_Rot", "M_Blau", "M_Gelb")[i % 3], 10)
        for q in (-1, 1):
            box((0.018, 0.30, 0.018), (q * 0.07, 0.14, -0.05), "M_Gold", 0, 1, rot=(0, 0, q * 26))
        box((0.34, 0.02, 0.16), (0, 0.01, 0), "M_Marmor", 0.006, 1)
    t("Riesenradmodell", modell)
    def boot(m):
        import gen_modelle as M
        v = [(-0.15, 0.05, 0), (0.15, 0.05, 0), (0, 0.0, 0.0), (-0.085, 0.0, 0), (0.085, 0.0, 0), (0, 0.045, 0.065), (0, 0.045, -0.065), (0, 0.16, 0), (-0.075, 0.045, 0), (0.075, 0.045, 0)]
        f = [(0, 3, 5), (3, 4, 5), (4, 1, 5), (3, 0, 6), (4, 3, 6), (1, 4, 6), (8, 5, 7), (5, 9, 7), (6, 8, 7), (9, 6, 7), (0, 5, 6), (1, 6, 5)]
        M.finish(M.mesh("Boot", v, f), 0.002, 1, m)
    t("Papierboot", lambda: boot("M_Creme"))
    t("Goldboot", lambda: (gi.gross((0, 0.10, 0), 0, lambda: boot("M_Gold"), 1.25), [lathe([(0.17 - 0.05 * i, 0), (0.17 - 0.05 * i, 0.035), (0, 0.035)], (0, 0.035 * i, 0), "M_Wasser", 18) for i in range(2)]))
    def boje():
        lathe([(0.0, -0.03), (0.045, 0.0), (0.040, 0.03), (0.012, 0.09), (0, 0.10)], (0, 0, 0), "M_Rot", 12)
        lathe([(0.042, 0.022), (0.030, 0.050), (0.020, 0.050)], (0, 0.002, 0), "M_Creme", 12)
    t("Boje", boje)
    def leck():
        rod(0.055, 0.80, (0, 0, 0), "M_Rohr", "x", 16, 0)
        for q in (-1, 1):
            rod(0.072, 0.04, (q * 0.38, 0, 0), "M_Messing", "x", 16, 0.005)
    t("Rohrstueck", leck)
    t("Flicken", lambda: (box((0.10, 0.085, 0.022), (0, 0, 0), "M_Messing", 0.010, 1), [ball(0.008, (x, y, 0.013), "M_Eisen", n=6) for x in (-0.036, 0.036) for y in (-0.028, 0.028)]))


def gi_kegel(d, r0, r1, dick, m):
    """Spitze entlang der Richtung d"""
    from mathutils import Vector
    v = Vector((d[0], -d[2], d[1]))
    e = v.to_track_quat("Z", "Y").to_euler()
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=dick, radius2=0, depth=r1 - r0 + 0.02, location=v * ((r0 + r1) / 2 - 0.005), rotation=e)
    import gen_modelle as M
    M.finish(bpy.context.object, 0, 1, m)


def holz():
    def scheibe():
        lathe([(0.80, 0), (0.82, 0.03), (0.80, 0.07), (0, 0.07)], (0, 0, 0), "M_Holz", 30, 0.008)
        for i in range(8):
            box((0.30, 0.012, 0.03), (0.60 * math.cos(P * i / 4 + 0.39), 0.074, 0.60 * math.sin(P * i / 4 + 0.39)), "M_Balken", 0, 1, rot=(0, -45 * i - 22, 0))
        lathe([(0.10, 0.07), (0.08, 0.13), (0, 0.14)], (0, 0, 0), "M_Metall", 12)
    t("Drehscheibe", scheibe)
    t("Ast", lambda: (lathe([(0.055, 0), (0.048, 0.10), (0, 0.105)], (0, 0, 0), "M_Balken", 11), lathe([(0.036, 0.104), (0, 0.108)], (0, 0, 0), "M_Hellholz", 11),
                      lathe([(0.018, 0.108), (0, 0.111)], (0, 0, 0), "M_Erz", 9)))
    def presse():
        for s in (-1, 1):
            box((0.10, 1.10, 0.14), (s * 0.40, 0.55, 0), "M_Eisen", 0.02, 1)
            for y in (0.12, 0.98):
                box((0.13, 0.05, 0.17), (s * 0.40, y, 0), "M_Messing", 0.01, 1)
        box((0.96, 0.14, 0.18), (0, 1.12, 0), "M_Eisen", 0.03)
        rod(0.13, 0.34, (0, 1.34, 0), "M_Messing", "y", 16, 0.015)
        rohr([(0.10, 1.46, 0), (0.36, 1.50, 0), (0.56, 1.36, -0.05), (0.60, 0.70, -0.10)], 0.032, "M_Rohr", 8)
    t("Dampfpresse", presse)
    t("Fallbeil", lambda: (rod(0.045, 0.60, (0, 0.40, 0), "M_Metall", "y", 10, 0), box((0.34, 0.12, 0.16), (0, 0.12, 0), "M_Eisen", 0.02, 1), box((0.30, 0.14, 0.05), (0, 0.0, 0), "M_Metall", 0.008, 1, top=2.2)))
    def band():
        box((2.6, 0.05, 0.34), (0, -0.03, 0), "M_Dunkel", 0.015, 1)
        for i in range(9):
            rod(0.045, 0.38, (-1.28 + 0.32 * i, -0.075, 0), "M_Eisen", "z", 10, 0.006)
        for s in (-1, 1):
            box((2.66, 0.06, 0.03), (0, -0.06, s * 0.20), "M_Messing", 0.01, 1)
    t("Laufband", band)
    for n, r in enumerate((0.075, 0.115, 0.155)):
        t("Rundholz_%d" % n, lambda: (rod(r, 0.30, (0, 0.15, 0), "M_Balken", "y", 14, 0.008), rod(r * 0.86, 0.306, (0, 0.15, 0), "M_Hellholz", "y", 14, 0), rod(r * 0.45, 0.309, (0, 0.15, 0), "M_Diele", "y", 12, 0)))
    def halb(s):
        """Haelfte des Riesenstamms, Schnittflaeche bei z = 0"""
        vs = 18
        import gen_modelle as M
        ring = [(math.cos(P * i / vs), math.sin(P * i / vs)) for i in range(vs + 1)]
        v = [(x, 0.30 * a, s * 0.30 * b) for x in (-1.15, 1.15) for a, b in ring]
        n = vs + 1
        f = [(i, i + 1, n + i + 1, n + i) for i in range(vs)] + [(0, n, 2 * n - 1, vs), tuple(range(n)), tuple(range(n, 2 * n))]
        M.finish(M.mesh("Halb", v, f), 0.01, 1, "M_Balken", 50.0)
        box((2.28, 0.52, 0.02), (0, 0, s * 0.008), "M_Hellholz", 0.005, 1)
        for x in (-1.155, 1.155):
            v2 = [(x, 0.27 * a, s * 0.27 * b) for a, b in ring]
            M.finish(M.mesh("Schnitt", v2, [tuple(range(n))]), 0, 1, "M_Hellholz")
    t("Riesenhalb_1", lambda: halb(1))
    t("Riesenhalb_2", lambda: halb(-1))
    t("Bock", lambda: (box((0.12, 0.10, 0.80), (0, 0.05, 0), "M_Gold", 0.02, 1), [box((0.12, 0.20, 0.10), (0, 0.16, s * 0.30), "M_Gold", 0.02, 1, rot=(s * 25, 0, 0)) for s in (-1, 1)]))
    t("Goldkeil", lambda: (box((0.10, 0.17, 0.05), (0, 0.06, 0), "M_Gold", 0.006, 1, top=1.5), box((0.17, 0.025, 0.11), (0, 0.155, 0), "M_Messing", 0.008, 1)))
    t("Holzfigur", lambda: frettchen(0, 0, 0, 0.42, "M_Hellholz"))
    t("Goldaxt", lambda: (rod(0.022, 0.62, (0, 0, 0), "M_Hellholz", "y", 8, 0), box((0.20, 0.13, 0.04), (0.06, 0.24, 0), "M_Gold", 0.012, 1, top=0.75)))
    t("Holzaxt", lambda: (rod(0.018, 0.42, (0, 0, 0), "M_Balken", "y", 8, 0), box((0.15, 0.10, 0.05), (0.045, 0.15, 0), "M_Fels", 0.02, 1, top=0.7), box((0.05, 0.12, 0.06), (0, 0.15, 0), "M_Sack", 0.01, 1)))


if __name__ == "__main__":
    fertig = (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ["stil", "requisiten_stufen", "requisiten_ernte", "requisiten_metall", "requisiten_fest"]
    gi.KLEIN = tuple(gi.KLEIN) + ("stil", "requisiten_stufen", "requisiten_ernte", "requisiten_metall", "requisiten_fest")
    gi.bauen(fertig, globals())
