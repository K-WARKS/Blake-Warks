"""Build the summoned cane's effects from Royal Fork's own (DMC5, efx v1769672).
usage: python3 build_cane_efx.py <efd_03_pl0200_400_00.efx> <efd_03_shl0200_000_00.efx> <efd_wp08_000_000_01.efx> <out dir>
  efd_03_pl0200_400_00   the canes hovering around V: cane, particle swirl, glow, flashes, smoke; over after 20 frames
  efd_03_shl0200_000_00  the cane stabbing an enemy: cane for 5 frames, then a stuck cane, puncture, glass
  efd_wp08_000_000_01    the aura on Vergil's summoned swords
Written files:
  ubw_cane_00   hovering cane that stays until stopped, with a steady particle swirl; tip at the origin
  ubw_cane_aura  Vergil's aura without the layers tied to his sword's bone "_000": our shell has no such bone, so they
                 stayed behind where the shell had been created, as a "shadow"
  ubw_cane_hit   the stab from the moment of contact: puncture at the origin at once, the stuck cane for 40 frames
  ubw_cane_cut   the same puncture without the cane, for canes that keep circling
Everything is patched in place, so no offset in the file moves. Layers that aren't wanted get a spawn count of 0."""
import os, struct, sys
SPAWN, TRANSFORM3D, MODIFIER, PARENT, LIFE = 1, 7, 8, 11, 44     # attribute type ids
TIP = 1.017                                          # cane mesh length along +Z (handle at 0)

def murmur(s, h=0xFFFFFFFF):
    m = 0xFFFFFFFF; rot = lambda x, r: (x << r | x >> (32 - r)) & m
    mix = lambda k: rot(k * 0xcc9e2d51 & m, 15) * 0x1b873593 & m
    n = len(s); e = n & ~3
    for i in range(0, e, 4): h = (rot(h ^ mix(struct.unpack_from('<I', s, i)[0]), 13) * 5 + 0xe6546b64) & m
    if n & 3: h ^= mix(int.from_bytes(s[e:], 'little'))
    h ^= n; h = (h ^ h >> 16) * 0x85ebca6b & m; h = (h ^ h >> 13) * 0xc2b2ae35 & m
    return h ^ h >> 16

class Efx:
    def __init__(self, path):
        self.d = d = bytearray(open(path, 'rb').read())
        magic, _, n, slen, actions, fields = struct.unpack_from('<4s5I', d); assert magic == b'efxr'
        names = bytes(d[36:36 + slen]).split(b'\0')[actions + fields:actions + fields + n]; pos, at = 36 + slen, []
        for nm in names:                             # entry: index, name hash, assignment, attribute count, attributes
            i = d.index(struct.pack('<I', murmur(nm)), pos); at.append((nm.decode(), i + 12)); pos = i + 4
            assert struct.unpack_from('<I', d, i + 12)[0] == SPAWN
        ends = [o - 16 for _, o in at[1:]] + [len(d)]
        self.layers = {nm: (o, e) for (nm, o), e in zip(at, ends)}
    def attr(self, layer, kind):
        """Offset of an attribute's values: attributes are type, unique id, values; a layer's ids lie close together."""
        o, e = self.layers[layer]; base = struct.unpack_from('<I', self.d, o + 4)[0]
        hits = [p + 8 for p in range(o, e - 7) if struct.unpack_from('<I', self.d, p)[0] == kind
                and abs(struct.unpack_from('<I', self.d, p + 4)[0] - base) <= 14]
        if kind == SPAWN: hits = [o + 8]             # always the first one
        assert len(hits) == 1, (layer, kind, hits); return hits[0]
    def get(self, layer, kind, i, f='i'): return struct.unpack_from('<' + f, self.d, self.attr(layer, kind) + 4 * i)[0]
    def put(self, layer, kind, i, *v): struct.pack_into('<' + ('f' if isinstance(v[0], float) else 'i') * len(v), self.d, self.attr(layer, kind) + 4 * i, *v)
    def off(self, layer): self.put(layer, SPAWN, 1, 0, 0)            # Spawn: max, count(2), interval(2), loops(2), delay(2)
    def keep(self, names):
        assert set(names) <= set(self.layers), names
        for nm in self.layers:
            if nm not in names: self.off(nm)
    def move_z(self, layer, dz): self.put(layer, TRANSFORM3D, 2, float(self.get(layer, TRANSFORM3D, 2, 'f') + dz))
    def hold(self, layer): self.put(layer, LIFE, 2, 1, 1); self.put(layer, LIFE, 8, 1)   # Life: appear, keep, vanish, hold ranges; flag
    def bone(self, layer):                           # ParentOptions: 10 ints, then a UTF-16 bone name with its byte length
        p = self.attr(layer, PARENT) + 40; n = struct.unpack_from('<I', self.d, p)[0]
        return self.d[p + 4:p + 2 + n].decode('utf-16le')
    def save(self, path): open(path, 'wb').write(self.d); print(os.path.basename(path), len(self.d), 'bytes')

CANE0, CANE1 = '杖モデル0', '杖モデル1'
SWIRL, HOVER_ONCE = 'GPU1', ['フラッシュ', 'フラッシュ1', 'フラッシュ2', '煙']

def hover(src, out):
    e = Efx(src); names = [CANE0, SWIRL] + HOVER_ONCE; e.keep(names)
    for nm in names: e.move_z(nm, -1.0 - TIP)        # the cane's handle sits at z 1 in the original
    e.hold(CANE0)
    e.put(SWIRL, SPAWN, 1, 8, 8, 2, 2, 0, 0)         # 8 particles every 2 frames, no end (loops 0) instead of 50 four times
    e.save(out)

def aura(src, out):
    e = Efx(src); gone = [nm for nm in e.layers if e.bone(nm)]
    assert 0 < len(gone) < len(e.layers) and {e.bone(nm) for nm in gone} == {'_000'}, gone
    for nm in gone: e.off(nm)
    for nm in e.layers: e.move_z(nm, -TIP)           # handle at 0 in the original
    e.save(out)

def hit(src, out, cane):
    e = Efx(src); e.off(CANE0); e.off('煙')          # the original's own arrival: its first cane and its smoke
    for nm in e.layers:                              # the puncture came 2-10 frames in, after the stab; now it starts at once
        a, b = e.get(nm, SPAWN, 7), e.get(nm, SPAWN, 8); e.put(nm, SPAWN, 7, max(a - 5, 0), max(b - 5, 0)); e.move_z(nm, 0.5)
    e.put(CANE1, TRANSFORM3D, 2, -TIP); e.put(CANE1, MODIFIER, 27, 0.105)   # the tip goes 0.35 m in (0.105 / (1 - 0.7))
    e.put(CANE1, LIFE, 2, 40, 40, 8, 8, 0, 0, 0)
    if not cane: e.off(CANE1)
    e.save(out)

if __name__ == '__main__':
    around, stab, sword, out = sys.argv[1:5]; os.makedirs(out, exist_ok=True); f = lambda n: os.path.join(out, n + '.efx.1769672')
    hover(around, f('ubw_cane_00')); aura(sword, f('ubw_cane_aura')); hit(stab, f('ubw_cane_hit'), True); hit(stab, f('ubw_cane_cut'), False)
