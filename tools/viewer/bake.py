"""python3 bake.py <folder with the .fbx> <out folder>: model.js (V's model) and clips.js (every take, retargeted onto it; the others as skeletons)"""
import sys,os,glob,json,base64; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','model')); A=sys.argv[1:]; sys.argv=['x']
import body,numpy as np
from fbxanim import Fbx
SRC,OUT=A; os.makedirs(OUT,exist_ok=True); b64=lambda a:base64.b64encode(a.tobytes()).decode()
def quat(R):                                             # (...,3,3) columns -> x y z w
    m=R; t=np.stack([1+m[...,0,0]-m[...,1,1]-m[...,2,2],1-m[...,0,0]+m[...,1,1]-m[...,2,2],1-m[...,0,0]-m[...,1,1]+m[...,2,2],1+m[...,0,0]+m[...,1,1]+m[...,2,2]],-1); k=t.argmax(-1)
    c=np.stack([np.stack([t[...,0],m[...,0,1]+m[...,1,0],m[...,0,2]+m[...,2,0],m[...,2,1]-m[...,1,2]],-1),np.stack([m[...,0,1]+m[...,1,0],t[...,1],m[...,1,2]+m[...,2,1],m[...,0,2]-m[...,2,0]],-1),
        np.stack([m[...,0,2]+m[...,2,0],m[...,1,2]+m[...,2,1],t[...,2],m[...,1,0]-m[...,0,1]],-1),np.stack([m[...,2,1]-m[...,1,2],m[...,0,2]-m[...,2,0],m[...,1,0]-m[...,0,1],t[...,3]],-1)],-2)
    q=np.take_along_axis(c,k[...,None,None],-2)[...,0,:]; return q/np.linalg.norm(q,axis=-1,keepdims=True)
def pure(M): u,_,v=np.linalg.svd(M); d=np.sign(np.linalg.det(u@v)); u=u.copy(); u[...,:,2]*=d[...,None]; return u@v
# ---- V: one skeleton for body, head, hair
MS=body.models(); names=[]; par=[]; bind={}
for m in MS[:3]:
    G=[]
    for k,n in enumerate(m['names']):
        L=m['local'][k]; G.append(L@G[m['par'][k]] if m['par'][k]>=0 else L)
        if n not in bind: bind[n]=G[k].T; names.append(n); par.append(names.index(m['names'][m['par'][k]]) if m['par'][k]>=0 else -1)
assert all(p<i for i,p in enumerate(par))
meshes=[]
for k,m in enumerate(MS[:3]):
    c,g=body.colours(m,k); 
    if k==0: c[:]=(52,50,58); c[g>0]=(205,172,150)
    if k==2: c[:]=(34,32,36)
    top=np.argsort(-m['bw'],axis=1)[:,:4]; w=np.take_along_axis(m['bw'],top,1).astype(float); i=np.take_along_axis(m['bi'],top,1); w/=np.maximum(w.sum(1,keepdims=True),1e-9)
    re=np.array([names.index(n) for n in m['names']]); meshes.append(dict(pos=b64(m['pos'].astype('<f4')),tri=b64(m['tri'].astype('<u4')),col=b64(c.astype('u1')),bi=b64(re[i].astype('<u2')),bw=b64((w*65535).round().astype('<u2'))))
cane=dict(pos=b64(MS[3]['pos'].astype('<f4')),tri=b64(MS[3]['tri'].astype('<u4')))
def local(G): return [np.linalg.inv(G[names[p]])@G[n] if p>=0 else G[n] for n,p in zip(names,par)]
LB=local(bind); json.dump  # rest
open(OUT+'/model.js','w').write('window.MODEL='+json.dumps(dict(names=names,par=par,lt=[[round(float(x),6) for x in L[:3,3]] for L in LB],lq=[[round(float(x),6) for x in quat(pure(L[:3,:3]))] for L in LB],meshes=meshes,cane=cane))+';')
# ---- the retarget: each bone turns as the clip's does from its rest; both rests are laid over each other by two directions of the limb
REST=Fbx(SRC+'/A - Pose V.fbx').world()[1]; P=lambda n:REST[n][0,:3,3]; B=lambda n:bind[n][:3,3]; U=lambda v:v/np.linalg.norm(v)
def frame(a,s): a=U(a); s=U(s-a*(a@s)); return np.stack([a,s,np.cross(a,s)],1)
MAP={}                                                   # V's bone -> (clip's bone, turn between the rests)
for n,f in (('Hip','Bip001 Pelvis'),('Waist','Bip001 Spine'),('Stomach','Bip001 Spine1'),('Chest','Bip001 Spine2'),('Neck','Bip001 Neck'),('Head','Bip001 Head')): MAP[n]=(f,np.eye(3))
for s,o in (('L','Bip001 L '),('R','Bip001 R ')):
    v=lambda n:B(s+'_'+n); c=lambda n:P(o+n); side=lambda a,b,k:np.cross(a,b)
    MAP[s+'_Shoulder']=(o+'Clavicle',frame(c('UpperArm')-c('Clavicle'),np.array([0,0,1.]))@frame(v('UpperArm')-v('Shoulder'),np.array([0,0,1.])).T)
    for n,f,(x0,x1),(y0,y1) in (('UpperArm','UpperArm',('UpperArm','Forearm'),('UpperArm','Forearm')),('Forearm','Forearm',('Forearm','Hand'),('Forearm','Hand'))):
        MAP[s+'_'+n]=(o+f,frame(c(y1)-c(y0),np.cross(c('Forearm')-c('UpperArm'),c('Hand')-c('Forearm')))@frame(v(x1)-v(x0),np.cross(v('Forearm')-v('UpperArm'),v('Hand')-v('Forearm'))).T)
    hf=frame(c('Finger2')-c('Hand'),c('Finger1')-c('Finger4')); hv=frame(v('MiddleF1')-v('Hand'),v('IndexF1')-v('PinkyF1')); MAP[s+'_Hand']=(o+'Hand',hf@hv.T)
    for k,n in enumerate(('Thumb','IndexF','MiddleF','RingF','PinkyF')):
        src=['Finger%d'%k,'Finger%d1'%k,'Finger%d2'%k]; dst=[n+str(i) for i in (1,2,3)]
        for i in range(3): a=min(i,1); MAP[s+'_'+dst[i]]=(o+src[i],frame(c(src[a+1])-c(src[a]),hf[:,2] if k==0 else hf[:,1])@frame(v(dst[a+1])-v(dst[a]),hv[:,2] if k==0 else hv[:,1]).T)
    fwd=lambda t,f:U((t-f)*[1,0,1])
    for n,f,x,y in (('Thigh','Thigh',('Thigh','Shin'),('Thigh','Calf')),('Shin','Calf',('Shin','Foot'),('Calf','Foot'))): MAP[s+'_'+n]=(o+f,frame(c(y[1])-c(y[0]),fwd(c('Toe0'),c('Foot')))@frame(v(x[1])-v(x[0]),fwd(v('Toe'),v('Foot'))).T)
    MAP[s+'_Foot']=(o+'Foot',frame(fwd(c('Toe0'),c('Foot')),np.array([0,1.,0]))@frame(fwd(v('Toe'),v('Foot')),np.array([0,1.,0])).T); MAP[s+'_Toe']=(o+'Toe0',MAP[s+'_Foot'][1])
leg=lambda q,a,b,c:np.linalg.norm(q(b)-q(a))+np.linalg.norm(q(c)-q(b)); SCALE=leg(B,'L_Thigh','L_Shin','L_Foot')/leg(P,'Bip001 L Thigh','Bip001 L Calf','Bip001 L Foot'); print('scale',SCALE)
DRIVEN=[n for n in names if n in MAP]; R0={n:pure(REST[MAP[n][0]][0,:3,:3]) for n in DRIVEN}; Lq={n:pure(L[:3,:3]) for n,L in zip(names,LB)}
HIP=(B('L_Thigh')+B('R_Thigh'))/2; hipF=(P('Bip001 L Thigh')+P('Bip001 R Thigh'))/2; ANKLE=B('L_Foot')[1]-P('Bip001 L Foot')[1]*SCALE
def retarget(W):
    n=len(W['root']); G={}; out=[]
    for nm,p,L in zip(names,par,LB):
        up=G[names[p]] if p>=0 else np.tile(np.eye(3),(n,1,1))
        if nm in MAP: f,al=MAP[nm]; G[nm]=pure(W[f][:,:3,:3])@R0[nm].T@al@pure(bind[nm][:3,:3]); out.append(quat(np.swapaxes(up,1,2)@G[nm]))
        else: G[nm]=up@Lq[nm]
    mid=(W['Bip001 L Thigh'][:,:3,3]+W['Bip001 R Thigh'][:,:3,3])/2*SCALE+[0,ANKLE,0]
    hip=mid-np.einsum('nij,j->ni',G['Hip'],bind['Hip'][:3,:3].T@(HIP-B('Hip')))
    return hip,np.stack(out,1),G
def track(M,Rx): return np.concatenate([M[:,:3,3]*SCALE+[0,ANKLE,0],quat(pure(M[:,:3,:3])@Rx)],1)
CANE=np.array([[0,0,1.],[0,1,0],[-1,0,0]])               # the cane lies along the z of its own model, along the x of the clip's bone
clips=[]; total=0
for path in sorted(glob.glob(SRC+'/*.fbx')):
    f=os.path.basename(path)[:-4].replace('  ',' ')
    if f.startswith('A - Pose'): continue
    x=Fbx(path); kinds={x.models[m][0] for m in x.models}; isV={'BOOK','WEAPON1_RIGHTHAND','Bip001 L Hand'}<=kinds; order=[x.models[m][0] for m in x.order]; pr=[order.index(x.models[x.parent[m]][0]) if m in x.parent else -1 for m in x.order]
    keep=[i for i,n in enumerate(order) if not n.startswith(('face','BN_')) and not (isV and n.startswith('Bone'))]; idx={k:j for j,k in enumerate(keep)}
    def up(i):
        while i>=0 and i not in idx: i=pr[i]
        return idx.get(i,-1)
    for take in x.takes:
        t,W=x.world(take); n=len(t); total+=n; c=dict(file=f,name=take,n=n,v=isV,par=[up(pr[k]) for k in keep],bones=[order[k] for k in keep])
        pos=np.stack([W[order[k]][:,:3,3] for k in keep],1); c['sk']=b64((np.clip(pos*(SCALE if isV else 1)+([0,ANKLE,0] if isV else 0),-32,32)*1000).round().astype('<i2'))
        if isV:
            hip,q,_=retarget(W); c['hip']=b64(hip.astype('<f4')); c['q']=b64((q*32767).round().astype('<i2')); c['cane']=b64(track(W['WEAPON1_RIGHTHAND'],CANE).astype('<f4')); c['book']=b64(track(W['WEAPON2_LEFTHAND'],np.eye(3)).astype('<f4'))
        clips.append(c)
open(OUT+'/clips.js','w').write('window.CLIPS='+json.dumps(dict(driven=[names.index(n) for n in DRIVEN],hip=names.index('Hip'),clips=clips))+';'); print(len(clips),'clips',total,'frames',sum(c['v'] for c in clips),'on V'); print(sorted({(c['file'],c['v']) for c in clips if not c['v']}))
