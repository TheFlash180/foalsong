#!/usr/bin/env python3
"""How people move: recordings of real people (CMU motion capture, free to use for anything) carried over to our skeleton. -> game/assets/rider/moves.bin, moves.json"""
import numpy as np, json, os, sys
from scipy.spatial.transform import Rotation as Q
from scipy.ndimage import gaussian_filter1d as gf
C='/opt/raw/cmu/x/cmu-mocap-master/data/'; O=os.path.join(os.path.dirname(__file__),'../game/assets/rider/')
P=json.load(open(O+'people.json')); raw=open(O+'people.bin','rb').read(); a=P['off']['V']; V=np.frombuffer(raw,'<f4',a[1],a[0]).reshape(-1,3)
N=[b['n'] for b in P['bones']]; PAR=[b['p'] for b in P['bones']]; J=np.array([V[b['c']:b['c']+8].mean(0) for b in P['bones']])
MAP={'pelvis':'Hips','spine_01':'LowerBack','spine_02':'Spine','spine_03':'Spine1','neck_01':'Neck1','head':'Head'}
for s,S in (('_l','Left'),('_r','Right')): MAP.update({'clavicle'+s:S+'Shoulder','upperarm'+s:S+'Arm','lowerarm'+s:S+'ForeArm','hand'+s:S+'Hand','thigh'+s:S+'UpLeg','calf'+s:S+'Leg','foot'+s:S+'Foot','ball'+s:S+'ToeBase'})
B=[n for n in N if n in MAP]
def bvh(p):
    L=open(p).read().split('\n'); names=[];off=[];par=[];ch=[];st=[];i=0;end=False
    while 'MOTION' not in L[i]:
        a=L[i].split()
        if a and a[0] in('ROOT','JOINT'): names.append(a[1]);par.append(st[-1] if st else -1);st.append(len(names)-1);end=False
        elif a and a[0]=='End': st.append(-9)
        elif a and a[0]=='OFFSET' and st[-1]!=-9: off.append([float(x) for x in a[1:]])
        elif a and a[0]=='CHANNELS': ch.append((int(a[1]),a[2:]))
        elif a and a[0]=='}': st.pop()
        i+=1
    n=int(L[i+1].split()[1]); M=np.array([[float(x) for x in l.split()] for l in L[i+3:i+3+n]]); off=np.array(off)
    G=[];X=[];k=0
    for j,(c,o) in enumerate(ch):
        pos=M[:,k:k+3] if c==6 else None; r=M[:,k+c-3:k+c]; k+=c; R=Q.from_euler('ZYX',r,degrees=True)
        if par[j]<0: G.append(R);X.append(pos)
        else: G.append(G[par[j]]*R); X.append(X[par[j]]+G[par[j]].apply(off[j]))
    rest=np.zeros((len(names),3)); 
    for j in range(len(names)): rest[j]=off[j]+(rest[par[j]] if par[j]>=0 else 0)
    return names,rest,G,np.stack(X,1)
Y=Q.from_euler('y',180,degrees=True)
def al(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);c=np.cross(a,b);s=np.linalg.norm(c); return Q.identity() if s<1e-6 else Q.from_rotvec(c/s*np.arctan2(s,a@b))
CH={'upperarm':('lowerarm','ForeArm'),'lowerarm':('hand','Hand'),'hand':('middle_01','HandIndex1'),'thigh':('calf','Leg'),'calf':('foot','Foot'),'foot':('ball','ToeBase')}
def carry(f):
    names,rest,G,X=bvh(C+'%03d/%s.bvh'%(int(f.split('_')[0]),f)); G=[g[1::4] for g in G]; X=X[1::4]; X=X*[-1,1,-1]; rest=rest*[-1,1,-1]; ix=names.index; g={}
    for n in B:
        R=Y*G[ix(MAP[n])]*Y.inv(); b=n[:-2]
        if b in CH and n[-2:] in('_l','_r'):
            s='Left' if n[-1]=='l' else 'Right'; d=rest[ix(s+CH[b][1])]-rest[ix(MAP[n])]; R=R*al(J[N.index(CH[b][0]+n[-2:])]-J[N.index(n)],d)
        elif b=='ball': R=g['foot'+n[-2:]]*(g0['foot'+n[-2:]].inv()*R if False else Q.identity())
        g[n]=R
    leg=np.linalg.norm(J[N.index('thigh_l')]-J[N.index('calf_l')])+np.linalg.norm(J[N.index('calf_l')]-J[N.index('foot_l')]); cl=np.linalg.norm(rest[ix('LeftUpLeg')]-rest[ix('LeftLeg')])+np.linalg.norm(rest[ix('LeftLeg')]-rest[ix('LeftFoot')]); k=leg/cl
    return g,X[:,ix('Hips')]*k
def pose(g,root):
    n=len(root); X={}; 
    for b in B:
        p=PAR[N.index(b)]; pn=N[p]; X[b]=root if b=='pelvis' else X[pn]+g[pn].apply(J[N.index(b)]-J[p])
    return X
def yaw(g): f=g['pelvis'].apply([0,0,-1.]); return np.unwrap(np.arctan2(-f[:,0],-f[:,2]))
def turn(g,root,ang):  # take a heading out
    R=Q.from_euler('y',-ang[:,None]); return {b:R*q for b,q in g.items()},R.apply(root)
def slerp(a,b,w): return a*Q.from_rotvec((a.inv()*b).as_rotvec()*w[:,None])
def level(g,root):
    X=pose(g,root); low=np.minimum(X['ball_l'][:,1]-J[N.index('ball_l'),1],X['ball_r'][:,1]-J[N.index('ball_r'),1]); low=np.minimum(low,np.minimum(X['foot_l'][:,1]-J[N.index('foot_l'),1],X['foot_r'][:,1]-J[N.index('foot_r'),1])); return low
def gait(f,lo,hi,n=32,speed=None):
    """one whole stride, closed into a ring; begins as the left foot lands"""
    g,root=carry(f); d=np.gradient(gf(root,8,axis=0),axis=0)*30; h=np.arctan2(-d[:,0],-d[:,2]); h=np.unwrap(h); m=len(root)//2; g,root=turn(g,root,np.full(len(root),np.median(h[m-15:m+15]))); X=pose(g,root)
    s=(X['foot_l']-X['foot_r'])[:,2]; s=gf(s,1.5); pk=[i for i in range(3,len(s)-3) if s[i]==s[i-3:i+4].min() and s[i]<-.15]; best=None
    F=np.concatenate([g[b].as_matrix().reshape(len(root),9) for b in B],1)
    for a in pk:
        for b in pk:
            if lo<=b-a<=hi:
                e=np.abs(F[a]-F[b]).mean()+.3*abs(np.linalg.norm(root[b,[0,2]]-root[a,[0,2]])/(b-a)*30-(speed or 0))*(speed is not None)
                if best is None or e<best[0]: best=(e,a,b)
    e,a,b=best; L=b-a; v=-(root[b,2]-root[a,2])/L*30; t=np.linspace(0,1,L+1); w=t-.5; out={}
    for k,q in g.items(): c=q[a:b+1]; e2=(c[-1].inv()*c[0]).as_rotvec(); out[k]=c*Q.from_rotvec(e2[None]*(w[:,None])*1.0)
    r=root[a:b+1].copy(); r[:,2]-=np.linspace(r[0,2],r[-1,2],L+1); r[:,0]-=r[:,0].mean(); r[:,2]-=r[:,2].mean(); r+=(r[0]-r[-1])[None]*w[:,None]; r[:,1]-=level(out,r).min()
    u=np.linspace(0,L,n+1)[:-1]; i=np.minimum(u.astype(int),L-1); fr=u-i; gg={k:slerp(q[i],q[i+1],fr) for k,q in out.items()}; rr=r[i]*(1-fr[:,None])+r[i+1]*fr[:,None]; print(f'{f} stride {L/30:.2f} s speed {v:.2f} m/s'); return gg,rr,{'loop':True,'time':L/30,'speed':v}
def mir(g,r):
    o={}
    for b in B: c=b[:-2]+('_r' if b[-1]=='l' else '_l') if b[-2:] in('_l','_r') else b; o[b]=Q.from_quat(g[c].as_quat()*[1,-1,-1,1])
    return o,r*[-1,1,1]
def half(f,lo,hi,n=32):
    """a sprint fills too little of the room for a whole stride: half of one, and its mirror image"""
    g,root=carry(f); d=root[-1]-root[0]; g,root=turn(g,root,np.full(len(root),np.arctan2(-d[0],-d[2]))); X=pose(g,root); s=gf((X['foot_l']-X['foot_r'])[:,2],1.2); L=[i for i in range(2,len(s)-2) if s[i]==s[i-2:i+3].min() and s[i]<-.2]; R=[i for i in range(2,len(s)-2) if s[i]==s[i-2:i+3].max() and s[i]>.2]; best=None; F=lambda g,i:np.concatenate([g[b][i].as_matrix().ravel() for b in B]); mg,mr=mir(g,root)
    for a,b,w in [(a,b,0) for a in L for b in R]+[(a,b,1) for a in R for b in L]:
        if lo<=b-a<=hi:
            e=np.abs(F(g,b)-F(mg,a)).mean()
            if best is None or e<best[0]: best=(e,a,b,w)
    e,a,b,w=best; h,hr=(g,root) if w==0 else (mg,mr); m,mm=(mg,mr) if w==0 else (g,root); T=b-a; v=-(root[b,2]-root[a,2])/T*30; u=np.linspace(0,1,n//2+1)[:-1]; i=(u*T).astype(int); fr=u*T-i; o={}
    base=np.linspace(root[a],root[b],T+1); x0=(root[a,0]+root[b,0])/2
    for q in B:
        c=h[q][a:b+1]; e2=(c[-1].inv()*m[q][a]).as_rotvec(); c=c*Q.from_rotvec(e2[None]*np.linspace(0,1,T+1)[:,None]); o[q]=slerp(c[i],c[i+1],fr)
    r=hr[a:b+1].copy(); r[:,2]-=np.linspace(r[0,2],r[-1,2],T+1); r[:,0]-=np.linspace(r[0,0],r[-1,0],T+1); r[:,1]+=(r[0,1]-r[-1,1])*np.linspace(0,1,T+1); r=r[i]*(1-fr[:,None])+r[i+1]*fr[:,None]; o2,r2=mir(o,r); o={q:Q.concatenate([o[q],o2[q]]) for q in B}; r=np.concatenate([r,r2]); r[:,1]-=level(o,r).min(); print(f'{f} half stride x2 {T/15:.2f} s speed {v:.2f} m/s'); return o,r,{'loop':True,'time':T/15,'speed':v}
def shot(f,a,b,loop=False,face=True,still=False):
    g,root=carry(f); b=min(b,len(root)); g={k:q[a:b] for k,q in g.items()}; root=root[a:b]; g,root=turn(g,root,np.full(len(root),yaw(g)[:10].mean() if not loop else np.median(yaw(g)))); 
    if still: root[:,[0,2]]-=gf(root[:,[0,2]],20,axis=0)
    root[:,[0,2]]-=root[0,[0,2]] if not loop else root[:,[0,2]].mean(0); lv=level(g,root); root[:,1]-=np.percentile(lv,10)
    if loop:
        m=min(20,len(root)//4); n=len(root)-m; w=.5-.5*np.cos(np.linspace(0,np.pi,m)); o={}
        for k,q in g.items(): h=q[:n].as_quat(); h[:m]=slerp(q[n:n+m],q[:m],w).as_quat(); o[k]=Q.from_quat(h)
        r=root[:n].copy(); r[:m]=root[n:n+m]*(1-w[:,None])+root[:m]*w[:,None]; g,root=o,r
    print(f'{f} {len(root)/30:.1f} s'); return g,root,{'loop':loop,'time':len(root)/30,'speed':0}
def mirror(c): return c
if __name__=='__main__':
    if len(sys.argv)>1:     # look at raw recordings: a strip of stick people
        import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
        fs=sys.argv[1:]; fig,ax=plt.subplots(len(fs),1,figsize=(24,2.1*len(fs)),squeeze=False)
        for q,f in zip(ax[:,0],fs):
            g,root=carry(f); g,root=turn(g,root,yaw(g)*0+np.median(yaw(g))); X=pose(g,root); T=len(root)
            for k,i in enumerate(np.linspace(0,T-1,28).astype(int)):
                for b in B:
                    p=N[PAR[N.index(b)]]
                    if p in X: x=np.array([X[p][i],X[b][i]]); q.plot(k*.8-(x[:,2]-root[i,2])+.0,x[:,1],color='crimson' if b[-1]=='l' else 'navy' if b[-1]=='r' else 'k',lw=1.4)
                q.text(k*.8,-.12,i,fontsize=6)
            q.set_aspect('equal'); q.set_ylim(-.15,1.8); q.set_xlim(-.6,22.4); q.set_title(f'{f} {T}',fontsize=8,loc='left',pad=1); q.axis('off')
        plt.tight_layout(pad=.2); plt.savefig('/tmp/claude-0/s/552699391003/scratchpad/m_'+fs[0]+'.png',dpi=80); sys.exit()
    M={'walk':gait('136_21',26,42),'stroll':gait('08_04',28,48) if os.path.exists(C+'008/08_04.bvh') else gait('07_01',26,42),'jog':gait('35_22',18,30),'run':half('09_01',7,14)}
    for l in open(os.path.join(os.path.dirname(__file__),'moves.txt')):
        a=l.split('#')[0].split()
        if a: M[a[0]]=shot(a[1],int(a[2]),int(a[3]),'loop' in a,still='still' in a)
    out={'bones':B,'clips':{}}; buf=b''
    for n,(g,r,i) in M.items():
        loc=np.stack([(g[b] if b=='pelvis' else g[N[PAR[N.index(b)]]].inv()*g[b]).as_quat() for b in B],1); 
        for t in range(1,len(loc)): loc[t]*=np.where((loc[t]*loc[t-1]).sum(-1)<0,-1,1)[:,None]
        r=r-[0,J[N.index('pelvis'),1],0]; i.update(at=len(buf),n=len(r)); buf+=np.concatenate([loc.reshape(len(r),-1),r],1).astype('<f4').tobytes(); out['clips'][n]=i
    open(O+'moves.bin','wb').write(buf); json.dump(out,open(O+'moves.json','w')); print(len(buf)//1024,'KB',list(M))
