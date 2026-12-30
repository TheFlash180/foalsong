#!/usr/bin/env python3
"""The CC0 pictures made ready: ground and building layers (4x2 sheets), leaves, flowers, bark. -> game/assets/tex"""
import numpy as np, os, sys
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter as gf, label, find_objects, binary_erosion, binary_fill_holes
from concurrent.futures import ProcessPoolExecutor
P='/opt/raw/ph/'; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/tex/')
SETS={'ground':(2048,['leafy_grass','dirt','playground_sand','forest_leaves_03','rock_face_03','gravel_road','grass_path_3','sparse_grass']),
 'build':(1024,['white_planks_clean','brown_planks_09','rustic_stone_wall_02','grey_roof_tiles_02','corrugated_iron_02','white_rough_plaster','cobblestone_floor_08','red_brick_03'])}
def sheet(a):
    s,(Z,names)=a; A=np.zeros((2*Z,4*Z,4),np.uint8);B=A.copy(); im=lambda n,m,mode:np.asarray(Image.open(f'{P}tex/{n}_{m}.jpg').convert(mode).resize((Z,Z),Image.LANCZOS)); av=[]
    for i,n in enumerate(names):
        y,x=i//4*Z,i%4*Z; arm=im(n,'arm','RGB'); nor=im(n,'nor_gl','RGB'); d=im(n,'Displacement','L').astype(float); lo,hi=np.percentile(d,[1,99]); d=np.clip((d-lo)/(hi-lo+1e-6),.004,1)*255; c=im(n,'Diffuse','RGB')
        A[y:y+Z,x:x+Z,:3]=c; A[y:y+Z,x:x+Z,3]=d; B[y:y+Z,x:x+Z,:2]=nor[...,:2]; B[y:y+Z,x:x+Z,2]=arm[...,1]; B[y:y+Z,x:x+Z,3]=np.maximum(arm[...,0],2); av.append((n,(c.reshape(-1,3)/255.).mean(0).round(2).tolist()))
    Image.fromarray(A).save(f'{O}{s}_a.webp',quality=91,method=4,exact=True); Image.fromarray(B).save(f'{O}{s}_n.webp',quality=92,method=4,exact=True); print(s,av)
def cut(f,boxes=None,dark=20,least=900):
    """single leaves or flowers out of a scanned page with a black ground"""
    im=np.asarray(Image.open(f).convert('RGB')).astype(float); m=im.max(-1)>dark; L,n=label(m); out=[]
    if boxes:
        for x0,y0,x1,y1 in boxes: q=im[y0:y1,x0:x1]; a=(q.max(-1)>dark); l,k=label(a); b=np.argmax(np.bincount(l.ravel())[1:])+1; out.append((q,l==b))
    else:
        for i,s in enumerate(find_objects(L)):
            a=L[s]==i+1
            if a.sum()>least: out.append((im[s],a))
    r=[]
    for q,a in out: a=binary_erosion(a,iterations=1); r.append(Image.fromarray(np.dstack([q,a*255.]).astype('u1'),'RGBA'))
    return r
def upright(i):
    """stem down, tip up: the longest way through it stands"""
    a=np.asarray(i)[...,3]>99; y,x=np.nonzero(a); c=np.cov(np.stack([x,y])); w,v=np.linalg.eigh(c); d=v[:,1]; an=np.degrees(np.arctan2(d[1],d[0])); j=i.rotate(an-90,expand=True,resample=Image.BICUBIC); return j.crop(j.getbbox())
Z=1700      # drawn large, then fitted to its tile
T=1024
def spray(leaves,seed,n,size,twig=(70,58,44),spread=1.0,colour=lambda r:(1,1,1),flowers=None,nf=0,fs=.1,droop=0.,length=.86,bare=.12):
    """a leafy twig drawn from single leaves, the lower ones in shade: colour and surface"""
    r=np.random.default_rng(seed); C=np.zeros((Z,Z,4)); Nn=np.zeros((Z,Z,3)); Nn[...]=(.5,.5,1); items=[]
    def twigs(x,y,a,l,d):
        k=max(6,int(l*Z/5)); w=(2.6-d*.8)
        for i in range(k):
            t=i/k; a2=a+np.sin(t*3+seed)*.12-droop*t*np.sign(np.cos(a)+1e-6)*.6; x+=np.cos(a2)*l*Z/k; y-=np.sin(a2)*l*Z/k; w_=max(1.2,w*3*(1-t*.6)); yy,xx=np.ogrid[max(0,int(y-w_)):int(y+w_+1),max(0,int(x-w_)):int(x+w_+1)]
            if yy.size and xx.size and yy.max()<Z and xx.max()<Z: C[yy,xx,:3]=np.array(twig)*(.7+.3*r.random()); C[yy,xx,3]=255
            if t>bare or d>0: items.append((x,y,a2,t,d))
            if d<2 and i%max(3,int(k/(8-d*2)))==2 and t>.1: twigs(x,y,a2+r.choice([-1,1])*r.uniform(.5,1.0)*spread,l*r.uniform(.30,.5)*(1.1-t*.5),d+1)
    twigs(Z*.5,Z*.93,np.pi/2,length*.62,0); idx=r.permutation(len(items)); picks=[items[i] for i in np.resize(idx,n)]
    for q,(x,y,a,t,d) in enumerate(picks):
        k=q/n; lf=leaves[r.integers(len(leaves))]; s=size*T*r.uniform(.7,1.15)*(1-.25*t); sc=s/max(lf.size); w=max(3,int(lf.width*sc*r.uniform(.6,1.0))); h=max(3,int(lf.height*sc)); an=np.degrees(a)-90+r.choice([-1,1])*r.uniform(20,75)*spread; j=lf.resize((w,h),Image.LANCZOS); pad=Image.new('RGBA',(2*h+2*w,2*h+2*w)); pad.paste(j,(h+w-w//2,w)); j=pad.rotate(an,resample=Image.BICUBIC); bb=j.getbbox(); 
        if bb is None: continue
        ox,oy=bb[0]-(h+w),bb[1]-(h+w); j=np.asarray(j.crop(bb)).astype(float); X0,Y0=int(x+ox),int(y+oy); x0,y0=max(0,X0),max(0,Y0); x1,y1=min(Z,X0+j.shape[1]),min(Z,Y0+j.shape[0])
        if x1<=x0 or y1<=y0: continue
        j=j[y0-Y0:y1-Y0,x0-X0:x1-X0]; al=j[...,3:]/255; co=np.array(colour(r))*(.50+.62*k)*r.uniform(.86,1.12); al2=(al>.5)*1.0
        # each leaf throws a little shade on those under it
        S=C[y0:y1,x0:x1]; S[...,:3]=S[...,:3]*(1-al2)+j[...,:3]*co*al2; S[...,3:]=np.maximum(S[...,3:],al2*255); tilt=r.normal(0,.33,2); Nn[y0:y1,x0:x1]=Nn[y0:y1,x0:x1]*(1-al2)+np.array([.5+tilt[0]*.5,.5+tilt[1]*.5,.9])*al2
    for q in range(nf):
        x,y,a,t,d=items[r.integers(len(items))]; fl=flowers[r.integers(len(flowers))]; s=int(fs*T*r.uniform(.7,1.2)); j=fl.resize((s,max(3,int(s*r.uniform(.6,1.0)))),Image.LANCZOS).rotate(r.uniform(0,360),expand=True,resample=Image.BICUBIC); j=np.asarray(j).astype(float); X0,Y0=int(x-j.shape[1]/2+r.normal(0,14)),int(y-j.shape[0]/2+r.normal(0,14)); x0,y0=max(0,X0),max(0,Y0); x1,y1=min(Z,X0+j.shape[1]),min(Z,Y0+j.shape[0])
        if x1<=x0 or y1<=y0: continue
        j=j[y0-Y0:y1-Y0,x0-X0:x1-X0]; al=(j[...,3:]>127)*1.0; S=C[y0:y1,x0:x1]; S[...,:3]=S[...,:3]*(1-al)+j[...,:3]*(.62+.5*q/nf)*al; S[...,3:]=np.maximum(S[...,3:],al*255); Nn[y0:y1,x0:x1]=Nn[y0:y1,x0:x1]*(1-al)+np.array([.5+r.normal(0,.14),.5+r.normal(0,.14),.9])*al
    # colour runs on under the edge, or small pictures of it get dark rims
    a=C[...,3:]/255; col=C[...,:3]; b=col*a; wgt=a.copy(); 
    for s in (2,6,20,80): 
        g=np.dstack([gf(b[...,c],s) for c in range(3)]); w=gf(wgt[...,0],s)[...,None]; fill=g/(w+1e-5); col=np.where(wgt>.02,col,np.where(w>.002,fill,col)); wgt=np.maximum(wgt,(w>.002)*1.0); b=col*wgt
    ys,xs=np.nonzero(C[...,3]>127); w=max(xs.max()-xs.min(),ys.max()-ys.min())+26; cx=(xs.max()+xs.min())//2; box=(int(cx-w/2),int(ys.max()+4-w),int(cx+w/2),int(ys.max()+4))
    f=lambda a:np.asarray(Image.fromarray(a.astype('u1')).crop(box).resize((T,T),Image.LANCZOS)); q=f(np.dstack([col.clip(0,255),C[...,3]])).copy()
    v=np.asarray(Image.fromarray(col.clip(0,255).astype('u1')).crop(box).resize((T,T),Image.LANCZOS)); q[...,:3]=v; return q,f(Nn.clip(0,1)*255)
def tinted(f,h,s=1.0,v=1.0):
    q=np.asarray(f.convert('RGBA')); hs=np.asarray(f.convert('RGB').convert('HSV')).astype(float); hs[...,0]=(hs[...,0]+h)%256; hs[...,1]=np.clip(hs[...,1]*s,0,255); hs[...,2]=np.clip(hs[...,2]*v,0,255); return Image.fromarray(np.dstack([np.asarray(Image.fromarray(hs.astype('u1'),'HSV').convert('RGB')),q[...,3]]),'RGBA')
def leaves():
    f=lambda n:P+n; is1=[upright(i) for i in cut(f('island_tree_01/textures/island_tree_01_leaves_diff_1k.jpg'))]; is1=[i.transpose(Image.FLIP_TOP_BOTTOM) if False else i for i in is1]
    jac=[upright(i) for i in cut(f('jacaranda_tree/textures/jacaranda_tree_leaves_diff_1k.jpg'),least=5000)]; jac[0:0]=[]
    per=Image.open(f('periwinkle_plant/textures/periwinkle_plant_diff_1k.jpg')); PF=P+'periwinkle_plant/textures/periwinkle_plant_diff_1k.jpg'; pk=cut(PF,[(290,235,560,505),(800,600,1005,800)],40); viol=[tinted(i,-28,.95,1.0) for i in pk]; white=[tinted(i,0,.18,1.25) for i in pk]
    pl=[upright(i) for i in cut(PF,[(570,275,770,395),(345,800,625,990),(605,800,905,985),(565,665,760,785)],30)]
    small=pl+is1[1:2]
    print(len(is1),len(jac),len(pk),len(pl),len(small)); g=lambda a,b:(lambda r:tuple(np.array(a)*(1-(k:=r.random()))+np.array(b)*k))
    S=[spray(is1,1,300,.13,colour=g((.62,.92,.60),(.85,1.02,.62))),spray(small,2,420,.095,spread=1.1,colour=g((.80,1.05,.62),(1.15,1.25,.70))),spray(jac,3,60,.42,colour=g((.85,1.0,.75),(1.0,1.1,.8)),spread=.9),spray(jac,4,7,.36,colour=g((.8,1.0,.7),(1,1.1,.8)),flowers=viol,nf=1100,fs=.045),
       spray(pl,5,260,.13,colour=g((.70,.92,.66),(.95,1.05,.75)),flowers=white,nf=26,fs=.075),spray(is1,6,230,.15,droop=.8,spread=.55,colour=g((.9,1.12,.75),(1.1,1.2,.7))),spray(small,7,560,.08,spread=1.3,colour=g((.55,.78,.50),(.75,.92,.55)),bare=0.),spray(small,8,420,.095,spread=1.1,colour=g((2.2,1.0,.45),(2.6,.62,.35)))]
    A=np.zeros((2*T,4*T,4),'u1');B=np.zeros((2*T,4*T,3),'u1')
    for i,(a,b) in enumerate(S): y,x=i//4*T,i%4*T; A[y:y+T,x:x+T]=a; B[y:y+T,x:x+T]=b
    Image.fromarray(A).save(O+'leaves_a.webp',quality=90,method=4,exact=True); Image.fromarray(B).save(O+'leaves_n.webp',quality=88,method=4)
def flowers():
    """meadow flowers: heads on stems, seen from the side"""
    f=lambda n:P+f'{n}/textures/{n}_diff_1k.jpg'; heads=[cut(f('dandelion_01'),[(605,20,810,235)],60)[0],cut(f('flower_ursinia'),[(480,225,700,500)],70)[0],cut(f('periwinkle_plant'),[(290,235,560,505)],40)[0],cut(f('flower_empodium'),[(560,480,800,720)],70)[0],cut(f('flower_gazania'),[(20,680,345,1010)],60)[0],cut(f('celandine_01'),[(280,740,440,900)],70)[0]]
    H=[tinted(heads[0],0,1,1.1),tinted(heads[4],-14,1.0,1.05),tinted(heads[2],-30,.8,1.1),tinted(heads[3],0,.35,1.25),tinted(heads[2],0,.9,1.1),tinted(heads[1],0,1,1.1),tinted(heads[2],24,1.25,1.0),tinted(heads[2],-70,.75,1.15)]; r=np.random.default_rng(3); Q=512; A=Image.new('RGBA',(4*Q,2*Q),(70,96,34,0))
    from PIL import ImageDraw
    for i,h in enumerate(H):
        im=Image.new('RGBA',(Q,Q),(70,96,34,0)); d=ImageDraw.Draw(im)
        for b in range(26): x=Q/2+r.normal(0,60); e=x+r.normal(0,60); top=Q-r.uniform(90,260); c=tuple(int(v*r.uniform(.7,1.2)) for v in(70,104,34)); d.polygon([(x-5,Q),(x+5,Q),((x+e)/2+3,(Q+top)/2),(e,top),((x+e)/2-4,(Q+top)/2)],fill=c+(255,))
        for b in range(7): x=Q/2+r.normal(0,46); e=x+r.normal(0,80); top=r.uniform(50,250); d.line([(x,Q),((x+e)/2+r.normal(0,8),(Q+top)/2),(e,top)],fill=(78,108,44,255),width=5); s=int(r.uniform(72,112)); j=h.resize((s,int(s*r.uniform(.5,.85))),Image.LANCZOS).rotate(r.uniform(-25,25),expand=True,resample=Image.BICUBIC); k=np.asarray(j).copy(); k[...,3]=(k[...,3]>120)*255; im.alpha_composite(Image.fromarray(k),(int(np.clip(e-j.width/2,0,Q-j.width)),int(max(0,top-j.height/2))))
        A.paste(im,(i%4*Q,i//4*Q))
    A.save(O+'flowers.webp',quality=90,exact=True)
def bark():
    for n,o in(('bark_brown_02','bark'),('bark_willow','bark_pale')): Image.open(f'{P}tex/{n}_Diffuse.jpg').save(O+o+'_a.jpg',quality=88); Image.open(f'{P}tex/{n}_nor_gl.jpg').save(O+o+'_n.jpg',quality=88)
if __name__=='__main__':
    if len(sys.argv)>1: globals()[sys.argv[1]](); sys.exit()
    with ProcessPoolExecutor(4) as e:
        fs=[e.submit(sheet,x) for x in SETS.items()]+[e.submit(leaves),e.submit(flowers),e.submit(bark)]
        for f in fs: f.result()
