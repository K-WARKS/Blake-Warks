"""Knightfall's motions of our own, in lists beside the boss's, and his banks with them in it.
The horse, bank 40: his bent gaits under their own numbers, without their tracks. They lie over the straight ones on a second layer, and what both name (hooves, dust) came twice (K, v0.89.1: sounds "stacking up").
usage: python3 build/build_knightfall_motions.py <folder with the extracted natives/> <out folder>"""
import os, struct, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from mot import motlist
from build_motions import motion_list
from build_sword_colours import native, write
AT, OURS = 'Animation/Enemy/em5500/', 40
BENT = {'em5500_Move': (1001, 1002, 1011, 1012), 'em5500_Attack': (23, 24)}

def bare(m, ends):                                       # a motion as it is in its list, its bones in it, without clips (sounds, effects, hits)
    o = m.o; d = bytearray(m.d[o:min(x for x in ends if x > o)]); bones, = struct.unpack_from('<Q', d, 16); first, = struct.unpack_from('<Q', d, bones); assert d[4:8] == b'mot ' and first == bones + 16, m.name
    d[0x6C] = 0; return bytes(d) + b'\0' * (-len(d) % 16)
def bank(d, more):                                       # one of the game's banks and further lists { path, number }
    version, magic, x, at, name, n = struct.unpack_from('<I4sQQQI', d); text = lambda o: d[o:o + next(k for k in range(0, 999, 2) if d[o + k:o + k + 2] == b'\0\0') + 2]
    rows = [(text(o), *r) for o, *r in (struct.unpack_from('<QIIQ', d, at + 24 * i) for i in range(n))] + [((p + '\0').encode('utf-16le'), i, 0, 0) for p, i in more]
    b = bytearray(struct.pack('<I4sQQQI', version, magic, x, 0, 36, len(rows)) + text(name)); b += b'\0' * (-len(b) % 16); at = len(b); struct.pack_into('<Q', b, 16, at); b += bytes(24 * len(rows))
    for i, (s, *r) in enumerate(rows): struct.pack_into('<QIIQ', b, at + 24 * i, len(b), *r); b += s
    return bytes(b)

def build(src, out):
    hits, motions = [], []
    for name, ids in BENT.items():
        d, ms, by = motlist(native(src, AT + 'em5500/motlist/' + name + '.motlist', '.85')); ends = [m.o for m in ms if m] + [m.col[0] for m in by.values() if m and m.col[0]] + [struct.unpack_from('<Q', d, 24)[0], len(d)]
        for i in ids: hits.append({'id': i}); motions.append(bare(by[i], ends))
    write(out, AT + 'em5500/motlist/em5500_UBW_Knightfall.motlist', '.85', motion_list('em5500_UBW_Knightfall', hits, motions, 0))
    write(out, AT + 'UBW_Geryon.motbank', '.1', bank(open(native(src, AT + 'em5500_geryon.motbank', '.1'), 'rb').read(), [(AT + 'em5500/motlist/em5500_UBW_Knightfall.motlist', OURS)]))

if __name__ == '__main__': build(*sys.argv[1:3])
