# Baut alle uebrigen Gebaeude, Deko, Buesche und Felsen im Stil von gen_modelle.py (v16.25).
#   blender --background --python tools/gen_gebaeude.py -- [name ...]      ohne Namen: alle
# 1 Einheit = 1 Meter im Spiel, eine Kachel ist 2 x 2. x = rechts, y = oben, z = vorne. Schreibt nach FK_3D/assets/.
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_modelle import (ball, box, clip, export, finish, g, gable, huelle, koerper_abstand, lathe, mesh, pivot, rod, roof)  # noqa: E402

W, R, K, L, V, B = "M_DachWohnen", "M_DachRoh", "M_DachEssen", "M_DachLager", "M_DachReise", "M_DachWerk"
AN = ""                                                                # Kennung des Gebaeudes, z. B. "WELL"


# ── Bewegung ────────────────────────────────────────────────────────────────

def dreh(name, pos, teile, achse, keys):
    """keys = [(Bild, Grad)]"""
    f = {"x": lambda a: (a, 0, 0), "y": lambda a: (0, 0, a), "z": lambda a: (0, -a, 0)}[achse]
    clip(pivot("PIV_%s_%s" % (AN, name), pos, teile), AN + "_Work", "rotation_euler", [(b, f(math.radians(w))) for b, w in keys])


def runde(name, pos, teile, achse, bilder=96, sinn=1):
    dreh(name, pos, teile, achse, [(bilder * i / 8, sinn * 45 * i) for i in range(9)])


def schwing(name, pos, teile, achse, grad, bilder=96, mitte=0):
    dreh(name, pos, teile, achse, [(bilder * i / 12, mitte + grad * math.sin(2 * math.pi * i / 12)) for i in range(13)])


def puls(name, pos, teile, a, bilder=48):
    clip(pivot("PIV_%s_%s" % (AN, name), pos, teile), AN + "_Work", "scale",
         [(bilder * i / 8, (1 - a * s * 0.4, 1 - a * s * 0.4, 1 + a * s)) for i in range(9) for s in (math.sin(2 * math.pi * i / 8),)])


def schieb(name, pos, teile, keys):
    clip(pivot("PIV_%s_%s" % (AN, name), pos, teile), AN + "_Work", "location",
         [(b, g([p + q for p, q in zip(pos, d)])) for b, d in keys])


# ── Bausteine ───────────────────────────────────────────────────────────────

def mit(pos, grad, f, s=1.0):
    """Fuehrt f aus und setzt alles, was dabei entsteht, gedreht (um y) an eine andere Stelle."""
    vor = set(bpy.data.objects)
    f()
    bpy.context.view_layer.update()
    m = Matrix.Translation(g(pos)) @ Matrix.Rotation(math.radians(grad), 4, "Z") @ Matrix.Scale(s, 4)
    neu = [o for o in bpy.data.objects if o not in vor and o.parent is None]
    for o in neu:
        o.matrix_world = m @ o.matrix_world
    return neu


def bogen(x, y0, z, r, h, dicke, material):
    """Scheibe mit rundem Bogen oben (Tuer, Tor, Maul); h = Hoehe bis zum Bogenansatz."""
    pts = [(r, 0)] + [(r * math.cos(math.pi * i / 8), h + r * math.sin(math.pi * i / 8)) for i in range(9)] + [(-r, 0)]
    n = len(pts)
    vs = [(x + a, y0 + b, z + s * dicke / 2) for s in (-1, 1) for a, b in pts]
    fs = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return finish(mesh("Bogen", vs, fs), 0.022, 2, material, 50.0)


def tuer(x, y0, z, r=0.20, h=0.38, m="M_Tuer"):
    bogen(x, y0, z, r + 0.07, h + 0.02, 0.10, "M_Balken")
    bogen(x, y0, z + 0.04, r, h, 0.10, m)
    ball(0.032, (x + r * 0.55, y0 + h * 0.9, z + 0.10), "M_Gelb", n=8)


def tor(x, y0, z, b, h, m="M_Holz"):
    """Zweifluegeliges Tor mit Kreuzbrettern."""
    box((b + 0.16, h + 0.10, 0.08), (x, y0 + h / 2 + 0.04, z), "M_Balken", 0.03)
    for s in (-1, 1):
        c = x + s * b / 4
        box((b / 2 - 0.02, h, 0.08), (c, y0 + h / 2, z + 0.035), m, 0.025)
        w = math.degrees(math.atan2(h - 0.14, b / 2 - 0.10))
        box((math.hypot(h - 0.14, b / 2 - 0.10), 0.07, 0.04), (c, y0 + h / 2, z + 0.085), "M_Balken", 0.015, 1, rot=(0, 0, -s * w))
        for y in (0.07, h - 0.07):
            box((b / 2 - 0.05, 0.07, 0.04), (c, y0 + y, z + 0.08), "M_Balken", 0.015, 1)


def fenster(x, y, z, laden=None, kasten=False, s=1.0):
    box((0.32 * s, 0.38 * s, 0.08), (x, y, z), "M_Hellholz", 0.03)
    box((0.23 * s, 0.29 * s, 0.08), (x, y, z + 0.02), "M_Fenster", 0.025, 1)
    box((0.035, 0.29 * s, 0.03), (x, y, z + 0.065), "M_Hellholz", 0.01, 1)
    box((0.23 * s, 0.035, 0.03), (x, y, z + 0.065), "M_Hellholz", 0.01, 1)
    if laden:
        for q in (-1, 1):
            box((0.12 * s, 0.36 * s, 0.045), (x + q * 0.225 * s, y, z + 0.03), laden, 0.02)
    if kasten:
        box((0.36, 0.11, 0.13), (x, y - 0.25 * s, z + 0.075), "M_Holz", 0.03)
        for i, m in enumerate(("M_Bluete", "M_Blatt", "M_Bluete")):
            ball(0.055, (x + (i - 1) * 0.105, y - 0.25 * s + 0.085, z + 0.085), m, n=8)


def seite(f, s=1):
    """Baut f an der rechten (s = 1) oder linken Seite statt vorn."""
    mit((0, 0, 0), 90 * s, f)


def sockel(b=1.76, t=1.52, h=0.24, m="M_Stein"):
    box((b, h, t), (0, h / 2, 0), m, 0.08, 3)


def haus(b, t, h, dach, first, y0=0.22, m="M_Wand", rows=4, spalten=7, ueber=0.42, eck="M_Balken"):
    """Haus mit Satteldach, First entlang x. h = Wandhoehe, first = Firsthoehe ueber dem Boden."""
    oben = y0 + h
    box((b, h, t), (0, y0 + h / 2, 0), m, 0.08, 2, teilen=2)
    gable(b - 0.02, t + 0.05, oben - 0.06, first - 0.15, 0, m)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.14, h + 0.02, 0.14), (sx * b / 2, y0 + h / 2, sz * t / 2), eck, 0.045)
    for sz in (-1, 1):
        box((b + 0.10, 0.12, 0.11), (0, oben - 0.03, sz * (t / 2 + 0.03)), eck, 0.04)
    roof(dach, b + ueber, t / 2 + 0.28, oben - 0.12, first, rows, spalten=spalten)


def unterstand(b, t, h, dach, first, y0=0.20, rueck="M_Holz", rows=3, spalten=6, m="M_Balken"):
    """Offenes Dach auf vier Pfosten, hinten halbhohe Bretterwand."""
    oben = y0 + h
    for sx in (-1, 1):
        for sz in (-1, 1):
            rod(0.070, h, (sx * b / 2, y0 + h / 2, sz * t / 2), m, "y", 8)
        gable(0.09, t, oben + 0.02, first - 0.10, sx * b / 2, "M_Holz")
    for sz in (-1, 1):
        rod(0.055, b + 0.20, (0, oben, sz * t / 2), m, "x", 8)
    if rueck:
        box((b, h * 0.62, 0.09), (0, y0 + h * 0.31, -t / 2), rueck, 0.035)
    roof(dach, b + 0.38, t / 2 + 0.26, oben, first, rows, spalten=spalten)


def kegeldach(x, y, z, r, h, material, n=10, lagen=3, knauf="M_Gelb"):
    for i in range(lagen):
        q, p = i / lagen, (i + 1) / lagen
        r0, r1, y0, y1 = r * (1 - q), r * (1 - p), y + h * q, y + h * p
        lathe([(0, y0 + 0.02), (r0 * 0.97, y0 - 0.05), (r0 + 0.04, y0 - 0.03), (r0 + 0.035, y0 + 0.04), (max(r1, 0.03), y1 + 0.03), (0, y1 + 0.03)],
              (x, 0, z), material, n, wobble=0.012)
    if knauf:
        ball(0.055, (x, y + h + 0.06, z), knauf, n=8)


def zeltdach(b, t, y, h, material, x=0, z=0, lagen=3):
    """Pyramidendach ueber einem Rechteck."""
    neu = mit((0, 0, 0), 0, lambda: [lathe([(0, y + h * i / lagen + 0.02), ((1 - i / lagen) + 0.03, y + h * i / lagen - 0.05), ((1 - i / lagen) + 0.03, y + h * i / lagen + 0.04),
                                           (max(1 - (i + 1) / lagen, 0.03), y + h * (i + 1) / lagen + 0.03), (0, y + h * (i + 1) / lagen + 0.03)],
                                          (0, 0, 0), material, 4, 0.02, 1, rot=(0, 45, 0)) for i in range(lagen)])
    for o in neu:
        o.matrix_world = Matrix.Translation(g((x, 0, z))) @ Matrix.Diagonal((b / math.sqrt(2), t / math.sqrt(2), 1, 1)) @ o.matrix_world


def fels(x, y, z, r, material="M_Fels", sq=0.8, n=13):
    """Kantiger Brocken mit weichen Kanten."""
    bm = bmesh.new()
    for i in range(n):                                                  # gleichmaessig verteilt, leicht gestoert
        c = 1 - 2 * (i + 0.5) / n
        a = i * 2.399963 + random.uniform(-0.35, 0.35)
        q, k = math.sqrt(1 - c * c), r * random.uniform(0.88, 1.12)
        bm.verts.new((k * q * math.cos(a), k * q * math.sin(a), max(-0.55 * r, k * c * sq)))
    e = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[v for v in e["geom_interior"] if isinstance(v, bmesh.types.BMVert)], context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(14), verts=bm.verts, edges=bm.edges)
    me = bpy.data.meshes.new("Fels")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("Fels", me)
    bpy.context.collection.objects.link(ob)
    ob.location = g((x, y + 0.5 * r * sq, z))
    bpy.context.view_layer.update()
    return finish(ob, r * 0.11, 2, material, 20.0, ton=random.uniform(0.86, 1.0))


def busch(x, y, z, r, material="M_Busch", punkte=None):
    teile = []
    for i in range(4):
        a = 1.57 * i + random.uniform(-0.3, 0.3)
        q = r * random.uniform(0.52, 0.64)
        teile.append(lathe([(0, -q), (q * 0.75, -q * 0.7), (q, 0), (q * 0.72, q * 0.65), (0, q * 0.92)],
                           (x + r * 0.45 * math.cos(a), y + q * 0.75, z + r * 0.45 * math.sin(a)), material, 8, wobble=0.06))
    q = r * 0.72
    teile.append(lathe([(0, -q), (q * 0.8, -q * 0.6), (q, 0), (q * 0.72, q * 0.62), (0, q * 0.9)], (x, y + r * 0.78, z), material, 9, wobble=0.06))
    if punkte:                                                          # von aussen auf den Busch gesetzt, damit nichts schwebt
        bpy.context.view_layer.update()
        vs, fs = [], []
        for o in teile:
            n = len(vs)
            vs += [o.matrix_world @ v.co for v in o.data.vertices]
            fs += [tuple(n + i for i in p.vertices) for p in o.data.polygons]
        baum, m = BVHTree.FromPolygons(vs, fs), g((x, y + r * 0.55, z))
        for i in range(12):
            a, h = i * 2.4, -0.15 + 0.095 * i
            d = g((math.cos(a) * math.sqrt(1 - h * h), h, math.sin(a) * math.sqrt(1 - h * h)))
            q = baum.ray_cast(m + d * 3 * r, -d)[0]
            if q:
                teile.append(ball(r * 0.12, (q.x, q.z, -q.y), punkte, n=7))
    return teile


def tanne(x, y, z, s):
    rod(0.05 * s, 0.25 * s, (x, y + 0.12 * s, z), "Trunk4", n=6)
    return [lathe([(0, a + 0.04), (r * 0.85, a), (r, a + 0.05), (r * 0.5, a + h * 0.6), (0, a + h)], (x, y, z), m, 8, wobble=0.05)
            for a, r, h, m in ((0.18 * s, 0.26 * s, 0.42 * s, "Leaves03"), (0.42 * s, 0.19 * s, 0.42 * s, "Leaves04"))]


def fass(x, y, z, r=0.14, h=0.34, m="M_Holz", oben=None):
    t = [lathe([(r * 0.84, 0), (r, h * 0.3), (r, h * 0.7), (r * 0.84, h)], (x, y, z), m, 10, 0.012)]
    t += [lathe([(r * k, a), (r * k, a + 0.035)], (x, y, z), "M_Dunkel", 10) for k, a in ((1.0, h * 0.18), (1.0, h * 0.74))]
    if oben:
        t.append(lathe([(0, h), (r * 0.72, h), (r * 0.66, h + 0.02), (0, h + 0.025)], (x, y, z), oben, 10))
    return t


def kiste(x, y, z, s=0.28, grad=0, m="M_Hellholz"):
    return mit((x, y, z), grad, lambda: [box((s, s * 0.9, s), (0, s * 0.45, 0), m, 0.02, 1)] +
               [box((s + 0.03, 0.05, s + 0.03), (0, a, 0), "M_Holz", 0.012, 1) for a in (0.03, s * 0.87)] +
               [box((0.05, s * 0.8, s + 0.03), (q * s * 0.44, s * 0.45, 0), "M_Holz", 0.012, 1) for q in (-1, 1)])


def korb(x, y, z, r, material, n=5):
    """Offene Kiste voller runder Dinge (Beeren, Obst, Kohlkoepfe, Erz)."""
    t = [lathe([(r * 0.8, 0), (r, r * 1.0), (r * 1.08, r * 1.0), (r * 1.08, r * 1.12), (r * 0.9, r * 1.12), (0, r * 0.9)], (x, y, z), "M_Hellholz", 10)]
    for i in range(n):
        a = 2 * math.pi * i / n
        t.append(ball(r * 0.36, (x + r * 0.52 * math.cos(a), y + r * 1.12, z + r * 0.52 * math.sin(a)), material, n=8))
    return t + [ball(r * 0.38, (x, y + r * 1.32, z), material, n=8)]


def sack(x, y, z, s=0.16):
    lathe([(0, 0), (s * 0.95, 0.01), (s * 1.05, s * 0.6), (s * 0.75, s * 1.4), (s * 0.28, s * 1.75), (s * 0.42, s * 2.0), (0, s * 1.95)], (x, y, z), "M_Sack", 9, wobble=0.05)


def stamm(x, y, z, l, r=0.10, achse="x"):
    d = {"x": (1, 0, 0), "z": (0, 0, 1), "y": (0, 1, 0)}[achse]
    return [rod(r, l, (x, y, z), "M_Balken", achse, 9), rod(r * 0.8, l + 0.016 * sum(d), (x, y, z), "M_Hellholz", achse, 9, 0.008)]


def feuer(x, y, z, s=1.0, steine=True, name="Flamme"):
    if steine:
        for i in range(7):
            a = 2 * math.pi * i / 7
            fels(x + 0.21 * s * math.cos(a), y, z + 0.21 * s * math.sin(a), 0.075 * s, n=9)
    for a in (20, 80, 140):
        mit((x, y + 0.06 * s, z), a, lambda: stamm(0, 0, 0, 0.32 * s, 0.035 * s))
    f = [lathe([(0, 0), (0.11 * s, 0.05 * s), (0.10 * s, 0.14 * s), (0.04 * s, 0.30 * s), (0, 0.42 * s)], (x, y + 0.05 * s, z), "M_Glut", 7, wobble=0.12),
         lathe([(0, 0), (0.06 * s, 0.05 * s), (0.05 * s, 0.13 * s), (0, 0.27 * s)], (x + 0.05 * s, y + 0.07 * s, z + 0.08 * s), "M_Fenster", 6)]
    puls(name, (x, y + 0.05 * s, z), f, 0.18)


def laterne(x, y, z, h=0.0, s=1.0):
    """Laternenkopf an der Stelle (x, y, z); h > 0 setzt einen Pfosten darunter."""
    if h:
        rod(0.045, h, (x, y - h / 2, z), "M_Balken", "y", 8)
    return [lathe([(0.07 * s, 0), (0.09 * s, 0.02 * s), (0.09 * s, 0.05 * s)], (x, y, z), "M_Dunkel", 8),
            lathe([(0.065 * s, 0.05 * s), (0.085 * s, 0.11 * s), (0.065 * s, 0.19 * s)], (x, y, z), "M_Fenster", 8),
            lathe([(0.12 * s, 0.18 * s), (0.11 * s, 0.21 * s), (0.03 * s, 0.29 * s), (0, 0.30 * s)], (x, y, z), "M_Dunkel", 8)]


def fahne(x, y, z, h, material="M_Rot", s=1.0, name="Fahne"):
    rod(0.028, h, (x, y + h / 2, z), "M_Balken", "y", 7)
    ball(0.045, (x, y + h + 0.02, z), "M_Gelb", n=8)
    vs = [(x + 0.02 + a * s, y + h - 0.05 - b * s - 0.03 * math.sin(a * 14) * s, z + d) for d in (-0.012, 0.012)
          for a, b in ((0, 0), (0.17, 0.01), (0.34, 0.0), (0.27, 0.12), (0.34, 0.24), (0.17, 0.25), (0, 0.24))]
    f = finish(mesh("Tuch", vs, [tuple(range(7)), tuple(range(7, 14))] + [(i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i) for i in range(7)]), 0, 1, material)
    schwing(name, (x, y + h - 0.15, z), [f], "y", 16)


def zahnrad(x, y, z, r, achse="z", m="M_Metall", zaehne=9, dicke=0.07):
    t = [rod(r * 0.82, dicke, (x, y, z), m, achse, 14, 0.01), rod(r * 0.28, dicke + 0.05, (x, y, z), "M_Dunkel", achse, 9, 0.01)]
    for i in range(zaehne):
        a = 2 * math.pi * i / zaehne
        c, s = r * 0.86 * math.cos(a), r * 0.86 * math.sin(a)
        if achse == "z":
            t.append(box((r * 0.30, r * 0.26, dicke), (x + c, y + s, z), m, 0.012, 1, rot=(0, 0, math.degrees(a))))
        else:
            t.append(box((dicke, r * 0.26, r * 0.30), (x, y + s, z + c), m, 0.012, 1, rot=(-math.degrees(a), 0, 0)))
    return t


def schlot(x, z, y0, y1, b=0.26, m="M_Stein"):
    box((b, y1 - y0, b), (x, (y0 + y1) / 2, z), m, 0.05, 2, top=0.9)
    box((b * 1.32, 0.10, b * 1.32), (x, y1, z), m, 0.04)


def schild(x, y, z, zeichen, name="Schild"):
    """Haengeschild an einem Arm nach vorn; zeichen baut das Bild an der Stelle (x, y, z)."""
    box((0.05, 0.05, 0.34), (x, y + 0.24, z - 0.10), "M_Balken", 0.015, 1)
    t = [box((0.34, 0.30, 0.045), (x, y, z), "M_Hellholz", 0.04), box((0.02, 0.12, 0.02), (x - 0.10, y + 0.19, z), "M_Dunkel", 0, 1),
         box((0.02, 0.12, 0.02), (x + 0.10, y + 0.19, z), "M_Dunkel", 0, 1)] + zeichen(x, y, z + 0.035)
    schwing(name, (x, y + 0.24, z), t, "x", 7)


def leiter(x, z, y0, y1, grad=0):
    def f():
        for s in (-1, 1):
            rod(0.024, y1 - y0, (s * 0.10, (y0 + y1) / 2, 0), "M_Hellholz", "y", 6, 0)
        for i in range(int((y1 - y0) / 0.17)):
            rod(0.018, 0.20, (0, y0 + 0.10 + i * 0.17, 0), "M_Hellholz", "x", 6, 0)
    mit((x, 0, z), grad, f)


def zaun(x0, x1, z, y=0.0, h=0.30):
    n = max(2, round((x1 - x0) / 0.20))
    for i in range(n + 1):
        box((0.075, h + random.uniform(-0.02, 0.03), 0.05), (x0 + (x1 - x0) * i / n, y + h / 2, z), "M_Hellholz", 0.02, 1)
    for a in (0.35, 0.75):
        box((x1 - x0, 0.05, 0.03), ((x0 + x1) / 2, y + h * a, z - 0.03), "M_Holz", 0.012, 1)


def bretter(x, y, z, n=3, l=0.52, grad=0):
    for i in range(n):
        box((l, 0.055, 0.24), (x, y + 0.028 + i * 0.06, z), "M_Hellholz", 0.018, 1, rot=(0, grad + (-4, 5, -2, 3)[i % 4], 0))


def kran(x, z, y0, h, arm, last, name="Kran", grad=25):
    """Holzkran mit Ausleger und schwenkender Last; last(x, y, z) baut das Gewicht."""
    box((0.34, 0.10, 0.34), (x, y0 + 0.05, z), "M_Balken", 0.03)
    t = [box((0.13, h, 0.13), (x, y0 + h / 2, z), "M_Balken", 0.035), box((arm + 0.30, 0.11, 0.11), (x + arm / 2 - 0.10, y0 + h, z), "M_Holz", 0.03)]
    t.append(box((0.52, 0.07, 0.07), (x + 0.20, y0 + h - 0.20, z), "M_Holz", 0.02, 1, rot=(0, 0, 45)))
    t += [box((0.20, 0.18, 0.18), (x - 0.20, y0 + h, z), "M_Fels", 0.05), rod(0.07, 0.07, (x + arm, y0 + h - 0.02, z), "M_Metall", "z", 9, 0.01)]
    t.append(rod(0.013, h * 0.42, (x + arm, y0 + h * 0.79, z), "M_Sack", "y", 5, 0))
    t += last(x + arm, y0 + h * 0.42, z)
    schwing(name, (x, y0, z), t, "y", grad, 144)


def lore(x, y, z, inhalt, name="Lore", weg=0.16):
    """Schienen nach vorn und ein Wagen, der darauf hin und her rollt."""
    for i in range(4):
        box((0.46, 0.045, 0.08), (x, y + 0.02, z - 0.27 + i * 0.18), "M_Balken", 0.015, 1)
    for s in (-1, 1):
        box((0.035, 0.045, 0.74), (x + s * 0.15, y + 0.06, z), "M_Metall", 0.01, 1)
    t = [lathe([(0.17, 0.0), (0.25, 0.22), (0.27, 0.22), (0.27, 0.26), (0.21, 0.26), (0, 0.18)], (x, y + 0.13, z), "M_Holz", 4, 0.015, 1, rot=(0, 45, 0))]
    t += [rod(0.055, 0.04, (x + a * 0.15, y + 0.12, z + b * 0.10), "M_Dunkel", "x", 9, 0.008) for a in (-1, 1) for b in (-1, 1)]
    t += [fels(x + a, y + 0.32, z + b, r, inhalt, n=9) for a, b, r in ((-0.06, -0.05, 0.095), (0.07, -0.02, 0.085), (0.0, 0.07, 0.09))]
    schieb(name, (x, y, z), t, [(0, (0, 0, -weg)), (60, (0, 0, weg)), (84, (0, 0, weg)), (144, (0, 0, -weg))])


def wasserflaeche(b, t, x, y, z, name="Wasser"):
    schieb(name, (x, y, z), [box((b, 0.05, t), (x, y, z), "M_Wasser", 0.012, 1)], [(0, (0, 0, 0)), (36, (0, 0.018, 0)), (72, (0, 0, 0))])


def becken(b, t, h, y0=0.0, x=0, z=0, m="M_Stein", rand=0.14):
    """Rechteckiges Becken aus vier Mauern."""
    for s in (-1, 1):
        box((b, h, rand), (x, y0 + h / 2, z + s * (t - rand) / 2), m, 0.04)
        box((rand, h, t - 2 * rand + 0.04), (x + s * (b - rand) / 2, y0 + h / 2, z), m, 0.04)


# ── Wohnen und Freude ───────────────────────────────────────────────────────

def house_adv():
    sockel(1.80, 1.54, 0.26)
    haus(1.48, 1.20, 1.98, W, 3.12)
    box((1.62, 0.12, 1.34), (0, 1.24, 0), "M_Balken", 0.04)
    tuer(0, 0.26, 0.63)
    for x in (-0.49, 0.49):
        fenster(x, 0.88, 0.625, "M_Tuer", True)
        fenster(x, 1.72, 0.625, "M_Tuer")
    box((0.62, 0.07, 0.30), (0, 1.33, 0.76), "M_Holz", 0.025)
    for x in (-0.27, 0, 0.27):
        box((0.045, 0.24, 0.045), (x, 1.47, 0.88), "M_Hellholz", 0.012, 1)
    box((0.66, 0.05, 0.06), (0, 1.60, 0.88), "M_Balken", 0.015, 1)
    bogen(0, 1.36, 0.63, 0.15, 0.30, 0.08, "M_Tuer")
    for s in (-1, 1):
        seite(lambda: fenster(0, 0.88, 0.765), s)
        seite(lambda: fenster(0, 1.78, 0.765), s)
    schlot(0.46, -0.28, 2.3, 3.42, 0.27)
    box((0.60, 0.13, 0.28), (0, 0.10, 0.84), "M_Stein", 0.05)
    schwing("Laterne", (0.30, 1.10, 0.78), laterne(0.30, 0.84, 0.78, s=0.8), "z", 8)


def nursery():
    sockel(1.76, 1.40, 0.20)
    haus(1.30, 0.96, 1.02, W, 2.02, m="M_WandRosa", rows=3)
    tuer(-0.32, 0.20, 0.50, 0.17, 0.32, "M_Blau")
    fenster(0.30, 0.78, 0.50, "M_Blau", True)
    seite(lambda: fenster(0, 0.80, 0.67))
    # Wippe, Ball, Bauklotzturm
    box((0.12, 0.13, 0.12), (0.30, 0.26, 0.72), "M_Balken", 0.02, 1, top=0.5)
    w = [box((0.72, 0.045, 0.14), (0.30, 0.345, 0.72), "M_Gelb", 0.02, 1)] + [ball(0.055, (0.30 + s * 0.30, 0.40, 0.72), "M_Rot", n=8) for s in (-1, 1)]
    schwing("Wippe", (0.30, 0.335, 0.72), w, "z", 13, 72)
    t = [ball(0.10, (-0.68, 0.30, 0.60), "M_Rot", n=10), lathe([(0.102, -0.02), (0.102, 0.02)], (-0.68, 0.30, 0.60), "M_Creme", 10)]
    schieb("Ball", (-0.68, 0.30, 0.60), t, [(0, (0, 0, 0)), (12, (0, 0.20, 0)), (18, (0, 0.24, 0)), (24, (0, 0.20, 0)), (36, (0, 0, 0))])
    for i, m in enumerate(("M_Blau", "M_Gelb", "M_Rot")):
        box((0.13, 0.13, 0.13), (0.80 - 0.01 * i, 0.265 + 0.13 * i, 0.30), m, 0.02, 1, rot=(0, 20 * i, 0))
    busch(0.78, 0.10, -0.42, 0.20)


def tavern():
    sockel(1.80, 1.54, 0.24)
    haus(1.46, 1.14, 1.56, W, 2.78)
    for x in (-0.36, 0.36):                                             # Fachwerk
        box((0.10, 0.62, 0.06), (x, 1.42, 0.585), "M_Balken", 0.02, 1)
    box((1.50, 0.10, 0.08), (0, 1.12, 0.585), "M_Balken", 0.03)
    tuer(-0.28, 0.24, 0.60, 0.21, 0.36, "M_WandRot")
    fenster(0.36, 0.72, 0.595, None, True)
    fenster(0, 1.42, 0.595)
    seite(lambda: fenster(0, 0.85, 0.75, "M_WandRot"))
    schlot(-0.46, -0.26, 1.9, 3.05)
    schild(0.62, 1.32, 0.92, lambda x, y, z: [lathe([(0.075, -0.09), (0.075, 0.07)], (x - 0.02, y, z + 0.03), "M_Gelb", 9),
                                              ball(0.078, (x - 0.02, y + 0.08, z + 0.03), "M_Creme", 0.6, 9), box((0.05, 0.10, 0.03), (x + 0.075, y, z + 0.03), "M_Gelb", 0.012, 1)])
    fass(0.72, 0.20, 0.62, 0.15, 0.36)
    fass(-0.76, 0.20, 0.56, 0.14, 0.33)
    laterne(-0.68, 0.98, 0.72, s=0.8)


def bathhouse():
    sockel(1.80, 1.58, 0.22)
    unterstand(1.40, 1.14, 1.38, W, 2.52, 0.22, None, 4, 7, m="M_Stein")
    for sx in (-1, 1):
        for sz in (-1, 1):
            for y in (0.27, 1.52):
                box((0.24, 0.10, 0.24), (sx * 0.70, y, sz * 0.57), "M_Stein", 0.035)
    becken(1.10, 0.86, 0.34, 0.20)
    wasserflaeche(0.90, 0.66, 0, 0.46, 0, "Pool")
    for i, (x, z) in enumerate(((-0.24, 0.10), (0.22, -0.12), (0.10, 0.20))):   # Schaum
        for q in range(3):
            ball(0.055 - 0.01 * q, (x + 0.07 * q, 0.52, z + 0.03 * (q % 2)), "M_Creme", n=8)
    rod(0.022, 0.62, (-0.0, 1.30, 0.57), "M_Balken", "x", 6)
    t = [box((0.22, 0.42, 0.03), (-0.14, 1.09, 0.57), "M_Bluete", 0.012, 1), box((0.20, 0.32, 0.03), (0.15, 1.14, 0.57), "M_Blau", 0.012, 1)]
    schwing("Tuch", (0, 1.30, 0.57), t, "x", 9)
    for x in (-0.80, 0.80):
        busch(x, 0.16, 0.64, 0.15)


def theater():
    sockel(1.86, 1.62, 0.18)
    box((1.60, 0.30, 0.62), (0, 0.32, 0.40), "M_Holz", 0.05)
    haus(1.56, 0.96, 1.70, W, 3.05, 0.16)
    mit((0, 0, 0.02), 0, lambda: bogen(0, 0.46, 0.50, 0.60, 0.44, 0.10, "M_Gelb"))
    bogen(0, 0.46, 0.55, 0.53, 0.42, 0.08, "M_Dunkel")
    for s in (-1, 1):                                                   # Vorhang aus Falten
        t = [lathe([(0.075 - 0.008 * i, 0.47), (0.055, 1.05), (0.06, 1.30 - 0.04 * i)], (s * (0.46 - 0.10 * i), 0, 0.62), "M_Rot", 7) for i in range(3)]
        clip(pivot("PIV_%s_Vorhang%d" % (AN, s), (s * 0.55, 0.47, 0.62), t), AN + "_Work", "scale", [(0, (1, 1, 1)), (40, (1.5, 1, 1)), (100, (1.5, 1, 1)), (144, (1, 1, 1))])
    for i in range(5):
        lathe([(0.14, -0.10), (0.15, 0.0), (0.12, 0.09)], (-0.48 + 0.24 * i, 1.46, 0.60), "M_Rot", 8, rot=(8, 0, 0))
    for s, m in ((-1, "M_Creme"), (1, "M_Gelb")):                       # Masken
        t = [lathe([(0, -0.03), (0.15, -0.02), (0.14, 0.03), (0, 0.05)], (s * 0.24, 1.86, 0.62), m, 12, rot=(90, 0, 0))]
        t += [ball(0.026, (s * 0.24 + q * 0.055, 1.89, 0.665), "M_Dunkel", n=6) for q in (-1, 1)]
        t.append(box((0.10, 0.025, 0.03), (s * 0.24, 1.80, 0.66), "M_Dunkel", 0.01, 1, rot=(0, 0, 0)))
        schwing("Maske%d" % s, (s * 0.24, 2.0, 0.62), t, "z", 8 * s)
    for s in (-1, 1):
        box((0.36, 0.12, 0.13), (s * 0.40, 0.24, 0.86), "M_Balken", 0.03)
        laterne(s * 0.84, 0.72, 0.72, 0.55, 0.9)


def town_hall():
    sockel(1.90, 1.70, 0.22)
    haus(1.58, 1.20, 1.52, W, 2.62)
    # Vorbau mit Saeulen
    box((0.92, 0.12, 0.40), (0, 0.20, 0.78), "M_Stein", 0.04)
    for s in (-1, 1):
        lathe([(0.09, 0.24), (0.065, 0.30), (0.060, 1.10), (0.09, 1.18)], (s * 0.36, 0, 0.84), "M_Creme", 10)
    mit((0, 0, 0.62), 90, lambda: roof(W, 0.62, 0.56, 1.20, 1.62, 2, spalten=3))
    tuer(0, 0.24, 0.63, 0.22, 0.42, "M_Blau")
    for x in (-0.56, 0.56):
        fenster(x, 0.92, 0.625, "M_Blau", True)
    seite(lambda: [fenster(q, 0.95, 0.815, "M_Blau") for q in (-0.0,)])
    # Uhrturm
    box((0.56, 1.10, 0.56), (0, 2.75, 0), "M_Wand", 0.06, 2, teilen=1)
    for a in (-1, 1):
        for b in (-1, 1):
            box((0.10, 1.12, 0.10), (a * 0.27, 2.75, b * 0.27), "M_Balken", 0.03)
    rod(0.20, 0.05, (0, 2.86, 0.30), "M_Balken", "z", 14, 0.012)
    rod(0.165, 0.05, (0, 2.86, 0.32), "M_Creme", "z", 14, 0.012)
    runde("Zeiger", (0, 2.86, 0.36), [box((0.025, 0.14, 0.015), (0, 2.92, 0.36), "M_Dunkel", 0, 1)], "z", 192, -1)
    box((0.09, 0.025, 0.015), (0.04, 2.86, 0.353), "M_Dunkel", 0, 1)
    zeltdach(0.80, 0.80, 3.30, 0.72, W)
    fahne(0, 3.96, 0, 0.50, "M_Gelb", 0.8)
    for s in (-1, 1):
        busch(s * 0.76, 0.14, 0.74, 0.15)


def gathering_place():
    lathe([(0.92, 0), (0.95, 0.08), (0.90, 0.14), (0, 0.15)], (0, 0, 0), "M_Stein", 18)
    feuer(0, 0.14, 0, 1.45)
    for a in (35, 125, 215, 305):
        def bank():
            stamm(0, 0.34, 0.66, 0.52, 0.095)
            for s in (-1, 1):
                box((0.10, 0.14, 0.16), (s * 0.16, 0.20, 0.66), "M_Balken", 0.025, 1)
        mit((0, 0, 0), a, bank)
    fahne(-0.62, 0.10, -0.62, 1.60, "M_Rot", 1.1)
    laterne(0.66, 1.02, -0.62, 0.92)


def graveyard():
    sockel(1.80, 1.50, 0.14, "M_Busch")
    for x, h, m in ((-0.55, 0.52, "M_Fels"), (0.0, 0.64, "M_Stein"), (0.55, 0.48, "M_Fels")):
        box((0.42, 0.10, 0.26), (x, 0.18, -0.28), m, 0.035)
        bogen(x, 0.20, -0.28, 0.17, h - 0.17, 0.14, m)
        ball(0.045, (x, 0.20 + h * 0.62, -0.19), "M_Gelb", 0.6, 8)
        for q in (-1, 0, 1):
            ball(0.045, (x + q * 0.09, 0.20, -0.02), ("M_Bluete", "M_Creme", "M_Gelb")[q], n=7)
    zaun(-0.84, -0.26, 0.66, 0.10, 0.28)
    zaun(0.26, 0.84, 0.66, 0.10, 0.28)
    for x in (-0.22, 0.0, 0.20):
        rod(0.03, 0.10, (x, 0.19, 0.22), "M_Creme", "y", 7, 0.005)
    puls("Kerze", (0, 0.24, 0.22), [ball(0.026, (x, 0.27, 0.22), "M_Glut", 1.6, 6) for x in (-0.22, 0.0, 0.20)], 0.3, 32)
    rod(0.04, 0.86, (0.80, 0.55, 0.30), "M_Balken", "y", 7)
    box((0.26, 0.045, 0.045), (0.70, 0.95, 0.30), "M_Balken", 0.012, 1)
    schwing("Laterne", (0.60, 0.95, 0.30), laterne(0.60, 0.66, 0.30, s=0.9), "z", 9)
    busch(-0.74, 0.10, 0.34, 0.15)


# ── Essen und Wasser ────────────────────────────────────────────────────────

def well_building():
    lathe([(0.86, 0), (0.88, 0.07), (0.82, 0.12), (0, 0.12)], (0, 0, 0), "M_Stein", 16)
    lathe([(0.52, 0.10), (0.54, 0.62), (0.58, 0.64), (0.58, 0.74), (0.40, 0.74), (0.38, 0.50), (0, 0.50)], (0, 0, 0), "M_Stein", 16, 0.02)
    lathe([(0, 0.55), (0.39, 0.55), (0.39, 0.57), (0, 0.575)], (0, 0, 0), "M_Wasser", 16)
    for s in (-1, 1):
        box((0.11, 1.10, 0.13), (s * 0.52, 1.10, 0), "M_Balken", 0.035)
    winde = [rod(0.055, 1.16, (0, 1.32, 0), "M_Holz", "x", 8), rod(0.075, 0.34, (0, 1.32, 0), "M_Sack", "x", 9, 0.02), rod(0.012, 0.34, (0, 1.14, 0), "M_Sack", "y", 5, 0),
             lathe([(0.085, 0.84), (0.115, 1.03), (0.095, 1.03), (0, 0.98)], (0, 0, 0), "M_Holz", 9), box((0.04, 0.20, 0.04), (0.62, 1.24, 0), "M_Balken", 0.01, 1)]
    schwing("Winde", (0, 1.32, 0), winde, "x", 5, 72)                   # eigenes Teil: verschwindet, solange der Spieler hier kurbelt
    for s in (-1, 1):
        gable(0.07, 0.62, 1.60, 1.94, s * 0.52, "M_Holz")
    roof(K, 1.46, 0.52, 1.52, 2.06, 3, spalten=5)
    kiste(0.70, 0.08, 0.52, 0.20, 20)
    busch(-0.70, 0.06, 0.50, 0.15)


def water_tower():
    sockel(1.52, 1.52, 0.16)
    for a in (-1, 1):
        for b in (-1, 1):
            box((0.14, 1.90, 0.14), (a * 0.50, 1.06, b * 0.50), "M_Balken", 0.04, rot=(-b * 3, 0, a * 3))
    for gr in (0, 90, 180, 270):
        def kreuz():
            for s in (-1, 1):
                box((1.22, 0.065, 0.05), (0, 0.98, 0.54), "M_Holz", 0.018, 1, rot=(0, 0, s * 38))
        mit((0, 0, 0), gr, kreuz)
    lathe([(0.84, 1.98), (0.86, 2.04), (0.84, 2.10), (0, 2.10)], (0, 0, 0), "M_Hellholz", 14)
    lathe([(0.66, 2.08), (0.71, 2.45), (0.69, 3.02), (0, 3.02)], (0, 0, 0), "M_Holz", 16, 0.02)
    for y in (2.22, 2.62, 2.92):
        lathe([(0.725, y), (0.725, y + 0.055)], (0, 0, 0), "M_Dunkel", 16)
    kegeldach(0, 3.06, 0, 0.84, 0.86, K, 14)
    leiter(-0.22, 0.74, 0.16, 2.10)
    rod(0.05, 0.36, (0.28, 2.00, 0.60), "M_Metall", "y", 8, 0.01)
    fass(0.44, 0.14, 0.66, 0.15, 0.24, oben="M_Wasser")


def water_pump():
    sockel(1.70, 1.50, 0.22)
    unterstand(1.24, 0.96, 1.34, K, 2.30, 0.22, None, 3, 6)
    lathe([(0.30, 0.20), (0.30, 0.30), (0.19, 0.34), (0.16, 1.06), (0.21, 1.10), (0.21, 1.18), (0.06, 1.28), (0, 1.28)], (-0.12, 0, -0.08), "M_Blau", 12, 0.012)
    rod(0.05, 0.36, (0.12, 0.84, -0.08), "M_Metall", "x", 8, 0.01)
    rod(0.055, 0.12, (0.31, 0.79, -0.08), "M_Metall", "y", 8, 0.01)
    arm = [box((0.68, 0.06, 0.07), (-0.34, 1.32, -0.08), "M_Balken", 0.02, 1, rot=(0, 0, 8)), ball(0.055, (-0.70, 1.27, -0.08), "M_Rot", n=8)]
    schwing("Schwengel", (-0.12, 1.30, -0.08), arm, "z", 15, 48)
    becken(0.62, 0.52, 0.28, 0.20, 0.34, 0.08, "M_Holz", 0.07)
    wasserflaeche(0.50, 0.40, 0.34, 0.41, 0.08)
    schieb("Tropfen", (0.31, 0.66, -0.08), [ball(0.035, (0.31, 0.66, -0.08), "M_Wasser", 1.5, 7)], [(0, (0, 0.05, 0)), (14, (0, -0.24, 0)), (15, (0, 0.05, 0)), (24, (0, 0.05, 0))])
    fass(-0.66, 0.20, 0.52, 0.14, 0.26, oben="M_Wasser")


def aqueduct():
    for x in (-0.70, 0.70):
        box((0.46, 1.10, 0.62), (x, 0.55, 0), "M_Stein", 0.06, 2, top=0.9, teilen=1)
        box((0.56, 0.16, 0.72), (x, 0.08, 0), "M_Stein", 0.05)
    n = 9                                                               # Bogen aus Keilsteinen
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        box((0.20, 0.16, 0.60), (0.56 * math.cos(a), 0.72 + 0.50 * math.sin(a), 0), "M_Stein", 0.03, 1, rot=(0, 0, math.degrees(a)))
    box((1.98, 0.26, 0.60), (0, 1.38, 0), "M_Stein", 0.04, 2, teilen=1)
    for s in (-1, 1):
        box((1.98, 0.20, 0.13), (0, 1.58, s * 0.27), "M_Stein", 0.035)
        box((1.98, 0.05, 0.17), (0, 1.69, s * 0.27), "M_Hellholz", 0.015, 1)
    wasserflaeche(1.96, 0.42, 0, 1.58, 0)
    busch(0.62, 0, 0.44, 0.17)
    fels(-0.60, 0, 0.46, 0.12)


def reservoir():
    lathe([(0.94, 0), (0.95, 0.09), (0.88, 0.14), (0, 0.14)], (0, 0, 0), "M_Stein", 18)
    lathe([(0.82, 0.12), (0.84, 0.70), (0.90, 0.72), (0.90, 0.84), (0.70, 0.84), (0.68, 0.56), (0, 0.56)], (0, 0, 0), "M_Stein", 18, 0.02)
    puls("Wasser", (0, 0.72, 0), [lathe([(0, 0.70), (0.70, 0.70), (0.70, 0.73), (0, 0.74)], (0, 0, 0), "M_Wasser", 18)], 0.02, 72)
    for x, z, r in ((-0.30, 0.20, 0.12), (-0.16, -0.24, 0.09), (0.30, 0.10, 0.11)):   # Seerosen
        lathe([(r, 0.75), (r * 0.9, 0.765), (0, 0.765)], (x, 0, z), "M_Blatt", 9)
    ball(0.05, (0.30, 0.79, 0.10), "M_Bluete", 0.7, 8)
    for s in (-1, 1):
        box((0.10, 0.86, 0.10), (s * 0.34, 1.18, -0.72), "M_Balken", 0.03)
    mit((0, 0, -0.72), 0, lambda: roof(K, 1.02, 0.34, 1.52, 1.84, 2, spalten=4))
    rod(0.05, 0.24, (0, 0.42, 0.90), "M_Metall", "z", 8, 0.01)
    runde("Hahn", (0, 0.52, 0.94), [box((0.20, 0.035, 0.045), (0, 0.52, 0.94), "M_Rot", 0.012, 1)], "y", 144)
    fass(0.0, 0.02, 1.0 - 0.10, 0.10, 0.18, oben="M_Wasser")


def irrigation():
    box((1.96, 0.10, 1.10), (0, 0.05, 0), "M_Erde", 0.04)
    for s in (-1, 1):
        box((1.96, 0.24, 0.17), (0, 0.16, s * 0.34), "M_Stein", 0.05, 2, teilen=1)
        for i in range(5):
            x = -0.76 + 0.38 * i
            lathe([(0, 0), (0.07, 0.06), (0.09, 0.15), (0, 0.24)], (x, 0.09, s * 0.66), "M_Blatt", 7, wobble=0.15)
            ball(0.05, (x, 0.30, s * 0.66), "M_Gelb" if (i + s) % 2 else "M_Rot", n=7)
        box((0.09, 0.62, 0.10), (0, 0.40, s * 0.32), "M_Balken", 0.025)
    wasserflaeche(1.94, 0.54, 0, 0.18, 0)
    box((0.11, 0.09, 0.84), (0, 0.72, 0), "M_Balken", 0.03)
    schieb("Schieber", (0, 0.40, 0), [box((0.05, 0.36, 0.50), (0, 0.40, 0), "M_Holz", 0.015, 1)], [(0, (0, 0, 0)), (40, (0, 0.13, 0)), (100, (0, 0.13, 0)), (144, (0, 0, 0))])


def beet(x, z, b, t, pflanze, n=4, y=0.0):
    becken(b, t, 0.20, y, x, z, "M_Holz", 0.06)
    box((b - 0.08, 0.14, t - 0.08), (x, y + 0.08, z), "M_Erde", 0.03)
    for i in range(n):
        pflanze(x - b / 2 + b * (i + 0.5) / n, y + 0.15, z)


def kohl(x, y, z):
    ball(0.085, (x, y + 0.06, z), "M_Blatt", 0.85, 8)
    ball(0.055, (x, y + 0.11, z), "Leaves04", 0.8, 7)


def ruebe(x, y, z):
    lathe([(0, 0), (0.05, 0.02), (0.045, 0.06), (0, 0.075)], (x, y, z), "M_Glut", 7)
    for a in (0, 2.1, 4.2):
        lathe([(0, 0), (0.028, 0.08), (0, 0.19)], (x + 0.025 * math.cos(a), y + 0.05, z + 0.025 * math.sin(a)), "M_Busch", 5, rot=(18 * math.sin(a), 0, -18 * math.cos(a)))


def tomate(x, y, z):
    rod(0.014, 0.36, (x, y + 0.18, z), "M_Hellholz", "y", 5, 0)
    lathe([(0, 0), (0.08, 0.08), (0.07, 0.20), (0, 0.32)], (x, y, z), "M_Busch", 7, wobble=0.12)
    for a, h in ((0.6, 0.10), (2.6, 0.18), (4.6, 0.13)):
        ball(0.034, (x + 0.08 * math.cos(a), y + h, z + 0.08 * math.sin(a)), "M_Rot", n=6)


def garden():
    box((1.86, 0.08, 1.70), (0, 0.04, 0), "M_Erde", 0.035)
    beet(-0.44, -0.48, 0.80, 0.40, tomate, 4, 0.06)
    beet(-0.44, 0.06, 0.80, 0.40, kohl, 4, 0.06)
    beet(-0.44, 0.58, 0.80, 0.40, ruebe, 5, 0.06)
    beet(0.52, 0.30, 0.56, 0.90, lambda x, y, z: [kohl(x, y, z - 0.24), ruebe(x, y, z + 0.02), kohl(x, y, z + 0.26)], 3, 0.06)
    # Vogelscheuche
    rod(0.035, 0.86, (0.52, 0.48, -0.42), "M_Balken", "y", 7)
    t = [rod(0.028, 0.62, (0.52, 0.66, -0.42), "M_Balken", "x", 6), box((0.26, 0.28, 0.13), (0.52, 0.60, -0.42), "M_Blau", 0.04),
         ball(0.105, (0.52, 0.86, -0.42), "M_Sack", n=10), lathe([(0.19, 0.93), (0.18, 0.95), (0.09, 0.97), (0.05, 1.10), (0, 1.11)], (0.52, 0, -0.42), "M_Heu", 10)]
    t += [ball(0.016, (0.52 + s * 0.04, 0.875, -0.32), "M_Dunkel", n=6) for s in (-1, 1)]
    t += [lathe([(0.05, 0), (0.02, 0.10), (0, 0.11)], (0.52 + s * 0.30, 0.66, -0.42), "M_Heu", 6, rot=(0, 0, -s * 90)) for s in (-1, 1)]
    schwing("Scheuche", (0.52, 0.50, -0.42), t, "y", 14, 120)
    zaun(-0.88, 0.88, -0.82, 0.04, 0.30)


def garden_adv():
    sockel(1.80, 1.50, 0.20)
    for s in (-1, 1):
        beet(0, s * 0.36, 1.36, 0.42, tomate if s < 0 else kohl, 6, 0.18)
    y1, yf, b, t = 1.20, 1.86, 1.52, 1.22
    for sx in (-1, 0, 1):
        for sz in (-1, 1):
            box((0.09, y1 - 0.18, 0.09), (sx * b / 2, (y1 + 0.18) / 2, sz * t / 2), "M_Hellholz", 0.025, 1)
            l = math.hypot(t / 2, yf - y1)
            box((0.08, 0.08, l + 0.06), (sx * b / 2, (y1 + yf) / 2, sz * t / 4), "M_Hellholz", 0.022, 1, rot=(sz * math.degrees(math.atan2(yf - y1, t / 2)), 0, 0))
    box((b + 0.16, 0.10, 0.12), (0, yf + 0.02, 0), K, 0.03)
    for sz in (-1, 1):
        box((b + 0.10, 0.09, 0.10), (0, y1, sz * t / 2), "M_Hellholz", 0.025)
        box((b + 0.06, 0.16, 0.12), (0, 0.26, sz * t / 2), "M_Stein", 0.035)
        box((b - 0.06, y1 - 0.36, 0.025), (0, (y1 + 0.34) / 2, sz * t / 2), "M_Glas", 0, 1)
        box((b - 0.02, 0.025, math.hypot(t / 2, yf - y1) - 0.04), (0, (y1 + yf) / 2 + 0.01, sz * t / 4), "M_Glas", 0, 1, rot=(sz * math.degrees(math.atan2(yf - y1, t / 2)), 0, 0))
    for sx in (-1, 1):
        vs = [(sx * b / 2 + d, y, z) for d in (-0.01, 0.01) for y, z in ((0.2, -t / 2), (0.2, t / 2), (y1, t / 2), (yf, 0), (y1, -t / 2))]
        finish(mesh("Giebelglas", vs, [tuple(range(5)), tuple(range(5, 10))]), 0, 1, "M_Glas")
    bpy.context.view_layer.update()                                     # eigener Knoten: wirft im Spiel keinen Schatten
    pivot("PIV_GARDEN_ADV_Glas", (0, 0, 0), [o for o in bpy.data.objects if o.type == "MESH" and o.data.materials[0].name == "M_Glas"])
    t_ = [bogen(0, 0.22, 0.66, 0.19, 0.46, 0.06, "M_Tuer"), ball(0.03, (0.11, 0.62, 0.70), "M_Gelb", n=7)]
    dreh("Tuer", (-0.19, 0.22, 0.66), t_, "y", [(0, 0), (30, -50), (110, -50), (144, 0)])
    lathe([(0.10, 0), (0.12, 0.17), (0.14, 0.18), (0, 0.16)], (0.66, 0.18, 0.72 - 0.02), "M_Ton", 9)
    kohl(0.66, 0.33, 0.70)


def ballen(x, y, z, r=0.20, l=0.34):
    rod(r, l, (x, y + r, z), "M_Heu", "x", 12, 0.03)
    for s in (-1, 1):
        rod(r + 0.008, 0.03, (x + s * l * 0.25, y + r, z), "M_Holz", "x", 12, 0)


def farmhouse():
    sockel(1.84, 1.56, 0.16)
    def scheune():
        haus(1.16, 1.00, 1.02, K, 2.12, 0.14, "M_WandRot", 4, 6, 0.32, "M_Creme")
        tor(0, 0.16, 0.52, 0.52, 0.66, "M_WandRot")
        fenster(-0.42, 0.72, 0.51, s=0.7)
        fenster(0.42, 0.72, 0.51, s=0.7)
    mit((-0.24, 0, -0.10), 0, scheune)
    lathe([(0.29, 0.14), (0.27, 1.62), (0, 1.62)], (0.62, 0, -0.30), "M_Holz", 12)
    for y in (0.45, 0.95, 1.42):
        lathe([(0.295, y), (0.295, y + 0.05)], (0.62, 0, -0.30), "M_Dunkel", 12)
    kegeldach(0.62, 1.66, -0.30, 0.34, 0.40, K, 12, 2)
    ballen(0.58, 0.14, 0.42)
    ballen(0.66, 0.14, 0.02, 0.17, 0.3)
    t = [box((0.30, 0.03, 0.03), (-0.24, 2.44, -0.10), "M_Dunkel", 0.008, 1), ball(0.075, (-0.26, 2.52, -0.10), "M_Gelb", 0.8, 8),
         lathe([(0, 0), (0.04, 0.03), (0, 0.13)], (-0.17, 2.52, -0.10), "M_Rot", 6, rot=(0, 0, -40)), ball(0.035, (-0.33, 2.59, -0.10), "M_Gelb", n=7)]
    rod(0.018, 0.34, (-0.24, 2.30, -0.10), "M_Dunkel", "y", 6, 0)
    schwing("Hahn", (-0.24, 2.44, -0.10), t, "y", 50, 144)
    for i in range(6):                                                  # Weizen
        x = -0.80 + 0.11 * i
        rod(0.012, 0.30, (x, 0.30, 0.70), "M_Heu", "y", 5, 0)
        ball(0.036, (x, 0.48, 0.70), "M_Heu", 2.0, 6)


def food_store():
    sockel(1.80, 1.56, 0.22)
    unterstand(1.44, 1.12, 1.50, K, 2.68, 0.22, "M_Wand", 4, 7)
    box((1.30, 0.07, 0.34), (0, 0.92, -0.38), "M_Hellholz", 0.02)
    for s in (-1, 1):
        box((0.07, 0.70, 0.32), (s * 0.60, 0.56, -0.38), "M_Balken", 0.02, 1)
    for i in range(4):
        lathe([(0, 0), (0.09, 0.02), (0.10, 0.08), (0.05, 0.13), (0, 0.13)], (-0.45 + 0.30 * i, 0.96, -0.36), "M_Hellholz" if i % 2 else "M_Heu", 9)
    korb(-0.42, 0.20, 0.26, 0.20, "M_Rot")
    korb(0.06, 0.20, 0.34, 0.18, "M_Blatt")
    korb(0.44, 0.20, 0.10, 0.18, "M_Gelb")
    fass(-0.42, 0.20, -0.30, 0.17, 0.42)
    sack(0.10, 0.20, -0.22, 0.17)
    sack(0.40, 0.20, -0.28, 0.15)
    schild(0.0, 1.30, 0.86, lambda x, y, z: [ball(0.085, (x, y - 0.01, z + 0.01), "M_Rot", n=9), lathe([(0, 0), (0.03, 0.03), (0, 0.10)], (x + 0.03, y + 0.07, z), "M_Blatt", 6, rot=(0, 0, -35))])


def cookhouse():
    sockel(1.80, 1.56, 0.20)
    mit((0, 0, -0.18), 0, lambda: unterstand(1.40, 0.86, 1.28, K, 2.20, 0.20, "M_Ziegel", 3, 6))
    schlot(0.44, -0.62, 0.2, 2.45, 0.30, "M_Ziegel")
    bogen(0.44, 0.22, -0.46, 0.17, 0.16, 0.10, "M_Dunkel")
    puls("Ofen", (0.44, 0.24, -0.40), [ball(0.10, (0.44, 0.30, -0.42), "M_Glut", 0.8, 8)], 0.12)
    box((0.66, 0.08, 0.36), (-0.36, 0.72, -0.22), "M_Hellholz", 0.025)
    for s in (-1, 1):
        box((0.08, 0.50, 0.28), (-0.36 + s * 0.26, 0.45, -0.22), "M_Balken", 0.02, 1)
    kohl(-0.50, 0.75, -0.22)
    lathe([(0, 0), (0.08, 0.02), (0.09, 0.07), (0, 0.11)], (-0.24, 0.76, -0.20), "M_Heu", 9)
    x, z = 0.67, 0.44                                                   # neben dem Vorbau (gen_innen_eingang.py), sonst ragt das Gestell durch sein Dach
    feuer(x, 0.18, z, 0.9)
    for s in (-1, 1):
        rod(0.028, 0.92, (x, 0.64, z + s * 0.32), "M_Balken", "y", 7)
    rod(0.025, 0.78, (x, 1.08, z), "M_Balken", "z", 7)
    t = [rod(0.012, 0.28, (x, 0.94, z), "M_Dunkel", "y", 5, 0), lathe([(0, 0.50), (0.13, 0.52), (0.19, 0.62), (0.18, 0.74), (0.21, 0.76), (0.21, 0.79), (0.15, 0.79), (0, 0.76)], (x, 0, z), "M_Dunkel", 12),
         lathe([(0.155, 0.775), (0, 0.79)], (x, 0, z), "M_Glut", 12)]
    schwing("Kessel", (x, 1.08, z), t, "x", 5)
    fass(-0.66, 0.18, 0.46, 0.13, 0.32)


def berry_gatherer():
    sockel(1.70, 1.46, 0.16, "M_Holz")
    mit((-0.16, 0, -0.16), 0, lambda: unterstand(1.16, 0.86, 1.06, K, 1.90, 0.16, "M_Holz", 3, 6))
    box((0.90, 0.09, 0.32), (-0.16, 0.56, 0.18), "M_Hellholz", 0.025)
    for s in (-1, 1):
        box((0.08, 0.36, 0.28), (-0.16 + s * 0.36, 0.34, 0.18), "M_Balken", 0.02, 1)
    korb(-0.40, 0.60, 0.18, 0.13, "M_Rot")
    korb(0.06, 0.60, 0.18, 0.13, "M_Blau")
    fass(-0.42, 0.14, -0.28, 0.15, 0.36)
    schwing("Busch", (0.64, 0.06, 0.40), busch(0.64, 0.06, 0.40, 0.27, punkte="M_Rot"), "z", 3)
    busch(0.66, 0.04, -0.36, 0.20, punkte="M_Blau")
    t = korb(-0.16, 0.16, 0.62, 0.15, "M_Rot")
    schieb("Korb", (-0.16, 0.16, 0.62), t, [(0, (0, 0, 0)), (20, (0, 0.10, 0)), (28, (0, 0.10, 0)), (44, (0, 0, 0)), (96, (0, 0, 0))])


# ── Rohstoffe ───────────────────────────────────────────────────────────────

def blockwand(b, t, y0, n, r=0.085):
    """Blockhaus aus liegenden Staemmen."""
    for i in range(n):
        y = y0 + r + i * r * 1.75
        for s in (-1, 1):
            stamm(0, y, s * t / 2, b + 0.18, r)
            stamm(s * b / 2, y + r * 0.6, 0, t + 0.16, r, "z")
    return y0 + n * r * 1.75


def lumberjack():
    sockel(1.76, 1.46, 0.16)
    def huette():
        o = blockwand(1.10, 0.80, 0.14, 7, 0.078)
        for s in (-1, 1):
            gable(0.10, 0.84, o - 0.02, 1.76, s * 0.54, "M_Holz")
        roof(R, 1.56, 0.68, o - 0.06, 1.92, 3, spalten=6)
        tuer(0.20, 0.16, 0.46, 0.17, 0.32)
        fenster(-0.28, 0.66, 0.46, s=0.75)
    mit((-0.10, 0, -0.22), 0, huette)
    for y, z in ((0.25, -0.30), (0.25, -0.12), (0.25, 0.06), (0.40, -0.21), (0.40, -0.03), (0.55, -0.12)):
        stamm(0.80, y, z, 0.24, 0.088)
    lathe([(0.19, 0), (0.155, 0.07), (0.15, 0.25)], (0.38, 0.12, 0.56), "M_Balken", 11, 0.015)
    lathe([(0.125, 0.0), (0, 0.012)], (0.38, 0.372, 0.56), "M_Hellholz", 11)
    axt = [box((0.05, 0.44, 0.045), (0.38, 0.62, 0.56), "M_Hellholz", 0.015, 1), box((0.19, 0.12, 0.035), (0.33, 0.44, 0.56), "M_Metall", 0.012, 1, top=0.8)]
    dreh("Axt", (0.38, 0.86, 0.56), axt, "z", [(0, 0), (20, -75), (28, -75), (34, 4), (38, 0), (60, 0)])
    for i in range(4):
        mit((-0.44 + 0.13 * i, 0.20, 0.58 + 0.07 * (i % 2)), 30 * i, lambda: box((0.22, 0.09, 0.09), (0, 0, 0), "M_Hellholz", 0.02, 1))


def forester():
    sockel(1.76, 1.50, 0.16)
    def huette():
        haus(1.10, 0.82, 0.96, R, 1.94, 0.14, "M_Wand", 3, 6, 0.36)
        tuer(0.0, 0.16, 0.43, 0.17, 0.32)
        fenster(-0.36, 0.68, 0.425, s=0.7)
        fenster(0.36, 0.68, 0.425, s=0.7)
    mit((-0.10, 0, -0.26), 0, huette)
    becken(1.50, 0.40, 0.20, 0.12, -0.02, 0.52, "M_Holz", 0.06)
    box((1.42, 0.14, 0.32), (-0.02, 0.21, 0.52), "M_Erde", 0.03)
    for i in range(4):
        x = -0.56 + 0.36 * i
        puls("Setzling%d" % i, (x, 0.27, 0.52), tanne(x, 0.26, 0.52, 0.52), 0.05, 96)
    tanne(0.76, 0.10, -0.30, 1.35)
    s = [rod(0.022, 0.52, (0.76, 0.46, 0.30), "M_Hellholz", "y", 6, 0), box((0.14, 0.18, 0.03), (0.76, 0.18, 0.30), "M_Metall", 0.012, 1, top=1.2)]
    schwing("Schaufel", (0.76, 0.12, 0.30), s, "x", 8, 60, -10)


def hunter_hut():
    sockel(1.76, 1.46, 0.16)
    def huette():
        o = blockwand(1.14, 0.82, 0.14, 7, 0.080)
        for s in (-1, 1):
            gable(0.10, 0.86, o - 0.02, 1.80, s * 0.56, "M_Holz")
        roof(R, 1.60, 0.70, o - 0.06, 1.96, 3, spalten=6)
        tuer(-0.18, 0.16, 0.47, 0.17, 0.32, "M_WandRot")
        for s in (-1, 1):                                               # Geweih ueber der Tuer
            rod(0.018, 0.22, (-0.18 + s * 0.09, 0.86, 0.60), "M_Creme", "y", 6, 0)
            mit((-0.18 + s * 0.14, 0.88, 0.60), 0, lambda: box((0.12, 0.028, 0.028), (0, 0, 0), "M_Creme", 0.01, 1, rot=(0, 0, s * 40)))
    mit((-0.14, 0, -0.20), 0, huette)
    # Zielscheibe mit Pfeilen
    for s in (-1, 1):
        box((0.055, 0.78, 0.055), (0.58 + s * 0.17, 0.50, 0.42), "M_Balken", 0.018, 1, rot=(0, 0, -s * 8))
    rod(0.24, 0.10, (0.58, 0.66, 0.46), "M_Heu", "z", 14, 0.02)
    for r, z, m in ((0.20, 0.515, "M_Rot"), (0.135, 0.525, "M_Creme"), (0.07, 0.535, "M_Rot")):
        rod(r, 0.03, (0.58, 0.66, z), m, "z", 14, 0.005)
    p = [rod(0.012, 0.30, (0.56, 0.68, 0.68), "M_Hellholz", "z", 5, 0), box((0.07, 0.015, 0.08), (0.56, 0.68, 0.80), "M_Blau", 0, 1), box((0.015, 0.07, 0.08), (0.56, 0.68, 0.80), "M_Blau", 0, 1)]
    dreh("Pfeil", (0.56, 0.68, 0.53), p, "x", [(0, 0), (4, 7), (8, -5), (12, 3), (16, 0), (72, 0)])
    # Fell zum Trocknen
    for s in (-1, 1):
        rod(0.022, 0.70, (-0.56 + s * 0.24, 0.48, 0.60), "M_Balken", "y", 6, 0)
    rod(0.022, 0.60, (-0.56, 0.80, 0.60), "M_Balken", "x", 6, 0)
    schwing("Fell", (-0.56, 0.80, 0.60), [box((0.38, 0.40, 0.03), (-0.56, 0.58, 0.60), "M_Erz", 0.014, 1, top=0.8)], "x", 9)


def quarry():
    box((1.86, 0.10, 1.70), (0, 0.05, 0), "M_Fels", 0.04)
    fels(-0.40, 0.02, -0.38, 0.52, sq=1.0)
    fels(0.16, 0.02, -0.54, 0.40, sq=1.15)
    fels(-0.72, 0.02, 0.14, 0.26)
    fels(0.66, 0.02, -0.60, 0.24)
    for x, y, z, d in ((-0.36, 0.08, 0.52, 4), (-0.04, 0.08, 0.56, -6), (-0.20, 0.30, 0.54, 10)):
        mit((x, y, z), d, lambda: box((0.30, 0.22, 0.24), (0, 0.11, 0), "M_Stein", 0.035))
    kran(0.42, 0.06, 0.08, 1.10, 0.36, lambda x, y, z: [box((0.24, 0.20, 0.22), (x, y + 0.02, z), "M_Stein", 0.035), box((0.26, 0.03, 0.05), (x, y + 0.03, z), "M_Sack", 0.008, 1)])
    fels(0.70, 0.04, 0.60, 0.13)
    fels(0.48, 0.04, 0.68, 0.09)


def quarry_adv():
    box((1.92, 0.10, 1.76), (0, 0.05, 0), "M_Fels", 0.04)
    for x, z, b, h in ((-0.46, -0.46, 0.90, 1.05), (0.30, -0.58, 0.74, 0.72), (-0.70, 0.18, 0.44, 0.50)):   # abgebaute Stufen
        box((b, h, 0.62), (x, 0.06 + h / 2, z), "M_Fels", 0.10, 2, top=0.86, teilen=1)
        box((b * 0.8, 0.12, 0.40), (x, 0.08 + h, z), "M_Fels", 0.05)
    fels(0.76, 0.02, -0.30, 0.24)
    kran(0.36, 0.04, 0.08, 1.50, 0.44, lambda x, y, z: [box((0.30, 0.24, 0.26), (x, y + 0.02, z), "M_Stein", 0.04), box((0.32, 0.03, 0.05), (x, y + 0.03, z), "M_Sack", 0.008, 1)], "Winde")
    for i in range(5):
        box((0.28, 0.20, 0.22), (-0.50 + 0.31 * (i % 3) + 0.15 * (i // 3), 0.18 + 0.20 * (i // 3), 0.62), "M_Stein", 0.03)
    mit((0.60, 0, 0.56), 0, lambda: roof(R, 0.60, 0.32, 0.62, 0.86, 2, spalten=3))
    for a in (-1, 1):
        for b in (-1, 1):
            rod(0.03, 0.62, (0.60 + a * 0.22, 0.36, 0.56 + b * 0.20), "M_Balken", "y", 6, 0)
    kiste(0.60, 0.08, 0.56, 0.22, 15)
    t = [rod(0.022, 0.42, (-0.52, 0.86, 0.10), "M_Hellholz", "y", 6, 0), box((0.32, 0.05, 0.05), (-0.52, 1.06, 0.10), "M_Metall", 0.015, 1)]
    dreh("Hacke", (-0.52, 0.66, 0.10), t, "x", [(0, 0), (16, 22), (22, -26), (26, -20), (48, 0)])


def mine(inhalt, felsart, erz):
    box((1.80, 0.10, 1.60), (0, 0.05, 0), "M_Fels", 0.04)
    fels(-0.46, 0.0, -0.34, 0.62, felsart, 1.05)
    fels(0.46, 0.0, -0.34, 0.60, felsart, 1.10)
    fels(0.0, 0.50, -0.42, 0.62, felsart, 0.95)
    fels(-0.76, 0.0, 0.28, 0.20, felsart)
    fels(0.76, 0.0, 0.30, 0.22, felsart)
    for x, y, z, r in ((-0.62, 0.42, 0.14, 0.09), (0.60, 0.52, 0.12, 0.10), (-0.34, 1.02, 0.04, 0.09), (0.40, 0.98, 0.02, 0.08), (0.80, 0.24, 0.42, 0.07)):
        fels(x, y, z, r, erz, n=9)
    # Stollen: Tuerstock mit kleinem Dach
    box((0.62, 0.86, 0.50), (0, 0.52, 0.02), "M_Dunkel", 0.05)
    for s in (-1, 1):
        box((0.15, 0.94, 0.16), (s * 0.35, 0.55, 0.28), "M_Balken", 0.04, rot=(0, 0, s * 4))
    box((0.98, 0.16, 0.18), (0, 1.05, 0.28), "M_Balken", 0.045)
    mit((0, 0, 0.26), 90, lambda: roof(R, 0.42, 0.56, 1.10, 1.46, 2, spalten=2))
    rod(0.02, 0.10, (0, 0.95, 0.40), "M_Dunkel", "y", 5, 0)
    schwing("Lampe", (0, 0.99, 0.40), laterne(0, 0.68, 0.40, s=0.8), "z", 11)
    lore(0, 0.08, 0.62, inhalt)


def iron_mine():
    mine("M_Erz", "M_Fels", "M_Erz")


def coal_mine():
    mine("M_Kohle", "M_FelsDunkel", "M_Kohle")


# ── Werkstaetten ────────────────────────────────────────────────────────────

def werkbank(x, z, y0=0.20, b=0.90):
    box((b, 0.09, 0.38), (x, y0 + 0.42, z), "M_Hellholz", 0.025)
    for s in (-1, 1):
        box((0.10, 0.38, 0.32), (x + s * (b / 2 - 0.10), y0 + 0.19, z), "M_Balken", 0.025, 1)
    box((0.16, 0.10, 0.12), (x + b * 0.32, y0 + 0.51, z), "M_Metall", 0.02, 1)


def werkzeugwand(z, y, b=0.9):
    box((b, 0.40, 0.04), (0, y, z), "M_Hellholz", 0.015, 1)
    for i, (h, m) in enumerate(((0.11, "M_Metall"), (0.08, "M_Rot"), (0.12, "M_Metall"), (0.09, "M_Dunkel"))):
        x = -b / 2 + b * (i + 0.5) / 4
        rod(0.014, 0.24, (x, y - 0.02, z + 0.04), "M_Balken", "y", 5, 0)
        box((h, 0.07, 0.04), (x, y + 0.10, z + 0.05), m, 0.012, 1)


def workshop():
    sockel(1.76, 1.52, 0.20)
    unterstand(1.40, 1.08, 1.32, B, 2.34, 0.20, "M_Holz", 4, 7)
    werkzeugwand(-0.46, 0.84)
    werkbank(-0.16, 0.12)
    saege = [box((0.40, 0.09, 0.015), (-0.24, 0.76, 0.12), "M_Metall", 0, 1), box((0.10, 0.13, 0.04), (-0.48, 0.77, 0.12), "M_Balken", 0.02, 1)]
    schieb("Saege", (-0.24, 0.76, 0.12), saege, [(0, (-0.09, 0, 0)), (10, (0.09, -0.01, 0)), (20, (-0.09, 0, 0))])
    box((0.10, 0.07, 0.34), (-0.18, 0.70, 0.14), "M_Holz", 0.015, 1)
    bretter(0.50, 0.20, 0.36, 4, 0.42, 90)
    fass(0.50, 0.20, -0.28, 0.14, 0.34)
    kiste(-0.62, 0.18, 0.56, 0.22, 12)


def workshop_adv():
    sockel(1.86, 1.62, 0.20)
    haus(1.56, 1.16, 1.36, B, 2.62, 0.18, "M_Wand")
    bogen(-0.24, 0.20, 0.60, 0.46, 0.46, 0.08, "M_Balken")
    bogen(-0.24, 0.20, 0.625, 0.39, 0.45, 0.08, "M_Dunkel")
    werkbank(-0.24, 0.74, 0.16, 0.62)
    puls("Glut", (-0.30, 0.66, 0.70), [ball(0.06, (-0.30, 0.68, 0.72), "M_Glut", 0.6, 7)], 0.3)
    fenster(0.52, 0.92, 0.605, "M_DachWerk")
    seite(lambda: fenster(0, 0.90, 0.80))
    runde("Zahnrad", (0.50, 1.38, 0.66), zahnrad(0.50, 1.38, 0.66, 0.17), "z", 96)
    runde("Zahnrad2", (0.24, 1.34, 0.66), zahnrad(0.245, 1.35, 0.66, 0.12, zaehne=7), "z", 74, -1)
    schlot(-0.50, -0.28, 1.8, 2.98, 0.28, "M_Ziegel")
    bretter(0.60, 0.18, 0.70, 3, 0.44)
    fass(-0.84 + 0.06, 0.16, 0.66, 0.13, 0.32)


def smelter():
    sockel(1.80, 1.56, 0.20)
    lathe([(0.66, 0.16), (0.68, 0.40), (0.58, 1.00), (0.40, 1.50), (0.34, 1.62), (0, 1.62)], (-0.18, 0, -0.14), "M_Ziegel", 14, 0.03)
    for y, r in ((0.46, 0.685), (1.04, 0.585)):
        lathe([(r, y), (r, y + 0.09)], (-0.18, 0, -0.14), "M_Dunkel", 14)
    lathe([(0.27, 1.50), (0.22, 2.74), (0.29, 2.78), (0.29, 2.92), (0.16, 2.92), (0.15, 2.80), (0, 2.80)], (-0.18, 0, -0.14), "M_Stein", 11, 0.015)
    bogen(-0.18, 0.20, 0.50, 0.29, 0.26, 0.16, "M_Stein")
    bogen(-0.18, 0.22, 0.55, 0.21, 0.24, 0.10, "M_Dunkel")
    puls("Glut", (-0.18, 0.24, 0.58), [bogen(-0.18, 0.24, 0.575, 0.15, 0.17, 0.08, "M_Glut")], 0.08, 40)
    # Vordach mit Kohle- und Barrenlager
    for z in (-0.40, 0.48):
        rod(0.05, 0.98, (0.76, 0.68, z), "M_Balken", "y", 7)
    mit((0.58, 0, 0.04), 90, lambda: roof(B, 1.24, 0.34, 1.14, 1.44, 2, spalten=5))
    for i in range(5):
        fels(0.52 + 0.10 * (i % 2), 0.18 + 0.05 * (i % 3), -0.36 + 0.11 * i, 0.10, "M_Kohle", n=9)
    for i in range(3):
        box((0.26, 0.08, 0.12), (0.56 + 0.02 * i, 0.24 + 0.085 * i, 0.42), "M_Metall", 0.02, 1, top=0.8)


def blast_furnace():
    sockel(1.84, 1.70, 0.20)
    lathe([(0.74, 0.16), (0.76, 0.50), (0.60, 1.30), (0.52, 2.10), (0.60, 2.50), (0.60, 2.66), (0, 2.66)], (0, 0, -0.10), "M_Ziegel", 16, 0.03)
    for y, r in ((0.60, 0.755), (1.34, 0.61), (2.06, 0.54)):
        lathe([(r, y), (r, y + 0.10)], (0, 0, -0.10), "M_Dunkel", 16)
    for i in range(6):
        a = math.pi * (i + 0.5) / 3
        rod(0.035, 0.52, (0.50 * math.cos(a), 2.88, -0.10 + 0.50 * math.sin(a)), "M_Dunkel", "y", 6, 0)
    kegeldach(0, 3.12, -0.10, 0.74, 0.62, B, 14)
    puls("Feuer", (0, 2.66, -0.10), [lathe([(0, 2.62), (0.34, 2.66), (0.24, 2.82), (0, 3.0)], (0, 0, -0.10), "M_Glut", 9, wobble=0.10)], 0.12, 40)
    bogen(0, 0.20, 0.66, 0.36, 0.30, 0.18, "M_Stein")
    bogen(0, 0.22, 0.72, 0.27, 0.28, 0.10, "M_Dunkel")
    puls("Maul", (0, 0.24, 0.75), [bogen(0, 0.24, 0.745, 0.20, 0.20, 0.08, "M_Glut")], 0.07, 40)
    box((0.16, 0.04, 0.26), (0, 0.225, 0.90 - 0.06), "M_Glut", 0.01, 1)
    leiter(0.62, 0.36, 0.2, 2.5, 55)
    rod(0.09, 0.96, (-0.72, 0.66, 0.10), "M_Metall", "y", 9, 0.02)
    rod(0.075, 0.34, (-0.60, 1.10, 0.05), "M_Metall", "x", 9, 0.02)
    korb(0.72, 0.18, 0.60, 0.16, "M_Kohle")
    for i in range(3):
        box((0.24, 0.08, 0.12), (-0.66, 0.24 + 0.085 * i, 0.66), "M_Metall", 0.02, 1, top=0.8)


def machine_factory():
    sockel(1.92, 1.70, 0.20)
    haus(1.62, 1.24, 1.86, B, 3.05, 0.18, "M_Ziegel", eck="M_Stein")
    tor(-0.22, 0.20, 0.64, 0.72, 0.86)
    for x in (-0.58, -0.22, 0.14):
        fenster(x, 1.54, 0.635, s=0.85)
    runde("Zahnrad", (0.52, 1.42, 0.70), zahnrad(0.52, 1.42, 0.70, 0.27, zaehne=11, m="M_Gelb"), "z", 120)
    runde("Zahnrad2", (0.54, 0.98, 0.70), zahnrad(0.54, 0.985, 0.70, 0.18, zaehne=8), "z", 80, -1)
    for x, h in ((-0.52, 3.85), (0.0, 3.55)):
        lathe([(0.17, 2.1), (0.13, h - 0.16), (0.17, h - 0.14), (0.17, h), (0.09, h), (0.08, h - 0.1), (0, h - 0.1)], (x, 0, -0.30), "M_Stein", 11, 0.012)
        lathe([(0.155, h - 0.5), (0.153, h - 0.42)], (x, 0, -0.30), "M_Rot", 11)
    seite(lambda: [fenster(q, 0.90, 0.83) for q in (-0.28, 0.28)])
    seite(lambda: rod(0.07, 1.10, (0, 1.40, 0.90 - 0.02), "M_Metall", "x", 8, 0.02))
    kiste(0.74, 0.18, 0.76 - 0.04, 0.24, -10)


def dynamite_workshop():
    sockel(1.76, 1.52, 0.20)
    def huette():
        haus(1.18, 0.90, 1.08, B, 2.10, 0.18, "M_Fels", 3, 6, 0.34)
        tuer(-0.20, 0.20, 0.47, 0.19, 0.34, "M_Rot")
        fenster(0.34, 0.80, 0.47, s=0.8)
    mit((-0.14, 0, -0.20), 0, huette)
    fass(0.62, 0.18, 0.10, 0.17, 0.40, "M_Rot")
    fass(0.66, 0.18, -0.34, 0.16, 0.38, "M_Rot")
    def stange(x, y, z):
        rod(0.045, 0.30, (x, y, z), "M_Rot", "x", 8, 0.01)
        rod(0.047, 0.05, (x, y, z), "M_Creme", "x", 8, 0)
        rod(0.008, 0.09, (x + 0.19, y + 0.02, z), "M_Sack", "x", 4, 0)
    kiste(0.24, 0.18, 0.54, 0.30)
    for y, z in ((0.50, 0.46), (0.50, 0.56), (0.50, 0.66), (0.58, 0.51), (0.58, 0.61)):
        stange(0.22, y, z)
    rod(0.03, 0.70, (-0.60, 0.52, 0.58), "M_Balken", "y", 6)
    t = [finish(mesh("Warn", [(-0.60 + a * k, 0.92 + b * k, 0.60 + d) for d in (0, 0.03) for a, b in ((-0.19, -0.13), (0.19, -0.13), (0, 0.20))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0.012, 1, m)
         for k, m in ((1.0, "M_Gelb"),)]
    t += [box((0.035, 0.13, 0.03), (-0.60, 0.95, 0.64), "M_Dunkel", 0.01, 1), ball(0.022, (-0.60, 0.845, 0.645), "M_Dunkel", n=6)]
    schwing("Warnschild", (-0.60, 0.80, 0.60), t, "z", 6)


def waterwheel():
    sockel(1.80, 1.50, 0.22)
    def huette():
        haus(1.02, 1.04, 1.32, B, 2.42, 0.20, "M_Wand", 4, 5, 0.30)
        tuer(-0.12, 0.22, 0.54, 0.19, 0.36)
        fenster(0.32, 1.08, 0.535, s=0.75)
    mit((-0.32, 0, -0.02), 0, huette)
    x = 0.62
    rad = [rod(0.07, 0.62, (x - 0.12, 1.06, 0), "M_Balken", "x", 9)]
    for i in range(12):
        a = 2 * math.pi * i / 12
        c, s = math.cos(a), math.sin(a)
        for q in (-0.13, 0.13):
            rad.append(box((0.055, 0.09, 0.44), (x + q, 1.06 + 0.80 * s, 0.80 * c), "M_Holz", 0.015, 1, rot=(-math.degrees(a) + 90, 0, 0)))
            if i % 2 == 0:
                rad.append(box((0.045, 0.055, 0.80), (x + q, 1.06 + 0.40 * s, 0.40 * c), "M_Balken", 0.012, 1, rot=(-math.degrees(a), 0, 0)))
        rad.append(box((0.28, 0.035, 0.22), (x, 1.06 + 0.84 * s, 0.84 * c), "M_Hellholz", 0.012, 1, rot=(-math.degrees(a), 0, 0)))
    runde("Rad", (x, 1.06, 0), rad, "x", 144)
    for s in (-1, 1):
        box((0.10, 0.28, 1.84), (x + s * 0.24, 0.14, 0), "M_Holz", 0.03)
    wasserflaeche(0.40, 1.82, x, 0.20, 0, "RinnWasser")


# ── Lager und Bauen ─────────────────────────────────────────────────────────

def storage_building():
    sockel(1.76, 1.52, 0.20)
    haus(1.40, 1.10, 1.24, L, 2.40, 0.18)
    tor(0, 0.20, 0.57, 0.74, 0.84)
    fenster(0.54, 1.02, 0.565, s=0.6)
    fenster(-0.54, 1.02, 0.565, s=0.6)
    seite(lambda: fenster(0, 0.92, 0.72))
    kiste(-0.66, 0.18, 0.58, 0.28, 8)
    kiste(-0.64, 0.44, 0.58, 0.20, -14)
    fass(0.68, 0.18, 0.58, 0.15, 0.36)
    sack(0.44, 0.18, 0.74 - 0.04, 0.12)


def storage_adv():
    sockel(1.86, 1.66, 0.20)
    haus(1.56, 1.24, 1.40, L, 2.78, 0.18, spalten=8)
    tor(-0.20, 0.20, 0.64, 0.88, 0.94)
    fenster(0.54, 0.98, 0.635, "M_DachLager")
    seite(lambda: [fenster(q, 1.02, 0.80) for q in (-0.28, 0.28)])
    # Gaube mit Ladebalken
    def gaube():
        box((0.42, 0.44, 0.44), (0, 1.96, 0.42), "M_Wand", 0.03)
        box((0.26, 0.28, 0.06), (0, 1.94, 0.65), "M_Holz", 0.02, 1)
        mit((0, 0, 0.44), 90, lambda: roof(L, 0.64, 0.32, 2.10, 2.42, 2, spalten=3))
    mit((-0.20, 0, 0), 0, gaube)
    box((0.07, 0.07, 0.46), (-0.20, 2.24, 0.86), "M_Balken", 0.02, 1)
    t = [rod(0.012, 0.50, (-0.20, 1.98, 1.02 - 0.04), "M_Sack", "y", 5, 0)] + kiste(-0.20, 1.50, 0.98, 0.22)
    schieb("Last", (-0.20, 1.5, 0.98), t, [(0, (0, 0, 0)), (60, (0, -0.55, 0)), (84, (0, -0.55, 0)), (144, (0, 0, 0))])
    kiste(0.52, 0.18, 0.76 - 0.03, 0.28, -8)
    kiste(0.54, 0.44, 0.73, 0.20, 12)
    fass(-0.82, 0.16, 0.70, 0.13, 0.32)


def large_storage():
    sockel(1.92, 1.72, 0.20)
    haus(1.64, 1.30, 1.58, L, 3.05, 0.18, "M_Holz", spalten=8)
    tor(0, 0.20, 0.67, 1.00, 1.04, "M_Hellholz")
    for x in (-0.64, 0.64):
        fenster(x, 1.30, 0.665, s=0.65)
    box((0.42, 0.42, 0.10), (0, 1.52, 0.66), "M_Balken", 0.03)
    box((0.32, 0.32, 0.10), (0, 1.52, 0.685), "M_Dunkel", 0.02, 1)
    seite(lambda: [fenster(q, 1.0, 0.84, "M_DachLager") for q in (-0.30, 0.30)])
    kiste(-0.74, 0.18, 0.74, 0.28, 6)
    kiste(-0.72, 0.44, 0.74, 0.22, -10)
    schieb("Kiste", (0.72, 0.18, 0.76), kiste(0.72, 0.18, 0.76, 0.26, -6), [(0, (0, 0, 0)), (14, (0, 0.09, 0)), (28, (0, 0, 0)), (120, (0, 0, 0))])


def warehouse():
    sockel(1.92, 1.72, 0.20)
    haus(1.62, 1.28, 2.06, L, 3.32, 0.18, "M_Ziegel", spalten=8, eck="M_Stein")
    box((1.76, 0.11, 1.42), (0, 1.28, 0), "M_Stein", 0.035)
    tor(0, 0.20, 0.66, 0.84, 0.86, "M_Holz")
    for x in (-0.60, 0.60):
        fenster(x, 0.82, 0.655, "M_DachLager", s=0.85)
        fenster(x, 1.72, 0.655, "M_DachLager", s=0.85)
    box((0.42, 0.52, 0.08), (0, 1.68, 0.665), "M_Balken", 0.03)
    box((0.32, 0.44, 0.08), (0, 1.67, 0.69), "M_Holz", 0.02, 1)
    seite(lambda: [fenster(q, h, 0.825) for q in (-0.28, 0.28) for h in (0.82, 1.72)])
    box((0.08, 0.08, 0.40), (0, 2.08, 0.84), "M_Balken", 0.02, 1)
    t = [rod(0.012, 0.44, (0, 1.86, 0.98), "M_Sack", "y", 5, 0)] + kiste(0, 1.42, 0.98, 0.22)
    schieb("Last", (0, 1.42, 0.98), t, [(0, (0, 0, 0)), (70, (0, -0.72, 0)), (90, (0, -0.72, 0)), (160, (0, 0, 0))])
    fass(-0.76, 0.18, 0.76, 0.14, 0.34)
    kiste(0.74, 0.18, 0.74, 0.28, 10)


def last_balken(x, y, z):
    return [box((0.44, 0.08, 0.12), (x, y + q, z), "M_Hellholz", 0.02, 1) for q in (0, 0.085)] + [box((0.05, 0.19, 0.14), (x, y + 0.045, z), "M_Sack", 0.01, 1)]


def construction_yard_1():
    sockel(1.80, 1.60, 0.16)
    mit((-0.32, 0, -0.26), 0, lambda: unterstand(0.92, 0.78, 1.12, L, 1.98, 0.16, "M_Holz", 3, 5))
    werkbank(-0.32, -0.30, 0.14, 0.68)
    kran(0.50, -0.20, 0.14, 1.72, 0.30, last_balken, "Kran", 35)
    bretter(-0.48, 0.16, 0.48, 4, 0.62)
    for i in range(4):
        box((0.24, 0.13, 0.14), (0.24 + 0.25 * (i % 2) + 0.06 * (i // 2), 0.22 + 0.13 * (i // 2), 0.56), "M_Ziegel", 0.02, 1)
    kiste(0.72, 0.14, 0.24, 0.22, 15)


def geruest(b, t, h, y0=0.16):
    for sx in (-1, 0, 1):
        for sz in (0, 1):
            rod(0.035, h, (sx * b / 2, y0 + h / 2, t + sz * 0.30), "M_Hellholz", "y", 6, 0)
    for y in (0.42, 0.92):
        box((b + 0.16, 0.05, 0.36), (0, y0 + h * y, t + 0.15), "M_Holz", 0.015, 1)


def construction_yard_2():
    sockel(1.90, 1.70, 0.18)
    def halle():
        haus(1.10, 1.00, 1.46, L, 2.62, 0.16, rows=4, spalten=6, ueber=0.32)
        tor(0, 0.18, 0.52, 0.60, 0.80)
        fenster(0, 1.36, 0.515, s=0.75)
    mit((-0.32, 0, -0.24), 0, halle)
    kran(0.60, 0.02, 0.16, 2.20, 0.28, last_balken, "Kran", 30)
    bretter(-0.52, 0.18, 0.62, 4, 0.60)
    for i in range(6):
        box((0.24, 0.13, 0.14), (0.10 + 0.25 * (i % 3) + 0.06 * (i // 3), 0.24 + 0.13 * (i // 3), 0.68), "M_Ziegel", 0.02, 1)


def construction_yard_1_adv():
    sockel(1.90, 1.70, 0.18)
    mit((-0.30, 0, -0.26), 0, lambda: unterstand(1.10, 0.92, 1.50, L, 2.50, 0.18, "M_Holz", 4, 6))
    mit((0, 0, -0.26), 0, lambda: mit((-0.30, 0, 0), 0, lambda: werkzeugwand(-0.36, 0.86, 0.8)))
    werkbank(-0.30, -0.18, 0.16, 0.80)
    kran(0.60, -0.10, 0.16, 2.06, 0.28, last_balken, "Kran", 35)
    bretter(-0.56, 0.18, 0.58, 5, 0.60)
    stamm(0.18, 0.27, 0.56, 0.56, 0.09)
    stamm(0.18, 0.27, 0.75, 0.56, 0.09)
    stamm(0.18, 0.43, 0.655, 0.56, 0.09)
    kiste(0.74, 0.16, 0.56, 0.26, 12)


def engineers_guild():
    sockel(1.84, 1.60, 0.24)
    haus(1.50, 1.18, 1.76, L, 3.05, 0.22)
    box((1.62, 0.11, 1.30), (0, 1.20, 0), "M_Balken", 0.035)
    tuer(-0.30, 0.24, 0.62, 0.20, 0.38, "M_Blau")
    fenster(0.36, 0.78, 0.615, "M_Blau")
    fenster(-0.44, 1.62, 0.615, s=0.9)
    seite(lambda: [fenster(0, 0.82, 0.775), fenster(0, 1.62, 0.775)])
    for n, x, y, r, z, s in (("Z1", 0.12, 1.66, 0.20, 9, 1), ("Z2", 0.44, 1.72, 0.14, 7, -1), ("Z3", 0.40, 1.44, 0.11, 6, 1)):
        runde(n, (x, y, 0.68), zahnrad(x, y, 0.68, r, zaehne=z, m="M_Gelb" if n == "Z1" else "M_Metall"), "z", round(480 * r), s)
    schlot(0.50, -0.28, 2.2, 3.30, 0.25)
    laterne(-0.72, 0.98, 0.72, 0.84, 0.9)
    kiste(0.70, 0.20, 0.70, 0.24, -12)


def construction_office():
    sockel(1.86, 1.64, 0.22)
    haus(1.52, 1.20, 1.74, L, 2.86, 0.20)
    box((1.64, 0.11, 1.32), (0, 1.18, 0), "M_Balken", 0.035)
    tuer(0, 0.22, 0.63, 0.21, 0.40, "M_DachLager")
    for x in (-0.50, 0.50):
        fenster(x, 0.76, 0.625, "M_DachLager", True)
        fenster(x, 1.58, 0.625, "M_DachLager")
    t = [box((0.36, 0.42, 0.03), (0, 1.58, 0.68), "M_Blau", 0.012, 1), box((0.22, 0.02, 0.02), (0, 1.50, 0.70), "M_Creme", 0, 1), box((0.02, 0.18, 0.02), (-0.10, 1.59, 0.70), "M_Creme", 0, 1), box((0.02, 0.18, 0.02), (0.10, 1.59, 0.70), "M_Creme", 0, 1),
         box((0.26, 0.02, 0.02), (0, 1.68, 0.70), "M_Creme", 0, 1)]
    schwing("Plan", (0, 1.80, 0.68), t, "x", 5)
    box((0.52, 0.46, 0.52), (0, 2.96, 0), "M_Wand", 0.05)
    for s in (0, 90, 180, 270):
        mit((0, 0, 0), s, lambda: fenster(0, 3.0, 0.25, s=0.7))
    zeltdach(0.76, 0.76, 3.20, 0.50, L)
    fahne(0.0, 3.60, 0, 0.42, "M_Blau", 0.75)
    seite(lambda: fenster(0, 0.80, 0.785))


def dam():
    box((1.98, 1.20, 0.62), (0, 0.60, 0), "M_Stein", 0.06, 2, top=0.99, teilen=2)
    for x in (-0.98 + 0.13, -0.28, 0.28, 0.98 - 0.13):
        box((0.22, 1.42, 0.80), (x, 0.71, 0), "M_Stein", 0.06)
    for i, x in enumerate((-0.56, 0.0, 0.56)):
        t = [box((0.36, 0.78, 0.07), (x, 0.62, 0.36), "M_Holz", 0.025)] + [box((0.38, 0.06, 0.04), (x, y, 0.405), "M_Dunkel", 0.012, 1) for y in (0.38, 0.84)]
        dreh("Klappe%d" % i, (x, 1.02, 0.36), t, "x", [(0, 0), (30 + 12 * i, -14), (70 + 10 * i, -14), (144, 0)])
    box((1.98, 0.09, 0.86), (0, 1.46, 0), "M_Hellholz", 0.03)
    for x in (-0.86, -0.29, 0.29, 0.86):
        box((0.07, 0.34, 0.07), (x, 1.66, -0.38), "M_Balken", 0.02, 1)
    box((1.96, 0.07, 0.07), (0, 1.80, -0.38), "M_Balken", 0.02, 1)


def dam_adv():
    box((1.98, 1.40, 0.72), (0, 0.70, 0), "M_Stein", 0.06, 2, top=0.99, teilen=2)
    for s in (-1, 1):
        box((0.40, 1.86, 0.98), (s * 0.78, 0.93, 0), "M_Stein", 0.07)
        mit((s * 0.78, 0, 0), 90, lambda: roof(B, 1.10, 0.27, 1.92, 2.20, 2, spalten=5))
    schieb("Tor", (0, 0.7, 0.42), [box((0.98, 1.10, 0.09), (0, 0.62, 0.42), "M_Holz", 0.03)] + [box((1.0, 0.08, 0.05), (0, y, 0.48), "M_Dunkel", 0.015, 1) for y in (0.26, 0.62, 0.98)],
           [(0, (0, 0, 0)), (50, (0, 0.26, 0)), (100, (0, 0.26, 0)), (150, (0, 0, 0))])
    box((1.20, 0.09, 0.60), (0, 1.46, -0.10), "M_Hellholz", 0.03)
    box((1.18, 0.14, 0.14), (0, 1.90, 0.30), "M_Balken", 0.04)
    t = [rod(0.24, 0.05, (0, 1.90, 0.42), "M_Rot", "z", 14, 0.012), rod(0.18, 0.055, (0, 1.90, 0.42), "M_Dunkel", "z", 14, 0.01)]
    t += [box((0.44, 0.04, 0.065), (0, 1.90, 0.42), "M_Rot", 0.01, 1, rot=(0, 0, a)) for a in (0, 60, 120)]
    dreh("Rad", (0, 1.90, 0.42), t, "z", [(0, 0), (25, 120), (50, 240), (100, 240), (125, 120), (150, 0)])


# ── Reisen, Verwaltung, Wissen ──────────────────────────────────────────────

def station():
    box((1.60, 0.22, 1.50), (0, 0.11, 0), "M_Stein", 0.06, 3)
    box((1.54, 0.06, 0.52), (0, 0.24, 0.46), "M_Hellholz", 0.02)
    def h():
        haus(0.92, 0.66, 0.92, V, 1.72, 0.20, rows=3, spalten=5, ueber=0.24)
        tuer(-0.18, 0.24, 0.35, 0.14, 0.32, "M_Blau")
        fenster(0.24, 0.72, 0.35, s=0.7)
    mit((-0.22, 0, -0.30), 0, h)
    rod(0.035, 1.16, (0.56, 0.82, -0.02), "M_Balken", "y", 7)
    t = [rod(0.17, 0.09, (0.56, 1.36, -0.02), "M_Dunkel", "z", 14, 0.015), rod(0.135, 0.10, (0.56, 1.36, -0.02), "M_Creme", "z", 14, 0.008)]
    runde("Zeiger", (0.56, 1.36, 0.045), [box((0.02, 0.11, 0.012), (0.56, 1.405, 0.045), "M_Dunkel", 0, 1)], "z", 192, -1)
    box((0.07, 0.02, 0.012), (0.59, 1.36, 0.04), "M_Dunkel", 0, 1)
    for s in (-1, 1):                                                   # Bank und Schild
        box((0.05, 0.16, 0.18), (-0.30 + s * 0.20, 0.34, 0.36), "M_Dunkel", 0.012, 1)
    box((0.54, 0.05, 0.20), (-0.30, 0.44, 0.36), "M_Holz", 0.015, 1)
    box((0.54, 0.14, 0.04), (-0.30, 0.55, 0.28), "M_Holz", 0.015, 1)
    laterne(0.66, 0.96, 0.62, 0.72, 0.9)
    kiste(0.42, 0.26, 0.32, 0.20, 15, "M_Rot")
    kiste(0.40, 0.44, 0.32, 0.15, -12, "M_Gelb")


def depot():
    box((1.60, 0.16, 1.56), (0, 0.08, 0), "M_Stein", 0.06, 3)
    def h():
        haus(1.26, 1.18, 1.26, V, 2.22, 0.14, rows=3, spalten=6, ueber=0.22)
    mit((0, 0, -0.06), 90, h)
    bogen(0, 0.16, 0.56, 0.42, 0.52, 0.12, "M_Balken")
    bogen(0, 0.16, 0.59, 0.36, 0.50, 0.10, "M_Dunkel")
    for s in (-1, 1):
        t = [box((0.34, 0.72, 0.05), (s * 0.56, 0.55, 0.72), "M_Holz", 0.02), box((0.36, 0.05, 0.03), (s * 0.56, 0.36, 0.755), "M_Balken", 0.01, 1), box((0.36, 0.05, 0.03), (s * 0.56, 0.74, 0.755), "M_Balken", 0.01, 1)]
        dreh("Tor%s" % ("R" if s > 0 else "L"), (s * 0.40, 0.55, 0.68), t, "y", [(0, 0), (40, s * 22), (100, s * 22), (144, 0)])
        box((0.045, 0.05, 0.96), (s * 0.17, 0.19, 0.30), "M_Metall", 0.012, 1)
    for i in range(3):
        box((0.52, 0.04, 0.09), (0, 0.165, 0.34 + 0.18 * i), "M_Balken", 0.012, 1)
    rod(0.17, 0.05, (0, 1.42, 0.60), "M_Creme", "z", 14, 0.012)
    runde("Rad", (0, 1.42, 0.65), zahnrad(0, 1.42, 0.65, 0.12, zaehne=8, m="M_Blau", dicke=0.04), "z", 144)
    laterne(0.70, 0.98, 0.70, 0.82, 0.8)


def district_gate():
    box((1.96, 0.14, 1.00), (0, 0.07, 0), "M_Stein", 0.05, 3)
    for s in (-1, 1):
        x = s * 0.70
        box((0.50, 2.10, 0.62), (x, 1.16, 0), "M_Stein", 0.06, 2, top=0.94, teilen=1)
        box((0.58, 0.13, 0.70), (x, 2.20, 0), "M_Balken", 0.04)
        zeltdach(0.72, 0.84, 2.30, 0.62, V, x)
        mit((x, 0, 0), 0, lambda: fenster(0, 1.72, 0.29, s=0.75))
        t = [box((0.24, 0.62, 0.025), (x, 1.10, 0.36), "M_Blau", 0.01, 1), ball(0.07, (x, 1.16, 0.375), "M_Gelb", 0.9, 8)]
        box((0.32, 0.04, 0.05), (x, 1.43, 0.36), "M_Balken", 0.012, 1)
        schwing("Fahne%s" % ("R" if s > 0 else "L"), (x, 1.42, 0.36), t, "x", 5)
        f = [box((0.42, 1.22, 0.08), (s * 0.225, 0.78, 0.06), "M_Holz", 0.025)] + [box((0.42, 0.07, 0.04), (s * 0.225, y, 0.12), "M_Dunkel", 0.012, 1) for y in (0.42, 1.12)]
        dreh("Tor%s" % ("R" if s > 0 else "L"), (s * 0.44, 0.78, 0.06), f, "y", [(0, 0), (40, s * 62), (120, s * 62), (160, 0)])
    box((1.00, 0.20, 0.34), (0, 1.86, 0), "M_Balken", 0.05)
    mit((0, 0, 0), 0, lambda: roof(V, 1.02, 0.34, 1.96, 2.24, 2, spalten=4))
    laterne(0, 1.48, 0.12, s=0.9)


def zelt(x, z, b, l, h, grad, m, streif):
    def f():
        for s in (-1, 1):
            w = math.degrees(math.atan2(h, b / 2))
            k = math.hypot(h, b / 2)
            for i in range(4):
                box((k + 0.05, 0.04, l / 4 + 0.004), (s * b / 4, h / 2, -l / 2 + l * (i + 0.5) / 4), m if i % 2 else streif, 0.012, 1, rot=(0, 0, -s * w))
        rod(0.03, l + 0.22, (0, h + 0.02, 0), "M_Balken", "z", 7)
        for e in (-1, 1):
            rod(0.03, h, (0, h / 2, e * l / 2), "M_Balken", "y", 7)
        finish(mesh("Rueck", [(a, y, -l / 2 + 0.05 + d) for d in (0, 0.02) for a, y in ((-b / 2 + 0.05, 0), (b / 2 - 0.05, 0), (0, h - 0.06))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0, 1, m)
        box((b * 0.4, 0.08, l * 0.7), (0, 0.05, 0), "M_Rot", 0.03)
        box((b * 0.34, 0.07, 0.14), (0, 0.11, -l * 0.25), "M_Creme", 0.03)
    mit((x, 0.10, z), grad, f)


def expedition_camp():
    box((1.84, 0.12, 1.70), (0, 0.06, 0), "M_Erde", 0.05)
    zelt(-0.34, -0.26, 1.04, 0.98, 0.94, 25, "M_Creme", "M_Blau")
    feuer(0.40, 0.11, 0.36, 1.05)
    # Fernrohr auf Dreibein
    for a in (0, 120, 240):
        mit((0.62, 0, -0.44), a, lambda: box((0.04, 0.62, 0.04), (0.11, 0.40, 0), "M_Balken", 0.01, 1, rot=(0, 0, 18)))
    t = [lathe([(0.075, -0.24), (0.07, 0.0), (0.055, 0.02), (0.05, 0.26)], (0.62, 0.76, -0.44), "M_Gelb", 10, 0.008, rot=(65, 0, 0)), lathe([(0.062, -0.255), (0, -0.25)], (0.62, 0.76, -0.44), "M_Glas", 10, rot=(65, 0, 0))]
    schwing("Fernrohr", (0.62, 0.74, -0.44), t, "y", 35, 192)
    kiste(-0.62, 0.10, 0.52, 0.28, 14)
    sack(-0.26, 0.10, 0.62, 0.13)
    fahne(0.80, 0.08, 0.04, 1.30, "M_Blau", 0.9)


def observatory():
    """Erkundungsstation: hoelzerner Ausguck mit Fernrohr."""
    sockel(1.56, 1.56, 0.18)
    for a in (-1, 1):
        for b in (-1, 1):
            box((0.14, 1.74, 0.14), (a * 0.46, 1.00, b * 0.46), "M_Balken", 0.04, rot=(-b * 4, 0, a * 4))
    for gr in (0, 90, 180, 270):
        def kreuz():
            for s in (-1, 1):
                box((1.10, 0.065, 0.05), (0, 0.98, 0.50), "M_Holz", 0.018, 1, rot=(0, 0, s * 40))
            box((1.34, 0.07, 0.05), (0, 2.22, 0.66), "M_Holz", 0.02, 1)
            for x in (-0.62, -0.2, 0.2, 0.62):
                box((0.06, 0.34, 0.06), (x, 2.08, 0.66), "M_Hellholz", 0.015, 1)
        mit((0, 0, 0), gr, kreuz)
    box((1.46, 0.12, 1.46), (0, 1.90, 0), "M_Hellholz", 0.035)
    for a in (-1, 1):
        for b in (-1, 1):
            rod(0.045, 0.92, (a * 0.56, 2.40, b * 0.56), "M_Balken", "y", 7)
    zeltdach(1.52, 1.52, 2.88, 0.72, V)
    rod(0.04, 0.34, (0, 2.12, 0.20), "M_Balken", "y", 7)
    t = [lathe([(0.10, -0.38), (0.09, 0.0), (0.07, 0.02), (0.06, 0.34)], (0, 2.36, 0.24), "M_Gelb", 10, 0.01, rot=(72, 0, 0))]
    schwing("Fernrohr", (0, 2.36, 0.20), t, "y", 40, 192)
    leiter(0.24, 0.72, 0.18, 1.92)
    fahne(0, 3.58, 0, 0.42, "M_Rot", 0.75)
    kiste(-0.46, 0.16, 0.58, 0.26, 10)


def research_hut():
    lathe([(0.92, 0), (0.94, 0.10), (0.86, 0.20), (0, 0.20)], (0, 0, 0), "M_Stein", 16)
    lathe([(0.70, 0.16), (0.68, 1.00), (0.66, 2.24), (0, 2.24)], (0, 0, 0), "M_Wand", 16)
    for y, r in ((0.22, 0.73), (1.26, 0.71), (2.20, 0.74)):
        lathe([(r, y), (r + 0.02, y + 0.06), (r, y + 0.12)], (0, 0, 0), "M_Balken", 16)
    tuer(0, 0.20, 0.68, 0.20, 0.40, "M_Blau")
    for a, y in ((-52, 0.86), (52, 0.86), (0, 1.76), (70, 1.76), (-70, 1.76)):
        mit((0, 0, 0), a, lambda: fenster(0, y, 0.665, s=0.85))
    n = 14                                                              # Kuppel mit Spalt
    prof = [(0.74 * math.cos(math.pi / 2 * i / 6), 2.30 + 0.74 * math.sin(math.pi / 2 * i / 6)) for i in range(7)]
    prof[-1] = (0, prof[-1][1])
    k = [lathe(prof, (0, 0, 0), V, n)]
    for gr in range(8, 80, 12):                                         # Spalt folgt der Rundung
        a = math.radians(gr)
        y, z = 2.30 + 0.735 * math.sin(a), 0.735 * math.cos(a)
        k.append(box((0.24, 0.05, 0.17), (0, y, z), "M_Dunkel", 0.01, 1, rot=(90 - gr, 0, 0)))
        k += [box((0.05, 0.08, 0.17), (s * 0.14, y, z), "M_Gelb", 0.012, 1, rot=(90 - gr, 0, 0)) for s in (-1, 1)]
    k += [lathe([(0.075, 0.55), (0.08, 0.95), (0.105, 0.97), (0.115, 1.22), (0.09, 1.22), (0, 1.18)], (0, 2.30, 0), "M_Gelb", 12, 0.008, rot=(50, 0, 0)),
          lathe([(0.112, 1.02), (0.114, 1.07)], (0, 2.30, 0), "M_Balken", 12, rot=(50, 0, 0))]
    schwing("Kuppel", (0, 2.3, 0), k, "y", 35, 240)
    for i, m in enumerate(("M_Rot", "M_Blau", "M_Gelb")):               # Buecherstapel
        box((0.24, 0.06, 0.18), (0.62, 0.19 + 0.062 * i, 0.60), m, 0.015, 1, rot=(0, 14 * i, 0))
    busch(-0.66, 0.08, 0.60, 0.15)


def statue():
    sockel(1.60, 1.40, 0.18)
    box((1.24, 0.20, 1.04), (0, 0.26, 0), "M_Stein", 0.05)
    box((0.98, 0.92, 0.78), (0, 0.80, 0), "M_Stein", 0.06, 2, top=0.92, teilen=1)
    box((1.16, 0.15, 0.94), (0, 1.30, 0), "M_Stein", 0.05)
    box((0.46, 0.26, 0.05), (0, 0.84, 0.39), "M_Gelb", 0.02)
    # das Frettchen selbst als Steinfigur
    vs, fs = huelle(koerper_abstand, (-0.125, -0.385, -0.012), (0.125, 0.375, 0.380), 0.0085)
    me = bpy.data.meshes.new("Figur")
    me.from_pydata([tuple(v) for v in vs], [], fs)
    ob = bpy.data.objects.new("Figur", me)
    bpy.context.collection.objects.link(ob)
    md = ob.modifiers.new("d", "DECIMATE")
    md.ratio = 0.30
    ob.matrix_world = Matrix.Translation(g((0, 1.37, 0))) @ Matrix.Rotation(math.radians(28), 4, "Z") @ Matrix.Scale(2.75, 4) @ Matrix.Translation((0, -0.02, 0))
    bpy.context.view_layer.update()
    finish(ob, 0, 1, "M_Stein", ton=1.0)
    m = Matrix(ob.matrix_world)
    for s in (-1, 1):
        o = ball(0.05, (0, 0, 0), "M_Dunkel", n=8)
        o.matrix_world = Matrix.Translation(m @ Vector((s * 0.046, -0.308, 0.266)))
    o = ball(0.055, (0, 0, 0), "M_Dunkel", 0.8, 8)
    o.matrix_world = Matrix.Translation(m @ Vector((0, -0.362, 0.244)))
    for x in (-0.62, 0.62):
        busch(x, 0.14, 0.52, 0.15, punkte="M_Bluete")


# ── Gestalten ───────────────────────────────────────────────────────────────

def blume(x, y, z, h, m, name):
    t = [rod(0.022, h, (x, y + h / 2, z), "M_Blatt", "y", 6, 0), ball(0.055, (x, y + h + 0.01, z), "M_Gelb", 0.8, 8)]
    for i in range(6):
        a = math.pi * i / 3
        t.append(ball(0.062, (x + 0.088 * math.cos(a), y + h, z + 0.088 * math.sin(a)), m, 0.45, 7))
    t += [lathe([(0, 0), (0.045, 0.07), (0, 0.17)], (x + s * 0.02, y + 0.02, z), "M_Blatt", 5, rot=(0, 0, -s * 40)) for s in (-1, 1)]
    if name:
        schwing(name, (x, y, z), t, "z", 6, 96)


def deco_flowers():
    lathe([(0.72, 0), (0.76, 0.10), (0.74, 0.20), (0.62, 0.20), (0.60, 0.14), (0, 0.14)], (0, 0, 0), "M_Stein", 14, 0.015)
    lathe([(0.62, 0.12), (0.50, 0.19), (0, 0.22)], (0, 0, 0), "M_Erde", 14)
    for i, (x, z, h, m) in enumerate(((0, 0, 0.40, "M_Rot"), (-0.30, 0.18, 0.28, "M_Bluete"), (0.30, 0.20, 0.30, "M_Creme"), (0.04, 0.40, 0.20, "M_Blau"), (-0.26, -0.28, 0.32, "M_Creme"), (0.28, -0.26, 0.34, "M_Bluete"))):
        blume(x, 0.17, z, h, m, "Blume%d" % i)


def deco_mushroom():
    lathe([(0.74, 0), (0.72, 0.09), (0.55, 0.15), (0, 0.17)], (0, 0, 0), "M_Busch", 13, wobble=0.04)
    for i, (x, z, s, m) in enumerate(((-0.12, -0.08, 1.0, "M_Rot"), (0.34, 0.12, 0.66, "M_Glut"), (-0.42, 0.28, 0.52, "M_Rot"), (0.10, 0.42, 0.42, "M_Glut"))):
        t = [lathe([(0.10 * s, 0), (0.075 * s, 0.18 * s), (0.085 * s, 0.36 * s)], (x, 0.12, z), "M_Creme", 9),
             lathe([(0, 0.32 * s), (0.24 * s, 0.31 * s), (0.28 * s, 0.36 * s), (0.24 * s, 0.48 * s), (0.13 * s, 0.57 * s), (0, 0.60 * s)], (x, 0.12, z), m, 12)]
        for a, r, h in ((0.5, 0.21, 0.51), (2.1, 0.23, 0.47), (3.6, 0.20, 0.52), (5.0, 0.23, 0.48), (1.2, 0.06, 0.595)):
            t.append(ball(0.034 * s, (x + r * s * math.cos(a), 0.12 + h * s, z + r * s * math.sin(a)), "M_Creme", 0.8, 6))
        schwing("Pilz%d" % i, (x, 0.12, z), t, "z", 4, 96 + 12 * i)


def deco_lantern():
    lathe([(0.24, 0), (0.25, 0.07), (0.18, 0.13), (0.10, 0.17), (0, 0.17)], (0, 0, 0), "M_Stein", 11)
    rod(0.055, 0.86, (0, 0.56, 0), "M_Balken", "y", 8)
    box((0.34, 0.06, 0.06), (0.10, 0.98, 0), "M_Balken", 0.018, 1)
    box((0.22, 0.045, 0.045), (0.08, 0.89, 0), "M_Balken", 0.012, 1, rot=(0, 0, 45))
    schwing("Kopf", (0.22, 0.98, 0), [rod(0.012, 0.08, (0.22, 0.93, 0), "M_Dunkel", "y", 5, 0)] + laterne(0.22, 0.50, 0, s=1.35), "z", 8)
    for a in (0.4, 2.4, 4.4):
        ball(0.045, (0.22 * math.cos(a), 0.12, 0.22 * math.sin(a)), ("M_Bluete", "M_Creme", "M_Gelb")[int(a) // 2], n=7)


def deco_stones():
    lathe([(0.80, 0), (0.78, 0.05), (0, 0.07)], (0, 0, 0), "M_Busch", 15, wobble=0.03)
    for i in range(7):
        a = 2 * math.pi * i / 7
        h = 0.40 + 0.16 * (i % 3)
        mit((0.56 * math.cos(a), 0.03, 0.56 * math.sin(a)), -math.degrees(a) + 90, lambda: box((0.24, h, 0.17), (0, h / 2, 0), "M_Fels", 0.06, 2, top=0.75, rot=(0, 0, random.uniform(-6, 6))))
    fels(0, 0.02, 0, 0.17)
    ball(0.055, (0, 0.24, 0), "M_Gelb", n=8)


def deco_bush():
    lathe([(0.24, 0), (0.33, 0.30), (0.37, 0.30), (0.37, 0.38), (0.28, 0.38), (0, 0.34)], (0, 0, 0), "M_Ton", 12, 0.012)
    rod(0.05, 0.26, (0, 0.46, 0), "Trunk4", "y", 7)
    schwing("Kugel", (0, 0.36, 0), busch(0, 0.44, 0, 0.36, punkte="M_Bluete"), "z", 2.5)


def bush():
    """Beerenbusch in der Landschaft; Rohhoehe wie frueher etwa 1.27."""
    busch(0, 0, 0, 0.78, "M_Busch", "M_Rot")


def rocks():
    fels(-0.12, 0, -0.06, 0.36, sq=0.95)
    fels(0.28, 0, 0.12, 0.23)
    fels(-0.10, 0, 0.34, 0.15)


def ore_rocks():
    fels(-0.10, 0, -0.06, 0.36, "M_FelsDunkel", 0.95)
    fels(0.28, 0, 0.14, 0.24, "M_FelsDunkel")
    for x, y, z, r in ((-0.29, 0.16, 0.13, 0.12), (0.03, 0.26, 0.17, 0.12), (-0.11, 0.46, -0.04, 0.11), (0.38, 0.16, 0.20, 0.10), (0.10, 0.12, -0.26, 0.12)):
        fels(x, y, z, r, "M_Erz", n=9)


ALLE = """house_adv nursery tavern bathhouse theater town_hall gathering_place graveyard
well_building water_tower water_pump aqueduct reservoir irrigation garden garden_adv farmhouse food_store cookhouse berry_gatherer
lumberjack forester hunter_hut quarry quarry_adv iron_mine coal_mine
workshop workshop_adv smelter blast_furnace machine_factory dynamite_workshop waterwheel
storage_building storage_adv large_storage warehouse construction_yard_1 construction_yard_1_adv construction_yard_2 engineers_guild construction_office dam dam_adv
station depot district_gate expedition_camp observatory research_hut statue
deco_flowers deco_mushroom deco_lantern deco_stones deco_bush bush rocks ore_rocks""".split()

if __name__ == "__main__":
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ALLE:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
        bpy.context.scene.render.fps = 24
        random.seed(name)
        AN = name.upper()
        globals()[name]()
        export(name, bool(bpy.data.actions))
