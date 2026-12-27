# Baut die zehn Accessoires (Frettchen-Ich und legendaere Frettchen) im Stil der Haeuser und Frettchen.
#   blender --background --python tools/gen_accessoires.py -- [crown top_hat ... | nichts = alle]
# Schreibt nach FK_3D/assets/accessories/. Alles ist direkt am Frettchen modelliert (gleicher Nullpunkt wie ferret.glb),
# darum gibt es in FerretAccessories.gd keine Versaetze. Koordinaten wie in Godot: x = rechts, y = oben, z = vorne.
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_modelle as gm  # noqa: E402

gm.PAL.update({"A_Gold": "FFC62E", "A_Rot": "D8432F", "A_RotDunkel": "9C2A24", "A_Blau": "3F74C4", "A_Lila": "6C4AA8", "A_LilaDunkel": "47307A",
               "A_Schwarz": "3A3040", "A_Creme": "FFF1D0", "A_Tuerkis": "2FA5AE", "A_Gruen": "6FAE3E", "A_Leder": "7A4228"})
gm.STRUKTUR.update({k: ("putz", 5.0) for k in ("A_Rot", "A_RotDunkel", "A_Blau", "A_Lila", "A_LilaDunkel", "A_Schwarz", "A_Creme", "A_Tuerkis")})
KOPF, KOPF_R = Vector((0, 0.262, 0.238)), Vector((0.096, 0.077, 0.084))          # wie in frettchen_teile()


def b2g(v):
    return (v[0], v[2], -v[1])


def g2b(v):
    return np.array([v[0], -v[2], v[1]])


def netz(name, vs, fs, material, ton=None, bevel=0.0):
    """vs in Godot-Achsen."""
    return gm.finish(gm.mesh(name, vs, fs), bevel, 1, material, 40.0, ton=ton)


def wulst(punkte, r, material, zu=True, n=8, flach=1.0, auf=None, ton=None):
    """Rohr entlang der Punkte. r = Radius oder Liste, flach = Dicke quer zur Richtung auf (Funktion Punkt -> aussen)."""
    p = [Vector(q) for q in punkte]
    l, vs, fs = len(p), [], []
    for i, q in enumerate(p):
        a, b = (p[i - 1], p[(i + 1) % l]) if zu else (p[max(i - 1, 0)], p[min(i + 1, l - 1)])
        t = (b - a).normalized()
        aus = (auf(q) if auf else Vector((0, 1, 0)))
        aus = (aus - t * aus.dot(t)).normalized()
        seit = t.cross(aus)
        rr = r[i] if isinstance(r, (list, tuple)) else r
        vs += [q + aus * math.cos(w) * rr * flach + seit * math.sin(w) * rr for w in [2 * math.pi * k / n for k in range(n)]]
    for i in range(l if zu else l - 1):
        j = (i + 1) % l
        fs += [(i * n + k, i * n + (k + 1) % n, j * n + (k + 1) % n, j * n + k) for k in range(n)]
    if not zu:
        fs += [tuple(range(n)), tuple(range((l - 1) * n, l * n))]
    return netz("Wulst", vs, fs, material, ton)


def kreis(m, r, n=20, u=(1, 0, 0), v=(0, 0, 1)):
    m, u, v = Vector(m), Vector(u).normalized(), Vector(v).normalized()
    return [m + u * r * math.cos(2 * math.pi * i / n) + v * r * math.sin(2 * math.pi * i / n) for i in range(n)]


def kugel(m, r, material, richtung=None, n=10):
    """Ellipsoid mit Halbachsen r; richtung = wohin die dritte Achse zeigt."""
    vs, fs, ringe = [], [], 6
    dreh = Vector((0, 0, 1)).rotation_difference(Vector(richtung).normalized()) if richtung is not None else None
    for i in range(ringe + 1):
        a = math.pi * i / ringe
        for k in range(1 if i in (0, ringe) else n):
            w = 2 * math.pi * k / n
            q = Vector((r[0] * math.sin(a) * math.cos(w), r[1] * math.sin(a) * math.sin(w), r[2] * math.cos(a)))
            vs.append(Vector(m) + (dreh @ q if dreh else q))
    ab = lambda i: 0 if i == 0 else 1 + (i - 1) * n
    for i in range(ringe):
        for k in range(n):
            j = (k + 1) % n
            if i == 0:
                fs.append((0, 1 + k, 1 + j))
            elif i == ringe - 1:
                fs.append((ab(i) + k, ab(ringe), ab(i) + j))
            else:
                fs.append((ab(i) + k, ab(i + 1) + k, ab(i + 1) + j, ab(i) + j))
    return netz("Kugel", vs, fs, material, 1.0)


def gesicht(x, y):
    """Punkt vorn auf dem Kopf und Richtung nach aussen (Godot-Achsen)."""
    t = np.linspace(-0.39, -0.20, 700)
    d = gm.koerper_abstand(np.stack([np.full(700, x), t, np.full(700, y)], 1))
    q = np.array([x, t[np.argmax(d < 0)], y])
    e = np.eye(3) * 0.003
    return Vector(b2g(q)), Vector(b2g(gm.koerper_abstand(q + e) - gm.koerper_abstand(q - e))).normalized()


def halsband(breite, dicke, material):
    vs, fs = gm.ring_am_koerper(gm.HALS, gm.HALS_ACHSE, breite, dicke)
    return netz("Band", [b2g(v) for v in vs], fs, material, 1.0)


def halslinie(ab, n=28):
    """Punkte rund um den Hals, ab = Abstand vom Fell."""
    vs, _ = gm.ring_am_koerper(gm.HALS, gm.HALS_ACHSE, 0.004, ab, n)
    return [Vector(b2g((vs[4 * i + 1] + vs[4 * i + 2]) / 2)) for i in range(n)]


def vom_hals(q):
    return Vector(q) - Vector(b2g(gm.HALS))


def platte(gitter, nz, nx, material, dicke, innen=None):
    """Stoffstueck aus (nz+1) x (nx+1) Punkten mit Dicke. gitter(q, x, tiefe) mit q = 0..1, x = -1..1."""
    vs = [gitter(i / nz, k / nx * 2 - 1, d) for d in (dicke, 0.0) for i in range(nz + 1) for k in range(nx + 1)]
    m = (nz + 1) * (nx + 1)
    fs = [(i * (nx + 1) + k, i * (nx + 1) + k + 1, (i + 1) * (nx + 1) + k + 1, (i + 1) * (nx + 1) + k) for i in range(nz) for k in range(nx)]
    rand = list(range(nx + 1)) + [i * (nx + 1) + nx for i in range(1, nz + 1)] + [nz * (nx + 1) + k for k in range(nx - 1, -1, -1)] + [i * (nx + 1) for i in range(nz - 1, 0, -1)]
    fs += [tuple(m + a for a in f[::-1]) for f in fs] + [(b, a, a + m, b + m) for a, b in zip(rand, rand[1:] + rand[:1])]
    return netz("Stoff", vs, fs, material, 1.0)


def kippen(grad_x, grad_z, um, ab=0):
    """Alles bisher Gebaute um einen Punkt kippen: nach hinten (x) und zur Seite (z)."""
    from mathutils import Matrix
    m = gm.g(um)
    dreh = Matrix.Translation(m) @ Matrix.Rotation(math.radians(grad_x), 4, "X") @ Matrix.Rotation(math.radians(grad_z), 4, "Y") @ Matrix.Translation(-m)
    for o in bpy.data.objects:
        o.matrix_world = dreh @ o.matrix_world


def crown():
    n, r, y0 = 40, 0.050, 0.324
    vs = []
    for d in (0.0, -0.007):                                             # fuenf runde Zacken, nach oben etwas weiter
        for h in (0, 1):
            for i in range(n):
                w = 2 * math.pi * i / n + math.pi / 2
                spitze = (0.5 + 0.5 * math.cos(5 * (w - math.pi / 2))) ** 1.3
                rr = r + d + 0.009 * h * (0.35 + 0.65 * spitze)
                vs.append((rr * math.cos(w), y0 + h * (0.022 + 0.034 * spitze), 0.234 + rr * math.sin(w)))
    ring = lambda a, b: [(a * n + i, a * n + (i + 1) % n, b * n + (i + 1) % n, b * n + i) for i in range(n)]
    netz("Krone", vs, ring(0, 1) + ring(1, 3) + ring(3, 2) + ring(2, 0), "A_Gold", 1.0)
    wulst(kreis((0, y0 + 0.004, 0.234), r + 0.002, 24), 0.0075, "A_Gold", ton=0.93)
    kugel((0, y0 + 0.010, 0.234), (r - 0.004, 0.010, r - 0.004), "A_Rot")                           # Futter
    for i in range(5):
        w = 2 * math.pi * i / 5 + math.pi / 2
        c, s = math.cos(w), math.sin(w)
        kugel(((r + 0.008) * c, y0 + 0.060, 0.234 + (r + 0.008) * s), (0.0085,) * 3, "A_Gold")
        kugel(((r + 0.007) * c, y0 + 0.023, 0.234 + (r + 0.007) * s), (0.0095, 0.0095, 0.0050), "A_Rot" if i % 2 == 0 else "A_Tuerkis", (c, 0, s))
    kippen(6, 0, (0, y0, 0.234))


def top_hat():
    m = (0, 0.334, 0.232)
    gm.lathe([(0.044, -0.001), (0.074, 0.001), (0.080, 0.007), (0.074, 0.009), (0.046, 0.010), (0.044, 0.020), (0.045, 0.060), (0.053, 0.092),
              (0.050, 0.098), (0.0, 0.099)], m, "A_Schwarz", 24, name="Hut")
    gm.lathe([(0.0470, 0.0095), (0.0490, 0.0115), (0.0490, 0.0290), (0.0465, 0.0310)], m, "A_Rot", 24, name="Band")
    gm.box((0.024, 0.024, 0.006), (0, m[1] + 0.0205, m[2] + 0.050), "A_Gold", 0.004, 1)
    gm.box((0.012, 0.012, 0.008), (0, m[1] + 0.0205, m[2] + 0.050), "A_Rot", 0.002, 1)
    kippen(7, 9, m)


def wizard_hat():
    m = Vector((0, 0.330, 0.230))
    prof = [(0.046, -0.001, 0), (0.078, 0.000, 0), (0.086, 0.006, 0), (0.078, 0.010, 0), (0.050, 0.012, 0), (0.046, 0.030, 0), (0.038, 0.060, -0.004),
            (0.028, 0.088, -0.014), (0.018, 0.110, -0.032), (0.010, 0.120, -0.054), (0.0, 0.119, -0.066)]
    n = 22
    def punkt(r, h, z, w):
        return m + Vector((r * math.cos(w), h + 0.0045 * math.sin(3 * w) * (r > 0.055), z + r * math.sin(w)))
    vs = [punkt(r, h, z, 2 * math.pi * i / n) for r, h, z in prof for i in range(n)]
    netz("Hut", vs, [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(len(prof) - 1) for i in range(n)], "A_Lila", 1.0)
    vs = [punkt(r, h, 0, 2 * math.pi * i / n) for r, h in ((0.0490, 0.0115), (0.0525, 0.0135), (0.0500, 0.0280), (0.0455, 0.0295)) for i in range(n)]
    netz("Band", vs, [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(3) for i in range(n)], "A_Gold", 1.0)
    for w, h, r, z, g_ in ((90, 0.050, 0.042, -0.003, 0.0125), (28, 0.066, 0.036, -0.007, 0.0085), (152, 0.044, 0.044, -0.002, 0.0090), (215, 0.066, 0.036, -0.007, 0.0100),
                           (330, 0.042, 0.044, -0.002, 0.0105)):
        a = math.radians(w)
        aus = Vector((math.cos(a), 0.32, math.sin(a))).normalized()
        stern(m + Vector((r * math.cos(a), h, z + r * math.sin(a))) + aus * 0.0005, aus, g_, "A_Gold")
    kippen(4, -5, m)


def stern(m, aus, gross, material, dick=0.004):
    u = Vector((0, 1, 0)).cross(aus).normalized()
    v = aus.cross(u)
    ecke = [(u * math.sin(math.pi * i / 5) + v * math.cos(math.pi * i / 5)) * gross * (1.0 if i % 2 == 0 else 0.50) for i in range(10)]
    vs = [m - aus * dick + e for e in ecke] + [m + aus * dick * 0.4 + e for e in ecke] + [m + aus * dick * 1.2]
    netz("Stern", vs, [(i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i) for i in range(10)] + [(10 + i, 10 + (i + 1) % 10, 20) for i in range(10)] + [tuple(range(10))], material, 1.0)


def bandana():
    kipp = math.radians(-13)
    def haut(pol, w, d):
        """Punkt auf dem Oberkopf, pol = Winkel vom Scheitel."""
        q = Vector((math.sin(pol) * math.cos(w), math.cos(pol), math.sin(pol) * math.sin(w)))
        q = Vector((q.x, q.y * math.cos(kipp) - q.z * math.sin(kipp), q.y * math.sin(kipp) + q.z * math.cos(kipp)))
        return KOPF + Vector([q[i] * (KOPF_R[i] + d) for i in range(3)])
    n, rand = 26, math.radians(67)
    stufen = [(rand, 0.001), (rand, 0.0090), (rand * 0.93, 0.0115), (rand * 0.86, 0.0085), (rand * 0.6, 0.0085), (rand * 0.3, 0.0080), (0.02, 0.0080)]
    vs = [haut(p, 2 * math.pi * i / n, d) for p, d in stufen for i in range(n)]
    netz("Tuch", vs, [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(len(stufen) - 1) for i in range(n)], "A_Rot", 1.0)
    for pol, w in ((50, 90), (47, 52), (47, 128), (24, 72), (22, 130), (42, 235), (45, 270), (42, 305), (16, 270)):
        q = haut(math.radians(pol), math.radians(w), 0.0085)
        a = q - KOPF
        kugel(q, (0.0070, 0.0070, 0.0022), "A_Creme", (a.x / KOPF_R.x ** 2, a.y / KOPF_R.y ** 2, a.z / KOPF_R.z ** 2), 8)
    k = haut(rand, -math.pi / 2, 0.012)                                 # Knoten hinten mit zwei Zipfeln
    kugel(k, (0.013, 0.011, 0.010), "A_Rot")
    for s in (-1, 1):
        a = k + Vector((s * 0.004, 0, -0.004))
        platte(lambda q, x, d, s=s, a=a: a + Vector((s * 0.036 * q + x * 0.011 * (0.5 + q) * 0.8, -0.034 * q - x * s * 0.006, -0.020 * q - d + 0.004 * math.sin(q * 5))), 4, 2, "A_Rot", 0.005)


def bowtie():
    halsband(0.014, 0.0075, "A_RotDunkel")
    m = Vector(b2g(gm.brust(0, 0.136, 0.012)))
    for s in (-1, 1):                                                   # zwei bauchige Schleifenhaelften
        vs, n, l = [], 10, 7
        for i in range(l):
            q = i / (l - 1)
            h, d = 0.007 + 0.021 * math.sin(q * 1.75) ** 1.1, 0.0060 + 0.0060 * math.sin(q * math.pi * 0.9)
            for k in range(n):
                w = 2 * math.pi * k / n
                falte = 1 - 0.14 * (abs(math.sin(w)) < 0.4)
                vs.append(m + Vector((s * (0.004 + 0.046 * q), h * math.sin(w), d * math.cos(w) * falte - 0.012 * q * q)))
        netz("Schleife", vs, [(i * n + k, i * n + (k + 1) % n, i * n + n + (k + 1) % n, i * n + n + k) for i in range(l - 1) for k in range(n)]
             + [tuple(range(n)), tuple(range((l - 1) * n, l * n))], "A_Rot", 1.0)
        for x, y in ((0.026, 0.008), (0.036, -0.008)):
            kugel(m + Vector((s * x, y, 0.0085 - 9 * (x - 0.01) ** 2 * 0.6)), (0.0042, 0.0042, 0.0024), "A_Creme", (s * 0.15, 0, 1), 8)
    kugel(m + Vector((0, 0, 0.003)), (0.0095, 0.0115, 0.0100), "A_RotDunkel")


def scarf():
    p = halslinie(0.010, 30)
    farben = ("A_Rot", "A_Creme")
    n = len(p)
    for i in range(10):                                                 # dicker Strickschal mit Streifen
        st = [p[(i * 3 + k) % n] for k in range(4)]
        wulst(st, [0.0205 + 0.0018 * (k in (1, 2)) for k in range(4)], farben[i % 2], False, 10, 0.72, vom_hals, 1.0)
    for k, (x0, lang, vor) in enumerate(((0.026, 0.080, 0.012), (0.040, 0.060, 0.007))):           # zwei Enden auf der Brust
        def g_(q, x, d, x0=x0, lang=lang, vor=vor, a=0.0, b=1.0):
            q = a + (b - a) * q
            v = gm.brust(min(x0 + x * 0.0145 + 0.008 * q, 0.062), 0.146 - lang * q, vor - 0.004 + d)
            return Vector(b2g(v))
        teile = 5 if k == 0 else 4
        for t in range(teile):
            platte(lambda q, x, d, t=t, g_=g_, teile=teile: g_(q, x, d, a=t / teile, b=(t + 1) / teile), 2, 3, farben[(t + k) % 2], 0.009)
        for x in (-0.75, -0.25, 0.25, 0.75):                            # Fransen
            a = g_(1.0, x, 0.005)
            wulst([a + Vector((0, 0.002, 0)), a + Vector((x * 0.002, -0.006, 0.001)), a + Vector((x * 0.003, -0.013, 0.000))], [0.0030, 0.0032, 0.0018], farben[(teile + k) % 2], False, 6,
                  1.0, lambda q: Vector((0, 0, 1)), 1.0)


def medal():
    halsband(0.018, 0.0080, "A_Blau")
    unten = Vector(b2g(gm.brust(0, 0.096, 0.012)))
    for s in (-1, 1):                                                   # Band laeuft vorn zusammen
        platte(lambda q, x, d, s=s: Vector(b2g(gm.brust(s * 0.026 * (1 - q) + x * 0.0085, 0.152 - 0.044 * q, 0.004 + d + (0.002 if s > 0 else 0)))), 4, 2, "A_Blau", 0.005)
    aus = Vector((0, 0.10, 1)).normalized()
    u, v = Vector((1, 0, 0)), aus.cross(Vector((1, 0, 0)))
    n = 24
    prof = [(0.0, -0.005), (0.0225, -0.005), (0.0255, -0.001), (0.0245, 0.004), (0.0200, 0.0050), (0.0185, 0.0028), (0.0, 0.0028)]
    vs = [unten + (u * math.cos(2 * math.pi * i / n) + v * math.sin(2 * math.pi * i / n)) * max(r, 0.0004) + aus * h for r, h in prof for i in range(n)]
    netz("Scheibe", vs, [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(len(prof) - 1) for i in range(n)], "A_Gold", 1.0)
    stern(unten + aus * 0.0045, aus, 0.0155, "A_Creme", 0.0025)


def monocle():
    q, aus = gesicht(0.046, 0.266)
    u = Vector((0, 1, 0)).cross(aus).normalized()
    v = aus.cross(u)
    m = q + aus * 0.0135
    ring = kreis(m, 0.0285, 28, u, v)
    wulst(ring, 0.0046, "A_Gold", auf=lambda p: p - m, ton=1.0)
    n = 20
    vs = [m + (u * math.cos(2 * math.pi * i / n) + v * math.sin(2 * math.pi * i / n)) * 0.0275 for i in range(n)] + [m + aus * 0.004]
    netz("Glas", vs, [(i, (i + 1) % n, n) for i in range(n)], "M_Glas", 1.0)
    kugel(m + u * 0.0330 - v * 0.004, (0.0052,) * 3, "A_Gold")
    a, b = m + u * 0.0340 - v * 0.006, Vector((0.100, 0.196, 0.176))    # Kette bis hinter die Backe
    for i in range(9):
        t = i / 8
        p = a.lerp(b, t) + Vector((0.016 * math.sin(math.pi * t), -0.020 * math.sin(math.pi * t), 0.006 * math.sin(math.pi * t)))
        kugel(p, (0.0036,) * 3, "A_Gold", n=6)


def eyepatch():
    q, aus = gesicht(-0.046, 0.266)
    u = Vector((0, 1, 0)).cross(aus).normalized()
    v = aus.cross(u)
    m = q + aus * 0.0125
    n, vs = 20, []
    for r, h in ((0.0300, -0.010), (0.0315, -0.003), (0.0285, 0.0035), (0.0170, 0.0085), (0.0004, 0.0100)):
        for i in range(n):
            w = 2 * math.pi * i / n
            y = math.sin(w) * r * (1.10 if math.sin(w) < 0 else 0.92)
            vs.append(m + u * math.cos(w) * r + v * y + aus * h)
    netz("Klappe", vs, [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(4) for i in range(n)], "A_Schwarz", 1.0)
    wulst([m + u * math.cos(2 * math.pi * i / 20) * 0.0262 + v * math.sin(2 * math.pi * i / 20) * 0.0262 * (1.10 if i > 10 else 0.92) + aus * 0.0040 for i in range(20)], 0.0018, "A_Leder",
          n=5, auf=lambda p: aus)                                       # Naht
    a = (m - KOPF).normalized()                                         # Band schraeg um den Kopf, ueber dem anderen Auge
    b = Vector((0.70, 0.66, 0.28))
    b = (b - a * a.dot(b)).normalized()
    pkt = []
    for i in range(36):
        w = 2 * math.pi * i / 36
        r = a * math.cos(w) + b * math.sin(w)
        c = g2b(KOPF)
        rr = g2b(r)
        t = np.linspace(0.03, 0.16, 260)
        d = gm.frettchen_teile(c + t[:, None] * rr)["Head"]
        pkt.append(KOPF + r * (float(t[np.argmax(d > 0)]) + 0.0015))
    wulst(pkt, 0.0060, "A_Schwarz", n=6, flach=0.45, auf=lambda p: p - KOPF, ton=1.0)


def cape():
    halsband(0.018, 0.0110, "A_Gold")
    def g_(q, x, d, extra=0.0):
        """q = Hals..Hinterteil, x = links..rechts; folgt dem Ruecken und faellt nach hinten weiter aus."""
        w = x * math.radians(66 + 28 * min(1, q * 1.6))
        y = -0.136 + 0.264 * q
        ri = np.array([math.sin(w), 0, math.cos(w)])
        a = max(float(gm.oberflaeche(np.array([[0, y + k, 0.140]]), ri[None])[0]) for k in ((-0.018, 0.0, 0.018) if q > 0.2 else (0.0, 0.012)))
        falte = 0.0045 * q * math.cos(x * 4.5 * math.pi)
        return Vector(b2g(np.array([0, y + 0.012 * q * math.cos(x * 4.5 * math.pi), 0.140]) + ri * (a + 0.0065 + 0.010 * q + falte + d + extra)))
    platte(lambda q, x, d: g_(q, x, d), 12, 22, "A_Rot", 0.0060)
    wulst([g_(1.0, k / 11 - 1, 0.003) for k in range(23)], 0.0062, "A_Gold", False, 6, 1.0, lambda q: Vector((0, 0, -1)), 1.0)      # Saum
    for s in (-1, 1):
        wulst([g_(k / 10, s, 0.003) for k in range(11)], 0.0050, "A_Gold", False, 6, 1.0, lambda q: Vector((0, 1, 0)), 1.0)
    kragen = [g_(0.0, k / 8 - 1, 0.004) for k in range(17)]
    wulst(kragen, [0.006] + [0.0125] * 15 + [0.006], "A_RotDunkel", False, 8, 0.8, lambda q: Vector((0, 1, 0)), 1.0)
    m = Vector(b2g(gm.brust(0, 0.138, 0.010)))
    kugel(m, (0.0150, 0.0150, 0.0075), "A_Gold", (0, 0.1, 1), 14)
    kugel(m + Vector((0, 0, 0.0050)), (0.0085, 0.0085, 0.0050), "A_Tuerkis", (0, 0.1, 1), 10)


ALLE = ("crown", "top_hat", "wizard_hat", "bandana", "bowtie", "scarf", "medal", "monocle", "eyepatch", "cape")

if __name__ == "__main__":
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ALLE:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(name)
        globals()[name]()
        gm.ecken_schatten(0.60, 0.05, 32, 0.002)
        gm.join_static()
        print("[M] %s dreiecke=%d" % (name, sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)))
        gm.write("accessories/" + name, False, "NLA_TRACKS")
