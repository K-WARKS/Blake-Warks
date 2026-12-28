"""V on a demon's back, both with their own models: python3 mount.py <out.png> <demon .mesh> <demon motlist> <motion:frame> <V's motlist> <motion:frame> <name=joint[:dx,dy,dz]> ...
one row per place, side, three-quarter front, front, K's camera. V is turned by 180 degrees (in the Behemoth's scenes the demon faces him). His soles are put on the skin under them; prints how high that is and where his root is from the joint"""
import sys; from body import *
def demon(path):
    M=mesh(path); return M
def bones_of(ids): return next(m.bones for m in ids.values() if m and m.bones)
def under(v,t,x,z,top=9.):                               # the highest skin at that place
    a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]]; d=(b[:,2]-c[:,2])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,2]-c[:,2]); ok=np.abs(d)>1e-9; d=np.where(ok,d,1)
    u=((b[:,2]-c[:,2])*(x-c[:,0])+(c[:,0]-b[:,0])*(z-c[:,2]))/d; w=((c[:,2]-a[:,2])*(x-c[:,0])+(a[:,0]-c[:,0])*(z-c[:,2]))/d; q=ok&(u>=0)&(w>=0)&(u+w<=1); y=(u*a[:,1]+w*b[:,1]+(1-u-w)*c[:,1])[q]; y=y[y<top]
    return float(y.max()) if len(y) else None
if __name__=='__main__':
    out,mp,dl,di,vl,vi,*places=sys.argv[1:]; D=demon(mp); _,_,ids=motlist(dl); i,f=di.split(':'); m=ids[int(i)]; B=m.bones or bones_of(ids); W=world(B,local(m,np.array([float(f)])))
    dv=skin(D,W,0); dv=dv-W['root'][0][0]*[1,0,1]; print('demon',m.name,'skin',np.round(dv.min(0),2),np.round(dv.max(0),2))
    _,_,vs=motlist(vl); i,f=vi.split(':'); vm=vs[int(i)]; vm.bones=vm.bones or bones_of(vs); VW=world(vm.bones,local(vm,np.array([float(f)]))); ps=[(v*[-1,1,-1],t,c,g) for v,t,c,g in parts(vm,[float(f)],blade=False)[0]]; feet=[(VW[k][0][0]-VW['root'][0][0]*[1,0,1])*[-1,1,-1] for k in('L_Foot','R_Foot','L_Toe','R_Toe') if k in VW]; low=min(float(v.min(0)[1]) for v,_,_,_ in ps[:1])
    mid=np.mean(feet,0); cols=np.tile([150,95,90],(len(dv),1)).astype(float); S=460; vws=('right','fr','front','clip'); o=Image.new('RGB',(S*len(vws),S*len(places)),'white')
    for r,pl in enumerate(places):
        name,j=pl.split('='); j,*off=j.split(':'); off=np.array([float(x) for x in off[0].split(',')]) if off else np.zeros(3); J=W[j][0][0]-W['root'][0][0]*[1,0,1]+off
        ys=[(under(dv,D['tri'],J[0]+q[0]-mid[0],J[2]+q[2]-mid[2]),q) for q in feet]; lift=np.array([J[0]-mid[0],0,J[2]-mid[2]]); L=[y-(q[1]-min(p[1] for p in feet))-low for y,q in ys if y is not None]; lift[1]=float(np.mean(sorted(L)[-2:])); print('   each foot, toe in the air (+) or in her (-):',[round(float(lift[1]-x),2) for x in L])
        print(name,'skin under his feet and toes',[y and round(y,2) for y,_ in ys],'his root from',j,np.round(lift+[0,0,0]-(W[j][0][0]-W['root'][0][0]*[1,0,1]),3)); al=[(dv,D['tri'],cols,np.full(len(dv),6))]+[(v+lift,t,c,g) for v,t,c,g in ps]
        for c,v in enumerate(vws): x=Image.fromarray(draw(al,v,S,span=5.6,mid=2.3)[0]); ImageDraw.Draw(x).text((8,6),name+'  '+v,fill=(160,0,0)); o.paste(x,(c*S,r*S))
    o.save(out)
