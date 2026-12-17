# Dürüm Durağı ses efektleri ve müziği. Hepsi burada sentezlenir (telifsiz, kayıt yok).
# Kullanım: python3 tools/durum_ses.py durum-duragi-2d/ses
import numpy as np, wave, sys, os
SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "ses"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)

def yaz(ad, sig, vol=0.8):
    sig = np.asarray(sig, dtype=float)
    m = np.max(np.abs(sig)) or 1.0
    sig = np.clip(sig / m * vol, -1, 1)
    with wave.open(os.path.join(OUT, ad), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((sig * 32767).astype(np.int16).tobytes())

def t_(d): return np.arange(int(SR * d)) / SR

def lowpass(x, a):
    y = np.zeros_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y

# kes: bıçak sürtme + cızırtı
t = t_(0.28)
n = rng.standard_normal(len(t))
swish = (n - lowpass(n, 0.15)) * np.sin(np.pi * t / t[-1]) ** 2
yaz("kes.wav", swish + 0.3 * np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 30), 0.6)

# ekle: yumuşak "pop"
t = t_(0.12)
f = 500 + 900 * np.exp(-t * 40)
yaz("ekle.wav", np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 35), 0.55)

# sar: kâğıt hışırtısı
t = t_(0.45)
n = rng.standard_normal(len(t))
crackle = (rng.random(len(t)) > 0.985) * rng.standard_normal(len(t)) * 3
yaz("sar.wav", (lowpass(n, 0.4) * 0.6 + crackle) * np.sin(np.pi * t / t[-1]), 0.5)

# zil: dükkân kapı zili (iki ton)
t = t_(0.9)
z = np.zeros(len(t))
for st, fr in [(0.0, 1568), (0.18, 1319)]:
    s = int(st * SR); tt = t[: len(t) - s]
    z[s:] += (np.sin(2 * np.pi * fr * tt) + 0.4 * np.sin(2 * np.pi * fr * 2.76 * tt)) * np.exp(-tt * 6)
yaz("zil.wav", z, 0.5)

# kasa: bozuk para şıngırtısı
t = t_(0.6)
k = np.zeros(len(t))
for i in range(6):
    s = int(rng.uniform(0, 0.25) * SR); tt = t[: len(t) - s]
    fr = rng.uniform(2800, 5200)
    k[s:] += np.sin(2 * np.pi * fr * tt) * np.exp(-tt * rng.uniform(12, 25))
yaz("kasa.wav", k, 0.55)

# yanlis: alçak vızıltı
t = t_(0.35)
b = np.sign(np.sin(2 * np.pi * 140 * t)) * 0.5 + np.sin(2 * np.pi * 70 * t)
yaz("yanlis.wav", lowpass(b, 0.2) * np.exp(-t * 4), 0.5)

# fritoz: yağ cızırtısı (döngü)
t = t_(1.2)
n = rng.standard_normal(len(t))
pops = (rng.random(len(t)) > 0.995) * rng.standard_normal(len(t)) * 4
fz = (n - lowpass(n, 0.3)) * 0.4 + pops
fade = np.minimum(1, np.minimum(t / 0.05, (t[-1] - t) / 0.05))
yaz("fritoz.wav", fz * fade, 0.35)

# muzik: Uşşak dizisinde bağlama benzeri tel + def, 92 BPM, döngü
BPM = 92; beat = 60 / BPM; bars = 16
total = int(SR * beat * 4 * bars)
out = np.zeros(total)
def pluck(f, dur, amp):
    tt = t_(dur)
    env = np.exp(-tt * 4.5) * (1 - np.exp(-tt * 500))
    s = sum(a * np.sin(2 * np.pi * f * h * tt) * np.exp(-tt * (1.5 + h)) for h, a in [(1, 1), (2, .5), (3, .3), (4, .18), (5, .1)])
    s += 0.12 * np.sin(2 * np.pi * f * 1.005 * tt)
    return s * env * amp
def add(sig, start):
    s = int(start * SR); e = min(total, s + len(sig)); out[s:e] += sig[: e - s]
A = 220.0
# Uşşak yaklaşığı: A Bb(-) C D E F G A
U = [0, 1.5, 3, 5, 7, 8, 10, 12, 13.5, 15, 17]
fr = lambda d: A * 2 ** (U[d] / 12)
melodi = [
    [(3,1),(2,.5),(1,.5),(2,1),(0,1)], [(2,.5),(3,.5),(4,1),(3,1),(2,1)],
    [(4,1),(5,.5),(4,.5),(3,1),(2,1)], [(1,1),(2,1),(0,2)],
    [(7,1),(6,.5),(5,.5),(4,1),(5,1)], [(4,.5),(3,.5),(4,1),(3,1),(2,1)],
    [(2,1),(3,.5),(2,.5),(1,1),(2,1)], [(1,.5),(2,.5),(1,1),(0,2)],
]
for rep in range(2):
    for bi, bar in enumerate(melodi):
        st = (rep * 8 + bi) * 4 * beat; pos = 0
        for d, dl in bar:
            add(pluck(fr(d), dl * beat + 0.3, 0.32), st + pos * beat); pos += dl
        # dem / bas
        add(pluck(A / 2, 2 * beat, 0.25), st); add(pluck(A / 2 * 2 ** (7/12), 2 * beat, 0.18), st + 2 * beat)
# def: düm - tek - tek düm tek
def dum(st):
    tt = t_(0.3); add(np.sin(2 * np.pi * (90 + 60 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 12) * 0.5, st)
def tek(st):
    tt = t_(0.12); add(rng.standard_normal(len(tt)) * np.exp(-tt * 45) * 0.18, st)
for b in range(bars):
    s = b * 4 * beat
    dum(s); tek(s + beat); tek(s + 1.5 * beat); dum(s + 2 * beat); tek(s + 3 * beat); tek(s + 3.5 * beat)
yaz("muzik.wav", lowpass(out, 0.5), 0.6)
print("tamam:", sorted(os.listdir(OUT)))
