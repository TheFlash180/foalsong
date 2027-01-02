#!/usr/bin/env python3
"""Two eye colours painted over: the brown in the free set is blood red and its ice is mint green. -> game/assets/rider/eye_brown.webp, eye_ice.webp
Each is made from another eye of the set (light brown, grey), only the coloured ring; run it once after tools/make_rider.py."""
import os
import numpy as np
from PIL import Image
D=os.path.join(os.path.dirname(__file__),'../game/assets/rider/eye_')
def ring(src,out,f):
    im=np.asarray(Image.open(D+src+'.webp').convert('RGB')).astype(float); h,w=im.shape[:2]; y,x=np.mgrid[0:h,0:w]; x=(x+.5)/w; y=(y+.5)/h
    d=np.minimum(np.hypot(x-.290,y-.705),np.hypot(x-.705,y-.297)); m=np.clip((.119-d)/.010,0,1)[...,None]
    Image.fromarray((im*(1-m)+f(im)*m).clip(0,255).astype('u1')).save(D+out+'.webp',quality=94)
ring('brownlight','brown',lambda a: a*[.70,.55,.50])
def ice(a): l=a.mean(2,keepdims=True); return l*[.80,.98,1.16]+[2,5,12]*(l>40)
ring('grey','ice',ice)
