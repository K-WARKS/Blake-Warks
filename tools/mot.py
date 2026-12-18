"""Reader for mot.65 inside motlist.85 (DMC5): bones, key tracks, per-frame sampling, forward kinematics."""
import struct, numpy as np
def U(d,o,f): return struct.unpack_from('<'+f,d,o)
def ws(d,o):
    e=o
    while e<len(d) and e<o+400 and d[e:e+2]!=b'\0\0': e+=2
    return d[o:e].decode('utf-16le')
def qmul(a,b):
    ax,ay,az,aw=np.moveaxis(np.asarray(a),-1,0); bx,by,bz,bw=np.moveaxis(np.asarray(b),-1,0)
    return np.stack([aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz],-1)
def qinv(a): return np.asarray(a)*np.array([-1,-1,-1,1.])
def qrot(q,v):
    q=np.asarray(q); v=np.asarray(v); u=q[...,:3]; w=q[...,3:4]
    t=2*np.cross(u,v); return v+w*t+np.cross(u,t)
def slerp(a,b,t):
    d=(a*b).sum(-1,keepdims=True); b=np.where(d<0,-b,b); r=a+(b-a)*np.asarray(t)[...,None] ; return r/np.linalg.norm(r,axis=-1,keepdims=True)
class Track: pass
def track(d,base,o):
    t=Track(); t.flags,t.n,t.rate,t.maxf,fi,fd,up=U(d,o,'IIIfQQQ'); t.off=o
    t.type=t.flags&0xfff; c=t.flags&0xff000; sz=t.flags>>20; t.comp=c
    t.idx=np.array(U(d,base+fi,'%d%s'%(t.n,{2:'B',4:'H',5:'I'}[sz]))) if fi else np.arange(t.n)
    u=U(d,base+up,'8f') if up else (0,)*8
    p=base+fd; n=t.n; v=np.zeros((n,3))
    if c==0 and t.type==0x112: v=np.array(U(d,p,'%df'%(4*n))).reshape(n,4); t.v=v; return t
    if c in(0,0xB0000): v=np.array(U(d,p,'%df'%(3*n))).reshape(n,3)
    elif t.type in(0xF2,0x112):
        q=t.type==0x112
        if c in(0x21000,0x22000,0x23000):
            a=(c>>12&3)-1; r=np.array(U(d,p,'%dH'%n))/65535.
            if not q: v[:]=u[1:4]
            v[:,a]=u[0]*r+(u[1] if q else u[1+a])
        elif c in(0x31000,0x32000,0x33000):
            a=(c>>12&3)-1
            if not q: v[:]=u[0:3]
            v[:,a]=U(d,p,'%df'%n)
        elif c==0x24000: v[:]=(u[0]*np.array(U(d,p,'%dH'%n))/65535.+u[1])[:,None]
        elif c==0x34000: v[:]=np.array(U(d,p,'%df'%n))[:,None]
        elif c in(0x30000,0x40000) : 
            r=np.array(U(d,p,'%dI'%n)); k=4 if q else 3
            for a in range(3): v[:,a]=u[a]*((r>>(10*a))&1023)/1023.+u[k+a]
        elif c in(0x70000,0x80000):
            r=np.array(U(d,p,'%dQ'%n),dtype=np.uint64); k=4 if q else 3
            for a in range(3): v[:,a]=u[a]*((r>>np.uint64(21*a))&np.uint64(0x1fffff)).astype(float)/0x1fffff+u[k+a]
        else: raise Exception('comp %x type %x'%(c,t.type))
    else: raise Exception('type %x comp %x'%(t.type,c))
    if t.type==0x112: v=np.concatenate([v,np.sqrt(np.maximum(0,1-(v**2).sum(1)))[:,None]],1)
    t.v=v; return t
def sample(t,frames):
    f=np.asarray(frames,float); i=np.clip(np.searchsorted(t.idx,f,'right')-1,0,t.n-1); j=np.minimum(i+1,t.n-1)
    den=np.maximum(t.idx[j]-t.idx[i],1); w=np.clip((f-t.idx[i])/den,0,1)
    if t.type==0x112: return slerp(t.v[i],t.v[j],w)
    return t.v[i]*(1-w)[:,None]+t.v[j]*w[:,None]
class Mot:
    def __init__(s,d,o,bones=None):
        s.d=d; s.o=o; bh,bc,_,_,s.clip,_,_,s.tree,nm=U(d,o+16,'9Q')
        s.name=ws(d,o+nm); s.frames=U(d,o+0x58,'f')[0]; nb,nc,s.nclip=U(d,o+0x68,'HHB')
        s.bones=bones
        sz=U(d,o+12,'I')[0]
        try:
            p0,cnt=U(d,o+bh,'QQ')
            if bh and 0<cnt<400 and p0==bh+16:
                B=[]
                for i in range(cnt):
                    q=o+bh+16+80*i; n,pa,ch,sib=U(d,q,'4Q'); tr=U(d,q+32,'3f'); rq=U(d,q+48,'4f'); ix,h=U(d,q+64,'II')
                    B.append(dict(name=ws(d,o+n),parent=(pa-bh-16)//80 if pa else -1,t=np.array(tr),q=np.array(rq),hash=h,i=ix))
                s.bones=B
        except struct.error: pass
        s.tr={}
        for i in range(nc):
            q=o+bc+24*i; bi,fl,_,h,w,_,th=U(d,q,'HBBIfIQ')
            k=o+th; e={}
            for bit,nmn in((1,'t'),(2,'r'),(4,'s')):
                if fl&bit: e[nmn]=track(d,o,k); k+=40
            s.tr[h]=e
def motlist(p):
    d=open(p,'rb').read(); pt,col=U(d,16,'QQ'); n=U(d,0x30,'I')[0]; seen={}; ms=[]; b=None
    for o in U(d,pt,'%dQ'%n):
        if not o: ms.append(None); continue
        if d[o+4:o+8]!=b'mot ': ms.append(None); continue
        m=Mot(d,o,b); b=m.bones or b; ms.append(m)
    ids={}
    for i in range(n):
        a=U(d,col+24*i,'QHHIQ'); ids[a[1]]=ms[i]
        if ms[i]: ms[i].id=a[1]; ms[i].col=a
    return d,ms,ids
def local(m,frames):
    """name->(t[F,3],q[F,4]) with rest pose for joints the motion doesn't move"""
    F=len(frames); out={}
    for b in m.bones:
        e=m.tr.get(b['hash'],{})
        t=sample(e['t'],frames) if 't' in e else np.repeat(b['t'][None],F,0)
        q=sample(e['r'],frames) if 'r' in e else np.repeat(b['q'][None],F,0)
        out[b['name']]=(t,q)
    return out
def world(bones,loc):
    W={}
    for b in bones:
        t,q=loc[b['name']]
        if b['parent']<0: W[b['name']]=(t,q)
        else:
            pt,pq=W[bones[b['parent']]['name']]; W[b['name']]=(pt+qrot(pq,t),qmul(pq,q))
    return W

# sequence tracks
def asc(d,o): return d[o:d.index(b'\0',o)].decode('ascii','replace')
CT={15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,35,36,37,41,42,43,45,46,47,48,49,54,55,57}
def clips(m):
    d=m.d;b=m.o; out=[]
    for c in range(m.nclip):
        p=b+U(d,b+m.clip+8*c,'Q')[0]; _,co,td,_,tn,use,cat=U(d,p,'QQQIIII'); h=b+co
        nf,nt,np_,nk=U(d,h+8,'fIII'); H=U(d,h+40,'14Q')
        names=b+H[9] if 0 else None
        # tracks, props, keys, speed, hermite, bezier, ukn, info, names, unames, strend, endclip
        to,po,ko,so,ho,bo,uo,io,no,un,se,ec=[b+x for x in H[:12]]
        P=[]
        for i in range(np_):
            q=po+112*i; uk,sf,ef,two,sp,_=U(d,q,'iffihh'); ty,cnt=U(d,q+20,'BB'); n0,n1=U(d,q+32,'QQ'); cs,cm=U(d,q+72,'QH'); tl=U(d,q+88,'QQ')
            P.append(dict(name=asc(d,no+n0),sf=sf,ef=ef,ty=ty,cnt=cnt,cs=cs,cm=cm,uk=uk,tl=tl,sp=sp))
        K=[]
        for i in range(nk):
            q=ko+40*i; f,r,ip,fl,_,u=U(d,q,'ffBBHI'); K.append((f,ip,fl,u,d[q+16:q+24],r))
        T=[]
        for i in range(nt):
            q=to+96*i
            cc,pc,sf,ef=U(d,q,'iiff'); g=d[q+16:q+32]; n0,n1,ci,pi=U(d,q+64,'4Q'); T.append(dict(name=asc(d,no+n0),cc=cc,pc=pc,sf=sf,ef=ef,ci=ci,pi=pi))
        F=[U(d,b+td+16*i,'iIII') for i in range(tn)]
        out.append(dict(T=T,P=P,K=K,F=F,nf=nf,cat=cat))
    return out
def val(d,no,ty,raw):
    if ty in(10,11): return round(struct.unpack('<d',raw)[0],3)
    if ty in(12,13): return struct.unpack("<Q",raw)[0]
    if ty in(32,58,59,34): return raw
    return struct.unpack('<q',raw)[0]
def show(m):
    d=m.d
    for c,C in enumerate(clips(m)):
        print('== clip',c,'cat',C['cat'],'frames',C['nf'],'filters',C['F'])
        def prop(i,ind):
            p=C['P'][i]
            s='%s%s <%d> [%g-%g]'%('  '*ind,p['name'],p['ty'],p['sf'],p['ef'])
            if p['ty'] in CT:
                print(s)
                for j in range(p['cs'],p['cs']+p['cm']): prop(j,ind+1)
            else: print(s,[(k[0],val(d,0,p['ty'],k[4]))+((k[1],k[2]) if 0 else ()) for k in C['K'][p['cs']:p['cs']+p['cm']]])
        for t in C['T']:
            print(' T',t['name'],t['sf'],t['ef'],t['cc'],t['pc'])
            for i in range(t['pi'],t['pi']+t['pc']): prop(i,2)
if __name__=='__main__':
    import sys
    _,ms,ids=motlist(sys.argv[1])
    for a in sys.argv[2:]: print('#####',ids[int(a)].name); show(ids[int(a)])
