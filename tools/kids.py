# python3 kids.py <motlist> <motion> : AnimationMoveTrack's Position as curves (a Vec3 property's numbers are the first of its children and how many)
import sys,struct; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__))); from mot import *
_,_,ids=motlist(sys.argv[1])
for i in map(int,sys.argv[2:]):
    m=ids[i]
    for c in clips(m):
        for t in c['T']:
            if 'AnimationMove' not in t['name']: continue
            for p in c['P'][t['pi']:t['pi']+t['pc']]:
                if p['name'] in('Position','ExPosition') and p['cm']==3:
                    for q in c['P'][p['cs']:p['cs']+3]: print(i,p['name'],q['name'],q['ty'],[(k[0],round(struct.unpack('<d',k[4])[0],3) if q['ty'] in(10,11) else k[4].hex(),k[1]) for k in c['K'][q['cs']:q['cs']+max(q['cm'],q['cnt'])]])
