"""how the cane goes in motions of ours: python3 canearm.py <motlist> <id ...>: tip's lowest height, fastest step per frame, closest way past spine, head and thighs (metres @ frame); the joints' biggest jerk"""
import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from mot import *; import numpy as np
def seg(a,b,c,d):
    t=np.linspace(0,1,15); P=a[:,None]+(b-a)[:,None]*t[None,:,None]; Q=c[:,None]+(d-c)[:,None]*t[None,:,None]
    return np.linalg.norm(P[:,:,None]-Q[:,None],axis=3).min((1,2))
_,_,ids=motlist(sys.argv[1])
for i in map(int,sys.argv[2:]):
    m=ids[i]; n=int(m.frames)+1; W=world(m.bones,local(m,np.arange(n,dtype=float))); p=lambda j:W[j][0]
    q=W['R_WeaponHand'][1]; e=lambda s:p('R_WeaponHand')+qrot(q,np.tile([0,0,s],(n,1))); a,b=e(.6),e(-.15); out=[]
    low=np.minimum(a,b)[:,1]-W['root'][0][:,1]; v=np.linalg.norm(np.diff(a-p('Hip'),axis=0),axis=1)
    out.append('low %.2f @%d, fastest %.2f @%d'%(low.min(),low.argmin(),v.max(),v.argmax()))
    for x,y in (('Hip','Chest'),('Chest','Head'),('L_Thigh','L_Shin'),('R_Thigh','R_Shin')):
        if x in W and y in W: d=seg(a,b,p(x),p(y)); out.append('%s %.2f @%d'%(y,d.min(),d.argmin()))
    k=[(float(np.abs(np.diff(p(j),3,axis=0)).max()),j) for j in ('L_Hand','R_Hand','L_Foot','R_Foot','Head')]; out.append('jerk %.2f %s'%max(k)); print(i,' | '.join(out))
