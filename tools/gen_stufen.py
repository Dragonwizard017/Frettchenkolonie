"""Aussenansicht der Gebaeude je Ausbaustufe (Epochen-Plan, Phase 3 und 4).
Aufruf: blender --background --factory-startup --python tools/gen_stufen.py -- [materialien] [LUMBERJACK_1 HOUSE_3 ...]     ohne Namen: alle
Schreibt FK_3D/assets/stufen/<KENNUNG>_<Stufe>.glb ohne Bilder. Die Materialien mit ihren Mustern liegen nur einmal in materialien.glb,
das Spiel setzt sie nach dem Namen ein (rendering/StufenModelle.gd).

Jede Stufe hat ihren Baustil, derselbe wie beim Frettchenbaum:
  1 Siedlerzeit: Rundholz, Stroh, Tuch      2 Dorfzeit: Fachwerk, bunte Schindeln, Blumen      3 Eisenzeit: Naturstein, Schiefer, Eisen
  4 Eisenbahnzeit: Backstein, Blech, Rohre, Zahnraeder      5 Goldene Zeit: Marmor, Kupferdach, Gold
Die Farbe der Gebaeudegruppe (Wohnen rot, Lager pflaume ...) bleibt in jeder Stufe an First, Tuer, Laeden und Wimpel sichtbar.
Die Bausteine aus gen_gebaeude.py (haus, roof, tuer ...) werden dafuer durch die Fassungen in dieser Datei ersetzt. Ein Gebaeude aus
gen_gebaeude.py bekommt so jeden Stil von allein; EIGEN und EXTRA geben ihm je Stufe eine eigene Form oder ein Schaustueck."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import gen_modelle as M
import gen_gebaeude as G
import gen_innen, gen_innen_siedler, gen_innen_dorf, gen_innen_eisen, gen_innen_abschluss  # noqa: E401  Farben der Raeume
import gen_baum                                                          # bringt Marmor, Gold, Schiefer ... in die Palette
from gen_baum import rohr
from gen_modelle import PAL, ball, box, lathe, pivot, rod
from klein import verdichten

W, R, K, L, V, B = G.W, G.R, G.K, G.L, G.V, G.B
GRUPPEN = {W, R, K, L, V, B}
P = math.pi
STUFE = 2
GRUPPE = W                                                               # Dachfarbe des Gebaeudes, das gerade entsteht
SCHMUCK = True                                                           # Schornstein, Rohre, Wimpel am naechsten Haus

# ── Stil ────────────────────────────────────────────────────────────────

WAND = {1: "M_Rund", 2: "M_Wand", 3: "M_Mauer", 4: "M_Back", 5: "M_Marmor"}
DACH = {1: "M_Stroh", 3: "M_Schiefer", 4: "M_Blech", 5: "M_Kupfer"}
ECKE = {1: "M_Balken", 2: "M_Balken", 3: "M_Quader", 4: "M_Quader", 5: "M_Gold"}
FUSS = {1: "M_Erde", 2: "M_Stein", 3: "M_FelsDunkel", 4: "M_Dunkel", 5: "M_Marmor"}
RAHMEN = {1: "M_Balken", 2: "M_Hellholz", 3: "M_Quader", 4: "M_Eisen", 5: "M_Gold"}
PFOSTEN = {1: "M_Balken", 2: "M_Balken", 3: "M_Quader", 4: "M_Eisen", 5: "M_Marmor"}
TAUSCH = {"M_Wand": WAND, "M_WandRot": WAND, "M_WandRosa": WAND, "M_Ziegel": {3: "M_Mauer", 4: "M_Back", 5: "M_Quader"},
          "M_Stein": {3: "M_Mauer", 4: "M_Quader", 5: "M_Marmor"}, "M_Eisen": {5: "M_Messing"}}

ALT = {k: getattr(G, k) for k in ("haus", "unterstand", "kegeldach", "zeltdach", "tuer", "tor", "fenster", "sockel", "schlot", "fahne", "laterne", "werkbank", "roof")}
alt_finish, alt_gable, alt_roof, alt_struktur = M.finish, M.gable, M.roof, M.struktur


def dachfarbe(m):
    return DACH.get(STUFE, m) if m in GRUPPEN else m


# Bauten, bei denen das Tragwerk selbst aus Holz ist: Es wird mit der Stufe zu Eisen und Gold.
TRAGWERK = {"M_Balken": {4: "M_Eisen", 5: "M_Gold"}, "M_Holz": {4: "M_Rohr", 5: "M_Kupfer"}, "M_Hellholz": {4: "M_Blech", 5: "M_Quader"}, "M_Dunkel": {4: "M_Messing", 5: "M_Gold"}}
MIT_TRAGWERK = {"WATER_TOWER": 3, "OBSERVATORY": 3, "SAWMILL": 1, "DAM": 3, "RESERVOIR": 1, "AQUEDUCT": 3, "IRRIGATION": 3, "WELL": 3, "GATHERING_PLACE": 3, "GRAVEYARD": 3,
                "HUNTER_HUT": 1, "IRON_MINE": 1, "COAL_MINE": 1, "SMELTER": 1, "BLAST_FURNACE": 1, "RESEARCH_HUT": 1, "GARDEN": 7, "QUARRY": 1, "DEPOT": 1, "WATERWHEEL": 3}
                                                                         # 1 = Balken, 2 = auch Bretter, 4 = auch helles Holz (Glashaus)


def finish(ob, bevel, segs, material, *a, **k):
    t = MIT_TRAGWERK.get(G.AN, 0)
    for bit, m in ((1, "M_Balken"), (2, "M_Holz"), (2, "M_Dunkel"), (4, "M_Hellholz")):
        if material == m and t & bit and not HOLZ:
            material = TRAGWERK[m].get(STUFE, m)
    return alt_finish(ob, bevel, segs, TAUSCH.get(material, {}).get(STUFE, material), *a, **k)


HOLZ = False                                                             # True: Hier liegt wirklich Holz (Stammstapel)


def giebel(width, depth, y0, y1, x, material):
    if STUFE >= 3 and material == "M_Holz":
        material = WAND[STUFE]
    alt_gable(width, depth, y0, y1, x, "M_Holz" if STUFE == 1 else material)


def roof(material, length, half, eave_y, ridge_y, rows=4, thick=0.10, sag=0.05, spalten=7):
    """Satteldach im Stil der Stufe, der First traegt die Farbe der Gruppe."""
    if material not in GRUPPEN or STUFE == 2:
        return alt_roof(material, length, half, eave_y, ridge_y, rows, thick, sag, spalten)
    hl = length / 2
    if STUFE == 1:                                                       # Stroh: wenige dicke Lagen, dazu Stangen und Tuchband am First
        alt_roof("M_Stroh", length, half + 0.04, eave_y, ridge_y, max(2, rows - 1), 0.17, sag + 0.02, spalten + 2)
        for s in (-1, 1):
            for x in (-hl * 0.72, hl * 0.72):
                rohr([(x, ridge_y + 0.17, -s * 0.10), (x, eave_y + (ridge_y - eave_y) * 0.42 + 0.13, s * half * 0.60)], 0.026, "M_Balken", 6)
        lathe([(0.105, -hl * 0.55), (0.115, 0), (0.105, hl * 0.55)], (0, ridge_y + 0.06 - sag, 0), GRUPPE, 9, 0.02, rot=(0, 0, 90))
        return
    if STUFE == 3:                                                       # Schiefer: viele kleine Platten, Firstziegel in der Farbe der Gruppe
        alt_roof("M_Schiefer", length, half, eave_y, ridge_y, rows + 1, 0.075, sag * 0.4, spalten + 2)
        first(length, ridge_y, GRUPPE, 0.098)
        return
    m, falz = ("M_Blech", "M_Blech") if STUFE == 4 else ("M_Kupfer", "M_Kupfer")
    n = max(3, round(length / 0.26))
    for s in (-1, 1):                                                    # grosse Bleche mit stehenden Falzen
        w = math.degrees(math.atan2(ridge_y - eave_y, half))
        lang = math.hypot(half, ridge_y - eave_y) + 0.05
        cy, cz = (eave_y + ridge_y) / 2, s * half / 2
        for i in range(n):
            x = -hl + length * (i + 0.5) / n
            box((length / n - 0.012, 0.085, lang), (x, cy, cz), m, 0.02, 1, rot=(s * w, 0, 0))
        for i in range(n + 1):
            x = -hl + 0.02 + (length - 0.04) * i / n
            box((0.032, 0.15, lang), (x, cy, cz), falz, 0.012, 1, rot=(s * w, 0, 0))
    if STUFE == 4:
        rod(0.085, length + 0.05, (0, ridge_y + 0.03, 0), GRUPPE, "x", 9, 0.02)
        for x in (-hl * 0.6, 0, hl * 0.6):
            rod(0.098, 0.05, (x, ridge_y + 0.03, 0), "M_Eisen", "x", 9, 0.01)
    else:
        rod(0.075, length + 0.04, (0, ridge_y + 0.04, 0), "M_Gold", "x", 10, 0.02)
        for x in (-hl - 0.02, hl + 0.02):
            ball(0.095, (x, ridge_y + 0.06, 0), "M_Gold")
        for s in (-1, 1):                                                # Traufe in der Farbe der Gruppe
            box((length + 0.02, 0.075, 0.06), (0, eave_y - 0.01, s * (half + 0.02)), GRUPPE, 0.02, 1)


def first(length, y, material, r=0.09):
    n = max(4, round(length / 0.28))
    for k in range(n):
        rod(r + 0.006 * (k % 2), length / n + 0.03, (-length / 2 + length * (k + 0.5) / n, y + 0.035, 0), material, "x", 8, 0.022)


def sockel(b=1.76, t=1.52, h=0.24, m="M_Stein"):
    global HOLZ
    HOLZ = True                                                          # die Platte selbst tauscht nicht mit (Backsteinzeit: dunkles Pflaster)
    box((b, h, t), (0, h / 2, 0), FUSS[STUFE], 0.08, 3)
    HOLZ = False
    if STUFE == 1:                                                       # Feldsteine als Rand
        for i in range(16):
            w = 2 * P * i / 16 + 0.1
            c, s = math.cos(w), math.sin(w)
            k = 1 / max(abs(c) / (b / 2), abs(s) / (t / 2))
            ball(random.uniform(0.07, 0.11), (c * k * 0.96, h * 0.45, s * k * 0.96), "M_Fels", 0.75, 7)
    if STUFE == 5:
        box((b + 0.05, 0.05, t + 0.05), (0, h - 0.045, 0), "M_Gold", 0.02, 1)


def dampf(x, y, z, s=1.0, name="Dampf"):
    """Woelkchen steigen aus Schornstein oder Ventil auf."""
    for i in range(3):
        t = [ball(0.10 * s * (0.8 + 0.25 * i), (x + 0.03 * i, y + 0.10 * s, z), "M_Dampf", 0.9, 8)]
        p = pivot("PIV_%s_%s%d" % (G.AN, name, i), (x, y, z), t)
        ks, kp = [], []
        for f in range(0, 97, 8):
            q = (f / 96 + i / 3) % 1.0
            g_ = max(0.02, min(1.0, q * 5, (1 - q) * 2.2))
            ks.append((f, (g_, g_, g_)))
            kp.append((f, M.g((x + 0.16 * s * q, y + 0.75 * s * q, z))))
        M.clip(p, G.AN + "_Work", "scale", ks)
        q = p.animation_data.nla_tracks[-1].name                         # zweite Bewegung im selben Clip
        M.clip(p, q, "location", kp)


def wimpel(x, y, z, h=0.34, s=0.6):
    G.fahne(x, y, z, h, GRUPPE, s, "Wimpel")


def rohre(x, y0, y1, z0, z1):
    """Zwei Kupferrohre mit Handrad an der Seitenwand."""
    for i, z in enumerate((z0, z1)):
        rohr([(x, y0, z), (x, y1 - 0.12 * i, z), (x, y1 - 0.12 * i, z + (0.22 if i else -0.22))], 0.035, "M_Rohr", 7)
        rod(0.052, 0.05, (x, (y0 + y1) / 2 - 0.1 * i, z), "M_Messing", "y", 8, 0.01)
    rod(0.075, 0.025, (x + math.copysign(0.05, x), (y0 + y1) / 2 + 0.16, z0), "M_Rot", "x", 10, 0.008)


def haus(b, t, h, dach, first_y, y0=0.22, m="M_Wand", rows=4, spalten=7, ueber=0.42, eck="M_Balken"):
    global SCHMUCK
    oben = y0 + h
    if STUFE == 1:                                                       # Blockhaus
        box((b - 0.02, h, t - 0.02), (0, y0 + h / 2, 0), "M_Balken", 0.03, 1)
        r = 0.088
        n = max(3, round(h / (r * 1.8)))
        r = h / n / 1.8
        for i in range(n):
            y = y0 + r + i * r * 1.8
            for s in (-1, 1):
                for x, z, l, a in ((0, s * t / 2, b + 0.22, "x"), (s * b / 2, 0, t + 0.22, "z")):
                    rod(r, l, (x, y + (r * 0.7 if a == "z" else 0), z), "M_Rund", a, 8, 0.02)
                    rod(r * 0.72, l + 0.014, (x, y + (r * 0.7 if a == "z" else 0), z), "M_Hellholz", a, 8, 0)
        giebel(b - 0.02, t + 0.05, oben - 0.06, first_y - 0.15, 0, m)
    else:
        if STUFE >= 3 and m in ("M_Holz", "M_Hellholz"):
            m = WAND[STUFE]
        box((b, h, t), (0, y0 + h / 2, 0), m, 0.06, 2, teilen=2)
        giebel(b - 0.02, t + 0.05, oben - 0.06, first_y - 0.15, 0, m)
        for sx in (-1, 1):
            for sz in (-1, 1):
                x, z = sx * b / 2, sz * t / 2
                if STUFE in (3, 4):                                      # Eckquader, abwechselnd breit und schmal
                    n = max(3, round(h / 0.21))
                    for i in range(n):
                        q = 0.20 if i % 2 else 0.14
                        box((q, h / n - 0.012, 0.34 - q), (x - sx * (q / 2 - 0.05), y0 + h * (i + 0.5) / n, z - sz * ((0.34 - q) / 2 - 0.05)), "M_Quader", 0.022, 1)
                elif STUFE == 5:                                         # Saeule mit Goldkapitell
                    lathe([(0.10, 0), (0.10, 0.06), (0.072, 0.10), (0.062, h - 0.14), (0.075, h - 0.12)], (x, y0, z), "M_Marmor", 12)
                    lathe([(0.075, h - 0.13), (0.115, h - 0.03), (0.115, h + 0.01)], (x, y0, z), "M_Gold", 12)
                else:
                    box((0.14, h + 0.02, 0.14), (x, y0 + h / 2, z), eck, 0.045)
        for sz in (-1, 1):
            box((b + 0.10, 0.12, 0.11), (0, oben - 0.03, sz * (t / 2 + 0.03)), ECKE[STUFE] if eck == "M_Balken" else eck, 0.04)
        if STUFE == 2:                                                   # Fachwerk: Riegel und Streben an den Seiten
            for sx in (-1, 1):
                box((0.05, 0.08, t - 0.1), (sx * (b / 2 + 0.012), y0 + h * 0.52, 0), "M_Balken", 0.02, 1)
                for s in (-1, 1):
                    l = math.hypot(h * 0.42, t * 0.26)
                    box((0.045, l, 0.07), (sx * (b / 2 + 0.012), y0 + h * 0.26, s * t * 0.33), "M_Balken", 0.02, 1, rot=(s * math.degrees(math.atan2(t * 0.26, h * 0.42)), 0, 0))
        if STUFE == 3:                                                   # Eisenband
            for sz in (-1, 1):
                box((b - 0.3, 0.045, 0.03), (0, y0 + 0.10, sz * (t / 2 + 0.01)), "M_Eisen", 0.01, 1)
    roof(dach, b + ueber, t / 2 + 0.28, oben - 0.12, first_y, rows, spalten=spalten)
    if not SCHMUCK:
        return
    SCHMUCK = False                                                      # nur das Hauptgebaeude, nicht jede Gaube
    hl = (b + ueber) / 2
    if STUFE == 1:
        wimpel(-hl + 0.10, first_y + 0.06, 0, 0.30, 0.5)
    elif STUFE == 3:
        k = min(0.24, b * 0.17)
        box((k, 0.62, k), (b * 0.30, first_y - 0.02, -t * 0.20), "M_Mauer", 0.04, 2, top=0.9)
        box((k * 1.3, 0.08, k * 1.3), (b * 0.30, first_y + 0.29, -t * 0.20), "M_FelsDunkel", 0.03)
        wimpel(-hl + 0.08, first_y + 0.06, 0, 0.32, 0.55)
    elif STUFE == 4:
        rod(0.085, 0.95, (b * 0.30, first_y + 0.02, -t * 0.22), "M_Eisen", "y", 10, 0.01)
        for y in (0.20, 0.44):
            rod(0.105, 0.05, (b * 0.30, first_y + y, -t * 0.22), "M_Messing", "y", 10, 0.01)
        dampf(b * 0.30, first_y + 0.48, -t * 0.22, 1.0)
        rohre(-b / 2 - 0.07, y0 + 0.05, oben - 0.12, -t * 0.12, -t * 0.32)
        G.runde("GiebelRad", (b / 2 + 0.10, oben + 0.10, 0), G.zahnrad(b / 2 + 0.10, oben + 0.10, 0, min(0.21, t * 0.17), "x", "M_Messing", 9, 0.05), "x", 144)
    elif STUFE == 5:
        tuermchen(-b * 0.18, first_y - 0.06, 0, min(0.24, t * 0.2))


def tuermchen(x, y, z, r):
    """Laternentuermchen mit goldener Kuppel, darauf der Wimpel."""
    lathe([(r, 0), (r, 0.12), (r * 0.86, 0.14)], (x, y, z), "M_Marmor", 8, 0.01)
    lathe([(r * 0.70, 0.12), (r * 0.70, 0.40)], (x, y, z), "M_Fenster", 8)
    for i in range(8):
        w = 2 * P * i / 8
        rod(0.022, 0.30, (x + r * 0.76 * math.cos(w), y + 0.27, z + r * 0.76 * math.sin(w)), "M_Gold", "y", 6, 0)
    lathe([(0, 0.40), (r * 1.05, 0.40), (r * 1.05, 0.45), (r * 0.92, 0.55), (r * 0.62, 0.68), (r * 0.2, 0.76), (0, 0.78)], (x, y, z), "M_Kupfer", 10)
    ball(0.045, (x, y + 0.80, z), "M_Gold", n=8)
    wimpel(x, y + 0.80, z, 0.30, 0.5)


def unterstand(b, t, h, dach, first_y, y0=0.20, rueck="M_Holz", rows=3, spalten=6, m="M_Balken"):
    global SCHMUCK
    oben = y0 + h
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * b / 2, sz * t / 2
            if STUFE == 3:
                box((0.17, h, 0.17), (x, y0 + h / 2, z), "M_Mauer", 0.03)
                box((0.21, 0.07, 0.21), (x, oben - 0.03, z), "M_Quader", 0.02, 1)
            elif STUFE == 4:
                rod(0.048, h, (x, y0 + h / 2, z), "M_Eisen", "y", 9, 0)
                for y in (0.05, h * 0.5, h - 0.05):
                    rod(0.072, 0.05, (x, y0 + y, z), "M_Messing", "y", 9, 0.01)
            elif STUFE == 5:
                lathe([(0.10, 0), (0.10, 0.06), (0.068, 0.10), (0.060, h - 0.14), (0.072, h - 0.12)], (x, y0, z), "M_Marmor", 12)
                lathe([(0.075, h - 0.13), (0.11, h - 0.03), (0.11, h + 0.01)], (x, y0, z), "M_Gold", 12)
            else:
                rod(0.080 if STUFE == 1 else 0.070, h, (x, y0 + h / 2, z), m, "y", 8)
        giebel(0.09, t, oben + 0.02, first_y - 0.10, sx * b / 2, "M_Holz" if STUFE < 3 else WAND[STUFE])
    for sz in (-1, 1):
        rod(0.055, b + 0.20, (0, oben, sz * t / 2), {4: "M_Eisen", 5: "M_Gold"}.get(STUFE, m), "x", 8)
    if rueck:
        box((b, h * 0.62, 0.09), (0, y0 + h * 0.31, -t / 2), rueck if STUFE < 3 else WAND[STUFE], 0.035)
    roof(dach, b + 0.38, t / 2 + 0.26, oben, first_y, rows, spalten=spalten)
    if SCHMUCK:
        SCHMUCK = False
        if STUFE == 5:
            tuermchen(-b * 0.12, first_y - 0.06, 0, 0.19)
        elif STUFE != 2:
            wimpel(-b / 2 - 0.10, first_y + 0.06, 0, 0.30, 0.5)
        if STUFE == 4:
            rod(0.07, 0.7, (b * 0.32, first_y + 0.02, -t * 0.25), "M_Eisen", "y", 10, 0.01)
            dampf(b * 0.32, first_y + 0.36, -t * 0.25, 0.8)


def kegeldach(x, y, z, r, h, material, n=10, lagen=3, knauf="M_Gelb"):
    ALT["kegeldach"](x, y, z, r, h, dachfarbe(material), n, lagen, {5: "M_Gold", 4: "M_Messing"}.get(STUFE, knauf))
    if material in GRUPPEN and STUFE != 2:                               # Spitze in der Farbe der Gruppe
        lathe([(r * 0.30, h * 0.74), (0.03, h + 0.05), (0, h + 0.05)], (x, y + 0.02, z), material, n)


def zeltdach(b, t, y, h, material, x=0, z=0, lagen=3):
    ALT["zeltdach"](b, t, y, h, dachfarbe(material), x, z, lagen)
    if material in GRUPPEN and STUFE != 2:
        ball(0.075, (x, y + h + 0.06, z), {4: "M_Messing", 5: "M_Gold"}.get(STUFE, material), n=8)


def tuer(x, y0, z, r=0.20, h=0.38, m="M_Tuer"):
    G.bogen(x, y0, z, r + 0.07, h + 0.02, 0.10, RAHMEN[STUFE] if STUFE != 2 else "M_Balken")
    G.bogen(x, y0, z + 0.04, r, h, 0.10, GRUPPE if m == "M_Tuer" and STUFE != 2 else m)
    if STUFE == 1:
        for q in (-0.5, 0.0, 0.5):
            box((0.012, h * 1.2, 0.012), (x + r * q, y0 + h * 0.62, z + 0.092), "M_Balken", 0, 1)
    if STUFE in (3, 4):
        for y in (0.10, h * 0.85):
            box((r * 1.7, 0.045, 0.02), (x, y0 + y, z + 0.095), "M_Eisen", 0.008, 1)
    if STUFE == 5:
        ball(0.05, (x, y0 + h + r * 1.42, z + 0.05), "M_Gold", n=8)
    ball(0.032, (x + r * 0.55, y0 + h * 0.9, z + 0.10), "M_Gelb", n=8)


def tor(x, y0, z, b, h, m="M_Holz"):
    ALT["tor"](x, y0, z, b, h, m if STUFE < 4 else (GRUPPE if STUFE == 4 else "M_Hellholz"))
    if STUFE >= 3:                                                       # Sturz aus Stein, Eisen oder Gold
        box((b + 0.30, 0.13, 0.13), (x, y0 + h + 0.12, z + 0.01), {3: "M_Quader", 4: "M_Eisen", 5: "M_Gold"}[STUFE], 0.03)


def fenster(x, y, z, laden=None, kasten=False, s=1.0):
    r = RAHMEN[STUFE]
    if STUFE == 1:                                                       # kleine Luke mit Tuchklappe
        box((0.27 * s, 0.27 * s, 0.09), (x, y, z), r, 0.03)
        box((0.18 * s, 0.18 * s, 0.09), (x, y, z + 0.02), "M_Fenster", 0.02, 1)
        box((0.26 * s, 0.13 * s, 0.03), (x, y + 0.14 * s, z + 0.11), "M_Tuch", 0.012, 1, rot=(-38, 0, 0))
        return
    if STUFE == 5:                                                       # Rundbogenfenster
        G.bogen(x, y - 0.20 * s, z, 0.165 * s, 0.24 * s, 0.09, "M_Gold")
        G.bogen(x, y - 0.17 * s, z + 0.02, 0.120 * s, 0.22 * s, 0.09, "M_Fenster")
        box((0.022, 0.32 * s, 0.03), (x, y, z + 0.065), "M_Gold", 0.006, 1)
    else:
        box((0.32 * s, 0.38 * s, 0.08), (x, y, z), r, 0.03)
        box((0.23 * s, 0.29 * s, 0.08), (x, y, z + 0.02), "M_Fenster", 0.025, 1)
        for i in ((0,) if STUFE < 4 else (-0.06 * s, 0.06 * s)):
            box((0.030, 0.29 * s, 0.03), (x + i, y, z + 0.065), r, 0.01, 1)
        box((0.23 * s, 0.030, 0.03), (x, y, z + 0.065), r, 0.01, 1)
        if STUFE == 3:
            box((0.38 * s, 0.07, 0.12), (x, y - 0.21 * s, z + 0.02), "M_Quader", 0.02, 1)
    if laden and STUFE != 5:
        for q in (-1, 1):
            box((0.12 * s, 0.36 * s, 0.045), (x + q * 0.225 * s, y, z + 0.03), laden if STUFE == 2 else GRUPPE, 0.02)
    if kasten or (STUFE == 2 and s >= 0.9 and laden is None) or (STUFE == 5 and s >= 0.9):
        box((0.36 * s, 0.11, 0.13), (x, y - 0.25 * s, z + 0.075), "M_Holz" if STUFE != 5 else "M_Marmor", 0.03)
        for i, m in enumerate(("M_Bluete", "M_Blatt", "M_Bluete")):
            ball(0.055, (x + (i - 1) * 0.105 * s, y - 0.25 * s + 0.085, z + 0.085), m, n=8)


def schlot(x, z, y0, y1, b=0.26, m="M_Stein"):
    if STUFE == 4:
        rod(b * 0.42, y1 - y0, (x, (y0 + y1) / 2, z), "M_Eisen", "y", 10, 0.01)
        for y in (y1 - 0.06, y1 - 0.28):
            rod(b * 0.52, 0.06, (x, y, z), "M_Messing", "y", 10, 0.01)
    elif STUFE == 1:
        for i in range(max(2, round((y1 - y0) / 0.14))):
            ball(b * random.uniform(0.44, 0.56), (x, y0 + 0.07 + i * 0.14, z), "M_Fels", 0.75, 8)
    else:
        ALT["schlot"](x, z, y0, y1, b, {3: "M_Mauer", 5: "M_Marmor"}.get(STUFE, m))
        if STUFE == 5:
            box((b * 1.45, 0.05, b * 1.45), (x, y1 + 0.06, z), "M_Gold", 0.02, 1)


def laterne(x, y, z, h=0.0, s=1.0):
    t = ALT["laterne"](x, y, z, h, s)
    if STUFE == 5:
        t.append(ball(0.03 * s, (x, y + 0.31 * s, z), "M_Gold", n=7))
    return t


for _n in ("haus", "unterstand", "kegeldach", "zeltdach", "tuer", "tor", "fenster", "sockel", "schlot", "laterne", "roof"):
    setattr(G, _n, globals()[_n])
G.finish = M.finish = finish
G.gable = giebel
G.blockwand_alt = G.blockwand


def blockwand(b, t, y0, n, r=0.085):
    """In den frueheren Stufen Stamm auf Stamm, spaeter eine gemauerte Wand gleicher Hoehe."""
    if STUFE <= 2:
        return G.blockwand_alt(b, t, y0, n, r)
    h = n * r * 1.75
    box((b + 0.10, h, t + 0.10), (0, y0 + h / 2, 0), WAND[STUFE], 0.05, 2, teilen=2)
    return y0 + h


G.blockwand = blockwand


# ── Wohnhaus ────────────────────────────────────────────────────────────

def zelt(x, z, b, l, h, grad, m="M_Tuch", streif=None):
    """Offenes Tuchzelt auf gekreuzten Stangen."""
    def f():
        for s in (-1, 1):
            rohr([(-b / 2 - 0.06, 0, s * l / 2), (0.05, h + 0.12, s * l / 2)], 0.028, "M_Balken", 6)
            rohr([(b / 2 + 0.06, 0, s * l / 2), (-0.05, h + 0.12, s * l / 2)], 0.028, "M_Balken", 6)
            w = math.degrees(math.atan2(b / 2, h))
            k = math.hypot(b / 2, h)
            for i in range(4):
                box((0.035, k, l / 4 - 0.004), (s * b / 4, h / 2, -l / 2 + l * (i + 0.5) / 4), streif if streif and i % 2 else m, 0.012, 1, rot=(0, 0, s * w))
        rod(0.028, l + 0.16, (0, h + 0.02, 0), "M_Balken", "z", 7, 0)
        G.kiste(0, 0, -l * 0.22, 0.20, 10)
    G.mit((x, 0, z), grad, f)


def wohnhaus_1():
    sockel(1.74, 1.50, 0.14)
    G.mit((-0.08, 0, -0.12), 0, lambda: [haus(1.18, 0.96, 0.92, W, 1.96, 0.12, rows=4, spalten=6), tuer(0.0, 0.14, 0.52, 0.19, 0.36), fenster(-0.42, 0.72, 0.55), fenster(0.42, 0.72, 0.55),
                                         G.seite(lambda: fenster(0, 0.72, 0.66))])
    G.feuer(0.60, 0.13, 0.60, 0.72)
    G.stamm(0.20, 0.20, 0.68, 0.34, 0.06)
    rohr([(-0.86, 0.95, 0.52), (-0.50, 0.86, 0.62), (-0.16, 0.98, 0.56)], 0.010, "M_Sack", 5)
    rod(0.03, 0.86, (-0.80, 0.55, 0.54), "M_Balken", "y", 7)
    for i, m in enumerate(("M_Rot", "M_Tuch")):                          # Waesche
        box((0.17, 0.20, 0.015), (-0.62 + 0.24 * i, 0.76, 0.60), m, 0.01, 1)


def wohnhaus_2():
    M.house()


def wohnhaus_3():
    sockel(1.80, 1.56, 0.26)
    haus(1.42, 1.18, 1.42, W, 2.62)
    tuer(-0.26, 0.24, 0.62, 0.21, 0.42)
    fenster(0.38, 0.90, 0.61, "M_Tuer")
    fenster(0.30, 1.36, 0.61, s=0.7)
    for s in (-1, 1):
        G.seite(lambda: fenster(0, 0.92, 0.735, "M_Tuer"), s)
    box((0.62, 0.05, 0.30), (-0.26, 1.14, 0.78), "M_Schiefer", 0.02, 1, rot=(-24, 0, 0))    # Vordach auf Eisenarmen
    for x in (-0.52, 0.0):
        rohr([(x, 0.98, 0.62), (x, 1.05, 0.90)], 0.018, "M_Eisen", 6)
    laterne(0.10, 0.92, 0.74, s=0.7)
    G.busch(0.76, 0.12, 0.62, 0.17, punkte="M_Bluete")


def wohnhaus_4():
    sockel(1.82, 1.58, 0.24)
    haus(1.44, 1.18, 2.02, W, 3.14)
    box((1.60, 0.10, 1.32), (0, 1.26, 0), "M_Quader", 0.03)
    tuer(0, 0.24, 0.62, 0.21, 0.42)
    for x in (-0.47, 0.47):
        fenster(x, 0.84, 0.61, "M_Tuer")
        fenster(x, 1.74, 0.61, "M_Tuer")
    box((0.56, 0.06, 0.30), (0, 1.32, 0.76), "M_Eisen", 0.02, 1)         # Balkon aus Eisen
    for x in (-0.25, -0.125, 0, 0.125, 0.25):
        rod(0.014, 0.24, (x, 1.46, 0.89), "M_Eisen", "y", 6, 0)
    rod(0.02, 0.56, (0, 1.58, 0.89), "M_Messing", "x", 7, 0)
    fenster(0, 1.70, 0.61, s=0.9)
    laterne(-0.78, 0.98, 0.72, 0.80, 0.9)
    for s in (-1, 1):
        G.seite(lambda: fenster(0.22, 1.74, 0.745), s)


def wohnhaus_5():
    sockel(1.86, 1.62, 0.26)
    haus(1.40, 1.14, 2.10, W, 3.10, spalten=6)
    box((1.58, 0.09, 1.30), (0, 1.30, 0), "M_Gold", 0.025, 1)
    for x in (-0.36, 0.36):                                              # Vorhalle
        lathe([(0.085, 0), (0.085, 0.05), (0.058, 0.09), (0.052, 0.86), (0.08, 0.93), (0.08, 0.96)], (x, 0.24, 0.80), "M_Marmor", 12)
    box((0.96, 0.09, 0.36), (0, 1.24, 0.76), "M_Marmor", 0.03)
    for i in range(7):
        rod(0.022, 0.18, (-0.39 + 0.13 * i, 1.38, 0.90), "M_Gold", "y", 6, 0)
    rod(0.026, 0.88, (0, 1.48, 0.90), "M_Marmor", "x", 8, 0)
    tuer(0, 0.26, 0.60, 0.22, 0.44)
    G.bogen(0, 1.32, 0.59, 0.17, 0.36, 0.08, "M_Fenster")
    for x in (-0.49, 0.49):
        fenster(x, 0.84, 0.59)
        fenster(x, 1.84, 0.59)
    for s in (-1, 1):
        G.seite(lambda: [fenster(0, 0.86, 0.725), fenster(0, 1.84, 0.725)], s)
        G.busch(s * 0.74, 0.22, 0.68, 0.16)
        lathe([(0.09, 0), (0.12, 0.14)], (s * 0.74, 0.20, 0.68), "M_Gold", 10)


# ── Holzfaeller ─────────────────────────────────────────────────────────

def stapel(x, z, n=3, l=0.30, r=0.088, y0=0.14, achse="x"):
    for lage in range(n):
        for i in range(n - lage):
            d = (i - (n - lage - 1) / 2) * r * 2.02
            G.stamm(x if achse == "x" else x + d, y0 + r + lage * r * 1.75, z + d if achse == "x" else z, l, r, achse)


def hackklotz(x, z, y0=0.13):
    lathe([(0.19, 0), (0.155, 0.07), (0.15, 0.25)], (x, y0, z), "M_Balken", 11, 0.015)
    lathe([(0.125, 0.0), (0, 0.012)], (x, y0 + 0.25, z), "M_Hellholz", 11)


def axt(x, y, z, name="Axt", stiel="M_Hellholz", kopf="M_Metall"):
    t = [rod(0.022, 0.46, (x, y + 0.23, z), stiel, "y", 7, 0), box((0.17, 0.11, 0.04), (x + 0.05, y + 0.42, z), kopf, 0.012, 1, top=0.75)]
    G.schwing(name, (x, y, z), t, "z", 22, 48, -14)


def holzfaeller_1():
    sockel(1.74, 1.50, 0.12)
    zelt(-0.30, -0.20, 0.96, 1.00, 0.98, 0, "M_Tuch", R)
    hackklotz(0.46, 0.44, 0.11)
    axt(0.46, 0.37, 0.44)
    stapel(0.62, -0.34, 3, 0.42, 0.085, 0.11)
    G.feuer(-0.36, 0.12, 0.62, 0.55, name="Feuer")
    wimpel(0.24, 0.12, -0.62, 1.55, 0.7)
    for i in range(5):
        G.mit((0.10 + 0.10 * i, 0.15, 0.66 - 0.06 * (i % 2)), 37 * i, lambda: box((0.17, 0.07, 0.07), (0, 0, 0), "M_Hellholz", 0.015, 1))


def holzfaeller_2():
    G.lumberjack()
    laterne(-0.66, 0.92, 0.42, 0.78, 0.85)


def holzfaeller_3():
    """Steinhaus mit Wasserrad, das den Spalthammer hebt."""
    sockel(1.84, 1.60, 0.18)
    G.mit((-0.24, 0, -0.24), 0, lambda: [haus(1.12, 0.92, 1.16, R, 2.22, 0.16, rows=4, spalten=6), tuer(-0.22, 0.18, 0.49, 0.18, 0.36), fenster(0.28, 0.74, 0.48, s=0.85)])
    hammer(0.60, 0.40, "M_Quader", "M_Eisen")
    stapel(0.70, -0.42, 3, 0.36, 0.085, 0.16)
    hackreihe(-0.52, 0.62)


def hammer(x, z, pfosten, metall):
    """Fallhammer ueber einem Klotz: hebt sich langsam und schlaegt zu."""
    for s in (-1, 1):
        box((0.09, 1.08, 0.10), (x + s * 0.21, 0.70, z), pfosten, 0.02, 1)
    box((0.56, 0.10, 0.14), (x, 1.26, z), pfosten, 0.03)
    hackklotz(x, z, 0.16)
    t = [box((0.30, 0.20, 0.14), (x, 1.02, z), metall, 0.03), box((0.20, 0.16, 0.05), (x, 0.88, z), "M_Metall", 0.01, 1, top=1.0), rod(0.018, 0.22, (x, 1.18, z), "M_Metall", "y", 6, 0)]
    G.schieb("Hammer", (x, 1.02, z), t, [(0, (0, -0.34, 0)), (8, (0, -0.34, 0)), (52, (0, 0.02, 0)), (60, (0, 0.02, 0)), (66, (0, -0.34, 0)), (72, (0, -0.30, 0)), (76, (0, -0.34, 0)), (96, (0, -0.34, 0))])


def hackreihe(x, z, n=4):
    for i in range(n):
        G.mit((x + 0.15 * i, 0.20, z + 0.05 * (i % 2)), 25 * i, lambda: box((0.22, 0.09, 0.09), (0, 0, 0), "M_Hellholz", 0.02, 1))


def holzfaeller_4():
    """Backsteinhalle mit Dampfspalter und Laufband."""
    sockel(1.88, 1.66, 0.18)
    G.mit((-0.30, 0, -0.30), 0, lambda: [haus(1.10, 0.90, 1.36, R, 2.40, 0.16, rows=4, spalten=6), tuer(-0.24, 0.18, 0.48, 0.18, 0.38), fenster(0.26, 0.86, 0.47, s=0.9)])
    rod(0.17, 0.62, (0.60, 0.44, -0.44), "M_Eisen", "x", 14, 0.03)       # Kessel
    for x in (0.40, 0.60, 0.80):
        rod(0.182, 0.045, (x, 0.44, -0.44), "M_Messing", "x", 14, 0.01)
    rohr([(0.62, 0.60, -0.44), (0.62, 0.96, -0.40), (0.62, 1.10, 0.10)], 0.035, "M_Rohr", 7)
    hammer(0.62, 0.16, "M_Eisen", "M_Messing")
    band(-0.10, 0.66, 0.90)
    G.runde("Rad", (0.36, 1.06, 0.16), G.zahnrad(0.36, 1.06, 0.16, 0.16, "x", "M_Messing", 8, 0.05), "x", 72)


def band(x, z, l, y=0.36):
    """Laufband mit Scheiten."""
    box((l, 0.05, 0.24), (x, y, z), "M_Dunkel", 0.02, 1)
    for s in (-1, 1):
        rod(0.055, 0.28, (x + s * l / 2, y - 0.01, z), "M_Eisen", "z", 10, 0.01)
        rod(0.026, y - 0.14, (x + s * l * 0.36, 0.14 + (y - 0.14) / 2, z), "M_Eisen", "y", 7, 0)
    n = 4
    for i in range(n):
        t = [box((0.17, 0.09, 0.15), (x, y + 0.07, z), "M_Hellholz", 0.02, 1)]
        ks = []
        for f in range(0, 97, 4):
            q = (f / 96 + i / n) % 1.0
            ks.append((f, (l * (0.46 - 0.92 * q), -0.12 if q < 0.03 or q > 0.97 else 0.0, 0)))
        G.schieb("Scheit%d" % i, (x, y + 0.07, z), t, ks)


def holzfaeller_5():
    """Marmorpavillon, davor der Riesenstamm auf goldenen Boecken."""
    sockel(1.90, 1.70, 0.20)
    G.mit((-0.22, 0, -0.34), 0, lambda: [haus(1.22, 0.86, 1.36, R, 2.36, 0.18, rows=4, spalten=6), tuer(-0.26, 0.20, 0.46, 0.19, 0.40), fenster(0.28, 0.86, 0.45)])
    for x in (-0.34, 0.50):
        box((0.10, 0.26, 0.44), (x, 0.30, 0.52), "M_Gold", 0.03, top=0.75)
    G.stamm(0.08, 0.62, 0.52, 1.30, 0.215)
    for x in (-0.18, 0.32):
        rod(0.222, 0.05, (x, 0.62, 0.52), "M_Gold", "x", 14, 0.01)
    axt(0.76, 0.66, 0.52, "Axt", "M_Hellholz", "M_Gold")
    stapel(0.72, -0.44, 3, 0.34, 0.085, 0.18)


# ── Bauhof ──────────────────────────────────────────────────────────────

def bauhof_1():
    sockel(1.80, 1.58, 0.14)
    G.mit((-0.30, 0, -0.24), 0, lambda: unterstand(0.94, 0.80, 1.06, L, 1.86, 0.14, "M_Holz", 3, 5))
    G.werkbank(-0.30, -0.28, 0.12, 0.68)
    G.kran(0.52, -0.20, 0.12, 1.50, 0.28, G.last_balken, "Kran", 35)
    G.bretter(-0.46, 0.14, 0.50, 4, 0.62)
    stapel(0.42, 0.56, 2, 0.56, 0.08, 0.13)


def bauhof_2():
    G.construction_yard_2()


def bauhof_3():
    sockel(1.90, 1.70, 0.20)
    G.mit((-0.30, 0, -0.26), 0, lambda: [haus(1.16, 1.00, 1.58, L, 2.74, 0.18, rows=4, spalten=6), tor(0, 0.20, 0.52, 0.62, 0.84), fenster(0, 1.42, 0.515, s=0.8)])
    G.kran(0.62, 0.02, 0.18, 2.24, 0.26, G.last_balken, "Kran", 30)
    for i in range(6):
        box((0.26, 0.14, 0.18), (0.08 + 0.28 * (i % 3) + 0.06 * (i // 3), 0.27 + 0.14 * (i // 3), 0.66), "M_Quader", 0.025, 1)
    G.bretter(-0.58, 0.20, 0.64, 4, 0.50)


def bauhof_4():
    sockel(1.92, 1.74, 0.20)
    G.mit((-0.28, 0, -0.28), 0, lambda: [haus(1.20, 1.02, 1.80, L, 2.96, 0.18, rows=4, spalten=6), tor(0, 0.20, 0.53, 0.70, 0.90), fenster(-0.30, 1.56, 0.525, s=0.85), fenster(0.30, 1.56, 0.525, s=0.85)])
    # Dampfkran mit Gittermast
    box((0.40, 0.30, 0.40), (0.64, 0.35, 0.34), GRUPPE, 0.05)
    rod(0.12, 0.36, (0.64, 0.62, 0.34), "M_Eisen", "x", 12, 0.02)
    t = []
    for s in (-1, 1):
        t.append(rohr([(0.64 + s * 0.09, 0.70, 0.34), (0.64 + s * 0.03, 2.30, 0.60)], 0.026, "M_Eisen", 6))
    for i in range(6):
        q = (i + 0.5) / 6
        t.append(rod(0.016, 0.16 * (1 - q) + 0.05, (0.64, 0.70 + 1.60 * q, 0.34 + 0.26 * q), "M_Eisen", "x", 6, 0))
    t.append(rod(0.07, 0.10, (0.64, 2.30, 0.60), "M_Messing", "x", 10, 0.01))
    t.append(rod(0.012, 1.10, (0.64, 1.74, 0.62), "M_Dunkel", "y", 5, 0))
    t += G.last_balken(0.64, 1.10, 0.62)
    G.schwing("Kran", (0.64, 0.5, 0.34), t, "y", 26, 144)
    dampf(0.80, 0.72, 0.34, 0.6, "KranDampf")
    G.bretter(-0.50, 0.20, 0.66, 5, 0.58)


def bauhof_5():
    G.construction_office()
    box((0.40, 0.30, 0.02), (-0.0, 0.0, 0.0), "M_Blau", 0, 1)
    lathe([(0.10, 0), (0.13, 0.10)], (-0.76, 0.20, 0.70), "M_Gold", 10)
    G.busch(-0.76, 0.26, 0.70, 0.15)
    lathe([(0.10, 0), (0.13, 0.10)], (0.76, 0.20, 0.70), "M_Gold", 10)
    G.busch(0.76, 0.26, 0.70, 0.15)


# Kennung -> (Farbe der Gruppe, Funktion je Stufe)
EIGEN = {
    "HOUSE": (W, [wohnhaus_1, wohnhaus_2, wohnhaus_3, wohnhaus_4, wohnhaus_5]),
    "LUMBERJACK": (R, [holzfaeller_1, holzfaeller_2, holzfaeller_3, holzfaeller_4, holzfaeller_5]),
    "CONSTRUCTION_YARD_1": (L, [bauhof_1, bauhof_2, bauhof_3, bauhof_4, bauhof_5]),
}

def saegewerk():
    """Wie gen_modelle.sawmill, aber mit Dach und Pfosten im Stil der Stufe."""
    global HOLZ
    sockel(1.80, 1.60, 0.24)
    unterstand(1.44, 1.20, 1.14, B, 1.98, 0.24, "M_Holz", 4, 7)
    box((0.98, 0.10, 0.44), (-0.20, 0.62, 0.16), "M_Holz" if STUFE < 4 else "M_Eisen", 0.04)
    for sx in (-1, 1):
        box((0.10, 0.36, 0.36), (-0.20 + sx * 0.36, 0.42, 0.16), "M_Balken", 0.035)
    blatt = "M_Gold" if STUFE == 5 else "M_Metall"
    r = 0.24 + 0.02 * (STUFE - 2)
    disc = [rod(r, 0.035, (-0.20, 0.70, 0.30), blatt, "z", 20, 0.008), rod(0.055, 0.07, (-0.20, 0.70, 0.30), "M_Dunkel", "z", 10, 0.01)]
    disc += [box((0.07, 0.07, 0.03), (-0.20 + r * math.cos(P * i / 5), 0.70 + r * math.sin(P * i / 5), 0.30), blatt, 0.008, 1, rot=(0, 0, 36 * i + 25)) for i in range(10)]
    G.runde("Saege", (-0.20, 0.70, 0.30), disc, "z", 24)
    HOLZ = True
    G.schieb("Stamm", (-0.20, 0.77, 0.12), [rod(0.105, 0.72, (-0.20, 0.77, 0.12), "M_Balken", "x", 10), rod(0.085, 0.735, (-0.20, 0.77, 0.12), "M_Hellholz", "x", 10, 0.01)],
             [(0, (-0.16, 0, 0)), (56, (0.16, 0, 0)), (80, (-0.16, 0, 0))])
    for y, z in ((0.36, -0.32), (0.36, -0.10), (0.36, 0.12), (0.55, -0.21), (0.55, 0.01)):
        G.stamm(0.56, y, z, 0.46, 0.108)
    for i in range(2 + STUFE):
        box((0.52, 0.055, 0.24), (0.50 - i * 0.01, 0.28 + i * 0.062, 0.52), "M_Hellholz", 0.02, 1, rot=(0, (-3, 4, -2)[i % 3], 0))
    ball(0.17, (-0.28, 0.26, 0.56), "M_Hellholz", 0.55, 10)
    HOLZ = False


def lagerfeuer():
    """Versammlungsplatz: Runde ums Feuer, jede Stufe festlicher."""
    G.gathering_place()
    if STUFE == 3:
        for a in (80, 170, 260, 350):
            G.mit((0, 0, 0), a, lambda: [box((0.16, 0.44, 0.16), (0, 0.33, 0.74), "M_Mauer", 0.03), box((0.22, 0.07, 0.22), (0, 0.57, 0.74), "M_FelsDunkel", 0.02), ball(0.075, (0, 0.66, 0.74), "M_Glut", n=8)])
    if STUFE >= 4:                                                       # Lichterketten zwischen vier Masten
        m, q = ("M_Eisen", "M_Messing") if STUFE == 4 else ("M_Marmor", "M_Gold")
        e = [(0.72 * math.cos(P * (k / 2 + 0.03)), 0.72 * math.sin(P * (k / 2 + 0.03))) for k in range(4)]
        for k, (x, z) in enumerate(e):
            rod(0.045, 1.5, (x, 0.85, z), m, "y", 9, 0.01)
            ball(0.08, (x, 1.64, z), q, n=9)
            x2, z2 = e[(k + 1) % 4]
            pkt = [(x + (x2 - x) * i / 8, 1.56 - 0.24 * math.sin(P * i / 8), z + (z2 - z) * i / 8) for i in range(9)]
            rohr(pkt, 0.012, "M_Dunkel", 5)
            for i in range(1, 8, 2):
                ball(0.045, (pkt[i][0], pkt[i][1] - 0.04, pkt[i][2]), ("M_Glut", "M_Bluete", "M_Blau", "M_Gelb")[i // 2], n=7)
    if STUFE == 5:
        lathe([(0.96, 0.02), (1.0, 0.06), (0.96, 0.11)], (0, 0, 0), "M_Gold", 24)


G.saegewerk, G.lagerfeuer = saegewerk, lagerfeuer

# Kennung -> (Farbe der Gruppe, erste Stufe, Baufunktion aus gen_gebaeude.py je Stufe). Den Stil bekommen sie von den Bausteinen oben.
# Wo in Stufe 2 schon das Modell in assets/ passt, entsteht keine eigene Datei (rendering/StufenModelle.gd nimmt dann das alte).
SERIE = {
    "QUARRY": (R, 1, "quarry quarry quarry_adv quarry_adv quarry_adv"), "SAWMILL": (B, 2, "saegewerk"), "FORESTER": (R, 1, "forester"),
    "WORKSHOP": (B, 1, "workshop workshop workshop workshop_adv workshop_adv"),
    "WELL": (K, 1, "well_building"), "WATER_PUMP": (K, 2, "water_pump"), "WATER_TOWER": (K, 2, "water_tower"), "RESERVOIR": (K, 2, "reservoir"),
    "IRRIGATION": (K, 3, "irrigation"), "AQUEDUCT": (K, 3, "aqueduct"), "DAM": (B, 1, "dam dam dam dam_adv dam_adv"), "WATERWHEEL": (B, 2, "waterwheel"),
    "BERRY_GATHERER": (K, 1, "berry_gatherer"), "GARDEN": (K, 2, "garden garden garden garden_adv garden_adv"), "FARMHOUSE": (K, 2, "farmhouse"),
    "FOOD_STORE": (K, 2, "food_store"), "COOKHOUSE": (K, 2, "cookhouse"), "HUNTER_HUT": (R, 2, "hunter_hut"),
    "IRON_MINE": (R, 3, "iron_mine"), "COAL_MINE": (R, 3, "coal_mine"), "SMELTER": (B, 3, "smelter"), "BLAST_FURNACE": (B, 4, "blast_furnace"),
    "MACHINE_FACTORY": (B, 5, "machine_factory"), "DYNAMITE_WORKSHOP": (B, 3, "dynamite_workshop"),
    "STORAGE": (L, 1, "storage_building large_storage warehouse storage_adv storage_adv"), "TAVERN": (W, 2, "tavern"), "BATHHOUSE": (W, 2, "bathhouse"),
    "THEATER": (W, 3, "theater"), "NURSERY": (W, 4, "nursery"), "GATHERING_PLACE": (W, 1, "lagerfeuer"), "GRAVEYARD": (W, 1, "graveyard"),
    "RESEARCH_HUT": (V, 1, "research_hut"), "OBSERVATORY": (V, 4, "observatory"), "STATION": (V, 4, "station"), "DEPOT": (V, 4, "depot"), "STATUE": (W, 5, "statue"),
}
EINMALIG = ("STATION", "DEPOT", "MACHINE_FACTORY", "STATUE")              # nicht ausbaubar
for _k, (_g, _ab, _f) in SERIE.items():
    _f = (_f.split() * 5)[:5]
    EIGEN[_k] = (_g, [None if i + 1 < _ab or (i == 1 and _f[1] != "large_storage") else getattr(G, n) for i, n in enumerate(_f)])


def bauen(name):
    """name = KENNUNG_Stufe"""
    global STUFE, GRUPPE, SCHMUCK
    kennung, n = name.rsplit("_", 1)
    STUFE, SCHMUCK, G.AN = int(n), True, kennung
    GRUPPE, liste = EIGEN[kennung]
    f = liste[STUFE - 1]
    if f is None:
        raise SystemExit("Stufe gibt es nicht: " + name)
    f()


def leer(m, name, farbe):
    """Ohne Bild: Das Spiel ersetzt das Material ohnehin durch das aus materialien.glb."""
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = farbe


def materialien():
    """Ein kleiner Wuerfel je Material: daraus nimmt das Spiel die fertigen Materialien."""
    global STUFE
    STUFE = 2                                                            # hier wird nichts getauscht
    for i, m in enumerate(sorted(k for k in PAL if k[0] != "H")):
        ob = box((0.1, 0.1, 0.1), (0.2 * (i % 10), 0, 0.2 * (i // 10)), m, 0, 1)
        ob.name = "Muster_" + m


ALLE = ["materialien"] + ["%s_%d" % (k, i + 1) for k, (_, l) in EIGEN.items() for i, f in enumerate(l) if f]

if __name__ == "__main__":
    os.makedirs(os.path.join(M.ASSETS, "stufen"), exist_ok=True)
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ALLE:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
        bpy.context.scene.render.fps = 24
        random.seed(name)
        M.struktur = alt_struktur if name == "materialien" else leer
        if name == "materialien":
            materialien()
            M.write("stufen/materialien", False, "NLA_TRACKS")
            continue
        bauen(name)
        M.export("stufen/" + name, bool(bpy.data.actions))
        verdichten(os.path.join(M.ASSETS, "stufen", name + ".glb"), True)
