# Baut die 3D-Modelle im Holzspielzeug-Stil (v16.25): runde Kanten, warme Farben, wenige grosse Details.
#   blender --background --python tools/gen_modelle.py -- [boden house sawmill pine_tree ferret]
# Schreibt nach FK_3D/assets/. ferret.glb bekommt einen neu geformten Koerper; Skelett und Animationen bleiben erhalten.
# Koordinaten in den Funktionen wie in Godot: x = rechts, y = oben, z = vorne.
import json
import math
import os
import random
import struct
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "FK_3D", "assets")

# Eine Palette fuer alles. Dachfarbe = Gebaeudegruppe.
PAL = {
    "M_Wand": "F0DDB4", "M_Balken": "8A5A38", "M_Holz": "B07B4A", "M_Hellholz": "DDB27C",
    "M_Stein": "B5A999", "M_Dunkel": "4A3A33", "M_Metall": "C9CDD0", "M_Eisen": "7F8A93",
    "M_DachWohnen": "C8593C", "M_DachWerk": "4F8A8B",
    "M_Tuer": "5E8C6A", "M_Fenster": "FFD98A", "M_Blatt": "6E9B4B", "M_Bluete": "E88C8C",
    # Dachfarbe je Gruppe: Wohnen rot, Werk petrol, Essen/Wasser honig, Rohstoffe kastanie, Lager/Bauen pflaume, Reisen blau
    "M_DachEssen": "E2A43A", "M_DachRoh": "9C5F3A", "M_DachLager": "8C5A86", "M_DachReise": "4C79B8",
    "M_Fels": "A39B90", "M_FelsDunkel": "6F6A6C", "M_Kohle": "3B3638", "M_Erz": "D07A3C", "M_Wasser": "4FAEDC", "M_Glas": "DDF6F4",
    "M_Rot": "CF4A3E", "M_Blau": "4C79B8", "M_Gelb": "F2C14B", "M_Creme": "F7EBCB", "M_Sack": "D8BC86", "M_Erde": "7A5236",
    "M_Glut": "FF9A3C", "M_Busch": "5C9443", "M_Heu": "EBC65C", "M_WandRot": "C4584A", "M_WandRosa": "F2BFB0", "M_Ziegel": "B9654C", "M_Ton": "C8714A",
    "Leaves03": "4F7F45", "Leaves04": "679A4E", "Trunk4": "8A5A38",
    # Innenraeume (gen_innen.py): Fensterscheibe (leuchtet im Spiel je nach Tageszeit), Dielen, Bodensteine, Teppich
    "M_Scheibe": "FFF0C4", "M_Diele": "C4925C", "M_Platte": "A8967F", "M_Teppich": "B8503F",
    "M_Suppe": "D98236", "M_Kristall": "6FD6E8", "M_Kristall2": "B58CF0", "M_Nacht": "2F3A63",
}


# Gemalte Struktur je Material: (Muster, Wiederholungen je Meter). Muster sind grau und werden mit der Farbe multipliziert.
STRUKTUR = {
    "M_Wand": ("putz", 0.75), "M_Balken": ("holz", 0.9), "M_Holz": ("holz", 0.9), "M_Hellholz": ("holz", 1.1),
    "M_Stein": ("stein", 0.95), "M_DachWohnen": ("dach", 1.3), "M_DachWerk": ("dach", 1.3), "M_Tuer": ("holz", 1.2),
    "Leaves03": ("nadeln", 0.62), "Leaves04": ("nadeln", 0.62), "Trunk4": ("holz", 0.8),
    "M_DachEssen": ("dach", 1.3), "M_DachRoh": ("dach", 1.3), "M_DachLager": ("dach", 1.3), "M_DachReise": ("dach", 1.3),
    "M_Fels": ("putz", 0.9), "M_FelsDunkel": ("putz", 0.9), "M_Erde": ("putz", 1.0), "M_Busch": ("nadeln", 0.9), "M_Heu": ("dach", 1.6),
    "M_WandRot": ("holz", 0.9), "M_WandRosa": ("putz", 0.75), "M_Ziegel": ("stein", 1.2), "M_Sack": ("putz", 1.2),
    "Fell": ("fell", 5.0),
    "M_Diele": ("holz", 0.6), "M_Platte": ("putz", 0.6),
}


def striche(img, rng, n, laenge, breite, winkel, streu, staerke):
    """Malt n weiche Pinselstriche (kachelbar) heller/dunkler in img. winkel in Grad, 0 = waagrecht."""
    s = img.shape[0]
    for _ in range(n):
        cx, cy = rng.random(2) * s
        l, b = laenge * rng.uniform(0.6, 1.4), breite * rng.uniform(0.7, 1.3)
        a = math.radians(winkel + rng.uniform(-streu, streu))
        k = int(max(l, b)) + 2
        yy, xx = np.mgrid[-k:k + 1, -k:k + 1].astype(float)
        u, v = xx * math.cos(a) + yy * math.sin(a), -xx * math.sin(a) + yy * math.cos(a)
        spitz = np.clip(1.0 - 0.55 * (u / l + 1) / 2, 0.2, 1)          # laeuft an einem Ende duenn aus
        d = np.sqrt((u / l) ** 2 + (v / (b * spitz)) ** 2)
        m = np.clip((1.0 - d) * 3.0, 0, 1)
        iy, ix = (np.arange(-k, k + 1) + int(cy)) % s, (np.arange(-k, k + 1) + int(cx)) % s
        img[np.ix_(iy, ix)] += m * rng.uniform(-1, 1) * staerke


def zellen(s, n, rng):
    """Kachelbare Bruchstein-Zellen: (Abstand zur Fuge 0..1, Helligkeit je Stein)."""
    g_ = int(math.sqrt(n))
    pts = np.array([((i + 0.5 + 0.5 * (j % 2) + rng.uniform(-.2, .2)) / g_ % 1, (j + 0.5 + rng.uniform(-.2, .2)) / g_)
                    for j in range(g_) for i in range(g_)])
    ton = rng.uniform(-1, 1, len(pts))
    yy, xx = np.mgrid[0:s, 0:s] / s
    d = []
    for px, py in pts:
        dx, dy = np.abs(xx - px), np.abs(yy - py)
        d.append(np.hypot(np.minimum(dx, 1 - dx), 1.25 * np.minimum(dy, 1 - dy)))
    d = np.array(d)
    o = np.sort(d, axis=0)
    return np.clip((o[1] - o[0]) * g_ * 3.2, 0, 1), ton[np.argmin(d, axis=0)]


def muster(art, s=256):
    rng = np.random.default_rng(sum(map(ord, art)))
    img = np.full((s, s), 0.93)
    if art == "holz":
        yy, xx = np.mgrid[0:s, 0:s] / s
        welle = yy + 0.022 * np.sin(2 * np.pi * xx) + 0.010 * np.sin(4 * np.pi * xx + 1.3)
        img += 0.05 * np.sin(2 * np.pi * 5 * welle)
        striche(img, rng, 70, 60, 3.2, 0, 3, 0.16)
        for _ in range(2):                                              # Astloecher
            cx, cy = rng.random(2)
            dx, dy = np.abs(xx - cx), np.abs(yy - cy)
            d = np.hypot(np.minimum(dx, 1 - dx) * 0.6, np.minimum(dy, 1 - dy)) * s
            img -= 0.22 * np.clip(1 - np.abs(d - 9) / 2.5, 0, 1) + 0.28 * np.clip(1 - d / 5, 0, 1)
    elif art == "putz":
        striche(img, rng, 130, 26, 8, 10, 60, 0.055)
        striche(img, rng, 26, 16, 2.0, 20, 50, 0.13)
    elif art == "stein":
        fuge, ton = zellen(s, 16, rng)
        img = 0.64 + 0.30 * fuge + 0.07 * ton
        striche(img, rng, 90, 13, 4, 0, 90, 0.08)
    elif art == "dach":
        striche(img, rng, 90, 30, 4, 90, 6, 0.13)
        striche(img, rng, 30, 9, 5, 0, 90, 0.10)
    elif art == "nadeln":
        striche(img, rng, 420, 17, 4.2, 90, 24, 0.21)
    elif art == "fell":
        striche(img, rng, 110, 30, 6.0, 0, 10, 0.085)
    elif art == "gras":
        img[:] = 0.5
        striche(img, rng, 70, 46, 30, 0, 90, 0.07)
        for _ in range(int(s * s / 1100)):                              # Buescheln aus 3-5 Halmen
            cx, cy = rng.random(2) * s
            hell = rng.choice([-1, 1]) * rng.uniform(0.18, 0.34)
            for w in np.linspace(-32, 32, rng.integers(3, 6)):
                halm(img, cx, cy, rng.uniform(11, 19), w + rng.uniform(-6, 6), hell)
    elif art == "sand":
        img[:] = 0.5
        yy, xx = np.mgrid[0:s, 0:s] / s
        img += 0.09 * np.sin(2 * np.pi * (7 * yy + 0.35 * np.sin(2 * np.pi * 2 * xx) + 0.2 * np.sin(2 * np.pi * 3 * xx + 2)))
        striche(img, rng, 120, 40, 4, 0, 8, 0.12)
        striche(img, rng, 90, 3.5, 3, 0, 90, 0.30)
    elif art == "fels":
        fuge, ton = zellen(s, 25, rng)
        img = 0.26 + 0.27 * fuge + 0.10 * ton
        striche(img, rng, 160, 22, 7, 25, 25, 0.12)
    elif art == "erde":
        img[:] = 0.5
        yy, xx = np.mgrid[0:s, 0:s] / s
        img += 0.10 * np.sin(2 * np.pi * (3 * yy + 0.12 * np.sin(2 * np.pi * xx) + 0.06 * np.sin(6 * np.pi * xx)))
        striche(img, rng, 110, 55, 7, 0, 5, 0.12)
        for _ in range(34):                                             # eingebettete Steine mit Schattenrand
            n_ = np.zeros_like(img)
            cx, cy, rr = rng.random() * s, rng.random() * s, rng.uniform(8, 17)
            dx, dy = np.abs(xx * s - cx), np.abs(yy * s - cy)
            d = np.hypot(np.minimum(dx, s - dx) / 1.4, np.minimum(dy, s - dy)) / rr
            n_ += 0.26 * np.clip((1 - d) * 4, 0, 1) - 0.24 * np.clip(1 - np.abs(d - 1.08) * 6, 0, 1)
            img += n_
    return np.clip(img, 0.0, 1.0)


def halm(img, cx, cy, l, winkel, staerke):
    s = img.shape[0]
    a = math.radians(winkel)
    for i in range(int(l * 2)):
        q = i / (l * 2)
        x, y = cx + math.sin(a) * l * q * (1 + 0.5 * q), cy - math.cos(a) * l * q
        r_ = 2.3 * (1 - q) + 0.5
        k = 3
        for oy in range(-k, k + 1):
            for ox in range(-k, k + 1):
                w = max(0.0, min(1.0, r_ - math.hypot(ox, oy) + 0.5))
                if w > 0:
                    py, px = int(y + oy) % s, int(x + ox) % s
                    ziel = 0.5 + staerke
                    img[py, px] += (ziel - img[py, px]) * w * 0.5


def bild(name, rgba, pfad=None):
    """rgba als numpy (h, w, 4), Zeile 0 = oben."""
    h, w = rgba.shape[:2]
    im = bpy.data.images.new(name, w, h, alpha=True)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.flipud(rgba).astype(np.float32).ravel())
    im.update()
    if pfad:
        im.filepath_raw, im.file_format = pfad, "PNG"
        im.save()
    else:
        im.pack()
    return im


def boden():
    """Vier Bodenmuster in einem Bild: R Gras, G Sand, B Fels, A Erde (Klippen). Mitte 0.5 = unveraendert."""
    k = [np.clip(muster(a, 512), 0.05, 0.95) for a in ("gras", "sand", "fels", "erde")]
    pfad = os.path.join(ASSETS, "tiles", "boden_detail.png")
    bild("boden_detail", np.dstack(k), pfad)
    print("[M] boden_detail", os.path.getsize(pfad) // 1024, "KB")


def struktur(m, name, farbe):
    """Farbe x graues Muster. Der glTF-Export macht daraus baseColorFactor + baseColorTexture."""
    art = STRUKTUR.get(name)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    if art is None:
        b.inputs["Base Color"].default_value = farbe
        return
    # "_atlas" im Namen: Godots ausgepackte Kopien bleiben so aus Repo und ZIP heraus (.gitignore, bauen.sh)
    im = bpy.data.images.get("strich_" + art[0] + "_atlas")
    if im is None:
        g_ = muster(art[0])
        im = bild("strich_" + art[0] + "_atlas", np.dstack([g_, g_, g_, np.ones_like(g_)]))
    nt = m.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = im
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    ein = [i for i in mix.inputs if i.type == "RGBA"]
    next(i for i in mix.inputs if i.name == "Factor" and i.type == "VALUE").default_value = 1.0
    ein[1].default_value = farbe
    nt.links.new(tex.outputs["Color"], ein[0])
    nt.links.new(next(o for o in mix.outputs if o.type == "RGBA"), b.inputs["Base Color"])


def uv_box(ob, name, rund=False):
    """UVs aus der Form: Maserung laeuft entlang der laengsten Seite, runde Teile werden abgewickelt."""
    art, dichte = STRUKTUR.get(name, ("", 1.0))
    me = ob.data
    lay = me.uv_layers.new(name="UVMap") if not me.uv_layers else me.uv_layers[0]
    co = [v.co for v in me.vertices]
    gr = [max(c[i] for c in co) - min(c[i] for c in co) for i in range(3)]
    lang = gr.index(max(gr))
    ou, ov = random.random(), random.random()
    rad = max(gr[0], gr[1]) / 2
    um = max(1, round(2 * math.pi * rad * dichte))
    for p in me.polygons:
        n = [abs(c) for c in p.normal]
        ax = n.index(max(n))
        if rund and n[2] < 0.93:
            mitte = math.atan2(p.center.y, p.center.x)
            for li in p.loop_indices:
                c = co[me.loops[li].vertex_index]
                a = math.atan2(c.y, c.x) if c.x * c.x + c.y * c.y > 1e-8 else mitte
                a += 2 * math.pi * round((mitte - a) / (2 * math.pi))
                quer, laengs = a / (2 * math.pi) * um, c.z * dichte
                lay.data[li].uv = (laengs + ou, quer) if art == "holz" else (quer, laengs + ov)
            continue
        rest = [i for i in range(3) if i != ax]
        if lang in rest and art in ("holz", "fell"):
            rest = [lang] + [i for i in rest if i != lang]
        for li in p.loop_indices:
            c = co[me.loops[li].vertex_index]
            lay.data[li].uv = (c[rest[0]] * dichte + ou, c[rest[1]] * dichte + ov)


def anwenden(ob):
    bpy.context.view_layer.objects.active = ob
    for m in list(ob.modifiers):
        with bpy.context.temp_override(object=ob, active_object=ob):
            bpy.ops.object.modifier_apply(modifier=m.name)


def farbton(ob, wert):
    """Jedes Teil etwas heller/dunkler, sonst wirkt alles wie aus einem Guss gespritzt."""
    at = ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for d in at.data:
        d.color = (wert, wert, wert, 1.0)


def ecken_schatten(staerke=0.62, weite=0.45, strahlen=40, abstand=0.012, obs=None, ziel=None):
    """Weiche Schatten in Ecken und unter Vorspruengen, fest in die Eckpunkte gerechnet. obs = wer Schatten wirft, ziel = wer sie bekommt."""
    bpy.context.view_layer.update()
    obs = obs or [o for o in bpy.data.objects if o.type == "MESH" and o.data.materials[0].name != "M_Glas"]
    vs, fs = [], []
    for o in obs:
        k = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        fs += [tuple(k + i for i in p.vertices) for p in o.data.polygons]
    tree = BVHTree.FromPolygons(vs, fs)
    rng = random.Random(3)
    richt = []
    while len(richt) < strahlen:
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        if 0.1 < d.length < 1:
            richt.append(d.normalized())
    for o in ziel or obs:
        at = o.data.color_attributes["Col"]
        rot = o.matrix_world.to_3x3()
        normalen = [v.normal.copy() for v in o.data.vertices]              # vorab: Jede Farbe, die geschrieben wird, laesst Blender sonst alle Normalen neu rechnen
        for v, d, nv in zip(o.data.vertices, at.data, normalen):
            n = (rot @ nv).normalized()
            p = o.matrix_world @ v.co + n * abstand
            zu = ges = 0.0
            for q in richt:
                c = q.dot(n)
                if c <= 0.05:
                    continue
                ges += c
                hit = tree.ray_cast(p, q, weite)
                if hit[0] is not None:
                    zu += c * (1 - hit[3] / weite)
            f = max(0.42, 1 - staerke * zu / max(ges, 1e-6))
            d.color = (d.color[0] * f, d.color[1] * f * 0.985, d.color[2] * f * 0.97, 1.0)


def lin(hexcol):
    out = []
    for i in (0, 2, 4):
        c = int(hexcol[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def mat(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    struktur(m, name, lin(PAL[name]))
    b.inputs["Roughness"].default_value = {"M_Metall": 0.35, "M_Wasser": 0.15, "M_Glas": 0.2}.get(name, 0.75)
    if name in ("M_Fenster", "M_Glut"):
        b.inputs["Emission Color"].default_value = lin(PAL[name])
        b.inputs["Emission Strength"].default_value = 0.35 if name == "M_Fenster" else 1.0
    if name == "M_Glas":
        b.inputs["Alpha"].default_value = 0.22
        m.surface_render_method = "BLENDED"
    return m


def g(v):
    """Godot -> Blender"""
    return Vector((v[0], -v[2], v[1]))


def finish(ob, bevel, segs, material, angle=30.0, rund=False, ton=None):
    if bevel > 0:
        md = ob.modifiers.new("b", "BEVEL")
        md.width = bevel
        md.segments = segs
        md.limit_method = "ANGLE"
        md.angle_limit = math.radians(angle)
        md.harden_normals = False
    ob.data.materials.append(mat(material))
    anwenden(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    uv_box(ob, material, rund)
    farbton(ob, ton if ton else random.uniform(0.90, 1.0))
    return ob


def mesh(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([g(v) for v in verts], [], faces)
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    # Flaechen einheitlich nach aussen drehen
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(False)
    return ob


def box(size, pos, material, bevel=0.05, segs=2, rot=(0, 0, 0), top=1.0, name="Box", teilen=0):
    """Quader mit runden Kanten. top = Breite oben im Verhaeltnis zu unten, rot in Grad um Godot-x/y/z."""
    x, y, z = (s / 2 for s in size)
    v = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z)]
    v += [(a * top, y, c * top) for a, _, c in v]
    ob = mesh(name, v, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    if teilen:   # mehr Eckpunkte, damit die Ecken-Schatten auf grossen Waenden weich auslaufen
        md = ob.modifiers.new("s", "SUBSURF")
        md.subdivision_type, md.levels, md.render_levels = "SIMPLE", teilen, teilen
    place(ob, pos, rot)
    return finish(ob, min(bevel, min(size) * 0.48), segs, material)


def lathe(profile, pos, material, n=12, bevel=0.0, segs=1, rot=(0, 0, 0), wobble=0.0, name="Rund"):
    """Drehkoerper um y aus [(radius, hoehe), ...]; Radius 0 am Ende schliesst die Form."""
    verts, faces, rings = [], [], []
    for k, (r, h) in enumerate(profile):
        if r <= 0:
            rings.append([len(verts)])
            verts.append((0, h, 0))
            continue
        ring = []
        for i in range(n):
            a = 2 * math.pi * i / n
            rr = r * (1 + wobble * math.sin(a * 3 + k * 0.7))
            ring.append(len(verts))
            verts.append((rr * math.cos(a), h, rr * math.sin(a)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            if len(a) == 1:
                faces.append((a[0], b[i], b[j]))
            elif len(b) == 1:
                faces.append((a[i], b[0], a[j]))
            else:
                faces.append((a[i], b[i], b[j], a[j]))
    if len(rings[0]) > 1:
        faces.append(tuple(rings[0]))
    if len(rings[-1]) > 1:
        faces.append(tuple(rings[-1]))
    ob = mesh(name, verts, faces)
    place(ob, pos, rot)
    return finish(ob, bevel, segs, material, 40.0, rund=True)


def rod(r, length, pos, material, axis="y", n=10, bevel=0.03):
    rot = {"y": (0, 0, 0), "x": (0, 0, 90), "z": (90, 0, 0)}[axis]
    return lathe([(r, -length / 2), (r, length / 2)], pos, material, n, bevel, 2, rot, name="Stab")


def ball(r, pos, material, squash=1.0, n=10):
    prof = [(r * math.sin(math.pi * i / 6), -r * squash * math.cos(math.pi * i / 6)) for i in range(7)]
    prof[0], prof[-1] = (0, prof[0][1]), (0, prof[-1][1])
    return lathe(prof, pos, material, n, name="Kugel")


def place(ob, pos, rot):
    rx, ry, rz = (math.radians(a) for a in rot)
    m = Matrix.Rotation(rz, 4, "Y").inverted() @ Matrix.Rotation(ry, 4, "Z") @ Matrix.Rotation(rx, 4, "X")
    ob.matrix_world = Matrix.Translation(g(pos)) @ m


def roof(material, length, half, eave_y, ridge_y, rows=4, thick=0.10, sag=0.05, spalten=7):
    """Satteldach (First entlang x) aus einzelnen dicken Schindeln, versetzt gelegt und leicht unregelmaessig."""
    slope = math.atan2(ridge_y - eave_y, half)
    row = math.hypot(half, ridge_y - eave_y) / rows
    hl = length / 2
    breit = length / spalten
    a = slope - 0.11
    for side in (1, -1):
        # durchgehende Unterlage, damit zwischen den Schindeln nichts durchscheint
        u = [(hl - 0.03, eave_y - 0.03, half - 0.03), (hl - 0.03, ridge_y - 0.03, 0.0)]
        vs = [(s * x, y + d, side * z) for s in (-1, 1) for x, y, z in u for d in (-0.07, 0.0)]
        finish(mesh("Unterlage", vs, [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)]),
               0, 1, material, ton=0.72)
        for i in range(rows):
            t = (i + 0.5) / rows
            kanten = [-hl + breit * (k + (0.5 if i % 2 else 0.0)) for k in range(-1, spalten + 1)]
            for k0 in kanten:
                x0, x1 = max(-hl, k0) + 0.006, min(hl, k0 + breit) - 0.006
                if x1 - x0 < 0.05:
                    continue
                unten = -row * 0.60 - random.uniform(0.0, 0.035)
                heb = random.uniform(-0.008, 0.012)
                vs = []
                for x in (x0, x1):
                    dip = -sag * (1 - (x / hl) ** 2) * (0.35 + 0.65 * t)
                    for uu, w in ((unten, -thick / 2), (row * 0.60, -thick / 2), (row * 0.60, thick / 2), (unten, thick / 2)):
                        w += heb
                        y = eave_y + (ridge_y - eave_y) * t + uu * math.sin(a) + w * math.cos(a) + dip
                        vs.append((x, y, side * (half * (1 - t) - uu * math.cos(a) + w * math.sin(a))))
                fs = [(e, (e + 1) % 4, 4 + (e + 1) % 4, 4 + e) for e in range(4)] + [(0, 1, 2, 3), (4, 5, 6, 7)]
                finish(mesh("Schindel", vs, fs), 0.030, 1, material, 50.0, ton=random.uniform(0.80, 1.0))
    n = 6
    for k in range(n):                                                  # Firstziegel
        x = -hl + length * (k + 0.5) / n
        dip = -sag * (1 - (x / hl) ** 2)
        rod(0.090 + 0.006 * (k % 2), length / n + 0.035, (x, ridge_y + 0.03 + dip, 0), material, "x", 8, 0.025)


def gable(width, depth, y0, y1, x, material):
    """Giebeldreieck (Wandscheibe) an der Stelle x."""
    d, w = depth / 2, width / 2
    vs = [(x + s * w, y, z) for s in (-1, 1) for y, z in ((y0, -d), (y0, d), (y1, 0))]
    finish(mesh("Giebel", vs, [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]), 0.03, 1, material)


def pivot(name, pos, parts):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.location = g(pos)
    bpy.context.view_layer.update()
    for p in parts:
        mw = p.matrix_world.copy()
        p.parent = e
        p.matrix_world = mw
    e.rotation_mode = "XYZ"
    return e


def clip(ob, name, path, keys):
    """keys = [(bild, wert)]; alle Objekte mit gleichem Namen landen im selben glTF-Clip."""
    for f, v in keys:
        setattr(ob, path, v)
        ob.keyframe_insert(path, frame=f)
    ad = ob.animation_data
    act = ad.action
    tr = ad.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, int(keys[0][0]), act)
    ad.action = None


def join_static():
    """Alles Unbewegte zu einem Netz verbinden (weniger Zeichenaufrufe)."""
    bpy.context.view_layer.update()
    for keep in {o.parent for o in bpy.data.objects if o.type == "MESH"}:
        obs = [o for o in bpy.data.objects if o.type == "MESH" and o.parent is keep]
        for o in bpy.data.objects:
            o.select_set(o in obs)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.object.convert(target="MESH")
        if len(obs) > 1:
            bpy.ops.object.join()
        if keep is None:
            bpy.context.view_layer.objects.active.name = "Modell"


def export(name, animated):
    ecken_schatten()
    join_static()
    lo, hi, tris = [9e9] * 3, [-9e9] * 3, 0
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        o.data.calc_loop_triangles()
        tris += len(o.data.loop_triangles)
        for v in o.data.vertices:
            p = o.matrix_world @ v.co
            for i in range(3):
                lo[i], hi[i] = min(lo[i], p[i]), max(hi[i], p[i])
    print("[M] %s: raw_h=%.3f unten=%.3f breite=%.2f tiefe=%.2f dreiecke=%d" % (
        name, hi[2] - lo[2], lo[2], hi[0] - lo[0], hi[1] - lo[1], tris))
    write(name, animated, "NLA_TRACKS")


def write(name, animated, mode, auswahl=False):
    bpy.ops.export_scene.gltf(filepath=os.path.join(ASSETS, name + ".glb"), export_format="GLB",
                              export_animations=animated, export_animation_mode=mode, export_apply=False,
                              export_yup=True, export_vertex_color="ACTIVE", use_selection=auswahl)
    leeres_material(os.path.join(ASSETS, name + ".glb"))


def leeres_material(pfad):
    """Godot 4.7 schaltet Eckpunktfarben bei der ersten Flaeche jedes Netzes nicht ein (nachgemessen).
    Darum gibt es vorn ein Netz ohne Knoten, in dem diese Materialien an zweiter Stelle stehen. Im Spiel kostet es nichts."""
    with open(pfad, "rb") as f:
        b = f.read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    j["materials"].insert(0, {"name": "Leer"})
    for m in j["meshes"]:
        for p in m["primitives"]:
            if "material" in p:
                p["material"] += 1
    erste = [m["primitives"][0] for m in j["meshes"]]
    j["meshes"].insert(0, {"name": "Leer", "primitives": [dict(erste[0], material=0)] + [dict(p) for p in erste]})
    for k in j["nodes"]:
        if "mesh" in k:
            k["mesh"] += 1
    kopf = json.dumps(j, separators=(",", ":")).encode()
    kopf += b" " * (-len(kopf) % 4)
    rest = b[20 + n:]
    with open(pfad, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 20 + len(kopf) + len(rest)) + struct.pack("<I4s", len(kopf), b"JSON") + kopf + rest)


# ── Modelle ─────────────────────────────────────────────────────────────────

def house():
    box((1.78, 0.26, 1.52), (0, 0.13, 0), "M_Stein", 0.09, 3)
    box((1.46, 1.34, 1.20), (0, 0.90, 0), "M_Wand", 0.10, 2, top=1.05, teilen=2)
    for x, y, z, b in ((-0.42, 0.44, 0.60, 0.17), (-0.57, 0.55, 0.60, 0.13), (0.45, 0.42, 0.60, 0.15), (0.60, 0.53, 0.60, 0.12)):
        box((b, 0.09, 0.06), (x, y, z), "M_Stein", 0.025)          # Steine, wo der Putz abgeplatzt ist
    for y, z, b in ((0.46, 0.20, 0.18), (0.57, 0.08, 0.15), (0.47, -0.04, 0.14), (1.20, -0.30, 0.17), (1.31, -0.18, 0.14)):
        for sx in (-1, 1):
            box((0.06, 0.09, b), (sx * (0.725 + 0.02 * y), y, z), "M_Stein", 0.025)
    gable(1.44, 1.26, 1.50, 2.24, 0, "M_Wand")
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.15, 1.36, 0.15), (sx * 0.73, 0.90, sz * 0.60), "M_Balken", 0.05, 2, rot=(0, 0, -sx * 1.5))
    box((1.60, 0.13, 0.12), (0, 1.55, 0.64), "M_Balken", 0.045)
    roof("M_DachWohnen", 1.94, 0.90, 1.47, 2.40)
    box((0.28, 0.75, 0.28), (0.46, 2.42, -0.28), "M_Stein", 0.06, 2, rot=(0, 0, 3))
    box((0.38, 0.11, 0.38), (0.45, 2.80, -0.28), "M_Stein", 0.045)
    # Tuer mit rundem Bogen
    for r, h, z, m in ((0.27, 0.66, 0.635, "M_Balken"), (0.20, 0.64, 0.675, "M_Tuer")):
        arc = [(r * math.cos(a), h + r * math.sin(a)) for a in (math.pi * i / 8 for i in range(9))]
        pts = [(r, 0.26)] + arc + [(-r, 0.26)]
        n = len(pts)
        vs = [(x, y, z - 0.05) for x, y in pts] + [(x, y, z + 0.05) for x, y in pts]
        fs = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        finish(mesh("Tuer", vs, fs), 0.025, 2, m, 50.0)
    ball(0.035, (0.11, 0.62, 0.735), "M_Fenster", n=8)
    box((0.62, 0.13, 0.30), (0, 0.10, 0.84), "M_Stein", 0.05)
    for sx in (-1, 1):
        x = sx * 0.49
        box((0.32, 0.38, 0.08), (x, 1.05, 0.625), "M_Hellholz", 0.035)
        box((0.23, 0.29, 0.08), (x, 1.05, 0.645), "M_Fenster", 0.03)
        box((0.035, 0.29, 0.03), (x, 1.05, 0.69), "M_Hellholz", 0.01, 1)
        box((0.23, 0.035, 0.03), (x, 1.05, 0.69), "M_Hellholz", 0.01, 1)
        box((0.36, 0.11, 0.13), (x, 0.80, 0.70), "M_Holz", 0.035)
        for i, m in enumerate(("M_Bluete", "M_Blatt", "M_Bluete")):
            ball(0.058, (x + (i - 1) * 0.105, 0.885, 0.71), m, n=8)
        lad = box((0.13, 0.36, 0.045), (x + sx * 0.225, 1.05, 0.675), "M_Tuer", 0.02)
        p = pivot("PIV_HOUSE_Laden%s" % ("R" if sx > 0 else "L"), (x + sx * 0.16, 1.05, 0.67), [lad])
        clip(p, "HOUSE_Work", "rotation_euler", [(f, (0, 0, -sx * math.radians(a))) for f, a in
                                                 ((0, 4), (30, 22), (60, 8), (90, 18), (120, 4))])


def sawmill():
    box((1.80, 0.20, 1.60), (0, 0.10, 0), "M_Stein", 0.08, 3)
    box((1.62, 0.08, 1.42), (0, 0.21, 0), "M_Hellholz", 0.03)
    for sx in (-1, 1):
        for sz in (-1, 1):
            rod(0.075, 1.12, (sx * 0.72, 0.78, sz * 0.60), "M_Balken", "y", 8)
    box((1.50, 0.62, 0.10), (0, 0.54, -0.60), "M_Holz", 0.04)
    for sz in (-1, 1):
        rod(0.06, 1.66, (0, 1.32, sz * 0.60), "M_Balken", "x", 8)
    for sx in (-1, 1):
        gable(0.10, 1.10, 1.34, 1.80, sx * 0.72, "M_Holz")
    roof("M_DachWerk", 1.90, 0.88, 1.32, 1.92)
    # Saegetisch
    box((0.98, 0.10, 0.44), (-0.20, 0.62, 0.16), "M_Holz", 0.04)
    for sx in (-1, 1):
        box((0.10, 0.36, 0.36), (-0.20 + sx * 0.36, 0.42, 0.16), "M_Balken", 0.035)
    disc = [rod(0.24, 0.035, (-0.20, 0.70, 0.30), "M_Metall", "z", 20, 0.008)]
    for i in range(10):
        a = 2 * math.pi * i / 10
        disc.append(box((0.07, 0.07, 0.03), (-0.20 + 0.24 * math.cos(a), 0.70 + 0.24 * math.sin(a), 0.30),
                        "M_Metall", 0.008, 1, rot=(0, 0, math.degrees(a) + 25)))
    disc.append(rod(0.055, 0.07, (-0.20, 0.70, 0.30), "M_Dunkel", "z", 10, 0.01))
    saw = pivot("PIV_SAWMILL_Saege", (-0.20, 0.70, 0.30), disc)
    clip(saw, "SAWMILL_Work", "rotation_euler", [(i * 5, (0, math.radians(90 * i), 0)) for i in range(17)])
    log = [rod(0.105, 0.72, (-0.20, 0.77, 0.12), "M_Balken", "x", 10),
           rod(0.085, 0.735, (-0.20, 0.77, 0.12), "M_Hellholz", "x", 10, 0.01)]
    lp = pivot("PIV_SAWMILL_Stamm", (-0.20, 0.77, 0.12), log)
    clip(lp, "SAWMILL_Work", "location", [(f, g((-0.20 + d, 0.77, 0.12))) for f, d in ((0, -0.16), (56, 0.16), (80, -0.16))])
    # Stammstapel und Bretter, Saegespaene
    for i, (y, z) in enumerate(((0.36, -0.32), (0.36, -0.10), (0.36, 0.12), (0.55, -0.21), (0.55, 0.01))):
        rod(0.108, 0.46, (0.56, y, z), "M_Balken", "x", 10)
        rod(0.086, 0.475, (0.56, y, z), "M_Hellholz", "x", 10, 0.01)
    for i in range(3):
        box((0.52, 0.055, 0.24), (0.50 - i * 0.02, 0.28 + i * 0.062, 0.52), "M_Hellholz", 0.02, 1, rot=(0, (-3, 4, -2)[i], 0))
    ball(0.17, (-0.28, 0.25, 0.52), "M_Hellholz", 0.55, 10)


def pine_tree():
    lathe([(0.27, 0.0), (0.19, 0.35), (0.17, 1.5)], (0, 0, 0), "Trunk4", 8)
    for y, r, h, m in ((0.95, 1.12, 1.75, "Leaves03"), (2.00, 0.90, 1.55, "Leaves04"), (2.98, 0.66, 1.72, "Leaves03")):
        lathe([(0, y + 0.16), (r * 0.80, y), (r, y + 0.14), (r * 0.93, y + 0.32), (r * 0.52, y + h * 0.60),
               (r * 0.16, y + h * 0.94), (0, y + h)], (0, 0, 0), m, 10, wobble=0.045)


# Fell als glatte Farbe statt Pixel-Textur
FELL = {"sand": "FFC268", "ruecken": "DB9040", "dunkel": "5E3322", "creme": "FFEBC2", "maske": "6B3A26", "rosa": "F08C80",
        "nase": "4A2628", "schwarz": "1A1210", "weiss": "FFFFFF", "augweiss": "FFF8E8", "iris": "B8661C",
        "leder": "8A4A28", "tasche": "C07838", "gold": "FFC62E", "naht": "4A2C24",
        "stoff1": "2FA5AE", "stoff2": "8FD3C4", "stoff3": "E2553A", "stoff4": "8DB83F", "stoff5": "FFC04A"}

# Fellvarianten: Abweichungen von FELL. Reihenfolge = FerretLook.FELLE in Godot, die letzte gehoert dem Frettchen-Ich.
FELLE = [
    {},
    {"sand": "F2935A", "ruecken": "BC5530", "dunkel": "4A221E", "creme": "FFE6CC", "maske": "5E2A20"},                      # Zimt
    {"sand": "B87E52", "ruecken": "7C4B31", "dunkel": "38211B", "creme": "F5DFBC", "maske": "40251F", "iris": "8A4A1C"},    # Schoko
    {"sand": "FFEAC4", "ruecken": "F2CB90", "dunkel": "A56C48", "creme": "FFFAEC", "maske": "B98560", "iris": "6E8FA8"},    # Vanille
    {"sand": "CDB9A2", "ruecken": "8F7A6E", "dunkel": "41343A", "creme": "F8EDDC", "maske": "4C3C42"},                      # Asche
    {"sand": "C2D6E8", "ruecken": "6E97C4", "dunkel": "2F4468", "creme": "FFF6E6", "maske": "3A5078", "iris": "2F8FC0"},    # Silberblau
]


def ell(p, m, r):
    """Abstand zu einem Ellipsoid (genaehert), Mitte m, Halbachsen r."""
    q = (p - np.array(m)) / np.array(r)
    k = np.linalg.norm(q, axis=-1)
    k2 = np.linalg.norm(q / np.array(r), axis=-1)
    return np.where(k2 > 1e-9, k * (k - 1.0) / np.maximum(k2, 1e-9), -min(r))


def strang(p, punkte):
    """Abstand zu einer Kette aus Punkten (x, y, z, Radius): Rumpf, Beine und Schwanz."""
    d = None
    for (a, b) in zip(punkte, punkte[1:]):
        pa, ba = p - np.array(a[:3]), np.array(b[:3]) - np.array(a[:3])
        h = np.clip((pa @ ba) / (ba @ ba), 0, 1)
        n = np.linalg.norm(pa - h[..., None] * ba, axis=-1) - (a[3] + (b[3] - a[3]) * h)
        d = n if d is None else weich(d, n, 0.012)
    return d


def weich(a, b, k):
    """Weiche Vereinigung zweier Abstaende."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def zacken(p, d, liste, k=0.010):
    """Grosse Fellzacken, fest angeformt: (x, y, z, Radius) am Ansatz und an der Spitze. x != 0 gilt fuer beide Seiten."""
    for a, b in liste:
        for s in ((-1, 1) if a[0] or b[0] else (0,)):
            d = weich(d, strang(p, [(s * a[0], *a[1:]), (s * b[0], *b[1:])]), k)
    return d


def frettchen_teile(p):
    """Abstand je Knochen. Vorn ist -Y, oben +Z. Gleiche Regeln wie bei den Haeusern: wenige, grosse, runde Formen."""
    t = {}
    t["Body"] = strang(p, [(0, -0.185, 0.185, 0.056), (0, -0.120, 0.145, 0.068), (0, -0.03, 0.140, 0.069),
                           (0, 0.05, 0.143, 0.073), (0, 0.105, 0.133, 0.067), (0, 0.140, 0.138, 0.046)])
    t["Body"] = zacken(p, t["Body"], [((0, -0.168, 0.122, 0.024), (0, -0.218, 0.076, 0.004)),                 # Brust
                                      ((0.024, -0.160, 0.122, 0.022), (0.030, -0.200, 0.082, 0.004))])
    kopf = ell(p, (0, -0.238, 0.262), (0.096, 0.084, 0.077))
    kopf = weich(kopf, strang(p, [(0, -0.285, 0.236, 0.048), (0, -0.328, 0.229, 0.035)]), 0.020)        # breite Schnauze
    for s in (-1, 1):
        kopf = weich(kopf, ell(p, (s * 0.056, -0.240, 0.232), (0.045, 0.050, 0.041)), 0.022)       # Backen
        kopf = weich(kopf, ell(p, (s * 0.016, -0.333, 0.219), (0.021, 0.021, 0.019)), 0.008)        # Lefzen
    t["Head"] = zacken(p, kopf, [((0.080, -0.235, 0.244, 0.021), (0.119, -0.184, 0.232, 0.004)),               # Wangen
                                 ((0.074, -0.232, 0.218, 0.020), (0.104, -0.182, 0.194, 0.004)),
                                 ((0, -0.250, 0.326, 0.019), (0, -0.186, 0.362, 0.004)),                       # Schopf
                                 ((0.020, -0.236, 0.324, 0.017), (0.024, -0.176, 0.345, 0.004))])
    for s, o, v, h in ((-1, "EarL", "LegFL", "LegBL"), (1, "EarR", "LegFR", "LegBR")):
        ohr = ell(p, (s * 0.074, -0.222, 0.326), (0.033, 0.018, 0.032))
        t[o] = np.maximum(ohr, -ell(p, (s * 0.076, -0.244, 0.330), (0.021, 0.017, 0.021)))
        x = s * 0.049
        vorn = strang(p, [(x * 0.9, -0.120, 0.112, 0.040), (x, -0.116, 0.060, 0.032), (x, -0.120, 0.030, 0.028)])
        hinten = weich(ell(p, (x * 0.93, 0.098, 0.104), (0.040, 0.053, 0.053)),
                       strang(p, [(x * 1.04, 0.092, 0.068, 0.033), (x * 1.08, 0.112, 0.040, 0.028), (x * 1.08, 0.106, 0.028, 0.026)]), 0.018)
        for k, d, my, ly in ((v, vorn, -0.136, 0.036), (h, hinten, 0.086, 0.043)):
            m = x * (1.04 if k == v else 1.12)
            d = weich(d, ell(p, (m, my, 0.020), (0.031, ly, 0.021)), 0.012)
            for z in (-1, 0, 1):                                                                        # drei dicke Zehen
                d = weich(d, ell(p, (m + z * 0.0190, my - ly * 0.72 + abs(z) * 0.007, 0.0165), (0.0125, 0.0185, 0.0165)), 0.0030)
            ansatz = ((0.052, -0.098, 0.104, 0.021), (0.066, -0.056, 0.084, 0.004)) if k == v else ((0.054, 0.120, 0.104, 0.024), (0.068, 0.176, 0.084, 0.004))
            t[k] = np.where(p[..., 0] * s > 0, zacken(p, d, [ansatz]), d)                                # Ellbogen, Keule
    t["Tail1"] = strang(p, [(0, 0.145, 0.140, 0.041), (0, 0.205, 0.146, 0.045)])
    t["Tail2"] = strang(p, [(0, 0.205, 0.146, 0.045), (0, 0.272, 0.168, 0.057), (0, 0.340, 0.212, 0.018)])  # dicker Buschschwanz
    t["Tail2"] = zacken(p, t["Tail2"], [((0.030, 0.258, 0.160, 0.028), (0.068, 0.318, 0.172, 0.004)),
                                        ((0, 0.255, 0.140, 0.030), (0, 0.325, 0.136, 0.004)),
                                        ((0, 0.236, 0.196, 0.028), (0, 0.268, 0.252, 0.004)),
                                        ((0.026, 0.290, 0.186, 0.024), (0.046, 0.342, 0.212, 0.004))])
    return t


def koerper_abstand(p):
    t = frettchen_teile(p)
    d = t["Body"]
    for k, w in (("Head", 0.022), ("LegFL", 0.020), ("LegFR", 0.020), ("LegBL", 0.022), ("LegBR", 0.022),
                 ("Tail1", 0.025), ("Tail2", 0.012), ("EarL", 0.006), ("EarR", 0.006)):
        d = weich(d, t[k], w)
    return d


def huelle(f, lo, hi, s):
    """Oberflaeche f = 0 als Vierecke (Surface Nets)."""
    ax = [np.arange(lo[i], hi[i] + s, s) for i in range(3)]
    d = f(np.stack(np.meshgrid(*ax, indexing="ij"), -1))
    n = np.array(d.shape) - 1
    summe, zahl = np.zeros((*n, 3)), np.zeros(n)
    ecke = lambda o: d[o[0]:n[0] + o[0], o[1]:n[1] + o[1], o[2]:n[2] + o[2]]
    for a in range(3):
        for u in (0, 1):
            for v in (0, 1):
                o = [u, v]
                o.insert(a, 0)
                e = list(o)
                e[a] = 1
                d0, d1 = ecke(o), ecke(e)
                w = (d0 < 0) != (d1 < 0)
                q = np.where(w, d0 / np.where(w, d0 - d1, 1), 0)
                for i in range(3):
                    summe[..., i] += np.where(w, q if i == a else o[i], 0)
                zahl += w
    an = zahl > 0
    nr = np.full(n, -1)
    nr[an] = np.arange(an.sum())
    zelle = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1)
    vs = np.array(lo) + (zelle[an] + summe[an] / zahl[an][:, None]) * s
    fs = []
    for a in range(3):
        b, c = (a + 1) % 3, (a + 2) % 3
        nach = np.roll(d, -1, a)
        w = (d < 0) != (nach < 0)
        for i in np.argwhere(w):
            if i[a] >= n[a] or i[b] < 1 or i[c] < 1 or i[b] >= n[b] or i[c] >= n[c]:
                continue
            q = []
            for u, v in ((1, 1), (0, 1), (0, 0), (1, 0)):
                j = i.copy()
                j[b] -= u
                j[c] -= v
                q.append(int(nr[tuple(j)]))
            fs.append(q if d[tuple(i)] < 0 else q[::-1])
    return vs, fs


def fellfarbe(p, fell=FELL):
    """Erdige Zeichnung: dunkler Ruecken, dunkle Beine und Schwanzspitze, helle Schnauze, kraeftige Augenmaske."""
    c = {k: np.array(lin(v)[:3]) for k, v in fell.items()}
    teile = frettchen_teile(p)
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    z0 = np.sin(y * 170 + 3 * np.sin(z * 140)) * 0.5 + np.sin(p[:, 0] * 280 + y * 80) * 0.5
    st = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
    mix = lambda f, ziel, m: f + (c[ziel] - f) * m[:, None]
    f = np.tile(c["sand"], (len(p), 1))
    ohr = np.minimum(teile["EarL"], teile["EarR"]) < teile["Head"]
    kopf = (teile["Head"] < teile["Body"]) & ~ohr
    rumpf = ~kopf & ~ohr
    # klare Farbflaechen mit weicher, aber schmaler Kante
    f = mix(f, "ruecken", rumpf * st(0.176, 0.190, z + z0 * 0.003))
    f = mix(f, "creme", rumpf * (1 - st(0.088, 0.100, z)) * (1 - st(0.028, 0.038, x)))
    f = mix(f, "creme", rumpf * (1 - st(-0.178, -0.166, y)) * (1 - st(0.168, 0.184, z)) * (1 - st(0.042, 0.054, x)))
    f = mix(f, "dunkel", rumpf * (1 - st(0.064, 0.076, z + z0 * 0.003)))
    f = mix(f, "dunkel", st(0.243, 0.258, y + 0.35 * (z - 0.17) + z0 * 0.004))
    f = mix(f, "ruecken", kopf * st(0.303, 0.314, z - 0.12 * x + z0 * 0.002))
    gesicht = kopf * (1 - st(-0.268, -0.256, y))
    f = mix(f, "creme", gesicht * (1 - st(0.303, 0.312, z - 0.12 * x)))
    band = ((x - 0.050) / 0.040) ** 2 + ((z - 0.264 + 0.30 * (x - 0.050)) / 0.0335) ** 2                  # Augenmaske
    f = mix(f, "maske", kopf * (1 - st(-0.232, -0.222, y)) * (1 - st(0.86, 1.10, band)))
    innen = ((x - 0.076) / 0.021) ** 2 + ((z - 0.330) / 0.021) ** 2
    return mix(f, "rosa", ohr * (y < -0.228) * (1 - st(0.85, 1.10, innen)))


def oberflaeche(mitte, richtung, weite=0.16):
    """Erster Austritt aus dem Koerper von mitte aus, in Richtung richtung (je Zeile)."""
    q = np.linspace(0, weite, 260)
    p = mitte[:, None, :] + richtung[:, None, :] * q[None, :, None]
    d = koerper_abstand(p)
    return q[np.argmax(d > 0, axis=1)]


HALS, HALS_ACHSE = (0, -0.176, 0.178), (0, -0.80, 0.60)


def ring_am_koerper(mitte, achse, breite, dicke, n=26):
    """Band rund um den Koerper, genau auf der Oberflaeche (Blender-Achsen). Je Stelle vier Punkte: innen, aussen, aussen, innen."""
    achse = np.array(achse, float) / np.linalg.norm(achse)
    e1 = np.array([1.0, 0, 0])
    e2 = np.cross(achse, e1)
    w = np.arange(n) * 2 * math.pi / n
    ri = np.cos(w)[:, None] * e1 + np.sin(w)[:, None] * e2
    ab = np.max([oberflaeche(np.array(mitte) + achse * k * breite / 2 + 0 * ri, ri) for k in (-1, 0, 1)], axis=0)
    vs = []
    for i in range(n):
        for k, d in ((-1, -0.004), (-1, dicke), (1, dicke), (1, -0.004)):
            vs.append(np.array(mitte) + achse * k * breite / 2 + ri[i] * (ab[i] + d))
    return vs, [(4 * i + k, 4 * i + k + 1, 4 * ((i + 1) % n) + k + 1, 4 * ((i + 1) % n) + k) for i in range(n) for k in range(3)]


def brust(x, z, d):
    """Punkt vorn auf der Brust, um d abgehoben (Blender-Achsen)."""
    a = float(oberflaeche(np.array([[x, -0.120, z]]), np.array([[0, -1.0, 0]]))[0])
    return np.array([x, -0.120 - a - d, z])


def ferret():
    """Formt den Koerper neu. Skelett und Bewegungen kommen aus der vorhandenen ferret.glb und bleiben unveraendert."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(ASSETS, "ferret.glb"))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.data.objects.remove(o)
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)
    for im in list(bpy.data.images):
        bpy.data.images.remove(im)
    if "Brust" not in rig.data.bones:                                  # v16.25: biegsamer Ruecken und ein Knochen, der Werkzeug fuehrt
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        eb = rig.data.edit_bones
        for name, a, b, eltern in (("Brust", (0, -0.030, 0.145), (0, -0.110, 0.155), "Body"), ("Werkzeug", (0, 0, 0), (0, 0, 0.1), "Root")):
            n = eb.new(name)
            n.head, n.tail, n.parent = a, b, eb[eltern]
        for k in ("Head", "LegFL", "LegFR"):
            eb[k].use_connect = False
            eb[k].parent = eb["Brust"]
        bpy.ops.object.mode_set(mode="OBJECT")
    fell = bpy.data.materials.new("Fell")
    fell.use_nodes = True
    struktur(fell, "Fell", (1, 1, 1, 1))
    glatt = bpy.data.materials.new("Glatt")
    glatt.use_nodes = True
    stoff = glatt.copy()
    stoff.name = "Stoff"
    farbe_ = glatt.copy()                                              # diese Flaeche faerbt FerretLook.gd im Spiel ein
    farbe_.name = "Farbe"
    for m, r in ((fell, 0.85), (glatt, 0.25), (stoff, 0.75), (farbe_, 0.75)):
        next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Roughness"].default_value = r
        if m != fell:
            next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (1, 1, 1, 1)

    vs, fs = huelle(koerper_abstand, (-0.125, -0.385, -0.012), (0.125, 0.375, 0.380), 0.0046)
    me = bpy.data.meshes.new("Frettchen")
    me.from_pydata([tuple(v) for v in vs], [], fs)
    ob = bpy.data.objects.new("Frettchen", me)                         # nicht mesh(): hier gelten Blender-Achsen
    bpy.context.collection.objects.link(ob)
    for v in ob.data.vertices:
        v.co.z = max(v.co.z, 0.0)
    ob.data.materials.append(fell)
    grob = ob.vertex_groups.new(name="grob")                           # Gesicht und Pfoten feiner lassen (Augenmaske, Zehen, Ohren)
    for v in ob.data.vertices:
        x, y, z = v.co
        gesicht = y < -0.228 and 0.225 < z < 0.318 and abs(x) < 0.098
        grob.add([v.index], 0.12 if gesicht else 0.30 if z < 0.050 or (z > 0.300 and abs(x) > 0.045) else 1.0, "REPLACE")
    md = ob.modifiers.new("d", "DECIMATE")
    md.vertex_group = "grob"
    md.ratio = 5600 / sum(len(q) - 2 for q in fs)
    anwenden(ob)
    ob.vertex_groups.clear()
    co = np.array([v.co[:] for v in ob.data.vertices])
    farbton(ob, 1.0)                                                   # erst nur Schatten, das Fell kommt am Ende je Variante dazu
    def brustanteil(y):
        """Wie stark ein Punkt am Rumpf der Brust folgt: hinten gar nicht, vorn ganz, dazwischen weich."""
        q = np.clip((-np.asarray(y, float) + 0.050) / 0.150, 0, 1)
        return q * q * (3 - 2 * q)

    def gewichte(o, ref):
        """Naechster Knochen, an den Uebergaengen weich. ref: Punkt am Koerper, zu dem ein Eckpunkt gehoert."""
        teile = frettchen_teile(ref)
        namen = list(teile)
        ab = np.stack([teile[k] for k in namen], 1)
        g = np.exp(-(ab - ab.min(1, keepdims=True)) / 0.007)
        g[g < 0.04] = 0
        g /= g.sum(1, keepdims=True)
        rumpf, b = namen.index("Body"), brustanteil(ref[:, 1])
        namen.append("Brust")
        g = np.concatenate([g, g[:, rumpf:rumpf + 1] * b[:, None]], 1)
        g[:, rumpf] *= 1 - b
        for i, k in enumerate(namen):
            vg = o.vertex_groups.new(name=k)
            for v in np.nonzero(g[:, i])[0]:
                vg.add([int(v)], float(g[v, i]), "REPLACE")
    gewichte(ob, co)
    lay = ob.data.uv_layers.new(name="UVMap")
    for q in ob.data.polygons:                                         # Fellstriche laufen am Rumpf entlang, an Beinen abwaerts
        n = [abs(c) for c in q.normal]
        ax = n.index(max(n))
        bein = q.center.z < 0.075
        for li in q.loop_indices:
            x, y, z = co[ob.data.loops[li].vertex_index]
            uv = {0: (z, y) if bein else (y, z), 1: (z, x), 2: (y, x)}[ax]
            lay.data[li].uv = (uv[0] * 5.0, uv[1] * 5.0)
    teil = []                                                          # Gesicht: (Netz, Name der Farbe)
    gruppen, gruppe = {}, "Halsband"                                   # Kleidung, jede Gruppe wird ein eigenes Netz

    def dazu(name, vs, fs, material, farben, ref=None, ton=None):
        """Zusatzteil mit Farbe je Eckpunkt, haengt starr am Rumpf oder am Knochen ref."""
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in vs], [], fs)
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        o.data.materials.append(material)
        a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for d, c in zip(a.data, farben):
            d.color = (*c[:3], 1.0)
        if ref:
            o.vertex_groups.new(name=ref).add(list(range(len(vs))), 1.0, "REPLACE")
        else:                                                          # Stoff biegt sich mit dem Ruecken, Kaesten und Rollen bleiben steif
            b = brustanteil([v[1] for v in vs])
            if name in ("Kasten", "Rolle", "Schnalle"):
                b[:] = b.mean()
            k, r = o.vertex_groups.new(name="Body"), o.vertex_groups.new(name="Brust")
            for i, q in enumerate(b):
                k.add([i], float(1 - q), "REPLACE")
                r.add([i], float(q), "REPLACE")
        if ton:
            teil.append((o, ton))
        else:
            gruppen.setdefault(gruppe, []).append(o)
        return o

    def gurt(mitte, achse, breite, dicke, farbe, material=stoff):
        vs, fs = ring_am_koerper(mitte, achse, breite, dicke)
        c = np.array(lin(FELL[farbe])[:3])
        dazu("Gurt", vs, fs, material, [c * (0.75 if i % 4 in (0, 3) else 1.05) for i in range(len(vs))])

    gurt(HALS, HALS_ACHSE, 0.026, 0.0090, "leder")
    gruppe = "Gurt"
    gurt((0, -0.050, 0.140), (0, 1, 0), 0.024, 0.0100, "leder")

    def decke(y0, y1, w0, w1, hoch, ny, nw):
        y, w = np.linspace(y0, y1, ny + 1), np.radians(np.linspace(w0, w1, nw + 1))
        yy, ww = [a.ravel() for a in np.meshgrid(y, w, indexing="ij")]
        ri = np.stack([np.sin(ww), 0 * ww, np.cos(ww)], 1)
        m = np.stack([0 * yy, yy, 0 * yy + 0.140], 1)
        vs = m + ri * (oberflaeche(m, ri) + hoch)[:, None]
        return vs, [(i * (nw + 1) + k, (i + 1) * (nw + 1) + k, (i + 1) * (nw + 1) + k + 1, i * (nw + 1) + k + 1) for i in range(ny) for k in range(nw)]
    gruppe = "Decke"
    # Flickendecke: dunkle Unterlage, darauf Flicken mit Fugen dazwischen (= Naehte)
    vs, fs = decke(-0.040, 0.082, -74, 74, 0.0050, 5, 12)
    dazu("Decke", vs, fs, stoff, [lin(FELL["naht"])] * len(vs))
    farben = ("stoff1", "stoff3", "stoff2", "stoff4", "stoff5", "stoff1", "stoff2", "stoff3", "stoff4", "stoff1", "stoff5", "stoff2")
    rng = np.random.default_rng(5)
    for i in range(2):
        for k in range(3):
            y0, w0 = -0.036 + i * 0.0570, -70 + k * 46.7
            vs, fs = decke(y0 + 0.0020, y0 + 0.0550, w0 + 1.8, w0 + 44.9, 0.0095, 3, 4)
            dazu("Flicken", vs, fs, stoff, [np.array(lin(FELL[farben[i * 3 + k]])[:3]) * rng.uniform(0.85, 1.12) for _ in vs])

    def kasten(m, r, farbe, bevel=0.35):
        bpy.ops.mesh.primitive_cube_add(size=2.0)
        o = bpy.context.object
        for v in o.data.vertices:
            v.co = [m[i] + v.co[i] * r[i] for i in range(3)]
        md = o.modifiers.new("b", "BEVEL")
        md.width, md.segments = min(r) * 2 * bevel, 1
        anwenden(o)
        vs, fs = [v.co[:] for v in o.data.vertices], [tuple(q.vertices) for q in o.data.polygons]
        bpy.data.objects.remove(o)
        dazu("Kasten", vs, fs, stoff, [lin(FELL[farbe])] * len(vs))
    gruppe = "Taschen"
    for s in (-1, 1):                                                  # zwei kleine Satteltaschen am Gurt
        d = float(oberflaeche(np.array([[0, -0.050, 0.128]]), np.array([[s * 1.0, 0, 0]]))[0])
        kasten((s * (d + 0.013), -0.050, 0.122), (0.016, 0.029, 0.026), "tasche")
        kasten((s * (d + 0.0155), -0.050, 0.139), (0.0170, 0.0310, 0.013), "leder")
        kasten((s * (d + 0.0320), -0.050, 0.126), (0.0030, 0.0075, 0.0080), "gold")

    def rolle(a, b, r_, farbe, material=stoff, n=10, enden=None):
        """Dicke Rolle von a nach b."""
        a, b = np.array(a, float), np.array(b, float)
        u = (b - a) / np.linalg.norm(b - a)
        e1 = np.cross(u, [0.0, 0.31, 0.95])
        e1 /= np.linalg.norm(e1)
        e2 = np.cross(u, e1)
        vs = []
        for t_, f in ((0, 0.78), (0.06, 1.0), (0.94, 1.0), (1, 0.78)):
            vs += [a + (b - a) * t_ + (e1 * math.cos(w) + e2 * math.sin(w)) * r_ * f for w in np.arange(n) * 2 * math.pi / n]
        fs = [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(3) for i in range(n)]
        fs += [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
        c, e = lin(FELL[farbe])[:3], lin(FELL[enden or farbe])[:3]
        dazu("Rolle", vs, fs, material, [e if i < n or i >= 3 * n else c for i in range(4 * n)])

    gruppe = "Rucksack"
    gurt((0, 0.022, 0.140), (0, 1, 0), 0.016, 0.0080, "leder")
    kasten((0, 0.026, 0.236), (0.041, 0.036, 0.034), "tasche", 0.22)
    kasten((0, 0.025, 0.264), (0.044, 0.040, 0.013), "leder", 0.30)
    kasten((0, 0.068, 0.230), (0.026, 0.010, 0.019), "leder", 0.30)
    for s in (-1, 1):
        kasten((s * 0.022, -0.012, 0.244), (0.0055, 0.0040, 0.0240), "leder")
        kasten((s * 0.022, -0.016, 0.236), (0.0075, 0.0030, 0.0060), "gold")
    rolle((-0.056, 0.024, 0.291), (0.056, 0.024, 0.291), 0.0185, "weiss", farbe_)
    for s in (-1, 1):
        rolle((s * 0.030 - 0.004, 0.024, 0.291), (s * 0.030 + 0.004, 0.024, 0.291), 0.0205, "leder")

    gruppe = "Halstuch"
    gurt(HALS, HALS_ACHSE, 0.032, 0.0120, "weiss", farbe_)
    nz, nx = 7, 8                                                      # Dreieckszipfel auf der Brust
    vs, c = [], []
    for lage in (0.0125, 0.0040):
        for i in range(nz + 1):
            for k in range(nx + 1):
                q, x = i / nz, k / nx * 2 - 1
                vs.append(brust(x * 0.050 * (1 - q * 0.97), 0.146 - 0.070 * q, lage))
                c.append(np.ones(3) * (0.55 if i == nz or k in (0, nx) or lage < 0.01 else 1.0))
    m = (nz + 1) * (nx + 1)
    fs = [(i * (nx + 1) + k, i * (nx + 1) + k + 1, (i + 1) * (nx + 1) + k + 1, (i + 1) * (nx + 1) + k) for i in range(nz) for k in range(nx)]
    rand = [k for k in range(nx + 1)] + [i * (nx + 1) + nx for i in range(1, nz + 1)] + [nz * (nx + 1) + k for k in range(nx - 1, -1, -1)] + [i * (nx + 1) for i in range(nz - 1, 0, -1)]
    dazu("Zipfel", vs, fs + [(b_, a_, a_ + m, b_ + m) for a_, b_ in zip(rand, rand[1:] + rand[:1])], farbe_, c)

    def kugel(m, r_, farbe, material, nn=(0, 0, 1), n=(8, 6)):
        """Ellipsoid, r_ = (quer, quer, entlang nn)."""
        bpy.ops.mesh.primitive_uv_sphere_add(segments=n[0], ring_count=n[1], radius=1.0)
        o = bpy.context.object
        dreh = Vector((0, 0, 1)).rotation_difference(Vector(nn).normalized())
        vs = [Vector(m) + dreh @ Vector([v.co[i] * r_[i] for i in range(3)]) for v in o.data.vertices]
        fs = [tuple(q.vertices) for q in o.data.polygons]
        bpy.data.objects.remove(o)
        dazu("Kugel", vs, fs, material, [lin(FELL[farbe])] * len(vs), "Head")

    gruppe = "Blume"                                                   # grosse Bluete vor dem Ohr
    nn = Vector((0.42, -0.62, 0.66)).normalized()
    m, u = Vector((0.052, -0.268, 0.330)), nn.cross(Vector((0, 0, 1))).normalized()
    v = nn.cross(u)
    for i in range(5):
        a = math.radians(72 * i + 18)
        kugel(m + (u * math.cos(a) + v * math.sin(a)) * 0.0185, (0.0145, 0.0145, 0.0060), "weiss", farbe_, nn + (u * math.cos(a) + v * math.sin(a)) * 0.25)
    kugel(m + nn * 0.004, (0.0105, 0.0105, 0.0085), "gold", stoff, nn)
    blatt = m - u * 0.030 - v * 0.012 - nn * 0.004
    kugel(blatt, (0.0170, 0.0085, 0.0040), "stoff4", stoff, nn)

    gruppe = "Strohhut"
    prof = [(0.050, 0.0), (0.083, -0.004), (0.090, 0.000), (0.083, 0.005), (0.054, 0.008), (0.0515, 0.022), (0.050, 0.040), (0.040, 0.050), (0.0, 0.053)]
    n, vs, c = 20, [], []
    for r_, h in prof:
        for i in range(n):
            w = i * 2 * math.pi / n
            welle = 0.004 * math.sin(3 * w + 0.6) * (r_ > 0.06)
            y, z = r_ * math.sin(w) * 0.94, h + welle
            vs.append((r_ * math.cos(w), -0.226 + y * 0.985 + z * 0.17, 0.330 + z * 0.985 - y * 0.17))
            band = 0.007 < h < 0.030
            c.append(np.array(lin("F6D172" if (i % 2) else "E9BE5A")[:3]) * (0.80 if h < 0 else 1.0))
    fs = [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(len(prof) - 1) for i in range(n)]
    dazu("Hut", vs, fs, stoff, c, "Head")
    vs = []
    for r_, h in ((0.0535, 0.0075), (0.0560, 0.0100), (0.0545, 0.0220), (0.0510, 0.0230)):
        for i in range(n):
            w = i * 2 * math.pi / n
            y = r_ * math.sin(w) * 0.94
            vs.append((r_ * math.cos(w), -0.226 + y * 0.985 + h * 0.17, 0.330 + h * 0.985 - y * 0.17))
    dazu("Hutband", vs, [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(3) for i in range(n)], farbe_, [(1, 1, 1)] * len(vs), "Head")

    ecken_schatten(0.60, 0.07, 32, 0.004, [ob], [ob])
    for k, l in gruppen.items():
        ecken_schatten(0.60, 0.07, 32, 0.004, [ob] + l, l)
    gruppe = "Halsband"

    # Schnalle vorn am Halsband
    a = np.array([[0, -0.60, -0.80]])
    d = float(oberflaeche(np.array([HALS], float), a)[0])
    q, nn = Vector(HALS) + Vector(a[0]) * (d + 0.0065), Vector(a[0])
    u, v = Vector((1, 0, 0)), nn.cross(Vector((1, 0, 0)))
    for g_, h, f in ((0.0200, 0.0065, "gold"), (0.0110, 0.0090, "leder")):
        ecke = [(math.cos(math.radians(45 * i + 22.5)), math.sin(math.radians(45 * i + 22.5))) for i in range(8)]
        vs = [q + (u * x + v * y) * g_ - nn * 0.003 for x, y in ecke] + [q + (u * x + v * y) * g_ * 0.86 + nn * h for x, y in ecke]
        dazu("Schnalle", vs, [(i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i) for i in range(8)] + [tuple(range(8, 16))], glatt, [lin(FELL[f])] * 16)

    def anhaengen(o, farbe):
        o.data.materials.append(glatt)
        a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for d in a.data:
            d.color = lin(FELL[farbe])
        o.vertex_groups.new(name="Head").add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
        teil.append((o, farbe))
    def vorn(x, z):
        """Punkt der Kopfoberflaeche von vorn gesehen und seine Richtung nach aussen."""
        y = np.linspace(-0.39, -0.20, 700)
        d = koerper_abstand(np.stack([np.full(700, x), y, np.full(700, z)], 1))
        q = np.array([x, y[np.argmax(d < 0)], z])
        e = np.eye(3) * 0.003
        n = koerper_abstand(q + e) - koerper_abstand(q - e)
        return Vector(q), Vector(n).normalized()
    def aufsetzen(x, z, r, farbe, tiefe, n=(14, 9), richtung=None, dreh=0.0):
        """Flache Linse genau auf der Kopfoberflaeche. r = (breit, hoch, dick)."""
        q, nn = vorn(x, z)
        nn = richtung or nn
        u = Vector((0, 0, 1)).cross(nn).normalized()
        v = nn.cross(u)
        u, v = u * math.cos(dreh) + v * math.sin(dreh), v * math.cos(dreh) - u * math.sin(dreh)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=n[0], ring_count=n[1], radius=1.0)
        o = bpy.context.object
        for w in o.data.vertices:
            w.co = q + nn * tiefe + u * w.co.x * r[0] + v * w.co.z * r[1] + nn * w.co.y * r[2]
        o.data.flip_normals()                                          # (u, n, v) ist gespiegelt
        anhaengen(o, farbe)
        return nn
    for s in (-1, 1):                                                  # Augen: Rand, Augapfel, Iris, Pupille, Glanz, Oberlid
        x, z = s * 0.0460, 0.2660
        nn = aufsetzen(x, z, (0.0235, 0.0255, 0.0080), "schwarz", 0.0005, (12, 6))
        aufsetzen(x, z, (0.0208, 0.0228, 0.0100), "augweiss", 0.0014, (12, 6), nn)
        aufsetzen(x - s * 0.0025, z - 0.0005, (0.0182, 0.0208, 0.0062), "iris", 0.0070, (12, 6), nn)
        aufsetzen(x - s * 0.0030, z - 0.0005, (0.0132, 0.0158, 0.0036), "schwarz", 0.0110, (10, 6), nn)
        aufsetzen(x + 0.0035, z + 0.0075, (0.0050, 0.0056, 0.0022), "weiss", 0.0132, (8, 4), nn)
        aufsetzen(x - 0.0062, z - 0.0085, (0.0026, 0.0028, 0.0016), "weiss", 0.0130, (6, 4), nn)
        aufsetzen(x + s * 0.001, z + 0.0220, (0.0255, 0.0085, 0.0165), "ruecken", 0.0010, (10, 6), nn, -s * 0.16)
    aufsetzen(0, 0.2440, (0.0220, 0.0150, 0.0135), "nase", 0.0010, (12, 8))

    def linie(punkte, r_):
        """Duenne dunkle Linie auf der Schnauze."""
        ring = [vorn(a, b) for a, b in punkte]
        vs, fs, l = [], [], len(ring) - 1
        for i, (q, nn) in enumerate(ring):
            tg = (ring[min(i + 1, l)][0] - ring[max(i - 1, 0)][0]).normalized()
            b = tg.cross(nn)
            vs += [q + nn * r_ * math.cos(k * math.pi / 2) + b * r_ * math.sin(k * math.pi / 2) for k in range(4)]
            if i:
                fs += [(4 * i - 4 + k, 4 * i - 4 + (k + 1) % 4, 4 * i + (k + 1) % 4, 4 * i + k) for k in range(4)]
        dazu("Mund", vs, fs, glatt, [lin(FELL["maske"])] * len(vs), "Head", "maske")
    linie([(0, 0.231), (0, 0.223), (0, 0.215)], 0.0020)
    for s in (-1, 1):
        linie([(s * 0.0320 * i / 6, 0.2145 - 0.0045 * math.sin(math.pi * i / 6) + 0.0110 * (i / 6) ** 2) for i in range(7)], 0.0020)

    schatten = np.array([d.color[:3] for d in ob.data.color_attributes["Col"].data])

    def fertig(name, teile):
        """Teile verbinden und ans Skelett haengen."""
        for o in bpy.data.objects:
            o.select_set(o in teile)
        bpy.context.view_layer.objects.active = teile[0]
        bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        o.name = o.data.name = name
        for q in o.data.polygons:
            q.use_smooth = True
        o.parent = rig
        o.modifiers.new("Skelett", "ARMATURE").object = rig
        o.data.calc_loop_triangles()
        print("[M] %s: dreiecke=%d" % (name, len(o.data.loop_triangles)))
        return o

    def kopie(o):
        k = o.copy()
        k.data = o.data.copy()
        bpy.context.collection.objects.link(k)
        return k
    def faerben(o, farben):
        for d, c in zip(o.data.color_attributes["Col"].data, farben):
            d.color = (*c[:3], 1.0)
    netze = []
    for i, abw in enumerate(FELLE):
        fell_ = {**FELL, **abw}
        neu = [kopie(ob)] + [kopie(o) for o, _ in teil]
        faerben(neu[0], fellfarbe(co, fell_) * schatten)
        for o, (_, f) in zip(neu[1:], teil):
            faerben(o, [lin(fell_[f])] * len(o.data.vertices))
        netze.append(fertig("Fell_%d" % i if i else "Frettchen", neu))
    for o in [ob] + [o for o, _ in teil]:
        bpy.data.objects.remove(o)
    netze[0].name = "Frettchen"                                        # so heisst der Knoten in FerretLook.gd
    kleidung = [fertig(k, l) for k, l in gruppen.items()]
    print("[M] clips=%s" % sorted(a.name for a in bpy.data.actions))
    for datei, ein, bewegt in (("ferret", netze[:1], True), ("ferret_teile", netze[1:] + kleidung, False)):
        for o in bpy.data.objects:
            o.select_set(o is rig or o in ein)
        write(datei, bewegt, "ACTIONS", True)


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["house", "sawmill", "pine_tree"]
    for n in wanted:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
        bpy.context.scene.render.fps = 24
        random.seed(n)
        if n in ("ferret", "boden"):
            globals()[n]()
        else:
            globals()[n]()
            export(n, n != "pine_tree")
