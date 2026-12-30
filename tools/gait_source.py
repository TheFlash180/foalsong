import numpy as np,json
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from PIL import Image,ImageDraw
out={};im=Image.new('RGB',(1600,1200),(20,22,28));D=ImageDraw.Draw(im)
for r,n in enumerate(['walk','trot','run']):
    d=np.load(n+'.npz');F=d['F'].astype(float);T=d['T']
    # to (side, up, fwd)
    if n=='run': F=np.stack([F[:,:,1],F[:,:,2],F[:,:,0]],2)      # faces +x
    else: F=np.stack([F[:,:,0],F[:,:,2],-F[:,:,1]],2)             # faces -y
    close=np.abs(F[0]-F[-1]).max();print(n,'closure',close,'step',np.abs(F[0]-F[1]).max())
    if close<np.abs(F[0]-F[1]).max()*.35: F=F[:-1]
    N=len(F);g=F[:,:,1].min();F[:,:,1]-=g;m=F.mean(0);lo=F[:,:,1].min(0)
    zf=m[:,2];fw=np.percentile(zf,50)
    sole=np.where(lo<.02*F[:,:,1].max())[0]
    side=np.median(m[sole,0]);
    # welded graph
    _,idx,inv=np.unique(np.round(F[0],3),axis=0,return_index=True,return_inverse=True);inv=inv.ravel();TT=inv[T];e=np.concatenate([TT[:,[0,1]],TT[:,[1,2]],TT[:,[2,0]]]);P0=F[0][idx];L=np.linalg.norm(P0[e[:,0]]-P0[e[:,1]],axis=1)
    G=coo_matrix((L,(e[:,0],e[:,1])),shape=(len(idx),)*2).tocsr()
    mid=(zf[sole].max()+zf[sole].min())/2
    front=m[sole,2]>mid
    # withers above the front feet
    zz=zf[sole][front].mean();H=F[:,(np.abs(zf-zz)<.05*F[:,:,1].max()),1].max(1).mean() ;print('H',H)
    legs={}
    for nm,(s,f) in {'FL':(1,1),'FR':(-1,1),'HL':(1,0),'HR':(-1,0)}.items():
        S=sole[(np.sign(m[sole,0]-side)==s*(1))&(front==bool(f))]
        dist=dijkstra(G,indices=np.unique(inv[S]),min_only=True)[inv]
        ref=int(np.argmin(F[:,S,1].mean(1)));toe=S[np.argsort(-F[ref,S,2])[:4]];heel=S[np.argsort(F[ref,S,2])[:4]]
        J={'toe':F[:,toe].mean(1),'heel':F[:,heel].mean(1)}
        for k,a in {'cor':.05,'fet':.115,'mid':.29 if f else .335}.items():
            R=np.where(np.abs(dist-a*H)<.012*H)[0];p=F[:,R];J[k]=(p.min(1)+p.max(1))/2 if False else p.mean(1)
        legs[nm]=J
    # body: back over the front feet, over the hind feet, poll and muzzle
    top=lambda z,w=.04:[i for i in np.where(np.abs(zf-z)<w*H)[0] if m[i,1]>.85*np.max(m[np.abs(zf-z)<w*H,1])]
    zh=zf[sole][~front].mean();wi=F[:,top(zz-.05*H),:].mean(1);cr=F[:,top(zh+.12*H),:].mean(1)
    he=np.argsort(-m[:,1])[:30];poll=F[:,he].mean(1);mz=np.argsort(-m[:,2])[:60];muz=F[:,mz].mean(1)
    def res(a):    # 32 even samples, few harmonics
        q=np.fft.rfft(a,axis=0)/len(a);h=min(6,len(q)-1);t=np.arange(32)/32
        return sum((np.real(q[k])[None]*np.cos(2*np.pi*k*t)[:,None]-np.imag(q[k])[None]*np.sin(2*np.pi*k*t)[:,None])*(1 if k==0 else 2) for k in range(h+1))
    o={'legs':{},'n':N}
    for nm,J in legs.items():
        base=zz if nm[0]=='F' else zh
        a=lambda p,q:np.unwrap(np.arctan2((J[p]-J[q])[:,2],-(J[p]-J[q])[:,1]))      # 0 hangs straight down, + forward
        hoof=(J['toe']+J['heel'])/2;pit=np.unwrap(np.arctan2((J['toe']-J['heel'])[:,1],(J['toe']-J['heel'])[:,2]))
        c=np.stack([(hoof[:,2]-base)/H,hoof[:,1]/H,pit,a('cor','fet'),a('fet','mid')],1);c=res(c);o['legs'][nm]=np.round(c,4).tolist()
        print(n,nm,'fwd',c[:,0].min().round(2),c[:,0].max().round(2),'lift',c[:,1].max().round(3),'ground',(c[:,1]<.012).mean().round(2),'land at',int(np.argmax(c[:,0])),'cannon',np.degrees([c[:,4].min(),c[:,4].max()]).round())
    B=np.stack([wi[:,1]/H,cr[:,1]/H,(poll[:,1])/H,(poll[:,2]-wi[:,2])/H,np.arctan2((muz-poll)[:,2],-(muz-poll)[:,1])],1);B=res(B);o['body']=np.round(B-B.mean(0),4).tolist();print('body amp',np.ptp(B,0).round(3))
    out[n]=o
    for i,(nm,J) in enumerate(legs.items()):
        for k,c in zip(['toe','cor','fet','mid'],['white','yellow','cyan','orange']):
            for p in J[k]: x=200+i*400+(p[2]-(zz if nm[0]=='F' else zh))/H*300;y=r*400+380-p[1]/H*600;D.ellipse([x-2,y-2,x+2,y+2],fill=c)
json.dump(out,open('gaits.json','w'));im.save('g.png')
