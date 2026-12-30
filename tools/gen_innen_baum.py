# Baut das Innere des grossen Frettchenbaums (v16.51): fuenf Etagen im hohlen Stamm, dazu Rampen, Aufzugschacht und Nebenraeume.
#   blender --background --python tools/gen_innen_baum.py
# Alles steckt in einer Datei: Jede Etage haengt an einem Knoten "Etage_<k>", ihre Anker enden auf _E<k>. Das Spiel zeigt nur die Etagen bis zur Stufe
# des Baums (rendering/BaumRaum.gd). Die Rampe von k nach k + 1 gehoert zur Etage k + 1, sonst fuehrte sie auf der obersten Etage gegen die Decke.
# Winkel: 0 = Tuer (vorn, +z), 90 = rechts (+x), im Kreis herum. y = 0 ist der Boden der jeweiligen Etage.
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_modelle as gm  # noqa: E402
import klein  # noqa: E402
import gen_innen as gi  # noqa: E402
import gen_innen_dorf as gd  # noqa: E402
import gen_gebaeude as gb  # noqa: E402
import gen_innen_eisen as ge  # noqa: E402
import gen_innen_abschluss as ga  # noqa: E402
import gen_baum  # noqa: E402,F401  bringt Gold, Kupfer, Messing in die Palette
from gen_baum import rohr  # noqa: E402
from gen_innen import anker, bank, becher, bild, gross, hocker, innenfenster, kol, teppich, bogen_punkte  # noqa: E402
from gen_innen_siedler import blumentopf, buch, glas, regal  # noqa: E402
from gen_innen_dorf import aktenstapel, schreibtisch, standuhr  # noqa: E402
from gen_innen_abschluss import bett, globus, lok, sessel, zwischen  # noqa: E402
from gen_gebaeude import busch, fass, feuer, kiste, korb, laterne, runde, sack, schwing, zahnrad  # noqa: E402
from gen_modelle import ball, finish, g, lathe, mesh, rod  # noqa: E402

box = ga.box
R, RI, H = 7.2, 5.72, 4.6                                              # Wand, Innenkante der Rampe, Etagenhoehe
STEIG = math.degrees(math.atan2(H, math.radians(160) * 6.45))
LIFT = 30


_tiefe = 0


def netz(name, verts, faces):
    """Wie gen_modelle.mesh(), aber ohne Umschalten in den Bearbeitungsmodus: Bei so vielen Teilen dauerte der Bau sonst eine Viertelstunde"""
    me = bpy.data.meshes.new(name)
    me.from_pydata([g(v) for v in verts], [], faces)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


for _m in [m for n, m in list(sys.modules.items()) if n.startswith("gen_")]:
    if hasattr(_m, "mesh"):
        _m.mesh = netz
mesh = netz


def fuge():
    """Alle losen Teile zu einem Netz verbinden, damit die Szene klein und der Bau schnell bleibt"""
    obs = [o for o in bpy.data.objects if o.type == "MESH" and o.parent is None and not o.animation_data]
    if len(obs) < 2:
        return
    bpy.context.view_layer.update()
    for o in bpy.data.objects:
        o.select_set(o in obs)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    obs[0].select_set(False)


def ort(a, r, y=0.0):
    w = math.radians(a)
    return (r * math.sin(w), y, r * math.cos(w))


def stelle(pos, grad, f):
    """Wie gross(), aber Anker bleiben eigenstaendig und wandern mit"""
    global _tiefe
    vor = set(bpy.data.objects)
    _tiefe += 1
    f()
    _tiefe -= 1
    bpy.context.view_layer.update()
    m = Matrix.Translation(g(pos)) @ Matrix.Rotation(math.radians(grad), 4, "Z")
    halter = None
    for o in [o for o in bpy.data.objects if o not in vor and o.parent is None]:
        if o.type == "MESH" or o.name.split("_")[0] in ("Kol", "Licht", "Feuer", "Arbeit", "Kamera", "Platz", "Gast", "Ort", "Kristall"):
            o.matrix_world = m @ o.matrix_world
            continue
        if halter is None:
            halter = bpy.data.objects.new("Gruppe", None)
            bpy.context.collection.objects.link(halter)
            halter.matrix_world = m
        o.parent = halter
    bpy.context.view_layer.update()
    if _tiefe == 0 and sum(o.type == "MESH" and o.parent is None for o in bpy.data.objects) > 60:
        fuge()


def etage(k, f):
    vor = set(bpy.data.objects)
    f()
    fuge()
    klein.unsichtbares_weg(huelle=k == 1)                               # weiter oben sieht man auch die Unterseite des Bodens
    gm.ecken_schatten(0.60, 1.1, 26, 0.02, [o for o in bpy.data.objects if o.type == "MESH" and o not in vor])
    bpy.context.view_layer.update()
    print("[M] Etage", k)
    e = bpy.data.objects.new("Etage_%d" % k, None)
    bpy.context.collection.objects.link(e)
    e.location = g((0, (k - 1) * H, 0))
    for o in [o for o in bpy.data.objects if o not in vor and o is not e and o.parent is None]:
        if o.type != "MESH" and o.name.split("_")[0] in ("Kol", "Licht", "Feuer", "Arbeit", "Kamera", "Platz", "Gast", "Ort", "Kristall"):
            o.location.z += (k - 1) * H
            o.name = "%s_E%d" % (o.name, k)
        elif o.name != "Tuer":
            if o.name.startswith("Weg_"):
                o.name = "%s_E%d" % (o.name, k)
            o.parent = e


def kreis(a):
    return a % 360


def im_bogen(a, von, bis):
    return kreis(a - von) < kreis(bis - von) if bis - von < 360 else True


# ── Huelle ──────────────────────────────────────────────────────────────────

def wand(offen, m, sockel, oben=H, fuss=1.05, rippe="M_Balken"):
    """Runde Wand aus Bohlen. offen = Winkel der Durchgaenge (je 20 Grad breit)"""
    for i in range(36):
        a = 5 + 10 * i
        if any(im_bogen(a, o - 10, o + 10) for o in offen):
            continue
        def stueck():
            for q in range(2):
                box((0.655, oben + 0.02, 0.24), (-0.32 + 0.64 * q, oben / 2, 0.12 + random.uniform(0, 0.05)), m[(i + q) % len(m)], 0.03, 1, teilen=2)
            if sockel:
                box((1.27, fuss, 0.08), (0, fuss / 2, -0.03), sockel, 0.02, 1)
                box((1.29, 0.09, 0.13), (0, fuss + 0.03, -0.04), rippe, 0.02, 1)
            kol((0, oben / 2, 0.15), (1.40, oben, 0.34))
        stelle(ort(a, R), a, stueck)
        if i % 3 == 0:
            stelle(ort(a - 5, R), a - 5, lambda: lathe([(0.24, 0), (0.17, 0.5), (0.13, oben * 0.6), (0.17, oben - 0.35), (0.30, oben)], (0, 0, 0.02), rippe, 9, 0.0, wobble=0.10))


def tor(b, h, r, ha, m, rahmen, d=0.34):
    """Rundbogen in der Wand, Blick nach +z in die Halle, Durchgang entlang z"""
    for s in (-1, 1):
        box((b / 2 - r, h, d), (s * (b / 2 + r) / 2, h / 2, -d / 2), m, 0, 1, teilen=2)
        kol((s * (b / 2 + r) / 2, h / 2, -d / 2), (b / 2 - r, h, d))
    p = bogen_punkte(r, ha)[1:-1]
    n, k_ = len(p), 5
    vs = [(x, y + (h - y) * k / k_, q) for q in (0, -d) for k in range(k_ + 1) for x, y in p]
    o = n * (k_ + 1)
    fs = [(i, i + 1, o + i + 1, o + i) for i in range(n - 1)]
    for k in range(k_):
        for i in range(n - 1):
            a = k * n + i
            fs += [(a, a + n, a + n + 1, a + 1), (o + a, o + a + 1, o + a + n + 1, o + a + n)]
    finish(mesh("Bogen", vs, fs), 0.0, 1, m)
    kol((0, (h + ha + r) / 2, -d / 2), (2 * r, h - ha - r, d))
    q = bogen_punkte(r + 0.06, ha, 14)
    rohr([(x, y, 0.03) for x, y in q], 0.10, rahmen)


def nische(b, t, h, m, boden, decke="M_Holz"):
    """Nebenraum hinter einem Tor, -z zeigt hinein"""
    z = -0.34 - t / 2
    box((b + 0.4, h + 0.2, 0.2), (0, h / 2, -0.34 - t - 0.1), m, 0, 1, teilen=2)
    kol((0, h / 2, -0.34 - t - 0.1), (b + 0.4, h, 0.2))
    for s in (-1, 1):
        box((0.2, h + 0.2, t + 0.1), (s * (b / 2 + 0.1), h / 2, z), m, 0, 1, teilen=2)
        kol((s * (b / 2 + 0.1), h / 2, z), (0.2, h, t + 0.1))
        for q in (0.12, 0.88):
            rod(0.09, h, (s * (b / 2 - 0.02), h / 2, -0.34 - t * q), "M_Balken", "y", 9, 0)
    for i in range(5):
        box((b + 0.1, 0.10, t / 5 - 0.012), (0, -0.05, -0.34 - t * (i + 0.5) / 5), boden, 0.012, 1)
        box((b + 0.1, 0.10, t / 5 - 0.01), (0, h + 0.03, -0.34 - t * (i + 0.5) / 5), decke, 0.01, 1)
    box((2.4, 0.10, 0.60), (0, -0.05, -0.12), boden, 0.012, 1)
    kol((0, -0.15, -t / 2), (b + 0.4, 0.3, t + 1.2))


def scheibe(m, m2, loch=None):
    """Boden einer Etage: Dielen innen, strahlenfoermige Bohlen am Rand. loch = (von, bis) laesst den Rand fuer die Rampe offen"""
    n = 24
    for i in range(n):
        z = -RI + 2 * RI * (i + 0.5) / n
        l = 2 * math.sqrt(max(0.05, RI * RI - z * z))
        t = 2 if l > 5 else 1
        for q in range(t):
            box((l / t - 0.012, 0.28, 2 * RI / n - 0.012), (-l / 2 + l * (q + 0.5) / t, -0.14 + random.uniform(-0.004, 0.003), z), m, 0.012, 1, teilen=1)
    for i in range(6):
        kol((0, -0.15, 0), (2 * RI, 0.3, 2 * RI * math.tan(math.radians(15))), i * 30)
    for i in range(72):
        a = 2.5 + 5 * i
        if loch and im_bogen(a, *loch):
            continue
        stelle(ort(a, (RI + R) / 2 - 0.02), a, lambda: box((0.625, 0.28, R - RI + 0.16), (0, -0.14 + random.uniform(-0.004, 0.003), 0.02), m2, 0.012, 1))
        if i % 2 == 0:
            stelle(ort(a + 2.5, (RI + R) / 2), a + 2.5, lambda: kol((0, -0.15, 0), (1.34, 0.3, R - RI + 0.5)))
    for i in range(36):                                                 # Ringbalken verdeckt die Naht
        stelle(ort(10 * i + 5, RI), 10 * i + 5, lambda: box((1.02, 0.34, 0.16), (0, -0.165, 0), "M_Balken", 0.02, 1))


def gelaender(a0, a1, r, y0, y1, m="M_Hellholz", pf="M_Balken"):
    n = max(1, round(abs(a1 - a0) / 8))
    p = []
    for i in range(n + 1):
        q = i / n
        a, y = a0 + (a1 - a0) * q, y0 + (y1 - y0) * q
        x, _, z = ort(a, r)
        rod(0.045, 0.72, (x, y + 0.36, z), pf, "y", 7, 0)
        ball(0.065, (x, y + 0.76, z), m, 0.9, 8)
        p.append((x, y + 0.66, z))
    rohr(p, 0.040, m)
    rohr([(x, y - 0.30, z) for x, y, z in p], 0.025, m)
    neig = math.degrees(math.atan2(y1 - y0, math.radians(abs(a1 - a0)) * r)) * (1 if a1 > a0 else -1)
    for i in range(n):
        q = (i + 0.5) / n
        a = a0 + (a1 - a0) * q
        schraeg(ort(a, r, y0 + (y1 - y0) * q + 0.5), a, neig, (math.radians(abs(a1 - a0)) / n * r + 0.08, 1.0, 0.12))


def schraeg(pos, a, neig, groesse):
    """Kollisionskasten, um a gedreht und entlang der Rampe geneigt"""
    gi._kol += 1
    e = anker("Kol_%d" % gi._kol, pos, 0, groesse)
    e.rotation_mode = "QUATERNION"
    e.rotation_quaternion = (Matrix.Rotation(math.radians(a), 4, "Z") @ Matrix.Rotation(-math.radians(neig), 4, "Y")).to_quaternion()


def rampe(s, m="M_Diele", sockel="M_Holz"):
    """Von der Etage darunter (y = -H) an der Wand entlang herauf, 160 Grad weit"""
    n = 40
    for i in range(n):
        a = s + 160 * (i + 0.5) / n
        y = -H + H * (i + 0.5) / n
        stelle(ort(a, 6.45, y), a, lambda: (box((0.50, 0.09, 1.50), (0, -0.045, 0), m, 0.012, 1, rot=(0, 0, STEIG)), box((0.10, 0.16, 1.46), (0, -0.16, 0), "M_Balken", 0.02, 1)))
        if y < -H + 1.9 and i > 0:                                      # Verkleidung, wo man nicht mehr darunter durchpasst
            stelle(ort(a, RI + 0.03, -H), a, lambda: box((0.42, y + H - 0.05, 0.07), (0, (y + H - 0.05) / 2, 0), sockel, 0.012, 1))
    for i in range(16):
        a = s + 10 * (i + 0.5)
        y = -H + H * (i + 0.5) / 16
        schraeg(ort(a, 6.45, y - 0.15), a, STEIG, (1.32, 0.30, 1.62))
        if y < -H + 1.9:
            stelle(ort(a, RI + 0.10, -H), a, lambda: kol((0, (y + H) / 2 - 0.12, 0), (1.05, max(0.05, y + H - 0.24), 0.2)))
    gelaender(s + 4, s + 157, RI, -H + H * 4 / 160, -H + H * 157 / 160)
    for i in range(4):                                                  # Stuetzen unter dem oberen Teil
        a = s + 66 + 24 * i
        y = -H + H * (a - s) / 160 - 0.2
        zwischen(0.09, ort(a, R, y - 0.95), ort(a, RI + 0.2, y), "M_Balken")


def loch_rand(s):
    """Gelaender um die Oeffnung, durch die die Rampe heraufkommt"""
    gelaender(s + 94, s + 146, RI, 0, 0)
    x0, x1 = ort(s + 93, RI), ort(s + 93, R - 0.1)
    for q in (0.0, 0.5, 1.0):
        x, z = x0[0] + (x1[0] - x0[0]) * q, x0[2] + (x1[2] - x0[2]) * q
        rod(0.045, 0.72, (x, 0.36, z), "M_Balken", "y", 7, 0)
    for y in (0.36, 0.66):
        zwischen(0.036, (x0[0], y, x0[2]), (x1[0], y, x1[2]), "M_Hellholz")
    stelle(ort(s + 93, (RI + R) / 2), s + 93, lambda: kol((0, 0.5, 0), (0.12, 1.0, R - RI)))


def deckenbalken(m="M_Balken", y=H - 0.42):
    for i in range(12):
        a = 30 * i + 15
        zwischen(0.10, ort(a, 1.0, y), ort(a, R, y), m)
        zwischen(0.075, ort(a, R - 0.05, y - 0.9), ort(a, R - 0.95, y), m)
    lathe([(0.95, y - 0.14), (1.12, y - 0.10), (1.12, y + 0.14), (0.95, y + 0.14)], (0, 0, 0), m, 20)


def lampe(name, x, z, y, art="laterne", s=2.0, laenge=0.9):
    gi.haengelampe(x, y, z, laenge, name, s)


def reif(r, y, dicke, m, n=48):
    """Schmaler Ring. lathe() schliesst offene Formen mit einer Platte, dafuer taugt es nicht."""
    rohr([ort(360 * i / n, r, y) for i in range(n + 1)], dicke, m, 7)


def fenster(a, y=1.95, f=None):
    stelle(ort(a, R - 0.04), a + 180, f or (lambda: innenfenster(y, 0.95, 1.05)))


def an(a, f, r=R - 0.10):
    """Moebel an die Wand, Blick in die Halle"""
    stelle(ort(a, r), a + 180, f)


def lift(k):
    """Schacht hinter der Wand, die Kabine faehrt darin"""
    def f():
        tor(2.5, H, 0.72, 1.05, "M_Holz", "M_Messing" if k > 3 else "M_Balken")
        for s in (-1, 1):
            box((0.15, H, 1.9), (s * 1.0, H / 2, -1.3), "M_FelsDunkel", 0, 1, teilen=2)
        box((2.2, H, 0.15), (0, H / 2, -2.2), "M_FelsDunkel", 0, 1, teilen=2)
        for s in (-1, 1):
            rod(0.05, H, (s * 0.80, H / 2, -2.05), "M_Metall", "y", 8, 0)
        kol((0, 1.0, -0.30), (1.6, 2.0, 0.2))
        box((1.5, 0.10, 0.34), (0, -0.05, -0.17), "M_Diele", 0.01, 1)
        anker("Ort_AUFZUG", (0, 0, 0.75))
        box((0.20, 0.30, 0.05), (1.02, 1.0, 0.03), "M_Messing", 0.015)
        for i in range(5):
            ball(0.018, (1.02, 0.90 + 0.05 * i, 0.06), "M_Glut" if i == k - 1 else "M_Creme", n=7)
    stelle(ort(LIFT, R), LIFT + 180, f)
    def zu():
        for i in range(5):
            box((0.30, 1.72 - 0.10 * abs(i - 2), 0.05), (-0.58 + 0.29 * i, 0.86 - 0.05 * abs(i - 2), -0.10), ("M_Hellholz", "M_Holz")[i % 2], 0.015, 1, rot=(0, 0, random.uniform(-2, 2)))
        for y in (0.45, 1.15):
            box((1.44, 0.13, 0.05), (0, y, -0.05), "M_Balken", 0.015, 1, rot=(0, 0, 4 if y < 1 else -5))
    benannt("Zu_%d" % k, lambda: stelle(ort(LIFT, R), LIFT + 180, zu))


def benannt(name, f):
    global _tiefe
    vor = set(bpy.data.objects)
    _tiefe += 1
    f()
    _tiefe -= 1
    bpy.context.view_layer.update()
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    for o in [o for o in bpy.data.objects if o not in vor and o is not e and o.parent is None]:
        o.parent = e


def kabine():
    def f():
        box((1.7, 0.10, 1.5), (0, -0.05, -1.2), "M_Diele", 0.02, 1)
        box((1.7, 0.10, 1.5), (0, 2.05, -1.2), "M_Messing", 0.03, 1)
        for s in (-1, 1):
            for z in (-0.5, -1.9):
                rod(0.045, 2.0, (s * 0.80, 1.0, z), "M_Messing", "y", 9, 0)
            for i in range(5):
                rod(0.018, 1.4, (s * 0.82, 0.75, -0.75 - 0.23 * i), "M_Messing", "y", 6, 0)
            rod(0.035, 1.4, (s * 0.82, 0.80, -1.2), "M_Rot", "z", 8, 0)
        box((1.6, 1.1, 0.05), (0, 0.55, -1.88), "M_Rot", 0.02, 1)
        rod(0.03, 6.0, (0, 5.1, -1.2), "M_Dunkel", "y", 6, 0)
        ball(0.10, (0, 1.90, -1.2), "M_Fenster", 0.8, 10)
    benannt("Kabine", lambda: stelle(ort(LIFT, R), LIFT + 180, f))


# ── Die fuenf Etagen ────────────────────────────────────────────────────────

def wurzel(a, r0, h):
    """Wurzel, die von der Wand in den Raum greift"""
    p = [ort(a + 3 * math.sin(q * 5), R + 0.1 - r0 * q, h * (1 - q) ** 1.6 + 0.04) for q in [i / 7 for i in range(8)]]
    rohr(p, [0.30 * (1 - i / 9) for i in range(8)], "M_Balken", 10)


def wurzelhalle():
    """Siedlerzeit: Feuer, Schlafmulden, Vorratskammer"""
    for i in range(6):
        kol((0, -0.5, 0), (2 * R + 0.6, 1.0, 2 * R * math.tan(math.radians(15)) + 0.2), i * 30)
    kol((0, -0.5, R + 0.8), (3.0, 1.0, 2.4))
    lathe([(R + 0.5, -0.12), (R + 0.5, 0.0), (0, 0.0)], (0, 0, 0), "M_Erde", 36)
    box((1.6, 0.10, 1.2), (0, -0.055, R + 0.3), "M_Diele", 0.01, 1)
    for i in range(46):                                                 # Trittsteine und Wurzelholz im Lehm
        a, r = random.uniform(0, 360), math.sqrt(random.uniform(0.5, 44))
        x, _, z = ort(a, r)
        lathe([(random.uniform(0.18, 0.42), 0.0), (0.16, 0.022), (0, 0.024)], (x, 0, z), "M_Platte", 9, wobble=0.15)
    wand((0, LIFT, 240, 300), ("M_Holz", "M_Balken", "M_Holz"), None)
    z = R * math.cos(math.radians(10))
    gi.wand_mit_tuer(2.55, H, z, 0.3, "M_Holz")
    for a, r0, h in ((198, 1.8, 1.5), (222, 1.5, 1.2), (322, 1.4, 1.2), (345, 1.2, 1.0)):
        wurzel(a, r0, h)
        stelle(ort(a, R - r0 * 0.3), a, lambda: kol((0, 0.3, 0), (0.4, 0.6, r0 * 0.6)))
    deckenbalken()
    # Grosses Feuer hinter dem Ratsstumpf, Sitzstaemme darum
    fz = -3.1
    feuer(0, 0.0, fz, 2.3, True, "Lager")
    kol((0, 0.4, fz), (1.5, 0.8, 1.5))
    anker("Feuer_Lager", (0, 0.75, fz))
    anker("Licht_Lager", (0, 2.6, fz + 0.4))
    for a in (100, 260, 215, 145):
        x, z = 1.95 * math.sin(math.radians(a)), fz + 1.95 * math.cos(math.radians(a))
        gross((x, 0, z), a, lambda: (rod(0.20, 1.3, (0, 0.20, 0), "M_Balken", "x", 11, 0.02), rod(0.17, 1.32, (0, 0.20, 0), "M_Hellholz", "x", 11, 0.01)), 1.0)
        kol((x, 0.2, z), (1.3, 0.4, 0.4), a)
    for i, (a, art) in enumerate(((100, "Idle"), (260, "Eat"))):
        x, z = 2.55 * math.sin(math.radians(a)), fz + 2.55 * math.cos(math.radians(a))
        anker("Gast_%s_1%d" % (art, i), (x, 0, z), a + 180)
    # Ratsstumpf: hier wird auf Stufe 1 gestempelt
    lathe([(0.95, 0), (0.70, 0.12), (0.62, 0.40), (0.66, 0.50), (0.66, 0.52)], (-0.55, 0, -0.35), "M_Balken", 15, wobble=0.05)
    lathe([(0.95, 0), (0.70, 0.12), (0.62, 0.40), (0.66, 0.50), (0.66, 0.52)], (0.55, 0, -0.35), "M_Balken", 15, wobble=0.05)
    box((2.3, 0.08, 0.92), (0, 0.51, -0.35), "M_Hellholz", 0.04, 2, teilen=2)
    kol((0, 0.28, -0.35), (2.3, 0.56, 0.92))
    rod(0.55, 0.50, (0, 0.26, -1.72), "M_Balken", "y", 14, 0.03)          # Baumstumpf fuer den, der ein Anliegen hat
    rod(0.49, 0.51, (0, 0.262, -1.72), "M_Hellholz", "y", 14, 0.01)
    kol((0, 0.26, -1.72), (1.0, 0.52, 1.0))
    gd.arbeit("STAMP", 0, 0.555, -0.35, (0, 1.02, 1.50))
    gd.weg("STAMP", lambda: gross((0, 0.555, -0.35), 0, schreibtisch, 1.0))
    # Schlafmulden und Vorraete in den Nebenraeumen
    def mulden():
        tor(2.5, H, 0.80, 1.05, "M_Holz", "M_Balken")
        nische(3.6, 3.0, 2.3, "M_Holz", "M_Diele")
        for i, (x, z_, m) in enumerate(((-1.05, -1.2, "M_Rot"), (1.05, -1.2, "M_Blau"), (-1.05, -2.6, "M_Gelb"), (1.05, -2.6, "M_DachWerk"))):
            lathe([(0.60, 0), (0.66, 0.10), (0.60, 0.20), (0.46, 0.14), (0, 0.10)], (x, 0, z_), "M_Heu", 15, wobble=0.05)
            lathe([(0.44, 0.13), (0.42, 0.19), (0, 0.17)], (x, 0, z_), m, 14)
            kol((x, 0.1, z_), (1.0, 0.2, 1.0))
        anker("Gast_Sleep_12", (-1.05, 0.12, -1.2), 60)
        anker("Gast_Sleep_13", (1.05, 0.12, -2.6), -40)
        laterne(0, 1.55, -2.9, s=1.8)
        anker("Licht_Mulden", (0, 1.6, -2.0))
    stelle(ort(240, R * math.cos(math.radians(10))), 240 + 180, mulden)
    def vorrat():
        tor(2.5, H, 0.80, 1.05, "M_Holz", "M_Balken")
        nische(3.0, 2.4, 2.3, "M_Holz", "M_Diele")
        gross((0, 0, -2.72), 0, lambda: regal(2.6, 1.6, 3, glas, 0.36), 1.0)
        kol((0, 0.8, -2.55), (2.7, 1.6, 0.4))
        for x, z_, f in ((-1.1, -0.9, lambda x, z_: fass(x, 0, z_, 0.28, 0.62)), (-1.05, -1.65, lambda x, z_: sack(x, 0, z_, 0.34)), (1.1, -0.95, lambda x, z_: kiste(x, 0, z_, 0.55, 12)), (1.1, -1.7, lambda x, z_: korb(x, 0, z_, 0.30, "M_Rot"))):
            f(x, z_)
            kol((x, 0.3, z_), (0.6, 0.6, 0.6))
        anker("Licht_Vorrat", (0, 1.9, -1.2))
    stelle(ort(300, R * math.cos(math.radians(10))), 300 + 180, vorrat)
    def holzstoss():
        for l in range(4):
            for i in range(5 - l):
                rod(0.15, 1.1, (-0.62 + 0.31 * i + 0.155 * l, 0.15 + 0.27 * l, 0.65), "M_Balken", "z", 9, 0.01)
                rod(0.12, 1.11, (-0.62 + 0.31 * i + 0.155 * l, 0.15 + 0.27 * l, 0.65), "M_Hellholz", "z", 9, 0)
        kol((0, 0.5, 0.65), (1.6, 1.0, 1.15))
    an(122, holzstoss)
    def trockengestell():
        for q in (-0.9, 0.9):
            zwischen(0.05, (q, 0, 0.35), (q, 1.7, 0.6), "M_Balken")
            zwischen(0.05, (q, 0, 0.95), (q, 1.7, 0.6), "M_Balken")
        zwischen(0.04, (-1.0, 1.65, 0.6), (1.0, 1.65, 0.6), "M_Hellholz")
        for i in range(6):
            x = -0.75 + 0.3 * i
            rod(0.008, 0.22, (x, 1.53, 0.6), "M_Sack", "y", 5, 0)
            busch(x, 1.32, 0.6, 0.11, ("M_Busch", "M_Blatt", "M_Heu")[i % 3], (None, "M_Bluete", None)[i % 3])
        korb(0.0, 0, 0.6, 0.26, "M_Blau")
        kol((0, 0.8, 0.65), (2.0, 1.6, 0.7))
    an(270, trockengestell)
    for q, m in ((-2.4, "M_Sack"), (2.4, "M_DachRoh")):                 # Felle am Feuer
        lathe([(0.75, 0), (0.70, 0.03), (0, 0.035)], (q, 0, -4.2), m, 14, wobble=0.18)
    fenster(270, 2.6)
    fenster(20 + 325, 2.5)
    for a, m in ((60, "M_Rot"), (315, "M_Gelb")):                       # Felle und Schilde an der Wand
        an(a, lambda: (lathe([(0.45, 0), (0.42, 0.05), (0, 0.10)], (0, 2.7, 0.05), m, 20, rot=(90, 0, 0)), lathe([(0.14, 0.08), (0.10, 0.16), (0, 0.18)], (0, 2.7, 0.05), "M_Metall", 12, rot=(90, 0, 0))))
    blumentopf(*[ort(16, 6.3)[i] for i in (0, 2)], 0.24, "M_Busch", "M_Bluete")
    lampe("Eingang", 0, 3.4, 2.7, laenge=0.75)


def ratsstube():
    """Dorfzeit: Fachwerk, Ratstisch, Archiv"""
    scheibe("M_Diele", "M_Hellholz", (134, 200))
    rampe(40)
    loch_rand(40)
    wand((LIFT, 70), ("M_Wand",), "M_Holz")
    deckenbalken()
    def buehne():                                                       # Ratstisch vor dem runden bunten Fenster, Blickrichtung 270 Grad
        lathe([(1.12, 0), (1.12, 0.14), (0.96, 0.16)], (0, 2.65, 0.02), "M_Stein", 30, rot=(90, 0, 0))
        for i in range(12):
            w = math.tau * (i + 0.5) / 12
            box((0.36, 0.40, 0.03), (0.70 * math.sin(w), 2.65 + 0.70 * math.cos(w), 0.21), ("M_Scheibe", "M_Gelb", "M_Rot", "M_Scheibe", "M_Blau", "M_Blatt")[i % 6], 0, rot=(0, 0, -math.degrees(w)))
        lathe([(0.96, 0), (0, 0.01)], (0, 2.65, 0.19), "M_Scheibe", 28, rot=(90, 0, 0))
        rod(0.40, 0.05, (0, 2.65, 0.23), "M_Gelb", "z", 22, 0.01)
    an(270, buehne, R - 0.02)
    def throne():
        for s, m in ((-1.15, "M_DachWerk"), (0, "M_Rot"), (1.15, "M_DachWerk")):
            def thron():
                box((0.66, 0.34, 0.55), (0, 0.17, 0), "M_Holz", 0.03)
                box((0.66, 1.15 if s == 0 else 0.95, 0.12), (0, 0.62, -0.24), "M_Holz", 0.05)
                box((0.48, 0.66, 0.05), (0, 0.66, -0.16), m, 0.03)
                box((0.52, 0.09, 0.46), (0, 0.37, 0.03), m, 0.03)
                ball(0.06, (0, 1.24 if s == 0 else 1.12, -0.24), "M_Gelb", n=10)
            gross((s, 0, 0), 0, thron, 1.0)
    def podest():                                                       # Buehne: vorn steht, wer ein Anliegen hat, dahinter sitzt der Rat
        box((3.9, 0.46, 1.9), (0, 0.23, 0), "M_Holz", 0.03, teilen=1)
        box((3.98, 0.07, 1.98), (0, 0.495, 0), "M_Hellholz", 0.02, teilen=1)
        box((1.3, 0.012, 1.9), (0, 0.535, 0), "M_Rot", 0)
        kol((0, 0.265, 0), (3.98, 0.53, 1.98))
        for s in (-1, 1):
            box((0.42, 0.26, 0.9), (s * 2.16, 0.13, 0.3), "M_Hellholz", 0.02)
            kol((s * 2.16, 0.13, 0.3), (0.42, 0.26, 0.9))
        gross((0, 0.53, -0.55), 0, throne, 1.0)
        kol((0, 1.0, -0.6), (3.2, 1.0, 0.6))
    stelle(ort(270, 3.72), 90, podest)
    def tisch_():
        box((2.6, 0.09, 0.85), (0, 0.515, 0), "M_Hellholz", 0.03, teilen=2)
        box((2.3, 0.44, 0.62), (0, 0.23, 0), "M_Holz", 0.03)
        for s in (-1, 0, 1):
            box((0.52, 0.30, 0.02), (s * 0.74, 0.25, 0.315), "M_Hellholz", 0.02)
        box((2.0, 0.012, 0.42), (0, 0.564, 0), "M_Rot", 0)
        kol((0, 0.28, 0), (2.6, 0.56, 0.85))
        for s in (-1, 1):
            gross((s * 1.07, 0.56, 0.05), 8 * s, lambda: aktenstapel(5 + 2 * s, 3 + s), 0.75)
        gd.arbeit("STAMP", 0, 0.57, 0, (0, 1.02, 1.50))
        gd.weg("STAMP", lambda: gross((0, 0.57, 0), 0, schreibtisch, 1.0))
        box((1.3, 0.02, 3.2), (0, 0.01, 2.3), "M_Rot", 0, teilen=2)
        for s in (-1, 1):
            box((0.06, 0.024, 3.2), (s * 0.58, 0.012, 2.3), "M_Gelb", 0)
            for q in (1.7, 2.7):
                gross((s * 1.75, 0, q), 0, lambda: bank(0, 0, 1.7), 1.0)
                kol((s * 1.75, 0.14, q), (1.7, 0.28, 0.3))
        anker("Gast_Idle_20", (-1.75, 0, 2.2), 180)
        anker("Gast_Idle_21", (1.75, 0, 3.2), 180)
    stelle(ort(270, 1.9), 90, tisch_)
    def archiv():
        tor(2.5, H, 0.80, 1.05, "M_Wand", "M_Balken")
        nische(3.4, 2.6, 2.4, "M_Wand", "M_Diele")
        gross((0, 0, -2.92), 0, lambda: regal(3.1, 2.1, 5, buch, 0.32, "M_DachWohnen"), 1.0)
        kol((0, 1.0, -2.75), (3.2, 2.0, 0.4))
        for s in (-1, 1):
            gross((s * 1.68, 0, -1.6), -90 * s, lambda: regal(1.7, 2.1, 5, buch, 0.30, "M_DachWohnen"), 1.0)
            kol((s * 1.52, 1.0, -1.6), (0.35, 2.0, 1.7))
        teppich(0, -1.45, 0.75)
        anker("Gast_Read_22", (0, 0, -1.7), 0)
        anker("Licht_Archiv", (0, 2.0, -1.4))
    stelle(ort(70, R * math.cos(math.radians(10))), 70 + 180, archiv)
    x, _, z = ort(105, 6.7)
    gross((x, 0, z), 105 + 180, lambda: standuhr(0, 0, 0), 1.0)
    fenster(120)
    fenster(230, 3.1)
    fenster(310, 3.1)
    for i, (a, m) in enumerate(((248, "M_DachWohnen"), (292, "M_DachWerk"))):
        an(a, lambda: (rod(0.03, 1.2, (0, 3.5, 0.14), "M_Balken", "x", 7, 0), box((1.0, 1.5, 0.03), (0, 2.75, 0.14), m, 0.01, teilen=2), box((1.0, 0.10, 0.034), (0, 2.05, 0.14), "M_Gelb", 0.01), rod(0.20, 0.036, (0, 2.85, 0.142), "M_Gelb", "z", 16, 0)))
    x, _, z = ort(90, 3.6)                                              # Sitzecke mit rundem Tisch
    teppich(x, z, 1.3, "M_DachWerk")
    lathe([(0.60, 0.46), (0.62, 0.50), (0, 0.51)], (x, 0, z), "M_Hellholz", 18)
    rod(0.08, 0.46, (x, 0.23, z), "M_Balken", "y", 9, 0)
    kol((x, 0.25, z), (1.0, 0.5, 1.0))
    for i in range(3):
        becher(x + 0.35 * math.cos(2.1 * i), 0.51, z + 0.35 * math.sin(2.1 * i), ("M_Creme", "M_Rot", "M_Blau")[i])
        hocker(x + 1.0 * math.cos(2.1 * i + 0.5), z + 1.0 * math.sin(2.1 * i + 0.5))
    lampe("Rat", 0, 0, 2.6, laenge=0.8, s=2.6)
    lampe("Ecke", 3.6, 0.2, 2.4, laenge=1.0)


def kartenraum():
    """Eisenzeit: Naturstein, grosser Kartentisch, Schatzkammer. Das Gelaende auf dem Tisch baut das Spiel (rendering/Kartentisch.gd)."""
    scheibe("M_Platte", "M_Stein", (314, 380))
    rampe(220)
    loch_rand(220)
    wand((LIFT, 240), ("M_Stein",), "M_Platte")
    deckenbalken()
    lathe([(0.55, 0), (0.70, 0.10), (0.42, 0.22), (0.42, 0.36), (1.0, 0.44)], (0, 0, 0), "M_Holz", 18)
    lathe([(2.02, 0.40), (2.10, 0.44), (2.10, 0.56), (1.98, 0.60), (1.94, 0.50), (0, 0.50)], (0, 0, 0), "M_Holz", 36)
    reif(1.95, 0.605, 0.035, "M_Messing", 40)
    for i in range(8):
        x, _, z = ort(45 * i, 2.08)
        ball(0.055, (x, 0.50, z), "M_Messing", 1.0, 9)
    for i in range(4):
        kol((0, 0.31, 0), (4.0, 0.62, 1.66), i * 45)
    anker("Ort_KARTE", (0, 0.52, 0))
    for i, a in enumerate((150, 265)):
        x, _, z = ort(a, 2.75)
        anker("Gast_%s_3%d" % (("Idle", "Read")[i], i), (x, 0, z), a + 180)
    def schatz():
        tor(2.5, H, 0.80, 1.05, "M_Stein", "M_Eisen")
        nische(3.0, 2.4, 2.3, "M_Stein", "M_Platte", "M_Holz")
        for i in range(60):
            q, w = math.sqrt(random.random()), random.uniform(0, math.tau)
            ball(random.uniform(0.05, 0.09), (0.95 * q * math.cos(w), 0.50 * (1 - q) + 0.03, -2.0 + 0.55 * q * math.sin(w)), "M_Gold", 0.35, 8)
        lathe([(1.0, 0), (0.6, 0.30), (0, 0.48)], (0, 0, -2.05), "M_Gold", 16, wobble=0.12)
        kol((0, 0.25, -2.05), (1.9, 0.5, 1.2))
        for s in (-1, 1):
            kiste(s * 1.15, 0, -1.0, 0.5, 8 * s)
            kol((s * 1.15, 0.25, -1.0), (0.55, 0.5, 0.55))
            ball(0.09, (s * 0.5, 0.42, -1.75), ("M_Rot", "M_Kristall")[s > 0], 1.1, 6)
        anker("Licht_Schatz", (0, 1.9, -1.4))
    stelle(ort(240, R * math.cos(math.radians(10))), 240 + 180, schatz)
    for a in (215, 270, 295):
        an(a, lambda: regal(1.5, 2.2, 5, ga.rolle, 0.34), R - 0.14)
        stelle(ort(a, R - 0.3), a, lambda: kol((0, 1.1, 0), (1.6, 2.2, 0.45)))
    x, _, z = ort(285, 4.7)
    globus(x, 0.62, z, 0.42)
    lathe([(0.34, 0), (0.12, 0.10), (0.09, 0.30)], (x, 0, z), "M_Balken", 12)
    kol((x, 0.5, z), (0.8, 1.0, 0.8))
    for a in (60, 100, 130, 160):                                       # ueber der Rampe: Karten und Banner
        an(a, lambda: (box((1.5, 1.0, 0.05), (0, 3.45, 0.05), "M_Eisen", 0.02, 1), box((1.36, 0.86, 0.02), (0, 3.45, 0.08), "M_Creme", 0, 1), lathe([(0.32, 0), (0.32, 0.01), (0, 0.011)], (random.uniform(-0.3, 0.2), 3.45, 0.09), "M_Blatt", 14, wobble=0.15, rot=(90, 0, 0)), box((0.5, 0.02, 0.006), (0.1, 3.25, 0.105), "M_Rot", 0, rot=(0, 0, 20))))
    fenster(195, 2.2)
    x, _, z = ort(200, 4.9)
    gross((x, 0, z), 200 + 180, lambda: ge.barrenstapel(0, 0, 3), 1.0)
    kol((x, 0.25, z), (0.9, 0.5, 0.7))
    # Radleuchter ueber dem Tisch
    for i in range(16):
        w = math.tau * i / 16
        box((0.07, 0.07, 0.42), (1.0 * math.cos(w), 3.0, 1.0 * math.sin(w)), "M_Eisen", 0.01, rot=(0, -math.degrees(w), 0))
    for i in range(8):
        w = math.tau * i / 8
        lathe([(0.035, 0), (0.032, 0.14), (0, 0.14)], (1.0 * math.cos(w), 3.03, 1.0 * math.sin(w)), "M_Creme", 9)
        ball(0.030, (1.0 * math.cos(w), 3.21, 1.0 * math.sin(w)), "M_Glut", 1.6, 7)
    for w in (0, 90):
        box((2.0, 0.06, 0.07), (0, 3.0, 0), "M_Eisen", 0.01, rot=(0, w, 0))
    rod(0.02, 1.2, (0, 3.6, 0), "M_Dunkel", "y", 5, 0)
    anker("Licht_Rad", (0, 2.8, 0))
    lampe("Wand", *[ort(250, 4.6)[i] for i in (0, 2)], 2.5, laenge=0.9)


def maschinenraum():
    """Eisenbahnzeit: Backstein, Kessel, Zahnraeder und die Modellbahn (Gleise und Zuege baut rendering/Modellbahn.gd)"""
    scheibe("M_Diele", "M_FelsDunkel", (134, 200))
    rampe(40)
    loch_rand(40)
    wand((LIFT, 70), ("M_Ziegel",), "M_FelsDunkel", rippe="M_Eisen")
    deckenbalken("M_Eisen")
    for s in range(6):
        x, _, z = ort(60 * s, 1.45)
        rod(0.07, 0.50, (x, 0.25, z), "M_Eisen", "y", 9, 0)
    lathe([(1.86, 0.44), (1.94, 0.48), (1.94, 0.58), (1.86, 0.60), (1.84, 0.54), (0, 0.54)], (0, 0, 0), "M_Holz", 36)
    lathe([(1.83, 0.54), (1.83, 0.560), (0, 0.562)], (0, 0, 0), "M_Busch", 36)
    for i in range(4):
        kol((0, 0.30, 0), (3.7, 0.60, 1.54), i * 45)
    anker("Ort_BAHN", (0, 0.565, 0))
    x, _, z = ort(100, 2.75)
    anker("Gast_Idle_40", (x, 0, z), 100 + 180)
    def kessel():                                                       # Dampfkessel mit Rohren, Raedern und Uhren
        lathe([(0, 0), (0.62, 0.04), (0.70, 0.20), (0.70, 1.9), (0.55, 2.15), (0, 2.28)], (0, 0, 0.85), "M_Kupfer", 20, 0.01)
        for y in (0.3, 1.05, 1.8):
            lathe([(0.715, y), (0.735, y + 0.02), (0.735, y + 0.08), (0.715, y + 0.10)], (0, 0, 0.85), "M_Messing", 20)
        rod(0.24, 0.12, (0, 0.62, 1.55), "M_Dunkel", "z", 16, 0.02)
        rod(0.17, 0.13, (0, 0.62, 1.565), "M_Glut", "z", 14, 0)
        for s, y in ((-1, 1.4), (1, 1.5)):
            rod(0.13, 0.06, (s * 0.28, y, 1.52), "M_Messing", "z", 14, 0.01)
            rod(0.105, 0.065, (s * 0.28, y, 1.525), "M_Creme", "z", 14, 0)
            box((0.02, 0.09, 0.01), (s * 0.28, y + 0.03, 1.565), "M_Rot", 0, rot=(0, 0, 30 * s))
        rohr([(0, 2.2, 0.85), (0, 2.9, 0.85), (0.15, 3.15, 0.85), (0.9, 3.2, 0.85), (1.1, 3.4, 0.85), (1.1, H - 0.1, 0.85)], 0.10, "M_Kupfer")
        rohr([(-0.6, 1.6, 0.85), (-0.95, 1.65, 0.85), (-1.1, 1.9, 0.85), (-1.1, H - 0.1, 0.85)], 0.08, "M_Messing")
        kol((0, 1.1, 0.85), (1.45, 2.2, 1.5))
    stelle(ort(282, 5.2), 282 + 180, kessel)
    anker("Feuer_Kessel", ort(282, 3.2, 0.7))
    def raederwand():
        for i, (x, y, r, z_, m, s) in enumerate(((-0.75, 2.75, 0.62, 9, "M_Messing", 1), (0.30, 2.35, 0.46, 9, "M_Kupfer", -1), (1.02, 2.95, 0.40, 9, "M_Eisen", 1))):
            drehrad("Rad%d" % i, x, y, 0.16, r, m, s)
    an(235, raederwand)
    an(308, lambda: (raederwand_2(), kol((0, 0.3, 0.4), (1.7, 0.6, 0.7))))
    def erfinder():
        tor(2.5, H, 0.80, 1.05, "M_Ziegel", "M_Messing")
        nische(3.2, 2.4, 2.4, "M_Ziegel", "M_Diele")
        gross((0, 0, -2.35), 0, lambda: gi.werkbank(0, 0, 2.4), 1.0)
        kol((0, 0.28, -2.35), (2.4, 0.56, 0.62))
        gross((0, 0, -2.74), 0, lambda: gi.werkzeugwand(1.45, 2.2), 1.0)
        lok(0, 0.53, -2.25, 0.55)
        for s in (-1, 1):
            fass(s * 1.25, 0, -1.1, 0.24, 0.55)
            kol((s * 1.25, 0.3, -1.1), (0.5, 0.6, 0.5))
        anker("Gast_Hammer_41", (0.3, 0, -1.55), 180)
        anker("Licht_Erfinder", (0, 2.0, -1.2))
    stelle(ort(70, R * math.cos(math.radians(10))), 70 + 180, erfinder)
    fenster(120)
    for a in (100, 222, 340):
        an(a, lambda: (rod(0.09, 3.9, (0, 1.95, 0.16), "M_Kupfer", "y", 10, 0), [lathe([(0.12, y), (0.12, y + 0.07)], (0, 0, 0.16), "M_Messing", 12) for y in (0.8, 1.9, 3.0)]))
    def kohlen():
        box((1.3, 0.35, 0.9), (0, 0.17, 0.6), "M_Eisen", 0.02)
        ge.kohle(0, 0.36, 0.6, 0.5, 12)
        kol((0, 0.3, 0.6), (1.4, 0.7, 1.0))
    stelle(ort(255, 5.1), 255 + 180, kohlen)
    def ventilwand():
        for i, y in enumerate((1.1, 1.7, 2.3)):
            rohr([(-1.3, y, 0.2), (1.3, y, 0.2)], 0.07, ("M_Kupfer", "M_Messing", "M_Kupfer")[i])
            lathe([(0.17, 0), (0.17, 0.03), (0, 0.035)], (-0.6 + 0.6 * i, y, 0.30), ("M_Rot", "M_Gelb", "M_Blau")[i], 14, rot=(90, 0, 0))
    an(355, ventilwand)
    x, _, z = ort(20, 4.6)
    for q in range(3):
        kiste(x + 0.75 * (q % 2), 0.0 if q < 2 else 0.55, z, 0.55, 9 * q)
    kol((x + 0.4, 0.5, z), (1.4, 1.0, 0.7))
    x, _, z = ort(100, 4.2)
    gross((x, 0, z), 280, lambda: sessel(0, 0, 0, "M_Rot"), 1.0)
    kol((x, 0.3, z), (0.8, 0.6, 0.8))
    lampe("Bahn", 0, 0, 2.7, laenge=0.7, s=2.4)
    lampe("Kessel", *[ort(300, 4.4)[i] for i in (0, 2)], 2.5, laenge=0.9)


def drehrad(name, x, y, z, r, m, s):
    vor = set(bpy.data.objects)
    zahnrad(x, y, z, r, "z", m, 12 if r > 0.5 else 9, 0.09)
    runde(name, (x, y, z), [o for o in bpy.data.objects if o not in vor], "z", 192, s)


def raederwand_2():
    box((1.6, 0.55, 0.55), (0, 0.275, 0.38), "M_Holz", 0.03)
    box((1.7, 0.07, 0.62), (0, 0.58, 0.38), "M_Messing", 0.02)
    for i in range(5):
        rod(0.022, 0.32, (-0.60 + 0.30 * i, 0.76, 0.40), "M_Metall", "y", 7, 0)
        ball(0.05, (-0.60 + 0.30 * i, 0.94, 0.40), ("M_Rot", "M_Blau", "M_Gelb", "M_Busch", "M_Creme")[i], n=9)


def sternenkuppel():
    """Goldene Zeit: Glaskuppel, Fernrohr, Chronik und Erinnerungen"""
    scheibe("M_Hellholz", "M_Creme", (314, 380))
    rampe(220)
    loch_rand(220)
    wand((LIFT,), ("M_Creme",), "M_DachWerk", 1.5, 0.9, "M_Gold")
    reif(R + 0.02, 1.55, 0.13, "M_Gold")
    n = 24
    hoch = 4.6
    def punkt(i, k):
        w = math.pi / 2 * k / 7
        return ort(15 * i, (R + 0.02) * math.cos(w), 1.6 + hoch * math.sin(w))
    for i in range(n):                                                  # Scheiben leuchten mit der Tageszeit, darauf goldene Rippen
        for k in range(7):
            a, b, c, d = punkt(i, k), punkt(i + 1, k), punkt(i + 1, k + 1), punkt(i, k + 1)
            finish(mesh("Glas", [a, b, c, d] if k < 6 else [a, b, c], [(0, 1, 2, 3)] if k < 6 else [(0, 1, 2)]), 0, 1, "M_Scheibe")
        if i % 2 == 0:
            rohr([punkt(i, k) for k in range(8)], 0.055, "M_Gold")
    for k in (2, 4, 6):
        rohr([punkt(i, k) for i in range(n + 1)], 0.040, "M_Gold")
    ball(0.45, (0, 1.6 + hoch - 0.25, 0), "M_Gold", 0.7, 14)
    for i in range(12):
        stelle(ort(30 * i, R + 0.1), 30 * i, lambda: kol((0, 3.0, 0), (3.9, 3.2, 0.3)))
    for i in range(26):                                                 # haengende Sterne
        a, r = random.uniform(0, 360), random.uniform(0.6, 5.2)
        x, _, z = ort(a, r)
        oben = 1.6 + hoch * math.sqrt(max(0.0, 1 - (r / R) ** 2)) - 0.1
        y = max(2.3, oben - random.uniform(0.6, 1.8))
        rod(0.006, oben - y, (x, (oben + y) / 2, z), "M_Gold", "y", 4, 0)
        for w in (0, 60, 120):
            box((0.20, 0.045, 0.03), (x, y, z), "M_Gelb", 0.01, 1, rot=(0, a, w))
    # Fernrohr auf dem Podest
    x, _, z = ort(180, 3.2)
    for i in range(2):
        lathe([(1.5 - 0.35 * i, 0.10 * i), (1.5 - 0.35 * i, 0.10 * i + 0.10), (0, 0.10 * i + 0.105)], (x, 0, z), ("M_Creme", "M_DachWerk")[i], 28, 0.01)
    kol((x, 0.05, z), (2.5, 0.10, 2.5))
    kol((x, 0.10, z), (1.9, 0.20, 1.9))
    def rohr_():
        for i in range(3):
            w = 2.1 * i + 0.5
            zwischen(0.04, (0.42 * math.cos(w), 0.0, 0.42 * math.sin(w)), (0, 0.95, 0), "M_Balken")
        def tubus():
            rod(0.20, 1.1, (0, 0, -0.55), "M_Gold", "z", 18, 0.01)
            rod(0.15, 0.7, (0, 0, 0.30), "M_Rot", "z", 18, 0.01)
            rod(0.09, 0.24, (0, 0, 0.75), "M_Dunkel", "z", 14, 0.01)
            for q in (-1.08, -0.05, 0.62):
                rod(0.225 if q < 0 else 0.165, 0.07, (0, 0, q), "M_Messing", "z", 18, 0.01)
        vor = set(bpy.data.objects)
        tubus()
        bpy.context.view_layer.update()
        m = Matrix.Translation(g((0, 1.05, 0))) @ Matrix.Rotation(math.radians(28), 4, "X")
        for o in [o for o in bpy.data.objects if o not in vor]:
            o.matrix_world = m @ o.matrix_world
    gross((x, 0.20, z), 0, rohr_, 1.0)
    kol((x, 0.8, z - 0.2), (0.7, 1.2, 0.9))
    anker("Ort_AUSSICHT", (x, 0.2, z + 0.9))
    # Chronik auf dem goldenen Pult
    x, _, z = ort(100, 4.0)
    def pult():
        lathe([(0.34, 0), (0.12, 0.10), (0.09, 0.62)], (0, 0, 0), "M_Gold", 14)
        box((0.78, 0.05, 0.52), (0, 0.70, 0), "M_Holz", 0.02, 1, rot=(18, 0, 0))
        for s in (-1, 1):
            box((0.32, 0.06, 0.42), (s * 0.165, 0.755, 0), "M_Creme", 0.015, 1, rot=(18, 0, s * -4))
            for i in range(5):
                box((0.22, 0.004, 0.012), (s * 0.165, 0.80 - 0.021 * i, -0.13 + 0.065 * i), "M_Dunkel", 0, rot=(18, 0, 0))
        kol((0, 0.4, 0), (0.7, 0.8, 0.5))
    stelle((x, 0, z), 100 + 180, pult)
    anker("Ort_CHRONIK", ort(100, 3.3))
    # Erinnerungen an die alten Epochen auf Sockeln
    for i, a in enumerate((150, 210, 232, 254, 276)):
        def sockel_():
            box((0.62, 0.62, 0.62), (0, 0.31, 0), "M_Creme", 0.04)
            box((0.70, 0.07, 0.70), (0, 0.64, 0), "M_Gold", 0.015)
            kol((0, 0.4, 0), (0.7, 0.9, 0.7))
            if i == 0:
                feuer(0, 0.68, 0, 0.8, True, "Ewig")
            elif i == 1:
                laterne(0, 0.68, 0, s=1.6)
            elif i == 2:
                [ge.barren(0.14 * (q % 2) - 0.07, 0.72 + 0.07 * (q // 2), 0, "M_Gold", 90, 0.8) for q in range(4)]
            elif i == 3:
                lok(0, 0.68, 0, 0.5, "M_Rot")
            else:
                ball(0.14, (0, 1.02, 0), "M_Gold", 0.8, 13)
                lathe([(0.14, 0), (0.04, 0.05), (0.04, 0.18), (0.16, 0.32), (0.18, 0.50)], (0, 0.68, 0), "M_Gold", 15)
        stelle(ort(a, 6.4), a + 180, sockel_)
    for a, m in ((62, "M_Rot"), (82, "M_Blau")):
        x, _, z = ort(a, 5.9)
        gross((x, 0, z), a + 180, lambda: sessel(0, 0, 0, m), 1.0)
        kol((x, 0.3, z), (0.8, 0.6, 0.8))
    teppich(*[ort(72, 5.0)[i] for i in (0, 2)], 0.8, "M_DachWerk")
    x, _, z = ort(135, 5.6)
    anker("Gast_Idle_50", ort(200, 4.9), 200)
    anker("Gast_Read_51", ort(72, 4.7), 72)
    for a in (120, 190, 300):
        x, _, z = ort(a, 6.5)
        lathe([(0.24, 0), (0.30, 0.34), (0.32, 0.40), (0.26, 0.36), (0, 0.34)], (x, 0, z), "M_Gold", 14)
        busch(x, 0.62, z, 0.34, "M_Busch", "M_Gelb")
        kol((x, 0.4, z), (0.6, 0.8, 0.6))
    lathe([(0.9, 0.0), (0.9, 0.012), (0, 0.014)], (0, 0, 0), "M_DachWerk", 30)
    for i in range(8):
        box((0.14, 0.018, 0.80), tuple(ort(45 * i, 0.42)), "M_Gold", 0, 1, top=0.2, rot=(0, 45 * i, 0))
    anker("Licht_Kuppel", (0, 3.6, 0))
    anker("Licht_Pult", ort(100, 3.6, 2.3))


def deckel():
    """Dach ueber der obersten Etage, solange der Baum noch waechst: Bohlen, Aeste und Laub"""
    for i in range(24):
        z = -R + 2 * R * (i + 0.5) / 24
        l = 2 * math.sqrt(max(0.05, (R + 0.2) ** 2 - z * z))
        box((l, 0.12, 2 * R / 24 + 0.01), (0, 0.0, z), "M_Holz", 0.01, 1, teilen=2)
    for i in range(9):
        a = 40 * i + 12
        zwischen(0.11, ort(a, R, -0.9), ort(a + 14, 3.6, -0.2), "M_Balken")
        zwischen(0.06, ort(a + 7, 5.4, -0.5), ort(a - 6, 4.2, -0.35), "M_Balken")
        for q in range(3):
            x, y, z = ort(a + 6 * q, 6.4 - 0.9 * q, -0.55 + 0.1 * q)
            busch(x, y, z, 0.34 + 0.08 * (q % 2), ("M_Busch", "M_Blatt")[(i + q) % 2])


def town_hall():
    for k, f in enumerate((wurzelhalle, ratsstube, kartenraum, maschinenraum, sternenkuppel), 1):
        etage(k, lambda: (f(), lift(k)))
    benannt("Deckel", deckel)
    kabine()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
    bpy.context.scene.render.fps = 24
    random.seed("town_hall")
    gb.AN = "TOWN_HALL"
    town_hall()
    gm.join_static()
    gm.write("innen/town_hall", bool(bpy.data.actions), "NLA_TRACKS")
    pfad = os.path.join(gm.ASSETS, "innen", "town_hall.glb")
    klein.verdichten(pfad)
    for q in [o for o in bpy.data.objects if o.type == "MESH"]:
        q.data.calc_loop_triangles()
    print("[M] innen/town_hall: dreiecke=%d anker=%d kB=%d" % (sum(len(o.data.loop_triangles) for o in bpy.data.objects if o.type == "MESH"), sum(o.type == "EMPTY" for o in bpy.data.objects), os.path.getsize(pfad) // 1024))
