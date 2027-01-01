#!/usr/bin/env python3
"""Every sound in the game, cut and mixed from recordings (all CC0, from Freesound by way of FSD50K). usage: make_sounds.py takes_dir
   Writes game/assets/audio/sfx|loop/*.ogg and docs/sounds.csv"""
import sys, os, json, subprocess, csv
import numpy as np
from scipy import signal
from scipy.io import wavfile
SR = 44100; IN = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'game/assets/audio'); R = np.random.default_rng(7); USED = {}; INFO = json.load(open(f'{IN}/info.json'))
def take(k, what=''):
    USED.setdefault(str(k), set()).add(what); sr, x = wavfile.read(f'{IN}/{k}.wav'); x = x.astype(float) / 32768; x = x[:, None] if x.ndim == 1 else x
    return signal.resample_poly(x, SR, sr, axis=0) if sr != SR else x
def mono(x): return x.mean(1) if x.ndim > 1 else x
def cut(x, a, b, fi=.004, fo=.05): y = x[int(max(a, 0) * SR):int(b * SR)].copy(); return fade(y, fi, fo)
def fade(y, fi=.004, fo=.05):
    n = len(y); i = min(int(fi * SR), n // 2); o = min(int(fo * SR), n // 2); e = np.ones(n); e[:i] = np.linspace(0, 1, i); e[n - o:] = np.cos(np.linspace(0, np.pi / 2, o)) ** 2; return (y.T * e).T
def band(x, lo=0, hi=0):
    if lo: x = signal.sosfiltfilt(signal.butter(2, lo, 'hp', fs=SR, output='sos'), x, axis=0)
    if hi: x = signal.sosfiltfilt(signal.butter(2, min(hi, 20000), 'lp', fs=SR, output='sos'), x, axis=0)
    return x
def pitch(x, k): return signal.resample(x, int(len(x) / k), axis=0)
def level(x, pk=-3.0): return x * (10 ** (pk / 20) / (np.abs(x).max() + 1e-9))
def loud(x, rms=-20.0, top=-1.5): y = x * 10 ** (rms / 20) / (np.sqrt((x ** 2).mean()) + 1e-9); lim = 10 ** (top / 20); return np.tanh(y / lim) * lim
def mix(*l):
    n = max(len(a) + int(t * SR) for a, t, g in l); o = np.zeros(n)
    for a, t, g in l: a = mono(a); i = int(t * SR); o[i:i + len(a)] += a * g
    return o
def hits(x, n=8, gap=.12, back=.006):
    """where something strikes: the loudest onsets, in order"""
    m = np.abs(band(mono(x), 60)); e = np.convolve(m, np.ones(220) / 220, 'same'); d = np.maximum(0, e[660:] - e[:-660]); o = []; d = d.copy()
    for _ in range(n):
        i = int(d.argmax())
        if d[i] <= 0: break
        o.append(i / SR + .004); d[max(0, i - int(gap * SR)):i + int(gap * SR)] = 0
    return sorted(max(0, t - back) for t in o)
ONLY = set(filter(None, os.environ.get('ONLY', '').split(',')))      # names to write; nothing: all of them
def save(n, x, q=5):
    if ONLY and n.split('/')[1].rsplit('_', 1)[0] not in ONLY: return
    f = f'{OUT}/{n}.ogg'; os.makedirs(os.path.dirname(f), exist_ok=True); t = f'/tmp/snd_{os.getpid()}.wav'; x = np.clip(x, -1, 1); wavfile.write(t, SR, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t, '-c:a', 'libvorbis', '-q:a', str(q), '-map_metadata', '-1', '-fflags', '+bitexact', f], check=True); os.remove(t)
def bank(n, l, pk=-3.0):
    for i, x in enumerate(l): save(f'sfx/{n}_{i + 1}', level(mono(x), pk))
    print(n, len(l))
def loop(n, x, rms=-22.0, over=1.5):
    k = int(over * SR); a = x[:-k].copy(); w = np.linspace(0, 1, k); w = w[:, None] if x.ndim > 1 else w; a[:k] = a[:k] * np.sqrt(w) + x[-k:] * np.sqrt(1 - w); save(f'loop/{n}', loud(a, rms), 4); print('loop', n, round(len(a) / SR, 1))
def T(s): return np.arange(int(s * SR)) / SR

# --- hooves: the blow from real horses, the ground from real steps ----------------------------------------------------
gal = take(322448, 'hooves'); gal2 = take(197212, 'hooves'); soft = take(237309, 'hooves'); shod = take(345656, 'hooves on stone')
G = [cut(gal, t, t + .20, .003, .09) for t in hits(gal, 12, .09)]; G2 = [cut(gal2, t, t + .20, .003, .09) for t in hits(gal2, 12, .09)]; S = [cut(soft, t, t + .24, .004, .10) for t in hits(soft, 14, .14)]; H = [cut(shod, t, t + .26, .002, .12) for t in hits(shod, 14, .22)]
thump = [cut(take(k, 'weight of a hoof, landing'), a, a + .4, .004, .2) for k, a in ((164582, .16), (164583, .05), (164584, .12), (164585, .08))]
dry = take(395564, 'grass under a hoof'); DR = [cut(dry, t, t + .22, .008, .12) for t in hits(dry[int(4 * SR):], 14, .2)]; DR = [cut(dry[int(4 * SR):], t, t + .22, .008, .12) for t in hits(dry[int(4 * SR):], 14, .2)]
grv = take(401346, 'gravel and sand under a hoof'); GV = [cut(grv, t, t + .22, .004, .12) for t in hits(grv, 12, .2)]; earth = take(429802, 'earth under a hoof'); EA = [cut(earth, t, t + .22, .006, .12) for t in hits(earth, 12, .2)]
wood = [cut(take(k, 'poles, planks'), 0, .5, .001, .2) for k in (406270, 406271, 406272, 406273, 406275, 406276, 406277, 406278)]; boot = take(405112, 'steps on wood'); BW = [cut(boot, t, t + .3, .003, .15) for t in hits(boot, 8, .3)]
n = lambda a: level(mono(a), -1)
bank('hoof_grass', [mix((n(band(S[i % len(S)], 40, 900)), 0, .9), (n(band(DR[i], 300, 6000)), .004, .34), (n(band(G[i % len(G)], 60, 700)), 0, .4)) for i in range(8)], -6)
bank('hoof_dirt', [mix((n(band(S[i % len(S)], 40, 1200)), 0, .75), (n(band(G[i % len(G)], 50, 2600)), 0, .6), (n(band(EA[i % len(EA)], 200, 5000)), .003, .30)) for i in range(8)], -5)
bank('hoof_sand', [mix((n(band(S[(i + 3) % len(S)], 40, 600)), 0, .9), (n(band(GV[i], 700, 7000)), .005, .24), (n(band(EA[i % len(EA)], 200, 3000)), .003, .22)) for i in range(8)], -7)
bank('hoof_stone', [mix((n(H[i % len(H)]), 0, .9), (n(band(G2[i % len(G2)], 60, 1500)), 0, .3)) for i in range(8)], -7)
bank('hoof_wood', [mix((n(pitch(BW[i % len(BW)], .8)), 0, .8), (n(band(pitch(wood[i], .55), 60, 1500)), 0, .5), (n(band(S[i % len(S)], 40, 400)), 0, .5)) for i in range(8)], -4)
spl = [cut(take(k, 'water'), a, b, .004, .3) for k, a, b in ((164591, .80, 1.6), (164592, 0, .7), (164593, .10, .9), (164593, .55, 1.3), (164594, .08, .8), (164594, .4, 1.1))]
bank('hoof_water', [mix((n(cut(s, 0, .5, .003, .25)), 0, .8), (n(band(S[i], 40, 500)), 0, .4)) for i, s in enumerate(spl)], -6); bank('splash', [mix((n(s), 0, .9), (n(thump[i % 4]), 0, .3)) for i, s in enumerate(spl)], -4)
bank('takeoff', [mix((n(band(S[i], 40, 700)), 0, .8), (n(band(S[i + 2], 40, 700)), .05, .9), (n(band(EA[i], 200, 4000)), .02, .4), (n(DR[i]), .05, .25)) for i in range(4)], -4)
bank('land', [mix((n(band(thump[i], 35, 600)), 0, .9), (n(band(S[i], 40, 900)), .02, .7), (n(band(S[i + 3], 40, 900)), .13, .8), (n(EA[i]), .03, .4)) for i in range(4)], -3)
bank('knock', [mix((n(pitch(wood[i], .72)), 0, .8), (n(pitch(wood[(i + 3) % 8], .6)), .012, .45)) for i in range(6)], -3)
bank('pole', [mix((n(pitch(wood[i], .62)), 0, .8), (n(pitch(wood[(i + 2) % 8], .7)), .34, .7), (n(pitch(wood[(i + 5) % 8], .66)), .48, .4), (n(band(thump[i % 4], 40, 500)), .34, .5), (n(pitch(wood[(i + 1) % 8], .75)), .60, .2)) for i in range(4)], -3)
bank('thud', [mix((n(pitch(wood[4 + i], .9)), 0, .6), (n(band(thump[i], 60, 900)), 0, .7)) for i in range(3)], -5)

# --- voices --------------------------------------------------------------------------------------------------------------
wh = take(347036, 'a horse calling'); w2 = take(149024, 'a horse calling'); po = take(398091, 'ponies talking'); sn = take(397236, 'a horse snorting'); bl = take(400702, 'a horse blowing')
bank('neigh', [cut(band(wh, 200), .95, 4.0, .05, .7), cut(band(w2, 200), 3.35, 5.0, .03, .3), cut(band(pitch(wh, 1.08), 200), .9, 3.4, .05, .6)], -4)
bank('nicker', [cut(band(po, 150), 14.9, 16.4, .06, .4), cut(band(po, 150), 17.0, 18.4, .06, .4), cut(band(po, 150), 18.6, 20.2, .06, .4)], -8)
bank('snort', [cut(band(sn, 120), .42, 1.0, .03, .15), cut(band(sn, 120), 1.85, 2.5, .03, .15), cut(band(bl, 120), 6.0, 7.1, .05, .3), cut(band(bl, 120), 18.0, 18.9, .05, .3)], -8)
ca = take(382290, 'a horse eating a carrot'); ea = take(365138, 'a horse eating'); bank('eat', [cut(band(ca, 90), 1.2, 3.4, .03, .3), cut(band(ca, 90), 3.5, 5.6, .03, .3), cut(band(ea, 150), 10, 12.6, .08, .5)], -6)
bank('breath', [cut(band(take(275388, 'a horse out of breath'), 150), .2, 2.4, .08, .4)], -8)
ck = [take(k, 'a hen') for k in (233093, 233095, 233092)]; bank('cluck', [cut(ck[0], .33, .60), cut(ck[0], .55, .86), cut(ck[1], .34, .60), cut(ck[1], .85, 1.15), cut(band(ck[2], 200), .2, .8, .03, .1)], -8); bank('rooster', [cut(take(411424, 'the rooster'), .08, 3.4, .03, .4)], -8)

# --- leather, straw, buckets, doors ------------------------------------------------------------------------------------------
eq = take(396429, 'saddle and leather'); bag = take(391882, 'leather'); bank('leather', [cut(band(eq, 200, 5000), .32, .62, .02, .1), cut(band(eq, 200, 5000), .72, 1.0, .02, .1), cut(band(eq, 200, 5000), 1.0, 1.3, .02, .1)], -12)
bank('saddle', [mix((n(cut(eq, .3, 1.7, .01, .2)), 0, .6), (n(band(thump[0], 60, 600)), .08, .5)), mix((n(cut(eq, .7, 1.7, .01, .2)), 0, .6), (n(band(thump[2], 60, 600)), .05, .5))], -8)
fst = take(422745, 'straw'); fst = band(fst, 300); bank('straw', [cut(fst, 0, .45, .03, .15), cut(fst, .2, .75, .03, .2), cut(fst, .65, 1.09, .03, .15)], -9)
br = take(144468, 'the brush'); bank('brush', [cut(band(pitch(br, .62), 250, 6000), t, t + .34, .06, .14) for t in (1.2, 3.1, 5.0, 7.3, 9.4)], -11)
dr = take(402464, 'the stable door'); bank('door', [cut(dr, 1.2, 2.7, .05, .4), cut(dr, 6.05, 6.7, .02, .2)], -8); bank('pour', [cut(take(402323, 'filling a bucket'), .3, 3.4, .1, .4)], -8)
bank('pat', [mix((n(band(thump[i], 80, 900)), 0, .8), (n(band(DR[i], 400, 3000)), 0, .08), (n(band(thump[(i + 1) % 4], 80, 900)), .22, .6)) for i in range(3)], -10)
bank('step_grass', [band(DR[i + 4], 250, 6000) for i in range(8)], -15); bank('step_dirt', [band(EA[i], 120, 5000) for i in range(8)], -14); bank('step_stone', [mix((n(band(BW[i % len(BW)], 120, 3000)), 0, .5), (n(band(EA[i], 300, 5000)), 0, .5)) for i in range(6)], -14)

# --- the show, and small signs ---------------------------------------------------------------------------------------------
cc = take(397434, 'the crowd'); c2 = take(432330, 'the crowd'); c3 = take(391326, 'the crowd'); bank('cheer', [cut(cc, .5, 6.0, .15, 2.4), cut(cc, 7, 12.5, .3, 2.4)], -5); bank('clap', [cut(c2, .5, 4.2, .2, 1.6), cut(c3, 2.0, 5.4, .2, 1.4)], -9)
gs = take(333412, 'the crowd holds its breath'); bank('ooh', [cut(gs, .1, 1.5, .06, .7), pitch(cut(gs, .1, 1.5, .06, .7), .88)], -10)
sb = take(353233, 'the starting bell'); bank('bell', [mix((n(cut(sb, .10, 1.6, .001, .9)), 0, .8), (n(cut(sb, .10, 2.4, .001, 1.4)), .26, .9))], -6)
gl = take(348911, 'small signs'); g1 = cut(gl, 0, 1.6, .001, .9); bank('chime', [g1], -6); bank('count', [cut(pitch(gl, .75), 0, .35, .001, .2)], -8); bank('ring', [mix((n(cut(pitch(gl, 1.5), 0, .9, .001, .5)), 0, .7), (n(cut(pitch(gl, 2.0), 0, 1.0, .001, .6)), .06, .6))], -6)
bank('coins', [mix((n(cut(take(393911, 'coins'), .03, .3)), 0, .8), (n(cut(pitch(take(393911), 1.12), .03, .3)), .09, .6))], -10); ch = take(399234, 'the glade'); bank('shimmer', [cut(ch, .1, 6.0, .02, 3.0)], -9)
bank('heart', [mix((n(cut(pitch(gl, 1.0), 0, 1.0, .002, .7)), 0, .5), (n(cut(pitch(gl, 1.25), 0, 1.2, .002, .8)), .09, .5))], -10); bank('flag', [cut(take(402238, 'cloth in the air'), .2, .9, .02, .3)], -12)
rel = take(418229, 'the bow'); sw = take(395264, 'the arrow'); bank('arrow', [mix((n(cut(rel, .68, 1.0, .001, .15)), 0, .5), (n(cut(sw, 0, .5, .002, .2)), .02, .7))], -7)
t = T(1.05); f = np.where(t < .42, 1500 + 900 * np.sin(np.clip(t / .42, 0, 1) * np.pi / 2), 1700 + 1150 * np.clip((t - .5) / .4, 0, 1) ** .8); f = band(f, 0, 30); en = np.interp(t, [0, .04, .36, .43, .50, .56, .92, 1.05], [0, .9, .8, 0, 0, 1, .7, 0]); wn = band(R.standard_normal(len(t)), 1200, 4500); bank('whistle', [en * (np.sin(2 * np.pi * np.cumsum(f * (1 + .006 * np.sin(2 * np.pi * 6 * t))) / SR) + .10 * wn)], -9)
def tone(hz, s, k=6.0, h=(1, .3, .1)): t = T(s); return sum(a * np.sin(2 * np.pi * hz * (i + 1) * t) for i, a in enumerate(h)) * np.exp(-k * t) * np.minimum(1, t / .003)
bank('ui_move', [tone(660, .12, 34)], -22); bank('ui_ok', [mix((tone(587, .3, 14), 0, .6), (tone(880, .4, 11), .06, .6))], -16); bank('ui_back', [mix((tone(587, .3, 16), 0, .5), (tone(440, .35, 13), .06, .5))], -18); bank('ui_open', [mix((tone(440, .3, 14), 0, .5), (tone(659, .4, 11), .05, .5))], -18); bank('ui_talk', [tone(494, .09, 40)], -22)
bank('shutter', [mix((n(cut(rel, .68, .9, .001, .1)), 0, .6), (n(cut(rel, .68, .8, .001, .05)), .09, .5))], -10)

bk = take(390805, 'the dog'); bank('bark', [cut(bk, a - .03, a + .34, .004, .12) for a in (9.84, 10.92, 12.92, 14.0, 15.12, 16.42)], -7); bank('pant', [cut(band(take(144028, 'the dog, out of breath'), 250), 4.9, 7.25, .15, .3)], -16)

# --- all round ----------------------------------------------------------------------------------------------------------------
loop('birds', band(take(394851, 'birds'), 900), -27); loop('crickets', band(take(395222, 'crickets at night'), 700), -29); loop('rain', band(take(398739, 'rain')[:int(16.4 * SR)], 90), -22); loop('river', band(take(411843, 'the river'), 80), -23); loop('crowd', cut(take(421168, 'the crowd, waiting'), .5, 7.6, .01, .01), -26)
owl = take(398734, 'an owl'); bank('owl', [cut(band(owl, 150, 1500), .2, 3.9, .2, .5)], -14)
m = 14; t = T(m); wd = band(R.standard_normal((len(t), 2)), 60, 700); wd *= (.65 + .35 * np.sin(2 * np.pi * t / 7 + 1) * np.sin(2 * np.pi * t / 4.7))[:, None]; loop('wind', wd, -24)
with open(os.path.join(os.path.dirname(OUT), '../../docs/sounds.csv'), 'w', newline='') as o: c = csv.writer(o); c.writerow(['number', 'name', 'by', 'link', 'licence', 'used for']); [c.writerow([k, INFO[k][0], INFO[k][1], f'https://freesound.org/s/{k}/', 'CC0 1.0', ', '.join(sorted(x for x in USED[k] if x))]) for k in sorted(USED, key=int)]
