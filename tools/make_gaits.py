#!/usr/bin/env python3
"""Real horses' steps (motion by Amitesh Nandan, CC BY, read out by tools/gait_source.py) made into clean tables: one fore leg and one hind leg per gait,
landing at 0, standing exactly on the ground and moving back at an even speed while they stand, so no hoof ever slides.
Each row: hoof forward (heights of the withers), hoof height, hoof pitch, pastern, cannon (radians, against how the leg stands)."""
import numpy as np, json, os
G=json.load(open('/opt/raw/work/gaits.json')); O=os.path.join(os.path.dirname(__file__),'../game/assets/horse/gaits.json'); N=64; out={}
def up(a): # 32 -> 64 even samples of a closed curve
    q=np.fft.rfft(a,axis=0); return np.fft.irfft(q,N,axis=0)*N/len(a)
def smooth(a,k):
    q=np.fft.rfft(a,axis=0); q[k+1:]=0; return np.fft.irfft(q,len(a),axis=0)
for g,name in (('walk','walk'),('trot','trot'),('run','gallop')):
    o={}
    for part in 'FH':
        ls=[]
        for s in 'LR':
            a=up(np.array(G[g]['legs'][part+s])); a[:,1]-=np.sort(a[:,1])[:4].mean(); thr=.028 if g!='run' else .045
            st=a[:,1]<thr
            # the longest run of standing samples, going round
            best=(0,0); 
            for i in range(N):
                k=0
                while k<N and st[(i+k)%N]: k+=1
                if k>best[1]: best=(i,k)
            i,k=best; b=np.roll(a,-i,axis=0); ls.append((b,k)); 
        k=int(round(np.mean([l[1] for l in ls]))); b=np.mean([l[0] for l in ls],0); k={'walk':39,'trot':28 if part=='F' else 27,'run':15}[g] if g!='x' else k
        f0,f1=b[0,0],b[k,0]; m=k//2
        for c in (2,3,4): b[:,c]-=b[m-2:m+3,c].mean()
        w=np.zeros(N); w[:k+1]=1; e=np.exp(-np.arange(N)/3.0); w[k+1:]=np.maximum(e[:N-k-1],e[:N-k-1][::-1]*1.0)
        lin=np.interp(np.arange(N),np.arange(k+1),np.linspace(f0,f1,k+1)); 
        t=np.arange(N); ext=np.where(t<=k,lin,np.where(t<k+6,f1+(t-k)*(f1-f0)/k,np.where(t>N-6,f0-(N-t)*(f1-f0)/k,0))); ww=np.where(t<=k,1,np.where(t<k+5,1-(t-k)/5,np.where(t>N-5,1-(N-t)/5,0))); b[:,0]=b[:,0]*(1-ww)+ext*ww
        h=np.maximum(b[:,1],0); h=np.where(t<=k,0,h*np.minimum(1,np.minimum((t-k)/6,(N-t)/6))); b[:,1]=h
        roll=np.where(t<=k,np.clip((t-(k-6))/6,0,1),1); b[:,2]*=roll      # flat until it rolls over the toe
        # one flowing line: the standing part stays as it is, the swing may give a little wherever the recording had a corner
        D=np.eye(N)*-1+np.roll(np.eye(N),1,1)*3-np.roll(np.eye(N),2,1)*3+np.roll(np.eye(N),3,1)
        for c,la in ((0,60),(1,60),(2,90),(3,90),(4,90)):
            hold=(t<=k) if c<2 else (t<=k-9) if c==2 else np.zeros(N,bool); away=np.minimum(np.abs(t-k),np.minimum(t,N-t)); wt=np.where(hold,3e5,np.where((t>k)&(away<4),.12,1.0)); b[:,c]=np.linalg.solve(np.diag(wt)+la*D.T@D,wt*b[:,c])
        b[:,1]=np.where(t<=k,0,np.maximum(b[:,1],0))
        o[part]=np.round(b,4).tolist(); o['duty'+part]=k/N; o['sweep'+part]=round(float(f0-f1),4); print(name,part,'duty',round(k/N,2),'fwd',round(f0,2),round(f1,2),'stride/H',round((f0-f1)/(k/N),2),'lift',h.max().round(3),'cannon',np.degrees([b[:,4].min(),b[:,4].max()]).round(),'past',np.degrees([b[:,3].min(),b[:,3].max()]).round(),'hoof',np.degrees([b[:,2].min(),b[:,2].max()]).round())
    B=up(np.array(G[g]['body'])); o['body']=np.round(B-B.mean(0),4).tolist(); out[name]=o
json.dump(out,open(O,'w'))
