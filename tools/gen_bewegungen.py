# Bewegungen und Werkzeuge der Frettchen (v16.25).
#   blender --background --python tools/gen_bewegungen.py -- [clips werkzeug]      ohne Namen: beides
# "clips" schreibt die Bewegungen direkt in FK_3D/assets/ferret.glb (geht auch ohne Blender: python3 tools/gen_bewegungen.py clips),
# "werkzeug" baut FK_3D/assets/ferret_werkzeug.glb. Netz und Skelett kommen aus gen_modelle.py -- ferret.
#
# Masse: Modelleinheiten des Frettchens (x rechts, y oben, z vorne), im Spiel 2.2-fach. Jede Bewegung ist eine Funktion
# f(q) mit q = 0..1, die eine Haltung liefert. Pfoten zielen von selbst auf die Griffe des Werkzeugs, Fuesse auf den Boden.
import json
import math
import os
import struct
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HIER, "..", "FK_3D", "assets")
BILDER = 20                                                            # Stuetzstellen je Sekunde
sin, cos, pi = math.sin, math.cos, math.pi


# ── Rechnen mit Drehungen (x, y, z, w) ──────────────────────────────────────

def mul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def inv(a):
    return (-a[0], -a[1], -a[2], a[3])


def um(achse, grad):
    w = math.radians(grad) / 2
    return tuple(c * sin(w) for c in achse) + (cos(w),)


def lage(neig=0, dreh=0, kipp=0):
    """neig > 0: Nase hoch, dreh > 0: nach +x schauen, kipp: zur Seite."""
    return mul(mul(um((0, 1, 0), dreh), um((1, 0, 0), -neig)), um((0, 0, 1), kipp))


def drehe(q, v):
    r = mul(mul(q, (*v, 0)), inv(q))
    return r[:3]


def plus(a, b, s=1.0):
    return tuple(x + s * y for x, y in zip(a, b))


def lang(v):
    return math.sqrt(sum(c * c for c in v))


def von_nach(a, b):
    """Kuerzeste Drehung von Richtung a nach Richtung b."""
    la, lb = lang(a), lang(b)
    a, b = [c / la for c in a], [c / lb for c in b]
    d = sum(x * y for x, y in zip(a, b))
    if d < -0.9999:
        return um((1, 0, 0), 180)
    k = (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
    n = math.sqrt(sum(c * c for c in k) + (1 + d) ** 2)
    return (k[0] / n, k[1] / n, k[2] / n, (1 + d) / n)


def weg(q, *punkte):
    """Weicher Verlauf durch (Zeitpunkt, Wert[, "schlag"]); "schlag" beschleunigt bis zum Aufprall. Werte: Zahl oder Tupel."""
    if q <= punkte[0][0]:
        return punkte[0][1]
    for a, b in zip(punkte, punkte[1:]):
        if q <= b[0]:
            u = (q - a[0]) / max(1e-6, b[0] - a[0])
            u = u ** 2.4 if len(b) > 2 else u * u * (3 - 2 * u)
            if isinstance(a[1], tuple):
                return tuple(x + (y - x) * u for x, y in zip(a[1], b[1]))
            return a[1] + (b[1] - a[1]) * u
    return punkte[-1][1]


def welle(q, n=1, v=0.0):
    return sin(2 * pi * (n * q + v))


# ── Haltung -> Knochen ──────────────────────────────────────────────────────
HUEFTE, BRUST, KOPF = (0, -0.06, -0.13), (0, -0.005, 0.030), (0, 0.090, 0.230)
ARM, LEIB = (0.045, -0.055, 0.100), 0.105


def haltung(rumpf=(0, 0, 0), huefte=(0, 0.09, -0.13), brust=(0, 0, 0), kopf=(0, 0, 0), kopf_vor=0.0, fuesse=None, haende=None, schwanz=(0, 0), schwanz2=(0, 0),
            ohren=0.0, werkzeug=None, griffe=None, vier=False):
    """rumpf, kopf: Lage im Raum. brust: Biegung gegen den Rumpf. fuesse, haende: Ziele [(-x), (+x)] im Raum.
    werkzeug: (Ort, Drehung). griffe: Stellen am Werkzeug, die die Pfoten halten (None = Pfote folgt haende)."""
    k = {}
    rr = lage(*rumpf)
    rp = plus(huefte, drehe(rr, HUEFTE), -1)
    k["Body"] = (rp, rr, 1.0)
    br = mul(rr, lage(*brust))
    bp = plus(rp, drehe(rr, BRUST))
    k["Brust"] = (bp, br, 1.0)
    kr = lage(*kopf)
    k["Head"] = (plus(plus(bp, drehe(br, KOPF)), (0, 0, kopf_vor)), kr, 1.0)
    for s, n in ((-1, "EarL"), (1, "EarR")):
        k[n] = (None, mul(kr, lage(ohren, 0, 0)), 1.0)
    k["Tail1"] = (plus(rp, drehe(rr, (0, 0, -0.165))), lage(schwanz[0], schwanz[1]), 1.0)
    k["Tail2"] = (None, lage(schwanz[0] + schwanz2[0], schwanz[1] + schwanz2[1]), 1.0)
    fuesse = fuesse or [(-0.050, 0, -0.125), (0.050, 0, -0.125)]
    for i, (s, n) in enumerate(((-1, "LegBL"), (1, "LegBR"))):
        an = plus(rp, drehe(rr, (s * 0.045, -0.06, -0.13)))
        v = plus(fuesse[i], an, -1)
        k[n] = (an, von_nach((0, -1, 0), v), min(1.5, max(0.55, lang(v) / 0.09)))
    if werkzeug:
        k["Werkzeug"] = (werkzeug[0], werkzeug[1], 1.0)
    for i, (s, n) in enumerate(((-1, "LegFL"), (1, "LegFR"))):
        an = plus(bp, drehe(br, (s * ARM[0], ARM[1], ARM[2])))
        ziel = haende[i] if haende else None
        if griffe and griffe[i] is not None:
            ziel = plus(werkzeug[0], drehe(werkzeug[1], griffe[i]))
        if ziel is None:
            k[n] = (an, br, 1.0)
            continue
        v = plus(ziel, an, -1)
        if vier:
            k[n] = (an, von_nach((0, -1, 0), v), min(1.5, max(0.55, lang(v) / 0.09)))
        else:                                                          # der Arm behaelt die Drehung der Brust, nur die Richtung aendert sich
            k[n] = (an, mul(von_nach(drehe(br, (0, -1, 0)), v), br), min(1.75, max(0.75, lang(v) / LEIB)))
    return k


def steht(neig=62, brust=(12, 0, 0), kopf=(0, 0, 0), hoch=0.0, seit=0.0, dreh=0.0, kipp=0.0, zurueck=0.0, **mehr):
    """Aufrecht auf den Hinterpfoten, der Schwanz stuetzt hinten."""
    mehr.setdefault("fuesse", [(-0.058, 0, -0.030), (0.058, 0, -0.030)])
    mehr.setdefault("schwanz", (6, 0))
    mehr.setdefault("schwanz2", (4, 0))
    return haltung(rumpf=(neig, dreh, kipp), huefte=(seit, 0.082 + hoch, -0.045 - zurueck), brust=brust, kopf=kopf, kopf_vor=0.022, **mehr)


# ── Arbeit ──────────────────────────────────────────────────────────────────

def chop(q):
    """Axt: weit ausholen, zuschlagen, kurz stecken lassen."""
    a = weg(q, (0, 82), (0.10, 76), (0.52, -62), (0.60, -66), (0.74, 96, "schlag"), (0.80, 84), (0.86, 90), (1, 82))
    s = weg(q, (0, 0.0), (0.52, 1.0), (0.60, 1.0), (0.74, -0.35, "schlag"), (1, 0.0))
    ort = weg(q, (0, (0.005, 0.270, 0.150)), (0.52, (0.060, 0.390, 0.060)), (0.60, (0.062, 0.395, 0.055)), (0.74, (0.0, 0.245, 0.160), "schlag"), (1, (0.005, 0.270, 0.150)))
    return steht(60 + 8 * s, (10 + 10 * s, 18 * s, 0), (-14 + 10 * s, -6 * s, 0), hoch=0.012 * s, dreh=10 * s, schwanz=(6, -18 * s), ohren=-8 * s,
                 werkzeug=(ort, mul(um((0, 0, 1), -26 * max(0, s)), um((1, 0, 0), a))), griffe=[(0, -0.035, 0), (0, 0.045, 0)])


def mine(q):
    """Spitzhacke: ueber den Kopf, dann tief in den Stein."""
    a = weg(q, (0, 118), (0.12, 104), (0.50, -58), (0.60, -64), (0.73, 124, "schlag"), (0.80, 112), (0.87, 119), (1, 118))
    s = weg(q, (0, -0.8), (0.12, -0.5), (0.50, 1.0), (0.60, 1.05), (0.73, -1.0, "schlag"), (1, -0.8))
    ort = weg(q, (0, (0, 0.215, 0.165)), (0.50, (0, 0.440, 0.070)), (0.60, (0, 0.450, 0.062)), (0.73, (0, 0.205, 0.170), "schlag"), (1, (0, 0.215, 0.165)))
    return steht(58 + 11 * s, (4 + 20 * s, 0, 3 * s), (-16 + 14 * s, 0, 0), hoch=0.008 + 0.014 * s, zurueck=0.012 * s, schwanz=(6 + 5 * s, 0), ohren=-10 * max(0, s),
                 werkzeug=(ort, um((1, 0, 0), a)), griffe=[(0, -0.030, 0), (0, 0.050, 0)])


def hammer(q):
    """Drei schnelle Schlaege auf den Nagel, dann pruefender Blick."""
    a, s = 40, 0.0
    if q < 0.66:
        u = q / 0.22 % 1.0
        a = weg(u, (0, 88), (0.55, -8), (0.62, -12), (0.92, 92, "schlag"), (1, 88))
        s = weg(u, (0, 0), (0.6, 1), (0.92, -0.1, "schlag"), (1, 0))
    else:
        a = weg(q, (0.66, 88), (0.76, 30), (0.92, 30), (1, 88))
    schau = weg(q, (0.64, 0), (0.76, 1), (0.90, 1), (1, 0))
    ort = (0.052 + 0.012 * schau, 0.262 + 0.075 * s - 0.02 * schau, 0.150 - 0.030 * s - 0.03 * schau)
    return steht(60 + 3 * s, (8 + 5 * s - 6 * schau, 8 * s, 0), (-16 - 8 * schau, -6 * schau, 16 * schau), schwanz=(6, 8 * schau), ohren=6 * schau,
                 werkzeug=(ort, um((1, 0, 0), a)), griffe=[None, (0, 0.0, 0)], haende=[(-0.030, 0.255, 0.185 - 0.01 * schau), None])


def forge(q):
    """Am Amboss: ein kraeftiger Schlag, zwei kleine zum Nachklopfen."""
    a = weg(q, (0, 78), (0.30, -46), (0.36, -50), (0.47, 90, "schlag"), (0.56, 40), (0.64, 90, "schlag"), (0.72, 46), (0.80, 90, "schlag"), (0.88, 74), (1, 78))
    s = weg(q, (0, 0), (0.30, 1), (0.36, 1), (0.47, -0.25, "schlag"), (0.56, 0.3), (0.64, -0.1), (0.72, 0.25), (0.80, -0.1), (1, 0))
    ort = (0.050, 0.262 + 0.115 * max(0, s), 0.150 - 0.055 * max(0, s))
    return steht(60 + 6 * s, (8 + 10 * s, 12 * s, 0), (-20 + 6 * s, 0, 0), hoch=0.008 * s, schwanz=(6, -10 * s), ohren=-8 * max(0, s),
                 werkzeug=(ort, um((1, 0, 0), a)), griffe=[None, (0, 0, 0)], haende=[(-0.040, 0.225, 0.165), None])


def saw(q):
    """Saege: der ganze Koerper geht mit vor und zurueck."""
    s = welle(q)
    return steht(58 - 6 * s, (6 - 6 * s, 3 * s, 0), (-18 + 5 * s, 0, 4 * welle(q, 1, 0.1)), zurueck=-0.010 * s, schwanz=(6 - 3 * s, 7 * welle(q, 1, 0.25)),
                 werkzeug=((0, 0.262 - 0.012 * s, 0.158 + 0.045 * s), um((1, 0, 0), 6)), griffe=[(-0.014, 0.004, -0.004), (0.014, -0.004, 0.004)])


def stir(q):
    """Kochloeffel: grosse Kreise im Topf."""
    x, z = 0.036 * welle(q), 0.036 * welle(q, 1, 0.25)
    return steht(60 + 2 * welle(q, 1, 0.25), (8, 9 * welle(q, 1, -0.05), 0), (-24, 5 * welle(q), 7 * welle(q, 1, 0.1)), seit=0.005 * welle(q), schwanz=(6, 14 * welle(q, 1, 0.4)),
                 werkzeug=((x * 0.8, 0.300, 0.190 + z * 0.8), mul(um((0, 0, 1), -260 * x), um((1, 0, 0), 180 - 10 - 260 * z))), griffe=[(0, 0.018, 0), (0, -0.030, 0)])


def pick(q):
    """Pfluecken: eine Pfote reckt sich hoch, legt die Beere in den Korb neben sich, dann die andere."""
    l = weg(q, (0, 0), (0.20, 1), (0.28, 1), (0.42, 0), (1, 0))
    r = weg(q, (0.45, 0), (0.66, 1), (0.74, 1), (0.92, 0), (1, 0))
    korb = weg(q, (0, 0), (0.26, 0), (0.42, 1), (0.52, 0), (0.72, 0), (0.88, 1), (1, 0))
    links = weg(q, (0, (-0.040, 0.26, 0.15)), (0.20, (-0.030, 0.455, 0.150)), (0.28, (-0.030, 0.430, 0.140)), (0.42, (0.060, 0.190, 0.160)), (0.55, (-0.040, 0.26, 0.15)))
    rechts = weg(q, (0.45, (0.050, 0.24, 0.15)), (0.66, (0.036, 0.460, 0.150)), (0.74, (0.036, 0.435, 0.140)), (0.88, (0.125, 0.185, 0.110)), (1, (0.050, 0.24, 0.15)))
    haelt = links if q < 0.47 else rechts
    return steht(60 + 12 * (l + r) - 6 * korb, (8 + 14 * (l + r) - 14 * korb, 34 * korb, 6 * (r - l)), (22 * (l + r) - 26 * korb, 26 * korb, 0), hoch=0.016 * (l + r),
                 schwanz=(6, -20 * korb), werkzeug=(plus(haelt, (0, 0.012, 0.022)), um((0, 1, 0), 40)), haende=[links, rechts])


def hoe(q):
    """Hacke: vorn einschlagen und die Erde zu sich ziehen."""
    a = weg(q, (0, 112), (0.30, 52), (0.36, 48), (0.48, 116, "schlag"), (0.54, 114), (0.88, 134), (1, 112))
    ort = weg(q, (0, (0, 0.265, 0.110)), (0.30, (0, 0.350, 0.090)), (0.36, (0, 0.355, 0.085)), (0.48, (0, 0.255, 0.150), "schlag"), (0.54, (0, 0.255, 0.150)), (0.88, (0, 0.270, 0.060)), (1, (0, 0.265, 0.110)))
    s = weg(q, (0, 0), (0.33, 1), (0.48, -1, "schlag"), (0.88, 0.5), (1, 0))
    return steht(58 + 6 * s, (6 + 9 * s, -8, 0), (-22 + 5 * s, 0, 0), zurueck=0.010 * s, schwanz=(6, 8 * s),
                 werkzeug=(ort, um((1, 0, 0), a)), griffe=[(0, 0.055, 0), (0, -0.045, 0)])


def mow(q):
    """Sense: weit ausholen und die Klinge flach ueber den Boden durch die Halme ziehen."""
    d = weg(q, (0, 46), (0.16, 54), (0.46, -48, "schlag"), (0.58, -54), (1, 46))
    hebt = weg(q, (0, 0.3), (0.16, 0), (0.50, 0), (0.78, 1), (1, 0.3))
    ort = drehe(um((0, 1, 0), d), (0, 0.250 + 0.020 * hebt, 0.115))
    return steht(56 + 3 * hebt, (4, d * 0.45, 0), (-24, d * 0.35, 0), seit=0.008 * d / 50, dreh=d * 0.35, schwanz=(6, -d * 0.5), schwanz2=(4, -d * 0.25),
                 werkzeug=(ort, mul(um((0, 1, 0), d), um((1, 0, 0), 132 - 12 * hebt))), griffe=[(-0.012, 0.075, 0), (0.012, -0.040, 0)])


def sow(q):
    """Saeen: in den Korb am Arm greifen und die Koerner im Bogen ausstreuen."""
    korb = (-0.075, 0.215, 0.120)
    hand = weg(q, (0, (-0.045, 0.235, 0.130)), (0.16, (-0.045, 0.225, 0.130)), (0.34, (0.010, 0.300, 0.150)), (0.56, (0.150, 0.270, 0.130), "schlag"), (0.70, (0.150, 0.265, 0.110)), (1, (-0.045, 0.235, 0.130)))
    w = weg(q, (0, -14), (0.20, -18), (0.56, 26, "schlag"), (0.70, 24), (1, -14))
    return steht(62, (8, w * 0.6, 0), (-14, w, 0), dreh=w * 0.25, schwanz=(6, -w * 0.8), schwanz2=(4, -w * 0.4), ohren=4,
                 werkzeug=(korb, um((0, 0, 1), 4 * welle(q))), griffe=[(0, 0.030, 0), None], haende=[None, hand])


def shoot(q):
    """Bogen: anlegen, spannen, ruhig zielen, loslassen und nachschauen."""
    an = weg(q, (0, 0), (0.14, 1), (0.74, 1), (0.92, 0), (1, 0))
    zug = weg(q, (0.14, 0), (0.36, 1), (0.60, 1), (0.63, 0, "schlag"))
    ruck = weg(q, (0.60, 0), (0.63, 1), (0.74, 0))
    r = lage(4 * an - 40 * (1 - an), 30 * an)
    ort = tuple(a * an + b * (1 - an) for a, b in zip((0.045, 0.375, 0.190), (0.020, 0.260, 0.150)))
    sehne = plus(ort, drehe(r, (0.0, 0.0, -0.045 - 0.070 * zug)))
    return steht(64, (10 - 3 * zug, 12 * an, 0), (2 * an - 14 * (1 - an), 26 * an, -5 * zug), dreh=14 * an, zurueck=0.008 * zug + 0.006 * ruck, schwanz=(6, -14 * an), schwanz2=(6, 12 * welle(q, 2) * (1 - an)), ohren=10 * an,
                 werkzeug=(ort, r), griffe=[(0, 0, 0), None], haende=[None, sehne])


def giessen(q):
    """Giesskanne: ansetzen, kippen und dabei hin und her schwenken."""
    k = weg(q, (0, 0), (0.18, 1), (0.82, 1), (1, 0))
    d = 24 * welle((q - 0.18) / 0.64, 1) * k if 0.18 < q < 0.82 else 0
    ort = plus((0, 0, 0), drehe(um((0, 1, 0), d), (0, 0.265 + 0.050 * k, 0.150)))
    return steht(60 - 2 * k, (10 + 4 * k, d * 0.6, 0), (-16 - 6 * k, d, 0), schwanz=(6, -d * 0.7),
                 werkzeug=(ort, mul(um((0, 1, 0), d), um((1, 0, 0), 34 * k + 3 * welle(q, 5) * k))), griffe=[(-0.034, 0.020, -0.010), (0.034, 0.020, -0.010)])


def plant(q):
    """Setzling: auf allen vieren schnell buddeln, dann die Erde festklopfen."""
    if q < 0.60:
        u = q / 0.60
        w, an = u * 5, min(1, min(u, 1 - u) * 8)
        l, r = [(s * 0.034, 0.020 + 0.045 * max(0, sin(2 * pi * (w + v))) * an, 0.185 + 0.055 * cos(2 * pi * (w + v)) * an) for s, v in ((-1, 0), (1, 0.5))]
        return haltung((-13, 0, 2.5 * welle(u, 5) * an), (0, 0.105, -0.13), (-8, 0, 0), (-32, 0, 5 * welle(u, 5, 0.1) * an), haende=[l, r], vier=True,
                       schwanz=(26 + 6 * welle(u, 5), 0), schwanz2=(12, 18 * welle(u, 2.5)), ohren=8)
    u = (q - 0.60) / 0.40
    auf = weg(u, (0, 0), (0.16, 1), (0.86, 1), (1, 0))
    p = abs(welle(u, 1.5)) * auf
    return haltung((-13 + 6 * auf, 0, 0), (0, 0.105, -0.13), (-8 + 8 * auf + 8 * p, 0, 0), (-32 + 6 * p, 0, 8 * welle(u, 1) * auf), vier=True,
                   haende=[(-0.036, 0.016 + 0.050 * p, 0.205), (0.036, 0.016 + 0.050 * p, 0.205)], schwanz=(24, 0), schwanz2=(10, 24 * welle(u, 2) * auf), ohren=4)


def pump(q):
    """Pumpschwengel: hochgehen, mit dem Gewicht nach unten druecken."""
    s = weg(q, (0, 1), (0.10, 1), (0.48, -1), (0.56, -1), (1, 1))
    dr = um((1, 0, 0), 24 * s)
    return steht(62 + 5 * s, (8 + 12 * s, 0, 0), (-8 + 8 * s, 0, 5 * s), hoch=0.015 * s, schwanz=(6 + 3 * s, 10 * s), ohren=-6 * s,
                 werkzeug=((0, 0.300, 0.300), dr), griffe=[(-0.020, 0, -0.150), (0.020, 0, -0.150)])


def shovel(q):
    """Schaufel: unter den Haufen stechen, heben, zur Seite werfen."""
    heb = weg(q, (0, 0), (0.22, -0.2), (0.32, -0.25), (0.55, 0.7), (0.66, 1.0), (0.78, 0.9), (1, 0))
    d = weg(q, (0, 0), (0.36, 0), (0.56, 34), (0.68, 78), (0.78, 74), (1, 0))
    a = weg(q, (0, 116), (0.22, 122), (0.32, 112), (0.55, 88), (0.66, 70), (0.78, 96), (1, 116))
    vor = weg(q, (0, 0.110), (0.12, 0.085), (0.26, 0.160, "schlag"), (0.40, 0.140), (0.66, 0.160), (1, 0.110))
    ort = drehe(um((0, 1, 0), d), (0, 0.250 + 0.060 * heb, vor))
    return steht(56 + 6 * heb, (0 + 12 * heb, d * 0.55, 0), (-26 + 14 * heb, d * 0.8, 0), dreh=d * 0.25, schwanz=(6, -d * 0.4),
                 werkzeug=(ort, mul(um((0, 1, 0), d), um((1, 0, 0), a))), griffe=[(0, 0.075, 0), (0, -0.045, 0)])


def read(q):
    """Lesen: Augen wandern ueber die Zeilen, Seite umblaettern, nachdenklich aufschauen."""
    denk = weg(q, (0.66, 0), (0.74, 1), (0.90, 1), (0.98, 0))
    blatt = weg(q, (0.42, 0), (0.50, 1), (0.60, 0))
    zeile = 9 * (2 * ((q / 0.14) % 1.0) - 1) * (1 if q < 0.42 else 0) * min(1, q * 20)
    ort = (0, 0.285 - 0.018 * denk, 0.150)
    return steht(62, (10 + 4 * denk, 0, 0), (-26 + 44 * denk, zeile + 24 * denk, -10 * denk), schwanz=(6, 10 * welle(q, 2)), schwanz2=(8, 12 * welle(q, 2, -0.1)), ohren=6 * denk,
                 werkzeug=(ort, um((1, 0, 0), -34)), griffe=[(-0.052, 0.012, 0.0), None if blatt > 0.01 else (0.052, 0.012, 0.0)],
                 haende=[None, plus(ort, (0.052 - 0.090 * blatt, 0.012 + 0.030 * sin(pi * blatt), 0.012 + 0.02 * blatt))])


def sweep(q):
    """Besen: breite Zuege vor dem Koerper, der Hintern schwingt mit."""
    s = welle(q)
    v = 0.028 * abs(welle(q, 1, 0.25))
    return steht(60, (6, -16 * s, 0), (-20, 10 * s, 0), seit=-0.010 * s, dreh=-6 * s, schwanz=(6, 20 * s), schwanz2=(4, 12 * welle(q, 1, -0.1)),
                 werkzeug=((0.016 * s, 0.305 + v * 0.4, 0.120), mul(um((0, 0, 1), 26 * s), um((1, 0, 0), 180 - 24))), griffe=[(0, -0.045, 0), (0, 0.050, 0)])


def stack(q):
    """Lager: Kiste links aus dem Kasten heben, herumdrehen, rechts einraeumen."""
    d = weg(q, (0, -62), (0.14, -62), (0.42, 0), (0.60, 62), (0.80, 62), (1, -62))
    y = weg(q, (0, 0.120), (0.10, 0.120), (0.30, 0.300), (0.55, 0.300), (0.76, 0.120), (0.80, 0.120), (0.8001, 0.120), (1, 0.120))
    hand = weg(q, (0.76, 0), (0.86, 1), (0.94, 1), (1, 0))
    da = -62 if q > 0.80 else d                                        # die naechste Kiste wartet schon im linken Kasten
    b = weg(q, (0, 1), (0.10, 1), (0.30, 0), (0.55, 0), (0.76, 1), (0.88, 0.2), (1, 1))
    k = (da, y)
    ort = drehe(um((0, 1, 0), k[0]), (0, k[1], 0.185))
    vorn = [drehe(um((0, 1, 0), d), (s * 0.045, 0.16 + 0.12 * (1 - b), 0.150)) for s in (-1, 1)]
    griff = [drehe(um((0, 1, 0), d), (s * 0.056, y + 0.012, 0.185)) for s in (-1, 1)]
    return steht(58 - 16 * b, (6 - 22 * b, d * 0.45, 0), (-14 - 18 * b, d * 0.9, 0), dreh=d * 0.55, zurueck=0.020 * b, schwanz=(6, -d * 0.4),
                 werkzeug=(ort, um((0, 1, 0), k[0])), haende=[tuple(g + (v - g) * hand for g, v in zip(griff[i], vorn[i])) for i in (0, 1)])


def scout(q):
    """Fernrohr: Horizont absuchen, absetzen, staunen."""
    an = weg(q, (0, 1), (0.66, 1), (0.76, 0), (0.92, 0), (1, 1))
    d = weg(q, (0, 0), (0.18, -38), (0.30, -38), (0.54, 42), (0.66, 30), (0.78, 0), (1, 0))
    r = lage(6 * an - 12 * (1 - an), d)
    auge = plus((0, 0.500, -0.050), drehe(r, (0.044, 0.004, 0.090)))
    ort = tuple(a * an + b * (1 - an) for a, b in zip(auge, (0.030, 0.290, 0.140)))
    return steht(66, (12, d * 0.3, 0), (4 * an - 2 * (1 - an), d, -6 * (1 - an)), hoch=0.010 * an, dreh=d * 0.15, schwanz=(6, -d * 0.4), schwanz2=(6, 16 * welle(q, 3) * (1 - an)), ohren=12 * (1 - an),
                 werkzeug=(ort, r), griffe=[(-0.014, -0.016, 0.050), (0.014, -0.016, 0.010)])


def dance(q):
    """Buehne: Huefte schwingen, Pfoten in die Luft."""
    s, h = welle(q), abs(welle(q))
    return steht(66, (12, 0, 9 * s), (6, 14 * s, -10 * s), hoch=0.020 * h, seit=0.020 * s, dreh=12 * s, kipp=6 * s, schwanz=(10 + 8 * h, -30 * s), schwanz2=(10, -16 * s), ohren=8 * h,
                 fuesse=[(-0.058, 0.030 * max(0, s), -0.03), (0.058, 0.030 * max(0, -s), -0.03)],
                 haende=[(-0.100, 0.40 + 0.075 * s, 0.075), (0.100, 0.40 - 0.075 * s, 0.075)])


# ── Unterwegs und Freizeit ──────────────────────────────────────────────────

MAUL = (0, -0.024, 0.088)                                              # Stelle am Kopf, an der ein Henkel im Maul liegt


def carry(q):
    """Traben auf allen vieren, der Korb haengt am Henkel im Maul und pendelt nach."""
    h = abs(welle(q))
    def pfote(x, z, v, weit):
        return (x, 0.034 * max(0, welle(q, 1, v)), z + weit * welle(q, 1, v + 0.25))
    k = haltung((5 + 1.5 * welle(q, 2, 0.1), 0, 2.5 * welle(q)), (0.004 * welle(q), 0.092 + 0.009 * h, -0.125), (9 - 2 * h, 2 * welle(q), -2 * welle(q)), (13 - 2.5 * h, 0, 2 * welle(q, 1, 0.1)),
                kopf_vor=0.006, vier=True, fuesse=[pfote(-0.048, -0.125, 0.5, 0.045), pfote(0.048, -0.125, 0.0, 0.045)], haende=[pfote(-0.045, 0.125, 0.0, 0.042), pfote(0.045, 0.125, 0.5, 0.042)],
                schwanz=(-14 + 5 * welle(q, 2, -0.1), 9 * welle(q)), schwanz2=(-8, 12 * welle(q, 1, -0.12)), ohren=5 * h)
    ort, lage_kopf, _ = k["Head"]
    k["Werkzeug"] = (plus(ort, drehe(lage_kopf, MAUL)), mul(um((0, 0, 1), 6 * welle(q, 1, -0.12)), um((1, 0, 0), 7 * welle(q, 2, -0.15))), 1.0)
    return k


def geschwaecht(q):
    """Kraftlos schleppen: tief haengender Kopf, schleifende Pfoten, Schwanken. Beim zweiten Schritt knickt eine Vorderpfote ein."""
    s = welle(q, 2)
    knick = weg(q, (0.50, 0), (0.60, 1), (0.68, 0.9), (0.86, 0), (1, 0))
    muehe = weg(q, (0.66, 0), (0.80, 1), (0.88, 1), (1, 0))             # hebt danach kurz muehsam den Kopf
    def pfote(x, z, v, weit):
        return (x, 0.011 * max(0, welle(q, 2, v)), z + weit * welle(q, 2, v + 0.25))
    return haltung((-5 - 9 * knick, 4 * s, 7 * s + 5 * knick), (0.016 * s, 0.076 - 0.003 * abs(s), -0.125), (-10 - 6 * knick + 5 * muehe, 5 * welle(q, 2, 0.1), 4 * s),
                   (-40 - 8 * knick + 24 * muehe + 3 * welle(q, 4), 10 * welle(q, 2, 0.12), 11 * welle(q, 2, 0.08)), vier=True,
                   fuesse=[pfote(-0.058, -0.120, 0.5, 0.030), pfote(0.058, -0.120, 0.0, 0.030)], haende=[pfote(-0.056, 0.110, 0.25, 0.028), plus(pfote(0.056, 0.110, 0.75, 0.028), (0.012, 0, 0.030), knick)],
                   schwanz=(42 + 2 * s, 7 * welle(q, 2, -0.1)), schwanz2=(8, 10 * welle(q, 2, -0.2)), ohren=-20 + 6 * muehe)


def run(q):
    """Typischer Frettchengalopp: der Ruecken macht einen Buckel und streckt sich wieder."""
    s = welle(q)                                                       # +1 gebuckelt, -1 gestreckt
    c = welle(q, 1, 0.25)
    vo = [(x * 0.047, 0.040 * max(0, sin(2 * pi * (q + 0.18 + v))), 0.120 + 0.080 * cos(2 * pi * (q + 0.18 + v)) + 0.012) for x, v in ((-1, 0), (1, 0.07))]
    hi = [(x * 0.052, 0.040 * max(0, sin(2 * pi * (q - 0.28 + v))), -0.115 + 0.080 * cos(2 * pi * (q - 0.28 + v))) for x, v in ((-1, 0.05), (1, 0))]
    return haltung((13 * s + 3, 0, 0), (0, 0.098 + 0.014 * s, -0.125 + 0.022 * s), (-25 * s - 3, 0, 0), (-3 - 4 * c, 0, 0), kopf_vor=0.004, fuesse=hi, haende=vo, vier=True,
                   schwanz=(-8 + 15 * welle(q, 1, -0.12), 0), schwanz2=(6 + 16 * welle(q, 1, -0.24), 0), ohren=-10)


def idle(q):
    """Ruhig stehen: atmen, umschauen, Schwanz wippt."""
    d = weg(q, (0, 0), (0.12, 0), (0.24, 26), (0.42, 26), (0.56, -20), (0.72, -20), (0.86, 0), (1, 0))
    a = welle(q, 2)
    return haltung((0.8 * a, 0, 0), (0, 0.090 + 0.0015 * a, -0.13), (1.5 * a, d * 0.18, 0), (0 + 1.5 * a, d, -d * 0.18), schwanz=(0 + 3 * a, 9 * welle(q, 2)), schwanz2=(4, 12 * welle(q, 2, -0.1)),
                   haende=[(-0.045, 0, 0.13), (0.045, 0, 0.13)], fuesse=[(-0.045, 0, -0.13), (0.045, 0, -0.13)], vier=True, ohren=8 * weg(q, (0.20, 0), (0.24, 1), (0.30, 0)))


def misch(a, b, u):
    """Uebergang zwischen zwei Haltungen."""
    k = {}
    for n in set(a) | set(b):
        x, y = a.get(n), b.get(n)
        if x is None or y is None:
            o, r, s = x or y                                           # Werkzeug waechst beim Aufrichten in die Pfote
            k[n] = (o, r, s * max(0.001, u if x is None else 1 - u))
            continue
        qa, qb = x[1], y[1]
        if sum(p * q for p, q in zip(qa, qb)) < 0:
            qb = tuple(-c for c in qb)
        r = tuple(p + (q - p) * u for p, q in zip(qa, qb))
        l = math.sqrt(sum(c * c for c in r))
        k[n] = (None if x[0] is None or y[0] is None else tuple(p + (q - p) * u for p, q in zip(x[0], y[0])), tuple(c / l for c in r), x[2] + (y[2] - x[2]) * u)
    return k


def aufstehen(f, an=0.16, ab=0.84):
    """Beginnt und endet auf allen vieren."""
    def g(q):
        u = weg(q, (0, 0), (an, 1), (ab, 1), (1, 0))
        return f(q) if u > 0.999 else misch(idle(0), f(q), u)               # idle(0) = Stand auf vier Pfoten
    return g


def look(q):
    """Maennchen machen und neugierig umherschauen."""
    d = weg(q, (0.18, 0), (0.30, 48), (0.42, 48), (0.58, -48), (0.70, -48), (0.82, 0))
    return steht(70, (12, d * 0.25, 0), (6, d, 0), hoch=0.018, dreh=d * 0.12, schwanz=(4, -d * 0.3), schwanz2=(6, 14 * welle(q, 4)), ohren=10,
                 haende=[(-0.026, 0.300 + 0.004 * welle(q, 5), 0.105), (0.026, 0.300 + 0.004 * welle(q, 5, 0.2), 0.105)])


def groom(q):
    """Hinsetzen und mit beiden Pfoten das Gesicht putzen."""
    w = 6
    y = 0.018 * welle(q, w)
    return steht(60, (4, 0, 0), (-24 + 5 * welle(q, w, 0.1), 0, 9 * welle(q, w / 3)), zurueck=0.01, schwanz=(4, 20 * welle(q, 1)), ohren=-14 * abs(welle(q, w / 2)),
                 haende=[(-0.040, 0.425 + y, 0.095), (0.040, 0.425 + (y if q < 0.5 else -y), 0.095)])


def eat(q):
    """Leckerbissen in beiden Pfoten knabbern."""
    k = welle(q, 10)
    s = weg(q, (0.45, 0), (0.55, 1), (0.66, 1), (0.74, 0))
    ort = (0, 0.385 - 0.030 * s, 0.118)
    return steht(62, (6, 0, 0), (-12 + 3.5 * k * (1 - s) + 14 * s, 18 * s, 0), schwanz=(4, 14 * welle(q, 2)), ohren=5 * k * (1 - s),
                 werkzeug=(ort, um((0, 1, 0), 60 * q)), griffe=[(-0.020, -0.008, -0.004), (0.020, -0.008, -0.004)])


def jump_joy(q):
    """Freudentanz der Frettchen: zwei seitliche Huepfer mit krummem Ruecken."""
    u = q * 2 % 1
    s = 1 if q < 0.5 else -1
    h = sin(pi * min(1, u / 0.72)) if u < 0.72 else 0
    st = weg(u, (0, 0), (0.12, 1), (0.60, 0.8), (0.74, -0.7), (1, 0))
    y = 0.115 * h
    x = 0.030 * s * sin(pi * u)
    f = lambda z, w: [(x + v * 0.05, y * w, z) for v in (-1, 1)]
    return haltung((14 * st, 16 * s * h, 0), (x, 0.09 + y, -0.115), (-30 * st * (1 if h else 0.4), 14 * s * h, 0), (10 * h, 24 * s * h, 10 * s * h), fuesse=f(-0.095 - 0.02 * h, 0.95), haende=f(0.105 + 0.02 * h, 1.05), vier=True,
                   schwanz=(34 * h, 24 * s * h), schwanz2=(18 * h, 14 * s * h), ohren=14 * h)


def sleep(q):
    """Zusammengerollt schlafen, die Nase am Schwanz."""
    a = welle(q)
    return haltung((-2, -42, 0), (0.030, 0.058, -0.060), (-6 + 1.5 * a, 74, -10), (-22 + 1.2 * a, 84, -26), kopf_vor=-0.02, fuesse=[(0.030, 0.006, -0.02), (0.085, 0.006, -0.03)],
                   haende=[(0.05, 0.010, 0.06), (0.09, 0.012, 0.03)], vier=True, schwanz=(-4 + 0.8 * a, -128), schwanz2=(2, -78), ohren=-16)


def lie_down(q):
    """Gaehnen, einmal im Kreis drehen, hinlegen."""
    if q < 0.35:
        u = sin(pi * q / 0.35)
        return haltung((-6 * u, 0, 0), (0, 0.09 + 0.012 * u, -0.13), (-8 * u, 0, 0), (24 * u, 0, 6 * u), haende=[(-0.045, 0, 0.13 + 0.04 * u), (0.045, 0, 0.13 + 0.04 * u)], vier=True, schwanz=(16 * u, 0), ohren=-16 * u)
    return misch(idle(0), sleep(0), weg(q, (0.35, 0), (1, 1)))


# Name: (Funktion, Dauer in Sekunden)
CLIPS = {"Chop": (chop, 1.25), "Mine": (mine, 1.35), "Hammer": (hammer, 1.9), "Forge": (forge, 1.7), "Saw": (saw, 0.9), "Stir": (stir, 1.5), "Pick": (pick, 2.6),
         "Hoe": (hoe, 1.5), "Mow": (mow, 1.6), "Sow": (sow, 1.3), "Shoot": (shoot, 3.0), "Water": (giessen, 3.0), "Plant": (plant, 3.0), "Pump": (pump, 1.2), "Shovel": (shovel, 1.8), "Read": (read, 5.0), "Sweep": (sweep, 1.3),
         "Stack": (stack, 3.0), "Scout": (scout, 5.0), "Dance": (dance, 1.0), "Carry": (carry, 0.6), "Balance_Wobble": (geschwaecht, 2.4), "Run": (run, 0.55), "Idle": (idle, 4.0),
         "Look": (aufstehen(look), 3.4), "Groom": (aufstehen(groom), 3.4), "Eat": (aufstehen(eat, 0.12, 0.88), 4.0), "Jump_Joy": (jump_joy, 1.1),
         "Sleep": (sleep, 3.2), "Sleep_LieDown": (lie_down, 1.6)}
WEG = ("Work", "Build", "Harvest", "Smash", "Mash_Shake", "Drink")     # alte Clips, in denen das Frettchen nur wippte


def clips():
    pfad = os.path.join(ASSETS, "ferret.glb")
    with open(pfad, "rb") as f:
        b = f.read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    alt = b[28 + n:28 + n + struct.unpack("<I", b[20 + n:24 + n])[0]]
    kn = j["nodes"]
    knochen = {kn[i]["name"]: i for i in j["skins"][0]["joints"]}
    eltern = {c: i for i, k in enumerate(kn) for c in k.get("children", [])}
    ruhe = {i: (tuple(k.get("translation", (0, 0, 0))), tuple(k.get("rotation", (0, 0, 0, 1)))) for i, k in enumerate(kn)}
    raum = {}

    def im_raum(i):
        if i not in raum:
            t, r = ruhe[i]
            if i in eltern:
                pt, pr = im_raum(eltern[i])
                t, r = plus(pt, drehe(pr, t)), mul(pr, r)
            raum[i] = (t, r)
        return raum[i]
    for i in range(len(kn)):
        im_raum(i)

    def lokal(k):
        """Haltung (Lage im Raum) in Werte fuer die Knochen umrechnen."""
        welt, aus = {}, {}

        def setze(name):
            i = knochen[name]
            if name in welt:
                return welt[name]
            e = kn[eltern[i]]["name"] if i in eltern else None
            et, er = setze(e) if e in knochen else (raum[eltern[i]] if i in eltern else ((0, 0, 0), (0, 0, 0, 1)))
            if name in k:
                p, r, s = k[name]
                wr = mul(r, raum[i][1])
                wt = p if p is not None else plus(et, drehe(er, ruhe[i][0]))
            else:
                wt, wr, s = plus(et, drehe(er, ruhe[i][0])), mul(er, ruhe[i][1]), 1.0
            welt[name] = (wt, wr)
            aus[name] = (drehe(inv(er), plus(wt, et, -1)), mul(inv(er), wr), (s, s, s) if name == "Werkzeug" else (1 / math.sqrt(s), s, 1 / math.sqrt(s)))
            return welt[name]
        for name in knochen:
            setze(name)
        return aus
    # Alles behalten, was nicht zu ersetzten Bewegungen gehoert
    j["animations"] = [a for a in j["animations"] if a["name"] not in CLIPS and a["name"] not in WEG]
    benutzt = {s[k] for a in j["animations"] for s in a["samplers"] for k in ("input", "output")}
    for m in j["meshes"]:
        for p in m["primitives"]:
            benutzt |= set(p["attributes"].values()) | ({p["indices"]} if "indices" in p else set())
    benutzt |= {s["inverseBindMatrices"] for s in j["skins"]}
    daten, acc, neu = bytearray(), [], {}
    sichten = []

    def lege(roh, ziel=None, schritt=None):
        while len(daten) % 4:
            daten.append(0)
        v = {"buffer": 0, "byteOffset": len(daten), "byteLength": len(roh)}
        if ziel:
            v["target"] = ziel
        if schritt:
            v["byteStride"] = schritt
        sichten.append(v)
        daten.extend(roh)
        return len(sichten) - 1
    sicht_neu = {}
    for i in sorted(benutzt):
        a = dict(j["accessors"][i])
        v = j["bufferViews"][a["bufferView"]]
        if a["bufferView"] not in sicht_neu:
            o = v.get("byteOffset", 0)
            sicht_neu[a["bufferView"]] = lege(alt[o:o + v["byteLength"]], v.get("target"), v.get("byteStride"))
        a["bufferView"] = sicht_neu[a["bufferView"]]
        neu[i] = len(acc)
        acc.append(a)
    for im in j.get("images", []):
        if "bufferView" in im:
            v = j["bufferViews"][im["bufferView"]]
            o = v.get("byteOffset", 0)
            im["bufferView"] = lege(alt[o:o + v["byteLength"]])
    for a in j["animations"]:
        for s in a["samplers"]:
            s["input"], s["output"] = neu[s["input"]], neu[s["output"]]
    for m in j["meshes"]:
        for p in m["primitives"]:
            p["attributes"] = {k: neu[v] for k, v in p["attributes"].items()}
            if "indices" in p:
                p["indices"] = neu[p["indices"]]
    for s in j["skins"]:
        s["inverseBindMatrices"] = neu[s["inverseBindMatrices"]]

    def reihe(werte, art):
        flach = [c for w in werte for c in (w if isinstance(w, tuple) else (w,))]
        a = {"bufferView": lege(struct.pack("<%df" % len(flach), *flach)), "componentType": 5126, "count": len(werte), "type": art}
        if art == "SCALAR":
            a["min"], a["max"] = [min(flach)], [max(flach)]
        acc.append(a)
        return len(acc) - 1

    def spuren(name, zeiten, bilder, nur=None):
        anim = {"name": name, "samplers": [], "channels": []}
        zeit = reihe(zeiten, "SCALAR")
        for kname, i in knochen.items():
            for nr, (pfad_, art) in enumerate((("translation", "VEC3"), ("rotation", "VEC4"), ("scale", "VEC3"))):
                if nur is not None and (i, pfad_) not in nur:
                    continue
                w = [f[kname][nr] for f in bilder]
                if nr == 1:                                            # immer den kurzen Weg drehen
                    for m in range(1, len(w)):
                        if sum(p * q for p, q in zip(w[m - 1], w[m])) < 0:
                            w[m] = tuple(-c for c in w[m])
                if all(max(abs(p - q) for p, q in zip(v, w[0])) < 1e-6 for v in w):
                    z, w = None, [w[0], w[0]]
                anim["samplers"].append({"input": zeit if len(w) == len(zeiten) else reihe([zeiten[0], zeiten[-1]], "SCALAR"), "output": reihe(w, art), "interpolation": "LINEAR"})
                anim["channels"].append({"sampler": len(anim["samplers"]) - 1, "target": {"node": i, "path": pfad_}})
        return anim
    still = lokal({})
    for a in j["animations"]:                                          # alte Bewegungen: fehlende Knochen in Ruhe halten
        hat = {(c["target"]["node"], c["target"]["path"]) for c in a["channels"]}
        ende = max(acc[s["input"]]["max"][0] for s in a["samplers"])
        fehlt = {(i, p) for i in knochen.values() for p in ("translation", "rotation", "scale")} - hat
        z = spuren(a["name"], [0.0, ende], [still, still], fehlt)
        for c in z["channels"]:
            c["sampler"] += len(a["samplers"])
        a["samplers"] += z["samplers"]
        a["channels"] += z["channels"]
    for name, (f, dauer) in CLIPS.items():
        m = max(8, round(dauer * BILDER))
        j["animations"].append(spuren(name, [dauer * i / m for i in range(m + 1)], [lokal(f(i / m)) for i in range(m + 1)]))
    j["accessors"], j["bufferViews"] = acc, sichten
    while len(daten) % 4:
        daten.append(0)
    j["buffers"] = [{"byteLength": len(daten)}]
    kopf = json.dumps(j, separators=(",", ":")).encode()
    kopf += b" " * (-len(kopf) % 4)
    with open(pfad, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(kopf) + len(daten)) + struct.pack("<I4s", len(kopf), b"JSON") + kopf + struct.pack("<I4s", len(daten), b"BIN\0") + bytes(daten))
    print("[M] ferret.glb: %d Bewegungen, %d KB" % (len(j["animations"]), (len(kopf) + len(daten)) // 1024))


# ── Werkzeuge (Meter) ───────────────────────────────────────────────────────

def werkzeug():
    import random

    import bpy
    sys.path.insert(0, HIER)
    from gen_modelle import ball, box, export, lathe, pivot, rod
    from gen_gebaeude import fels, mit, stamm
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed("werkzeug")

    def stueck(name, f):
        pivot(name, (0, 0, 0), mit((0, 0, 0), 0, f))
    stiel = lambda a, b, r=0.020, m="M_Hellholz": rod(r, b - a, (0, (a + b) / 2, 0), m, "y", 8, 0.006)

    def axt():
        stiel(-0.14, 0.46)
        box((0.050, 0.10, 0.10), (0, 0.40, 0.035), "M_Dunkel", 0.012, 1)
        box((0.030, 0.17, 0.09), (0, 0.40, 0.115), "M_Metall", 0.012, 1)

    def spitzhacke():
        stiel(-0.13, 0.46)
        box((0.055, 0.07, 0.08), (0, 0.44, 0), "M_Dunkel", 0.012, 1)
        for s in (-1, 1):
            box((0.036, 0.050, 0.20), (0, 0.425, s * 0.115), "M_Metall", 0.014, 1, rot=(s * 14, 0, 0))

    def hammer_():
        stiel(-0.05, 0.22, 0.017)
        box((0.070, 0.070, 0.15), (0, 0.23, 0.01), "M_Metall", 0.016, 1)

    def schmiedehammer():
        stiel(-0.06, 0.27, 0.019)
        box((0.095, 0.095, 0.18), (0, 0.28, 0.01), "M_Dunkel", 0.018, 1)
        box((0.099, 0.099, 0.03), (0, 0.28, 0.10), "M_Metall", 0.010, 1)

    def saege():
        rod(0.022, 0.13, (0, 0.0, 0.0), "M_Rot", "y", 8, 0.008)
        box((0.012, 0.115, 0.50), (0, 0.010, 0.27), "M_Metall", 0.003, 1, top=0.96)
        for i in range(9):
            box((0.010, 0.035, 0.035), (0, -0.048, 0.06 + i * 0.05), "M_Metall", 0.002, 1, rot=(45, 0, 0))

    def saegebock():
        for s in (-1, 1):
            for w in (-1, 1):
                box((0.045, 0.44, 0.045), (s * 0.20, 0.20, 0.52 + w * 0.075), "M_Balken", 0.012, 1, rot=(-w * 22, 0, 0))
        stamm(0, 0.47, 0.52, 0.68, 0.075)
        for x, z in ((-0.10, 0.36), (0.06, 0.40), (0.0, 0.66)):
            box((0.10, 0.012, 0.07), (x, 0.008, z), "M_Hellholz", 0.003, 1, rot=(0, 40 * x * 10, 0))

    def loeffel():
        stiel(-0.10, 0.34, 0.016)
        ball(0.050, (0, 0.37, 0), "M_Hellholz", 0.6, 10)

    def topf():
        lathe([(0, 0.10), (0.15, 0.10), (0.215, 0.17), (0.225, 0.28), (0.200, 0.38), (0.225, 0.40), (0.225, 0.42), (0.180, 0.42), (0.175, 0.37), (0, 0.365)], (0, 0, 0.46), "M_Dunkel", 16)
        lathe([(0, 0), (0.172, 0), (0.172, 0.012), (0, 0.016)], (0, 0.368, 0.46), "M_Glut", 14)
        for i, (x, z) in enumerate(((0.07, 0.42), (-0.08, 0.50), (0.02, 0.56))):
            ball(0.030, (x, 0.392, z), ("M_Hellholz", "M_Blatt", "M_Rot")[i], 0.7, 8)
        for a in (20, 80, 140):
            mit((0, 0.045, 0.46), a, lambda: stamm(0, 0, 0, 0.46, 0.040))
        for i in range(3):
            lathe([(0, 0), (0.050, 0.02), (0.035, 0.08), (0, 0.14)], (0.09 * cos(2.1 * i), 0.05, 0.46 + 0.09 * sin(2.1 * i)), "M_Glut", 7)

    def amboss():
        rod(0.17, 0.26, (0, 0.13, 0.52), "M_Balken", "y", 12, 0.02)
        rod(0.175, 0.03, (0, 0.20, 0.52), "M_Dunkel", "y", 12, 0.006)
        box((0.20, 0.06, 0.16), (0, 0.285, 0.52), "M_Metall", 0.018, 1)
        box((0.12, 0.07, 0.11), (0, 0.345, 0.52), "M_Metall", 0.012, 1)
        box((0.32, 0.085, 0.17), (0, 0.415, 0.52), "M_Metall", 0.022, 1)
        lathe([(0.055, 0), (0.040, 0.10), (0.0, 0.17)], (0.15, 0.42, 0.52), "M_Metall", 10, rot=(0, 0, -90))
        box((0.17, 0.030, 0.045), (-0.02, 0.473, 0.50), "M_Glut", 0.008, 1, rot=(0, 25, 0))

    def werkbank():
        box((0.80, 0.055, 0.34), (0, 0.44, 0.54), "M_Hellholz", 0.014)
        for x in (-0.34, 0.34):
            for z in (0.42, 0.66):
                box((0.055, 0.42, 0.055), (x, 0.21, z), "M_Balken", 0.012, 1)
        box((0.66, 0.035, 0.05), (0, 0.16, 0.66), "M_Holz", 0.010, 1)
        box((0.26, 0.030, 0.14), (0.0, 0.482, 0.50), "M_Holz", 0.008, 1, rot=(0, 12, 0))
        rod(0.008, 0.05, (0.045, 0.515, 0.47), "M_Metall", "y", 6, 0.0)
        box((0.10, 0.08, 0.10), (-0.28, 0.507, 0.60), "M_Rot", 0.014, 1)

    def beere():
        for x, y, z in ((0, 0, 0), (0.028, 0.012, 0.010), (-0.010, 0.026, 0.018)):
            ball(0.027, (x, y, z), "M_Rot", 1.0, 8)
        box((0.050, 0.006, 0.026), (0, 0.045, 0), "M_Blatt", 0.002, 1, rot=(0, 30, 12))

    def beerenkorb():
        x, z = 0.30, 0.24
        lathe([(0, 0), (0.115, 0), (0.150, 0.16), (0.165, 0.165), (0.165, 0.185), (0.135, 0.185), (0.125, 0.14), (0, 0.13)], (x, 0, z), "M_Hellholz", 14)
        for i in range(8):
            ball(0.040, (x + 0.085 * cos(i * 0.9) * (i > 0), 0.165 + 0.022 * (i == 0), z + 0.085 * sin(i * 0.9) * (i > 0)), "M_Rot", 1.0, 8)

    def hacke():
        stiel(-0.16, 0.56, 0.018)
        box((0.17, 0.018, 0.13), (0, 0.555, 0.060), "M_Metall", 0.006, 1, rot=(24, 0, 0))
        box((0.050, 0.055, 0.055), (0, 0.550, 0), "M_Dunkel", 0.010, 1)

    def sense():
        stiel(-0.16, 0.66, 0.018)
        rod(0.014, 0.10, (0, -0.06, 0.045), "M_Rot", "z", 8, 0.004)
        box((0.050, 0.060, 0.055), (0, 0.655, 0), "M_Dunkel", 0.010, 1)
        for i in range(18):                                            # gebogene Klinge, liegt beim Schnitt flach am Boden
            v = 0.0004 * i * i
            box((0.034, 0.012, 0.074 - 0.0030 * i), (-0.020 - 0.026 * i, 0.660 - v * 0.643, -v * 0.766), "M_Metall", 0.0, 1, rot=(48, 0, 0))

    def saatkorb():
        lathe([(0, -0.09), (0.085, -0.09), (0.115, 0.01), (0.125, 0.015), (0.125, 0.032), (0.100, 0.032), (0.095, 0.0), (0, 0.0)], (0, 0, 0), "M_Hellholz", 14)
        lathe([(0, 0.0), (0.094, 0.0), (0.05, 0.022), (0, 0.030)], (0, 0, 0), "M_Gelb", 12)
        e = [(0.118 * cos(pi * i / 8), 0.02 + 0.105 * sin(pi * i / 8)) for i in range(9)]
        for (x0, y0), (x1, y1) in zip(e, e[1:]):
            box((math.hypot(x1 - x0, y1 - y0) + 0.010, 0.016, 0.022), ((x0 + x1) / 2, (y0 + y1) / 2, 0), "M_Holz", 0.004, 1, rot=(0, 0, math.degrees(math.atan2(y1 - y0, x1 - x0))))

    def bogen():
        rod(0.022, 0.12, (0, 0, 0), "M_Rot", "y", 8, 0.006)
        p = [(0.27 * sin(math.radians(a)), 0.19 * (cos(math.radians(a)) - 1)) for a in range(-80, 81, 16)]
        for (y0, z0), (y1, z1) in zip(p, p[1:]):
            box((0.026, math.hypot(y1 - y0, z1 - z0) + 0.012, 0.022), (0, (y0 + y1) / 2, (z0 + z1) / 2), "M_Holz", 0.005, 1, rot=(math.degrees(math.atan2(z1 - z0, y1 - y0)), 0, 0))
        rod(0.005, 0.53, (0, 0, p[0][1]), "M_Creme", "y", 5, 0.0)

    def beet():
        box((0.62, 0.05, 0.46), (0, 0.012, 0.62), "M_Erde", 0.024, 2)
        for i in range(3):
            box((0.12, 0.055, 0.44), (-0.20 + i * 0.20, 0.035, 0.62), "M_Erde", 0.026, 2)
            for k in range(3):
                for s in (-1, 1):
                    box((0.030, 0.085, 0.014), (-0.20 + i * 0.20 + s * 0.012, 0.085, 0.48 + k * 0.14), "M_Blatt", 0.004, 1, rot=(0, 40 * k, -s * 26))

    def kanne():
        lathe([(0, -0.05), (0.075, -0.05), (0.082, 0.02), (0.070, 0.085), (0.060, 0.090), (0.055, 0.06), (0, 0.05)], (0, 0, 0), "M_Blau", 12)
        box((0.030, 0.030, 0.21), (0, 0.035, 0.145), "M_Blau", 0.010, 1, rot=(-38, 0, 0))
        box((0.062, 0.062, 0.022), (0, 0.098, 0.226), "M_Gelb", 0.008, 1, rot=(-38, 0, 0))
        for i in range(5):
            w = math.radians(35 * i - 70)
            box((0.018, 0.050, 0.018), (0, 0.085 + 0.055 * cos(w), -0.075 + 0.055 * sin(w)), "M_Gelb", 0.005, 1, rot=(-90 + math.degrees(w), 0, 0))

    def setzling():
        lathe([(0, 0.05), (0.06, 0.045), (0.13, 0.015), (0.16, -0.01)], (0, 0, 0.56), "M_Erde", 12, wobble=0.05)
        rod(0.012, 0.16, (0, 0.11, 0.56), "M_Balken", "y", 6, 0.0)
        for y, r, h in ((0.12, 0.085, 0.12), (0.19, 0.060, 0.12)):
            lathe([(0, y + 0.02), (r * 0.85, y), (r, y + 0.02), (r * 0.4, y + h * 0.6), (0, y + h)], (0, 0, 0.56), "Leaves03", 8)

    def pumpe():
        lathe([(0.13, 0), (0.13, 0.03), (0.075, 0.05), (0.065, 0.60), (0.085, 0.62), (0.085, 0.66), (0.04, 0.72), (0, 0.73)], (0, 0, 0.66), "M_DachWerk", 12)
        rod(0.030, 0.17, (0.13, 0.46, 0.66), "M_DachWerk", "x", 8, 0.008)
        rod(0.030, 0.08, (0.205, 0.43, 0.66), "M_DachWerk", "y", 8, 0.008)
        lathe([(0, 0), (0.085, 0), (0.105, 0.17), (0.115, 0.17), (0.115, 0.185), (0.092, 0.185), (0.088, 0.14), (0, 0.14)], (0.205, 0, 0.66), "M_Holz", 12)
        lathe([(0, 0.0), (0.088, 0.0), (0, 0.004)], (0.205, 0.145, 0.66), "M_Blau", 12)

    def schwengel():
        box((0.030, 0.034, 0.40), (0, 0, -0.16), "M_Metall", 0.010, 1)
        rod(0.022, 0.15, (0, 0, -0.34), "M_Rot", "x", 8, 0.008)

    def schaufel():
        stiel(-0.14, 0.42, 0.018)
        rod(0.016, 0.09, (0, -0.15, 0), "M_Rot", "x", 8, 0.005)
        box((0.17, 0.21, 0.018), (0, 0.52, 0.0), "M_Metall", 0.007, 1, top=0.8)

    def kohlehaufen():
        for i in range(9):
            w = i * 2.4
            r = 0.05 + 0.020 * i
            fels(r * cos(w), 0.0 + 0.09 * (i < 3), 0.66 + r * 0.8 * sin(w), 0.085, "M_Kohle", n=9)

    def buch():
        for s in (-1, 1):
            box((0.125, 0.170, 0.014), (s * 0.062, 0.02, -0.006), "M_Rot", 0.004, 1, rot=(0, s * -9, 0))
            box((0.112, 0.152, 0.020), (s * 0.058, 0.02, -0.021), "M_Creme", 0.004, 1, rot=(0, s * -9, 0))
            for i in range(4):
                box((0.075, 0.006, 0.002), (s * 0.058, 0.065 - 0.030 * i, -0.0325 - 0.0005), "M_Dunkel", 0, 1, rot=(0, s * -9, 0))

    def besen():
        stiel(-0.18, 0.40, 0.017)
        rod(0.040, 0.05, (0, 0.42, 0), "M_Rot", "y", 10, 0.010)
        box((0.22, 0.17, 0.060), (0, 0.51, 0), "M_Heu", 0.014, 1, top=1.25)

    def kiste():
        box((0.23, 0.17, 0.19), (0, 0, 0), "M_Hellholz", 0.012, 1)
        for y in (-0.072, 0.072):
            box((0.245, 0.028, 0.205), (0, y, 0), "M_Holz", 0.008, 1)

    def ladung(name):
        """Korb mit Henkel, der Ursprung liegt am Henkel im Maul. Wasser kommt in den Eimer."""
        rand, boden, r = -0.165, -0.355, 0.150

        def henkel(m, dick):
            e = [(r * 0.97 * cos(pi * i / 10), rand * (1 - sin(pi * i / 10) ** 0.8)) for i in range(11)]
            for (x0, y0), (x1, y1) in zip(e, e[1:]):
                box((math.hypot(x1 - x0, y1 - y0) + dick * 0.6, dick, dick), ((x0 + x1) / 2, (y0 + y1) / 2, 0), m, dick * 0.3, 1, rot=(0, 0, math.degrees(math.atan2(y1 - y0, x1 - x0))))

        def scheit(x, y, z, l, neig, seit):
            rot = (neig, 0, seit)
            lathe([(0, -l / 2), (0.036, -l / 2), (0.036, l / 2 - 0.004), (0, l / 2 - 0.004)], (x, y, z), "M_Balken", 9, rot=rot)
            lathe([(0, l / 2 - 0.006), (0.030, l / 2 - 0.006), (0.030, l / 2 + 0.002), (0, l / 2 + 0.002)], (x, y, z), "M_Hellholz", 9, rot=rot)

        def f():
            if name == "Eimer":
                henkel("M_Metall", 0.014)
                lathe([(0, boden), (0.110, boden), (r, rand), (r + 0.010, rand), (r + 0.010, rand + 0.018), (r - 0.012, rand + 0.018), (r - 0.018, rand - 0.03), (0, rand - 0.03)], (0, 0, 0), "M_Holz", 14)
                for y, a in ((boden + 0.045, 0.121), (rand - 0.040, 0.143)):
                    lathe([(a, y), (a + 0.008, y), (a + 0.010, y + 0.022), (a + 0.002, y + 0.022)], (0, 0, 0), "M_Metall", 14)
                rod(r - 0.016, 0.030, (0, rand - 0.020, 0), "M_Wasser", "y", 14, 0.0)
                return
            henkel("M_Holz", 0.022)
            stufen = [(0, boden), (0.105, boden)]
            for i in range(5):                                         # Wuelste wie geflochten
                a, y = 0.108 + 0.0095 * i, boden + 0.036 * i
                stufen += [(a + 0.009, y + 0.018), (a + 0.004, y + 0.036)]
            lathe(stufen + [(r + 0.012, rand - 0.004), (r + 0.012, rand + 0.018), (r - 0.012, rand + 0.018), (r - 0.018, rand - 0.045), (0, rand - 0.045)], (0, 0, 0), "M_Hellholz", 16)
            o = rand - 0.02
            if name == "Holz":
                for a in ((-0.070, o, 0.030, 0.20, 8, 10), (0.0, o + 0.004, 0.070, 0.22, 14, 0), (0.070, o, 0.030, 0.19, 8, -10), (-0.035, o - 0.01, -0.050, 0.15, -6, 6), (0.045, o - 0.01, -0.050, 0.15, -6, -6)):
                    scheit(*a)
            elif name == "Bretter":
                for i, x in enumerate((-0.066, -0.022, 0.022, 0.066)):
                    box((0.026, 0.23 - 0.02 * (i % 2), 0.090), (x, o + 0.006, 0.030), ("M_Hellholz", "M_Holz")[i % 2], 0.006, 1, rot=(9 + 3 * (i % 2), 0, -x * 90))
            elif name in ("Stein", "Erz", "Kohle"):
                m = {"Stein": "M_Stein", "Erz": "M_FelsDunkel", "Kohle": "M_Kohle"}[name]
                for i, (x, z) in enumerate(((-0.062, 0.045), (0.062, 0.050), (0.0, -0.060), (0.0, 0.080), (0.0, 0.010))):
                    fels(x, o - 0.045 + 0.030 * (i == 4), z, 0.062, "M_Erz" if name == "Erz" and i % 2 else m, n=9)
            elif name == "Barren":
                for x, y, z, w in ((-0.045, o, 0.02, 0), (0.045, o, 0.02, 0), (0.0, o + 0.045, 0.02, 90)):
                    box((0.070, 0.048, 0.165), (x, y, z), "M_Metall", 0.010, 1, top=0.8, rot=(0, w, 0))
            elif name == "Essen":
                for i in range(9):
                    a = i * 0.785 if i else 0
                    ball(0.046, (0.088 * cos(a) * (i > 0), o + 0.004 + 0.030 * (i == 0), 0.088 * sin(a) * (i > 0)), ("M_Rot", "M_Gelb", "M_Rot", "M_Blatt")[i % 4], 1.0, 9)
            else:                                                      # Buendel fuer alles andere
                ball(0.105, (0, o + 0.005, 0.0), "M_Sack", 0.62, 12)
                box((0.040, 0.030, 0.040), (0, o + 0.072, 0.030), "M_Rot", 0.010, 1, rot=(0, 30, 0))
        return f

    def kaesten():
        for s, m in ((-1, "M_Holz"), (1, "M_Balken")):
            def f():
                for x in (-1, 1):
                    box((0.030, 0.24, 0.34), (x * 0.18, 0.12, 0), m, 0.010, 1)
                    box((0.36, 0.24, 0.030), (0, 0.12, x * 0.16), m, 0.010, 1)
                box((0.34, 0.03, 0.30), (0, 0.02, 0), m, 0.008, 1)
            mit((s * 0.41 * sin(math.radians(62)) / 0.95, 0, 0.41 * cos(math.radians(62)) / 0.95), s * 62, f)

    def fernrohr():
        rod(0.024, 0.13, (0, 0, 0.055), "M_Gelb", "z", 12, 0.004)
        rod(0.030, 0.12, (0, 0, 0.165), "M_Balken", "z", 12, 0.004)
        rod(0.037, 0.035, (0, 0, 0.235), "M_Gelb", "z", 12, 0.006)
        rod(0.030, 0.006, (0, 0, 0.253), "M_Blau", "z", 12, 0.0)
    import gen_modelle as gm
    for n, f in (("Axt", axt), ("Spitzhacke", spitzhacke), ("Hammer", hammer_), ("Schmiedehammer", schmiedehammer), ("Saege", saege), ("Loeffel", loeffel), ("Beere", beere),
                 ("Hacke", hacke), ("Sense", sense), ("Saatkorb", saatkorb), ("Bogen", bogen), ("Kanne", kanne), ("Schwengel", schwengel), ("Schaufel", schaufel), ("Buch", buch), ("Besen", besen), ("Fernrohr", fernrohr),
                 ("Platz_Saegebock", saegebock), ("Platz_Topf", topf), ("Platz_Amboss", amboss), ("Platz_Werkbank", werkbank), ("Platz_Korb", beerenkorb), ("Platz_Beet", beet),
                 ("Platz_Setzling", setzling), ("Platz_Pumpe", pumpe), ("Platz_Haufen", kohlehaufen), ("Platz_Kaesten", kaesten)):
        stueck(n, f)
    stueck("Kiste", kiste)
    for n in ("Buendel", "Holz", "Bretter", "Stein", "Erz", "Kohle", "Barren", "Essen", "Eimer"):
        stueck("Last_" + n, ladung(n))
    export("ferret_werkzeug", False)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [x for x in sys.argv[1:] if x in ("clips", "werkzeug")] if "bpy" not in sys.modules else []
    for was in a or ["clips", "werkzeug"]:
        globals()[was]()
