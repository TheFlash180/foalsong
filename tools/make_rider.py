#!/usr/bin/env python3
"""The people: MakeHuman's base (CC0) with the sliders the game offers, and clothes and hair that follow any shape. -> game/assets/rider/people.bin, people.json, pictures
Everything stays in MakeHuman's own numbering, so a garment is three points of the body and a small step away from them; the game does that sum for whatever body was chosen."""
import numpy as np, json, os, gzip, glob, re, sys
from PIL import Image
M='/opt/raw/mhx/'; D=M+'mpfb/mpfb2-master/src/mpfb/data/'; O=os.path.join(os.path.dirname(__file__),'../game/assets/rider/'); os.makedirs(O,exist_ok=True)
def obj(p):
    v=[];vt=[];f=[];g=[];cur=''
    for l in open(p,errors='replace'):
        if l.startswith('v '): v.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('vt '): vt.append([float(x) for x in l.split()[1:3]])
        elif l.startswith('g '): cur=l.split()[1] if len(l.split())>1 else ''
        elif l.startswith('f '):
            c=[(int(q.split('/')[0])-1,int(q.split('/')[1])-1 if '/' in q and q.split('/')[1] else 0) for q in l.split()[1:]]; f.append(c); g.append(cur)
    return np.array(v),np.array(vt if vt else [[0,0]]),f,g
V,VT,F,FG=obj(D+'3dobjs/base.obj'); NV=len(V)
def tgt(n):
    d=np.zeros((NV,3)); t=gzip.open(D+'targets/'+n+'.target.gz','rt')
    for l in t:
        if l.startswith('#') or not l.strip(): continue
        a=l.split(); d[int(a[0])]=[float(x) for x in a[1:4]]
    return d
lr=lambda n:tgt(n.replace('/','/l-',1))+tgt(n.replace('/','/r-',1))
mac='macrodetails/'
base=tgt(mac+'caucasian-female-young')+tgt(mac+'universal-female-young-averagemuscle-averageweight')
base+=.35*tgt(mac+'proportions/female-young-averagemuscle-averageweight-idealproportions')
base+=.35*tgt('breast/female-young-averagemuscle-averageweight-mincup-averagefirmness')
# a friendly, open, young face to begin with
base+=.30*lr('eyes/eye-scale-incr')+.25*tgt('head/head-oval')+.20*lr('cheek/cheek-volume-incr')+.3*tgt('nose/nose-point-up')+.25*tgt('nose/nose-scale-vert-decr')+.2*tgt('mouth/mouth-angles-up')+.2*tgt('nose/nose-width2-decr')+.25*tgt('mouth/mouth-lowerlip-volume-incr')
base+=.42*(tgt(mac+'universal-female-young-averagemuscle-minweight')-tgt(mac+'universal-female-young-averagemuscle-averageweight'))   # slim, but healthy
A=V+base
fem=tgt(mac+'universal-female-young-averagemuscle-averageweight')+tgt(mac+'caucasian-female-young')
S={}
S['weight']=(tgt(mac+'universal-female-young-averagemuscle-maxweight')-tgt(mac+'universal-female-young-averagemuscle-averageweight'), tgt(mac+'universal-female-young-averagemuscle-minweight')-tgt(mac+'universal-female-young-averagemuscle-averageweight'))
S['muscle']=(tgt(mac+'universal-female-young-maxmuscle-averageweight')-tgt(mac+'universal-female-young-averagemuscle-averageweight'), tgt(mac+'universal-female-young-minmuscle-averageweight')-tgt(mac+'universal-female-young-averagemuscle-averageweight'))
S['african']=(tgt(mac+'african-female-young')-tgt(mac+'caucasian-female-young'),); S['asian']=(tgt(mac+'asian-female-young')-tgt(mac+'caucasian-female-young'),)
S['male']=(tgt(mac+'universal-male-young-averagemuscle-averageweight')+tgt(mac+'caucasian-male-young')-fem-.35*tgt('breast/female-young-averagemuscle-averageweight-mincup-averagefirmness'),)
S['old']=(tgt(mac+'universal-female-old-averagemuscle-averageweight')+tgt(mac+'caucasian-female-old')-fem,)
two=lambda a,b,k=1.0,l=False:((lr if l else tgt)(a)*k,(lr if l else tgt)(b)*k)
S['face_width']=two('head/head-scale-horiz-incr','head/head-scale-horiz-decr',.8); S['face_length']=two('head/head-scale-vert-incr','head/head-scale-vert-decr',.7); S['roundness']=two('head/head-fat-incr','head/head-fat-decr',.8)
S['eye_size']=two('eyes/eye-scale-incr','eyes/eye-scale-decr',.8,True); S['eye_tilt']=two('eyes/eye-corner2-up','eyes/eye-corner2-down',1,True); S['eye_apart']=two('eyes/eye-trans-out','eyes/eye-trans-in',.8,True)
S['brow_height']=two('eyebrows/eyebrows-trans-up','eyebrows/eyebrows-trans-down',.8); S['nose_width']=two('nose/nose-scale-horiz-incr','nose/nose-scale-horiz-decr',.9); S['nose_length']=two('nose/nose-scale-vert-incr','nose/nose-scale-vert-decr',.8); S['nose_tip']=two('nose/nose-point-up','nose/nose-point-down'); S['nose_bridge']=two('nose/nose-hump-incr','nose/nose-hump-decr')
S['cheekbones']=two('cheek/cheek-bones-incr','cheek/cheek-bones-decr',1,True); S['cheeks']=two('cheek/cheek-volume-incr','cheek/cheek-volume-decr',1,True)
S['mouth_width']=two('mouth/mouth-scale-horiz-incr','mouth/mouth-scale-horiz-decr',.9); S['lips']=(tgt('mouth/mouth-upperlip-volume-incr')+tgt('mouth/mouth-lowerlip-volume-incr')+.5*tgt('mouth/mouth-scale-vert-incr'),tgt('mouth/mouth-upperlip-volume-decr')+tgt('mouth/mouth-lowerlip-volume-decr')+.5*tgt('mouth/mouth-scale-vert-decr'))
S['chin']=two('chin/chin-height-incr','chin/chin-height-decr',.9); S['jaw']=two('chin/chin-width-incr','chin/chin-width-decr'); S['ears']=two('ears/ear-scale-incr','ears/ear-scale-decr',.8,True)
E='expression/units/caucasian/'; have=lambda n:os.path.exists(D+'targets/'+n+'.target.gz')
S['_blink']=(tgt(E+'eye-left-closure')+tgt(E+'eye-right-closure'),); S['_smile']=(tgt(E+'mouth-corner-puller')*.8+tgt(E+'mouth-elevation')*.15+(tgt(E+'eye-left-slit')+tgt(E+'eye-right-slit'))*.25,); S['_open']=(tgt(E+'mouth-open')*.55,); S['_brow']=(tgt(E+'eyebrows-left-up')+tgt(E+'eyebrows-right-up'),)
G=lambda p:np.stack([-p[...,0],p[...,1],-p[...,2]],-1)*.1      # to the game: metres, looking along -z
# ---------------------------------------------------------------- bones
R=json.load(open(D+'rigs/standard/rig.game_engine.json')); W=json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights']; VG=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json'))
order=[]; 
def add(n):
    if n in order: return
    if R[n]['parent']: add(R[n]['parent'])
    order.append(n)
for n in ['Root','pelvis','spine_01','spine_02','spine_03','neck_01','head']+list(R): add(n)
cube=lambda n:list(range(VG[n][0][0],VG[n][0][1]+1))
bones=[{'n':n,'p':order.index(R[n]['parent']) if R[n]['parent'] else -1,'c':cube(R[n]['head']['cube_name'])[0],'e':cube(R[n]['tail']['cube_name'])[0] if 'cube_name' in R[n].get('tail',{}) else -1} for n in order]
ww=np.zeros((NV,len(order))); 
for n,l in W.items():
    if n in order:
        for i,x in l: ww[i,order.index(n)]=x
ww[ww.sum(1)==0,0]=1; ww/=ww.sum(1)[:,None]
def top4(w): i=np.argsort(-w,1)[:,:4]; a=np.take_along_axis(w,i,1); return i,a/a.sum(1)[:,None]
# ---------------------------------------------------------------- pieces
def nrm(p,tri):
    n=np.zeros_like(p); f=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]]); 
    for k in range(3): np.add.at(n,tri[:,k],f)
    return n/(np.linalg.norm(n,axis=1)[:,None]+1e-12)
def split(faces):
    d={};vi=[];ti=[];tr=[]
    for c in faces:
        q=[]
        for a in c:
            if a not in d: d[a]=len(vi); vi.append(a[0]); ti.append(a[1])
            q.append(d[a])
        for k in range(1,len(q)-1): tr.append((q[0],q[k],q[k+1]))
    return np.array(vi),np.array(ti),np.array(tr)
def tangents(p,n,uv,tr):
    e1=p[tr[:,1]]-p[tr[:,0]];e2=p[tr[:,2]]-p[tr[:,0]];u1=uv[tr[:,1]]-uv[tr[:,0]];u2=uv[tr[:,2]]-uv[tr[:,0]];r=1/(u1[:,0]*u2[:,1]-u2[:,0]*u1[:,1]+1e-12)[:,None];ft=(e1*u2[:,1:2]-e2*u1[:,1:2])*r;fb=(e2*u1[:,0:1]-e1*u2[:,0:1])*r
    t=np.zeros_like(p);b=np.zeros_like(p)
    for k in range(3): np.add.at(t,tr[:,k],ft/(np.linalg.norm(ft,axis=1)[:,None]+1e-9)); np.add.at(b,tr[:,k],fb/(np.linalg.norm(fb,axis=1)[:,None]+1e-9))
    t-=n*(t*n).sum(1)[:,None]; t/=np.linalg.norm(t,axis=1)[:,None]+1e-9; return np.concatenate([t,-np.sign((np.cross(n,t)*b).sum(1))[:,None]],1)
buf=open(O+'people.bin','wb'); off={}; pieces={}; credits=[]
def put(k,a,t): off[k]=[buf.tell(),int(a.size)]; buf.write(np.ascontiguousarray(a).astype(t).tobytes())
put('V',G(A),'<f4')
for k,(l) in S.items():
    for j,d in enumerate(l):
        i=np.where(np.abs(d).max(1)>1e-4)[0]; put(f's_{k}_{j}i',i,'<i4'); put(f's_{k}_{j}d',G(d[i]),'<f4')
def piece(name,kind,pos,fit,w,faces,vt,hide=None,info={}):
    vi,ti,tr=split(faces); tr=tr[:,::1]; uv=vt[ti].copy(); uv[:,1]=1-uv[:,1]; n=nrm(pos,np.array([(vi[a],vi[b],vi[c]) for a,b,c in tr])); P=G(pos)[vi]; N=G(n)[vi]; N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
    put(name+'_vi',vi,'<i4'); put(name+'_uv',uv,'<f4'); put(name+'_n',N,'<f4'); put(name+'_t',tangents(P,N,uv,tr),'<f4'); put(name+'_ix',tr[:,::-1],'<i4'); bi,bw=top4(w); put(name+'_bi',bi[vi],'<i4'); put(name+'_bw',bw[vi],'<f4')
    if fit is not None: put(name+'_fi',fit[0],'<i4'); put(name+'_fw',fit[1],'<f4'); put(name+'_fo',G(fit[2]),'<f4')
    if hide is not None: put(name+'_hide',np.array(sorted(hide)),'<i4')
    pieces[name]={'kind':kind,'n':len(pos),'fit':fit is not None,'hide':hide is not None,**info}; print(f'{name:16s} {kind:8s} points {len(vi):6d} faces {len(tr):6d}')
body=[f for f,g in zip(F,FG) if g=='body']; piece('body','body',A,None,ww,body,VT)
def clothes(path): return glob.glob(M+'*/*/'+path+'/*.mhclo')[0]
def garment(name,kind,folder,info={},pick=None,who=None):
    p=clothes(folder); t=open(p,errors='replace').read(); lic=re.search(r'license:?\s*(.*)',t,re.I).group(1).strip(); 
    if 'AGPL' in lic: sys.exit(folder+': not a free licence')
    au=re.search(r'author:?\s*(.*)',t,re.I); credits.append((name,folder,au.group(1).strip() if au else 'MakeHuman team',lic if 'CC0' in lic or 'CC-0' in lic or 'CC' in lic.upper()[:4] else 'CC0')); 
    fi=[];fw=[];fo=[];sc=[1,1,1];mode='';hide=set(); of=None
    for l in t.splitlines():
        a=l.split()
        if not a or a[0].startswith('#'): continue
        if a[0]=='obj_file': of=a[1]
        elif a[0] in('x_scale','y_scale','z_scale'): i='xyz'.index(a[0][0]); sc[i]=abs(A[int(a[1]),i]-A[int(a[2]),i])/float(a[3])
        elif a[0]=='verts': mode='v'
        elif a[0]=='delete_verts': mode='d'
        elif mode=='v' and re.match(r'^-?\d',a[0]):
            if len(a)>=9: fi.append([int(x) for x in a[:3]]); fw.append([float(x) for x in a[3:6]]); fo.append([float(x) for x in a[6:9]])
            else: fi.append([int(a[0])]*3); fw.append([1,0,0]); fo.append([0,0,0])
        elif mode=='d':
            q=l.replace('-',' - ').split(); i=0
            while i<len(q):
                if i+2<len(q) and q[i+1]=='-': hide.update(range(int(q[i]),int(q[i+2])+1)); i+=3
                elif q[i].isdigit(): hide.add(int(q[i])); i+=1
                else: i+=1
        elif a[0] in('weights','bone'): mode=''
    fi=np.array(fi);fw=np.array(fw);fo=np.array(fo)*sc; pos=(A[fi]*fw[:,:,None]).sum(1)+fo; w=(ww[fi]*fw[:,:,None]).sum(1); w=np.maximum(w,0); w/=w.sum(1)[:,None]+1e-9
    _,vt,f,_=obj(os.path.dirname(p)+'/'+of)
    if pick is not None: f=pick(pos,f,vt)
    piece(name,kind,pos,(fi,fw,fo),w,f,vt,hide or None,info); return os.path.dirname(p),pos,f,vt
def tex(src,out,size=1024,mode='RGB',fn=None):
    im=Image.open(src).convert(mode); im=im.resize((size,int(size*im.height/im.width)),Image.LANCZOS); a=np.asarray(im).astype(float)/255
    if fn: a=fn(a)
    Image.fromarray((np.clip(a,0,1)*255).astype('u1')).save(O+out+'.webp',quality=90,method=5)
# a picture that can be dyed: its own colour is taken out, light and shade stay
def grey(target=.62):
    def f(a):
        al=a[...,3:] if a.shape[2]==4 else None; l=(a[...,:3]@[.3,.55,.15]); m=np.median(l[(al[...,0]>.5) if al is not None else slice(None)]); g=np.clip(l/max(m,.02)*target,0,1) if m>.12 else np.clip(target+(l-m)*2.2,0,1); g=np.repeat(g[...,None],3,2); return g if al is None else np.concatenate([g,al],2)
    return f
if __name__=='__main__':
    for n,f,s in [('braid','braid01','braid01_diffuse.png'),('ponytail','ponytail01','ponytail01_diffuse.png'),('long','long01','long01_diffuse.png'),('bob','bob01','bob01_diffuse.png'),('fringe','toigo_blunt_bob_with_bangs','AuburnHair.png'),('wavy','elvs_wavy_bob','black.png'),('afro','afro01','afro_diffuse.png'),('waves','elvs_daisy_hair','daisyhair1.png'),('short','short02','short02_diffuse.png')]:
        d=garment(n,'hair',f)[0]; tex(d+'/'+s,'hair_'+n,1024,'RGBA',grey(.55))
    for n,f,k,s,nm,dye in [('tshirt','toigo_basic_tucked_t-shirt','top','T-shirt_basic.png',None,1),('polo','namuhekam_male_polo_shirt','top','Polo_Base_Color.png',None,1),('sweater','toigo_fisherman_sweater','top','shirt-knit.png','shirt-knit-NORM.png',1),('knit','mindfront_knitted_sweater_01','top','Knitted_Sweater_01.png','Knitted_Sweater_01_NRM.png',1),('lusekofta','mindfront_lusekofta','top','F_Lusekofta.png','F_Lusekofta_NRM.png',0),('hoodie','elvs_hooded_sweat_jacket1','top','hoodietex1.png','normalshoodie.png',1),('shirt','elvs_male_shirt_untucked_bd1','top','shirttietex1.png',None,1),('blouse','punkduck_lace_up_blouse','top','lace_up_blouse.png','lace_up_blouse_norm.png',1),('dungarees','male_worksuit01','full','male_worksuit01_diffuse.png','male_worksuit01_normal.png',0),
        ('jeans','punkduck_female_tight_jeans','bottom','tightjeans.png','tightjeans_normals.png',0),('breeches','elvs_disco_pants_skinny','bottom','panttex1.png','normals.png',1),('bootcut','elvs_jeans_bootcut','bottom','jeanstex1.png',None,0),('tallboots','culturalibre_heroine_boots_3','boots',None,None,1),('ankleboots','toigo_ankle_boots_male','boots','BootsAnkleM.png','BootsAnkle-norm.png',1),('trainers','shoes06','boots','shoes06_diffuse.png',None,0),('gloves','toigo_gloves_short','gloves','Gloves03UV.png',None,1),('fedora','fedora01','hat','fedora_diffuse.png','fedora_normal.png',1)]:
        d=garment(n,k,f,{'dye':dye,'nm':nm is not None,'tex':s is not None})[0]
        if s: tex(d+'/'+s,'wear_'+n,1024,'RGB',grey(.62) if dye else None)
        if nm: tex(d+'/'+nm,'wear_'+n+'_n',1024)
    garment('lashes','lashes','eyelashes02'); tex(M+'makehuman_system_assets_cc0/eyelashes/eyelashes02/eyelashes02.png','lashes',256,'RGBA')
    garment('brows','brows','eyebrow006'); tex(M+'makehuman_system_assets_cc0/eyebrows/eyebrow006/eyebrow006.png','brows',512,'RGBA',grey(.5)); garment('teeth','teeth','teeth_base'); tex(M+'makehuman_system_assets_cc0/teeth/teeth_base/teeth.png','teeth',512)
    lidless=lambda pos,f,vt:(lambda T:[q for q in f if np.mean([T[min(255,int((1-vt[a[1]][1])*256)%256),min(255,int(vt[a[1]][0]*256)%256),3] for a in q])>128])(np.asarray(Image.open(M+'makehuman_system_assets_cc0/eyes/materials/brown_eye.png').convert('RGBA').resize((256,256))))
    garment('eyes','eyes','high-poly',{},lidless)
    # the show jacket: a trouser suit without its trousers
    def upper(pos,f,vt):
        import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
        e=np.array([(q[a][0],q[(a+1)%len(q)][0]) for q in f for a in range(len(q))]); n=len(pos); c=cc(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(n,n)),False)[1]; knee=A[cube('joint-l-knee'),1].mean(); bad={k for k in np.unique(c) if pos[c==k,1].min()<knee+.3}; print('suit parts',{int(k):(pos[c==k,1].min().round(1),pos[c==k,1].max().round(1),int((c==k).sum())) for k in np.unique(c)}); return [q for q in f if c[q[0][0]] not in bad]
    d=garment('jacket','top','toigo_female_suit_2',{'dye':1,'nm':True,'tex':True},upper)[0]; tex(d+'/Fsuit2.png','wear_jacket',1024,'RGB',grey(.62)); tex(d+'/Fsuit2-norm.png','wear_jacket_n',1024)
    # skins, light to dark
    sk={'fair':M+'skins01_cc0/skins/toigo_light_skin_female_ginger/','freckles':M+'skins01_cc0/skins/toigo_light_skin_female_freckles/','bronze':M+'skins01_cc0/skins/toigo_light_skin_female_bronze/','natural':M+'makehuman_system_assets_cc0/skins/young_caucasian_female/','east':M+'makehuman_system_assets_cc0/skins/young_asian_female/','deep':M+'makehuman_system_assets_cc0/skins/young_african_female/','older':M+'makehuman_system_assets_cc0/skins/old_caucasian_female/','man':M+'makehuman_system_assets_cc0/skins/young_caucasian_male/','man_deep':M+'makehuman_system_assets_cc0/skins/young_african_male/','man_old':M+'makehuman_system_assets_cc0/skins/old_caucasian_male/'}
    for k,p in sk.items(): q=[x for x in glob.glob(p+'*.png') if 'diff' in x.lower()] or glob.glob(p+'*.png'); print(k,os.path.basename(q[0]),Image.open(q[0]).size); tex(q[0],'skin_'+k,2048)
    json.dump({'bones':bones,'off':off,'pieces':pieces,'shapes':{k:len(v) for k,v in S.items()},'credits':credits},open(O+'people.json','w')); buf.close(); print(os.path.getsize(O+'people.bin')//1024,'KB',G(A[:13380]).min(0),G(A[:13380]).max(0))
