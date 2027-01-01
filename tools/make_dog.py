#!/usr/bin/env python3
"""The farm dog, a border collie, made from nothing but sums: round shapes melted together, cut into triangles, hung on bones.
-> game/assets/dog/dog.bin + .json. Metres, y up, it looks along -z, its left is -x."""
import numpy as np, json, os
OUT=os.path.join(os.path.dirname(__file__),'../game/assets/dog/'); os.makedirs(OUT,exist_ok=True)
H=.0095
# bones: name, parent, joint
B=[('root',None,(0,0,0)),('body','root',(0,.455,.04)),('hips','body',(0,.465,.20)),('chest','body',(0,.45,-.10)),('neck','chest',(0,.49,-.25)),('head','neck',(0,.635,-.365)),('jaw','head',(0,.622,-.43)),
 ('tail1','hips',(0,.465,.335)),('tail2','tail1',(0,.405,.455)),('tail3','tail2',(0,.325,.56))]
SIDE=[('ear','head',(.040,.700,-.375)),('uarm','chest',(.072,.385,-.165)),('farm','uarm',(.076,.262,-.115)),('fpaw','farm',(.070,.085,-.135)),
 ('thigh','hips',(.068,.405,.235)),('shin','thigh',(.080,.262,.190)),('hock','shin',(.076,.150,.330)),('hpaw','hock',(.076,.040,.305))]
for s,q in (('L',-1),('R',1)):
    for n,p,h in SIDE: B.append((n+s,p+s if any(p==x[0] for x in SIDE) else p,(h[0]*q,h[1],h[2])))
names=[b[0] for b in B]; J=np.array([b[2] for b in B],float); par=[names.index(b[1]) if b[1] else -1 for b in B]
# ---- shapes
def ell(P,c,r):
    r=np.array(r); q=(P-np.array(c)); k0=np.linalg.norm(q/r,axis=1); k1=np.linalg.norm(q/r**2,axis=1); return k0*(k0-1)/np.maximum(k1,1e-9)
def cone(P,a,b,ra,rb,flat=1.0):
    a=np.array(a,float); b=np.array(b,float); d=b-a; t=np.clip((P-a)@d/(d@d),0,1); q=P-(a+t[:,None]*d)
    return np.linalg.norm(q,axis=1)-(ra+(rb-ra)*t)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def field(P):
    A=P.copy(); A[:,0]=np.abs(A[:,0])          # one side is the other's mirror
    d=ell(A,(0,.405,-.115),(.092,.130,.185)); d=smin(d,ell(A,(0,.425,.085),(.076,.096,.19)),.07); d=smin(d,ell(A,(0,.425,.235),(.083,.100,.120)),.06)
    d=smin(d,cone(A,(0,.465,-.215),(0,.610,-.345),.090,.066),.05); d=smin(d,ell(A,(0,.420,-.275),(.066,.105,.062)),.05)   # neck and the white ruff
    # head: skull, brow, muzzle, cheeks, chin
    hd=ell(A,(0,.655,-.398),(.060,.054,.072)); hd=smin(hd,ell(A,(.030,.640,-.405),(.034,.036,.045)),.02); m=cone(A,(0,.640,-.455),(0,.628,-.553),.0315,.0205); hd=smin(hd,m,.022); hd=smin(hd,cone(A,(.010,.622,-.47),(.006,.617,-.545),.018,.0135),.012)
    hd=smin(hd,ell(A,(.026,.672,-.436),(.014,.009,.012)),.014); eye=ell(A,(.0325,.6590,-.4530),(.0115,.0098,.0115)); hd=-smin(-hd,eye,.003); hd=np.minimum(hd,ell(A,(0,.637,-.571),(.0135,.0105,.011)))
    d=smin(d,hd,.034)
    # half-pricked ears that tip over
    e=cone(A*[1,1,1],(.036,.686,-.376),(.055,.722,-.386),.0235,.0165); e=smin(e,cone(A,(.055,.724,-.388),(.072,.706,-.424),.0145,.0060),.012); e=np.maximum(e,-cone(A,(.047,.688,-.412),(.060,.716,-.410),.0100,.005)); d=smin(d,e,.012)
    # legs
    f=cone(A,(.062,.400,-.170),(.074,.262,-.115),.060,.036); f=smin(f,cone(A,(.074,.262,-.115),(.070,.085,-.135),.0315,.0195),.03); f=smin(f,cone(A,(.070,.085,-.135),(.070,.032,-.142),.0195,.0185),.01); f=smin(f,ell(A,(.070,.024,-.152),(.0235,.022,.034)),.02); d=smin(d,f,.035)
    h=cone(A,(.050,.405,.235),(.076,.270,.200),.080,.045); h=smin(h,cone(A,(.078,.265,.200),(.076,.150,.325),.040,.019),.035); h=smin(h,cone(A,(.076,.150,.330),(.076,.040,.305),.0185,.0165),.016); h=smin(h,ell(A,(.076,.023,.285),(.0225,.021,.034)),.02); d=smin(d,h,.04)
    t=cone(A,(0,.465,.325),(0,.405,.455),.030,.042); t=smin(t,cone(A,(0,.405,.455),(0,.325,.56),.044,.040),.03); t=smin(t,cone(A,(0,.325,.56),(0,.300,.655),.038,.010),.02); d=smin(d,t,.03)
    return d
lo=np.array([-.16,-.01,-.62]); hi=np.array([.16,.80,.70]); n=np.ceil((hi-lo)/H).astype(int)+1
ax=[lo[i]+np.arange(n[i])*H for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3)
F=np.concatenate([field(q) for q in np.array_split(G,12)]).reshape(n)
# ---- surface nets: one point in each cell the skin passes through
c=np.zeros(n-1,int); S=F<0
for i in (0,1):
    for j in (0,1):
        for k in (0,1): c+=S[i:n[0]-1+i,j:n[1]-1+j,k:n[2]-1+k]
act=(c>0)&(c<8); idx=-np.ones(n-1,int); cells=np.argwhere(act); idx[act]=np.arange(len(cells)); V=lo+(cells+.5)*H
def grad(P,e=.0015):
    g=np.stack([field(P+np.eye(3)[i]*e)-field(P-np.eye(3)[i]*e) for i in range(3)],1); return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9)
for _ in range(4): V-=np.clip(field(V),-H*.7,H*.7)[:,None]*grad(V)
T=[]
for a in range(3):
    b,cx=(a+1)%3,(a+2)%3; s0=S.take(range(n[a]-1),a); s1=S.take(range(1,n[a]),a); e=np.argwhere(s0!=s1); e=e[(e[:,b]>0)&(e[:,cx]>0)&(e[:,b]<n[b]-1)&(e[:,cx]<n[cx]-1)]; inn=S[tuple(e.T)]
    def at(db,dc): q=e.copy(); q[:,b]-=db; q[:,cx]-=dc; return idx[tuple(q.T)]
    p00,p10,p11,p01=at(1,1),at(0,1),at(0,0),at(1,0)
    for fl in (True,False):
        m=inn==fl; w=[p00[m],p10[m],p11[m],p01[m]]; w=w if fl else w[::-1]; T+= [np.stack([w[0],w[1],w[2]],1),np.stack([w[0],w[2],w[3]],1)]
T=np.concatenate(T); T=T[(T>=0).all(1)]
N=grad(V)
# the longest side of a triangle is not a fold: throw out the ones with no surface
ar=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1); T=T[ar>1e-9]
g=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); print('outward',np.mean((g*N[T[:,0]]).sum(1)>0))
if np.mean((g*N[T[:,0]]).sum(1)>0)>.5: T=T[:,::-1]       # the game wants them clockwise
# ---- weights: near which bone
ENDS={'jaw':(0,.615,-.55),'head':(0,.64,-.56),'neck':(0,.60,-.34),'chest':(0,.46,-.23),'hips':(0,.46,.32),'body':(0,.455,-.05),'tail3':(0,.30,.655)}
def end(i):
    nme=names[i]; s=nme[-1]; q=-1 if s=='L' else 1; b=nme[:-1]
    if nme in ENDS: return ENDS[nme]
    if b=='ear': return (q*.066,.735,-.41)
    if b=='fpaw': return (q*.07,.02,-.17)
    if b=='hpaw': return (q*.076,.02,.27)
    k=[j for j in range(len(names)) if par[j]==i]; return tuple(J[k[0]])
W=np.zeros((len(V),len(names)))
WD={'body':.075,'hips':.085,'chest':.085,'neck':.055,'head':.055,'uarm':.050,'thigh':.060}
for i,nme in enumerate(names):
    if nme=='root': continue
    b=nme[:-1] if nme[-1] in 'LR' else nme; d=np.maximum(cone(V,J[i],end(i),0,0)-WD.get(b,.02)*.75,0)+.004; W[:,i]=d**-3.2
    if nme[-1] in 'LR' and nme not in ('root',): W[:,i]*= (V[:,0]*(-1 if nme[-1]=='L' else 1)>-.004)
    if b in ('uarm','farm','fpaw','thigh','shin','hock','hpaw'): W[:,i]*=np.clip((.47-V[:,1])/.07,0,1)
    if b=='ear': W[:,i]*=np.clip((V[:,1]-.690)/.012,0,1)*30
    if b=='jaw': W[:,i]*=((V[:,1]<.6225)&(V[:,2]<-.455)&(V[:,1]>.59))*40
    if b in('tail1','tail2','tail3'): W[:,i]*=np.clip((V[:,2]-.31)/.03,0,1)*6
    if b in('neck','head'): W[:,i]*=np.clip((-.19-V[:,2])/.05,0,1)
Wn=W/np.maximum(W.sum(1,keepdims=True),1e-12)
# even them out over the neighbours
E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); E=np.concatenate([E,E[:,::-1]]); deg=np.bincount(E[:,0],minlength=len(V))[:,None]
ji=names.index('jaw'); keep=Wn[:,ji].copy()
for _ in range(5):
    A=np.zeros_like(Wn); np.add.at(A,E[:,0],Wn[E[:,1]]); Wn=.4*Wn+.6*A/np.maximum(deg,1)
o=np.argsort(-Wn,1)[:,:4]; w=np.take_along_axis(Wn,o,1); w/=w.sum(1,keepdims=True)
# ---- paint. r: how white, g: bare dark skin (nose, lips, eye rims, pads), b: how long the hair is, a: tan marks
sm=lambda x,a,b:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
x,y,z=np.abs(V[:,0]),V[:,1],V[:,2]; wob=.010*np.sin(z*61+x*40)+.008*np.sin(y*83+1.3*V[:,0]*90)
white=np.zeros(len(V))
white=np.maximum(white,sm(wob*.5+.0125-x+ .10*np.clip(-.49-z,0,1),-.002,.004)*sm(-z,.37,.40)*(y>.62))            # blaze, widening down to the nose
white=np.maximum(white,sm(-z+wob*.3,.500,.512)*(y>.58)*(z<-.45)); white=np.maximum(white,(y<.62)*(z<-.44)*1.0)     # muzzle
col=sm(-z-.55*(y-.45)+wob,.165,.185)*sm(-z-.72*(y-.45)*1.0+wob,.34,.30)*(y>.34); white=np.maximum(white,col*(z>-.40)*(y<.665))   # collar
white=np.maximum(white,sm(.50-y+wob,0,.02)*sm(-z,.165,.195)*(y>.2)); white=np.maximum(white,sm(.325-y+wob*.7,0,.012)*(z<-.0)*(z>-.25)); white=np.maximum(white,sm(.40-y+wob,0,.02)*sm(-z,.10,.15)*(x<.06))       # bib and belly
white=np.maximum(white,sm(.215-y+wob,0,.014)*(z<0)); white=np.maximum(white,sm(.085-y+wob*.5,0,.010)*(z>.1)); white=np.maximum(white,sm(z+wob,.585,.600)) # feet, tip of the tail
bare=(np.linalg.norm((V*[1,1,1]-[0,.637,-.571])/[.0165,.0130,.014],axis=1)<1.05)*1.0
eyed=np.linalg.norm(np.stack([x-.0305,y-.6585,z+.4515],1),axis=1); bare=np.maximum(bare,sm(-eyed,-.0155,-.0130)); bare=np.maximum(bare,(y<.008)*1.0)
lip=(np.abs(y-.6225)<.0035)*(z<-.475)*1.0; bare=np.maximum(bare,lip*.85)
lng=np.full(len(V),.55); lng+=.45*sm(-z,.16,.22)*sm(y,.62,.56)*sm(y,.30,.36); lng+=.5*sm(z,.34,.42); lng+=.35*sm(z,.17,.28)*(y>.22)*(z<.36)*sm(y,.24,.32)
lng*=1-.80*sm(-z,.36,.43)*(y>.58); lng*=1-.82*sm(.25-y,0,.06); lng*=1-bare; lng=np.clip(lng,.0,1.0); lng[(y>.70)&(z<-.36)]=.28
back=(y<.27)*(y>.10)*(z>.0)*(z<.30)*0; tan=np.maximum(sm(-np.linalg.norm(np.stack([x-.027,y-.681,z+.430],1),axis=1),-.013,-.008),0); tan=np.maximum(tan,(1-white)*sm(.30-y,0,.03)); tan=np.maximum(tan,(1-white)*sm(-z,.43,.46)*(y<.650))
HC=np.array([0,.635,-.365]); AX=HC-np.array([0,.49,-.22]); AL=np.linalg.norm(AX); AX/=AL
def warp(P): P=np.asarray(P,float); t=sm(((P-[0,.49,-.22])@AX)/AL,-.1,.95)*((P[...,1]>.3)*1.0); return P+t[...,None]*(np.array([0,-.040,.022])+.13*(P-HC))
V=warp(V); J2=warp(J); C=np.stack([white,bare,lng,tan],1).astype('f4')
blob=b''; info={'n':len(V),'t':len(T),'bones':[[b,int(p),[float(q) for q in j]] for b,p,j in zip(names,par,J2)],'eye':warp([[.0305,.6588,-.4512]])[0].tolist(),'mouth':warp([[0,.6185,-.505]])[0].tolist()}
for k,a in (('v',V.astype('f4')),('nrm',N.astype('f4')),('c',C),('bi',o.astype('i4')),('bw',w.astype('f4')),('idx',T.astype('i4'))): a=np.ascontiguousarray(a); info[k]=[len(blob),a.nbytes]; blob+=a.tobytes()
open(OUT+'dog.bin','wb').write(blob); json.dump(info,open(OUT+'dog.json','w')); print(len(V),'points',len(T),'triangles',len(blob)//1024,'KB')
