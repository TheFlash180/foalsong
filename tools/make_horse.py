#!/usr/bin/env python3
"""The horse: one body, warped into breeds and into a foal, with its own skeleton, skin weights, eyes, mane, tail and feathers.
Source: "HORSE [DRAFT HORSE]" by VapTor (CC BY), read by tools/horse_source.py into /opt/raw/obj/horse_src.npz.  ->  game/assets/horse/horse.bin + .json
Units metres, Godot axes: y up, the horse looks along -z, its left is -x."""
import numpy as np, json, os, struct
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix, diags
OUT=os.path.join(os.path.dirname(__file__),'../game/assets/horse/'); os.makedirs(OUT,exist_ok=True)
d=np.load('/opt/raw/obj/horse_src.npz'); v=d['BASE LOW_0_v'].astype(float); T=d['BASE LOW_0_t']; UV=d['BASE LOW_0_uv'].copy(); UV[:,1]=1-UV[:,1]
S=.752; B=np.stack([v[:,0]*S,(v[:,2]-v[:,2].min())*S,-v[:,1]*S],1)
rng=np.random.default_rng(5)
sm=lambda x,a,b:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# ---------------------------------------------------------------- bones: name, parent, head, (left ones are mirrored to the right)
BONES=[('root',None,(0,0,0)),('body','root',(0,1.20,.15)),('pelvis','body',(0,1.24,.52)),('chest','body',(0,1.20,-.05)),
 ('neck1','chest',(0,1.23,-.36)),('neck2','neck1',(0,1.38,-.47)),('neck3','neck2',(0,1.53,-.58)),('neck4','neck3',(0,1.645,-.68)),('head','neck4',(0,1.70,-.765)),('jaw','head',(0,1.565,-.80)),
 ('tail1','pelvis',(0,1.33,.955)),('tail2','tail1',(0,1.27,1.05)),('tail3','tail2',(0,1.14,1.10)),('tail4','tail3',(0,.98,1.12)),('tail5','tail4',(0,.80,1.13)),('tail6','tail5',(0,.60,1.13))]
SIDE=[('ear','head',(.055,1.785,-.815)),('scap','chest',(.13,1.26,-.20)),('hum','scap',(.185,1.00,-.46)),('fore','hum',(.175,.80,-.295)),('cannonF','fore',(.18,.455,-.315)),('pastF','cannonF',(.183,.165,-.295)),('hoofF','pastF',(.186,.085,-.37)),
 ('fem','pelvis',(.14,1.10,.74)),('tib','fem',(.185,.88,.68)),('cannonH','tib',(.165,.545,1.005)),('pastH','cannonH',(.168,.165,1.045)),('hoofH','pastH',(.175,.085,.985))]
for s,q in (('L',-1),('R',1)):
    for n,p,h in SIDE: BONES.append((n+s,p+s if any(p==x[0] for x in SIDE) else p,(h[0]*q,h[1],h[2])))
names=[b[0] for b in BONES]; J0=np.array([b[2] for b in BONES],float); par=[names.index(b[1]) if b[1] else -1 for b in BONES]
ENDS={'root':None,'jaw':(0,1.33,-1.04),'head':(0,1.42,-1.08),'tail6':(0,.42,1.12)}
def tail_of(n):
    if n in ENDS: return ENDS[n]
    i=names.index(n); k=[j for j in range(len(names)) if par[j]==i]
    b=n[:-1]; q=-1 if n.endswith('L') else 1
    if b=='ear': return (q*.085,1.885,-.87)
    if b=='hoofF': return (q*.19,.0,-.44)
    if b=='hoofH': return (q*.18,.0,.93)
    if n=='body': return (0,1.2,-.05)
    if n=='chest': return (0,1.23,-.36)
    if n=='pelvis': return (0,1.33,.95)
    return tuple(J0[k[0]])
# ---------------------------------------------------------------- the breeds: how the draft body is warped. 1 or 0 = as the source
W=dict(leg=1.0,leg_t=1.0,knob=0.,fet=1.,bw=1.,bd=1.,bl=1.,withers=0.,croup=0.,neck_t=1.,neck_l=0.,neck_up=0.,crest=0.,head=1.,head_w=1.,dish=0.,muz=1.,ear=1.,hoof=1.,rump=1.,size=1.)
TYPES={
 'warm':dict(leg=1.15,leg_t=.80,knob=.10,bw=.83,bd=.93,bl=.97,withers=.050,croup=.030,neck_t=.80,neck_l=.05,neck_up=.06,head=.93,head_w=.90,muz=.93,ear=.95,hoof=.86,rump=.86,size=.98),
 'race':dict(leg=1.27,leg_t=.72,knob=.13,bw=.73,bd=.87,bl=.99,withers=.066,croup=.030,neck_t=.70,neck_l=.08,neck_up=-.02,head=.90,head_w=.84,muz=.90,ear=.95,hoof=.80,rump=.80,size=.94),
 'arab':dict(leg=1.17,leg_t=.70,knob=.12,bw=.77,bd=.87,bl=.88,withers=.040,croup=.006,neck_t=.70,neck_l=.06,neck_up=.20,crest=.018,head=.84,head_w=.90,dish=.020,muz=.76,ear=.86,hoof=.80,rump=.80,size=.93),
 'draft':dict(leg=1.02,leg_t=.98,knob=.03,bw=1.03,bd=1.0,bl=1.0,withers=.030,croup=.010,neck_t=.96,neck_l=.02,neck_up=.08,crest=.03,head=1.0,head_w=1.0,muz=1.0,ear=1.0,hoof=1.05,rump=1.0,size=1.05),
 'pony':dict(leg=.93,leg_t=.93,knob=.05,bw=.98,bd=.97,bl=.93,withers=.012,croup=.020,neck_t=.88,neck_l=-.03,neck_up=.05,crest=.02,head=.93,head_w=1.0,dish=.006,muz=.88,ear=.80,hoof=.90,rump=.95,size=.82),
 'foal':dict(leg=1.42,leg_t=.56,knob=.26,fet=.35,bw=.74,bd=.86,bl=.72,withers=.034,croup=.016,neck_t=.68,neck_l=-.06,neck_up=.16,head=.80,head_w=1.02,dish=-.030,muz=1.08,ear=1.15,hoof=.74,rump=.76,size=.56)}
AX={'F':np.array([(.80,.175,-.295),(.455,.18,-.315),(.30,.18,-.305),(.165,.183,-.292),(.085,.186,-.37),(0,.19,-.40)]),'H':np.array([(.88,.185,.72),(.545,.165,1.0),(.30,.165,1.03),(.165,.168,1.045),(.085,.172,.99),(0,.18,.97)])}
def warp(P,o):
    q={**W,**o}; p=P.copy(); x,y,z=p.T
    # --- the head, scaled about the poll; a dished face; a finer muzzle
    neck0=np.array([0,1.25,-.38]); poll=np.array([0,1.72,-.76]); nd=(poll-neck0)/np.linalg.norm(poll-neck0)
    hw=sm(-(z+.72)+.35*(y-1.55),-.03,.06)*sm(y,1.22,1.30)*(z<-.5)
    fd=np.array([0,1.38-1.72,-1.12+.76]); fl=np.linalg.norm(fd); fd/=fl; r=p-poll; along=r@fd/fl          # 0 poll, 1 muzzle
    up=np.array([0,-fd[2],fd[1]]); h=r@up                                                       # out of the face
    r=r-hw[:,None]*np.outer(q['dish']*np.exp(-((along-.52)/.17)**2)*sm(h,-.03,.07),up)
    m=1+(q['muz']-1)*sm(along,.45,.95); r=r*(1+hw*(m-1))[:,None]+hw[:,None]*np.outer(along*fl*(1-m),fd)
    r[:,0]*=1+hw*(q['head_w']-1); r*=(1+hw*(q['head']-1))[:,None]
    er=sm(y,1.79,1.82)*(z>-.92)*(np.abs(x)>.03); e0=np.stack([np.sign(x)*.075,np.full_like(x,1.79),np.full_like(x,-.815)],1)-poll; r+=(er*(q['ear']*q['head']-q['head']))[:,None]*(p-poll-e0)
    p=poll+r
    # --- the neck: finer, longer, carried higher
    t=np.clip(((P-neck0)@nd)/np.linalg.norm(poll-neck0),0,1); nw=sm(-z+.35*(y-1.3),.22,.55)*sm(y,.95,1.25); ax=neck0+np.outer(t*np.linalg.norm(poll-neck0),nd)
    thin=1+(q['neck_t']-1)*nw*(1-hw)*sm(t,-.05,.25); off=p-ax; p=ax+off*thin[:,None]
    top=(off@np.array([0,nd[2]*-1,nd[1]])); p+=np.outer(q['crest']*nw*(1-hw)*np.sin(np.pi*t)*sm(top,.0,.12),[0,.7,.7])
    p+=np.outer(q['neck_l']*t*nw,nd)
    a=-q['neck_up']*nw*sm(t,0,.6); c,s=np.cos(a),np.sin(a); yy=p[:,1]-neck0[1]; zz=p[:,2]-neck0[2]; p[:,1]=neck0[1]+c*yy+s*zz; p[:,2]=neck0[2]-s*yy+c*zz
    # the head keeps its slope when the neck is carried higher
    # --- the barrel
    tw=sm(y,.70,.86)*(1-nw)*(1-hw); wx=1+(np.where(P[:,2]>.35,q['bw']+(q['rump']-q['bw'])*sm(P[:,2],.35,.7),q['bw'])-1)*np.maximum(tw,0)
    lx=sm(P[:,1],.86,.70)*(1-hw); wx=wx*(1-lx)+lx*(1+(np.where(P[:,2]>.35,q['rump'],q['bw'])-1)*0); p[:,0]*=wx
    # the legs come along inwards as a whole
    side=np.sign(P[:,0]); inn=np.where(P[:,2]>.35,q['rump'],q['bw']); p[:,0]+=lx*side*np.minimum(np.abs(P[:,0])/.05,1)*.17*(inn-1)
    p[:,1]+=q['withers']*np.exp(-((P[:,2]+.17)/.17)**2)*sm(P[:,1],1.22,1.42)*np.exp(-(P[:,0]/.11)**2)-q['croup']*sm(P[:,2],.30,.62)*sm(P[:,1],1.15,1.42)
    # --- legs: finer, but joints and hooves less so
    for k,A in AX.items():
        f=(P[:,2]>.35) if k=='H' else (P[:,2]<=.35); w=sm(P[:,1],.86,.60)*f*(1-hw)*(np.abs(P[:,0])>.02)
        o_=A[::-1]; cx=np.interp(P[:,1],o_[:,0],o_[:,1])*side+side*.17*(inn-1)*lx; cz=np.interp(P[:,1],o_[:,0],o_[:,2])
        jt=np.exp(-((P[:,1]-(.545 if k=='H' else .455))/.07)**2)+q['fet']*np.exp(-((P[:,1]-.165)/.045)**2); g=q['leg_t']+q['knob']*jt; g=g+(q['hoof']-g)*sm(P[:,1],.13,.08)
        p[:,0]+=w*(g-1)*(p[:,0]-cx); p[:,2]+=w*(g-1)*(p[:,2]-cz)
    # --- heights: depth of the chest, then length of the legs
    y=p[:,1].copy(); D=q['bd']; y=np.where(y>1.36,y,np.where(y>.76,1.36-(1.36-y)*D,y+.60*(1-D)))
    sh=.60*(1-D); lo=y-sh*(P[:,1]<.0); base=.10+0*y; L=q['leg']; low=.76+sh
    y=np.where(y<low,np.where(y-sh<.10,y-sh,.10+(y-sh-.10)*(((low-.10)*L)/(low-sh-.10)) ),y+(low-.10)*L+.10-low); p[:,1]=y
    # --- length of the back
    z0=p[:,2]; p[:,2]=np.where(z0<-.2,z0,np.where(z0<.6,-.2+(z0+.2)*q['bl'],z0+.8*(q['bl']-1)))
    return p*q['size']
# ---------------------------------------------------------------- weld (for normals and smoothing), normals, tangents
_,wi,inv=np.unique(np.round(B,5),axis=0,return_index=True,return_inverse=True); inv=inv.ravel()
def normals(p):
    n=np.zeros((len(wi),3)); f=np.cross(p[T[:,1]]-p[T[:,0]],p[T[:,2]]-p[T[:,0]])
    for k in range(3): np.add.at(n,inv[T[:,k]],f)
    n/=np.linalg.norm(n,axis=1)[:,None]+1e-12; return n[inv]
def tangents(p,n):
    e1=p[T[:,1]]-p[T[:,0]]; e2=p[T[:,2]]-p[T[:,0]]; u1=UV[T[:,1]]-UV[T[:,0]]; u2=UV[T[:,2]]-UV[T[:,0]]; r=1/(u1[:,0]*u2[:,1]-u2[:,0]*u1[:,1]+1e-12)
    t=np.zeros_like(p); b=np.zeros_like(p); ft=(e1*u2[:,1:2]-e2*u1[:,1:2])*r[:,None]; fb=(e2*u1[:,0:1]-e1*u2[:,0:1])*r[:,None]
    ar=np.linalg.norm(np.cross(e1,e2),axis=1)[:,None]; ft*=ar/(np.linalg.norm(ft,axis=1)[:,None]+1e-9); fb*=ar/(np.linalg.norm(fb,axis=1)[:,None]+1e-9)
    for k in range(3): np.add.at(t,T[:,k],ft); np.add.at(b,T[:,k],fb)
    t-=n*(t*n).sum(1)[:,None]; t/=np.linalg.norm(t,axis=1)[:,None]+1e-9; w=np.sign((np.cross(n,t)*b).sum(1)); return np.concatenate([t,-w[:,None]],1)
# outward?
n0=normals(B)
if (n0*(B-np.array([0,1.1,.2])))[(np.abs(B[:,1]-1.1)<.2)&(np.abs(B[:,2]-.2)<.2)].sum()<0: T=T[:,::-1].copy(); n0=normals(B)
# ---------------------------------------------------------------- skin weights: distance to the bones, only where a bone belongs, then smoothed over the skin
def seg(P,a,b):
    a=np.array(a,float); b=np.array(b,float); ab=b-a; t=np.clip(((P-a)@ab)/(ab@ab+1e-12),0,1); return np.linalg.norm(P-(a+np.outer(t,ab)),axis=1)
P=B[wi]; X,Y,Z=P.T; nb=len(names); w=np.zeros((len(P),nb))
RAD=dict(body=.26,pelvis=.24,chest=.27,neck1=.21,neck2=.18,neck3=.15,neck4=.12,head=.09,jaw=.05,ear=.02,scap=.13,hum=.12,fore=.075,cannonF=.04,pastF=.035,hoofF=.05,fem=.15,tib=.09,cannonH=.045,pastH=.035,hoofH=.05,tail1=.05)
for i,nm in enumerate(names):
    b=nm[:-1] if nm[:-1] in RAD and nm not in RAD else nm
    if b not in RAD: continue
    D_=np.maximum(seg(P,J0[i],tail_of(nm))-RAD[b]*.75,.004); g=(.03/D_)**3.0; q=-1 if nm.endswith('L') else 1; own=nm!=b
    if own: g*=sm(X*q,.0,.05)
    if b in('fore','cannonF','pastF','hoofF'): g*=(Z<.2)*sm(Y,.98,.80)
    if b in('tib','cannonH','pastH','hoofH'): g*=(Z>.4)*sm(Y,1.0,.84)
    if b in('scap','hum'): g*=(Z<.10)*sm(-Z,-.10,.06)*sm(Y,1.42,1.28)*sm(np.abs(X),.06,.17)*.9
    if b=='fem': g*=sm(Z,.42,.60)*sm(Y,1.36,1.20)*sm(np.abs(X),.04,.14)
    if b in('body','chest','pelvis'): g*=sm(Y,.68,.80)*(1-.95*sm(-Z,.66,.72))
    if b in('neck1','neck2','neck3','neck4'): g*=sm(-Z,.16,.34)*sm(Y,.95,1.15)
    if b=='jaw': g*=0
    if b=='ear': g*=sm(Y,1.79,1.82)*50
    if b=='head': g*=sm(-(Z+.72)+.35*(Y-1.55),-.05,.05)*60
    w[:,i]=g
w/=w.sum(1)[:,None]+1e-12
E_=np.concatenate([inv[T][:,[0,1]],inv[T][:,[1,2]],inv[T][:,[2,0]]]); E_=np.concatenate([E_,E_[:,::-1]]); A=coo_matrix((np.ones(len(E_)),(E_[:,0],E_[:,1])),shape=(len(P),)*2).tocsr(); A.data[:]=1; A=diags(1/np.asarray(A.sum(1)).ravel())@A
hd=sm(-(Z+.72)+.35*(Y-1.55),.02,.06)*(Y>1.2)
for k in range(14): w=w+(A@w-w)*(.6*(1-.8*hd)*np.where(Y<.6,.45,1))[:,None]
# the lower jaw with its lip, teeth and tongue: everything under the line of the mouth
line=(P-np.array([0,1.375,-1.10]))@np.array([0,.62,.78]); fj=(np.array([0,1.38,-1.12])-np.array([0,1.72,-.76])); al=((P-np.array([0,1.72,-.76]))@fj)/(fj@fj)
jw=hd*sm(-((P-np.array([0,1.352,-1.075]))@np.array([0,.80,-.60])),-.004,.012)*sm(al,.30,.62); hi_=names.index('head'); w[:,names.index('jaw')]=w[:,hi_]*jw; w[:,hi_]*=1-jw
def top4(w):
    idx=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,idx,1); ww/=ww.sum(1)[:,None]; return idx,ww
bi,bw_=top4(w); bi=bi[inv]; bw_=bw_[inv]
# ---------------------------------------------------------------- extra parts are laid per breed with the same number of points, so breeds can be mixed
def tube(path,rad,n=8):
    pts=[];uv=[];tr=[]
    for i,(c,r) in enumerate(zip(path,rad)):
        t=path[min(i+1,len(path)-1)]-path[max(i-1,0)]; t/=np.linalg.norm(t); a=np.cross(t,[1,0,0]); a/=np.linalg.norm(a); b=np.cross(t,a)
        for k in range(n+1): an=2*np.pi*k/n; pts.append(c+(a*np.cos(an)+b*np.sin(an))*r); uv.append((k/n,i/(len(path)-1)))
    for i in range(len(path)-1):
        for k in range(n): q=i*(n+1)+k; tr+=[(q,q+n+1,q+1),(q+1,q+n+1,q+n+2)]
    return np.array(pts),np.array(uv),np.array(tr)
crestz=np.linspace(-.795,-.10,60)
crest_i=[wi[np.where((np.abs(P[:,2]-zz)<.022)&(np.abs(P[:,0])<.03)&(P[:,1]>1.3))[0][np.argmax(P[np.where((np.abs(P[:,2]-zz)<.022)&(np.abs(P[:,0])<.03)&(P[:,1]>1.3))[0],1])]] for zz in crestz]
cards={}                                     # part: list of (function giving the card's points for a breed, uv, bones)
R=np.random.default_rng(11)
def strip(c,side,wd,col,ncol,segs,flip=False):
    """a card from its middle line c (segs+1 points), sideways vectors and widths"""
    L=c-side*wd[:,None]*.5; Q=c+side*wd[:,None]*.5; return np.stack([L,Q],1).reshape(-1,3)
def strip_uv(col,ncol,segs): k=np.linspace(0,1,segs+1); return np.stack([np.stack([np.full_like(k,(col+.03)/ncol),k],1),np.stack([np.full_like(k,(col+.97)/ncol),k],1)],1).reshape(-1,2)
def strip_tr(segs): return np.array([t for i in range(segs) for t in ((2*i,2*i+1,2*i+2),(2*i+1,2*i+3,2*i+2))])
NC=8
def widthfield(p):
    tree=cKDTree(p[:,1:]); 
    def f(yz):
        _,i=tree.query(yz,k=14); return np.abs(p[i,0]).max(1)
    return f
def build(tn):
    o=TYPES[tn]; p=warp(B,o); J=warp(J0,o); sz=o['size']; out={'p':p,'J':J,'n':normals(p)}; r=np.random.default_rng(21); part={}
    cr=p[crest_i]; cr=np.stack([np.zeros(len(cr)),np.convolve(np.pad(cr[:,1],3,'edge'),np.ones(7)/7,'valid'),np.convolve(np.pad(cr[:,2],3,'edge'),np.ones(7)/7,'valid')],1); wf=widthfield(p[wi])
    # --- mane: three layers, falling to the right, and some hair that will not lie
    cc=[];meta=[]
    SEG=7
    def fall(k,side,ln,wd,lift,out_,back,col,lay_,root=.020):
        a=np.array([np.interp(k,np.linspace(0,1,60),cr[:,j]) for j in range(3)]); fw=np.array([np.interp(min(k+.03,1),np.linspace(0,1,60),cr[:,j])-np.interp(max(k-.03,0),np.linspace(0,1,60),cr[:,j]) for j in range(3)]); fw/=np.linalg.norm(fw)
        # the roots sit across the top of the neck, a little on the other side of the middle, so no skin shows between
        back=back+1.5*sm(k,.66,1.0); nr=1-.85*sm(k,.72,1.0); root*=nr; top=a[1]; c=[a+np.array([-side*root,-.006-max(0,root-.020)*.35,0])*sz]; dv=np.array([side*.95,.30+lift*.12,.0]); dv/=np.linalg.norm(dv)
        for s in range(SEG):
            st=ln/SEG*sz; dv=dv*.52+np.array([side*.16,-1.0,back])*.48; dv/=np.linalg.norm(dv); q=c[-1]+dv*st; lim=wf(q[None,1:])[0]+out_*sz*(.35+.65*(s+1)/SEG)
            if nr<.97: lim=min(lim,abs(c[-1][0])+st*.9)      # short hair at the withers is not pulled out to the sides
            if s==0: q=a+np.array([side*.016*nr,.008+.010*lay_,0])*sz      # over the top first
            elif abs(q[0])<lim: q[0]=side*lim
            c.append(q)
        c=np.array(c); w_=wd*sz*np.array([.75,1,1.05,1.05,1,.95,.85,.6]); return strip(c,np.tile(fw,(SEG+1,1)),w_,0,NC,SEG)
    for lay,(n,ln,wd,lift,ou) in enumerate([(30,.30,.075,.75,.010),(30,.29,.070,1.0,.018),(26,.24,.06,1.3,.027)]):
        for i in range(n):
            k=np.clip((i+.5+r.uniform(-.35,.35))/n,0.02,.98); tap=.62+.38*np.sin(np.pi*min(k*1.15+.12,1)); thin=1-.86*sm(k,.70,1.0); l=ln*tap*thin*r.uniform(.82,1.15); cc.append(fall(k,1,l,wd*r.uniform(.8,1.2)*(.55+.45*thin),lift*(.5+.5*thin),ou,r.uniform(-.14,.40),0,lay*thin)); meta.append((k,int(r.integers(NC)),SEG))
    for i in range(40): k=.02+.96*(i+r.uniform(.2,.8))/40; cc.append(fall(k,-1,.105*(.7+.3*np.sin(np.pi*k))*(1-.8*sm(k,.70,1.0))*r.uniform(.55,1.45),.062,.55,.004,r.uniform(-.2,.5),0,0)); meta.append((k,int(r.integers(NC)),SEG))      # the crest seen from the other side
    for i in range(64):      # hair lying right across the crest, most of it to the right: no parting line from the saddle
        k=.03+.95*(i+r.uniform(.0,1.))/64; thin=1-.86*sm(k,.70,1.0); sd=-1 if i%4==3 else 1; cc.append(fall(k,sd,(.20 if sd>0 else .13)*thin*r.uniform(.7,1.25),.055*r.uniform(.75,1.2)*(.6+.4*thin),.8*thin,.016*thin,r.uniform(-.25,.55),0,1.7*thin,r.uniform(.030,.046))); meta.append((k,int(r.integers(NC)),SEG))
    part['mane']=(cc,meta)
    # --- a standing mane: foals and hogged horses. It stands up along the crest
    cc=[];meta=[]
    for i in range(34):
        k=.02+.95*(i+.5)/34
        for sd in(-1,0,1):
            a=np.array([np.interp(k,np.linspace(0,1,60),cr[:,j]) for j in range(3)]); b=np.array([np.interp(min(k+.035,1),np.linspace(0,1,60),cr[:,j]) for j in range(3)]); fw=(b-a)/np.linalg.norm(b-a); u=np.cross(fw,[1,0,0]); u=u*np.sign(u[1]+1e-9); h=.085*(.65+.35*np.sin(np.pi*k))*sz*r.uniform(.85,1.15)*(1.5 if tn=='foal' else 1)
            c=np.array([a+np.array([sd*.008,-.010,0])*sz+u*h*t+np.array([sd*.022*t*t+.012*t*t,0,0])*sz*r.uniform(.6,1.4)-fw*h*.12*t for t in np.linspace(0,1,4)]); cc.append(strip(c,np.tile(fw,(4,1)),np.array([.05,.052,.05,.038])*sz*(1.3 if tn=='foal' else 1),0,NC,3)); meta.append((k,int(r.integers(NC)),3))
    part['crop']=(cc,meta)
    # --- plaits for shows: a row of small knots
    cc=[];meta=[]
    for i in range(15):
        k=.05+.86*i/14; a=np.array([np.interp(k,np.linspace(0,1,60),cr[:,j]) for j in range(3)]); 
        th=np.linspace(0,np.pi,6); ph=np.linspace(0,2*np.pi,9); q=np.array([[np.sin(t)*np.cos(f)*(.022+.004*np.cos(f*3+t*5)),np.cos(t)*.024,np.sin(t)*np.sin(f)*.019] for t in th for f in ph])*sz+a+np.array([.012,.004,0])*sz; cc.append(q); meta.append((k,-1,(5,8)))
    part['plaits']=(cc,meta)
    # --- forelock
    cc=[];meta=[]; pl=cr[1]; hj=J[names.index('head')]
    top=p[wi]; 
    for i in range(16):
        x0=(i%8-3.5)*.0075*sz; a=pl+np.array([x0,.004*sz,-.008*sz*(i//8)]); c=[a]; dv=np.array([x0*4+r.uniform(-.15,.25),.55,-.8]); L=.24*r.uniform(.75,1.1)*sz
        for s in range(5):
            dv=dv*.35+np.array([r.uniform(-.05,.14)+x0*3,-.72,-.62])*.65; dv/=np.linalg.norm(dv); q=c[-1]+dv*L/5; near=top[(np.abs(top[:,0]-q[0])<.03*sz)&(np.abs(top[:,1]-q[1])<.02*sz)&(top[:,2]<hj[2]+.02)]
            if len(near): q[2]=min(q[2],near[:,2].min()-.006*sz*(1+(i//8)))
            c.append(q)
        cc.append(strip(np.array(c),np.tile([1,0,0.],(6,1)),np.array([.03,.036,.036,.034,.03,.02])*sz,0,NC,5)); meta.append((0,int(r.integers(NC)),5))
    part['forelock']=(cc,meta)
    # --- tail: around the dock, then hanging
    tj=J[[names.index(f'tail{i}') for i in range(1,7)]]; end=tj[-1]+np.array([0,-.20*sz,-.005]); line_=np.concatenate([tj,[end]]); ln=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(line_,axis=0),axis=1))])
    at=lambda s:np.array([np.interp(s,ln,line_[:,j]) for j in range(3)])
    cc=[];meta=[]; SG=9
    for i in range(74):
        s0=ln[-1]*.36*(i/74)**1.1; an=i*2.39996+r.uniform(-.3,.3); L=(ln[-1]-s0)*r.uniform(.86,1.03); out_=np.array([np.sin(an),0,np.cos(an)*.8+.12]); c=[]
        for s in range(SG+1):
            t=s/SG; rad=(.016+.050*np.sin(np.pi*min(t*.9+.08,1))**.8*(1-.35*t))*sz*(.55+.45*((i*7)%5)/4); q=at(s0+L*t)+out_*rad; c.append(q)
        c=np.array(c); sd=np.array([np.cos(an),0,-np.sin(an)]); cc.append(strip(c,np.tile(sd,(SG+1,1)),np.array([.03,.045,.055,.06,.062,.062,.06,.055,.048,.032])*sz,0,NC,SG)); meta.append((s0/ln[-1],int(r.integers(NC)),SG))
    part['tail']=(cc,meta)
    # --- feathers: the long hair round a draft horse's feet
    cc=[];meta=[]
    for lg in('FL','FR','HL','HR'):
        f=J[names.index('past'+lg)]; h=J[names.index('hoof'+lg)]
        for i in range(22):
            an=np.pi*(-.85+1.7*(i%11)/10)+(.14 if i>10 else 0); u=np.array([np.sin(an),0,np.cos(an)]); a=f+np.array([0,(.075 if i<11 else .02)*sz,.004])+u*.034*sz; c=np.array([a+u*(.045*t+.03*t*t)*sz+np.array([0,-.155*t*sz,-.045*t*t*sz]) for t in np.linspace(0,1,5)]); cc.append(strip(c,np.tile([np.cos(an),0,-np.sin(an)],(5,1)),np.array([.03,.042,.05,.052,.04])*sz,0,NC,4)); meta.append((lg,int(r.integers(NC)),4))
    part['feather']=(cc,meta)
    # --- eyes: a ball in each socket
    cc=[];meta=[]
    for q in(-1,1):
        # the socket is a hole: the middle of its rim
        rim=EYE[q]; c0=p[rim].mean(0); nn=out['n'][rim].mean(0); nn/=np.linalg.norm(nn); R_=.0265*sz*o['head']; c=c0-nn*R_*.80; sp=[]
        for th in np.linspace(0,np.pi,13):
            for ph in np.linspace(0,2*np.pi,21):
                lo=np.array([np.sin(th)*np.cos(ph),np.sin(th)*np.sin(ph),np.cos(th)]); t1=np.cross([0,1,0],nn); t1/=np.linalg.norm(t1); t2=np.cross(nn,t1); sp.append(c+(t1*lo[0]+t2*lo[1]+nn*lo[2])*R_)
        cc.append(np.array(sp)); meta.append((0,-1,(12,20)))
    part['eye']=(cc,meta)
    dress(o,p,J,sz,part)
    out['part']=part; return out
# ---------------------------------------------------------------- tack: laid on the body of each breed by feeling for it from inside
def rays(O_,D_,tri):
    """outermost hit of each ray"""
    a,b,c=tri[:,0],tri[:,1],tri[:,2]; e1=b-a;e2=c-a; best=np.full(len(O_),-1.)
    for i in range(0,len(O_),64):
        o=O_[i:i+64,None];d=D_[i:i+64,None]; h=np.cross(d,e2[None]); det=(e1[None]*h).sum(-1); f=1/np.where(np.abs(det)<1e-12,1e-12,det); s_=o-a[None]; u=f*(s_*h).sum(-1); q=np.cross(s_,e1[None]); v=f*(d*q).sum(-1); t=f*(e2[None]*q).sum(-1); ok=(u>=-1e-4)&(v>=-1e-4)&(u+v<=1.0002)&(t>.001); best[i:i+64]=np.where(ok,t,-1).max(1)
    return best
def dress(o,p,J,sz,part):
    tri=p[T]; mid=tri.mean(1); W1=lambda q:warp(np.array([q],float),o)[0]; Zw=lambda z:W1([0,1.40,z])[2]; nn_=normals(p)
    tor=tri[(mid[:,2]>Zw(-.42))&(mid[:,2]<Zw(.62))&(mid[:,1]>W1([0,.74,.1])[1])]; yc=lambda z:np.interp(z,[Zw(-.3),Zw(.1),Zw(.5)],[W1([0,1.10,-.3])[1],W1([0,1.08,.1])[1],W1([0,1.14,.5])[1]])
    def lay(z,th,off):
        z=np.asarray(z,float);th=np.asarray(th,float); sh=z.shape; z=z.ravel();th=th.ravel(); O_=np.stack([0*z,yc(z),z],1); D_=np.stack([np.sin(th),np.cos(th),0*th],1); r=rays(O_,D_,tor); r=np.where(r<0,.25*sz,r); return (O_+D_*(r[:,None]+np.asarray(off).ravel()[:,None])).reshape(sh+(3,))
    back=lambda z:lay(z,0*np.asarray(z,float),0*np.asarray(z,float))[...,1]
    def rim(k,n,b=.012): return np.concatenate([[0],np.linspace(b,1-b,n-1),[1]])
    def grid(fn,a,b,flip=False):
        u=rim(0,a);v=rim(0,b); A_,B_=np.meshgrid(u,v,indexing='ij'); e=(A_<=0)|(A_>=1)|(B_<=0)|(B_>=1); q=fn(A_,B_,e); q=q[:,::-1] if flip else q; return q.reshape(-1,3),(0,-1,(a,b))
    def put(n,items): part[n]=([i[0] for i in items],[i[1] for i in items])
    R_=np.pi/180
    # the cloth under the saddle; the blanket under a western one is longer and squarer
    def pad(z0,z1,lo,off,cut):
        def f(u,v,e):
            th=(v*2-1)*lo; zz=Zw(z0)+(Zw(z1)-Zw(z0))*u; fw=np.abs(v*2-1); zz=zz-cut*sz*np.sin(np.pi*np.clip(fw,0,1))*(1-u); of=np.where(e,.001,off)*sz; of=of+np.where(e,0,.010*sz*np.exp(-(th/.10)**2)*(1-u*.5)); return lay(zz,th,of)
        return grid(f,18,34)
    put('pad',[pad(-.115,.37,66*R_,.011,.030)]); put('blanket',[pad(-.13,.47,62*R_,.013,.0)])
    # the seat: up at the pommel, a dip to sit in, up again behind
    def seat(z0,z1,h,wd,dr,skirt):
        def f(u,v,e):
            zz=Zw(z0)+(Zw(z1)-Zw(z0))*u; x=v*2-1; hw=np.interp(u,wd[0],wd[1])*sz; hh=np.interp(u,h[0],h[1]); hh=hh*sz; round_=1-(1-np.clip(np.minimum(u,1-u)/.06,0,1))**2; ax=np.abs(x)
            by=back(zz); y=by+hh*(.55+.45*round_)-hw*dr*ax**2.4-np.where(ax>.92,skirt*sz,0); X_=x*hw*(.70+.30*np.clip(np.minimum(u,1-u)/.10,0,1)**.5); q=np.stack([X_,y,zz],-1)
            s_=lay(zz,np.arctan2(np.abs(X_),np.maximum(y-yc(zz),.05))*np.sign(x+1e-9),0*zz+.010*sz); inside=(np.hypot(q[...,0],q[...,1]-yc(zz))<np.hypot(s_[...,0],s_[...,1]-yc(zz))); q=np.where(inside[...,None],s_,q); q=np.where(e[...,None],np.minimum(q,s_*[1e9,1,1e9]) if False else np.stack([q[...,0],np.minimum(q[...,1],q[...,1]-.012*sz),q[...,2]],-1),q); return q
        return grid(f,26,20)
    put('seat',[seat(-.085,.345,([0,.05,.18,.42,.66,.86,.96,1],[.050,.066,.066,.052,.058,.096,.108,.085]),([0,.12,.3,.55,.8,1],[.085,.085,.092,.135,.175,.150]),.52,.004)])
    put('wseat',[seat(-.085,.385,([0,.05,.14,.24,.45,.70,.88,.97,1],[.070,.092,.092,.074,.060,.066,.128,.150,.125]),([0,.12,.3,.55,.8,1],[.115,.105,.110,.150,.190,.180]),.50,.004)])
    hz=Zw(-.055); hy=back(np.array([hz]))[0]+.085*sz; horn=[np.array([0,hy+h_*sz,hz-g_*sz]) for h_,g_ in[(0,0),(.03,.006),(.055,.014),(.066,.020),(.074,.022),(.082,.024),(.084,.0245)]]; hp,_,_=tube(horn,np.array([.026,.017,.015,.026,.031,.026,.002])*sz,10); part['whorn']=([hp.reshape(7,11,3)[:, ::-1].reshape(-1,3)],[(0,-1,(6,10))])
    # flaps, girth
    def flap(sd,za,zb,t0,t1,fwd,off,w0,w1):
        def f(u,v,e):
            th=(t0+(t1-t0)*u)*R_; c=(Zw(za)+Zw(zb))/2-fwd*sz*np.sin(np.pi*.5*np.clip(u*1.25,0,1)); hw=(Zw(zb)-Zw(za))/2*np.interp(u,[0,.35,.8,.93,1],[w0,1,w1,w1*.82,w1*.55]); return lay(c+(v*2-1)*hw,sd*th,np.where(e,.002,off)*sz)
        return grid(f,14,12,flip=sd<0)
    put('flap',[flap(sd,-.10,.20,14,88,.045,.024,.9,.86) for sd in(1,-1)]); put('skirt',[flap(sd,-.12,.43,16,58,.0,.024,1,1) for sd in(1,-1)]+[flap(sd,-.02,.15,40,112,.01,.032,.7,1.0) for sd in(1,-1)])
    def girth(u,v,e): return lay(Zw(-.035)+(v-.5)*.085*sz-.02*sz*np.sin(np.pi*u),(62+(360-124)*u)*R_,np.where((v<=0)|(v>=1),.001,.010)*sz)
    put('girth',[grid(girth,40,4,True)])
    # --- the bridle: on the head, felt for from a line down its middle
    hb=J[names.index('head')]; ha=W1([0,1.72,-.76]); hm=W1([0,1.38,-1.12]); ax_=hm-ha; hl=np.linalg.norm(ax_); ax_/=hl; upv=np.array([0,-ax_[2],ax_[1]]); upv=upv*np.sign(-upv[2]); k=hl/.495; eidx=[i for i,n in enumerate(names) if n.startswith('ear')]; noear=~np.isin(bi[T[:,0],0],eidx)
    hd_=tri[noear&(((mid-ha)@ax_)>-.13*k)&(mid[:,1]>W1([0,1.18,-.9])[1])&(mid[:,2]<W1([0,1.6,-.52])[2])]
    def hit(t,a,off): # t along the head, a round it: 0 the forehead, 90 its right side, 180 the throat
        t=np.asarray(t,float);a=np.asarray(a,float)*R_; O_=ha+np.outer(t*hl,ax_)-upv*.045*k; D_=np.outer(np.cos(a),upv)+np.outer(np.sin(a),[1.,0,0]); r=rays(O_,D_,hd_); r=np.where(r<0,.09*k,np.minimum(r,.17*k)); r=np.maximum(r,np.convolve(np.pad(r,2,'edge'),np.ones(5)/5,'valid')); r=np.maximum(r,np.convolve(np.pad(r,1,'edge'),np.ones(3)/3,'valid')); return O_+D_*(r+off*k)[:,None],D_
    def band(ts,as_,wd,n=26,off=.004,close=False):
        q=np.linspace(0,1,n+1); kk=np.linspace(0,1,len(ts)); c,d=hit(np.interp(q,kk,ts),np.interp(q,kk,as_),off); g=np.gradient(c,axis=0)
        if close: g[0]=g[-1]=c[1]-c[-2]
        g/=np.linalg.norm(g,axis=1)[:,None]; s_=np.cross(g,d); s_/=np.linalg.norm(s_,axis=1)[:,None]; w=wd*k/2; nn=np.cross(s_,g); nn*=np.sign((nn*d).sum(1))[:,None]; rows=np.stack([c-s_*w-nn*.004*k,c-s_*w*.86,c,c+s_*w*.86,c+s_*w-nn*.004*k],1); rows[:,2]+=nn*.0015*k; return rows.reshape(-1,3),(0,-1,(n,4))
    CT,CA=.70,97
    put('nose',[band([.43,.44,.43],[0,180,360],.030,64,.0085,True)]); put('brow',[band([.115,.095,.115],[-88,0,88],.022,40,.0095)])
    put('cheek',[band([-.045,-.03,.03,.12,.28,.45,.60,CT],[sd*x for x in(0,30,62,80,88,90,94,CA)],.017,34,.006) for sd in(1,-1)])
    put('throat',[band([-.03,.02,.12,.20,.12,.02,-.03],[-62,-85,-125,-180,-235,-275,-298],.014,34,.007)])
    bitc,bd=hit(np.array([CT]*5),np.array([CA]*5),.006); bitc=bitc[2]; rings=[]
    for sd in(1,-1):
        c=bitc*[sd,1,1]; th=np.linspace(0,2*np.pi,17); path=[c+np.array([sd*.004*k,0,0])+(np.cos(t)*ax_+np.sin(t)*upv)*.028*k for t in th]; q=[]
        for i,t in enumerate(th):
            rr=(np.cos(t)*ax_+np.sin(t)*upv); q.append([path[i]+(rr*np.cos(f)+np.array([1.,0,0])*np.sin(f))*.0045*k for f in np.linspace(0,2*np.pi,7)])
        rings.append((np.array(q).reshape(-1,3),(0,-1,(16,6))))
    put('bit',rings)
    # --- wraps and boots round the four cannons
    wr=[]
    for lg in('FL','FR','HL','HR'):
        t0=J[names.index('cannon'+lg)]; b0=J[names.index('past'+lg)]; sel=tri[(np.linalg.norm(mid[:,[0,2]]-((t0+b0)/2)[[0,2]],axis=1)<.13*sz)&(mid[:,1]<t0[1]+.05*sz)&(np.sign(mid[:,0])==np.sign(t0[0]))]; n=14; m=16; u=np.concatenate([[.10],np.linspace(.11,.99,n-1),[1.0]]); O_=np.repeat(t0+(b0-t0)*u[:,None],m+1,0); an=np.tile(np.linspace(0,2*np.pi,m+1),n+1); D_=np.stack([np.sin(an),0*an,np.cos(an)],1); r=rays(O_,D_,sel); r=np.where(r<0,.03*sz,r); e=np.repeat((u<=.10)|(u>=1.0),m+1); r=np.minimum(r,.062*sz); wr.append(((O_+D_*(r+np.where(e,.0,.0065)*sz)[:,None]).reshape(n+1,m+1,3)[:,::-1].reshape(-1,3),(lg,-1,(n,m))))
    part['wrap']=([w[0] for w in wr],[w[1] for w in wr])
TACK=['pad','blanket','seat','wseat','whorn','flap','skirt','girth','nose','brow','cheek','throat','bit','wrap']
def gridn(q,a,b):
    g=q.reshape(a+1,b+1,3); n=np.cross(np.gradient(g,axis=0),np.gradient(g,axis=1)); return (n/(np.linalg.norm(n,axis=-1)[...,None]+1e-12)).reshape(-1,3)
# the rims of the eye holes: open edges of the skin near the eyes
from collections import Counter
ec=Counter(tuple(sorted(e)) for t in inv[T] for e in((t[0],t[1]),(t[1],t[2]),(t[2],t[0]))); rimv=np.unique([i for e,c in ec.items() if c==1 for i in e]); EYE={}
for q in(-1,1):
    r_=rimv[np.linalg.norm(P[rimv]-np.array([q*.085,1.652,-.925]),axis=1)<.05]; EYE[q]=wi[r_]; print('eye rim',q,len(r_),P[r_].mean(0).round(3) if len(r_) else None)
if min(len(EYE[-1]),len(EYE[1]))<4:
    for q in(-1,1): EYE[q]=wi[np.argsort(np.linalg.norm(P-np.array([q*.10,1.652,-.925]),axis=1))[:14]]
built={k:build(k) for k in TYPES}
# ---------------------------------------------------------------- lay everything end to end
tn=list(TYPES); head={'bones':[{'n':n,'p':p} for n,p in zip(names,par)],'types':tn,'joints':{k:np.round(built[k]['J'],5).tolist() for k in tn},'parts':{}}
Vs={k:[built[k]['p']] for k in tn}; Ns={k:[built[k]['n']] for k in tn}; UVs=[UV]; BI=[bi]; BW=[bw_]; IX=[T.ravel()]; REST=[B]; EXTRA=[np.zeros((len(B),2))]; cnt=len(B); head['parts']['body']=[0,len(T)*3,0,len(B)]; ip=len(T)*3
skin=cKDTree(built['warm']['p'])
for pn in built['warm']['part']:
    i0=ip; v0=cnt
    for ci,meta in enumerate(built['warm']['part'][pn][1]):
        n_=None; k,col,sg=meta
        if col>=0: uv=strip_uv(col,NC,sg); tr=strip_tr(sg)
        else: a,b=sg; uv=np.array([(j/b,i/a) for i in range(a+1) for j in range(b+1)]); tr=np.array([t for i in range(a) for j in range(b) for t in((i*(b+1)+j,(i+1)*(b+1)+j,i*(b+1)+j+1),(i*(b+1)+j+1,(i+1)*(b+1)+j,(i+1)*(b+1)+j+1))])
        for t_ in tn:
            q=built[t_]['part'][pn][0][ci]; Vs[t_].append(q)
            if pn in TACK:
                nn=gridn(q,*sg)
                if t_==tn[0]:
                    ref=q-(q.mean(0) if pn in('whorn','bit') else np.stack([0*q[:,0],np.full(len(q),built[t_]['J'][names.index('body')][1]-.25),q[:,2]],1) if pn in('pad','blanket','seat','wseat','flap','skirt','girth') else np.stack([0*q[:,0],np.interp(q[:,2],[-1.3,-.6],[1.3,1.75]),q[:,2]],1) if pn!='wrap' else np.stack([np.full(len(q),q[:,0].mean()),q[:,1],np.full(len(q),q[:,2].mean())],1)); sgn=np.sign((nn*ref).sum())
                nn=nn*sgn
            elif pn=='eye' or pn=='plaits': c=q.mean(0); nn=q-c
            elif pn=='tail': c=q.reshape(-1,2,3).mean(1); ax=np.stack([np.interp(c[:,1],[-9,9],[0,0])*0,c[:,1],np.full(len(c),0)],1); J=built[t_]['J']; lz=np.interp(-c[:,1],-J[[names.index(f'tail{i}') for i in range(1,7)],1],J[[names.index(f'tail{i}') for i in range(1,7)],2]); nn=np.repeat(np.stack([c[:,0],np.full(len(c),.01),c[:,2]-lz],1),2,0)
            elif pn=='feather': J=built[t_]['J'][names.index('past'+k)]; nn=q-J; nn[:,1]=.01
            elif pn=='forelock': nn=np.tile([0,.55,-.83],(len(q),1))
            elif pn=='crop': nn=np.tile([.3,.8,0],(len(q),1))
            else: nn=np.stack([np.sign(q[:,0])*1.0,np.full(len(q),.45),np.full(len(q),-.1)],1)
            Ns[t_].append(nn/(np.linalg.norm(nn,axis=1)[:,None]+1e-9))
        nv=len(built['warm']['part'][pn][0][ci]); UVs.append(uv); IX.append((tr+cnt).ravel()); REST.append(built['warm']['part'][pn][0][ci]); EXTRA.append(np.tile([R.random(),{'eye':0,'mane':1,'crop':2,'plaits':3,'forelock':4,'tail':5,'feather':6}.get(pn,10+TACK.index(pn) if pn in TACK else 0)],(nv,1)))
        if pn in TACK:
            if sgn<0: IX[-1]=IX[-1].reshape(-1,3)[:,::-1].ravel()
            q=built['warm']['part'][pn][0][ci]; j=skin.query(q)[1]; b_=bi[j]; w_=bw_[j]; bo=names.index('body')
            if pn in('nose','brow','cheek','throat','bit'): b_=np.tile([hi_,0,0,0],(nv,1)); w_=np.tile([1.,0,0,0],(nv,1))
            if pn in('seat','wseat','whorn'): b_=np.tile([bo,0,0,0],(nv,1)); w_=np.tile([1.,0,0,0],(nv,1))
            if pn=='wrap': b_=np.tile([names.index('cannon'+k),0,0,0],(nv,1)); w_=np.tile([1.,0,0,0],(nv,1))
        elif pn=='eye' or pn=='forelock': b_=np.tile([hi_,0,0,0],(nv,1)); w_=np.tile([1.,0,0,0],(nv,1))
        elif pn=='tail':
            q=built['warm']['part'][pn][0][ci]; ty=built['warm']['J'][[names.index(f'tail{i}') for i in range(1,7)],1]; f=np.interp(-q[:,1],-ty,np.arange(6)); lo=np.minimum(f.astype(int),4); fr=f-lo; t0=names.index('tail1'); b_=np.stack([t0+lo,t0+lo+1,0*lo,0*lo],1); w_=np.stack([1-fr,fr,0*fr,0*fr],1)
        elif pn=='feather': b_=np.tile([names.index('past'+k),names.index('cannon'+k),0,0],(nv,1)); t=np.repeat(np.linspace(0,1,5),2); w_=np.stack([.5+.5*t,.5-.5*t,0*t,0*t],1)
        else: root=built['warm']['part'][pn][0][ci][:2].mean(0); j=skin.query(root)[1]; b_=np.tile(bi[j],(nv,1)); w_=np.tile(bw_[j],(nv,1))
        BI.append(b_); BW.append(w_); cnt+=nv; ip+=len(tr)*3
    head['parts'][pn]=[i0,ip-i0,v0,cnt-v0]
tan=tangents(built['warm']['p'],built['warm']['n']); tan=np.concatenate([tan]+[np.tile([0,-1,0,1.],(cnt-len(B),1))])
f=open(OUT+'horse.bin','wb'); off={}
def put(k,a,t): off[k]=[f.tell(),a.size]; f.write(np.ascontiguousarray(a).astype(t).tobytes())
for t_ in tn: put('v_'+t_,np.concatenate(Vs[t_]),'<f4'); put('n_'+t_,np.concatenate(Ns[t_]),'<f4')
put('uv',np.concatenate(UVs),'<f4'); put('uv2',np.concatenate(EXTRA),'<f4'); put('rest',np.concatenate(REST),'<f4'); put('tan',tan,'<f4'); put('bi',np.concatenate(BI),'<i4'); put('bw',np.concatenate(BW),'<f4'); ix=np.concatenate(IX).reshape(-1,3).copy(); ix=ix[:,::-1]      # Godot looks at faces the other way round
put('ix',ix,'<i4'); f.close()
head['off']=off; head['verts']=cnt; head['body_verts']=len(B); json.dump(head,open(OUT+'horse.json','w'))
print('verts',cnt,'tris',ip//3,{k:v[1]//3 for k,v in head['parts'].items()}); 
for k in tn: p=built[k]['p']; wz=np.abs(p[:,2]-built[k]['J'][names.index('scapL')][2]-.03)<.05; print(k,'withers',round(p[wz&(p[:,1]>.5)][:,1].max(),2),'height',round(p[:,1].max(),2),'low',round(p[:,1].min(),3))
np.savez('/opt/raw/work/built.npz',**{k:np.concatenate(Vs[k]) for k in tn},ix=np.concatenate(IX),body=len(T)*3,**{'J_'+k:built[k]['J'] for k in tn},par=np.array(par),bi=np.concatenate(BI),bw=np.concatenate(BW))
