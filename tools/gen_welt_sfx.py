#!/usr/bin/env python3
"""Erzeugt die Umgebungs- und Arbeitsgeräusche (v16.24) rein synthetisch, also ohne fremde Aufnahmen.
Aufruf im Repo-Ordner:  python3 tools/gen_welt_sfx.py      Ergebnis: FK_3D/assets/sfx/world_*.wav"""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "FK_3D", "assets", "sfx")
rng = np.random.default_rng(7)
def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.standard_normal(int(SR * sec))
def band(x, lo, hi):
    f = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(fr, 1)) ** 4) / (1 + (fr / hi) ** 4)
    return np.fft.irfft(f * g, len(x))
def env(n, a, d): x = np.arange(n) / SR; return np.minimum(x / a, 1) * np.exp(-x / d)
def norm(x, peak): return x / (np.max(np.abs(x)) + 1e-9) * peak
def save(name, x, peak=0.7):
    x = norm(x - x.mean(), peak)
    with wave.open(os.path.join(OUT, f"world_{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
def add(buf, x, at):
    """an Stelle `at` (s) einmischen, am Ende zyklisch umbrechen -> nahtlose Schleife"""
    idx = (int(at * SR) + np.arange(len(x))) % len(buf); np.add.at(buf, idx, x)
def slow(n, k):
    """langsame, periodische Schwankung 0..1 (k Schwingungen), damit Schleifen nahtlos bleiben"""
    p = np.arange(n) / n * 2 * np.pi; return 0.5 + 0.25 * np.sin(k * p) + 0.25 * np.sin((k + 2) * p + 1.3)
# ── Schleifen (FFT-gefiltertes Rauschen ist periodisch, also nahtlos) ──
L = 10.0; N = int(SR * L)
b = np.zeros(N)
for _ in range(16):
    f0 = rng.uniform(2300, 4300); at = rng.uniform(0, L); vol = rng.uniform(.25, 1)
    for k in range(rng.integers(2, 6)):
        d = rng.uniform(.05, .13); x = t(d); sweep = rng.uniform(-900, 1100)
        ph = 2 * np.pi * (f0 * x + sweep * x * x / (2 * d) + 6 * np.sin(2 * np.pi * 28 * x) / 28)
        add(b, np.sin(ph) * np.sin(np.pi * x / d) ** 2 * vol, at + k * (d + rng.uniform(.03, .09)))
save("birds", b + 0.02 * band(noise(L), 300, 2500), 0.45)
c = np.zeros(N)
for v, (f, r, off) in enumerate([(4300, .52, 0), (4750, .625, .2), (3950, .5, .33)]):
    for i in range(int(round(L / r))):
        for p in range(3):
            x = t(.028); add(c, np.sin(2 * np.pi * f * x) * np.hanning(len(x)) * (.9 - .25 * v), i * r + off + p * .045)
save("crickets", c, 0.3)
w = band(noise(L), 90, 520) * (0.35 + 0.65 * slow(N, 2)) + 0.25 * band(noise(L), 500, 1300) * slow(N, 3) ** 3
save("wind", w, 0.5)
s = band(noise(L), 350, 2600) * (0.75 + 0.25 * slow(N, 5))
s = s / np.std(s) * .22
for _ in range(170):
    f = rng.uniform(420, 1500); d = rng.uniform(.03, .09); x = t(d)
    add(s, np.sin(2 * np.pi * (f * x + f * 2.2 * x * x)) * np.hanning(len(x)) * rng.uniform(.1, .5), rng.uniform(0, L))
save("water", s, 0.45)
# ── Einzelgeräusche ──
def hit(sec, parts, click=0.5, cb=(800, 5000), cd=.012):
    x = t(sec); y = sum(a * np.sin(2 * np.pi * f * x) * np.exp(-x / d) for f, a, d in parts)
    n = len(x); return y * np.minimum(x / .001, 1) + click * band(noise(sec), *cb) / 1.0 * env(n, .001, cd)
save("chop", hit(.28, [(150, .8, .05), (310, .5, .035), (640, .25, .02)], .9, (500, 3500), .02))
save("hammer", hit(.22, [(230, .7, .04), (520, .5, .03), (1150, .2, .015)], .6))
save("pick", hit(.35, [(1750, .4, .05), (2630, .35, .06), (3900, .2, .04), (300, .4, .02)], .8, (1500, 7000)))
save("anvil", hit(.8, [(1180, .5, .22), (2790, .4, .18), (4120, .22, .12), (420, .3, .04)], .5, (1500, 7000)))
# Säge: weiches, dumpfes Ratschen ohne Schnarren. Sie läuft oft und lange, darum deutlich leiser als alles andere.
x = t(.75); saw = band(noise(.75), 350, 1300) * np.sin(np.pi * x / .75) ** 1.5 * (.8 + .2 * np.sin(2 * np.pi * 21 * x))
save("saw", saw, .16)
y = np.zeros(int(SR * .9))
for i in range(9):
    f = rng.uniform(180, 420); d = rng.uniform(.05, .1); q = t(d); o = int(rng.uniform(0, .75) * SR)
    y[o:o + len(q)] += np.sin(2 * np.pi * (f * q + f * 3 * q * q)) * np.hanning(len(q))
save("bubble", y + .1 * band(noise(.9), 1500, 5000) * np.hanning(len(y)), .5)
save("rustle", band(noise(.4), 1800, 7500) * np.hanning(int(SR * .4)) * (0.4 + .6 * np.abs(np.sin(2 * np.pi * 9 * t(.4)))), .4)
q = t(.5); spl = band(noise(.5), 500, 4000) * env(len(q), .01, .11)
for i in range(6):
    f = rng.uniform(500, 1200); r = t(.06); o = int(rng.uniform(.05, .4) * SR); spl[o:o + len(r)] += .5 * np.sin(2 * np.pi * (f * r + f * 4 * r * r)) * np.hanning(len(r))
save("splash", spl, .5)
save("dig", band(noise(.35), 200, 1800) * env(int(SR * .35), .02, .1), .5)
# Frettchen "dooken": eine schnelle Folge weicher, gluckernder Laute
dk = np.zeros(int(SR * .62))
for i in range(5):
    r = t(.07); f = 430 + 60 * (i % 2) + 25 * i; o = int(i * .105 * SR)
    v = np.sin(2 * np.pi * (f * r + 1500 * r * r)) + .35 * np.sin(4 * np.pi * (f * r + 1500 * r * r))
    dk[o:o + len(r)] += v * np.sin(np.pi * r / .07) ** 1.5
save("dook", dk, .45)
# Tür zum Innenraum: leises Knarren beim Öffnen, dumpfer Schlag beim Zufallen
x = t(.55); kn = band(noise(.55), 300, 1800) * (np.sin(2 * np.pi * (34 * x + 30 * x * x)) > .75) + .5 * np.sin(2 * np.pi * (210 * x + 90 * x * x)) * (np.sin(2 * np.pi * (34 * x + 30 * x * x)) > .6)
save("door_open", kn * np.sin(np.pi * x / .55) ** .7, .28)
save("door_close", hit(.4, [(95, .9, .07), (170, .5, .05), (420, .2, .02)], .5, (300, 2500), .02), .45)
print("fertig:", sorted(f for f in os.listdir(OUT) if f.startswith("world_")))
