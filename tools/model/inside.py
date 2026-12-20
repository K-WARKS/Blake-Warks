"""how deep V's cane arm and cane go into his body: python3 inside.py <motlist> <id> <from> <to>; cm per frame for forearm and hand, cane (0 = outside), measured on his own model"""
import sys; from body import *; from scipy.spatial import cKDTree
def under(M,top):
    k={M['names'].index(top)}
    for i,p in enumerate(M['par']):
        if p in k: k.add(i)
    return k
_S=None
def depth(ps):
    """a point is inside when rays from it meet the trunk (hips, spine, chest with its coat, thighs), head and left arm left out, on all sides"""
    global _S
    M=models()[0]; v,t,c,g=ps[0]; own=M['bi'][np.arange(len(g)),M['bw'].argmax(1)]
    if _S is None:
        arm=under(M,'R_Shoulder'); nm=M['names']; hand=under(M,'R_Forearm'); trunk=np.isin(own,[k for k,x in enumerate(nm) if x in('Hip','Waist','Stomach','Chest','Spine','Spine_0','Spine_1','Spine_2') or x.startswith(('Spine','Waist','Stomach'))]); _S=(np.isin(own,list(hand)),trunk)
    hand,trunk=_S; return trunk_depth(ps,v[hand]),trunk_depth(ps,ps[3][0])
def trunk_depth(ps,p):
    trunk=_S[1]; v=ps[0][0]; B=v[trunk]
    # the trunk as slices across his spine: in each the outline's hull
    from scipy.spatial import ConvexHull
    ax=B.mean(0); u,s_,vt=np.linalg.svd(B-ax,full_matrices=False); up=vt[0]; e1,e2=vt[1],vt[2]; h=(B-ax)@up; lo,hi=np.percentile(h,[2,98]); st=np.linspace(lo,hi,13)
    def d(p):
        if not len(p): return 0.
        best=0.; q=(p-ax); qh=q@up
        for a_,b_ in zip(st,st[1:]):
            m=(h>=a_)&(h<b_); w=(qh>=a_)&(qh<b_)
            if m.sum()<12 or not w.any(): continue
            xy=np.c_[(B[m]-ax)@e1,(B[m]-ax)@e2]; H=ConvexHull(xy).equations; z=np.c_[q[w]@e1,q[w]@e2]; dist=-(z@H[:,:2].T+H[:,2]).max(1); best=max(best,float(dist.max()))
        return best*100
    return d(p)
if __name__=='__main__':
    _,_,ids=motlist(sys.argv[1]); a,b=int(sys.argv[3]),int(sys.argv[4]); fr=list(range(a,b)); r=[depth(p) for p in parts(ids[int(sys.argv[2])],fr)]; print(sys.argv[2],'arm/cane cm',' '.join('%d:%.0f/%.0f'%(f,*x) for f,x in zip(fr,r)))
