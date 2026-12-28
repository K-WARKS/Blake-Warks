"""V on the Empusa Queen in her motions, on both models: python3 mounted.py [how much of her leaning he takes part in, 0.5] (in the folder with the files of the kit's outqueen.tgz) -> /tmp/s.png; the list of poses is at the end"""
import sys
argv=sys.argv; sys.argv=['x']
from body import *; from mount import *; from seat import *
D=demon('em0103.mesh.1808282334'); T=motlist('em0400_todome.motlist.85')[2]
L={n:motlist(f)[2] for n,f in (('basic','em0103basic.motlist.85'),('atk','em0103_atack.motlist.85'),('move','em0103_move.motlist.85'),('dmg','em0103_damage.motlist.85'))}
B=next(m.bones for m in L['atk'].values() if m and m.bones); PL=places(T,L['basic'],1,'Chest')
LEAN=float(argv[1]) if len(argv)>1 else .5
VIEW.update(side=(-90,6),q=(-38,14),cam=(180,16))
VB=T[1010].bones
def slq(a,b,k): return slerp(np.array([a]),np.array([b]),np.array([k]))[0]
w0=world(VB,local(T[1010],np.array([0.]))); jw=at(T,10,0,'JoeU'); FOOT=np.mean([rot(inv(jw[1]),w0[k][0][0]-jw[0]) for k in('L_Toe','R_Toe')],0)
def jaw(W,spot,lean):
    C=(W['Chest'][0][0],W['Chest'][1][0]); rel,idle=PL[spot]; full=put(C,rel); foot=full[0]+rot(full[1],FOOT); r=W['root'][1][0]; f=rot(r,[0,0,1]); y=np.arctan2(f[0],f[2]); lev=mul(np.array([0,np.sin(y/2),0,np.cos(y/2)]),idle[1])
    q=slq(lev,full[1],lean); return foot-rot(q,FOOT),q
def scene(lst,i,f,vm,vf,bm,spot='crest',lean=LEAN):
    m=L[lst][i]; W=world(B,local(m,np.array([float(f)]))); dv=skin(D,W,0); J=jaw(W,spot,lean); R=put(J,seen(at(T,bm,vf,'JoeU'),at(T,vm,vf,'root')))
    mm=T[vm]; mm.bones=VB; VW=world(VB,local(mm,np.array([float(vf)]))); r0,q0=VW['root'][0][0],VW['root'][1][0]; q=mul(R[1],inv(q0)); M=mat((0,0,0),q)[:3,:3]
    ps=[((v+r0*[1,0,1]-r0)@M+R[0],t,c,g) for v,t,c,g in parts(mm,[float(vf)],blade=False)[0]]
    o=W['root'][0][0]*[1,0,1]; toes=[ (R[0]+rot(q,VW[k][0][0]-r0)) for k in('L_Toe','R_Toe')]; gap=[ (lambda y: None if y is None else round(float(t[1]-y),2))(under(dv,D['tri'],t[0],t[2])) for t in toes]
    al=[(dv-o,D['tri'],np.tile([128,88,86],(len(dv),1)).astype(float),np.full(len(dv),6))]+[(v-o,t,c,g) for v,t,c,g in ps]; up=rot(R[1],[0,1,0]); return al,gap,round(float(np.degrees(np.arccos(up[1]))))
def sheet2(out,items,views=('side','cam'),S=330):
    o=Image.new('RGB',(S*len(items),S*len(views)))
    for c,it in enumerate(items):
        al,gap,tilt=scene(*it); print(it,'toes over the skin',gap,'V tilts',tilt)
        for r,v in enumerate(views): x=Image.fromarray(draw(al,v,S,span=6.6,mid=2.6)[0]); ImageDraw.Draw(x).text((6,4),'%s %s@%s V%s'%(it[0],it[1],it[2],it[4]),fill=(160,0,0)); o.paste(x,(c*S,r*S))
    o.save(out)
if __name__=='__main__':
    R=1010; sheet2('/tmp/s1.png',[('basic',1,0,R,0,10),('atk',0,40,R,20,10),('atk',0,58,R,40,10),('atk',0,72,R,50,10),('atk',0,100,R,80,10)])
    sheet2('/tmp/s2.png',[('atk',5,100,R,0,10),('atk',5,130,R,30,10),('atk',5,156,R,50,10),('atk',60,48,R,70,10),('move',61,35,R,90,10)])
    sheet2('/tmp/s3.png',[('basic',155,90,1000,80,0),('basic',155,150,1000,118,0),('basic',155,230,R,60,10),('dmg',0,40,1040,40,40),('dmg',0,84,1040,84,40)])
    from PIL import Image
    a=[Image.open('/tmp/s%d.png'%k) for k in(1,2,3)]; o=Image.new('RGB',(a[0].width,sum(x.height for x in a))); y=0
    for x in a: o.paste(x,(0,y)); y+=x.height
    o.save('/tmp/s.png')
