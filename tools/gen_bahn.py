# Baut Lok, Wagen, Baustelle und die Muster der Gleise im Stil von gen_modelle.py (v16.25).
#   blender --background --python tools/gen_bahn.py -- [loco wagon baustelle gleis]      ohne Namen: alle
# Lok und Wagen: vorne ist +x, y = 0 ist die Schienenoberkante, Spurweite +-0.28. Das Gleis selbst zeichnet RailRenderer.gd.
import math
import os
import random
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_modelle as gm  # noqa: E402
from gen_modelle import ball, box, export, finish, lathe, mesh, pivot, rod  # noqa: E402
import gen_gebaeude as gb  # noqa: E402
from gen_gebaeude import kiste, mit, sack, stamm  # noqa: E402

gm.PAL.update({"M_Linie": "FFFFFF"})                                    # faerbt RailRenderer.gd in der Farbe der Linie
gm.STRUKTUR.update({"M_Linie": ("holz", 1.3)})


def scheibe(pts, x, dicke, material):
    """Platte quer zur Fahrtrichtung aus Punkten (z, y)."""
    n = len(pts)
    vs = [(x + s * dicke / 2, y, z) for s in (-1, 1) for z, y in pts]
    fs = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return finish(mesh("Scheibe", vs, fs), 0.012, 2, material, 50.0)


def achse(name, x, r, spur=0.30, speichen=6):
    """Zwei Raeder mit Welle an einem Drehpunkt, RailRenderer.gd dreht sie beim Fahren."""
    t = [rod(0.022, 2 * spur, (x, r, 0), "M_Dunkel", "z", 8, 0.0)]
    for s in (-1, 1):
        z = s * spur
        ring = [(r * 0.76, -0.030), (r * 0.99, -0.030), (r, -0.022), (r, 0.022), (r * 0.99, 0.030), (r * 0.76, 0.030), (r * 0.74, 0.0), (r * 0.76, -0.030)]
        o = lathe(ring, (x, r, z), "M_Dunkel", 18, rot=(90, 0, 0))
        t.append(o)
        for i in range(speichen):
            w = math.pi * 2 * i / speichen
            t.append(box((r * 0.82, r * 0.17, 0.028), (x + 0.41 * r * math.cos(w), r + 0.41 * r * math.sin(w), z), "M_Rot", 0.006, 1, rot=(0, 0, math.degrees(w))))
        t.append(rod(r * 0.27, 0.076, (x, r, z), "M_Gelb", "z", 10, 0.012))
    return pivot(name, (x, r, 0), t)


def puffer(x, y, s):
    for z in (-0.20, 0.20):
        rod(0.026, 0.07, (x - s * 0.030, y, z), "M_Metall", "x", 8, 0.006)
        rod(0.052, 0.026, (x - s * 0.013, y, z), "M_Dunkel", "x", 12, 0.008)


def loco():
    # Fahrgestell
    box((1.66, 0.09, 0.42), (0, 0.215, 0), "M_Dunkel", 0.02)
    for s in (-1, 1):
        box((0.86, 0.035, 0.15), (0.45, 0.395, s * 0.285), "M_Hellholz", 0.012)                         # Laufbrett ueber den Raedern
        box((0.86, 0.030, 0.02), (0.45, 0.375, s * 0.362), "M_Gelb", 0.006, 1)
        x0, y0, r = 0.27, 0.19, 0.225                                   # Radkasten als Bogen
        for i in range(6):
            w = math.radians(24 + 26.4 * i)
            box((0.112, 0.022, 0.11), (x0 + r * math.cos(w), y0 + r * math.sin(w), s * 0.31), "M_Rot", 0.006, 1, rot=(0, 0, 90 + math.degrees(w)))
    box((0.05, 0.15, 0.66), (0.835, 0.235, 0), "M_Rot", 0.02)
    box((0.05, 0.15, 0.66), (-0.835, 0.235, 0), "M_Rot", 0.02)
    puffer(-0.92, 0.235, -1)
    for i in range(-3, 4):                                              # Schienenraeumer
        a = i / 3
        box((0.026, 0.215, 0.034), (0.885, 0.125, a * 0.21), "M_Rot" if i % 2 == 0 else "M_Creme", 0.006, 1, rot=(0, 0, 17))
    box((0.030, 0.035, 0.50), (0.903, 0.042, 0), "M_Dunkel", 0.010, 1)
    # Kessel
    y = 0.445                                                           # flach genug fuer die Sicht vom Sitz (Auge auf 0.65)
    rod(0.190, 0.70, (0.40, y, 0), "M_Dunkel", "x", 20, 0.03)
    for x in (0.12, 0.34, 0.56):
        rod(0.199, 0.032, (x, y, 0), "M_Gelb", "x", 20, 0.008)
    rod(0.210, 0.17, (0.755, y, 0), "M_Dunkel", "x", 20, 0.025)
    rod(0.158, 0.05, (0.842, y, 0), "M_DachWerk", "x", 18, 0.018)
    rod(0.050, 0.07, (0.862, y, 0), "M_Gelb", "x", 12, 0.014)
    for w in (35, 155, 275):
        a = math.radians(w)
        box((0.016, 0.026, 0.115), (0.874, y + 0.085 * math.sin(a), 0.085 * math.cos(a)), "M_Gelb", 0.006, 1, rot=(-w, 0, 0))
    box((0.26, 0.16, 0.30), (0.72, 0.270, 0), "M_Dunkel", 0.03)
    # Schornstein, Dampfdom, Glocke, Laterne
    lathe([(0.0, 0.0), (0.100, 0.0), (0.078, 0.05), (0.066, 0.10), (0.070, 0.22), (0.135, 0.34), (0.142, 0.38), (0.112, 0.42), (0.100, 0.42), (0.090, 0.37), (0.0, 0.36)],
          (0.70, 0.625, 0), "M_Dunkel", 16)
    lathe([(0.132, 0.330), (0.150, 0.342), (0.152, 0.372), (0.138, 0.386)], (0.70, 0.625, 0), "M_Gelb", 16)
    lathe([(0, -0.02), (0.118, -0.02), (0.108, 0.02), (0.092, 0.05), (0.062, 0.085), (0, 0.095)], (0.24, 0.622, 0), "M_Gelb", 14)
    for s in (-1, 1):
        rod(0.012, 0.13, (0.465, 0.690, s * 0.055), "M_Dunkel", "y", 6, 0.0)
    rod(0.012, 0.13, (0.465, 0.755, 0), "M_Dunkel", "z", 6, 0.0)
    lathe([(0, 0.075), (0.026, 0.070), (0.034, 0.03), (0.050, 0.0), (0.040, -0.004), (0, 0.0)], (0.465, 0.675, 0), "M_Gelb", 12)
    rod(0.060, 0.09, (0.868, 0.690, 0), "M_Dunkel", "x", 12, 0.014)
    rod(0.046, 0.018, (0.910, 0.690, 0), "M_Fenster", "x", 12, 0.006)
    box((0.05, 0.05, 0.05), (0.835, 0.645, 0), "M_Dunkel", 0.01, 1)
    lathe([(0.066, 0), (0.030, 0.035), (0, 0.040)], (0.862, 0.742, 0), "M_Rot", 10)
    for s in (-1, 1):
        rod(0.011, 0.60, (0.42, 0.52, s * 0.215), "M_Metall", "x", 6, 0.0)
    # Fuehrerhaus: Fensteroeffnungen wie bisher, damit der Blick vom Sitz frei bleibt
    x0, x1, z, d = -0.735, 0.030, 0.355, 0.045
    box((0.80, 0.035, 0.70), (-0.352, 0.250, 0), "M_Holz", 0.008)
    for s in (-1, 1):
        box((x1 - x0, 0.27, d), ((x0 + x1) / 2, 0.375, s * z), "M_Linie", 0.012)
        box((0.16, 0.42, d), (x0 + 0.08, 0.70, s * z), "M_Linie", 0.012)
        box((0.16, 0.42, d), (x1 - 0.08, 0.70, s * z), "M_Linie", 0.012)
        box((x1 - x0, 0.09, d), ((x0 + x1) / 2, 0.935, s * z), "M_Linie", 0.012)
        box((0.49, 0.030, 0.075), ((x0 + x1) / 2, 0.520, s * (z + 0.012)), "M_Gelb", 0.010, 1)
        box((x1 - x0 + 0.02, 0.045, 0.060), ((x0 + x1) / 2, 0.262, s * z), "M_Balken", 0.012, 1)
        box((0.445, 0.38, 0.008), ((x0 + x1) / 2, 0.705, s * z), "M_Glas", 0, 1)
        for x in (x0 + 0.01, x1 - 0.01):
            box((0.055, 0.78, 0.055), (x, 0.62, s * (z + 0.005)), "M_Balken", 0.014)
        rod(0.045, 0.02, (-0.352, 0.375, s * (z + 0.026)), "M_Gelb", "z", 12, 0.006)
    bogen = [(0.375 - 0.75 * i / 10, 0.485 + math.sqrt(0.625 ** 2 - (0.375 - 0.75 * i / 10) ** 2)) for i in range(11)]
    for x, unten, zf, y0, y1 in ((x1 - 0.005, 0.235, 0.235, 0.50, 0.915), (x0 + 0.005, 0.235, 0.135, 0.56, 0.87)):
        box((d, y0 - unten, 0.70), (x, (y0 + unten) / 2, 0), "M_Linie", 0.012)
        for s in (-1, 1):
            box((d, y1 - y0 + 0.02, 0.355 - zf), (x, (y0 + y1) / 2, s * (zf + 0.355) / 2), "M_Linie", 0.012)
        scheibe([(-0.375, y1)] + [(0.375, y1)] + bogen, x, d, "M_Linie")
        box((d + 0.03, 0.028, 2 * zf + 0.04), (x, y0, 0), "M_Gelb", 0.008, 1)
        box((0.008, y1 - y0, 2 * zf), (x, (y0 + y1) / 2, 0), "M_Glas", 0, 1)
    for i in range(9):                                                  # Tonnendach aus breiten Schindelreihen
        w = math.radians(-40 + 10 * i)
        rr = 0.640 + 0.010 * (i % 2)
        box((0.90, 0.040, 0.122), (-0.352, 0.485 + rr * math.cos(w), rr * math.sin(w)), "M_DachReise", 0.014, 2, rot=(math.degrees(w), 0, 0))
    for x in (-0.80, 0.096):
        for i in range(9):
            w = math.radians(-40 + 10 * i)
            box((0.036, 0.055, 0.122), (x, 0.485 + 0.648 * math.cos(w), 0.648 * math.sin(w)), "M_Balken", 0.010, 1, rot=(math.degrees(w), 0, 0))
    lathe([(0.055, 0), (0.05, 0.05), (0.075, 0.06), (0.03, 0.10), (0, 0.105)], (-0.50, 1.14, 0), "M_Dunkel", 10)
    # Innen: Pult, Anzeigen, Sitz, Hebel
    box((0.26, 0.14, 0.60), (-0.150, 0.332, 0), "M_Holz", 0.02)
    box((0.05, 0.030, 0.62), (-0.030, 0.408, 0), "M_Gelb", 0.008, 1)
    for s in (-1, 1):
        rod(0.036, 0.022, (-0.010, 0.720, s * 0.295), "M_Gelb", "x", 14, 0.005)
        rod(0.028, 0.026, (-0.014, 0.720, s * 0.295), "M_Creme", "x", 14, 0.003)
        box((0.004, 0.024, 0.005), (-0.029, 0.728, s * 0.295), "M_Rot", 0, 1, rot=(s * 35, 0, 0))
    box((0.24, 0.08, 0.28), (-0.50, 0.300, 0), "M_Balken", 0.02)
    box((0.28, 0.045, 0.32), (-0.50, 0.350, 0), "M_Rot", 0.020)
    box((0.055, 0.27, 0.32), (-0.645, 0.480, 0), "M_Rot", 0.022)
    for name, zz, m in (("Hebel_Gas", -0.19, "M_Rot"), ("Hebel_Bremse", 0.19, "M_DachWerk")):
        t = [lathe([(0.040, 0), (0.040, 0.02), (0.026, 0.045), (0, 0.046)], (-0.09, 0.400, zz), "M_Gelb", 12),
             rod(0.0115, 0.28, (-0.09, 0.545, zz), "M_Metall", "y", 8, 0.0), ball(0.033, (-0.09, 0.705, zz), m, 1.0, 12)]
        pivot(name, (-0.09, 0.40, zz), t)
    pivot("Kamera_Sitz", (-0.5, 0.65, 0.0), [])
    achse("Achse_1", 0.66, 0.105)
    achse("Achse_2", 0.27, 0.19, speichen=8)
    achse("Achse_3", -0.42, 0.115)


def wagon():
    box((1.16, 0.075, 0.40), (0, 0.205, 0), "M_Dunkel", 0.02)
    puffer(-0.64, 0.205, -1)
    puffer(0.64, 0.205, 1)
    for x in (-0.58, 0.58):
        box((0.045, 0.10, 0.56), (x, 0.205, 0), "M_Balken", 0.014)
    box((1.10, 0.040, 0.58), (0, 0.258, 0), "M_Holz", 0.012)
    for i in range(3):                                                  # Bretterwaende mit Fugen
        yy = 0.325 + i * 0.105
        for s in (-1, 1):
            box((1.12, 0.098, 0.040), (0, yy, s * 0.290), "M_Linie", 0.014)
            box((0.040, 0.098, 0.56), (s * 0.545, yy, 0), "M_Linie", 0.014)
    for s in (-1, 1):
        box((1.18, 0.034, 0.070), (0, 0.594, s * 0.290), "M_Hellholz", 0.012, 1)
        box((0.070, 0.034, 0.60), (s * 0.548, 0.594, 0), "M_Hellholz", 0.012, 1)
        for x in (-0.555, -0.185, 0.185, 0.555):
            box((0.052, 0.36, 0.032), (x, 0.430, s * 0.318), "M_Balken", 0.010, 1)
            ball(0.012, (x, 0.54, s * 0.336), "M_Gelb", n=6)
        for x in (-0.33, 0.33):                                         # Achslager
            box((0.12, 0.09, 0.045), (x, 0.155, s * 0.235), "M_Dunkel", 0.012, 1)

    def fracht():
        kiste(-0.36, 0.28, 0.05, 0.30, 12)
        kiste(-0.33, 0.28, -0.20, 0.17, -8, "M_Rot")
        for yy, zz in ((0.36, -0.15), (0.36, 0.02), (0.36, 0.18), (0.50, -0.06), (0.50, 0.11)):
            stamm(0.02, yy, zz, 0.36, 0.080)
        sack(0.38, 0.28, 0.12, 0.13)
        sack(0.36, 0.28, -0.13, 0.12)
        sack(0.37, 0.46, 0.00, 0.11)
    pivot("Ladung", (0, 0, 0), mit((0, 0, 0), 0, fracht))
    achse("Achse_1", 0.33, 0.115)
    achse("Achse_2", -0.33, 0.115)


def baustelle():
    """Waechst mit dem Baufortschritt: Stufe1 bis Stufe3 blendet WorldRenderer3D.gd nacheinander ein. Rohhoehe 2.0."""
    box((1.72, 0.10, 1.72), (0, 0.03, 0), "M_Erde", 0.045, 2)
    for i in range(5):
        box((1.18, 0.05, 0.215), (0.02 * (-1) ** i, 0.100, -0.47 + i * 0.235), "M_Hellholz", 0.014, rot=(0, random.uniform(-1.5, 1.5), 0))
    for i in range(3):                                                  # Bretterstapel
        for k in range(3 - i):
            box((0.62, 0.045, 0.085), (-0.38, 0.105 + i * 0.048, 0.66 + (k - (2 - i) / 2) * 0.095), "M_Holz", 0.010, 1, rot=(0, random.uniform(-3, 3), 0))
    for x, zz, r in ((0.60, 0.62, 0.13), (0.73, 0.44, 0.10), (0.45, 0.70, 0.09), (0.62, 0.55, 0.08)):
        gb.fels(x, 0.06, zz, r, "M_Stein", n=10)
    for s in (-1, 1):                                                   # Absperrung
        box((0.045, 0.40, 0.045), (0.14 + s * 0.22, 0.26, 0.78), "M_Balken", 0.012, 1)
        box((0.05, 0.035, 0.22), (0.14 + s * 0.22, 0.085, 0.76), "M_Balken", 0.010, 1)
    for i in range(5):
        box((0.112, 0.11, 0.035), (0.14 + (i - 2) * 0.110, 0.39, 0.805), "M_Rot" if i % 2 == 0 else "M_Creme", 0.010, 1)
    kiste(-0.68, 0.07, 0.30, 0.20, 20)

    def geruest():
        for sx in (-1, 1):
            for sz in (-1, 1):
                rod(0.050, 1.42, (sx * 0.60, 0.78, sz * 0.52), "M_Balken", "y", 8, 0.014)
        for yy in (0.72, 1.36):
            for s in (-1, 1):
                rod(0.036, 1.40, (0, yy, s * 0.52), "M_Holz", "x", 8, 0.010)
                rod(0.036, 1.22, (s * 0.60, yy + 0.05, 0), "M_Holz", "z", 8, 0.010)
        w = math.degrees(math.atan2(0.60, 1.10))
        box((1.26, 0.055, 0.035), (0, 1.04, -0.55), "M_Hellholz", 0.012, 1, rot=(0, 0, w))
        for q in (-1, 1):                                               # Leiter
            box((0.034, 1.42, 0.034), (0.30 + q * 0.11, 0.74, 0.66), "M_Hellholz", 0.010, 1, rot=(-9, 0, 0))
        for i in range(6):
            yy = 0.22 + i * 0.21
            rod(0.015, 0.22, (0.30, yy, 0.66 - (yy - 0.74) * math.tan(math.radians(9))), "M_Holz", "x", 6, 0.0)

    def waende():
        for r in range(4):                                              # Mauer in versetzten Lagen, vorn Platz fuer die Tuer
            yy = 0.20 + r * 0.155
            for s in (-1, 1):
                for i in range(4):
                    x = -0.42 + i * 0.28 + (0.07 if r % 2 else -0.03)
                    if s > 0 and (0.02 < x < 0.42 or (r == 3 and i > 1)):
                        continue
                    box((0.265, 0.142, 0.13), (x, yy, s * 0.44), "M_Ziegel", 0.022, 1)
                for i in range(3):
                    if r == 3 and s > 0 and i != 1:
                        continue
                    box((0.13, 0.142, 0.255), (s * 0.50, yy, -0.26 + i * 0.27 + (0.04 if r % 2 else -0.04)), "M_Ziegel", 0.022, 1)
        box((0.62, 0.035, 0.26), (-0.26, 0.745, 0.42), "M_Hellholz", 0.010, 1, rot=(0, 2, 0))
        gb.fass(-0.40, 0.765, 0.42, 0.07, 0.13, oben="M_Stein")

    def dachstuhl():
        for x in (-0.56, 0.0, 0.56):
            for s in (-1, 1):
                w = math.degrees(math.atan2(0.52, 0.62))
                box((0.065, 0.86, 0.075), (x, 1.66, s * 0.31), "M_Holz", 0.018, 1, rot=(-s * (90 - w), 0, 0))
        rod(0.045, 1.34, (0, 1.925, 0), "M_Balken", "x", 8, 0.012)
        for i in range(2):
            for s in ((-1,) if i else (-1, 1)):
                box((1.26, 0.030, 0.14), (0, 1.50 + i * 0.17, s * (0.565 - i * 0.20)), "M_Hellholz", 0.010, 1, rot=(s * 40, 0, 0))
        rod(0.020, 0.36, (0.56, 1.80 + 0.02, 0), "M_Hellholz", "y", 6, 0.0)
        for f, xx in (("M_Rot", 0.60), ("M_Gelb", 0.66)):
            box((0.09, 0.03, 0.03), (xx, 1.955, 0), f, 0.008, 1)
    for i, f in enumerate((geruest, waende, dachstuhl)):
        pivot("Stufe%d" % (i + 1), (0, 0, 0), mit((0, 0, 0), 0, f))


def gleis():
    """Zwei kleine graue Muster, RailRenderer.gd faerbt sie ueber die Eckpunkte."""
    for name, art in (("gleis_holz", "holz"), ("gleis_schotter", "stein")):
        k = gm.muster(art)
        gm.bild(name, np.dstack([k, k, k, np.ones_like(k)]), os.path.join(gm.ASSETS, "tiles", name + ".png"))
        print("[M]", name)


if __name__ == "__main__":
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ["loco", "wagon", "baustelle", "gleis"]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(name)
        globals()[name]()
        if name != "gleis":
            export(name, False)
