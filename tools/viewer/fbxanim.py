"""FBX (binary 7.x) skeleton animation: world matrices per frame. No libraries but numpy."""
import sys,os,struct,zlib; 
import numpy as np
from fbxinfo import parse
TICK=46186158000
def arr(v):
    t,n,enc,raw=v; raw=zlib.decompress(raw) if enc else raw; return np.frombuffer(raw,{'f':'<f4','d':'<f8','l':'<i8','i':'<i4','b':'u1'}[t],n)
def p70(o):
    for q in o[2]:
        if q[0]=='Properties70': return {r[1][0]:r[1][4:] for r in q[2]}
    return {}
def rot(e,order=0):
    """euler degrees (...,3) -> matrices, column vectors"""
    e=np.radians(np.asarray(e,float)); c,s=np.cos(e),np.sin(e); o=np.zeros_like(c[...,0]); i=o+1
    X=np.stack([i,o,o,o,c[...,0],-s[...,0],o,s[...,0],c[...,0]],-1).reshape(e.shape[:-1]+(3,3)); Y=np.stack([c[...,1],o,s[...,1],o,i,o,-s[...,1],o,c[...,1]],-1).reshape(X.shape); Z=np.stack([c[...,2],-s[...,2],o,s[...,2],c[...,2],o,o,o,i],-1).reshape(X.shape)
    M={'X':X,'Y':Y,'Z':Z}; a,b,d=['XYZ','XZY','YZX','YXZ','ZXY','ZYX'][order]; return M[d]@M[b]@M[a]
class Fbx:
    def __init__(me,path):
        _,t=parse(path); g={k[0]:k for k in t}; me.globals=p70(g['GlobalSettings']); ob=g['Objects'][2]; C=[c[1] for c in g['Connections'][2]]
        me.models={o[1][0]:(o[1][1].split('\0')[0],p70(o)) for o in ob if o[0]=='Model'}; me.parent={}
        curves={o[1][0]:o for o in ob if o[0]=='AnimationCurve'}; nodes={o[1][0]:o for o in ob if o[0]=='AnimationCurveNode'}; layers={o[1][0] for o in ob if o[0]=='AnimationLayer'}; stacks={o[1][0]:o for o in ob if o[0]=='AnimationStack'}
        nm,nl,ls,cn={}, {}, {}, {}
        for c in C:
            k,a,b=c[0],c[1],c[2]
            if a in me.models and b in me.models: me.parent[a]=b
            elif a in nodes and b in me.models: nm[a]=(b,c[3])
            elif a in nodes and b in layers: nl[a]=b
            elif a in layers and b in stacks: ls[a]=b
            elif a in curves and b in nodes: cn.setdefault(b,{})[c[3]]=a
        key=lambda i:(lambda d:(arr(d['KeyTime'][1][0])/TICK,arr(d['KeyValueFloat'][1][0]).astype(float)))({q[0]:q for q in curves[i][2]})
        me.takes={}
        for n,(m,prop) in nm.items():
            if n not in nl or nl[n] not in ls: continue
            st=stacks[ls[nl[n]]]; take=me.takes.setdefault(st[1][1].split('\0')[0],{}); take[(m,prop)]={ax:key(i) for ax,i in cn.get(n,{}).items()}
        me.order=[]; seen=set()
        def add(m):
            if m in seen: return
            if m in me.parent: add(me.parent[m])
            seen.add(m); me.order.append(m)
        for m in me.models: add(m)
    def span(me,take): ks=[k for c in me.takes[take].values() for k in c.values()]; return min(k[0][0] for k in ks),max(k[0][-1] for k in ks)
    def world(me,take=None,fps=60):
        if take is None: t=np.zeros(1); T={}
        else: a,b=me.span(take); t=a+np.arange(int(round((b-a)*fps))+1)/fps; T=me.takes[take]
        W={}; n=len(t)
        for m in me.order:
            name,p=me.models[m]
            def val(prop,d):
                v=np.tile(np.array(p.get(prop,d)[:3],float),(n,1))
                for ax,(kt,kv) in T.get((m,prop),{}).items(): v[:,'XYZ'.index(ax[-1])]=np.interp(t,kt,kv)
                return v
            o=int(p.get('RotationOrder',[0])[0]); R=rot(val('Lcl Rotation',(0,0,0)),o); pre=p.get('PreRotation'); post=p.get('PostRotation')
            if pre: R=rot(np.array(pre[:3],float))@R
            if post: R=R@np.linalg.inv(rot(np.array(post[:3],float)))
            L=np.zeros((n,4,4)); L[:,:3,:3]=R*val('Lcl Scaling',(1,1,1))[:,None,:]; L[:,:3,3]=val('Lcl Translation',(0,0,0)); L[:,3,3]=1
            W[m]=W[me.parent[m]]@L if m in me.parent else L
        return t,{me.models[m][0]:W[m] for m in me.order}
