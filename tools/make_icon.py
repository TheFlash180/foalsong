#!/usr/bin/env python3
"""The game's icon: a horse's head in profile before the sun, with a horn. The outline comes from the game's own horse.
-> game/assets/ui/icon.png, packaging/foalsong.ico, side.bmp, head.bmp"""
from PIL import Image, ImageDraw, ImageFilter
import json, math, numpy as np
D = 'game/assets/horse/'; h = json.load(open(D + 'horse.json')); b = open(D + 'horse.bin', 'rb').read()
arr = lambda k, t: np.frombuffer(b, t, h['off'][k][1], h['off'][k][0])
V = arr('v_arab' if 'v_arab' in h['off'] else 'v_warm', '<f4').reshape(-1, 3); ix = arr('ix', '<i4').reshape(-1, 3)
HZ, TOP = V[:, 2].min(), V[:, 1].max(); Z, Y = V[:, 2] - HZ, TOP - V[:, 1]      # from the nose back, from the ears down
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def turn(P, c, a): r = P - c; ca, sa = np.cos(a), np.sin(a); return c + np.stack([r[:, 0] * ca - r[:, 1] * sa, r[:, 0] * sa + r[:, 1] * ca], 1)
def pose(P):      # the neck up, the chin in: the horse at rest looks at the grass
    base, poll = np.array([.78, .62]), np.array([.34, .17]); al = (P - base) @ ((poll - base) / np.hypot(*(poll - base))); w1 = sm(-.12, .42, al)
    w2 = sm(-.05, .17, (P - poll) @ np.array([-.92, .40])); q = turn(P, poll, -.62 * w2); return turn(q, base, .60 * w1)
def art(n):
    S = n * 4; c = S / 2; y, x = np.mgrid[0:S, 0:S] / S; t = np.clip(y * 1.05, 0, 1)[..., None]
    g = (np.array([74, 34, 84]) * (1 - t) + np.array([232, 104, 128]) * t); r = np.hypot(x - .50, y - .50)[..., None]; g = g + np.array([80, 60, 20]) * np.clip(1 - r / .7, 0, 1) ** 2
    im = Image.fromarray(g.clip(0, 255).astype('uint8')).convert('RGBA'); d = ImageDraw.Draw(im)
    for r, f in ((.37, (255, 210, 122)), (.335, (255, 226, 158))): d.ellipse((c - S * r, c - S * r + S * .02, c + S * r, c + S * r + S * .02), fill=f)
    Q = pose(np.stack([Z, Y], 1)); hd = Q[Z < .5]; k = S * .98; off = np.array([S * .20, S * .285]) - hd.min(0) * k; at = lambda p: p * k + off; P = at(Q)
    m = Image.new('L', (S, S), 0); q = ImageDraw.Draw(m)
    for a in ix:
        if Z[a].min() < 1.0: q.polygon([tuple(v) for v in P[a]], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(S * .008)).point(lambda v: 255 if v > 120 else 0).filter(ImageFilter.GaussianBlur(S * .0015))
    sh = Image.fromarray(np.clip(np.stack([74 - 26 * y, 28 - 12 * y, 70 - 20 * y], -1), 0, 255).astype('uint8')).convert('RGBA')
    f0, f1 = at(pose(np.array([[.205, .125], [.205 - .69, .125 - .72]]))) if 0 else (at(pose(np.array([[.215, .115]])))[0], at(pose(np.array([[.215 - .05, .115 - .055]])))[0]); u = (f1 - f0) / np.hypot(*(f1 - f0)); v = np.array([-u[1], u[0]]); mid = f0; tip = mid + u * S * .33; w = v * S * .032
    d.polygon([tuple(mid - w), tuple(tip), tuple(mid + w)], fill=(255, 250, 238))
    for i in range(1, 7): q = i / 7.2; a1 = mid - w * (1 - q) + (tip - mid) * q; a2 = mid + w * (1 - q) + (tip - mid) * (q - .06); d.line((*a1, *a2), fill=(232, 150, 130), width=max(1, int(S * .009)))
    im.paste(sh, (0, 0), m)
    for r, l in ((.085, .20), (.045, .3)):
        for ang in (0, math.pi / 2) if r > .05 else (math.pi / 4, 3 * math.pi / 4): e = np.array([math.cos(ang), math.sin(ang)]) * S * r; o = np.array([-e[1], e[0]]) * l * .5; d = ImageDraw.Draw(im); d.polygon([tuple(tip - e), tuple(tip + o), tuple(tip + e), tuple(tip - o)], fill=(255, 255, 255))
    mk = Image.new('L', (S, S), 0); ImageDraw.Draw(mk).rounded_rectangle((0, 0, S - 1, S - 1), S * .2, fill=255); im.putalpha(mk); return im.resize((n, n), Image.LANCZOS)
done = art
a = done(512); a.save('game/assets/ui/icon.png'); a.save('packaging/foalsong.ico', sizes=[(k, k) for k in (16, 24, 32, 48, 64, 128, 256)])
b_ = Image.new('RGB', (164, 314)); [b_.paste(tuple(int(p + (q - p) * y / 313) for p, q in zip((58, 26, 66), (214, 98, 122))), (0, y, 164, y + 1)) for y in range(314)]
k = a.resize((132, 132), Image.LANCZOS); b_.paste(k, (16, 60), k); b_.save('packaging/side.bmp'); hd = Image.new('RGB', (150, 57), (255, 255, 255)); k = a.resize((50, 50), Image.LANCZOS); hd.paste(k, (96, 3), k); hd.save('packaging/head.bmp')
