"""everything that goes into V's body, per motion: python3 audit.py <motlist> <id[:from:to]> ...
cm deep for hand+forearm right (R) and left (L), cane (C), blade (B), in the trunk, the legs (thigh, shin) and the head; only frames where something is inside. The blade on his back touches the trunk by design."""
import sys; from body import *; import inside as I
def rods(W,f,p):
    """how deep points are in legs and head, as rods of his own thickness"""
    out={}
    for n,a,b,r in (('thigh R','R_Thigh','R_Shin',.075),('shin R','R_Shin','R_Foot',.05),('thigh L','L_Thigh','L_Shin',.075),('shin L','L_Shin','L_Foot',.05),('head','Neck','Head',.06)):
        x,y=W[a][0][f],W[b][0][f]; d=y-x; t=np.clip((p-x)@d/(d@d),0,1); out[n]=max(0.,(r-np.linalg.norm(p-x-t[:,None]*d,axis=1).min())*100)
    h=W['Head'][0][f]+[0,.09,0]; out['skull']=max(0.,(.085-np.linalg.norm(p-h,axis=1).min())*100); return out
def audit(m,fr):
    W=world(m.bones,m.pose if hasattr(m,'pose') else local(m,np.array(fr,float))); M=models()[0]; own=M['bi'][np.arange(len(M['bi'])),M['bw'].argmax(1)]; left=np.isin(own,list(I.under(M,'L_Forearm'))); right=np.isin(own,list(I.under(M,'R_Forearm'))); res=[]
    for k,ps in enumerate(parts(m,list(fr))):
        root=W['root'][0][k]*[1,0,1]; I.depth(ps); z=np.linspace(-.1,1.28,70)[:,None]; blade=W['L_WeaponHand'][0][k]+qrot(W['L_WeaponHand'][1][k:k+1],np.array([[0,0,1.]]))*z-root
        pts=dict(R=ps[0][0][right],L=ps[0][0][left],C=ps[3][0],B=blade); r={}
        for n,p in pts.items():
            t=I.trunk_depth(ps,p); 
            if t>1.5: r[n+' trunk']=round(t)
            for q,v in rods(W,k,p+root).items():
                if v>1.5: r[n+' '+q]=round(v)
        res.append(r)
    return res
if __name__=='__main__':
    _,_,ids=motlist(sys.argv[1])
    for a in sys.argv[2:]:
        i,*s=a.split(':'); m=ids[int(i)]; lo,hi=(int(s[0]),int(s[1])) if s else (0,int(m.frames)+1); fr=list(range(lo,hi)); r=audit(m,fr); runs={}
        for f,x in zip(fr,r):
            for n,v in x.items(): runs.setdefault(n,[]).append((f,v))
        print('##',i); [print('   ',n,' '.join('%d:%d'%t for t in v)) for n,v in runs.items()]
