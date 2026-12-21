"""Proof for motfsm.py: up to 12 states of each file are cloned to the root, saved and read again.   usage: python3 tools/test_motfsm.py <rszdmc5.json> <file.motfsm2.31 ...>
Every old state must say the same as before (actions, curves, conditions, blends), what the user variables' offsets point at must be the same, and saving again must change nothing."""
import json, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from motfsm import Fsm, NONE, STATIC, check
R = json.load(open(sys.argv[1])); u = struct.unpack_from; bad = 0
def norm(s,strip=()):
    """everything a tree says, without places in the file"""
    out={}
    for N in s.nodes:
        o=lambda k,i:(r:=s.rsz[k],r.inst[r.objs[i&0xffff]])[1]
        c=lambda i,p,q:i if i==NONE or i&~STATIC>0xffff else dump(s,q if i&STATIC else p,s.rsz[q if i&STATIC else p].objs[i&0xffff])
        m=dict(s.map)
        out[(s.path(N),*N.id)]=(N.ch if N is not s.nodes[0] else None,N.parent,N.attr,getattr(N,'tags',None),[(a,k,dump(s,k,i)) for a,k,i,_ in s.actions(N)],[(t,c(x,'cond','scond'),mm,s.data[m[mm]] if mm in m else None,a,b) for t,x,mm,a,b in zip(*N.st)],N.tr)
    return out
def dump(s,k,i):
    x=s.rsz[k].inst[i]
    if not x or x.v is None: return ('ud',i)
    return (x.t['name'],[tuple(dump(s,k,struct.unpack('<i',b)[0]) if f['type']=='Object' else b for b in v) for f,v in zip(x.t['fields'],x.v)])
def tail(s):                                             # what the offsets behind the strings point at, the offsets there left out
    d = bytearray(s.d); P = s.pointers(); at = [u('<Q', s.d, o)[0] + s.b for o in P]
    for o in P: struct.pack_into('<Q', d, o, 0)
    return [bytes(d[v:v + 48]) if v + 48 < s.ti else None for v in at]
for f in sys.argv[2:]:
    d = open(f, 'rb').read(); a, wrong, _, _ = check(f, R); s = Fsm(d, R); paths = [s.path(N) for N in s.nodes]
    leaf = [N for N in s.nodes if N.st[0] and N.act[0] and not N.ch[0] and not N.tr[0] and not getattr(N, 'all', [[]])[0] and paths.count(s.path(N)) == 1]; leaf = leaf[::max(1, len(leaf) // 12)]
    for i, N in enumerate(leaf):
        M = s.clone(s.path(N), 'UbwTest%d' % i, 'root')
        if M.st[2][0] in dict(s.map): s.blend(M, 0, 12.0); assert s.blend(M) == 12.0
    e = s.save(); t = Fsm(e, R); A, B = norm(a), norm(t); ids = [tuple(N.id) for N in t.nodes]
    r = dict(untouched=not wrong, old=all(B.get(k) == v for k, v in A.items()), new=len(B) - len(A) == len(leaf), variables=tail(a) == tail(t), again=t.save() == e, sorted=t.map == sorted(t.map), ids=len(set(ids)) == len(ids))
    print('ok  ' if all(r.values()) else 'FAIL', f.split('/')[-1], len(leaf), 'states cloned', [k for k, v in r.items() if not v]); bad += not all(r.values())
print('all passed' if not bad else '%d FAILED' % bad); sys.exit(bad > 0)
