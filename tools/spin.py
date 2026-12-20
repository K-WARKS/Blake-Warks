"""Turn of the hips by frame, unwrapped, in degrees: python3 spin.py <motlist> <id> [step]"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from mot import *; import numpy as np
_,_,ids=motlist(sys.argv[1]); m=ids[int(sys.argv[2])]; s=int(sys.argv[3]) if len(sys.argv)>3 else 2
f=np.arange(0,m.frames+1,1.); W=world(m.bones,local(m,f))
def yaw(a,b):
    d=W[a][0]-W[b][0]; return np.degrees(np.unwrap(np.arctan2(d[:,0],d[:,2])))
L=[n for n in ('L_UpperLeg','L_Thigh','L_UpLeg') if n in W] ; 
names=[b['name'] for b in m.bones]
if not L: print(names[:40])
else:
    l=L[0]; y=yaw(l,l.replace('L_','R_')); print(m.name,[(int(f[i]),round(float(y[i]-y[0]))) for i in range(0,len(f),s)])
