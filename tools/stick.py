# python3 stick.py <out.png> <motlist> <motion:frame,frame,...> ... : stick figures from the front and the side; blade orange, cane violet
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__))); from mot import *
import numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
_,_,ids=motlist(sys.argv[2]); J=[]
for a in sys.argv[3:]:
    i,f=a.split(':'); J+= [(int(i),int(x)) for x in f.split(',')]
fig,ax=plt.subplots(2,len(J),figsize=(1.9*len(J),7.5),squeeze=False)
for c,(i,f) in enumerate(J):
    m=ids[i]; L=local(m,np.array([float(f)])); W=world(m.bones,L); n=[b['name'] for b in m.bones]
    for r,(h,s) in enumerate(((0,-1),(2,1))):
        x=ax[r,c]
        for b in m.bones:
            if b['parent']<0 or any(k in b['name'] for k in('Coat','Hair','Cloth','Book','Null')): continue
            p=W[n[b['parent']]][0][0]; q=W[b['name']][0][0]
            if np.linalg.norm(p-q)<.8: x.plot([s*p[h],s*q[h]],[p[1],q[1]],'r-' if b['name'][:2]=='L_' else 'b-' if b['name'][:2]=='R_' else 'k-',lw=1.4)
        for j,col,ln in(('L_WeaponHand','orange',1.2),('R_WeaponHand','purple',.6)):
            p,qq=W[j][0][0],W[j][1]
            for sg,w in((1,2.2),(-.25,1)): e=p+qrot(qq,np.array([[0,0,sg*ln]]))[0]; x.plot([s*p[h],s*e[h]],[p[1],e[1]],color=col,lw=w)
        rt=W['root'][0][0]; x.set_xlim(s*rt[h]-1.3,s*rt[h]+1.3); x.set_ylim(rt[1]-.3,rt[1]+3.1); x.set_aspect('equal'); x.tick_params(labelsize=5); x.set_title('%d f%d %s'%(i,f,'front' if r==0 else 'side'),fontsize=7)
plt.tight_layout(); plt.savefig(sys.argv[1],dpi=75)
