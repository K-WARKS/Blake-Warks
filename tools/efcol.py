"""python3 tools/efcol.py <efx ...>: emitter groups, and per layer its type, colours, light and spread, pictures"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'build'))
from build_sword_colours import *
import glob,re
for f in sys.argv[1:]:
    d=open(f,'rb').read(); print(f); n,w,t=groups(d); print(n,[(a,b[1]) for a,b in zip(w,t)])
    for nm,a,b in layers(d):
        for k,o in colours(d,a,b): print(' ',nm,k,[d[x:x+4].hex() for x in o],[round(v,4) for v in struct.unpack_from('<2f',d,o[1]+4)], [p[-60:] for p in re.findall(r'[\x20-\x7e]{12,}',d[a:b].decode('utf-16le','ignore')+d[a+1:b].decode('utf-16le','ignore'))])
