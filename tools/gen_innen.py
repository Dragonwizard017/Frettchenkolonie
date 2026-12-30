# Baut die Innenraeume der Gebaeude und den Eingang, durch den man sie betritt (v16.26).
#   blender --background --python tools/gen_innen.py -- [name ...]      ohne Namen: alle
# Raeume der Siedlerzeit: tools/gen_innen_siedler.py
# Schreibt nach FK_3D/assets/innen/. x = rechts, y = oben, z = vorne. Die Tuer liegt immer vorn: Mitte (0, 0, Tiefe / 2).
#
# Massstab: Drinnen ist alles MASS-mal so gross wie draussen. Das Frettchen schaut aus 0.55 m Hoehe, Tische sind darum nur 0.5 m hoch.
# Anker (leere Knoten), die das Spiel liest (rendering/InteriorRoom.gd):
#   Tuer, Arbeit_<WARE> (hier liegt das Werkstueck), Kamera_<WARE> (Blick waehrend der Arbeit), Platz_1..n (Arbeiter), Licht_* (Lampe), Feuer_* (flackernde Lampe), Kol_* (Kollisionskasten, Groesse = Skalierung)
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_gebaeude as gb  # noqa: E402
import klein  # noqa: E402
from gen_gebaeude import bogen, busch, fass, fels, feuer, kiste, korb, laterne, runde, sack, schwing, zahnrad  # noqa: E402
from gen_modelle import PAL, STRUKTUR, ball, box, ecken_schatten, finish, g, join_static, lathe, mesh, rod, roof, write  # noqa: E402

MASS = 2.2                       # wie DoorPortal.MASS im Spiel
TUER_R, TUER_H = 0.23, 0.37      # Oeffnung draussen: halbe Breite und Hoehe bis zum Bogenansatz
_kol = 0


# ── Anker ───────────────────────────────────────────────────────────────────

def anker(name, pos, grad=0, groesse=(1, 1, 1)):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.location = g(pos)
    e.rotation_euler = (0, 0, math.radians(grad))
    e.scale = (groesse[0], groesse[2], groesse[1])
    return e


def kol(pos, groesse, grad=0):
    """Kollisionskasten; pos = Mitte."""
    global _kol
    _kol += 1
    anker("Kol_%d" % _kol, pos, grad, groesse)


def gross(pos, grad, f, s=1.4):
    """Wie gen_gebaeude.mit(), vertraegt aber auch bewegte Teile: Drehpunkte haengen danach an einem Sammelknoten."""
    vor = set(bpy.data.objects)
    f()
    bpy.context.view_layer.update()
    m = Matrix.Translation(g(pos)) @ Matrix.Rotation(math.radians(grad), 4, "Z") @ Matrix.Scale(s, 4)
    neu = [o for o in bpy.data.objects if o not in vor and o.parent is None]
    halter = None
    for o in neu:
        if o.type == "MESH":
            o.matrix_world = m @ o.matrix_world
            continue
        if halter is None:
            halter = bpy.data.objects.new("Gruppe", None)
            bpy.context.collection.objects.link(halter)
            halter.matrix_world = m
        o.parent = halter                                               # eigene Lage und Bewegung bleiben, der Halter setzt den Ort
    bpy.context.view_layer.update()


def stange(r, l, pos, material, achse="y", seiten=8, bevel=0.0, rot=(0, 0, 0)):
    """Wie rod() entlang y, aber schraeg gestellt."""
    return lathe([(0, -l / 2), (r, -l / 2), (r, l / 2), (0, l / 2)], pos, material, seiten, bevel, rot=rot)


def rolle(r, m):
    """Material der Huelle mit seiner Aufgabe im Namen (w Wand, s Sockel, d Dach, b Balken, f Boden, r Fensterrahmen): Hw_M_Wand sieht aus wie M_Wand,
    das Spiel darf es aber je Ausbaustufe gegen Stein, Backstein oder Marmor tauschen (rendering/InteriorStil.gd)."""
    if m is None or m == "M_Scheibe" or m[0] == "H":
        return m
    n = "H%s_%s" % (r, m)
    PAL[n] = PAL[m]
    if m in STRUKTUR:
        STRUKTUR[n] = STRUKTUR[m]
    return n


# ── Huelle ──────────────────────────────────────────────────────────────────

def bogen_punkte(r, h, n=12):
    return [(r, 0)] + [(r * math.cos(math.pi * i / n), h + r * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(-r, 0)]


def bogen_ring(ri, ra, h, z0, z1, material, bevel=0.02):
    """Runder Tuerstock: Ring zwischen den Radien ri und ra, von z0 bis z1."""
    a, b = bogen_punkte(ri, h), bogen_punkte(ra, h)
    n = len(a)
    vs = [(x, y, z) for z in (z0, z1) for q in (a, b) for x, y in q]
    fs = []
    for i in range(n - 1):
        fs += [(i, i + 1, n + i + 1, n + i), (2 * n + i, 3 * n + i, 3 * n + i + 1, 2 * n + i + 1),
               (i, 2 * n + i, 2 * n + i + 1, i + 1), (n + i, n + i + 1, 3 * n + i + 1, 3 * n + i)]
    for i in (0, n - 1):
        fs.append((i, n + i, 3 * n + i, 2 * n + i))
    return finish(mesh("Tuerstock", vs, fs), bevel, 2, material, 50.0)


def wand_mit_tuer(b, h, z, dicke, material, r=TUER_R * MASS + 0.05, ha=TUER_H * MASS):
    """Vorderwand mit rundem Durchgang in der Mitte; die Innenseite liegt bei z."""
    box((b / 2 - r, h, dicke), (-(b / 2 + r) / 2, h / 2, z + dicke / 2), material, 0.0, 1, teilen=3)
    box((b / 2 - r, h, dicke), ((b / 2 + r) / 2, h / 2, z + dicke / 2), material, 0.0, 1, teilen=3)
    p = bogen_punkte(r, ha)[1:-1]
    n = len(p)
    m = 7                                                               # Reihen bis zur Decke, damit Eckenschatten und Muster sauber laufen
    vs = [(x, y + (h - y) * k / m, q) for q in (z, z + dicke) for k in range(m + 1) for x, y in p]
    o = n * (m + 1)
    fs = [(i, i + 1, o + i + 1, o + i) for i in range(n - 1)]
    for k in range(m):
        for i in range(n - 1):
            a = k * n + i
            fs += [(a, a + 1, a + n + 1, a + n), (o + a, o + a + n, o + a + n + 1, o + a + 1)]
    finish(mesh("Sturz", vs, fs), 0.0, 1, material)
    for s in (-1, 1):
        kol((s * (b / 2 + r) / 2, h / 2, z + dicke / 2), (b / 2 - r, h, dicke))
    kol((0, (h + ha + r) / 2, z + dicke / 2), (2 * r, h - ha - r, dicke))
    bogen_ring(TUER_R * MASS + 0.012, TUER_R * MASS + 0.20, ha, z - 0.10, z + 0.02, rolle("b", "M_Balken"), 0.035)
    for s in (-1, 1):                                                   # Fachwerk verdeckt die Naht zwischen Sturz und Wand
        box((0.15, h - ha - 0.05, 0.10), (s * r, (h + ha + 0.05) / 2, z - 0.02), rolle("b", "M_Balken"), 0.03, 1, teilen=2)
    box((2 * r, 0.14, 0.10), (0, ha + r + 0.32, z - 0.02), rolle("b", "M_Balken"), 0.03, 1)
    anker("Tuer", (0, 0, z))


def boden(b, t, material="M_Diele", breite=0.46):
    material = rolle("f", material)
    n = round(t / breite)
    for i in range(n):                                                  # Dielen laufen quer zur Blickrichtung, versetzt gestossen
        z = -t / 2 + t * (i + 0.5) / n
        x = -b / 2
        while x < b / 2 - 0.05:
            l = min(random.uniform(1.8, 3.2), b / 2 - x)
            if b / 2 - x - l < 0.7:
                l = b / 2 - x
            box((l - 0.012, 0.08, t / n - 0.012), (x + l / 2, -0.04 + random.uniform(-0.004, 0.004), z), material, 0.012, 1, teilen=2)
            x += l
    box((b, 0.05, t), (0, -0.09, 0), "M_Dunkel", 0, 1)
    kol((0, -0.5, 0.6), (b + 1.0, 1.0, t + 3.0))                        # reicht unter der Tuerschwelle hindurch


def steinboden(b, t, material="M_Platte", s=0.9):
    material = rolle("f", material)
    nx, nz = round(b / s), round(t / s)
    for i in range(nx):
        for k in range(nz):
            box((b / nx - 0.03, 0.08, t / nz - 0.03), (-b / 2 + b * (i + 0.5) / nx, -0.04 + random.uniform(-0.008, 0.006), -t / 2 + t * (k + 0.5) / nz),
                material, 0.025, 1, teilen=1)
    box((b, 0.05, t), (0, -0.075, 0), "M_FelsDunkel", 0, 1)
    kol((0, -0.5, 0.6), (b + 1.0, 1.0, t + 3.0))


def giebel(t, y0, y1, x, dicke, material):
    s = 1 if x > 0 else -1
    vs = [(x + q, y, z) for q in (0, s * dicke) for y, z in ((y0, -t / 2), (y0, t / 2), (y1, 0))]
    o = finish(mesh("Giebel", vs, [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0, 1, material)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
    bm.to_mesh(o.data)
    bm.free()


def huelle(b, t, h, first, wand="M_Wand", sockel="M_Holz", dach="M_Holz", sockelhoehe=0.95, binder=3):
    """Raum mit Satteldach (First entlang x): Waende, Sockel aus Brettern, Balken, offener Dachstuhl."""
    d = 0.3
    wand, sockel, dach = rolle("w", wand), rolle("s", sockel), rolle("d", dach)
    anker("Huelle", (0, h, 0), 0, (b, first, t))                       # Masse fuer den Schmuck der Ausbaustufen
    box((b + 2 * d, h, d), (0, h / 2, -t / 2 - d / 2), wand, 0, 1, teilen=4)
    kol((0, h / 2, -t / 2 - d / 2), (b + 2 * d, h, d))
    for s in (-1, 1):
        box((d, h, t), (s * (b / 2 + d / 2), h / 2, 0), wand, 0, 1, teilen=4)
        kol((s * (b / 2 + d / 2), h / 2, 0), (d, h, t))
        giebel(t + 0.35, h - 0.02, first + 0.15, s * b / 2, d, wand)
    wand_mit_tuer(b, h, t / 2, d, wand)
    if sockel:
        n = round(b / 0.42)
        for i in range(n):
            x = -b / 2 + b * (i + 0.5) / n
            hh = sockelhoehe + random.uniform(-0.03, 0.03)
            box((b / n - 0.015, hh, 0.05), (x, hh / 2, -t / 2 + 0.03), sockel, 0.012, 1)
            if abs(x) > 0.95:
                box((b / n - 0.015, hh, 0.05), (x, hh / 2, t / 2 - 0.03), sockel, 0.012, 1)
        n = round(t / 0.42)
        for i in range(n):
            for s in (-1, 1):
                hh = sockelhoehe + random.uniform(-0.03, 0.03)
                box((0.05, hh, t / n - 0.015), (s * (b / 2 - 0.03), hh / 2, -t / 2 + t * (i + 0.5) / n), sockel, 0.012, 1)
        for s in (-1, 1):
            box((0.10, 0.09, t), (s * (b / 2 - 0.05), sockelhoehe + 0.04, 0), rolle("b", "M_Balken"), 0.025, 1)
        box((b, 0.09, 0.10), (0, sockelhoehe + 0.04, -t / 2 + 0.05), rolle("b", "M_Balken"), 0.025, 1)
        for s in (-1, 1):
            box((b / 2 - 0.75, 0.09, 0.10), (s * (b / 4 + 0.375), sockelhoehe + 0.04, t / 2 - 0.05), rolle("b", "M_Balken"), 0.025, 1)
    for s in (-1, 1):                                                   # Balken auf der Mauerkrone schliesst die Fuge zum Dach
        box((b + 0.2, 0.30, 0.26), (0, h + 0.06, s * (t / 2 + 0.03)), rolle("b", "M_Balken"), 0.04, 1, teilen=2)
    # Dach von innen: Bretter unter dem Dach, Sparren, Binder mit Streben
    w = math.degrees(math.atan2(first - h, t / 2))
    lang = math.hypot(first - h, t / 2)
    n = 9
    for s in (-1, 1):
        for i in range(n):
            q = (i + 0.5) / n
            box((b + 0.5, 0.06, lang / n + 0.01), (0, h + (first - h) * q + 0.10, s * t / 2 * (1 - q)), dach, 0.01, 1, rot=(s * w, 0, 0), teilen=2)
    box((b + 0.3, 0.22, 0.20), (0, first - 0.05, 0), rolle("b", "M_Balken"), 0.04)
    for i in range(binder):
        x = -b / 2 + b * (i + 0.5) / binder if binder > 1 else 0
        for s in (-1, 1):
            box((0.18, 0.18, lang + 0.1), (x, (h + first) / 2 - 0.04, s * t / 4), rolle("b", "M_Balken"), 0.035, rot=(s * w, 0, 0))
            box((0.13, 0.13, (first - h) * 0.85), (x, h + (first - h) * 0.32, s * t * 0.13), rolle("b", "M_Balken"), 0.03, rot=(-s * 48, 0, 0))
        box((0.22, 0.24, t + 0.1), (x, h, 0), rolle("b", "M_Balken"), 0.04)
        box((0.16, first - h, 0.16), (x, (h + first) / 2, 0), rolle("b", "M_Balken"), 0.035)
        for s in (-1, 1):
            box((0.20, h, 0.14), (x, h / 2, s * (t / 2 - 0.07)), rolle("b", "M_Balken"), 0.035) if s < 0 or abs(x) > 1.0 else None
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.24, h, 0.24), (sx * (b / 2 - 0.10), h / 2, sz * (t / 2 - 0.10)), rolle("b", "M_Balken"), 0.045)


# ── Einrichtung ─────────────────────────────────────────────────────────────

def an_wand(seite, b, t, pos, f):
    """Baut f (Blick nach +z) an eine Wand: "hinten", "links", "rechts", "vorn"; pos = Stelle entlang der Wand."""
    x, z, w = {"hinten": (pos, -t / 2, 0), "links": (-b / 2, pos, 90), "rechts": (b / 2, pos, -90), "vorn": (pos, t / 2, 180)}[seite]
    gross((x, 0, z), w, f, 1.0)


def innenfenster(y=1.75, b=0.9, h=1.1, blumen=True):
    box((b + 0.24, h + 0.24, 0.12), (0, y, 0.04), rolle("r", "M_Hellholz"), 0.035)
    box((b, h, 0.10), (0, y, 0.07), "M_Scheibe", 0.02, 1)
    box((0.06, h, 0.05), (0, y, 0.13), rolle("r", "M_Hellholz"), 0.012, 1)
    box((b, 0.06, 0.05), (0, y + h * 0.12, 0.13), rolle("r", "M_Hellholz"), 0.012, 1)
    box((b + 0.36, 0.08, 0.30), (0, y - h / 2 - 0.14, 0.13), "M_Holz", 0.025)
    if blumen:
        lathe([(0.07, 0), (0.10, 0.15), (0.115, 0.15), (0.115, 0.19), (0, 0.17)], (b * 0.28, y - h / 2 - 0.10, 0.15), "M_Ton", 9)
        for i in range(4):
            a = i * 1.7
            ball(0.06, (b * 0.28 + 0.06 * math.cos(a), y - h / 2 + 0.13 + 0.03 * (i % 2), 0.15 + 0.05 * math.sin(a)), ("M_Bluete", "M_Blatt")[i % 2], n=7)


def haengelampe(x, y, z, laenge, name, s=2.2):
    """Laterne an einer Kette, y = Unterkante der Laterne."""
    t = [rod(0.014, laenge, (x, y + 0.28 * s + laenge / 2, z), "M_Dunkel", "y", 5, 0)] + laterne(x, y, z, s=s)
    schwing(name, (x, y + 0.28 * s + laenge, z), t, "z", 2.5, 120)
    anker("Licht_" + name, (x, y + 0.02, z))


def ofen(x, z):
    """Kleiner Kanonenofen mit Rohr."""
    for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        rod(0.03, 0.14, (x + a * 0.17, 0.07, z + b * 0.17), "M_Dunkel", "y", 6, 0)
    lathe([(0.24, 0.13), (0.30, 0.18), (0.32, 0.45), (0.30, 0.72), (0.22, 0.80), (0, 0.82)], (x, 0, z), "M_FelsDunkel", 14, 0.015)
    lathe([(0.335, 0.56), (0.335, 0.61)], (x, 0, z), "M_Metall", 14)
    bogen(x, 0.24, z + 0.29, 0.12, 0.12, 0.08, "M_Dunkel")
    gb.puls("Glut", (x, 0.27, z + 0.31), [ball(0.095, (x, 0.34, z + 0.31), "M_Glut", 0.9, 9)], 0.10)
    rod(0.075, 2.6, (x, 2.05, z - 0.06), "M_FelsDunkel", "y", 10, 0.01)
    rod(0.095, 0.06, (x, 1.3, z - 0.06), "M_Dunkel", "y", 10, 0.01)
    lathe([(0, 0), (0.09, 0.01), (0.115, 0.08), (0.08, 0.15), (0, 0.17)], (x + 0.05, 0.82, z + 0.06), "M_DachWerk", 11)      # Teekessel
    rod(0.014, 0.13, (x + 0.05, 1.02, z + 0.06), "M_Balken", "x", 6, 0)
    kol((x, 0.6, z), (0.7, 1.2, 0.7))
    anker("Feuer_Ofen", (x, 0.45, z + 0.75))


def teppich(x, z, r, m="M_Teppich"):
    lathe([(r, 0.0), (r, 0.018), (0, 0.02)], (x, 0.002, z), m, 26)
    lathe([(r * 0.80, 0.0), (r * 0.80, 0.022), (0, 0.024)], (x, 0.002, z), "M_Creme", 26)
    lathe([(r * 0.68, 0.0), (r * 0.68, 0.026), (0, 0.028)], (x, 0.002, z), m, 26)
    lathe([(r * 0.26, 0.0), (r * 0.26, 0.030), (0, 0.032)], (x, 0.002, z), "M_Gelb", 16)


def hocker(x, z, h=0.24, r=0.17):
    lathe([(r * 0.9, h - 0.05), (r, h - 0.03), (r, h), (0, h)], (x, 0, z), "M_Hellholz", 12, 0.01)
    for i in range(3):
        a = 2.1 * i
        rod(0.022, h - 0.04, (x + r * 0.62 * math.cos(a), (h - 0.04) / 2, z + r * 0.62 * math.sin(a)), "M_Balken", "y", 6, 0)


def becher(x, y, z, m="M_Creme"):
    lathe([(0.042, 0), (0.05, 0.10), (0.042, 0.10), (0.038, 0.075), (0, 0.075)], (x, y, z), m, 10)


def bild(x, y, m1="M_Blau", m2="M_Busch"):
    box((0.62, 0.48, 0.05), (x, y, 0.03), "M_Holz", 0.02)
    box((0.52, 0.38, 0.02), (x, y, 0.055), m1, 0, 1)
    ball(0.10, (x + 0.10, y + 0.06, 0.05), "M_Gelb", 0.9, 9)
    box((0.52, 0.14, 0.015), (x, y - 0.12, 0.062), m2, 0, 1)


def grosser_stamm(x, y, z, l, r, achse="z"):
    rod(r, l, (x, y, z), "M_Balken", achse, 14, 0.03)
    d = {"x": (l + 0.02, 0), "z": (l + 0.02, 0)}[achse][0]
    rod(r * 0.86, d, (x, y, z), "M_Hellholz", achse, 14, 0.01)
    rod(r * 0.45, d + 0.008, (x, y, z), "M_Diele", achse, 12, 0)
    rod(r * 0.30, d + 0.014, (x, y, z), "M_Hellholz", achse, 10, 0)


def werkbank(x, z, b=1.8, grad=0):
    def f():
        box((b, 0.09, 0.62), (0, 0.48, 0), "M_Hellholz", 0.025)
        for s in (-1, 1):
            box((0.12, 0.44, 0.50), (s * (b / 2 - 0.14), 0.22, 0), "M_Balken", 0.03)
        box((b - 0.3, 0.05, 0.46), (0, 0.14, 0), "M_Holz", 0.015, 1)
        box((0.20, 0.13, 0.16), (b * 0.34, 0.59, 0.12), "M_Metall", 0.02, 1)
        rod(0.018, 0.24, (b * 0.34, 0.60, 0.24), "M_Balken", "x", 6, 0)
        box((0.32, 0.05, 0.07), (-b * 0.2, 0.55, 0.10), "M_Metall", 0.01, 1, rot=(0, 20, 0))
    gross((x, 0, z), grad, f, 1.0)
    kol((x, 0.26, z), (b, 0.55, 0.62), grad)


def werkzeugwand(y=1.35, b=2.0):
    box((b, 0.85, 0.05), (0, y, 0.09), "M_Hellholz", 0.02, 1)
    for i, m in enumerate(("M_Metall", "M_Rot", "M_Metall", "M_Dunkel", "M_Metall")):
        x = -b / 2 + b * (i + 0.5) / 5
        rod(0.024, 0.50, (x, y - 0.04, 0.15), "M_Balken", "y", 6, 0)
        if i == 2:                                                      # Fuchsschwanz
            box((0.13, 0.42, 0.02), (x, y - 0.02, 0.17), "M_Metall", 0.005, 1, top=0.6)
            box((0.12, 0.14, 0.05), (x, y + 0.26, 0.16), "M_Holz", 0.03)
        else:
            box((0.22 - 0.03 * (i % 2), 0.13, 0.08), (x, y + 0.21, 0.16), m, 0.02, 1)


def besen(x, z, grad=12):
    def f():
        rod(0.022, 1.05, (0, 0.66, 0), "M_Hellholz", "y", 7, 0)
        lathe([(0.13, 0), (0.10, 0.14), (0.04, 0.22)], (0, 0, 0), "M_Heu", 9)
    gross((x, 0, z), grad, f, 1.0)


def spaene(x, z, r):
    lathe([(r, 0), (r * 0.75, r * 0.16), (r * 0.35, r * 0.36), (0, r * 0.42)], (x, 0, z), "M_Hellholz", 15, wobble=0.07)
    for i in range(9):
        a = i * 0.7 + 0.2
        q = r * random.uniform(1.0, 1.5)
        box((0.07, 0.012, 0.04), (x + q * math.cos(a), 0.01, z + q * math.sin(a)), "M_Hellholz", 0, 1, rot=(0, random.uniform(0, 180), 0))


# ── Eingang (draussen) ──────────────────────────────────────────────────────

def eingang():
    """Runder Tuerstock mit kleinem Dach. Ursprung = Mitte der Schwelle, vorn (+z) ist draussen. Der Durchblick beginnt genau bei z = 0."""
    bogen_ring(TUER_R + 0.0065, TUER_R + 0.085, TUER_H, -0.40, 0.0, "M_Balken", 0.02)
    bogen_ring(TUER_R + 0.06, TUER_R + 0.12, TUER_H, -0.42, -0.06, "M_Stein", 0.02)
    gross((0, 0, -0.17), 90, lambda: roof("M_DachWerk", 0.44, 0.44, 0.62, 0.90, 2, thick=0.07, sag=0.0, spalten=3), 1.0)
    ball(0.045, (0, 0.80, 0.02), "M_Gelb", n=8)
    laterne(TUER_R + 0.17, 0.34, -0.06, s=0.75)
    box((0.03, 0.03, 0.14), (TUER_R + 0.17, 0.59, -0.10), "M_Balken", 0.008, 1)


def treppe():
    """Holztreppe fuer Gebaeude auf einer Gelaendestufe (1.2 m). Ursprung = Schwelle, fuehrt nach vorn (+z) hinunter; Schraege wie DoorPortal.treppe()."""
    n = 8
    for i in range(n):
        y, z = -1.2 * (i + 0.5) / n, 0.05 + 1.65 * (i + 0.5) / n
        box((0.86, 0.05, 0.25), (random.uniform(-0.01, 0.01), y - 0.025, z), "M_Hellholz", 0.012, 1)
    w = math.degrees(math.atan2(1.2, 1.65))
    for s in (-1, 1):
        box((0.07, 0.17, 2.02), (s * 0.40, -0.70, 0.87), "M_Balken", 0.02, 1, rot=(w, 0, 0))
        for z in (0.12, 1.62):
            y = -1.2 * z / 1.65
            box((0.07, 0.62, 0.07), (s * 0.46, y + 0.20, z), "M_Balken", 0.018)
            ball(0.05, (s * 0.46, y + 0.53, z), "M_Hellholz", n=8)
        box((0.05, 0.05, 1.90), (s * 0.46, -1.2 * 0.87 / 1.65 + 0.44, 0.87), "M_Holz", 0.015, 1, rot=(w, 0, 0))


def blatt():
    """Tuerblatt, Ursprung = Angel links unten."""
    x = TUER_R
    bogen(x, 0.008, 0.025, TUER_R, TUER_H - 0.008, 0.045, "M_Tuer")
    for i in (-1, 0, 1):
        box((0.012, 0.44 if i else 0.52, 0.01), (x + i * 0.115, 0.27, 0.050), "M_Dunkel", 0, 1)
        box((0.012, 0.44 if i else 0.52, 0.01), (x + i * 0.115, 0.27, 0.000), "M_Dunkel", 0, 1)
    for y in (0.12, 0.38):
        for z in (0.054, -0.004):
            box((0.30, 0.035, 0.012), (x - 0.06, y, z), "M_Dunkel", 0.004, 1)
    for z in (0.072, -0.022):
        ball(0.026, (x + 0.155, 0.27, z), "M_Gelb", n=8)


# ── Raeume ──────────────────────────────────────────────────────────────────

def sawmill():
    b, t = 11.0, 8.6
    huelle(b, t, 3.2, 5.4, binder=3)
    boden(b, t)
    # Blickfang: Raederwerk an der Rueckwand treibt das grosse Saegeblatt
    runde("GrossesRad", (-1.15, 2.15, -4.02), zahnrad(-1.15, 2.15, -4.02, 1.25, "z", "M_Holz", 18, 0.16), "z", 384)
    runde("KleinesRad", (0.42, 1.55, -4.02), zahnrad(0.42, 1.55, -4.02, 0.50, "z", "M_Metall", 9, 0.14), "z", 192, -1)
    for x, y in ((-1.15, 2.15), (0.42, 1.55)):
        rod(0.09, 0.40, (x, y, -4.0), "M_Dunkel", "z", 10, 0.01)
    rod(0.055, 2.95, (0.42, 1.55, -2.62), "M_Metall", "z", 9, 0.01)      # Welle vom kleinen Rad nach vorn
    for x in (-0.30, 1.14):
        box((0.14, 1.75, 0.14), (x, 0.87, -1.22), "M_Balken", 0.03)
    box((1.6, 0.16, 0.16), (0.42, 1.72, -1.22), "M_Balken", 0.03)
    # Saegetisch mit Schlitten; das Blatt ragt in der Mitte hoch
    box((5.2, 0.12, 1.25), (0.42, 0.46, -1.95), "M_Holz", 0.03, teilen=2)
    for x in (-1.9, -0.7, 1.55, 2.75):
        for z in (-2.42, -1.48):
            box((0.14, 0.42, 0.14), (x, 0.21, z), "M_Balken", 0.03)
    box((4.9, 0.08, 0.10), (0.42, 0.18, -1.48), "M_Balken", 0.02, 1)
    kol((0.42, 0.4, -1.95), (5.3, 0.8, 1.3))
    sz = -1.95
    scheibe = [rod(0.40, 0.022, (0.42, 0.58, sz), "M_Metall", "z", 30, 0.006), rod(0.10, 0.05, (0.42, 0.58, sz), "M_Dunkel", "z", 12, 0.012)]
    for i in range(22):
        a = 2 * math.pi * i / 22
        scheibe.append(box((0.08, 0.075, 0.020), (0.42 + 0.40 * math.cos(a), 0.58 + 0.40 * math.sin(a), sz), "M_Metall", 0.004, 1, rot=(0, 0, math.degrees(a) + 24)))
    runde("Blatt", (0.42, 0.58, sz), scheibe, "z", 64)
    rod(0.03, 0.98, (0.42, 1.06, sz), "M_Dunkel", "y", 6, 0)                 # Riemen von der Welle zum Blatt
    for z in (-2.36, -1.54):                                            # Anschlaege
        box((4.6, 0.07, 0.06), (0.42, 0.555, z), "M_Balken", 0.015, 1)
    # Kran mit Stamm am Balken
    schwing("Kette", (-3.67, 3.1, -0.9), [rod(0.018, 1.05, (-3.67, 2.58, -1.5), "M_Dunkel", "y", 5, 0), rod(0.018, 1.05, (-3.67, 2.58, -0.3), "M_Dunkel", "y", 5, 0),
                                          rod(0.24, 2.2, (-3.67, 1.90, -0.9), "M_Balken", "z", 14, 0.03), rod(0.205, 2.22, (-3.67, 1.90, -0.9), "M_Hellholz", "z", 14, 0.01),
                                          rod(0.11, 2.235, (-3.67, 1.90, -0.9), "M_Diele", "z", 10, 0)], "x", 1.6, 144)
    # Stammlager links
    for i, (x, y) in enumerate(((-4.95, 0.28), (-4.36, 0.28), (-3.77, 0.28), (-4.66, 0.78), (-4.07, 0.78), (-4.36, 1.28))):
        grosser_stamm(x, y, -2.65 + 0.06 * (i % 3), 2.5, 0.285)
    for z in (-3.6, -1.7):
        box((0.12, 0.9, 0.12), (-3.38, 0.45, z), "M_Balken", 0.03)
    kol((-4.36, 0.7, -2.65), (2.0, 1.4, 2.7))
    # Bretterregal rechts
    for z in (-3.5, -2.1, -0.7):
        for x in (4.15, 5.28):
            box((0.12, 2.3, 0.12), (x, 1.15, z), "M_Balken", 0.03)
        for y in (0.22, 0.95, 1.68):
            box((1.25, 0.10, 0.10), (4.72, y, z), "M_Balken", 0.02, 1)
    for e, y in enumerate((0.27, 1.00, 1.73)):
        for i in range((4, 3, 2)[e]):
            for k in range(3):
                box((0.33, 0.07, 3.0 + random.uniform(-0.15, 0.15)), (4.37 + k * 0.35 + random.uniform(-0.015, 0.015), y + 0.04 + i * 0.08, -2.1 + random.uniform(-0.08, 0.08)),
                    ("M_Hellholz", "M_Diele", "M_Hellholz")[(i + k) % 3], 0.015, 1)
    kol((4.72, 1.1, -2.1), (1.35, 2.3, 3.1))
    # Werkecke vorn links
    an_wand("links", b, t, 2.15, lambda: werkzeugwand(1.45, 2.1))
    werkbank(-5.05, 2.15, 2.0, 90)
    gross((-4.75, 0, 3.75), 0, lambda: fass(0, 0, 0), 1.7)
    gross((-4.15, 0, 3.85), 0, lambda: fass(0, 0, 0, oben="M_Wasser"), 1.45)
    kol((-4.5, 0.4, 3.8), (1.1, 0.8, 0.6))
    spaene(-1.75, -0.75, 0.50)
    spaene(1.9, -0.80, 0.34)
    besen(-2.55, -0.72)
    # Gemuetliche Ecke vorn rechts
    teppich(3.75, 2.45, 1.05)
    ofen(4.85, 3.65)
    hocker(3.25, 2.75)
    hocker(4.15, 1.95)
    gross((3.75, 0, 2.45), 0, lambda: (lathe([(0.30, 0.27), (0.31, 0.32), (0, 0.33)], (0, 0, 0), "M_Holz", 16, 0.01), rod(0.05, 0.27, (0, 0.135, 0), "M_Balken", "y", 8)), 1.0)
    becher(3.65, 0.33, 2.52)
    becher(3.88, 0.33, 2.40, "M_DachWerk")
    lathe([(0, 0), (0.08, 0.01), (0.09, 0.05), (0, 0.09)], (3.78, 0.33, 2.62), "M_Heu", 9)
    kol((3.75, 0.17, 2.45), (0.5, 0.35, 0.5))
    an_wand("rechts", b, t, 1.55, lambda: bild(0, 1.75))
    gross((5.05, 0, 0.85), 0, lambda: kiste(0, 0, 0, 0.30, 8), 1.6)
    gross((5.05, 0.44, 0.88), 0, lambda: korb(0, 0, 0, 0.15, "M_Rot"), 1.5)
    kol((5.05, 0.35, 0.85), (0.6, 0.7, 0.6))
    # Fenster
    for p in (-3.4, 3.4):
        an_wand("hinten", b, t, p * 0.93, lambda: innenfenster(2.05, 0.85, 1.05, False))
    an_wand("links", b, t, 0.35, lambda: innenfenster(1.95, 0.95, 1.10))
    an_wand("rechts", b, t, 2.95, lambda: innenfenster(1.95, 0.80, 0.95))
    for p in (-2.7, 2.7):
        an_wand("vorn", b, t, p, lambda: innenfenster(1.95, 0.95, 1.10))
    # Eigenes Detail: Vogelnest auf dem Balken
    lathe([(0.10, 0), (0.17, 0.07), (0.18, 0.13), (0.14, 0.13), (0, 0.06)], (3.67, 3.32, 0.75), "M_Heu", 12, wobble=0.05)
    schwing("Vogel", (3.67, 3.40, 0.75), [ball(0.09, (3.67, 3.47, 0.75), "M_Blau", 0.9, 9), ball(0.06, (3.61, 3.57, 0.79), "M_Blau", 1.0, 9),
                                          lathe([(0.018, 0), (0, 0.05)], (3.56, 3.57, 0.83), "M_Gelb", 6, rot=(0, 0, 90)), ball(0.013, (3.575, 3.59, 0.83), "M_Dunkel", n=6)], "y", 28, 96)
    haengelampe(0, 2.05, 0.9, 0.55, "Mitte", 1.9)
    haengelampe(-3.67, 2.0, 2.3, 0.60, "Links", 1.7)
    haengelampe(3.67, 2.0, 1.7, 0.60, "Rechts", 1.7)
    anker("Arbeit_PLANKS", (0.42, 0.525, sz))
    anker("Kamera_PLANKS", (-1.25, 1.42, sz))
    anker("Platz_1", (-1.35, 0, -0.45), 180)
    anker("Platz_2", (2.75, 0, 0.35), 90)


def geschirr(y, b):
    """Wandbord mit Tellern und Kruegen."""
    box((b, 0.05, 0.26), (0, y, 0.14), "M_Holz", 0.015, 1)
    for s in (-1, 1):
        box((0.05, 0.18, 0.18), (s * (b / 2 - 0.12), y - 0.11, 0.10), "M_Balken", 0.012, 1)
    n = int(b / 0.26)
    for i in range(n):
        x = -b / 2 + b * (i + 0.5) / n
        if i % 3 == 0:
            lathe([(0.10, -0.014), (0.115, 0.0), (0.07, 0.012), (0, 0.012)], (x, y + 0.145, 0.07), ("M_Creme", "M_DachWerk")[i % 2], 14, rot=(78, 0, 0))
        else:
            lathe([(0.055, 0), (0.08, 0.07), (0.05, 0.14), (0.06, 0.18), (0.045, 0.18), (0, 0.13)], (x, y + 0.025, 0.14), ("M_Ton", "M_Creme", "M_DachEssen")[i % 3], 10)


def kraeuter(x, y, z, m="M_Busch"):
    rod(0.008, 0.12, (x, y + 0.24, z), "M_Heu", "y", 5, 0)
    lathe([(0, 0), (0.09, 0.04), (0.10, 0.12), (0.02, 0.24)], (x, y, z), m, 7, wobble=0.12)


def bank(x, z, l, grad=0):
    def f():
        box((l, 0.06, 0.26), (0, 0.24, 0), "M_Hellholz", 0.02, 1)
        for s in (-1, 1):
            box((0.08, 0.22, 0.20), (s * (l / 2 - 0.16), 0.11, 0), "M_Balken", 0.02, 1)
    gross((x, 0, z), grad, f, 1.0)


def cookhouse():
    b, t = 11.4, 8.8
    huelle(b, t, 3.1, 5.0, binder=3)
    steinboden(b, t)
    # Blickfang: grosse Feuerstelle mit Kessel unter gemauertem Rauchfang
    for s in (-1, 1):
        box((0.55, 2.0, 1.1), (s * 1.35, 1.0, -3.90), "M_Ziegel", 0.05, teilen=2)
        box((0.68, 0.20, 1.22), (s * 1.35, 0.10, -3.88), "M_Stein", 0.04)
        fels(s * 1.32, 1.95, -3.42, 0.12, "M_Stein", n=10)
    box((3.5, 0.34, 1.25), (0, 2.12, -3.86), "M_Balken", 0.06, teilen=2)
    lathe([(1.72, 2.28), (1.60, 2.42), (0.75, 3.6), (0.70, 5.0)], (0, 0, -4.05), "M_Ziegel", 4, 0.05, 2, rot=(0, 45, 0))
    box((2.2, 0.14, 1.5), (0, 0.05, -3.55), "M_FelsDunkel", 0.04)
    box((2.3, 2.0, 0.08), (0, 1.0, -4.33), "M_FelsDunkel", 0.0, 1, teilen=2)
    gross((0, 0.10, -3.45), 0, lambda: feuer(0, 0, 0, 1.0), 1.7)
    for s in (-1, 1):
        rod(0.035, 1.75, (s * 0.95, 0.95, -3.45), "M_Dunkel", "y", 8, 0.008)
    rod(0.035, 2.1, (0, 1.80, -3.45), "M_Dunkel", "x", 8, 0.008)
    rod(0.014, 0.62, (0, 1.50, -3.45), "M_Dunkel", "y", 5, 0)
    lathe([(0, 0.44), (0.30, 0.47), (0.50, 0.66), (0.54, 0.88), (0.48, 1.06), (0.55, 1.10), (0.55, 1.15), (0.46, 1.15), (0.45, 1.02), (0, 1.00)], (0, 0, -3.45), "M_Dunkel", 20, 0.012)
    lathe([(0.455, 1.03), (0.3, 1.045), (0, 1.05)], (0, 0, -3.45), "M_Suppe", 20)
    for s in (-1, 1):
        stange(0.012, 0.75, (s * 0.26, 1.42, -3.45), "M_Dunkel", "y", 5, 0, rot=(0, 0, s * 42))
    kol((0, 0.7, -3.75), (3.4, 1.4, 1.4))
    anker("Feuer_Herd", (0, 0.55, -2.75))
    an_wand("hinten", b, t, 0, lambda: None)
    for i, (x, m) in enumerate(((-1.25, "M_DachWerk"), (-0.95, "M_Ton"), (0.95, "M_Creme"), (1.25, "M_DachEssen"))):       # Kruege auf dem Sims
        lathe([(0.07, 0), (0.11, 0.09), (0.06, 0.19), (0.08, 0.24), (0.06, 0.24), (0, 0.18)], (x, 2.29, -3.45), m, 10)
    # Backofen und Teigtisch rechts
    lathe([(1.02, 0), (1.05, 0.55), (0.98, 0.95), (0.72, 1.38), (0.34, 1.62), (0, 1.68)], (3.75, 0, -3.35), "M_Ziegel", 18, 0.03, wobble=0.015)
    lathe([(1.16, 0), (1.18, 0.30), (1.08, 0.34)], (3.75, 0, -3.35), "M_Stein", 18, 0.03)
    rod(0.20, 2.6, (3.75, 2.7, -3.55), "M_Ziegel", "y", 12, 0.02)
    bogen(3.75, 0.52, -2.42, 0.36, 0.22, 0.14, "M_Stein")
    bogen(3.75, 0.56, -2.33, 0.28, 0.20, 0.10, "M_Dunkel")
    gb.puls("Ofen", (3.75, 0.62, -2.30), [lathe([(0, -0.02), (0.22, 0), (0.18, 0.12), (0, 0.2)], (3.75, 0.62, -2.30), "M_Glut", 12)], 0.08)
    box((0.95, 0.06, 0.34), (3.75, 0.52, -2.20), "M_Stein", 0.02, 1)
    kol((3.75, 0.8, -3.3), (2.3, 1.7, 2.2))
    anker("Feuer_Ofen", (3.75, 0.85, -1.85))
    box((1.75, 0.10, 0.80), (3.75, 0.47, -1.25), "M_Hellholz", 0.03, teilen=2)
    for x in (3.02, 4.48):
        for z in (-1.52, -0.98):
            box((0.11, 0.43, 0.11), (x, 0.21, z), "M_Balken", 0.025)
    kol((3.75, 0.26, -1.25), (1.8, 0.54, 0.85))
    rod(0.055, 0.34, (4.35, 0.575, -1.42), "M_Diele", "x", 10, 0.01)
    rod(0.022, 0.56, (4.35, 0.575, -1.42), "M_Balken", "x", 7, 0)
    lathe([(0.10, 0), (0.17, 0.10), (0.18, 0.12), (0.15, 0.12), (0, 0.10)], (3.10, 0.52, -1.42), "M_Creme", 14)
    for x, z, s in ((5.25, -1.9, 0.26), (5.30, -1.35, 0.23), (4.98, -2.2, 0.20)):
        sack(x, 0, z, s)
    kol((5.25, 0.3, -1.75), (0.6, 0.6, 1.2))
    stange(0.020, 1.5, (2.45, 0.82, -3.92), "M_Hellholz", "y", 7, 0, rot=(-8, 0, 0))    # Brotschieber
    box((0.30, 0.36, 0.025), (2.45, 1.66, -4.04), "M_Hellholz", 0.012, 1, rot=(-8, 0, 0))
    # Bratspiess links
    lathe([(0.78, 0), (0.80, 0.16), (0.62, 0.18), (0.60, 0.05), (0, 0.05)], (-3.75, 0, -2.75), "M_Stein", 14, 0.04, wobble=0.04)
    gross((-3.95, 0.05, -2.75), 0, lambda: feuer(0, 0, 0, 0.95, False, "Flamme2"), 1.0)
    gross((-3.55, 0.05, -2.72), 0, lambda: feuer(0, 0, 0, 0.95, False, "Flamme3"), 1.0)
    for s in (-1, 1):
        rod(0.04, 0.92, (-3.75 + s * 0.98, 0.46, -2.75), "M_Balken", "y", 8, 0.01)
        for q in (-1, 1):
            stange(0.026, 0.22, (-3.75 + s * 0.98, 0.98, -2.75 + q * 0.07), "M_Balken", "y", 7, 0, rot=(q * 32, 0, 0))
    kol((-3.75, 0.45, -2.75), (2.2, 0.9, 1.6))
    anker("Feuer_Spiess", (-3.75, 0.55, -2.0))
    an_wand("hinten", b, t, -3.75, lambda: (box((1.9, 0.06, 0.06), (0, 2.02, 0.10), "M_Balken", 0.015, 1), [
        (stange(0.010, 0.16, (x, 1.93, 0.16), "M_Dunkel", "y", 5, 0), lathe([(r, 0), (r * 1.05, 0.05), (r, 0.05), (0, 0.02)], (x, 1.62, 0.15), m, 14, rot=(90, 0, 0)))
        for x, r, m in ((-0.70, 0.19, "M_Dunkel"), (-0.22, 0.15, "M_DachEssen"), (0.22, 0.20, "M_Dunkel"), (0.70, 0.14, "M_DachEssen"))]))
    # Anrichte rechts: hier werden Schalen gefuellt
    gross((5.10, 0, 1.55), -90, lambda: (box((2.6, 0.10, 0.80), (0, 0.50, 0), "M_Hellholz", 0.03, teilen=2), box((2.5, 0.44, 0.66), (0, 0.23, 0), "M_DachEssen", 0.03, teilen=2),
        [box((0.05, 0.36, 0.02), (x, 0.24, 0.34), "M_Hellholz", 0.008, 1) for x in (-1.05, -0.35, 0.35, 1.05)],
        korb(-1.02, 0.55, -0.12, 0.16, "M_Rot"), korb(1.02, 0.55, -0.12, 0.16, "M_Busch")), 1.0)
    kol((5.10, 0.28, 1.55), (0.85, 0.58, 2.65))
    an_wand("rechts", b, t, 1.55, lambda: (geschirr(1.30, 1.9), geschirr(1.80, 1.9)))
    # Langer Esstisch vorn links
    box((2.9, 0.09, 0.86), (-3.35, 0.45, 1.75), "M_Hellholz", 0.03, teilen=2)
    for x in (-4.45, -2.25):
        box((0.14, 0.42, 0.62), (x, 0.21, 1.75), "M_Balken", 0.03)
    kol((-3.35, 0.25, 1.75), (2.95, 0.5, 0.9))
    bank(-3.35, 1.05, 2.5)
    bank(-3.35, 2.45, 2.5)
    for x, z in ((-4.2, 1.60), (-3.4, 1.92), (-2.55, 1.58)):
        lathe([(0.06, 0), (0.12, 0.05), (0.13, 0.07), (0.10, 0.07), (0, 0.05)], (x, 0.495, z), "M_Creme", 13)
        ball(0.075, (x, 0.545, z), ("M_Suppe", "M_Rot", "M_Heu")[int(-x) % 3], 0.5, 9)
        becher(x + 0.20, 0.495, z + 0.05, "M_DachWerk")
    lathe([(0.04, 0), (0.07, 0.08), (0.035, 0.16), (0.05, 0.19), (0, 0.17)], (-3.0, 0.495, 1.72), "M_Blau", 10)
    for i in range(5):
        ball(0.045, (-3.0 + 0.05 * math.cos(i * 1.26), 0.73 + 0.02 * (i % 2), 1.72 + 0.05 * math.sin(i * 1.26)), ("M_Bluete", "M_Gelb")[i % 2], n=7)
    teppich(0, 1.9, 1.25, "M_DachEssen")
    # Vorraete und Kleinkram
    for i, x in enumerate((-5.25, -4.70)):
        gross((x, 0, 3.95), 0, lambda: fass(0, 0, 0, oben=("M_Wasser", None)[i]), 1.75)
    kol((-4.95, 0.35, 3.95), (1.2, 0.7, 0.6))
    gross((4.9, 0, 3.85), 0, lambda: kiste(0, 0, 0, 0.30, 6), 1.7)
    gross((4.9, 0.50, 3.85), 0, lambda: korb(0, 0, 0, 0.16, "M_Heu"), 1.5)
    gross((4.2, 0, 3.90), 0, lambda: korb(0, 0, 0, 0.18, "M_Rot"), 1.6)
    kol((4.6, 0.35, 3.85), (1.2, 0.7, 0.6))
    besen(-5.45, -0.35, 6)
    for x, m in ((-1.35, "M_Busch"), (-1.0, "M_Rot"), (-0.65, "M_Busch"), (0.65, "M_Heu"), (1.0, "M_Busch"), (1.35, "M_Rot")):
        kraeuter(x, 2.68, -2.9 if abs(x) < 1.2 else -2.85, m)
    rod(0.02, 3.3, (0, 3.02, -2.88), "M_Balken", "x", 6, 0)
    for p in (-2.3, 2.35):
        an_wand("hinten", b, t, p, lambda: innenfenster(2.25, 0.62, 0.85, False)) if p < 0 else None
    for p in (-0.9, 1.75):
        an_wand("links", b, t, p, lambda: innenfenster(1.85, 0.95, 1.10))
    an_wand("rechts", b, t, -0.55, lambda: innenfenster(1.90, 0.85, 1.05))
    for p in (-2.9, 2.9):
        an_wand("vorn", b, t, p, lambda: innenfenster(1.90, 0.95, 1.10))
    an_wand("links", b, t, 3.15, lambda: bild(0, 1.75, "M_DachEssen", "M_Busch"))
    # Eigenes Detail: Maus-Ente aus Ton auf dem Tisch
    schwing("Ente", (-3.75, 0.50, 1.72), [ball(0.07, (-3.75, 0.56, 1.72), "M_Gelb", 0.85, 9), ball(0.045, (-3.80, 0.65, 1.72), "M_Gelb", 1.0, 9),
                                          lathe([(0.018, 0), (0, 0.045)], (-3.84, 0.65, 1.72), "M_Glut", 6, rot=(0, 0, 90))], "x", 6, 96)
    haengelampe(-3.5, 2.05, 1.75, 0.55, "Tisch", 1.9)
    haengelampe(0.9, 2.15, 0.2, 0.40, "Mitte", 1.8)
    haengelampe(3.9, 2.05, 1.2, 0.55, "Rechts", 1.7)
    anker("Arbeit_STEW", (0, 1.05, -3.45))
    anker("Kamera_STEW", (0, 2.02, -2.45))
    anker("Arbeit_BREAD", (3.75, 0.52, -1.25))
    anker("Kamera_BREAD", (3.75, 1.38, -0.15))
    anker("Arbeit_COOKED_MEAT", (-3.75, 0.98, -2.75))
    anker("Kamera_COOKED_MEAT", (-3.75, 1.52, -1.25))
    anker("Arbeit_FOOD", (5.02, 0.55, 1.55), -90)
    anker("Kamera_FOOD", (3.72, 1.42, 1.55))
    anker("Platz_1", (1.95, 0, -2.35), 150)
    anker("Platz_2", (-1.75, 0, -1.55), -150)


def kristall(x, y, z, r, m="M_Kristall", grad=0, neig=0):
    """Gruppe aus sechs Spitzen, die auseinander wachsen."""
    for i, (a, k, w) in enumerate(((0, 1.0, 4), (20, 0.72, 24), (95, 0.55, 34), (165, 0.62, 28), (235, 0.48, 38), (305, 0.66, 26))):
        c, s = math.cos(math.radians(a + grad)), math.sin(math.radians(a + grad))
        q = 0.0 if i == 0 else 0.26 * r
        lathe([(r * 0.17 * k, -0.05), (r * 0.23 * k, r * 1.05 * k), (0, r * 1.55 * k)], (x + q * c, y, z + q * s), m, 6, rot=(w * s + neig, 0, -w * c))


def stuetze(z, b=5.6, h=2.75):
    """Tuerstock im Stollen: zwei Pfosten, Balken, Streben."""
    for s in (-1, 1):
        stange(0.15, h, (s * b / 2, h / 2, z), rolle("b", "M_Balken"), "y", 10, 0.03, rot=(0, 0, s * 3))
        stange(0.10, 1.1, (s * (b / 2 - 0.42), h - 0.40, z), rolle("b", "M_Balken"), "y", 8, 0.02, rot=(0, 0, -s * 46))
        lathe([(0.20, 0), (0.20, 0.12)], (s * b / 2, 0.0, z), "M_Stein", 10, 0.02)
    rod(0.17, b + 0.9, (0, h + 0.08, z), rolle("b", "M_Balken"), "x", 10, 0.03)


def stollen(b, t, h, wand="M_FelsDunkel", brocken="M_Fels", weg="M_Erde"):
    """Huelle unter Tage: Felswaende, Decke und Boden. Die Tuer liegt wie immer vorn."""
    d = 0.4
    # Huelle: dunkler Fels, davor Brocken in zwei Reihen
    box((b + 2 * d, h, d), (0, h / 2, -t / 2 - d / 2), wand, 0, 1, teilen=3)
    kol((0, h / 2, -t / 2 - d / 2 + 0.45), (b + 2 * d, h, d + 0.5))
    for s in (-1, 1):
        box((d, h, t), (s * (b / 2 + d / 2), h / 2, 0), wand, 0, 1, teilen=3)
        kol((s * (b / 2 + d / 2 - 0.4), h / 2, 0), (d + 0.4, h, t))
    wand_mit_tuer(b, h, t / 2, 0.3, wand)
    box((b + 1, 0.4, t + 1), (0, h + 0.2, 0), wand, 0, 1, teilen=4)
    def reihe(n, f):
        for i in range(n):
            f((i + 0.5) / n)
    for y, r in ((0.05, 1.12), (1.35, 1.15), (2.65, 1.12)):
        reihe(8, lambda q: abs(q - 0.5) * b < 1.9 and y < 2 or fels(-b / 2 + b * q + random.uniform(-0.2, 0.2), y - 0.35, -t / 2 - 0.15, r * random.uniform(0.85, 1.1), brocken, 0.95))
        for s in (-1, 1):
            reihe(6, lambda q: fels(s * (b / 2 + 0.22), y - 0.35, -t / 2 + t * q + random.uniform(-0.2, 0.2), r * random.uniform(0.85, 1.1), brocken, 0.95))
        reihe(8, lambda q: abs(q - 0.5) * b < 2.0 and y < 2 or fels(-b / 2 + b * q, y - 0.35, t / 2 + 0.38, r * random.uniform(0.8, 0.95), brocken, 0.95))
    for i in range(7):                                                  # Decke
        for k in range(6):
            fels(-b / 2 + b * (i + 0.5) / 7 + random.uniform(-0.3, 0.3), h - 0.42, -t / 2 + t * (k + 0.5) / 6 + random.uniform(-0.3, 0.3), random.uniform(1.1, 1.35), brocken, 0.5, 11)
    # Boden: Lehm mit Steinplatten
    box((b, 0.10, t + 0.2), (0, -0.05, 0), wand, 0, 1, teilen=6)
    lathe([(2.1, 0), (2.0, 0.012), (0, 0.014)], (0, 0, 0.2), weg, 26, wobble=0.10)
    lathe([(1.2, 0), (1.1, 0.010), (0, 0.012)], (-0.3, 0, 3.4), weg, 20, wobble=0.12)
    kol((0, -0.5, 0.6), (b + 1.0, 1.0, t + 3.0))
    for i in range(46):
        x, z = random.uniform(-b / 2 + 0.8, b / 2 - 0.8), random.uniform(-t / 2 + 1.0, t / 2 - 0.3)
        lathe([(random.uniform(0.18, 0.40), 0), (0.16, 0.016), (0, 0.018)], (x, -0.004, z), brocken, random.choice((6, 7, 8)), wobble=0.12)


def iron_mine():
    b, t, h = 11.6, 9.6, 3.9
    stollen(b, t, h)
    # Blickfang: Erzwand mit Kristallen hinten, davor das Geruest
    for x, y, r in ((-1.35, 1.35, 0.52), (1.30, 1.55, 0.46), (-0.65, 2.45, 0.42), (0.55, 2.60, 0.38), (-1.55, 0.45, 0.36), (1.55, 0.50, 0.40)):
        fels(x, y - r * 0.5, -t / 2 + 0.30, r, "M_Erz", 0.95, 12)
    box((2.5, 1.9, 0.5), (0, 1.0, -t / 2 + 0.28), "M_FelsDunkel", 0.08, teilen=2)
    kristall(-2.45, 0.02, -3.95, 0.62, grad=10, neig=14)
    kristall(2.55, 0.02, -3.85, 0.75, "M_Kristall2", -20, 12)
    kristall(-4.75, 0.02, 0.35, 0.50, "M_Kristall2", 70, 0)
    kristall(-1.95, 2.95, -4.35, 0.32, "M_Kristall", 40, 70)
    kristall(4.95, 1.75, 1.35, 0.36, "M_Kristall", 10, 0)
    kristall(-5.05, 1.55, -0.95, 0.34, "M_Kristall", 80, 0)
    kristall(4.85, 0.02, -1.6, 0.42, grad=-60, neig=8)
    for n, p in (("Kristall_1", (-2.4, 0.9, -3.3)), ("Kristall_2", (2.5, 1.0, -3.2)), ("Kristall_2b", (-4.3, 0.8, 0.5)), ("Kristall_1b", (4.4, 0.7, -1.5))):
        anker(n, p)
    for z in (-2.55, 0.45, 3.35):
        stuetze(z)
    # Schienen von links hinten nach rechts vorn, Lore faehrt hin und her
    def gleis():
        for i in range(17):
            box((0.86, 0.06, 0.15), (random.uniform(-0.02, 0.02), 0.03, -4.0 + i * 0.5), "M_Balken", 0.02, 1)
        for s in (-1, 1):
            box((0.06, 0.08, 8.3), (s * 0.28, 0.10, 0), "M_Metall", 0.015, 1, teilen=2)
    gross((3.72, 0, 0.0), 0, gleis, 1.0)
    w = [lathe([(0.36, 0.0), (0.52, 0.46), (0.56, 0.46), (0.56, 0.54), (0.44, 0.54), (0, 0.40)], (3.72, 0.27, 0), "M_Holz", 4, 0.03, 1, rot=(0, 45, 0))]
    w += [rod(0.12, 0.08, (3.72 + a * 0.28, 0.24, q * 0.22), "M_Dunkel", "x", 12, 0.012) for a in (-1, 1) for q in (-1, 1)]
    w += [fels(3.72 + a, 0.66, q, r, m, n=9) for a, q, r, m in ((-0.13, -0.12, 0.20, "M_Erz"), (0.15, -0.05, 0.18, "M_Fels"), (0.0, 0.16, 0.19, "M_Erz"))]
    gb.schieb("Lore", (3.72, 0, 0), w, [(0, (0, 0, -3.1)), (140, (0, 0, 2.2)), (190, (0, 0, 2.2)), (330, (0, 0, -3.1)), (384, (0, 0, -3.1))])
    # Foerderrad links hinten zieht den Eimer
    for s in (-1, 1):
        box((0.14, 2.5, 0.14), (-4.15 + s * 0.42, 1.25, -2.75), "M_Balken", 0.03, rot=(0, 0, -s * 5))
    rod(0.05, 1.0, (-4.15, 2.35, -2.75), "M_Dunkel", "x", 8, 0.01)
    runde("Rad", (-4.15, 2.35, -2.75), [rod(0.42, 0.09, (-4.15, 2.35, -2.75), "M_Holz", "x", 18, 0.02), rod(0.10, 0.16, (-4.15, 2.35, -2.75), "M_Dunkel", "x", 10, 0.01)] +
          [box((0.12, 0.09, 0.78), (-4.15, 2.35, -2.75), "M_Balken", 0.015, 1, rot=(a, 0, 0)) for a in (0, 60, 120)], "x", 192)
    lathe([(0.62, 0), (0.66, 0.34), (0.54, 0.36), (0.50, 0.05), (0, 0.04)], (-4.15, 0, -2.75), "M_Stein", 14, 0.04, wobble=0.04)
    lathe([(0.52, 0.10), (0, 0.11)], (-4.15, 0, -2.75), "M_Dunkel", 14)
    gb.schieb("Eimer", (-4.15, 0, -2.36), [rod(0.012, 1.5, (-4.15, 1.62, -2.75), "M_Heu", "y", 5, 0)] + fass(-4.15, 0.62, -2.75, 0.15, 0.24, "M_Hellholz", "M_Erz"),
              [(0, (0, 0, 0)), (90, (0, 0.55, 0)), (120, (0, 0.55, 0)), (192, (0, 0, 0))])
    kol((-4.15, 0.4, -2.75), (1.4, 0.8, 1.4))
    # Pausenecke vorn links
    teppich(-3.75, 2.45, 0.95, "M_DachRoh")
    gross((-3.75, 0, 2.45), 0, lambda: kiste(0, 0, 0, 0.30, 12), 1.35)
    laterne(-3.75, 0.385, 2.45, s=1.1)
    becher(-3.60, 0.385, 2.58)
    hocker(-4.45, 2.70)
    hocker(-3.10, 2.90)
    kol((-3.75, 0.2, 2.45), (0.5, 0.4, 0.5))
    werkbank(-4.75, 1.45, 1.5, 90)
    for i, m in enumerate(("M_Hellholz", "M_Holz", "M_Hellholz")):       # Spitzhacken lehnen an der Wand
        def f():
            rod(0.026, 0.95, (0, 0.50, 0), m, "y", 7, 0)
            box((0.56, 0.07, 0.07), (0, 0.95, 0), "M_Metall", 0.02, 1, rot=(0, 0, 4))
        gross((-5.02, 0, 3.0 + 0.36 * i), 80 + 6 * i, f, 1.0)
    # Erzhaufen und Kisten vorn rechts
    for x, z, r, m in ((2.35, -3.0, 0.24, "M_Erz"), (2.05, -2.75, 0.17, "M_Fels"), (2.55, -2.65, 0.15, "M_Erz"), (-2.15, -3.05, 0.20, "M_Erz"), (-1.95, -2.75, 0.13, "M_Fels")):
        fels(x, -0.03, z, r, m, 0.85, 10)
    gross((2.45, 0, 3.75), 0, lambda: kiste(0, 0, 0, 0.30, 10), 1.6)
    gross((2.40, 0.44, 3.75), 0, lambda: korb(0, 0, 0, 0.15, "M_Erz"), 1.5)
    gross((1.75, 0, 3.95), 0, lambda: fass(0, 0, 0), 1.6)
    kol((2.2, 0.35, 3.85), (1.3, 0.7, 0.6))
    # Pfuetze mit Tropfen, Pilze als eigenes Detail
    lathe([(0.55, 0), (0.50, 0.012), (0, 0.014)], (1.75, 0.0, 0.75), "M_Wasser", 16, wobble=0.10)
    gb.schieb("Tropfen", (1.75, 0, 0.75), [ball(0.035, (1.75, 0.05, 0.75), "M_Wasser", 1.3, 8)], [(0, (0, 2.9, 0)), (40, (0, 2.8, 0)), (58, (0, -0.1, 0)), (95, (0, -0.1, 0)), (96, (0, 2.9, 0))])
    for x, z, s in ((5.0, 2.75, 1.0), (4.82, 2.98, 0.7), (5.05, 3.12, 0.55), (-1.15, 4.35, 0.8), (-1.32, 4.42, 0.55)):
        lathe([(0.05 * s, 0), (0.035 * s, 0.14 * s)], (x, 0, z), "M_Creme", 8)
        lathe([(0.13 * s, 0.12 * s), (0.12 * s, 0.18 * s), (0.06 * s, 0.24 * s), (0, 0.25 * s)], (x, 0, z), "M_Kristall", 11)
    haengelampe(-1.9, 1.95, -2.55, 0.35, "Wand", 1.8)
    haengelampe(1.9, 1.95, 0.45, 0.35, "Mitte", 1.8)
    haengelampe(-2.1, 1.95, 3.0, 0.35, "Ecke", 1.6)
    anker("Arbeit_IRON", (0, 1.0, -t / 2 + 0.55))
    anker("Kamera_IRON", (0, 1.12, -2.20))
    anker("Platz_1", (-2.75, 0, -2.90), 170)
    anker("Platz_2", (2.35, 0, -1.95), 175)
    anker("Platz_3", (-3.20, 0, 1.45), -90)


# ── Teile, die im Raum stehen und draussen beim Minispiel gebraucht werden ─

def hackklotz(x, y, z):
    lathe([(0.34, 0), (0.29, 0.10), (0.28, 0.265)], (x, y, z), "M_Balken", 16, 0.015, wobble=0.03)
    lathe([(0.255, 0.262), (0.255, 0.28), (0, 0.28)], (x, y, z), "M_Hellholz", 18)


def brunnenring(x, y, z, h):
    """Gemauerter Ring, innen dunkel. y = Boden, h = Hoehe."""
    for k in range(3):
        for i in range(12):
            a = 2 * math.pi * (i + 0.5 * (k % 2)) / 12
            box((0.225, h / 3 - 0.012, 0.13), (x + 0.44 * math.sin(a), y + h * (k + 0.5) / 3, z + 0.44 * math.cos(a)), "M_Stein", 0.025, 1, rot=(0, math.degrees(a), 0))
    lathe([(0.52, h - 0.015), (0.53, h + 0.035), (0.35, h + 0.035), (0.35, 0.02), (0, 0.02)], (x, y, z), "M_Platte", 24, 0.01)
    lathe([(0.348, 0.03), (0, 0.035)], (x, y, z), "M_Dunkel", 20)


# ── Gegenstaende fuer die Minispiele ────────────────────────────────────────

def requisiten():
    """Jedes Teil haengt an einem Knoten mit seinem Namen (game/work/WorkGame.gd: teil())."""
    def t(name, f):
        vor = set(bpy.data.objects)
        f()
        bpy.context.view_layer.update()
        e = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(e)
        for o in set(bpy.data.objects) - vor - {e}:
            if o.parent is None:
                o.parent = e
    t("Brett", lambda: box((1.0, 0.055, 0.46), (0, 0.0275, 0), "M_Hellholz", 0.012, 1, teilen=2))
    t("Loeffel", lambda: (rod(0.022, 0.80, (0, 0.46, 0), "M_Hellholz", "y", 8, 0), ball(0.085, (0, 0.02, 0), "M_Hellholz", 0.7, 10)))
    t("Karotte", lambda: (lathe([(0, 0), (0.030, 0.06), (0.048, 0.20), (0.03, 0.225), (0, 0.23)], (0, 0, 0), "M_Glut", 9), busch(0, 0.21, 0, 0.05)))
    t("Kartoffel", lambda: ball(0.085, (0, 0.07, 0), "M_Heu", 0.8, 10))
    t("Pilz", lambda: (lathe([(0.032, 0), (0.026, 0.10)], (0, 0, 0), "M_Creme", 9), lathe([(0.09, 0.08), (0.085, 0.13), (0.04, 0.175), (0, 0.18)], (0, 0, 0), "M_Rot", 12)))
    t("Zwiebel", lambda: lathe([(0, 0), (0.07, 0.03), (0.085, 0.08), (0.05, 0.13), (0.014, 0.16), (0.02, 0.20), (0, 0.20)], (0, 0, 0), "M_DachLager", 11))
    t("Kraut", lambda: busch(0, 0, 0, 0.12, "M_Busch"))
    t("Teig", lambda: lathe([(0, 0), (0.17, 0.01), (0.215, 0.07), (0.18, 0.15), (0.09, 0.19), (0, 0.20)], (0, 0, 0), "M_Creme", 18, wobble=0.02))
    t("Laib", lambda: (lathe([(0, 0), (0.12, 0.01), (0.15, 0.06), (0.12, 0.12), (0.05, 0.15), (0, 0.155)], (0, 0, 0), "M_Hellholz", 16),
                       [box((0.13, 0.012, 0.02), (0, 0.148 - 0.012 * abs(i), i * 0.055), "M_Creme", 0.004, 1, rot=(i * 14, 20, 0)) for i in (-1, 0, 1)]))
    t("Schale", lambda: lathe([(0.07, 0), (0.09, 0.02), (0.17, 0.10), (0.18, 0.12), (0.155, 0.12), (0.10, 0.05), (0, 0.045)], (0, 0, 0), "M_DachWerk", 18, 0.008))
    t("Schneidbrett", lambda: (box((0.50, 0.03, 0.30), (0, 0.015, 0), "M_Diele", 0.02, 1), rod(0.03, 0.10, (0.29, 0.015, 0), "M_Diele", "x", 8, 0)))
    t("Messer", lambda: (box((0.24, 0.075, 0.010), (0.12, 0.04, 0), "M_Metall", 0.004, 1), rod(0.02, 0.14, (-0.07, 0.055, 0), "M_Balken", "x", 7, 0.004)))
    t("Apfel", lambda: (lathe([(0, 0.01), (0.05, 0), (0.085, 0.06), (0.07, 0.125), (0.02, 0.13), (0, 0.115)], (0, 0, 0), "M_Rot", 12), rod(0.008, 0.05, (0, 0.145, 0), "M_Balken", "y", 5, 0)))
    t("Birne", lambda: (lathe([(0, 0), (0.06, 0.01), (0.078, 0.06), (0.045, 0.13), (0.03, 0.165), (0, 0.175)], (0, 0, 0), "M_Gelb", 12), rod(0.008, 0.05, (0, 0.19, 0), "M_Balken", "y", 5, 0)))
    t("Blaubeere", lambda: [ball(0.045, (0.045 * math.cos(i * 2.1), 0.04 + 0.055 * (i == 3), 0.045 * math.sin(i * 2.1) * (i < 3)), "M_Blau", n=9) for i in range(4)])
    t("Salat", lambda: lathe([(0, 0), (0.07, 0.01), (0.10, 0.06), (0.075, 0.12), (0, 0.14)], (0, 0, 0), "M_Busch", 9, wobble=0.10))
    for i in range(3):
        t("Fels_%d" % (i + 1), lambda: fels(0, -0.10, 0, 0.24, "M_Fels", 0.9, 13))
    t("Erz", lambda: [fels(a, y, z, r, "M_Erz", n=10) for a, y, z, r in ((0, -0.05, 0, 0.13), (0.10, 0.0, 0.04, 0.08), (-0.08, 0.05, 0.03, 0.07))])
    # Siedlerzeit (Holz, Stein, Beeren, Wasser, Werkzeuge, Wissen, Bauen)
    t("Hackklotz", lambda: hackklotz(0, -0.28, 0))
    def scheibe(m, kern):                                               # Schnittflaeche mit Jahresringen
        for r, q, c in ((0.185, 0.34, m), (0.150, 0.3415, kern), (0.115, 0.343, m), (0.080, 0.3445, kern), (0.045, 0.346, m)):
            lathe([(r, q - 0.01), (r, q), (0, q)], (0, 0, 0), c, 20)
    t("Klotz", lambda: (lathe([(0.205, 0), (0.20, 0.17), (0.205, 0.33)], (0, 0, 0), "M_Balken", 18, 0.01, wobble=0.012), scheibe("M_Hellholz", "M_Diele")))
    def scheit():
        p = [(0.20 * math.cos(math.pi * i / 8 - math.pi / 2), 0.20 * math.sin(math.pi * i / 8 - math.pi / 2)) for i in range(9)]
        n = len(p)
        vs = [(x, y, z) for y in (0, 0.34) for x, z in p]
        finish(mesh("Rinde", vs, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)]), 0, 1, "M_Balken")
        finish(mesh("Kern", [(x * 0.99, y, z * 0.99) for x, y, z in vs], [tuple(range(n)), tuple(range(n, 2 * n)), (0, n - 1, 2 * n - 1, n)]), 0, 1, "M_Hellholz")
    t("Scheit", scheit)
    t("Axt", lambda: (stange(0.020, 0.62, (0, 0.10, 0.27), "M_Hellholz", "y", 8, 0, rot=(68, 0, 0)), box((0.045, 0.10, 0.20), (0, 0.0, 0.0), "M_Metall", 0.012, 1, top=0.6),
                      box((0.012, 0.035, 0.22), (0, -0.06, 0.0), "M_Creme", 0.004, 1)))
    t("Faeustel", lambda: (rod(0.020, 0.36, (0, -0.02, 0.19), "M_Hellholz", "z", 8, 0), box((0.10, 0.16, 0.10), (0, 0, 0), "M_Metall", 0.018, 1), box((0.112, 0.03, 0.112), (0, -0.075, 0), "M_Dunkel", 0.008, 1)))
    t("Schaufel", lambda: (rod(0.018, 0.40, (0, 0.10, 0), "M_Hellholz", "y", 8, 0), box((0.15, 0.20, 0.02), (0, -0.18, 0), "M_Metall", 0.02, 1, top=1.25), rod(0.016, 0.12, (0, 0.31, 0), "M_Balken", "x", 7, 0)))
    t("Blockhaelfte", lambda: (box((1.02, 0.42, 0.26), (0, 0.21, 0.133), "M_Stein", 0.045, 2, teilen=2), fels(0.40, -0.08, 0.27, 0.13, "M_Stein", n=10), fels(-0.44, -0.08, 0.25, 0.11, "M_Stein", n=10)))
    t("Keil", lambda: (box((0.075, 0.13, 0.045), (0, 0.045, 0), "M_Metall", 0.006, 1, top=1.5), box((0.125, 0.02, 0.08), (0, 0.115, 0), "M_Dunkel", 0.006, 1)))
    def zweig():
        stange(0.026, 1.66, (0, 0.05, 0), "M_Balken", "y", 8, 0.006, rot=(0, 0, 88))
        for i in range(9):
            x = -0.72 + 0.18 * i
            stange(0.012, 0.20, (x, 0.11 - 0.12 * (i % 2), 0.02), "M_Balken", "y", 6, 0, rot=(12, 0, 25 * (-1) ** i))
            busch(x, 0.10 + 0.05 * (i % 2), -0.02, 0.125 + 0.02 * (i % 3), "M_Busch")
    t("Zweig", zweig)
    t("Korb", lambda: (lathe([(0.115, 0), (0.15, 0.16), (0.165, 0.165), (0.165, 0.195), (0.135, 0.195), (0.11, 0.05), (0, 0.05)], (0, 0, 0), "M_Hellholz", 16, 0.006),
                       [lathe([(r, y), (r + 0.006, y + 0.015), (r, y + 0.03)], (0, 0, 0), "M_Holz", 16) for r, y in ((0.128, 0.035), (0.140, 0.095))]))
    t("Brunnenring", lambda: brunnenring(0, 0, 0, 0.42))
    t("Gestell", lambda: ([box((0.10, 1.32, 0.11), (s * 0.50, 0.66, 0), "M_Balken", 0.03) for s in (-1, 1)],
                          [box((0.08, 0.34, 0.08), (s * 0.50, 0.17, q * 0.13), "M_Holz", 0.02, 1, rot=(-q * 24, 0, 0)) for s in (-1, 1) for q in (-1, 1)]))
    t("Trommel", lambda: (rod(0.030, 1.18, (0, 0, 0), "M_Dunkel", "x", 9, 0), rod(0.075, 0.44, (0, 0, 0), "M_Holz", "x", 14, 0.012),
                          [rod(0.095, 0.035, (s * 0.22, 0, 0), "M_Balken", "x", 14, 0.008) for s in (-1, 1)], rod(0.081, 0.13, (0, 0, 0), "M_Sack", "x", 14, 0.01),
                          box((0.035, 0.27, 0.045), (0.60, 0.115, 0), "M_Balken", 0.01, 1), rod(0.024, 0.16, (0.68, 0.23, 0), "M_Hellholz", "x", 8, 0)))
    t("Eimer", lambda: (lathe([(0.088, -0.21), (0.118, 0.0), (0.105, 0.0), (0.082, -0.19), (0, -0.19)], (0, 0, 0), "M_Holz", 14, 0.004),
                        [lathe([(r, y), (r + 0.007, y + 0.012), (r, y + 0.025)], (0, 0, 0), "M_Metall", 14) for r, y in ((0.093, -0.18), (0.113, -0.055))],
                        [stange(0.007, 0.17, (s * 0.055, 0.065, 0), "M_Dunkel", "y", 5, 0, rot=(0, 0, s * 42)) for s in (-1, 1)]))
    t("Kesselchen", lambda: (lathe([(0, 0.05), (0.12, 0.06), (0.19, 0.13), (0.20, 0.20), (0.175, 0.235), (0.20, 0.25), (0.20, 0.265), (0.165, 0.265), (0.16, 0.20), (0, 0.20)], (0, 0, 0), "M_Dunkel", 20, 0.006),
                             [rod(0.016, 0.10, (0.12 * math.cos(a), 0.04, 0.12 * math.sin(a)), "M_Dunkel", "y", 6, 0) for a in (0.5, 2.6, 4.7)]))
    t("Kolben", lambda: (lathe([(0.03, 0), (0.088, 0.025), (0.100, 0.075), (0.075, 0.13), (0.032, 0.165), (0.030, 0.235), (0.040, 0.245)], (0, 0, 0), "M_Glas", 16),
                         lathe([(0.026, 0.225), (0.032, 0.275), (0, 0.28)], (0, 0, 0), "M_Diele", 10)))
    def zeichen(i):
        rod(0.040, 0.010, (0, 0, 0), "M_Creme", "z", 14, 0)
        z = 0.007
        if i == 0:                                                      # Flamme, Sonne, Blatt, Tropfen
            lathe([(0, -0.026), (0.018, -0.012), (0.010, 0.012), (0, 0.030)], (0, 0, z), "M_Rot", 7)
        elif i == 1:
            [box((0.010, 0.056, 0.006), (0, 0, z), "M_Glut", 0, 1, rot=(0, 0, a)) for a in (0, 45, 90, 135)]
        elif i == 2:
            [box((0.026, 0.026, 0.006), (s * 0.012, 0.004 * s, z), "M_Busch", 0.004, 1, rot=(0, 0, 45)) for s in (-1, 1)]
        else:
            lathe([(0, -0.024), (0.018, -0.012), (0.008, 0.010), (0, 0.028)], (0, 0, z), "M_Blau", 9)
    for i in range(4):
        t("Zeichen_%d" % i, lambda: zeichen(i))
    t("Balken", lambda: box((0.46, 0.105, 0.11), (0, 0, 0), "M_Hellholz", 0.014, 1, teilen=1))
    t("Haken", lambda: (box((0.10, 0.05, 0.05), (0, 0.03, 0), "M_Dunkel", 0.01, 1), [box((0.020, 0.10, 0.13), (s * 0.13, -0.05, 0), "M_Dunkel", 0.006, 1) for s in (-1, 1)], box((0.30, 0.022, 0.05), (0, 0.0, 0), "M_Dunkel", 0.006, 1)))
    t("Rahmen", lambda: ([box((0.12, 1.02, 0.16), (s * 0.79, 0.51, 0), "M_Balken", 0.03) for s in (-1, 1)], box((1.86, 0.05, 0.30), (0, -0.02, 0), "M_Stein", 0.015, 1),
                         [box((0.09, 0.75, 0.08), (s * 0.92, 0.33, 0), "M_Holz", 0.02, 1, rot=(0, 0, s * 18)) for s in (-1, 1)]))
    t("Hacke", lambda: (stange(0.022, 0.62, (0, -0.28, 0), "M_Hellholz", "y", 8, 0), box((0.44, 0.06, 0.06), (0, 0.04, 0), "M_Metall", 0.02, 1, rot=(0, 0, 0)), box((0.09, 0.10, 0.09), (0, 0.03, 0), "M_Dunkel", 0.015, 1)))


# ── Schreiben ───────────────────────────────────────────────────────────────

RAEUME = ["sawmill", "cookhouse", "iron_mine"]
KLEIN = ("eingang", "blatt", "treppe", "requisiten")


def schreiben(name, weite):
    klein.unsichtbares_weg(huelle=name not in KLEIN)
    ecken_schatten(0.60, weite, 26, 0.02)
    join_static()
    dreiecke = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            dreiecke += len(o.data.loop_triangles)
    write("innen/" + name, bool(bpy.data.actions), "NLA_TRACKS")
    pfad = os.path.join(gb.sys.modules["gen_modelle"].ASSETS, "innen", name + ".glb")
    klein.verdichten(pfad)
    print("[M] innen/%s: dreiecke=%d anker=%d kB=%d" % (name, dreiecke, sum(o.type == "EMPTY" for o in bpy.data.objects), os.path.getsize(pfad) // 1024))


def bauen(namen, herkunft):
    global _kol
    os.makedirs(os.path.join(gb.sys.modules["gen_modelle"].ASSETS, "innen"), exist_ok=True)
    for name in namen:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
        bpy.context.scene.render.fps = 24
        random.seed(name)
        _kol = 0
        for m in (herkunft, *(vars(q) for n, q in sys.modules.items() if n == "gen_innen_dorf")):
            m.get("_stempel", {}).clear()                               # Kopiervorlagen gelten nur fuer einen Raum
        gb.AN = name.upper()
        herkunft[name]()
        schreiben(name, 0.35 if name in KLEIN else 1.1)


if __name__ == "__main__":
    bauen((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or list(KLEIN) + RAEUME, globals())
