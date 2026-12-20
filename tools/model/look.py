"""frames of motions side by side on V's model: python3 look.py <out.png> <motlist> <id:frame,frame,...> <view,view,...>   (front back right left top clip fr fl); several at once: more pairs"""
import sys; from body import *
_,_,ids=motlist(sys.argv[2]); S=330; R=[(int(a.split(':')[0]),[float(x) for x in a.split(':')[1].split(',')],v) for a,vs in zip(sys.argv[3::2],sys.argv[4::2]) for v in vs.split(',')]
o=Image.new('RGB',(S*max(len(f) for _,f,_ in R),S*len(R)),'white')
for r,(i,fr,v) in enumerate(R):
    for c,p in enumerate(parts(ids[i],fr)): x=Image.fromarray(draw(p,v,S,span=2.4,mid=.9)[0]); ImageDraw.Draw(x).text((6,4),'%d@%g %s'%(i,fr[c],v),fill=(160,0,0)); o.paste(x,(c*S,r*S))
o.save(sys.argv[1])
