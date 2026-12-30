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
    fertig = (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ["stil", "requisiten_stufen"]
    gi.KLEIN = tuple(gi.KLEIN) + ("stil", "requisiten_stufen")
    gi.bauen(fertig, globals())
