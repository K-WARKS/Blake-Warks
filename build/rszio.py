"""RSZ blocks (the objects in prefabs, scenes and user files of DMC5) read into fields and written again, byte for byte the same if nothing is changed; and prefabs (.pfb.16) put together from objects.
An instance is [type hash, crc, fields, raw userdata or None]; fields: name -> value, or list of values for arrays; a value is the field's bytes, or a str (String, Resource), or Ref(instance number) for references to other instances.
python3 build/rszio.py <rszdmc5.json> <file ...>   checks that each file's blocks come out the same"""
import json, struct, sys

class Ref(int): pass
AL = lambda p, a: (p + a - 1) // a * a
REFS, TEXTS = ('Object', 'UserData'), ('String', 'Resource')

def read(d, b, R):                                       # b: where the block begins in d; the data is aligned to places in the file
    magic, ver, nobj, ninst, nud, res = struct.unpack_from('<6I', d, b); io, do, uo = struct.unpack_from('<3Q', d, b + 24); assert magic == 0x5a5352
    objs = list(struct.unpack_from('<%di' % nobj, d, b + 48)); heads = [struct.unpack_from('<II', d, b + io + 8 * i) for i in range(ninst)]; ud = {}
    for k in range(nud): iid, h, jh, size, so = struct.unpack_from('<iIIIQ', d, b + uo + 24 * k); ud[iid] = (jh, d[b + so:b + so + size], (b + so) % 16)
    pos, out = b + do, []
    for i, (h, c) in enumerate(heads):
        if i == 0 or i in ud: out.append([h, c, {}, ud.get(i)]); continue
        f = {}
        for e in R['%x' % h]['fields']:
            n, vals = 1, []
            if e['array']: pos = AL(pos, 4); n, = struct.unpack_from('<I', d, pos); pos += 4
            for _ in range(n):
                pos = AL(pos, e['align'])
                if e['type'] in TEXTS: l, = struct.unpack_from('<I', d, pos); vals.append(d[pos + 4:pos + 4 + 2 * l].decode('utf-16le')); pos += 4 + 2 * l
                else:
                    raw = d[pos:pos + e['size']]; pos += e['size']; vals.append(Ref(struct.unpack('<i', raw)[0]) if e['type'] in REFS else raw)
            f[e['name']] = vals if e['array'] else vals[0]
        out.append([h, c, f, None])
    return objs, out, (ver, res), pos - b

def write(b, objs, inst, R, ver=(8, 0)):                 # b: where the block will stand in the file (its data is aligned to that)
    nud = [i for i, x in enumerate(inst) if x[3]]; o = bytearray(); at = lambda: b + len(o)
    def pad(a): o.extend(bytes(AL(at(), a) - at()))
    o += struct.pack('<6I', 0x5a5352, ver[0], len(objs), len(inst), len(nud), ver[1]) + bytes(24) + struct.pack('<%di' % len(objs), *objs)
    io = len(o); [o.extend(struct.pack('<II', x[0], x[1])) for x in inst]; pad(16); uo = len(o); o += bytes(24 * len(nud)); pad(16)
    for k, i in enumerate(nud):
        jh, raw, _ = inst[i][3]; pad(16); struct.pack_into('<iIIIQ', o, uo + 24 * k, i, inst[i][0], jh, len(raw), len(o)); o += raw
    pad(16); do = len(o); struct.pack_into('<3Q', o, 24, io, do, uo)
    for h, c, f, u in inst[1:]:
        if u: continue
        for e in R['%x' % h]['fields']:
            vals = f[e['name']]
            if e['array']: pad(4); o += struct.pack('<I', len(vals))
            else: vals = [vals]
            for v in vals:
                pad(e['align'])
                if isinstance(v, str): o += struct.pack('<I', len(v)) + v.encode('utf-16le')
                elif isinstance(v, Ref): o += struct.pack('<i', v)
                else: assert len(v) == e['size'], (R['%x' % h]['name'], e['name']); o += v
    return bytes(o)

def pfb(d):                                              # a prefab: objects (object number, parent's number, components), references from component to object, files it needs, the block
    assert d[:4] == b'PFB\0'; n, nr, nref = struct.unpack_from('<3I', d, 4); ro, so, do = struct.unpack_from('<3Q', d, 16)
    gos = [struct.unpack_from('<3i', d, 40 + 12 * i) for i in range(n)]; refs = [struct.unpack_from('<4i', d, ro + 16 * i) for i in range(nref)]; p, files = so, []
    for _ in range(nr):
        e = p
        while d[e:e + 2] != b'\0\0': e += 2
        files.append(d[p:e].decode('utf-16le')); p = e + 2
    return gos, refs, files, do

def make(gos, refs, files, objs, inst, R, ver=(8, 0)):
    o = bytearray(b'PFB\0' + struct.pack('<3I', len(gos), len(files), len(refs)) + bytes(24)); [o.extend(struct.pack('<3i', *g)) for g in gos]
    ro = len(o); [o.extend(struct.pack('<4i', *r)) for r in refs]; so = len(o); [o.extend(f.encode('utf-16le') + b'\0\0') for f in files]; do = len(o); struct.pack_into('<3Q', o, 16, ro, so, do)
    return bytes(o + write(do, objs, inst, R, ver))

# The same as things that point at each other, to take parts out of one file and put them into another
LISTS = {('via.motion.Motion', 'v14'), ('via.motion.ConstraintJoints', 'v4'), ('via.physics.RequestSetCollider', 'v4'), ('via.motion.MotionFsm2', 'v1')}      # lists of instance numbers that the layouts only know as data
class Thing:
    def __init__(s, name, h, c, f, u): s.name, s.h, s.c, s.f, s.u = name, h, c, f, u
    def copy(s): return Thing(s.name, s.h, s.c, {k: v.copy() if isinstance(v, Thing) else [y.copy() if isinstance(y, Thing) else y for y in v] if isinstance(v, list) else v for k, v in s.f.items()}, s.u)

def things(objs, inst, R):                               # the objects of a file (game objects and components) as things
    T = [None] + [Thing(R['%x' % h]['name'], h, c, f, u) for h, c, f, u in inst[1:]]; to = lambda i: T[i] if i else None
    for t in T[1:]:
        t.f = {k: [to(struct.unpack('<i', y)[0]) if (t.name, k) in LISTS else to(y) if isinstance(y, Ref) else y for y in v] if isinstance(v, list) else to(v) if isinstance(v, Ref) else v for k, v in t.f.items()}
    return [T[i] for i in objs]

def flat(obs, R):                                        # and back: what a thing points at stands before it
    inst, n = [[0, 0, {}, None]], {}
    def put(t):
        if id(t) in n: return n[id(t)]
        f = {}
        for k, v in t.f.items():
            num = lambda y: put(y) if y is not None else 0; refs = {e['name'] for e in R['%x' % t.h]['fields'] if e['type'] in REFS} if not t.u else set()
            f[k] = [struct.pack('<i', num(y)) for y in v] if (t.name, k) in LISTS else [Ref(num(y)) if k in refs else y for y in v] if isinstance(v, list) else Ref(num(v)) if k in refs else v
        inst.append([t.h, t.c, f, t.u]); n[id(t)] = len(inst) - 1; return n[id(t)]
    return [put(t) for t in obs], inst

if __name__ == '__main__':
    R = json.load(open(sys.argv[1]))
    for p in sys.argv[2:]:
        d = open(p, 'rb').read(); b = d.find(b'RSZ\0'); objs, inst, ver, end = read(d, b, R); w = write(b, objs, inst, R, ver); same = d[b:b + len(w)] == w
        first = next((i for i, (x, y) in enumerate(zip(d[b:], w)) if x != y), None); print('same' if same else 'DIFFERS at 0x%x' % first, len(w), len(d) - b, p.split('/')[-1], 'userdata', sum(1 for x in inst if x[3]))
        o2, i2 = flat(things(objs, inst, R), R); print('   as things', 'same' if write(b, o2, i2, R, ver) == w else 'other order')
        if d[:4] == b'PFB\0': gos, refs, files, do = pfb(d); m = make(gos, refs, files, objs, inst, R, ver); print('   prefab', 'same' if m == d else 'differs at %s' % next((hex(i) for i, (x, y) in enumerate(zip(d, m)) if x != y), 'the end'), len(d), len(m), refs[:4])
