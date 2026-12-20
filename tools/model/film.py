"""a film of motions in a row on V's model: python3 film.py <out.mp4> <motlist> <id:from:to:blend ...>; three sides, slow (a quarter) and then twice at full speed"""
import sys, subprocess; from body import *
_,_,ids=motlist(sys.argv[2]); st=[tuple(float(x) if k else int(x) for k,x in enumerate(a.split(':'))) for a in sys.argv[3:]]; m=Chain(ids,st); ps=parts(m,list(range(len(m.tags)))); S=480; im=[]
for p,t in zip(ps,m.tags):
    o=Image.new('RGB',(S*3,S))
    for k,v in enumerate(('clip','right','top')): o.paste(Image.fromarray(draw(p,v,S,span=2.7,mid=.95)[0]),(k*S,0))
    ImageDraw.Draw(o).text((8,6),t.replace('@',' frame ').replace('.0',''),fill=(160,0,0)); im.append(np.asarray(o).tobytes())
f=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(S*3,S),'-r','60','-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','18',sys.argv[1]],stdin=subprocess.PIPE)
for x in [i for i in im for _ in range(4)]+(im+[im[-1]]*20)*2: f.stdin.write(x)
f.stdin.close(); f.wait()
