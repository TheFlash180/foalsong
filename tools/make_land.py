#!/usr/bin/env python3
"""The land about Larkmead: heights, what covers the ground, and where everything lies. -> game/assets/world/{height.bin,cover.bin,land.json}
One number each side of the map is 1537.5 m; x runs east, z south, the farmyard is at 0,0. All water lies at one level."""
import numpy as np, json, os
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt
from scipy.interpolate import splprep, splev
from PIL import Image
O=os.path.join(os.path.dirname(__file__),'../game/assets/world/'); N=1025; ST=1.5; H=(N-1)*ST/2; WATER=4.0
ax=np.arange(N)*ST-H; X,Z=np.meshgrid(ax,ax)
sm=lambda x,a,b:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def noise(cells,seed):
    r=np.random.default_rng(seed); g=r.standard_normal((cells+3,cells+3)); from scipy.ndimage import zoom, map_coordinates
    u=(np.arange(N)/(N-1))*cells+1; U,V=np.meshgrid(u,u); return map_coordinates(g,[V,U],order=3,mode='nearest')
def spline(p,step=3.0,closed=False):
    p=np.array(p,float); p=np.vstack([p,p[:1]]) if closed else p; t,_=splprep(p.T,s=0,k=min(3,len(p)-1),per=closed); u=np.linspace(0,1,4000); q=np.array(splev(u,t)).T; d=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]); n=int(d[-1]/step); s=np.linspace(0,d[-1],n+1); return np.stack([np.interp(s,d,q[:,0]),np.interp(s,d,q[:,1])],1)
def dist(line,closed=False):
    m=np.ones((N,N),bool); q=line
    for k in (0,.33,.66): r=np.roll(q,-1,0) if closed else np.vstack([q[1:],q[-1:]]); c=q*(1-k)+r*k; i=np.round((c+H)/ST).astype(int).clip(0,N-1); m[i[:,1],i[:,0]]=False
    return edt(m)*ST
def rect(cx,cz,w,d,a=0):
    c,s=np.cos(np.radians(a)),np.sin(np.radians(a)); x=(X-cx)*c+(Z-cz)*s; z=-(X-cx)*s+(Z-cz)*c; ax_,az_=np.abs(x)-w/2,np.abs(z)-d/2; return np.hypot(np.maximum(ax_,0),np.maximum(az_,0))+np.minimum(np.maximum(ax_,az_),0)
def oval(cx,cz,half,r): return np.hypot(np.maximum(np.abs(X-cx)-half,0),Z-cz)-r
# ---------------------------------------------------------------- where things are
P={'river':[(-640,-790),(-500,-560),(-320,-400),(-245,-200),(-222,-60),(-215,60),(-185,190),(-120,300),(-30,430),(60,520)],
 'drive':[(-6,20),(-10,60),(-12,120),(-20,216)],
 'road':[(-790,250),(-560,236),(-360,238),(-185,222),(-20,216),(160,206),(300,214),(520,170),(790,140)],
 'show_road':[(300,214),(330,110),(322,20),(330,-70)],
 'stud_road':[(160,206),(210,270),(262,318)],
 'race_road':[(-360,238),(-380,290),(-378,322)],
 'forest_ride':[(-4,-24),(-40,-110),(-70,-200),(-60,-300),(-130,-420),(-60,-560),(90,-600),(200,-500),(180,-360),(90,-260),(40,-150),(26,-50)],
 'river_path':[(-34,36),(-110,96),(-176,80),(-190,-20),(-196,-90),(-262,-96),(-300,-170),(-420,-190),(-560,-90),(-600,60),(-540,190),(-420,236)],
 'lake_path':[(262,318),(300,420),(290,500),(240,470),(150,410),(60,360),(-20,300),(-20,216)],
 'glade_path':[(-130,-420),(-210,-470),(-280,-520),(-330,-560)],
 'east_path':[(330,-70),(250,-120),(160,-130),(90,-90),(40,-30)]}
L={k:spline(v) for k,v in P.items()}
VEN={'yard':[0,0,92,84,8.6],'show':[420,-150,300,210,11.5],'stud':[300,345,120,90,14.0],'race':[-380,400,440,190,9.2],'glade':[-330,-560,60,60,22.0]}
LAKE=[(130,610,150,95),(230,640,110,80),(40,590,80,60)]; POND=(-96,-66,19,13)
# ---------------------------------------------------------------- heights
h=11+noise(5,3)*6.5+noise(11,4)*3.4+noise(26,5)*1.1+noise(70,6)*.28
edge=np.maximum(np.abs(X),np.abs(Z)); far=np.hypot(X*.95,Z*.95); h+=sm(far,430,800)*(34+noise(7,7)*20)+sm(-Z,250,640)*13
low=sm(np.hypot(X-10,Z-10),420,130); h=h*(1-low*.75)+9.5*low*.75
rd=dist(L['river']); wid=9.5+noise(18,9)*2.0
val=sm(rd,120,14); h=h*(1-val*.80)+(6.6)*val*.80
lk=np.min([np.hypot((X-a)/c,(Z-b)/d) for a,b,c,d in LAKE],0)+noise(20,10)*.045; pd=np.hypot((X-POND[0])/POND[2],(Z-POND[1])/POND[3])+noise(60,12)*.05
h=h*(1-sm(lk,2.2,1.15))+6.2*sm(lk,2.2,1.15)
flat=np.zeros((N,N))
for k,(cx,cz,w,d,y) in VEN.items(): f=sm(rect(cx,cz,w,d),46 if k!='glade' else 60,0); h=h*(1-f)+y*f; flat=np.maximum(flat,f)
# fields about the yard lie gently
f=sm(rect(20,60,330,300),80,0)*.72; h=h*(1-f)+(8.6+noise(9,14)*1.1)*f; f=sm(rect(0,0,92,84),30,0); h=h*(1-f)+8.6*f
f=sm(rect(42,66,84,58),22,0); h=h*(1-f)+8.6*f      # the riding arena
# roads and rides are cut smooth into the slope
hs=gf(h,9); 
RW={'drive':3.0,'road':3.6,'show_road':3.2,'stud_road':3.0,'race_road':3.0,'forest_ride':2.3,'river_path':1.7,'lake_path':1.7,'glade_path':1.0,'east_path':1.7}
D={k:dist(L[k]) for k in RW}
for k,w in RW.items(): f=sm(D[k],w+9,w+1)*(1-flat); h=h*(1-f)+hs*f
h=np.maximum(h,WATER+1.6+.4*noise(30,16))
ford=[(-222,-93),(-206,-93)]; fd=np.hypot(X+228,Z+94)
bank=sm(rd,wid+13,wid); bed=WATER-1.5-.5*noise(60,15); fk=sm(fd,26,9); bed=bed*(1-fk)+(WATER-.34)*fk
h=h*(1-bank)+np.minimum(h,WATER+.7)*bank; inn=sm(rd,wid+2.5,wid-4.5); h=h*(1-inn)+bed*inn
b=sm(lk,1.35,1.02); h=h*(1-b)+np.minimum(h,WATER+.9)*b; b=sm(lk,1.06,.55); h=h*(1-b)+(WATER-3.4)*b
b=sm(pd,1.7,1.05); h=h*(1-b)+np.minimum(h,WATER+3.2-2.4*b)*b; b=sm(pd,1.15,.6); h=h*(1-b)+(WATER-1.3)*b
h=gf(h,.8)
# ---------------------------------------------------------------- cover: r trodden earth, g sand, b wood, a mown
bare=np.zeros((N,N)); 
for k,w in RW.items(): e=noise(200,30)*.35; bare=np.maximum(bare,sm(D[k]+e,w+.9,w-.5)*(1.0 if w>2.2 else .85))
yard=sm(rect(6,-2,58,50)+noise(60,31)*1.6,2.5,-1.5); yard*=sm(np.hypot(X+10,Z-15),4.3,5.1); yard*=1-sm(rect(20,-2.0,27,2.6),.5,-.3); bare=np.maximum(bare,yard*.95); 
for a in ((58,-32,5,7),(58,22,6,6),(-60,34,6,5),(300,345,56,40),(330,-70,40,26),(-378,330,60,14)): bare=np.maximum(bare,sm(rect(*a)+noise(80,32)*1.2,2,-1)*.9)
sand=np.zeros((N,N)); SAND=[(42,66,62,38),(420,-180,94,64),(338,-160,52,40),(505,-140,24,64),(420,-82,84,48)]
for a in SAND: sand=np.maximum(sand,sm(rect(*a),.6,-.4))
sand=np.maximum(sand,sm(np.hypot(X-100,Z-62),9.6,8.8)); beach=sm(lk+noise(40,33)*.03,1.24,1.10)*sm(Z,480,520)*sm(np.abs(X-150),170,120); sand=np.maximum(sand,beach); sand=np.maximum(sand,sm(rd,wid+3.0,wid)*.75); sand=np.maximum(sand,sm(pd,1.3,1.12)*.4)
race=np.abs(oval(-380,400,125,70)); trk=sm(race,13.5,12.0); kept=trk*1.0
kept=np.maximum(kept,sm(rect(420,-150,290,200),6,-4)*.8); kept=np.maximum(kept,sm(rect(-42,-24,46,44),4,-3)*.85); kept=np.maximum(kept,sm(rect(300,345,130,100),6,-4)*.6); kept=np.maximum(kept,sm(rect(-380,320,130,34),5,-3)*.8); kept=np.maximum(kept,sm(D['road'],9,5)*.5)
for a in ((96,-34,74,64),(100,140,96,74),(-116,30,60,60)): kept=np.maximum(kept,sm(rect(*a),2,-2)*.45)
wn=noise(14,40)*.55+noise(34,41)*.35; wood=sm(wn+sm(-Z,170,330)*1.5+sm(far,560,760)*.9-.55-low*2.2,-.1,.45)
clr=np.minimum.reduce([D[k]-RW[k] for k in RW]+[rd-wid-3]); wood*=sm(clr,1.0,6.0)
for k,(cx,cz,w,d,y) in VEN.items(): wood*=sm(rect(cx,cz,w,d),4,26 if k!='glade' else 14)
for a in ((96,-34,74,64),(100,140,96,74),(-116,30,60,60),(42,66,80,54),(-42,-24,50,50),(-80,120,60,56)): wood*=sm(rect(*a),2,14)
wood*=sm(lk,1.15,1.35)*sm(pd,1.4,2.0)*(1-beach); wood*=sm(h,WATER+.8,WATER+2.0)
kept*=1-bare; 
cov=np.stack([bare,sand,wood,kept],-1).clip(0,1); (cov*255+.5).astype('u1').tofile(O+'cover.bin')
lo,hi=float(h.min()),float(h.max()); h.astype('<f4').tofile(O+'height.bin')
rt=lambda a:np.round(a,1).tolist(); json.dump({'size':N,'step':ST,'low':lo,'high':hi,'water':WATER,'lines':{k:rt(v) for k,v in L.items()},'width':RW,'venues':VEN,'sand':SAND,'lake':LAKE,'pond':POND},open(O+'land.json','w'))
# a look at it
g=np.gradient(gf(h,1),ST); sh=np.clip(.75+(g[1]*-.7+g[0]*-.7)*1.4,.3,1.3)[...,None]; c=np.array([.42,.55,.22])*np.ones((N,N,1)); 
for w_,co in((wood,(.13,.27,.10)),(kept,(.40,.66,.24)),(bare,(.55,.42,.28)),(sand,(.86,.76,.55)),((h<WATER)*1.0,(.22,.42,.55))): c=c*(1-w_[...,None])+np.array(co)*w_[...,None]
Image.fromarray((np.clip(c*sh,0,1)*255).astype('u1')).save('/tmp/claude-0/s/552699391003/scratchpad/land.png'); print('low',lo,'high',hi,'yard',h[N//2,N//2],'wood',wood.mean())
