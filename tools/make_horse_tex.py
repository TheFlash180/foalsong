#!/usr/bin/env python3
"""The horse's pictures: skin relief and masks (from VapTor's horse, CC BY), the pattern sheet the coat is painted with, and hair."""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as gf, map_coordinates
O=os.path.join(os.path.dirname(__file__),'../game/assets/horse/'); R='/opt/raw/obj/'; rng=np.random.default_rng(3)
c=np.asarray(Image.open(R+'h_Image_0.png').convert('RGB')).astype(float)/255; a=np.asarray(Image.open(R+'h_Image_1.png').convert('RGB')).astype(float)/255; n=Image.open(R+'h_Image_2.png').convert('RGB')
from scipy.ndimage import distance_transform_edt as edt
hole=a[...,0]<.03; ii=edt(hole,return_distances=False,return_indices=True); a=a[ii[0],ii[1]]; c0=c
pink=np.clip((c[...,0]-c[...,1]*1.18)*(c[...,2]>c[...,1]*.92)*(c[...,0]>.45)*8,0,1); lum=c.mean(2)[ii[0],ii[1]]; det=np.clip(.5+(lum-gf(lum,14,mode='nearest'))*2.2,0,1)
hoof=np.clip((a[...,1]-.55)*6,0,1); Image.fromarray((np.stack([a[...,0]*0+np.clip(a[...,0],0,1),gf(hoof,1.2),gf(pink,1.0),det],2)*255).astype('u1'),'RGBA').save(O+'skin_m.png')
nn=np.asarray(n).astype(float); print('normal mean',nn.mean((0,1))); n.resize((1024,1024)).save(O+'skin_n.png')
# --- patterns, all tiling: dapple net, large patches, small spots, short hair
N=1024
def tile_noise(beta,lo=1,seed=0):
    r=np.random.default_rng(seed); f=np.fft.fftfreq(N)*N; k=np.hypot(*np.meshgrid(f,f)); k[0,0]=1; s=np.fft.ifft2(np.fft.fft2(r.normal(size=(N,N)))*k**-beta*(k>=lo)).real; s=(s-s.mean())/s.std(); return s
def cells(m,seed,jit=.9):
    r=np.random.default_rng(seed); g=N/m; p=[]; 
    for i in range(m):
        for j in range(m): p.append(((i+.5+r.uniform(-.5,.5)*jit)*g,(j+.5+(i%2)*.5+r.uniform(-.5,.5)*jit)*g,r.uniform(.7,1.15)))
    p=np.array(p); y,x=np.mgrid[0:N,0:N]; from scipy.spatial import cKDTree
    q=np.concatenate([p+np.array([dy*N,dx*N,0]) for dy in(-1,0,1) for dx in(-1,0,1)]); wob=np.stack([y+tile_noise(1.8,4,seed+1)*g*.07,x+tile_noise(1.8,4,seed+2)*g*.07],2).reshape(-1,2); dd,ii=cKDTree(q[:,:2]).query(wob,k=2); return (dd[:,0]/q[ii[:,0],2]/g).reshape(N,N),((dd[:,1]-dd[:,0])/g).reshape(N,N)
d1,e1=cells(13,5); dap=np.clip(1.25-d1*2.1,0,1); dap=dap*dap*(3-2*dap)
pat=tile_noise(2.3,2,9)*.8+tile_noise(1.5,16,10)*.12; pat=np.clip(.5+pat*.22,0,1)
d2,_=cells(30,8,1.0); r2=np.random.default_rng(2); spot=np.clip((.42-d2)*7,0,1)*(tile_noise(1.6,3,12)*.35+.75).clip(0,1)
h=rng.normal(size=(N,N)); st=np.zeros((N,N)); F=np.fft.fft2(h); f=np.fft.fftfreq(N)*N; kx,ky=np.meshgrid(f,f); filt=np.exp(-(kx/42)**2)*np.exp(-((np.abs(ky)-150)/85)**2); st=np.fft.ifft2(F*filt).real; st=np.clip(.5+st/st.std()*.2,0,1)
Image.fromarray((np.stack([dap,pat,spot,st],2)*255).astype('u1'),'RGBA').save(O+'pattern.png')
# --- hair: eight locks side by side. R brightness of each hair, G how deep between the others, B across the lock; A there or not
W,H,NC=2048,1024,8; cw=W//NC; sc=1
im=np.zeros((H,W,3),np.float32); al=np.zeros((H,W),np.float32); r=np.random.default_rng(8)
for col in range(NC):
    n_=230; cl=r.uniform(.12,.88,7); wv=r.uniform(0,6.28,7)
    for i in range(n_):
        k=i/n_; b=.35+.65*k*r.uniform(.6,1); g=int(r.integers(7)); x0=cw*r.uniform(.04,.96); tgt=cw*cl[g]; endf=r.choice([1,.97,.9,.8,.65,.5],p=[.3,.2,.2,.14,.1,.06])*r.uniform(.92,1); th=r.uniform(.8,1.9); ys=np.arange(0,int(H*endf)); t=ys/H
        x=x0+(tgt-x0)*(.72*t**1.3)*r.uniform(.5,1.1)+np.sin(t*r.uniform(3,7)+wv[g])*cw*.035*t+np.sin(t*21+r.uniform(0,6))*1.1*t; x=np.clip(x,3,cw-4); w=th*np.clip((endf-t)/.18,.25,1)
        for dx in range(-3,4):
            xi=np.floor(x).astype(int)+dx; cov=np.clip(w+.5-np.abs(xi+.5-x),0,1); m=cov>0; X=xi[m]+col*cw; Y=ys[m]; cv=cov[m]; edge=1-np.abs(dx)/4*.4
            im[Y,X,0]=im[Y,X,0]*(1-cv)+b*edge*cv; im[Y,X,1]=im[Y,X,1]*(1-cv)+k*cv; im[Y,X,2]=im[Y,X,2]*(1-cv)+(i*37%100/100)*cv; al[Y,X]=np.maximum(al[Y,X],cv)
fade=np.ones(H); al*=fade[:,None]
# colour under the holes, so no dark edge when it gets small
fill=im.copy(); ma=al.copy()
for s in (2,5,12,40):
    b=gf(ma,(s,s)); 
    for q in range(3): fill[...,q]=np.where(al>.6,fill[...,q],gf(im[...,q]*ma,(s,s))/np.maximum(b,1e-4)*(b>1e-3)+fill[...,q]*(b<=1e-3))
Image.fromarray((np.clip(np.concatenate([fill,al[...,None]],2),0,1)*255).astype('u1'),'RGBA').save(O+'hair.png')
# --- an eye: dark brown, the pupil lies flat
E=256; y,x=(np.mgrid[0:E,0:E]+.5)/E*2-1; r_=np.hypot(x,y); ang=np.arctan2(y,x); fib=np.interp((ang+np.pi)/(2*np.pi)*200,np.arange(201),np.r_[(q:=rng.uniform(.6,1,200)),q[0]]); pup=np.hypot(x/1.7,y)<.28; iris=np.stack([fib*(.55+.45*r_)]*3,2); iris[pup]=0.0; Image.fromarray((np.clip(iris,0,1)*255).astype('u1')).save(O+'eye.png')
