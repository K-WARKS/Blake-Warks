import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from mot import *
_,_,ids=motlist(sys.argv[1])
for i in map(int,sys.argv[2].split(',')):
    m=ids[i]
    r=[t for k,t in m.tr.items() if True]
    root=m.tr.get('root') or r[0]; t=root['t']; print(i,m.name,m.frames,list(m.tr)[:2], 'idx',t.idx.tolist()[:14],'z',np.round(t.v[:,2],2).tolist()[::max(1,len(t.v)//14)],'end',np.round(t.v[-1],3))
