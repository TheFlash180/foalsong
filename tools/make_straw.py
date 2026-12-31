"""python3 tools/make_straw.py   draws the bedding: thousands of straws lying over one another, one tile of 1.2 m, colour and bumps."""
import numpy as np, math, random
from PIL import Image, ImageDraw, ImageFilter
N=1024; S=2; M=N*S; random.seed(4)
a=Image.new('RGB',(M,M),(70,48,20)); h=Image.new('L',(M,M),20); da=ImageDraw.Draw(a); dh=ImageDraw.Draw(h)
K=9000
for i in range(K):
    t=i/K; x,y=random.random()*M,random.random()*M; an=random.gauss(0,.9)+(.5 if random.random()<.5 else -.35); L=random.uniform(90,330)*S*.7; w=random.choice([3,4,4,5,6])*S*.62; bend=random.gauss(0,.18)
    base=np.array([(214,178,98),(232,203,130),(196,156,78),(222,190,112),(176,138,66),(206,184,112),(240,218,156)][random.randrange(7)],float)*(.50+.50*t)*random.uniform(.88,1.08)
    pts=[]; cx,cy=x,y; n=5
    for k in range(n+1): pts.append((cx,cy)); cx+=math.cos(an+bend*k)*L/n; cy+=math.sin(an+bend*k)*L/n
    xs=[p[0] for p in pts]; ys=[p[1] for p in pts]; nx,ny=-math.sin(an+bend*2),math.cos(an+bend*2)
    for ox in (-M,0,M):
        if max(xs)+ox<-20 or min(xs)+ox>M+20: continue
        for oy in (-M,0,M):
            if max(ys)+oy<-20 or min(ys)+oy>M+20: continue
            for (o,ww,k,hh) in ((.0,w+2.4,.42,.0),(.0,w,.80,.55),(-w*.12,w*.62,1.0,.85),(-w*.2,w*.25,1.14,1.0)):
                q=[(p[0]+ox+nx*o,p[1]+oy+ny*o) for p in pts]; da.line(q,fill=tuple(int(min(255,v*k)) for v in base),width=max(1,round(ww)),joint='curve')
                dh.line(q,fill=int(30+150*t+70*hh),width=max(1,round(ww)),joint='curve')
a=a.resize((N,N),Image.LANCZOS); H=np.asarray(h.resize((N,N),Image.LANCZOS),float)/255
gx=(np.roll(H,-1,1)-np.roll(H,1,1))*2.2; gy=(np.roll(H,-1,0)-np.roll(H,1,0))*2.2; z=1/np.sqrt(gx*gx+gy*gy+1)
blur=np.asarray(Image.fromarray((np.pad(H,64,'wrap')*255).astype('u1')).filter(ImageFilter.GaussianBlur(7)),float)[64:-64,64:-64]/255; ao=np.clip(1-(blur-H)*1.9,.25,1)
O='game/assets/tex/'; a.save(O+'straw_a.webp',quality=88)
Image.fromarray((np.stack([-gx*z*.5+.5,-gy*z*.5+.5,ao],-1).clip(0,1)*255).astype('u1')).save(O+'straw_n.webp',quality=90); print(np.asarray(a,float).mean((0,1)))
