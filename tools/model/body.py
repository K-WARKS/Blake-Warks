"""V's own model in our motions: python3 body.py <out.png> <motlist> <id:frame,frame,...> [view ...]; views: front back right left top clip (K's camera). Right arm skin red-ish, left blue-ish; cane white, blade violet"""
import sys, struct, ctypes, os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); from mot import *; import numpy as np
from PIL import Image, ImageDraw
HERE=os.path.dirname(os.path.abspath(__file__))+'/'; H_=os.environ.get('KIT','/home/claude/w').rstrip('/')+'/'; P='sh/out56/natives/x64/character/player/pl0200_v/'; SO=H_+'ras.so'
if not os.path.exists(SO): os.system('gcc -O3 -march=native -ffast-math -shared -fPIC "%sras.c" -o "%s" -lm'%(HERE,SO))
LIB=ctypes.CDLL(SO)
def mesh(path, lod=0):
    d=open(path,'rb').read(); q=struct.unpack_from('<14Q',d,24); lt=struct.unpack_from('<Q',d,q[0]+64)[0]; lo=struct.unpack_from('<Q',d,lt+8*lod)[0]; ng=struct.unpack_from('<I',d,lo)[0]; gt=struct.unpack_from('<Q',d,lo+8)[0]
    b=q[7]; eo,vo,_,io=0,0,0,0; eo,vo,x=struct.unpack_from('<3Q',d,b); io=x; ne=struct.unpack_from('<H',d,b+32)[0]; el={}
    for k in range(ne): t,s,o=struct.unpack_from('<HHI',d,eo+8*k); el.setdefault(t,(s,o))
    nv=(el[1][1]-el[0][1])//12; pos=np.frombuffer(d,'<f4',nv*3,vo+el[0][1]).reshape(-1,3); tris=[]; mats=[]
    for g in range(ng):
        go=struct.unpack_from('<Q',d,gt+8*g)[0]; n=d[go+1]
        for k in range(n):
            m,c,i,v=struct.unpack_from('<4I',d,go+16+16*k+ (0)); tris.append(np.frombuffer(d,'<u2',c,io+2*i).astype(int).reshape(-1,3)+v); mats+= [m&255]*(c//3)
    out=dict(pos=pos,tri=np.concatenate(tris),mat=np.array(mats))
    if 4 in el and q[3]:
        bo=q[3]; n,mc=struct.unpack_from('<2I',d,bo); h,l,w,iv=struct.unpack_from('<4Q',d,bo+16); mp=np.frombuffer(d,'<u2',mc,bo+48); par=[struct.unpack_from('<h',d,h+16*k+2)[0] for k in range(n)]
        ni=np.frombuffer(d,'<u2',n,q[10]); name=lambda k:(lambda o:d[o:d.index(b'\0',o)].decode())(struct.unpack_from('<Q',d,q[12]+8*int(k))[0])
        s=np.frombuffer(d,'u1',nv*16,vo+el[4][1]).reshape(-1,16); out.update(names=[name(k) for k in ni],par=par,local=np.frombuffer(d,'<f4',n*16,l).reshape(-1,4,4),inv=np.frombuffer(d,'<f4',n*16,iv).reshape(-1,4,4),bi=mp[np.minimum(s[:,:8],mc-1)],bw=s[:,8:]/255.)
    used=np.unique(out['tri']); re=np.zeros(nv,int); re[used]=np.arange(len(used)); out['tri']=re[out['tri']]
    for k in ('pos','bi','bw'):
        if k in out: out[k]=out[k][used]
    return out
def mat(t,q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y+z*w),2*(x*z-y*w),0],[2*(x*y-z*w),1-2*(x*x+z*z),2*(y*z+x*w),0],[2*(x*z+y*w),2*(y*z-x*w),1-2*(x*x+y*y),0],[*t,1]])
class Chain:
    """motions one after the other as the game plays them: steps of (motion, from, to, blend frames); the old motion runs on while it fades"""
    def __init__(me, ids, steps, keep=None):
        me.bones=ids[steps[0][0]].bones; me.pose={}; me.tags=[]; parts_=[]; base=np.zeros(3)
        for k,(i,a,b,bl) in enumerate(steps):
            f=np.arange(a,b+1e-6); L={n:(t.copy(),q.copy()) for n,(t,q) in local(ids[i],f).items()}; L['root']=(L['root'][0]-L['root'][0][:1]+base,L['root'][1]); r0=L['root'][0].copy()
            if k and bl>0:
                pi,pa,pb,_=steps[k-1]; m=min(int(bl),len(f)); w=np.minimum(np.arange(1,m+1)/bl,1.); O=local(ids[pi],np.minimum(pb+1+np.arange(m),float(ids[pi].frames)))
                for n in L:
                    if n in O and n!='root': L[n][0][:m]=O[n][0]*(1-w)[:,None]+L[n][0][:m]*w[:,None]; L[n][1][:m]=slerp(O[n][1],L[n][1][:m],w)
            base=r0[-1]; parts_.append(L); me.tags+=['%d@%d'%(i,x) for x in f]
        me.pose={n:(np.concatenate([p[n][0] for p in parts_]),np.concatenate([p[n][1] for p in parts_])) for n in parts_[0]}
        if keep is not None: me.pose={n:(t[keep],q[keep]) for n,(t,q) in me.pose.items()}; me.tags=[me.tags[j] for j in keep]
_M=None
def models():
    global _M
    if _M is None: _M=[mesh(H_+P+'pl0200_body/pl0200.mesh.1808282334'),mesh(H_+P+'pl0200_01_head/pl0200_01.mesh.1808282334'),mesh(H_+P+'pl0200_03_hair/pl0200_03.mesh.1808282334',1)]; _M.append(mesh(H_+'sh/out56/natives/x64/character/weapon/wp02_000/wp02_000.mesh.1808282334'))
    return _M
def skin(M,W,f):
    G=[]
    for k,nm in enumerate(M['names']):
        if nm in W: G.append(mat(W[nm][0][f],W[nm][1][f]))
        else: L=M['local'][k]; G.append(L@G[M['par'][k]] if M['par'][k]>=0 else L)
    S=np.einsum('nij,njk->nik',M['inv'],np.array(G)); v=np.c_[M['pos'],np.ones(len(M['pos']))]; o=np.zeros((len(v),3))
    for j in range(8): w=M['bw'][:,j]; on=w>0; o[on]+=w[on,None]*np.einsum('ni,nij->nj',v[on],S[M['bi'][on,j]])[:,:3]
    return o/np.maximum(M['bw'].sum(1),1e-6)[:,None]
def colours(M,k):
    nm=M['names']; own=M['bi'][np.arange(len(M['bi'])),M['bw'].argmax(1)]; c=np.tile([[95,95,105],[225,190,165],[50,48,52]][k],(len(own),1)).astype(float); g=np.zeros(len(own),int)
    if k==0:
        for s,q,i in (('R_',(235,120,90),1),('L_',(110,150,235),2)):
            on=np.array([n[:2]==s and any(a in n for a in('Arm','arm','Hand','Thumb','Index','Middle','Ring','Pinky','Finger','Wrist','Elbow')) for n in nm])[own]; c[on]=q; g[on]=i
    return c,g
def parts(m,frames,blade=True):
    """per frame: list of (vertices, triangles, colours, part id): 0 body 1 right arm 2 left arm 3 cane 4 blade 5 head, hair"""
    W=world(m.bones,m.pose if hasattr(m,'pose') else local(m,np.array(frames,float))); M=models(); out=[]
    for f in range(len(frames)):
        r=[]
        for k in range(3): c,g=colours(M[k],k); r.append((skin(M[k],W,f),M[k]['tri'],c,g if k==0 else np.full(len(c),5)))
        T=mat(W['R_WeaponHand'][0][f],W['R_WeaponHand'][1][f]); v=(np.c_[M[3]['pos'],np.ones(len(M[3]['pos']))]@T)[:,:3]; r.append((v,M[3]['tri'],np.tile([250.,250,240],(len(v),1)),np.full(len(v),3)))
        T=mat(W['L_WeaponHand'][0][f],W['L_WeaponHand'][1][f]); b=np.array([[x,y,z,1.] for z in(-.2,1.28) for x,y in((-.012,-.05),(.012,-.05),(.012,.05),(-.012,.05))])@T
        if blade: r.append((b[:,:3],np.array([[0,1,2],[0,2,3],[4,6,5],[4,7,6],[0,4,1],[1,4,5],[1,5,2],[2,5,6],[2,6,3],[3,6,7],[3,7,0],[0,7,4]]),np.tile([170.,90,255],(8,1)),np.full(8,4)))
        root=W['root'][0][f]*[1,0,1]; out.append([(v-root,t,c,g) for v,t,c,g in r])
    return out
VIEW=dict(front=(0,8),back=(180,8),right=(-90,8),left=(90,8),top=(180,80),clip=(205,28),fr=(-45,10),fl=(45,10))
def draw(ps,view,S=330,span=2.9,mid=1.0):
    yaw,pit=np.radians(VIEW[view]); f=np.array([np.sin(yaw)*np.cos(pit),np.sin(pit),np.cos(yaw)*np.cos(pit)]); r=np.cross([0,1,0],f); r/=np.linalg.norm(r); u=np.cross(f,r); L=f*.7+u*.6+r*.35; L/=np.linalg.norm(L)
    img=np.full((S,S,3),225,np.uint8); z=np.full((S,S),1e9,np.float32); ids=np.full((S,S),255,np.uint8); P_=lambda a,t:a.ctypes.data_as(ctypes.POINTER(t))
    for v,t,c,g in ps:
        w=v-[0,mid,0]; s=np.c_[S/2+w@r*S/span,S/2-w@u*S/span,-(w@f)]; n=np.zeros_like(v); fn=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
        for j in range(3): np.add.at(n,t[:,j],fn)
        n/=np.maximum(np.linalg.norm(n,axis=1),1e-9)[:,None]; sh=.42+.62*np.abs(n@L); T=s[t].reshape(-1,9).astype(np.float32).copy(); Sh=sh[t].astype(np.float32).copy(); C=c[t].mean(1).astype(np.uint8).copy(); I=g[t[:,0]].astype(np.uint8).copy()
        LIB.ras(len(T),P_(T,ctypes.c_float),P_(Sh,ctypes.c_float),P_(C,ctypes.c_ubyte),S,S,P_(z,ctypes.c_float),P_(img,ctypes.c_ubyte),P_(I,ctypes.c_ubyte),P_(ids,ctypes.c_ubyte))
    return img,ids
def sheet(out,m,frames,views,S=330,label='',**k):
    ps=parts(m,frames); o=Image.new('RGB',(S*len(frames),S*len(views)))
    for a,vw in enumerate(views):
        for b,p in enumerate(ps): i=Image.fromarray(draw(p,vw,S,**k)[0]); ImageDraw.Draw(i).text((6,4),'%s %s %s'%(label,frames[b],vw),fill=(160,0,0)); o.paste(i,(b*S,a*S))
    o.save(out)
if __name__=='__main__':
    _,_,ids=motlist(sys.argv[2]); i,f=sys.argv[3].split(':'); sheet(sys.argv[1],ids[int(i)],[float(x) for x in f.split(',')],sys.argv[4:] or ['clip','front'],label=i)
