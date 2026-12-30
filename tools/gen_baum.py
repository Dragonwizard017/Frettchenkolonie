"""Der grosse Frettchenbaum: fuenf Stufen, dazu Platz, Geruest und goldene Krone (Epochen-Plan, Phase 2).
Aufruf: blender --background --factory-startup --python tools/gen_baum.py -- [baum_1 ... geruest]
Masse in Metern wie im Spiel (eine Kachel = 2 x 2). Der Stamm steht auf der mittleren Kachel, die acht Felder darum sind der Platz.
Jedes Platzfeld ist ein eigener Knoten Platz_<x>_<z>: Steht dort in einem alten Spielstand ein Haus, blendet das Spiel nur dieses Feld aus.
Die Achsen (|x| < 0.5 oder |z| < 0.5) bleiben frei, dort liegt je nach Gelaende die Tuer."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from gen_modelle import PAL, STRUKTUR, ball, box, export, finish, lathe, mat, mesh, pivot, rod, roof
import gen_gebaeude as G
from gen_gebaeude import busch, dreh, fahne, fass, fenster, feuer, kegeldach, kiste, korb, laterne, mit, runde, schwing, stamm, zahnrad

PAL.update({"M_Rinde": "8E6444", "M_Laub": "6FA04A", "M_Laub2": "84B357", "M_Laub3": "558A41", "M_Marmor": "F3EEE2", "M_Gold": "F0BE45",
            "M_Kupfer": "6FB39B", "M_Tuch": "EAD7AE", "M_Schiefer": "5F6E7C", "M_Back": "B4583F", "M_Messing": "D9A441",
            "M_Stroh": "E3C169", "M_Blech": "93A3AB", "M_Rohr": "C77B4A", "M_Mauer": "BBB09E", "M_Quader": "DDD3C0", "M_Dampf": "F4F1EA", "M_Rund": "A8744A"})
STRUKTUR.update({"M_Rinde": ("holz", 0.7), "M_Laub": ("nadeln", 0.6), "M_Laub2": ("nadeln", 0.6), "M_Laub3": ("nadeln", 0.6), "M_Marmor": ("putz", 0.6),
                 "M_Tuch": ("putz", 1.0), "M_Schiefer": ("dach", 1.3), "M_Back": ("stein", 1.3), "M_Kupfer": ("dach", 1.1),
                 "M_Stroh": ("dach", 1.7), "M_Mauer": ("stein", 1.05), "M_Quader": ("putz", 0.8), "M_Rund": ("holz", 0.9)})
P = math.pi


def rohr(punkte, radien, material, n=9, oval=1.0):
    """Schlauch entlang einer Punktfolge: Stamm, Wurzel, Ast, Seil, Leitung."""
    vs, fs = [], []
    for i, (x, y, z) in enumerate(punkte):
        a, b = punkte[max(0, i - 1)], punkte[min(len(punkte) - 1, i + 1)]
        d = [b[k] - a[k] for k in range(3)]
        l = math.sqrt(sum(c * c for c in d)) or 1.0
        d = [c / l for c in d]
        h = (0, 0, 1) if abs(d[1]) > 0.9 else (0, 1, 0)
        u = [d[1] * h[2] - d[2] * h[1], d[2] * h[0] - d[0] * h[2], d[0] * h[1] - d[1] * h[0]]
        lu = math.sqrt(sum(c * c for c in u))
        u = [c / lu for c in u]
        v = [d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0]]
        r = radien[i] if isinstance(radien, (list, tuple)) else radien
        for k in range(n):
            w = 2 * P * k / n
            q = r * (1 + (0.07 * math.sin(3 * w + i * 0.6) if material == "M_Rinde" else 0))
            vs.append((x + q * (u[0] * math.cos(w) + v[0] * math.sin(w) * oval), y + q * (u[1] * math.cos(w) + v[1] * math.sin(w) * oval), z + q * (u[2] * math.cos(w) + v[2] * math.sin(w) * oval)))
    for i in range(len(punkte) - 1):
        for k in range(n):
            fs.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    fs += [tuple(range(n)), tuple(range(len(vs) - n, len(vs)))]
    return finish(mesh("Rohr", vs, fs), 0, 1, material, 50.0, rund=n > 6)


def kreis(w, r, y=0.0):
    return (r * math.cos(w), y, r * math.sin(w))


def baum(h, r, krone, wurzeln=7, lagen=1):
    """Stamm mit Wurzelfuss, Aesten und Laub aus einzelnen Ballen."""
    ps = [(0.10 * h / 3 * math.sin(2.2 * q), h * q, 0.06 * h / 3 * math.sin(3 * q + 1)) for q in [i / 7 for i in range(8)]]
    ps = [(x - ps[0][0], y, z - ps[0][2]) for x, y, z in ps]
    rohr(ps, [r * f for f in (1.28, 1.06, 0.92, 0.84, 0.78, 0.75, 0.76, 0.70)], "M_Rinde", 14)
    for i in range(wurzeln):                                            # Wurzeln zwischen den Achsen, damit die Tuer frei bleibt
        w = P / 4 + (i % 4) * P / 2 + (0.26 if i >= 4 else -0.22) * (1 if i % 2 else -1)
        rohr([kreis(w, r * 0.72, r * 0.72), kreis(w + 0.05, r * 1.18, r * 0.30), kreis(w + 0.12, r * 1.75, 0.03), kreis(w + 0.2, r * 2.1, -0.07)], [r * 0.34, r * 0.27, r * 0.15, r * 0.06], "M_Rinde", 8)
    kx, ky, kz = ps[-1][0], h, ps[-1][2]
    laub = []
    n = 6 + lagen
    for i in range(n):
        w = 2 * P * i / n + 0.35
        aus = krone * (0.62 if i % 2 else 0.54)
        hoch = h + krone * (0.12 if i % 2 else 0.36)
        rohr([(kx, h * 0.84, kz), (kx + aus * 0.45 * math.cos(w), h * 0.98, kz + aus * 0.45 * math.sin(w)), (kx + aus * math.cos(w), hoch, kz + aus * math.sin(w))], [r * 0.42, r * 0.28, r * 0.14], "M_Rinde", 8)
        laub.append((kx + aus * math.cos(w), hoch + krone * 0.12, kz + aus * math.sin(w), krone * random.uniform(0.40, 0.47)))
    for i in range(5):                                                  # zweite Lage und Wipfel
        w = 2 * P * i / 5 + 0.9
        laub.append((kx + krone * 0.40 * math.cos(w), ky + krone * 0.72, kz + krone * 0.40 * math.sin(w), krone * 0.44))
    laub.append((kx, ky + krone * 0.98, kz, krone * 0.46))
    laub.append((kx, ky + krone * 0.42, kz, krone * 0.50))
    for i, (x, y, z, q) in enumerate(laub):
        lathe([(0, -0.62 * q), (0.62 * q, -0.50 * q), (0.95 * q, -0.10 * q), (0.90 * q, 0.30 * q), (0.55 * q, 0.68 * q), (0, 0.84 * q)], (x, y, z),
              ("M_Laub", "M_Laub2", "M_Laub3")[(i * 2 + i // 3) % 3], 11, wobble=0.07, rot=(random.uniform(-14, 14), random.uniform(0, 360), random.uniform(-14, 14)))
    return kx, ky + krone * 1.36, kz


def feld(x, z, f):
    """Ein Platzfeld: alles, was f baut, haengt am Knoten Platz_x_z."""
    vor = set(bpy.data.objects)
    f(x * 2.0, z * 2.0)
    pivot("Platz_%d_%d" % (x, z), (x * 2.0, 0, z * 2.0), [o for o in bpy.data.objects if o not in vor and o.parent is None])


ECKEN = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
KANTEN = [(0, -1), (1, 0), (0, 1), (-1, 0)]


def boden_erde(cx, cz):
    lathe([(1.36, -0.02), (1.28, 0.022 + 0.002 * (cx + cz)), (0, 0.040 + 0.002 * (cx - cz))], (cx * 0.92, 0, cz * 0.92), "M_Erde", 16, wobble=0.05)
    for i in range(4):
        w = i * 1.7 + cx + cz
        lathe([(0.20, 0), (0.19, 0.06), (0, 0.065)], (cx + 0.58 * math.cos(w), 0.01, cz + 0.58 * math.sin(w)), "M_Fels", 8, wobble=0.09)


def boden_platten(m, m2=None, n=4, hoch=0.05):
    def f(cx, cz):
        s = 2.0 / n
        for i in range(n):
            for k in range(n):
                v = 0.25 * s if k % 2 and n > 2 else 0
                box((s - 0.05, hoch, s - 0.05), (cx - 1 + s * (i + 0.5) + v * 0.3, hoch / 2 - 0.005 + random.uniform(-0.006, 0.006), cz - 1 + s * (k + 0.5)), m2 if m2 and (i + k) % 2 else m, 0.018, 1)
        box((1.99, 0.03, 1.99), (cx, 0.004, cz), "M_FelsDunkel", 0, 1)
    return f


def zelt(x, z, grad, m="M_Tuch", s=1.0):
    def f():
        lathe([(0.62, 0.0), (0.60, 0.05), (0.07, 0.98), (0, 1.0)], (0, 0, 0), m, 8, wobble=0.02)
        for i in range(8):
            if i % 2:
                w = 2 * P * i / 8
                rohr([kreis(w, 0.625, 0.02), kreis(w, 0.08, 0.99)], 0.018, "M_Rot", 5)
        for i in range(3):
            w = 2 * P * i / 3
            rohr([kreis(w, 0.05, 0.92), kreis(w + P, 0.13, 1.20)], 0.022, "M_Balken", 6)
        vs = [(-0.17, 0.03, 0.60), (0.17, 0.03, 0.60), (0.0, 0.62, 0.30), (-0.17, 0.03, 0.52), (0.17, 0.03, 0.52), (0.0, 0.62, 0.22)]
        finish(mesh("Eingang", vs, [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0, 1, "M_Dunkel")
    mit((x, 0.03, z), grad, f, s)


def seil(a, b, durch=0.25, m="M_Sack", dicke=0.018, n=8, dran=None):
    ps = [tuple(a[k] + (b[k] - a[k]) * i / n - (durch * 4 * (i / n) * (1 - i / n) if k == 1 else 0) for k in range(3)) for i in range(n + 1)]
    rohr(ps, dicke, m, 5)
    if dran:
        for i, p in enumerate(ps[1:-1]):
            dran(p, i)


def wimpel(p, i):
    m = ("M_Rot", "M_Gelb", "M_Blau", "M_Creme")[i % 4]
    vs = [(p[0] - 0.07, p[1], p[2] - 0.01), (p[0] + 0.07, p[1], p[2] - 0.01), (p[0], p[1] - 0.17, p[2] - 0.01), (p[0] - 0.07, p[1], p[2] + 0.01), (p[0] + 0.07, p[1], p[2] + 0.01), (p[0], p[1] - 0.17, p[2] + 0.01)]
    finish(mesh("Wimpel", vs, [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0, 1, m)


def lampion(p, i):
    ball(0.062, (p[0], p[1] - 0.09, p[2]), "M_Fenster", 1.0, 8)
    rod(0.03, 0.02, (p[0], p[1] - 0.02, p[2]), "M_Gold", "y", 7, 0)


def bank(x, z, grad, m="M_Holz", bein="M_Balken"):
    def f():
        box((0.62, 0.06, 0.22), (0, 0.24, 0), m, 0.02, 1)
        for s in (-1, 1):
            box((0.07, 0.22, 0.20), (s * 0.22, 0.12, 0), bein, 0.02, 1)
    mit((x, 0.04, z), grad, f)


def plattform(y, r, m, rand, n=16, dick=0.09, innen=0.3):
    lathe([(innen, y - dick), (r, y - dick), (r, y), (innen, y)], (0, 0, 0), m, n)
    for i in range(n):
        a, b = 2 * P * i / n, 2 * P * (i + 1) / n
        rohr([kreis(a, r - 0.05, y), kreis(a, r - 0.05, y + 0.26)], 0.022, rand, 6)
        rohr([kreis(a, r - 0.05, y + 0.25), kreis(b, r - 0.05, y + 0.25)], 0.022, rand, 5)


def huette(w, r, y, breit, wand, dach, eck="M_Balken", hoch=0.62):
    """Kleines Haus an der Plattform, schaut nach aussen."""
    def f():
        G.haus(breit, breit * 0.80, hoch, dach, hoch + breit * 0.52, 0.0, wand, 3, 5, 0.26, eck)
        fenster(0, hoch * 0.52, breit * 0.40 + 0.02, None, False, 0.92)
    mit((r * math.cos(w), y, r * math.sin(w)), 90 - math.degrees(w), f)


def stufen(y0, y1, r, m, w0, runden, n, breit=0.42):
    for i in range(n):
        w = w0 + 2 * P * runden * i / n
        y = y0 + (y1 - y0) * i / (n - 1)
        mit((r * math.cos(w), y, r * math.sin(w)), -math.degrees(w), lambda: box((breit, 0.09, 0.30), (0, 0, 0), m, 0.025, 1))


# ── Stufen ──────────────────────────────────────────────────────────────────

def baum_1():
    kx, ky, kz = baum(2.7, 0.60, 1.55, 6)
    for i in range(3):                                                  # Seile um den Stamm, daran Vorraete
        lathe([(0.52, -0.03), (0.56, 0), (0.52, 0.03), (0.40, 0)], (0.05, 1.28 + i * 0.07, 0.02), "M_Sack", 14)
    schwing("Schaukel", (0.95, 2.62, 0.95), [rohr([(0.95 + s * 0.13, 2.62, 0.95 - s * 0.13), (0.95 + s * 0.13, 0.62, 0.95 - s * 0.13)], 0.014, "M_Sack", 5) for s in (-1, 1)]
            + mit((0.95, 0.60, 0.95), 45, lambda: box((0.36, 0.04, 0.16), (0, 0, 0), "M_Holz", 0.015, 1)), "z", 9, 96)
    for x, z in KANTEN + ECKEN:
        feld(x, z, boden_erde)

    dazu(-1, -1, lambda x, z: zelt(x - 0.05, z - 0.05, 45, "M_Tuch", 1.15))
    dazu(1, -1, lambda x, z: (zelt(x, z, -45, "M_DachEssen", 1.0), korb(x - 0.62, 0.05, z + 0.62, 0.15, "M_Rot")))
    dazu(-1, 1, lambda x, z: (feuer(x, 0.03, z, 1.25), stamm(x - 0.1, 0.16, z - 0.62, 0.62, 0.10), stamm(x + 0.62, 0.16, z + 0.1, 0.62, 0.10, "z")))
    dazu(1, 1, lambda x, z: (kiste(x + 0.35, 0.04, z - 0.35, 0.34, 20), kiste(x + 0.42, 0.04, z + 0.12, 0.28, -12), fass(x - 0.05, 0.04, z + 0.45, 0.16, 0.36)))
    for a, b in (((-2.0, 1.35, -2.0), (-0.3, 2.35, -0.3)), ((2.0, 1.30, -2.0), (0.35, 2.35, -0.3))):
        seil(a, b, 0.18, dran=wimpel)


def dazu(x, z, f):
    """Haengt weitere Teile an ein schon gebautes Platzfeld."""
    vor = bpy.data.objects["Platz_%d_%d" % (x, z)]
    alt = set(bpy.data.objects)
    f(x * 2.0, z * 2.0)
    bpy.context.view_layer.update()
    for o in bpy.data.objects:
        if o not in alt and o.parent is None:
            mw = o.matrix_world.copy()
            o.parent = vor
            o.matrix_world = mw


def stand(x, z, grad, m1, m2, ware):
    def f():
        for a in (-1, 1):
            for b in (-1, 1):
                rod(0.03, 1.0 + 0.14 * (b < 0), (a * 0.44, 0.5 + 0.07 * (b < 0), b * 0.28), "M_Balken", "y", 7)
        box((0.98, 0.07, 0.52), (0, 0.44, 0.04), "M_Holz", 0.02, 1)
        box((0.94, 0.40, 0.04), (0, 0.22, 0.27), "M_Hellholz", 0.015, 1)
        for i in range(6):
            box((0.178, 0.035, 0.84), (-0.445 + i * 0.178, 1.09, 0.04), m1 if i % 2 else m2, 0.012, 1, rot=(11, 0, 0))
        for i in range(3):
            korb(-0.30 + i * 0.30, 0.475, 0.06, 0.105, ware[i])
    mit((x, 0.04, z), grad, f)


def baum_2():
    baum(3.35, 0.72, 1.85)
    plattform(1.72, 1.30, "M_Diele", "M_Balken", 14)
    for i in range(6):
        w = 2 * P * i / 6 + 0.5
        rohr([kreis(w, 0.60, 1.05), kreis(w, 1.18, 1.66)], 0.05, "M_Balken", 7)
    huette(P * 0.30, 1.02, 1.72, 0.86, "M_Wand", "M_DachRoh")
    huette(P * 1.18, 1.02, 1.72, 0.74, "M_Wand", "M_DachRoh")
    for i in range(9):                                                  # Strickleiter
        w = P * 0.78
        x, y, z = kreis(w, 1.36, 0.14 + i * 0.185)
        mit((x, y, z), 90 - math.degrees(w), lambda: rod(0.018, 0.30, (0, 0, 0), "M_Holz", "x", 6, 0))
    for s in (-1, 1):
        q = P * 0.78 + s * 0.10
        rohr([kreis(q, 1.36, 0.03), kreis(q, 1.36, 1.72)], 0.014, "M_Sack", 5)
    for i, w in enumerate((0.05, 1.45, 2.95, 4.6, 5.5)):
        x, _, z = kreis(w, 1.42)
        rod(0.008, 1.30, (x, 3.05, z), "M_Dunkel", "y", 5, 0)
        laterne(x, 2.10, z, 0.0, 1.15)
    for x, z in KANTEN + ECKEN:
        feld(x, z, boden_platten("M_Hellholz" if x and z else "M_Stein", None, 4 if not (x and z) else 5))
    dazu(-1, -1, lambda x, z: (stand(x, z, 45, "M_Rot", "M_Creme", ("M_Rot", "M_Gelb", "M_Blatt")), fass(x + 0.68, 0.04, z - 0.55, 0.15, 0.34)))
    dazu(1, -1, lambda x, z: (stand(x, z, -45, "M_DachWerk", "M_Creme", ("M_Heu", "M_Glut", "M_Creme")), kiste(x - 0.62, 0.04, z - 0.62, 0.28, 14)))
    for q in (-1, 1):
        def ecke(x, z):
            lathe([(0.34, 0), (0.42, 0.26), (0.36, 0.26), (0.34, 0.20), (0, 0.20)], (x, 0.04, z), "M_Holz", 12)
            busch(x, 0.20, z, 0.34, "M_Busch", "M_Bluete" if q > 0 else "M_Gelb")
            bank(x - q * 0.62, z - 0.25, 90 - q * 20)
            bank(x - 0.1 * q, z - 0.68, q * 14)
        dazu(q, 1, ecke)
    seil((-2.0, 1.45, -1.6), (-0.95, 2.35, 0.2), 0.20, dran=wimpel)
    seil((2.0, 1.45, -1.6), (0.95, 2.35, 0.2), 0.20, dran=wimpel)


def baum_3():
    baum(4.1, 0.84, 2.1, 7, 1)
    stufen(0.10, 2.10, 1.10, "M_Stein", P * 0.70, 0.92, 19)
    plattform(2.14, 1.38, "M_Platte", "M_Eisen", 14, 0.13)
    for i in range(5):
        w = 2 * P * i / 5 + 0.25
        rohr([kreis(w, 0.66, 1.50), kreis(w, 1.24, 2.05)], 0.065, "M_Eisen", 7)
    huette(P * 0.28, 1.06, 2.14, 0.90, "M_Stein", "M_Schiefer", "M_FelsDunkel", 0.70)
    huette(P * 1.05, 1.08, 2.14, 0.76, "M_Stein", "M_Schiefer", "M_FelsDunkel", 0.62)
    rod(0.34, 0.98, (kreis(P * 1.62, 1.04)[0], 2.62, kreis(P * 1.62, 1.04)[2]), "M_Stein", "y", 12, 0.03)       # Wachturm
    kegeldach(kreis(P * 1.62, 1.04)[0], 3.12, kreis(P * 1.62, 1.04)[2], 0.46, 0.62, "M_Schiefer")
    for x, z in KANTEN + ECKEN:
        feld(x, z, boden_platten("M_Stein", "M_Platte", 3, 0.06))

    def schmiede(x, z):
        def f():
            box((0.86, 0.56, 0.60), (0, 0.28, 0), "M_Stein", 0.05, 2)
            G.bogen(0, 0.10, 0.30, 0.17, 0.14, 0.05, "M_Glut")
            box((0.44, 0.95, 0.40), (0, 1.0, -0.06), "M_Stein", 0.05, 2, top=0.62)
            box((0.34, 0.08, 0.32), (0, 1.50, -0.06), "M_FelsDunkel", 0.02, 1)
        mit((x, 0.05, z), 45, f)
        puls_glut(x, z)
        box((0.30, 0.16, 0.14), (x + 0.62, 0.46, z + 0.45), "M_Eisen", 0.03, 1, top=0.9)                     # Amboss
        rod(0.13, 0.34, (x + 0.62, 0.22, z + 0.45), "Trunk4", "y", 9)

    def puls_glut(x, z):
        G.puls("Glut", (x + 0.24, 0.24, z + 0.24), [ball(0.11, (x + 0.24, 0.24, z + 0.24), "M_Glut", 0.8, 8)], 0.18, 48)
    dazu(-1, -1, schmiede)

    def brunnen(x, z):
        lathe([(0.52, 0), (0.54, 0.34), (0.42, 0.34), (0.40, 0.22), (0, 0.22)], (x, 0.05, z), "M_Stein", 14, 0.02)
        lathe([(0.40, 0.24), (0, 0.25)], (x, 0.05, z), "M_Wasser", 14)
        for s in (-1, 1):
            rod(0.035, 0.95, (x + s * 0.44, 0.75, z), "M_Eisen", "y", 7)
        kegeldach(x, 1.20, z, 0.66, 0.42, "M_Schiefer", 8, 2)
    dazu(1, -1, brunnen)
    for q in (-1, 1):
        def eck(x, z):
            rod(0.035, 1.35, (x, 0.70, z), "M_Eisen", "y", 8)
            lathe([(0.16, 0), (0.12, 0.10), (0.05, 0.16)], (x, 0.05, z), "M_FelsDunkel", 10)
            for s in (-1, 1):
                rohr([(x, 1.32, z), (x + s * 0.16, 1.42, z), (x + s * 0.28, 1.34, z)], 0.018, "M_Eisen", 5)
                laterne(x + s * 0.28, 0.86, z, 0.0, 1.05)
            bank(x - q * 0.02, z + 0.66, 0, "M_Stein", "M_FelsDunkel")
            busch(x + q * 0.62, 0.04, z - 0.42, 0.28, "M_Busch", "M_Creme")
        dazu(q, 1, eck)


def ring_gleis(r):
    """Spielzeugbahn rund um den Baum. Ein eigener Knoten, damit sie bei einem Haus auf dem Platz verschwindet."""
    alt = set(bpy.data.objects)
    n = 40
    for i in range(n):
        w = 2 * P * i / n
        mit(kreis(w, r, 0.075), -math.degrees(w), lambda: box((0.34, 0.03, 0.07), (0, 0, 0), "M_Balken", 0, 1))
    for q in (-0.10, 0.10):
        rohr([kreis(2 * P * i / 48, r + q, 0.105) for i in range(49)], 0.016, "M_Eisen", 5)
    pivot("Ring", (0, 0, 0), [o for o in bpy.data.objects if o not in alt and o.parent is None])
    alt = set(bpy.data.objects)

    def wagen(w, farbe, lok):
        def f():
            box((0.20, 0.05, 0.36), (0, 0.10, 0), "M_Dunkel", 0.01, 1)
            for a in (-1, 1):
                for b in (-1, 1):
                    rod(0.055, 0.025, (a * 0.105, 0.055, b * 0.11), "M_Messing", "x", 9, 0)
            if lok:
                rod(0.085, 0.24, (0, 0.21, -0.07), farbe, "z", 10, 0.01)
                box((0.20, 0.22, 0.13), (0, 0.24, 0.11), farbe, 0.02, 1)
                box((0.25, 0.03, 0.18), (0, 0.365, 0.11), "M_Dunkel", 0.01, 1)
                lathe([(0.022, 0), (0.022, 0.09), (0.04, 0.13)], (0, 0.28, -0.13), "M_Messing", 8)
            else:
                box((0.20, 0.13, 0.32), (0, 0.19, 0), farbe, 0.02, 1)
                for i in range(3):
                    ball(0.05, (0, 0.27, -0.09 + i * 0.09), ("M_Rot", "M_Gelb", "M_Blatt")[i], n=7)
        mit(kreis(w, r, 0.085), -math.degrees(w), f)
    wagen(0.0, "M_Rot", True)
    wagen(0.17, "M_DachWerk", False)
    wagen(0.33, "M_Gelb", False)
    teile = [o for o in bpy.data.objects if o not in alt and o.parent is None]
    runde("Zug", (0, 0, 0), teile, "y", 288)


def baum_4():
    baum(4.9, 0.94, 2.35, 7, 1)
    plattform(1.62, 1.34, "M_Platte", "M_Messing", 14, 0.12)
    plattform(2.86, 1.46, "M_Platte", "M_Messing", 14, 0.12)
    for y in (1.05, 2.30):
        for i in range(6):
            w = 2 * P * i / 6 + 0.2
            rohr([kreis(w, 0.72, y), kreis(w, 1.26, y + 0.48)], 0.05, "M_Eisen", 7)
    huette(P * 0.22, 1.10, 2.86, 0.96, "M_Back", "M_Eisen", "M_Messing", 0.72)
    huette(P * 1.02, 1.02, 1.62, 0.78, "M_Back", "M_Eisen", "M_Messing", 0.62)
    huette(P * 1.72, 1.10, 2.86, 0.84, "M_Back", "M_Eisen", "M_Messing", 0.66)
    # Dampfaufzug an der Vorderecke
    ax, _, az = kreis(P * 0.62, 1.52)
    for a in (-1, 1):
        for b in (-1, 1):
            rod(0.030, 3.5, (ax + a * 0.22, 1.76, az + b * 0.22), "M_Eisen", "y", 6, 0)
    for i in range(6):
        for a in (-1, 1):
            box((0.47, 0.035, 0.035), (ax, 0.30 + i * 0.62, az + a * 0.22), "M_Eisen", 0, 1)
            box((0.035, 0.035, 0.47), (ax + a * 0.22, 0.30 + i * 0.62, az), "M_Eisen", 0, 1)
    zahnrad(ax, 3.62, az, 0.24, "z", "M_Messing", 11, 0.06)
    kabine = [box((0.36, 0.05, 0.36), (ax, 0.12, az), "M_Balken", 0.01, 1), box((0.36, 0.05, 0.36), (ax, 0.56, az), "M_Messing", 0.015, 1),
              box((0.34, 0.20, 0.34), (ax, 0.23, az), "M_Rot", 0.015, 1), rod(0.012, 0.20, (ax, 0.68, az), "M_Dunkel", "y", 5, 0)]
    G.schieb("Aufzug", (ax, 0.12, az), kabine, [(0, (0, 0, 0)), (30, (0, 0, 0)), (110, (0, 2.74, 0)), (170, (0, 2.74, 0)), (250, (0, 0, 0)), (288, (0, 0, 0))])
    # Leitungen und Zahnraeder am Stamm
    for w, m in ((P * 1.36, "M_Kupfer"), (P * 1.43, "M_Messing"), (P * 1.86, "M_Kupfer")):
        rohr([kreis(w, 1.42, 0.10), kreis(w, 1.02, 0.62), kreis(w, 0.96, 1.4), kreis(w, 0.94, 3.6), kreis(w + 0.12, 1.15, 4.0)], 0.06, m, 8)
    for y, q, w in ((2.05, 0.30, P * 1.30), (2.42, 0.22, P * 1.44), (1.02, 0.26, P * 0.42)):
        x, _, z = kreis(w, 1.02)
        mit((x, y, z), 90 - math.degrees(w), lambda: zahnrad(0, 0, 0, q, "z", "M_Messing", 10, 0.07))
    for x, z in KANTEN + ECKEN:
        feld(x, z, boden_platten("M_Back", None, 5, 0.05) if x and z else boden_platten("M_Stein", "M_Platte", 4, 0.05))

    def kessel(x, z):
        rod(0.34, 0.86, (x, 0.50, z), "M_Kupfer", "y", 14, 0.05)
        ball(0.33, (x, 0.93, z), "M_Messing", 0.6, 14)
        lathe([(0.10, 0), (0.09, 0.86), (0.14, 0.94), (0.10, 0.94)], (x - 0.34, 0.6, z - 0.30), "M_Back", 10)
        for i in range(3):
            G.puls("Dampf%d" % i, (x - 0.34, 1.60 + i * 0.16, z - 0.30), [ball(0.10 + 0.03 * i, (x - 0.34, 1.60 + i * 0.16, z - 0.30), "M_Creme", 0.9, 8)], 0.35, 48 + 24 * i)
        rohr([(x + 0.3, 0.5, z + 0.1), (x + 0.62, 0.5, z + 0.32), (x + 0.68, 0.08, z + 0.40)], 0.05, "M_Messing", 7)
    dazu(-1, -1, kessel)

    def uhr(x, z):
        lathe([(0.22, 0), (0.18, 0.14), (0.07, 0.22), (0.055, 1.35)], (x, 0.05, z), "M_Eisen", 10)
        for g_ in (0, 90, 180, 270):
            mit((x, 1.55, z), g_ + 45, lambda: [rod(0.16, 0.04, (0, 0, 0.13), "M_Messing", "z", 14, 0.01), rod(0.13, 0.05, (0, 0, 0.135), "M_Creme", "z", 14, 0), box((0.02, 0.10, 0.01), (0, 0.04, 0.165), "M_Dunkel", 0, 1), box((0.07, 0.02, 0.01), (0.03, 0, 0.165), "M_Dunkel", 0, 1)])
        box((0.26, 0.26, 0.26), (x, 1.55, z), "M_Messing", 0.03, 1, rot=(0, 45, 0))
    dazu(1, -1, uhr)
    for q in (-1, 1):
        def eck(x, z):
            rod(0.03, 1.30, (x, 0.68, z), "M_Eisen", "y", 8)
            laterne(x, 1.02, z, 0.0, 1.5)
            bank(x + q * 0.50, z + 0.50, q * 45, "M_Holz", "M_Eisen")
        dazu(q, 1, eck)
    ring_gleis(2.28)


def baum_5(gekroent=False):
    kx, ky, kz = baum(5.7, 1.0, 2.65, 7, 2)
    stufen(0.10, 1.80, 1.26, "M_Marmor", P * 0.70, 0.86, 17, 0.44)
    plattform(1.86, 1.52, "M_Marmor", "M_Gold", 16, 0.12)
    plattform(3.30, 1.62, "M_Marmor", "M_Gold", 16, 0.12)
    for y in (1.30, 2.74):
        for i in range(8):
            w = 2 * P * i / 8 + 0.2
            rohr([kreis(w, 0.80, y), kreis(w, 1.42, y + 0.46)], 0.055, "M_Marmor", 7)
    for w, r, y, b in ((P * 0.10, 1.18, 3.30, 0.98), (P * 0.98, 1.18, 3.30, 0.98), (P * 1.52, 1.10, 1.86, 0.84), (P * 0.52, 1.12, 1.86, 0.84)):
        huette(w, r, y, b, "M_Marmor", "M_Kupfer", "M_Gold", 0.74)
        x, _, z = kreis(w, r)
        ball(0.06, (x, y + 0.74 + b * 0.52 + 0.10, z), "M_Gold", n=8)
    # Glaskuppel vorn auf der oberen Plattform
    x, _, z = kreis(P * 0.55, 1.40)
    rod(0.52, 0.26, (x, 3.44, z), "M_Marmor", "y", 16, 0.03)
    lathe([(0.48, 0), (0.45, 0.22), (0.31, 0.40), (0, 0.50)], (x, 3.57, z), "M_Glas", 16)
    for i in range(8):
        w = 2 * P * i / 8
        rohr([(x + 0.49 * math.cos(w), 3.57, z + 0.49 * math.sin(w)), (x + 0.46 * math.cos(w), 3.79, z + 0.46 * math.sin(w)), (x + 0.32 * math.cos(w), 3.98, z + 0.32 * math.sin(w)), (x, 4.08, z)], 0.016, "M_Gold", 5)
    ball(0.055, (x, 4.12, z), "M_Gold", n=8)
    runde("Fernrohr", (x, 3.72, z), [rod(0.05, 0.44, (x, 3.74, z), "M_Messing", "z", 9, 0.01)], "y", 288)
    # goldene Lichter im Laub
    for i in range(26):
        w, h = i * 2.399, (i % 9) / 9
        q = 2.65 * (0.90 - 0.42 * h)
        ball(0.075, (kx + q * math.cos(w), 6.15 + h * 1.95, kz + q * math.sin(w)), "M_Fenster" if i % 3 else "M_Gold", 1.0, 7)
    for x, z in KANTEN + ECKEN:
        feld(x, z, boden_platten("M_Marmor", "M_Creme", 4, 0.05))

    def springbrunnen(x, z):
        lathe([(0.66, 0), (0.70, 0.24), (0.58, 0.24), (0.56, 0.14), (0, 0.14)], (x, 0.05, z), "M_Marmor", 18, 0.02)
        lathe([(0.57, 0.18), (0, 0.19)], (x, 0.05, z), "M_Wasser", 18)
        lathe([(0.10, 0.14), (0.07, 0.55), (0.30, 0.68), (0.28, 0.72), (0, 0.70)], (x, 0.05, z), "M_Marmor", 14)
        G.puls("Wasser", (x, 0.80, z), [lathe([(0.03, 0), (0.05, 0.22), (0.15, 0.34), (0, 0.38)], (x, 0.76, z), "M_Glas", 10)], 0.25, 36)
        ball(0.06, (x, 0.80, z), "M_Gold", n=8)
    dazu(-1, -1, springbrunnen)

    def statue(x, z):
        box((0.62, 0.22, 0.62), (x, 0.16, z), "M_Marmor", 0.03, 2)
        box((0.46, 0.34, 0.46), (x, 0.43, z), "M_Marmor", 0.03, 2, top=0.9)
        lathe([(0, 0), (0.16, 0.02), (0.17, 0.20), (0.12, 0.44), (0.09, 0.56), (0, 0.58)], (x, 0.60, z), "M_Gold", 12)
        ball(0.125, (x, 1.26, z + 0.03), "M_Gold", 0.9, 12)
        ball(0.06, (x, 1.23, z + 0.15), "M_Gold", 0.8, 9)
        for s in (-1, 1):
            ball(0.045, (x + s * 0.09, 1.37, z), "M_Gold", n=8)
            rohr([(x + s * 0.11, 1.08, z + 0.03), (x + s * 0.20, 1.20, z + 0.08), (x + s * 0.17, 1.42, z + 0.08)], 0.035, "M_Gold", 7)
        rohr([(x, 0.66, z - 0.14), (x + 0.10, 0.70, z - 0.30), (x + 0.22, 0.92, z - 0.30)], [0.05, 0.05, 0.02], "M_Gold", 7)
    dazu(1, -1, statue)
    for q in (-1, 1):
        def eck(x, z):
            lathe([(0.30, 0), (0.38, 0.30), (0.33, 0.30), (0.30, 0.24), (0, 0.24)], (x, 0.05, z), "M_Marmor", 14)
            busch(x, 0.24, z, 0.36, "M_Busch", "M_Rot" if q > 0 else "M_Blau")
            fahne(x + q * 0.66, 0.05, z + 0.66, 1.55, "M_Blau" if q > 0 else "M_Rot", 1.1, "Fahne%d" % (q + 1))
            bank(x - q * 0.62, z + 0.52, 90, "M_Marmor", "M_Gold")
        dazu(q, 1, eck)
    for s in (-1, 1):
        seil((s * 2.66, 1.55, 2.66), (s * 0.95, 2.95, 1.2), 0.22, "M_Gold", 0.014, 9, lampion)
    # Finale: goldene Krone im Wipfel, im Spiel erst nach dem letzten Ausbau sichtbar
    alt = set(bpy.data.objects)
    y = ky - 0.10
    lathe([(0.62, 0), (0.70, 0.05), (0.66, 0.30), (0.74, 0.36), (0.60, 0.36), (0.54, 0.05)], (kx, y, kz), "M_Gold", 20, 0.012)
    for i in range(8):
        w = 2 * P * i / 8
        px, pz = kx + 0.69 * math.cos(w), kz + 0.69 * math.sin(w)
        lathe([(0.12, 0), (0.09, 0.16), (0, 0.42)], (px, y + 0.34, pz), "M_Gold", 6)
        ball(0.062, (px, y + 0.80, pz), ("M_Rot", "M_Blau")[i % 2], n=8)
    pivot("Gekroent", (kx, y, kz), [o for o in bpy.data.objects if o not in alt and o.parent is None])


def geruest():
    """Baugeruest um den Stamm, wird mit dem Baufortschritt hoeher: Stufe1 bis Stufe3."""
    for k in range(3):
        alt = set(bpy.data.objects)
        y = k * 1.15
        for a in (-1, 1):
            for b in (-1, 1):
                rod(0.045, 1.25, (a * 1.62, y + 0.60, b * 1.62), "M_Balken", "y", 7)
                rohr([(a * 1.62, y + 0.05, b * 1.62), (a * 0.62, y + 1.10, b * 1.62)], 0.030, "M_Balken", 6)
        for s in (-1, 1):
            box((3.44, 0.05, 0.40), (0, y + 1.12, s * 1.62), "M_Hellholz", 0.012, 1)
            box((0.40, 0.05, 2.84), (s * 1.62, y + 1.12, 0), "M_Hellholz", 0.012, 1)
            rod(0.030, 3.44, (0, y + 1.42, s * 1.80), "M_Balken", "x", 6)
            rod(0.030, 3.44, (s * 1.80, y + 1.42, 0), "M_Balken", "z", 6)
        mit((-1.2, y, 1.86), 0, lambda: G.leiter(0, 0, 0.0, 1.2))
        pivot("Stufe%d" % (k + 1), (0, 0, 0), [o for o in bpy.data.objects if o not in alt and o.parent is None])
    kiste(1.05, 0, 2.25, 0.34, 12)
    kiste(1.45, 0, 2.30, 0.28, -20)
    G.bretter(-1.2, 0.02, 2.35, 4, 0.8, 8)


ALLE = ["baum_1", "baum_2", "baum_3", "baum_4", "baum_5", "geruest"]

if __name__ == "__main__":
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ALLE:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
        bpy.context.scene.render.fps = 24
        random.seed(name)
        G.AN = name.upper()
        globals()[name]()
        export("baum/" + ("baum_geruest" if name == "geruest" else name), bool(bpy.data.actions))
