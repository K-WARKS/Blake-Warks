"""Minimal Wwise bank (v125, Wwise 2017.1) reader: sections, DIDX, and HIRC events/actions/containers/sounds."""
import struct, sys

def sections(d):
    o, out = 0, {}
    while o + 8 <= len(d):
        tag = d[o:o+4].decode('latin1'); sz = struct.unpack_from('<I', d, o+4)[0]
        out[tag] = (o + 8, sz); o += 8 + sz
    return out

def didx(d, sec):
    o, sz = sec['DIDX']; dat = sec['DATA'][0]
    return {struct.unpack_from('<I', d, o+i)[0]: (dat + struct.unpack_from('<I', d, o+i+4)[0], struct.unpack_from('<I', d, o+i+8)[0]) for i in range(0, sz, 12)}

def ranseq_tail(b):
    """Parse a Random/Sequence container from the end: ... loop(6) trans(12) avoid(2) tmode rmode mode bits | nChildren ids | nPlay (id,weight)*"""
    n = len(b)
    for np_ in range(0, 512):
        ps = n - 2 - 8*np_
        if ps < 0: break
        if struct.unpack_from('<H', b, ps)[0] != np_: continue
        play = [struct.unpack_from('<Ii', b, ps+2+8*i) for i in range(np_)]
        for nc in range(0, 512):
            cs = ps - 4 - 4*nc
            if cs < 0: break
            if struct.unpack_from('<I', b, cs)[0] != nc: continue
            kids = list(struct.unpack_from('<%dI' % nc, b, cs+4))
            if play and not set(p[0] for p in play) <= set(kids): continue
            h = cs - 24
            loop, lmin, lmax = struct.unpack_from('<HHH', b, h)
            tt = struct.unpack_from('<3f', b, h+6)
            avoid, tmode, rmode, mode, bits = struct.unpack_from('<HBBBB', b, h+18)
            return dict(off_tail=h, loop=loop, avoid=avoid, tmode=tmode, rmode=rmode, mode=mode, bits=bits, trans=tt, children=kids, playlist=play)
    return None

def node_parent(b, o):
    fxo, nfx = b[o], b[o+1]; o += 2
    if nfx: o += 1 + 7*nfx
    o += 1  # v125: extra flag byte before OverrideBusId
    bus, parent = struct.unpack_from('<II', b, o)
    return parent, o + 8

def hirc(d, sec):
    o, sz = sec['HIRC']; n = struct.unpack_from('<I', d, o)[0]; p = o + 4; objs = {}
    for _ in range(n):
        t, s, i = struct.unpack_from('<BII', d, p); body = d[p+9:p+5+s]; ob = dict(type=t, id=i, off=p, size=s)
        if t == 2:
            plugin, stype, src, msize, bits = struct.unpack_from('<IBIIB', body, 0)
            ob.update(plugin=plugin, stream=stype, src=src, msize=msize)
            so = 14
            if plugin & 0xF == 2: so += 4 + struct.unpack_from('<I', body, 14)[0]
            ob['parent'], ob['nbp_end'] = node_parent(body, so)
        elif t == 3:
            atype, tgt = struct.unpack_from('<HI', body, 0); ob.update(atype=atype, target=tgt)
        elif t == 4:
            c = body[0]; ob['actions'] = list(struct.unpack_from('<%dI' % c, body, 1))
        if t in (5, 6, 7, 9):
            ob['parent'], ob['nbp_end'] = node_parent(body, 0)
        if t == 5:
            ob.update(ranseq_tail(body) or {})
        objs[i] = ob; p += 5 + s
    for ob in objs.values():
        ob.setdefault('kids', [])
    for ob in objs.values():
        par = ob.get('parent')
        if par in objs: objs[par]['kids'].append(ob['id'])
    return objs

TYPES = {2: 'Sound', 3: 'Action', 4: 'Event', 5: 'RanSeq', 6: 'Switch', 7: 'ActorMixer', 9: 'Layer'}

if __name__ == '__main__':
    d = open(sys.argv[1], 'rb').read(); sec = sections(d); objs = hirc(d, sec)
    from collections import Counter
    print({TYPES.get(k, k): v for k, v in Counter(o['type'] for o in objs.values()).items()})
