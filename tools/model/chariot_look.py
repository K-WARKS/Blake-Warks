"""V on the Empusa Queen as on a chariot, on both models, and the numbers for src/ride.lua: python3 chariot_look.py [his feet, metres ahead of her root: -1.35] -> /tmp/ch.png
Run it in a folder with the files of the kit's outqueen.tgz; KIT/outv needs the kit's outv.tar. The poses are at the end: her list, motion, frame, his motion, frame."""
import sys, os; HERE_=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE_,HERE_+'/../../build']
from body import *; from mount import *
ARG=[sys.argv[0]]+sys.argv[1:]
def inv(q): return np.array(q)*[-1,-1,-1,1]
def rot(q,p): return qrot(np.array([q]),np.array([p],float))[0]
def mul(a,b): return qmul(np.array([a]),np.array([b]))[0]
VIEW.update(side=(-90,6),q=(-38,14),cam=(180,16)); D=demon('em0103.mesh.1808282334'); T=motlist('em0400_todome.motlist.85')[2]
L={n:motlist(f)[2] for n,f in (('basic','em0103basic.motlist.85'),('atk','em0103_atack.motlist.85'),('move','em0103_move.motlist.85'))}; B=next(m.bones for m in L['atk'].values() if m and m.bones)
def pose(l,i,f):
    W=world(B,local(L[l][i],np.array([float(f)]))); o=W['root'][0][0]*[1,0,1]; return W,o,skin(D,W,0)-o
import chariot as K
L['dmg']=motlist('em0103_damage.motlist.85')[2]; BS=motlist(H_+'outv/natives/x64/animation/player/pl0200/motlist/pl0200_basic.motlist.85')[2]
data,R,S_,high=K.chariot(T,BS); open('/tmp/ride.motlist.85','wb').write(data); V=motlist('/tmp/ride.motlist.85')[2]; vb=T[1010].bones
for m in V.values(): m.bones=m.bones or vb
def pose2(l,i,f):
    W=world(B,local(L[l][i],np.array([float(f)]))); o=W['root'][0][0]*[1,0,1]; return W,o,skin(D,W,0)-o
def slq(a,b,k): return slerp(np.array([a]),np.array([b]),np.array([k]))[0]
def yawq(q): f=rot(q,[0,0,1]); y=np.arctan2(f[0],f[2]); return np.array([0,np.sin(y/2),0,np.cos(y/2)])
W,o,v=pose2('basic',1,0); J='Swollen_Tail1'; C=(W[J][0][0]-o,W[J][1][0]); Z=float(sys.argv[1]) if len(sys.argv)>1 else -1.35; DECK=np.array([0,float(np.mean([under(v,D['tri'],x,Z+z) for x,z in K.FEET.values()])),Z]); REL=rot(inv(C[1]),DECK-C[0]); RQ=inv(C[1])
def on(l,i,f,vm,vf,lean=.5):
    W,o,dv=pose2(l,i,f); P=W[J][0][0]-o+rot(W[J][1][0],REL); full=mul(W[J][1][0],RQ); q=slq(yawq(W['root'][1][0]),full,lean)
    m=V[vm]; VW=world(vb,local(m,np.array([float(vf)]))); r=VW['root']; ft=np.mean([rot(inv(r[1][0]),VW[s+'_Foot'][0][0]-r[0][0]) for s in 'LR'],0)-[0,high+0,0]; ft[1]=np.min([rot(inv(r[1][0]),VW[s+'_Foot'][0][0]-r[0][0])[1] for s in 'LR'])-ANK
    q0=mul(q,inv(r[1][0])); M=mat((0,0,0),q0)[:3,:3]; base=P-rot(q,ft)
    return [(dv,D['tri'],np.tile([128,88,86],(len(dv),1)).astype(float),np.full(len(dv),6))]+[((a+r[0][0]*[1,0,1]-r[0][0])@M+base,t,c,g) for a,t,c,g in parts(m,[float(vf)],blade=False)[0]]
I=world(vb,{**local(T[1010],np.zeros(1)),**local(next(BS[i] for i in sorted(BS) if BS[i]),np.zeros(1))}); ANK=float(I['L_Foot'][0][0][1]); print('deck',np.round(DECK,2),'REL',np.round(REL,3),'RQ',np.round(RQ,3),'ankle',round(ANK,3))
print('toes seen from the root',{k:np.round(K.toes(vb,local(V[1],np.arange(121.)))[k],2).tolist() for k in(80,84,90,100,110,120)},np.round(K.toes(vb,local(V[2],np.zeros(1)))[0],3))
if __name__=='__main__':
    it=[('dmg',700,0,2,0),('dmg',700,190,2,40),('basic',1,0,2,0),('move',61,35,2,60),('atk',0,40,2,20),('atk',0,72,2,50),('atk',5,130,2,30),('basic',155,110,1,82),('basic',155,150,1,100)]
    S=400; O=Image.new('RGB',(S*len(it),S*2),'white')
    for c,x in enumerate(it):
        al=on(*x)
        for r,vw in enumerate(('side','q')): im=Image.fromarray(draw([(a+[0,0,1.2],t,cc,g) for a,t,cc,g in al],vw,S,span=5.4,mid=2.6)[0]); ImageDraw.Draw(im).text((6,4),'%s %d@%d'%x[:3],fill=(150,0,0)); O.paste(im,(c*S,r*S))
    O.save('/tmp/ch.png')
    ft=lambda i,f:(lambda W:[np.mean([rot(inv(W['root'][1][0]),W[x+'_Foot'][0][0]-W['root'][0][0]) for x in 'LR'],0)[0],min(rot(inv(W['root'][1][0]),W[x+'_Foot'][0][0]-W['root'][0][0])[1] for x in 'LR')-ANK,np.mean([rot(inv(W['root'][1][0]),W[x+'_Foot'][0][0]-W['root'][0][0]) for x in 'LR'],0)[2]])(world(vb,local(V[i],np.array([float(f)]))))
    r=lambda f:world(vb,local(T[1000],np.array([float(f)])))['root']; yaw=lambda q:np.degrees(np.arctan2(*rot(q,[0,0,1])[[0,2]]))
    print('LEAP',', '.join('{%g,%g,%g,%g}'%(*np.round(r(f)[0][0],2),round(float(yaw(r(f)[1][0])))) for f in range(30,82,2)))
    print('FEET',', '.join('{%g,%g,%g}'%tuple(np.round(ft(1,f),3)) for f in range(80,121,2))); print('deck = {',', '.join('%g'%round(float(x),3) for x in (*REL,*RQ)),'}')
