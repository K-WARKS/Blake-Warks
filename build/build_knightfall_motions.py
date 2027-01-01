"""Knightfall's motions of our own, in lists beside the boss's, and his banks with them in it.
The horse, bank 40: his bent gaits under their own numbers, without their tracks. They lie over the straight ones on a second layer, and what both name (hooves, dust) came twice (K, v0.89.1: sounds "stacking up").
Under 130 and up, in such a list for each of the three (horse, knight, weapon): his moves as finished motions (knightfall_moves.py).
usage: python3 build/build_knightfall_motions.py <folder with the extracted natives/> <out folder>"""
import os, struct, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from mot import motlist
from build_motions import motion_list
from build_sword_colours import native, write
import knightfall_moves as moves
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
    hits, motions, ends_at = [], [], {}
    for name, ids in BENT.items():
        d, ms, by = motlist(native(src, AT + 'em5500/motlist/' + name + '.motlist', '.85')); ends = [m.o for m in ms if m] + [m.col[0] for m in by.values() if m and m.col[0]] + [struct.unpack_from('<Q', d, 24)[0], len(d)]
        for i in ids: hits.append({'id': i}); motions.append(bare(by[i], ends))
    def lists(where, **names):                           # the boss's lists; a motion without bones of its own goes by the first one's
        got = {k: motlist(native(src, AT + where + n + '.motlist', '.85'))[2] for k, n in names.items()}
        for ids in got.values():
            b = next(m.bones for m in ids.values() if m and m.bones)
            for m in ids.values():
                if m: m.bones = m.bones or b
        return got, lambda l, i: got[l][i]
    def add(hits, motions, no, name, line, get, ids, base, pin=None): m, n = moves.finished(name, line, get, ids, base, pin, no); hits.append({'id': no}); motions.append(m); ends_at[no] = n
    horse, get = lists('em5500/motlist/em5500_', attack='Attack', move='Move')
    for no, (name, line, base) in moves.HORSE.items(): add(hits, motions, no, name, line, get, horse['attack' if base == 90 else 'move'], base, moves.PINNED.get(no))
    save = lambda where, name, hits, motions: write(out, AT + where + name + '.motlist', '.85', motion_list(name, hits, motions, 0))
    banked = lambda ours, his, where, name: write(out, AT + ours + '.motbank', '.1', bank(open(native(src, AT + his + '.motbank', '.1'), 'rb').read(), [(AT + where + name + '.motlist', OURS)]))
    save('em5500/motlist/', 'em5500_UBW_Knightfall', hits, motions); banked('UBW_Geryon', 'em5500_geryon', 'em5500/motlist/', 'em5500_UBW_Knightfall'); times = {'horse': dict(ends_at)}; ends_at.clear()
    for who, where, his, list_, table, base in (('knight', 'em5501/', 'em5501_geryon_angelo_gabriello', 'em5501_RideAttack', moves.knights(), 82), ('weapon', 'em5501_Weapon/', 'em5501_geryon_weapon', 'em5501_Weapon', moves.WEAPON, 82)):
        got, get = lists(where + 'motlist/', rideattack=list_); hits, motions = [], []
        for no, (name, line) in table.items(): add(hits, motions, no, name, line, get, got['rideattack'], base)
        save(where + 'motlist/', 'UBW_Knightfall_' + who, hits, motions); banked(where + 'UBW_Geryon_' + who, where + his, where + 'motlist/', 'UBW_Knightfall_' + who); times[who] = dict(ends_at); ends_at.clear()
    return times

if __name__ == '__main__': print(build(*sys.argv[1:3]))
