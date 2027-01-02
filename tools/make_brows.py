#!/usr/bin/env python3
"""Her eyebrow, hair by hair -> game/assets/rider/brow.webp. Like the make-up it is painted in the skin itself (the window is in shaders/skin.gdshader),
so it sits right on any face; the other one is its mirror image. red: how much hair, green: how light each hair is."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
# units of the face as in make_makeup.py: x 11..71 from the middle outwards, y -12..20 downwards; 16 points a unit
K=32; W,H=60,32; r=np.random.default_rng(5)
t_=np.linspace(0,1,6); fx=np.poly1d(np.polyfit(t_,[16.5,26,36,46.5,57,66],3)); fy=np.poly1d(np.polyfit(t_,[4.6,2.9,1.7,1.5,5.2,10.8],4))
at=lambda t: np.array([fx(t)-11,fy(t)+12]); full=lambda t: np.interp(t,[0,.06,.3,.6,.85,1],[1.9,2.7,2.9,2.3,1.2,.3])
a=Image.new('L',(W*K,H*K),0); g=Image.new('L',(W*K,H*K),140); s=Image.new('L',(W*K,H*K),0); da,dg,ds=map(ImageDraw.Draw,(a,g,s))
for t in np.linspace(.02,.96,300):
    p=at(t); h=full(t)*.75; ds.ellipse([(p[0]-h)*K,(p[1]-h)*K,(p[0]+h)*K,(p[1]+h)*K],fill=int(120*min(1,.35+t/.18)))
for i in range(620):
    t=r.beta(1.0,1.15)*.97; v=r.uniform(-1,1); d=at(min(t+.01,1))-at(max(t-.01,0)); d/=np.linalg.norm(d)+1e-6; up=np.array([0,-1.0]); p=at(t)-up*v*full(t)*.85
    # at the nose they stand up; further on they lie along it, the upper ones combed down and the lower ones up
    lift=np.interp(t,[0,.12,.4,1],[1.5,.7,.35,.1])*(1 if v>-.25 else -.4*min(1,t/.2)); q=d+up*lift+r.normal(0,.10,2); q/=np.linalg.norm(q); L=r.uniform(2.6,5.0)*np.interp(t,[0,.2,.8,1],[.7,1,.9,.6]); bend=up*-.10*L*(1 if v>-.25 else -1)
    c=int(np.clip(r.normal(140,30),60,225)); al=int(r.uniform(130,235)*np.interp(t,[0,.1],[.7,1])); pts=[p+q*L*k+bend*k*k for k in (0,.25,.5,.75,1)]
    for k in range(4): w=max(2,int(round(K*np.interp(k,[0,3],[.26,.10])))); xy=[tuple(pts[k]*K),tuple(pts[k+1]*K)]; da.line(xy,fill=al,width=w); dg.line(xy,fill=c,width=w+4)
z=(W*16,H*16); A=np.asarray(a.filter(ImageFilter.GaussianBlur(3)).resize(z,Image.LANCZOS),float)/255; S=np.asarray(s.filter(ImageFilter.GaussianBlur(.8*K)).resize(z,Image.LANCZOS),float)/255; G=np.asarray(g.resize(z,Image.LANCZOS),float)
Image.fromarray(np.dstack([(1-(1-A)*(1-S))*255,G,G*0]).clip(0,255).astype('u1')).save(os.path.join(os.path.dirname(__file__),'../game/assets/rider/brow.webp'),quality=92)
