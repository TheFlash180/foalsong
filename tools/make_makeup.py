#!/usr/bin/env python3
"""tools/make_makeup.py   where make-up goes on a face -> game/assets/rider/makeup.webp
Painted in the skin's own picture (the face lies on its side there), so it stays on the lips and lids whatever shape the face is given.
red: lips, green: eyelids, blue: cheeks, and the small window of the skin it covers is WIN in shaders/skin.gdshader."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
# the window, in 1/1024 of the skin picture: along u 840..990, along v 430..630. 8 points a unit, drawn upright as one sees a face
K = 8; W, H = 200 * K, 150 * K; CX = 100.5                       # middle of the face, units from the left
def paint(shapes, blur):
    im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im)
    for pts in shapes: d.polygon([(x * K, y * K) for x, y in pts], fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(blur * K))).astype(float) / 255
def curve(p, n=24):                                              # a smooth line through the points
    p = np.array(p, float); q = np.vstack([p[0] * 2 - p[1], p, p[-1] * 2 - p[-2]]); o = []
    for i in range(1, len(q) - 2):
        for t in np.linspace(0, 1, n, endpoint=False): a, b, c, e = q[i - 1:i + 3]; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    return np.array(o + [p[-1]])
# the lips: half an outline from the dip in the middle to the corner, and back underneath
up = curve([(0, 79.6), (3, 78.2), (6.5, 77.4), (11, 79.6), (16, 84.0), (20.6, 88.6)]); lo = curve([(20.6, 88.6), (17.5, 95.0), (13, 101.0), (7, 105.4), (0, 106.6)])
half = np.vstack([up, lo]); lips = paint([np.vstack([half * [1, 1] + [CX, 0], (half * [-1, 1] + [CX, 0])[::-1]])], .55)
y, x = np.mgrid[0:H, 0:W] / K; ax = np.abs(x - CX)
# eyelids: from the lashes up to the fold, and a little out to the side
ex, ey = ax - 38.0, y - 16.5; lid = np.clip(1 - ((ex / 22) ** 2 + ((ey + 4) / np.where(ey < -4, 13, 9)) ** 2), 0, 1) ** .7; lid *= np.clip((6.0 - ey - .015 * ex ** 2) / 4, 0, 1)
ck = np.exp(-(((ax - 50) / 17) ** 2 + ((y - 58 + (ax - 50) * .22) / 12) ** 2))
a = np.stack([lips, lid, ck], 2); Image.fromarray((a * 255).round().astype('u1')).resize((800, 600), Image.LANCZOS).save('game/assets/rider/makeup.webp', quality=92, method=5)
if __name__ == '__main__':                                       # a look at it over every skin
    o = Image.new('RGB', (600 * 3, 450 * 2))
    for i, s in enumerate(['natural', 'fair', 'bronze', 'east', 'deep', 'older']):
        im = Image.open(f'game/assets/rider/skin_{s}.webp').convert('RGB').resize((1024, 1024), Image.LANCZOS).crop((840, 430, 990, 630)).transpose(Image.ROTATE_270); im = np.asarray(im.resize((600, 450), Image.LANCZOS)).astype(float)
        m = np.asarray(Image.fromarray((a * 255).astype('u1')).resize((600, 450))) / 255.
        for k, c in enumerate([(200, 20, 40), (70, 90, 200), (230, 90, 100)]): im = im * (1 - m[..., k:k + 1] * [.8, .6, .5][k]) + np.array(c) * m[..., k:k + 1] * [.8, .6, .5][k]
        o.paste(Image.fromarray(im.astype('u1')), (i % 3 * 600, i // 3 * 450))
    o.save('shots/makeup.jpg')
