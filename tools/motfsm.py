"""Read and write .motfsm2.31 (DMC5's state machines), and add states to them by cloning. How to use it: docs/STATE_MACHINES.md.

    from motfsm import Fsm
    f = Fsm(open(path,'rb').read(), json.load(open('rszdmc5.json')))
    s = f.clone('DamageWindU', 'ComeBackU', parent='root')      # a new state with the same actions and transitions, all with ids of their own
    f.action(s, 'Fsm2ActionPlayMotion').set(v3_BankID=191, v4_MotionID=70)
    f.blend(s, 0, 12.0)                                         # frames of its first transition's blend, in an entry of its own
    open(out,'wb').write(f.save())

    python3 motfsm.py <rszdmc5.json> check <file ...>           # writes each back unchanged, compares byte by byte, and proves the pointer list
    python3 motfsm.py <rszdmc5.json> show <file> <state ...>    # a state as this file reads it

Only the parts that a new state touches are taken apart (nodes, the actions', conditions' and events' objects, strings, transition map and data); the rest is copied as it is. What lies
behind the strings (user variables) has offsets from the start of the tree: they are moved, and check() proves that none is missed."""
import json, struct, sys

HEAD = ['node', 'action', 'selector', 'selcaller', 'cond', 'event', 'exprcond', 'saction', 'sselc', 'scond', 'sevent', 'sexpr', 'string', 'res', 'var', 'basevar', 'pfb']
STATIC = 0x40000000                                      # flag in an index: it counts in the static objects (scond), not in cond
NONE = 0xffffffff
pad = lambda b, n=16: b + bytes(-len(b) % n)

def murmur3(name, seed=0xffffffff):                      # via.murmur_hash.calc32: the engine's hash of a name (UTF-16)
    b = name.encode('utf-16le'); m = 0xffffffff; h = seed
    rot = lambda x, r: ((x << r) | (x >> (32 - r))) & m
    for i in range(0, len(b) // 4 * 4, 4): h = (rot(h ^ rot(int.from_bytes(b[i:i + 4], 'little') * 0xcc9e2d51 & m, 15) * 0x1b873593 & m, 13) * 5 + 0xe6546b64) & m
    t = b[len(b) // 4 * 4:]
    if t: h ^= rot(int.from_bytes(t, 'little') * 0xcc9e2d51 & m, 15) * 0x1b873593 & m
    h ^= len(b); h ^= h >> 16; h = h * 0x85ebca6b & m; h ^= h >> 13; h = h * 0xc2b2ae35 & m; return h ^ h >> 16

class Obj:                                               # one object of an RSZ block: its type and the raw values of its fields
    def __init__(s, t, h, crc, v): s.t, s.h, s.crc, s.v = t, h, crc, v
    @property
    def name(s): return s.t['name'].split('.')[-1]
    def field(s, k):
        for i, f in enumerate(s.t['fields']):
            if f['name'] == k: return i, f
        raise KeyError('%s has no field %s' % (s.t['name'], k))
    FM = {'Bool': '<?', 'F32': '<f', 'S32': '<i', 'U32': '<I', 'Object': '<i', 'UserData': '<i', 'Enum': '<i'}
    def get(s, k): i, f = s.field(k); return struct.unpack(s.FM[f['type']], s.v[i][0])[0] if f['type'] in s.FM else s.v[i]
    def set(s, **kw):
        for k, x in kw.items():
            i, f = s.field(k); assert not f['array'], k; s.v[i] = [struct.pack(s.FM[f['type']], x)]
        return s
    def refs(s): return [i for i, f in enumerate(s.t['fields']) if f['type'] in ('Object', 'UserData')]

class Rsz:                                               # an RSZ block, taken apart so that objects can be added
    def __init__(s, d, R):
        s.R = R; s.magic, s.ver, nobj, ninst, nud, s.res = struct.unpack_from('<6I', d, 0); io, do, uo = struct.unpack_from('<3Q', d, 24)
        s.objs = list(struct.unpack_from('<%di' % nobj, d, 48)); s.info = [struct.unpack_from('<II', d, io + 8 * i) for i in range(ninst)]
        s.uo = uo; s.ud, s.udraw = nud, d[uo:do]; s.udz = 24 if nud and uo + 24 * nud <= do and struct.unpack_from('<Q', d, uo + 8)[0] > NONE else 16      # user data in the file itself, or by path
        s.udinst = {struct.unpack_from('<i', d, uo + s.udz * k)[0] for k in range(nud)}; s.inst = [None]; p = do
        for i, (h, c) in enumerate(s.info):
            if not i: continue
            t = R['%x' % h]; v = []
            if i in s.udinst: s.inst.append(Obj(t, h, c, None)); continue
            for f in t['fields']:
                n = 1
                if f['array']: p = (p + 3) // 4 * 4; n, = struct.unpack_from('<I', d, p); p += 4
                x = []
                for _ in range(n):
                    p = -(-p // f['align']) * f['align']; z = f['size']
                    if f['type'] in ('String', 'Resource'): k, = struct.unpack_from('<I', d, p); z = 4 + 2 * k
                    x.append(d[p:p + z]); p += z
                v.append(x)
            s.inst.append(Obj(t, h, c, v))
        s.end = p
    def save(s):
        n = len(s.objs); io = 48 + 4 * n; o = bytearray(48) + struct.pack('<%di' % n, *s.objs)      # the instances follow at once, only user data and values begin at 16
        for i, x in enumerate(s.inst): o += struct.pack('<II', *((x.h, x.crc) if x else s.info[0]))
        o = pad(o); ud = bytearray(s.udraw); uo = len(o)
        for k in range(s.ud): q = s.udz * k + s.udz - 8; a, = struct.unpack_from('<Q', ud, q); struct.pack_into('<Q', ud, q, a + uo - s.uo)
        o += ud; do = len(o)
        for x in s.inst[1:]:
            if x.v is None: continue
            for f, v in zip(x.t['fields'], x.v):
                if f['array']: o = pad(o, 4) + struct.pack('<I', len(v))
                for b in v: o = pad(o, f['align']) + b
        struct.pack_into('<6I3Q', o, 0, s.magic, s.ver, n, len(s.inst), s.ud, s.res, io, do, uo); return bytes(o)
    def copy(s, i, made=None):                           # an object with all that it points to; user data is shared
        made = {} if made is None else made
        if i in made or i <= 0: return made.get(i, i)
        x = s.inst[i]
        if x.v is None: return i
        y = Obj(x.t, x.h, x.crc, [list(v) for v in x.v])
        for k in x.refs(): y.v[k] = [struct.pack('<i', s.copy(struct.unpack('<i', b)[0], made)) for b in y.v[k]]
        s.inst.append(y); made[i] = len(s.inst) - 1; return made[i]

class Node: pass

class Fsm:
    def __init__(s, d, R):
        s.d, s.R = d, R; ver, magic, _, b, mp, dt, ti, nm, nd, s.start, s.x = struct.unpack_from('<I4sQ4Q4I', d, 0); assert (ver, magic, b) == (31, b'mfs2', 64)
        s.O = dict(zip(HEAD, struct.unpack_from('<17Q', d, b + 8))); order = sorted(s.O.values()) + [ti - b]
        s.sec = {k: d[b + o:b + order[order.index(o) + 1]] for k, o in s.O.items()}
        s.map = [struct.unpack_from('<2I', d, mp + 8 * i) for i in range(nm)]; s.data = [d[dt + 24 * i:dt + 24 * i + 24] for i in range(nd)]; s.ti = ti; s.b = b
        n, = struct.unpack_from('<I', s.sec['string']); s.strings = s.sec['string'][4:4 + 2 * n]
        s.nodes = s.readNodes(s.sec['node']); s.rsz = {}
        for k in ('action', 'saction', 'cond', 'scond', 'event', 'sevent'):
            s.rsz[k] = Rsz(s.sec[k], R)
    # nodes
    def readNodes(s, d):
        p = 0; out = []
        def I(f):
            nonlocal p; v = struct.unpack_from('<' + f, d, p); p += struct.calcsize('<' + f); return list(v)
        for _ in range(I('I')[0]):
            N = Node(); N.id = I('2I'); N.nameAt = I('I')[0]; N.parent = I('2I'); k = I('i')[0]; N.ch = [I('%dI' % k) for _ in range(3)] if k > 0 else [[], [], []]
            N.sel = I('I')[0]; k = I('i')[0]; N.calls = I('%dI' % k) if k > 0 else []; N.scc = I('I')[0]; k = I('i')[0]; N.act = [I('%dI' % k) for _ in range(2)] if k > 0 else [[], []]
            N.prio = I('i')[0]; N.attr, N.work = I('2H')
            if N.attr & 0x20: N.hash = I('2I'); k = I('i')[0]; N.tags = I('%dI' % k) if k > 0 else []; N.flags = I('2B')
            k = I('i')[0]; N.ev = []; N.st = [[] for _ in range(5)]
            if k > 0:
                for _ in range(k): e = I('i')[0]; N.ev.append(I('%dI' % e) if e > 0 else [])
                N.st = [I('%dI' % k) for _ in range(5)]
            k = I('i')[0]; N.tr = [I('%dI' % k) for _ in range(3)] if k > 0 else [[], [], []]
            if not N.attr & 4: k = I('i')[0]; N.all = [I('%dI' % k) for _ in range(5)] if k > 0 else [[] for _ in range(5)]
            N.ref = I('I')[0]; out.append(N)
        s.exId = [I('%dI' % I('I')[0]) for _ in range(2)]; s.extra = d[p:].strip(b'\0'); return out      # after the last node: the second half of the id of each action and each static action
    def writeNodes(s):
        o = bytearray(); W = lambda f, *v: o.extend(struct.pack('<' + f, *v))
        def L(rows): W('i', len(rows[0])); [W('%dI' % len(r), *r) for r in rows]
        W('I', len(s.nodes))
        for N in s.nodes:
            W('2I', *N.id); W('I', N.nameAt); W('2I', *N.parent); L(N.ch); W('I', N.sel); L([N.calls]); W('I', N.scc); L(N.act); W('i', N.prio); W('2H', N.attr, N.work)
            if N.attr & 0x20: W('2I', *N.hash); L([N.tags]); W('2B', *N.flags)
            W('i', len(N.st[0]))
            for e in N.ev: L([e])
            for r in N.st: W('%dI' % len(r), *r)
            L(N.tr)
            if not N.attr & 4: L(N.all)
            W('I', N.ref)
        for k, e in zip(('action', 'saction'), s.exId): n = len(s.rsz[k].objs); L([e + [0] * (n - len(e))])
        return bytes(o)
    def name(s, N): z = e = 2 * N.nameAt; z = next(i for i in range(e, len(s.strings), 2) if s.strings[i:i + 2] == b'\0\0') if b'\0\0' in s.strings[e:] else len(s.strings); return s.strings[e:z].decode('utf-16le')
    def path(s, N): p = s.byId(*N.parent) if N.parent[0] != NONE else None; return s.name(N) if p is None or p is s.nodes[0] else s.path(p) + '.' + s.name(N)
    def byId(s, i, ex=0):                                # an id has two halves: a state copied by Capcom's editor keeps the first and counts the second (86 of Nero's)
        if len(s.__dict__.get('ids', ())) != len(s.nodes): s.ids = {tuple(N.id): N for N in s.nodes}; assert len(s.ids) == len(s.nodes), 'an id twice'
        return s.ids[i, ex]
    def state(s, path): r = [N for N in s.nodes if s.path(N) == path]; assert len(r) == 1, (path, len(r)); return r[0]
    # objects
    def actions(s, N):                                   # (id, block, instance number, object) of a state's actions
        ids = {(s.rsz[k].inst[i].get('v1_ID'), e[n] if n < len(e) else 0): (k, i, s.rsz[k].inst[i]) for k, e in zip(('action', 'saction'), s.exId) for n, i in enumerate(s.rsz[k].objs)}; return [(a, *ids[a, x]) for a, x in zip(*N.act)]
    def action(s, N, name): r = [o for _, _, _, o in s.actions(N) if o.name == name]; assert len(r) == 1, (name, len(r)); return r[0]
    def curve(s, N, name, field, keys):                  # keys of one of an action's curves: [(time, value), ...] with the slopes the game's curves have where nothing is said, or [(time, value, word)]
        o = s.action(N, name); c = s.rsz['action'].inst[o.get(field)]; assert c.name == 'AnimationCurve'
        c.v[0] = [struct.pack('<fHe8x', v, *(w or [0x0003]), t) for t, v, *w in keys]
    def keys(s, N, name, field): c = s.rsz['action'].inst[s.action(N, name).get(field)]; return [(struct.unpack_from('<e', k, 6)[0], struct.unpack_from('<f', k)[0], struct.unpack_from('<H', k, 4)[0], k[8:].hex()) for k in c.v[0]]
    def _object(s, index, plain, static, change=None):   # clone a condition or an event by its index in a transition
        if index == NONE or index & ~STATIC > 0xffff: return index
        r = s.rsz[static if index & STATIC else plain]; i = r.copy(r.objs[index & 0xffff]); r.objs.append(i)
        if change: change(r.inst[i])
        return index & STATIC | len(r.objs) - 1
    def _id(s, text):                                    # an id that nothing in the file has yet
        have = {N.id[0] for N in s.nodes} | {a for N in s.nodes for a in N.act[0]} | {k for k, _ in s.map}; h = murmur3(text)
        while h in have or h in (0, NONE): h = h + 1 & NONE
        return h
    # a new state
    def clone(s, src, name, parent=None):
        """a copy of the state src (its path, 'Damage.DamageWindU') as the last child of parent ('root', or a path; else src's own): actions with their curves, transitions with their
        conditions, events and blends, tags. Everything has ids of its own. A state without children only."""
        A = s.state(src); assert not A.ch[0] and not A.tr[0], src + ' has children'; assert not getattr(A, 'all', [[]])[0]
        P = s.byId(*A.parent) if parent is None else s.nodes[0] if parent == 'root' else s.state(parent); full = name if P is s.nodes[0] else s.path(P) + '.' + name
        assert full not in [s.path(N) for N in s.nodes], full + ' is there already'
        N = Node(); N.__dict__.update({k: [list(r) if isinstance(r, list) else r for r in v] if isinstance(v, list) else v for k, v in A.__dict__.items()})
        N.id = [s._id('state.' + full), 0]; N.nameAt = len(s.strings) // 2; s.strings += name.encode('utf-16le') + b'\0\0'; N.parent = list(P.id)
        if A.attr & 0x20: assert A.hash == [murmur3(s.name(A)), murmur3(s.path(A))], 'the names are hashed otherwise here'; N.hash = [murmur3(name), murmur3(full)]
        for i, (a, k, inst, o) in enumerate(s.actions(A)):
            r = s.rsz[k]; j = r.copy(inst); r.objs.append(j); n = N.id[0] if a == A.id[0] else s._id('action.%s.%d' % (full, i)); r.inst[j].set(v1_ID=n); N.act[0][i], N.act[1][i] = n, 0
        where = dict(s.map)
        for i, m in enumerate(A.st[2]):
            new = s._id('transition.%s.%d' % (full, i))
            def change(o): o.set(v0_ID=new if o.get('v0_ID') == m else s._id('condition.%s.%d' % (full, i)))      # the game's motion conditions carry the id of their transition
            N.st[1][i] = s._object(A.st[1][i], 'cond', 'scond', change)
            if m in where: s.map = sorted(s.map + [(new, where[m])]); N.st[2][i] = new
            N.ev[i] = [s._object(e, 'event', 'sevent') for e in A.ev[i]]
        for r, v in zip(P.ch, (N.id[0], N.id[1], NONE)): r.append(v)
        at = max(i for i, x in enumerate(s.nodes) if x.parent == P.id); s.nodes.insert(at + 1, N); return N        # after its brothers, as the game's lists have it
    def blend(s, N, i=0, frames=None):                   # frames of a transition's blend; the entry is copied first, others may share it
        k = next(j for j, (m, _) in enumerate(s.map) if m == N.st[2][i]); e = s.data[s.map[k][1]]
        if frames is None: return struct.unpack_from('<f', e, 16)[0]
        s.data.append(e[:16] + struct.pack('<f', frames) + e[20:]); s.map[k] = (N.st[2][i], len(s.data) - 1)
    def save(s):
        assert not s.extra, 'something unknown after the nodes: this file can only be read'; sec = dict(s.sec); sec['node'] = pad(s.writeNodes()); b = s.b
        for k, r in s.rsz.items(): sec[k] = pad(r.save())
        out = bytearray(b + 0x90); off = {}; order = sorted(HEAD, key=lambda k: s.O[k])
        for k in order[:order.index('string')]: off[k] = len(out) - b; out += sec[k]
        off['string'] = len(out) - b; first = b + s.O['res']; t = s.strings
        while (len(out) + 4 + len(t) - first) % 16: t += b'\0\0'                                                 # what follows keeps its place within 16 bytes
        out += struct.pack('<I', len(t) // 2) + t; move = len(out) - first; tail = bytearray(s.d[first:s.ti + 16])
        for o in set(s.pointers()): v, = struct.unpack_from('<Q', tail, o - first); struct.pack_into('<Q', tail, o - first, v + move)
        for k in ('res', 'var', 'basevar'): off[k] = s.O[k] + move
        out += tail; mp = len(out); out += b''.join(struct.pack('<2I', *x) for x in s.map); out = bytearray(pad(out)); dt = len(out); out += b''.join(s.data)
        struct.pack_into('<I4sQ4Q4I', out, 0, 31, b'mfs2', 0, b, mp, dt, s.ti + move, len(s.map), len(s.data), s.start, s.x)
        out[b:b + 8] = s.d[b:b + 8]; struct.pack_into('<17Q', out, b + 8, *(off[k] for k in HEAD)); return bytes(out)

    # all offsets behind the strings, as places in the file
    def pointers(s):
        d, b = s.d, s.b; P = []; s.plain = set(); u = lambda f, o: struct.unpack_from('<' + f, d, o)
        def ptr(o):
            v, = u('Q', o)
            if v: P.append(o)
            return v + b if v else 0
        def uvar(o):
            assert d[o + 4:o + 8] == b'uvar', hex(o); ptr(o + 8); data = ptr(o + 16); emb = ptr(o + 24); hsh = ptr(o + 32); n, ne = u('2H', o + 52)
            if hsh: [ptr(hsh + 8 * i) for i in range(4)]
            for i in range(n):
                q = data + 48 * i; ptr(q + 16); ptr(q + 24); ex = ptr(q + 32)
                if not ex: continue
                nodes = ptr(ex); ptr(ex + 8); s.plain.add(ex + 16); cnt, = u('H', ex + 16)
                for k in range(cnt):
                    a = nodes + 32 * k; s.plain.add(a + 24); ptr(a); par = ptr(a + 8); ptr(a + 16); m, = u('H', a + 26)
                    for j in range(m):
                        ty, = u('I', par + 16 * j + 4)
                        if ty == 0x14: ptr(par + 16 * j + 8)
            for i in range(ne): uvar(ptr(emb + 8 * i))
        uvar(b + s.O['var']); base = b + s.O['basevar']; n, = u('I', base); s.nbase = n
        for i in range(n): uvar(ptr(base + 4 + 8 * i))
        P.append(s.ti); return P

def check(f, R):
    d = open(f, 'rb').read(); s = Fsm(d, R); bad = []
    for k, r in s.rsz.items():
        if pad(r.save()) != s.sec[k]: bad.append(k)
    if pad(s.writeNodes()) != s.sec['node']: bad.append('node')
    if s.save() != d: bad.append('file')
    lo, hi = s.O['res'], s.ti - s.b; P = set(s.pointers()); first = s.b + lo      # everything behind the strings that could be an offset must be in the list
    P0 = s.b + s.O['var']; B0 = s.b + s.O['basevar']; near = lambda o: P0 <= o < P0 + 64 or B0 <= o < B0 + 4 + 8 * s.nbase      # offsets lie at 8, but for the first header and the base list
    odd = [o for o in range(first, s.ti - 7) if (o % 8 == 0 or near(o)) and o not in P and o not in s.plain and lo <= struct.unpack_from('<Q', d, o)[0] < hi]; return s, bad, len(P), odd

if __name__ == '__main__':
    R = json.load(open(sys.argv[1]))
    if sys.argv[2] == 'check':
        for f in sys.argv[3:]:
            try: s, bad, n, odd = check(f, R)
            except Exception as e: print('%-45s %s: %s' % (f.split('/')[-1], type(e).__name__, str(e)[:120])); continue
            print('%-45s %5d states, written back %s; %d offsets, %d unexplained %s' % (f.split('/')[-1], len(s.nodes), 'DIFFERS: ' + ' '.join(bad) if bad else 'byte for byte', n, len(odd), [hex(o) for o in odd[:4]]))
    else:
        s = Fsm(open(sys.argv[3], 'rb').read(), R)
        for p in sys.argv[4:]:
            N = s.state(p); print('#', p, hex(N.id[0]), 'tags', [hex(t) for t in getattr(N, 'tags', [])])
            for a, k, i, o in s.actions(N): print('  ', k, hex(a), o.name, {f['name']: o.get(f['name']) for f in o.t['fields'] if f['type'] in o.FM and not f['array']})
            for i, t in enumerate(N.st[0]): print('   ->', s.path(s.byId(t, N.st[3][i])), 'condition', hex(N.st[1][i]), 'transition', hex(N.st[2][i]), 'blend', s.blend(N, i) if N.st[2][i] in dict(s.map) else None)
