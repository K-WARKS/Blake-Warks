"""The hits of the ridden Behemoth that its own file doesn't have: a copy of its collider file under a name of our own, put beside it by src/ride.lua while V rides. The game's file stays as it is. Why: docs/IDEAS.md, "Hits of its own".
usage: python3 build/build_ride.py <folder with the extracted natives/> <out folder>
Needs Collision/CharacterCollider/Enemy/em0400_Behemoth.rcol.
42 (both tongues): as thick as they look; 46 (backwards): as wide as its body with the legs, which push everyone aside out of the way of a thinner one; 49 (a stamp, once a ball around its right foot): the ground that breaks where the pounce lands."""
import math, struct, sys
from build_sword_colours import native, write
PATH, OURS = 'Collision/CharacterCollider/Enemy/em0400_Behemoth.rcol', 'Collision/CharacterCollider/Enemy/em0400_UBW_Ride.rcol'
TONGUES, BODY = 0.9, 2.4                                 # radius (were 0.65, 0.55, 0.4 from root to tip; 1.1)
CRACK, AHEAD, DOWN = 4.2, 2.0, 2.0                       # the cracked ground (efd_03_em0400_006_01): a decal of 5 m each way, visible to 0.85 of it, 2 m before the root. A ball with its middle this far under the floor, so that it is 4.2 m wide there and 2.6 high
SHAPE, PAR, SPHERE, CAPSULE = 0xA0, 80, 1, 3

def ride(d):
    d = bytearray(d); groups, _, _, sets = struct.unpack_from('<4i', d, 4); go, _, ro = struct.unpack_from('<3Q', d, 32)
    G = [(struct.unpack_from('<i', d, go + 0x50 * g + 32)[0], struct.unpack_from('<Q', d, go + 0x50 * g + 40)[0]) for g in range(groups)]
    at = {}
    for i in range(sets): sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i); n, so = G[g]; at[sid] = [so + SHAPE * k for k in range(n)]
    kind = lambda o: struct.unpack_from('<i', d, o + 72)[0]
    for sid, n, r in ((42, 6, TONGUES), (46, 1, BODY)):
        assert len(at[sid]) == n, sid
        for o in at[sid]: assert kind(o) == CAPSULE; struct.pack_into('<4f', d, o + PAR + 32, r, r, r, r)
    root, = [o for o in at[14]]; ball, = at[49]; assert kind(root) == kind(ball) == SPHERE and d[struct.unpack_from('<Q', d, root + 48)[0]:][:10] == 'root\0'.encode('utf-16le')
    d[ball + 48:ball + 56] = d[root + 48:root + 56]; d[ball + 64:ball + 68] = d[root + 64:root + 68]; struct.pack_into('<4f', d, ball + PAR, 0.0, -DOWN, AHEAD, math.hypot(CRACK, DOWN)); return bytes(d)

if __name__ == '__main__':
    src, out = sys.argv[1:3]; write(out, OURS, '.10', ride(open(native(src, PATH, '.10'), 'rb').read()))
