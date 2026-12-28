"""V on another demon, by the Behemoth's scenes: python3 seat.py <em0400_todome.motlist> <demon .motlist with its idle> <idle motion> <joint>      prints Lua tables for src/ride.lua
In those scenes V's feet don't move as seen from the Behemoth's jaw (joint JoeU). So the other demon gets a jaw that isn't there: `jaw` below, fixed to its joint. LEAP: V's root in the scene, before he is on (x y z yaw);
ON, OFF: his root as seen from the jaw while he gets on (4000/1000) and ends it (4000/1040); PLACES: that jaw as seen from the joint, for each place where he can stand."""
import sys; from body import *
def inv(q): return np.array(q)*[-1,-1,-1,1]
def rot(q,p): return qrot(np.array([q]),np.array([p],float))[0]
def mul(a,b): return qmul(np.array([a]),np.array([b]))[0]
def at(ids,i,f,j):
    m=ids[i]; w=world(m.bones or next(x.bones for x in ids.values() if x and x.bones),local(m,np.array([float(f)]))); return w[j][0][0],w[j][1][0]
def seen(J,R): return rot(inv(J[1]),R[0]-J[0]),mul(inv(J[1]),R[1])
def put(J,S): return J[0]+rot(J[1],S[0]),mul(J[1],S[1])
def yaw(q): f=rot(q,[0,0,1]); return float(np.degrees(np.arctan2(f[0],f[2])))
SPOTS={'hips':('Hip',(-.048,-.973,.02)),'shoulders':('Chest',(-.048,-1.069,.02)),'crest':('Chest',(-.048,-1.064,.37))}      # where the scene's ground is under him there, from mount.py
def places(T,ids,idle,joint):
    S0=seen(at(T,10,0,'JoeU'),at(T,1010,0,'root')); C=at(ids,idle,0,joint); R=at(ids,idle,0,'root')[0]*[1,0,1]; out={}
    for n,(j,o) in SPOTS.items():
        V=(at(ids,idle,0,j)[0]+np.array(o)+[0,at(T,1010,0,'root')[0][1],0],np.array([0,0,0,1.])); q=mul(V[1],inv(S0[1])); J=(V[0]-rot(q,S0[0]),q); out[n]=(seen(C,J),J)
    return out
if __name__=='__main__':
    T=motlist(sys.argv[1])[2]; ids=motlist(sys.argv[2])[2]; idle,joint=int(sys.argv[3]),sys.argv[4]
    row=lambda S:'{'+','.join('%g'%round(float(x),3) for x in (*S[0],*S[1]))+'}'
    print('LEAP',', '.join('{%g,%g,%g,%g}'%(*np.round(at(T,1000,f,'root')[0],2),round(yaw(at(T,1000,f,'root')[1]))) for f in range(30,82,2)))
    print('ON',', '.join(row(seen(at(T,0,f,'JoeU'),at(T,1000,f,'root'))) for f in range(80,121,2)))
    print('OFF',', '.join(row(seen(at(T,40,f,'JoeU'),at(T,1040,f,'root'))) for f in range(0,91,2)))
    for n,(rel,_) in places(T,ids,idle,joint).items(): print(n,row(rel))
