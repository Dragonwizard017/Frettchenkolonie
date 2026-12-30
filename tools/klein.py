# Macht Innenraum-Modelle klein (v16.27), gemessen auf unter die Haelfte. Wird von gen_innen.schreiben() aufgerufen.
#   unsichtbares_weg()   vor dem Zusammenfassen: Flaechen, die an einer anderen anliegen oder aussen an der Huelle sitzen
#   verdichten(pfad)     nach dem Schreiben: kleinere Zahlen fuer Ort, Richtung, Farbe und Muster, gemeinsame Muster-Bilder neben der Datei
import json
import os
import random
import struct

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def unsichtbares_weg(nah=0.03, huelle=True):
    bpy.context.view_layer.update()
    obs = [o for o in bpy.data.objects if o.type == "MESH"]
    fest = [o for o in obs if o.parent is None and not o.animation_data and o.data.materials[0].name not in ("M_Glas", "M_Wasser")]
    vs, fs = [], []
    for o in fest:
        k = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        fs += [tuple(k + i for i in p.vertices) for p in o.data.polygons]
    if not fs:
        return
    baum = BVHTree.FromPolygons(vs, fs)
    mitte = Vector((0, 0, 1.2))
    rng = random.Random(5)
    richt = []
    while len(richt) < 26:
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        if 0.1 < d.length < 1:
            richt.append(d.normalized())
    weg = ges = 0
    for o in fest:
        rot = o.matrix_world.to_3x3()
        raus = []
        for p in o.data.polygons:
            ges += 1
            n = (rot @ p.normal).normalized()
            c = o.matrix_world @ p.center
            ecken = [o.matrix_world @ o.data.vertices[i].co for i in p.vertices]
            proben = [c] + [e.lerp(c, 0.12) for e in ecken]
            if len(ecken) == 4 and p.area > 0.02:                       # grosse Flaeche: auch dazwischen nachsehen, sonst fehlt der Streifen zwischen Fenster und Pfosten
                proben += [ecken[0].lerp(ecken[1], u / 10).lerp(ecken[3].lerp(ecken[2], u / 10), v / 10) for u in range(1, 10) for v in range(1, 10)]
            if any(baum.ray_cast(q + n * 0.002, n, nah)[0] is None for q in proben):
                if not huelle or n.dot(c - mitte) <= 0:
                    continue
                if any(baum.ray_cast(c + n * 0.002, q, 60.0)[0] is not None for q in [n] + [q for q in richt if q.dot(n) > 0.15]):
                    continue
            raus.append(p.index)
        if raus:
            weg += len(raus)
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bm.faces.ensure_lookup_table()
            bmesh.ops.delete(bm, geom=[bm.faces[i] for i in raus], context="FACES")
            bm.to_mesh(o.data)
            bm.free()
            if not o.data.polygons:
                bpy.data.objects.remove(o)
    print("[M] unsichtbar: %d von %d Flaechen" % (weg, ges))


TYP = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
ZAHL = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


MUSTER = 64.0                        # so oft darf sich ein Muster je Teil hoechstens wiederholen


def verdichten(pfad, immer=False):
    """immer: Muster-Lage auch ohne Bild behalten, weil das Spiel das Material spaeter einsetzt (tools/gen_stufen.py)."""
    with open(pfad, "rb") as f:
        b = f.read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    roh = b[28 + n:]
    acc, bv = j["accessors"], j["bufferViews"]

    def lesen(i):
        a = acc[i]
        v = bv[a["bufferView"]]
        k = ZAHL[a["type"]]
        t = np.dtype(TYP[a["componentType"]])
        x = np.frombuffer(roh, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], k)
        if a.get("normalized"):
            x = x.astype("f4") / np.iinfo(t).max
        return x

    aus, neu_acc, neu_bv = bytearray(), [], []

    def ablegen(x, typ, norm=False, minmax=False, ziel=None):
        while len(aus) % 4:
            aus.append(0)
        x = np.ascontiguousarray(x)
        z = x.shape[1]
        schritt = x.itemsize * z
        if ziel == 34962 and schritt % 4:                                # Eckpunktdaten muessen auf 4 Byte liegen
            x = np.hstack([x, np.zeros((len(x), (4 - schritt % 4) // x.itemsize), x.dtype)])
        v = {"buffer": 0, "byteOffset": len(aus), "byteLength": x.nbytes}
        if ziel == 34962 and x.itemsize * x.shape[1] != schritt:
            v["byteStride"] = x.itemsize * x.shape[1]
        if ziel:
            v["target"] = ziel
        aus.extend(x.tobytes())
        neu_bv.append(v)
        a = {"bufferView": len(neu_bv) - 1, "componentType": next(k for k, t in TYP.items() if np.dtype(t) == x.dtype), "count": len(x), "type": typ}
        if norm:
            a["normalized"] = True
        if minmax:
            a["min"], a["max"] = x[:, :z].min(0).tolist(), x[:, :z].max(0).tolist()
        neu_acc.append(a)
        return len(neu_acc) - 1

    fertig, mass = {}, {}
    knoten = {}
    for i, k in enumerate(j["nodes"]):
        if "mesh" in k:
            knoten.setdefault(k["mesh"], []).append(i)
    bewegt = {c["target"]["node"] for a in j.get("animations", []) for c in a["channels"]}
    vorher = nachher = 0
    for mi, m in enumerate(j["meshes"]):
        if mi == 0:
            continue                                                    # "Leer", zeigt auf die Flaechen der anderen (gen_modelle.leeres_material)
        lo = np.min([lesen(p["attributes"]["POSITION"]).min(0) for p in m["primitives"]], 0)
        hi = np.max([lesen(p["attributes"]["POSITION"]).max(0) for p in m["primitives"]], 0)
        geht = all(i not in bewegt and not j["nodes"][i].get("children") and "matrix" not in j["nodes"][i] for i in knoten.get(mi, []))
        mitte, halb = (lo + hi) / 2, float(max((hi - lo).max() / 2, 1e-4))
        for p in m["primitives"]:
            schl = tuple(sorted(p["attributes"].items())) + (p["indices"],)
            at = p["attributes"]
            pos, nor, idx = lesen(at["POSITION"]), lesen(at["NORMAL"]), lesen(p["indices"]).ravel()
            q = np.round((pos - mitte) / halb * 32767).astype("<i2") if geht else pos.astype("<f4")
            nn = np.round(np.clip(nor, -1, 1) * 127).astype("i1")
            sp = [q.astype("f4"), nn.astype("f4")]
            uv = lesen(at["TEXCOORD_0"]) if "TEXCOORD_0" in at else None
            muster = uv is not None and (immer or j["materials"][p["material"]]["name"][:1] == "H" or "baseColorTexture" in j["materials"][p["material"]].get("pbrMetallicRoughness", {}))
            if muster:
                uv = np.round(uv * 512) / 512
                sp.append(uv)
            co = None
            if "COLOR_0" in at:
                co = np.round(np.clip(lesen(at["COLOR_0"]), 0, 1) * 255).astype("u1")
                sp.append(co.astype("f4"))
            _, erst, um = np.unique(np.hstack(sp), axis=0, return_index=True, return_inverse=True)
            um = um.ravel()
            idx = um[idx]
            ordnung, wo = np.unique(idx, return_index=True)             # Eckpunkte in der Reihenfolge der Dreiecke: laesst sich besser packen
            reihe = ordnung[np.argsort(wo)]
            lage = np.empty(len(erst), "i8")
            lage[reihe] = np.arange(len(reihe))
            idx, wahl = lage[idx], erst[reihe]
            vorher += len(pos)
            nachher += len(wahl)
            na = {"POSITION": ablegen(q[wahl], "VEC3", geht, True, 34962), "NORMAL": ablegen(nn[wahl], "VEC3", True, False, 34962)}
            if muster:
                u = uv[wahl]
                u = u - np.floor(u.min(0))
                assert u.max() < MUSTER, "Muster zu oft wiederholt"
                na["TEXCOORD_0"] = ablegen(np.round(u / MUSTER * 65535).astype("<u2"), "VEC2", True, False, 34962)
            if co is not None:
                na["COLOR_0"] = ablegen(co[wahl], "VEC4", True, False, 34962)
            ix = ablegen(idx.astype("<u2" if len(wahl) < 65535 else "<u4").reshape(-1, 1), "SCALAR", False, False, 34963)
            fertig[schl] = (na, ix)
            p["attributes"], p["indices"] = na, ix
        if geht:
            for i in knoten.get(mi, []):
                k = j["nodes"][i]
                r = np.array(k.get("rotation", [0, 0, 0, 1]), "f8")
                s = np.array(k.get("scale", [1, 1, 1]), "f8")
                v = mitte * s
                v = v + 2 * np.cross(r[:3], np.cross(r[:3], v) + r[3] * v)
                k["translation"] = (np.array(k.get("translation", [0, 0, 0]), "f8") + v).tolist()
                k["scale"] = (s * halb).tolist()
    for p in j["meshes"][0]["primitives"]:
        na, ix = fertig[tuple(sorted(p["attributes"].items())) + (p["indices"],)]
        p["attributes"], p["indices"] = na, ix
    for a in j.get("animations", []):
        for s in a["samplers"]:
            for w in ("input", "output"):
                i = s[w]
                if ("anim", i) not in fertig:
                    x = lesen(i)
                    fertig[("anim", i)] = ablegen(x.astype("<f4"), acc[i]["type"], False, w == "input")
                s[w] = fertig[("anim", i)]
    ordner = os.path.dirname(pfad)
    for i in j.get("images", []):                                       # ein Bild fuer alle Raeume statt in jeder Datei
        if "bufferView" not in i:
            continue
        v = bv[i.pop("bufferView")]
        d = roh[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        name = i["name"].removesuffix("_atlas") + (".png" if i.pop("mimeType") == "image/png" else ".jpg")
        ziel = os.path.join(ordner, name)
        if not os.path.exists(ziel):
            with open(ziel, "wb") as f:
                f.write(d)
        i["uri"] = name
    for m in j["materials"]:
        x = m.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        if x is not None:
            x.setdefault("extensions", {})["KHR_texture_transform"] = {"scale": [MUSTER, MUSTER]}
    j["accessors"], j["bufferViews"], j["buffers"] = neu_acc, neu_bv, [{"byteLength": len(aus)}]
    j["extensionsUsed"] = sorted(set(j.get("extensionsUsed", [])) | {"KHR_mesh_quantization", "KHR_texture_transform"})
    kopf = json.dumps(j, separators=(",", ":")).encode()
    kopf += b" " * (-len(kopf) % 4)
    aus += b"\0" * (-len(aus) % 4)
    with open(pfad, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(kopf) + len(aus)) + struct.pack("<I4s", len(kopf), b"JSON") + kopf + struct.pack("<I4s", len(aus), b"BIN\0") + aus)
    print("[M] verdichtet: %d kB statt %d, Eckpunkte %d statt %d" % (os.path.getsize(pfad) // 1024, len(b) // 1024, nachher, vorher))
