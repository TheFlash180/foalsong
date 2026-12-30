#!/bin/bash
# pictures of the trees for far away (game/tests/bake.gd) -> game/assets/tex/far_a.webp. Run after changing a tree
cd "$(dirname "$0")/.."; rm -f /tmp/far.png; tools/run.sh bake 60
python3 - <<'P'
from PIL import Image; import numpy as np
from scipy.ndimage import gaussian_filter as gf
a=np.asarray(Image.open('/tmp/far.png').convert('RGBA')).astype(float); c=a[...,:3]; m=(a[...,3]>150)*1.0; out=c*m[...,None]; have=m>0
for s in (2,8,30):      # colour runs on under the edges
    g=np.dstack([gf(c[...,i]*m,s) for i in range(3)])/(gf(m,s)[...,None]+1e-4); k=gf(m,s)>.004; f=k&~have; out[f]=g[f]; have|=k
Image.fromarray(np.dstack([out.clip(0,255),a[...,3]]).astype('u1')).save('game/assets/tex/far_a.webp',quality=90,exact=True)
b=Image.new('RGB',(2048,1024),'#9ab'); i=Image.open('/tmp/far.png'); b.paste(i,(0,0),i); b.resize((1400,700)).save('shots/far.jpg')
P
