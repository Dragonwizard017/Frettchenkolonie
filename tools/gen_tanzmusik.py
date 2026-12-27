#!/usr/bin/env python3
"""Erzeugt die Tanzmusik der Taverne (v16.27) rein synthetisch, eigene Melodie, keine fremden Aufnahmen.
Aufruf im Repo-Ordner:  python3 tools/gen_tanzmusik.py   (ohne numpy:  blender --background --python tools/gen_tanzmusik.py)
Ergebnis: FK_3D/assets/sfx/tanz_polka.wav und FK_3D/game/work/DanceTakt.gd (die Tanzschritte folgen den Melodietönen).
Wer Melodie oder Tempo ändert, ruft das Skript neu auf. Musik und Schritte passen dann von selbst wieder zusammen."""
import os
import wave

import numpy as np

SR = 22050
BPM = 124.0
S = 60.0 / BPM                       # ein Schlag in Sekunden
HIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "FK_3D")
rng = np.random.default_rng(11)
TON = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}


def hz(n):
    return 440.0 * 2 ** ((TON[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)


# Melodie: je Takt acht Achtel. "-" hält den Ton, "." ist Pause.
A = ["B4 - D5 - G5 - D5 -", "B4 - D5 - G5 - - -", "A4 - C5 - F#5 - E5 -", "D5 - B4 - G4 - - -"]
B = ["E5 - E5 G5 E5 - C5 -", "D5 - D5 G5 D5 - B4 -", "C5 - E5 - D5 - C5 -", "B4 - A4 - D5 - - -"]
C = ["G5 - F#5 G5 E5 - B4 -", "E5 - G5 - C5 - E5 -", "D5 - B4 - G4 - B4 -", "A4 - F#4 - D5 - - -"]
D = ["B4 - D5 - G5 - D5 -", "E5 - C5 - G5 - E5 -", "D5 - F#5 - A5 - F#5 -", "G5 - D5 - G5 - . ."]
AKKORDE = "G G D G C G D D Em C G D G C D G".split()
TOENE = {"G": ("G2", "D2", "B3 D4 G4"), "D": ("D2", "A2", "A3 D4 F#4"), "C": ("C2", "G2", "C4 E4 G4"), "Em": ("E2", "B2", "B3 E4 G4")}
VORLAUF = 4                          # Schläge Einzählen
TAKTE = A + B + C + D
LAENGE = (VORLAUF + 4 * len(TAKTE) + 3) * S


def t(sek):
    return np.arange(int(SR * sek)) / SR


def huelle(n, an, ab):
    x = np.arange(n) / SR
    return np.minimum(1, x / an) * np.minimum(1, (n / SR - x) / ab).clip(0)


def floete(f, sek):                  # Blockflöte mit etwas Beben
    x = t(sek)
    p = 2 * np.pi * f * x + 0.05 * f / 440 * 6 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(1, x / 0.25)
    return (np.sin(p) + 0.32 * np.sin(2 * p) + 0.14 * np.sin(3 * p) + 0.05 * np.sin(4 * p)) * huelle(len(x), 0.018, 0.05) * (0.78 + 0.22 * np.exp(-x / 0.12))


def ziehharmonika(f, sek):
    x = t(sek)
    y = sum(np.sin(2 * np.pi * f * d * k * x + k) / k ** 1.25 for d in (0.996, 1.004) for k in range(1, 9) if f * k < 7000)
    return y * huelle(len(x), 0.012, 0.05)


def bass(f, sek):
    x = t(sek)
    return sum(np.sin(2 * np.pi * f * k * x) / k ** 1.1 * np.exp(-x * (3.0 + 1.6 * k)) for k in range(1, 7)) * huelle(len(x), 0.005, 0.04)


def rauschen(sek, tief, hoch, ab):
    n = int(SR * sek)
    f = np.fft.rfft(rng.standard_normal(n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    y = np.fft.irfft(f / (1 + (tief / np.maximum(fr, 1)) ** 4) / (1 + (fr / hoch) ** 4), n)
    return y / np.std(y) * np.exp(-np.arange(n) / SR / ab)


def stampfer():
    x = t(0.22)
    return np.sin(2 * np.pi * (62 * x + 5 * (1 - np.exp(-x / 0.02)))) * np.exp(-x / 0.07)


def klatschen():
    y = np.zeros(int(SR * 0.16))
    for v, a in ((0.0, 0.7), (0.011, 0.6), (0.021, 1.0)):
        r = rauschen(0.13, 900, 3800, 0.022)
        o = int(v * SR)
        y[o:o + len(r)] += a * r
    return y * 0.3


def schellen():
    return rauschen(0.10, 5200, 10500, 0.028) * 0.3


ton = np.zeros(int(SR * (LAENGE + 0.4)))


def rein(y, schlag, laut):
    o = int(schlag * S * SR)
    e = min(len(ton), o + len(y))
    ton[o:e] += laut * y[:e - o]


# Einzählen: Klatschen und Stampfen
for i in range(VORLAUF):
    rein(klatschen(), i, 0.55)
    rein(stampfer(), i, 0.5)
noten = []                           # (Schlag, Frequenz, Länge in Schlägen)
for i, takt in enumerate(TAKTE):
    teile = takt.split()
    assert len(teile) == 8, takt
    for k, n in enumerate(teile):
        if n in "-.":
            continue
        d = 1
        while k + d < 8 and teile[k + d] == "-":
            d += 1
        noten.append((VORLAUF + 4 * i + k / 2, hz(n), d / 2))
    g, q, akkord = TOENE[AKKORDE[i]]
    for k in range(4):
        s = VORLAUF + 4 * i + k
        if k % 2 == 0:
            rein(bass(hz(g if k == 0 else q), S * 0.95), s, 0.42)
            rein(stampfer(), s, 0.42)
        else:
            for a in akkord.split():
                rein(ziehharmonika(hz(a), S * 0.42), s, 0.050)
            rein(klatschen(), s, 0.26 if i < 8 else 0.38)
        for h in (0, 0.5):
            rein(schellen(), s + h, (0.10 if h == 0 else 0.17) * (1.0 if i >= 4 else 0.6))
for s, f, d in noten:
    rein(floete(f, d * S * 0.93), s, 0.30)
    if s >= VORLAUF + 32:            # zweite Hälfte: Ziehharmonika spielt mit, eine Oktave tiefer
        rein(ziehharmonika(f / 2, d * S * 0.90), s, 0.050)
ende = VORLAUF + 4 * len(TAKTE)
for a in "G2 G3 B3 D4 G4 G5".split():  # Schlussakkord
    rein(ziehharmonika(hz(a), S * 1.8), ende, 0.055)
rein(stampfer(), ende, 0.6)
rein(klatschen(), ende, 0.6)
echo = np.zeros_like(ton)
for v, a in ((0.031, 0.16), (0.053, 0.11), (0.089, 0.07)):   # kleiner Raumklang
    o = int(v * SR)
    echo[o:] += a * ton[:-o]
ton = np.tanh((ton + echo) * 1.25)
ton = ton / np.max(np.abs(ton)) * 0.8
with wave.open(os.path.join(HIER, "assets", "sfx", "tanz_polka.wav"), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((ton * 32767).astype("<i2").tobytes())

# Schritte: Melodietöne auf ganzen Schlägen. Tiefer Ton = links, hoher Ton = rechts. Anfangs jeder zweite Schlag, dann mehr.
hoehen = [f for s, f, _ in noten]
grenzen = [hz("C5"), hz("E5"), hz("G5")]
schritte, alt = [], -1
for s, f, _ in noten:
    k = s - VORLAUF
    if k != int(k) or (k < 16 and k % 2) or (16 <= k < 32 and k % 4 == 3):
        continue
    p = sum(f >= q * 0.999 for q in grenzen)
    if p == alt:                     # jeder Schritt soll ein Hüpfer sein
        p += 1 if p == 0 or (p < 3 and len(schritte) % 2) else -1
    schritte.append((int(s), p))
    alt = p
with open(os.path.join(HIER, "game", "work", "DanceTakt.gd"), "w") as d:
    d.write("class_name DanceTakt\nextends RefCounted\n## Erzeugt von tools/gen_tanzmusik.py, nicht von Hand ändern. Schritte zur Musik: [Schlag, Platte 0..3].\n\n")
    d.write("const SCHLAG: float = %.6f                 # Sekunden\nconst VORLAUF: int = %d\nconst ENDE: int = %d\nconst SCHRITTE: Array = [\n" % (S, VORLAUF, ende))
    for i in range(0, len(schritte), 12):
        d.write("\t" + ", ".join("[%d, %d]" % x for x in schritte[i:i + 12]) + ",\n")
    d.write("]\n")
print("%.1f s, %d Schritte, Verteilung %s" % (LAENGE, len(schritte), [sum(p == i for _, p in schritte) for i in range(4)]))
