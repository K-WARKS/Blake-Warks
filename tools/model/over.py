"""a motion of the arm alone over another one, as on V's arm layer: python3 over.py <out.png> <motlist> <body motion> <its frame when the arm begins> <arm motion> <blend> <arm's frame,frame,...> <view,...>; prints the biggest
steps of the hand, cm a frame. body motion 0: V's idle, from pl0200_battle (KIT)"""
import sys, glob; from body import *
def over(ids, body, at, arm, blend, stop=None):
    a=ids[arm]; n=int(a.frames)+1; f=np.arange(n,dtype=float); B=body(at+f); A=local(a,f); w=np.minimum((f+1)/blend,1.0)
    if stop is not None: w=w*np.clip(1-(f-stop)/10,0,1)
    P={k:(t.copy(),q.copy()) for k,(t,q) in B.items()}
    for k,(t,q) in A.items():
        if k in P and k not in('root','Hip'): P[k]=P[k][0]*(1-w)[:,None]+t*w[:,None],slerp(P[k][1],q,w)
    return P
class M:
    def __init__(me,bones,pose,n): me.bones,me.pose,me.frames=bones,pose,n-1
if __name__=='__main__':
    out,ml,b,at,arm,bl,fr,vs=sys.argv[1:9]; _,_,ids=motlist(ml); b,arm=int(b),int(arm); at=float(at)
    _,_,bat=motlist(next(x for x in sorted(glob.glob(H_+'src13/natives/x64/animation/player/pl0200/motlist/*battle*.motlist.85'))))
    src=ids[b] if b else bat[0]; loop=lambda f: np.mod(f,src.frames) if not b else np.minimum(f,float(src.frames))
    P=over(ids,lambda f: local(src,loop(f)),at,arm,float(bl),58); n=len(P['Hip'][0]); m=M(src.bones,P,n); W=world(src.bones,P)
    p=W['L_Hand'][0]-W['root'][0]; s=np.r_[0,np.linalg.norm(np.diff(p,axis=0),axis=1)*100]; print('L_Hand biggest',int(s.argmax()),round(float(s.max()),1),'cm')
    fr=[int(x) for x in fr.split(',')]; S=330; o=Image.new('RGB',(S*len(fr),S*len(vs.split(','))),'white'); ps=parts(M(src.bones,{k:(t[fr],q[fr]) for k,(t,q) in P.items()},n),fr)
    for r,v in enumerate(vs.split(',')):
        for c,q in enumerate(ps): x=Image.fromarray(draw(q,v,S,span=2.4,mid=.9)[0]); ImageDraw.Draw(x).text((6,4),'%d %s'%(fr[c],v),fill=(160,0,0)); o.paste(x,(c*S,r*S))
    o.save(out)
