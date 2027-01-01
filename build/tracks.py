"""The sequence tracks of a motion put together out of several (sounds, effects, windows): each motion keeps one `clip` of a kind (0 windows and hits, 1 sounds, 2 effects; none of the game's has two of a kind), so those of the parts become one, every key at its new time.
joined([(motion, when), ..]): when(frame) gives the new time, or None for a key that isn't played; gives the clips as { kind: clip }. put(buf, clips): writes them behind a motion's bytes and names them in its head."""
import struct
from mot import U, CT

def read(m, k):
    d, b = m.d, m.o; p = b + U(d, b + m.clip + 8 * k, 'Q')[0]; _, co, td, _, tn, use, kind = U(d, p, 'QQQIIII'); h = b + co; assert d[h:h + 8] == b'CLIP\x1b\0\0\0'
    nt, np, nk = U(d, h + 12, '3I'); H = U(d, h + 40, '12Q'); assert len(set(H[3:9])) == 1; cut = lambda a, size, n: [bytearray(d[b + a + size * i:b + a + size * (i + 1)]) for i in range(n)]
    return dict(kind=kind, use=use, guid=d[h + 24:h + 40], T=cut(H[0], 96, nt), P=cut(H[1], 112, np), K=cut(H[2], 40, nk), names=d[b + H[8]:b + H[9]], texts=d[b + H[9]:b + H[10]], F=cut(td, 16, tn))
def text(c, i): a = c['texts'][2 * i:]; return a[:next(k for k in range(0, len(a), 2) if a[k:k + 2] == b'\0\0')].decode('utf-16le')
def name(c, t): o, = struct.unpack_from('<Q', t, 64); return c['names'][o:c['names'].index(b'\0', o)].decode()
def texts(c, i, K):                                      # what the keys under a property say
    cs, cm = struct.unpack_from('<QH', c['P'][i], 72); kind = c['P'][i][20]
    return {x for j in range(cs, cs + cm) for x in texts(c, j, K)} if kind in CT else {text(c, struct.unpack_from('<Q', k, 16)[0]) for k in K[cs:cs + cm]} if kind in (12, 13) else set()
def retimed(c, when, ends=None, out=(), only=()):                 # every key at its new time; ends: (first, last) of the new times for what lasts from key to key; out: tracks that say one of these are left out; only: all others are
    his = when; K, c = c['K'], dict(c, T=[bytearray(x) for x in c['T']], P=[bytearray(x) for x in c['P']]); new = []
    def prop(i, lasts):
        p = c['P'][i]; kind = p[20]; cs, cm = struct.unpack_from('<QH', p, 72)
        if kind in CT:
            r = [x for x in (prop(j, lasts) for j in range(cs, cs + cm)) if x]; r = (min(a for a, _ in r), max(z for _, z in r)) if r else (-1.0, -1.0); struct.pack_into('<2f', p, 4, *r); return r if r[1] >= 0 else None
        keys = [(struct.unpack_from('<f', k)[0], k) for k in K[cs:cs + cm]]
        if lasts and len(keys) > 1:                      # from its first to its last key: what of that is played
            on = when(max(keys[0][0], ends[0])) if keys[-1][0] > ends[0] and keys[0][0] < ends[1] else None; keys = [(on, keys[0][1]), (when(min(keys[-1][0], ends[1])), keys[-1][1])] if on is not None else []
        else: keys = [(t, k) for f, k in keys for t in [when(f)] if t is not None]
        struct.pack_into('<QH', p, 72, len(new) if keys else 0, len(keys)); r = (keys[0][0], keys[-1][0]) if keys else (-1.0, -1.0); struct.pack_into('<2f', p, 4, *r)
        for t, k in keys: k = bytearray(k); struct.pack_into('<f', k, 0, t); new.append(k)
        return r if keys else None
    for t in c['T'][1:]:
        pc, = struct.unpack_from('<i', t, 4); pi, = struct.unpack_from('<Q', t, 88); said = set().union(*(texts(c, i, K) for i in range(pi, pi + pc))); when = (lambda f: None) if said & set(out) or only and not said & set(only) else his; r = [x for x in (prop(i, 'Range' in name(c, t)) for i in range(pi, pi + pc)) if x]; struct.pack_into('<2f', t, 8, -1.0, max(z for _, z in r) if r else -1.0)
    c['K'] = new; return c
def both(a, b):                                          # one clip out of two of a kind
    a = dict(a); P, K, N, X, T = len(a['P']), len(a['K']), len(a['names']), len(a['texts']) // 2, len(a['T']); assert a['kind'] == b['kind'] and a['use'] == b['use']; moved = lambda x, o, by, f='<Q': struct.pack_into(f, x, o, struct.unpack_from(f, x, o)[0] + by)
    Ts, Ps, Ks = [bytearray(x) for x in b['T'][1:]], [bytearray(x) for x in b['P']], [bytearray(x) for x in b['K']]
    for t in Ts: assert struct.unpack_from('<i', t)[0] == 0; moved(t, 64, N); moved(t, 72, X); moved(t, 88, P)
    for p in Ps:
        moved(p, 32, N); moved(p, 40, X); cs, cm = struct.unpack_from('<QH', p, 72); kind = p[20]
        if kind in CT: moved(p, 72, P)
        elif cm:
            moved(p, 72, K)
            for k in Ks[cs:cs + cm]:
                if kind in (12, 13): moved(k, 16, X)
                assert kind != 14, 'a text of the other table'
    root = bytearray(a['T'][0]); struct.pack_into('<i', root, 0, struct.unpack_from('<i', root)[0] + len(Ts))
    a.update(T=[root] + a['T'][1:] + Ts, P=a['P'] + Ps, K=a['K'] + Ks, names=a['names'] + b['names'], texts=a['texts'] + b['texts'], F=a['F'] + b['F']); return a
def joined(parts, without=()):
    out = {}
    for m, when, ends, *only in parts:                   # only: of this one no more than the tracks that say one of these, whatever `without` has
        for k in range(m.nclip):
            c = retimed(read(m, k), when, ends, () if only else without, *only)
            if c['K']: out[c['kind']] = both(out[c['kind']], c) if c['kind'] in out else c
    return out
def put(buf, clips):
    buf = bytearray(buf); pad = lambda n: buf.extend(b'\0' * (-len(buf) % n)); pad(16); order = sorted(clips); table = len(buf); struct.pack_into('<Q', buf, 0x30, table if order else 0); struct.pack_into('<B', buf, 0x6C, len(order)); buf += bytes(8 * len(order)); pad(16)
    for i, kind in enumerate(order):
        c = clips[kind]; p = len(buf); struct.pack_into('<Q', buf, table + 8 * i, p); buf += bytes(64); co = len(buf); ends = [struct.unpack_from('<f', t, 12)[0] for t in c['T'][1:]]; last = max(ends + [-1.0]); struct.pack_into('<2f', c['T'][0], 8, -1.0, last)
        buf += struct.pack('<4sIf3I', b'CLIP', 0x1B, last, len(c['T']), len(c['P']), len(c['K'])) + c['guid'] + bytes(96); H = []
        for x in (c['T'], c['P'], c['K']): H.append(len(buf)); buf += b''.join(x)
        H += [len(buf)] * 6; buf += c['names']; pad(8); H.append(len(buf)); buf += c['texts']; pad(8); H.append(len(buf)); pad(16); H.append(len(buf)); td = len(buf) + 16; buf += struct.pack('<2Q', 0, td) + b''.join(c['F'])
        struct.pack_into('<12Q', buf, co + 40, *H); struct.pack_into('<4Q', buf, p, 0, co, td, len(c['F']) << 32); struct.pack_into('<2I', buf, p + 32, c['use'], kind); pad(16)
    return bytes(buf)
