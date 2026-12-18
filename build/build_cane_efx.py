"""Build the summoned cane's flight effects from Royal Fork's shell effect (efd_03_shl0200_000_00.efx, DMC5 v1769672).
usage: python3 build_cane_efx.py <vanilla efx> <out dir>
Royal Fork's effect is one cane appearing and stabbing: 22 layers, most of them the puncture. Its "cane model 0" layer
shows the cane for 5 frames, "cane model 1" then holds it until the effect ends. The flight versions keep cane model 0,
give it cane model 1's endless life, put its tip at the shell's position, and switch the other layers off in place
(spawn count 0), so every offset in the file stays the same."""
import os, struct, sys
CANE0, CANE1, SMOKE, LIGHT = '杖モデル0', '杖モデル1', '煙', 'ﾗｲﾄ'
VERSIONS = {'ubw_cane_00': {CANE0}, 'ubw_cane_01': {CANE0, SMOKE, LIGHT}}
SPAWN, TRANSFORM3D = 1, 7
TIP = 1.017                                          # cane mesh length along +Z (handle at 0)

def murmur(s, h=0xFFFFFFFF):
    m = 0xFFFFFFFF; rot = lambda x, r: (x << r | x >> (32 - r)) & m
    mix = lambda k: rot(k * 0xcc9e2d51 & m, 15) * 0x1b873593 & m
    n = len(s); e = n & ~3
    for i in range(0, e, 4): h = (rot(h ^ mix(struct.unpack_from('<I', s, i)[0]), 13) * 5 + 0xe6546b64) & m
    if n & 3: h ^= mix(int.from_bytes(s[e:], 'little'))
    h ^= n; h = (h ^ h >> 16) * 0x85ebca6b & m; h = (h ^ h >> 13) * 0xc2b2ae35 & m
    return h ^ h >> 16

def layers(d):
    """{name: offset of its first attribute}; an entry is index, name hash, assignment, attribute count, attributes."""
    magic, _, n, slen, _, fields = struct.unpack_from('<4s5I', d); assert magic == b'efxr'
    names = bytes(d[36:36 + slen]).split(b'\0')[fields:fields + n]; out, pos = {}, 36 + slen
    for nm in names:
        i = d.index(struct.pack('<I', murmur(nm)), pos); out[nm.decode()] = i + 12; pos = i + 4
        assert struct.unpack_from('<I', d, i + 12)[0] == SPAWN
    return out

def build(src, keep):
    d = bytearray(src); at = layers(d); end = sorted(at.values()) + [len(d)]
    for name, o in at.items():
        # Spawn: type, id, MaxParticles, SpawnNum(2), IntervalFrame(2), LoopNum(2), delay(2); then Transform3D
        if name not in keep: struct.pack_into('<ii', d, o + 12, 0, 0)
    o = at[CANE0]; assert struct.unpack_from('<I', d, o + 44)[0] == TRANSFORM3D
    assert struct.unpack_from('<3f', d, o + 52) == (0.0, 0.0, -2.0)
    for name in keep & {CANE0, SMOKE}:
        z = struct.unpack_from('<f', d, at[name] + 60)[0]; struct.pack_into('<f', d, at[name] + 60, z + 2.0 - TIP)
    # Life is the last attribute of both cane layers: 9 values (appear, keep, vanish, hold ranges, flags)
    life = lambda nm: next(e for e in end if e > at[nm]) - 12 - 4 - 36     # next entry's start, minus its index word
    return d, life

def main(path, out):
    src = open(path, 'rb').read(); os.makedirs(out, exist_ok=True)
    for name, keep in VERSIONS.items():
        d, life = build(src, keep)
        a, b = life(CANE0), life(CANE1)
        assert struct.unpack_from('<9i', d, a) == (0, 0, 5, 5, 0, 0, 0, 0, 0), struct.unpack_from('<9i', d, a)
        assert struct.unpack_from('<9i', d, b) == (0, 0, 0, 0, 0, 0, 0, 0, 1), struct.unpack_from('<9i', d, b)
        d[a:a + 36] = d[b:b + 36]
        open(os.path.join(out, name + '.efx.1769672'), 'wb').write(d)
        print(name, len(d), 'bytes,', sum(x != y for x, y in zip(d, src)), 'bytes changed, layers:', ' '.join(sorted(keep)))

if __name__ == '__main__': main(*sys.argv[1:3])
