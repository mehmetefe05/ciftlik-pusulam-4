# Döner Dükkânı arka plan müziği: Hicaz makamı, saz benzeri tel + darbuka + dem. Tamamen sentezlenir (telifsiz).
import numpy as np, wave, sys
SR = 22050
BPM = 104
beat = 60 / BPM
bars = 16
total = int(SR * beat * 4 * bars)
out = np.zeros(total)
rng = np.random.default_rng(3)

def note_f(semi):  # D4 = 293.66
    return 293.66 * 2 ** (semi / 12)

def pluck(f, dur, amp=0.35):
    n = int(SR * dur)
    t = np.arange(n) / SR
    env = np.exp(-t * 5.5) * (1 - np.exp(-t * 400))
    sig = np.zeros(n)
    for h, a in [(1, 1.0), (2, 0.55), (3, 0.35), (4, 0.22), (5, 0.12), (6, 0.08)]:
        sig += a * np.sin(2 * np.pi * f * h * t + rng.uniform(0, 6)) * np.exp(-t * (2 + h * 1.5))
    sig += 0.15 * np.sin(2 * np.pi * f * 1.004 * t)  # çift tel
    return sig * env * amp

def add(sig, start):
    s = int(start * SR)
    e = min(total, s + len(sig))
    out[s:e] += sig[: e - s]

# Hicaz dizisi (D): D Eb F# G A Bb C D  -> yarım ton
H = [0, 1, 4, 5, 7, 8, 10, 12, 13, 16, 17, 19]
phrases = [
    [(7, 1), (8, .5), (7, .5), (5, 1), (4, 1)],
    [(4, .5), (5, .5), (7, 1), (5, .5), (4, .5), (1, .5), (0, .5)],
    [(0, .5), (1, .5), (4, .5), (5, .5), (7, 1), (7, 1)],
    [(12, 1), (10, .5), (8, .5), (7, 1), (5, .5), (4, .5)],
    [(5, .5), (4, .5), (1, 1), (0, 2)],
    [(7, .5), (8, .5), (10, .5), (12, .5), (13, 1), (12, 1)],
    [(10, .5), (8, .5), (7, .5), (8, .5), (7, 1), (5, 1)],
    [(4, 1), (1, .5), (4, .5), (0, 2)],
]
order = [0, 1, 2, 4, 3, 6, 5, 7, 0, 1, 2, 4, 5, 6, 3, 7]
t = 0.0
for bi, pi in enumerate(order):
    bar_start = bi * 4 * beat
    tt = bar_start
    for semi, ln in phrases[pi]:
        d = ln * beat
        add(pluck(note_f(semi), d + 0.6), tt)
        if rng.random() < 0.3 and ln >= 1:  # süsleme
            add(pluck(note_f(semi + 1), 0.15, 0.15), tt + d * 0.5)
        tt += d
# dem (bas)
tb = np.arange(int(SR * beat * 4)) / SR
for bi in range(bars):
    root = 0 if order[bi] not in (3, 5) else 7
    f = note_f(root - 24)
    dr = 0.12 * np.sin(2 * np.pi * f * tb) * (0.6 + 0.4 * np.exp(-tb * 1.5))
    add(dr, bi * 4 * beat)

# darbuka: düm . tek tek | düm düm tek .
def dum(amp=0.6):
    n = int(SR * 0.35); t = np.arange(n) / SR
    f = 90 * np.exp(-t * 8) + 60
    return amp * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
def tek(amp=0.35):
    n = int(SR * 0.08); t = np.arange(n) / SR
    noise = rng.normal(0, 1, n)
    return amp * (np.sin(2 * np.pi * 1100 * t) * 0.6 + noise * 0.4) * np.exp(-t * 60)
pattern = [("D", 0), ("T", 1), ("T", 1.5), ("D", 2), ("D", 2.5), ("T", 3)]
for bi in range(bars):
    for k, off in pattern:
        add(dum() if k == "D" else tek(), bi * 4 * beat + off * beat)
    if bi % 4 == 3:
        for j in range(4):
            add(tek(0.22), bi * 4 * beat + 3.5 * beat + j * beat / 8)

# yumuşak bitiş/başlangıç (döngü sorunsuz)
fade = int(SR * 0.02)
out[:fade] *= np.linspace(0, 1, fade)
out[-fade:] *= np.linspace(1, 0, fade)
out = out / np.abs(out).max() * 0.8
with wave.open(sys.argv[1] if len(sys.argv) > 1 else "muzik.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype(np.int16).tobytes())
print("muzik", total / SR, "sn")
