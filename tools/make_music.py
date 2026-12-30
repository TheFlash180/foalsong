#!/usr/bin/env python3
"""The score of Foalsong.
    python3 tools/make_music.py [piece]    play it into game/assets/audio/music    (check: read it for wrong notes)
One lullaby runs through everything: D F# | A B | A F# G | E. Gran hums it slowly in three; on horseback the same notes gallop in six-eight; at the show a band marches it.
Needs fluidsynth and fluid-soundfont-gm (MIT) besides numpy, scipy, numba and ffmpeg."""
import sys
from score_kit import *
# in three
A1 = 'D4:2 F#4:1 | A4:2 B4:1 | A4:1.5 F#4:.5 G4:1 | E4:3'
A2 = 'D4:2 F#4:1 | A4:2 D5:1 | C#5:1.5 B4:.5 A4:1 | D5:3'
B1 = 'B4:2 D5:1 | F#5:2 E5:1 | D5:1.5 C#5:.5 B4:1 | A4:3'
B2 = 'G4:2 B4:1 | D5:2 B4:1 | A4:1 F#4:1 G4:1 | E4:3'
HA1 = 'D Bm7 Gmaj7 A7sus4'; HA2 = 'D/F# G A7 D'; HB1 = 'G D/F# Em7 A'; HB2 = 'G Em7 D/F# A7sus4'
# in four
M1 = 'D4:3 F#4:1 | A4:3 B4:1 | A4:1.5 F#4:.5 G4:2 | E4:4'
M2 = 'D4:3 F#4:1 | A4:3 D5:1 | C#5:1.5 B4:.5 A4:2 | D5:4'
N1 = 'B4:3 D5:1 | F#5:3 E5:1 | D5:1.5 C#5:.5 B4:2 | A4:4'
N2 = 'G4:3 B4:1 | D5:3 B4:1 | A4:2 F#4:1 G4:1 | E4:4'
# in six-eight, at a canter
C1 = 'D4:2 F#4:1 A4:3 | B4:2 A4:1 F#4:3 | G4:2 A4:1 B4:2 G4:1 | A4:5 -:1'
C2 = 'D4:2 F#4:1 A4:3 | D5:2 C#5:1 A4:3 | B4:2 C#5:1 D5:2 B4:1 | D5:5 -:1'
D1_ = 'B4:3 D5:3 | F#5:4 E5:2 | D5:2 C#5:1 B4:3 | A4:5 -:1'
D2_ = 'G4:3 B4:3 | D5:4 B4:2 | A4:2 F#4:1 G4:3 | E4:5 -:1'
HC1 = 'D Bm7 G A'; HC2 = 'D/F# F#m7 G:.5 A7:.5 D'; HD1 = 'G D/F# Em7 A'; HD2 = 'G Bm7 D/A:.5 Em7:.5 A7sus4'
def up(t): return re.sub(r'\d(?=\^?:)', lambda m: str(int(m[0]) + 1), t)
def down(t): return re.sub(r'\d(?=\^?:)', lambda m: str(int(m[0]) - 1), t)
SCORE = {}
def piece(name, bpm, bpb, bars, loop=True, tail=0, **kw):
    def d(fn): SCORE[name] = (bpm, bpb, bars, loop, tail, fn, kw); return fn
    return d
def seq(l, bpb, start=0, **k):
    """[(bar, text)] -> notes"""
    return [n for b, t in l for n in mel(t, at=(start + b) * bpb, **k)]
def orch(s, ch, vol=-6, lo=48, hi=77, expr=None, seed=3, alive=.6, inst='strings', low=True, v=.6):
    P = parts(ch, 4, lo, hi, None, v, seed, alive)
    for i, (line, pan) in enumerate(zip(P, (.35, .15, -.2, -.45))): s.add(inst, line, vol - 4.5 + (1.0 if i == 3 else 0), pan, expr, leg=1.03)
    s.pad([n for l in P for n in l], 'strings', vol - 5, 0, expr, spec='hp120 pk320:-4:.8 lp6500')
    if low: b = bass(ch, 36, v); s.add('basses', b, vol - 3, .3, expr); s.add('strings', b, vol - 5, .3, expr, spec='lp1500')
def pizz(s, ch, a, b, rh, vol=-7): s.add('pizz', [n for n in bass(ch, 38, .6, rh) if a <= n[0] < b], vol, .2)

@piece('title', 90, 3, 40, lufs=-18)
def _(s):
    ch = prog('D Bm7 G A7sus4 | ' * 1 + f'{HA1} {HA2} {HB1} {HB2} {HA1} {HA2} | {HB1} {HB2} | G D/F# Em7 A7sus4', 3); e = [(0, .25), (12, .4), (36, .6), (60, .75), (84, .95), (108, .5), (120, .25)]
    orch(s, ch, -6, expr=e, seed=4, alive=.7); s.add('harp', arp(ch, [0, 2, 3, 4, 3, 2], .5, 45, 6, .5, accent=[1, .7, .75, .85, .7, .65], skip=.05, seed=2), -5, .3)
    s.add('piano', seq([(0, 'A4:3 | -:3 | B4:2 G4:1 | E4:3')], 3, v=.35) + seq([(4, A1), (8, A2)], 3, v=.5) + seq([(4, up(A1)), (8, up(A2))], 3, v=.26), 0, -.05)
    s.add('flute', seq([(12, up(B1)), (16, up(B2))], 3, v=.58), -2, -.2); s.add('cello', seq([(12, 'G3:3 | A3:2 F#3:1 | G3:2 B3:1 | C#4:3'), (16, 'B3:3 | G3:2 B3:1 | D4:2 B3:1 | A3:3')], 3, v=.5), -4, .35)
    s.add('strings', seq([(20, up(A1)), (24, up(A2))], 3, v=.68) + seq([(20, A1), (24, A2)], 3, v=.55), 1, -.25); s.add('horn', seq([(20, 'F#3:2 A3:1 | D4:3 | B3:2 D4:1 | C#4:3'), (24, 'A3:2 D4:1 | D4:3 | E4:2 C#4:1 | F#4:3')], 3, v=.5), -4, .3)
    s.add('oboe', seq([(28, B1), (32, B2)], 3, v=.5), -2, .1); s.add('celesta', arp(ch[20:36], [3, 5, 4], 1, 74, 6, .32, seed=4), -13, .5); s.add('piano', seq([(36, 'B4:2 D5:1 | A4:3 | G4:2 B4:1 | A4:3')], 3, v=.32), -1, 0)

@piece('farm', 84, 4, 40, lufs=-20.5)
def _(s):
    ch = prog('D G D/F# A | D Bm7 G A | D/F# G A7 D | G D/F# Em7 A | G Bm7 D/A Em9 | D Bm7 Gmaj7 A7sus4 | D/F# G A7 D | Em9 D/F# G A | Bm7 Gmaj7 D/F# Em7 | G D/A A7sus4 D', 4)
    g = arp(ch, [0, 2, 4, 3, 5, 3, 4, 2], .5, 42, 6, .5, accent=[1, .6, .75, .6, .85, .6, .7, .55], skip=.10, seed=5); s.add('guitar', g, -3, .3); s.add('guitar', arp(ch, [3, -1, 5, 4, -1, 5, -1, 4], .5, 50, 6, .35, skip=.1, seed=6), -8, -.4)
    e = [(0, .2), (32, .45), (64, .7), (96, .4), (128, .65), (160, .2)]; s.pad([n for l in parts(ch, 3, 55, 76, None, .5, 7, .5) for n in l], 'warm', -9, 0, e, att=1.8, rel=2.4)
    s.add('flute', seq([(4, up(M1)), (8, up(M2))], 4, v=.5), -2, -.2); s.add('clar', seq([(12, N1), (16, N2)], 4, v=.5), -2, .2); s.add('piano', seq([(20, M1), (24, M2)], 4, v=.42) + seq([(20, up(M1)), (24, up(M2))], 4, v=.25), -1, 0)
    s.add('violin', seq([(28, 'G4:3 B4:1 | A4:4 | D5:2 B4:2 | C#5:4'), (32, N1)], 4, v=.42), -4, -.3); s.add('piano', seq([(36, 'B4:2 G4:2 | A4:4 | G4:1 F#4:1 E4:2 | D4:4')], 4, v=.35), -2, 0)
    pizz(s, ch, 64, 144, [(0, 1, 1), (2, 1, .7)], -9); s.drum(hits('x...o.,.', .5, 80, 60, 0, .5), 'frame', -17, .1)

@piece('ride', 180, 6, 52, lufs=-17.5)
def _(s):
    ch = prog(f'D D G A | {HC1} {HC2} {HD1} {HD2} | {HC1} {HC2} | Bm7 G D/F# A | Bm7 G Em7 A7sus4 | {HD1} {HD2} | {HC1} {HC2} | G A D D'.replace('| G A D D', ''), 6); e = [(0, .4), (24, .55), (72, .75), (120, .65), (168, .5), (216, .95), (288, .5)]
    orch(s, ch, -7, expr=e, seed=9, alive=.5); s.add('spicc', arp(ch, [0, 2, 3, 1, 3, 2], 1, 50, 6, .5, .6, [1, .6, .7, .9, .6, .7]), -6, -.3); pizz(s, ch, 0, 312, [(0, 1, 1), (3, 1, .75), (5, .8, .5)], -6)
    s.add('guitar', arp(ch, [0, 3, 4, 2, 4, 3], 1, 45, 6, .5, accent=[1, .55, .7, .9, .55, .7], seed=3), -6, .4); s.drum(hits('X.ox.o', 1, 0, 312, 0, .55), 'frame', -13, .1); s.drum(hits('x..o..', 1, 72, 216, 0, .5), 'tom', -16, -.1)
    s.add('flute', seq([(4, up(C1)), (8, up(C2))], 6, v=.62), -1, -.2); s.add('oboe', seq([(8, C2)], 6, v=.5), -4, .15); s.add('strings', seq([(12, D1_), (16, D2_)], 6, v=.62) + seq([(12, up(D1_)), (16, up(D2_))], 6, v=.5), 0, -.25)
    s.add('horn', seq([(20, C1), (24, C2)], 6, v=.62), 0, .3); s.add('clar', seq([(28, 'F#4:3 D4:3 | G4:4 B4:2 | A4:2 F#4:1 D4:3 | E4:5 -:1'), (32, 'F#4:3 B4:3 | D5:4 B4:2 | G4:2 A4:1 B4:3 | A4:5 -:1')], 6, v=.55), -1, .1)
    s.add('strings', seq([(36, up(D1_)), (40, up(D2_))], 6, v=.75) + seq([(36, D1_), (40, D2_)], 6, v=.65), 2, -.25); s.add('horn', seq([(36, 'D4:3 G4:3 | A4:4 F#4:2 | G4:3 E4:3 | C#4:5 -:1'), (40, 'B3:3 D4:3 | F#4:4 D4:2 | D4:3 E4:3 | D4:5 -:1')], 6, v=.6), -2, .3); s.add('glock', seq([(36, up(D1_))], 6, v=.35), -14, -.4)
    s.add('flute', seq([(44, 'D5:2 F#5:1 A5:3 | B5:2 A5:1 F#5:3 | G5:2 F#5:1 E5:3 | A5:5 -:1')], 6, v=.5), -2, -.2)

@piece('night', 60, 3, 36, lufs=-22)
def _(s):
    ch = prog(f'D D Gmaj7 Gmaj7 | {HA1} {HA2} | Bm7 Gmaj7 Em9 A7sus4 | {HB1} {HB2} | {HA1} {HA2} | Gmaj7 D/F# Em9 D', 3); s.add('box', seq([(4, up(A1)), (8, up(A2))], 3, v=.42) + arp(ch[4:12], [2, 4, 3], 1, 62, 6, .24), -1, .1)
    s.add('piano', seq([(16, B1), (20, B2)], 3, v=.36) + [(b, L * 1.2, p, .3) for b, L, p, v in bass(ch, 38) if 36 <= b < 96], -1, 0); s.add('harp', arp(ch, [0, 2, 4], 1, 45, 6, .33, skip=.12, seed=8), -7, .3); s.add('celesta', seq([(24, up(A1)), (28, up(A2))], 3, v=.36), -2, -.2)
    e = [(0, .4), (36, .6), (60, .8), (90, .55), (120, .4)]; s.pad([n for l in parts(ch, 3, 55, 78, None, .5, 7, .4) for n in l], 'air', -7, 0, e, att=2.4, rel=3, val=.6); s.add('cello', seq([(12, 'D3:3 | B3:2 A3:1 | G3:3 | A3:3'), (32, 'G3:3 | F#3:2 A3:1 | B3:2 G3:1 | A3:3')], 3, v=.36), -6, .3)

@piece('glade', 60, 4, 32, lufs=-20)
def _(s):
    ch = prog('Dadd9 G/D Bm9 Gmaj7 | D/F# Gmaj9 Em9 A7sus4 | Dadd9 Bm7 Gmaj7 A7sus4 | D/F# G A7sus4 D | G D/F# Em9 A | G Em7 D/F# A7sus4 | Bm7 Gmaj7 D/F# Em9 | Gmaj7 D/A A7sus4 Dadd9'.replace('Bm9', 'Bm7'), 4)
    s.add('harp', arp(ch, [0, 2, 4, 5, 7, 5, 4, 2], .5, 45, 8, .42, accent=[1, .7, .75, .8, .9, .7, .7, .6], seed=3), -4, .3); s.add('celesta', arp(ch, [2, 5, 3, 6], 1, 74, 7, .3, skip=.25, seed=9), -8, -.4)
    e = [(0, .3), (32, .55), (64, .9), (96, .7), (128, .3)]; s.add('ahh', [n for l in parts(ch, 3, 57, 78, None, .5, 5, .4) for n in l], -7, 0, e); s.pad([n for l in parts(ch, 3, 60, 84, None, .5, 7, .3) for n in l], 'air', -7, 0, e, att=2.2, rel=3, val=.6)
    s.sing(seq([(8, M1), (12, M2)], 4, v=.6), -2, -.05, vowel='ah'); s.add('flute', seq([(16, up(N1)), (20, up(N2))], 4, v=.45), -2, -.2); s.sing(seq([(24, 'F#4:4 | B4:3 A4:1 | A4:4 | G4:3 E4:1'), (28, 'B4:3 G4:1 | A4:4 | G4:2 E4:2 | D4:4')], 4, v=.5), -3, .05); s.pad([(b, L, bass([(b, L, n)], 38)[0][2], .5) for b, L, n in ch], 'warm', -8, 0, e, att=2, rel=3)

def march(s, ch, bpb, a, b, vol=-6):
    s.add('tuba', [n for n in bass(ch, 36, .6, [(0, .8, 1), (2, .8, .8)]) if a <= n[0] < b], vol - 2, .15); off = [(b0 + t, .4, p, .5) for (b0, L, n) in ch for t in np.arange(1, L, 2) for p in lead([(b0, L, n)], 3, 57, 72)[0] if a <= b0 + t < b]; s.add('horn', off, vol - 3, -.3, tight=True)
    s.add('kit', [(q, .2, 38, .42 if (q * 2) % 4 == 2 else .22) for q in np.arange(a, b, .5) if int(q * 2) % 8 not in (1, 5)], vol - 11, .1); s.drum(hits('x.o.', 1, a, b - a, 0, .55), 'big', vol - 9)

@piece('show', 108, 4, 32, lufs=-19.5)
def _(s):
    ch = prog(f'D G D A7sus4 | D Bm7 G A | D/F# G A7 D | G D/F# Em7 A | G Em7 D/F# A7sus4 | D Bm7 G A | D/F# G A7 D | G A7 D D', 4); march(s, ch, 4, 0, 128)
    s.add('trumpet', seq([(4, M1), (8, M2)], 4, v=.55), -2, -.2); s.add('clar', seq([(4, down(up(M1))), (12, N1), (16, N2)], 4, v=.55), -2, .2); s.add('picc', seq([(20, up(M1)), (24, up(M2))], 4, v=.45), -5, -.3); s.add('trumpet', seq([(20, M1), (24, M2)], 4, v=.6), -1, -.2)
    s.add('bone', seq([(12, 'G3:3 B3:1 | A3:3 A3:1 | G3:2 B3:2 | C#4:4'), (20, 'F#3:3 A3:1 | D4:4 | B3:2 D4:2 | C#4:4'), (24, 'A3:3 D4:1 | B3:4 | E4:2 C#4:2 | D4:4')], 4, v=.55), -4, .3); s.add('glock', seq([(24, up(M2))], 4, v=.35), -13, .4); s.add('trumpet', seq([(0, 'D4:1 D4:.5 D4:.5 F#4:1 A4:1 | B4:2 G4:2 | A4:3 F#4:1 | E4:4'), (28, 'B4:2 D5:2 | C#5:2 E5:2 | D5:4 | -:4')], 4, v=.55), -2, 0)

@piece('race', 210, 6, 56, lufs=-15.5)
def _(s):
    ch = prog('Bm7 Bm7 G A | Bm7 D G A | ' + f'{HC1} {HC2} | Bm7 G D/F# A | Bm7 G Em7 A7sus4 | {HD1} {HD2} | Bm7 G D A | Em7 G A A7sus4 | {HC1} {HC2} | {HD1} {HD2}', 6); n = 56 * 6; e = [(0, .6), (48, .8), (96, .7), (144, .95), (192, .7), (240, 1), (n, .7)]
    s.add('spicc', arp(ch, [0, 1, 2, 1, 2, 3], 1, 50, 6, .62, .6, [1.1, .6, .7, .95, .6, .7]) + arp(ch, [3, 2, 3, 4, 3, 4], 1, 57, 6, .5, .6, [1.1, .6, .7, .95, .6, .7]), -3, -.2, e); orch(s, ch, -8, expr=e, seed=12, alive=.3); s.add('strings', bass(ch, 36, .7, [(0, .8, 1), (2, .7, .6), (3, .8, .9), (5, .7, .7)]), -3, .3, spec='lp2200')
    s.drum(hits('X.xx.x', 1, 0, n, 0, .7), 'tom', -11, .1); s.drum(hits('X.....x.....', 1, 0, n, 0, .75), 'big', -8); s.drum(hits('o,xo,x', 1, 48, n - 48, 0, .5), 'shake', -20, .4); s.drum(hits('..x..X', 1, 144, n - 144, 0, .5), 'slap', -17, -.3)
    s.add('horn', seq([(8, C1), (12, C2)], 6, v=.7), 1, .3); s.add('trumpet', seq([(24, D1_), (28, D2_)], 6, v=.6), -1, -.2); s.add('strings', seq([(24, up(D1_)), (28, up(D2_))], 6, v=.7), 0, -.3); s.add('strings', seq([(16, 'F#4:3 D4:3 | G4:4 B4:2 | A4:2 F#4:1 D4:3 | E4:5 -:1'), (20, 'F#4:3 B4:3 | D5:4 B4:2 | G4:2 A4:1 B4:3 | A4:5 -:1')], 6, v=.65), 0, -.2)
    s.add('horn', seq([(32, 'F#4:5 -:1 | G4:3 B4:3 | A4:5 -:1 | E4:3 C#4:3'), (36, 'G4:5 -:1 | B4:3 G4:3 | A4:5 -:1 | D5:3 E5:3')], 6, v=.65), 0, .3); s.add('strings', seq([(40, up(C1)), (44, up(C2)), (48, up(D1_)), (52, up(D2_))], 6, v=.78) + seq([(40, C1), (44, C2), (48, D1_), (52, D2_)], 6, v=.66), 2, -.25); s.add('trumpet', seq([(40, C1), (44, C2)], 6, v=.55), -3, 0); s.add('timp', [(b, L * .5, bass([(b, L, c)], 38)[0][2], .5) for b, L, c in ch if L >= 6], -7, .2)

@piece('show_ride', 168, 6, 48, lufs=-18)
def _(s):
    ch = prog(f'D G D A | {HC1} {HC2} | {HD1} {HD2} | Bm7 Em7 A D/F# | G Em7 A7sus4 A | {HC1} {HC2} | {HD1} {HD2} | D G A D'.replace('A7sus4 A |', 'A7sus4 A |'), 6); n = 288; e = [(0, .4), (96, .7), (168, .6), (240, .9), (n, .4)]
    pizz(s, ch, 0, n, [(0, 1, 1), (3, 1, .8)], -4); s.add('pizz', arp(ch, [-1, 2, 3, -1, 3, 2], 1, 50, 6, .55, .5), -5, -.35); s.add('marimba', arp(ch, [0, 2, 4, 3, 2, 4], 1, 57, 6, .4, .6, [1, .5, .7, .9, .5, .6], skip=.12, seed=3), -8, .4); orch(s, ch, -10, expr=e, seed=15, alive=.4, low=False)
    s.drum(hits('x.ox.o', 1, 24, n - 24, 0, .5), 'frame', -15, .1); s.drum(hits(',.o,.o', 1, 72, n - 72, 0, .5), 'shake', -22, .4); s.add('clar', seq([(4, C1), (8, C2)], 6, v=.58), -1, .15); s.add('flute', seq([(12, up(D1_)), (16, up(D2_))], 6, v=.55), -1, -.2)
    s.add('bassoon', seq([(20, 'B2:2 D3:1 F#3:3 | G3:2 F#3:1 E3:3 | A3:2 G3:1 E3:3 | F#3:5 -:1'), (24, 'G3:2 A3:1 B3:3 | E3:3 G3:3 | A3:2 B3:1 A3:3 | C#4:5 -:1')], 6, v=.6), -1, .2); s.add('strings', seq([(28, up(C1)), (32, up(C2))], 6, v=.62), 0, -.25); s.add('oboe', seq([(28, C1), (32, C2)], 6, v=.5), -3, .1); s.add('flute', seq([(36, up(D1_)), (40, up(D2_))], 6, v=.55), -2, -.2); s.add('violin', seq([(36, D1_), (40, D2_)], 6, v=.55), -2, -.3); s.add('clar', seq([(44, 'D4:2 F#4:1 A4:3 | B4:3 G4:3 | A4:2 G4:1 E4:3 | D4:5 -:1')], 6, v=.5), -2, .1)

@piece('dressage', 126, 3, 60, lufs=-18)
def _(s):
    H = f'{HA1} {HA2} {HB1} {HB2} {HA1} {HA2}'; ch = prog(f'D D A7sus4 A7sus4 | {H} | Bm7 F#m7 G D/F# Em7 G A7sus4 A | Bm7 Gmaj7 D/F# A Em7 G A7sus4 A7 | {HA1} {HA2} | {HB1} {HB2} | G A7 D D'.replace('| G A7 D D', ''), 3); e = [(0, .3), (12, .5), (60, .7), (84, .55), (132, .85), (192, .4)]
    orch(s, ch, -7, expr=e, seed=21, alive=.7); s.add('harp', arp(ch, [0, 3, 4], 1, 45, 6, .5, accent=[1, .65, .65], seed=2), -4, .3); s.add('pizz', arp(ch, [-1, 3, 3], 1, 50, 6, .4, .5), -8, -.3)
    s.add('violin', seq([(4, up(A1)), (8, up(A2))], 3, v=.55), -1, -.25); s.add('oboe', seq([(12, B1), (16, B2)], 3, v=.52), -1, .1); s.add('strings', seq([(20, up(A1)), (24, up(A2))], 3, v=.62) + seq([(20, A1), (24, A2)], 3, v=.5), 0, -.25)
    s.add('clar', seq([(28, 'F#4:2 B4:1 | A4:2 F#4:1 | G4:1 A4:1 B4:1 | A4:3 | G4:2 E4:1 | B4:2 G4:1 | A4:2 D5:1 | C#5:3')], 3, v=.52), -1, .15); s.add('flute', seq([(36, 'D5:2 F#5:1 | B5:2 A5:1 | F#5:1 G5:1 A5:1 | E5:3 | G5:2 E5:1 | D5:2 B4:1 | D5:2 E5:1 | C#5:3')], 3, v=.52), -1, -.2); s.add('strings', seq([(44, up(A1)), (48, up(A2)), (52, up(B1)), (56, up(B2))], 3, v=.7) + seq([(44, A1), (48, A2), (52, B1), (56, B2)], 3, v=.55), 1, -.25); s.add('horn', seq([(44, 'F#3:2 A3:1 | D4:3 | B3:2 D4:1 | C#4:3'), (52, 'D4:3 | D4:2 A3:1 | B3:2 G3:1 | C#4:3')], 3, v=.5), -4, .3); s.add('celesta', arp(ch[44:60], [3, 5, 4], 1, 74, 6, .3, seed=4), -13, .5); s.add('harp', seq([(60, 'D5:1 A4:1 F#4:1 | G4:1 B4:1 D5:1 | C#5:1 A4:1 E4:1 | D5:3')], 3, v=.4), -3, .2) if len(ch) > 60 else None

@piece('win', 120, 4, 3, loop=False, tail=2.5, lufs=-16)
def _(s):
    ch = prog('G A D', 4); orch(s, ch, -4, v=.7, alive=0); s.add('trumpet', mel('B4:.5 B4:.5 D5:1 G4:1 B4:1 | C#5:.5 C#5:.5 E5:1 A4:1 C#5:1 | F#5:4', v=.72), 1, -.15); s.add('horn', mel('G4:2 D4:2 | E4:2 A4:2 | A4:4', v=.62), -2, .3); s.add('timp', [(0, 1, 43, .6), (4, 1, 45, .6), (7, .5, 45, .5), (7.5, .5, 45, .6), (8, 3, 38, .8)], -4, .1); s.add('glock', mel('-:8 A6:.5 D7:3', v=.45), -11, .4)

@piece('sting', 72, 3, 3, loop=False, tail=3.0, lufs=-19)
def _(s):
    ch = prog('G A7sus4 D', 3); s.pad([n for l in parts(ch, 4, 50, 76, None, .5, 7, 0) for n in l], 'strings', -5, 0, att=.6, rel=2.2); s.add('harp', arp(ch, [0, 2, 3, 4, 5, 4], .5, 45, 6, .5), -2, .3); s.add('celesta', mel('B4:1 D5:1 G5:1 | A5:1.5 F#5:.5 E5:1 | D5:3', v=.45), -1, -.1); s.add('flute', mel('B4:2 D5:1 | E5:2 C#5:1 | D5:3', v=.42), -4, -.2)

def dry(name):
    bpm, bpb, bars, loop, tail, fn, kw = SCORE[name]; s = Song(name, bpm, bpb, bars, loop, tail); s.dry = True; fn(s); return s
def check(name):
    s = dry(name); bad = [f'{n[0]} bar {n[2] // s.bpb + 1:.0f} plays {n[4]}' for n in s.log if n[4] % 12 not in SCALE] + [f'{n[0]} starts at beat {n[2]}, after the end' for n in s.log if s.loop and n[2] >= s.bars * s.bpb]; end = max(n[2] + n[3] for n in s.log); seen = {}; lg = [n for n in s.log if n[3] >= .9]
    for i, x in enumerate(lg):
        for y in lg[i + 1:]:
            ov = min(x[2] + x[3], y[2] + y[3]) - max(x[2], y[2]); iv = abs(x[4] - y[4])
            if ov >= 1.5 and iv in (1, 13) and (iv == 13 or min(x[4], y[4]) < 62): seen.setdefault(int(max(x[2], y[2]) // s.bpb) + 1, set()).add(f'{x[0]}/{y[0]} {min(x[4], y[4])}+{max(x[4], y[4])}')
    print(name, len(s.log), 'notes, ends', end, 'of', s.bars * s.bpb, bad[:5], dict(list(seen.items())[:12]))
if __name__ == '__main__':
    a = sys.argv[1:]
    if a and a[0] == 'check': [check(n) for n in SCORE if len(a) == 1 or n in a]; sys.exit()
    for n in SCORE:
        if not a or n in a: bpm, bpb, bars, loop, tail, fn, kw = SCORE[n]; s = Song(n, bpm, bpb, bars, loop, tail); fn(s); s.finish(**{('lufs_to' if k == 'lufs' else k): v for k, v in kw.items()})
